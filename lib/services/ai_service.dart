import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import '../models/idea_model.dart';
import '../models/idea_status.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import '../models/project_model.dart';
import '../models/portfolio_model.dart';
import '../models/idea_implementation.dart';
import '../models/idea_task.dart';
import '../models/idea_resource.dart';
import '../services/local_storage.dart';
import '../config/api_config.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../services/firebase_service.dart';

class AIService {
  static const String baseUrl = 'https://ideation-hub-backend.vercel.app/api';
  static const int _maxRetries = 3;
  static const Duration _retryDelay = Duration(seconds: 1);
  static const Duration _timeout = Duration(seconds: 30);
  final String? userId;
  final FirebaseService _firebaseService;

  final http.Client _client;
  final _storage = const FlutterSecureStorage();
  final LocalStorage _localStorage;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Usage statistics
  int _generatedIdeasCount = 0;
  int _enhancedIdeasCount = 0;
  int _analysisCount = 0;

  AIService({
    http.Client? client,
    required LocalStorage localStorage,
    required FirebaseService firebaseService,
    this.userId,
  })  : _client = client ?? http.Client(),
        _localStorage = localStorage,
        _firebaseService = firebaseService {
    // Ensure HTTPS is used
    if (!baseUrl.startsWith('https://')) {
      throw Exception('API URL must use HTTPS');
    }
  }

  // Getter methods for statistics
  int getGeneratedIdeasCount() => _generatedIdeasCount;
  int getEnhancedIdeasCount() => _enhancedIdeasCount;
  int getAnalysisCount() => _analysisCount;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

  Future<T> _retryRequest<T>(Future<T> Function() request) async {
    int attempts = 0;
    while (true) {
      try {
        return await request();
      } catch (e) {
        attempts++;
        if (attempts >= _maxRetries) rethrow;
        await Future.delayed(_retryDelay);
      }
    }
  }

  Future<Map<String, dynamic>> _makeRequest(
    String endpoint,
    Map<String, dynamic> body, {
    int retryCount = 0,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      // Get fresh token
      final idToken = await user.getIdToken(true);

      final response = await _client
          .post(
            Uri.parse('$baseUrl$endpoint'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $idToken',
              'X-User-ID': user.uid,
              'Origin': 'https://ideation-9a4c5.web.app',
            },
            body: jsonEncode(body),
          )
          .timeout(_timeout);

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else if (response.statusCode == 401 && retryCount < _maxRetries) {
        // Token might be expired, retry with new token
        await Future.delayed(_retryDelay);
        return _makeRequest(endpoint, body, retryCount: retryCount + 1);
      } else {
        throw Exception(
            'API request failed: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      if (e is TimeoutException && retryCount < _maxRetries) {
        await Future.delayed(_retryDelay);
        return _makeRequest(endpoint, body, retryCount: retryCount + 1);
      }
      throw Exception('Error making API request: $e');
    }
  }

  /// 빠른 아이디어 생성
  Future<IdeaModel?> generateQuickIdea({
    required String category,
    required String userId,
    required String projectId,
    String prompt = '',
  }) async {
    try {
      print('Starting generateQuickIdea...');
      print(
          'Parameters: category=$category, userId=$userId, projectId=$projectId, prompt=$prompt');

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        print('Error: User not authenticated');
        throw Exception('User not authenticated');
      }

      final idToken = await user.getIdToken();
      print('Got ID token: ${idToken!.substring(0, 10)}...');

      final url = '$baseUrl/groq/quick-ideas';
      print('Making request to: $url');

      final requestBody = {
        'context': prompt,
        'userId': user.uid,
        'category': category,
        'projectId': projectId,
      };
      print('Request body: ${jsonEncode(requestBody)}');

      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $idToken',
          'X-User-ID': user.uid,
          'Origin': 'https://ideation-9a4c5.web.app',
        },
        body: jsonEncode(requestBody),
      );

