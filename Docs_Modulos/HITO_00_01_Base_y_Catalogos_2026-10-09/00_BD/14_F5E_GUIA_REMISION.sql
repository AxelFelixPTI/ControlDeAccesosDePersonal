-- =============================================================================
-- 14_F5E_GUIA_REMISION.sql  (F5e, D-037)  ·  UNA SOLA VEZ por base
-- Qué agrega: la guía que respalda las herramientas y materiales de una persona: tipo (REMISION = guía de remisión con número,
--   MANUAL = guía manual, que a veces no trae número) y número (opcional). Va en CAF_Solicitud_Persona. Requisito: script 11. Idempotente.
-- =============================================================================
SET search_path TO "TRIANONSATELITAL_CAF_PRODD";

ALTER TABLE "CAF_Solicitud_Persona" ADD COLUMN IF NOT EXISTS "Guia_Tipo"   VARCHAR(10);
ALTER TABLE "CAF_Solicitud_Persona" ADD COLUMN IF NOT EXISTS "Guia_Numero" VARCHAR(60);

DO $$ BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'CK_CAF_Solicitud_Persona_Guia_Tipo') THEN
        ALTER TABLE "CAF_Solicitud_Persona" ADD CONSTRAINT "CK_CAF_Solicitud_Persona_Guia_Tipo"
            CHECK ("Guia_Tipo" IS NULL OR "Guia_Tipo" IN ('REMISION','MANUAL'));
    END IF;
END $$;
