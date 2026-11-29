import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/link_provider.dart';
import '../../data/models/link_model.dart';

class TrashScreen extends StatefulWidget {
  const TrashScreen({super.key});

  @override
  State<TrashScreen> createState() => _TrashScreenState();
}

class _TrashScreenState extends State<TrashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final linkProvider = context.read<LinkProvider>();
      linkProvider.loadTrash();
      linkProvider.cleanupOldTrash();
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final linkProvider = context.watch<LinkProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(settings.tr('trash')),
        actions: [
          if (linkProvider.trashLinks.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_forever),
              onPressed: () => _confirmEmptyTrash(context, settings),
            ),
        ],
      ),
      body: linkProvider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildContent(context, settings, linkProvider, theme),
    );
  }

  Widget _buildContent(
    BuildContext context,
    SettingsProvider settings,
    LinkProvider linkProvider,
    ThemeData theme,
  ) {
    if (linkProvider.trashLinks.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.delete_outline,
              size: 80,
              color: theme.colorScheme.primary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(settings.tr('trashEmpty'), style: theme.textTheme.titleMedium),
          ],
        ),
      );
    }

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          color: theme.colorScheme.surface,
          child: Row(
            children: [
              Icon(
                Icons.info_outline,
                size: 20,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  settings.tr('deletedItems'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: linkProvider.trashLinks.length,
            itemBuilder: (context, index) {
              final link = linkProvider.trashLinks[index];
              return _buildTrashItem(context, settings, link, theme);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTrashItem(
    BuildContext context,
    SettingsProvider settings,
    LinkModel link,
    ThemeData theme,
  ) {
    final daysRemaining =
        30 - DateTime.now().difference(link.deletedAt!).inDays;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: link.favicon != null
            ? ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Image.network(
                  link.favicon!,
                  width: 32,
                  height: 32,
                  errorBuilder: (_, __, ___) => Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Icon(
                      Icons.link,
                      size: 16,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
              )
            : Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Icon(
                  Icons.link,
                  size: 16,
                  color: theme.colorScheme.primary,
                ),
              ),
        title: Text(link.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          '$daysRemaining gün kaldı',
          style: TextStyle(
            color: daysRemaining <= 7 ? Colors.red : null,
            fontSize: 12,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.restore),
              onPressed: () => _restoreLink(context, link, settings),
            ),
            IconButton(
              icon: const Icon(Icons.delete_forever, color: Colors.red),
              onPressed: () => _confirmPermanentDelete(context, link, settings),
            ),
          ],
        ),
      ),
    );
  }

  void _restoreLink(
    BuildContext context,
    LinkModel link,
    SettingsProvider settings,
  ) {
    context.read<LinkProvider>().restoreLink(link.id!);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(settings.tr('linkRestored'))));
  }

  void _confirmPermanentDelete(
    BuildContext context,
    LinkModel link,
    SettingsProvider settings,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(settings.tr('permanentDelete')),
        content: Text(settings.tr('permanentDeleteConfirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(settings.tr('cancel')),
          ),
          TextButton(
            onPressed: () {
              context.read<LinkProvider>().permanentDeleteLink(link.id!);
              Navigator.pop(context);
            },
            child: Text(
              settings.tr('delete'),
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmEmptyTrash(BuildContext context, SettingsProvider settings) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(settings.tr('emptyTrash')),
        content: Text(settings.tr('permanentDeleteConfirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(settings.tr('cancel')),
          ),
          TextButton(
            onPressed: () async {
              final linkProvider = context.read<LinkProvider>();
              for (final link in linkProvider.trashLinks) {
                await linkProvider.permanentDeleteLink(link.id!);
              }
              Navigator.pop(context);
            },
            child: Text(
              settings.tr('delete'),
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}
