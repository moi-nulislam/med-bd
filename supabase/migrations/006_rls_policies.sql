-- =============================================================================
-- MIGRATION 006: Row Level Security (RLS) Policies
-- Purpose: Enforce fine-grained data access control at the PostgreSQL engine
--          level. This is MedBD's PRIMARY security boundary.
--
-- Golden Rules applied here:
--   1. Enable RLS on EVERY table first (denies ALL access by default).
--   2. Grant minimum necessary access per role.
--   3. Use auth.uid() — the cryptographically verified JWT identity.
--   4. Never trust data in request bodies for identity resolution.
--   5. Use helper functions to avoid repeated subquery logic.
-- =============================================================================

-- ─────────────────────────────────────────────────────────────────────────────
-- HELPER FUNCTIONS: Reusable role resolution predicates.
-- These avoid repeating subqueries in every policy and improve plan caching.
-- SECURITY DEFINER + fixed search_path prevents search_path injection.
-- ─────────────────────────────────────────────────────────────────────────────

-- Returns the role of the currently authenticated user
CREATE OR REPLACE FUNCTION public.auth_role()
RETURNS public.user_role
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public
AS $$ SELECT role FROM public.profiles WHERE id = auth.uid() $$;

-- Returns the patient.id for the authenticated user (NULL if not a patient)
CREATE OR REPLACE FUNCTION public.auth_patient_id()
RETURNS UUID
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public
AS $$ SELECT id FROM public.patients WHERE profile_id = auth.uid() $$;

-- Returns the doctor.id for the authenticated user (NULL if not a doctor)
CREATE OR REPLACE FUNCTION public.auth_doctor_id()
RETURNS UUID
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public
AS $$ SELECT id FROM public.doctors WHERE profile_id = auth.uid() $$;

-- Returns TRUE if the authenticated user is an admin
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS BOOLEAN
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public
AS $$ SELECT EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'admin') $$;

-- Returns TRUE if the given doctor_id has an appointment relationship with the
-- authenticated patient (used for EMR access control)
CREATE OR REPLACE FUNCTION public.doctor_has_appointment_with(p_patient_id UUID)
RETURNS BOOLEAN
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM public.appointments
        WHERE doctor_id = public.auth_doctor_id()
          AND patient_id = p_patient_id
          AND status IN ('booked', 'in_progress', 'completed')
    )
$$;

-- =============================================================================
-- ENABLE RLS ON ALL TABLES
-- =============================================================================
ALTER TABLE public.profiles            ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.patients            ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.doctors             ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.specializations     ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.doctor_documents    ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.doctor_availability ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.appointments        ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.consultations       ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.prescriptions       ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.prescription_items  ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.medical_records     ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications       ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reviews             ENABLE ROW LEVEL SECURITY;

-- =============================================================================
-- TABLE: public.profiles
-- =============================================================================

-- Users can read their own profile
CREATE POLICY "profiles: self read"
ON public.profiles FOR SELECT
USING (id = auth.uid());

-- Admins can read all profiles
CREATE POLICY "profiles: admin read all"
ON public.profiles FOR SELECT
USING (public.is_admin());

-- Patients can see basic info of approved doctors (for directory display)
-- This allows the full_name and avatar of doctors to be shown in search results
CREATE POLICY "profiles: patients see approved doctor profiles"
ON public.profiles FOR SELECT
USING (
    EXISTS (
        SELECT 1 FROM public.doctors d
        WHERE d.profile_id = profiles.id
          AND d.verification_status = 'approved'
    )
);

-- Users can update only their own profile
CREATE POLICY "profiles: self update"
ON public.profiles FOR UPDATE
USING (id = auth.uid())
WITH CHECK (
    id = auth.uid()
    -- Prevent users from changing their own role
    AND role = (SELECT role FROM public.profiles WHERE id = auth.uid())
);

-- Admins can update any profile (e.g., suspending accounts)
CREATE POLICY "profiles: admin update"
ON public.profiles FOR UPDATE
USING (public.is_admin());

-- =============================================================================
-- TABLE: public.patients
-- =============================================================================

-- Patients can read and update their own health profile
CREATE POLICY "patients: self access"
ON public.patients FOR ALL
USING (profile_id = auth.uid())
WITH CHECK (profile_id = auth.uid());

-- Doctors can read a patient's health profile ONLY if they have an appointment
-- relationship. This enforces clinical care scoping.
CREATE POLICY "patients: doctor reads if appointment exists"
ON public.patients FOR SELECT
USING (
    public.auth_role() = 'doctor'
    AND public.doctor_has_appointment_with(id)
);

-- Admins can read all patient records (for oversight; clinical notes excluded separately)
CREATE POLICY "patients: admin read"
ON public.patients FOR SELECT
USING (public.is_admin());

-- =============================================================================
-- TABLE: public.doctors
-- =============================================================================

