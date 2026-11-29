import 'dart:async';
import 'package:flutter/material.dart';
import '../services/linkbox_service.dart';
import '../services/local_database_service.dart';
import '../data/models/list_model.dart';

class ListProvider extends ChangeNotifier {
  final LinkboxService _service = LinkboxService();
  final LocalDatabaseService _localDb = LocalDatabaseService();

  bool useLocalDatabase = true;

  List<ListModel> _lists = [];
  Map<String?, int> _linkCounts = {};
  bool _isLoading = false;

  Timer? _pollTimer;

  List<ListModel> get lists => _lists;
  Map<String?, int> get linkCounts => _linkCounts;
  bool get isLoading => _isLoading;

  int getLinkCount(String? listId) {
    if (!useLocalDatabase) {
      // API modunda sayaç sunucudan (`link_count`) gelir.
      try {
        return _lists.firstWhere((l) => l.id == listId).linkCount;
      } catch (_) {
        return 0;
      }
    }
    return _linkCounts[listId] ?? 0;
  }

  Future<void> loadLists() async {
    if (_isLoading) return;

    _isLoading = true;
    notifyListeners();

    if (useLocalDatabase) {
      await _loadLocalLists();
    } else {
      await _loadApiLists();
    }
  }

  Future<void> _loadLocalLists() async {
    _stopPolling();

    try {
      _lists = await _localDb.getAllLists();
      await _loadLocalLinkCounts();
    } catch (e) {
      // Yerel depolama kullanılamıyorsa (ör. test) boş liste ile devam et.
      debugPrint("Error loading local lists: $e");
      _lists = [];
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> _loadApiLists() async {
    try {
      _lists = await _service.getUserLists();
      _startPolling();
    } catch (e) {
      debugPrint("Error loading lists: $e");
    }
    _isLoading = false;
    notifyListeners();
  }

  /// API modunda arka planda periyodik yenileme (paylaşılan listeler için).
  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 60), (_) async {
      try {
        final fresh = await _service.getUserLists();
        if (!_sameLists(fresh, _lists)) {
          _lists = fresh;
          notifyListeners();
        }
      } catch (e) {
        debugPrint("Polling error: $e");
      }
    });
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  bool _sameLists(List<ListModel> a, List<ListModel> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id ||
          a[i].name != b[i].name ||
          a[i].shareMode != b[i].shareMode ||
          a[i].linkCount != b[i].linkCount) {
        return false;
      }
    }
    return true;
  }

  Future<void> _loadLocalLinkCounts() async {
    try {
      _linkCounts = await _localDb.getLinkCounts();
    } catch (e) {
      debugPrint("Error loading local link counts: $e");
    }
  }

  Future<String> addList(ListModel list) async {
    if (useLocalDatabase) {
      return await _localDb.addList(list);
    } else {
      return await _service.addList(list);
    }
  }

  Future<void> updateList(ListModel list) async {
    if (useLocalDatabase) {
      await _localDb.updateList(list);
    } else {
      await _service.updateList(list);
    }
  }

  Future<void> deleteList(String id) async {
    if (useLocalDatabase) {
      await _localDb.deleteList(id);
    } else {
      await _service.deleteList(id);
    }
  }

  ListModel? getListById(String id) {
    try {
      return _lists.firstWhere((list) => list.id == id);
    } catch (e) {
      return null;
    }
  }

  void switchToApi() {
    useLocalDatabase = false;
    loadLists();
  }

  void switchToLocal() {
    useLocalDatabase = true;
    loadLists();
  }

  /// Geriye uyumluluk: eski ad "Firestore" idi.
  void switchToFirestore() => switchToApi();

  void clearAll() {
    _stopPolling();
    _lists.clear();
    _linkCounts.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    _stopPolling();
    super.dispose();
  }
}
