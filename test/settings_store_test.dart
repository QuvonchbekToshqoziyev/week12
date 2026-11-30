import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:week12/data/settings_store.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('empty store returns default settings and generates a persistent seed', () async {
    final prefs = await SharedPreferences.getInstance();
    final store = SettingsStore(prefs);

    expect(store.darkMode, isFalse);
    expect(store.pageSize, 20);
    expect(store.nationalities, isEmpty);

    final firstSeed = store.seed;
    expect(firstSeed, isNotEmpty);
    expect(store.seed, firstSeed);
  });

  test('saved settings persist across a second SettingsStore instance', () async {
    final prefs1 = await SharedPreferences.getInstance();
    final store1 = SettingsStore(prefs1);

    await store1.setDarkMode(true);
    await store1.setPageSize(50);
    await store1.setNationalities(['us', 'gb']);
    await store1.setSeed('custom-seed');

    final prefs2 = await SharedPreferences.getInstance();
    final store2 = SettingsStore(prefs2);

    expect(store2.darkMode, isTrue);
    expect(store2.pageSize, 50);
    expect(store2.nationalities, ['us', 'gb']);
    expect(store2.seed, 'custom-seed');
  });

  test('reset removes all stored settings back to defaults', () async {
    final prefs = await SharedPreferences.getInstance();
    final store = SettingsStore(prefs);

    await store.setDarkMode(true);
    await store.setPageSize(10);
    await store.setNationalities(['fr']);
    await store.setSeed('abc');

    await store.reset();

    expect(store.darkMode, isFalse);
    expect(store.pageSize, 20);
    expect(store.nationalities, isEmpty);
    expect(store.seed, isNot('abc'));
  });

  test('recentSearches keeps last 5 newest-first without duplicates', () async {
    final prefs = await SharedPreferences.getInstance();
    final store = SettingsStore(prefs);

    for (final term in ['a', 'b', 'c', 'd', 'e', 'f', 'b']) {
      await store.addRecentSearch(term);
    }

    expect(store.recentSearches, ['b', 'f', 'e', 'd', 'c']);
  });
}
