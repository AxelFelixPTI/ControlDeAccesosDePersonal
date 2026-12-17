-- =============================================================================
-- Archivo : SP_GOVERNANCE_CATALOGO_LICENCIA_ALL.sql
-- Proyecto: Control de Accesos (piloto PostgreSQL, destino SAP HANA)
-- Schema  : CAF_GOVERNANCE
-- Hito    : 0 - Base | Fase 1 - Procedimientos
-- Entidad : CAF_Rol (catálogo de SISTEMA)
-- Versión : V1.0 2026-10-11
-- Estado  : CANDIDATO - probado en PostgreSQL 16 (ver PRUEBAS_FASE1_HITO0.sql)
-- =============================================================================
-- Excepción deliberada a los 5 del CRUD (D-25): las licencias son parte del
-- código (cada pantalla verifica una), así que solo se cargan por script.
-- Crear, editar o borrar una desde pantalla dejaría permisos huérfanos.
-- Solo existen LISTAR (administración) y DROPDOWN (asignar a usuarios).
-- =============================================================================

SET search_path TO "CAF_GOVERNANCE";

-- D-298 (Fase A): se quitó la columna Activo; cambian firmas de LISTAR/CREAR/DETALLE/ACTUALIZAR/DROPDOWN (se elimina la anterior).
DROP FUNCTION IF EXISTS "ERP_CATALOGO_LICENCIA_LISTAR";
DROP FUNCTION IF EXISTS "ERP_CATALOGO_LICENCIA_DROPDOWN";

-- -----------------------------------------------------------------------------
-- 1. ERP_CATALOGO_LICENCIA_LISTAR  (Tipo_Entidad = módulo dueño de la licencia)
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION "ERP_CATALOGO_LICENCIA_LISTAR"("HV_Incluir_Eliminados" CHAR(1) DEFAULT 'N')
RETURNS TABLE ("ID_Catalogo" BIGINT, "Codigo" VARCHAR, "Descripcion" VARCHAR, "Tipo_Entidad" VARCHAR,
               "Orden" BIGINT, "Eliminado" CHAR(1), "UsuarioID_Create" BIGINT,
               "Nombre_Usuario" VARCHAR, "UsuarioID_Update" BIGINT, "CreateDate" TIMESTAMP, "UpdateDate" TIMESTAMP)
LANGUAGE plpgsql SET search_path TO "CAF_GOVERNANCE" AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Rol", T0."Codigo", T0."Descripcion", T0."Modulo",
           T0."Orden", T0."Eliminado", T0."UsuarioID_Create",
           CAST(CASE WHEN T0."UsuarioID_Create" = 0 THEN 'Sistema' ELSE T1."Nombres" || ' ' || T1."Apellido_Paterno" END AS VARCHAR),
           T0."UsuarioID_Update", T0."CreateDate", T0."UpdateDate"
      FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" T0
      LEFT JOIN "Usuario" T1 ON T1."UsuarioID" = T0."UsuarioID_Create"
     WHERE ("HV_Incluir_Eliminados" = 'Y' OR T0."Eliminado" = 'N')
     ORDER BY T0."Orden", T0."Codigo";
END;
$$;
-- Prueba: SELECT * FROM "ERP_CATALOGO_LICENCIA_LISTAR"();

-- -----------------------------------------------------------------------------
-- 2. ERP_CATALOGO_LICENCIA_DROPDOWN
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION "ERP_CATALOGO_LICENCIA_DROPDOWN"()
RETURNS TABLE ("ID_Catalogo" BIGINT, "Codigo" VARCHAR, "Descripcion" VARCHAR)
LANGUAGE plpgsql SET search_path TO "CAF_GOVERNANCE" AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Rol", T0."Codigo", T0."Descripcion"
      FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" T0
     WHERE T0."Eliminado" = 'N'
     ORDER BY T0."Orden", T0."Codigo";
END;
$$;
-- Prueba: SELECT * FROM "ERP_CATALOGO_LICENCIA_DROPDOWN"();
