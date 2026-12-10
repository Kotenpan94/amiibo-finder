import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'theme.dart';

Future<void> showAbout(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.9,
      maxChildSize: 0.95,
      builder: (context, scroll) => _About(scroll: scroll),
    ),
  );
}

const _sources = [
  ('AmiiboAPI', 'https://amiiboapi.org/'),
  (
    'Using SharedPreferences in Flutter',
    'https://medium.flutterdevs.com/using-sharedpreferences-in-flutter-251755f07127',
  ),
  (
    'Dropdown menu from an API (video)',
    'https://www.youtube.com/watch?v=zh8QhqUnJeA',
  ),
];

class _About extends StatelessWidget {
  const _About({required this.scroll});
  final ScrollController scroll;

  @override
  Widget build(BuildContext context) {
    const p = TextStyle(color: Night.muted, height: 1.55, fontSize: 15);
    const h = TextStyle(
      fontFamily: Night.display,
      fontVariations: Night.bold,
      fontSize: 18,
    );
    return ListView(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
      children: [
        Text('ABOUT', style: Night.eyebrow()),
        const SizedBox(height: 6),
        const Text(
          'Amiibo Finder',
          style: TextStyle(
            fontFamily: Night.display,
            fontVariations: Night.bold,
            fontSize: 26,
          ),
        ),
        const SizedBox(height: 4),
        const Text('By Gabe Goldsteen', style: TextStyle(color: Night.text)),
        const SizedBox(height: 16),
        const Text(
          'Search for amiibo by name, and narrow it down by game series or amiibo series. '
          'Your last search is saved, so it is waiting for you next time.',
          style: p,
        ),
        const SizedBox(height: 24),
        const Text('How it started', style: h),
        const SizedBox(height: 8),
        const Text(
          'I first built this as an HTML and CSS site, then remade it in Flutter for '
          'IGME 340 at RIT in spring 2023. On one of the final nights, installing '
          'shared_preferences somehow broke my whole Flutter install, and it took an '
          'emergency Zoom call with my professor to fix it. He said he had never seen '
          'that before.',
          style: p,
        ),
        const SizedBox(height: 8),
        const Text(
          'In 2026 I came back to it: the API it used had moved, so the app had stopped '
          'working. I fixed its bugs and redesigned it to match my portfolio.',
          style: p,
        ),
        const SizedBox(height: 24),
        const Text('Original sketches', style: h),
        const SizedBox(height: 8),
        const Text(
          'From my 2023 proposal. The final app dropped the release info on each card '
          'to cut clutter; it now lives on the detail sheet instead.',
          style: p,
        ),
        const SizedBox(height: 12),
        for (final s in const ['assets/Sketch1.jpg', 'assets/Sketch2.jpg']) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset(s, fit: BoxFit.cover),
          ),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 12),
        const Text('Sources', style: h),
        const SizedBox(height: 4),
        for (final (label, url) in _sources)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              style: TextButton.styleFrom(
                foregroundColor: Night.sky,
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 40),
              ),
              onPressed: () => launchUrl(Uri.parse(url)),
              child: Text(label),
            ),
          ),
        const SizedBox(height: 20),
        const Text(
          'Unofficial fan project, not affiliated with or endorsed by Nintendo. '
          'amiibo is a trademark of Nintendo. Data and images come from AmiiboAPI.',
          style: TextStyle(color: Night.muted, fontSize: 13, height: 1.5),
        ),
      ],
    );
  }
}
