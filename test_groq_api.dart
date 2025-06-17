import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

Future<void> testAPI() async {
  // Vercel 배포 URL
  const baseUrl = 'https://ideation-hub-backend.vercel.app';

  try {
    // Test endpoint
    print('Testing /api/test endpoint...');
    final testResponse = await http.get(Uri.parse('$baseUrl/api/test'));
    print('Test Response Status: ${testResponse.statusCode}');
    print('Test Response Body: ${testResponse.body}');

    // Generate idea endpoint
    print('\nTesting /api/groq endpoint...');
    final ideaResponse = await http.post(
      Uri.parse('$baseUrl/api/groq'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'prompt': 'Generate a business idea for a sustainable fashion startup'
      }),
    );
    print('Idea Response Status: ${ideaResponse.statusCode}');
    print('Idea Response Body: ${ideaResponse.body}');
  } catch (e) {
    print('Error: $e');
  }
}

void main() async {
  // Load environment variables
  await dotenv.load(fileName: ".env");

  final apiKey = dotenv.env['GROQ_API_KEY'];
  print('API Key loaded: ${apiKey != null ? 'Yes' : 'No'}');

  try {
    final response = await http.post(
      Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
      headers: {
        'Authorization': 'Bearer $apiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'model': 'mixtral-8x7b-32768',
        'messages': [
          {'role': 'system', 'content': 'You are a helpful assistant.'},
          {'role': 'user', 'content': 'Hello, can you hear me?'}
        ],
        'temperature': 0.7,
        'max_tokens': 100,
      }),
    );

    print('Status Code: ${response.statusCode}');
    print('Response Body: ${response.body}');
  } catch (e) {
    print('Error: $e');
  }

  await testAPI();
}
