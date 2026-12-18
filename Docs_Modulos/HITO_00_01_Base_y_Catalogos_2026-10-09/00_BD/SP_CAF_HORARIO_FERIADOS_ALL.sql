-- =============================================================================
-- SP_CAF_HORARIO_FERIADOS_ALL.sql · F5c, paso 2 (D-030)
-- Estado  : CANDIDATO. Requiere 08 y 09.
-- Regla: el «Ingreso fuera de horario» solo se acepta si la fecha y hora previstas caen fuera del horario regular de la sede
--        (por día de la semana) o en un feriado activo. El horario y los feriados los edita quien tiene LIC_CAF_HORARIO_CONFIG.
-- Rutinas:
--   1 ERP_CAF_FN_ES_FUERA_HORARIO        'Y' si la fecha y hora caen fuera del horario regular de la sede o en feriado
--   2 ERP_CAF_HORARIO_DIA                texto del horario de un día para mostrar en la solicitud («08:00 a 17:00», «Feriado: …», «No laborable»)
--   3 ERP_CAF_FN_TIENE_PERMISO_ALGUNA_SEDE   'Y' si el usuario tiene la licencia en alguna sede activa
--   4 ERP_CAF_HORARIO_SEDES              sedes donde el usuario puede configurar el horario
--   5 ERP_CAF_HORARIO_LISTAR             los 7 días de una sede
--   6 ERP_CAF_HORARIO_GUARDAR            guarda un día de una sede
--   7 ERP_CAF_FERIADO_LISTAR             feriados de un año
--   8 ERP_CAF_FERIADO_GUARDAR            agrega o modifica un feriado (manual) o lo activa / desactiva
--  10 ERP_CAF_HORARIO_CONSULTAR          para la pantalla de solicitud: texto del horario del día y si la hora elegida cae fuera de horario
--   9 ERP_CAF_FERIADO_IMPORTAR           una fecha leída de un archivo .ics: nueva => origen IMPORTADO; existente => actualiza el nombre y la activa
-- =============================================================================
SET search_path TO "TRIANONSATELITAL_CAF_PRODD";

-- 3 (primero: la usan las demás) ------------------------------------------------
DROP FUNCTION IF EXISTS "ERP_CAF_FN_TIENE_PERMISO_ALGUNA_SEDE"(BIGINT, VARCHAR);
CREATE OR REPLACE FUNCTION "ERP_CAF_FN_TIENE_PERMISO_ALGUNA_SEDE"("HV_UsuarioID" BIGINT, "HV_Licencia" VARCHAR)
RETURNS CHAR(1)
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
BEGIN
    -- V1.0 2026-12-18
    IF EXISTS (SELECT 1 FROM "CAF_GOVERNANCE"."Catalogo_Sede" S
                WHERE S."Eliminado" = 'N' AND S."Activo" = 'Y'
                  AND "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", "HV_Licencia", S."ID_Catalogo_Sede") = 'Y') THEN
        RETURN 'Y';
    END IF;
    RETURN 'N';
END;
$$;

-- 1 -----------------------------------------------------------------------------
DROP FUNCTION IF EXISTS "ERP_CAF_FN_ES_FUERA_HORARIO"(BIGINT, TIMESTAMP);
CREATE OR REPLACE FUNCTION "ERP_CAF_FN_ES_FUERA_HORARIO"("HV_ID_Catalogo_Sede" BIGINT, "HV_Fecha_Hora" TIMESTAMP)
RETURNS CHAR(1)
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_lab CHAR(1); lv_ini TIME; lv_fin TIME; lv_hora TIME;
BEGIN
    -- V1.0 2026-12-18: feriado activo => fuera de horario; día sin horario configurado o no laborable => fuera de horario;
    --                  laborable => fuera si la hora es anterior al inicio o igual o posterior al fin
    IF "HV_Fecha_Hora" IS NULL THEN RETURN 'N'; END IF;
    IF EXISTS (SELECT 1 FROM "CAF_Feriado" F WHERE F."Fecha" = CAST("HV_Fecha_Hora" AS DATE) AND F."Activo" = 'Y') THEN RETURN 'Y'; END IF;
    SELECT H."Es_Laborable", H."Hora_Inicio", H."Hora_Fin" INTO lv_lab, lv_ini, lv_fin
      FROM "CAF_Horario_Regular" H
     WHERE H."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede" AND H."Dia_Semana" = CAST(EXTRACT(ISODOW FROM "HV_Fecha_Hora") AS INT);
    IF lv_lab IS NULL OR lv_lab <> 'Y' THEN RETURN 'Y'; END IF;
    lv_hora := CAST("HV_Fecha_Hora" AS TIME);
    IF lv_hora < lv_ini OR lv_hora >= lv_fin THEN RETURN 'Y'; END IF;
    RETURN 'N';
