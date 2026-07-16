---
name: Flutter project setup
description: Primary project is csc_smart_toolkit/; Expo project is ignored; Flutter installed via Nix
---

# Flutter Project Setup

**Why:** Two projects exist in repo. Only csc_smart_toolkit/ (Flutter) is active.

**How to apply:** Always cd into csc_smart_toolkit/ before running flutter commands. Never touch Offline-Smart-Toolkit/.

- Flutter installed via `installSystemDependencies({ packages: ["flutter"] })`
- Workflow: `cd csc_smart_toolkit && flutter pub get && flutter analyze` (named "Flutter Analyze")
- No Expo workflow exists any more (was removed)
- APK build: `flutter build apk --release` from csc_smart_toolkit/
