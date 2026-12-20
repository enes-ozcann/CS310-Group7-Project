# smartPack - Unified Mobile Application (CS 310 Step 3)

Term Project Step 3: Data Integration  
**Course:** CS 310 Mobile Application Development, Sabancı University  
**Group:** Group 7  

---

| Name | Student ID |
|---|---|
| Enes Özcan | 35532 |
| Nehir Erdim | 35215 |
| Baler Çekmece | 35448 |
| Alara Bilik | 35672 |
| Şeyma Şahin | 28033 |

## Run the Application

```sh
flutter pub get
flutter run
```

The app uses Firebase Authentication with email and password for registration, login and logout.

Explore destination search and trip weather use the Open-Meteo REST APIs through the `http` package. No API key or extra setup is required for these APIs.

Cloud Firestore and Shared Preferences are used for data storage. Provider is used for state management.

The member folders under `lib` are `ab_alara`, `bc_baler`, `eo_enes`, `ne_nehir`, and `ss_seyma`. The shared entry point is `lib/main.dart`.

Missing destination images display placeholders; missing custom fonts fall back to the system font.

## Team Members & Contribution Prefixes

Member-specific source files in `lib/` are prefixed with the author's initials so each member's contributions and individual git history are identifiable:

| Member | Prefix | Subdirectory | Primary Responsibilities & Implemented Features |
| :--- | :---: | :---: | :--- |
| **Alara Bilik** (35672) [Lead] | `ab_` | `lib/ab_alara/` | Global Theme & Color Palette, Packing Checklist, Add Item Form, Places & Activities Management. |
| **Seyma Sahin** (28033) | `ss_` | `lib/ss_seyma/` | Budget & Expense Management, Expense Models, Budget Summary Card, Form Validation and Expense Operations. |
| **Baler Cekmece** (35448) | `bc_` | `lib/bc_baler/` | Navigation Shell & Bottom Navigation, My Trips, Past Journeys Archive, New Trip Form and Trip Detail Hub. |
| **Enes Ozcan** (35532) | `eo_` | `lib/eo_enes/` | Destination Search, Open-Meteo API Integration, Place Model, JSON Serialization, Trip Overview and Weather Forecast. |
| **Nehir Erdim** (35215) | `ne_` | `lib/ne_nehir/` | Firebase Authentication, Login and Sign Up, Logout, Authentication Service, Authentication Provider, User-Friendly Error Handling, Local & Network Images Component with fallback `errorBuilder`. |

---

## Data Sources & Setup

- **Firebase Authentication:** Email and password authentication.
- **Cloud Firestore:** Application data storage.
- **Open-Meteo REST APIs:** Destination search and weather forecasts.
- **Shared Preferences:** Local data storage.
- **Provider:** Application state management.

The Firebase configuration is included in the project. The application connects to the group's existing Firebase project using `firebase_options.dart`.

No separate Firebase project or Open-Meteo API key is required when using the existing configuration.

An internet connection is required for Firebase and REST API operations.

---

## How to Run the Project

1. Ensure the following versions are installed:
   - Flutter 3.50.3 (stable channel)
   - Dart 3.14.3

2. Clone the repository:

   ```bash
   git clone https://github.com/enes-ozcann/CS310-Group7-Project.git
   cd CS310-Group7-Project
   ```

3. Fetch dependencies:

   ```bash
   flutter pub get
   ```

4. Run on an Android emulator or iOS simulator:

   ```bash
   flutter run
   ```