END;
$$;

-- 2 -----------------------------------------------------------------------------
DROP FUNCTION IF EXISTS "ERP_CAF_HORARIO_DIA"(BIGINT, DATE);
CREATE OR REPLACE FUNCTION "ERP_CAF_HORARIO_DIA"("HV_ID_Catalogo_Sede" BIGINT, "HV_Fecha" DATE)
RETURNS VARCHAR
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_desc VARCHAR(150); lv_lab CHAR(1); lv_ini TIME; lv_fin TIME;
BEGIN
    -- V1.0 2026-12-18
    IF "HV_Fecha" IS NULL THEN RETURN ''; END IF;
    SELECT F."Descripcion" INTO lv_desc FROM "CAF_Feriado" F WHERE F."Fecha" = "HV_Fecha" AND F."Activo" = 'Y';
    IF lv_desc IS NOT NULL THEN RETURN 'Feriado: ' || lv_desc; END IF;
    SELECT H."Es_Laborable", H."Hora_Inicio", H."Hora_Fin" INTO lv_lab, lv_ini, lv_fin
      FROM "CAF_Horario_Regular" H
     WHERE H."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede" AND H."Dia_Semana" = CAST(EXTRACT(ISODOW FROM "HV_Fecha") AS INT);
    IF lv_lab IS NULL OR lv_lab <> 'Y' THEN RETURN 'Día no laborable'; END IF;
    RETURN 'Horario regular de ese día: ' || TO_CHAR(lv_ini, 'HH24:MI') || ' a ' || TO_CHAR(lv_fin, 'HH24:MI');
END;
$$;

-- 4 -----------------------------------------------------------------------------
DROP FUNCTION IF EXISTS "ERP_CAF_HORARIO_SEDES"(BIGINT);
CREATE OR REPLACE FUNCTION "ERP_CAF_HORARIO_SEDES"("HV_UsuarioID" BIGINT)
RETURNS TABLE ("ID_Catalogo_Sede" BIGINT, "Codigo" VARCHAR, "Descripcion" VARCHAR)
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
BEGIN
    -- V1.0 2026-12-18
    RETURN QUERY
    SELECT S."ID_Catalogo_Sede", S."Codigo", S."Descripcion"
      FROM "CAF_GOVERNANCE"."Catalogo_Sede" S
     WHERE S."Eliminado" = 'N' AND S."Activo" = 'Y'
       AND "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_HORARIO_CONFIG', S."ID_Catalogo_Sede") = 'Y'
     ORDER BY S."Orden", S."ID_Catalogo_Sede";
END;
$$;

-- 5 -----------------------------------------------------------------------------
DROP FUNCTION IF EXISTS "ERP_CAF_HORARIO_LISTAR"(BIGINT, BIGINT);
CREATE OR REPLACE FUNCTION "ERP_CAF_HORARIO_LISTAR"("HV_UsuarioID" BIGINT, "HV_ID_Catalogo_Sede" BIGINT)
RETURNS TABLE ("Dia_Semana" INT, "Dia_Nombre" VARCHAR, "Es_Laborable" CHAR(1), "Hora_Inicio" VARCHAR, "Hora_Fin" VARCHAR)
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-12-18: siempre 7 filas (un día sin configurar se muestra como no laborable)
    IF "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_HORARIO_CONFIG', "HV_ID_Catalogo_Sede") <> 'Y' THEN RETURN; END IF;
    RETURN QUERY
    SELECT CAST(D.dia AS INT),
           CAST(CASE D.dia WHEN 1 THEN 'Lunes' WHEN 2 THEN 'Martes' WHEN 3 THEN 'Miércoles' WHEN 4 THEN 'Jueves'
                           WHEN 5 THEN 'Viernes' WHEN 6 THEN 'Sábado' ELSE 'Domingo' END AS VARCHAR),
           CAST(COALESCE(H."Es_Laborable", 'N') AS CHAR(1)),
           CAST(TO_CHAR(H."Hora_Inicio", 'HH24:MI') AS VARCHAR), CAST(TO_CHAR(H."Hora_Fin", 'HH24:MI') AS VARCHAR)
      FROM (VALUES (1),(2),(3),(4),(5),(6),(7)) AS D(dia)
      LEFT JOIN "CAF_Horario_Regular" H ON H."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede" AND H."Dia_Semana" = D.dia
     ORDER BY D.dia;
