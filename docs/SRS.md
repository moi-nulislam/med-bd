# Software Requirements Specification (SRS)
## Project: MedBD – A Smart Telemedicine and Digital Healthcare Management Platform

**Document Version:** 1.0  
**Standard Compliance:** IEEE Std 830-1998 / ISO/IEC/IEEE 29148:2018  
**Status:** Approved Draft  
**Target Platform:** Mobile (Android & iOS) via Flutter  
**Backend:** Supabase (PostgreSQL, GoTrue Auth, Realtime, Storage)  

---

## 1. INTRODUCTION
##This is vujungvajung

### 1.1 Purpose
This Software Requirements Specification (SRS) establishes the complete, authoritative software requirements for **MedBD**, a cross-platform telemedicine application. It defines the functional, non-functional, external interface, and architectural constraints governing the development of the client application and backend infrastructure. This document serves as the formal contract between stakeholders, system architects, software developers, and quality assurance engineers for academic defense and production rollout.

### 1.2 Scope of the System
**MedBD** is a digital healthcare management platform designed to bridge the accessibility gap between patients and medical practitioners in Bangladesh. The system provides:
- Secure, role-based registration and authentication for Patients, Doctors, and Administrators.
- Doctor credential verification via BMDC (Bangladesh Medical and Dental Council) registration proof.
- Doctor discovery with multi-parameter filtering (specialization, consultation fee, rating, availability).
- Slot-based appointment scheduling with transactional, concurrency-safe booking guarantees.
- Synchronous virtual teleconsultations via audio/video streaming and in-consultation chat.
- Doctor-issued, structured electronic prescriptions with client-side cryptographic and printable PDF rendering.
- Encrypted Electronic Medical Records (EMR) accessible under strict Row Level Security (RLS) data governance.
- Administrative supervision, audit logs, and medical taxonomy management.

**Out-of-Scope (Non-Goals):**
- Automated clinical diagnosis or algorithmic machine-learning treatment decisions (human-in-the-loop medical judgment only).
- Emergency medical dispatch services (e.g., 999 integration).
- In-hospital bed management or internal pharmaceutical inventory operations (MVP).

### 1.3 Definitions, Acronyms, and Abbreviations
- **ADR:** Architectural Decision Record
- **BaaS:** Backend as a Service
- **BMDC:** Bangladesh Medical and Dental Council
- **EMR:** Electronic Medical Record
- **JWT:** JSON Web Token
- **MoSCoW:** Must have, Should have, Could have, Won't have (Feature prioritization)
- **PostgREST:** Web server that turns PostgreSQL database directly into a RESTful API
- **RLS:** Row Level Security (PostgreSQL fine-grained authorization engine)
- **RTC:** Real-Time Communication
- **SRS:** Software Requirements Specification
- **TOCTOU:** Time-of-Check to Time-of-Use (Race condition vulnerability)
- **UI/UX:** User Interface / User Experience
- **UUID:** Universally Unique Identifier (RFC 4122)
- **WAL:** Write-Ahead Logging (used by Supabase Realtime CDC engine)

### 1.4 References
- IEEE Std 830-1998: *IEEE Recommended Practice for Software Requirements Specifications*.
- ISO/IEC/IEEE 29148:2018: *Systems and software engineering — Life cycle processes — Requirements engineering*.
- PostgreSQL 15+ Documentation on Row Level Security and Exclusion Constraints.
- Supabase Architecture & Security Documentation.
- Flutter & Dart Language Specifications (Material 3).

---

## 2. OVERALL DESCRIPTION

### 2.1 Product Perspective
MedBD functions as a distributed, two-tier mobile-to-cloud architecture. The front-end is implemented in Flutter (Dart), utilizing Riverpod for reactive state management and GoRouter for declarative routing. The backend is orchestrated via Supabase, directly interfacing with a cloud PostgreSQL relational database through secure HTTPS REST (PostgREST) and WebSocket connections.

