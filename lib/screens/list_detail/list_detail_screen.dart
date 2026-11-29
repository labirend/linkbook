import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../providers/settings_provider.dart';
import '../../providers/link_provider.dart';
import '../../providers/list_provider.dart';
import '../../data/models/link_model.dart';
import '../../data/models/list_model.dart';
import '../../data/models/settings_model.dart';
import '../../widgets/add_link_dialog.dart';
import '../../widgets/link_card.dart';
import '../../widgets/add_list_dialog.dart';
import '../../utils/share_helper.dart';

class ListDetailScreen extends StatefulWidget {
  final String? listId;
  final String listName;

  const ListDetailScreen({
    super.key,
    required this.listId,
    required this.listName,
  });

  @override
  State<ListDetailScreen> createState() => _ListDetailScreenState();
}

class _ListDetailScreenState extends State<ListDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LinkProvider>().loadLinks(listId: widget.listId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final linkProvider = context.watch<LinkProvider>();
    final theme = Theme.of(context);

    return PopScope(
      canPop: !linkProvider.isSelectionMode,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && linkProvider.isSelectionMode) {
          linkProvider.exitSelectionMode();
        }
      },
      child: Scaffold(
        appBar: linkProvider.isSelectionMode
            ? _buildSelectionAppBar(context, settings, linkProvider)
            : _buildNormalAppBar(context, settings),
        body: linkProvider.isLoading
            ? const Center(child: CircularProgressIndicator())
            : _buildContent(context, settings, linkProvider, theme),
        floatingActionButton: linkProvider.isSelectionMode
            ? null
            : FloatingActionButton(
                onPressed: () => _showAddLinkDialog(context),
                child: const Icon(Icons.add),
              ),
      ),
    );
  }

  PreferredSizeWidget _buildNormalAppBar(
    BuildContext context,
    SettingsProvider settings,
  ) {
    var isOwner = false;
    ListModel? currentList;
    if (widget.listId != null) {
      final listProvider = context.watch<ListProvider>();
      currentList = listProvider.getListById(widget.listId!);
      // API e-posta döndürmez; sahiplik `is_owner` alanından gelir.
      isOwner = currentList != null && currentList.isOwner;
    }

    return AppBar(
      title: Text(widget.listName),
      actions: [
        // Salt okunur paylaşım: düzenleme/paylaşma/silme yalnızca sahibin.
        if (currentList != null && isOwner)
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'edit') {
                _showEditListDialog(context, currentList!);
              } else if (value == 'share') {
                ShareHelper.handleShareList(context, currentList!);
              } else if (value == 'delete') {
                _confirmDeleteList(context, currentList!);
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(Icons.edit, size: 20),
                    SizedBox(width: 8),
                    Text('Düzenle'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'share',
                child: Row(
                  children: [
                    Icon(Icons.share, color: Colors.blue, size: 20),
                    SizedBox(width: 8),
                    Text('Paylaş', style: TextStyle(color: Colors.blue)),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete, color: Colors.red, size: 20),
                    SizedBox(width: 8),
                    Text('Sil', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }

  PreferredSizeWidget _buildSelectionAppBar(
    BuildContext context,
    SettingsProvider settings,
    LinkProvider linkProvider,
  ) {
    return AppBar(
      leading: IconButton(
        icon: const Icon(Icons.close),
        onPressed: () => linkProvider.exitSelectionMode(),
      ),
      title: Text(
        '${linkProvider.selectedCount} ${settings.tr('selectedItems')}',
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.select_all),
          onPressed: () {
            if (linkProvider.selectedCount == linkProvider.links.length) {
              linkProvider.deselectAll();
            } else {
              linkProvider.selectAll();
            }
          },
        ),
        IconButton(
          icon: const Icon(Icons.drive_file_move),
          onPressed: () => _showMoveDialog(context, settings, linkProvider),
        ),
        IconButton(
          icon: const Icon(Icons.delete),
          onPressed: () => _deleteSelected(context, settings, linkProvider),
        ),
      ],
    );
  }

  Widget _buildContent(
    BuildContext context,
    SettingsProvider settings,
    LinkProvider linkProvider,
    ThemeData theme,
  ) {
    final links = linkProvider.links;

    if (links.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.link_off,
              size: 80,
              color: theme.colorScheme.primary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(settings.tr('noLinks'), style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              settings.tr('addFirstLink'),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      );
    }

    final isGridView = settings.settings.viewMode == ViewMode.grid;

    if (isGridView) {
      return GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.0,
        ),
        itemCount: links.length,
        itemBuilder: (context, index) {
          final link = links[index];
          return LinkCard(
            link: link,
            isSelected: linkProvider.isSelected(link.id!),
            isSelectionMode: linkProvider.isSelectionMode,
            isGridView: true,
            onTap: () => _handleLinkTap(context, link, linkProvider, settings),
            onLongPress: () => _handleLinkLongPress(link, linkProvider),
            onCopy: () => _copyLink(context, link, settings),
            onEdit: () => _editLink(context, link),
            onDelete: () => _deleteLink(context, link, settings),
          );
        },
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: links.length,
      itemBuilder: (context, index) {
        final link = links[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: LinkCard(
            link: link,
            isSelected: linkProvider.isSelected(link.id!),
            isSelectionMode: linkProvider.isSelectionMode,
            isGridView: false,
            onTap: () => _handleLinkTap(context, link, linkProvider, settings),
            onLongPress: () => _handleLinkLongPress(link, linkProvider),
            onCopy: () => _copyLink(context, link, settings),
            onEdit: () => _editLink(context, link),
            onDelete: () => _deleteLink(context, link, settings),
          ),
        );
      },
    );
  }

  void _handleLinkTap(
    BuildContext context,
    LinkModel link,
    LinkProvider linkProvider,
    SettingsProvider settings,
  ) {
    if (linkProvider.isSelectionMode) {
      linkProvider.toggleSelection(link.id!);
    } else {
      _openLink(context, link, settings);
    }
  }

  void _handleLinkLongPress(LinkModel link, LinkProvider linkProvider) {
    if (!linkProvider.isSelectionMode) {
      linkProvider.toggleSelectionMode();
    }
    linkProvider.toggleSelection(link.id!);
  }

  Future<void> _openLink(
    BuildContext context,
    LinkModel link,
    SettingsProvider settings,
  ) async {
    final url = Uri.parse(link.url);

    if (settings.settings.browserMode == BrowserMode.external) {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      }
    } else {
      // In-app browser
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.inAppBrowserView);
      }
    }
  }

  void _copyLink(
    BuildContext context,
    LinkModel link,
    SettingsProvider settings,
  ) {
    Clipboard.setData(ClipboardData(text: link.url));
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(settings.tr('linkCopied'))));
  }

  void _editLink(BuildContext context, LinkModel link) {
    showDialog(
      context: context,
      builder: (context) =>
          AddLinkDialog(linkToEdit: link, initialListId: widget.listId),
    ).then((_) {
      context.read<LinkProvider>().loadLinks(listId: widget.listId);
    });
  }

  void _deleteLink(
    BuildContext context,
    LinkModel link,
    SettingsProvider settings,
  ) {
    context.read<LinkProvider>().deleteLink(link.id!);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(settings.tr('linkDeleted'))));
  }

  void _showAddLinkDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AddLinkDialog(initialListId: widget.listId),
    ).then((_) {
      context.read<LinkProvider>().loadLinks(listId: widget.listId);
      context.read<ListProvider>().loadLists();
    });
  }

  void _showMoveDialog(
    BuildContext context,
    SettingsProvider settings,
    LinkProvider linkProvider,
  ) {
    final listProvider = context.read<ListProvider>();

    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                settings.tr('moveToList'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            ListTile(
              leading: const Icon(Icons.inbox),
              title: const Text('Liste dışı'),
              onTap: () async {
                await linkProvider.moveSelectedToList(null);
                Navigator.pop(context);
                context.read<LinkProvider>().loadLinks(listId: widget.listId);
                context.read<ListProvider>().loadLists();
              },
            ),
            ...listProvider.lists.map(
              (list) => ListTile(
                leading: const Icon(Icons.folder),
                title: Text(list.name),
                onTap: () async {
                  await linkProvider.moveSelectedToList(list.id);
                  Navigator.pop(context);
                  context.read<LinkProvider>().loadLinks(listId: widget.listId);
                  context.read<ListProvider>().loadLists();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _deleteSelected(
    BuildContext context,
    SettingsProvider settings,
    LinkProvider linkProvider,
  ) async {
    await linkProvider.deleteSelected();
    context.read<LinkProvider>().loadLinks(listId: widget.listId);
    context.read<ListProvider>().loadLists();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(settings.tr('linkDeleted'))));
  }

  void _showEditListDialog(BuildContext context, ListModel list) {
    showDialog(
      context: context,
      builder: (context) => AddListDialog(listToEdit: list),
    ).then((_) {
      context.read<ListProvider>().loadLists();
    });
  }

  void _confirmDeleteList(BuildContext context, ListModel list) {
    final settings = context.read<SettingsProvider>();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(settings.tr('delete')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(settings.tr('deleteListConfirm')),
            const SizedBox(height: 8),
            Text(
              settings.tr('linksWillBeUncategorized'),
              style: TextStyle(
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.6),
                fontSize: 13,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(settings.tr('cancel')),
          ),
          TextButton(
            onPressed: () {
              context.read<ListProvider>().deleteList(list.id!);
              Navigator.pop(context); // dialog'u kapat
              Navigator.pop(context); // detail ekranını kapat (home'a dön)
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