END;
$$;

-- 6 -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS "ERP_CAF_HORARIO_GUARDAR"(BIGINT, BIGINT, INT, VARCHAR, VARCHAR, VARCHAR, INT, VARCHAR);
CREATE OR REPLACE PROCEDURE "ERP_CAF_HORARIO_GUARDAR"(
    IN    "HV_UsuarioID"          BIGINT,
    IN    "HV_ID_Catalogo_Sede"   BIGINT,
    IN    "HV_Dia_Semana"         INT,
    IN    "HV_Es_Laborable"       VARCHAR,
    IN    "HV_Hora_Inicio"        VARCHAR,
    IN    "HV_Hora_Fin"           VARCHAR,
    INOUT "HV_Codigo_Resp"        INT DEFAULT NULL,
    INOUT "HV_Mensaje"            VARCHAR(250) DEFAULT NULL
)
LANGUAGE plpgsql SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_ini TIME; lv_fin TIME; lv_lab CHAR(1); lv_n INT;
BEGIN
    -- V1.0 2026-12-18
    "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_HORARIO_GUARDAR';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN; END IF;
        IF "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_HORARIO_CONFIG', "HV_ID_Catalogo_Sede") <> 'Y' THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'No tiene permiso para configurar el horario de esta sede.'; RETURN;
        END IF;
        SELECT COUNT(*) INTO lv_n FROM "CAF_GOVERNANCE"."Catalogo_Sede" WHERE "ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'La sede no existe.'; RETURN; END IF;
        IF "HV_Dia_Semana" IS NULL OR "HV_Dia_Semana" < 1 OR "HV_Dia_Semana" > 7 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El día de la semana debe ser de 1 (lunes) a 7 (domingo).'; RETURN;
        END IF;
        lv_lab := UPPER(TRIM(COALESCE("HV_Es_Laborable", '')));
        IF lv_lab NOT IN ('Y','N') THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Indique si el día es laborable.'; RETURN; END IF;
        IF lv_lab = 'Y' THEN
            BEGIN
                lv_ini := CAST(TRIM("HV_Hora_Inicio") AS TIME); lv_fin := CAST(TRIM("HV_Hora_Fin") AS TIME);
            EXCEPTION WHEN OTHERS THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Indique la hora de inicio y la de fin con el formato HH:MM.'; RETURN;
            END;
            IF lv_ini IS NULL OR lv_fin IS NULL OR lv_ini >= lv_fin THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La hora de inicio debe ser anterior a la de fin.'; RETURN;
            END IF;
        ELSE
            lv_ini := NULL; lv_fin := NULL;
        END IF;
        SELECT COUNT(*) INTO lv_n FROM "CAF_Horario_Regular" WHERE "ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede" AND "Dia_Semana" = "HV_Dia_Semana";
        IF lv_n = 0 THEN
            INSERT INTO "CAF_Horario_Regular" ("ID_Catalogo_Sede","Dia_Semana","Es_Laborable","Hora_Inicio","Hora_Fin","UsuarioID_Create")
            VALUES ("HV_ID_Catalogo_Sede", "HV_Dia_Semana", lv_lab, lv_ini, lv_fin, "HV_UsuarioID");
        ELSE
            UPDATE "CAF_Horario_Regular"
               SET "Es_Laborable" = lv_lab, "Hora_Inicio" = lv_ini, "Hora_Fin" = lv_fin, "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
             WHERE "ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede" AND "Dia_Semana" = "HV_Dia_Semana";
        END IF;
        "HV_Codigo_Resp" := 100; "HV_Mensaje" := 'Horario guardado.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_HORARIO_GUARDAR';
    END;
