import '../datasources/local_storage_datasource.dart';
import '../models/app_snapshot.dart';
import 'app_data_repository.dart';

/// Offline-first local repository implementation.
class LocalAppDataRepository implements AppDataRepository {
  LocalAppDataRepository({LocalStorageDataSource? dataSource})
      : _dataSource = dataSource ?? LocalStorageDataSource();

  final LocalStorageDataSource _dataSource;

  @override
  Future<AppSnapshot> loadSnapshot() async {
    final existing = await _dataSource.readSnapshot();
    if (existing != null) {
      return existing;
    }
    final fresh = AppSnapshot.initial();
    await _dataSource.writeSnapshot(fresh);
    return fresh;
  }

  @override
  Future<void> saveSnapshot(AppSnapshot snapshot) async {
    await _dataSource.writeSnapshot(snapshot);
  }
}
