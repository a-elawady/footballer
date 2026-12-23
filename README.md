# FOOTBALL LEGENDS

**BUILD YOUR TEAM. CREATE YOUR LEGACY.**

A premium, responsive Flutter football tactics and database application for Android, Windows, Linux, and Web.

## Features

- Interactive 4-3-3, 4-2-3-1, 3-5-2, 4-4-2 and 3-4-3 tactical pitch
- Drag-and-drop player markers, mentality and tactical sliders
- Club, player, legend and global discovery views
- Riverpod-ready feature architecture
- Dio provider adapter for future football API integration
- SharedPreferences persistence for saved tactical selections
- English and Arabic locale support scaffolding

## Data policy

The bundled football records are curated demo records for interface and interaction development. They are not presented as live standings or transfer updates. Connect an authorized football data provider through `FootballApiClient` in `lib/core/networking/football_api_client.dart`. Provider licensing, API keys and image rights must be configured separately.

## Run

```bash
flutter pub get
flutter run
```

## Test

```bash
flutter test
flutter analyze
```
