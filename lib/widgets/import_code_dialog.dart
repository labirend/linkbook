import 'package:flutter/material.dart';
import '../../providers/settings_provider.dart';
import 'package:provider/provider.dart';
import '../screens/shared/shared_list_viewer.dart';

class ImportCodeDialog extends StatefulWidget {
  const ImportCodeDialog({super.key});

  @override
  State<ImportCodeDialog> createState() => _ImportCodeDialogState();
}

class _ImportCodeDialogState extends State<ImportCodeDialog> {
  final _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  void _import() {
    final code = _codeController.text.trim();
    if (code.isEmpty) return;

    // Kodu aldıysak pop yapıp ilgili ekrana yönlendirelim.
    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SharedListViewer(shareToken: code),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = context.watch<SettingsProvider>();

    return AlertDialog(
      title: const Text('Kod ile İçe Aktar'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Arkadaşınızdan aldığınız Paylaşım Kodunu aşağıya yapıştırın.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _codeController,
            decoration: const InputDecoration(
              labelText: 'Paylaşım Kodu',
              hintText: 'Örn: A7Bk9',
              prefixIcon: Icon(Icons.vpn_key_outlined),
            ),
            autofocus: true,
            textCapitalization: TextCapitalization.characters,
            onSubmitted: (_) => _import(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(settings.tr('cancel')),
        ),
        FilledButton(
          onPressed: _import,
          child: const Text('Git'),
        ),
      ],
    );
  }
}
