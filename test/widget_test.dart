import 'dart:convert';

import 'package:amiibo_finder/api.dart';
import 'package:amiibo_finder/main.dart';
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

  testWidgets('live search shows results, and a miss shows an empty state', (tester) async {
    await tester.pumpWidget(AmiiboFinderApp(api: api));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'link');
    await tester.pump(const Duration(milliseconds: 400)); // debounce
    await tester.pumpAndSettle();
    expect(find.textContaining('1 result', findRichText: true), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('No amiibo found'), findsOneWidget);
  });

  testWidgets('adding to the collection is saved and listed', (tester) async {
    await tester.pumpWidget(AmiiboFinderApp(api: api));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'link');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Link').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to collection'));
    await tester.pumpAndSettle();
    expect(find.text('In your collection'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('collection'), hasLength(1));

    Navigator.of(tester.element(find.text('In your collection'))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('My collection'));
    await tester.pumpAndSettle();
    expect(find.text('1 amiibo across 1 series'), findsOneWidget);
    expect(find.text('Super Smash Bros.'), findsWidgets); // group header + card
  });

  test('type filter is sent as the API\'s type key', () async {
    await api.search(name: 'link', type: 'Figure');
    expect(calls.last.queryParameters['type'], 'Figure');
  });

  testWidgets('Surprise me opens a random amiibo from the API', (tester) async {
    await tester.pumpWidget(AmiiboFinderApp(api: api));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Surprise me'));
    await tester.pumpAndSettle();
    expect(find.text('Roll again'), findsOneWidget);
    expect(find.text('Add to collection'), findsOneWidget);
    expect(calls.last.queryParameters.containsKey('name'), isFalse);
  });
}
