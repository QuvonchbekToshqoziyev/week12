import 'package:flutter/foundation.dart';

class Settings {
  const Settings({
    required this.darkMode,
    required this.pageSize,
    required this.nationalities,
  });

  final bool darkMode;
  final int pageSize;
  final List<String> nationalities;

  Settings copyWith({
    bool? darkMode,
    int? pageSize,
    List<String>? nationalities,
  }) {
    return Settings(
      darkMode: darkMode ?? this.darkMode,
      pageSize: pageSize ?? this.pageSize,
      nationalities: nationalities ?? this.nationalities,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Settings &&
          darkMode == other.darkMode &&
          pageSize == other.pageSize &&
          listEquals(nationalities, other.nationalities);

  @override
  int get hashCode =>
      Object.hash(darkMode, pageSize, Object.hashAll(nationalities));
}
