import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';

/// The amiibo the user owns, saved on the device.
///
/// This grew out of the 2023 plan for a favorites button: each owned amiibo is
/// stored whole, so the collection shows instantly and works offline.
class Collection extends ChangeNotifier {
  static const _key = 'collection';
  SharedPreferences? _prefs;
  final Map<String, Amiibo> _owned = {};

  Future<void> load() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      for (final s in _prefs!.getStringList(_key) ?? const <String>[]) {
        final a = Amiibo.fromJson(jsonDecode(s) as Map<String, dynamic>);
        _owned[a.id] = a;
      }
    } catch (_) {
      /* storage blocked or corrupt: start empty */
    }
    notifyListeners();
  }

  int get length => _owned.length;
  bool owns(Amiibo a) => _owned.containsKey(a.id);

  /// Owned amiibo grouped by amiibo series, both sorted by name.
  Map<String, List<Amiibo>> bySeries() {
    final groups = <String, List<Amiibo>>{};
    for (final a in _owned.values) {
      groups
          .putIfAbsent(
            a.amiiboSeries.isEmpty ? 'Other' : a.amiiboSeries,
            () => [],
          )
          .add(a);
    }
    final keys = groups.keys.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return {
      for (final k in keys)
        k: groups[k]!
          ..sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
          ),
    };
  }

  void toggle(Amiibo a) {
    if (owns(a)) {
      _owned.remove(a.id);
    } else {
      _owned[a.id] = a;
    }
    _prefs?.setStringList(_key, [
      for (final o in _owned.values) jsonEncode(o.json),
    ]);
    notifyListeners();
  }
}
