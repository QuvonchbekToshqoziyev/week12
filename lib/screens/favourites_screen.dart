import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/favourites_cubit.dart';
import '../cubit/settings_cubit.dart';
import '../models/person.dart';
import '../widgets/note_dialog.dart';
import '../widgets/person_tile.dart';
import 'person_details_screen.dart';

class FavouritesScreen extends StatefulWidget {
  const FavouritesScreen({super.key});

  @override
  State<FavouritesScreen> createState() => _FavouritesScreenState();
}

class _FavouritesScreenState extends State<FavouritesScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final state = context.read<FavouritesCubit>().state;
    if (state is FavouritesLoaded && state.query.isNotEmpty) {
      _searchController.text = state.query;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _applySearch(String query) {
    _searchController.text = query;
    _searchController.selection = TextSelection.fromPosition(
      TextPosition(offset: query.length),
    );
    context.read<FavouritesCubit>().search(query);
  }

  Future<void> _editNote(Person person) async {
    final result = await showNoteDialog(context, initialNote: person.note);
    if (result != null && mounted) {
      await context.read<FavouritesCubit>().updateNote(person.uuid, result);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: BlocBuilder<FavouritesCubit, FavouritesState>(
          builder: (context, state) {
            final count = state is FavouritesLoaded ? state.totalCount : 0;
            return Text('Favourites ($count)');
          },
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by first or last name',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _searchController,
                  builder: (_, value, _) => value.text.isEmpty
                      ? const SizedBox.shrink()
                      : IconButton(
                          tooltip: 'Clear search',
                          onPressed: () => _applySearch(''),
                          icon: const Icon(Icons.close),
                        ),
                ),
                border: const OutlineInputBorder(),
              ),
              onChanged: (value) =>
                  context.read<FavouritesCubit>().search(value),
              onSubmitted: (value) async {
                await context.read<SettingsCubit>().addRecentSearch(value);
                if (context.mounted) {
                  await context.read<FavouritesCubit>().search(value);
                }
              },
            ),
          ),
          BlocBuilder<SettingsCubit, Settings>(
            builder: (context, settings) {
              if (settings.recentSearches.isEmpty) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Recent searches',
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: () => context
                              .read<SettingsCubit>()
                              .clearRecentSearches(),
                          child: const Text('Clear'),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final term in settings.recentSearches)
                          ActionChip(
                            label: Text(term),
                            onPressed: () => _applySearch(term),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                  ],
                ),
              );
            },
          ),
          Expanded(
            child: BlocBuilder<FavouritesCubit, FavouritesState>(
              builder: (context, state) {
                if (state is FavouritesLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                final loaded = state as FavouritesLoaded;
                if (loaded.totalCount == 0) {
                  return const Center(
                    child: Text('No favourites yet. Tap ★ on any person.'),
                  );
                }

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                      child: Card(
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Saved: ${loaded.totalCount} · Avg age: '
                                '${loaded.stats.averageAge?.toStringAsFixed(1) ?? '-'}',
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              if (loaded.stats.byNat.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: [
                                    for (final entry
                                        in loaded.stats.byNat.entries)
                                      Chip(
                                        visualDensity: VisualDensity.compact,
                                        label: Text(
                                          '${entry.key}: ${entry.value}',
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: loaded.people.isEmpty
                          ? const Center(
                              child: Text('No favourites match your search.'),
                            )
                          : ListView.builder(
                              itemCount: loaded.people.length,
                              itemBuilder: (context, index) {
                                final person = loaded.people[index];
                                return Dismissible(
                                  key: ValueKey(person.uuid),
                                  direction: DismissDirection.endToStart,
                                  background: Container(
                                    color: Theme.of(context).colorScheme.error,
                                    alignment: Alignment.centerRight,
                                    padding: const EdgeInsets.only(right: 20),
                                    child: Icon(
                                      Icons.delete,
                                      color:
                                          Theme.of(context).colorScheme.onError,
                                    ),
                                  ),
                                  onDismissed: (_) => context
                                      .read<FavouritesCubit>()
                                      .remove(person.uuid),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      PersonTile(
                                        person: person,
                                        onTap: () => Navigator.of(context).push(
                                          MaterialPageRoute<void>(
                                            builder: (_) => PersonDetailsScreen(
                                              person: person,
                                            ),
                                          ),
                                        ),
                                        trailing: IconButton(
                                          tooltip: 'Edit note',
                                          icon: Icon(
                                            person.note != null &&
                                                    person.note!.isNotEmpty
                                                ? Icons.sticky_note_2
                                                : Icons.note_add_outlined,
                                          ),
                                          onPressed: () => _editNote(person),
                                        ),
                                      ),
                                      if (person.note != null &&
                                          person.note!.isNotEmpty)
                                        Padding(
                                          padding: const EdgeInsets.fromLTRB(
                                            72,
                                            0,
                                            16,
                                            8,
                                          ),
                                          child: Align(
                                            alignment: Alignment.centerLeft,
                                            child: Text(
                                              'Note: ${person.note}',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
