import 'package:shared_preferences/shared_preferences.dart';

class SettingsStore {
  SettingsStore(this._prefs);

  final SharedPreferences _prefs;

  static const _kDarkMode = 'dark_mode';
  static const _kPageSize = 'page_size';
  static const _kNationalities = 'nationalities';
  static const _kSeed = 'seed';
  static const _kRecentSearches = 'recent_searches';

  bool get darkMode => _prefs.getBool(_kDarkMode) ?? false;
  Future<void> setDarkMode(bool value) => _prefs.setBool(_kDarkMode, value);

  int get pageSize => _prefs.getInt(_kPageSize) ?? 20;
  Future<void> setPageSize(int value) => _prefs.setInt(_kPageSize, value);

  List<String> get nationalities =>
      _prefs.getStringList(_kNationalities) ?? const [];
  Future<void> setNationalities(List<String> value) =>
      _prefs.setStringList(_kNationalities, value);

  String get seed {
    final saved = _prefs.getString(_kSeed);
    if (saved != null && saved.isNotEmpty) return saved;
    final generated = DateTime.now().millisecondsSinceEpoch.toString();
    _prefs.setString(_kSeed, generated);
    return generated;
  }

  Future<void> setSeed(String value) => _prefs.setString(_kSeed, value);

  List<String> get recentSearches =>
      _prefs.getStringList(_kRecentSearches) ?? const [];

  Future<void> addRecentSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    final updated = [
      trimmed,
      ...recentSearches.where((item) => item != trimmed),
    ].take(5).toList();
    await _prefs.setStringList(_kRecentSearches, updated);
  }

  Future<void> clearRecentSearches() => _prefs.remove(_kRecentSearches);

  Future<void> reset() async {
    await _prefs.remove(_kDarkMode);
    await _prefs.remove(_kPageSize);
    await _prefs.remove(_kNationalities);
    await _prefs.remove(_kSeed);
  }
}
