import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/list_provider.dart';
import '../../data/models/list_model.dart';

class AddListDialog extends StatefulWidget {
  final ListModel? listToEdit;

  const AddListDialog({super.key, this.listToEdit});

  @override
  State<AddListDialog> createState() => _AddListDialogState();
}

class _AddListDialogState extends State<AddListDialog> {
  final _nameController = TextEditingController();
  String _selectedIcon = 'folder';
  String _selectedColor = 'purple';

  final Map<String, Color> _colorOptions = {
    'purple': const Color(0xFF7C4DFF),
    'blue': const Color(0xFF2979FF),
    'turquoise': const Color(0xFF00BFA5),
    'green': const Color(0xFF579E2B),
    'orange': const Color(0xFFFF6D00),
    'red': const Color(0xFFFF5252),
    'gray': const Color(0xFF9E9E9E),
  };

  final List<Map<String, dynamic>> _icons = [
    {'name': 'folder', 'icon': Icons.folder},
    {'name': 'work', 'icon': Icons.work},
    {'name': 'shopping', 'icon': Icons.shopping_cart},
    {'name': 'music', 'icon': Icons.music_note},
    {'name': 'video', 'icon': Icons.video_library},
    {'name': 'article', 'icon': Icons.article},
    {'name': 'code', 'icon': Icons.code},
    {'name': 'education', 'icon': Icons.school},
    {'name': 'travel', 'icon': Icons.flight},
    {'name': 'food', 'icon': Icons.restaurant},
    {'name': 'sports', 'icon': Icons.sports},
    {'name': 'health', 'icon': Icons.health_and_safety},
    {'name': 'finance', 'icon': Icons.attach_money},
  ];

  @override
  void initState() {
    super.initState();
    if (widget.listToEdit != null) {
      _nameController.text = widget.listToEdit!.name;
      _selectedIcon = widget.listToEdit!.icon ?? 'folder';
      _selectedColor = widget.listToEdit!.color;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final theme = Theme.of(context);

    return AlertDialog(
      title: Text(
        widget.listToEdit != null
            ? settings.tr('editList')
            : settings.tr('addList'),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: settings.tr('listName'),
                hintText: settings.tr('enterListName'),
                prefixIcon: const Icon(Icons.folder),
              ),
              autofocus: true,
            ),
            const SizedBox(height: 24),
            Text(
              'Renk Seç',
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: _colorOptions.entries.map((entry) {
                final isSelected = _selectedColor == entry.key;
                return GestureDetector(
                  onTap: () => setState(() => _selectedColor = entry.key),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: entry.value,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected ? theme.colorScheme.onSurface : Colors.transparent,
                        width: isSelected ? 3 : 0,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            Text(
              'İkon Seç',
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _icons.map((iconData) {
                final isSelected = _selectedIcon == iconData['name'];
                return InkWell(
                  onTap: () {
                    setState(() {
                      _selectedIcon = iconData['name'];
                    });
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? theme.colorScheme.primary.withValues(alpha: 0.2)
                          : theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected
                            ? theme.colorScheme.primary
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      iconData['icon'],
                      color: isSelected
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurface,
                    ),
                  ),
                );
              }).toList(),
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
          onPressed: () => _save(context, settings),
          child: Text(settings.tr('save')),
        ),
      ],
    );
  }

  Future<void> _save(BuildContext context, SettingsProvider settings) async {
    final name = _nameController.text.trim();

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(settings.tr('enterListName'))),
      );
      return;
    }

    final listProvider = context.read<ListProvider>();

    if (widget.listToEdit != null) {
      await listProvider.updateList(
        widget.listToEdit!.copyWith(
          name: name,
          icon: _selectedIcon,
          color: _selectedColor,
        ),
      );
      if (context.mounted) Navigator.pop(context);
    } else {
      final newId = await listProvider.addList(
        ListModel(
          name: name,
          icon: _selectedIcon,
          color: _selectedColor,
          createdAt: DateTime.now(),
        ),
      );
      if (context.mounted) Navigator.pop(context, newId);
    }
  }
}