```
+-------------------------------------------------------------+
|                      Flutter Client                         |
|   (Presentation -> Controllers -> Repositories -> Models)  |
+------------------------------+------------------------------+
                               | HTTPS / WSS
                               v
+-------------------------------------------------------------+
|                     Supabase Platform                       |
|   +-------------------+  +------------------+  +----------+ |
|   | GoTrue (Auth/JWT) |  | PostgREST Engine |  | Realtime | |
|   +-------------------+  +------------------+  +----------+ |
|   +-------------------------------------------------------+ |
|   |         Storage Buckets (Private S3-compatible)       | |
|   +-------------------------------------------------------+ |
+------------------------------+------------------------------+
                               | Direct Engine Connection
                               v
+-------------------------------------------------------------+
|                   PostgreSQL 15+ Engine                     |
|  - Relational Schema with UUID PKs & Foreign Keys           |
|  - Declarative Row Level Security (RLS) Policies            |
|  - Exclusion Constraints (GiST) for Double-Booking Defense  |
|  - Triggers, Audit Logs, and Stored Procedures              |
+-------------------------------------------------------------+
```

### 2.2 Product Functions (High-Level Module Map)
1. **Authentication & Identity:** Role assignment (Patient, Doctor, Admin), email verification, session lifecycle.
2. **Doctor Onboarding & Verification:** Credential collection, license validation queue, approval/rejection state transitions.
3. **Availability & Scheduling:** Slot generation, schedule definition, real-time slot locking.
4. **Appointment Management:** Booking, rescheduling, cancellation policies, status lifecycles.
5. **Teleconsultation Room:** Media streaming exchange, active session tracking, call duration logs.
6. **Prescription Engine:** Structured clinical entry (medicines, dosages, instructions), digital generation of signed PDF documents.
7. **EMR & Health Vault:** Historical timeline of health events, private file storage, role-delimited access control.
8. **Administration & Analytics:** User oversight, verification governance, platform analytics.

### 2.3 User Classes and Characteristics

| User Class | Technical Competence | Responsibilities & Access Privileges |
| :--- | :--- | :--- |
| **Patient** | Novice to Intermediate | Books appointments, enters personal health data, participates in consultations, views own EMR and prescriptions. Strictly restricted from viewing other patients' data or doctors' unapproved records. |
| **Doctor** | Intermediate | Manages consultation schedule, views assigned patients' records, conducts calls, writes and signs prescriptions. Access granted only after administrative verification. |
| **Administrator** | Advanced | Governs system health, audits doctor credentials, manages medical categories, reviews complaints, suspends accounts. Cannot access raw clinical doctor-patient consultation notes without audit flag. |

### 2.4 Operating Environment
- **Mobile Client:** Android 8.0 (API level 26) and higher; iOS 14.0 and higher.
- **Network Requirements:** Minimum 3G cellular connection for data; stable 4G/Wi-Fi (minimum 1.5 Mbps upload/download) for synchronous video consultations.
- **Backend Infrastructure:** Supabase Managed Cloud or Self-hosted Docker containerized PostgreSQL 15+ engine.

### 2.5 Design and Implementation Constraints
1. **Security Constraint:** No client-side bypass of authorization. Every query executed via PostgREST must be evaluated against PostgreSQL RLS rules using `auth.uid()`.
2. **Concurrency Constraint:** The database must reject conflicting appointment reservations atomically at the database level.
3. **Platform Constraint:** Flutter codebase must adhere strictly to Dart Null Safety and Material 3 design specifications.
4. **Cost & Deployment Constraint:** No mandatory paid third-party infrastructure for the base academic MVP; teleconsultation architecture must support modular provider swapping (Mock / Agora / WebRTC).

### 2.6 Assumptions and Dependencies
- **Auth Dependency:** Supabase GoTrue Auth service is operational and issues valid, verifiable JWTs.
- **Time Synchronization:** The client device and server must utilize synchronized UTC timestamps to prevent scheduling drift.
- **Regulatory Assumption:** Doctor identity is authenticated against their government/BMDC registration card manually reviewed by an Administrator.

---

## 3. SPECIFIC SYSTEM REQUIREMENTS

### 3.1 External Interface Requirements

