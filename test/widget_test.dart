import 'dart:convert';

import 'package:amiibo_finder/api.dart';
import 'package:amiibo_finder/home_page.dart';
import 'package:amiibo_finder/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _link = {
  'name': 'Link',
  'character': 'Link',
  'gameSeries': 'The Legend of Zelda',
  'amiiboSeries': 'Super Smash Bros.',
  'type': 'Figure',
  'image': 'https://example.invalid/link.png',
  'head': '01000000',
  'tail': '00040002',
  'release': {'na': '2014-11-21', 'eu': '2014-11-28', 'jp': '2014-12-06', 'au': null},
};

void main() {
  late List<Uri> calls;
  late AmiiboApi api;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    calls = [];
    api = AmiiboApi(MockClient((req) async {
      calls.add(req.url);
      final path = req.url.path;
      if (path.contains('gameseries')) {
        return http.Response(jsonEncode({'amiibo': [{'name': 'The Legend of Zelda'}, {'name': 'Kirby'}, {'name': 'Kirby'}]}), 200);
      }
      if (path.contains('amiiboseries')) {
        return http.Response(jsonEncode({'amiibo': [{'name': 'Super Smash Bros.'}]}), 200);
      }
      final name = req.url.queryParameters['name'] ?? '';
      final hits = 'link'.contains(name.toLowerCase()) ? [_link] : [];
      return http.Response(jsonEncode({'amiibo': hits}), 200);
    }));
  });

  test('series names are unique and sorted', () async {
    expect(await api.seriesNames(game: true), ['Kirby', 'The Legend of Zelda']);
  });

  test('search uses the API\'s lowercase gameseries key and encodes names', () async {
    await api.search(name: 'Banjo & Kazooie', gameSeries: 'Banjo Kazooie');
    final q = calls.last.queryParameters;
    expect(q['name'], 'Banjo & Kazooie');
    expect(q['gameseries'], 'Banjo Kazooie');
    expect(q.containsKey('gameSeries'), isFalse);
  });

  test('missing release dates parse as null', () {
    final a = Amiibo.fromJson(_link);
    expect(a.release['au'], isNull);
    expect(a.firstRelease, DateTime(2014, 11, 21));
  });

  testWidgets('searching shows results, and a miss shows an empty state', (tester) async {
    await tester.pumpWidget(MaterialApp(theme: Night.theme(), home: HomePage(api: api)));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'link');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.textContaining('1 result', findRichText: true), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    expect(find.text('No amiibo found'), findsOneWidget);
  });
}
