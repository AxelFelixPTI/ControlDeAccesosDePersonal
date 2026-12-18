-- =============================================================================
-- SP_CAF_SEDE_CONTROL_ALL.sql · F5a (D-006, D-020)
-- Estado  : CANDIDATO. Requiere el script 04_F5A_SEDES_MODO_ORIGEN.sql.
-- Rutinas:
--   1 ERP_CAF_SEDE_CONFIG_LISTAR          sedes con su modo de control del personal interno (sin fila = modo 1)
--   2 ERP_CAF_SEDE_CONFIG_GUARDAR         cambia el modo de una sede (1, 2 o 3)
--   3 ERP_CAF_PERSONAL_SEDES_LISTAR       sede principal + adicionales de un trabajador
--   4 ERP_CAF_PERSONAL_SEDES_ASIGNAR      reemplaza las sedes adicionales de un trabajador (lista de ids separada por comas; vacío = ninguna)
--   5 ERP_CAF_FN_PERSONAL_PERTENECE_SEDE  'Y' si la sede es su principal o una adicional activa (lo usarán el interno visitante y el modo de control)
-- Compatibilidad HANA: sin sobrecargas ni parámetros por defecto en las rutinas nuevas (los INOUT de respuesta siguen el patrón del proyecto).
-- =============================================================================
SET search_path TO "TRIANONSATELITAL_CAF_PRODD";

-- 1 ---------------------------------------------------------------------------
DROP FUNCTION IF EXISTS "ERP_CAF_SEDE_CONFIG_LISTAR"();
CREATE OR REPLACE FUNCTION "ERP_CAF_SEDE_CONFIG_LISTAR"()
RETURNS TABLE ("ID_Catalogo_Sede" BIGINT, "Codigo" VARCHAR, "Descripcion" VARCHAR, "Modo_Control_Personal" CHAR(1), "Modo_Texto" VARCHAR)
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-12-18
    RETURN QUERY
    SELECT S."ID_Catalogo_Sede", CAST(S."Codigo" AS VARCHAR), CAST(S."Descripcion" AS VARCHAR),
           CAST(COALESCE(C."Modo_Control_Personal", '1') AS CHAR(1)),
           CAST(CASE COALESCE(C."Modo_Control_Personal", '1')
                     WHEN '1' THEN 'Solo casos especiales'
                     WHEN '2' THEN 'Registro de todos'
                     ELSE 'Apagado' END AS VARCHAR)
      FROM "CAF_GOVERNANCE"."Catalogo_Sede" S
      LEFT JOIN "CAF_Sede_Config" C ON C."ID_Catalogo_Sede" = S."ID_Catalogo_Sede"
     WHERE S."Eliminado" = 'N' AND S."Activo" = 'Y'
     ORDER BY S."Orden", S."Codigo";
END;
$$;

-- 2 ---------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS "ERP_CAF_SEDE_CONFIG_GUARDAR"(BIGINT, VARCHAR, BIGINT, INT, VARCHAR);
CREATE OR REPLACE PROCEDURE "ERP_CAF_SEDE_CONFIG_GUARDAR"(
    IN    "HV_ID_Catalogo_Sede" BIGINT,
    IN    "HV_Modo"             VARCHAR(5),
    IN    "HV_UsuarioID"        BIGINT,
    INOUT "HV_Codigo_Resp"      INT DEFAULT NULL,
    INOUT "HV_Mensaje"          VARCHAR(250) DEFAULT NULL
)
LANGUAGE plpgsql SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_n    INT;
    lv_modo VARCHAR(5);
BEGIN
    -- V1.0 2026-12-18
    "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_SEDE_CONFIG_GUARDAR';
    BEGIN
        lv_modo := TRIM(COALESCE("HV_Modo", ''));
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN; END IF;
        IF lv_modo NOT IN ('1','2','3') THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El modo debe ser 1 (solo casos especiales), 2 (registro de todos) o 3 (apagado).'; RETURN; END IF;
        SELECT COUNT(*) INTO lv_n FROM "CAF_GOVERNANCE"."Catalogo_Sede" WHERE "ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'La sede no existe.'; RETURN; END IF;
        SELECT COUNT(*) INTO lv_n FROM "CAF_Sede_Config" WHERE "ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede";
        IF lv_n = 0 THEN
            INSERT INTO "CAF_Sede_Config" ("ID_Catalogo_Sede", "Modo_Control_Personal", "UsuarioID_Create") VALUES ("HV_ID_Catalogo_Sede", lv_modo, "HV_UsuarioID");
        ELSE
            UPDATE "CAF_Sede_Config" SET "Modo_Control_Personal" = lv_modo, "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
             WHERE "ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede";
        END IF;
        "HV_Codigo_Resp" := 100; "HV_Mensaje" := 'Modo de control guardado.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_SEDE_CONFIG_GUARDAR';
    END;
END;
$$;

