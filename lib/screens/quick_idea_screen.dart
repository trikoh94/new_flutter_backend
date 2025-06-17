import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/ai_service.dart';
import '../services/firebase_service.dart';
import '../models/idea_model.dart';
import '../models/project_model.dart';
import '../models/idea_status.dart';
import '../models/project_status.dart';
import '../services/local_storage.dart';
import 'package:uuid/uuid.dart';

class QuickIdeaScreen extends StatefulWidget {
  const QuickIdeaScreen({Key? key}) : super(key: key);

  @override
  State<QuickIdeaScreen> createState() => _QuickIdeaScreenState();
}

class _QuickIdeaScreenState extends State<QuickIdeaScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _projectNameController = TextEditingController();
  bool _isLoading = false;
  Map<String, dynamic>? _generatedIdea;
  ProjectModel? _selectedProject;
  List<ProjectModel> _projects = [];
  bool _showNewProjectForm = false;

  @override
  void initState() {
    super.initState();
    _loadProjects();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _projectNameController.dispose();
    super.dispose();
  }

  Future<void> _loadProjects() async {
    try {
      final firebaseService = context.read<FirebaseService>();
      final projects = await firebaseService.getProjects();
      setState(() => _projects = projects);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading projects: $e')),
        );
      }
    }
  }

  Future<void> _createNewProject() async {
    if (_projectNameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a project name')),
      );
      return;
    }

    try {
      final firebaseService = context.read<FirebaseService>();
      final project = ProjectModel(
        id: const Uuid().v4(),
        title: _projectNameController.text,
        description: '',
        userId: firebaseService.currentUserId ?? '',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        status: ProjectStatus.planning.name,
        technologies: [],
        images: [],
        startDate: DateTime.now(),
      );

      await firebaseService.createProject(project);
      await _loadProjects();
      setState(() {
        _showNewProjectForm = false;
        _projectNameController.clear();
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error creating project: $e')),
        );
      }
    }
  }

  Future<void> _generateIdea() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      final aiService = context.read<AIService>();
      final firebaseService = context.read<FirebaseService>();
      final idea = await aiService.generateQuickIdea(
        prompt: 'Generate a quick idea',
        category: 'quick',
        userId: firebaseService.currentUserId ?? '',
        projectId: _selectedProject?.id ?? '',
      );
      if (idea != null) {
        setState(() => _generatedIdea = idea.toMap());
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error generating idea: $e')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveIdea() async {
    if (_generatedIdea == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please generate an idea first')),
      );
      return;
    }

    if (_selectedProject == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a project')),
      );
      return;
    }

    try {
      final firebaseService = context.read<FirebaseService>();
      final userId = firebaseService.currentUserId;

      if (userId == null) {
        throw Exception('User not logged in');
      }

      final idea = IdeaModel(
        id: const Uuid().v4(),
        title: _generatedIdea!['title'] ?? 'AI Generated Quick Idea',
        description:
            _generatedIdea!['description'] ?? _descriptionController.text,
        categoryId: 'quick',
        userId: userId,
        projectId: _selectedProject!.id,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        isArchived: false,
        tags: [],
        metadata: {
          'isQuickIdea': true,
          'isAIGenerated': true,
          'features': _generatedIdea!['features'] ?? [],
          'targetAudience': _generatedIdea!['targetAudience'] ?? [],
          'challenges': _generatedIdea!['challenges'] ?? [],
          'marketOpportunity': _generatedIdea!['marketOpportunity'] ?? '',
        },
        status: IdeaStatus.thought,
      );

      // Firebase에 저장
      await firebaseService.createIdea(idea);

      // 로컬 스토리지에도 저장
      final localStorage = await LocalStorage.instance;
      final ideas = await localStorage.getIdeas();
      ideas.add(idea);
      await localStorage.saveIdeas(ideas);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Idea saved successfully')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving idea: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quick Idea Generator'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<ProjectModel>(
                value: _selectedProject,
                decoration: const InputDecoration(
                  labelText: 'Select Project',
                  border: OutlineInputBorder(),
                ),
                items: [
                  ..._projects.map((project) {
                    return DropdownMenuItem<ProjectModel>(
                      value: project,
                      child: Text(project.title),
                    );
                  }).toList(),
                  const DropdownMenuItem<ProjectModel>(
                    value: null,
                    child: Text('+ Create New Project'),
                  ),
                ],
                onChanged: (project) {
                  if (project == null) {
                    setState(() => _showNewProjectForm = true);
                  } else {
                    setState(() {
                      _selectedProject = project;
                      _showNewProjectForm = false;
                    });
                  }
                },
              ),
              if (_showNewProjectForm) ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: _projectNameController,
                  decoration: const InputDecoration(
                    labelText: 'New Project Name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: _createNewProject,
                  child: const Text('Create Project'),
                ),
              ],
              const SizedBox(height: 16),
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  hintText: 'Enter a title for your idea',
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a title';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'Describe your idea or what you want to generate',
                ),
                maxLines: 3,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a description';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _isLoading || _selectedProject == null
                    ? null
                    : _generateIdea,
                child: _isLoading
                    ? const CircularProgressIndicator()
                    : const Text('Generate Idea'),
              ),
              if (_generatedIdea != null) ...[
                const SizedBox(height: 24),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Generated Idea',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(_generatedIdea!['title'] ?? ''),
                        const SizedBox(height: 8),
                        Text(_generatedIdea!['description'] ?? ''),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _saveIdea,
                          child: const Text('Save Idea'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
