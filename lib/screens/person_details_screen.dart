import 'package:flutter/material.dart';

import '../models/person.dart';

class PersonDetailsScreen extends StatelessWidget {
  const PersonDetailsScreen({super.key, required this.person});

  final Person person;

  String _formatDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(person.fullName)),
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
          _DetailRow(icon: Icons.email_outlined, label: 'Email', value: person.email),
          _DetailRow(icon: Icons.phone_outlined, label: 'Phone', value: person.phone),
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
