# SeMo Chat Flutter Room Prototype

This folder is an isolated Flutter UI prototype for the SeMo Chat voice room.

## Current scope
- 20 interactive mic seats (5 columns x 4 rows).
- Room header, member count, chat preview and bottom actions.
- Tap a seat to open a contextual action sheet.
- Gift panel and leave-room confirmation are UI-only prototypes.

## Important
This is intentionally separate from the existing web app and Android wrapper. It does not connect to Supabase or LiveKit yet, and it does not replace the production room. Integration starts only after the UI is reviewed and the Flutter build environment is configured.

## Run
From this directory, with Flutter installed:
```sh
flutter pub get
flutter run
```
