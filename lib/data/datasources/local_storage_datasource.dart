import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_snapshot.dart';

/// Local key-value JSON storage backed by SharedPreferences.
///
/// Writes a backup copy before replacing the primary key to minimize risk
/// of accidental XP loss if an interrupted write ever occurs.
class LocalStorageDataSource {
  static const String _primaryKey = 'project_awakening_snapshot_v1';
  static const String _backupKey = 'project_awakening_snapshot_v1_backup';

  SharedPreferences? _prefs;

  Future<SharedPreferences> _getPrefs() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  Future<AppSnapshot?> readSnapshot() async {
    final prefs = await _getPrefs();
    final primaryRaw = prefs.getString(_primaryKey);
    final parsedPrimary = _tryParse(primaryRaw);
    if (parsedPrimary != null) {
      return parsedPrimary;
    }

    // Fallback to backup snapshot if primary is absent or unreadable.
    final backupRaw = prefs.getString(_backupKey);
    return _tryParse(backupRaw);
  }

  Future<void> writeSnapshot(AppSnapshot snapshot) async {
    final prefs = await _getPrefs();
    final encoded = jsonEncode(snapshot.toJson());
    final previous = prefs.getString(_primaryKey);
    if (previous != null && previous.isNotEmpty) {
      await prefs.setString(_backupKey, previous);
    }
    await prefs.setString(_primaryKey, encoded);
  }

  AppSnapshot? _tryParse(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return AppSnapshot.fromJson(decoded);
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
