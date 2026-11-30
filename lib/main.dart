import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'cubit/people_cubit.dart';
import 'data/people_api.dart';
import 'screens/people_screen.dart';

void main() {
  runApp(const PeopleBookApp());
}

class PeopleBookApp extends StatelessWidget {
  const PeopleBookApp({super.key, this.api});

  final PeopleApi? api;

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider<PeopleApi>(
      create: (_) => api ?? PeopleApi(),
      child: BlocProvider(
        create: (context) => PeopleCubit(context.read<PeopleApi>())..load(),
        child: const MaterialApp(
          title: 'People Book',
          home: PeopleScreen(),
        ),
      ),
    );
  }
}
