import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'about_sheet.dart';
import 'api.dart';
import 'detail_sheet.dart';
import 'theme.dart';
import 'widgets.dart';

enum Status { idle, loading, done, error }

class HomePage extends StatefulWidget {
  const HomePage({super.key, this.api});
  final AmiiboApi? api;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final AmiiboApi api = widget.api ?? AmiiboApi();
  final _search = TextEditingController();
  final _focus = FocusNode();

  // Kept from the 2023 app: the last search is remembered between visits.
  static const _lastSearchKey = 'lastSearched';
  SharedPreferences? _prefs;

  List<String> _gameSeries = [], _amiiboSeries = [];
  String? _game, _series;

  Status _status = Status.idle;
  List<Amiibo> _results = [];
  String _error = '';
  String _searchedFor = '';
  int _requestId = 0;

  static const _suggestions = ['Link', 'Kirby', 'Inkling', 'Isabelle', 'Pikachu', 'Samus'];

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      _prefs = await SharedPreferences.getInstance();
    } catch (_) {/* storage blocked: just don't remember */}
    final last = _prefs?.getString(_lastSearchKey) ?? '';
    if (last.isNotEmpty) {
      _search.text = last;
      _run();
    }
    try {
      final lists = await Future.wait([api.seriesNames(game: true), api.seriesNames(game: false)]);
      if (!mounted) return;
      setState(() {
        _gameSeries = lists[0];
        _amiiboSeries = lists[1];
      });
    } catch (_) {/* filters just stay empty; search still works */}
  }

  @override
  void dispose() {
    _search.dispose();
    _focus.dispose();
    super.dispose();
  }

  bool get _hasQuery => _search.text.trim().isNotEmpty || _game != null || _series != null;

  Future<void> _run() async {
    final name = _search.text.trim();
    if (!_hasQuery) {
      setState(() {
        _status = Status.idle;
        _results = [];
      });
      return;
    }
    _prefs?.setString(_lastSearchKey, name);
    final id = ++_requestId;
    setState(() => _status = Status.loading);
    try {
      final found = await api.search(name: name, gameSeries: _game, amiiboSeries: _series);
      if (!mounted || id != _requestId) return; // a newer search won
      setState(() {
        _results = found;
        _status = Status.done;
        _searchedFor = [
          if (name.isNotEmpty) '“$name”',
          ?_game,
          ?_series,
        ].join(' · ');
      });
    } on ApiException catch (e) {
      if (!mounted || id != _requestId) return;
      setState(() {
        _status = Status.error;
        _error = e.message;
      });
    }
  }

  void _clear() {
    _search.clear();
    _prefs?.setString(_lastSearchKey, '');
    setState(() {
      _game = null;
      _series = null;
      _results = [];
      _status = Status.idle;
    });
  }

  Future<void> _pickFilter({required bool game}) async {
    final options = game ? _gameSeries : _amiiboSeries;
    if (options.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Series lists are still loading.')),
      );
      return;
    }
    final picked = await showPicker(
      context,
      title: game ? 'Game series' : 'Amiibo series',
      options: options,
      selected: game ? _game : _series,
    );
    if (picked == null || !mounted) return;
    setState(() {
      final value = picked.isEmpty ? null : picked;
      if (game) {
        _game = value;
      } else {
        _series = value;
      }
    });
    _run();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: Starfield()),
          SafeArea(
            child: CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverToBoxAdapter(child: _header()),
                SliverToBoxAdapter(child: _controls()),
                ..._body(),
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 8, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('FIND ANY FIGURE', style: Night.eyebrow()),
                const SizedBox(height: 6),
                const Text(
                  'Amiibo Finder',
                  style: TextStyle(
                    fontFamily: Night.display,
                    fontVariations: Night.bold,
                    fontSize: 30,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'About this app',
            onPressed: () => showAbout(context),
            icon: const Icon(Icons.info_outline_rounded, color: Night.muted),
          ),
        ],
      ),
    );
  }

  Widget _controls() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _search,
            focusNode: _focus,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _run(),
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontSize: 16),
            decoration: InputDecoration(
              hintText: 'Search by name, like Link',
              prefixIcon: const Icon(Icons.search_rounded, color: Night.muted),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear text',
                      icon: const Icon(Icons.close_rounded, color: Night.muted),
                      onPressed: () {
                        _search.clear();
                        setState(() {});
                      },
                    ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilterPill(
                label: _game ?? 'Game series',
                active: _game != null,
                onTap: () => _pickFilter(game: true),
              ),
              FilterPill(
                label: _series ?? 'Amiibo series',
                active: _series != null,
                onTap: () => _pickFilter(game: false),
              ),
              if (_game != null || _series != null)
                TextButton(
                  onPressed: _clear,
                  style: TextButton.styleFrom(foregroundColor: Night.muted),
                  child: const Text('Clear all'),
                ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _run,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                textStyle: const TextStyle(fontSize: 16, fontVariations: Night.semibold),
              ),
              child: const Text('Search'),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _body() {
    switch (_status) {
      case Status.idle:
        return [SliverToBoxAdapter(child: _idle())];
      case Status.loading:
        return [
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(top: 48),
              child: Center(child: CircularProgressIndicator()),
            ),
          ),
        ];
      case Status.error:
        return [
          SliverToBoxAdapter(
            child: EmptyState(
              title: 'Something went wrong',
              body: _error,
              action: OutlinedButton(onPressed: _run, child: const Text('Try again')),
            ),
          ),
        ];
      case Status.done:
        if (_results.isEmpty) {
          return [
            SliverToBoxAdapter(
              child: EmptyState(
                title: 'No amiibo found',
                body: 'Nothing matches $_searchedFor. Try a shorter name or fewer filters.',
              ),
            ),
          ];
        }
        return [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: Text.rich(
                TextSpan(children: [
                  TextSpan(
                    text: '${_results.length} ${_results.length == 1 ? 'result' : 'results'}',
                    style: const TextStyle(color: Night.text, fontVariations: Night.semibold),
                  ),
                  TextSpan(text: '  for $_searchedFor'),
                ]),
                style: const TextStyle(color: Night.muted, fontSize: 14),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 200,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.68,
              ),
              itemCount: _results.length,
              itemBuilder: (context, i) => AmiiboCard(
                amiibo: _results[i],
                onTap: () => showDetail(context, _results[i]),
              ),
            ),
          ),
        ];
    }
  }

  Widget _idle() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('TRY ONE', style: Night.eyebrow(Night.muted)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in _suggestions)
                ActionChip(
                  label: Text(s),
                  onPressed: () {
                    _search.text = s;
                    _run();
                  },
                  backgroundColor: Night.surface,
                  side: const BorderSide(color: Night.line),
                  shape: const StadiumBorder(),
                ),
            ],
          ),
          const SizedBox(height: 28),
          const Text(
            'Search more than 900 amiibo figures and cards by name, game series or '
            'amiibo series. Tap any result to see its release dates.',
            style: TextStyle(color: Night.muted, height: 1.5),
          ),
        ],
      ),
    );
  }
}
