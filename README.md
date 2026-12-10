# InstaFace Studio

A clean, offline-first Flutter app for Facebook and Instagram creators. Write captions, quick replies, and natural comments in Assamese or English. Hindi and other Unicode text can be pasted and displayed using Android's system font fallback.

## Features

- Material 3 interface with light/dark mode.
- Offline caption, reply, and comment templates.
- Optional Gemini-powered generations using a user-provided API key.
- Copy-to-clipboard actions and configurable default hashtags.
- API key and preferences are stored locally with `shared_preferences`.

## Run

Install Flutter (3.24 or newer) and Android Studio / Android SDK, then:

```sh
flutter pub get
flutter run
```

The Android project uses AGP 8.6.1, Gradle 8.7, Kotlin 2.1.0, and Java 17. Generated build files and IDE-local configuration are intentionally not committed. Add your own CI workflow if needed.

## Gemini API

Add a Gemini API key under **Settings** to enable AI-assisted text generation. Without a key, all core features work offline. The key is saved on this device using `shared_preferences`; do not use this app to store a key on a shared device. Network requests send the entered prompt to Google's Gemini API.
