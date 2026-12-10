# Amiibo Finder

A Flutter app for finding any amiibo figure or card by Gabe Goldsteen. Search by name, filter by game series or amiibo series, open any result for its release dates around the world, and keep track of the ones you own.

First made in Flutter for RIT IGME 340 (spring 2023), after an earlier HTML/CSS version. Remade in 2026 for my portfolio.

- Live: https://kotenpan94.github.io/amiibo-finder/
- Case study: https://claude.ai/artifact/Tzc2j4MeoJzaBTu2ijYucs
- Data: [AmiiboAPI](https://amiiboapi.org/)

![Searching for Link, adding 8-Bit Link to the collection, then filtering by Super Smash Bros.](media/demo.gif)

## Features
- Live search: results update as you type, and your last search is remembered.
- Filters: pick a game series or amiibo series from a searchable list, or a type (figure, card, yarn, band or block).
- Surprise me: the dice button opens a random amiibo, from within your filters if any are set.
- Detail sheet: type, series, and release dates for North America, Europe, Japan and Australia.
- My collection: mark the amiibo you own. They are saved on your device, grouped by series, and checked off in search results.
- Night-sky design that matches my portfolio, made for phones first. On desktop the app shows inside a phone frame.

## What changed from the 2023 version
- The API moved from www.amiiboapi.com to amiiboapi.org, which had broken the app. It now uses the new host.
- Results appeared only after an unrelated redraw. They now show as soon as they arrive.
- The detail popup showed the dropdown values instead of the amiibo's own series.
- The game series filter sent `gameSeries`, which the API ignores. The correct key is `gameseries`.
- Default filter values quietly narrowed every search and could crash the dropdowns before they loaded.
- Search ran even when the form was invalid, Clear left old results up, and names were not URL-encoded.
- The fixed 300px results grid overflowed on phones.
- Unused third-party API keys were removed from the code.
- Upgraded to Dart 3 and current packages so it builds for the web.

## Run it
```sh
flutter pub get
flutter run -d chrome        # or any device
flutter test
flutter build web --no-web-resources-cdn
```
Pushing to `main` builds the site and deploys it to GitHub Pages (`.github/workflows/pages.yml`).

## Code
- `lib/api.dart`: AmiiboAPI client and the `Amiibo` model
- `lib/home_page.dart`: search, filters and results
- `lib/collection.dart`, `lib/collection_page.dart`: the collection, saved with shared_preferences
- `lib/detail_sheet.dart`, `lib/about_sheet.dart`: bottom sheets
- `lib/theme.dart`: portfolio colours, fonts and the starfield
- `web/`: the page around the app (portfolio header and phone frame)

## Credits
Unofficial fan project, not affiliated with or endorsed by Nintendo. amiibo is a trademark of Nintendo. Amiibo data and images come from AmiiboAPI.

Fonts: Inter, Libre Baskerville and Silkscreen, all under the SIL Open Font License (see `assets/fonts/`).
