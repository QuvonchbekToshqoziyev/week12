import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/favourites_db.dart';
import '../data/people_api.dart';
import '../data/settings_store.dart';
import 'people_state.dart';

export 'people_state.dart';

class PeopleCubit extends Cubit<PeopleState> {
  PeopleCubit(this._api, this._settings, [this._cache])
      : super(const PeopleLoading());

  final PeopleApi _api;
  final SettingsStore _settings;
  final FavouritesDb? _cache;

  Future<void> load({String? seed}) async {
    final activeSeed = seed ?? _settings.seed;
    if (seed != null) {
      await _settings.setSeed(seed);
    }
    emit(const PeopleLoading());
    try {
      final page = await _api.getPeople(
        seed: activeSeed,
        results: _settings.pageSize,
        nats: _settings.nationalities,
      );
      await _cache?.saveCache(page.people);
      if (isClosed) return;
      emit(PeopleLoaded(page.people, seed: page.seed, page: page.page));
    } on ApiException catch (e) {
      final cached = await _cache?.loadCache() ?? const [];
      if (isClosed) return;
      if (cached.isNotEmpty) {
        emit(
          PeopleLoaded(
            cached,
            seed: activeSeed,
            page: 1,
            isOffline: true,
          ),
        );
      } else {
        emit(PeopleError(e.message));
      }
    }
  }

  Future<void> refresh() async {
    final newSeed = DateTime.now().millisecondsSinceEpoch.toString();
    await _settings.setSeed(newSeed);
    await load(seed: newSeed);
  }

  Future<void> loadMore() async {
    final current = state;
    if (current is! PeopleLoaded || current.loadingMore || current.isOffline) {
      return;
    }
    emit(
      PeopleLoaded(
        current.people,
        seed: current.seed,
        page: current.page,
        loadingMore: true,
      ),
    );
    try {
      final next = await _api.getPeople(
        seed: current.seed,
        page: current.page + 1,
        results: _settings.pageSize,
        nats: _settings.nationalities,
      );
      final combined = [...current.people, ...next.people];
      await _cache?.saveCache(combined);
      if (isClosed) return;
      emit(
        PeopleLoaded(
          combined,
          seed: current.seed,
          page: next.page,
        ),
      );
    } on ApiException {
      if (!isClosed) {
        emit(
          PeopleLoaded(
            current.people,
            seed: current.seed,
            page: current.page,
          ),
        );
      }
    }
  }
}
