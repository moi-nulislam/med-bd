-- =============================================================================
-- MIGRATION 005: Functions, Triggers, and Stored Procedures
-- Purpose: Automate profile creation, audit timestamps, review aggregation,
--          notification dispatch, and implement the concurrency-safe
--          appointment booking RPC.
-- =============================================================================

-- ─────────────────────────────────────────────────────────────────────────────
-- FUNCTION: handle_new_user()
-- Purpose: Automatically creates a public.profiles row whenever a new user
--          registers via Supabase Auth. The role is passed as user_metadata.
--          This decouples profile creation from the Flutter app — it happens
--          atomically in the same transaction as the auth.users insert.
-- Trigger: AFTER INSERT ON auth.users
-- ─────────────────────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER                      -- Runs with owner privileges to bypass RLS
SET search_path = public             -- Prevents search_path injection attacks
AS $$
DECLARE
    user_role_val public.user_role;
BEGIN
    -- Extract role from metadata passed during signup
    -- Defaults to 'patient' if not specified
    user_role_val := COALESCE(
        (NEW.raw_user_meta_data->>'role')::public.user_role,
        'patient'
    );

    -- Prevent non-standard roles from being self-assigned
    -- Admin accounts must be created by an existing admin, not via signup
    IF user_role_val = 'admin' THEN
        user_role_val := 'patient';
    END IF;

    INSERT INTO public.profiles (id, full_name, phone_number, role)
    VALUES (
        NEW.id,
        COALESCE(NEW.raw_user_meta_data->>'full_name', 'User'),
        NEW.raw_user_meta_data->>'phone_number',
        user_role_val
    );

    -- If registering as a doctor, also create the doctors stub row
    IF user_role_val = 'doctor' THEN
        INSERT INTO public.doctors (profile_id, bmdc_number, qualifications, consultation_fee)
        VALUES (NEW.id, 'PENDING', 'PENDING', 0);
    END IF;

    -- If registering as a patient, also create the patients stub row
    IF user_role_val = 'patient' THEN
        INSERT INTO public.patients (profile_id)
        VALUES (NEW.id);
    END IF;

    RETURN NEW;
END;
$$;

-- Attach trigger to auth.users
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- ─────────────────────────────────────────────────────────────────────────────
-- FUNCTION: update_updated_at()
-- Purpose: Generic trigger function that sets updated_at = NOW() on any row
--          update. Attached to all tables with an updated_at column.
-- ─────────────────────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.update_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$;

-- Attach to all tables with updated_at
CREATE TRIGGER trg_profiles_updated_at
    BEFORE UPDATE ON public.profiles
    FOR EACH ROW EXECUTE FUNCTION public.update_updated_at();

CREATE TRIGGER trg_doctors_updated_at
    BEFORE UPDATE ON public.doctors
    FOR EACH ROW EXECUTE FUNCTION public.update_updated_at();

CREATE TRIGGER trg_patients_updated_at
    BEFORE UPDATE ON public.patients
    FOR EACH ROW EXECUTE FUNCTION public.update_updated_at();

CREATE TRIGGER trg_appointments_updated_at
    BEFORE UPDATE ON public.appointments
    FOR EACH ROW EXECUTE FUNCTION public.update_updated_at();

CREATE TRIGGER trg_consultations_updated_at
    BEFORE UPDATE ON public.consultations
    FOR EACH ROW EXECUTE FUNCTION public.update_updated_at();

-- ─────────────────────────────────────────────────────────────────────────────
-- FUNCTION: update_doctor_average_rating()
-- Purpose: Recalculates a doctor's average_rating and total_reviews
--          atomically whenever a new review is inserted.
-- Trigger: AFTER INSERT ON public.reviews
-- ─────────────────────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.update_doctor_average_rating()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    UPDATE public.doctors
    SET
        average_rating = (
            SELECT ROUND(AVG(rating)::NUMERIC, 2)
            FROM public.reviews
            WHERE doctor_id = NEW.doctor_id
        ),
        total_reviews = (
            SELECT COUNT(*)
            FROM public.reviews
            WHERE doctor_id = NEW.doctor_id
        )
    WHERE id = NEW.doctor_id;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_update_doctor_rating
    AFTER INSERT ON public.reviews
    FOR EACH ROW EXECUTE FUNCTION public.update_doctor_average_rating();

-- ─────────────────────────────────────────────────────────────────────────────
-- FUNCTION: notify_appointment_parties()
-- Purpose: Automatically inserts notification records for both the doctor
--          and the patient when an appointment is booked or cancelled.
-- Trigger: AFTER INSERT OR UPDATE ON public.appointments
-- ─────────────────────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.notify_appointment_parties()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    patient_profile_id UUID;
    doctor_profile_id  UUID;
    doctor_name        TEXT;
    patient_name       TEXT;
