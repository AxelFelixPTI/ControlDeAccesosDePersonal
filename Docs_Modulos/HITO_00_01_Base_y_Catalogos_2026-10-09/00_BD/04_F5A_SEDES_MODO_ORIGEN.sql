-- =============================================================================
-- 04_F5A_SEDES_MODO_ORIGEN.sql · Fase F5a (D-005, D-006, D-020)
-- Qué agrega (solo estructura propia del módulo; no toca las tablas de gobierno):
--   1. CAF_Sede_Config               modo de control del personal interno por sede (1 solo casos especiales, 2 registro de todos, 3 apagado). VES arranca en 1.
--   2. CAF_Personal_Sede_Adicional   sedes adicionales de un trabajador (la sede principal sigue en CAF_Personal_Extension). Sirve para «personal de ambas sedes».
--   3. CAF_Registro_Acceso.Origen_Registro   de dónde viene el registro; hoy siempre 'MANUAL' (sin integraciones con biométricos).
-- NO crea tablas del registro diario del personal interno (se decide al final; si se descarta no hay nada que borrar).
-- Idempotente. Una sola ejecución por base en el restaurador (va después del 03).
-- =============================================================================
SET search_path TO "TRIANONSATELITAL_CAF_PRODD";

-- 1. Modo de control por sede ------------------------------------------------
CREATE TABLE IF NOT EXISTS "CAF_Sede_Config" (
    "ID_Catalogo_Sede"      BIGINT       NOT NULL,
    "Modo_Control_Personal" CHAR(1)      NOT NULL DEFAULT '1',
    "UsuarioID_Create"      BIGINT       NOT NULL DEFAULT 0,
    "UsuarioID_Update"      BIGINT,
    "CreateDate"            TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "UpdateDate"            TIMESTAMP,
    CONSTRAINT "PK_CAF_Sede_Config" PRIMARY KEY ("ID_Catalogo_Sede"),
    CONSTRAINT "FK_CAF_Sede_Config_Sede" FOREIGN KEY ("ID_Catalogo_Sede") REFERENCES "CAF_GOVERNANCE"."Catalogo_Sede"("ID_Catalogo_Sede"),
    CONSTRAINT "CK_CAF_Sede_Config_Modo" CHECK ("Modo_Control_Personal" IN ('1','2','3'))
);
-- Una fila por cada sede existente, en modo 1 (solo casos especiales)
INSERT INTO "CAF_Sede_Config" ("ID_Catalogo_Sede", "Modo_Control_Personal", "UsuarioID_Create")
SELECT S."ID_Catalogo_Sede", '1', 0 FROM "CAF_GOVERNANCE"."Catalogo_Sede" S
 WHERE NOT EXISTS (SELECT 1 FROM "CAF_Sede_Config" C WHERE C."ID_Catalogo_Sede" = S."ID_Catalogo_Sede");

-- 2. Sedes adicionales del trabajador ---------------------------------------
CREATE TABLE IF NOT EXISTS "CAF_Personal_Sede_Adicional" (
    "ID_Personal"       BIGINT    NOT NULL,
    "ID_Catalogo_Sede"  BIGINT    NOT NULL,
    "Eliminado"         CHAR(1)   NOT NULL DEFAULT 'N',
    "UsuarioID_Create"  BIGINT    NOT NULL DEFAULT 0,
    "UsuarioID_Update"  BIGINT,
    "CreateDate"        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "UpdateDate"        TIMESTAMP,
    CONSTRAINT "PK_CAF_Personal_Sede_Adicional" PRIMARY KEY ("ID_Personal", "ID_Catalogo_Sede"),
    CONSTRAINT "FK_CAF_Personal_Sede_Adic_Personal" FOREIGN KEY ("ID_Personal") REFERENCES "CAF_GOVERNANCE"."Personal"("ID_Personal"),
    CONSTRAINT "FK_CAF_Personal_Sede_Adic_Sede" FOREIGN KEY ("ID_Catalogo_Sede") REFERENCES "CAF_GOVERNANCE"."Catalogo_Sede"("ID_Catalogo_Sede"),
    CONSTRAINT "CK_CAF_Personal_Sede_Adic_Flags" CHECK ("Eliminado" IN ('Y','N'))
);
CREATE INDEX IF NOT EXISTS "IX_CAF_Personal_Sede_Adic_Sede" ON "CAF_Personal_Sede_Adicional" ("ID_Catalogo_Sede");

-- 3. Origen del registro de acceso ------------------------------------------
ALTER TABLE "CAF_Registro_Acceso" ADD COLUMN IF NOT EXISTS "Origen_Registro" VARCHAR(20) NOT NULL DEFAULT 'MANUAL';
