-- 15_F5E_GUIA_VARIAS.sql · una persona puede traer varias guías electrónicas (códigos separados por coma). Idempotente.
-- Guia_Numero pasa de VARCHAR(60) a VARCHAR(200). Aplicar una sola vez por base.
SET search_path TO "TRIANONSATELITAL_CAF_PRODD";
ALTER TABLE "CAF_Solicitud_Persona" ALTER COLUMN "Guia_Numero" TYPE VARCHAR(200);
