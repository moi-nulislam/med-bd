# MedBD – Smart Telemedicine & Digital Healthcare Management Platform

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart)](https://dart.dev)
[![Supabase](https://img.shields.io/badge/Backend-Supabase-3ECF8E?logo=supabase)](https://supabase.com)
[![PostgreSQL](https://img.shields.io/badge/Database-PostgreSQL-4169E1?logo=postgresql)](https://postgresql.org)
[![State Management](https://img.shields.io/badge/State-Riverpod-blue)](https://riverpod.dev)
[![Navigation](https://img.shields.io/badge/Routing-GoRouter-blueviolet)](https://pub.dev/packages/go_router)
[![Design](https://img.shields.io/badge/UI-Material_3-7C4DFF)](https://m3.material.io)

**MedBD** is a cross-platform Flutter telemedicine and digital healthcare management application designed to connect patients with verified medical specialists, streamline appointment booking, manage downloadable Electronic Medical Records (EMR) and digital prescriptions, and provide AI-assisted first-aid guidance with multimodal medical image understanding.

---

## Table of Contents

1. [Getting Started](#getting-started)
2. [User Guide: Logging In & Demo Profiles](#user-guide-logging-in--demo-profiles)
3. [User Guide: Patient Portal](#user-guide-patient-portal)
4. [User Guide: AI Health Bot & Medical Image Analysis](#user-guide-ai-health-bot--medical-image-analysis)
5. [User Guide: Doctor Portal](#user-guide-doctor-portal)
6. [User Guide: Admin Console](#user-guide-admin-console)
7. [Database & Backend Setup (Supabase / PostgreSQL)](#database--backend-setup-supabase--postgresql)
8. [Project Structure](#project-structure)
9. [Medical Safety & Disclaimer](#medical-safety--disclaimer)
10. [License](#license)

---

## Getting Started

### Prerequisites
- **Flutter SDK** (`>=3.3.0` Dart SDK)
- **Target Device / Browser:** Google Chrome, Microsoft Edge, Windows Desktop, Android, or iOS

### 1. Install Dependencies
```bash
flutter pub get
```

### 2. Verify Code Analysis & Tests
```bash
flutter analyze
flutter test
```

### 3. Run the Application
```bash
# Web (Google Chrome or Microsoft Edge)
flutter run -d chrome
flutter run -d edge

# Windows Desktop
flutter run -d windows
```

To build a release web bundle:
```bash
flutter build web --no-wasm-dry-run
```

> **Note on Current Mode:** The Flutter client currently runs in standalone interactive mode using seeded healthcare data in [`lib/core/services/mock_data.dart`](lib/core/services/mock_data.dart) so every workflow can be tested immediately without external API keys. Production PostgreSQL schema migrations are ready in [`supabase/migrations/`](supabase/migrations/).

---

## User Guide: Logging In & Demo Profiles

1. Launch the app. The **Splash Screen** automatically navigates to the **Login Screen** (`Welcome to MedBD`).
2. You can log in directly or use the **Interactive Demo Profiles** panel for instant role switching:
   - **👤 Patient** — Opens the Patient Portal.
   - **👨‍⚕️ Doctor** — Opens the Doctor Portal.
   - **🛡️ Admin** — Opens the Administrative Console.
3. To explore onboarding flows, tap **Register** to choose between Patient registration or Doctor registration (including credential submission and verification pending screen).

---

## User Guide: Patient Portal

The Patient Portal uses a five-tab bottom navigation bar (**Home**, **Doctors**, **Appointments**, **EMR Records**, **Profile**) plus a floating **AI Health Bot** button.

### 1. Browse by Specialization & Find Doctors
- On the **Home** tab, scroll to **Browse by Specialization** and tap any medical category card (e.g., *Cardiology*, *Dermatology*, *Neurology*, *Pediatrics*, *Orthopedics*, *Pulmonology*).
- This opens the dedicated category screen listing verified specialists for that field, along with hospital affiliations, experience, ratings, and consultation fees.
- Alternatively, open the **Doctors** tab to search and filter across the full directory.

### 2. Book an Appointment
1. Tap any doctor card to view their **Doctor Profile** (BMDC registration number, qualifications, available days, bio, and consultation fee).
2. Tap **Book Appointment** to select an available time slot and enter your symptoms.
3. Confirm the booking to reach the **Booking Confirmation** screen.

### 3. Join a Video Consultation
- Open the **Appointments** tab to view upcoming and past bookings.
- Tap an active/booked consultation to enter the **Consultation Room**, featuring audio/video controls, session timer, and an in-call EMR panel.

### 4. View & Download EMR Reports and Prescriptions (PDF)
- Open the **EMR Records** tab to view your medical history timeline (lab reports, imaging, prescriptions, and clinical summaries).
- Tap **Download PDF** on any record card—or open a report's detail view and tap **Download Official PDF Report**—to generate and save/print a formatted clinical PDF via [`PdfGeneratorService`](lib/core/services/pdf_generator_service.dart).
- Generated PDFs include patient demographics, attending doctor & hospital info, diagnosis, test parameter tables (highlighting abnormal values), and prescriptions.
- You can also inspect and download digital prescriptions from the **Prescriptions** section.

---

## User Guide: AI Health Bot & Medical Image Analysis

Tap the floating **AI Health Bot** button (bottom-right of the Patient Portal) or the assistant shortcut on the Patient Home screen to open the conversational health guide.

### 1. Text Symptom & First-Aid Guidance
- Type symptoms (e.g., *"I have frequent headaches"*, *"First aid for minor burns"*) or tap one of the quick-suggestion chips above the input box.
- The assistant provides structured first-aid steps, safe precautions, and matching doctor cards you can inspect (**Profile**) or book (**Book**) directly from the chat.
- If life-threatening symptoms are detected (e.g., severe chest pain, breathing difficulty, stroke signs, heavy bleeding), the bot displays a **CRITICAL EMERGENCY ALERT** with a **Call 999** emergency button.

### 2. Uploading & Analyzing Medical Images
1. Tap the **Attach Image** icon (`+` photo icon) to the left of the text input field.
2. Choose one of three options:
   - **Camera** — Capture a new photo.
   - **Gallery** — Pick an existing image (`JPG`, `JPEG`, `PNG`, or `WEBP`, max **5 MB**).
   - **Instant Medical Test Demonstrations** — One-tap built-in samples (*Skin Rash*, *Minor Cut*, *CBC Lab Report*, *Chest Radiograph*, or *Severe Bleed*) to test every analysis path without needing local files.
3. In the **Image Preview Banner** above the text box:
   - Verify the thumbnail, filename, and file size.
   - Optionally select a category hint (`Auto-Detect`, `Skin Rash/Acne`, `Minor Cut/Burn`, `Lab Report (OCR)`, or `Chest X-Ray`), or tap `×` to remove the image.
4. Optionally add symptom notes in the text field and tap **Send**.

### 3. Reading Image Analysis Results
Depending on the uploaded image, the assistant provides:
- **Vision AI Category Badge & Summary** (Skin Condition, First Aid & Injury, Medical Document/OCR, Chest Radiograph, Emergency Trauma, or Unclear/Non-Medical notice).
- **Visible Observations** vs. **Diagnostic Limitations & Uncertainty Notice** (explaining what an image cannot confirm on its own).
- **Safe Next Steps** (first-aid instructions or care precautions without prescribing drugs).
- A **`Find <Specialization> Specialists`** button linking directly to that medical category, plus horizontally scrollable verified doctor cards.

---

## User Guide: Doctor Portal

Switch to **👨‍⚕️ Doctor** on the Login Screen to access the three-tab Doctor Portal (**Dashboard**, **Schedule**, **My Profile**):
- **Dashboard:** View daily appointment metrics, upcoming patient consultations, and launch consultation sessions or write prescriptions.
- **Schedule:** Toggle available weekdays and consultation time slots.
- **Write Prescription:** Add diagnosis, medications (medicine name, dosage, frequency, duration, instructions), and clinical advice for patients.
- **My Profile:** Review BMDC verification status, specialization, hospital details, and fee settings.

---

## User Guide: Admin Console

Switch to **🛡️ Admin** on the Login Screen to access the three-tab Administrative Console (**Analytics**, **Doctor Verification**, **Taxonomy**):
- **Analytics:** Monitor platform KPIs and activity charts (`fl_chart`).
- **Doctor Verification:** Inspect pending doctor applications, review submitted BMDC numbers/certificates, and approve or reject credentials.
- **Taxonomy:** View and manage the active medical specialization categories.

---

## Database & Backend Setup (Supabase / PostgreSQL)

All relational schema definitions and security policies live in [`supabase/migrations/`](supabase/migrations/):

| Migration File | Purpose |
| :--- | :--- |
| `001_extensions.sql` | Enables `btree_gist`, `pgcrypto`, and `pg_trgm` extensions |
| `002_enums.sql` | Defines domain enums (roles, statuses, record categories) |
| `003_tables.sql` | Creates core tables (`profiles`, `specializations`, `doctor_profiles`, `doctor_schedules`, `appointments`, `medical_records`, `prescriptions`, `reviews`, `audit_logs`) including the `EXCLUDE USING gist` double-booking constraint |
| `004_indexes.sql` | Creates B-tree and GiST indexes |
| `005_functions_triggers.sql` | Defines triggers, rating aggregation, and atomic `book_appointment()` RPC |
| `006_rls_policies.sql` | Enables Row Level Security (RLS) policies scoping patient, doctor, and admin access |
| `007_storage_policies.sql` | Configures storage buckets and access policies |
| `008_seed_data.sql` | Seeds medical specialization taxonomies |

To provision the database in a Supabase project, run `001_extensions.sql` through `008_seed_data.sql` sequentially in the Supabase **SQL Editor**.

---

## Project Structure

```text
MedBD/
├── docs/
│   └── SRS.md                                      # IEEE Std 830-1998 requirements specification
├── supabase/
│   └── migrations/                                 # PostgreSQL schema, GiST locks & RLS migrations (001–008)
├── lib/
│   ├── main.dart                                   # App entrypoint
│   ├── app/
│   │   ├── app.dart                                # Root MaterialApp & theme setup
│   │   ├── router/app_router.dart                  # GoRouter routes & ShellRoutes
│   │   └── theme/                                  # Material 3 colors & theme definitions
│   ├── core/
│   │   ├── constants/                              # App & route constants
│   │   ├── errors/                                 # Exceptions & failure types
│   │   ├── extensions/                             # Context & string helpers
│   │   ├── models/domain_models.dart               # Core entities (Doctor, Appointment, EMR, ChatMessage)
│   │   ├── services/
│   │   │   ├── ai_health_assistant_service.dart    # Text & multimodal image triage logic
│   │   │   ├── mock_data.dart                      # Seeded demo data (doctors, records, specializations)
│   │   │   └── pdf_generator_service.dart          # Cross-platform EMR & prescription PDF builder
│   │   ├── utils/                                  # Date formatters
│   │   └── widgets/                                # Reusable shared UI components
│   └── features/
│       ├── authentication/                         # Splash, Login, Register, Pending verification
│       ├── patient/                                # Home, Specialization Category, Directory, Booking, EMR, Prescriptions
│       ├── doctor/                                 # Doctor Dashboard, Schedule, Prescription Writer, Profile
│       ├── admin/                                  # Analytics, Doctor Verification, Taxonomy
│       └── consultations/                          # Video Consultation Room & AI Health Chatbot
├── test/
│   └── widget_test.dart                            # Smoke widget test
└── pubspec.yaml                                    # Flutter dependencies
```

---

## Medical Safety & Disclaimer

- MedBD's **AI Health Bot** and **Medical Image Understanding** features are strictly informational tools for first-aid guidance and specialist discovery.
- The assistant does **not** issue definitive clinical diagnoses, interpret calibrated DICOM radiology studies, or prescribe medications.
- For life-threatening emergencies (chest pain, severe bleeding, unconsciousness, breathing distress, major trauma), stop using the app and immediately call **999** (Bangladesh National Emergency Services) or go to the nearest hospital emergency department.

---

## License

This project is licensed under the MIT License — see the [`LICENSE`](LICENSE) file for details.
#   m e d - b d  
 