#### 3.1.1 User Interfaces
- **UI-01:** Modern, accessible, clean healthcare interface adhering strictly to Google Material 3 design specifications.
- **UI-02:** Strict adaptive responsiveness supporting mobile viewport widths from 360dp to 430dp.
- **UI-03:** Explicit visual state feedback: every screen must gracefully render `DataState`, `LoadingState` (skeleton/shimmer), `EmptyState`, and `ErrorState` with actionable retry mechanisms.
- **UI-04:** Minimum interactive tap target dimensions of 48x48 dp with high-contrast text ratios conforming to WCAG 2.1 Level AA guidelines.

#### 3.1.2 Hardware Interfaces
- **HWI-01:** Device Camera access for video teleconsultations and physical medical document capture.
- **HWI-02:** Device Microphone access for audio teleconsultation with system-level acoustic echo cancellation (AEC).
- **HWI-03:** Device Local Storage access for caching generated prescription PDF files and reports.

#### 3.1.3 Software & API Interfaces
- **SWI-01 (Database API):** PostgREST over HTTPS for data queries, mutations, and Remote Procedure Calls (RPC).
- **SWI-02 (Realtime API):** WebSocket connection to Supabase Realtime for slot status updates, appointment state alerts, and signaling.
- **SWI-03 (Storage API):** Supabase Storage S3-compliant REST API for uploading and streaming encrypted medical attachments.
- **SWI-04 (Media Engine):** Pluggable media service interface (`VideoConsultationService`) for video room handshakes.

---

### 3.2 Functional Requirements

#### Module 1: Authentication and Identity Management

##### FR-AUTH-001: User Registration
- **Description:** The system shall allow users to register with an email address, password, full name, phone number, and a designated role (`patient` or `doctor`).
- **Inputs:** `email`, `password`, `full_name`, `phone_number`, `role`.
- **Processing:** Validates email format, enforces strong password policy (min 8 chars, 1 uppercase, 1 digit, 1 special char). Creates entry in Supabase `auth.users` and invokes a secure PostgreSQL trigger to create an entry in `public.profiles`.
- **Outputs:** JWT confirmation, verification email dispatched, profile row instantiated.
- **Preconditions:** Email must not already exist in `auth.users`.
- **Postconditions:** User created with `is_email_verified = false`.
- **Priority:** Must Have (M)

##### FR-AUTH-002: User Login & Session Persistence
- **Description:** The system shall authenticate existing users using email and password, establishing an encrypted local session.
- **Inputs:** `email`, `password`.
- **Processing:** Supabase GoTrue validates credentials, issues an access token (JWT) and refresh token. Client securely persists session via Flutter Secure Storage.
- **Outputs:** Authenticated user session, decoded role payload.
- **Preconditions:** User must be registered.
- **Postconditions:** User redirected to their role-specific landing screen via GoRouter guards.
- **Priority:** Must Have (M)

##### FR-AUTH-003: Role-Based Route Protection
- **Description:** The navigation engine shall inspect user authentication and profile status on every route transition.
- **Inputs:** Active route URI, current session, user profile role, doctor verification status.
- **Processing:** If session is null -> redirect to `/login`. If role is `doctor` but `verification_status == 'PENDING'` -> redirect to `/doctor/verification-pending`. If user attempts unauthorized access to `/admin/*` -> abort and redirect to unauthorized error view.
- **Outputs:** Permitted navigation or deterministic redirect.
- **Priority:** Must Have (M)

##### FR-AUTH-004: Password Recovery
- **Description:** The system shall allow users to request a password reset email containing a secure, time-limited token.
- **Priority:** Should Have (S)

---

#### Module 2: Doctor Onboarding and Credential Verification

##### FR-DOC-001: Doctor Profile Creation
- **Description:** A registered doctor shall submit professional details including medical registration number (BMDC), primary specialization, academic degrees, years of experience, current affiliated hospital, and bio.
- **Inputs:** `bmdc_number`, `specialization_id`, `qualifications`, `experience_years`, `hospital_affiliation`, `consultation_fee`.
- **Processing:** Validates required fields; writes to `public.doctors` with `verification_status = 'PENDING'`.
- **Priority:** Must Have (M)