BEGIN
    -- Resolve profile IDs from patient_id and doctor_id
    SELECT p.profile_id INTO patient_profile_id
    FROM public.patients p WHERE p.id = NEW.patient_id;

    SELECT d.profile_id INTO doctor_profile_id
    FROM public.doctors d WHERE d.id = NEW.doctor_id;

    -- Resolve display names
    SELECT pr.full_name INTO patient_name
    FROM public.profiles pr WHERE pr.id = patient_profile_id;

    SELECT pr.full_name INTO doctor_name
    FROM public.profiles pr WHERE pr.id = doctor_profile_id;

    -- Notify on new appointment booking
    IF TG_OP = 'INSERT' THEN
        -- Notify the doctor
        INSERT INTO public.notifications
            (recipient_id, type, title, body, related_entity_id, related_entity_type)
        VALUES (
            doctor_profile_id,
            'appointment_booked',
            'New Appointment Booked',
            patient_name || ' has booked an appointment on ' ||
                TO_CHAR(NEW.scheduled_start AT TIME ZONE 'Asia/Dhaka', 'Mon DD, YYYY at HH12:MI AM'),
            NEW.id,
            'appointment'
        );

        -- Notify the patient
        INSERT INTO public.notifications
            (recipient_id, type, title, body, related_entity_id, related_entity_type)
        VALUES (
            patient_profile_id,
            'appointment_confirmed',
            'Appointment Confirmed',
            'Your appointment with Dr. ' || doctor_name || ' on ' ||
                TO_CHAR(NEW.scheduled_start AT TIME ZONE 'Asia/Dhaka', 'Mon DD, YYYY at HH12:MI AM') ||
                ' is confirmed.',
            NEW.id,
            'appointment'
        );
    END IF;

    -- Notify on cancellation
    IF TG_OP = 'UPDATE' AND NEW.status = 'cancelled' AND OLD.status <> 'cancelled' THEN
        -- Notify the doctor
        INSERT INTO public.notifications
            (recipient_id, type, title, body, related_entity_id, related_entity_type)
        VALUES (
            doctor_profile_id,
            'appointment_cancelled',
            'Appointment Cancelled',
            'Appointment with ' || patient_name || ' on ' ||
                TO_CHAR(NEW.scheduled_start AT TIME ZONE 'Asia/Dhaka', 'Mon DD, YYYY at HH12:MI AM') ||
                ' has been cancelled.',
            NEW.id,
            'appointment'
        );

        -- Notify the patient
        INSERT INTO public.notifications
            (recipient_id, type, title, body, related_entity_id, related_entity_type)
        VALUES (
            patient_profile_id,
            'appointment_cancelled',
            'Appointment Cancelled',
            'Your appointment with Dr. ' || doctor_name || ' on ' ||
                TO_CHAR(NEW.scheduled_start AT TIME ZONE 'Asia/Dhaka', 'Mon DD, YYYY at HH12:MI AM') ||
                ' has been cancelled.',
            NEW.id,
            'appointment'
        );
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_appointment_notifications
    AFTER INSERT OR UPDATE ON public.appointments
    FOR EACH ROW EXECUTE FUNCTION public.notify_appointment_parties();

-- ─────────────────────────────────────────────────────────────────────────────
-- FUNCTION: notify_doctor_verification()
-- Purpose: Sends a notification to the doctor when their account is approved
--          or rejected by an administrator.
-- Trigger: AFTER UPDATE ON public.doctors (when verification_status changes)
-- ─────────────────────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.notify_doctor_verification()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    -- Only fire when verification_status actually changes
    IF OLD.verification_status = NEW.verification_status THEN
        RETURN NEW;
    END IF;

    IF NEW.verification_status = 'approved' THEN
        INSERT INTO public.notifications
            (recipient_id, type, title, body)
        VALUES (
            NEW.profile_id,
            'doctor_approved',
            'Your Account Has Been Approved! 🎉',
            'Congratulations! Your credentials have been verified. You can now set your availability and accept patient appointments.'
        );
    END IF;

    IF NEW.verification_status = 'rejected' THEN
        INSERT INTO public.notifications
            (recipient_id, type, title, body)
        VALUES (
            NEW.profile_id,
            'doctor_rejected',
            'Credential Verification Update',
            'Your credential submission requires revision. Reason: ' ||
                COALESCE(NEW.rejection_reason, 'No reason provided. Please contact support.')
        );
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_doctor_verification_notification
    AFTER UPDATE ON public.doctors
    FOR EACH ROW EXECUTE FUNCTION public.notify_doctor_verification();

