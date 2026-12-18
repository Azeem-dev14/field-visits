import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/visit.dart';

/// Keeps visits on the phone so they survive an app restart.
///
/// The whole list is stored as one JSON string. That is plenty for a day's
/// worth of visits; a real app with a long history would use SQLite instead.
class VisitStore {
  VisitStore(this._prefs);

  static const _key = 'visits.v1';
  final SharedPreferences _prefs;

  List<Visit> loadAll() {
    final raw = _prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return [
        for (final item in list) Visit.fromJson(item as Map<String, dynamic>),
      ];
    } on FormatException {
      // Corrupt data should not brick the app; start empty.
      return [];
    }
  }

  Future<void> saveAll(List<Visit> visits) async {
    final encoded = jsonEncode([for (final v in visits) v.toJson()]);
    await _prefs.setString(_key, encoded);
  }
}
