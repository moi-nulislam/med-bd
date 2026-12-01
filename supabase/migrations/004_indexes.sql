-- =============================================================================
-- MIGRATION 004: Performance Indexes
-- Purpose: Add non-primary-key indexes to accelerate the most frequent queries.
--
-- Engineering Principle: Indexes trade write performance for read performance.
-- We add them only where query patterns justify the overhead.
-- =============================================================================

-- ─────────────────────────────────────────────────────────────────────────────
-- profiles: Lookup by role (used by admin queries and GoRouter guard checks)
-- ─────────────────────────────────────────────────────────────────────────────
CREATE INDEX idx_profiles_role ON public.profiles(role);

-- ─────────────────────────────────────────────────────────────────────────────
-- doctors: Accelerate patient-facing doctor directory search
-- ─────────────────────────────────────────────────────────────────────────────
-- Filter by specialization (most common filter in doctor search)
CREATE INDEX idx_doctors_specialization ON public.doctors(specialization_id);

-- Filter by verification status (every patient search filters approved doctors)
CREATE INDEX idx_doctors_verification ON public.doctors(verification_status);

-- Sort by rating (common default sort in doctor directory)
CREATE INDEX idx_doctors_rating ON public.doctors(average_rating DESC);

-- Filter by fee for affordable doctor search
CREATE INDEX idx_doctors_fee ON public.doctors(consultation_fee);

-- Full-text search on doctor name via profiles join
-- Uses pg_trgm for fast ILIKE searches on doctor bio and name
CREATE INDEX idx_doctors_bio_trgm ON public.doctors USING gin(bio gin_trgm_ops);

-- ─────────────────────────────────────────────────────────────────────────────
-- specializations: Active status filter (shown in search dropdowns)
-- ─────────────────────────────────────────────────────────────────────────────
CREATE INDEX idx_specializations_active ON public.specializations(is_active);

-- ─────────────────────────────────────────────────────────────────────────────
-- doctor_availability: Schedule lookup for a specific doctor
-- ─────────────────────────────────────────────────────────────────────────────
CREATE INDEX idx_availability_doctor ON public.doctor_availability(doctor_id, day_of_week)
    WHERE is_active = TRUE;

-- ─────────────────────────────────────────────────────────────────────────────
-- appointments: The most heavily queried table in the system
-- ─────────────────────────────────────────────────────────────────────────────
-- Patient's appointment history
CREATE INDEX idx_appointments_patient ON public.appointments(patient_id, scheduled_start DESC);

-- Doctor's appointment agenda (daily view)
CREATE INDEX idx_appointments_doctor ON public.appointments(doctor_id, scheduled_start);

-- Active appointments only (dashboard cards, today's schedule)
CREATE INDEX idx_appointments_status ON public.appointments(status)
    WHERE status IN ('booked', 'in_progress');

-- Combined index for slot availability computation
CREATE INDEX idx_appointments_doctor_time ON public.appointments(doctor_id, scheduled_start, scheduled_end)
    WHERE status <> 'cancelled';

-- GiST index on the interval range column (supports the exclusion constraint query plan)
CREATE INDEX idx_appointments_interval ON public.appointments USING gist(appointment_interval)
    WHERE status <> 'cancelled';

-- ─────────────────────────────────────────────────────────────────────────────
-- consultations: Lookup by appointment
-- ─────────────────────────────────────────────────────────────────────────────
CREATE INDEX idx_consultations_appointment ON public.consultations(appointment_id);
CREATE INDEX idx_consultations_status ON public.consultations(status);

-- ─────────────────────────────────────────────────────────────────────────────
-- prescriptions: Patient and doctor lookup
-- ─────────────────────────────────────────────────────────────────────────────
CREATE INDEX idx_prescriptions_patient ON public.prescriptions(patient_id, issued_at DESC);
CREATE INDEX idx_prescriptions_doctor ON public.prescriptions(doctor_id, issued_at DESC);

-- ─────────────────────────────────────────────────────────────────────────────
-- medical_records: Patient EMR timeline query
-- ─────────────────────────────────────────────────────────────────────────────
CREATE INDEX idx_medical_records_patient ON public.medical_records(patient_id, uploaded_at DESC);
CREATE INDEX idx_medical_records_category ON public.medical_records(patient_id, category);

-- ─────────────────────────────────────────────────────────────────────────────
-- notifications: Unread notification count (badge counter)
-- ─────────────────────────────────────────────────────────────────────────────
CREATE INDEX idx_notifications_recipient ON public.notifications(recipient_id, created_at DESC);
CREATE INDEX idx_notifications_unread ON public.notifications(recipient_id, is_read)
    WHERE is_read = FALSE;

-- ─────────────────────────────────────────────────────────────────────────────
-- reviews: Doctor average rating computation and review listing
-- ─────────────────────────────────────────────────────────────────────────────
CREATE INDEX idx_reviews_doctor ON public.reviews(doctor_id, created_at DESC);

-- Full-text trigram search on profile names (for doctor name search)
CREATE INDEX idx_profiles_name_trgm ON public.profiles USING gin(full_name gin_trgm_ops);

