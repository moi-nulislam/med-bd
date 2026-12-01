-- =============================================================================
-- MIGRATION 007: Supabase Storage Bucket Configuration
-- Purpose: Create private storage buckets and their access policies.
--
-- Storage Architecture:
--   - 'doctor-credentials': Doctor's BMDC certificates and identity docs.
--     Access: Doctor (own files only) + Admin (all files for verification).
--   - 'patient-records': Patient uploaded lab reports, imaging, etc.
--     Access: Patient (own files) + Doctor (if appointment relationship exists).
--   - 'prescription-pdfs': Generated prescription PDF files.
--     Access: Patient (own) + Doctor (issued by).
--   - 'avatars': User profile pictures.
--     Access: Public read, authenticated write (own path only).
--
-- SECURITY RULE: Never use public buckets for medical data.
-- All medical files must be accessed via time-limited signed URLs only.
-- =============================================================================

-- ─────────────────────────────────────────────────────────────────────────────
-- BUCKET CREATION
-- Run these via Supabase Dashboard > Storage > New Bucket, OR via the
-- Management API / supabase CLI.
-- ─────────────────────────────────────────────────────────────────────────────

-- In Supabase SQL Editor, storage bucket creation uses the storage schema:
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES
(
    'doctor-credentials',
    'doctor-credentials',
    FALSE,                          -- PRIVATE: No public URL access
    5242880,                        -- 5 MB limit per file
    ARRAY['image/jpeg', 'image/png', 'application/pdf']
),
(
    'patient-records',
    'patient-records',
    FALSE,                          -- PRIVATE: Strict clinical data
    10485760,                       -- 10 MB limit per file
    ARRAY['image/jpeg', 'image/png', 'application/pdf', 'image/webp']
),
(
    'prescription-pdfs',
    'prescription-pdfs',
    FALSE,                          -- PRIVATE: Medical documents
    5242880,                        -- 5 MB limit
    ARRAY['application/pdf']
),
(
    'avatars',
    'avatars',
    TRUE,                           -- PUBLIC: Profile pictures are not sensitive
    2097152,                        -- 2 MB limit
    ARRAY['image/jpeg', 'image/png', 'image/webp']
)
ON CONFLICT (id) DO NOTHING;

-- =============================================================================
-- STORAGE RLS POLICIES
-- =============================================================================

-- ─────────────────────────────────────────────────────────────────────────────
-- BUCKET: doctor-credentials
-- Path convention: doctor-credentials/{doctor_id}/{filename}
-- ─────────────────────────────────────────────────────────────────────────────

-- Doctors can upload their own credential files
CREATE POLICY "doctor_credentials: doctor upload own"
ON storage.objects FOR INSERT
WITH CHECK (
    bucket_id = 'doctor-credentials'
    AND auth.uid() IS NOT NULL
    AND (storage.foldername(name))[1] = (
        SELECT id::TEXT FROM public.doctors WHERE profile_id = auth.uid()
    )
);

-- Doctors can read their own credential files
CREATE POLICY "doctor_credentials: doctor read own"
ON storage.objects FOR SELECT
USING (
    bucket_id = 'doctor-credentials'
    AND (storage.foldername(name))[1] = (
        SELECT id::TEXT FROM public.doctors WHERE profile_id = auth.uid()
    )
);

-- Admins can read ALL credential files (for verification review)
CREATE POLICY "doctor_credentials: admin read all"
ON storage.objects FOR SELECT
USING (
    bucket_id = 'doctor-credentials'
    AND public.is_admin()
);

-- Doctors can delete and replace their own files (before approval)
CREATE POLICY "doctor_credentials: doctor delete own"
ON storage.objects FOR DELETE
USING (
    bucket_id = 'doctor-credentials'
    AND (storage.foldername(name))[1] = (
        SELECT id::TEXT FROM public.doctors WHERE profile_id = auth.uid()
    )
    -- Cannot delete after approved (files are evidence of credentials)
    AND (
        SELECT verification_status FROM public.doctors WHERE profile_id = auth.uid()
    ) = 'pending'
);

