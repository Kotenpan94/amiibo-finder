import 'package:material_ui/material_ui.dart';

import 'collection.dart';
import 'theme.dart';
import 'widgets.dart';

class CollectionPage extends StatelessWidget {
  const CollectionPage({
    super.key,
    required this.collection,
    required this.onBrowse,
  });
  final Collection collection;
  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: collection,
      builder: (context, _) {
        final groups = collection.bySeries();
        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('SAVED ON THIS DEVICE', style: Night.eyebrow()),
                    const SizedBox(height: 6),
                    const Text(
                      'My collection',
                      style: TextStyle(
                        fontFamily: Night.display,
                        fontVariations: Night.bold,
                        fontSize: 30,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      collection.length == 0
                          ? 'Nothing here yet.'
                          : '${collection.length} amiibo across ${groups.length} '
                                'series',
                      style: const TextStyle(color: Night.muted),
                    ),
                  ],
                ),
              ),
            ),
            if (collection.length == 0)
              SliverToBoxAdapter(
                child: EmptyState(
                  title: 'Start your shelf',
                  body:
                      'Find an amiibo you own, open it and tap “Add to collection”.',
                  action: FilledButton(
                    onPressed: onBrowse,
                    child: const Text('Find amiibo'),
                  ),
                ),
              ),
            for (final e in groups.entries) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          e.key,
                          style: const TextStyle(
                            fontFamily: Night.display,
                            fontVariations: Night.bold,
                            fontSize: 17,
                          ),
                        ),
                      ),
                      Text(
                        '${e.value.length}',
                        style: Night.eyebrow(Night.muted),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: AmiiboGrid(items: e.value, collection: collection),
              ),
            ],
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        );
      },
    );
  }
}
