import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/settings_store.dart';
import 'settings_state.dart';

export 'settings_state.dart';

class SettingsCubit extends Cubit<Settings> {
  SettingsCubit(this._store) : super(_fromStore(_store));

  final SettingsStore _store;

  static Settings _fromStore(SettingsStore store) => Settings(
        darkMode: store.darkMode,
        pageSize: store.pageSize,
        nationalities: List.unmodifiable(store.nationalities),
        recentSearches: List.unmodifiable(store.recentSearches),
      );

  Future<void> setDarkMode(bool value) async {
    await _store.setDarkMode(value);
    if (!isClosed) emit(state.copyWith(darkMode: value));
  }

  Future<void> setPageSize(int value) async {
    await _store.setPageSize(value);
    if (!isClosed) emit(state.copyWith(pageSize: value));
  }

  Future<void> toggleNationality(String code) async {
    final normalized = code.toLowerCase();
    final updated = List<String>.from(state.nationalities);
    if (updated.contains(normalized)) {
      updated.remove(normalized);
    } else {
      updated.add(normalized);
      updated.sort();
    }
    await _store.setNationalities(updated);
    if (!isClosed) {
      emit(state.copyWith(nationalities: List.unmodifiable(updated)));
    }
  }

  Future<void> addRecentSearch(String query) async {
    await _store.addRecentSearch(query);
    if (!isClosed) {
      emit(
        state.copyWith(
          recentSearches: List.unmodifiable(_store.recentSearches),
        ),
      );
    }
  }

  Future<void> clearRecentSearches() async {
    await _store.clearRecentSearches();
    if (!isClosed) {
      emit(state.copyWith(recentSearches: const []));
    }
  }

  Future<void> reset() async {
    await _store.reset();
    if (!isClosed) emit(_fromStore(_store));
  }
}
