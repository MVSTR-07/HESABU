import 'package:flutter/material.dart';

import '../../app_controller.dart';
import '../../core/statements/statement_provider.dart';
import '../../ui/shared.dart';

/// The normal entry point for a session's documents and tools.
class SessionHomePage extends StatelessWidget {
  const SessionHomePage({required this.controller, super.key});
  final AppController controller;

  Future<void> _chooseSource(BuildContext context) async {
    final provider = await showDialog<StatementProvider>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Which institution issued this statement?'),
        children: [
          for (final option in StatementProvider.values)
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(option),
              child: ListTile(
                title: Text(option.label),
                subtitle: Text(option.description),
              ),
            ),
        ],
      ),
    );
    if (provider == null) return;
    controller.selectedStatementProvider = provider;
    controller.navigate(AppPage.statementImport);
  }

  @override
  Widget build(BuildContext context) {
    final workspace = controller.workspaces.activeWorkspace();
    final session = controller.workspaces.activeSession();
    if (workspace == null || session == null) {
      return const Center(child: Text('Create or select a session first.'));
    }
    return ContentWidth(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 120),
        children: [
          Text(session.name, style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 6),
          Text('${workspace.name} · Private analysis session'),
          const SizedBox(height: 24),
          GlassPanel(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Bring in your documents', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  const Text('Choose the institution first, then select a local PDF or CSV. Your files stay in this encrypted session.'),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      FilledButton.icon(
                        onPressed: () => _chooseSource(context),
                        icon: const Icon(Icons.upload_file_outlined),
                        label: const Text('Upload documents'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () {
                          controller.selectedStatementProvider = StatementProvider.mpesa;
                          controller.navigate(AppPage.statementImport);
                        },
                        icon: const Icon(Icons.science_outlined),
                        label: const Text('Use fabricated data'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          GlassPanel(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Session tools', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  const Text('Analyse only the documents attached to this private session.'),
                  const SizedBox(height: 14),
                  FilledButton.tonalIcon(
                    onPressed: () => controller.navigate(AppPage.tools),
                    icon: const Icon(Icons.widgets_outlined),
                    label: const Text('Open tools'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
