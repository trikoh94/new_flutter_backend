import 'package:flutter/material.dart';
import '../../services/ai_service.dart';
import '../../models/idea_model.dart';
import '../../services/local_storage.dart';

class MindMapAnalyzerScreen extends StatefulWidget {
  final List<IdeaModel> ideas;

  const MindMapAnalyzerScreen({
    super.key,
    required this.ideas,
  });

  @override
  State<MindMapAnalyzerScreen> createState() => _MindMapAnalyzerScreenState();
}

class _MindMapAnalyzerScreenState extends State<MindMapAnalyzerScreen> {
  late final AIService _aiService;
  bool _isLoading = false;
  Map<String, dynamic>? _analysis;
  String? _errorMessage;
  List<String>? _suggestions;

  @override
  void initState() {
    super.initState();
    _initAIService();
  }

  Future<void> _initAIService() async {
    final localStorage = await LocalStorage.instance;
    _aiService = AIService(localStorage: localStorage);
  }

  Future<void> _analyzeMindMap() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final analysis = await _aiService.analyzeMindMap(
        widget.ideas.map((idea) => idea.title).toList(),
      );
      setState(() {
        _analysis = analysis;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _getSuggestions(String idea) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final suggestions = await _aiService.suggestConnections([idea]);
      setState(() {
        _suggestions = suggestions;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Mind Map Analysis'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Your Ideas:',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            ...widget.ideas.map((idea) => Card(
                  child: ListTile(
                    title: Text(idea.title),
                    subtitle: Text(idea.description),
                    trailing: IconButton(
                      icon: const Icon(Icons.lightbulb),
                      onPressed: () => _getSuggestions(idea.title),
                      tooltip: 'Get Suggestions',
                    ),
                  ),
                )),
            const SizedBox(height: 24),
            if (_isLoading)
              const Center(child: CircularProgressIndicator())
            else
              ElevatedButton(
                onPressed: _analyzeMindMap,
                child: const Text('Analyze Mind Map'),
              ),
            if (_analysis != null) ...[
              const SizedBox(height: 16),
              const Text(
                'Analysis:',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_analysis!['summary'] != null)
                        Text('Summary: ${_analysis!['summary']}'),
                      if (_analysis!['themes'] != null) ...[
                        const SizedBox(height: 8),
                        const Text('Themes:',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        ...(_analysis!['themes'] as List)
                            .map((theme) => Text('• $theme')),
                      ],
                      if (_analysis!['suggestions'] != null) ...[
                        const SizedBox(height: 8),
                        const Text('Suggestions:',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        ...(_analysis!['suggestions'] as List)
                            .map((suggestion) => Text('• $suggestion')),
                      ],
                    ],
                  ),
                ),
              ),
            ],
            if (_suggestions != null) ...[
              const SizedBox(height: 16),
              const Text(
                'Suggestions:',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: _suggestions!
                        .map((suggestion) => Text('• $suggestion'))
                        .toList(),
                  ),
                ),
              ),
            ],
            if (_errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(
                  _errorMessage!,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