END;
$$;

-- 7 -----------------------------------------------------------------------------
DROP FUNCTION IF EXISTS "ERP_CAF_FERIADO_LISTAR"(BIGINT, INT);
CREATE OR REPLACE FUNCTION "ERP_CAF_FERIADO_LISTAR"("HV_UsuarioID" BIGINT, "HV_Anio" INT)
RETURNS TABLE ("Fecha" DATE, "Dia_Nombre" VARCHAR, "Descripcion" VARCHAR, "Origen" VARCHAR, "Activo" CHAR(1))
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-12-18
    IF "ERP_CAF_FN_TIENE_PERMISO_ALGUNA_SEDE"("HV_UsuarioID", 'LIC_CAF_HORARIO_CONFIG') <> 'Y' THEN RETURN; END IF;
    RETURN QUERY
    SELECT F."Fecha",
           CAST(CASE CAST(EXTRACT(ISODOW FROM F."Fecha") AS INT) WHEN 1 THEN 'Lunes' WHEN 2 THEN 'Martes' WHEN 3 THEN 'Miércoles' WHEN 4 THEN 'Jueves'
                                                                 WHEN 5 THEN 'Viernes' WHEN 6 THEN 'Sábado' ELSE 'Domingo' END AS VARCHAR),
           CAST(F."Descripcion" AS VARCHAR), CAST(F."Origen" AS VARCHAR), F."Activo"
      FROM "CAF_Feriado" F
     WHERE CAST(EXTRACT(YEAR FROM F."Fecha") AS INT) = COALESCE("HV_Anio", CAST(EXTRACT(YEAR FROM CURRENT_DATE) AS INT))
     ORDER BY F."Fecha";
END;
$$;

-- 8 -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS "ERP_CAF_FERIADO_GUARDAR"(BIGINT, DATE, VARCHAR, VARCHAR, INT, VARCHAR);
CREATE OR REPLACE PROCEDURE "ERP_CAF_FERIADO_GUARDAR"(
    IN    "HV_UsuarioID"    BIGINT,
    IN    "HV_Fecha"        DATE,
    IN    "HV_Descripcion"  VARCHAR,
    IN    "HV_Activo"       VARCHAR,
    INOUT "HV_Codigo_Resp"  INT DEFAULT NULL,
    INOUT "HV_Mensaje"      VARCHAR(250) DEFAULT NULL
)
LANGUAGE plpgsql SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_act CHAR(1); lv_desc VARCHAR(2000); lv_n INT;   -- sin tope de 150 aquí: el tope se valida abajo
BEGIN
    -- V1.0 2026-12-18: fecha nueva => origen MANUAL; fecha existente => cambia la descripción y el estado (el origen no cambia)
    "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_FERIADO_GUARDAR';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN; END IF;
        IF "ERP_CAF_FN_TIENE_PERMISO_ALGUNA_SEDE"("HV_UsuarioID", 'LIC_CAF_HORARIO_CONFIG') <> 'Y' THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'No tiene permiso para configurar los feriados.'; RETURN;
        END IF;
        IF "HV_Fecha" IS NULL THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Indique la fecha del feriado.'; RETURN; END IF;
        lv_desc := TRIM(COALESCE("HV_Descripcion", ''));
        IF LENGTH(lv_desc) = 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Indique el nombre del feriado.'; RETURN; END IF;
        IF LENGTH(lv_desc) > 150 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El nombre del feriado no puede pasar de 150 caracteres.'; RETURN; END IF;
        lv_act := UPPER(TRIM(COALESCE("HV_Activo", 'Y')));
        IF lv_act NOT IN ('Y','N') THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El estado del feriado debe ser activo o inactivo.'; RETURN; END IF;
        SELECT COUNT(*) INTO lv_n FROM "CAF_Feriado" WHERE "Fecha" = "HV_Fecha";
        IF lv_n = 0 THEN
            INSERT INTO "CAF_Feriado" ("Fecha","Descripcion","Origen","Activo","UsuarioID_Create") VALUES ("HV_Fecha", lv_desc, 'MANUAL', lv_act, "HV_UsuarioID");
        ELSE
            UPDATE "CAF_Feriado" SET "Descripcion" = lv_desc, "Activo" = lv_act, "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
             WHERE "Fecha" = "HV_Fecha";
        END IF;
        "HV_Codigo_Resp" := 100; "HV_Mensaje" := 'Feriado guardado.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_FERIADO_GUARDAR';
    END;
