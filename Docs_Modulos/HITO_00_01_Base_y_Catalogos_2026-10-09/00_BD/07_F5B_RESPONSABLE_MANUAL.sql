-- =============================================================================
-- 07_F5B_RESPONSABLE_MANUAL.sql · F5b (D-028)
-- Responsable de atención «escrito a mano»: para personal activo que todavía no figura en la tabla de Personal (alta pendiente por rotación).
-- CAF_Solicitud.Responsable_Manual guarda el nombre (y cargo o área) tal como lo escribió el solicitante; queda SIN VERIFICAR y
-- Coordinación puede observar o rechazar. Si hay manual, ID_Personal_Responsable va vacío (una cosa o la otra). Idempotente.
-- =============================================================================
SET search_path TO "TRIANONSATELITAL_CAF_PRODD";
ALTER TABLE "CAF_Solicitud" ADD COLUMN IF NOT EXISTS "Responsable_Manual" VARCHAR(300);
