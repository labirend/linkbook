import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/models/list_model.dart';
import '../../services/linkbox_service.dart';

class ShareListDialog extends StatefulWidget {
  final ListModel list;

  const ShareListDialog({super.key, required this.list});

  @override
  State<ShareListDialog> createState() => _ShareListDialogState();
}

class _ShareListDialogState extends State<ShareListDialog> with SingleTickerProviderStateMixin {
  final LinkboxService _service = LinkboxService();
  final _emailController = TextEditingController();
  late TabController _tabController;
  
  bool _isLoading = true;
  List<({String userId, String email})> _sharedUsers = [];
  /// Token yalnızca oluşturulurken bir kez gelir; sunucu hash'ini saklar.
  String? _shareToken;
  bool _isPublic = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _shareToken = widget.list.shareToken;
    _isPublic = widget.list.isPublic;
    _loadSharedUsers();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _loadSharedUsers() async {
    setState(() => _isLoading = true);
    try {
      if (widget.list.id != null) {
        final users = await _service.getSharedUsers(widget.list.id!);
        setState(() => _sharedUsers = users);
      }
    } catch (e) {
      debugPrint("Error loading shared users: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _generateLink() async {
    setState(() => _isLoading = true);
    try {
      final token = await _service.generateShareToken(widget.list.id!);
      setState(() {
        _shareToken = token;
        _isPublic = true;
      });
    } catch (e) {
      debugPrint("Error generating share token: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _removeLink() async {
    setState(() => _isLoading = true);
    try {
      await _service.removeShareToken(widget.list.id!);
      setState(() {
        _shareToken = null;
        _isPublic = false;
      });
    } catch (e) {
      debugPrint("Error removing share token: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _copyLink() {
    if (_shareToken == null) return;
    Clipboard.setData(ClipboardData(text: _shareToken!));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Paylaşım kodu kopyalandı!')),
    );
  }

  Future<void> _shareWithUser() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) return;

    setState(() => _isLoading = true);
    try {
      await _service.shareList(widget.list.id!, email);
      _emailController.clear();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().contains('user_not_found')
              ? 'Bu e-posta ile kayıtlı kullanıcı yok'
              : 'Paylaşım başarısız oldu')),
        );
      }
    }
    await _loadSharedUsers();
  }

  Future<void> _removeUser(String userId) async {
    setState(() => _isLoading = true);
    await _service.removeSharedUser(widget.list.id!, userId);
    await _loadSharedUsers();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 500, maxWidth: 400),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              child: Row(
                children: [
                  Icon(Icons.share, color: theme.colorScheme.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Listeyi Paylaş',
                      style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Tab Bar
            TabBar(
              controller: _tabController,
              tabs: const [
                Tab(text: 'Paylaşım Kodu'),
                Tab(text: 'Belirli Kişiler'),
              ],
            ),

            // Tab Views
            Flexible(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildPublicLinkTab(theme),
                  _buildSpecificPeopleTab(theme),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPublicLinkTab(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Explanation
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.public, color: theme.colorScheme.primary, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Bu kodu kullanarak herkes bu listeyi kendi hesabına kopyalayabilir.',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          if (_isPublic && _shareToken != null) ...[
            // Active link
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: theme.colorScheme.primary.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.link, color: Colors.green, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _shareToken!,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2.0,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Action buttons
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _copyLink,
                    icon: const Icon(Icons.copy, size: 18),
                    label: const Text('Kopyala'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isLoading ? null : _removeLink,
                    icon: const Icon(Icons.link_off, size: 18, color: Colors.red),
                    label: const Text('Kaldır', style: TextStyle(color: Colors.red)),
                  ),
                ),
              ],
            ),
          ] else ...[
            // Create link
            Center(
              child: _isLoading
                  ? const CircularProgressIndicator()
                  : FilledButton.icon(
                      onPressed: _generateLink,
                      icon: const Icon(Icons.vpn_key),
                      label: const Text('Paylaşım Kodu Oluştur'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                      ),
                    ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSpecificPeopleTab(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Email input
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _emailController,
                  decoration: InputDecoration(
                    labelText: 'Arkadaşının E-postası',
                    hintText: 'ornek@gmail.com',
                    prefixIcon: const Icon(Icons.email_outlined, size: 20),
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  keyboardType: TextInputType.emailAddress,
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                icon: const Icon(Icons.person_add, size: 20),
                onPressed: _isLoading ? null : _shareWithUser,
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Shared users list
          Text(
            'Paylaşılan Kişiler',
            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),

          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _sharedUsers.isEmpty
                    ? Center(
                        child: Text(
                          'Henüz kimseyle paylaşılmadı.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                          ),
                        ),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        itemCount: _sharedUsers.length,
                        itemBuilder: (context, index) {
                          final user = _sharedUsers[index];
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              radius: 16,
                              backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
                              child: Icon(Icons.person, size: 16, color: theme.colorScheme.primary),
                            ),
                            title: Text(user.email.isNotEmpty ? user.email : user.userId,
                                style: theme.textTheme.bodyMedium),
                            trailing: IconButton(
                              icon: const Icon(Icons.remove_circle, color: Colors.red, size: 20),
                              onPressed: () => _removeUser(user.userId),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