-- ─────────────────────────────────────────────────────────────────────────────
-- BUCKET: patient-records
-- Path convention: patient-records/{patient_id}/{filename}
-- ─────────────────────────────────────────────────────────────────────────────

-- Patients can upload their own medical documents
CREATE POLICY "patient_records: patient upload own"
ON storage.objects FOR INSERT
WITH CHECK (
    bucket_id = 'patient-records'
    AND (storage.foldername(name))[1] = (
        SELECT id::TEXT FROM public.patients WHERE profile_id = auth.uid()
    )
);

-- Patients can read their own files
CREATE POLICY "patient_records: patient read own"
ON storage.objects FOR SELECT
USING (
    bucket_id = 'patient-records'
    AND (storage.foldername(name))[1] = (
        SELECT id::TEXT FROM public.patients WHERE profile_id = auth.uid()
    )
);

-- Doctors can read patient files IF they have an appointment relationship
CREATE POLICY "patient_records: doctor reads if appointment"
ON storage.objects FOR SELECT
USING (
    bucket_id = 'patient-records'
    AND public.auth_role() = 'doctor'
    AND public.doctor_has_appointment_with(
        (storage.foldername(name))[1]::UUID
    )
);

-- Patients can delete their own files
CREATE POLICY "patient_records: patient delete own"
ON storage.objects FOR DELETE
USING (
    bucket_id = 'patient-records'
    AND (storage.foldername(name))[1] = (
        SELECT id::TEXT FROM public.patients WHERE profile_id = auth.uid()
    )
);

-- ─────────────────────────────────────────────────────────────────────────────
-- BUCKET: prescription-pdfs
-- Path convention: prescription-pdfs/{prescription_id}/{filename}
-- ─────────────────────────────────────────────────────────────────────────────

-- Doctors can upload prescription PDFs for their own issued prescriptions
CREATE POLICY "prescription_pdfs: doctor upload own"
ON storage.objects FOR INSERT
WITH CHECK (
    bucket_id = 'prescription-pdfs'
    AND EXISTS (
        SELECT 1 FROM public.prescriptions p
        WHERE p.id = (storage.foldername(name))[1]::UUID
          AND p.doctor_id = public.auth_doctor_id()
    )
);

-- Patients can read their own prescription PDFs
CREATE POLICY "prescription_pdfs: patient reads own"
ON storage.objects FOR SELECT
USING (
    bucket_id = 'prescription-pdfs'
    AND EXISTS (
        SELECT 1 FROM public.prescriptions p
        WHERE p.id = (storage.foldername(name))[1]::UUID
          AND p.patient_id = public.auth_patient_id()
    )
);

-- Doctors can read PDFs for prescriptions they issued
CREATE POLICY "prescription_pdfs: doctor reads own issued"
ON storage.objects FOR SELECT
USING (
    bucket_id = 'prescription-pdfs'
    AND EXISTS (
        SELECT 1 FROM public.prescriptions p
        WHERE p.id = (storage.foldername(name))[1]::UUID
          AND p.doctor_id = public.auth_doctor_id()
    )
);

-- ─────────────────────────────────────────────────────────────────────────────
-- BUCKET: avatars
-- Path convention: avatars/{user_id}/{filename}
-- Public read (profile pictures), private write (own path only)
-- ─────────────────────────────────────────────────────────────────────────────

CREATE POLICY "avatars: authenticated upload own"
ON storage.objects FOR INSERT
WITH CHECK (
    bucket_id = 'avatars'
    AND (storage.foldername(name))[1] = auth.uid()::TEXT
);

CREATE POLICY "avatars: authenticated update own"
ON storage.objects FOR UPDATE
USING (
    bucket_id = 'avatars'
    AND (storage.foldername(name))[1] = auth.uid()::TEXT
);

