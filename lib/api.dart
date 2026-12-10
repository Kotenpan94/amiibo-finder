import 'dart:convert';

import 'package:http/http.dart' as http;

/// One amiibo figure or card, as returned by AmiiboAPI.
class Amiibo {
  Amiibo({
    required this.name,
    required this.character,
    required this.gameSeries,
    required this.amiiboSeries,
    required this.type,
    required this.image,
    required this.head,
    required this.tail,
    required this.release,
  });

  /// The raw JSON, kept so a collection can be saved and restored as-is.
  late final Map<String, dynamic> json;

  factory Amiibo.fromJson(Map<String, dynamic> j) {
    final rel = (j['release'] as Map?) ?? const {};
    return Amiibo(
      name: '${j['name'] ?? ''}',
      character: '${j['character'] ?? ''}',
      gameSeries: '${j['gameSeries'] ?? ''}',
      amiiboSeries: '${j['amiiboSeries'] ?? ''}',
      type: '${j['type'] ?? ''}',
      image: '${j['image'] ?? ''}',
      head: '${j['head'] ?? ''}',
      tail: '${j['tail'] ?? ''}',
      release: {
        for (final r in const ['na', 'eu', 'jp', 'au'])
          r: DateTime.tryParse('${rel[r]}'),
      },
    )..json = j;
  }

  final String name, character, gameSeries, amiiboSeries, type, image;
  final String head, tail;

  /// Release date per region (na, eu, jp, au); null when it never released there.
  final Map<String, DateTime?> release;

  /// Unique id for a figure (the same character can have several figures).
  String get id => '$head-$tail';

  DateTime? get firstRelease {
    final dates = release.values.whereType<DateTime>().toList()..sort();
    return dates.isEmpty ? null : dates.first;
  }
}

/// The kinds of amiibo AmiiboAPI knows about (its /type endpoint).
const amiiboTypes = ['Figure', 'Card', 'Yarn', 'Band', 'Block'];

class ApiException implements Exception {
  ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Talks to AmiiboAPI. It has moved from www.amiiboapi.com to amiiboapi.org
/// since 2023, which is what broke the original version of this app.
class AmiiboApi {
  AmiiboApi([http.Client? client]) : _client = client ?? http.Client();

  static const base = 'https://amiiboapi.org/api';
  final http.Client _client;

  Future<dynamic> _get(Uri uri) async {
    final http.Response res;
    try {
      res = await _client.get(uri).timeout(const Duration(seconds: 15));
    } catch (_) {
      throw ApiException("Couldn't reach AmiiboAPI. Check your connection.");
    }
    if (res.statusCode == 404) return {'amiibo': []};
    if (res.statusCode != 200) {
      throw ApiException(
        'AmiiboAPI answered ${res.statusCode}. Try again soon.',
      );
    }
    return jsonDecode(utf8.decode(res.bodyBytes));
  }

  /// Names for the game series or amiibo series filters, sorted and unique.
  Future<List<String>> seriesNames({required bool game}) async {
    final json = await _get(
      Uri.parse('$base/${game ? 'gameseries' : 'amiiboseries'}/'),
    );
    final names = <String>{
      for (final a in json['amiibo'] as List) '${a['name']}'.trim(),
    }..remove('');
    return names.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  }

  Future<List<Amiibo>> search({
    String name = '',
    String? gameSeries,
    String? amiiboSeries,
    String? type,
  }) async {
    final params = <String, String>{
      if (name.isNotEmpty) 'name': name,
      // The API's key is lowercase "gameseries"; the 2023 app sent
      // "gameSeries", which the API silently ignored.
      'gameseries': ?gameSeries,
      'amiiboSeries': ?amiiboSeries,
      'type': ?type,
    };
    final uri = Uri.parse('$base/amiibo/').replace(queryParameters: params);
    final json = await _get(uri);
    final list = [
      for (final a in json['amiibo'] as List)
        Amiibo.fromJson(a as Map<String, dynamic>),
    ];
    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }
}
