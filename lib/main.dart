import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'collection.dart';
import 'collection_page.dart';
import 'home_page.dart';
import 'theme.dart';

void main() => runApp(const AmiiboFinderApp());

class AmiiboFinderApp extends StatelessWidget {
  const AmiiboFinderApp({super.key, this.api});
  final AmiiboApi? api;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Amiibo Finder',
      debugShowCheckedModeBanner: false,
      theme: Night.theme(),
      home: AppShell(api: api ?? AmiiboApi()),
    );
  }
}

/// Bottom navigation between Search and My collection.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.api});
  final AmiiboApi api;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final _collection = Collection();
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _collection.load();
  }

  @override
  void dispose() {
    _collection.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: Starfield()),
          SafeArea(
            bottom: false,
            child: IndexedStack(
              index: _tab,
              children: [
                HomePage(api: widget.api, collection: _collection),
                CollectionPage(
                  collection: _collection,
                  onBrowse: () => setState(() => _tab = 0),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: _collection,
        builder: (context, _) => NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          backgroundColor: Night.surface,
          indicatorColor: Night.accent.withValues(alpha: 0.2),
          height: 64,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.search_rounded),
              label: 'Search',
            ),
            NavigationDestination(
              icon: Badge.count(
                count: _collection.length,
                isLabelVisible: _collection.length > 0,
                backgroundColor: Night.accent,
                textColor: Night.accentInk,
                child: const Icon(Icons.collections_bookmark_outlined),
              ),
              selectedIcon: const Icon(Icons.collections_bookmark_rounded),
              label: 'My collection',
            ),
          ],
        ),
      ),
    );
  }
}
