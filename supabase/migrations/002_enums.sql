-- =============================================================================
-- MIGRATION 002: Enumerations (Custom Data Types)
-- Purpose: Define all ENUM types used across MedBD tables.
-- Engineering Note: ENUMs enforce domain integrity at the type system level.
-- Invalid status strings are rejected by PostgreSQL before any constraint check.
-- =============================================================================

-- ─────────────────────────────────────────────────────────────────────────────
-- User role within the platform
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TYPE public.user_role AS ENUM (
    'patient',
    'doctor',
    'admin'
);

-- ─────────────────────────────────────────────────────────────────────────────
-- Doctor credential verification lifecycle state
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TYPE public.verification_status AS ENUM (
    'pending',      -- Submitted but not yet reviewed
    'approved',     -- Admin verified BMDC credentials
    'rejected',     -- Admin rejected with reason
    'suspended'     -- Admin suspended after prior approval
);

-- ─────────────────────────────────────────────────────────────────────────────
-- Appointment lifecycle state machine
-- Valid transitions:
--   booked → in_progress → completed
--   booked → cancelled
--   in_progress → cancelled (edge case: patient no-show)
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TYPE public.appointment_status AS ENUM (
    'booked',
    'in_progress',
    'completed',
    'cancelled'
);

-- ─────────────────────────────────────────────────────────────────────────────
-- Virtual consultation session state
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TYPE public.consultation_status AS ENUM (
    'scheduled',    -- Room not yet opened
    'active',       -- Both parties connected
    'completed',    -- Session ended normally
    'failed'        -- Technical failure / no-show
);

-- ─────────────────────────────────────────────────────────────────────────────
-- Patient uploaded medical document categories
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TYPE public.record_category AS ENUM (
    'lab_report',
    'imaging',           -- X-ray, MRI, CT scan
    'old_prescription',
    'vaccination_record',
    'other'
);

-- ─────────────────────────────────────────────────────────────────────────────
-- Doctor credential document types
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TYPE public.doctor_document_type AS ENUM (
    'bmdc_certificate',
    'national_id',
    'degree_certificate',
    'other'
);

-- ─────────────────────────────────────────────────────────────────────────────
-- In-app notification event types
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TYPE public.notification_type AS ENUM (
    'appointment_booked',
    'appointment_confirmed',
    'appointment_cancelled',
    'appointment_reminder',
    'prescription_ready',
    'doctor_approved',
    'doctor_rejected',
    'new_review'
);

-- ─────────────────────────────────────────────────────────────────────────────
-- Biological sex (used in patient medical profile)
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TYPE public.gender AS ENUM (
    'male',
    'female',
    'other',
    'prefer_not_to_say'
);

-- ─────────────────────────────────────────────────────────────────────────────
-- Blood group (ABO + Rh classification)
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TYPE public.blood_group AS ENUM (
    'A+', 'A-',
    'B+', 'B-',
    'AB+', 'AB-',
    'O+', 'O-',
    'unknown'
);

-- ─────────────────────────────────────────────────────────────────────────────
-- Days of the week for recurring doctor availability
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TYPE public.day_of_week AS ENUM (
    'monday', 'tuesday', 'wednesday',
    'thursday', 'friday', 'saturday', 'sunday'
);

