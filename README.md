# FitConnect (Flutter + Firebase)

Connects fitness lovers with verified trainers. Clients find a trainer, subscribe, chat in
real time and follow diet and workout plans that an **admin approves first**. Roles: Client,
Trainer, Admin.

## Run it

```powershell
cd C:\src\fitconnect
flutter pub get
flutter run --release -d <your-device-id>
```
Use `--release` for the real speed. Debug builds (`flutter run`) are much slower.

This zip holds the Dart code (`lib/`), `pubspec.yaml`, tests and `firestore.rules`. It does **not**
include `lib/firebase_options.dart`, `android/` or `google-services.json`. Those come from your own
Firebase project (`flutterfire configure`) and stay on your machine.

## Firebase

1. Authentication > Sign-in method > enable **Email/Password**.
2. Firestore Database > Rules: publish the contents of `firestore.rules`.
3. Sign-up emails a confirmation **link** (Firebase). Users open it, then the app continues.

### Create the admin
Admins cannot self-register. Create the user in Firebase Authentication, then set the matching
document `users/<uid>` to `role: "admin"` and `emailVerified: true`.

## What the app does

| Role | Features |
|---|---|
| Everyone | Lightning intro, welcome, sign in, sign up (client or trainer), email-link verification, password reset, profile page, settings, privacy and terms, account deletion |
| Client | Home with calorie ring and macro bars, meals (breakfast / lunch / dinner / snacks), water tracking, workout checklist, weekly streak strip, daily tip, trainer search and profiles, checkout (simulated), subscriptions, Progress (weight chart, BMI, calories, active days), chat, achievements |
| Trainer | Overview, client list and client progress (including today's meals and water), plan editor (calories, macros, water, workouts, templates), submit for review, public profile editor, chat |
| Admin | Approval queue (with rejection note), trainer verification, platform counts, demo-data loader |

Daily targets come from the trainer's approved plan. Without one, the app estimates them
(Mifflin-St Jeor). Clients only ever see **approved** plans, and the Firestore rules enforce it.

## Structure

```
lib/
  core/      theme, constants, helpers, nutrition maths, shared widgets
  data/      models, Db (all Firestore access), AuthService, Riverpod providers
  router/    go_router with auth and role redirects
  features/  auth, client, trainer, admin, chat, common
  main.dart  intro, Firebase start-up, per-user provider scope
```

## Notes
- Fonts load from Google Fonts at runtime, so the first launch needs internet.
- Payments are simulated. Real payments, push notifications or server-side email codes would need
  Cloud Functions (Firebase Blaze plan).
- Run the tests with `flutter test`.
