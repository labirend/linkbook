import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'package:provider/provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/list_provider.dart';
import '../../providers/link_provider.dart';
import '../../data/models/link_model.dart';
import '../../data/models/list_model.dart';
import '../../services/metadata_service.dart';
import 'add_list_dialog.dart';

class AddLinkDialog extends StatefulWidget {
  final LinkModel? linkToEdit;
  final String? initialListId;
  final String? initialUrl;

  const AddLinkDialog({
    super.key,
    this.linkToEdit,
    this.initialListId,
    this.initialUrl,
  });

  @override
  State<AddLinkDialog> createState() => _AddLinkDialogState();
}

class _AddLinkDialogState extends State<AddLinkDialog> {
  final _urlController = TextEditingController();
  final _titleController = TextEditingController();
  String? _selectedListId;
  bool _isLoading = false;
  String? _favicon;
  Timer? _debounce;
  String? _lastAutomaticallySetTitle;

  @override
  void initState() {
    super.initState();
    if (widget.linkToEdit != null) {
      _urlController.text = widget.linkToEdit!.url;
      _titleController.text = widget.linkToEdit!.title;
      _selectedListId = widget.linkToEdit!.listId;
      _favicon = widget.linkToEdit!.favicon;
    } else {
      _selectedListId = widget.initialListId;
      if (widget.initialUrl != null) {
        _urlController.text = widget.initialUrl!;
        _fetchMetadata(widget.initialUrl!);
      }
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _urlController.dispose();
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _fetchMetadata(String url) async {
    if (url.isEmpty || !MetadataService.isValidUrl(url)) return;

    setState(() {
      _isLoading = true;
    });

    final metadata = await MetadataService.fetchMetadata(url);

    if (!mounted) return;

    setState(() {
      _isLoading = false;
      final newTitle = metadata['title'] ?? '';

      // Update title if it's empty OR if it matches what we previously set automatically
      // This prevents overwriting user manual edits, but allows correcting "goo" to "Google"
      if (_titleController.text.isEmpty ||
          _titleController.text == _lastAutomaticallySetTitle) {
        _titleController.text = newTitle;
        _lastAutomaticallySetTitle = newTitle;
      }
      _favicon = metadata['favicon'];
    });
  }

  void _onUrlChanged(String value) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 800), () {
      if (value.length > 3 && widget.linkToEdit == null) {
        _fetchMetadata(value);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final listProvider = context.watch<ListProvider>();
    final theme = Theme.of(context);

    return AlertDialog(
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _urlController,
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: settings.tr('linkUrl'),
                      hintText: 'https://...',
                      prefixIcon: const Icon(Icons.link),
                    ),
                    keyboardType: TextInputType.url,
                    onChanged: _onUrlChanged,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.paste),
                  onPressed: () async {
                    final clipboardData = await Clipboard.getData(
                      Clipboard.kTextPlain,
                    );
                    if (clipboardData?.text != null) {
                      _urlController.text = clipboardData!.text!;
                      _fetchMetadata(_urlController.text);
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _titleController,
              decoration: InputDecoration(
                labelText: settings.tr('linkTitle'),
                prefixIcon: _isLoading
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : _favicon != null
                    ? Padding(
                        padding: const EdgeInsets.all(12),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: Image.network(
                            _favicon!,
                            width: 24,
                            height: 24,
                            errorBuilder: (_, __, ___) =>
                                const Icon(Icons.title),
                          ),
                        ),
                      )
                    : const Icon(Icons.title),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String?>(
              value: _selectedListId,
              decoration: InputDecoration(
                labelText: settings.tr('selectList'),
                prefixIcon: const Icon(Icons.folder),
              ),
              items: [
                DropdownMenuItem<String?>(
                  value: null,
                  child: const Text('Liste dışı'),
                ),
                if (_selectedListId != null &&
                    _selectedListId != 'create_new_list' &&
                    !listProvider.lists.any((l) => l.id == _selectedListId))
                  DropdownMenuItem<String?>(
                    value: _selectedListId,
                    child: const Text('...'),
                  ),
                ...listProvider.lists.map(
                  (list) => DropdownMenuItem<String?>(
                    value: list.id,
                    child: Text(list.name),
                  ),
                ),
                DropdownMenuItem<String?>(
                  value:
                      'create_new_list', // Special value for "Create New List"
                  child: Row(
                    children: [
                      const Icon(Icons.add, size: 20),
                      const SizedBox(width: 8),
                      Text(settings.tr('createNewList')),
                    ],
                  ),
                ),
              ],
              onChanged: (value) {
                if (value == 'create_new_list') {
                  // Create new list
                  _createNewList(context);
                } else {
                  setState(() {
                    _selectedListId = value;
                  });
                }
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(settings.tr('cancel')),
        ),
        TextButton(
          onPressed: _isLoading ? null : () => _save(context, settings),
          child: Text(settings.tr('save')),
        ),
      ],
    );
  }

  Future<void> _save(BuildContext context, SettingsProvider settings) async {
    final url = _urlController.text.trim();
    final title = _titleController.text.trim();

    if (url.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(settings.tr('enterUrl'))));
      return;
    }

    if (!MetadataService.isValidUrl(url)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(settings.tr('invalidUrl'))));
      return;
    }

    final normalizedUrl = MetadataService.normalizeUrl(url);
    final finalTitle = title.isNotEmpty ? title : url;

    final linkProvider = context.read<LinkProvider>();

    if (widget.linkToEdit != null) {
      await linkProvider.updateLink(
        widget.linkToEdit!.copyWith(
          url: normalizedUrl,
          title: finalTitle,
          favicon: _favicon,
          listId: _selectedListId,
        ),
      );
    } else {
      await linkProvider.addLink(
        LinkModel(
          url: normalizedUrl,
          title: finalTitle,
          favicon: _favicon,
          listId: _selectedListId,
          createdAt: DateTime.now(),
        ),
      );
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(settings.tr('linkAdded'))));
    }

    Navigator.pop(context);
  }

  Future<void> _createNewList(BuildContext context) async {
    final newListId = await showDialog<String>(
      context: context,
      builder: (context) => AddListDialog(),
    );

    if (newListId != null) {
      if (context.mounted) {
        context.read<ListProvider>().loadLists();
      }
      setState(() {
        _selectedListId = newListId;
      });
    } else {
      setState(() {
        _selectedListId = null;
      });
    }
  }
}
