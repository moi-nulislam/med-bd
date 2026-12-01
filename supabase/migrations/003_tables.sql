-- =============================================================================
-- MIGRATION 003: Core Table Definitions
-- Purpose: Create all relational tables for MedBD.
-- Engineering Notes:
--   - All PKs are UUIDs (gen_random_uuid()) for security and distribution safety.
--   - All tables include created_at and updated_at timestamp columns.
--   - Foreign keys reference auth.users(id) only through public.profiles to
--     avoid tight coupling with the Supabase internal auth schema.
--   - ON DELETE CASCADE is used only where child rows have no independent meaning.
--   - ON DELETE RESTRICT protects clinical records from accidental orphaning.
-- =============================================================================

-- ─────────────────────────────────────────────────────────────────────────────
-- TABLE: public.profiles
-- Purpose: Extends auth.users with application-level identity data.
--          This is the central hub for all user role resolution.
-- Relationship: 1-to-1 with auth.users (via trigger on user creation).
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TABLE public.profiles (
    id              UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    full_name       TEXT NOT NULL CHECK (char_length(full_name) BETWEEN 2 AND 100),
    phone_number    TEXT CHECK (phone_number ~ '^(\+880|0)[0-9]{10}$'),
    role            public.user_role NOT NULL DEFAULT 'patient',
    avatar_url      TEXT,
    is_active       BOOLEAN NOT NULL DEFAULT TRUE,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE public.profiles IS
    'Application-level user profiles. Extends auth.users with role and display info. Created automatically via trigger on auth.users insert.';

COMMENT ON COLUMN public.profiles.role IS
    'Determines routing and RLS policy resolution. Never modified by the client directly — set by registration flow.';

-- ─────────────────────────────────────────────────────────────────────────────
-- TABLE: public.specializations
-- Purpose: Managed taxonomy of medical specialties (e.g., Cardiology).
--          Administered by Admin. Referenced by doctors.
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TABLE public.specializations (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name            TEXT NOT NULL UNIQUE CHECK (char_length(name) BETWEEN 2 AND 100),
    description     TEXT,
    icon_name       TEXT,                   -- Material icon name or asset key
    is_active       BOOLEAN NOT NULL DEFAULT TRUE,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE public.specializations IS
    'Admin-managed medical specialization taxonomy. Used to categorize doctors and filter search.';

-- ─────────────────────────────────────────────────────────────────────────────
-- TABLE: public.doctors
-- Purpose: Professional profile for doctor users.
--          Linked to profiles via profile_id (1-to-1 relationship).
--          verification_status governs searchability and appointment acceptance.
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TABLE public.doctors (
    id                      UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    profile_id              UUID NOT NULL UNIQUE REFERENCES public.profiles(id) ON DELETE CASCADE,
    specialization_id       UUID REFERENCES public.specializations(id) ON DELETE RESTRICT,
    bmdc_number             TEXT NOT NULL UNIQUE CHECK (char_length(bmdc_number) BETWEEN 4 AND 20),
    qualifications          TEXT NOT NULL CHECK (char_length(qualifications) BETWEEN 5 AND 500),
    experience_years        SMALLINT NOT NULL DEFAULT 0 CHECK (experience_years >= 0),
    hospital_affiliation    TEXT CHECK (char_length(hospital_affiliation) <= 200),
    bio                     TEXT CHECK (char_length(bio) <= 1000),
    consultation_fee        NUMERIC(10, 2) NOT NULL DEFAULT 0 CHECK (consultation_fee >= 0),
    verification_status     public.verification_status NOT NULL DEFAULT 'pending',
    rejection_reason        TEXT,           -- Populated by admin on rejection
    average_rating          NUMERIC(3, 2) NOT NULL DEFAULT 0.00
                            CHECK (average_rating BETWEEN 0.00 AND 5.00),
    total_reviews           INTEGER NOT NULL DEFAULT 0,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at              TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE public.doctors IS
    'Doctor professional profiles. Only doctors with verification_status=approved appear in patient-facing search.';

COMMENT ON COLUMN public.doctors.bmdc_number IS
    'Bangladesh Medical and Dental Council registration number. Unique system-wide.';

-- ─────────────────────────────────────────────────────────────────────────────
-- TABLE: public.patients
-- Purpose: Health profile data for patient users.
--          Linked to profiles via profile_id (1-to-1 relationship).
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TABLE public.patients (
    id                      UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    profile_id              UUID NOT NULL UNIQUE REFERENCES public.profiles(id) ON DELETE CASCADE,
    date_of_birth           DATE,
    gender                  public.gender,
    blood_group             public.blood_group NOT NULL DEFAULT 'unknown',
    allergies               TEXT[] NOT NULL DEFAULT '{}',
    chronic_conditions      TEXT[] NOT NULL DEFAULT '{}',
    emergency_contact_name  TEXT CHECK (char_length(emergency_contact_name) <= 100),
    emergency_contact_phone TEXT CHECK (emergency_contact_phone ~ '^(\+880|0)[0-9]{10}$'),
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at              TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE public.patients IS
    'Patient baseline health profile. Used by doctors during consultations. Access strictly governed by RLS.';

-- ─────────────────────────────────────────────────────────────────────────────
-- TABLE: public.doctor_documents
-- Purpose: Tracks credential files uploaded by doctors to Supabase Storage.
--          Admin references these to verify credentials.
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TABLE public.doctor_documents (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    doctor_id       UUID NOT NULL REFERENCES public.doctors(id) ON DELETE CASCADE,
    document_type   public.doctor_document_type NOT NULL,
    storage_path    TEXT NOT NULL,          -- Supabase Storage object path
    file_name       TEXT NOT NULL,
    file_size_bytes INTEGER CHECK (file_size_bytes <= 5242880),  -- 5MB max
    uploaded_at     TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE public.doctor_documents IS
    'References to credential files stored in the private doctor-credentials storage bucket.';

-- ─────────────────────────────────────────────────────────────────────────────
-- TABLE: public.doctor_availability
-- Purpose: Defines recurring weekly consultation time windows for a doctor.
--          Slots are computed dynamically by subtracting booked appointments.
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TABLE public.doctor_availability (
    id                      UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    doctor_id               UUID NOT NULL REFERENCES public.doctors(id) ON DELETE CASCADE,
    day_of_week             public.day_of_week NOT NULL,
    start_time              TIME NOT NULL,
    end_time                TIME NOT NULL,
    slot_duration_minutes   SMALLINT NOT NULL DEFAULT 20
                            CHECK (slot_duration_minutes BETWEEN 10 AND 120),
    is_active               BOOLEAN NOT NULL DEFAULT TRUE,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT valid_time_range CHECK (start_time < end_time),
    CONSTRAINT unique_doctor_day_time UNIQUE (doctor_id, day_of_week, start_time)
);

COMMENT ON TABLE public.doctor_availability IS
    'Weekly recurring schedule windows. Available slots are computed on-the-fly by subtracting booked appointments.';

-- ─────────────────────────────────────────────────────────────────────────────
-- TABLE: public.appointments
-- Purpose: Core booking entity. The GiST exclusion constraint on this table
--          is the fundamental guarantee against double-booking.
--
-- CRITICAL DESIGN NOTE:
--   The column `appointment_interval` is a computed tstzrange.
--   The GiST exclusion constraint uses this range type to guarantee
--   that no two non-cancelled appointments for the same doctor overlap.
--   This check runs atomically inside a PostgreSQL transaction —
--   no race condition at the application layer is possible.
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TABLE public.appointments (
    id                      UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    patient_id              UUID NOT NULL REFERENCES public.patients(id) ON DELETE RESTRICT,
    doctor_id               UUID NOT NULL REFERENCES public.doctors(id) ON DELETE RESTRICT,
    scheduled_start         TIMESTAMPTZ NOT NULL,
    scheduled_end           TIMESTAMPTZ NOT NULL,
    -- Computed range column used by the GiST exclusion constraint
    appointment_interval    TSTZRANGE GENERATED ALWAYS AS
                            (tstzrange(scheduled_start, scheduled_end, '[)')) STORED,
    status                  public.appointment_status NOT NULL DEFAULT 'booked',
    symptoms_description    TEXT CHECK (char_length(symptoms_description) <= 1000),
    cancellation_reason     TEXT,
    cancelled_by            public.user_role,  -- Who initiated the cancellation
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at              TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT valid_appointment_time CHECK (scheduled_start < scheduled_end),
    CONSTRAINT min_appointment_duration CHECK (
        EXTRACT(EPOCH FROM (scheduled_end - scheduled_start)) >= 600  -- min 10 minutes
    ),
    -- THE DOUBLE-BOOKING PREVENTION CONSTRAINT
    -- For any two rows with the same doctor_id and non-cancelled status,
    -- their time intervals must NOT overlap.
    EXCLUDE USING gist (
        doctor_id               WITH =,
        appointment_interval    WITH &&
    ) WHERE (status <> 'cancelled')
);

COMMENT ON TABLE public.appointments IS
    'Central booking table. The GiST exclusion constraint atomically prevents any overlapping appointments for the same doctor.';

COMMENT ON COLUMN public.appointments.appointment_interval IS
    'Generated TSTZRANGE column. Used exclusively by the GiST exclusion constraint. Never set manually.';

-- ─────────────────────────────────────────────────────────────────────────────
-- TABLE: public.consultations
-- Purpose: Represents the actual virtual consultation session linked to an
--          appointment. Contains clinical notes and session metadata.
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TABLE public.consultations (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    appointment_id      UUID NOT NULL UNIQUE REFERENCES public.appointments(id) ON DELETE RESTRICT,
    status              public.consultation_status NOT NULL DEFAULT 'scheduled',
    actual_start        TIMESTAMPTZ,
    actual_end          TIMESTAMPTZ,
    -- Clinical notes are doctor-only write / read. Patients CANNOT read these via RLS.
    clinical_notes      TEXT,
    video_room_name     TEXT,               -- External video provider room identifier
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE public.consultations IS
    'Virtual consultation session data. clinical_notes are strictly readable by doctors only. Patients cannot access raw clinical observations.';

-- ─────────────────────────────────────────────────────────────────────────────
-- TABLE: public.prescriptions
-- Purpose: Header record for each digital prescription issued by a doctor.
--          A prescription is linked 1-to-1 to a consultation.
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TABLE public.prescriptions (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    consultation_id     UUID NOT NULL UNIQUE REFERENCES public.consultations(id) ON DELETE RESTRICT,
    doctor_id           UUID NOT NULL REFERENCES public.doctors(id) ON DELETE RESTRICT,
    patient_id          UUID NOT NULL REFERENCES public.patients(id) ON DELETE RESTRICT,
    diagnosis           TEXT NOT NULL CHECK (char_length(diagnosis) BETWEEN 3 AND 500),
    general_advice      TEXT,
    follow_up_date      DATE,
    pdf_storage_path    TEXT,               -- Path in Supabase Storage after generation
    issued_at           TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE public.prescriptions IS
    'Prescription header. Only the doctor who conducted the consultation can insert a row here (enforced by RLS + DB constraint).';

-- ─────────────────────────────────────────────────────────────────────────────
-- TABLE: public.prescription_items
-- Purpose: Individual medication line items within a prescription.
--          Each item represents one medicine entry.
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TABLE public.prescription_items (
    id                      UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    prescription_id         UUID NOT NULL REFERENCES public.prescriptions(id) ON DELETE CASCADE,
    medicine_name           TEXT NOT NULL CHECK (char_length(medicine_name) BETWEEN 1 AND 200),
    dosage                  TEXT NOT NULL CHECK (char_length(dosage) BETWEEN 1 AND 50),
    -- e.g., "Twice daily", "Three times a day"
    frequency               TEXT NOT NULL CHECK (char_length(frequency) BETWEEN 1 AND 100),
    -- e.g., "7 days", "2 weeks", "1 month"
    duration                TEXT NOT NULL CHECK (char_length(duration) BETWEEN 1 AND 50),
    -- e.g., "Take after meals", "Take on empty stomach"
    timing_instructions     TEXT,
    sort_order              SMALLINT NOT NULL DEFAULT 0  -- Maintains display order
);

COMMENT ON TABLE public.prescription_items IS
    'Individual medicine entries within a prescription. Cascades delete with the parent prescription.';

-- ─────────────────────────────────────────────────────────────────────────────
-- TABLE: public.medical_records
-- Purpose: Patient uploaded health documents (lab reports, imaging, etc.).
--          Files stored in private Supabase Storage; this table stores metadata.
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TABLE public.medical_records (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    patient_id      UUID NOT NULL REFERENCES public.patients(id) ON DELETE CASCADE,
    title           TEXT NOT NULL CHECK (char_length(title) BETWEEN 1 AND 200),
    category        public.record_category NOT NULL DEFAULT 'other',
    storage_path    TEXT NOT NULL,          -- Path in Supabase Storage
    file_name       TEXT NOT NULL,
    file_size_bytes INTEGER CHECK (file_size_bytes <= 10485760),  -- 10MB max
    document_date   DATE,                   -- Date of the medical event (e.g., test date)
    notes           TEXT,
    uploaded_at     TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE public.medical_records IS
    'Metadata for patient-uploaded health documents. The actual files are in the patient-records private storage bucket. Doctors can read these only if they have an appointment relationship.';

-- ─────────────────────────────────────────────────────────────────────────────
-- TABLE: public.notifications
-- Purpose: Persistent in-app notification records for all users.
--          Written by database triggers and Edge Functions.
--          Read by the notification center screen.
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TABLE public.notifications (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    recipient_id        UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    type                public.notification_type NOT NULL,
    title               TEXT NOT NULL,
    body                TEXT NOT NULL,
    is_read             BOOLEAN NOT NULL DEFAULT FALSE,
    -- Optional FK to the entity that triggered the notification (appointment, prescription, etc.)
    related_entity_id   UUID,
    related_entity_type TEXT,               -- e.g., 'appointment', 'prescription'
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE public.notifications IS
    'Persistent in-app notification records. Each user can only read their own notifications (RLS).';

-- ─────────────────────────────────────────────────────────────────────────────
-- TABLE: public.reviews
-- Purpose: Patient star ratings and optional text reviews for doctors.
--          One review per completed appointment, submitted by the patient only.
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TABLE public.reviews (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    appointment_id  UUID NOT NULL UNIQUE REFERENCES public.appointments(id) ON DELETE RESTRICT,
    patient_id      UUID NOT NULL REFERENCES public.patients(id) ON DELETE RESTRICT,
    doctor_id       UUID NOT NULL REFERENCES public.doctors(id) ON DELETE RESTRICT,
    rating          SMALLINT NOT NULL CHECK (rating BETWEEN 1 AND 5),
    comment         TEXT CHECK (char_length(comment) <= 500),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE public.reviews IS
    'One review per completed appointment. The doctor average_rating is auto-updated by a trigger on INSERT here.';

