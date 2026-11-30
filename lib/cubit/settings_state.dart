import 'package:flutter/foundation.dart';

class Settings {
  const Settings({
    required this.darkMode,
    required this.pageSize,
    required this.nationalities,
    this.recentSearches = const [],
  });

  final bool darkMode;
  final int pageSize;
  final List<String> nationalities;
  final List<String> recentSearches;

  Settings copyWith({
    bool? darkMode,
    int? pageSize,
    List<String>? nationalities,
    List<String>? recentSearches,
  }) {
    return Settings(
      darkMode: darkMode ?? this.darkMode,
      pageSize: pageSize ?? this.pageSize,
      nationalities: nationalities ?? this.nationalities,
      recentSearches: recentSearches ?? this.recentSearches,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Settings &&
          darkMode == other.darkMode &&
          pageSize == other.pageSize &&
          listEquals(nationalities, other.nationalities) &&
          listEquals(recentSearches, other.recentSearches);

  @override
  int get hashCode => Object.hash(
        darkMode,
        pageSize,
        Object.hashAll(nationalities),
        Object.hashAll(recentSearches),
      );
}
