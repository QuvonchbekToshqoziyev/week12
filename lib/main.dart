import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'cubit/favourites_cubit.dart';
import 'cubit/people_cubit.dart';
import 'cubit/settings_cubit.dart';
import 'data/favourites_db.dart';
import 'data/people_api.dart';
import 'data/settings_store.dart';
import 'screens/people_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final favouritesDb = await FavouritesDb.open();
  runApp(
    PeopleBookApp(
      settings: SettingsStore(prefs),
      favouritesDb: favouritesDb,
    ),
  );
}

class PeopleBookApp extends StatelessWidget {
  const PeopleBookApp({
    super.key,
    required this.settings,
    required this.favouritesDb,
    this.api,
  });

  final SettingsStore settings;
  final FavouritesDb favouritesDb;
  final PeopleApi? api;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<PeopleApi>(create: (_) => api ?? PeopleApi()),
        RepositoryProvider<SettingsStore>.value(value: settings),
        RepositoryProvider<FavouritesDb>.value(value: favouritesDb),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (context) => SettingsCubit(context.read<SettingsStore>()),
          ),
          BlocProvider(
            create: (context) => PeopleCubit(
              context.read<PeopleApi>(),
              context.read<SettingsStore>(),
              context.read<FavouritesDb>(),
            )..load(),
          ),
          BlocProvider(
            create: (context) =>
                FavouritesCubit(context.read<FavouritesDb>())..load(),
          ),
        ],
        child: BlocListener<SettingsCubit, Settings>(
          listenWhen: (prev, curr) =>
              prev.pageSize != curr.pageSize ||
              !listEquals(prev.nationalities, curr.nationalities),
          listener: (context, _) => context.read<PeopleCubit>().load(),
          child: BlocBuilder<SettingsCubit, Settings>(
            builder: (context, settingsState) => MaterialApp(
              title: 'People Book',
              theme: ThemeData.light(useMaterial3: true),
              darkTheme: ThemeData.dark(useMaterial3: true),
              themeMode:
                  settingsState.darkMode ? ThemeMode.dark : ThemeMode.light,
              home: const PeopleScreen(),
            ),
          ),
        ),
      ),
    );
  }
}
