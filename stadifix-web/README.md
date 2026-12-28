# stadifix_web

A new Flutter project.

## Frontend-only development

Run the Flutter app without the Spring Boot backend:

```sh
flutter pub get
flutter run -d chrome
```

No API server or `API_BASE_URL` is needed. Registration, login, discovery and bookings are local previews.

Registration still validates the name, email, password and role. The registration repository completes locally without sending a request, storing credentials, creating an account or establishing a session. Successful registration opens a preview confirmation and offers navigation to Sign In.

The request model and repository boundary are preserved for future backend integration. Social sign-up and published terms are not implemented; terms consent is currently a client-side form requirement only.

## Homepage preview

Run `flutter run -d chrome --route=/home` to preview the homepage directly, or tap Sign In on the login screen without entering credentials. It includes service search, category filters, local favorites, sample professional details, a location selector, and bottom navigation. All professionals and reviews are demo data. Booking, messages, notifications, and account data are not connected to the API.

## Provider lists

The Bookings navigation tab opens My Bookings with Upcoming/Past lists and demo statuses. New confirmation previews are saved in memory for the current session. Reschedule and Cancel update only this local list; View Details shows the saved summary. Initial bookings are sample data, and all changes reset when the app restarts.

Provider cards on Home and the provider list open a full profile with experience, service options, pricing, favorites, and a share-details dialog. Book Now opens the booking form with the selected professional and service. Message opens a local preview only. Profile verification and work statistics are explicitly sample data.

The booking form offers the next seven dates, sample time slots, optional service notes, and a one-hour price estimate. Confirm Booking opens the confirmation preview, carrying the selected provider, service, date, time, city, and notes. View Booking shows the complete local details; the share action copies a preview summary. No appointment is submitted and no payment is taken. Availability is not connected to the backend.

Tap a homepage category or the professionals' See All action to browse providers. Search, top-rated and saved filters, and recommended/price/distance sorting work with local sample data. Favorites persist between Home and the provider list during the current app session. Prices, distances, and reviews are samples; booking and backend discovery are not connected.

## Login screen preview

The login screen is accessible from Splash and registration. It displays the backend's `email` and `password` fields with password visibility controls. For the current preview, Sign In bypasses validation and opens Home without credentials. It makes no API requests, stores no credentials, and does not create a session. Password recovery and social sign-in are not connected yet.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
