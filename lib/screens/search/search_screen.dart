import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/link_provider.dart';
import '../../widgets/link_card.dart';
import '../../widgets/add_link_dialog.dart';
import '../../data/models/settings_model.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _searchController = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final linkProvider = context.watch<LinkProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _searchController,
          focusNode: _focusNode,
          decoration: InputDecoration(
            hintText: settings.tr('searchLinks'),
            border: InputBorder.none,
            filled: false,
          ),
          style: theme.textTheme.titleMedium,
          onChanged: (value) {
            context.read<LinkProvider>().search(value);
          },
        ),
        actions: [
          if (_searchController.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear),
              onPressed: () {
                _searchController.clear();
                context.read<LinkProvider>().clearSearch();
              },
            ),
        ],
      ),
      body: _buildContent(context, settings, linkProvider, theme),
    );
  }

  Widget _buildContent(
    BuildContext context,
    SettingsProvider settings,
    LinkProvider linkProvider,
    ThemeData theme,
  ) {
    if (linkProvider.searchQuery.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search,
              size: 80,
              color: theme.colorScheme.primary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              settings.tr('searchLinks'),
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      );
    }

    if (linkProvider.searchResults.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off,
              size: 80,
              color: theme.colorScheme.primary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(settings.tr('noResults'), style: theme.textTheme.titleMedium),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: linkProvider.searchResults.length,
      itemBuilder: (context, index) {
        final link = linkProvider.searchResults[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: LinkCard(
            link: link,
            isSelected: false,
            isSelectionMode: false,
            isGridView: false,
            onTap: () => _openLink(context, link, settings),
            onLongPress: () {},
            onCopy: () => _copyLink(context, link, settings),
            onEdit: () => _editLink(context, link),
            onDelete: () => _deleteLink(context, link, settings),
          ),
        );
      },
    );
  }

  Future<void> _openLink(
    BuildContext context,
    dynamic link,
    SettingsProvider settings,
  ) async {
    final url = Uri.parse(link.url);

    if (settings.settings.browserMode == BrowserMode.external) {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      }
    } else {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.inAppWebView);
      }
    }
  }

  void _copyLink(
    BuildContext context,
    dynamic link,
    SettingsProvider settings,
  ) {
    Clipboard.setData(ClipboardData(text: link.url));
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(settings.tr('linkCopied'))));
  }

  void _editLink(BuildContext context, dynamic link) {
    showDialog(
      context: context,
      builder: (context) =>
          AddLinkDialog(linkToEdit: link, initialListId: link.listId),
    ).then((_) {
      final query = _searchController.text;
      if (query.isNotEmpty) {
        context.read<LinkProvider>().search(query);
      }
    });
  }

  void _deleteLink(
    BuildContext context,
    dynamic link,
    SettingsProvider settings,
  ) {
    context.read<LinkProvider>().deleteLink(link.id!);
    final query = _searchController.text;
    if (query.isNotEmpty) {
      context.read<LinkProvider>().search(query);
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(settings.tr('linkDeleted'))));
  }
}
