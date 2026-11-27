import '../models/movement_type.dart';
import '../models/page_result.dart';
import '../models/watch.dart';
import '../models/watch_query.dart';

/// Абстрактный интерфейс репозитория наручных часов.
abstract interface class WatchRepository {
  Future<PageResult<Watch>> find(WatchQuery query);
  Future<Watch?> findById(int id);
  Future<List<Watch>> findByManufactureId(int manufactureId);
  Future<List<MovementType>> getMovementTypes();
  Future<Watch> create(Watch watch);
  Future<Watch> update(Watch watch);
  Future<void> softDelete(int id);
  Future<void> hardDelete(int id);
  Future<void> restore(int id);
  Future<int> deleteMany(List<int> ids);

  /// Вспомогательный флаг для демонстрации состояния ошибки (Error state).
  void setSimulateNextError(bool value);
}
