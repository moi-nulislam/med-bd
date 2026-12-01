-- =============================================================================
-- MIGRATION 008: Seed Data
-- Purpose: Populate initial medical specialization taxonomy.
--          This is essential for the application to function from day one —
--          doctors must be able to select a specialization during registration.
-- =============================================================================

INSERT INTO public.specializations (name, description, icon_name, is_active) VALUES
('General Practice',         'Primary care for common illnesses and preventive health.',       'medical_services',     TRUE),
('Cardiology',               'Heart and cardiovascular system disorders.',                     'favorite',             TRUE),
('Dermatology',              'Skin, hair, and nail conditions.',                               'spa',                  TRUE),
('Pediatrics',               'Medical care for children from birth to adolescence.',           'child_care',           TRUE),
('Orthopedics',              'Bone, joint, ligament, and muscle disorders.',                   'accessibility_new',    TRUE),
('Neurology',                'Brain, spinal cord, and nervous system conditions.',             'psychology',           TRUE),
('Psychiatry',               'Mental health, behavioral, and emotional disorders.',            'self_improvement',     TRUE),
('Gynecology & Obstetrics',  'Female reproductive health, pregnancy, and childbirth.',        'pregnant_woman',       TRUE),
('Ophthalmology',            'Eye diseases, vision disorders, and surgery.',                   'visibility',           TRUE),
('ENT',                      'Ear, nose, and throat disorders.',                               'hearing',              TRUE),
('Gastroenterology',         'Digestive system disorders including stomach and intestines.',   'lunch_dining',         TRUE),
('Endocrinology',            'Hormonal and metabolic conditions including diabetes.',          'science',              TRUE),
('Pulmonology',              'Lung and respiratory system disorders.',                         'air',                  TRUE),
('Nephrology',               'Kidney diseases and urinary tract disorders.',                   'water_drop',           TRUE),
('Oncology',                 'Cancer diagnosis and treatment.',                                'biotech',              TRUE),
('Rheumatology',             'Autoimmune and joint/connective tissue disorders.',              'accessibility',        TRUE),
('Urology',                  'Urinary tract and male reproductive system disorders.',          'health_and_safety',    TRUE),
('Hematology',               'Blood disorders including anemia and clotting conditions.',     'bloodtype',            TRUE),
('Allergy & Immunology',     'Allergic reactions and immune system disorders.',               'coronavirus',          TRUE),
('Dentistry',                'Oral health, teeth, and gum care.',                             'emoji_emotions',       TRUE)
ON CONFLICT (name) DO NOTHING;

