-- =============================================================================
-- 05_F5B_VISITANTE_INTERNO.sql · Fase F5b (D-017, D-026)
-- Activa el tipo de ingreso «Personal interno visitante» (INTERNO_VISITANTE) para la sede VES:
--   1. CAF_Persona_Externa.ID_Personal: vínculo opcional con el trabajador (el visitante interno se registra como persona del flujo de solicitudes, con su vínculo).
--   2. Tipo 4: Disponible y Activo; un paso de aprobación igual al del visitante externo (Coordinación decide persona por persona) y su checklist copiado del visitante externo (editable en Catálogos).
-- Idempotente. Una sola ejecución por base en el restaurador (va después del 04).
-- =============================================================================
SET search_path TO "TRIANONSATELITAL_CAF_PRODD";

ALTER TABLE "CAF_Persona_Externa" ADD COLUMN IF NOT EXISTS "ID_Personal" BIGINT;
DO $$ BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'FK_CAF_Persona_Externa_Personal') THEN
        ALTER TABLE "CAF_Persona_Externa" ADD CONSTRAINT "FK_CAF_Persona_Externa_Personal"
            FOREIGN KEY ("ID_Personal") REFERENCES "CAF_GOVERNANCE"."Personal"("ID_Personal");
    END IF;
END $$;
CREATE INDEX IF NOT EXISTS "IX_CAF_Persona_Externa_Personal" ON "CAF_Persona_Externa" ("ID_Personal");

UPDATE "Catalogo_Tipo_Acceso" SET "Disponible" = 'Y', "Activo" = 'Y', "Requiere_Aprobacion" = 'Y', "UsuarioID_Update" = 0, "UpdateDate" = CURRENT_TIMESTAMP
 WHERE "Codigo" = 'INTERNO_VISITANTE' AND ("Disponible" <> 'Y' OR "Activo" <> 'Y');

INSERT INTO "Tipo_Acceso_Paso_Aprobacion" ("ID_Catalogo_Tipo_Acceso","Orden","Codigo","Descripcion","Alcance","Tipo_Aprobador","ID_Rol","Condicion","Obligatorio","Activo","UsuarioID_Create")
SELECT T4."ID_Catalogo_Tipo_Acceso", P."Orden", P."Codigo", P."Descripcion", P."Alcance", P."Tipo_Aprobador", P."ID_Rol", P."Condicion", P."Obligatorio", P."Activo", 0
  FROM "Catalogo_Tipo_Acceso" T4
  JOIN "Catalogo_Tipo_Acceso" T1 ON T1."Codigo" = 'VISITA_EXTERNA'
  JOIN "Tipo_Acceso_Paso_Aprobacion" P ON P."ID_Catalogo_Tipo_Acceso" = T1."ID_Catalogo_Tipo_Acceso" AND P."Eliminado" = 'N'
 WHERE T4."Codigo" = 'INTERNO_VISITANTE'
   AND NOT EXISTS (SELECT 1 FROM "Tipo_Acceso_Paso_Aprobacion" X WHERE X."ID_Catalogo_Tipo_Acceso" = T4."ID_Catalogo_Tipo_Acceso" AND X."Codigo" = P."Codigo");

INSERT INTO "Tipo_Acceso_Item_Checklist" ("ID_Catalogo_Tipo_Acceso","ID_Catalogo_Item_Checklist","UsuarioID_Create")
SELECT T4."ID_Catalogo_Tipo_Acceso", I."ID_Catalogo_Item_Checklist", 0
  FROM "Catalogo_Tipo_Acceso" T4
  JOIN "Catalogo_Tipo_Acceso" T1 ON T1."Codigo" = 'VISITA_EXTERNA'
  JOIN "Tipo_Acceso_Item_Checklist" I ON I."ID_Catalogo_Tipo_Acceso" = T1."ID_Catalogo_Tipo_Acceso" AND I."Eliminado" = 'N' AND I."ID_Tipo_Acceso_Subtipo" IS NULL
 WHERE T4."Codigo" = 'INTERNO_VISITANTE'
   AND NOT EXISTS (SELECT 1 FROM "Tipo_Acceso_Item_Checklist" X WHERE X."ID_Catalogo_Tipo_Acceso" = T4."ID_Catalogo_Tipo_Acceso"
                      AND X."ID_Catalogo_Item_Checklist" = I."ID_Catalogo_Item_Checklist" AND X."ID_Tipo_Acceso_Subtipo" IS NULL);
