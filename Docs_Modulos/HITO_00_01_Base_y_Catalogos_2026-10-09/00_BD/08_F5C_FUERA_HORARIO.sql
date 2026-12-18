-- =============================================================================
-- 08_F5C_FUERA_HORARIO.sql · Fase F5c (D-015, D-022, D-029)
-- Activa el tipo de ingreso «Ingreso fuera de horario» (INGRESO_FUERA_HORARIO):
--   1. Licencia LIC_CAF_SOLICITUD_FUERA_HORARIO y rol ROL_CAF_SOLICITUD_FUERA_HORARIO (un rol chico, como el de consulta de
--      documentos: se asigna ADEMÁS del rol Solicitante a los jefes de área, por usuario y sede).
--   2. Tipo 5 «Ingreso fuera de horario»: Disponible y Activo, con un paso de aprobación y un checklist copiados del visitante
--      externo. Coordinación decide persona por persona, igual que siempre (D-022).
-- Idempotente. Una sola ejecución por base en el restaurador (va después del 07).
-- =============================================================================
SET search_path TO "TRIANONSATELITAL_CAF_PRODD";

INSERT INTO "CAF_GOVERNANCE"."Catalogo_Licencia" ("Codigo","Descripcion","Modulo","Orden","UsuarioID_Create")
SELECT 'LIC_CAF_SOLICITUD_FUERA_HORARIO', 'Solicitar ingreso de personal fuera de horario', 'Web.ControlAccesos',
       (SELECT COALESCE(MAX("Orden"), 0) + 1 FROM "CAF_GOVERNANCE"."Catalogo_Licencia"), 0
 WHERE NOT EXISTS (SELECT 1 FROM "CAF_GOVERNANCE"."Catalogo_Licencia" WHERE "Codigo" = 'LIC_CAF_SOLICITUD_FUERA_HORARIO');

INSERT INTO "CAF_Rol" ("Codigo","Descripcion","Modulo","Orden","UsuarioID_Create")
SELECT 'ROL_CAF_SOLICITUD_FUERA_HORARIO', 'Jefe de área: solicitar el ingreso de personal fuera de horario (se suma al rol Solicitante)', 'CAF',
       (SELECT COALESCE(MAX("Orden"), 0) + 1 FROM "CAF_Rol"), 0
 WHERE NOT EXISTS (SELECT 1 FROM "CAF_Rol" WHERE "Codigo" = 'ROL_CAF_SOLICITUD_FUERA_HORARIO');

INSERT INTO "CAF_Rol_Licencia" ("ID_Rol","ID_Licencia","UsuarioID_Create")
SELECT R."ID_Rol", L."ID_Licencia", 0
  FROM "CAF_Rol" R, "CAF_GOVERNANCE"."Catalogo_Licencia" L
 WHERE R."Codigo" = 'ROL_CAF_SOLICITUD_FUERA_HORARIO' AND L."Codigo" = 'LIC_CAF_SOLICITUD_FUERA_HORARIO'
   AND NOT EXISTS (SELECT 1 FROM "CAF_Rol_Licencia" X WHERE X."ID_Rol" = R."ID_Rol" AND X."ID_Licencia" = L."ID_Licencia" AND X."Eliminado" = 'N');

INSERT INTO "Catalogo_Tipo_Acceso" ("Codigo","Descripcion","Requiere_Aprobacion","Disponible","Orden","Activo","UsuarioID_Create")
SELECT 'INGRESO_FUERA_HORARIO', 'Ingreso fuera de horario', 'Y', 'Y', 5, 'Y', 0
 WHERE NOT EXISTS (SELECT 1 FROM "Catalogo_Tipo_Acceso" WHERE "Codigo" = 'INGRESO_FUERA_HORARIO');

INSERT INTO "Tipo_Acceso_Paso_Aprobacion" ("ID_Catalogo_Tipo_Acceso","Orden","Codigo","Descripcion","Alcance","Tipo_Aprobador","ID_Rol","Condicion","Obligatorio","Activo","UsuarioID_Create")
SELECT T5."ID_Catalogo_Tipo_Acceso", P."Orden", P."Codigo", P."Descripcion", P."Alcance", P."Tipo_Aprobador", P."ID_Rol", P."Condicion", P."Obligatorio", P."Activo", 0
  FROM "Catalogo_Tipo_Acceso" T5
  JOIN "Catalogo_Tipo_Acceso" T1 ON T1."Codigo" = 'VISITA_EXTERNA'
  JOIN "Tipo_Acceso_Paso_Aprobacion" P ON P."ID_Catalogo_Tipo_Acceso" = T1."ID_Catalogo_Tipo_Acceso" AND P."Eliminado" = 'N'
 WHERE T5."Codigo" = 'INGRESO_FUERA_HORARIO'
   AND NOT EXISTS (SELECT 1 FROM "Tipo_Acceso_Paso_Aprobacion" X WHERE X."ID_Catalogo_Tipo_Acceso" = T5."ID_Catalogo_Tipo_Acceso" AND X."Codigo" = P."Codigo");

INSERT INTO "Tipo_Acceso_Item_Checklist" ("ID_Catalogo_Tipo_Acceso","ID_Catalogo_Item_Checklist","UsuarioID_Create")
SELECT T5."ID_Catalogo_Tipo_Acceso", I."ID_Catalogo_Item_Checklist", 0
  FROM "Catalogo_Tipo_Acceso" T5
  JOIN "Catalogo_Tipo_Acceso" T1 ON T1."Codigo" = 'VISITA_EXTERNA'
  JOIN "Tipo_Acceso_Item_Checklist" I ON I."ID_Catalogo_Tipo_Acceso" = T1."ID_Catalogo_Tipo_Acceso" AND I."Eliminado" = 'N' AND I."ID_Tipo_Acceso_Subtipo" IS NULL
 WHERE T5."Codigo" = 'INGRESO_FUERA_HORARIO'
   AND NOT EXISTS (SELECT 1 FROM "Tipo_Acceso_Item_Checklist" X WHERE X."ID_Catalogo_Tipo_Acceso" = T5."ID_Catalogo_Tipo_Acceso"
                      AND X."ID_Catalogo_Item_Checklist" = I."ID_Catalogo_Item_Checklist" AND X."ID_Tipo_Acceso_Subtipo" IS NULL);
