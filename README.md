# Vidyodaya - Offline Learning Ecosystem

## 📚 Overview
Vidyodaya is a lightweight, offline-first educational Flutter application designed specifically for rural students with low-end Android devices and intermittent internet connectivity. 

## 🛠 Tech Stack Used
* **Flutter** - UI and App Logic
* **sqflite** - Local Database for offline storage 
* **connectivity_plus** - Internet connectivity checker for Smart Sync
* **flutter_tts** - Text-to-speech for in-app audio lessons

## ✨ Core Features Complete
1. **Offline Content Access**: Three demo lessons (Photosynthesis, Water Cycle, Human Digestive System) pre-loaded using JSON parsed into an SQLite database locally.
2. **Quiz & Practice Generator**: `QuizGenerator` dynamically pulls keywords from lesson text and automatically forms rule-based multiple-choice questions without requiring internet APIs.
3. **Progress Tracking**: Local progress tracker using SQLite (`database_helper`) to store completed lessons and quiz scores.
4. **Smart Sync System**: Using `connectivity_plus`, `SyncService` runs in the background or during app launch, syncing unsynced data (simulated cloud push) immediately when an active connection returns.
5. **Study Tools**: `flutter_tts` reads aloud entire lessons with adjustable rural-friendly voice pacing.

## 🚀 Unique Features Integrated
1. **Data Saver Mode**: A globally accessible toggle in the App Bar instantly revamps the entire UI into an optimized, high-contrast, black-and-white theme layout avoiding visual clutter.
2. **Audio Learning Mode**: A "Listen" button integrated directly inside every lesson screen allows students to have the app read out lesson texts entirely offline.
3. **Explain Like a Teacher**: During the Results page evaluation, students receive direct feedback elaborating on why their marked keyword fits inside the specific context of that specific lesson.
4. **Teacher Phone = Offline Server (Simulation)**: Integrated a "Sync via Teacher Node" button simulating an offline device mesh handshake.

## 📂 File Architecture
```
rural_edu_app/
├── pubspec.yaml
├── assets/
│   └── lessons.json
└── lib/
    ├── main.dart
    ├── models/
    │   ├── lesson.dart
    │   ├── progress.dart
    │   └── quiz.dart
    ├── database/
    │   └── database_helper.dart
    ├── services/
    │   ├── quiz_generator.dart
    │   ├── sync_service.dart
    │   └── tts_service.dart
    └── screens/
        ├── home_screen.dart
        ├── lesson_screen.dart
        ├── quiz_screen.dart
        ├── result_screen.dart
        └── progress_dashboard.dart
```

## ⚙️ How to Test
1. Make sure Flutter is installed on your local environment.
2. Run `flutter pub get` inside the `rural_edu_app` directory.
3. Keep the Wi-Fi/data off on the device using an Android Studio emulator or physical device.
4. Run `flutter run`
5. Notice that you can generate quizzes, write to the database, track progress, and listen to text-to-speech entirely offline. 
6. Turn on the Wi-Fi. The background Smart Sync service will automatically fire locally to flag the progress backlogs as "Synced"!