##### FR-DOC-002: Credential Document Upload
- **Description:** Doctors shall upload digital copies (PDF/JPEG/PNG) of their BMDC registration certificate and national identity card.
- **Inputs:** Binary file stream, file metadata.
- **Processing:** Client verifies file size (<= 5MB); uploads to a private Supabase Storage bucket (`doctor-credentials`) categorized under `doctors/{doctor_id}/`.
- **Outputs:** Stored file path registered in `public.doctor_documents`.
- **Priority:** Must Have (M)

##### FR-DOC-003: Schedule & Availability Definition
- **Description:** Approved doctors shall define their consultation availability by configuring recurring weekly time slots or custom specific dates.
- **Inputs:** Day of week, start time, end time, consultation slot duration in minutes (e.g., 20 mins), max patients per window.
- **Processing:** System verifies that start time precedes end time and that intervals do not overlap with existing schedules.
- **Outputs:** Schedule stored in `public.doctor_availability`.
- **Priority:** Must Have (M)

---

#### Module 3: Patient Profile & Health Management

##### FR-PAT-001: Patient Health Profile
- **Description:** A registered patient shall maintain personal baseline medical information including date of birth, biological sex, blood group, known drug allergies, and chronic health conditions.
- **Inputs:** `dob`, `gender`, `blood_group`, `allergies[]`, `chronic_conditions[]`.
- **Outputs:** Updated `public.patients` table row.
- **Priority:** Must Have (M)

##### FR-PAT-002: Medical Document Upload
- **Description:** Patients shall upload past diagnostic lab reports, radiological scans, and prior prescriptions to their personal health vault.
- **Inputs:** Document file, category (`LAB_REPORT`, `IMAGING`, `OLD_PRESCRIPTION`), document title, document date.
- **Processing:** File uploaded to private bucket `patient-records` under `patients/{patient_id}/`.
- **Outputs:** Document record written to `public.medical_records`.
- **Priority:** Must Have (M)

---

#### Module 4: Doctor Discovery and Appointment Management

##### FR-APT-001: Doctor Directory Search & Filtering
- **Description:** Patients shall search and filter verified doctors based on medical specialization, maximum consultation fee, doctor name, and availability.
- **Inputs:** Query string, `specialization_id`, `max_fee`, `sort_order`.
- **Processing:** Queries `public.doctors` joining `public.profiles` where `verification_status = 'APPROVED'`.
- **Outputs:** Paginated list of verified doctor preview cards.
- **Priority:** Must Have (M)

##### FR-APT-002: Slot Inspection
- **Description:** Patients shall select a doctor and date to view all potential consultation slots categorized as Available or Booked.
- **Processing:** Dynamically computes active slots from `public.doctor_availability` and subtracts existing non-cancelled records from `public.appointments`.
- **Priority:** Must Have (M)

##### FR-APT-003: Concurrency-Safe Appointment Booking
- **Description:** A patient shall book an open slot for a doctor. The transaction must atomically verify slot availability and reserve it, preventing concurrent collisions.
- **Inputs:** `doctor_id`, `patient_id`, `slot_start_time`, `slot_end_time`, `symptoms_description`.
- **Processing:** Executed via PostgreSQL transactional RPC enforcing unique interval exclusion constraints (`EXCLUDE USING gist`).
- **Outputs:** `appointment_id`, status set to `CONFIRMED`.
- **Priority:** Must Have (M)

##### FR-APT-004: Appointment Lifecycle State Machine
- **Description:** Appointments shall strictly follow the deterministic lifecycle:
  `BOOKED` -> `IN_PROGRESS` -> `COMPLETED`  
  `BOOKED` -> `CANCELLED`
- **Processing:** State transitions enforced by database check constraints and authorization checks.
- **Priority:** Must Have (M)

##### FR-APT-005: Appointment Cancellation
- **Description:** Patients or doctors may cancel an upcoming appointment up to 2 hours prior to scheduled start time with a mandatory cancellation reason.
- **Priority:** Should Have (S)

