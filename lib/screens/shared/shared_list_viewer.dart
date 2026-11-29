import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/models/list_model.dart';
import '../../data/models/link_model.dart';
import '../../services/linkbox_service.dart';
import '../../providers/list_provider.dart';
import '../../providers/settings_provider.dart';
import 'package:url_launcher/url_launcher.dart';

class SharedListViewer extends StatefulWidget {
  final String shareToken;

  const SharedListViewer({super.key, required this.shareToken});

  @override
  State<SharedListViewer> createState() => _SharedListViewerState();
}

class _SharedListViewerState extends State<SharedListViewer> {
  final LinkboxService _service = LinkboxService();

  bool _isLoading = true;
  ListModel? _list;
  List<LinkModel> _links = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadSharedList();
  }

  Future<void> _loadSharedList() async {
    setState(() => _isLoading = true);
    try {
      final list = await _service.getListByShareToken(widget.shareToken);
      if (list == null) {
        setState(() {
          _error = 'Bu paylaşım linki artık geçerli değil veya liste kaldırılmış.';
          _isLoading = false;
        });
        return;
      }

      final links = await _service.getPublicLinks(widget.shareToken);
      setState(() {
        _list = list;
        _links = links;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Bir hata oluştu: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _cloneList() async {
    if (_list == null) return;

    setState(() => _isLoading = true);
    try {
      await _service.cloneSharedList(widget.shareToken, _list!.name);

      if (mounted) {
        context.read<ListProvider>().loadLists();
        final settings = context.read<SettingsProvider>();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('"${_list!.name}" ${settings.tr("listAddedToYourList")}')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        final settings = context.read<SettingsProvider>();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${settings.tr("error")}: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_list?.name ?? 'Paylaşılan Liste'),
        actions: [
          if (_list != null && !_isLoading)
            FilledButton.icon(
              onPressed: _cloneList,
              icon: const Icon(Icons.add_to_photos, size: 18),
              label: const Text('Listeme Ekle'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: _buildBody(theme),
    );
  }

  Widget _buildBody(ThemeData theme) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.link_off, size: 64, color: theme.colorScheme.error.withValues(alpha: 0.5)),
              const SizedBox(height: 16),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Geri Dön'),
              ),
            ],
          ),
        ),
      );
    }

    if (_links.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.link_off, size: 64, color: theme.colorScheme.primary.withValues(alpha: 0.3)),
            const SizedBox(height: 16),
            Text('Bu listede henüz bağlantı yok.', style: theme.textTheme.bodyLarge),
          ],
        ),
      );
    }

    return Column(
      children: [
        // Info banner
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          color: theme.colorScheme.primary.withValues(alpha: 0.08),
          child: Row(
            children: [
              Icon(Icons.visibility, size: 16, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${_list!.name} • ${_links.length} bağlantı',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),

        // Links list
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _links.length,
            itemBuilder: (context, index) {
              final link = _links[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: link.favicon != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.network(
                              link.favicon!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Icon(
                                Icons.link,
                                color: theme.colorScheme.primary,
                                size: 20,
                              ),
                            ),
                          )
                        : Icon(Icons.link, color: theme.colorScheme.primary, size: 20),
                  ),
                  title: Text(
                    link.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
                  ),
                  subtitle: Text(
                    _formatUrl(link.url),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                  onTap: () async {
                    final uri = Uri.parse(link.url);
                    if (await canLaunchUrl(uri)) {
                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                    }
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  String _formatUrl(String url) {
    try {
      final uri = Uri.parse(url);
      return uri.host.replaceFirst('www.', '');
    } catch (e) {
      return url;
    }
  }
}
