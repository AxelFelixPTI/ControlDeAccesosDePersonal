-- =============================================================================
-- 10_F5D_CIERRE_FORZADO.sql · Fase F5d (D-032)
-- Qué agrega: el parámetro CIERRE_FORZADO_HORA (HH:MM, por defecto 23:59): hora a la que el sistema registra la salida de quien
--   quedó «dentro» sin salida. Lo edita el coordinador en «Horario y feriados» (licencia LIC_CAF_HORARIO_CONFIG).
-- Idempotente. Una sola ejecución por base en el restaurador (va después del 09).
-- =============================================================================
SET search_path TO "TRIANONSATELITAL_CAF_PRODD";

INSERT INTO "CAF_Parametro" ("ID_Parametro", "Clave", "Valor", "Descripcion", "Eliminado", "UsuarioID_Create")
SELECT COALESCE((SELECT MAX("ID_Parametro") FROM "CAF_Parametro"), 0) + 1, 'CIERRE_FORZADO_HORA', '23:59',
       'Hora (HH:MM) a la que el sistema registra la salida de quien siguió dentro sin salida. El ingreso fuera de horario se cierra a esa hora del día siguiente.', 'N', 0
 WHERE NOT EXISTS (SELECT 1 FROM "CAF_Parametro" WHERE "Clave" = 'CIERRE_FORZADO_HORA');