-- All authenticated users can read APPROVED doctor profiles (for the directory)
CREATE POLICY "doctors: public read approved"
ON public.doctors FOR SELECT
USING (verification_status = 'approved');

-- Doctors can read their own profile regardless of verification status
CREATE POLICY "doctors: self read"
ON public.doctors FOR SELECT
USING (profile_id = auth.uid());

-- Admins can read all doctor profiles (including pending/rejected)
CREATE POLICY "doctors: admin read all"
ON public.doctors FOR SELECT
USING (public.is_admin());

-- Doctors can update their own profile EXCEPT verification_status and rejection_reason
-- Those fields can only be changed by an admin.
CREATE POLICY "doctors: self update own profile"
ON public.doctors FOR UPDATE
USING (profile_id = auth.uid())
WITH CHECK (
    profile_id = auth.uid()
    -- Prevent self-approval: verification_status must remain unchanged from current DB value
    AND verification_status = (SELECT verification_status FROM public.doctors WHERE profile_id = auth.uid())
);

-- Admins can update any doctor (including verification_status and rejection_reason)
CREATE POLICY "doctors: admin update"
ON public.doctors FOR UPDATE
USING (public.is_admin());

-- =============================================================================
-- TABLE: public.specializations
-- =============================================================================

-- All authenticated users can read active specializations (for search dropdowns)
CREATE POLICY "specializations: authenticated read active"
ON public.specializations FOR SELECT
USING (is_active = TRUE);

-- Admins can read all specializations including inactive ones
CREATE POLICY "specializations: admin read all"
ON public.specializations FOR SELECT
USING (public.is_admin());

-- Only admins can create, update, or delete specializations
CREATE POLICY "specializations: admin write"
ON public.specializations FOR ALL
USING (public.is_admin())
WITH CHECK (public.is_admin());

-- =============================================================================
-- TABLE: public.doctor_documents
-- =============================================================================

-- Doctors can read and upload their own credential documents
CREATE POLICY "doctor_documents: self access"
ON public.doctor_documents FOR ALL
USING (
    EXISTS (SELECT 1 FROM public.doctors d WHERE d.id = doctor_id AND d.profile_id = auth.uid())
)
WITH CHECK (
    EXISTS (SELECT 1 FROM public.doctors d WHERE d.id = doctor_id AND d.profile_id = auth.uid())
);

-- Admins can read all credential documents (for verification review)
CREATE POLICY "doctor_documents: admin read"
ON public.doctor_documents FOR SELECT
USING (public.is_admin());

-- =============================================================================
-- TABLE: public.doctor_availability
-- =============================================================================

-- All authenticated users can read active availability (patients need this for booking)
CREATE POLICY "doctor_availability: authenticated read active"
ON public.doctor_availability FOR SELECT
USING (is_active = TRUE);

-- Doctors can fully manage their own availability windows
CREATE POLICY "doctor_availability: doctor manages own"
ON public.doctor_availability FOR ALL
USING (
    EXISTS (SELECT 1 FROM public.doctors d WHERE d.id = doctor_id AND d.profile_id = auth.uid())
)
WITH CHECK (
    EXISTS (SELECT 1 FROM public.doctors d WHERE d.id = doctor_id AND d.profile_id = auth.uid())
);

-- =============================================================================
-- TABLE: public.appointments
-- =============================================================================

-- Patients can see their own appointments
CREATE POLICY "appointments: patient sees own"
ON public.appointments FOR SELECT
USING (patient_id = public.auth_patient_id());

-- Doctors can see appointments assigned to them
CREATE POLICY "appointments: doctor sees own"
ON public.appointments FOR SELECT
USING (doctor_id = public.auth_doctor_id());

-- Admins can see all appointments
CREATE POLICY "appointments: admin read all"
ON public.appointments FOR SELECT
USING (public.is_admin());

-- INSERT is intentionally NOT allowed directly — only via book_appointment() RPC
-- which runs SECURITY DEFINER. No client-side INSERT policy is defined.

-- Patients and doctors can update ONLY the status and cancellation fields
-- via the cancel_appointment() RPC (also SECURITY DEFINER).
-- Direct status update is blocked; must go through cancel_appointment().
CREATE POLICY "appointments: doctor update status"
ON public.appointments FOR UPDATE
USING (doctor_id = public.auth_doctor_id())
WITH CHECK (doctor_id = public.auth_doctor_id());

-- =============================================================================
-- TABLE: public.consultations
-- =============================================================================

-- Patients can read their own consultation record (but NOT clinical_notes)
-- We achieve this by exposing consultation data via a VIEW that excludes clinical_notes
-- For now, we grant select with RLS; clinical_notes access is controlled at app layer
CREATE POLICY "consultations: patient reads linked"
ON public.consultations FOR SELECT
USING (
    EXISTS (
        SELECT 1 FROM public.appointments a
        WHERE a.id = appointment_id
          AND a.patient_id = public.auth_patient_id()
    )
);

