-- =============================================================================
-- MIGRATION 009: Registration Metadata Sync in handle_new_user()
-- Purpose:
--   1. Persist full registration details (patient health profile & doctor
--      credentials) atomically when auth.users is created, even if email
--      confirmation delays the client's authenticated session.
--   2. Prevent UNIQUE constraint collisions on public.doctors(bmdc_number)
--      when multiple doctors register before updating their stub row.
-- =============================================================================

CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    user_role_val        public.user_role;
    v_full_name          TEXT;
    v_phone              TEXT;
    v_bmdc               TEXT;
    v_qualifications     TEXT;
    v_hospital           TEXT;
    v_bio                TEXT;
    v_exp_years          SMALLINT;
    v_fee                NUMERIC(10, 2);
    v_spec_name          TEXT;
    v_spec_id            UUID;
    v_dob                DATE;
    v_gender             public.gender;
    v_blood_group        public.blood_group;
    v_emergency_name     TEXT;
    v_emergency_phone    TEXT;
    v_allergies          TEXT[];
    v_conditions         TEXT[];
BEGIN
    -- Resolve role safely (never allow self-assigned admin via signup)
    BEGIN
        user_role_val := COALESCE(
            (NEW.raw_user_meta_data->>'role')::public.user_role,
            'patient'
        );
    EXCEPTION WHEN OTHERS THEN
        user_role_val := 'patient';
    END;

    IF user_role_val = 'admin' THEN
        user_role_val := 'patient';
    END IF;

    v_full_name := NULLIF(TRIM(COALESCE(NEW.raw_user_meta_data->>'full_name', '')), '');
    IF v_full_name IS NULL OR char_length(v_full_name) < 2 THEN
        v_full_name := 'MedBD User';
    END IF;

    v_phone := NULLIF(TRIM(COALESCE(NEW.raw_user_meta_data->>'phone_number', '')), '');
    IF v_phone IS NOT NULL AND v_phone !~ '^(\+880|0)[0-9]{10}$' THEN
        v_phone := NULL;
    END IF;

    INSERT INTO public.profiles (id, full_name, phone_number, role)
    VALUES (NEW.id, v_full_name, v_phone, user_role_val)
    ON CONFLICT (id) DO UPDATE SET
        full_name    = EXCLUDED.full_name,
        phone_number = COALESCE(EXCLUDED.phone_number, public.profiles.phone_number);

    -- Doctor registration row
    IF user_role_val = 'doctor' THEN
        v_bmdc := NULLIF(TRIM(COALESCE(NEW.raw_user_meta_data->>'bmdc_number', '')), '');
        IF v_bmdc IS NULL OR char_length(v_bmdc) < 4 THEN
            v_bmdc := 'PENDING-' || SUBSTR(NEW.id::TEXT, 1, 8);
        END IF;

        v_qualifications := NULLIF(TRIM(COALESCE(NEW.raw_user_meta_data->>'qualifications', '')), '');
        IF v_qualifications IS NULL OR char_length(v_qualifications) < 5 THEN
            v_qualifications := 'MBBS (Pending Verification)';
        END IF;

        v_hospital := NULLIF(TRIM(COALESCE(NEW.raw_user_meta_data->>'hospital_affiliation', '')), '');
        v_bio := NULLIF(TRIM(COALESCE(NEW.raw_user_meta_data->>'bio', '')), '');

        BEGIN
            v_exp_years := GREATEST(0, COALESCE((NEW.raw_user_meta_data->>'experience_years')::SMALLINT, 0));
        EXCEPTION WHEN OTHERS THEN
            v_exp_years := 0;
        END;

        BEGIN
            v_fee := GREATEST(0, COALESCE((NEW.raw_user_meta_data->>'consultation_fee')::NUMERIC(10, 2), 0));
        EXCEPTION WHEN OTHERS THEN
            v_fee := 0;
        END;

        v_spec_name := NULLIF(TRIM(COALESCE(NEW.raw_user_meta_data->>'specialization', '')), '');
        IF v_spec_name IS NOT NULL THEN
            SELECT id INTO v_spec_id
            FROM public.specializations
            WHERE LOWER(name) = LOWER(v_spec_name)
            LIMIT 1;
        END IF;

        INSERT INTO public.doctors (
            profile_id,
            specialization_id,
            bmdc_number,
            qualifications,
            experience_years,
            hospital_affiliation,
            bio,
            consultation_fee
        )
        VALUES (
            NEW.id,
            v_spec_id,
            v_bmdc,
            v_qualifications,
            v_exp_years,
            v_hospital,
            v_bio,
            v_fee
        )
        ON CONFLICT (profile_id) DO NOTHING;
    END IF;

    -- Patient registration row
    IF user_role_val = 'patient' THEN
        BEGIN
            v_dob := NULLIF(TRIM(COALESCE(NEW.raw_user_meta_data->>'date_of_birth', '')), '')::DATE;
        EXCEPTION WHEN OTHERS THEN
            v_dob := NULL;
        END;

        BEGIN
            v_gender := NULLIF(TRIM(COALESCE(NEW.raw_user_meta_data->>'gender', '')), '')::public.gender;
        EXCEPTION WHEN OTHERS THEN
            v_gender := NULL;
        END;

        BEGIN
            v_blood_group := COALESCE(
                NULLIF(TRIM(COALESCE(NEW.raw_user_meta_data->>'blood_group', '')), '')::public.blood_group,
                'unknown'
            );
        EXCEPTION WHEN OTHERS THEN
            v_blood_group := 'unknown';
        END;

        v_emergency_name := NULLIF(TRIM(COALESCE(NEW.raw_user_meta_data->>'emergency_contact_name', '')), '');
        v_emergency_phone := NULLIF(TRIM(COALESCE(NEW.raw_user_meta_data->>'emergency_contact_phone', '')), '');
        IF v_emergency_phone IS NOT NULL AND v_emergency_phone !~ '^(\+880|0)[0-9]{10}$' THEN
            v_emergency_phone := NULL;
        END IF;

        BEGIN
            SELECT COALESCE(ARRAY_AGG(elem), '{}')
            INTO v_allergies
            FROM jsonb_array_elements_text(COALESCE(NEW.raw_user_meta_data->'allergies', '[]'::jsonb)) AS elem;
        EXCEPTION WHEN OTHERS THEN
            v_allergies := '{}';
        END;

        BEGIN
            SELECT COALESCE(ARRAY_AGG(elem), '{}')
            INTO v_conditions
            FROM jsonb_array_elements_text(COALESCE(NEW.raw_user_meta_data->'chronic_conditions', '[]'::jsonb)) AS elem;
        EXCEPTION WHEN OTHERS THEN
            v_conditions := '{}';
        END;

        INSERT INTO public.patients (
            profile_id,
            date_of_birth,
            gender,
            blood_group,
            allergies,
            chronic_conditions,
            emergency_contact_name,
            emergency_contact_phone
        )
        VALUES (
            NEW.id,
            v_dob,
            v_gender,
            v_blood_group,
            COALESCE(v_allergies, '{}'),
            COALESCE(v_conditions, '{}'),
            v_emergency_name,
            v_emergency_phone
        )
        ON CONFLICT (profile_id) DO NOTHING;
    END IF;

    RETURN NEW;
END;
$$;
