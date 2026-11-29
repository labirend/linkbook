import 'dart:async';
import 'package:flutter/material.dart';
import '../../data/models/link_model.dart';
import '../services/linkbox_service.dart';
import '../services/local_database_service.dart';

class LinkProvider extends ChangeNotifier {
  final LinkboxService _service = LinkboxService();
  final LocalDatabaseService _localDb = LocalDatabaseService();

  bool useLocalDatabase = true;

  List<LinkModel> _links = [];
  List<LinkModel> _searchResults = [];
  List<LinkModel> _trashLinks = [];
  Set<String> _selectedIds = {};
  bool _isSelectionMode = false;
  bool _isLoading = false;
  String _searchQuery = '';

  List<LinkModel> get links => _links;
  List<LinkModel> get searchResults => _searchResults;
  List<LinkModel> get trashLinks => _trashLinks;
  Set<String> get selectedIds => _selectedIds;
  bool get isSelectionMode => _isSelectionMode;
  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;

  int get selectedCount => _selectedIds.length;
  bool isSelected(String id) => _selectedIds.contains(id);

  List<LinkModel> _uncategorizedLinks = [];
  List<LinkModel> get uncategorizedLinks => _uncategorizedLinks;

  void _setLoading(bool value) {
    if (_isLoading != value) {
      _isLoading = value;
      notifyListeners();
    }
  }

  void setUseLocalDatabase(bool value) {
    useLocalDatabase = value;
    notifyListeners();
  }

  Future<void> loadLinks({String? listId}) async {
    _setLoading(true);
    try {
      if (useLocalDatabase) {
        _links = await _localDb.getLinksForList(listId);
        if (listId == null) {
          _uncategorizedLinks = _links;
        }
      } else {
        _links = await _service.getLinksForList(listId);
        if (listId == null) {
          _uncategorizedLinks = _links;
        }
      }
    } catch (e) {
      debugPrint("Error loading links: $e");
    }
    _setLoading(false);
    notifyListeners();
  }

  Future<void> loadAllLinks(List<String> listIds) async {
    _setLoading(true);
    final idsToFetch = [null, ...listIds];
    final combinedLinks = <LinkModel>[];

    if (useLocalDatabase) {
      for (final id in idsToFetch) {
        combinedLinks.addAll(await _localDb.getLinksForList(id));
      }
    } else {
      for (final id in idsToFetch) {
        try {
          combinedLinks.addAll(await _service.getLinksForList(id));
        } catch (e) {
          debugPrint("Error loading links for $id: $e");
        }
      }
    }

    combinedLinks.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _links = List.from(combinedLinks);
    _setLoading(false);
    notifyListeners();
  }

  Future<void> loadTrash() async {
    _setLoading(true);
    try {
      if (useLocalDatabase) {
        _trashLinks = await _localDb.getDeletedLinks();
      } else {
        _trashLinks = await _service.getDeletedLinks();
      }
    } catch (e) {
      debugPrint("Error loading trash: $e");
    }
    _setLoading(false);
    notifyListeners();
  }

  Future<void> search(String query) async {
    _searchQuery = query;
    if (query.isEmpty) {
      _searchResults = [];
      notifyListeners();
      return;
    }

    final lowerQuery = query.toLowerCase();
    _searchResults = _links.where((link) {
      return link.title.toLowerCase().contains(lowerQuery) ||
          link.url.toLowerCase().contains(lowerQuery);
    }).toList();

    notifyListeners();
  }

  void clearSearch() {
    _searchQuery = '';
    _searchResults = [];
    notifyListeners();
  }

  Future<String> addLink(LinkModel link) async {
    if (useLocalDatabase) {
      return await _localDb.addLink(link);
    } else {
      return await _service.addLink(link);
    }
  }

  Future<void> updateLink(LinkModel link) async {
    if (useLocalDatabase) {
      await _localDb.updateLink(link);
    } else {
      await _service.updateLink(link);
    }
  }

  Future<void> deleteLink(String id) async {
    if (useLocalDatabase) {
      await _localDb.softDeleteLink(id);
    } else {
      await _service.deleteLink(id);
    }
    _selectedIds.remove(id);
    if (_selectedIds.isEmpty) _isSelectionMode = false;
  }

  Future<void> restoreLink(String id) async {
    if (useLocalDatabase) {
      await _localDb.restoreLink(id);
    } else {
      await _service.restoreLink(id);
    }
  }

  Future<void> permanentDeleteLink(String id) async {
    if (useLocalDatabase) {
      await _localDb.deleteLink(id);
    } else {
      await _service.permanentDeleteLink(id);
    }
  }

  Future<void> cleanupOldTrash() async {
    final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
    final oldLinks = _trashLinks.where(
      (l) => l.deletedAt != null && l.deletedAt!.isBefore(thirtyDaysAgo),
    );

    for (final l in oldLinks) {
      if (l.id != null) {
        if (useLocalDatabase) {
          await _localDb.deleteLink(l.id!);
        } else {
          // 30 günü geçen çöp kaydı: sunucu da periyodik purge yapıyor,
          // burada istemci tarafında kalıcı silme.
          await _service.permanentDeleteLink(l.id!);
        }
      }
    }
  }

  // Selection mode
  void toggleSelectionMode() {
    _isSelectionMode = !_isSelectionMode;
    if (!_isSelectionMode) {
      _selectedIds.clear();
    }
    notifyListeners();
  }

  void toggleSelection(String id) {
    if (_selectedIds.contains(id)) {
      _selectedIds.remove(id);
    } else {
      _selectedIds.add(id);
    }

    if (_selectedIds.isEmpty) {
      _isSelectionMode = false;
    }
    notifyListeners();
  }

  void selectAll() {
    _selectedIds = _links.map((l) => l.id!).toSet();
    notifyListeners();
  }

  void deselectAll() {
    _selectedIds.clear();
    notifyListeners();
  }

  void exitSelectionMode() {
    _isSelectionMode = false;
    _selectedIds.clear();
    notifyListeners();
  }

  // Bulk operations
  Future<void> deleteSelected() async {
    for (final id in _selectedIds) {
      try {
        if (useLocalDatabase) {
          await _localDb.softDeleteLink(id);
        } else {
          await _service.deleteLink(id);
        }
      } catch (e) {
        debugPrint(e.toString());
      }
    }
    exitSelectionMode();
  }

  Future<void> moveSelectedToList(String? listId) async {
    for (final id in _selectedIds) {
      try {
        final link = _links.firstWhere((l) => l.id == id);
        if (useLocalDatabase) {
          await _localDb.updateLink(link.copyWith(listId: listId));
        } else {
          await _service.updateLink(link.copyWith(listId: listId));
        }
      } catch (e) {
        debugPrint(e.toString());
      }
    }
    exitSelectionMode();
  }

  Future<void> loadUncategorizedLinks() async {
    if (useLocalDatabase) {
      _uncategorizedLinks = await _localDb.getLinksForList(null);
      _isLoading = false;
      notifyListeners();
    } else {
      try {
        _uncategorizedLinks = await _service.getUncategorizedLinks();
      } catch (e) {
        debugPrint("Error loading uncategorized links: $e");
      }
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearAll() {
    _links.clear();
    _uncategorizedLinks.clear();
    _trashLinks.clear();
    _searchResults.clear();
    _selectedIds.clear();
    _isSelectionMode = false;
    _searchQuery = '';
    notifyListeners();
  }

  @override
  void dispose() {
    super.dispose();
  }
}