-- 3 ---------------------------------------------------------------------------
DROP FUNCTION IF EXISTS "ERP_CAF_PERSONAL_SEDES_LISTAR"(BIGINT);
CREATE OR REPLACE FUNCTION "ERP_CAF_PERSONAL_SEDES_LISTAR"("HV_ID_Personal" BIGINT)
RETURNS TABLE ("ID_Catalogo_Sede" BIGINT, "Codigo" VARCHAR, "Descripcion" VARCHAR, "Es_Principal" CHAR(1))
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-12-18
    RETURN QUERY
    SELECT S."ID_Catalogo_Sede", CAST(S."Codigo" AS VARCHAR), CAST(S."Descripcion" AS VARCHAR), CAST('Y' AS CHAR(1))
      FROM "CAF_Personal_Extension" X JOIN "CAF_GOVERNANCE"."Catalogo_Sede" S ON S."ID_Catalogo_Sede" = X."ID_Catalogo_Sede"
     WHERE X."ID_Personal" = "HV_ID_Personal"
    UNION ALL
    SELECT S."ID_Catalogo_Sede", CAST(S."Codigo" AS VARCHAR), CAST(S."Descripcion" AS VARCHAR), CAST('N' AS CHAR(1))
      FROM "CAF_Personal_Sede_Adicional" A JOIN "CAF_GOVERNANCE"."Catalogo_Sede" S ON S."ID_Catalogo_Sede" = A."ID_Catalogo_Sede"
     WHERE A."ID_Personal" = "HV_ID_Personal" AND A."Eliminado" = 'N' AND S."Eliminado" = 'N'
     ORDER BY 4 DESC, 2;
END;
$$;

-- 4 ---------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS "ERP_CAF_PERSONAL_SEDES_ASIGNAR"(BIGINT, VARCHAR, BIGINT, INT, VARCHAR);
CREATE OR REPLACE PROCEDURE "ERP_CAF_PERSONAL_SEDES_ASIGNAR"(
    IN    "HV_ID_Personal" BIGINT,
    IN    "HV_Sedes"       VARCHAR(200),
    IN    "HV_UsuarioID"   BIGINT,
    INOUT "HV_Codigo_Resp" INT DEFAULT NULL,
    INOUT "HV_Mensaje"     VARCHAR(250) DEFAULT NULL
)
LANGUAGE plpgsql SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_n      INT;
    lv_lista  VARCHAR(200);
    lv_ids    BIGINT[];
    lv_princ  BIGINT;
    lv_id     BIGINT;
BEGIN
    -- V1.0 2026-12-18
    "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_PERSONAL_SEDES_ASIGNAR';
    BEGIN
        lv_lista := REPLACE(COALESCE("HV_Sedes", ''), ' ', '');
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN; END IF;
        IF lv_lista <> '' AND lv_lista !~ '^[0-9]+(,[0-9]+)*$' THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La lista de sedes no es válida: use los números de sede separados por comas.'; RETURN; END IF;
        SELECT "ID_Catalogo_Sede" INTO lv_princ FROM "CAF_Personal_Extension" WHERE "ID_Personal" = "HV_ID_Personal";
        IF lv_princ IS NULL THEN "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El trabajador no existe o no tiene sede principal.'; RETURN; END IF;
        IF lv_lista = '' THEN lv_ids := ARRAY[]::BIGINT[]; ELSE lv_ids := CAST(STRING_TO_ARRAY(lv_lista, ',') AS BIGINT[]); END IF;
        -- cada sede de la lista debe existir; la principal no se repite como adicional
        FOREACH lv_id IN ARRAY lv_ids LOOP
            SELECT COUNT(*) INTO lv_n FROM "CAF_GOVERNANCE"."Catalogo_Sede" WHERE "ID_Catalogo_Sede" = lv_id AND "Eliminado" = 'N';
            IF lv_n = 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Una de las sedes indicadas no existe.'; RETURN; END IF;
        END LOOP;
        lv_ids := ARRAY(SELECT DISTINCT x FROM UNNEST(lv_ids) x WHERE x <> lv_princ);
        -- se aplican los cambios (borrado lógico de las que ya no están; se reactivan o crean las indicadas)
        UPDATE "CAF_Personal_Sede_Adicional" SET "Eliminado" = 'Y', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Personal" = "HV_ID_Personal" AND "Eliminado" = 'N' AND NOT ("ID_Catalogo_Sede" = ANY (lv_ids));
        FOREACH lv_id IN ARRAY lv_ids LOOP
            UPDATE "CAF_Personal_Sede_Adicional" SET "Eliminado" = 'N', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
             WHERE "ID_Personal" = "HV_ID_Personal" AND "ID_Catalogo_Sede" = lv_id;
            IF NOT FOUND THEN
                INSERT INTO "CAF_Personal_Sede_Adicional" ("ID_Personal", "ID_Catalogo_Sede", "UsuarioID_Create") VALUES ("HV_ID_Personal", lv_id, "HV_UsuarioID");
            END IF;
        END LOOP;
        "HV_Codigo_Resp" := 100; "HV_Mensaje" := 'Sedes del trabajador guardadas.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_PERSONAL_SEDES_ASIGNAR';
    END;