---

#### Module 5: Online Consultation Room

##### FR-CON-001: Virtual Room Activation
- **Description:** The system shall unlock the virtual consultation room 10 minutes prior to the scheduled appointment start time and terminate access 30 minutes following completion.
- **Preconditions:** Appointment status is `CONFIRMED` or `IN_PROGRESS`.
- **Priority:** Must Have (M)

##### FR-CON-002: Synchronous Audio/Video Communication
- **Description:** Doctor and patient shall stream two-way audio and video in real time with toggleable camera and microphone controls.
- **Priority:** Must Have (M)

##### FR-CON-003: In-Call Document Exchange & Clinical Notes
- **Description:** During an active call, doctors shall view the patient's pre-uploaded medical documents and record private clinical observations.
- **Outputs:** Clinical notes stored in `public.consultations` linked to `appointment_id`.
- **Priority:** Must Have (M)

---

#### Module 6: Structured Digital Prescription

##### FR-RX-001: Prescription Authoring
- **Description:** The attending doctor shall create a structured digital prescription containing patient diagnosis, clinical advice, follow-up date, and a list of prescribed medicines.
- **Inputs:** `appointment_id`, `diagnosis`, `clinical_notes`, `follow_up_date`, `prescription_items[]` (each containing `medicine_name`, `dosage`, `frequency`, `duration`, `timing_instructions`).
- **Processing:** Database enforces that only the verified doctor assigned to the appointment can insert into `public.prescriptions`.
- **Outputs:** Persisted prescription record with unique prescription UUID.
- **Priority:** Must Have (M)

##### FR-RX-002: Immutable PDF Rendering
- **Description:** The system shall dynamically generate a standardized, professional, tamper-evident PDF prescription containing doctor credentials, BMDC number, patient details, medications, and QR/signature verification code.
- **Outputs:** Downloadable, shareable, printable vector PDF file.
- **Priority:** Must Have (M)

---

#### Module 7: Electronic Medical Records (EMR)

##### FR-EMR-001: Patient Health Timeline
- **Description:** Patients shall have access to an aggregated chronological timeline of their past consultations, received prescriptions, and uploaded diagnostic tests.
- **Priority:** Must Have (M)

##### FR-EMR-002: Doctor Authorized Medical History Access
- **Description:** A doctor shall be permitted to view a patient's historical medical records and past prescriptions **only if** the doctor has a confirmed or past completed appointment with that patient.
- **Processing:** Enforced natively in PostgreSQL using an RLS policy with an `EXISTS` subquery over `public.appointments`.
- **Priority:** Must Have (M)

---

#### Module 8: Notifications and Platform Alerts

##### FR-NOTIF-001: In-App System Alerts
- **Description:** The system shall persist notification items for booking confirmations, doctor approvals, prescription readiness, and appointment cancellations.
- **Outputs:** Badge counter and real-time list rendered in `public.notifications`.
- **Priority:** Must Have (M)

---

#### Module 9: Administration and Governance

##### FR-ADM-001: Doctor Verification Management
- **Description:** Administrators shall inspect the queue of pending doctor registrations, examine uploaded BMDC certificates via an in-app viewer, and approve or reject applications with explicit audit reasons.
- **Inputs:** `doctor_id`, `decision` (`APPROVED` / `REJECTED`), `review_notes`.
- **Outputs:** Updated `verification_status` in `public.doctors` and triggered notification to the doctor.
- **Priority:** Must Have (M)

##### FR-ADM-002: Medical Taxonomy Management
- **Description:** Administrators shall create, update, and toggle the availability of medical specialties (e.g., Cardiology, Dermatology, Pediatrics).
- **Priority:** Should Have (S)

##### FR-ADM-003: Operational Metrics Dashboard
- **Description:** Administrators shall view platform statistics: total registered patients, verified doctors, pending verifications, completed consultations, and daily booking volume.
- **Priority:** Should Have (S)

---

### 3.3 Non-Functional Requirements (NFRs)

