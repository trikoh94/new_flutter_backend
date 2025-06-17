import 'package:flutter/material.dart';

class QuickActionsBar extends StatelessWidget {
  final VoidCallback onManualIdea;
  final VoidCallback onGenerateIdeas;

  const QuickActionsBar({
    Key? key,
    required this.onManualIdea,
    required this.onGenerateIdeas,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final isMobile = constraints.maxWidth < 600;

      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          SizedBox(
            width: isMobile
                ? constraints.maxWidth
                : (constraints.maxWidth - 8) / 2,
            child: _buildActionButton(
              context,
              icon: Icons.edit,
              label: 'Manual Idea',
              onTap: onManualIdea,
            ),
          ),
          SizedBox(
            width: isMobile
                ? constraints.maxWidth
                : (constraints.maxWidth - 8) / 2,
            child: _buildActionButton(
              context,
              icon: Icons.auto_awesome,
              label: 'Generate Ideas',
              onTap: onGenerateIdeas,
            ),
          ),
        ],
      );
    });
  }

  Widget _buildActionButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Theme.of(context).dividerColor,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon),
              const SizedBox(height: 8),
              Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
