import 'package:flutter/foundation.dart';
import '../../domain/models/classification_result.dart';
import '../../domain/repositories/classification_repository.dart';

/// Provider managing the history screen state.
///
/// Semua dependensi disuntikkan via constructor (Dependency Inversion Principle).
/// Menerima error sebagai `Failure` dari repository, tanpa try-catch di UI layer.
class HistoryProvider extends ChangeNotifier {
  final ClassificationRepository _repository;

  HistoryProvider({required this._repository});

  List<ClassificationResult> _items = [];
  bool _isLoading = false;
  bool _hasLoaded = false;
  bool _isDisposed = false;
  bool _isDeleting = false;
  int _loadGeneration = 0;
  String _activeFilter = 'all';
  String? _errorMessage;
  bool _isSelectionMode = false;
  final Set<int> _selectedIds = <int>{};

  // ─── Getters ──────────────────────────────────────────────

  List<ClassificationResult> get items => List.unmodifiable(_items);
  bool get isLoading => _isLoading;
  String get activeFilter => _activeFilter;
  String? get errorMessage => _errorMessage;
  bool get isSelectionMode => _isSelectionMode;
  Set<int> get selectedIds => Set.unmodifiable(_selectedIds);
  int get selectedCount => _selectedIds.length;

  void _safeNotifyListeners() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  bool isSelected(int? id) => id != null && _selectedIds.contains(id);

  /// Apakah seluruh item pada filter aktif yang memiliki ID sudah dipilih.
  bool get isAllFilteredSelected {
    final selectableIds = filteredItems.map((e) => e.id).whereType<int>().toList();
    if (selectableIds.isEmpty) return false;
    return selectableIds.every(_selectedIds.contains);
  }

  /// Items filtered by freshness status.
  List<ClassificationResult> get filteredItems {
    if (_activeFilter == 'all') return List.unmodifiable(_items);
    return _items.where((item) => item.result == _activeFilter).toList();
  }

  /// Count of each status for filter chips.
  int countByResult(String result) =>
      _items.where((i) => i.result == result).length;

  // ─── Actions ──────────────────────────────────────────────

  /// Load all history from the database.
  Future<void> loadHistory({bool showLoading = false}) async {
    if (_isDisposed) return;
    final generation = ++_loadGeneration;
    _errorMessage = null;
    if (showLoading || !_hasLoaded) {
      _isLoading = true;
      _safeNotifyListeners();
    }

    final outcome = await _repository.getAll();
    if (_isDisposed || generation != _loadGeneration) return;

    if (outcome.failure != null) {
      _errorMessage = outcome.failure!.message;
    } else {
      _hasLoaded = true;
      _items = List<ClassificationResult>.from(outcome.results);
      final validIds = _items.map((e) => e.id).whereType<int>().toSet();
      _selectedIds.removeWhere((id) => !validIds.contains(id));
      if (_items.isEmpty) {
        _isSelectionMode = false;
      }
    }

    _isLoading = false;
    _safeNotifyListeners();
  }

  /// Delete a single item by id.
  Future<void> deleteItem(int id) async {
    if (_isDeleting || _isDisposed) return;
    _isDeleting = true;
    _errorMessage = null;
    _loadGeneration++;
    try {
      final failure = await _repository.delete(id);
      if (_isDisposed) return;
      if (failure != null) {
        _errorMessage = failure.message;
      } else {
        _items.removeWhere((i) => i.id == id);
        _selectedIds.remove(id);
        if (_items.isEmpty) {
          _isSelectionMode = false;
        }
      }
      _safeNotifyListeners();
    } finally {
      _isDeleting = false;
    }
  }

  /// Delete all history.
  Future<void> deleteAll() async {
    if (_isDeleting || _isDisposed) return;
    _isDeleting = true;
    _errorMessage = null;
    _loadGeneration++;
    try {
      final failure = await _repository.deleteAll();
      if (_isDisposed) return;
      if (failure != null) {
        _errorMessage = failure.message;
      } else {
        _items = [];
        _selectedIds.clear();
        _isSelectionMode = false;
      }
      _safeNotifyListeners();
    } finally {
      _isDeleting = false;
    }
  }

  // ─── Selection Actions ────────────────────────────────────

  /// Aktifkan mode pilih banyak, opsional langsung menandai [initialId].
  void enterSelectionMode({int? initialId}) {
    _isSelectionMode = true;
    if (initialId != null) {
      _selectedIds.add(initialId);
    }
    _safeNotifyListeners();
  }

  /// Keluar dari mode pilih banyak dan bersihkan pilihan.
  void exitSelectionMode() {
    if (!_isSelectionMode && _selectedIds.isEmpty) return;
    _isSelectionMode = false;
    _selectedIds.clear();
    _safeNotifyListeners();
  }

  /// Toggle status terpilih untuk satu item ber-ID [id].
  void toggleSelection(int id) {
    if (!_isSelectionMode) {
      _isSelectionMode = true;
    }
    if (_selectedIds.contains(id)) {
      _selectedIds.remove(id);
    } else {
      _selectedIds.add(id);
    }
    _safeNotifyListeners();
  }

  /// Pilih atau batalkan seluruh item yang terlihat pada filter aktif.
  void toggleSelectAllFiltered() {
    final visibleIds = filteredItems.map((e) => e.id).whereType<int>().toList();
    if (visibleIds.isEmpty) return;

    if (!_isSelectionMode) {
      _isSelectionMode = true;
    }

    if (visibleIds.every(_selectedIds.contains)) {
      _selectedIds.removeAll(visibleIds);
    } else {
      _selectedIds.addAll(visibleIds);
    }
    _safeNotifyListeners();
  }

  /// Hapus seluruh item yang dipilih dan kembalikan jumlah item yang terhapus.
  Future<int> deleteSelected() async {
    if (_isDeleting || _isDisposed) return 0;
    final targetIds = _selectedIds.toList();
    if (targetIds.isEmpty) return 0;

    _isDeleting = true;
    _errorMessage = null;
    _loadGeneration++;
    try {
      var deletedCount = 0;
      for (final id in targetIds) {
        final failure = await _repository.delete(id);
        if (_isDisposed) return deletedCount;
        if (failure != null) {
          _errorMessage = failure.message;
          continue;
        }
        _items.removeWhere((item) => item.id == id);
        _selectedIds.remove(id);
        deletedCount++;
      }

      if (_selectedIds.isEmpty || _items.isEmpty) {
        _isSelectionMode = false;
      }
      _safeNotifyListeners();
      return deletedCount;
    } finally {
      _isDeleting = false;
    }
  }

  /// Set the active filter.
  void setFilter(String filter) {
    if (_activeFilter == filter) return;
    _activeFilter = filter;
    _safeNotifyListeners();
  }

  /// Reset filter back to all.
  void resetFilters() {
    if (_activeFilter == 'all') return;
    _activeFilter = 'all';
    _safeNotifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
