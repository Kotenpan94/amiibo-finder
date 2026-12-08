import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'theme.dart';
import 'widgets.dart';

const _regions = {'na': 'North America', 'eu': 'Europe', 'jp': 'Japan', 'au': 'Australia'};
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String formatDate(DateTime? d) => d == null ? 'Not released' : '${_months[d.month - 1]} ${d.day}, ${d.year}';

Future<void> showDetail(BuildContext context, Amiibo amiibo) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      builder: (context, scroll) => _Detail(amiibo: amiibo, scroll: scroll),
    ),
  );
}

class _Detail extends StatelessWidget {
  const _Detail({required this.amiibo, required this.scroll});
  final Amiibo amiibo;
  final ScrollController scroll;

  @override
  Widget build(BuildContext context) {
    final a = amiibo;
    return ListView(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
      children: [
        SizedBox(height: 240, child: AmiiboImage(amiibo: a, glow: 0.3)),
        const SizedBox(height: 20),
        Text(a.type.toUpperCase(), style: Night.eyebrow()),
        const SizedBox(height: 6),
        Text(a.name,
            style: const TextStyle(
                fontFamily: Night.display, fontVariations: Night.bold, fontSize: 26, height: 1.15)),
        if (a.character.isNotEmpty && a.character != a.name) ...[
          const SizedBox(height: 4),
          Text(a.character, style: const TextStyle(color: Night.muted, fontSize: 15)),
        ],
        const SizedBox(height: 20),
        _Section(rows: [
          ('Game series', a.gameSeries),
          ('Amiibo series', a.amiiboSeries),
        ]),
        const SizedBox(height: 20),
        Text('RELEASED', style: Night.eyebrow(Night.muted)),
        const SizedBox(height: 8),
        _Section(rows: [
          for (final r in _regions.entries) (r.value, formatDate(a.release[r.key])),
        ]),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.rows});
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Night.surface2,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Night.line),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(rows[i].$1, style: const TextStyle(color: Night.muted)),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      rows[i].$2.isEmpty ? '—' : rows[i].$2,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontVariations: Night.semibold,
                        color: rows[i].$2 == 'Not released' ? Night.muted : Night.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
