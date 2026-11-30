import '../data/favourites_db.dart';
import '../models/person.dart';

sealed class FavouritesState {
  const FavouritesState();
}

final class FavouritesLoading extends FavouritesState {
  const FavouritesLoading();
}

final class FavouritesLoaded extends FavouritesState {
  const FavouritesLoaded({
    required this.people,
    required this.uuids,
    required this.totalCount,
    required this.stats,
    this.query = '',
  });

  final List<Person> people;
  final Set<String> uuids;
  final int totalCount;
  final FavouritesStats stats;
  final String query;
}