      print('Response status: ${response.statusCode}');
      print('Response headers: ${response.headers}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('Parsed response data: $data');
        final ideaText = data['idea'] ?? '';
        print('AI idea text: $ideaText');
        return IdeaModel(
          id: const Uuid().v4(),
          title: 'AI Generated Quick Idea',
          description: ideaText,
          categoryId: category,
          userId: user.uid,
          projectId: projectId,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
          isArchived: false,
          tags: [],
          metadata: {
            'isQuickIdea': true,
            'isAIGenerated': true,
            'generationPrompt': prompt,
            'features': [],
            'targetAudience': [],
            'challenges': [],
            'marketOpportunity': '',
          },
          status: IdeaStatus.thought,
        );
      } else {
        print('Error response from AI service: ${response.body}');
        throw Exception(
            'Failed to generate quick idea: ${response.statusCode}');
      }
    } catch (e) {
      print('Error generating quick idea: $e');
      rethrow;
    }
  }

  /// Helper: Parse AI text response to a map
  Map<String, String> _parseAITextToIdea(String text) {
    final Map<String, String> result = {};
    final lines = text.split('\n');
    for (final line in lines) {
      final idx = line.indexOf(':');
      if (idx > 0) {
        final key = line.substring(0, idx).trim().toLowerCase();
        final value = line.substring(idx + 1).trim();
        result[key] = value;
      }
    }
    return result;
  }

  /// 상세 아이디어 생성
  Future<IdeaModel> generateDetailedIdea({
    required String category,
    required String userId,
    required String projectId,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }
      final idToken = await user.getIdToken(true);
      final response = await http.post(
        Uri.parse('$baseUrl/groq/ideas/detailed'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $idToken',
          'X-User-ID': user.uid,
        },
        body: jsonEncode({
          'context': 'Generate a detailed startup idea',
          'category': category,
          'userId': user.uid,
        }),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return IdeaModel(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          title: data['title'],
          description: data['description'],
          categoryId: category,
          userId: user.uid,
          projectId: projectId,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
          isArchived: false,
          tags: [],
          metadata: {
            'isQuickIdea': false,
            'isAIGenerated': true,
            'features': data['features'] ?? [],
            'targetAudience': data['targetAudience'] ?? [],
            'challenges': data['challenges'] ?? [],
            'marketOpportunity': data['marketOpportunity'] ?? '',
            'implementationSteps': data['implementationSteps'] ?? [],
            'resources': data['resources'] ?? [],
            'timeline': data['timeline'] ?? {},
          },
        );
      } else {
        throw Exception(
            'Failed to generate detailed idea: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error generating detailed idea: $e');
    }
  }

  /// 아이디어 목록을 받아 포트폴리오 형식의 텍스트로 변환
  Future<String> generatePortfolioFromIdeas(List<IdeaModel> ideas) async {
    try {
      final analysis = await analyzePortfolio(ideas);

      final response = await _client.post(
        Uri.parse('$baseUrl/groq/generate-portfolio'),
        headers: _headers,
        body: jsonEncode({
          'ideas': ideas
              .map((idea) => {
                    'title': idea.title,
                    'description': idea.description,
                    'tags': idea.tags,
                    'status': idea.status.toString(),
                    'metadata': idea.metadata,
                  })
              .toList(),
          'analysis': analysis,
          'format': 'structured',
          'sections': [
            'executive_summary',
            'market_analysis',
            'business_opportunities',
            'implementation_plan',
            'risk_assessment',
            'recommendations'
          ],
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['content'] ?? 'No portfolio content generated';
      } else {
        throw Exception('Failed to generate portfolio: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error generating portfolio: $e');
    }
  }

  /// Generate a new portfolio by connecting projects
  Future<Map<String, dynamic>> generatePortfolio({
    required Map<String, dynamic> content,
    required String instruction,
    required Map<String, dynamic> settings,
  }) async {
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/groq/generate-portfolio'),
        headers: _headers,
        body: jsonEncode({
          'content': content,
          'instruction': instruction,
          'settings': settings,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'portfolio_story': data['story'] ?? '',
          'sections': data['sections'] ?? [],
          'feedback': {
            'contentReview': data['analysis']?['contentReview'] ?? '',
            'structureAnalysis': data['analysis']?['structureAnalysis'] ?? '',
            'professionalImpact': data['analysis']?['professionalImpact'] ?? '',
            'skillsEnhancement': data['analysis']?['skillsEnhancement'] ?? '',
            'projectImprovements':
                data['analysis']?['projectImprovements'] ?? '',
            'overallRecommendations':
                data['analysis']?['overallRecommendations'] ?? '',
          },
        };
      } else {
        throw Exception('Failed to generate portfolio: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error generating portfolio: $e');
    }
  }

  /// Auto edit an existing portfolio
  Future<Map<String, dynamic>> autoEditPortfolio({
    required Map<String, dynamic> content,
    required String instruction,
    required Map<String, dynamic> settings,
  }) async {
    print('[DEBUG] AIService: Calling edit-portfolio API');
    print('[DEBUG] AIService: Content: $content');
    print('[DEBUG] AIService: Settings: $settings');

    final response = await _client.post(
      Uri.parse('$baseUrl/groq/edit-portfolio'),
      headers: _headers,
      body: jsonEncode({
        'content': content,
        'instruction': instruction,
        'settings': settings,
      }),
    );

    print('[DEBUG] AIService: Response status: ${response.statusCode}');
    print('[DEBUG] AIService: Response body: ${response.body}');

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      print(
          '[DEBUG] AIService: Edited sections: ${data['edited_sections']?.keys}');
      print(
          '[DEBUG] AIService: Executive Summary: ${data['edited_sections']?['Executive Summary']?.substring(0, 100)}...');
    }

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return {
        'edited_sections': data['edited_sections'] ?? {},
        'feedback': data['feedback'] ?? {},
        'rawFeedback': data['rawFeedback'] ?? '',
      };
    } else {
      print('[DEBUG] AIService: Error response: ${response.body}');
      throw Exception('Failed to auto edit portfolio: ${response.statusCode}');
    }
  }

  Future<List<IdeaModel>> generateIdeas({
    required String category,
    required String userId,
    required String projectId,
    int count = 3,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }
      final idToken = await user.getIdToken(true);
      final response = await http.post(
        Uri.parse('$baseUrl/groq/ideas/batch'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $idToken',
          'X-User-ID': user.uid,
        },
        body: jsonEncode({
          'context': 'Generate $count startup ideas',
          'userId': user.uid,
        }),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['ideas'] == null || !(data['ideas'] is List)) {
          throw Exception('AI service returned invalid data format');
        }
        return (data['ideas'] as List).map((item) {
          return IdeaModel(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            title: item['title'] as String,
            description: item['description'] as String,
            categoryId: category,
            userId: user.uid,
            projectId: projectId,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
            isArchived: false,
            tags: [],
            metadata: {
              'isQuickIdea': false,
              'isAIGenerated': true,
              'features': item['benefits'] ?? [],
              'implementation': item['implementation'] ?? '',
              'risks': item['risks'] ?? [],
            },
          );
        }).toList();
      } else {
        throw Exception('Failed to generate ideas: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error generating ideas: $e');
    }
  }

  Future<Map<String, dynamic>> analyzeIdeas(
      List<String> ideas, String context) async {
    throw Exception('This feature has been removed');
  }

  Future<Map<String, dynamic>> generatePortfolioFeedback(
      String content, String instruction) async {
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/groq/edit-portfolio'),
        headers: _headers,
        body: jsonEncode({
          'content': content,
          'instruction': instruction,
        }),
      );

      if (response.statusCode == 200) {
        _enhancedIdeasCount++; // Increment counter
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to generate feedback: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error generating feedback: $e');
    }
  }

  // AI 피드백 생성
  Future<Map<String, dynamic>> generateFeedback(String prompt,
      [String? context]) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/groq/generate-feedback'),
        headers: _headers,
        body: jsonEncode({
          'prompt': prompt,
          'context': context,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return _parseAIResponse(data['content']);
      } else {
        throw Exception('Failed to generate feedback: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error generating feedback: $e');
    }
  }

  // AI 응답 파싱
  Map<String, dynamic> _parseAIResponse(String content) {
    // 기본 응답 구조
    Map<String, dynamic> result = {
      'title': '',
      'description': '',
      'feedback': <String>[],
      'suggestions': <String>[],
    };

    try {
      // JSON 형식으로 파싱 시도
      final Map<String, dynamic> parsed = jsonDecode(content);
      result.addAll(parsed);
    } catch (e) {
      // JSON 파싱 실패 시 텍스트 파싱 시도
      final lines = content.split('\n');
      String currentSection = '';

      for (var line in lines) {
        line = line.trim();
        if (line.isEmpty) continue;

        if (line.toLowerCase().contains('title:')) {
          result['title'] = line.split('title:')[1].trim();
        } else if (line.toLowerCase().contains('description:')) {
          result['description'] = line.split('description:')[1].trim();
        } else if (line.toLowerCase().contains('feedback:')) {
          currentSection = 'feedback';
        } else if (line.toLowerCase().contains('suggestions:')) {
          currentSection = 'suggestions';
        } else if (line.startsWith('-') || line.startsWith('*')) {
          final item = line.substring(1).trim();
          if (currentSection == 'feedback') {
            result['feedback'].add(item);
          } else if (currentSection == 'suggestions') {
            result['suggestions'].add(item);
          }
        }
      }
    }

    return result;
  }

  // 아이디어 생성
  Future<IdeaModel> generateIdea(String prompt) async {
    _generatedIdeasCount++;

    final response = await generateFeedback(
      'Generate a creative idea based on this prompt: $prompt',
      'Create a new idea with a title, description, and potential benefits.',
    );

    return IdeaModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: response['title'] ?? 'New AI Generated Idea',
      description: response['description'] ?? 'No description provided',
      categoryId: 'default',
      userId: FirebaseAuth.instance.currentUser?.uid ?? '',
      projectId: '',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      isArchived: false,
      tags: [],
      metadata: {
        'isAIGenerated': true,
        'generatedAt': DateTime.now().toIso8601String(),
      },
    );
  }

  // 아이디어 향상
  Future<IdeaModel> enhanceIdea(IdeaModel idea) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }
      final idToken = await user.getIdToken(true);
      final response = await http.post(
        Uri.parse('$baseUrl/groq/enhance-idea'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $idToken',
          'X-User-ID': user.uid,
          'Origin': 'https://ideation-9a4c5.web.app',
        },
        body: jsonEncode({
          'idea': idea.toJson(),
          'userId': user.uid,
        }),
      );
      if (response.statusCode == 401) {
        throw Exception('Authentication failed. Please log in again.');
      }
      if (response.statusCode != 200) {
        throw Exception('Failed to enhance idea: ${response.body}');
      }
      final data = jsonDecode(response.body);
      if (data['error'] != null) {
        throw Exception(data['error']);
      }
      _enhancedIdeasCount++;
      return idea.copyWith(
        title: data['title'] ?? idea.title,
        description: data['description'] ?? idea.description,
        metadata: {
          ...idea.metadata,
          'isEnhanced': true,
          'lastEnhanced': DateTime.now().toIso8601String(),
          'enhancedFeatures': data['features'] ?? [],
          'enhancedImplementation': data['implementation'] ?? '',
          'enhancedRisks': data['risks'] ?? [],
        },
      );
    } catch (e) {
      print('Error enhancing idea: $e');
      rethrow;
    }
  }

  // 아이디어 분석
  Future<Map<String, dynamic>> analyzeIdea(IdeaModel idea) async {
    throw Exception('This feature has been removed');
  }

  Future<String> askAI(String question) async {
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final response = await http.post(
        Uri.parse('$baseUrl/groq/ask'),
        headers: {
          ..._headers,
          'X-User-ID': userId,
          'Origin': 'https://ideation-9a4c5.web.app',
        },
        body: jsonEncode({
          'question': question,
          'userId': userId,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['answer'] as String;
      } else {
        throw Exception('Failed to get AI response: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error asking AI: $e');
    }
  }

  /// 마인드맵 분석
  Future<Map<String, dynamic>> analyzeMindMap(List<String> ideaTitles) async {
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final response = await _client.post(
        Uri.parse('$baseUrl/groq/analyze-mindmap'),
        headers: {
          ..._headers,
          'X-User-ID': userId,
          'Origin': 'https://ideation-9a4c5.web.app',
        },
        body: jsonEncode({
          'ideas': ideaTitles,
          'userId': userId,
        }),
      );

      if (response.statusCode == 200) {
        _analysisCount++;
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to analyze mind map: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error analyzing mind map: $e');
    }
  }

  /// 아이디어 연결 제안
  Future<List<String>> suggestConnections(List<String> ideas) async {
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final response = await _client.post(
        Uri.parse('$baseUrl/groq/suggest-connections'),
        headers: {
          ..._headers,
          'X-User-ID': userId,
          'Origin': 'https://ideation-9a4c5.web.app',
        },
        body: jsonEncode({
          'ideas': ideas,
          'userId': userId,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return List<String>.from(data['suggestions'] ?? []);
      } else {
        throw Exception(
            'Failed to get connection suggestions: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error getting connection suggestions: $e');
    }
  }

  /// 사용자 이름과 시간을 기반으로 개인화된 인사말 생성
  Future<String> generateGreeting(String userName, DateTime time) async {
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final response = await _retryRequest(() => _client.post(
            Uri.parse('$baseUrl/groq/generate-greeting'),
            headers: {
              ..._headers,
              'X-User-ID': userId,
              'Origin': 'https://ideation-9a4c5.web.app',
            },
            body: jsonEncode({
              'userName': userName,
              'time': time.toIso8601String(),
              'userId': userId,
            }),
          ));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['greeting'] == null) {
          throw Exception('AI service returned invalid data format');
        }
        return data['greeting'] as String;
      } else {
        print('Error response: ${response.body}');
        return _getDefaultGreeting(userName, time);
      }
    } catch (e) {
      print('Error in generateGreeting: $e');
      return _getDefaultGreeting(userName, time);
    }
  }

  String _getDefaultGreeting(String userName, DateTime time) {
    final hour = time.hour;
    if (hour < 12) {
      return 'Good morning, $userName! How are you today?';
    } else if (hour < 18) {
      return 'Good afternoon, $userName! How\'s your day going?';
    } else {
      return 'Good evening, $userName! Hope you had a great day!';
    }
  }

  Future<Map<String, dynamic>> analyzePortfolio(List<IdeaModel> ideas) async {
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final instruction = '''
Create two parts:

1. PORTFOLIO STORY:
Create a compelling portfolio story that weaves together these ideas into a cohesive narrative. 
Focus on:
- Market Analysis: Analyze the market potential and trends
- Target Audience: Identify and describe the ideal users/customers
- Business Opportunities: Highlight unique value propositions and opportunities
- Implementation Challenges: Outline key challenges and solutions

2. AI FEEDBACK:
Provide detailed analysis and suggestions for improvement, including:
- Content Review
- Structure Analysis
- Professional Impact
- Skills Enhancement
- Project Improvements
- Overall Recommendations

Format the response as:
PORTFOLIO STORY:
[Your portfolio story here]

AI FEEDBACK:
[Your feedback here]
''';

      final response = await _client.post(
        Uri.parse('$baseUrl/groq/edit-portfolio'),
        headers: {
          ..._headers,
          'X-User-ID': userId,
          'Origin': 'https://ideation-9a4c5.web.app',
        },
        body: jsonEncode({
          'content': ideas
              .map((idea) =>
                  'Title: ${idea.title}\nDescription: ${idea.description}\nTags: ${idea.tags.join(", ")}')
              .join('\n\n'),
          'instruction': instruction,
          'userId': userId,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'market_analysis': data['feedback']['contentReview'] ??
              'No market analysis available',
          'target_audience': data['feedback']['structureAnalysis'] ??
              'No target audience analysis available',
          'business_opportunities': data['feedback']['professionalImpact'] ??
              'No business opportunities identified',
          'competitive_landscape': data['feedback']['skillsEnhancement'] ??
              'No competitive analysis available',
          'implementation_challenges': data['feedback']
                  ['projectImprovements'] ??
              'No implementation challenges identified',
          'risk_assessment': data['feedback']['overallRecommendations'] ??
              'No risk assessment available',
          'growth_potential':
              data['rawFeedback'] ?? 'No growth potential analysis available',
          'recommendations': [],
          'confidence_score': 0.8,
          'generated_at': DateTime.now().toIso8601String(),
        };
      } else {
        throw Exception('Failed to analyze portfolio: ${response.statusCode}');
      }
    } catch (e) {
      print('Error analyzing portfolio: $e');
      throw Exception('Failed to analyze portfolio: $e');
    }
  }

  /// 오늘의 아이디어 추천
  Future<List<IdeaModel>> getTodaysRecommendedIdeas({
    required String userId,
    int count = 3,
  }) async {
    try {
      // 현재 시간을 기반으로 카테고리 선택 (시간대별로 다른 카테고리 추천)
      final hour = DateTime.now().hour;
      String category;

      if (hour < 12) {
        category = 'morning'; // 아침에는 창의적인 아이디어
      } else if (hour < 18) {
        category = 'afternoon'; // 오후에는 실용적인 아이디어
      } else {
        category = 'evening'; // 저녁에는 혁신적인 아이디어
      }

      final ideas = <IdeaModel>[];
      for (int i = 0; i < count; i++) {
        final idea = await generateQuickIdea(
          category: category,
          userId: userId,
          projectId: '',
          prompt: '',
        );
        if (idea != null) {
          ideas.add(idea);
        }
      }

      return ideas;
    } catch (e) {
      throw Exception('Error getting today\'s recommended ideas: $e');
    }
  }

  Future<void> savePortfolio({
    required String portfolioStory,
    required String portfolioFeedback,
    required Map<String, dynamic> settings,
    ProjectModel? project,
  }) async {
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      await _firestore.collection('portfolios').add({
        'userId': userId,
        'portfolioStory': portfolioStory,
        'portfolioFeedback': portfolioFeedback,
        'settings': settings,
        'projectId': project?.id,
        'createdAt': DateTime.now(),
        'updatedAt': DateTime.now(),
      });
    } catch (e) {
      throw Exception('Failed to save portfolio: $e');
    }
  }

  @override
  void dispose() {
    _client.close();
  }

  Future<String> generateContent(
      String topic, List<String> selectedIdeas) async {
    try {
      final prompt = '''
You are an AI assistant that helps develop and connect user ideas into a cohesive portfolio.
Please analyze and develop the following user ideas:

User Ideas:
${selectedIdeas.map((idea) => "- $idea").join('\n')}

Topic: $topic

For each idea, please provide:
1. Title: A clear title that reflects the core concept
2. Development: How to expand and develop this idea
3. Connections: How this idea relates to other user ideas
4. Potential Impact: The potential impact and value of this idea
5. Next Steps: Specific actions to implement this idea

Please ensure that:
- Each idea builds upon the user's original input
- Ideas are connected in a logical flow
- The portfolio tells a cohesive story
- Each section provides actionable insights
''';

      final response = await _client.post(
        Uri.parse('$baseUrl/groq/generate-content'),
        headers: _headers,
        body: jsonEncode({
          'prompt': prompt,
          'topic': topic,
          'selectedIdeas': selectedIdeas,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['content'] ?? 'No content generated';
      } else {
        throw Exception('Failed to generate content: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error generating content: $e');
    }
  }

  // AI Review & Suggest - 아이디어 분석 및 포트폴리오 구성 제안
  Future<Map<String, dynamic>> analyzeIdeasForPortfolio({
    required ProjectModel project,
    required List<IdeaModel> ideas,
    Map<String, dynamic>? userPreferences,
  }) async {
    try {
      print('[AIService] Analyzing ideas for project: ${project.title}');

      final response = await _makeRequest('/groq/analyze-ideas', {
        'project': project.toJson(),
        'ideas': ideas.map((idea) => idea.toJson()).toList(),
        'userPreferences': userPreferences ?? {},
      });

      print('[AIService] Analysis completed successfully');
      _analysisCount++;

      return response;
    } catch (e) {
      print('[AIService] Error analyzing ideas: $e');
      throw Exception('Failed to analyze ideas: $e');
    }
  }

  // Smart Enhancement - 포트폴리오 개선 제안
  Future<Map<String, dynamic>> enhancePortfolio({
    required PortfolioModel portfolio,
    String enhancementType = 'general',
    Map<String, dynamic>? userPreferences,
  }) async {
    try {
      print('[AIService] Enhancing portfolio: ${portfolio.title}');

      // PortfolioModel을 Map으로 변환
      final portfolioData = {
        'id': portfolio.id,
        'title': portfolio.title,
        'description': portfolio.description,
        'userId': portfolio.userId,
        'projectIds': portfolio.projectIds,
        'sections': portfolio.sections
            .map((section) => {
                  'id': section.id,
                  'title': section.title,
                  'content': section.content,
                })
            .toList(),
        'metadata': portfolio.metadata,
        'technologies': portfolio.technologies,
        'type': portfolio.type,
        'status': portfolio.status,
        'isPublic': portfolio.isPublic,
        'createdAt': portfolio.createdAt.toIso8601String(),
        'updatedAt': portfolio.updatedAt.toIso8601String(),
      };

      final response = await _makeRequest('/groq/enhance-portfolio', {
        'portfolio': portfolioData,
        'enhancementType': enhancementType,
        'userPreferences': userPreferences ?? {},
      });

      print('[AIService] Enhancement completed successfully');
      _enhancedIdeasCount++;

      return response;
    } catch (e) {
      print('[AIService] Error enhancing portfolio: $e');
      throw Exception('Failed to enhance portfolio: $e');
    }
  }
}