-- ─────────────────────────────────────────────────────────────────────────────
-- FUNCTION: book_appointment(p_doctor_id, p_scheduled_start, p_scheduled_end, p_symptoms)
-- Purpose: THE CORE CONCURRENCY-SAFE BOOKING PROCEDURE.
--          This is the ONLY authorized way for a patient to create an appointment.
--          It runs with SECURITY DEFINER to execute the GiST-protected INSERT.
--
-- Engineering Note:
--   SECURITY DEFINER means this function temporarily uses the function owner's
--   database privileges. The calling JWT user (patient) cannot directly INSERT
--   into public.appointments — they must call this controlled function.
--   The GiST exclusion constraint is what guarantees atomic slot uniqueness.
-- ─────────────────────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.book_appointment(
    p_doctor_id         UUID,
    p_scheduled_start   TIMESTAMPTZ,
    p_scheduled_end     TIMESTAMPTZ,
    p_symptoms          TEXT DEFAULT NULL
)
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_patient_id    UUID;
    v_doctor        RECORD;
    v_appointment   RECORD;
BEGIN
    -- Step 1: Resolve the calling patient's ID from their JWT identity
    SELECT id INTO v_patient_id
    FROM public.patients
    WHERE profile_id = auth.uid();

    IF v_patient_id IS NULL THEN
        RETURN json_build_object(
            'success', false,
            'error_code', 'NOT_A_PATIENT',
            'message', 'Only patient accounts can book appointments.'
        );
    END IF;

    -- Step 2: Validate the doctor exists and is approved
    SELECT * INTO v_doctor
    FROM public.doctors
    WHERE id = p_doctor_id AND verification_status = 'approved';

    IF v_doctor IS NULL THEN
        RETURN json_build_object(
            'success', false,
            'error_code', 'DOCTOR_NOT_AVAILABLE',
            'message', 'The selected doctor is not available for booking.'
        );
    END IF;

    -- Step 3: Validate the requested time window
    IF p_scheduled_start >= p_scheduled_end THEN
        RETURN json_build_object(
            'success', false,
            'error_code', 'INVALID_TIME_RANGE',
            'message', 'Appointment start time must be before end time.'
        );
    END IF;

    IF p_scheduled_start <= NOW() THEN
        RETURN json_build_object(
            'success', false,
            'error_code', 'PAST_TIME_SLOT',
            'message', 'You cannot book appointments in the past.'
        );
    END IF;

    -- Step 4: Attempt the INSERT
    -- The GiST exclusion constraint will raise a PostgreSQL error (SQLSTATE 23P01)
    -- if any overlapping non-cancelled appointment exists for this doctor.
    INSERT INTO public.appointments (
        patient_id, doctor_id,
        scheduled_start, scheduled_end,
        symptoms_description
    )
    VALUES (
        v_patient_id, p_doctor_id,
        p_scheduled_start, p_scheduled_end,
        p_symptoms
    )
    RETURNING * INTO v_appointment;

    -- Step 5: Create the consultation record immediately
    INSERT INTO public.consultations (appointment_id)
    VALUES (v_appointment.id);

    RETURN json_build_object(
        'success', true,
        'appointment_id', v_appointment.id,
        'scheduled_start', v_appointment.scheduled_start,
        'scheduled_end', v_appointment.scheduled_end,
        'status', v_appointment.status
    );

EXCEPTION
    -- Catch the GiST exclusion violation specifically
    WHEN exclusion_violation THEN
        RETURN json_build_object(
            'success', false,
            'error_code', 'SLOT_CONFLICT',
            'message', 'This time slot was just booked by another patient. Please select a different slot.'
        );
    WHEN OTHERS THEN
        RETURN json_build_object(
            'success', false,
            'error_code', 'BOOKING_FAILED',
            'message', 'An unexpected error occurred. Please try again.'
        );
END;
$$;

