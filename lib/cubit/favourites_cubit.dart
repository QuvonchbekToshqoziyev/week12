import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/favourites_db.dart';
import '../models/person.dart';
import 'favourites_state.dart';

export 'favourites_state.dart';

class FavouritesCubit extends Cubit<FavouritesState> {
  FavouritesCubit(this._db) : super(const FavouritesLoading());

  final FavouritesDb _db;
  String _query = '';

  Future<void> load() async {
    final allPeople = await _db.all();
    final filtered = _query.trim().isEmpty
        ? allPeople
        : await _db.search(_query);
    final total = await _db.count();
    final stats = await _db.stats();
    if (isClosed) return;
    emit(
      FavouritesLoaded(
        people: filtered,
        uuids: allPeople.map((p) => p.uuid).toSet(),
        totalCount: total,
        stats: stats,
        query: _query,
      ),
    );
  }

  Future<void> toggle(Person person) async {
    if (await _db.isFavourite(person.uuid)) {
      await _db.remove(person.uuid);
    } else {
      await _db.add(person);
    }
    await load();
  }

  Future<void> remove(String uuid) async {
    await _db.remove(uuid);
    await load();
  }

  Future<void> search(String query) async {
    _query = query;
    await load();
  }

  Future<void> updateNote(String uuid, String? note) async {
    final trimmed = note?.trim();
    await _db.updateNote(uuid, trimmed == null || trimmed.isEmpty ? null : trimmed);
    await load();
  }
}
