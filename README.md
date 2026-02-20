# GrowPath

Trust-first habit-building app for **kids (10–13)** and **parents**: collaborative character-building through evidence-based habit tracking, smart scheduling, and meaningful progress reviews—without surveillance.

## Repo structure

```
lib/
  core/           # App, theme, router, Firebase init, constants
  features/       # Auth, onboarding, home, habits, tracking, parent_dashboard, journal, settings
  shared/         # Models, repositories (interfaces), shared widgets
  data/            # Habit categories, library schema
docs/              # PRD, DECISIONS, setup
data/              # habit_library_seed.json
firestore.rules    # Firestore security rules
```

## Docs

- **[docs/PRD.md](docs/PRD.md)** – Product requirements (vision, features, roadmap, tech stack)
- **[docs/DECISIONS.md](docs/DECISIONS.md)** – Answers to open product questions (habit count, privacy, notifications, rewards, voice)
- **[lib/data/habit_library_schema.md](lib/data/habit_library_schema.md)** – Habit library schema and seed format
- **[data/habit_library_seed.json](data/habit_library_seed.json)** – Sample seed habits (expand to 50+ for MVP)

## Tech stack

- **Flutter** (iOS + Android)
- **Firebase:** Auth, Firestore, Cloud Messaging
- **State:** Riverpod | **Routing:** go_router

## Setup

1. **Flutter**  
   Install [Flutter](https://docs.flutter.dev/get-started/install) and ensure `flutter doctor` passes.

2. **Create project (if needed)**  
   If `android/` and `ios/` are missing, run:
   ```bash
   flutter create . --org com.growpath --project-name growpath
   ```
   Then:
   ```bash
   flutter pub get
   ```

3. **Firebase**  
   - Create a project in [Firebase Console](https://console.firebase.google.com).  
   - Install [FlutterFire CLI](https://firebase.google.com/docs/flutter/setup):  
     `dart pub global activate flutterfire_cli`  
   - From project root: `flutterfire configure`.  
   - Replace `lib/core/firebase_options.dart` with the generated file and in `main.dart` call `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)` before `runApp`.

4. **Firestore rules**  
   Deploy rules:  
   `firebase deploy --only firestore:rules`  
   (after `firebase init` in the project).

5. **Run**  
   ```bash
   flutter run
   ```

## Design principles (from PRD)

- **Trust over control** – Kids have agency; parents have visibility.
- **Encouragement over guilt** – No shame; celebrate progress.
- **Clarity over complexity** – Max 5 habits; one primary action per screen.
- **Maturity over cuteness** – Professional, warm (blues, greens, soft oranges).

## License

Proprietary. All rights reserved.
