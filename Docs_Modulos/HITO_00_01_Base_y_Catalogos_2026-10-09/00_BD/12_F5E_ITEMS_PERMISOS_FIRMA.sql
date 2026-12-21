-- =============================================================================
-- 12_F5E_ITEMS_PERMISOS_FIRMA.sql  (F5e, D-034)  ·  UNA SOLA VEZ por base
-- Qué agrega:
--   1. Licencia LIC_CAF_ITEMS_VER: ver los equipos y herramientas declarados (y las firmas). Se asigna al rol del Coordinador
--      que aprueba personas (solo ve; no modifica nada).
--   2. Licencia LIC_CAF_ITEMS_EDITAR: agregar, modificar y retirar ítems antes y durante el ingreso (Coordinador de control de
--      activos y SST). NO se asigna a ningún rol todavía: el rol se crea cuando se defina.
--   3. Parámetro ITEMS_FIRMA_REQUERIDA (Y/N, por defecto Y): si la firma de la persona se exige al ingreso y a la salida
--      cuando trae equipos o herramientas. Se cambia en Administración · Parámetros.
-- Requisitos: scripts 01 a 11. Idempotente.
-- =============================================================================
SET search_path TO "TRIANONSATELITAL_CAF_PRODD";

INSERT INTO "CAF_GOVERNANCE"."Catalogo_Licencia" ("Codigo","Descripcion","Modulo","Orden","UsuarioID_Create")
SELECT 'LIC_CAF_ITEMS_VER', 'Ver los equipos y herramientas declarados por cada persona (y sus firmas)', 'Web.ControlAccesos',
       (SELECT COALESCE(MAX("Orden"), 0) + 1 FROM "CAF_GOVERNANCE"."Catalogo_Licencia"), 0
 WHERE NOT EXISTS (SELECT 1 FROM "CAF_GOVERNANCE"."Catalogo_Licencia" WHERE "Codigo" = 'LIC_CAF_ITEMS_VER');

INSERT INTO "CAF_GOVERNANCE"."Catalogo_Licencia" ("Codigo","Descripcion","Modulo","Orden","UsuarioID_Create")
SELECT 'LIC_CAF_ITEMS_EDITAR', 'Agregar, modificar y retirar equipos y herramientas de las personas, antes y durante el ingreso', 'Web.ControlAccesos',
       (SELECT COALESCE(MAX("Orden"), 0) + 1 FROM "CAF_GOVERNANCE"."Catalogo_Licencia"), 0
 WHERE NOT EXISTS (SELECT 1 FROM "CAF_GOVERNANCE"."Catalogo_Licencia" WHERE "Codigo" = 'LIC_CAF_ITEMS_EDITAR');

INSERT INTO "CAF_Rol_Licencia" ("ID_Rol","ID_Licencia","UsuarioID_Create")
SELECT R."ID_Rol", L."ID_Licencia", 0
  FROM "CAF_Rol" R, "CAF_GOVERNANCE"."Catalogo_Licencia" L
 WHERE R."Codigo" = 'ROL_CAF_COORDINADOR' AND L."Codigo" = 'LIC_CAF_ITEMS_VER'
   AND NOT EXISTS (SELECT 1 FROM "CAF_Rol_Licencia" X WHERE X."ID_Rol" = R."ID_Rol" AND X."ID_Licencia" = L."ID_Licencia" AND X."Eliminado" = 'N');

INSERT INTO "CAF_Parametro" ("ID_Parametro", "Clave", "Valor", "Descripcion", "Eliminado", "UsuarioID_Create")
SELECT COALESCE((SELECT MAX("ID_Parametro") FROM "CAF_Parametro"), 0) + 1, 'ITEMS_FIRMA_REQUERIDA', 'Y',
       'Y = se exige la firma de la persona al ingreso y a la salida cuando trae equipos o herramientas; N = la firma es opcional.', 'N', 0
 WHERE NOT EXISTS (SELECT 1 FROM "CAF_Parametro" WHERE "Clave" = 'ITEMS_FIRMA_REQUERIDA');
