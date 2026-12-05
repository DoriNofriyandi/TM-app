// Penyimpanan lokal DN Maps via SharedPreferences (daftar = string JSON).
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// Penyimpanan semua data aplikasi. Kunci-kunci di bawah dipakai bersama
/// layar & engine lain, jadi jangan diubah sembarangan.
class AppStore {
  const AppStore();

  static const String keySettings = 'app_settings';
  static const String keyFavorites = 'favorites';
  static const String keyHistory = 'history';
  static const String keyProfiles = 'profiles';
  static const String keySchedules = 'schedules';
  static const String keyRouteHistory = 'route_history';
  static const String keyWidgetFavorite = 'widget_favorite';

  /// Semua kunci yang dikelola store ini.
  /// (Revisi 3: kunci 'pin_hash' dihapus bersama fitur Kunci PIN;
  /// Revisi 5: kunci 'theme' dihapus bersama pemilih tema;
  /// nilai lama yang tersimpan di HP tidak lagi dibaca.)
  static const List<String> allKeys = [
    keySettings,
    keyFavorites,
    keyHistory,
    keyProfiles,
    keySchedules,
    keyRouteHistory,
    keyWidgetFavorite,
  ];

  /// Batas riwayat yang disimpan.
  static const int maxHistoryEntries = 50;

  // -- Pengaturan ----------------------------------------------------------

  Future<AppSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(keySettings);
    if (raw == null) return AppSettings.defaults();
    try {
      return AppSettings.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } on FormatException {
      return AppSettings.defaults();
    }
  }

  Future<void> saveSettings(AppSettings s) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keySettings, jsonEncode(s.toJson()));
  }

  // -- Bantuan daftar ------------------------------------------------------

  Future<List<T>> _loadList<T>(
    String key,
    T Function(Map<String, dynamic> json) fromJson,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null) return <T>[];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => fromJson(e as Map<String, dynamic>))
          .toList();
    } on FormatException {
      return <T>[];
    }
  }

  Future<void> _saveList<T>(
    String key,
    List<T> list,
    Map<String, dynamic> Function(T item) toJson,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      key,
      jsonEncode(list.map(toJson).toList()),
    );
  }

  // -- Favorit -------------------------------------------------------------

  Future<List<Favorite>> loadFavorites() =>
      _loadList(keyFavorites, Favorite.fromJson);

  Future<void> addFavorite(Favorite f) async {
    final list = await loadFavorites();
    list.removeWhere((e) => e.id == f.id);
    list.add(f);
    await _saveList(keyFavorites, list, (e) => e.toJson());
  }

  Future<void> removeFavorite(String id) async {
    final list = await loadFavorites();
    list.removeWhere((e) => e.id == id);
    await _saveList(keyFavorites, list, (e) => e.toJson());
  }

  // -- Riwayat -------------------------------------------------------------

  Future<List<HistoryEntry>> loadHistory() =>
      _loadList(keyHistory, HistoryEntry.fromJson);

  /// Tambah entri di urutan teratas, maksimal 50 entri.
  Future<void> addHistory(HistoryEntry e) async {
    final list = await loadHistory();
    list.insert(0, e);
    final trimmed = list.length > maxHistoryEntries
        ? list.sublist(0, maxHistoryEntries)
        : list;
    await _saveList(keyHistory, trimmed, (e) => e.toJson());
  }

  Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(keyHistory);
  }

  // -- Profil lokasi -------------------------------------------------------

  Future<List<LocationProfile>> loadProfiles() =>
      _loadList(keyProfiles, LocationProfile.fromJson);

  Future<void> saveProfiles(List<LocationProfile> list) async {
    await _saveList(keyProfiles, list, (e) => e.toJson());
  }

  Future<void> addProfile(LocationProfile p) async {
    final list = await loadProfiles();
    list.removeWhere((e) => e.id == p.id);
    list.add(p);
    await saveProfiles(list);
  }

  Future<void> removeProfile(String id) async {
    final list = await loadProfiles();
    list.removeWhere((e) => e.id == id);
    await saveProfiles(list);
  }

  // -- Riwayat rute --------------------------------------------------------

  Future<List<SavedRoute>> loadRouteHistory() =>
      _loadList(keyRouteHistory, SavedRoute.fromJson);

  /// Tambah rute di urutan teratas, maksimal 50 entri.
  Future<void> addRouteHistory(SavedRoute r) async {
    final list = await loadRouteHistory();
    list.removeWhere((e) => e.id == r.id);
    list.insert(0, r);
    final trimmed = list.length > maxHistoryEntries
        ? list.sublist(0, maxHistoryEntries)
        : list;
    await _saveList(keyRouteHistory, trimmed, (e) => e.toJson());
  }

  Future<void> removeRouteHistory(String id) async {
    final list = await loadRouteHistory();
    list.removeWhere((e) => e.id == id);
    await _saveList(keyRouteHistory, list, (e) => e.toJson());
  }

  // -- Jadwal --------------------------------------------------------------

  Future<List<ScheduleEntry>> loadSchedules() =>
      _loadList(keySchedules, ScheduleEntry.fromJson);

  Future<void> saveSchedules(List<ScheduleEntry> list) async {
    await _saveList(keySchedules, list, (e) => e.toJson());
  }

  // -- Widget & tema -------------------------------------------------------

  Future<String?> loadWidgetFavorite() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(keyWidgetFavorite);
  }

  Future<void> saveWidgetFavorite(String json) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyWidgetFavorite, json);
  }

  // -- Bersihkan semua -----------------------------------------------------

  /// Hapus semua kunci yang dikelola store ini.
  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in allKeys) {
      await prefs.remove(key);
    }
  }
}
