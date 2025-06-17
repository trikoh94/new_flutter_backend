import 'package:flutter/material.dart';
import '../../models/idea_model.dart';

class IdeaCard extends StatelessWidget {
  final IdeaModel idea;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onShare;
  final VoidCallback? onExport;

  const IdeaCard({
    Key? key,
    required this.idea,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
    this.onShare,
    this.onExport,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      idea.title,
                      style: Theme.of(context).textTheme.titleLarge,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  PopupMenuButton<String>(
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Text('Edit'),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete'),
                      ),
                      if (onShare != null)
                        const PopupMenuItem(
                          value: 'share',
                          child: Text('Share'),
                        ),
                      if (onExport != null)
                        const PopupMenuItem(
                          value: 'export',
                          child: Text('Export'),
                        ),
                    ],
                    onSelected: (value) {
                      switch (value) {
                        case 'edit':
                          onEdit.call();
                          break;
                        case 'delete':
                          onDelete.call();
                          break;
                        case 'share':
                          onShare?.call();
                          break;
                        case 'export':
                          onExport?.call();
                          break;
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8.0),
              Text(
                idea.description,
                style: Theme.of(context).textTheme.bodyMedium,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8.0),
              Wrap(
                spacing: 8.0,
                children: idea.tags
                    .map((tag) => Chip(
                          label: Text(tag),
                          backgroundColor:
                              Theme.of(context).colorScheme.primaryContainer,
                        ))
                    .toList(),
              ),
              if (idea.metadata['benefits'] != null &&
                  idea.metadata['benefits']!.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  'Benefits:',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                ...idea.metadata['benefits']!.map((benefit) => Padding(
                      padding: const EdgeInsets.only(left: 8, top: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('• '),
                          Expanded(child: Text(benefit)),
                        ],
                      ),
                    )),
              ],
              if (idea.metadata['implementation'] != null) ...[
                const SizedBox(height: 16),
                Text(
                  'Implementation:',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                ...idea.metadata['implementation']!.map((task) => Padding(
                      padding: const EdgeInsets.only(left: 8, top: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('• '),
                          Expanded(child: Text(task.title)),
                        ],
                      ),
                    )),
              ],
              if (idea.metadata['risks'] != null &&
                  idea.metadata['risks']!.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  'Risks:',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                ...idea.metadata['risks']!.map((risk) => Padding(
                      padding: const EdgeInsets.only(left: 8, top: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('• '),
                          Expanded(child: Text(risk)),
                        ],
                      ),
                    )),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
