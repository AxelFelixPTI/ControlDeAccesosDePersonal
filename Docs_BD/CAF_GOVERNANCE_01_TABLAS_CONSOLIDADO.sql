-- Docs_BD · CAF_GOVERNANCE · TABLAS · export 2026-12-17 13:36
-- ÍNDICE
--  1. Catalogo_Area
--  2. Catalogo_Cargo
--  3. Catalogo_Empresa_Grupo
--  4. Catalogo_Licencia
--  5. Catalogo_Sede
--  6. Catalogo_Tipo_Documento
--  7. Personal
--  8. Usuario

-- PostgreSQL database dump

-- Dumped from database version 18.6
-- Dumped by pg_dump version 18.6

-- Name: CAF_GOVERNANCE; Type: SCHEMA; Schema: -; Owner: -

CREATE SCHEMA "CAF_GOVERNANCE";

-- Name: SCHEMA "CAF_GOVERNANCE"; Type: COMMENT; Schema: -; Owner: -

COMMENT ON SCHEMA "CAF_GOVERNANCE" IS 'Transversal local del piloto: identidad, licencias y catálogos compartidos. Se reemplaza por TRIANONSATELITAL_GOVERNANCE al integrar.';

-- Name: ERP_CATALOGO_AREA_ACTUALIZAR(bigint, character varying, character varying, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: CAF_GOVERNANCE; Owner: -

CREATE PROCEDURE "CAF_GOVERNANCE"."ERP_CATALOGO_AREA_ACTUALIZAR"(IN "HV_ID_Area" bigint, IN "HV_Codigo" character varying, IN "HV_Descripcion" character varying, IN "HV_Orden" bigint, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
DECLARE
    lv_existe    INT := 0;
    lv_duplicado INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_AREA_ACTUALIZAR';
    BEGIN
        IF "HV_Codigo" IS NULL OR LENGTH(TRIM("HV_Codigo")) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El código es obligatorio.'; RETURN;
        END IF;
        IF "HV_Descripcion" IS NULL OR LENGTH(TRIM("HV_Descripcion")) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La descripción es obligatoria.'; RETURN;
        END IF;
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_existe FROM "Catalogo_Area" WHERE "ID_Area" = "HV_ID_Area" AND "Eliminado" = 'N';
        IF lv_existe = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El registro no existe o ya fue eliminado.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_duplicado FROM "Catalogo_Area"
         WHERE UPPER(TRIM("Codigo")) = UPPER(TRIM("HV_Codigo")) AND "ID_Area" <> "HV_ID_Area";
        IF lv_duplicado > 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Ya existe otro registro con ese código.'; RETURN;
        END IF;

        UPDATE "Catalogo_Area"
           SET "Codigo" = UPPER(TRIM("HV_Codigo")), "Descripcion" = TRIM("HV_Descripcion"), 
               "Orden" = COALESCE("HV_Orden",0),
               "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Area" = "HV_ID_Area";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Área actualizada correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_AREA_ACTUALIZAR';
    END;
END;
$$;

-- Name: ERP_CATALOGO_AREA_CREAR(character varying, character varying, bigint, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: CAF_GOVERNANCE; Owner: -

CREATE PROCEDURE "CAF_GOVERNANCE"."ERP_CATALOGO_AREA_CREAR"(IN "HV_Codigo" character varying, IN "HV_Descripcion" character varying, IN "HV_Orden" bigint, IN "HV_UsuarioID_Create" bigint, INOUT "HV_ID_Area_Result" bigint DEFAULT NULL::bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
DECLARE
    lv_duplicado INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_AREA_CREAR';
    "HV_ID_Area_Result" := 0;
    BEGIN
        IF "HV_Codigo" IS NULL OR LENGTH(TRIM("HV_Codigo")) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El código es obligatorio.'; RETURN;
        END IF;
        IF "HV_Descripcion" IS NULL OR LENGTH(TRIM("HV_Descripcion")) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La descripción es obligatoria.'; RETURN;
        END IF;
        IF "HV_UsuarioID_Create" IS NULL OR "HV_UsuarioID_Create" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_duplicado FROM "Catalogo_Area"
         WHERE UPPER(TRIM("Codigo")) = UPPER(TRIM("HV_Codigo"));
        IF lv_duplicado > 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Ya existe un registro con ese código (puede estar eliminado).'; RETURN;
        END IF;

        INSERT INTO "Catalogo_Area" ("Codigo","Descripcion","Orden","UsuarioID_Create")
        VALUES (UPPER(TRIM("HV_Codigo")), TRIM("HV_Descripcion"), COALESCE("HV_Orden",0), "HV_UsuarioID_Create")
        RETURNING "ID_Area" INTO "HV_ID_Area_Result";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Área registrada correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_AREA_CREAR';
        "HV_ID_Area_Result" := 0;
    END;
END;
$$;

-- Name: ERP_CATALOGO_AREA_DETALLE(bigint); Type: FUNCTION; Schema: CAF_GOVERNANCE; Owner: -

CREATE FUNCTION "CAF_GOVERNANCE"."ERP_CATALOGO_AREA_DETALLE"("HV_ID_Area" bigint) RETURNS TABLE("ID_Catalogo" bigint, "Codigo" character varying, "Descripcion" character varying, "Tipo_Entidad" character varying, "Orden" bigint, "Eliminado" character, "UsuarioID_Create" bigint, "Nombre_Usuario" character varying, "UsuarioID_Update" bigint, "CreateDate" timestamp without time zone, "UpdateDate" timestamp without time zone)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Area", T0."Codigo", T0."Descripcion", CAST(NULL AS VARCHAR), T0."Orden", T0."Eliminado",
           T0."UsuarioID_Create",
           CAST(CASE WHEN T0."UsuarioID_Create" = 0 THEN 'Sistema' ELSE T1."Nombres" || ' ' || T1."Apellido_Paterno" END AS VARCHAR),
           T0."UsuarioID_Update", T0."CreateDate", T0."UpdateDate"
      FROM "Catalogo_Area" T0
      LEFT JOIN "Usuario" T1 ON T1."UsuarioID" = T0."UsuarioID_Create"
     WHERE T0."ID_Area" = "HV_ID_Area";
END;
$$;

-- Name: ERP_CATALOGO_AREA_DROPDOWN(); Type: FUNCTION; Schema: CAF_GOVERNANCE; Owner: -

CREATE FUNCTION "CAF_GOVERNANCE"."ERP_CATALOGO_AREA_DROPDOWN"() RETURNS TABLE("ID_Catalogo" bigint, "Codigo" character varying, "Descripcion" character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Area", T0."Codigo", T0."Descripcion"
      FROM "Catalogo_Area" T0
     WHERE T0."Eliminado" = 'N'
     ORDER BY T0."Orden", T0."Codigo";
END;
$$;

-- Name: ERP_CATALOGO_AREA_ELIMINAR(bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: CAF_GOVERNANCE; Owner: -

CREATE PROCEDURE "CAF_GOVERNANCE"."ERP_CATALOGO_AREA_ELIMINAR"(IN "HV_ID_Area" bigint, IN "HV_UsuarioID_Update" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
DECLARE
    lv_existe INT := 0;
    lv_en_uso INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_AREA_ELIMINAR';
    BEGIN
        IF "HV_UsuarioID_Update" IS NULL OR "HV_UsuarioID_Update" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_existe FROM "Catalogo_Area" WHERE "ID_Area" = "HV_ID_Area" AND "Eliminado" = 'N';
        IF lv_existe = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El registro no existe o ya fue eliminado.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_en_uso FROM "Personal" WHERE "ID_Area" = "HV_ID_Area" AND "Eliminado" = 'N';
        IF lv_en_uso > 0 THEN
            "HV_Codigo_Resp" := 101;
            "HV_Mensaje" := 'Está en uso por ' || lv_en_uso || ' trabajador(es). Desactívela en vez de eliminarla.'; RETURN;
        END IF;

        UPDATE "Catalogo_Area"
           SET "Eliminado" = 'Y', "UsuarioID_Update" = "HV_UsuarioID_Update", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Area" = "HV_ID_Area";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Área eliminada correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_AREA_ELIMINAR';
    END;
END;
$$;

-- Name: ERP_CATALOGO_AREA_LISTAR(character); Type: FUNCTION; Schema: CAF_GOVERNANCE; Owner: -

CREATE FUNCTION "CAF_GOVERNANCE"."ERP_CATALOGO_AREA_LISTAR"("HV_Incluir_Eliminados" character DEFAULT 'N'::bpchar) RETURNS TABLE("ID_Catalogo" bigint, "Codigo" character varying, "Descripcion" character varying, "Tipo_Entidad" character varying, "Orden" bigint, "Eliminado" character, "UsuarioID_Create" bigint, "Nombre_Usuario" character varying, "UsuarioID_Update" bigint, "CreateDate" timestamp without time zone, "UpdateDate" timestamp without time zone)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Area", T0."Codigo", T0."Descripcion", CAST(NULL AS VARCHAR), T0."Orden", T0."Eliminado",
           T0."UsuarioID_Create",
           CAST(CASE WHEN T0."UsuarioID_Create" = 0 THEN 'Sistema' ELSE T1."Nombres" || ' ' || T1."Apellido_Paterno" END AS VARCHAR),
           T0."UsuarioID_Update", T0."CreateDate", T0."UpdateDate"
      FROM "Catalogo_Area" T0
      LEFT JOIN "Usuario" T1 ON T1."UsuarioID" = T0."UsuarioID_Create"
     WHERE ("HV_Incluir_Eliminados" = 'Y' OR T0."Eliminado" = 'N')
     ORDER BY T0."Orden", T0."Codigo";
END;
$$;

-- Name: ERP_CATALOGO_CARGO_ACTUALIZAR(bigint, character varying, character varying, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: CAF_GOVERNANCE; Owner: -

CREATE PROCEDURE "CAF_GOVERNANCE"."ERP_CATALOGO_CARGO_ACTUALIZAR"(IN "HV_ID_Cargo" bigint, IN "HV_Codigo" character varying, IN "HV_Descripcion" character varying, IN "HV_Orden" bigint, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
DECLARE
    lv_existe    INT := 0;
    lv_duplicado INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_CARGO_ACTUALIZAR';
    BEGIN
        IF "HV_Codigo" IS NULL OR LENGTH(TRIM("HV_Codigo")) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El código es obligatorio.'; RETURN;
        END IF;
        IF "HV_Descripcion" IS NULL OR LENGTH(TRIM("HV_Descripcion")) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La descripción es obligatoria.'; RETURN;
        END IF;
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_existe FROM "Catalogo_Cargo" WHERE "ID_Cargo" = "HV_ID_Cargo" AND "Eliminado" = 'N';
        IF lv_existe = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El registro no existe o ya fue eliminado.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_duplicado FROM "Catalogo_Cargo"
         WHERE UPPER(TRIM("Codigo")) = UPPER(TRIM("HV_Codigo")) AND "ID_Cargo" <> "HV_ID_Cargo";
        IF lv_duplicado > 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Ya existe otro registro con ese código.'; RETURN;
        END IF;

        UPDATE "Catalogo_Cargo"
           SET "Codigo" = UPPER(TRIM("HV_Codigo")), "Descripcion" = TRIM("HV_Descripcion"), 
               "Orden" = COALESCE("HV_Orden",0),
               "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Cargo" = "HV_ID_Cargo";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Cargo actualizado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_CARGO_ACTUALIZAR';
    END;
END;
$$;

-- Name: ERP_CATALOGO_CARGO_CREAR(character varying, character varying, bigint, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: CAF_GOVERNANCE; Owner: -

CREATE PROCEDURE "CAF_GOVERNANCE"."ERP_CATALOGO_CARGO_CREAR"(IN "HV_Codigo" character varying, IN "HV_Descripcion" character varying, IN "HV_Orden" bigint, IN "HV_UsuarioID_Create" bigint, INOUT "HV_ID_Cargo_Result" bigint DEFAULT NULL::bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
DECLARE
    lv_duplicado INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_CARGO_CREAR';
    "HV_ID_Cargo_Result" := 0;
    BEGIN
        IF "HV_Codigo" IS NULL OR LENGTH(TRIM("HV_Codigo")) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El código es obligatorio.'; RETURN;
        END IF;
        IF "HV_Descripcion" IS NULL OR LENGTH(TRIM("HV_Descripcion")) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La descripción es obligatoria.'; RETURN;
        END IF;
        IF "HV_UsuarioID_Create" IS NULL OR "HV_UsuarioID_Create" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_duplicado FROM "Catalogo_Cargo"
         WHERE UPPER(TRIM("Codigo")) = UPPER(TRIM("HV_Codigo"));
        IF lv_duplicado > 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Ya existe un registro con ese código (puede estar eliminado).'; RETURN;
        END IF;

        INSERT INTO "Catalogo_Cargo" ("Codigo","Descripcion","Orden","UsuarioID_Create")
        VALUES (UPPER(TRIM("HV_Codigo")), TRIM("HV_Descripcion"), COALESCE("HV_Orden",0), "HV_UsuarioID_Create")
        RETURNING "ID_Cargo" INTO "HV_ID_Cargo_Result";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Cargo registrado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_CARGO_CREAR';
        "HV_ID_Cargo_Result" := 0;
    END;
END;
$$;

-- Name: ERP_CATALOGO_CARGO_DETALLE(bigint); Type: FUNCTION; Schema: CAF_GOVERNANCE; Owner: -

CREATE FUNCTION "CAF_GOVERNANCE"."ERP_CATALOGO_CARGO_DETALLE"("HV_ID_Cargo" bigint) RETURNS TABLE("ID_Catalogo" bigint, "Codigo" character varying, "Descripcion" character varying, "Tipo_Entidad" character varying, "Orden" bigint, "Eliminado" character, "UsuarioID_Create" bigint, "Nombre_Usuario" character varying, "UsuarioID_Update" bigint, "CreateDate" timestamp without time zone, "UpdateDate" timestamp without time zone)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Cargo", T0."Codigo", T0."Descripcion", CAST(NULL AS VARCHAR), T0."Orden", T0."Eliminado",
           T0."UsuarioID_Create",
           CAST(CASE WHEN T0."UsuarioID_Create" = 0 THEN 'Sistema' ELSE T1."Nombres" || ' ' || T1."Apellido_Paterno" END AS VARCHAR),
           T0."UsuarioID_Update", T0."CreateDate", T0."UpdateDate"
      FROM "Catalogo_Cargo" T0
      LEFT JOIN "Usuario" T1 ON T1."UsuarioID" = T0."UsuarioID_Create"
     WHERE T0."ID_Cargo" = "HV_ID_Cargo";
END;
$$;

-- Name: ERP_CATALOGO_CARGO_DROPDOWN(); Type: FUNCTION; Schema: CAF_GOVERNANCE; Owner: -

CREATE FUNCTION "CAF_GOVERNANCE"."ERP_CATALOGO_CARGO_DROPDOWN"() RETURNS TABLE("ID_Catalogo" bigint, "Codigo" character varying, "Descripcion" character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Cargo", T0."Codigo", T0."Descripcion"
      FROM "Catalogo_Cargo" T0
     WHERE T0."Eliminado" = 'N'
     ORDER BY T0."Orden", T0."Codigo";
END;
$$;

-- Name: ERP_CATALOGO_CARGO_ELIMINAR(bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: CAF_GOVERNANCE; Owner: -

CREATE PROCEDURE "CAF_GOVERNANCE"."ERP_CATALOGO_CARGO_ELIMINAR"(IN "HV_ID_Cargo" bigint, IN "HV_UsuarioID_Update" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
DECLARE
    lv_existe INT := 0;
    lv_en_uso INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_CARGO_ELIMINAR';
    BEGIN
        IF "HV_UsuarioID_Update" IS NULL OR "HV_UsuarioID_Update" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_existe FROM "Catalogo_Cargo" WHERE "ID_Cargo" = "HV_ID_Cargo" AND "Eliminado" = 'N';
        IF lv_existe = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El registro no existe o ya fue eliminado.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_en_uso FROM "Personal" WHERE "ID_Cargo" = "HV_ID_Cargo" AND "Eliminado" = 'N';
        IF lv_en_uso > 0 THEN
            "HV_Codigo_Resp" := 101;
            "HV_Mensaje" := 'Está en uso por ' || lv_en_uso || ' trabajador(es). Desactívelo en vez de eliminarlo.'; RETURN;
        END IF;

        UPDATE "Catalogo_Cargo"
           SET "Eliminado" = 'Y', "UsuarioID_Update" = "HV_UsuarioID_Update", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Cargo" = "HV_ID_Cargo";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Cargo eliminado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_CARGO_ELIMINAR';
    END;
END;
$$;

-- Name: ERP_CATALOGO_CARGO_LISTAR(character); Type: FUNCTION; Schema: CAF_GOVERNANCE; Owner: -

CREATE FUNCTION "CAF_GOVERNANCE"."ERP_CATALOGO_CARGO_LISTAR"("HV_Incluir_Eliminados" character DEFAULT 'N'::bpchar) RETURNS TABLE("ID_Catalogo" bigint, "Codigo" character varying, "Descripcion" character varying, "Tipo_Entidad" character varying, "Orden" bigint, "Eliminado" character, "UsuarioID_Create" bigint, "Nombre_Usuario" character varying, "UsuarioID_Update" bigint, "CreateDate" timestamp without time zone, "UpdateDate" timestamp without time zone)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Cargo", T0."Codigo", T0."Descripcion", CAST(NULL AS VARCHAR), T0."Orden", T0."Eliminado",
           T0."UsuarioID_Create",
           CAST(CASE WHEN T0."UsuarioID_Create" = 0 THEN 'Sistema' ELSE T1."Nombres" || ' ' || T1."Apellido_Paterno" END AS VARCHAR),
           T0."UsuarioID_Update", T0."CreateDate", T0."UpdateDate"
      FROM "Catalogo_Cargo" T0
      LEFT JOIN "Usuario" T1 ON T1."UsuarioID" = T0."UsuarioID_Create"
     WHERE ("HV_Incluir_Eliminados" = 'Y' OR T0."Eliminado" = 'N')
     ORDER BY T0."Orden", T0."Codigo";
END;
$$;

-- Name: ERP_CATALOGO_EMPRESA_GRUPO_ACTUALIZAR(bigint, character varying, character varying, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: CAF_GOVERNANCE; Owner: -

CREATE PROCEDURE "CAF_GOVERNANCE"."ERP_CATALOGO_EMPRESA_GRUPO_ACTUALIZAR"(IN "HV_ID_Empresa" bigint, IN "HV_Codigo" character varying, IN "HV_Descripcion" character varying, IN "HV_Orden" bigint, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
DECLARE
    lv_existe    INT := 0;
    lv_duplicado INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_EMPRESA_GRUPO_ACTUALIZAR';
    BEGIN
        IF "HV_Codigo" IS NULL OR LENGTH(TRIM("HV_Codigo")) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El código es obligatorio.'; RETURN;
        END IF;
        IF "HV_Descripcion" IS NULL OR LENGTH(TRIM("HV_Descripcion")) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La descripción es obligatoria.'; RETURN;
        END IF;
        IF LENGTH(TRIM("HV_Codigo")) <> 11 OR LTRIM(TRIM("HV_Codigo"),'0123456789') <> '' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El código de la empresa es su RUC: 11 dígitos.'; RETURN;
        END IF;
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_existe FROM "Catalogo_Empresa_Grupo" WHERE "ID_Empresa" = "HV_ID_Empresa" AND "Eliminado" = 'N';
        IF lv_existe = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El registro no existe o ya fue eliminado.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_duplicado FROM "Catalogo_Empresa_Grupo"
         WHERE UPPER(TRIM("Codigo")) = UPPER(TRIM("HV_Codigo")) AND "ID_Empresa" <> "HV_ID_Empresa";
        IF lv_duplicado > 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Ya existe otro registro con ese código.'; RETURN;
        END IF;

        UPDATE "Catalogo_Empresa_Grupo"
           SET "Codigo" = UPPER(TRIM("HV_Codigo")), "Descripcion" = TRIM("HV_Descripcion"), 
               "Orden" = COALESCE("HV_Orden",0),
               "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Empresa" = "HV_ID_Empresa";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Empresa actualizada correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_EMPRESA_GRUPO_ACTUALIZAR';
    END;
END;
$$;

-- Name: ERP_CATALOGO_EMPRESA_GRUPO_CREAR(character varying, character varying, bigint, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: CAF_GOVERNANCE; Owner: -

CREATE PROCEDURE "CAF_GOVERNANCE"."ERP_CATALOGO_EMPRESA_GRUPO_CREAR"(IN "HV_Codigo" character varying, IN "HV_Descripcion" character varying, IN "HV_Orden" bigint, IN "HV_UsuarioID_Create" bigint, INOUT "HV_ID_Empresa_Result" bigint DEFAULT NULL::bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
DECLARE
    lv_duplicado INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_EMPRESA_GRUPO_CREAR';
    "HV_ID_Empresa_Result" := 0;
    BEGIN
        IF "HV_Codigo" IS NULL OR LENGTH(TRIM("HV_Codigo")) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El código es obligatorio.'; RETURN;
        END IF;
        IF "HV_Descripcion" IS NULL OR LENGTH(TRIM("HV_Descripcion")) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La descripción es obligatoria.'; RETURN;
        END IF;
        IF LENGTH(TRIM("HV_Codigo")) <> 11 OR LTRIM(TRIM("HV_Codigo"),'0123456789') <> '' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El código de la empresa es su RUC: 11 dígitos.'; RETURN;
        END IF;
        IF "HV_UsuarioID_Create" IS NULL OR "HV_UsuarioID_Create" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_duplicado FROM "Catalogo_Empresa_Grupo"
         WHERE UPPER(TRIM("Codigo")) = UPPER(TRIM("HV_Codigo"));
        IF lv_duplicado > 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Ya existe un registro con ese código (puede estar eliminado).'; RETURN;
        END IF;

        INSERT INTO "Catalogo_Empresa_Grupo" ("Codigo","Descripcion","Orden","UsuarioID_Create")
        VALUES (UPPER(TRIM("HV_Codigo")), TRIM("HV_Descripcion"), COALESCE("HV_Orden",0), "HV_UsuarioID_Create")
        RETURNING "ID_Empresa" INTO "HV_ID_Empresa_Result";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Empresa registrada correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_EMPRESA_GRUPO_CREAR';
        "HV_ID_Empresa_Result" := 0;
    END;
END;
$$;

-- Name: ERP_CATALOGO_EMPRESA_GRUPO_DETALLE(bigint); Type: FUNCTION; Schema: CAF_GOVERNANCE; Owner: -

CREATE FUNCTION "CAF_GOVERNANCE"."ERP_CATALOGO_EMPRESA_GRUPO_DETALLE"("HV_ID_Empresa" bigint) RETURNS TABLE("ID_Catalogo" bigint, "Codigo" character varying, "Descripcion" character varying, "Tipo_Entidad" character varying, "Orden" bigint, "Eliminado" character, "UsuarioID_Create" bigint, "Nombre_Usuario" character varying, "UsuarioID_Update" bigint, "CreateDate" timestamp without time zone, "UpdateDate" timestamp without time zone)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Empresa", T0."Codigo", T0."Descripcion", CAST(NULL AS VARCHAR), T0."Orden", T0."Eliminado",
           T0."UsuarioID_Create",
           CAST(CASE WHEN T0."UsuarioID_Create" = 0 THEN 'Sistema' ELSE T1."Nombres" || ' ' || T1."Apellido_Paterno" END AS VARCHAR),
           T0."UsuarioID_Update", T0."CreateDate", T0."UpdateDate"
      FROM "Catalogo_Empresa_Grupo" T0
      LEFT JOIN "Usuario" T1 ON T1."UsuarioID" = T0."UsuarioID_Create"
     WHERE T0."ID_Empresa" = "HV_ID_Empresa";
END;
$$;

-- Name: ERP_CATALOGO_EMPRESA_GRUPO_DROPDOWN(); Type: FUNCTION; Schema: CAF_GOVERNANCE; Owner: -

CREATE FUNCTION "CAF_GOVERNANCE"."ERP_CATALOGO_EMPRESA_GRUPO_DROPDOWN"() RETURNS TABLE("ID_Catalogo" bigint, "Codigo" character varying, "Descripcion" character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Empresa", T0."Codigo", T0."Descripcion"
      FROM "Catalogo_Empresa_Grupo" T0
     WHERE T0."Eliminado" = 'N'
     ORDER BY T0."Orden", T0."Codigo";
END;
$$;

-- Name: ERP_CATALOGO_EMPRESA_GRUPO_ELIMINAR(bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: CAF_GOVERNANCE; Owner: -

CREATE PROCEDURE "CAF_GOVERNANCE"."ERP_CATALOGO_EMPRESA_GRUPO_ELIMINAR"(IN "HV_ID_Empresa" bigint, IN "HV_UsuarioID_Update" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
DECLARE
    lv_existe INT := 0;
    lv_en_uso INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_EMPRESA_GRUPO_ELIMINAR';
    BEGIN
        IF "HV_UsuarioID_Update" IS NULL OR "HV_UsuarioID_Update" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_existe FROM "Catalogo_Empresa_Grupo" WHERE "ID_Empresa" = "HV_ID_Empresa" AND "Eliminado" = 'N';
        IF lv_existe = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El registro no existe o ya fue eliminado.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_en_uso FROM "Personal" WHERE "ID_Empresa" = "HV_ID_Empresa" AND "Eliminado" = 'N';
        IF lv_en_uso > 0 THEN
            "HV_Codigo_Resp" := 101;
            "HV_Mensaje" := 'Está en uso por ' || lv_en_uso || ' trabajador(es). Desactívela en vez de eliminarla.'; RETURN;
        END IF;

        UPDATE "Catalogo_Empresa_Grupo"
           SET "Eliminado" = 'Y', "UsuarioID_Update" = "HV_UsuarioID_Update", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Empresa" = "HV_ID_Empresa";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Empresa eliminada correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_EMPRESA_GRUPO_ELIMINAR';
    END;
END;
$$;

-- Name: ERP_CATALOGO_EMPRESA_GRUPO_LISTAR(character); Type: FUNCTION; Schema: CAF_GOVERNANCE; Owner: -

CREATE FUNCTION "CAF_GOVERNANCE"."ERP_CATALOGO_EMPRESA_GRUPO_LISTAR"("HV_Incluir_Eliminados" character DEFAULT 'N'::bpchar) RETURNS TABLE("ID_Catalogo" bigint, "Codigo" character varying, "Descripcion" character varying, "Tipo_Entidad" character varying, "Orden" bigint, "Eliminado" character, "UsuarioID_Create" bigint, "Nombre_Usuario" character varying, "UsuarioID_Update" bigint, "CreateDate" timestamp without time zone, "UpdateDate" timestamp without time zone)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Empresa", T0."Codigo", T0."Descripcion", CAST(NULL AS VARCHAR), T0."Orden", T0."Eliminado",
           T0."UsuarioID_Create",
           CAST(CASE WHEN T0."UsuarioID_Create" = 0 THEN 'Sistema' ELSE T1."Nombres" || ' ' || T1."Apellido_Paterno" END AS VARCHAR),
           T0."UsuarioID_Update", T0."CreateDate", T0."UpdateDate"
      FROM "Catalogo_Empresa_Grupo" T0
      LEFT JOIN "Usuario" T1 ON T1."UsuarioID" = T0."UsuarioID_Create"
     WHERE ("HV_Incluir_Eliminados" = 'Y' OR T0."Eliminado" = 'N')
     ORDER BY T0."Orden", T0."Codigo";
END;
$$;

-- Name: ERP_CATALOGO_LICENCIA_DROPDOWN(); Type: FUNCTION; Schema: CAF_GOVERNANCE; Owner: -

CREATE FUNCTION "CAF_GOVERNANCE"."ERP_CATALOGO_LICENCIA_DROPDOWN"() RETURNS TABLE("ID_Catalogo" bigint, "Codigo" character varying, "Descripcion" character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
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

-- Name: ERP_CATALOGO_LICENCIA_LISTAR(character); Type: FUNCTION; Schema: CAF_GOVERNANCE; Owner: -

CREATE FUNCTION "CAF_GOVERNANCE"."ERP_CATALOGO_LICENCIA_LISTAR"("HV_Incluir_Eliminados" character DEFAULT 'N'::bpchar) RETURNS TABLE("ID_Catalogo" bigint, "Codigo" character varying, "Descripcion" character varying, "Tipo_Entidad" character varying, "Orden" bigint, "Eliminado" character, "UsuarioID_Create" bigint, "Nombre_Usuario" character varying, "UsuarioID_Update" bigint, "CreateDate" timestamp without time zone, "UpdateDate" timestamp without time zone)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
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

-- Name: ERP_CATALOGO_ROL_ELIMINAR(bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: CAF_GOVERNANCE; Owner: -

CREATE PROCEDURE "CAF_GOVERNANCE"."ERP_CATALOGO_ROL_ELIMINAR"(IN "HV_ID_Rol" bigint, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
DECLARE lv_n INT; lv_sis CHAR(1);
BEGIN
    "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CATALOGO_ROL_ELIMINAR';
    BEGIN
        SELECT COUNT(*), MAX("Es_Sistema") INTO lv_n, lv_sis FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" WHERE "ID_Rol" = "HV_ID_Rol" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El rol no existe.'; RETURN; END IF;
        IF lv_sis = 'Y' THEN "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'Es un rol del sistema; no se puede eliminar.'; RETURN; END IF;
        SELECT COUNT(*) INTO lv_n FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" WHERE "ID_Rol" = "HV_ID_Rol" AND "Eliminado" = 'N';
        IF lv_n > 0 THEN "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'El rol está asignado a ' || lv_n || ' asignación(es); retírelo primero.'; RETURN; END IF;
        SELECT COUNT(*) INTO lv_n FROM "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Paso_Aprobacion" WHERE "ID_Rol" = "HV_ID_Rol" AND "Eliminado" = 'N';
        IF lv_n > 0 THEN "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'El rol aprueba ' || lv_n || ' paso(s) de aprobación; cámbielos primero.'; RETURN; END IF;
        UPDATE "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" SET "Eliminado" = 'Y', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP WHERE "ID_Rol" = "HV_ID_Rol" AND "Eliminado" = 'N';
        UPDATE "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" SET "Eliminado" = 'Y', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP WHERE "ID_Rol" = "HV_ID_Rol";
        "HV_Codigo_Resp" := 100; "HV_Mensaje" := 'Rol eliminado.';
    EXCEPTION WHEN OTHERS THEN "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CATALOGO_ROL_ELIMINAR';
    END;
END;
$$;

-- Name: ERP_CATALOGO_ROL_GUARDAR(bigint, character varying, character varying, character varying, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: CAF_GOVERNANCE; Owner: -

CREATE PROCEDURE "CAF_GOVERNANCE"."ERP_CATALOGO_ROL_GUARDAR"(IN "HV_ID_Rol" bigint, IN "HV_Nombre" character varying, IN "HV_Detalle" character varying, IN "HV_IDs_Licencia" character varying, IN "HV_UsuarioID" bigint, INOUT "HV_ID_Result" bigint DEFAULT NULL::bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $_$
DECLARE
    lv_id BIGINT; lv_n INT; lv_cod VARCHAR(50); lv_desc VARCHAR(500); lv_admin_antes INT; lv_admin_ahora INT; lv_otros INT;
BEGIN
    "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CATALOGO_ROL_GUARDAR'; "HV_ID_Result" := 0;
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN; END IF;
        IF NULLIF(TRIM(COALESCE("HV_Nombre", '')), '') IS NULL OR LENGTH(TRIM("HV_Nombre")) > 100 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El nombre del rol es obligatorio (hasta 100 caracteres).'; RETURN;
        END IF;
        IF POSITION(':' IN "HV_Nombre") > 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El nombre del rol no puede llevar dos puntos (:).'; RETURN;
        END IF;
        IF COALESCE("HV_IDs_Licencia", '') !~ '^[0-9]+(,[0-9]+)*$' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Elija al menos una licencia para el rol.'; RETURN;
        END IF;
        SELECT COUNT(*) INTO lv_n FROM "CAF_GOVERNANCE"."Catalogo_Licencia" L
         WHERE L."ID_Licencia" IN (SELECT CAST(x AS BIGINT) FROM UNNEST(STRING_TO_ARRAY("HV_IDs_Licencia", ',')) AS x)
           AND L."Eliminado" = 'N' AND L."Codigo" LIKE 'LIC\_CAF\_%';
        IF lv_n <> (SELECT COUNT(DISTINCT x) FROM UNNEST(STRING_TO_ARRAY("HV_IDs_Licencia", ',')) AS x) THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Alguna licencia elegida no existe.'; RETURN;
        END IF;
        SELECT COUNT(*) INTO lv_n FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" R
         WHERE R."Eliminado" = 'N' AND R."ID_Rol" <> COALESCE("HV_ID_Rol", 0)
           AND UPPER(TRIM(CASE WHEN POSITION(':' IN R."Descripcion") > 0 THEN SUBSTRING(R."Descripcion" FROM 1 FOR POSITION(':' IN R."Descripcion") - 1) ELSE R."Descripcion" END)) = UPPER(TRIM("HV_Nombre"));
        IF lv_n > 0 THEN "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'Ya existe un rol con ese nombre.'; RETURN; END IF;
        lv_desc := TRIM("HV_Nombre") || CASE WHEN NULLIF(TRIM(COALESCE("HV_Detalle", '')), '') IS NULL THEN '' ELSE ': ' || TRIM("HV_Detalle") END;

        IF COALESCE("HV_ID_Rol", 0) = 0 THEN
            lv_cod := 'ROL_CAF_' || UPPER(REGEXP_REPLACE(TRIM("HV_Nombre"), '[^A-Za-z0-9]+', '_', 'g'));
            lv_cod := SUBSTRING(lv_cod, 1, 41) || '_' || SUBSTRING(MD5(RANDOM()::TEXT || CLOCK_TIMESTAMP()::TEXT), 1, 8);
            INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" ("Codigo","Descripcion","Modulo","Orden","UsuarioID_Create")
            VALUES (lv_cod, lv_desc, 'ACCESOS', 100, "HV_UsuarioID") RETURNING "ID_Rol" INTO lv_id;
        ELSE
            SELECT COUNT(*) INTO lv_n FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" WHERE "ID_Rol" = "HV_ID_Rol" AND "Eliminado" = 'N';
            IF lv_n = 0 THEN "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El rol no existe.'; RETURN; END IF;
            lv_id := "HV_ID_Rol";
            -- Nunca dejar el sistema sin quien administre usuarios (D-29)
            SELECT COUNT(*) INTO lv_admin_antes FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" RL
              JOIN "CAF_GOVERNANCE"."Catalogo_Licencia" L ON L."ID_Licencia" = RL."ID_Licencia"
             WHERE RL."ID_Rol" = lv_id AND RL."Eliminado" = 'N' AND L."Codigo" = 'LIC_CAF_ADMIN_USUARIOS';
            SELECT COUNT(*) INTO lv_admin_ahora FROM "CAF_GOVERNANCE"."Catalogo_Licencia" L
             WHERE L."Codigo" = 'LIC_CAF_ADMIN_USUARIOS'
               AND L."ID_Licencia" IN (SELECT CAST(x AS BIGINT) FROM UNNEST(STRING_TO_ARRAY("HV_IDs_Licencia", ',')) AS x);
            IF lv_admin_antes > 0 AND lv_admin_ahora = 0 THEN
                SELECT COUNT(DISTINCT UL."UsuarioID") INTO lv_otros
                  FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" UL
                  JOIN "CAF_GOVERNANCE"."Usuario" U ON U."UsuarioID" = UL."UsuarioID" AND U."Eliminado" = 'N' AND U."Activo" = 'S'
                  JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" RL ON RL."ID_Rol" = UL."ID_Rol" AND RL."Eliminado" = 'N'
                  JOIN "CAF_GOVERNANCE"."Catalogo_Licencia" L ON L."ID_Licencia" = RL."ID_Licencia" AND L."Codigo" = 'LIC_CAF_ADMIN_USUARIOS'
                 WHERE UL."Eliminado" = 'N' AND UL."ID_Rol" <> lv_id;
                IF lv_otros = 0 THEN
                    "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Es el único rol que administra usuarios; no se puede quitar esa licencia.'; RETURN;
                END IF;
            END IF;
            UPDATE "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" SET "Descripcion" = lv_desc, "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
             WHERE "ID_Rol" = lv_id;
        END IF;

        -- Conjunto de licencias: se retiran las que sobran y se agregan o reactivan las elegidas.
        UPDATE "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" SET "Eliminado" = 'Y', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Rol" = lv_id AND "Eliminado" = 'N'
           AND "ID_Licencia" NOT IN (SELECT CAST(x AS BIGINT) FROM UNNEST(STRING_TO_ARRAY("HV_IDs_Licencia", ',')) AS x);
        UPDATE "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" SET "Eliminado" = 'N', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Rol" = lv_id AND "Eliminado" = 'Y'
           AND "ID_Licencia" IN (SELECT CAST(x AS BIGINT) FROM UNNEST(STRING_TO_ARRAY("HV_IDs_Licencia", ',')) AS x);
        INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" ("ID_Rol","ID_Licencia","UsuarioID_Create")
        SELECT lv_id, CAST(q.x AS BIGINT), "HV_UsuarioID" FROM (SELECT DISTINCT x FROM UNNEST(STRING_TO_ARRAY("HV_IDs_Licencia", ',')) AS x) q
         WHERE NOT EXISTS (SELECT 1 FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" RL WHERE RL."ID_Rol" = lv_id AND RL."ID_Licencia" = CAST(q.x AS BIGINT));

        "HV_ID_Result" := lv_id; "HV_Codigo_Resp" := 100; "HV_Mensaje" := 'Rol guardado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CATALOGO_ROL_GUARDAR'; "HV_ID_Result" := 0;
    END;
END;
$_$;

-- Name: ERP_CATALOGO_ROL_LICENCIAS_LISTAR(bigint); Type: FUNCTION; Schema: CAF_GOVERNANCE; Owner: -

CREATE FUNCTION "CAF_GOVERNANCE"."ERP_CATALOGO_ROL_LICENCIAS_LISTAR"("HV_ID_Rol" bigint) RETURNS TABLE("ID_Licencia" bigint, "Codigo" character varying, "Descripcion" character varying, "Modulo" character varying, "Orden" bigint, "Incluida" character)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
#variable_conflict use_column
BEGIN
    RETURN QUERY
    SELECT L."ID_Licencia", L."Codigo", L."Descripcion", L."Modulo", L."Orden",
           CAST(CASE WHEN EXISTS (SELECT 1 FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" RL WHERE RL."ID_Rol" = "HV_ID_Rol"
                                     AND RL."ID_Licencia" = L."ID_Licencia" AND RL."Eliminado" = 'N') THEN 'Y' ELSE 'N' END AS CHAR(1))
      FROM "CAF_GOVERNANCE"."Catalogo_Licencia" L
     WHERE L."Eliminado" = 'N' AND L."Codigo" LIKE 'LIC\_CAF\_%'
     ORDER BY L."Orden", L."Descripcion";
END;
$$;

-- Name: ERP_CATALOGO_ROL_LISTAR(); Type: FUNCTION; Schema: CAF_GOVERNANCE; Owner: -

CREATE FUNCTION "CAF_GOVERNANCE"."ERP_CATALOGO_ROL_LISTAR"() RETURNS TABLE("ID_Rol" bigint, "Codigo" character varying, "Descripcion" character varying, "Es_Sistema" character, "NLicencias" bigint, "NUsuarios" bigint)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
#variable_conflict use_column
BEGIN
    RETURN QUERY
    SELECT R."ID_Rol", R."Codigo", R."Descripcion", R."Es_Sistema",
           (SELECT COUNT(*) FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" RL WHERE RL."ID_Rol" = R."ID_Rol" AND RL."Eliminado" = 'N'),
           (SELECT COUNT(DISTINCT UR."UsuarioID") FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" UR WHERE UR."ID_Rol" = R."ID_Rol" AND UR."Eliminado" = 'N')
      FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" R
     WHERE R."Eliminado" = 'N'
     ORDER BY R."Orden", R."Descripcion";
END;
$$;

-- Name: ERP_CATALOGO_SEDE_ACTUALIZAR(bigint, character varying, character varying, character varying, bigint, character, bigint, integer, character varying); Type: PROCEDURE; Schema: CAF_GOVERNANCE; Owner: -

CREATE PROCEDURE "CAF_GOVERNANCE"."ERP_CATALOGO_SEDE_ACTUALIZAR"(IN "HV_ID_Catalogo_Sede" bigint, IN "HV_Codigo" character varying, IN "HV_Descripcion" character varying, IN "HV_Direccion" character varying, IN "HV_Orden" bigint, IN "HV_Activo" character, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
DECLARE
    lv_existe    INT := 0;
    lv_duplicado INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_SEDE_ACTUALIZAR';
    BEGIN
        IF "HV_Codigo" IS NULL OR LENGTH(TRIM("HV_Codigo")) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El código es obligatorio.'; RETURN;
        END IF;
        IF "HV_Descripcion" IS NULL OR LENGTH(TRIM("HV_Descripcion")) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La descripción es obligatoria.'; RETURN;
        END IF;
        IF COALESCE("HV_Activo",'Y') NOT IN ('Y','N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Activo debe ser Y o N.'; RETURN;
        END IF;
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_existe FROM "Catalogo_Sede" WHERE "ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede" AND "Eliminado" = 'N';
        IF lv_existe = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El registro no existe o ya fue eliminado.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_duplicado FROM "Catalogo_Sede"
         WHERE UPPER(TRIM("Codigo")) = UPPER(TRIM("HV_Codigo")) AND "ID_Catalogo_Sede" <> "HV_ID_Catalogo_Sede";
        IF lv_duplicado > 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Ya existe otro registro con ese código.'; RETURN;
        END IF;

        UPDATE "Catalogo_Sede"
           SET "Codigo" = UPPER(TRIM("HV_Codigo")), "Descripcion" = TRIM("HV_Descripcion"), "Direccion" = NULLIF(TRIM("HV_Direccion"),''), 
               "Orden" = COALESCE("HV_Orden",0), "Activo" = COALESCE("HV_Activo",'Y'),
               "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Sede actualizada correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_SEDE_ACTUALIZAR';
    END;
END;
$$;

-- Name: ERP_CATALOGO_SEDE_CREAR(character varying, character varying, character varying, bigint, character, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: CAF_GOVERNANCE; Owner: -

CREATE PROCEDURE "CAF_GOVERNANCE"."ERP_CATALOGO_SEDE_CREAR"(IN "HV_Codigo" character varying, IN "HV_Descripcion" character varying, IN "HV_Direccion" character varying, IN "HV_Orden" bigint, IN "HV_Activo" character, IN "HV_UsuarioID_Create" bigint, INOUT "HV_ID_Catalogo_Sede_Result" bigint DEFAULT NULL::bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
DECLARE
    lv_duplicado INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_SEDE_CREAR';
    "HV_ID_Catalogo_Sede_Result" := 0;
    BEGIN
        IF "HV_Codigo" IS NULL OR LENGTH(TRIM("HV_Codigo")) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El código es obligatorio.'; RETURN;
        END IF;
        IF "HV_Descripcion" IS NULL OR LENGTH(TRIM("HV_Descripcion")) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La descripción es obligatoria.'; RETURN;
        END IF;
        IF COALESCE("HV_Activo",'Y') NOT IN ('Y','N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Activo debe ser Y o N.'; RETURN;
        END IF;
        IF "HV_UsuarioID_Create" IS NULL OR "HV_UsuarioID_Create" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_duplicado FROM "Catalogo_Sede"
         WHERE UPPER(TRIM("Codigo")) = UPPER(TRIM("HV_Codigo"));
        IF lv_duplicado > 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Ya existe un registro con ese código (puede estar eliminado).'; RETURN;
        END IF;

        INSERT INTO "Catalogo_Sede" ("Codigo","Descripcion","Direccion","Orden","Activo","UsuarioID_Create")
        VALUES (UPPER(TRIM("HV_Codigo")), TRIM("HV_Descripcion"), NULLIF(TRIM("HV_Direccion"),''), COALESCE("HV_Orden",0), COALESCE("HV_Activo",'Y'), "HV_UsuarioID_Create")
        RETURNING "ID_Catalogo_Sede" INTO "HV_ID_Catalogo_Sede_Result";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Sede registrada correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_SEDE_CREAR';
        "HV_ID_Catalogo_Sede_Result" := 0;
    END;
END;
$$;

-- Name: ERP_CATALOGO_SEDE_DETALLE(bigint); Type: FUNCTION; Schema: CAF_GOVERNANCE; Owner: -

CREATE FUNCTION "CAF_GOVERNANCE"."ERP_CATALOGO_SEDE_DETALLE"("HV_ID_Catalogo_Sede" bigint) RETURNS TABLE("ID_Catalogo" bigint, "Codigo" character varying, "Descripcion" character varying, "Tipo_Entidad" character varying, "Direccion" character varying, "Orden" bigint, "Activo" character, "Eliminado" character, "UsuarioID_Create" bigint, "Nombre_Usuario" character varying, "UsuarioID_Update" bigint, "CreateDate" timestamp without time zone, "UpdateDate" timestamp without time zone)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Catalogo_Sede", T0."Codigo", T0."Descripcion", CAST(NULL AS VARCHAR), T0."Direccion", T0."Orden", T0."Activo", T0."Eliminado",
           T0."UsuarioID_Create",
           CAST(CASE WHEN T0."UsuarioID_Create" = 0 THEN 'Sistema' ELSE T1."Nombres" || ' ' || T1."Apellido_Paterno" END AS VARCHAR),
           T0."UsuarioID_Update", T0."CreateDate", T0."UpdateDate"
      FROM "Catalogo_Sede" T0
      LEFT JOIN "Usuario" T1 ON T1."UsuarioID" = T0."UsuarioID_Create"
     WHERE T0."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede";
END;
$$;

-- Name: ERP_CATALOGO_SEDE_DROPDOWN(); Type: FUNCTION; Schema: CAF_GOVERNANCE; Owner: -

CREATE FUNCTION "CAF_GOVERNANCE"."ERP_CATALOGO_SEDE_DROPDOWN"() RETURNS TABLE("ID_Catalogo" bigint, "Codigo" character varying, "Descripcion" character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Catalogo_Sede", T0."Codigo", T0."Descripcion"
      FROM "Catalogo_Sede" T0
     WHERE T0."Eliminado" = 'N' AND T0."Activo" = 'Y'
     ORDER BY T0."Orden", T0."Codigo";
END;
$$;

-- Name: ERP_CATALOGO_SEDE_ELIMINAR(bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: CAF_GOVERNANCE; Owner: -

CREATE PROCEDURE "CAF_GOVERNANCE"."ERP_CATALOGO_SEDE_ELIMINAR"(IN "HV_ID_Catalogo_Sede" bigint, IN "HV_UsuarioID_Update" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
DECLARE
    lv_existe INT := 0;
    lv_en_uso INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_SEDE_ELIMINAR';
    BEGIN
        IF "HV_UsuarioID_Update" IS NULL OR "HV_UsuarioID_Update" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_existe FROM "Catalogo_Sede" WHERE "ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede" AND "Eliminado" = 'N';
        IF lv_existe = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El registro no existe o ya fue eliminado.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_en_uso FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Personal_Extension" X JOIN "Personal" PX ON PX."ID_Personal" = X."ID_Personal" AND PX."Eliminado" = 'N' WHERE X."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede";
        IF lv_en_uso > 0 THEN
            "HV_Codigo_Resp" := 101;
            "HV_Mensaje" := 'Está en uso por ' || lv_en_uso || ' trabajador(es). Desactívela en vez de eliminarla.'; RETURN;
        END IF;
        SELECT COUNT(*) INTO lv_en_uso FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" WHERE "ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede" AND "Eliminado" = 'N';
        IF lv_en_uso > 0 THEN
            "HV_Codigo_Resp" := 101;
            "HV_Mensaje" := 'Está en uso por ' || lv_en_uso || ' permiso(s) de usuario. Desactívela en vez de eliminarla.'; RETURN;
        END IF;

        UPDATE "Catalogo_Sede"
           SET "Eliminado" = 'Y', "UsuarioID_Update" = "HV_UsuarioID_Update", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Sede eliminada correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_SEDE_ELIMINAR';
    END;
END;
$$;

-- Name: ERP_CATALOGO_SEDE_LISTAR(character); Type: FUNCTION; Schema: CAF_GOVERNANCE; Owner: -

CREATE FUNCTION "CAF_GOVERNANCE"."ERP_CATALOGO_SEDE_LISTAR"("HV_Incluir_Eliminados" character DEFAULT 'N'::bpchar) RETURNS TABLE("ID_Catalogo" bigint, "Codigo" character varying, "Descripcion" character varying, "Tipo_Entidad" character varying, "Direccion" character varying, "Orden" bigint, "Activo" character, "Eliminado" character, "UsuarioID_Create" bigint, "Nombre_Usuario" character varying, "UsuarioID_Update" bigint, "CreateDate" timestamp without time zone, "UpdateDate" timestamp without time zone)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Catalogo_Sede", T0."Codigo", T0."Descripcion", CAST(NULL AS VARCHAR), T0."Direccion", T0."Orden", T0."Activo", T0."Eliminado",
           T0."UsuarioID_Create",
           CAST(CASE WHEN T0."UsuarioID_Create" = 0 THEN 'Sistema' ELSE T1."Nombres" || ' ' || T1."Apellido_Paterno" END AS VARCHAR),
           T0."UsuarioID_Update", T0."CreateDate", T0."UpdateDate"
      FROM "Catalogo_Sede" T0
      LEFT JOIN "Usuario" T1 ON T1."UsuarioID" = T0."UsuarioID_Create"
     WHERE ("HV_Incluir_Eliminados" = 'Y' OR T0."Eliminado" = 'N')
     ORDER BY T0."Orden", T0."Codigo";
END;
$$;

-- Name: ERP_CATALOGO_TIPO_DOCUMENTO_ACTUALIZAR(bigint, character varying, character varying, bigint, bigint, character, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: CAF_GOVERNANCE; Owner: -

CREATE PROCEDURE "CAF_GOVERNANCE"."ERP_CATALOGO_TIPO_DOCUMENTO_ACTUALIZAR"(IN "HV_ID_Tipo_Documento" bigint, IN "HV_Codigo" character varying, IN "HV_Descripcion" character varying, IN "HV_Longitud_Min" bigint, IN "HV_Longitud_Max" bigint, IN "HV_Solo_Numeros" character, IN "HV_Orden" bigint, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
DECLARE
    lv_existe    INT := 0;
    lv_duplicado INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_TIPO_DOCUMENTO_ACTUALIZAR';
    BEGIN
        IF "HV_Codigo" IS NULL OR LENGTH(TRIM("HV_Codigo")) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El código es obligatorio.'; RETURN;
        END IF;
        IF "HV_Descripcion" IS NULL OR LENGTH(TRIM("HV_Descripcion")) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La descripción es obligatoria.'; RETURN;
        END IF;
        IF "HV_Longitud_Min" IS NULL OR "HV_Longitud_Min" < 1 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La longitud mínima debe ser 1 o más.'; RETURN;
        END IF;
        IF "HV_Longitud_Max" IS NULL OR "HV_Longitud_Max" < "HV_Longitud_Min" THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La longitud máxima no puede ser menor que la mínima.'; RETURN;
        END IF;
        IF COALESCE("HV_Solo_Numeros",'N') NOT IN ('Y','N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Solo_Numeros debe ser Y o N.'; RETURN;
        END IF;
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_existe FROM "Catalogo_Tipo_Documento" WHERE "ID_Tipo_Documento" = "HV_ID_Tipo_Documento" AND "Eliminado" = 'N';
        IF lv_existe = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El registro no existe o ya fue eliminado.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_duplicado FROM "Catalogo_Tipo_Documento"
         WHERE UPPER(TRIM("Codigo")) = UPPER(TRIM("HV_Codigo")) AND "ID_Tipo_Documento" <> "HV_ID_Tipo_Documento";
        IF lv_duplicado > 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Ya existe otro registro con ese código.'; RETURN;
        END IF;

        UPDATE "Catalogo_Tipo_Documento"
           SET "Codigo" = UPPER(TRIM("HV_Codigo")), "Descripcion" = TRIM("HV_Descripcion"),
               "Orden" = COALESCE("HV_Orden",0),
               "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Tipo_Documento" = "HV_ID_Tipo_Documento";

        UPDATE "TRIANONSATELITAL_CAF_PRODD"."CAF_Tipo_Documento_Regla"
           SET "Longitud_Min" = "HV_Longitud_Min", "Longitud_Max" = "HV_Longitud_Max", "Solo_Numeros" = COALESCE("HV_Solo_Numeros",'N')
         WHERE "ID_Tipo_Documento" = "HV_ID_Tipo_Documento";
        IF NOT FOUND THEN  -- HANA: IF ::ROWCOUNT = 0
            INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Tipo_Documento_Regla" ("ID_Tipo_Documento","Longitud_Min","Longitud_Max","Solo_Numeros")
            VALUES ("HV_ID_Tipo_Documento", "HV_Longitud_Min", "HV_Longitud_Max", COALESCE("HV_Solo_Numeros",'N'));
        END IF;

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Tipo de documento actualizado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_TIPO_DOCUMENTO_ACTUALIZAR';
    END;
END;
$$;

-- Name: ERP_CATALOGO_TIPO_DOCUMENTO_CREAR(character varying, character varying, bigint, bigint, character, bigint, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: CAF_GOVERNANCE; Owner: -

CREATE PROCEDURE "CAF_GOVERNANCE"."ERP_CATALOGO_TIPO_DOCUMENTO_CREAR"(IN "HV_Codigo" character varying, IN "HV_Descripcion" character varying, IN "HV_Longitud_Min" bigint, IN "HV_Longitud_Max" bigint, IN "HV_Solo_Numeros" character, IN "HV_Orden" bigint, IN "HV_UsuarioID_Create" bigint, INOUT "HV_ID_Tipo_Documento_Result" bigint DEFAULT NULL::bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
DECLARE
    lv_duplicado INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_TIPO_DOCUMENTO_CREAR';
    "HV_ID_Tipo_Documento_Result" := 0;
    BEGIN
        IF "HV_Codigo" IS NULL OR LENGTH(TRIM("HV_Codigo")) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El código es obligatorio.'; RETURN;
        END IF;
        IF "HV_Descripcion" IS NULL OR LENGTH(TRIM("HV_Descripcion")) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La descripción es obligatoria.'; RETURN;
        END IF;
        IF "HV_Longitud_Min" IS NULL OR "HV_Longitud_Min" < 1 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La longitud mínima debe ser 1 o más.'; RETURN;
        END IF;
        IF "HV_Longitud_Max" IS NULL OR "HV_Longitud_Max" < "HV_Longitud_Min" THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La longitud máxima no puede ser menor que la mínima.'; RETURN;
        END IF;
        IF COALESCE("HV_Solo_Numeros",'N') NOT IN ('Y','N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Solo_Numeros debe ser Y o N.'; RETURN;
        END IF;
        IF "HV_UsuarioID_Create" IS NULL OR "HV_UsuarioID_Create" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_duplicado FROM "Catalogo_Tipo_Documento"
         WHERE UPPER(TRIM("Codigo")) = UPPER(TRIM("HV_Codigo"));
        IF lv_duplicado > 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Ya existe un registro con ese código (puede estar eliminado).'; RETURN;
        END IF;

        INSERT INTO "Catalogo_Tipo_Documento" ("Codigo","Descripcion","Orden","UsuarioID_Create")
        VALUES (UPPER(TRIM("HV_Codigo")), TRIM("HV_Descripcion"), COALESCE("HV_Orden",0), "HV_UsuarioID_Create")
        RETURNING "ID_Tipo_Documento" INTO "HV_ID_Tipo_Documento_Result";
        INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Tipo_Documento_Regla" ("ID_Tipo_Documento","Longitud_Min","Longitud_Max","Solo_Numeros")
        VALUES ("HV_ID_Tipo_Documento_Result", "HV_Longitud_Min", "HV_Longitud_Max", COALESCE("HV_Solo_Numeros",'N'));

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Tipo de documento registrado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_TIPO_DOCUMENTO_CREAR';
        "HV_ID_Tipo_Documento_Result" := 0;
    END;
END;
$$;

-- Name: ERP_CATALOGO_TIPO_DOCUMENTO_DETALLE(bigint); Type: FUNCTION; Schema: CAF_GOVERNANCE; Owner: -

CREATE FUNCTION "CAF_GOVERNANCE"."ERP_CATALOGO_TIPO_DOCUMENTO_DETALLE"("HV_ID_Tipo_Documento" bigint) RETURNS TABLE("ID_Catalogo" bigint, "Codigo" character varying, "Descripcion" character varying, "Tipo_Entidad" character varying, "Longitud_Min" bigint, "Longitud_Max" bigint, "Solo_Numeros" character, "Orden" bigint, "Eliminado" character, "UsuarioID_Create" bigint, "Nombre_Usuario" character varying, "UsuarioID_Update" bigint, "CreateDate" timestamp without time zone, "UpdateDate" timestamp without time zone)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Tipo_Documento", T0."Codigo", T0."Descripcion", CAST(NULL AS VARCHAR), R."Longitud_Min", R."Longitud_Max", R."Solo_Numeros", T0."Orden", T0."Eliminado",
           T0."UsuarioID_Create",
           CAST(CASE WHEN T0."UsuarioID_Create" = 0 THEN 'Sistema' ELSE T1."Nombres" || ' ' || T1."Apellido_Paterno" END AS VARCHAR),
           T0."UsuarioID_Update", T0."CreateDate", T0."UpdateDate"
      FROM "Catalogo_Tipo_Documento" T0
      LEFT JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Tipo_Documento_Regla" R ON R."ID_Tipo_Documento" = T0."ID_Tipo_Documento"
      LEFT JOIN "Usuario" T1 ON T1."UsuarioID" = T0."UsuarioID_Create"
     WHERE T0."ID_Tipo_Documento" = "HV_ID_Tipo_Documento";
END;
$$;

-- Name: ERP_CATALOGO_TIPO_DOCUMENTO_DROPDOWN(); Type: FUNCTION; Schema: CAF_GOVERNANCE; Owner: -

CREATE FUNCTION "CAF_GOVERNANCE"."ERP_CATALOGO_TIPO_DOCUMENTO_DROPDOWN"() RETURNS TABLE("ID_Catalogo" bigint, "Codigo" character varying, "Descripcion" character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Tipo_Documento", T0."Codigo", T0."Descripcion"
      FROM "Catalogo_Tipo_Documento" T0
     WHERE T0."Eliminado" = 'N'
     ORDER BY T0."Orden", T0."Codigo";
END;
$$;

-- Name: ERP_CATALOGO_TIPO_DOCUMENTO_ELIMINAR(bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: CAF_GOVERNANCE; Owner: -

CREATE PROCEDURE "CAF_GOVERNANCE"."ERP_CATALOGO_TIPO_DOCUMENTO_ELIMINAR"(IN "HV_ID_Tipo_Documento" bigint, IN "HV_UsuarioID_Update" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
DECLARE
    lv_existe INT := 0;
    lv_en_uso INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_TIPO_DOCUMENTO_ELIMINAR';
    BEGIN
        IF "HV_UsuarioID_Update" IS NULL OR "HV_UsuarioID_Update" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_existe FROM "Catalogo_Tipo_Documento" WHERE "ID_Tipo_Documento" = "HV_ID_Tipo_Documento" AND "Eliminado" = 'N';
        IF lv_existe = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El registro no existe o ya fue eliminado.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_en_uso FROM "Personal" WHERE "ID_Tipo_Documento" = "HV_ID_Tipo_Documento" AND "Eliminado" = 'N';
        IF lv_en_uso > 0 THEN
            "HV_Codigo_Resp" := 101;
            "HV_Mensaje" := 'Está en uso por ' || lv_en_uso || ' trabajador(es). Desactívelo en vez de eliminarlo.'; RETURN;
        END IF;
        SELECT COUNT(*) INTO lv_en_uso FROM "Usuario" WHERE "ID_Tipo_Documento" = "HV_ID_Tipo_Documento" AND "Eliminado" = 'N';
        IF lv_en_uso > 0 THEN
            "HV_Codigo_Resp" := 101;
            "HV_Mensaje" := 'Está en uso por ' || lv_en_uso || ' usuario(s). Desactívelo en vez de eliminarlo.'; RETURN;
        END IF;

        UPDATE "Catalogo_Tipo_Documento"
           SET "Eliminado" = 'Y', "UsuarioID_Update" = "HV_UsuarioID_Update", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Tipo_Documento" = "HV_ID_Tipo_Documento";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Tipo de documento eliminado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_TIPO_DOCUMENTO_ELIMINAR';
    END;
END;
$$;

-- Name: ERP_CATALOGO_TIPO_DOCUMENTO_LISTAR(character); Type: FUNCTION; Schema: CAF_GOVERNANCE; Owner: -

CREATE FUNCTION "CAF_GOVERNANCE"."ERP_CATALOGO_TIPO_DOCUMENTO_LISTAR"("HV_Incluir_Eliminados" character DEFAULT 'N'::bpchar) RETURNS TABLE("ID_Catalogo" bigint, "Codigo" character varying, "Descripcion" character varying, "Tipo_Entidad" character varying, "Longitud_Min" bigint, "Longitud_Max" bigint, "Solo_Numeros" character, "Orden" bigint, "Eliminado" character, "UsuarioID_Create" bigint, "Nombre_Usuario" character varying, "UsuarioID_Update" bigint, "CreateDate" timestamp without time zone, "UpdateDate" timestamp without time zone)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Tipo_Documento", T0."Codigo", T0."Descripcion", CAST(NULL AS VARCHAR), R."Longitud_Min", R."Longitud_Max", R."Solo_Numeros", T0."Orden", T0."Eliminado",
           T0."UsuarioID_Create",
           CAST(CASE WHEN T0."UsuarioID_Create" = 0 THEN 'Sistema' ELSE T1."Nombres" || ' ' || T1."Apellido_Paterno" END AS VARCHAR),
           T0."UsuarioID_Update", T0."CreateDate", T0."UpdateDate"
      FROM "Catalogo_Tipo_Documento" T0
      LEFT JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Tipo_Documento_Regla" R ON R."ID_Tipo_Documento" = T0."ID_Tipo_Documento"
      LEFT JOIN "Usuario" T1 ON T1."UsuarioID" = T0."UsuarioID_Create"
     WHERE ("HV_Incluir_Eliminados" = 'Y' OR T0."Eliminado" = 'N')
     ORDER BY T0."Orden", T0."Codigo";
END;
$$;

-- Name: ERP_PERSONAL_ACTUALIZAR(bigint, bigint, character varying, character varying, character varying, character varying, bigint, bigint, bigint, bigint, character varying, character varying, character, bigint, integer, character varying); Type: PROCEDURE; Schema: CAF_GOVERNANCE; Owner: -

CREATE PROCEDURE "CAF_GOVERNANCE"."ERP_PERSONAL_ACTUALIZAR"(IN "HV_ID_Personal" bigint, IN "HV_ID_Tipo_Documento" bigint, IN "HV_DNI" character varying, IN "HV_Apellido_Paterno" character varying, IN "HV_Apellido_Materno" character varying, IN "HV_Nombres" character varying, IN "HV_ID_Area" bigint, IN "HV_ID_Cargo" bigint, IN "HV_ID_Empresa" bigint, IN "HV_ID_Catalogo_Sede" bigint, IN "HV_Email" character varying, IN "HV_Anexo" character varying, IN "HV_Activo" character, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
DECLARE
    lv_min  BIGINT;
    lv_max  BIGINT;
    lv_solo CHAR(1);
    lv_n    INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_PERSONAL_ACTUALIZAR';
    BEGIN
        IF "HV_Apellido_Paterno" IS NULL OR LENGTH(TRIM("HV_Apellido_Paterno")) = 0
        OR "HV_Nombres" IS NULL OR LENGTH(TRIM("HV_Nombres")) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Apellido paterno y nombres son obligatorios.'; RETURN;
        END IF;
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        IF COALESCE("HV_Activo",'Y') NOT IN ('Y','N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Activo debe ser Y o N.'; RETURN;
        END IF;
        IF "HV_Email" IS NOT NULL AND LENGTH(TRIM("HV_Email")) > 0 AND POSITION('@' IN "HV_Email") = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El correo no es válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_n FROM "Personal" WHERE "ID_Personal" = "HV_ID_Personal" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El trabajador no existe o ya fue eliminado.'; RETURN;
        END IF;

        SELECT MAX(R."Longitud_Min"), MAX(R."Longitud_Max"), MAX(R."Solo_Numeros") INTO lv_min, lv_max, lv_solo
          FROM "CAF_GOVERNANCE"."Catalogo_Tipo_Documento" T
          JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Tipo_Documento_Regla" R ON R."ID_Tipo_Documento" = T."ID_Tipo_Documento"
         WHERE T."ID_Tipo_Documento" = "HV_ID_Tipo_Documento" AND T."Eliminado" = 'N';
        IF lv_min IS NULL THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El tipo de documento no existe o está inactivo.'; RETURN;
        END IF;
        IF "HV_DNI" IS NULL OR LENGTH(TRIM("HV_DNI")) NOT BETWEEN lv_min AND lv_max THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El documento debe tener entre ' || lv_min || ' y ' || lv_max || ' caracteres.'; RETURN;
        END IF;
        IF lv_solo = 'Y' AND LTRIM(TRIM("HV_DNI"), '0123456789') <> '' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El documento solo admite números.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_n FROM "Catalogo_Area" WHERE "ID_Area" = "HV_ID_Area" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El área no existe.'; RETURN; END IF;
        SELECT COUNT(*) INTO lv_n FROM "Catalogo_Empresa_Grupo" WHERE "ID_Empresa" = "HV_ID_Empresa" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La empresa no existe.'; RETURN; END IF;
        SELECT COUNT(*) INTO lv_n FROM "Catalogo_Sede" WHERE "ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La sede no existe.'; RETURN; END IF;
        IF "HV_ID_Cargo" IS NOT NULL THEN
            SELECT COUNT(*) INTO lv_n FROM "Catalogo_Cargo" WHERE "ID_Cargo" = "HV_ID_Cargo" AND "Eliminado" = 'N';
            IF lv_n = 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El cargo no existe.'; RETURN; END IF;
        END IF;

        SELECT COUNT(*) INTO lv_n FROM "Personal"
         WHERE "ID_Tipo_Documento" = "HV_ID_Tipo_Documento" AND "DNI" = TRIM("HV_DNI")
           AND "ID_Personal" <> "HV_ID_Personal";
        IF lv_n > 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Ya existe otro trabajador con ese documento.'; RETURN;
        END IF;

        UPDATE "Personal"
           SET "ID_Tipo_Documento" = "HV_ID_Tipo_Documento", "DNI" = TRIM("HV_DNI"),
               "Apellido_Paterno" = TRIM("HV_Apellido_Paterno"), "Apellido_Materno" = NULLIF(TRIM("HV_Apellido_Materno"),''),
               "Nombres" = TRIM("HV_Nombres"), "ID_Area" = "HV_ID_Area", "ID_Cargo" = "HV_ID_Cargo",
               "ID_Empresa" = "HV_ID_Empresa",
               "Email" = NULLIF(LOWER(TRIM("HV_Email")),''),
               "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Personal" = "HV_ID_Personal";
        UPDATE "TRIANONSATELITAL_CAF_PRODD"."CAF_Personal_Extension"
           SET "ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede", "Anexo" = NULLIF(TRIM("HV_Anexo"),''), "Activo" = COALESCE("HV_Activo",'Y')
         WHERE "ID_Personal" = "HV_ID_Personal";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Trabajador actualizado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_PERSONAL_ACTUALIZAR';
    END;
END;
$$;

-- Name: ERP_PERSONAL_CREAR(bigint, character varying, character varying, character varying, character varying, bigint, bigint, bigint, bigint, character varying, character varying, character, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: CAF_GOVERNANCE; Owner: -

CREATE PROCEDURE "CAF_GOVERNANCE"."ERP_PERSONAL_CREAR"(IN "HV_ID_Tipo_Documento" bigint, IN "HV_DNI" character varying, IN "HV_Apellido_Paterno" character varying, IN "HV_Apellido_Materno" character varying, IN "HV_Nombres" character varying, IN "HV_ID_Area" bigint, IN "HV_ID_Cargo" bigint, IN "HV_ID_Empresa" bigint, IN "HV_ID_Catalogo_Sede" bigint, IN "HV_Email" character varying, IN "HV_Anexo" character varying, IN "HV_Activo" character, IN "HV_UsuarioID_Create" bigint, INOUT "HV_ID_Personal_Result" bigint DEFAULT NULL::bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
DECLARE
    lv_min  BIGINT;
    lv_max  BIGINT;
    lv_solo CHAR(1);
    lv_n    INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_PERSONAL_CREAR';
    "HV_ID_Personal_Result" := 0;
    BEGIN
        -- Obligatorios
        IF "HV_Apellido_Paterno" IS NULL OR LENGTH(TRIM("HV_Apellido_Paterno")) = 0
        OR "HV_Nombres" IS NULL OR LENGTH(TRIM("HV_Nombres")) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Apellido paterno y nombres son obligatorios.'; RETURN;
        END IF;
        IF "HV_UsuarioID_Create" IS NULL OR "HV_UsuarioID_Create" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        IF COALESCE("HV_Activo",'Y') NOT IN ('Y','N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Activo debe ser Y o N.'; RETURN;
        END IF;
        IF "HV_Email" IS NOT NULL AND LENGTH(TRIM("HV_Email")) > 0 AND POSITION('@' IN "HV_Email") = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El correo no es válido.'; RETURN;
        END IF;

        -- Documento según su tipo
        SELECT MAX(R."Longitud_Min"), MAX(R."Longitud_Max"), MAX(R."Solo_Numeros") INTO lv_min, lv_max, lv_solo
          FROM "CAF_GOVERNANCE"."Catalogo_Tipo_Documento" T
          JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Tipo_Documento_Regla" R ON R."ID_Tipo_Documento" = T."ID_Tipo_Documento"
         WHERE T."ID_Tipo_Documento" = "HV_ID_Tipo_Documento" AND T."Eliminado" = 'N';
        IF lv_min IS NULL THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El tipo de documento no existe o está inactivo.'; RETURN;
        END IF;
        IF "HV_DNI" IS NULL OR LENGTH(TRIM("HV_DNI")) NOT BETWEEN lv_min AND lv_max THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El documento debe tener entre ' || lv_min || ' y ' || lv_max || ' caracteres.'; RETURN;
        END IF;
        IF lv_solo = 'Y' AND LTRIM(TRIM("HV_DNI"), '0123456789') <> '' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El documento solo admite números.'; RETURN;
        END IF;

        -- Catálogos referenciados
        SELECT COUNT(*) INTO lv_n FROM "Catalogo_Area" WHERE "ID_Area" = "HV_ID_Area" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El área no existe o está inactiva.'; RETURN; END IF;
        SELECT COUNT(*) INTO lv_n FROM "Catalogo_Empresa_Grupo" WHERE "ID_Empresa" = "HV_ID_Empresa" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La empresa no existe o está inactiva.'; RETURN; END IF;
        SELECT COUNT(*) INTO lv_n FROM "Catalogo_Sede" WHERE "ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede" AND "Eliminado" = 'N' AND "Activo" = 'Y';
        IF lv_n = 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La sede no existe o está inactiva.'; RETURN; END IF;
        IF "HV_ID_Cargo" IS NOT NULL THEN
            SELECT COUNT(*) INTO lv_n FROM "Catalogo_Cargo" WHERE "ID_Cargo" = "HV_ID_Cargo" AND "Eliminado" = 'N';
            IF lv_n = 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El cargo no existe o está inactivo.'; RETURN; END IF;
        END IF;

        -- Duplicado (el UNIQUE incluye eliminados)
        SELECT COUNT(*) INTO lv_n FROM "Personal"
         WHERE "ID_Tipo_Documento" = "HV_ID_Tipo_Documento" AND "DNI" = TRIM("HV_DNI");
        IF lv_n > 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Ya existe un trabajador con ese documento (puede estar eliminado).'; RETURN;
        END IF;

        INSERT INTO "Personal" ("ID_Tipo_Documento","DNI","Apellido_Paterno","Apellido_Materno","Nombres",
                                "ID_Area","ID_Cargo","ID_Empresa","Email","UsuarioID_Create")
        VALUES ("HV_ID_Tipo_Documento", TRIM("HV_DNI"), TRIM("HV_Apellido_Paterno"), NULLIF(TRIM("HV_Apellido_Materno"),''), TRIM("HV_Nombres"),
                "HV_ID_Area", "HV_ID_Cargo", "HV_ID_Empresa", NULLIF(LOWER(TRIM("HV_Email")),''), "HV_UsuarioID_Create")
        RETURNING "ID_Personal" INTO "HV_ID_Personal_Result";
        -- lo propio de CAF (sede, anexo, activo) va en la tabla de extensión (D-306)
        INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Personal_Extension" ("ID_Personal","ID_Catalogo_Sede","Anexo","Activo")
        VALUES ("HV_ID_Personal_Result", "HV_ID_Catalogo_Sede", NULLIF(TRIM("HV_Anexo"),''), COALESCE("HV_Activo",'Y'));

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Trabajador registrado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_PERSONAL_CREAR';
        "HV_ID_Personal_Result" := 0;
    END;
END;
$$;

-- Name: ERP_PERSONAL_DETALLE(bigint); Type: FUNCTION; Schema: CAF_GOVERNANCE; Owner: -

CREATE FUNCTION "CAF_GOVERNANCE"."ERP_PERSONAL_DETALLE"("HV_ID_Personal" bigint) RETURNS TABLE("ID_Personal" bigint, "ID_Tipo_Documento" bigint, "Tipo_Documento" character varying, "DNI" character varying, "Apellido_Paterno" character varying, "Apellido_Materno" character varying, "Nombres" character varying, "Nombre_Completo" character varying, "ID_Area" bigint, "Area" character varying, "ID_Cargo" bigint, "Cargo" character varying, "ID_Empresa" bigint, "Empresa" character varying, "ID_Catalogo_Sede" bigint, "Sede" character varying, "Email" character varying, "Anexo" character varying, "Tiene_Usuario" character, "Activo" character, "Eliminado" character, "UsuarioID_Create" bigint, "Nombre_Usuario" character varying, "UsuarioID_Update" bigint, "CreateDate" timestamp without time zone, "UpdateDate" timestamp without time zone)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Personal", T0."ID_Tipo_Documento", "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_ETIQUETA_DOCUMENTO"(TD."ID_Tipo_Documento"), T0."DNI",
           T0."Apellido_Paterno", T0."Apellido_Materno", T0."Nombres",
           CAST(T0."Apellido_Paterno" || COALESCE(' ' || T0."Apellido_Materno", '') || ', ' || T0."Nombres" AS VARCHAR),
           T0."ID_Area", A."Descripcion", T0."ID_Cargo", CG."Descripcion",
           T0."ID_Empresa", E."Descripcion", X."ID_Catalogo_Sede", S."Descripcion",
           T0."Email", X."Anexo",
           CAST(CASE WHEN EXISTS (SELECT 1 FROM "Usuario" U WHERE U."ID_Personal" = T0."ID_Personal" AND U."Eliminado" = 'N') THEN 'Y' ELSE 'N' END AS CHAR(1)),
           X."Activo", T0."Eliminado", T0."UsuarioID_Create",
           CAST(CASE WHEN T0."UsuarioID_Create" = 0 THEN 'Sistema' ELSE T1."Nombres" || ' ' || T1."Apellido_Paterno" END AS VARCHAR),
           T0."UsuarioID_Update", T0."CreateDate", T0."UpdateDate"
      FROM "Personal" T0
      JOIN "Catalogo_Tipo_Documento" TD ON TD."ID_Tipo_Documento" = T0."ID_Tipo_Documento"
      JOIN "Catalogo_Area" A           ON A."ID_Area" = T0."ID_Area"
      LEFT JOIN "Catalogo_Cargo" CG    ON CG."ID_Cargo" = T0."ID_Cargo"
      JOIN "Catalogo_Empresa_Grupo" E  ON E."ID_Empresa" = T0."ID_Empresa"
      JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Personal_Extension" X ON X."ID_Personal" = T0."ID_Personal"
      JOIN "Catalogo_Sede" S           ON S."ID_Catalogo_Sede" = X."ID_Catalogo_Sede"
      LEFT JOIN "Usuario" T1           ON T1."UsuarioID" = T0."UsuarioID_Create"
     WHERE T0."ID_Personal" = "HV_ID_Personal";
END;
$$;

-- Name: ERP_PERSONAL_ELIMINAR(bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: CAF_GOVERNANCE; Owner: -

CREATE PROCEDURE "CAF_GOVERNANCE"."ERP_PERSONAL_ELIMINAR"(IN "HV_ID_Personal" bigint, IN "HV_UsuarioID_Update" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
DECLARE
    lv_n INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_PERSONAL_ELIMINAR';
    BEGIN
        IF "HV_UsuarioID_Update" IS NULL OR "HV_UsuarioID_Update" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        SELECT COUNT(*) INTO lv_n FROM "Personal" WHERE "ID_Personal" = "HV_ID_Personal" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El trabajador no existe o ya fue eliminado.'; RETURN;
        END IF;
        SELECT COUNT(*) INTO lv_n FROM "Usuario" WHERE "ID_Personal" = "HV_ID_Personal" AND "Eliminado" = 'N';
        IF lv_n > 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Tiene una cuenta de usuario vigente. Desactívelo en vez de eliminarlo.'; RETURN;
        END IF;

        UPDATE "Personal"
           SET "Eliminado" = 'Y', "UsuarioID_Update" = "HV_UsuarioID_Update", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Personal" = "HV_ID_Personal";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Trabajador eliminado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_PERSONAL_ELIMINAR';
    END;
END;
$$;

-- Name: ERP_PERSONAL_LISTAR(character varying, bigint, bigint, character); Type: FUNCTION; Schema: CAF_GOVERNANCE; Owner: -

CREATE FUNCTION "CAF_GOVERNANCE"."ERP_PERSONAL_LISTAR"("HV_Filtro_Nombre" character varying DEFAULT NULL::character varying, "HV_ID_Area" bigint DEFAULT NULL::bigint, "HV_ID_Catalogo_Sede" bigint DEFAULT NULL::bigint, "HV_Incluir_Eliminados" character DEFAULT 'N'::bpchar) RETURNS TABLE("ID_Personal" bigint, "ID_Tipo_Documento" bigint, "Tipo_Documento" character varying, "DNI" character varying, "Apellido_Paterno" character varying, "Apellido_Materno" character varying, "Nombres" character varying, "Nombre_Completo" character varying, "ID_Area" bigint, "Area" character varying, "ID_Cargo" bigint, "Cargo" character varying, "ID_Empresa" bigint, "Empresa" character varying, "ID_Catalogo_Sede" bigint, "Sede" character varying, "Email" character varying, "Anexo" character varying, "Tiene_Usuario" character, "Activo" character, "Eliminado" character, "UsuarioID_Create" bigint, "Nombre_Usuario" character varying, "UsuarioID_Update" bigint, "CreateDate" timestamp without time zone, "UpdateDate" timestamp without time zone)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Personal", T0."ID_Tipo_Documento", "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_ETIQUETA_DOCUMENTO"(TD."ID_Tipo_Documento"), T0."DNI",
           T0."Apellido_Paterno", T0."Apellido_Materno", T0."Nombres",
           CAST(T0."Apellido_Paterno" || COALESCE(' ' || T0."Apellido_Materno", '') || ', ' || T0."Nombres" AS VARCHAR),
           T0."ID_Area", A."Descripcion", T0."ID_Cargo", CG."Descripcion",
           T0."ID_Empresa", E."Descripcion", X."ID_Catalogo_Sede", S."Descripcion",
           T0."Email", X."Anexo",
           CAST(CASE WHEN EXISTS (SELECT 1 FROM "Usuario" U WHERE U."ID_Personal" = T0."ID_Personal" AND U."Eliminado" = 'N') THEN 'Y' ELSE 'N' END AS CHAR(1)),
           X."Activo", T0."Eliminado", T0."UsuarioID_Create",
           CAST(CASE WHEN T0."UsuarioID_Create" = 0 THEN 'Sistema' ELSE T1."Nombres" || ' ' || T1."Apellido_Paterno" END AS VARCHAR),
           T0."UsuarioID_Update", T0."CreateDate", T0."UpdateDate"
      FROM "Personal" T0
      JOIN "Catalogo_Tipo_Documento" TD ON TD."ID_Tipo_Documento" = T0."ID_Tipo_Documento"
      JOIN "Catalogo_Area" A           ON A."ID_Area" = T0."ID_Area"
      LEFT JOIN "Catalogo_Cargo" CG    ON CG."ID_Cargo" = T0."ID_Cargo"
      JOIN "Catalogo_Empresa_Grupo" E  ON E."ID_Empresa" = T0."ID_Empresa"
      JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Personal_Extension" X ON X."ID_Personal" = T0."ID_Personal"
      JOIN "Catalogo_Sede" S           ON S."ID_Catalogo_Sede" = X."ID_Catalogo_Sede"
      LEFT JOIN "Usuario" T1           ON T1."UsuarioID" = T0."UsuarioID_Create"
     WHERE ("HV_Incluir_Eliminados" = 'Y' OR T0."Eliminado" = 'N')
       AND ("HV_Filtro_Nombre" IS NULL OR UPPER(T0."Apellido_Paterno" || ' ' || COALESCE(T0."Apellido_Materno",'') || ' ' || T0."Nombres") LIKE '%' || UPPER(TRIM("HV_Filtro_Nombre")) || '%')
       AND ("HV_ID_Area" IS NULL OR T0."ID_Area" = "HV_ID_Area")
       AND ("HV_ID_Catalogo_Sede" IS NULL OR X."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede")
     ORDER BY T0."Apellido_Paterno", T0."Apellido_Materno", T0."Nombres";
END;
$$;

-- Name: ERP_USUARIO_ACTUALIZAR(bigint, character varying, bigint, character varying, character varying, character varying, character varying, bigint, character varying, character, bigint, integer, character varying); Type: PROCEDURE; Schema: CAF_GOVERNANCE; Owner: -

CREATE PROCEDURE "CAF_GOVERNANCE"."ERP_USUARIO_ACTUALIZAR"(IN "HV_ID_Usuario" bigint, IN "HV_Email" character varying, IN "HV_ID_Tipo_Documento" bigint, IN "HV_DNI" character varying, IN "HV_Apellido_Paterno" character varying, IN "HV_Apellido_Materno" character varying, IN "HV_Nombres" character varying, IN "HV_ID_Personal" bigint, IN "HV_Empresa_Externa" character varying, IN "HV_Activo" character, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
DECLARE
    lv_min       BIGINT;
    lv_max       BIGINT;
    lv_solo      CHAR(1);
    lv_n         INT := 0;
    lv_es_admin  INT := 0;
    lv_otros_adm INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_USUARIO_ACTUALIZAR';
    BEGIN
        IF "HV_Email" IS NULL OR POSITION('@' IN "HV_Email") < 2 OR POSITION('.' IN SUBSTRING("HV_Email" FROM POSITION('@' IN "HV_Email"))) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El correo no es válido.'; RETURN;
        END IF;
        IF "HV_Apellido_Paterno" IS NULL OR LENGTH(TRIM("HV_Apellido_Paterno")) = 0
        OR "HV_Nombres" IS NULL OR LENGTH(TRIM("HV_Nombres")) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Apellido paterno y nombres son obligatorios.'; RETURN;
        END IF;
        IF COALESCE("HV_Activo",'S') NOT IN ('S','N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Activo debe ser S o N.'; RETURN;
        END IF;
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_n FROM "Usuario" WHERE "UsuarioID" = "HV_ID_Usuario" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El usuario no existe o ya fue eliminado.'; RETURN;
        END IF;

        SELECT MAX(R."Longitud_Min"), MAX(R."Longitud_Max"), MAX(R."Solo_Numeros") INTO lv_min, lv_max, lv_solo
          FROM "CAF_GOVERNANCE"."Catalogo_Tipo_Documento" T
          JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Tipo_Documento_Regla" R ON R."ID_Tipo_Documento" = T."ID_Tipo_Documento"
         WHERE T."ID_Tipo_Documento" = "HV_ID_Tipo_Documento" AND T."Eliminado" = 'N';
        IF lv_min IS NULL THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El tipo de documento no existe.'; RETURN;
        END IF;
        IF "HV_DNI" IS NULL OR LENGTH(TRIM("HV_DNI")) NOT BETWEEN lv_min AND lv_max THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El documento debe tener entre ' || lv_min || ' y ' || lv_max || ' caracteres.'; RETURN;
        END IF;
        IF lv_solo = 'Y' AND LTRIM(TRIM("HV_DNI"), '0123456789') <> '' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El documento solo admite números.'; RETURN;
        END IF;

        IF "HV_ID_Personal" IS NOT NULL THEN
            SELECT COUNT(*) INTO lv_n FROM "Personal" WHERE "ID_Personal" = "HV_ID_Personal" AND "Eliminado" = 'N';
            IF lv_n = 0 THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El trabajador vinculado no existe.'; RETURN;
            END IF;
            SELECT COUNT(*) INTO lv_n FROM "Usuario"
             WHERE "ID_Personal" = "HV_ID_Personal" AND "Eliminado" = 'N' AND "UsuarioID" <> "HV_ID_Usuario";
            IF lv_n > 0 THEN
                "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Ese trabajador ya tiene otra cuenta de usuario.'; RETURN;
            END IF;
        END IF;

        SELECT COUNT(*) INTO lv_n FROM "Usuario" WHERE LOWER("Email") = LOWER(TRIM("HV_Email")) AND "UsuarioID" <> "HV_ID_Usuario";
        IF lv_n > 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Ya existe otro usuario con ese correo.'; RETURN;
        END IF;
        SELECT COUNT(*) INTO lv_n FROM "Usuario"
         WHERE "ID_Tipo_Documento" = "HV_ID_Tipo_Documento" AND "DNI" = TRIM("HV_DNI")
           AND "UsuarioID" <> "HV_ID_Usuario";
        IF lv_n > 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Ya existe otro usuario con ese documento.'; RETURN;
        END IF;

        -- Desactivar: nunca a uno mismo, nunca al último administrador
        IF COALESCE("HV_Activo",'S') = 'N' THEN
            IF "HV_ID_Usuario" = "HV_UsuarioID" THEN
                "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'No puede desactivar su propia cuenta.'; RETURN;
            END IF;
            SELECT COUNT(*) INTO lv_es_admin FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" UL
              JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" L ON L."ID_Rol" = UL."ID_Rol" AND L."Codigo" = 'ROL_CAF_ADMIN'
             WHERE UL."UsuarioID" = "HV_ID_Usuario" AND UL."Eliminado" = 'N';
            SELECT COUNT(DISTINCT UL."UsuarioID") INTO lv_otros_adm FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" UL
              JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" L ON L."ID_Rol" = UL."ID_Rol" AND L."Codigo" = 'ROL_CAF_ADMIN'
              JOIN "Usuario" U ON U."UsuarioID" = UL."UsuarioID" AND U."Eliminado" = 'N' AND U."Activo" = 'S'
             WHERE UL."Eliminado" = 'N' AND UL."UsuarioID" <> "HV_ID_Usuario";
            IF lv_es_admin > 0 AND lv_otros_adm = 0 THEN
                "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Es el último administrador activo; no se puede desactivar.'; RETURN;
            END IF;
        END IF;

        UPDATE "Usuario"
           SET "Email" = LOWER(TRIM("HV_Email")), "ID_Tipo_Documento" = "HV_ID_Tipo_Documento",
               "DNI" = TRIM("HV_DNI"), "Apellido_Paterno" = TRIM("HV_Apellido_Paterno"),
               "Apellido_Materno" = NULLIF(TRIM("HV_Apellido_Materno"),''), "Nombres" = TRIM("HV_Nombres"),
               "ID_Personal" = "HV_ID_Personal",
               "Activo" = COALESCE("HV_Activo",'S'), "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "UsuarioID" = "HV_ID_Usuario";
        SELECT COUNT(*) INTO lv_n FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Externo" WHERE "UsuarioID" = "HV_ID_Usuario";
        IF lv_n > 0 THEN
            UPDATE "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Externo" SET "Empresa_Externa" = NULLIF(TRIM("HV_Empresa_Externa"),'') WHERE "UsuarioID" = "HV_ID_Usuario";
        ELSIF NULLIF(TRIM("HV_Empresa_Externa"),'') IS NOT NULL THEN
            INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Externo" ("UsuarioID","Empresa_Externa") VALUES ("HV_ID_Usuario", NULLIF(TRIM("HV_Empresa_Externa"),''));
        END IF;

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Usuario actualizado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_USUARIO_ACTUALIZAR';
    END;
END;
$$;

-- Name: ERP_USUARIO_AUTENTICACION_POR_CORREO(character varying); Type: FUNCTION; Schema: CAF_GOVERNANCE; Owner: -

CREATE FUNCTION "CAF_GOVERNANCE"."ERP_USUARIO_AUTENTICACION_POR_CORREO"("HV_Email" character varying) RETURNS TABLE("UsuarioID" bigint, "Email" character varying, "Nombre_Completo" character varying, "Password_Hash" character varying, "Password_Requiere_Cambio" character, "Intentos_Fallidos" bigint, "Bloqueado_Hasta" timestamp without time zone, "Activo" character)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."UsuarioID", T0."Email",
           CAST(T0."Nombres" || ' ' || T0."Apellido_Paterno" AS VARCHAR),
           SE."Password_Hash", SE."Password_Requiere_Cambio", SE."Intentos_Fallidos", SE."Bloqueado_Hasta", T0."Activo"
      FROM "Usuario" T0
      LEFT JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Sesion" SE ON SE."UsuarioID" = T0."UsuarioID"
     WHERE T0."Email" = LOWER(TRIM("HV_Email")) AND T0."Eliminado" = 'N';
END;
$$;

-- Name: ERP_USUARIO_AUTENTICACION_POR_TOKEN(character varying); Type: FUNCTION; Schema: CAF_GOVERNANCE; Owner: -

CREATE FUNCTION "CAF_GOVERNANCE"."ERP_USUARIO_AUTENTICACION_POR_TOKEN"("HV_Token_Hash" character varying) RETURNS TABLE("UsuarioID" bigint, "Email" character varying, "Nombre_Completo" character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."UsuarioID", T0."Email", CAST(T0."Nombres" || ' ' || T0."Apellido_Paterno" AS VARCHAR)
      FROM "Usuario" T0
      JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Sesion" SE ON SE."UsuarioID" = T0."UsuarioID"
     WHERE SE."Token_Restablecer_Hash" = "HV_Token_Hash"
       AND SE."Token_Restablecer_Expira" > CURRENT_TIMESTAMP
       AND T0."Eliminado" = 'N' AND T0."Activo" = 'S';
END;
$$;

-- Name: ERP_USUARIO_CREAR(character varying, bigint, character varying, character varying, character varying, character varying, bigint, character varying, character, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: CAF_GOVERNANCE; Owner: -

CREATE PROCEDURE "CAF_GOVERNANCE"."ERP_USUARIO_CREAR"(IN "HV_Email" character varying, IN "HV_ID_Tipo_Documento" bigint, IN "HV_DNI" character varying, IN "HV_Apellido_Paterno" character varying, IN "HV_Apellido_Materno" character varying, IN "HV_Nombres" character varying, IN "HV_ID_Personal" bigint, IN "HV_Empresa_Externa" character varying, IN "HV_Activo" character, IN "HV_UsuarioID_Create" bigint, INOUT "HV_ID_Usuario_Result" bigint DEFAULT NULL::bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
DECLARE
    lv_min  BIGINT;
    lv_max  BIGINT;
    lv_solo CHAR(1);
    lv_n    INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_USUARIO_CREAR';
    "HV_ID_Usuario_Result" := 0;
    BEGIN
        IF "HV_Email" IS NULL OR POSITION('@' IN "HV_Email") < 2 OR POSITION('.' IN SUBSTRING("HV_Email" FROM POSITION('@' IN "HV_Email"))) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El correo no es válido.'; RETURN;
        END IF;
        IF "HV_Apellido_Paterno" IS NULL OR LENGTH(TRIM("HV_Apellido_Paterno")) = 0
        OR "HV_Nombres" IS NULL OR LENGTH(TRIM("HV_Nombres")) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Apellido paterno y nombres son obligatorios.'; RETURN;
        END IF;
        IF COALESCE("HV_Activo",'S') NOT IN ('S','N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Activo debe ser S o N.'; RETURN;
        END IF;
        IF "HV_UsuarioID_Create" IS NULL OR "HV_UsuarioID_Create" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT MAX(R."Longitud_Min"), MAX(R."Longitud_Max"), MAX(R."Solo_Numeros") INTO lv_min, lv_max, lv_solo
          FROM "CAF_GOVERNANCE"."Catalogo_Tipo_Documento" T
          JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Tipo_Documento_Regla" R ON R."ID_Tipo_Documento" = T."ID_Tipo_Documento"
         WHERE T."ID_Tipo_Documento" = "HV_ID_Tipo_Documento" AND T."Eliminado" = 'N';
        IF lv_min IS NULL THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El tipo de documento no existe o está inactivo.'; RETURN;
        END IF;
        IF "HV_DNI" IS NULL OR LENGTH(TRIM("HV_DNI")) NOT BETWEEN lv_min AND lv_max THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El documento debe tener entre ' || lv_min || ' y ' || lv_max || ' caracteres.'; RETURN;
        END IF;
        IF lv_solo = 'Y' AND LTRIM(TRIM("HV_DNI"), '0123456789') <> '' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El documento solo admite números.'; RETURN;
        END IF;

        IF "HV_ID_Personal" IS NOT NULL THEN
            SELECT COUNT(*) INTO lv_n FROM "Personal" WHERE "ID_Personal" = "HV_ID_Personal" AND "Eliminado" = 'N';
            IF lv_n = 0 THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El trabajador vinculado no existe.'; RETURN;
            END IF;
            SELECT COUNT(*) INTO lv_n FROM "Usuario" WHERE "ID_Personal" = "HV_ID_Personal" AND "Eliminado" = 'N';
            IF lv_n > 0 THEN
                "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Ese trabajador ya tiene una cuenta de usuario.'; RETURN;
            END IF;
        END IF;

        SELECT COUNT(*) INTO lv_n FROM "Usuario" WHERE LOWER("Email") = LOWER(TRIM("HV_Email"));
        IF lv_n > 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Ya existe un usuario con ese correo (puede estar eliminado).'; RETURN;
        END IF;
        SELECT COUNT(*) INTO lv_n FROM "Usuario"
         WHERE "ID_Tipo_Documento" = "HV_ID_Tipo_Documento" AND "DNI" = TRIM("HV_DNI");
        IF lv_n > 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Ya existe un usuario con ese documento (puede estar eliminado).'; RETURN;
        END IF;

        INSERT INTO "Usuario" ("Email","ID_Tipo_Documento","DNI","Apellido_Paterno","Apellido_Materno","Nombres",
                               "ID_Personal","Activo","UsuarioID_Create")
        VALUES (LOWER(TRIM("HV_Email")), "HV_ID_Tipo_Documento", TRIM("HV_DNI"), TRIM("HV_Apellido_Paterno"),
                NULLIF(TRIM("HV_Apellido_Materno"),''), TRIM("HV_Nombres"), "HV_ID_Personal",
                COALESCE("HV_Activo",'S'), "HV_UsuarioID_Create")
        RETURNING "UsuarioID" INTO "HV_ID_Usuario_Result";
        -- lo propio de CAF (sesión y empresa externa) va en tablas de extensión (D-308)
        INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Sesion" ("UsuarioID") VALUES ("HV_ID_Usuario_Result");
        IF NULLIF(TRIM("HV_Empresa_Externa"),'') IS NOT NULL THEN
            INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Externo" ("UsuarioID","Empresa_Externa") VALUES ("HV_ID_Usuario_Result", NULLIF(TRIM("HV_Empresa_Externa"),''));
        END IF;

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Usuario registrado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_USUARIO_CREAR';
        "HV_ID_Usuario_Result" := 0;
    END;
END;
$$;

-- Name: ERP_USUARIO_DETALLE(bigint); Type: FUNCTION; Schema: CAF_GOVERNANCE; Owner: -

CREATE FUNCTION "CAF_GOVERNANCE"."ERP_USUARIO_DETALLE"("HV_ID_Usuario" bigint) RETURNS TABLE("UsuarioID" bigint, "Email" character varying, "ID_Tipo_Documento" bigint, "Tipo_Documento" character varying, "DNI" character varying, "Apellido_Paterno" character varying, "Apellido_Materno" character varying, "Nombres" character varying, "Nombre_Completo" character varying, "ID_Personal" bigint, "Area" character varying, "Empresa_Externa" character varying, "Licencias" character varying, "Tiene_Password" character, "Password_Requiere_Cambio" character, "Bloqueado" character, "Ultimo_Ingreso" timestamp without time zone, "Activo" character, "Eliminado" character, "UsuarioID_Create" bigint, "Nombre_Usuario" character varying, "UsuarioID_Update" bigint, "CreateDate" timestamp without time zone, "UpdateDate" timestamp without time zone)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."UsuarioID", T0."Email", T0."ID_Tipo_Documento", "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_ETIQUETA_DOCUMENTO"(TD."ID_Tipo_Documento"), T0."DNI",
           T0."Apellido_Paterno", T0."Apellido_Materno", T0."Nombres",
           CAST(T0."Apellido_Paterno" || COALESCE(' ' || T0."Apellido_Materno", '') || ', ' || T0."Nombres" AS VARCHAR),
           T0."ID_Personal", A."Descripcion", EX."Empresa_Externa",
           CAST((SELECT STRING_AGG(L."Codigo" || '@' || S."Codigo", ', ' ORDER BY L."Orden", S."Orden")
                   FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" UL
                   JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" L ON L."ID_Rol" = UL."ID_Rol"
                   JOIN "Catalogo_Sede" S     ON S."ID_Catalogo_Sede" = UL."ID_Catalogo_Sede"
                  WHERE UL."UsuarioID" = T0."UsuarioID" AND UL."Eliminado" = 'N') AS VARCHAR),
           CAST(CASE WHEN SE."Password_Hash" IS NULL THEN 'N' ELSE 'Y' END AS CHAR(1)),
           SE."Password_Requiere_Cambio",
           CAST(CASE WHEN SE."Bloqueado_Hasta" IS NOT NULL AND SE."Bloqueado_Hasta" > CURRENT_TIMESTAMP THEN 'Y' ELSE 'N' END AS CHAR(1)),
           SE."Ultimo_Ingreso",
           T0."Activo", T0."Eliminado", T0."UsuarioID_Create",
           CAST(CASE WHEN T0."UsuarioID_Create" = 0 THEN 'Sistema' ELSE T1."Nombres" || ' ' || T1."Apellido_Paterno" END AS VARCHAR),
           T0."UsuarioID_Update", T0."CreateDate", T0."UpdateDate"
      FROM "Usuario" T0
      LEFT JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Sesion" SE ON SE."UsuarioID" = T0."UsuarioID"
      LEFT JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Externo" EX ON EX."UsuarioID" = T0."UsuarioID"
      JOIN "Catalogo_Tipo_Documento" TD ON TD."ID_Tipo_Documento" = T0."ID_Tipo_Documento"
      LEFT JOIN "Personal" P      ON P."ID_Personal" = T0."ID_Personal"
      LEFT JOIN "Catalogo_Area" A ON A."ID_Area" = P."ID_Area"
      LEFT JOIN "Usuario" T1      ON T1."UsuarioID" = T0."UsuarioID_Create"
     WHERE T0."UsuarioID" = "HV_ID_Usuario";
END;
$$;

-- Name: ERP_USUARIO_ELIMINAR(bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: CAF_GOVERNANCE; Owner: -

CREATE PROCEDURE "CAF_GOVERNANCE"."ERP_USUARIO_ELIMINAR"(IN "HV_ID_Usuario" bigint, IN "HV_UsuarioID_Update" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
DECLARE
    lv_n         INT := 0;
    lv_es_admin  INT := 0;
    lv_otros_adm INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_USUARIO_ELIMINAR';
    BEGIN
        IF "HV_UsuarioID_Update" IS NULL OR "HV_UsuarioID_Update" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        SELECT COUNT(*) INTO lv_n FROM "Usuario" WHERE "UsuarioID" = "HV_ID_Usuario" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El usuario no existe o ya fue eliminado.'; RETURN;
        END IF;
        IF "HV_ID_Usuario" = "HV_UsuarioID_Update" THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'No puede eliminar su propia cuenta.'; RETURN;
        END IF;
        SELECT COUNT(*) INTO lv_es_admin FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" UL
          JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" L ON L."ID_Rol" = UL."ID_Rol" AND L."Codigo" = 'ROL_CAF_ADMIN'
         WHERE UL."UsuarioID" = "HV_ID_Usuario" AND UL."Eliminado" = 'N';
        SELECT COUNT(DISTINCT UL."UsuarioID") INTO lv_otros_adm FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" UL
          JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" L ON L."ID_Rol" = UL."ID_Rol" AND L."Codigo" = 'ROL_CAF_ADMIN'
          JOIN "Usuario" U ON U."UsuarioID" = UL."UsuarioID" AND U."Eliminado" = 'N' AND U."Activo" = 'S'
         WHERE UL."Eliminado" = 'N' AND UL."UsuarioID" <> "HV_ID_Usuario";
        IF lv_es_admin > 0 AND lv_otros_adm = 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Es el último administrador activo; no se puede eliminar.'; RETURN;
        END IF;

        UPDATE "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol"
           SET "Eliminado" = 'Y', "UsuarioID_Update" = "HV_UsuarioID_Update", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "UsuarioID" = "HV_ID_Usuario" AND "Eliminado" = 'N';
        UPDATE "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Sesion" SET "Token_Restablecer_Hash" = NULL, "Token_Restablecer_Expira" = NULL WHERE "UsuarioID" = "HV_ID_Usuario";
        UPDATE "Usuario"
           SET "Eliminado" = 'Y',
               "UsuarioID_Update" = "HV_UsuarioID_Update", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "UsuarioID" = "HV_ID_Usuario";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Usuario eliminado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_USUARIO_ELIMINAR';
    END;
END;
$$;

-- Name: ERP_USUARIO_LICENCIA_AGREGAR(bigint, bigint, bigint, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: CAF_GOVERNANCE; Owner: -

CREATE PROCEDURE "CAF_GOVERNANCE"."ERP_USUARIO_LICENCIA_AGREGAR"(IN "HV_ID_Usuario" bigint, IN "HV_ID_Rol" bigint, IN "HV_ID_Catalogo_Sede" bigint, IN "HV_UsuarioID_Create" bigint, INOUT "HV_ID_Usuario_Licencia_Result" bigint DEFAULT NULL::bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
DECLARE
    lv_n         INT := 0;
    lv_id        BIGINT;
    lv_eliminado CHAR(1);
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_USUARIO_LICENCIA_AGREGAR';
    "HV_ID_Usuario_Licencia_Result" := 0;
    BEGIN
        IF "HV_UsuarioID_Create" IS NULL OR "HV_UsuarioID_Create" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        SELECT COUNT(*) INTO lv_n FROM "Usuario" WHERE "UsuarioID" = "HV_ID_Usuario" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El usuario no existe.'; RETURN; END IF;
        SELECT COUNT(*) INTO lv_n FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" WHERE "ID_Rol" = "HV_ID_Rol" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El rol no existe o está inactivo.'; RETURN; END IF;
        SELECT COUNT(*) INTO lv_n FROM "Catalogo_Sede" WHERE "ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede" AND "Eliminado" = 'N' AND "Activo" = 'Y';
        IF lv_n = 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La sede no existe o está inactiva.'; RETURN; END IF;

        SELECT MAX("ID_Usuario_Rol"), MAX("Eliminado") INTO lv_id, lv_eliminado
          FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol"
         WHERE "UsuarioID" = "HV_ID_Usuario" AND "ID_Rol" = "HV_ID_Rol" AND "ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede";

        IF lv_id IS NOT NULL AND lv_eliminado = 'N' THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'El usuario ya tiene ese rol en esa sede.'; RETURN;
        ELSIF lv_id IS NOT NULL THEN
            UPDATE "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol"
               SET "Eliminado" = 'N', "UsuarioID_Update" = "HV_UsuarioID_Create", "UpdateDate" = CURRENT_TIMESTAMP
             WHERE "ID_Usuario_Rol" = lv_id;
            "HV_ID_Usuario_Licencia_Result" := lv_id;
        ELSE
            INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" ("UsuarioID","ID_Rol","ID_Catalogo_Sede","UsuarioID_Create")
            VALUES ("HV_ID_Usuario", "HV_ID_Rol", "HV_ID_Catalogo_Sede", "HV_UsuarioID_Create")
            RETURNING "ID_Usuario_Rol" INTO "HV_ID_Usuario_Licencia_Result";
        END IF;

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Rol asignado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_USUARIO_LICENCIA_AGREGAR';
        "HV_ID_Usuario_Licencia_Result" := 0;
    END;
END;
$$;

-- Name: ERP_USUARIO_LICENCIA_LISTAR_POR_PADRE(bigint); Type: FUNCTION; Schema: CAF_GOVERNANCE; Owner: -

CREATE FUNCTION "CAF_GOVERNANCE"."ERP_USUARIO_LICENCIA_LISTAR_POR_PADRE"("HV_ID_Usuario" bigint) RETURNS TABLE("ID_Usuario_Rol" bigint, "UsuarioID" bigint, "ID_Rol" bigint, "Codigo_Licencia" character varying, "Licencia" character varying, "ID_Catalogo_Sede" bigint, "Codigo_Sede" character varying, "Sede" character varying, "CreateDate" timestamp without time zone)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Usuario_Rol", T0."UsuarioID", T0."ID_Rol", L."Codigo", L."Descripcion",
           T0."ID_Catalogo_Sede", S."Codigo", S."Descripcion", T0."CreateDate"
      FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" T0
      JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" L ON L."ID_Rol" = T0."ID_Rol"
      JOIN "Catalogo_Sede" S     ON S."ID_Catalogo_Sede" = T0."ID_Catalogo_Sede"
     WHERE T0."UsuarioID" = "HV_ID_Usuario" AND T0."Eliminado" = 'N'
     ORDER BY L."Orden", S."Orden";
END;
$$;

-- Name: ERP_USUARIO_LICENCIA_QUITAR(bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: CAF_GOVERNANCE; Owner: -

CREATE PROCEDURE "CAF_GOVERNANCE"."ERP_USUARIO_LICENCIA_QUITAR"(IN "HV_ID_Usuario_Rol" bigint, IN "HV_UsuarioID_Update" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
DECLARE
    lv_usuario   BIGINT;
    lv_rol       BIGINT;
    lv_otros_adm INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_USUARIO_LICENCIA_QUITAR';
    BEGIN
        IF "HV_UsuarioID_Update" IS NULL OR "HV_UsuarioID_Update" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        SELECT MAX(UL."UsuarioID"), MAX(UL."ID_Rol") INTO lv_usuario, lv_rol
          FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" UL
          JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" L ON L."ID_Rol" = UL."ID_Rol"
         WHERE UL."ID_Usuario_Rol" = "HV_ID_Usuario_Rol" AND UL."Eliminado" = 'N';
        IF lv_usuario IS NULL THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'La asignación no existe o ya fue quitada.'; RETURN;
        END IF;

        -- Nunca dejar el sistema sin quien administre usuarios: si este rol da LIC_CAF_ADMIN_USUARIOS, debe quedar otro usuario activo que la tenga por otro rol.
        IF EXISTS (SELECT 1 FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" RL
                     JOIN "Catalogo_Licencia" X ON X."ID_Licencia" = RL."ID_Licencia" AND X."Codigo" = 'LIC_CAF_ADMIN_USUARIOS'
                    WHERE RL."ID_Rol" = lv_rol AND RL."Eliminado" = 'N') THEN
            SELECT COUNT(DISTINCT UL."UsuarioID") INTO lv_otros_adm FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" UL
              JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" RL ON RL."ID_Rol" = UL."ID_Rol" AND RL."Eliminado" = 'N'
              JOIN "Catalogo_Licencia" X ON X."ID_Licencia" = RL."ID_Licencia" AND X."Codigo" = 'LIC_CAF_ADMIN_USUARIOS'
              JOIN "Usuario" U ON U."UsuarioID" = UL."UsuarioID" AND U."Eliminado" = 'N' AND U."Activo" = 'S'
             WHERE UL."Eliminado" = 'N' AND UL."ID_Usuario_Rol" <> "HV_ID_Usuario_Rol";
            IF lv_otros_adm = 0 THEN
                "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Es el último rol de administrador activo; no se puede quitar.'; RETURN;
            END IF;
        END IF;

        UPDATE "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol"
           SET "Eliminado" = 'Y', "UsuarioID_Update" = "HV_UsuarioID_Update", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Usuario_Rol" = "HV_ID_Usuario_Rol";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Rol retirado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_USUARIO_LICENCIA_QUITAR';
    END;
END;
$$;

-- Name: ERP_USUARIO_LISTAR(character varying, character varying, character); Type: FUNCTION; Schema: CAF_GOVERNANCE; Owner: -

CREATE FUNCTION "CAF_GOVERNANCE"."ERP_USUARIO_LISTAR"("HV_Filtro_Texto" character varying DEFAULT NULL::character varying, "HV_Codigo_Licencia" character varying DEFAULT NULL::character varying, "HV_Incluir_Eliminados" character DEFAULT 'N'::bpchar) RETURNS TABLE("UsuarioID" bigint, "Email" character varying, "ID_Tipo_Documento" bigint, "Tipo_Documento" character varying, "DNI" character varying, "Apellido_Paterno" character varying, "Apellido_Materno" character varying, "Nombres" character varying, "Nombre_Completo" character varying, "ID_Personal" bigint, "Area" character varying, "Empresa_Externa" character varying, "Licencias" character varying, "Tiene_Password" character, "Password_Requiere_Cambio" character, "Bloqueado" character, "Ultimo_Ingreso" timestamp without time zone, "Activo" character, "Eliminado" character, "UsuarioID_Create" bigint, "Nombre_Usuario" character varying, "UsuarioID_Update" bigint, "CreateDate" timestamp without time zone, "UpdateDate" timestamp without time zone)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."UsuarioID", T0."Email", T0."ID_Tipo_Documento", "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_ETIQUETA_DOCUMENTO"(TD."ID_Tipo_Documento"), T0."DNI",
           T0."Apellido_Paterno", T0."Apellido_Materno", T0."Nombres",
           CAST(T0."Apellido_Paterno" || COALESCE(' ' || T0."Apellido_Materno", '') || ', ' || T0."Nombres" AS VARCHAR),
           T0."ID_Personal", A."Descripcion", EX."Empresa_Externa",
           CAST((SELECT STRING_AGG(L."Codigo" || '@' || S."Codigo", ', ' ORDER BY L."Orden", S."Orden")
                   FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" UL
                   JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" L ON L."ID_Rol" = UL."ID_Rol"
                   JOIN "Catalogo_Sede" S     ON S."ID_Catalogo_Sede" = UL."ID_Catalogo_Sede"
                  WHERE UL."UsuarioID" = T0."UsuarioID" AND UL."Eliminado" = 'N') AS VARCHAR),
           CAST(CASE WHEN SE."Password_Hash" IS NULL THEN 'N' ELSE 'Y' END AS CHAR(1)),
           SE."Password_Requiere_Cambio",
           CAST(CASE WHEN SE."Bloqueado_Hasta" IS NOT NULL AND SE."Bloqueado_Hasta" > CURRENT_TIMESTAMP THEN 'Y' ELSE 'N' END AS CHAR(1)),
           SE."Ultimo_Ingreso",
           T0."Activo", T0."Eliminado", T0."UsuarioID_Create",
           CAST(CASE WHEN T0."UsuarioID_Create" = 0 THEN 'Sistema' ELSE T1."Nombres" || ' ' || T1."Apellido_Paterno" END AS VARCHAR),
           T0."UsuarioID_Update", T0."CreateDate", T0."UpdateDate"
      FROM "Usuario" T0
      LEFT JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Sesion" SE ON SE."UsuarioID" = T0."UsuarioID"
      LEFT JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Externo" EX ON EX."UsuarioID" = T0."UsuarioID"
      JOIN "Catalogo_Tipo_Documento" TD ON TD."ID_Tipo_Documento" = T0."ID_Tipo_Documento"
      LEFT JOIN "Personal" P      ON P."ID_Personal" = T0."ID_Personal"
      LEFT JOIN "Catalogo_Area" A ON A."ID_Area" = P."ID_Area"
      LEFT JOIN "Usuario" T1      ON T1."UsuarioID" = T0."UsuarioID_Create"
     WHERE ("HV_Incluir_Eliminados" = 'Y' OR T0."Eliminado" = 'N')
       AND ("HV_Filtro_Texto" IS NULL
            OR UPPER(T0."Apellido_Paterno" || ' ' || COALESCE(T0."Apellido_Materno",'') || ' ' || T0."Nombres" || ' ' || T0."Email")
               LIKE '%' || UPPER(TRIM("HV_Filtro_Texto")) || '%')
       AND ("HV_Codigo_Licencia" IS NULL OR EXISTS (
                SELECT 1 FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" UL
                  JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" L ON L."ID_Rol" = UL."ID_Rol"
                 WHERE UL."UsuarioID" = T0."UsuarioID" AND UL."Eliminado" = 'N' AND L."Codigo" = "HV_Codigo_Licencia"))
     ORDER BY T0."Apellido_Paterno", T0."Nombres";
END;
$$;

-- Name: ERP_USUARIO_LOGIN_REGISTRAR(bigint, character, bigint, bigint, bigint, timestamp without time zone, integer, character varying); Type: PROCEDURE; Schema: CAF_GOVERNANCE; Owner: -

CREATE PROCEDURE "CAF_GOVERNANCE"."ERP_USUARIO_LOGIN_REGISTRAR"(IN "HV_ID_Usuario" bigint, IN "HV_Exitoso" character, IN "HV_Max_Intentos" bigint, IN "HV_Minutos_Bloqueo" bigint, INOUT "HV_Intentos_Fallidos" bigint DEFAULT NULL::bigint, INOUT "HV_Bloqueado_Hasta" timestamp without time zone DEFAULT NULL::timestamp without time zone, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
DECLARE
    lv_n        INT := 0;
    lv_intentos BIGINT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_USUARIO_LOGIN_REGISTRAR';
    BEGIN
        IF "HV_Exitoso" IS NULL OR "HV_Exitoso" NOT IN ('Y','N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Exitoso debe ser Y o N.'; RETURN;
        END IF;
        IF "HV_Max_Intentos" IS NULL OR "HV_Max_Intentos" < 1 OR "HV_Minutos_Bloqueo" IS NULL OR "HV_Minutos_Bloqueo" < 1 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Parámetros de bloqueo no válidos.'; RETURN;
        END IF;
        SELECT COUNT(*) INTO lv_n FROM "Usuario" WHERE "UsuarioID" = "HV_ID_Usuario" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El usuario no existe.'; RETURN;
        END IF;

        IF "HV_Exitoso" = 'Y' THEN
            UPDATE "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Sesion"
               SET "Intentos_Fallidos" = 0, "Bloqueado_Hasta" = NULL, "Ultimo_Ingreso" = CURRENT_TIMESTAMP
             WHERE "UsuarioID" = "HV_ID_Usuario";
            "HV_Intentos_Fallidos" := 0;
            "HV_Bloqueado_Hasta"   := NULL;
            "HV_Mensaje"           := 'Acceso registrado.';
        ELSE
            SELECT "Intentos_Fallidos" + 1 INTO lv_intentos FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Sesion" WHERE "UsuarioID" = "HV_ID_Usuario";
            IF lv_intentos >= "HV_Max_Intentos" THEN
                UPDATE "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Sesion"
                   SET "Intentos_Fallidos" = 0,
                       "Bloqueado_Hasta" = CURRENT_TIMESTAMP + ("HV_Minutos_Bloqueo" * INTERVAL '1 minute')
                 WHERE "UsuarioID" = "HV_ID_Usuario";
                SELECT "Bloqueado_Hasta" INTO "HV_Bloqueado_Hasta" FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Sesion" WHERE "UsuarioID" = "HV_ID_Usuario";
                "HV_Intentos_Fallidos" := lv_intentos;
                "HV_Mensaje" := 'Cuenta bloqueada temporalmente por intentos fallidos.';
            ELSE
                UPDATE "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Sesion" SET "Intentos_Fallidos" = lv_intentos WHERE "UsuarioID" = "HV_ID_Usuario";
                "HV_Intentos_Fallidos" := lv_intentos;
                "HV_Bloqueado_Hasta"   := NULL;
                "HV_Mensaje" := 'Intento fallido registrado.';
            END IF;
        END IF;
        "HV_Codigo_Resp" := 100;
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_USUARIO_LOGIN_REGISTRAR';
    END;
END;
$$;

-- Name: ERP_USUARIO_PASSWORD_ACTUALIZAR(bigint, character varying, bigint, integer, character varying); Type: PROCEDURE; Schema: CAF_GOVERNANCE; Owner: -

CREATE PROCEDURE "CAF_GOVERNANCE"."ERP_USUARIO_PASSWORD_ACTUALIZAR"(IN "HV_ID_Usuario" bigint, IN "HV_Password_Hash" character varying, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
DECLARE
    lv_n INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_USUARIO_PASSWORD_ACTUALIZAR';
    BEGIN
        IF "HV_Password_Hash" IS NULL OR LENGTH(TRIM("HV_Password_Hash")) < 20 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Hash de contraseña no válido.'; RETURN;
        END IF;
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        SELECT COUNT(*) INTO lv_n FROM "Usuario" WHERE "UsuarioID" = "HV_ID_Usuario" AND "Eliminado" = 'N' AND "Activo" = 'S';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El usuario no existe o está inactivo.'; RETURN;
        END IF;

        UPDATE "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Sesion"
           SET "Password_Hash" = "HV_Password_Hash", "Password_Requiere_Cambio" = 'N',
               "Token_Restablecer_Hash" = NULL, "Token_Restablecer_Expira" = NULL,
               "Intentos_Fallidos" = 0, "Bloqueado_Hasta" = NULL
         WHERE "UsuarioID" = "HV_ID_Usuario";
        UPDATE "Usuario" SET "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP WHERE "UsuarioID" = "HV_ID_Usuario";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Contraseña actualizada correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_USUARIO_PASSWORD_ACTUALIZAR';
    END;
END;
$$;

-- Name: ERP_USUARIO_PERMISO_LISTAR(bigint); Type: FUNCTION; Schema: CAF_GOVERNANCE; Owner: -

CREATE FUNCTION "CAF_GOVERNANCE"."ERP_USUARIO_PERMISO_LISTAR"("HV_ID_Usuario" bigint) RETURNS TABLE("Codigo_Permiso" character varying, "Descripcion" character varying, "Modulo" character varying, "Sedes" character varying, "Roles" character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-16
    RETURN QUERY
    SELECT P."Codigo", P."Descripcion", P."Modulo",
           CAST(STRING_AGG(DISTINCT S."Codigo", ', ') AS VARCHAR),
           CAST(STRING_AGG(DISTINCT L."Descripcion", ', ') AS VARCHAR)
      FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" UL
      JOIN "Usuario" U            ON U."UsuarioID" = UL."UsuarioID" AND U."Eliminado" = 'N' AND U."Activo" = 'S'
      JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" L  ON L."ID_Rol" = UL."ID_Rol" AND L."Eliminado" = 'N'
      JOIN "Catalogo_Sede" S      ON S."ID_Catalogo_Sede" = UL."ID_Catalogo_Sede" AND S."Eliminado" = 'N'
      JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" LP  ON LP."ID_Rol" = L."ID_Rol" AND LP."Eliminado" = 'N'
      JOIN "Catalogo_Licencia" P   ON P."ID_Licencia" = LP."ID_Licencia" AND P."Eliminado" = 'N' AND 1=1
     WHERE UL."UsuarioID" = "HV_ID_Usuario" AND UL."Eliminado" = 'N'
     GROUP BY P."Codigo", P."Descripcion", P."Modulo", P."Orden"
     ORDER BY P."Orden", P."Codigo";
END;
$$;

-- Name: ERP_USUARIO_PERMISO_VERIFICAR(bigint, character varying, bigint); Type: FUNCTION; Schema: CAF_GOVERNANCE; Owner: -

CREATE FUNCTION "CAF_GOVERNANCE"."ERP_USUARIO_PERMISO_VERIFICAR"("HV_ID_Usuario" bigint, "HV_Codigo_Permiso" character varying, "HV_ID_Catalogo_Sede" bigint) RETURNS TABLE("Tiene" character)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-16
    RETURN QUERY
    SELECT CAST(CASE WHEN COUNT(*) > 0 THEN 'Y' ELSE 'N' END AS CHAR(1))
      FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" UL
      JOIN "Usuario" U           ON U."UsuarioID" = UL."UsuarioID" AND U."Eliminado" = 'N' AND U."Activo" = 'S'
      JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" L ON L."ID_Rol" = UL."ID_Rol" AND L."Eliminado" = 'N'
      JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" LP ON LP."ID_Rol" = L."ID_Rol" AND LP."Eliminado" = 'N'
      JOIN "Catalogo_Licencia" P  ON P."ID_Licencia" = LP."ID_Licencia" AND P."Eliminado" = 'N' AND 1=1
     WHERE UL."UsuarioID" = "HV_ID_Usuario"
       AND P."Codigo" = "HV_Codigo_Permiso"
       AND UL."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede"
       AND UL."Eliminado" = 'N';
END;
$$;

-- Name: ERP_USUARIO_TOKEN_REGISTRAR(bigint, character varying, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: CAF_GOVERNANCE; Owner: -

CREATE PROCEDURE "CAF_GOVERNANCE"."ERP_USUARIO_TOKEN_REGISTRAR"(IN "HV_ID_Usuario" bigint, IN "HV_Token_Hash" character varying, IN "HV_Minutos_Vigencia" bigint, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
DECLARE
    lv_n INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_USUARIO_TOKEN_REGISTRAR';
    BEGIN
        IF "HV_Token_Hash" IS NULL OR LENGTH(TRIM("HV_Token_Hash")) < 20 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Token no válido.'; RETURN;
        END IF;
        IF "HV_Minutos_Vigencia" IS NULL OR "HV_Minutos_Vigencia" < 1 OR "HV_Minutos_Vigencia" > 10080 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La vigencia debe estar entre 1 minuto y 7 días.'; RETURN;
        END IF;
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        SELECT COUNT(*) INTO lv_n FROM "Usuario" WHERE "UsuarioID" = "HV_ID_Usuario" AND "Eliminado" = 'N' AND "Activo" = 'S';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El usuario no existe o está inactivo.'; RETURN;
        END IF;

        UPDATE "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Sesion"
           SET "Token_Restablecer_Hash" = "HV_Token_Hash",
               "Token_Restablecer_Expira" = CURRENT_TIMESTAMP + ("HV_Minutos_Vigencia" * INTERVAL '1 minute')
         WHERE "UsuarioID" = "HV_ID_Usuario";
        UPDATE "Usuario" SET "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP WHERE "UsuarioID" = "HV_ID_Usuario";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Token registrado.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_USUARIO_TOKEN_REGISTRAR';
    END;
END;
$$;

-- Name: TEST_LICENCIA_PERMISO_ASIGNAR(bigint, character varying, bigint, integer, character varying); Type: PROCEDURE; Schema: CAF_GOVERNANCE; Owner: -

CREATE PROCEDURE "CAF_GOVERNANCE"."TEST_LICENCIA_PERMISO_ASIGNAR"(IN "HV_ID_Rol" bigint, IN "HV_Codigos_Permiso" character varying, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
DECLARE
    lv_n            INT := 0;
    lv_lista        VARCHAR(2100);
    lv_desconocidos VARCHAR(2000);
    lv_admins       INT := 0;
    lv_tiene_admin  INT := 0;
BEGIN
    -- V1.0 2026-10-16
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en TEST_LICENCIA_PERMISO_ASIGNAR';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        SELECT COUNT(*) INTO lv_n FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol"
         WHERE "ID_Rol" = "HV_ID_Rol" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El rol no existe o ya fue eliminado.'; RETURN;
        END IF;

        -- Lista normalizada: ",COD1,COD2," para comparar con LIKE.
        -- Sin tablas temporales ni UNNEST: se traduce a HANA tal cual.
        lv_lista := ',' || UPPER(REPLACE(REPLACE(REPLACE(COALESCE("HV_Codigos_Permiso", ''), ' ', ''), CHR(9), ''), CHR(10), '')) || ',';

        SELECT STRING_AGG(x, ', ') INTO lv_desconocidos
          FROM (SELECT DISTINCT UPPER(TRIM(c)) AS x
                  FROM REGEXP_SPLIT_TO_TABLE(COALESCE("HV_Codigos_Permiso", ''), ',') AS c
                 WHERE LENGTH(TRIM(c)) > 0) AS pedidos
         WHERE NOT EXISTS (SELECT 1 FROM "Catalogo_Licencia" p
                            WHERE p."Codigo" = pedidos.x AND p."Eliminado" = 'N');
        IF lv_desconocidos IS NOT NULL THEN
            "HV_Codigo_Resp" := 400;
            "HV_Mensaje" := 'Permisos no reconocidos: ' || LEFT(lv_desconocidos, 180); RETURN;
        END IF;

        -- Nunca dejar el sistema sin quien administre usuarios (D-29)
        SELECT COUNT(*) INTO lv_tiene_admin FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" LP
          JOIN "Catalogo_Licencia" P ON P."ID_Licencia" = LP."ID_Licencia"
         WHERE LP."ID_Rol" = "HV_ID_Rol" AND LP."Eliminado" = 'N'
           AND P."Codigo" = 'LIC_CAF_ADMIN_USUARIOS';
        IF lv_tiene_admin > 0 AND lv_lista NOT LIKE '%,LIC_CAF_ADMIN_USUARIOS,%' THEN
            SELECT COUNT(DISTINCT UL."UsuarioID") INTO lv_admins
              FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" UL
              JOIN "Usuario" U ON U."UsuarioID" = UL."UsuarioID" AND U."Eliminado" = 'N' AND U."Activo" = 'S'
              JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" LP ON LP."ID_Rol" = UL."ID_Rol" AND LP."Eliminado" = 'N'
              JOIN "Catalogo_Licencia" P ON P."ID_Licencia" = LP."ID_Licencia" AND P."Codigo" = 'LIC_CAF_ADMIN_USUARIOS'
             WHERE UL."Eliminado" = 'N' AND UL."ID_Rol" <> "HV_ID_Rol";
            IF lv_admins = 0 THEN
                "HV_Codigo_Resp" := 101;
                "HV_Mensaje" := 'Es el único rol que administra usuarios; no se puede quitar ese permiso.'; RETURN;
            END IF;
        END IF;

        -- Retirar los que ya no vienen
        UPDATE "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" LP
           SET "Eliminado" = 'Y', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
          FROM "Catalogo_Licencia" P
         WHERE P."ID_Licencia" = LP."ID_Licencia"
           AND LP."ID_Rol" = "HV_ID_Rol" AND LP."Eliminado" = 'N'
           AND lv_lista NOT LIKE '%,' || P."Codigo" || ',%';

        -- Reactivar los que estaban quitados
        UPDATE "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" LP
           SET "Eliminado" = 'N', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
          FROM "Catalogo_Licencia" P
         WHERE P."ID_Licencia" = LP."ID_Licencia"
           AND LP."ID_Rol" = "HV_ID_Rol" AND LP."Eliminado" = 'Y'
           AND lv_lista LIKE '%,' || P."Codigo" || ',%';

        -- Agregar los nuevos
        INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" ("ID_Rol","ID_Licencia","UsuarioID_Create")
        SELECT "HV_ID_Rol", P."ID_Licencia", "HV_UsuarioID"
          FROM "Catalogo_Licencia" P
         WHERE lv_lista LIKE '%,' || P."Codigo" || ',%'
           AND P."Eliminado" = 'N' AND 1=1
           AND NOT EXISTS (SELECT 1 FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" LP
                            WHERE LP."ID_Rol" = "HV_ID_Rol"
                              AND LP."ID_Licencia" = P."ID_Licencia");

        SELECT COUNT(*) INTO lv_n FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia"
         WHERE "ID_Rol" = "HV_ID_Rol" AND "Eliminado" = 'N';
        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'El rol quedó con ' || lv_n || ' permisos.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en TEST_LICENCIA_PERMISO_ASIGNAR';
    END;
END;
$$;

-- Name: TEST_LICENCIA_PERMISO_LISTAR_POR_PADRE(bigint); Type: FUNCTION; Schema: CAF_GOVERNANCE; Owner: -

CREATE FUNCTION "CAF_GOVERNANCE"."TEST_LICENCIA_PERMISO_LISTAR_POR_PADRE"("HV_ID_Rol" bigint) RETURNS TABLE("ID_Licencia" bigint, "Codigo" character varying, "Descripcion" character varying, "Modulo" character varying, "Orden" bigint, "Asignado" character)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-16
    RETURN QUERY
    SELECT T0."ID_Licencia", T0."Codigo", T0."Descripcion", T0."Modulo", T0."Orden",
           CAST(CASE WHEN LP."ID_Rol_Licencia" IS NULL THEN 'N' ELSE 'Y' END AS CHAR(1))
      FROM "Catalogo_Licencia" T0
      LEFT JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" LP
             ON LP."ID_Licencia" = T0."ID_Licencia"
            AND LP."ID_Rol" = "HV_ID_Rol"
            AND LP."Eliminado" = 'N'
     WHERE T0."Eliminado" = 'N'
     ORDER BY T0."Orden", T0."Codigo";
END;
$$;

-- Name: TEST_USUARIO_LICENCIA_VERIFICAR(bigint, character varying, bigint); Type: FUNCTION; Schema: CAF_GOVERNANCE; Owner: -

CREATE FUNCTION "CAF_GOVERNANCE"."TEST_USUARIO_LICENCIA_VERIFICAR"("HV_ID_Usuario" bigint, "HV_Codigo_Licencia" character varying, "HV_ID_Catalogo_Sede" bigint) RETURNS TABLE("Tiene" character)
    LANGUAGE plpgsql
    SET search_path TO 'CAF_GOVERNANCE'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT CAST(CASE WHEN COUNT(*) > 0 THEN 'Y' ELSE 'N' END AS CHAR(1))
      FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" UL
      JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" L ON L."ID_Rol" = UL."ID_Rol"
      JOIN "Usuario" U           ON U."UsuarioID" = UL."UsuarioID"
     WHERE UL."UsuarioID" = "HV_ID_Usuario"
       AND L."Codigo" = "HV_Codigo_Licencia"
       AND UL."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede"
       AND UL."Eliminado" = 'N' AND L."Eliminado" = 'N'
       AND U."Eliminado" = 'N' AND U."Activo" = 'S';
END;
$$;

-- Name: Catalogo_Area; Type: TABLE; Schema: CAF_GOVERNANCE; Owner: -

CREATE TABLE "CAF_GOVERNANCE"."Catalogo_Area" (
    "ID_Area" bigint CONSTRAINT "Catalogo_Area_ID_Catalogo_Area_not_null" NOT NULL,
    "Codigo" character varying(50) NOT NULL,
    "Descripcion" character varying(500) NOT NULL,
    "Orden" bigint DEFAULT 0 NOT NULL,
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    CONSTRAINT "CK_Catalogo_Area_Flags" CHECK (("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])))
);

-- Name: Catalogo_Area_ID_Catalogo_Area_seq; Type: SEQUENCE; Schema: CAF_GOVERNANCE; Owner: -

ALTER TABLE "CAF_GOVERNANCE"."Catalogo_Area" ALTER COLUMN "ID_Area" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "CAF_GOVERNANCE"."Catalogo_Area_ID_Catalogo_Area_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: Catalogo_Cargo; Type: TABLE; Schema: CAF_GOVERNANCE; Owner: -

CREATE TABLE "CAF_GOVERNANCE"."Catalogo_Cargo" (
    "ID_Cargo" bigint CONSTRAINT "Catalogo_Cargo_ID_Catalogo_Cargo_not_null" NOT NULL,
    "Codigo" character varying(50) NOT NULL,
    "Descripcion" character varying(500) NOT NULL,
    "Orden" bigint DEFAULT 0 NOT NULL,
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    CONSTRAINT "CK_Catalogo_Cargo_Flags" CHECK (("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])))
);

-- Name: Catalogo_Cargo_ID_Catalogo_Cargo_seq; Type: SEQUENCE; Schema: CAF_GOVERNANCE; Owner: -

ALTER TABLE "CAF_GOVERNANCE"."Catalogo_Cargo" ALTER COLUMN "ID_Cargo" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "CAF_GOVERNANCE"."Catalogo_Cargo_ID_Catalogo_Cargo_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: Catalogo_Empresa_Grupo; Type: TABLE; Schema: CAF_GOVERNANCE; Owner: -

CREATE TABLE "CAF_GOVERNANCE"."Catalogo_Empresa_Grupo" (
    "ID_Empresa" bigint CONSTRAINT "Catalogo_Empresa_Grupo_ID_Catalogo_Empresa_Grupo_not_null" NOT NULL,
    "Codigo" character varying(60) NOT NULL,
    "Descripcion" character varying(500) NOT NULL,
    "Orden" bigint DEFAULT 0 NOT NULL,
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    CONSTRAINT "CK_Catalogo_Empresa_Grupo_Flags" CHECK (("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])))
);

-- Name: Catalogo_Empresa_Grupo_ID_Catalogo_Empresa_Grupo_seq; Type: SEQUENCE; Schema: CAF_GOVERNANCE; Owner: -

ALTER TABLE "CAF_GOVERNANCE"."Catalogo_Empresa_Grupo" ALTER COLUMN "ID_Empresa" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "CAF_GOVERNANCE"."Catalogo_Empresa_Grupo_ID_Catalogo_Empresa_Grupo_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: Catalogo_Licencia; Type: TABLE; Schema: CAF_GOVERNANCE; Owner: -

CREATE TABLE "CAF_GOVERNANCE"."Catalogo_Licencia" (
    "ID_Licencia" bigint CONSTRAINT "Catalogo_Licencia_ID_Catalogo_Licencia_not_null" NOT NULL,
    "Codigo" character varying(50) NOT NULL,
    "Descripcion" character varying(500) NOT NULL,
    "Modulo" character varying(100) NOT NULL,
    "Orden" bigint DEFAULT 0 NOT NULL,
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    CONSTRAINT "CK_Catalogo_Licencia_Flags" CHECK (("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])))
);

-- Name: Catalogo_Licencia_ID_Catalogo_Licencia_seq; Type: SEQUENCE; Schema: CAF_GOVERNANCE; Owner: -

ALTER TABLE "CAF_GOVERNANCE"."Catalogo_Licencia" ALTER COLUMN "ID_Licencia" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "CAF_GOVERNANCE"."Catalogo_Licencia_ID_Catalogo_Licencia_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: Catalogo_Sede; Type: TABLE; Schema: CAF_GOVERNANCE; Owner: -

CREATE TABLE "CAF_GOVERNANCE"."Catalogo_Sede" (
    "ID_Catalogo_Sede" bigint NOT NULL,
    "Codigo" character varying(50) NOT NULL,
    "Descripcion" character varying(500) NOT NULL,
    "Direccion" character varying(500),
    "Orden" bigint DEFAULT 0 NOT NULL,
    "Activo" character(1) DEFAULT 'Y'::bpchar NOT NULL,
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    "Aplica_Cochera" character(1) DEFAULT 'N'::bpchar NOT NULL,
    CONSTRAINT "CK_Catalogo_Sede_Cochera" CHECK (("Aplica_Cochera" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar]))),
    CONSTRAINT "CK_Catalogo_Sede_Flags" CHECK ((("Activo" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])) AND ("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar]))))
);

-- Name: Catalogo_Sede_ID_Catalogo_Sede_seq; Type: SEQUENCE; Schema: CAF_GOVERNANCE; Owner: -

ALTER TABLE "CAF_GOVERNANCE"."Catalogo_Sede" ALTER COLUMN "ID_Catalogo_Sede" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "CAF_GOVERNANCE"."Catalogo_Sede_ID_Catalogo_Sede_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: Catalogo_Tipo_Documento; Type: TABLE; Schema: CAF_GOVERNANCE; Owner: -

CREATE TABLE "CAF_GOVERNANCE"."Catalogo_Tipo_Documento" (
    "ID_Tipo_Documento" bigint CONSTRAINT "Catalogo_Tipo_Documento_ID_Catalogo_Tipo_Documento_not_null" NOT NULL,
    "Codigo" character varying(60) NOT NULL,
    "Descripcion" character varying(500) NOT NULL,
    "Orden" bigint DEFAULT 0 NOT NULL,
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    "Requiere_Aprobacion" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "Codigo_Sunat" character varying(2),
    CONSTRAINT "CK_Catalogo_Tipo_Documento_Flags" CHECK (("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])))
);

-- Name: Catalogo_Tipo_Documento_ID_Catalogo_Tipo_Documento_seq; Type: SEQUENCE; Schema: CAF_GOVERNANCE; Owner: -

ALTER TABLE "CAF_GOVERNANCE"."Catalogo_Tipo_Documento" ALTER COLUMN "ID_Tipo_Documento" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "CAF_GOVERNANCE"."Catalogo_Tipo_Documento_ID_Catalogo_Tipo_Documento_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: Personal; Type: TABLE; Schema: CAF_GOVERNANCE; Owner: -

CREATE TABLE "CAF_GOVERNANCE"."Personal" (
    "ID_Personal" bigint NOT NULL,
    "ID_Tipo_Documento" bigint CONSTRAINT "Personal_ID_Catalogo_Tipo_Documento_not_null" NOT NULL,
    "DNI" character varying(20) CONSTRAINT "Personal_Numero_Documento_not_null" NOT NULL,
    "Apellido_Paterno" character varying(150) NOT NULL,
    "Apellido_Materno" character varying(150),
    "Nombres" character varying(300) NOT NULL,
    "ID_Area" bigint CONSTRAINT "Personal_ID_Catalogo_Area_not_null" NOT NULL,
    "ID_Cargo" bigint,
    "ID_Empresa" bigint CONSTRAINT "Personal_ID_Catalogo_Empresa_Grupo_not_null" NOT NULL,
    "Email" character varying(500),
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    CONSTRAINT "CK_Personal_Eliminado" CHECK (("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])))
);

-- Name: Personal_ID_Personal_seq; Type: SEQUENCE; Schema: CAF_GOVERNANCE; Owner: -

ALTER TABLE "CAF_GOVERNANCE"."Personal" ALTER COLUMN "ID_Personal" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "CAF_GOVERNANCE"."Personal_ID_Personal_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: Usuario; Type: TABLE; Schema: CAF_GOVERNANCE; Owner: -

CREATE TABLE "CAF_GOVERNANCE"."Usuario" (
    "UsuarioID" bigint CONSTRAINT "Usuario_ID_Usuario_not_null" NOT NULL,
    "Email" character varying(200) CONSTRAINT "Usuario_Correo_not_null" NOT NULL,
    "ID_Tipo_Documento" bigint CONSTRAINT "Usuario_ID_Catalogo_Tipo_Documento_not_null" NOT NULL,
    "DNI" character varying(20) CONSTRAINT "Usuario_Numero_Documento_not_null" NOT NULL,
    "Apellido_Paterno" character varying(100) NOT NULL,
    "Apellido_Materno" character varying(100),
    "Nombres" character varying(200) NOT NULL,
    "ID_Personal" bigint,
    "Activo" character(1) DEFAULT 'S'::bpchar NOT NULL,
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    CONSTRAINT "CK_Usuario_Activo" CHECK (("Activo" = ANY (ARRAY['S'::bpchar, 'N'::bpchar]))),
    CONSTRAINT "CK_Usuario_Eliminado" CHECK (("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])))
);

-- Name: Usuario_ID_Usuario_seq; Type: SEQUENCE; Schema: CAF_GOVERNANCE; Owner: -

ALTER TABLE "CAF_GOVERNANCE"."Usuario" ALTER COLUMN "UsuarioID" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "CAF_GOVERNANCE"."Usuario_ID_Usuario_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: Catalogo_Area PK_Catalogo_Area; Type: CONSTRAINT; Schema: CAF_GOVERNANCE; Owner: -

ALTER TABLE ONLY "CAF_GOVERNANCE"."Catalogo_Area"
    ADD CONSTRAINT "PK_Catalogo_Area" PRIMARY KEY ("ID_Area");

-- Name: Catalogo_Cargo PK_Catalogo_Cargo; Type: CONSTRAINT; Schema: CAF_GOVERNANCE; Owner: -

ALTER TABLE ONLY "CAF_GOVERNANCE"."Catalogo_Cargo"
    ADD CONSTRAINT "PK_Catalogo_Cargo" PRIMARY KEY ("ID_Cargo");

-- Name: Catalogo_Empresa_Grupo PK_Catalogo_Empresa_Grupo; Type: CONSTRAINT; Schema: CAF_GOVERNANCE; Owner: -

ALTER TABLE ONLY "CAF_GOVERNANCE"."Catalogo_Empresa_Grupo"
    ADD CONSTRAINT "PK_Catalogo_Empresa_Grupo" PRIMARY KEY ("ID_Empresa");

-- Name: Catalogo_Licencia PK_Catalogo_Licencia; Type: CONSTRAINT; Schema: CAF_GOVERNANCE; Owner: -

ALTER TABLE ONLY "CAF_GOVERNANCE"."Catalogo_Licencia"
    ADD CONSTRAINT "PK_Catalogo_Licencia" PRIMARY KEY ("ID_Licencia");

-- Name: Catalogo_Sede PK_Catalogo_Sede; Type: CONSTRAINT; Schema: CAF_GOVERNANCE; Owner: -

ALTER TABLE ONLY "CAF_GOVERNANCE"."Catalogo_Sede"
    ADD CONSTRAINT "PK_Catalogo_Sede" PRIMARY KEY ("ID_Catalogo_Sede");

-- Name: Catalogo_Tipo_Documento PK_Catalogo_Tipo_Documento; Type: CONSTRAINT; Schema: CAF_GOVERNANCE; Owner: -

ALTER TABLE ONLY "CAF_GOVERNANCE"."Catalogo_Tipo_Documento"
    ADD CONSTRAINT "PK_Catalogo_Tipo_Documento" PRIMARY KEY ("ID_Tipo_Documento");

-- Name: Personal PK_Personal; Type: CONSTRAINT; Schema: CAF_GOVERNANCE; Owner: -

ALTER TABLE ONLY "CAF_GOVERNANCE"."Personal"
    ADD CONSTRAINT "PK_Personal" PRIMARY KEY ("ID_Personal");

-- Name: Usuario PK_Usuario; Type: CONSTRAINT; Schema: CAF_GOVERNANCE; Owner: -

ALTER TABLE ONLY "CAF_GOVERNANCE"."Usuario"
    ADD CONSTRAINT "PK_Usuario" PRIMARY KEY ("UsuarioID");

-- Name: Catalogo_Area UQ_Catalogo_Area_Codigo; Type: CONSTRAINT; Schema: CAF_GOVERNANCE; Owner: -

ALTER TABLE ONLY "CAF_GOVERNANCE"."Catalogo_Area"
    ADD CONSTRAINT "UQ_Catalogo_Area_Codigo" UNIQUE ("Codigo");

-- Name: Catalogo_Cargo UQ_Catalogo_Cargo_Codigo; Type: CONSTRAINT; Schema: CAF_GOVERNANCE; Owner: -

ALTER TABLE ONLY "CAF_GOVERNANCE"."Catalogo_Cargo"
    ADD CONSTRAINT "UQ_Catalogo_Cargo_Codigo" UNIQUE ("Codigo");

-- Name: Catalogo_Empresa_Grupo UQ_Catalogo_Empresa_Grupo_Codigo; Type: CONSTRAINT; Schema: CAF_GOVERNANCE; Owner: -

ALTER TABLE ONLY "CAF_GOVERNANCE"."Catalogo_Empresa_Grupo"
    ADD CONSTRAINT "UQ_Catalogo_Empresa_Grupo_Codigo" UNIQUE ("Codigo");

-- Name: Catalogo_Licencia UQ_Catalogo_Licencia_Codigo; Type: CONSTRAINT; Schema: CAF_GOVERNANCE; Owner: -

ALTER TABLE ONLY "CAF_GOVERNANCE"."Catalogo_Licencia"
    ADD CONSTRAINT "UQ_Catalogo_Licencia_Codigo" UNIQUE ("Codigo");

-- Name: Catalogo_Sede UQ_Catalogo_Sede_Codigo; Type: CONSTRAINT; Schema: CAF_GOVERNANCE; Owner: -

ALTER TABLE ONLY "CAF_GOVERNANCE"."Catalogo_Sede"
    ADD CONSTRAINT "UQ_Catalogo_Sede_Codigo" UNIQUE ("Codigo");

-- Name: Catalogo_Tipo_Documento UQ_Catalogo_Tipo_Documento_Codigo; Type: CONSTRAINT; Schema: CAF_GOVERNANCE; Owner: -

ALTER TABLE ONLY "CAF_GOVERNANCE"."Catalogo_Tipo_Documento"
    ADD CONSTRAINT "UQ_Catalogo_Tipo_Documento_Codigo" UNIQUE ("Codigo");

-- Name: Personal UQ_Personal_Documento; Type: CONSTRAINT; Schema: CAF_GOVERNANCE; Owner: -

ALTER TABLE ONLY "CAF_GOVERNANCE"."Personal"
    ADD CONSTRAINT "UQ_Personal_Documento" UNIQUE ("ID_Tipo_Documento", "DNI");

-- Name: Usuario UQ_Usuario_Correo; Type: CONSTRAINT; Schema: CAF_GOVERNANCE; Owner: -

ALTER TABLE ONLY "CAF_GOVERNANCE"."Usuario"
    ADD CONSTRAINT "UQ_Usuario_Correo" UNIQUE ("Email");

-- Name: Usuario UQ_Usuario_Documento; Type: CONSTRAINT; Schema: CAF_GOVERNANCE; Owner: -

ALTER TABLE ONLY "CAF_GOVERNANCE"."Usuario"
    ADD CONSTRAINT "UQ_Usuario_Documento" UNIQUE ("ID_Tipo_Documento", "DNI");

-- Name: IX_Catalogo_Sede_Activa; Type: INDEX; Schema: CAF_GOVERNANCE; Owner: -

CREATE INDEX "IX_Catalogo_Sede_Activa" ON "CAF_GOVERNANCE"."Catalogo_Sede" USING btree ("Eliminado", "Activo", "Orden");

-- Name: IX_Personal_Area; Type: INDEX; Schema: CAF_GOVERNANCE; Owner: -

CREATE INDEX "IX_Personal_Area" ON "CAF_GOVERNANCE"."Personal" USING btree ("ID_Area");

-- Name: IX_Personal_Busqueda; Type: INDEX; Schema: CAF_GOVERNANCE; Owner: -

CREATE INDEX "IX_Personal_Busqueda" ON "CAF_GOVERNANCE"."Personal" USING btree ("Eliminado", "Apellido_Paterno", "Nombres");

-- Name: IX_Usuario_Activo; Type: INDEX; Schema: CAF_GOVERNANCE; Owner: -

CREATE INDEX "IX_Usuario_Activo" ON "CAF_GOVERNANCE"."Usuario" USING btree ("Eliminado", "Activo", "Apellido_Paterno");

-- Name: Personal FK_Personal_Area; Type: FK CONSTRAINT; Schema: CAF_GOVERNANCE; Owner: -

ALTER TABLE ONLY "CAF_GOVERNANCE"."Personal"
    ADD CONSTRAINT "FK_Personal_Area" FOREIGN KEY ("ID_Area") REFERENCES "CAF_GOVERNANCE"."Catalogo_Area"("ID_Area");

-- Name: Personal FK_Personal_Cargo; Type: FK CONSTRAINT; Schema: CAF_GOVERNANCE; Owner: -

ALTER TABLE ONLY "CAF_GOVERNANCE"."Personal"
    ADD CONSTRAINT "FK_Personal_Cargo" FOREIGN KEY ("ID_Cargo") REFERENCES "CAF_GOVERNANCE"."Catalogo_Cargo"("ID_Cargo");

-- Name: Personal FK_Personal_Empresa_Grupo; Type: FK CONSTRAINT; Schema: CAF_GOVERNANCE; Owner: -

ALTER TABLE ONLY "CAF_GOVERNANCE"."Personal"
    ADD CONSTRAINT "FK_Personal_Empresa_Grupo" FOREIGN KEY ("ID_Empresa") REFERENCES "CAF_GOVERNANCE"."Catalogo_Empresa_Grupo"("ID_Empresa");

-- Name: Personal FK_Personal_Tipo_Documento; Type: FK CONSTRAINT; Schema: CAF_GOVERNANCE; Owner: -

ALTER TABLE ONLY "CAF_GOVERNANCE"."Personal"
    ADD CONSTRAINT "FK_Personal_Tipo_Documento" FOREIGN KEY ("ID_Tipo_Documento") REFERENCES "CAF_GOVERNANCE"."Catalogo_Tipo_Documento"("ID_Tipo_Documento");

-- Name: Usuario FK_Usuario_Personal; Type: FK CONSTRAINT; Schema: CAF_GOVERNANCE; Owner: -

ALTER TABLE ONLY "CAF_GOVERNANCE"."Usuario"
    ADD CONSTRAINT "FK_Usuario_Personal" FOREIGN KEY ("ID_Personal") REFERENCES "CAF_GOVERNANCE"."Personal"("ID_Personal");

-- Name: Usuario FK_Usuario_Tipo_Documento; Type: FK CONSTRAINT; Schema: CAF_GOVERNANCE; Owner: -

ALTER TABLE ONLY "CAF_GOVERNANCE"."Usuario"
    ADD CONSTRAINT "FK_Usuario_Tipo_Documento" FOREIGN KEY ("ID_Tipo_Documento") REFERENCES "CAF_GOVERNANCE"."Catalogo_Tipo_Documento"("ID_Tipo_Documento");

-- PostgreSQL database dump complete