#### 3.3.1 Security & Privacy Requirements
- **NFR-SEC-001 (Row Level Security):** All database tables containing user or clinical data must have PostgreSQL Row Level Security enabled (`ALTER TABLE ... ENABLE ROW LEVEL SECURITY`). Zero public read/write access.
- **NFR-SEC-002 (Least-Privilege BaaS Keys):** The client application binary must solely bundle the Supabase public `anonKey`. The `service_role` key must never be bundled into the Flutter application.
- **NFR-SEC-003 (Document Storage Isolation):** Medical documents and credentials must reside in private Supabase Storage buckets. Access must be granted exclusively via signed URLs with a maximum Time-To-Live (TTL) of 300 seconds.
- **NFR-SEC-004 (Cryptographic Data in Transit):** All client-to-backend communication must be encrypted via TLS 1.3 over HTTPS and WSS.

#### 3.3.2 Performance & Scalability
- **NFR-PERF-001 (Directory Search Latency):** Filtered doctor directory search responses must return in under 300 milliseconds on a standard 4G mobile connection.
- **NFR-PERF-002 (PDF Generation Efficiency):** Client-side PDF prescription compilation must complete in under 1.5 seconds on a standard mid-range mobile device.
- **NFR-PERF-003 (App Startup Time):** Time-to-interactive (TTI) from cold boot to dashboard must not exceed 2.0 seconds on supported operating systems.

#### 3.3.3 Reliability & Transactional Integrity
- **NFR-REL-001 (Zero Double-Booking):** The system must mathematically guarantee zero overlapping bookings for any doctor slot through atomic database constraints.
- **NFR-REL-002 (Graceful Degradation):** In the event of a video call disconnect, the client must automatically attempt reconnection for 30 seconds before offering audio-only or retry options.

#### 3.3.4 Maintainability & Code Quality
- **NFR-MAINT-001 (Layered Decoupling):** Code must adhere to a Feature-First Layered Architecture where presentation, controller, domain, and data layers maintain strictly unidirectional dependencies.
- **NFR-MAINT-002 (Type Safety & Null Safety):** 100% of Dart code must be sound null-safe with zero warnings under standard Flutter analysis rules.

---

## 4. SYSTEM CONSTRAINTS AND COMPLIANCE

1. **Healthcare Data Ethics:** Patient medical data belongs to the patient. A doctor's access to historical records is strictly scoped to the duration of their clinical care relationship.
2. **Administrative Boundary:** Platform Administrators manage system integrity and user accounts; they are explicitly denied permission to read private doctor-patient consultation notes.
3. **Database Dependency:** All core business constraints (foreign keys, check constraints, exclusion locks, RLS) reside in the database to ensure protection against unauthorized or modified third-party API clients.

---

## 5. VERIFICATION AND ACCEPTANCE CRITERIA

| Requirement ID | Verification Method | Acceptance Criteria |
| :--- | :--- | :--- |
| **FR-AUTH-001** | Test Case / Integration | User enters valid data -> user created in `auth.users` -> profile created in `public.profiles` via database trigger. |
| **FR-AUTH-003** | Security Test | Unauthenticated HTTP request directly to PostgREST endpoint is rejected with HTTP 401/403. |
| **FR-DOC-001/002** | Functional Test | Doctor submits BMDC number and certificate file -> status set to `PENDING` -> file safely written to private storage. |
| **FR-APT-003** | Concurrency / Stress Test | Two parallel HTTP requests trying to book the same slot at millisecond delta -> exactly one succeeds with 200/201, second fails with exclusion violation error (409 Conflict). |
| **FR-RX-001/002** | Functional / Visual Test | Attending doctor submits medication items -> row inserted in `public.prescriptions` -> PDF compiles with doctor BMDC, patient details, and medication list. |
| **FR-EMR-002** | Security / RLS Audit | Doctor A queries records of Patient X (who has an appointment with Doctor A) -> 200 OK. Doctor B queries records of Patient X (no appointment) -> empty set returned (0 rows). |
| **FR-ADM-001** | Functional Test | Admin approves Doctor -> Doctor status transitions to `APPROVED` -> Doctor immediately appears in patient directory search. |

