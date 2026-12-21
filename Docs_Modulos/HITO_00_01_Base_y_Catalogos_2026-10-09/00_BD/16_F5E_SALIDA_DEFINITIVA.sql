-- 16_F5E_SALIDA_DEFINITIVA.sql · «Salida definitiva» de un contratista con franja de días: no vuelve a ingresar el resto del día. Idempotente.
SET search_path TO "TRIANONSATELITAL_CAF_PRODD";
ALTER TABLE "CAF_Solicitud_Persona" ADD COLUMN IF NOT EXISTS "Salida_Definitiva_Fecha" DATE;
