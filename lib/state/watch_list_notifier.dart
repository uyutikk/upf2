import 'package:flutter/foundation.dart';
import '../models/manufacture.dart';
import '../models/movement_type.dart';
import '../models/watch.dart';
import '../models/watch_query.dart';
import '../repositories/manufacture_repository.dart';
import '../repositories/watch_repository.dart';
import 'list_state.dart';

/// Управление состоянием каталога наручных часов (ChangeNotifier + Provider).
class WatchListNotifier extends ChangeNotifier {
  final WatchRepository _watchRepository;
  final ManufactureRepository _manufactureRepository;

  WatchListNotifier(this._watchRepository, this._manufactureRepository);

  WatchQuery _query = const WatchQuery();
  ListState<Watch> _state = const ListLoading();
  final Set<int> _selected = {};

  List<MovementType> _movements = const [];
  List<Manufacture> _manufactures = const [];
  bool _initialized = false;
  bool _disposed = false;

  WatchQuery get query => _query;
  ListState<Watch> get state => _state;
  Set<int> get selected => Set.unmodifiable(_selected);
  bool get hasSelection => _selected.isNotEmpty;
  List<MovementType> get movements => List.unmodifiable(_movements);
  List<Manufacture> get manufactures => List.unmodifiable(_manufactures);

  String manufactureNameOf(int manufactureId) {
    for (final m in _manufactures) {
      if (m.id == manufactureId) return m.name;
    }
    return 'Мануфактура #$manufactureId';
  }

  String movementNameOf(int movementId) {
    for (final mv in _movements) {
      if (mv.id == movementId) return mv.name;
    }
    return 'Механизм #$movementId';
  }

  Future<void> _ensureReferenceData() async {
    if (_movements.isEmpty) {
      _movements = await _watchRepository.getMovementTypes();
    }
    _manufactures = await _manufactureRepository.findAllActive();
  }

  /// Синхронизирует состояние с параметрами URL (вызывается из экрана при смене адреса).
  Future<void> syncFromUrl(WatchQuery next, {bool simulateError = false}) async {
    if (_initialized && next == _query && !simulateError && _state is ListLoaded<Watch>) {
      return;
    }
    _initialized = true;
    _query = next;
    _selected.clear();
    if (simulateError) {
      _watchRepository.setSimulateNextError(true);
    }
    await load();
  }

  Future<void> load() async {
    _state = const ListLoading();
    _safeNotify();
    try {
      await _ensureReferenceData();
      final page = await _watchRepository.find(_query);
      _state = ListLoaded(page);
    } catch (e) {
      _state = ListFailed('Не удалось загрузить каталог часов: $e');
    }
    _safeNotify();
  }

  Future<void> simulateErrorAndReload() async {
    _watchRepository.setSimulateNextError(true);
    await load();
  }

  void toggleSelection(int id) {
    if (_selected.contains(id)) {
      _selected.remove(id);
    } else {
      _selected.add(id);
    }
    _safeNotify();
  }

  void clearSelection() {
    if (_selected.isEmpty) return;
    _selected.clear();
    _safeNotify();
  }

  Future<int> deleteSelected() async {
    final deletedCount = await _watchRepository.deleteMany(_selected.toList());
    _selected.clear();
    await load();
    return deletedCount;
  }

  Future<void> softDelete(int id) async {
    await _watchRepository.softDelete(id);
    _selected.remove(id);
    await load();
  }

  Future<void> hardDelete(int id) async {
    await _watchRepository.hardDelete(id);
    _selected.remove(id);
    await load();
  }

  Future<void> restore(int id) async {
    await _watchRepository.restore(id);
    await load();
  }

  Future<Watch?> loadById(int id) async {
    await _ensureReferenceData();
    return _watchRepository.findById(id);
  }

  Future<List<Watch>> loadByManufactureId(int manufactureId) async {
    await _ensureReferenceData();
    return _watchRepository.findByManufactureId(manufactureId);
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