END;
$$;

-- 9 -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS "ERP_CAF_FERIADO_IMPORTAR"(BIGINT, DATE, VARCHAR, INT, VARCHAR);
CREATE OR REPLACE PROCEDURE "ERP_CAF_FERIADO_IMPORTAR"(
    IN    "HV_UsuarioID"    BIGINT,
    IN    "HV_Fecha"        DATE,
    IN    "HV_Descripcion"  VARCHAR,
    INOUT "HV_Codigo_Resp"  INT DEFAULT NULL,
    INOUT "HV_Mensaje"      VARCHAR(250) DEFAULT NULL
)
LANGUAGE plpgsql SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_desc VARCHAR(2000); lv_n INT;   -- sin tope de 150 aquí: se recorta abajo
BEGIN
    -- V1.0 2026-12-18: el archivo se interpreta en la aplicación; aquí solo se valida y se guarda. Sin duplicar fechas.
    -- Fecha nueva => origen IMPORTADO. Fecha existente => se actualiza el nombre, se activa y el origen pasa a IMPORTADO.
    "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_FERIADO_IMPORTAR';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN; END IF;
        IF "ERP_CAF_FN_TIENE_PERMISO_ALGUNA_SEDE"("HV_UsuarioID", 'LIC_CAF_HORARIO_CONFIG') <> 'Y' THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'No tiene permiso para configurar los feriados.'; RETURN;
        END IF;
        IF "HV_Fecha" IS NULL THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Falta la fecha del feriado.'; RETURN; END IF;
        IF "HV_Fecha" < DATE '2000-01-01' OR "HV_Fecha" > DATE '2100-12-31' THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La fecha del feriado está fuera de rango.'; RETURN; END IF;
        lv_desc := TRIM(COALESCE("HV_Descripcion", ''));
        IF LENGTH(lv_desc) = 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Falta el nombre del feriado.'; RETURN; END IF;
        IF LENGTH(lv_desc) > 150 THEN lv_desc := SUBSTRING(lv_desc FROM 1 FOR 150); END IF;
        SELECT COUNT(*) INTO lv_n FROM "CAF_Feriado" WHERE "Fecha" = "HV_Fecha";
        IF lv_n = 0 THEN
            INSERT INTO "CAF_Feriado" ("Fecha","Descripcion","Origen","Activo","UsuarioID_Create") VALUES ("HV_Fecha", lv_desc, 'IMPORTADO', 'Y', "HV_UsuarioID");
        ELSE
            UPDATE "CAF_Feriado" SET "Descripcion" = lv_desc, "Origen" = 'IMPORTADO', "Activo" = 'Y', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
             WHERE "Fecha" = "HV_Fecha";
        END IF;
        "HV_Codigo_Resp" := 100; "HV_Mensaje" := 'Feriado importado.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_FERIADO_IMPORTAR';
    END;
END;
$$;

-- 10 ----------------------------------------------------------------------------
DROP FUNCTION IF EXISTS "ERP_CAF_HORARIO_CONSULTAR"(BIGINT, TIMESTAMP);
CREATE OR REPLACE FUNCTION "ERP_CAF_HORARIO_CONSULTAR"("HV_ID_Catalogo_Sede" BIGINT, "HV_Fecha_Hora" TIMESTAMP)
RETURNS TABLE ("Texto" VARCHAR, "Fuera_Horario" CHAR(1))
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
BEGIN
    -- V1.0 2026-12-18: no pide licencia (solo informa el horario del día a quien arma la solicitud)
    RETURN QUERY SELECT "ERP_CAF_HORARIO_DIA"("HV_ID_Catalogo_Sede", CAST("HV_Fecha_Hora" AS DATE)),
                        "ERP_CAF_FN_ES_FUERA_HORARIO"("HV_ID_Catalogo_Sede", "HV_Fecha_Hora");
END;
$$;
