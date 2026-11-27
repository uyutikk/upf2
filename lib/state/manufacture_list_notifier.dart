import 'package:flutter/foundation.dart';
import '../models/manufacture.dart';
import '../models/manufacture_query.dart';
import '../repositories/manufacture_repository.dart';
import 'list_state.dart';

/// Управление состоянием списка часовых мануфактур (ChangeNotifier + Provider).
class ManufactureListNotifier extends ChangeNotifier {
  final ManufactureRepository _repository;

  ManufactureListNotifier(this._repository);

  ManufactureQuery _query = const ManufactureQuery();
  ListState<Manufacture> _state = const ListLoading();
  final Set<int> _selected = {};
  List<String> _countries = const [];
  bool _initialized = false;
  bool _disposed = false;

  ManufactureQuery get query => _query;
  ListState<Manufacture> get state => _state;
  Set<int> get selected => Set.unmodifiable(_selected);
  bool get hasSelection => _selected.isNotEmpty;
  List<String> get countries => List.unmodifiable(_countries);

  Future<void> syncFromUrl(
    ManufactureQuery next, {
    bool simulateError = false,
  }) async {
    if (_initialized &&
        next == _query &&
        !simulateError &&
        _state is ListLoaded<Manufacture>) {
      return;
    }
    _initialized = true;
    _query = next;
    _selected.clear();
    if (simulateError) {
      _repository.setSimulateNextError(true);
    }
    await load();
  }

  Future<void> load() async {
    _state = const ListLoading();
    _safeNotify();
    try {
      _countries = await _repository.getCountries();
      final page = await _repository.find(_query);
      _state = ListLoaded(page);
    } catch (e) {
      _state = ListFailed('Не удалось загрузить список мануфактур: $e');
    }
    _safeNotify();
  }

  Future<void> simulateErrorAndReload() async {
    _repository.setSimulateNextError(true);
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
    final deletedCount = await _repository.deleteMany(_selected.toList());
    _selected.clear();
    await load();
    return deletedCount;
  }

  Future<void> softDelete(int id) async {
    await _repository.softDelete(id);
    _selected.remove(id);
    await load();
  }

  Future<void> hardDelete(int id) async {
    await _repository.hardDelete(id);
    _selected.remove(id);
    await load();
  }

  Future<void> restore(int id) async {
    await _repository.restore(id);
    await load();
  }

  Future<Manufacture?> loadById(int id) => _repository.findById(id);

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
