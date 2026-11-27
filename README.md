# SmartCampus – University Life Assistant

SmartCampus is a cross-platform university community application designed to connect students from different universities in one digital space.

The application aims to simplify student life by providing a platform for communication, collaboration, sharing resources, and discovering opportunities.

## Features

- **Student Authentication:** Create an account, log in, logout, and reset password using Firebase Auth.
- **Student Profiles:** Manage personal and academic information (Name, University, Field of study, Academic level, Bio) with real-time Cloud Firestore synchronization.
- **AI Integration (Groq API):** Intelligent study assistant powered by Groq models (`openai/gpt-oss-120b` with automatic fallback to `openai/gpt-oss-20b`).
- **Media & Document Upload (Cloudinary Free Tier):** Zero-cost student image and document (PDF, Word) uploading using secure bytes.
- **Pedagogical Resources:** Upload, search, view, and download course notes and lecture materials.

## Technologies

| Technology | Purpose |
|---|---|
| Flutter / Dart | Cross-platform mobile and web application development |
| Firebase Authentication | User registration and secure login |
| Cloud Firestore | NoSQL database for user profiles and resources (`users`, `resources` collections) |
| Cloudinary (Free Tier) | Zero-cost image and document hosting |
| Groq API | Fast AI chat completions with multi-model fallback |

## Project Structure

```text
uni_tn/
├── android/
├── ios/
├── lib/
│   ├── core/
│   │   ├── constants/
│   │   └── services/
│   │       ├── groq_service.dart
│   │       └── cloudinary_service.dart
│   ├── features/
│   │   ├── auth/
│   │   ├── profile/
│   │   ├── ai_assistant/
│   │   └── resources/
│   └── main.dart
├── assets/
├── pubspec.yaml
└── README.md
```

## Getting Started & API Credentials Setup

### 1. Firebase CLI Setup
1. Install Firebase & FlutterFire CLI:
   ```bash
   npm install -g firebase-tools
   dart pub global activate flutterfire_cli
   ```
2. Log into Firebase:
   ```bash
   firebase login
   ```
3. Configure your Flutter project:
   ```bash
   flutterfire configure
   ```

### 2. Groq AI API Key Setup
1. Go to [Groq Console](https://console.groq.com/).
2. Sign up for a free account and create an API Key.

### 3. Cloudinary Setup (Free Tier)
1. Go to [Cloudinary](https://cloudinary.com/) and sign up.
2. Copy your **Cloud Name** from the dashboard.
3. Go to **Settings** -> **Upload** -> Add an **Unsigned** Upload Preset (e.g., `ml_default`).
4. *Important for PDFs/Docs:* Go to **Settings** -> **Security** and ensure **"Prevent delivery of raw files"** is unchecked so file downloads work properly.

### 4. Installation & Running

1. Clone and navigate to the project directory:
   ```bash
   cd uni_tn
   ```
2. Install dependencies:
   ```bash
   flutter pub get
   ```
3. Run the application with your credentials injected securely via compile-time environment variables:
   ```bash
   flutter run -d chrome \
     --dart-define=GROQ_API_KEY=gsk_YourActualGroqApiKeyHere \
     --dart-define=CLOUDINARY_CLOUD_NAME=your_cloud_name \
     --dart-define=CLOUDINARY_UPLOAD_PRESET=your_unsigned_preset
   ```

## Team & Evaluation Readiness

Developed as part of the University Life Assistant project. Fully satisfies requirements for Authentication, Firestore CRUD, API Integration, and Clean UI Architecture.

---

**SmartCampus – Connecting Students, Simplifying University Life.**

---

**Ala Eddine Abdelmalek . Adem Zalaiti**
