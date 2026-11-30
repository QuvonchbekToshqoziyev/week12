import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/people_cubit.dart';
import '../cubit/settings_cubit.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _availableNats = ['au', 'br', 'de', 'dk', 'es', 'fr', 'gb', 'nl', 'us'];
  static const _pageSizes = [10, 20, 50];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: BlocBuilder<SettingsCubit, Settings>(
        builder: (context, settings) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SwitchListTile(
                title: const Text('Dark mode'),
                subtitle: const Text('Use dark appearance'),
                value: settings.darkMode,
                onChanged: (value) =>
                    context.read<SettingsCubit>().setDarkMode(value),
              ),
              const Divider(height: 24),
              Text(
                'People per page',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final size in _pageSizes)
                    ChoiceChip(
                      label: Text('$size'),
                      selected: settings.pageSize == size,
                      onSelected: (_) =>
                          context.read<SettingsCubit>().setPageSize(size),
                    ),
                ],
              ),
              const Divider(height: 24),
              Text(
                'Nationalities (empty = all)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final nat in _availableNats)
                    FilterChip(
                      label: Text(nat.toUpperCase()),
                      selected: settings.nationalities.contains(nat),
                      onSelected: (_) =>
                          context.read<SettingsCubit>().toggleNationality(nat),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: () async {
                  final hadDefaultListPrefs =
                      settings.pageSize == 20 && settings.nationalities.isEmpty;
                  await context.read<SettingsCubit>().reset();
                  if (hadDefaultListPrefs && context.mounted) {
                    await context.read<PeopleCubit>().load();
                  }
                },
                icon: const Icon(Icons.restore),
                label: const Text('Reset settings'),
              ),
            ],
          );
        },
      ),
    );
  }
}
