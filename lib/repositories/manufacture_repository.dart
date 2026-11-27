import '../models/manufacture.dart';
import '../models/manufacture_query.dart';
import '../models/page_result.dart';

/// Абстрактный интерфейс репозитория часовых мануфактур.
abstract interface class ManufactureRepository {
  Future<PageResult<Manufacture>> find(ManufactureQuery query);
  Future<List<Manufacture>> findAllActive();
  Future<Manufacture?> findById(int id);
  Future<List<String>> getCountries();
  Future<Manufacture> create(Manufacture manufacture);
  Future<Manufacture> update(Manufacture manufacture);
  Future<void> softDelete(int id);
  Future<void> hardDelete(int id);
  Future<void> restore(int id);
  Future<int> deleteMany(List<int> ids);
  void setSimulateNextError(bool value);
}
