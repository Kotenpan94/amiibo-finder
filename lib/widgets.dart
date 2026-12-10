import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'collection.dart';
import 'detail_sheet.dart';
import 'theme.dart';

/// The figure's picture, centred on a soft glow so cut-out renders read well.
class AmiiboImage extends StatelessWidget {
  const AmiiboImage({super.key, required this.amiibo, this.glow = 0.22});
  final Amiibo amiibo;
  final double glow;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          colors: [
            Night.accent.withValues(alpha: glow),
            Night.accent.withValues(alpha: 0),
          ],
          radius: 0.7,
        ),
      ),
      child: Hero(
        tag: amiibo.id,
        child: Image.network(
          amiibo.image,
          fit: BoxFit.contain,
          // Fall back to a plain <img> if a host ever drops CORS headers.
          webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
          semanticLabel: amiibo.name,
          frameBuilder: (context, child, frame, sync) => AnimatedOpacity(
            opacity: frame == null ? 0 : 1,
            duration: const Duration(milliseconds: 250),
            child: child,
          ),
          errorBuilder: (context, _, _) => const Center(
            child: Icon(Icons.image_not_supported_outlined, color: Night.muted),
          ),
        ),
      ),
    );
  }
}

/// Grid of amiibo cards; tapping one opens its detail sheet.
class AmiiboGrid extends StatelessWidget {
  const AmiiboGrid({super.key, required this.items, required this.collection});
  final List<Amiibo> items;
  final Collection collection;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: collection,
      builder: (context, _) => SliverGrid.builder(
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 200,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.68,
        ),
        itemCount: items.length,
        itemBuilder: (context, i) => AmiiboCard(
          amiibo: items[i],
          owned: collection.owns(items[i]),
          onTap: () => showDetail(context, items[i], collection),
        ),
      ),
    );
  }
}

class AmiiboCard extends StatelessWidget {
  const AmiiboCard({
    super.key,
    required this.amiibo,
    required this.onTap,
    this.owned = false,
  });
  final Amiibo amiibo;
  final VoidCallback onTap;
  final bool owned;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Night.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: owned ? Night.accent.withValues(alpha: 0.6) : Night.line,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            Positioned.fill(child: _content()),
            if (owned)
              Positioned(
                top: 8,
                right: 8,
                child: Tooltip(
                  message: 'In your collection',
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                      color: Night.accent,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      size: 14,
                      color: Night.accentInk,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _content() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 6),
            child: Center(child: AmiiboImage(amiibo: amiibo)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                amiibo.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontVariations: Night.semibold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                amiibo.amiiboSeries,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: Night.muted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class FilterPill extends StatelessWidget {
  const FilterPill({
    super.key,
    required this.label,
    required this.active,
    required this.onTap,
  });
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? Night.accent.withValues(alpha: 0.16) : Night.surface,
      shape: StadiumBorder(
        side: BorderSide(color: active ? Night.accent : Night.line),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40, maxWidth: 240),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      color: active ? Night.accent : Night.text,
                      fontVariations: active ? Night.semibold : null,
                    ),
                  ),
                ),
                Icon(
                  Icons.expand_more_rounded,
                  size: 20,
                  color: active ? Night.accent : Night.muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    required this.body,
    this.action,
  });
  final String title, body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 48, 32, 0),
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: Night.display,
              fontVariations: Night.bold,
              fontSize: 20,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            body,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Night.muted),
          ),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    );
  }
}

/// Bottom-sheet list for picking a series, with a filter box for long lists.
/// Returns '' for "Any", null if dismissed.
Future<String?> showPicker(
  BuildContext context, {
  required String title,
  required List<String> options,
  String? selected,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) =>
        _Picker(title: title, options: options, selected: selected),
  );
}

class _Picker extends StatefulWidget {
  const _Picker({required this.title, required this.options, this.selected});
  final String title;
  final List<String> options;
  final String? selected;

  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  String _filter = '';

  @override
  Widget build(BuildContext context) {
    final searchable = widget.options.length > 8;
    final shown = widget.options
        .where((o) => o.toLowerCase().contains(_filter.toLowerCase()))
        .toList();
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: widget.options.length > 8 ? 0.7 : 0.62,
      maxChildSize: 0.95,
      builder: (context, scroll) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title,
                  style: const TextStyle(
                    fontFamily: Night.display,
                    fontVariations: Night.bold,
                    fontSize: 20,
                  ),
                ),
                if (searchable) ...[
                  const SizedBox(height: 12),
                  TextField(
                    onChanged: (v) => setState(() => _filter = v),
                    decoration: const InputDecoration(
                      hintText: 'Filter',
                      isDense: true,
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: Night.muted,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: ListView(
              controller: scroll,
              children: [
                if (_filter.isEmpty) _tile('Any', '', widget.selected == null),
                for (final o in shown) _tile(o, o, o == widget.selected),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile(String label, String value, bool selected) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 20),
    title: Text(
      label,
      style: TextStyle(
        color: selected ? Night.accent : Night.text,
        fontVariations: selected ? Night.semibold : null,
      ),
    ),
    trailing: selected
        ? const Icon(Icons.check_rounded, color: Night.accent)
        : null,
    onTap: () => Navigator.pop(context, value),
  );
}