-- ─────────────────────────────────────────────────────────────────────────────
-- FUNCTION: get_available_slots(p_doctor_id, p_date)
-- Purpose: Computes available booking slots for a doctor on a given date.
--          Subtracts already-booked intervals from the doctor's weekly schedule.
--          Returns a list of {slot_start, slot_end, is_available} records.
-- ─────────────────────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.get_available_slots(
    p_doctor_id UUID,
    p_date      DATE
)
RETURNS TABLE(
    slot_start  TIMESTAMPTZ,
    slot_end    TIMESTAMPTZ,
    is_available BOOLEAN
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_day_name  public.day_of_week;
    v_avail     RECORD;
    v_slot_start TIMESTAMPTZ;
    v_slot_end   TIMESTAMPTZ;
BEGIN
    -- Map PostgreSQL DOW (0=Sunday) to our day_of_week enum
    v_day_name := (ARRAY[
        'sunday','monday','tuesday','wednesday',
        'thursday','friday','saturday'
    ])[EXTRACT(DOW FROM p_date)::INT + 1]::public.day_of_week;

    -- Iterate over all active availability windows for this doctor on this day
    FOR v_avail IN
        SELECT * FROM public.doctor_availability
        WHERE doctor_id = p_doctor_id
          AND day_of_week = v_day_name
          AND is_active = TRUE
    LOOP
        v_slot_start := p_date + v_avail.start_time;

        -- Generate individual slots within this availability window
        WHILE v_slot_start + (v_avail.slot_duration_minutes || ' minutes')::INTERVAL
              <= p_date + v_avail.end_time
        LOOP
            v_slot_end := v_slot_start +
                (v_avail.slot_duration_minutes || ' minutes')::INTERVAL;

            -- Check if this slot overlaps with any existing appointment
            slot_start   := v_slot_start;
            slot_end     := v_slot_end;
            is_available := NOT EXISTS (
                SELECT 1 FROM public.appointments a
                WHERE a.doctor_id = p_doctor_id
                  AND a.status <> 'cancelled'
                  AND a.appointment_interval &&
                      tstzrange(v_slot_start, v_slot_end, '[)')
            );

            RETURN NEXT;

            v_slot_start := v_slot_end;
        END LOOP;
    END LOOP;
END;
$$;

-- ─────────────────────────────────────────────────────────────────────────────
-- FUNCTION: cancel_appointment(p_appointment_id, p_reason)
-- Purpose: Safe cancellation with business rule enforcement:
--          - Only patient or attending doctor can cancel
--          - Cannot cancel if already completed or already cancelled
--          - Cannot cancel within 2 hours of scheduled start (by patient)
-- ─────────────────────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.cancel_appointment(
    p_appointment_id UUID,
    p_reason         TEXT DEFAULT 'No reason provided'
)
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_appointment   RECORD;
    v_caller_role   public.user_role;
    v_patient_pid   UUID;
    v_doctor_pid    UUID;
BEGIN
    -- Fetch caller's role
    SELECT role INTO v_caller_role
    FROM public.profiles WHERE id = auth.uid();

    -- Fetch the appointment
    SELECT a.*,
           pat.profile_id AS patient_profile_id,
           doc.profile_id AS doctor_profile_id
    INTO v_appointment
    FROM public.appointments a
    JOIN public.patients pat ON pat.id = a.patient_id
    JOIN public.doctors doc ON doc.id = a.doctor_id
    WHERE a.id = p_appointment_id;

    IF v_appointment IS NULL THEN
        RETURN json_build_object('success', false, 'error_code', 'NOT_FOUND',
            'message', 'Appointment not found.');
    END IF;

    -- Authorization: only the patient or doctor in this appointment can cancel
    IF auth.uid() NOT IN (v_appointment.patient_profile_id, v_appointment.doctor_profile_id)
       AND v_caller_role <> 'admin' THEN
        RETURN json_build_object('success', false, 'error_code', 'UNAUTHORIZED',
            'message', 'You are not authorized to cancel this appointment.');
    END IF;

    -- Business rule: cannot cancel a completed appointment
    IF v_appointment.status = 'completed' THEN
        RETURN json_build_object('success', false, 'error_code', 'ALREADY_COMPLETED',
            'message', 'Completed appointments cannot be cancelled.');
    END IF;

    -- Business rule: cannot cancel twice
    IF v_appointment.status = 'cancelled' THEN
        RETURN json_build_object('success', false, 'error_code', 'ALREADY_CANCELLED',
            'message', 'This appointment is already cancelled.');
    END IF;

    -- Business rule: patients cannot cancel within 2 hours of start
    IF v_caller_role = 'patient'
       AND v_appointment.scheduled_start - NOW() < INTERVAL '2 hours' THEN
        RETURN json_build_object('success', false, 'error_code', 'TOO_LATE_TO_CANCEL',
            'message', 'Appointments can only be cancelled at least 2 hours before the scheduled time.');
    END IF;

    -- Execute the cancellation
    UPDATE public.appointments
    SET status = 'cancelled',
        cancellation_reason = p_reason,
        cancelled_by = v_caller_role
    WHERE id = p_appointment_id;

    RETURN json_build_object('success', true, 'message', 'Appointment successfully cancelled.');
END;
$$;

