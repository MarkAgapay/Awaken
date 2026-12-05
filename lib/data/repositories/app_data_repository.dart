import '../models/app_snapshot.dart';

/// Persistence contract separating business logic from storage mechanics.
///
/// Future cloud synchronization can wrap or implement this interface without
/// changing the progression service or UI layer.
abstract class AppDataRepository {
  Future<AppSnapshot> loadSnapshot();
  Future<void> saveSnapshot(AppSnapshot snapshot);
}
