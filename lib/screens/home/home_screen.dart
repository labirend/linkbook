import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shimmer/shimmer.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import '../../providers/settings_provider.dart';
import '../../providers/list_provider.dart';
import '../../data/models/list_model.dart';
import '../list_detail/list_detail_screen.dart';
import '../settings/settings_screen.dart';
import '../search/search_screen.dart';
import '../trash/trash_screen.dart';
import '../../widgets/add_list_dialog.dart';
import '../../widgets/add_link_dialog.dart';
import '../../widgets/import_code_dialog.dart';
import '../../widgets/link_card.dart';
import '../../providers/link_provider.dart';
import '../../data/models/link_model.dart';
import '../../data/models/settings_model.dart';
import '../../utils/share_helper.dart';

// Gradient presets for list cards
const _cardGradients = [
  [Color(0xFF6C63FF), Color(0xFF4834DF)],
  [Color(0xFF2979FF), Color(0xFF1565C0)],
  [Color(0xFF7C4DFF), Color(0xFF651FFF)],
  [Color(0xFF00BFA5), Color(0xFF00897B)],
  [Color(0xFFFF6D00), Color(0xFFE65100)],
  [Color(0xFFFF5252), Color(0xFFD32F2F)],
  [Color(0xFF448AFF), Color(0xFF2962FF)],
  [Color(0xFFAB47BC), Color(0xFF7B1FA2)],
];

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _fabController;
  bool _fabOpen = false;

  bool _isSelectionMode = false;
  Set<String> _selectedListIds = {};
  Set<String> _selectedLinkIds = {};

  @override
  void initState() {
    super.initState();
    _fabController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ListProvider>().loadLists();
      context.read<LinkProvider>().loadUncategorizedLinks();
    });
  }

  @override
  void dispose() {
    _fabController.dispose();
    super.dispose();
  }

  void _onLongPressItem(String id, bool isList) {
    if (!_isSelectionMode) {
      HapticFeedback.mediumImpact();
      setState(() {
        _isSelectionMode = true;
        if (isList)
          _selectedListIds.add(id);
        else
          _selectedLinkIds.add(id);
      });
    }
  }

  void _onTapItem(String id, bool isList, VoidCallback defaultAction) {
    if (_isSelectionMode) {
      HapticFeedback.selectionClick();
      setState(() {
        if (isList) {
          if (_selectedListIds.contains(id))
            _selectedListIds.remove(id);
          else
            _selectedListIds.add(id);
        } else {
          if (_selectedLinkIds.contains(id))
            _selectedLinkIds.remove(id);
          else
            _selectedLinkIds.add(id);
        }
        if (_selectedListIds.isEmpty && _selectedLinkIds.isEmpty) {
          _isSelectionMode = false;
        }
      });
    } else {
      defaultAction();
    }
  }

  Future<void> _bulkDelete() async {
    final settings = context.read<SettingsProvider>();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(settings.tr('delete')),
        content: Text(
          settings.tr('deleteListConfirm') +
              ' ' +
              settings.tr('willBePermanentlyDeleted'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(settings.tr('cancel')),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final linkProvider = context.read<LinkProvider>();
              final listProvider = context.read<ListProvider>();
              for (var id in _selectedLinkIds) {
                await linkProvider.permanentDeleteLink(id);
              }
              for (var id in _selectedListIds) {
                await listProvider.deleteList(id);
              }
              setState(() {
                _isSelectionMode = false;
                _selectedLinkIds.clear();
                _selectedListIds.clear();
              });
              linkProvider.loadUncategorizedLinks();
              listProvider.loadLists();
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

  void _showBulkMoveDialog() {
    final lists = context.read<ListProvider>().lists;
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Taşınacak Listeyi Seçin',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            if (lists.isEmpty)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('Liste bulunamadı.'),
              ),
            ...lists.map(
              (list) => ListTile(
                leading: Icon(_getIconData(list.icon)),
                title: Text(list.name),
                onTap: () async {
                  Navigator.pop(context);
                  final linkProvider = context.read<LinkProvider>();
                  for (var id in _selectedLinkIds) {
                    final l = linkProvider.uncategorizedLinks.firstWhere(
                      (element) => element.id == id,
                      orElse: () => LinkModel(
                        url: '',
                        title: '',
                        createdAt: DateTime.now(),
                      ),
                    );
                    if (l.id != null) {
                      await linkProvider.updateLink(
                        l.copyWith(listId: list.id),
                      );
                    }
                  }
                  setState(() {
                    _isSelectionMode = false;
                    _selectedLinkIds.clear();
                    _selectedListIds.clear();
                  });
                  linkProvider.loadUncategorizedLinks();
                  context.read<ListProvider>().loadLists();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _toggleFab() {
    setState(() => _fabOpen = !_fabOpen);
    _fabOpen ? _fabController.forward() : _fabController.reverse();
    HapticFeedback.lightImpact();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final listProvider = context.watch<ListProvider>();
    final linkProvider = context.watch<LinkProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: _isSelectionMode
          ? AppBar(
              leading: IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () {
                  setState(() {
                    _isSelectionMode = false;
                    _selectedListIds.clear();
                    _selectedLinkIds.clear();
                  });
                },
              ),
              title: Text(
                '${_selectedListIds.length + _selectedLinkIds.length} seçildi',
              ),
              actions: [
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert_rounded),
                  onSelected: (value) {
                    if (value == 'move')
                      _showBulkMoveDialog();
                    else if (value == 'delete')
                      _bulkDelete();
                  },
                  itemBuilder: (context) => [
                    if (_selectedLinkIds.isNotEmpty)
                      const PopupMenuItem(value: 'move', child: Text('Taşı')),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text('Sil', style: TextStyle(color: Colors.red)),
                    ),
                  ],
                ),
              ],
            )
          : AppBar(
              title: LayoutBuilder(
                builder: (context, constraints) {
                  final screenWidth = MediaQuery.of(context).size.width;
                  final targetWidth = screenWidth / 3.0;
                  final finalWidth = targetWidth > constraints.maxWidth
                      ? constraints.maxWidth
                      : targetWidth;

                  return Image.asset(
                    'assets/images/logotype.png',
                    width: finalWidth,
                    fit: BoxFit.contain,
                    alignment: Alignment.centerLeft,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        width: finalWidth,
                        alignment: Alignment.centerLeft,
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: Colors.red.withValues(alpha: 0.5),
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: const Text(
                          'logotype.png eksik',
                          style: TextStyle(color: Colors.red, fontSize: 10),
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    },
                  );
                },
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.search_rounded),
                  onPressed: () {
                    Navigator.push(context, _smoothRoute(const SearchScreen()));
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.settings_rounded),
                  onPressed: () {
                    Navigator.push(
                      context,
                      _smoothRoute(const SettingsScreen()),
                    );
                  },
                ),
              ],
            ),
      body: Stack(
        children: [
          _buildBody(context, settings, listProvider, linkProvider, theme),
          if (_fabOpen)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (_fabOpen) _toggleFab();
                },
                child: Container(color: Colors.black.withValues(alpha: 0.01)),
              ),
            ),
        ],
      ),
      floatingActionButton: _buildAnimatedFab(theme),
    );
  }

  Widget _buildBody(
    BuildContext context,
    SettingsProvider settings,
    ListProvider listProvider,
    LinkProvider linkProvider,
    ThemeData theme,
  ) {
    if (listProvider.isLoading || linkProvider.isLoading) {
      return _buildShimmerLoading(theme);
    }

    final lists = listProvider.lists;
    final uncategorizedLinks = linkProvider.uncategorizedLinks;

    if (lists.isEmpty && uncategorizedLinks.isEmpty) {
      return _buildEmptyState(settings, theme);
    }

    return RefreshIndicator(
      onRefresh: () async {
        listProvider.loadLists();
        linkProvider.loadUncategorizedLinks();
        await Future.delayed(const Duration(milliseconds: 500));
      },
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          if (lists.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                child: Text(
                  settings.tr('myLists'),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.15,
                ),
                delegate: SliverChildBuilderDelegate((context, index) {
                  final list = lists[index];
                  return _buildGradientListCard(
                    context,
                    settings,
                    theme,
                    list,
                    listProvider.getLinkCount(list.id),
                    index,
                  );
                }, childCount: lists.length),
              ),
            ),
          ],
          if (uncategorizedLinks.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.link_rounded,
                        size: 18,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Liste dışı',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${uncategorizedLinks.length} bağlantı',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate((context, index) {
                  final link = uncategorizedLinks[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Slidable(
                      endActionPane: ActionPane(
                        motion: const BehindMotion(),
                        extentRatio: 0.25,
                        children: [
                          SlidableAction(
                            onPressed: (_) =>
                                _deleteLink(context, link, settings),
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                            icon: Icons.delete_rounded,
                            label: 'Sil',
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ],
                      ),
                      child: LinkCard(
                        link: link,
                        isSelected: _selectedLinkIds.contains(link.id),
                        isSelectionMode: _isSelectionMode,
                        isGridView: false,
                        onTap: () => _onTapItem(
                          link.id!,
                          false,
                          () => _openLink(context, link, settings),
                        ),
                        onLongPress: () {
                          if (!_isSelectionMode) {
                            _onLongPressItem(link.id!, false);
                          }
                        },
                        onCopy: () {
                          Clipboard.setData(ClipboardData(text: link.url));
                          HapticFeedback.lightImpact();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(settings.tr('linkCopied'))),
                          );
                        },
                        onEdit: () => _editLink(context, link),
                        onDelete: () => _deleteLink(context, link, settings),
                      ),
                    ),
                  );
                }, childCount: uncategorizedLinks.length),
              ),
            ),
          ],
          const SliverPadding(padding: EdgeInsets.only(bottom: 90)),
        ],
      ),
    );
  }

  // ─── GRADIENT LIST CARD ─────────────────────────────────

  Widget _buildGradientListCard(
    BuildContext context,
    SettingsProvider settings,
    ThemeData theme,
    ListModel list,
    int linkCount,
    int index,
  ) {
    List<Color> gradient;
    switch (list.color) {
      case 'blue':
        gradient = const [Color(0xFF448AFF), Color(0xFF2962FF)];
        break;
      case 'turquoise':
        gradient = const [Color(0xFF00BFA5), Color(0xFF00897B)];
        break;
      case 'green':
        gradient = const [Color(0xFF7CB342), Color(0xFF579E2B)];
        break;
      case 'orange':
        gradient = const [Color(0xFFFF6D00), Color(0xFFE65100)];
        break;
      case 'red':
        gradient = const [Color(0xFFFF5252), Color(0xFFD32F2F)];
        break;
      case 'gray':
        gradient = const [Color(0xFFBDBDBD), Color(0xFF757575)];
        break;
      case 'purple':
      default:
        gradient = const [Color(0xFF7C4DFF), Color(0xFF651FFF)];
        break;
    }

    return GestureDetector(
      onTap: () => _onTapItem(list.id!, true, () {
        HapticFeedback.selectionClick();
        Navigator.push(
          context,
          _smoothRoute(ListDetailScreen(listId: list.id, listName: list.name)),
        ).then((_) {
          context.read<ListProvider>().loadLists();
          context.read<LinkProvider>().loadUncategorizedLinks();
        });
      }),
      onLongPress: () {
        HapticFeedback.mediumImpact();
        _showListOptions(context, list);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gradient,
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: gradient[0].withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Decorative circle
            Positioned(
              top: -20,
              right: -20,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
            ),
            Positioned(
              bottom: -10,
              left: -10,
              child: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.05),
                ),
              ),
            ),
            // Content
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Icon
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      _getIconData(list.icon),
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  // Name & count
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        list.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$linkCount ${settings.tr('links')}',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      if (list.isPublic)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Row(
                            children: [
                              Icon(
                                Icons.public,
                                size: 12,
                                color: Colors.white.withValues(alpha: 0.7),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Herkese açık',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.7),
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            if (_isSelectionMode)
              Positioned(
                top: 8,
                right: 8,
                child: Checkbox(
                  value: _selectedListIds.contains(list.id),
                  onChanged: (val) => _onTapItem(list.id!, true, () {}),
                  activeColor: Colors.white,
                  checkColor: gradient[0],
                  side: const BorderSide(color: Colors.white, width: 2),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ─── ANIMATED FAB ───────────────────────────────────────

  Widget _buildAnimatedFab(ThemeData theme) {
    final settings = context.watch<SettingsProvider>();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // Mini FABs
        if (_fabOpen) ...[
          _buildMiniFab(
            icon: Icons.link_rounded,
            label: settings.tr('addLink'),
            onTap: () {
              _toggleFab();
              _showAddLinkDialog(context);
            },
            theme: theme,
          ),
          const SizedBox(height: 8),
          _buildMiniFab(
            icon: Icons.create_new_folder_rounded,
            label: settings.tr('addList'),
            onTap: () {
              _toggleFab();
              _showAddListDialog(context);
            },
            theme: theme,
          ),
          const SizedBox(height: 8),
          _buildMiniFab(
            icon: Icons.download_rounded,
            label: settings.tr('importList'),
            onTap: () {
              _toggleFab();
              _showImportCodeDialog(context);
            },
            theme: theme,
          ),
          const SizedBox(height: 12),
        ],
        // Main FAB
        FloatingActionButton(
          onPressed: _toggleFab,
          child: AnimatedBuilder(
            animation: _fabController,
            builder: (context, child) {
              return Transform.rotate(
                angle: _fabController.value * (math.pi / 4),
                child: const Icon(
                  Icons.add_rounded,
                  size: 32,
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMiniFab({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required ThemeData theme,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary,
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: theme.colorScheme.primary.withValues(alpha: 0.3),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: (theme.textTheme.bodySmall?.fontSize ?? 12.0) * 1.1,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 8),
          FloatingActionButton.small(
            heroTag: label,
            onPressed: onTap,
            child: Icon(icon, size: 20),
          ),
        ],
      ),
    );
  }

  // ─── SHIMMER LOADING ────────────────────────────────────

  Widget _buildShimmerLoading(ThemeData theme) {
    final baseColor = theme.colorScheme.surface;
    final highlightColor = theme.colorScheme.primary.withValues(alpha: 0.06);

    return Shimmer.fromColors(
      baseColor: baseColor,
      highlightColor: highlightColor,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title placeholder
            Container(
              width: 120,
              height: 24,
              margin: const EdgeInsets.only(left: 4, bottom: 16),
              decoration: BoxDecoration(
                color: baseColor,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            // Grid placeholders
            Row(
              children: [
                Expanded(child: _shimmerCard(baseColor)),
                const SizedBox(width: 12),
                Expanded(child: _shimmerCard(baseColor)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _shimmerCard(baseColor)),
                const SizedBox(width: 12),
                Expanded(child: _shimmerCard(baseColor)),
              ],
            ),
            const SizedBox(height: 28),
            // Section title
            Container(
              width: 100,
              height: 24,
              margin: const EdgeInsets.only(left: 4, bottom: 12),
              decoration: BoxDecoration(
                color: baseColor,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            // List item placeholders
            _shimmerListItem(baseColor),
            const SizedBox(height: 8),
            _shimmerListItem(baseColor),
            const SizedBox(height: 8),
            _shimmerListItem(baseColor),
          ],
        ),
      ),
    );
  }

  Widget _shimmerCard(Color color) {
    return Container(
      height: 130,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
      ),
    );
  }

  Widget _shimmerListItem(Color color) {
    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
      ),
    );
  }

  // ─── EMPTY STATE ────────────────────────────────────────

  Widget _buildEmptyState(SettingsProvider settings, ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.colorScheme.primary.withValues(alpha: 0.08),
              ),
              child: Icon(
                Icons.bookmark_add_rounded,
                size: 56,
                color: theme.colorScheme.primary.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              settings.tr('noLists'),
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              settings.tr('createFirstList'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── ACTIONS ────────────────────────────────────────────

  Future<void> _openLink(
    BuildContext context,
    LinkModel link,
    SettingsProvider settings,
  ) async {
    final url = Uri.parse(link.url);
    if (settings.settings.browserMode == BrowserMode.external) {
      if (await canLaunchUrl(url))
        await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      if (await canLaunchUrl(url))
        await launchUrl(url, mode: LaunchMode.inAppBrowserView);
    }
  }

  void _editLink(BuildContext context, LinkModel link) {
    showDialog(
      context: context,
      builder: (context) => AddLinkDialog(linkToEdit: link),
    ).then((_) {
      context.read<LinkProvider>().loadUncategorizedLinks();
    });
  }

  void _deleteLink(
    BuildContext context,
    LinkModel link,
    SettingsProvider settings,
  ) {
    context.read<LinkProvider>().deleteLink(link.id!);
    context.read<LinkProvider>().loadUncategorizedLinks();
    context.read<ListProvider>().loadLists();
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(settings.tr('linkDeleted'))));
  }

  void _showAddLinkDialog(BuildContext context) {
    showDialog(context: context, builder: (context) => AddLinkDialog()).then((
      _,
    ) {
      context.read<ListProvider>().loadLists();
      context.read<LinkProvider>().loadUncategorizedLinks();
    });
  }

  void _showAddListDialog(BuildContext context) {
    showDialog(context: context, builder: (context) => AddListDialog()).then((
      _,
    ) {
      context.read<ListProvider>().loadLists();
    });
  }

  void _showImportCodeDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => const ImportCodeDialog(),
    );
  }

  void _showListOptions(BuildContext context, ListModel list) {
    final settings = context.read<SettingsProvider>();

    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.edit_rounded),
                title: Text(settings.tr('edit')),
                onTap: () {
                  Navigator.pop(context);
                  _showEditListDialog(context, list);
                },
              ),
              ListTile(
                leading: Icon(
                  Icons.share_rounded,
                  color: Theme.of(context).colorScheme.primary,
                ),
                title: const Text('Paylaş'),
                onTap: () {
                  Navigator.pop(context);
                  ShareHelper.handleShareList(context, list);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_rounded, color: Colors.red),
                title: Text(
                  settings.tr('delete'),
                  style: const TextStyle(color: Colors.red),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _confirmDeleteList(context, list);
                },
              ),
            ],
          ),
        ),
      ),
    );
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
                ).colorScheme.onSurface.withValues(alpha: 0.5),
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

  // ─── HELPERS ────────────────────────────────────────────

  Route _smoothRoute(Widget page) {
    return PageRouteBuilder(
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, animation, __, child) {
        return FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: SlideTransition(
            position: Tween(begin: const Offset(0.03, 0), end: Offset.zero)
                .animate(
                  CurvedAnimation(parent: animation, curve: Curves.easeOut),
                ),
            child: child,
          ),
        );
      },
      transitionDuration: const Duration(milliseconds: 280),
    );
  }

  IconData _getIconData(String? iconName) {
    switch (iconName) {
      case 'work':
        return Icons.work_rounded;
      case 'shopping':
        return Icons.shopping_cart_rounded;
      case 'music':
        return Icons.music_note_rounded;
      case 'video':
        return Icons.video_library_rounded;
      case 'article':
        return Icons.article_rounded;
      case 'code':
        return Icons.code_rounded;
      case 'education':
        return Icons.school_rounded;
      case 'travel':
        return Icons.flight_rounded;
      case 'food':
        return Icons.restaurant_rounded;
      case 'sports':
        return Icons.sports_rounded;
      case 'health':
        return Icons.health_and_safety_rounded;
      case 'finance':
        return Icons.attach_money_rounded;
      default:
        return Icons.folder_rounded;
    }
  }
}
