---
name: Flutter Project Structure
description: High-level layout and two-project architecture for CSC Smart Toolkit
---

## Two Parallel Projects

| Project | Path | Purpose | Preview |
|---------|------|---------|---------|
| Expo/RN | `Offline-Smart-Toolkit/artifacts/mobile/` | Live Replit preview on port 5000 | ✓ working |
| Flutter | `csc_smart_toolkit/` | APK build target | No live preview on Replit |

**Why:** Flutter CLI is not available in the Replit environment (`flutter: command not found`). The Expo app runs in the workflow for live preview. The Flutter project is maintained in parallel for APK distribution.

## Flutter Architecture
- State: Provider + ChangeNotifier
- DB: sqflite singleton (`DatabaseService.instance`), currently version 2
- Nav: named routes in `MaterialApp.routes` (all in `lib/main.dart`)
- Theme: light/dark via `ThemeProvider`; colors via `AppColors` class

## Categories (8 total)
photo, advanced (NEW), pdf, qr, signature, aadhaar, pan, print, utility

## Key Constants
- Card border radius: 24dp
- Section padding: 16dp
- Color tokens: kGreen/Dk, kBlue/Dk, kRed/Dk, kOrange/Dk, kCyan/Dk, kPurple/Dk, kPink/Dk, kAmber/Dk, kIndigo/Dk, kSlate/Dk