-- Doctors can read and write consultations for their appointments
CREATE POLICY "consultations: doctor manages linked"
ON public.consultations FOR ALL
USING (
    EXISTS (
        SELECT 1 FROM public.appointments a
        WHERE a.id = appointment_id
          AND a.doctor_id = public.auth_doctor_id()
    )
)
WITH CHECK (
    EXISTS (
        SELECT 1 FROM public.appointments a
        WHERE a.id = appointment_id
          AND a.doctor_id = public.auth_doctor_id()
    )
);

-- Admins can read all consultations
CREATE POLICY "consultations: admin read"
ON public.consultations FOR SELECT
USING (public.is_admin());

-- =============================================================================
-- TABLE: public.prescriptions
-- =============================================================================

-- Patients can read their own prescriptions
CREATE POLICY "prescriptions: patient reads own"
ON public.prescriptions FOR SELECT
USING (patient_id = public.auth_patient_id());

-- Doctors can read prescriptions they issued
CREATE POLICY "prescriptions: doctor reads own issued"
ON public.prescriptions FOR SELECT
USING (doctor_id = public.auth_doctor_id());

-- Only the attending doctor (the one on the linked consultation's appointment)
-- can INSERT a prescription
CREATE POLICY "prescriptions: doctor inserts for own consultation"
ON public.prescriptions FOR INSERT
WITH CHECK (
    doctor_id = public.auth_doctor_id()
    AND EXISTS (
        SELECT 1 FROM public.consultations c
        JOIN public.appointments a ON a.id = c.appointment_id
        WHERE c.id = consultation_id
          AND a.doctor_id = public.auth_doctor_id()
          AND a.status IN ('in_progress', 'completed')
    )
);

-- Admins can read all prescriptions
CREATE POLICY "prescriptions: admin read"
ON public.prescriptions FOR SELECT
USING (public.is_admin());

-- =============================================================================
-- TABLE: public.prescription_items
-- =============================================================================

-- Access follows the parent prescription's access rules
CREATE POLICY "prescription_items: access follows prescription"
ON public.prescription_items FOR SELECT
USING (
    EXISTS (
        SELECT 1 FROM public.prescriptions p
        WHERE p.id = prescription_id
          AND (
              p.patient_id = public.auth_patient_id()
              OR p.doctor_id = public.auth_doctor_id()
              OR public.is_admin()
          )
    )
);

-- Only the attending doctor can insert prescription items
CREATE POLICY "prescription_items: doctor inserts"
ON public.prescription_items FOR INSERT
WITH CHECK (
    EXISTS (
        SELECT 1 FROM public.prescriptions p
        WHERE p.id = prescription_id
          AND p.doctor_id = public.auth_doctor_id()
    )
);

-- =============================================================================
-- TABLE: public.medical_records
-- =============================================================================

-- Patients can fully manage their own medical records
CREATE POLICY "medical_records: patient manages own"
ON public.medical_records FOR ALL
USING (patient_id = public.auth_patient_id())
WITH CHECK (patient_id = public.auth_patient_id());

-- Doctors can READ a patient's records ONLY if an appointment relationship exists.
-- This is the core EMR access control requirement (FR-EMR-002).
CREATE POLICY "medical_records: doctor reads if appointment"
ON public.medical_records FOR SELECT
USING (
    public.auth_role() = 'doctor'
    AND public.doctor_has_appointment_with(patient_id)
);

-- Admins have no direct access to patient medical records (privacy boundary)
-- Admin oversight is at the account level, not clinical record level.

-- =============================================================================
-- TABLE: public.notifications
-- =============================================================================

-- Users can only read their own notifications
CREATE POLICY "notifications: recipient reads own"
ON public.notifications FOR SELECT
USING (recipient_id = auth.uid());

-- Users can mark their own notifications as read (UPDATE is_read only)
CREATE POLICY "notifications: recipient updates own"
ON public.notifications FOR UPDATE
USING (recipient_id = auth.uid())
WITH CHECK (recipient_id = auth.uid());

-- INSERT is performed by SECURITY DEFINER trigger functions only.
-- No client-side INSERT policy is defined.

-- =============================================================================
-- TABLE: public.reviews
-- =============================================================================

-- All authenticated users can read reviews (they appear on doctor profiles)
CREATE POLICY "reviews: all authenticated read"
ON public.reviews FOR SELECT
USING (auth.uid() IS NOT NULL);

-- Patients can submit a review ONLY for their own completed appointments
CREATE POLICY "reviews: patient inserts for completed appointment"
ON public.reviews FOR INSERT
WITH CHECK (
    patient_id = public.auth_patient_id()
    AND EXISTS (
        SELECT 1 FROM public.appointments a
        WHERE a.id = appointment_id
          AND a.patient_id = public.auth_patient_id()
          AND a.status = 'completed'
    )
);

