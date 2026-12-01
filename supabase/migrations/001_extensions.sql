-- =============================================================================
-- MIGRATION 001: Extensions
-- Purpose: Enable all required PostgreSQL extensions before schema creation.
-- Run in: Supabase SQL Editor (once per project)
-- =============================================================================

-- btree_gist: Required for GiST Exclusion Constraints on appointment intervals.
-- This is the foundation of our double-booking prevention system.
CREATE EXTENSION IF NOT EXISTS btree_gist;

-- pgcrypto: Provides gen_random_uuid() for UUID generation as a fallback.
-- Supabase already provides uuid_generate_v4() but this is more portable.
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- pg_trgm: Enables trigram-based fuzzy text search for the doctor directory.
-- Allows ILIKE-style searches to use GIN indexes efficiently.
CREATE EXTENSION IF NOT EXISTS pg_trgm;