END;
$$;

-- 5 ---------------------------------------------------------------------------
DROP FUNCTION IF EXISTS "ERP_CAF_FN_PERSONAL_PERTENECE_SEDE"(BIGINT, BIGINT);
CREATE OR REPLACE FUNCTION "ERP_CAF_FN_PERSONAL_PERTENECE_SEDE"("HV_ID_Personal" BIGINT, "HV_ID_Catalogo_Sede" BIGINT)
RETURNS CHAR(1)
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_n INT;
BEGIN
    -- V1.0 2026-12-18
    SELECT COUNT(*) INTO lv_n FROM "CAF_Personal_Extension" X
     WHERE X."ID_Personal" = "HV_ID_Personal" AND X."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede";
    IF lv_n > 0 THEN RETURN 'Y'; END IF;
    SELECT COUNT(*) INTO lv_n FROM "CAF_Personal_Sede_Adicional" A
     WHERE A."ID_Personal" = "HV_ID_Personal" AND A."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede" AND A."Eliminado" = 'N';
    RETURN CASE WHEN lv_n > 0 THEN 'Y' ELSE 'N' END;
END;
$$;

-- 6 ---------------------------------------------------------------------------
-- Sedes de todos los trabajadores en una línea («MAG» o «MAG + VES»; la principal primero), para la lista de Personal.
DROP FUNCTION IF EXISTS "ERP_CAF_PERSONAL_SEDES_RESUMEN"();
CREATE OR REPLACE FUNCTION "ERP_CAF_PERSONAL_SEDES_RESUMEN"()
RETURNS TABLE ("ID_Personal" BIGINT, "Sedes" VARCHAR)
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-12-18
    RETURN QUERY
    SELECT X."ID_Personal",
           CAST((SELECT STRING_AGG(S."Codigo", ' + ' ORDER BY (S."ID_Catalogo_Sede" <> X."ID_Catalogo_Sede"), S."Codigo")
                   FROM "CAF_GOVERNANCE"."Catalogo_Sede" S
                  WHERE S."ID_Catalogo_Sede" = X."ID_Catalogo_Sede"
                     OR S."ID_Catalogo_Sede" IN (SELECT AD."ID_Catalogo_Sede" FROM "CAF_Personal_Sede_Adicional" AD WHERE AD."ID_Personal" = X."ID_Personal" AND AD."Eliminado" = 'N')) AS VARCHAR)
      FROM "CAF_Personal_Extension" X;
END;
$$;

-- 7 ---------------------------------------------------------------------------
-- Ficha en una línea de un trabajador: «Sede: MAG · Ingeniería · Jefe de Planta · Trianon Ascensores» (cargo solo si tiene).
-- Para mostrar al interno visitante en las listas de personas de la solicitud. Devuelve NULL si el trabajador no existe.
DROP FUNCTION IF EXISTS "ERP_CAF_FN_PERSONAL_FICHA_LINEA"(BIGINT);
CREATE OR REPLACE FUNCTION "ERP_CAF_FN_PERSONAL_FICHA_LINEA"("HV_ID_Personal" BIGINT)
RETURNS VARCHAR
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_r VARCHAR;
BEGIN
    -- V1.0 2026-12-18
    SELECT CAST('Sede: ' || COALESCE((SELECT STRING_AGG(S."Codigo", ' + ' ORDER BY (S."ID_Catalogo_Sede" <> X."ID_Catalogo_Sede"), S."Codigo")
                                        FROM "CAF_GOVERNANCE"."Catalogo_Sede" S
                                       WHERE S."ID_Catalogo_Sede" = X."ID_Catalogo_Sede"
                                          OR S."ID_Catalogo_Sede" IN (SELECT AD."ID_Catalogo_Sede" FROM "CAF_Personal_Sede_Adicional" AD
                                                                       WHERE AD."ID_Personal" = P."ID_Personal" AND AD."Eliminado" = 'N')), '')
                || ' · ' || A."Descripcion" || COALESCE(' · ' || CG."Descripcion", '') || ' · ' || E."Descripcion" AS VARCHAR)
      INTO lv_r
      FROM "CAF_GOVERNANCE"."Personal" P
      JOIN "CAF_Personal_Extension" X ON X."ID_Personal" = P."ID_Personal"
      JOIN "CAF_GOVERNANCE"."Catalogo_Area" A ON A."ID_Area" = P."ID_Area"
      JOIN "CAF_GOVERNANCE"."Catalogo_Empresa_Grupo" E ON E."ID_Empresa" = P."ID_Empresa"
      LEFT JOIN "CAF_GOVERNANCE"."Catalogo_Cargo" CG ON CG."ID_Cargo" = P."ID_Cargo"
     WHERE P."ID_Personal" = "HV_ID_Personal";
    RETURN lv_r;
END;
$$;
