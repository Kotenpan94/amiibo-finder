import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'about_sheet.dart';
import 'api.dart';
import 'collection.dart';
import 'detail_sheet.dart';
import 'theme.dart';
import 'widgets.dart';

enum Status { idle, loading, done, error }

enum Filter { game, series, type }

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.api, required this.collection});
  final AmiiboApi api;
  final Collection collection;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  AmiiboApi get api => widget.api;
  Timer? _debounce;
  final _search = TextEditingController();
  final _focus = FocusNode();

  // Kept from the 2023 app: the last search is remembered between visits.
  static const _lastSearchKey = 'lastSearched';
  SharedPreferences? _prefs;

  List<String> _gameSeries = [], _amiiboSeries = [];
  String? _game, _series, _type;
  bool _rolling = false;
  final _random = Random();
  // Pools for the random button, by filter combination, so repeat rolls are instant.
  final Map<String, List<Amiibo>> _pools = {};

  Status _status = Status.idle;
  List<Amiibo> _results = [];
  String _error = '';
  String _searchedFor = '';
  int _requestId = 0;

  static const _suggestions = [
    'Link',
    'Kirby',
    'Inkling',
    'Isabelle',
    'Pikachu',
    'Samus',
  ];

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      _prefs = await SharedPreferences.getInstance();
    } catch (_) {
      /* storage blocked: just don't remember */
    }
    final last = _prefs?.getString(_lastSearchKey) ?? '';
    if (last.isNotEmpty) {
      _search.text = last;
      _run();
    }
    try {
      final lists = await Future.wait([
        api.seriesNames(game: true),
        api.seriesNames(game: false),
      ]);
      if (!mounted) return;
      setState(() {
        _gameSeries = lists[0];
        _amiiboSeries = lists[1];
      });
    } catch (_) {
      /* filters just stay empty; search still works */
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _focus.dispose();
    super.dispose();
  }

  bool get _hasQuery => _search.text.trim().isNotEmpty || _hasFilter;

  bool get _hasFilter => _game != null || _series != null || _type != null;

  /// Live search: wait until typing pauses, then search.
  void _onTyped(String _) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _run);
  }

  Future<void> _run() async {
    _debounce?.cancel();
    final name = _search.text.trim();
    if (!_hasQuery) {
      _requestId++; // drop any search still in flight
      setState(() {
        _status = Status.idle;
        _results = [];
      });
      _prefs?.setString(_lastSearchKey, '');
      return;
    }
    _prefs?.setString(_lastSearchKey, name);
    final id = ++_requestId;
    setState(() => _status = Status.loading);
    try {
      final found = await api.search(
        name: name,
        gameSeries: _game,
        amiiboSeries: _series,
        type: _type,
      );
      if (!mounted || id != _requestId) return; // a newer search won
      setState(() {
        _results = found;
        _status = Status.done;
        _searchedFor = [
          if (name.isNotEmpty) '“$name”',
          ?_game,
          ?_series,
          if (_type != null) _type == 'Yarn' ? 'Yarn' : '${_type}s',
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
      _type = null;
      _results = [];
      _status = Status.idle;
    });
  }

  /// Opens a random amiibo, from within the current filters if any are set.
  Future<void> _surprise() async {
    if (_rolling) return;
    final key = '$_game|$_series|$_type';
    setState(() => _rolling = true);
    try {
      final pool = _pools[key] ??= await api.search(
        gameSeries: _game,
        amiiboSeries: _series,
        type: _type,
      );
      if (!mounted) return;
      if (pool.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No amiibo match these filters.')),
        );
      } else {
        showDetail(
          context,
          pool[_random.nextInt(pool.length)],
          widget.collection,
          onAgain: _surprise,
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _rolling = false);
    }
  }

  Future<void> _pickFilter(Filter f) async {
    final options = switch (f) {
      Filter.game => _gameSeries,
      Filter.series => _amiiboSeries,
      Filter.type => amiiboTypes,
    };
    if (options.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Series lists are still loading.')),
      );
      return;
    }
    final picked = await showPicker(
      context,
      title: switch (f) {
        Filter.game => 'Game series',
        Filter.series => 'Amiibo series',
        Filter.type => 'Type',
      },
      options: options,
      selected: switch (f) {
        Filter.game => _game,
        Filter.series => _series,
        Filter.type => _type,
      },
    );
    if (picked == null || !mounted) return;
    setState(() {
      final value = picked.isEmpty ? null : picked;
      switch (f) {
        case Filter.game:
          _game = value;
        case Filter.series:
          _series = value;
        case Filter.type:
          _type = value;
      }
    });
    _run();
  }

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverToBoxAdapter(child: _header()),
        SliverToBoxAdapter(child: _controls()),
        ..._body(),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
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
            tooltip: 'Random amiibo',
            onPressed: _surprise,
            icon: _rolling
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.casino_outlined, color: Night.muted),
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
            onChanged: _onTyped,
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
                        _run();
                      },
                    ),
            ),
          ),
          const SizedBox(height: 10),
          // One scrollable row of filters, like most mobile apps, so three
          // pills fit any phone without wrapping.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: Row(
              spacing: 8,
              children: [
                FilterPill(
                  label: _game ?? 'Game series',
                  active: _game != null,
                  onTap: () => _pickFilter(Filter.game),
                ),
                FilterPill(
                  label: _series ?? 'Amiibo series',
                  active: _series != null,
                  onTap: () => _pickFilter(Filter.series),
                ),
                FilterPill(
                  label: _type ?? 'Type',
                  active: _type != null,
                  onTap: () => _pickFilter(Filter.type),
                ),
                if (_hasFilter)
                  TextButton(
                    onPressed: _clear,
                    style: TextButton.styleFrom(foregroundColor: Night.muted),
                    child: const Text('Clear all'),
                  ),
              ],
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
              action: OutlinedButton(
                onPressed: _run,
                child: const Text('Try again'),
              ),
            ),
          ),
        ];
      case Status.done:
        if (_results.isEmpty) {
          return [
            SliverToBoxAdapter(
              child: EmptyState(
                title: 'No amiibo found',
                body:
                    'Nothing matches $_searchedFor. Try a shorter name or fewer filters.',
              ),
            ),
          ];
        }
        return [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text:
                          '${_results.length} ${_results.length == 1 ? 'result' : 'results'}',
                      style: const TextStyle(
                        color: Night.text,
                        fontVariations: Night.semibold,
                      ),
                    ),
                    TextSpan(text: '  for $_searchedFor'),
                  ],
                ),
                style: const TextStyle(color: Night.muted, fontSize: 14),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: AmiiboGrid(items: _results, collection: widget.collection),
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
              ActionChip(
                avatar: const Icon(
                  Icons.casino_outlined,
                  size: 18,
                  color: Night.accentInk,
                ),
                label: const Text(
                  'Surprise me',
                  style: TextStyle(
                    color: Night.accentInk,
                    fontVariations: Night.semibold,
                  ),
                ),
                onPressed: _surprise,
                backgroundColor: Night.accent,
                side: BorderSide.none,
                shape: const StadiumBorder(),
              ),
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
            'amiibo series. Tap one to see its release dates or add it to your collection.',
            style: TextStyle(color: Night.muted, height: 1.5),
          ),
        ],
      ),
    );
  }
}
