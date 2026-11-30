import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/favourites_cubit.dart';
import '../cubit/people_cubit.dart';
import '../widgets/person_tile.dart';
import 'favourites_screen.dart';
import 'person_details_screen.dart';
import 'settings_screen.dart';

class PeopleScreen extends StatelessWidget {
  const PeopleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('People'),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const FavouritesScreen(),
              ),
            ),
            icon: const Icon(Icons.star_outline),
            label: const Text('Favourites'),
          ),
          IconButton(
            tooltip: 'Settings',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const SettingsScreen(),
              ),
            ),
            icon: const Icon(Icons.settings),
          ),
        ],
      ),
      body: BlocBuilder<PeopleCubit, PeopleState>(
        builder: (context, state) => switch (state) {
          PeopleLoading() => const Center(child: CircularProgressIndicator()),
          PeopleError(:final message) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(message, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => context.read<PeopleCubit>().load(),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          PeopleLoaded(:final people, :final loadingMore, :final isOffline) =>
            Column(
              children: [
                if (isOffline)
                  MaterialBanner(
                    content: const Text('Offline — showing cached people'),
                    leading: const Icon(Icons.cloud_off),
                    actions: [
                      TextButton(
                        onPressed: () => context.read<PeopleCubit>().load(),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                Expanded(
                  child: BlocBuilder<FavouritesCubit, FavouritesState>(
                    builder: (context, favState) {
                      final favUuids = favState is FavouritesLoaded
                          ? favState.uuids
                          : const <String>{};
                      return RefreshIndicator(
                        onRefresh: () => context.read<PeopleCubit>().refresh(),
                        child: ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          itemCount: people.length + (isOffline ? 0 : 1),
                          itemBuilder: (context, index) {
                            if (index == people.length) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                  horizontal: 24,
                                ),
                                child: Center(
                                  child: loadingMore
                                      ? const CircularProgressIndicator()
                                      : OutlinedButton(
                                          onPressed: () => context
                                              .read<PeopleCubit>()
                                              .loadMore(),
                                          child: Text(
                                            'Load more (${people.length} shown)',
                                          ),
                                        ),
                                ),
                              );
                            }
                            final person = people[index];
                            final isFav = favUuids.contains(person.uuid);
                            return PersonTile(
                              person: person,
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      PersonDetailsScreen(person: person),
                                ),
                              ),
                              trailing: IconButton(
                                tooltip: isFav
                                    ? 'Remove from favourites'
                                    : 'Add to favourites',
                                icon: Icon(
                                  isFav ? Icons.star : Icons.star_border,
                                  color: isFav ? Colors.amber : null,
                                ),
                                onPressed: () => context
                                    .read<FavouritesCubit>()
                                    .toggle(person),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
        },
      ),
    );
  }
}
