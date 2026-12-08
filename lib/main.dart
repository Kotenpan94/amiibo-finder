import 'package:material_ui/material_ui.dart';

import 'home_page.dart';
import 'theme.dart';

void main() => runApp(const AmiiboFinderApp());

class AmiiboFinderApp extends StatelessWidget {
  const AmiiboFinderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Amiibo Finder',
      debugShowCheckedModeBanner: false,
      theme: Night.theme(),
      home: const HomePage(),
    );
  }
}
