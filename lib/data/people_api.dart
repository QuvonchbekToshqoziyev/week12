import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/people_page.dart';
import '../models/person.dart';

class ApiException implements Exception {
  const ApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

class PeopleApi {
  PeopleApi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const _host = 'randomuser.me';
  static const _fields = 'name,location,email,login,dob,phone,id,picture,nat';

  Future<PeoplePage> getPeople({
    required String seed,
    int page = 1,
    int results = 20,
    List<String> nats = const [],
  }) async {
    final uri = Uri.https(_host, '/api/1.4/', {
      'seed': seed,
      'page': '$page',
      'results': '$results',
      'inc': _fields,
      if (nats.isNotEmpty) 'nat': nats.join(','),
    });
    try {
      return PeoplePage.fromJson(await _get(uri));
    } on FormatException {
      throw const ApiException('Could not parse server data.');
    } on TypeError {
      throw const ApiException('Server returned unexpected field types.');
    }
  }

  Future<int> postFavourite(Person person) async {
    final uri = Uri.https('dummyjson.com', '/users/add');
    try {
      final response = await _client
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'firstName': person.firstName,
              'lastName': person.lastName,
              'age': person.age,
              'email': person.email,
            }),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200 && response.statusCode != 201) {
        throw ApiException('Server answered with status ${response.statusCode}.');
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic> || decoded['id'] is! int) {
        throw const ApiException('Unexpected response format from dummyjson.');
      }
      return decoded['id'] as int;
    } on TimeoutException {
      throw const ApiException('Request timed out. Please try again.');
    } on http.ClientException {
      throw const ApiException('Network error. Check your internet connection.');
    } on FormatException {
      throw const ApiException('Could not read the server response.');
    }
  }

  Future<Map<String, dynamic>> _get(Uri uri) async {
    try {
      final response = await _client
          .get(uri)
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) {
        throw ApiException('Server answered with status ${response.statusCode}.');
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const ApiException('Unexpected response format from server.');
      }
      if (decoded['error'] case final String message) {
        throw ApiException(message);
      }
      return decoded;
    } on TimeoutException {
      throw const ApiException('Request timed out. Please try again.');
    } on http.ClientException {
      throw const ApiException('Network error. Check your internet connection.');
    } on FormatException {
      throw const ApiException('Could not read the server response.');
    }
  }
}
