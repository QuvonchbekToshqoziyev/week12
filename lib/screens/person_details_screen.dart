import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/favourites_cubit.dart';
import '../data/people_api.dart';
import '../models/person.dart';
import '../widgets/note_dialog.dart';

class PersonDetailsScreen extends StatefulWidget {
  const PersonDetailsScreen({super.key, required this.person});

  final Person person;

  @override
  State<PersonDetailsScreen> createState() => _PersonDetailsScreenState();
}

class _PersonDetailsScreenState extends State<PersonDetailsScreen> {
  bool _posting = false;
  int? _postedId;

  String _formatDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<void> _postToDummyJson() async {
    setState(() => _posting = true);
    try {
      final id = await context.read<PeopleApi>().postFavourite(widget.person);
      if (!mounted) return;
      setState(() {
        _postedId = id;
        _posting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Posted to dummyjson.com — returned id: $id')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _posting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('POST failed: ${e.message}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final person = widget.person;
    return Scaffold(
      appBar: AppBar(
        title: Text(person.fullName),
        actions: [
          BlocBuilder<FavouritesCubit, FavouritesState>(
            builder: (context, favState) {
              final isFav = favState is FavouritesLoaded &&
                  favState.uuids.contains(person.uuid);
              return IconButton(
                tooltip: isFav ? 'Remove from favourites' : 'Add to favourites',
                icon: Icon(
                  isFav ? Icons.star : Icons.star_border,
                  color: isFav ? Colors.amber : null,
                ),
                onPressed: () =>
                    context.read<FavouritesCubit>().toggle(person),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.network(
                person.picture,
                width: 160,
                height: 160,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  width: 160,
                  height: 160,
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: const Icon(Icons.person, size: 72),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            person.fullName,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 4),
          Text(
            'Nationality: ${person.nat}',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 20),
          _DetailRow(
            icon: Icons.email_outlined,
            label: 'Email',
            value: person.email,
          ),
          _DetailRow(
            icon: Icons.phone_outlined,
            label: 'Phone',
            value: person.phone,
          ),
          _DetailRow(
            icon: Icons.location_on_outlined,
            label: 'Address',
            value: '${person.city}, ${person.country} (${person.postcode})',
          ),
          _DetailRow(
            icon: Icons.cake_outlined,
            label: 'Birthday',
            value: '${_formatDate(person.birthday)} (Age ${person.age})',
          ),
          _DetailRow(
            icon: Icons.explore_outlined,
            label: 'Coordinates',
            value:
                '${person.latitude.toStringAsFixed(4)}, ${person.longitude.toStringAsFixed(4)}',
          ),
          if (person.idValue != null)
            _DetailRow(
              icon: Icons.badge_outlined,
              label: 'ID',
              value: person.idValue!,
            ),
          BlocBuilder<FavouritesCubit, FavouritesState>(
            builder: (context, favState) {
              if (favState is! FavouritesLoaded ||
                  !favState.uuids.contains(person.uuid)) {
                return const SizedBox.shrink();
              }
              final savedPerson = favState.people
                  .where((p) => p.uuid == person.uuid)
                  .firstOrNull;
              final currentNote = savedPerson?.note ?? person.note;
              return Card(
                margin: const EdgeInsets.only(top: 12),
                child: ListTile(
                  leading: const Icon(Icons.sticky_note_2_outlined),
                  title: const Text('Favourite note'),
                  subtitle: Text(
                    currentNote != null && currentNote.isNotEmpty
                        ? currentNote
                        : 'Tap edit to add a note',
                  ),
                  trailing: IconButton(
                    tooltip: 'Edit note',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () async {
                      final note = await showNoteDialog(
                        context,
                        initialNote: currentNote,
                      );
                      if (note != null && context.mounted) {
                        await context
                            .read<FavouritesCubit>()
                            .updateNote(person.uuid, note);
                      }
                    },
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _posting ? null : _postToDummyJson,
            icon: _posting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.cloud_upload_outlined),
            label: Text(
              _postedId == null
                  ? 'POST to dummyjson.com'
                  : 'Posted to dummyjson (id: $_postedId)',
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(value),
    );
  }
}
