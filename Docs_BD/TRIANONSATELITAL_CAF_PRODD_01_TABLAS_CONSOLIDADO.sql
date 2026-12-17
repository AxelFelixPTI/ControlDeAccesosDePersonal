-- Docs_BD · TRIANONSATELITAL_CAF_PRODD · TABLAS · export 2026-12-17 13:36
-- ÍNDICE
--  1. CAF_Correo_Adjunto
--  2. CAF_Correo_Alias
--  3. CAF_Correo_Pendiente
--  4. CAF_Desviacion
--  5. CAF_Documento_Ingreso
--  6. CAF_Documento_Ingreso_Persona
--  7. CAF_Evento
--  8. CAF_Incidencia
--  9. CAF_Incidencia_Persona
--  10. CAF_Parametro
--  11. CAF_Persona_Externa
--  12. CAF_Personal_Extension
--  13. CAF_Registro_Acceso
--  14. CAF_Registro_Checklist
--  15. CAF_Respaldo
--  16. CAF_Respaldo_Persona
--  17. CAF_Rol
--  18. CAF_Rol_Licencia
--  19. CAF_Solicitud
--  20. CAF_Solicitud_Adjunto
--  21. CAF_Solicitud_Copia_Correo
--  22. CAF_Solicitud_Decision
--  23. CAF_Solicitud_Dia
--  24. CAF_Solicitud_Persona
--  25. CAF_Solicitud_Version
--  26. CAF_Solicitud_Zona
--  27. CAF_Tipo_Documento_Regla
--  28. CAF_Usuario_Externo
--  29. CAF_Usuario_Rol
--  30. CAF_Usuario_Sesion
--  31. Catalogo_Item_Checklist
--  32. Catalogo_Motivo_Visita
--  33. Catalogo_Tipo_Acceso
--  34. Catalogo_Tipo_Incidencia
--  35. Catalogo_Tratamiento_Desviacion
--  36. Catalogo_Zona_Acceso
--  37. Tipo_Acceso_Item_Checklist
--  38. Tipo_Acceso_Paso_Aprobacion
--  39. Tipo_Acceso_Subtipo

-- PostgreSQL database dump

-- Dumped from database version 18.6
-- Dumped by pg_dump version 18.6

-- Name: TRIANONSATELITAL_CAF_PRODD; Type: SCHEMA; Schema: -; Owner: -

CREATE SCHEMA "TRIANONSATELITAL_CAF_PRODD";

-- Name: SCHEMA "TRIANONSATELITAL_CAF_PRODD"; Type: COMMENT; Schema: -; Owner: -

COMMENT ON SCHEMA "TRIANONSATELITAL_CAF_PRODD" IS 'Módulo Control de Accesos: catálogos propios y tablas transaccionales CAF_*.';

-- Name: ERP_CAF_ARCHIVO_CARPETA_SOLICITUD(bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_ARCHIVO_CARPETA_SOLICITUD"("HV_ID_Solicitud" bigint) RETURNS TABLE("Codigo" character varying, "Carpeta" character varying)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE
    lv_cod VARCHAR; lv_emp VARCHAR; lv_tipo VARCHAR; lv_d1 DATE; lv_d2 DATE; lv_f VARCHAR;
BEGIN
    -- V2.0 mudanza (solo personas)
    SELECT COALESCE(S."Codigo", 'SOL-' || LPAD(CAST(S."ID_Solicitud" AS VARCHAR), 5, '0')), S."Empresa_Visitante", T."Descripcion", CAST(S."Fecha_Hora_Prevista" AS DATE)
      INTO lv_cod, lv_emp, lv_tipo, lv_d1
      FROM "CAF_Solicitud" S JOIN "Catalogo_Tipo_Acceso" T ON T."ID_Catalogo_Tipo_Acceso" = S."ID_Catalogo_Tipo_Acceso"
     WHERE S."ID_Solicitud" = "HV_ID_Solicitud";
    IF lv_cod IS NULL THEN RETURN; END IF;
    lv_d2 := lv_d1;
    SELECT MIN(D."Fecha"), MAX(D."Fecha") INTO lv_d1, lv_d2 FROM "CAF_Solicitud_Dia" D WHERE D."ID_Solicitud" = "HV_ID_Solicitud" AND D."Eliminado" = 'N';
    IF lv_d1 IS NULL THEN
        SELECT CAST(S."Fecha_Hora_Prevista" AS DATE) INTO lv_d1 FROM "CAF_Solicitud" S WHERE S."ID_Solicitud" = "HV_ID_Solicitud";
        lv_d2 := lv_d1;
    END IF;
    lv_f := CASE WHEN lv_d1 = lv_d2 THEN TO_CHAR(lv_d1, 'YYYY-MM-DD') ELSE TO_CHAR(lv_d1, 'YYYY-MM-DD') || ' a ' || TO_CHAR(lv_d2, 'YYYY-MM-DD') END;
    -- sin «/» ni «\» (separan carpetas) y empresa acortada
    RETURN QUERY SELECT CAST(lv_cod AS VARCHAR),
        CAST(lv_cod || ' - ' || LEFT(TRIM(REPLACE(REPLACE(COALESCE(lv_emp, ''), '/', '-'), '\', '-')), 100) || ' - '
             || TRIM(REPLACE(REPLACE(COALESCE(lv_tipo, ''), '/', '-'), '\', '-')) || ' - ' || lv_f AS VARCHAR);
END;
$$;

-- Name: ERP_CAF_ARCHIVO_MARCAR_DRIVE(character varying, bigint, character varying, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_ARCHIVO_MARCAR_DRIVE"(IN "HV_Origen" character varying, IN "HV_ID" bigint, IN "HV_Drive_Archivo_Id" character varying, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_n INT := 0;
BEGIN
    -- V1.0 2026-12-04 (D-288)
    "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_ARCHIVO_MARCAR_DRIVE';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN; END IF;
        IF COALESCE("HV_Origen", '') NOT IN ('ADJUNTO', 'DOC_INGRESO') THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Origen no válido.'; RETURN; END IF;
        IF "HV_Drive_Archivo_Id" IS NULL OR LENGTH(TRIM("HV_Drive_Archivo_Id")) = 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Falta el identificador del archivo en Drive.'; RETURN; END IF;
        IF "HV_Origen" = 'ADJUNTO' THEN
            SELECT COUNT(*) INTO lv_n FROM "CAF_Solicitud_Adjunto" WHERE "ID_Solicitud_Adjunto" = "HV_ID";
            IF lv_n = 0 THEN "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El archivo no existe.'; RETURN; END IF;
            UPDATE "CAF_Solicitud_Adjunto"
               SET "Almacen" = 'DRIVE', "Drive_Archivo_Id" = TRIM("HV_Drive_Archivo_Id"), "Drive_Fecha" = CURRENT_TIMESTAMP, "Contenido" = NULL, "Drive_Error" = NULL, "Drive_Intentos" = 0,
                   "UsuarioID_Update" = CASE WHEN "HV_UsuarioID" > 0 THEN "HV_UsuarioID" ELSE "UsuarioID_Update" END, "UpdateDate" = CURRENT_TIMESTAMP
             WHERE "ID_Solicitud_Adjunto" = "HV_ID" AND ("Almacen" = 'BD' OR "Drive_Archivo_Id" = TRIM("HV_Drive_Archivo_Id"));
        ELSE
            SELECT COUNT(*) INTO lv_n FROM "CAF_Documento_Ingreso" WHERE "ID_Documento_Ingreso" = "HV_ID";
            IF lv_n = 0 THEN "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El archivo no existe.'; RETURN; END IF;
            UPDATE "CAF_Documento_Ingreso"
               SET "Almacen" = 'DRIVE', "Drive_Archivo_Id" = TRIM("HV_Drive_Archivo_Id"), "Drive_Fecha" = CURRENT_TIMESTAMP, "Contenido" = NULL, "Drive_Error" = NULL, "Drive_Intentos" = 0,
                   "UsuarioID_Update" = CASE WHEN "HV_UsuarioID" > 0 THEN "HV_UsuarioID" ELSE "UsuarioID_Update" END, "UpdateDate" = CURRENT_TIMESTAMP
             WHERE "ID_Documento_Ingreso" = "HV_ID" AND ("Almacen" = 'BD' OR "Drive_Archivo_Id" = TRIM("HV_Drive_Archivo_Id"));
        END IF;
        GET DIAGNOSTICS lv_n = ROW_COUNT;
        IF lv_n = 0 THEN "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'El archivo ya está guardado en Drive con otro identificador.'; RETURN; END IF;
        "HV_Codigo_Resp" := 100; "HV_Mensaje" := 'Archivo trasladado a Drive.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_ARCHIVO_MARCAR_DRIVE';
    END;
END;
$$;

-- Name: ERP_CAF_ARCHIVO_MARCAR_ERROR(character varying, bigint, character varying, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_ARCHIVO_MARCAR_ERROR"(IN "HV_Origen" character varying, IN "HV_ID" bigint, IN "HV_Error" character varying, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_n INT := 0;
BEGIN
    -- V1.0 2026-12-14 (D-318)
    "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_ARCHIVO_MARCAR_ERROR';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN; END IF;
        IF COALESCE("HV_Origen", '') NOT IN ('ADJUNTO', 'DOC_INGRESO') THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Origen no válido.'; RETURN; END IF;
        IF "HV_Origen" = 'ADJUNTO' THEN
            SELECT COUNT(*) INTO lv_n FROM "CAF_Solicitud_Adjunto" WHERE "ID_Solicitud_Adjunto" = "HV_ID";
            IF lv_n = 0 THEN "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El archivo no existe.'; RETURN; END IF;
            UPDATE "CAF_Solicitud_Adjunto"
               SET "Drive_Intentos" = "Drive_Intentos" + 1, "Drive_Error" = LEFT(COALESCE(NULLIF(TRIM("HV_Error"), ''), 'Error al subir a Drive.'), 200),
                   "Drive_Ultimo_Intento" = CURRENT_TIMESTAMP
             WHERE "ID_Solicitud_Adjunto" = "HV_ID" AND "Almacen" = 'BD';
        ELSE
            SELECT COUNT(*) INTO lv_n FROM "CAF_Documento_Ingreso" WHERE "ID_Documento_Ingreso" = "HV_ID";
            IF lv_n = 0 THEN "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El archivo no existe.'; RETURN; END IF;
            UPDATE "CAF_Documento_Ingreso"
               SET "Drive_Intentos" = "Drive_Intentos" + 1, "Drive_Error" = LEFT(COALESCE(NULLIF(TRIM("HV_Error"), ''), 'Error al subir a Drive.'), 200),
                   "Drive_Ultimo_Intento" = CURRENT_TIMESTAMP
             WHERE "ID_Documento_Ingreso" = "HV_ID" AND "Almacen" = 'BD';
        END IF;
        "HV_Codigo_Resp" := 100; "HV_Mensaje" := 'Intento registrado.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_ARCHIVO_MARCAR_ERROR';
    END;
END;
$$;

-- Name: ERP_CAF_ARCHIVO_PENDIENTES(bigint, character varying, bigint, integer, character); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_ARCHIVO_PENDIENTES"("HV_UsuarioID" bigint, "HV_Origen" character varying, "HV_Desde_ID" bigint, "HV_Limite" integer, "HV_Respetar_Espera" character) RETURNS TABLE("ID" bigint, "Nombre_Archivo" character varying, "Extension" character varying, "Tipo_Contenido" character varying, "Tamano_Bytes" bigint, "Hash_SHA256" character varying, "Contenido" bytea, "Referencia" character varying)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE
    lv_lim INT := LEAST(GREATEST(COALESCE("HV_Limite", 10), 1), 50);
BEGIN
    -- V1.0 2026-12-04 (D-288)
    IF "ERP_CAF_FN_ARCHIVO_ADMIN"("HV_UsuarioID") <> 'Y' THEN RETURN; END IF;
    IF "HV_Origen" = 'ADJUNTO' THEN
        RETURN QUERY
        SELECT A."ID_Solicitud_Adjunto", CAST(A."Nombre_Archivo" AS VARCHAR), CAST(A."Extension" AS VARCHAR), CAST(A."Tipo_Contenido" AS VARCHAR), A."Tamano_Bytes",
               CAST(A."Hash_SHA256" AS VARCHAR), A."Contenido", CAST('S' || A."ID_Solicitud" AS VARCHAR)
          FROM "CAF_Solicitud_Adjunto" A WHERE A."Almacen" = 'BD' AND A."Contenido" IS NOT NULL AND A."ID_Solicitud_Adjunto" > COALESCE("HV_Desde_ID", 0)
           AND (COALESCE("HV_Respetar_Espera", 'N') <> 'Y' OR A."Drive_Ultimo_Intento" IS NULL
                OR A."Drive_Ultimo_Intento" < CURRENT_TIMESTAMP - (LEAST(A."Drive_Intentos", 10) * 30) * INTERVAL '1 second')
         ORDER BY A."ID_Solicitud_Adjunto" LIMIT lv_lim;
    ELSIF "HV_Origen" = 'DOC_INGRESO' THEN
        RETURN QUERY
        SELECT D."ID_Documento_Ingreso", CAST(D."Nombre_Archivo" AS VARCHAR), CAST(D."Extension" AS VARCHAR), CAST(D."Tipo_Contenido" AS VARCHAR), D."Tamano_Bytes",
               CAST(D."Hash_SHA256" AS VARCHAR), D."Contenido", CAST('F' || TO_CHAR(D."Fecha_Registro", 'YYYYMMDD') AS VARCHAR)
          FROM "CAF_Documento_Ingreso" D WHERE D."Almacen" = 'BD' AND D."Contenido" IS NOT NULL AND D."ID_Documento_Ingreso" > COALESCE("HV_Desde_ID", 0)
           AND (COALESCE("HV_Respetar_Espera", 'N') <> 'Y' OR D."Drive_Ultimo_Intento" IS NULL
                OR D."Drive_Ultimo_Intento" < CURRENT_TIMESTAMP - (LEAST(D."Drive_Intentos", 10) * 30) * INTERVAL '1 second')
         ORDER BY D."ID_Documento_Ingreso" LIMIT lv_lim;
    END IF;
END;
$$;

-- Name: ERP_CAF_ARCHIVO_RESUMEN(bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_ARCHIVO_RESUMEN"("HV_UsuarioID" bigint) RETURNS TABLE("Origen" character varying, "En_BD" integer, "En_Drive" integer, "Bytes_BD" bigint, "Con_Error" integer)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-12-04 (D-288)
    IF "ERP_CAF_FN_ARCHIVO_ADMIN"("HV_UsuarioID") <> 'Y' THEN RETURN; END IF;
    RETURN QUERY
    SELECT CAST('ADJUNTO' AS VARCHAR),
           CAST(COUNT(*) FILTER (WHERE A."Almacen" = 'BD') AS INT), CAST(COUNT(*) FILTER (WHERE A."Almacen" = 'DRIVE') AS INT),
           CAST(COALESCE(SUM(A."Tamano_Bytes") FILTER (WHERE A."Almacen" = 'BD'), 0) AS BIGINT),
           CAST(COUNT(*) FILTER (WHERE A."Almacen" = 'BD' AND A."Drive_Intentos" > 0) AS INT)
      FROM "CAF_Solicitud_Adjunto" A
    UNION ALL
    SELECT CAST('DOC_INGRESO' AS VARCHAR),
           CAST(COUNT(*) FILTER (WHERE D."Almacen" = 'BD') AS INT), CAST(COUNT(*) FILTER (WHERE D."Almacen" = 'DRIVE') AS INT),
           CAST(COALESCE(SUM(D."Tamano_Bytes") FILTER (WHERE D."Almacen" = 'BD'), 0) AS BIGINT),
           CAST(COUNT(*) FILTER (WHERE D."Almacen" = 'BD' AND D."Drive_Intentos" > 0) AS INT)
      FROM "CAF_Documento_Ingreso" D;
END;
$$;

-- Name: ERP_CAF_CONTRATISTA_CIERRE_DIA(date, bigint, integer, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_CONTRATISTA_CIERRE_DIA"(IN "HV_Dia" date, IN "HV_UsuarioID" bigint, INOUT "HV_Cerradas" integer DEFAULT NULL::integer, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_id     BIGINT := 0;
    lv_sol    BIGINT;
    lv_sede   BIGINT;
    lv_nom    VARCHAR(400);
    lv_ing    TIMESTAMP;
    lv_fin    TIMESTAMP;
    lv_quedan INT;
    lv_reg    BIGINT;
    lv_cod    VARCHAR(20);
    lv_dest   VARCHAR(2000);
    lv_nombres VARCHAR(2000);
    lv_c      INT;
    lv_m      VARCHAR(250);
BEGIN
    -- V1.0 2026-11-09 (D-227)
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_CONTRATISTA_CIERRE_DIA';
    "HV_Cerradas"    := 0;
    BEGIN
        CREATE TEMP TABLE IF NOT EXISTS "tmp_cierre_contr" ("ID_Solicitud" BIGINT, "Nombre" VARCHAR(400)) ON COMMIT DROP;
        DELETE FROM "tmp_cierre_contr";

        LOOP
            SELECT MIN(P."ID_Solicitud_Persona") INTO lv_id
              FROM "CAF_Solicitud_Persona" P
              JOIN "CAF_Solicitud_Dia" D0 ON D0."ID_Solicitud" = P."ID_Solicitud" AND D0."Eliminado" = 'N'
             WHERE P."ID_Solicitud_Persona" > lv_id AND P."Eliminado" = 'N' AND P."Estado" = 'DENTRO'
               AND P."Fecha_Hora_Ingreso" IS NOT NULL AND CAST(P."Fecha_Hora_Ingreso" AS DATE) < "HV_Dia";
            EXIT WHEN lv_id IS NULL;

            SELECT S."ID_Solicitud", S."ID_Catalogo_Sede", P."Fecha_Hora_Ingreso",
                   PE."Apellido_Paterno" || COALESCE(' ' || PE."Apellido_Materno", '') || ', ' || PE."Nombres"
              INTO lv_sol, lv_sede, lv_ing, lv_nom
              FROM "CAF_Solicitud_Persona" P
              JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = P."ID_Solicitud"
              JOIN "CAF_Persona_Externa" PE ON PE."ID_Persona_Externa" = P."ID_Persona_Externa"
             WHERE P."ID_Solicitud_Persona" = lv_id;

            lv_fin := CAST(CAST(lv_ing AS DATE) AS TIMESTAMP) + INTERVAL '23 hours 59 minutes';
            INSERT INTO "CAF_Registro_Acceso" ("ID_Solicitud_Persona","ID_Catalogo_Sede","Tipo_Movimiento","Resultado","Fecha_Hora",
                                               "Es_Registro_Tardio","ID_Usuario_Vigilante","Observacion","UsuarioID_Create")
            VALUES (lv_id, lv_sede, 'SALIDA', 'SALE', lv_fin, 'Y', "HV_UsuarioID",
                    'Cierre forzado del día ' || TO_CHAR(lv_ing, 'DD/MM/YYYY') || ': no se registró la salida', "HV_UsuarioID")
            RETURNING "ID_Registro_Acceso" INTO lv_reg;

            SELECT COUNT(*) INTO lv_quedan FROM "CAF_Solicitud_Dia" D
             WHERE D."ID_Solicitud" = lv_sol AND D."Eliminado" = 'N' AND D."Fecha" >= "HV_Dia";
            UPDATE "CAF_Solicitud_Persona"
               SET "Estado" = CASE WHEN lv_quedan > 0 THEN 'ESPERADA' ELSE 'SALIO' END, "Fecha_Hora_Salida" = lv_fin,
                   "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
             WHERE "ID_Solicitud_Persona" = lv_id;

            CALL "ERP_CAF_EVENTO_REGISTRAR"('SOLICITUD_PERSONA', lv_id, lv_sol, 'CIERRE_FORZADO',
                 lv_nom || ' · salida forzada del día ' || TO_CHAR(lv_ing, 'DD/MM/YYYY'), "HV_UsuarioID", lv_c, lv_m);
            IF lv_c <> 100 THEN RAISE EXCEPTION 'evento: %', lv_m; END IF;
            INSERT INTO "tmp_cierre_contr" ("ID_Solicitud","Nombre") VALUES (lv_sol, lv_nom);
            "HV_Cerradas" := "HV_Cerradas" + 1;
        END LOOP;

        -- Un aviso por solicitud con el nombre de quienes se cerraron
        lv_sol := 0;
        LOOP
            SELECT MIN(T."ID_Solicitud") INTO lv_sol FROM "tmp_cierre_contr" T WHERE T."ID_Solicitud" > lv_sol;
            EXIT WHEN lv_sol IS NULL;
            SELECT STRING_AGG(T."Nombre", '; ' ORDER BY T."Nombre") INTO lv_nombres FROM "tmp_cierre_contr" T WHERE T."ID_Solicitud" = lv_sol;
            SELECT S."Codigo" INTO lv_cod FROM "CAF_Solicitud" S WHERE S."ID_Solicitud" = lv_sol;
            CALL "ERP_CAF_SOLICITUD_DESTINATARIOS"(lv_sol, 'APROBADORES', NULL, lv_dest, lv_c, lv_m);
            IF lv_dest IS NOT NULL AND LENGTH(lv_dest) > 0 THEN
                CALL "ERP_CAF_CORREO_ENCOLAR"('PROVEEDOR_AVISO', lv_sol, lv_dest, NULL,
                     'Salida no registrada de contratista en ' || lv_cod || ': se cerró el día a la fuerza',
                     'CIERRE FORZADO DEL DÍA' || CHR(10)
                     || 'Al terminar el día seguían dentro y no tenían salida registrada: ' || lv_nombres || '.' || CHR(10)
                     || 'El sistema registró su salida a las 23:59 del día de su ingreso. La solicitud ' || lv_cod || ' sigue vigente para los días que le queden.' || CHR(10)
                     || 'Se informa para que tome las medidas que correspondan.',
                     "HV_UsuarioID", lv_c, lv_m);
            END IF;
        END LOOP;

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Cierre de contratistas revisado.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_CONTRATISTA_CIERRE_DIA';
        "HV_Cerradas"    := 0;
    END;
END;
$$;

-- Name: ERP_CAF_CORREO_ADJUNTO_AGREGAR(bigint, bigint, character varying, character varying, character varying, bytea, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_CORREO_ADJUNTO_AGREGAR"(IN "HV_UsuarioID" bigint, IN "HV_ID_Solicitud" bigint, IN "HV_Token" character varying, IN "HV_Nombre_Archivo" character varying, IN "HV_Tipo_Contenido" character varying, IN "HV_Contenido" bytea, INOUT "HV_ID_Result" bigint DEFAULT NULL::bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $_$
DECLARE
    lv_tok    VARCHAR(40) := TRIM(COALESCE("HV_Token", ''));
    lv_nombre VARCHAR(500);
    lv_ext    VARCHAR(10);
    lv_n      INT := 0;
    lv_tot    BIGINT := 0;
BEGIN
    -- V1.0 2026-12-04
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_CORREO_ADJUNTO_AGREGAR';
    "HV_ID_Result"   := 0;
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" <= 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        IF "ERP_CAF_FN_SOLICITUD_VISIBLE"("HV_UsuarioID", "HV_ID_Solicitud") <> 'Y' THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'La solicitud no existe o no puede verla.'; RETURN;
        END IF;
        IF LENGTH(lv_tok) < 8 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Falta el identificador del reenvío.'; RETURN;
        END IF;
        lv_nombre := TRIM(REGEXP_REPLACE(COALESCE("HV_Nombre_Archivo", ''), '^.*[\/]', ''));
        lv_nombre := REGEXP_REPLACE(lv_nombre, '[[:cntrl:]]', '', 'g');
        IF LENGTH(lv_nombre) = 0 OR LENGTH(lv_nombre) > 200 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El nombre del archivo debe tener entre 1 y 200 caracteres.'; RETURN;
        END IF;
        lv_ext := LOWER(SUBSTRING(lv_nombre FROM '\.([^.]+)$'));
        IF lv_ext IS NULL OR lv_ext NOT IN ('pdf','doc','docx','xls','xlsx') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Solo se permiten archivos PDF, Word (DOC, DOCX) y Excel (XLS, XLSX).'; RETURN;
        END IF;
        IF "HV_Contenido" IS NULL OR LENGTH("HV_Contenido") = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El archivo está vacío.'; RETURN;
        END IF;
        IF LENGTH("HV_Contenido") > 5242880 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El archivo supera el máximo de 5 MB.'; RETURN;
        END IF;
        SELECT COUNT(*), COALESCE(SUM("Tamano_Bytes"), 0) INTO lv_n, lv_tot FROM "CAF_Correo_Adjunto"
         WHERE "Token" = lv_tok AND "ID_Solicitud" = "HV_ID_Solicitud" AND "UsuarioID_Create" = "HV_UsuarioID" AND "Eliminado" = 'N';
        IF lv_n >= 5 THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'Un reenvío admite como máximo 5 archivos adicionales.'; RETURN;
        END IF;
        IF lv_tot + LENGTH("HV_Contenido") > 15728640 THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'Los archivos adicionales no pueden sumar más de 15 MB.'; RETURN;
        END IF;

        INSERT INTO "CAF_Correo_Adjunto" ("ID_Solicitud","Token","Nombre_Archivo","Extension","Tipo_Contenido","Tamano_Bytes","Hash_SHA256","Contenido","UsuarioID_Create")
        VALUES ("HV_ID_Solicitud", lv_tok, lv_nombre, lv_ext, LEFT(COALESCE("HV_Tipo_Contenido", 'application/octet-stream'), 100),
                LENGTH("HV_Contenido"), ENCODE(SHA256("HV_Contenido"), 'hex'), "HV_Contenido", "HV_UsuarioID")
        RETURNING "ID_Correo_Adjunto" INTO "HV_ID_Result";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Archivo preparado para el reenvío.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_CORREO_ADJUNTO_AGREGAR';
    END;
END;
$_$;

-- Name: ERP_CAF_CORREO_ADJUNTO_LISTAR(bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_CORREO_ADJUNTO_LISTAR"("HV_UsuarioID" bigint, "HV_ID_Correo_Pendiente" bigint) RETURNS TABLE("ID_Correo_Adjunto" bigint, "Nombre_Archivo" character varying, "Extension" character varying, "Tipo_Contenido" character varying, "Contenido" bytea)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-12-04
    IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" <> 0 THEN RETURN; END IF;
    RETURN QUERY
    SELECT A."ID_Correo_Adjunto", CAST(A."Nombre_Archivo" AS VARCHAR), CAST(A."Extension" AS VARCHAR), CAST(A."Tipo_Contenido" AS VARCHAR), A."Contenido"
      FROM "CAF_Correo_Adjunto" A
     WHERE A."ID_Correo_Pendiente" = "HV_ID_Correo_Pendiente" AND A."Eliminado" = 'N'
     ORDER BY A."ID_Correo_Adjunto";
END;
$$;

-- Name: ERP_CAF_CORREO_ALIAS_ELIMINAR(bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_CORREO_ALIAS_ELIMINAR"(IN "HV_UsuarioID" bigint, IN "HV_ID_Alias" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
BEGIN
    -- V1.0 2026-11-29
    "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_CORREO_ALIAS_ELIMINAR';
    BEGIN
        UPDATE "CAF_Correo_Alias" SET "Eliminado" = 'Y', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Correo_Alias" = "HV_ID_Alias" AND "UsuarioID" = "HV_UsuarioID" AND "Eliminado" = 'N';
        IF NOT FOUND THEN "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El alias no existe.'; RETURN; END IF;
        "HV_Codigo_Resp" := 100; "HV_Mensaje" := 'Alias eliminado.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_CORREO_ALIAS_ELIMINAR';
    END;
END;
$$;

-- Name: ERP_CAF_CORREO_ALIAS_GUARDAR(bigint, bigint, character varying, character varying, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_CORREO_ALIAS_GUARDAR"(IN "HV_UsuarioID" bigint, IN "HV_ID_Alias" bigint, IN "HV_Nombre" character varying, IN "HV_Correos" character varying, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $_$
DECLARE
    lv_nom    VARCHAR(100) := TRIM(COALESCE("HV_Nombre", ''));
    lv_arr    TEXT[]; lv_ok TEXT[] := ARRAY[]::TEXT[]; lv_c TEXT; lv_n INT;
BEGIN
    -- V1.0 2026-11-29
    "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_CORREO_ALIAS_GUARDAR';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN; END IF;
        IF LENGTH(lv_nom) < 2 OR LENGTH(lv_nom) > 40 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El nombre del alias debe tener de 2 a 40 caracteres.'; RETURN; END IF;
        IF lv_nom !~ '^[A-Za-z0-9ÁÉÍÓÚÑáéíóúñ_.\- ]+$' THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El nombre del alias solo admite letras, números, espacio, guion, guion bajo y punto.'; RETURN; END IF;
        -- correos: separados por ; , o espacio; en minúsculas, sin repetidos
        lv_arr := REGEXP_SPLIT_TO_ARRAY(LOWER(TRIM(COALESCE("HV_Correos", ''))), '[;,[:space:]]+');
        FOREACH lv_c IN ARRAY lv_arr LOOP
            IF lv_c = '' THEN CONTINUE; END IF;
            IF lv_c !~ '^[^\s@;,]+@[^\s@;,]+\.[^\s@;,]+$' OR LENGTH(lv_c) > 150 THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := '«' || LEFT(lv_c, 60) || '» no parece un correo válido.'; RETURN;
            END IF;
            IF NOT (lv_c = ANY (lv_ok)) THEN lv_ok := lv_ok || lv_c; END IF;
        END LOOP;
        IF CARDINALITY(lv_ok) = 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Agregue al menos un correo al alias.'; RETURN; END IF;
        IF CARDINALITY(lv_ok) > 100 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Un alias admite hasta 100 correos.'; RETURN; END IF;
        -- nombre único por usuario (sin distinguir mayúsculas)
        SELECT COUNT(*) INTO lv_n FROM "CAF_Correo_Alias" A
         WHERE A."UsuarioID" = "HV_UsuarioID" AND A."Eliminado" = 'N' AND UPPER(A."Nombre") = UPPER(lv_nom) AND A."ID_Correo_Alias" <> COALESCE("HV_ID_Alias", 0);
        IF lv_n > 0 THEN "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'Ya tiene un alias con ese nombre.'; RETURN; END IF;
        IF COALESCE("HV_ID_Alias", 0) = 0 THEN
            INSERT INTO "CAF_Correo_Alias" ("UsuarioID","Nombre","Correos","UsuarioID_Create") VALUES ("HV_UsuarioID", lv_nom, ARRAY_TO_STRING(lv_ok, ';'), "HV_UsuarioID");
        ELSE
            UPDATE "CAF_Correo_Alias" SET "Nombre" = lv_nom, "Correos" = ARRAY_TO_STRING(lv_ok, ';'), "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
             WHERE "ID_Correo_Alias" = "HV_ID_Alias" AND "UsuarioID" = "HV_UsuarioID" AND "Eliminado" = 'N';
            IF NOT FOUND THEN "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El alias no existe.'; RETURN; END IF;
        END IF;
        "HV_Codigo_Resp" := 100; "HV_Mensaje" := 'Alias guardado.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_CORREO_ALIAS_GUARDAR';
    END;
END;
$_$;

-- Name: ERP_CAF_CORREO_ALIAS_LISTAR(bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_CORREO_ALIAS_LISTAR"("HV_UsuarioID" bigint) RETURNS TABLE("ID_Correo_Alias" bigint, "Nombre" character varying, "Correos" character varying, "Cantidad" integer)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-11-29
    RETURN QUERY
    SELECT A."ID_Correo_Alias", CAST(A."Nombre" AS VARCHAR), CAST(A."Correos" AS VARCHAR),
           CAST(CARDINALITY(STRING_TO_ARRAY(A."Correos", ';')) AS INT)
      FROM "CAF_Correo_Alias" A
     WHERE A."UsuarioID" = "HV_UsuarioID" AND A."Eliminado" = 'N'
     ORDER BY UPPER(A."Nombre");
END;
$$;

-- Name: ERP_CAF_CORREO_ENCOLAR(character varying, bigint, character varying, character varying, character varying, character varying, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_CORREO_ENCOLAR"(IN "HV_Tipo" character varying, IN "HV_ID_Solicitud" bigint, IN "HV_Destinatarios" character varying, IN "HV_Copia" character varying, IN "HV_Asunto" character varying, IN "HV_Cuerpo" character varying, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
BEGIN
    -- V1.0 2026-10-16
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_CORREO_ENCOLAR';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        IF "HV_Destinatarios" IS NULL OR LENGTH(TRIM("HV_Destinatarios")) = 0 THEN
            "HV_Codigo_Resp" := 100; "HV_Mensaje" := 'Sin destinatarios: no se encoló ningún correo.'; RETURN;
        END IF;

        INSERT INTO "CAF_Correo_Pendiente" ("Tipo","ID_Solicitud","Destinatarios","Copia","Asunto","Cuerpo","UsuarioID_Create")
        VALUES ("HV_Tipo", "HV_ID_Solicitud", LEFT("HV_Destinatarios", 2000), NULLIF(LEFT("HV_Copia", 2000), ''),
                LEFT("HV_Asunto", 500), COALESCE("HV_Cuerpo", ''), "HV_UsuarioID");

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Correo encolado.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_CORREO_ENCOLAR';
    END;
END;
$$;

-- Name: ERP_CAF_CORREO_LISTAR(bigint, bigint, character varying, date, date); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_CORREO_LISTAR"("HV_UsuarioID" bigint, "HV_ID_Catalogo_Sede" bigint, "HV_Estado" character varying DEFAULT NULL::character varying, "HV_Fecha_Desde" date DEFAULT NULL::date, "HV_Fecha_Hasta" date DEFAULT NULL::date) RETURNS TABLE("ID_Correo_Pendiente" bigint, "Tipo" character varying, "ID_Solicitud" bigint, "Codigo_Solicitud" character varying, "Destinatarios" character varying, "Asunto" character varying, "Estado" character varying, "Intentos" bigint, "Ultimo_Error" character varying, "CreateDate" timestamp without time zone, "Fecha_Envio" timestamp without time zone)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE
    lv_est VARCHAR(20) := UPPER(TRIM(COALESCE("HV_Estado", '')));
BEGIN
    -- V1.0 2026-10-18
    IF "HV_ID_Catalogo_Sede" IS NULL
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_ADMIN_USUARIOS', "HV_ID_Catalogo_Sede") <> 'Y' THEN
        RETURN;
    END IF;
    IF lv_est NOT IN ('', 'PENDIENTE', 'ENVIADO', 'ERROR') THEN RETURN; END IF;
    RETURN QUERY
    SELECT C."ID_Correo_Pendiente", C."Tipo", C."ID_Solicitud", S."Codigo", C."Destinatarios", C."Asunto", C."Estado",
           C."Intentos", C."Ultimo_Error", C."CreateDate", C."Fecha_Envio"
      FROM "CAF_Correo_Pendiente" C
      LEFT JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = C."ID_Solicitud"
     WHERE C."Eliminado" = 'N'
       AND (C."ID_Solicitud" IS NULL OR S."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede")
       AND (lv_est = '' OR C."Estado" = lv_est)
       AND ("HV_Fecha_Desde" IS NULL OR CAST(C."CreateDate" AS DATE) >= "HV_Fecha_Desde")
       AND ("HV_Fecha_Hasta" IS NULL OR CAST(C."CreateDate" AS DATE) <= "HV_Fecha_Hasta")
     ORDER BY C."CreateDate" DESC, C."ID_Correo_Pendiente" DESC;
END;
$$;

-- Name: ERP_CAF_CORREO_MARCAR_ENVIADO(bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_CORREO_MARCAR_ENVIADO"(IN "HV_ID_Correo_Pendiente" bigint, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_n      INT := 0;
    lv_estado VARCHAR(20);
BEGIN
    -- V1.0 2026-10-18
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_CORREO_MARCAR_ENVIADO';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" <> 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Solo el proceso de envío puede marcar correos.'; RETURN;
        END IF;
        UPDATE "CAF_Correo_Pendiente" SET "UpdateDate" = "UpdateDate" WHERE "ID_Correo_Pendiente" = "HV_ID_Correo_Pendiente";
        SELECT COUNT(*), MAX("Estado") INTO lv_n, lv_estado
          FROM "CAF_Correo_Pendiente" WHERE "ID_Correo_Pendiente" = "HV_ID_Correo_Pendiente" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El correo no existe.'; RETURN;
        END IF;
        IF lv_estado <> 'PENDIENTE' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'El correo ya no está pendiente.'; RETURN;
        END IF;
        UPDATE "CAF_Correo_Pendiente"
           SET "Estado" = 'ENVIADO', "Fecha_Envio" = CURRENT_TIMESTAMP, "Intentos" = "Intentos" + 1, "Ultimo_Error" = NULL,
               "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Correo_Pendiente" = "HV_ID_Correo_Pendiente";
        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Correo marcado como enviado.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_CORREO_MARCAR_ENVIADO';
    END;
END;
$$;

-- Name: ERP_CAF_CORREO_MARCAR_ERROR(bigint, character varying, integer, bigint, character varying, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_CORREO_MARCAR_ERROR"(IN "HV_ID_Correo_Pendiente" bigint, IN "HV_Error" character varying, IN "HV_Max_Intentos" integer, IN "HV_UsuarioID" bigint, INOUT "HV_Estado_Result" character varying DEFAULT NULL::character varying, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_n      INT := 0;
    lv_estado VARCHAR(20);
    lv_int    BIGINT;
BEGIN
    -- V1.0 2026-10-18
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_CORREO_MARCAR_ERROR';
    "HV_Estado_Result" := NULL;
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" <> 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Solo el proceso de envío puede marcar correos.'; RETURN;
        END IF;
        IF "HV_Max_Intentos" IS NULL OR "HV_Max_Intentos" < 1 OR "HV_Max_Intentos" > 20 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El máximo de intentos debe estar entre 1 y 20.'; RETURN;
        END IF;
        UPDATE "CAF_Correo_Pendiente" SET "UpdateDate" = "UpdateDate" WHERE "ID_Correo_Pendiente" = "HV_ID_Correo_Pendiente";
        SELECT COUNT(*), MAX("Estado"), MAX("Intentos") INTO lv_n, lv_estado, lv_int
          FROM "CAF_Correo_Pendiente" WHERE "ID_Correo_Pendiente" = "HV_ID_Correo_Pendiente" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El correo no existe.'; RETURN;
        END IF;
        IF lv_estado <> 'PENDIENTE' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'El correo ya no está pendiente.'; RETURN;
        END IF;
        lv_int := lv_int + 1;
        "HV_Estado_Result" := CASE WHEN lv_int >= "HV_Max_Intentos" THEN 'ERROR' ELSE 'PENDIENTE' END;
        UPDATE "CAF_Correo_Pendiente"
           SET "Intentos" = lv_int, "Estado" = "HV_Estado_Result", "Tomado_Hasta" = NULL,
               "Ultimo_Error" = LEFT(COALESCE(NULLIF(TRIM(COALESCE("HV_Error", '')), ''), 'Error sin detalle'), 1000),
               "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Correo_Pendiente" = "HV_ID_Correo_Pendiente";
        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := CASE WHEN "HV_Estado_Result" = 'ERROR' THEN 'Correo en ERROR: se agotaron los intentos.' ELSE 'Error registrado; se reintentará.' END;
    EXCEPTION WHEN OTHERS THEN
        "HV_Estado_Result" := NULL;
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_CORREO_MARCAR_ERROR';
    END;
END;
$$;

-- Name: ERP_CAF_CORREO_PENDIENTES_LISTAR(bigint, integer, integer, character); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_CORREO_PENDIENTES_LISTAR"("HV_UsuarioID" bigint, "HV_Maximo" integer DEFAULT 20, "HV_Retener_Segundos" integer DEFAULT 0, "HV_Solo_Reenvios" character DEFAULT 'N'::bpchar) RETURNS TABLE("ID_Correo_Pendiente" bigint, "Tipo" character varying, "ID_Solicitud" bigint, "Destinatarios" character varying, "Copia" character varying, "Asunto" character varying, "Cuerpo" text, "Intentos" bigint, "Responder_A" character varying, "Responder_A_Nombre" character varying, "IDs_Personas" character varying, "Con_Adjuntos" character varying)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE
    lv_max INT := COALESCE("HV_Maximo", 20);
BEGIN
    -- V1.1 2026-10-29. V1.2 2026-11-24 (D-271): HV_Solo_Reenvios='Y' devuelve solo los reenvíos manuales (envío automático apagado).
    IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" <> 0 THEN RETURN; END IF;
    IF lv_max < 1 THEN lv_max := 1; END IF;
    IF lv_max > 100 THEN lv_max := 100; END IF;
    RETURN QUERY
    SELECT C."ID_Correo_Pendiente", C."Tipo", C."ID_Solicitud", C."Destinatarios", C."Copia", C."Asunto", C."Cuerpo", C."Intentos",
           CAST(U."Email" AS VARCHAR),
           CAST(U."Nombres" || ' ' || U."Apellido_Paterno" AS VARCHAR),
           CAST(C."IDs_Personas" AS VARCHAR),
           CAST(C."Con_Adjuntos" AS VARCHAR)
      FROM "CAF_Correo_Pendiente" C
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" U
             ON U."UsuarioID" = C."UsuarioID_Create" AND C."ID_Solicitud" IS NOT NULL AND C."UsuarioID_Create" > 0
     WHERE C."Eliminado" = 'N' AND C."Estado" = 'PENDIENTE'
       AND (COALESCE("HV_Solo_Reenvios", 'N') <> 'Y' OR C."Tipo" = 'SOLICITUD_REENVIO')
       AND (COALESCE("HV_Retener_Segundos", 0) <= 0 OR C."CreateDate" <= CURRENT_TIMESTAMP - COALESCE("HV_Retener_Segundos", 0) * INTERVAL '1 second')
     ORDER BY C."CreateDate", C."ID_Correo_Pendiente"
     LIMIT lv_max;
END;
$$;

-- Name: ERP_CAF_CORREO_REENCOLAR(bigint, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_CORREO_REENCOLAR"(IN "HV_ID_Correo_Pendiente" bigint, IN "HV_ID_Catalogo_Sede" bigint, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_n      INT := 0;
    lv_estado VARCHAR(20);
    lv_sede   BIGINT;
    lv_sol    BIGINT;
BEGIN
    -- V1.0 2026-10-18
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_CORREO_REENCOLAR';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        IF "HV_ID_Catalogo_Sede" IS NULL
           OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_ADMIN_USUARIOS', "HV_ID_Catalogo_Sede") <> 'Y' THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'No tiene permiso para administrar la bandeja de correos de esta sede.'; RETURN;
        END IF;
        UPDATE "CAF_Correo_Pendiente" SET "UpdateDate" = "UpdateDate" WHERE "ID_Correo_Pendiente" = "HV_ID_Correo_Pendiente";
        SELECT COUNT(*), MAX(C."Estado"), MAX(S."ID_Catalogo_Sede"), MAX(C."ID_Solicitud")
          INTO lv_n, lv_estado, lv_sede, lv_sol
          FROM "CAF_Correo_Pendiente" C
          LEFT JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = C."ID_Solicitud"
         WHERE C."ID_Correo_Pendiente" = "HV_ID_Correo_Pendiente" AND C."Eliminado" = 'N';
        IF lv_n = 0 OR (lv_sol IS NOT NULL AND lv_sede <> "HV_ID_Catalogo_Sede") THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El correo no existe.'; RETURN;
        END IF;
        IF lv_estado <> 'ERROR' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'Solo se reencola un correo en ERROR.'; RETURN;
        END IF;
        UPDATE "CAF_Correo_Pendiente"
           SET "Estado" = 'PENDIENTE', "Intentos" = 0, "Tomado_Hasta" = NULL, "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Correo_Pendiente" = "HV_ID_Correo_Pendiente";
        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Correo devuelto a la cola.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_CORREO_REENCOLAR';
    END;
END;
$$;

-- Name: ERP_CAF_CORREO_SOLICITUD_DATOS(bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_CORREO_SOLICITUD_DATOS"("HV_UsuarioID" bigint, "HV_ID_Solicitud" bigint) RETURNS TABLE("ID_Solicitud" bigint, "Codigo" character varying, "Estado" character varying, "Fecha_Hora_Prevista" timestamp without time zone, "Sede" character varying, "Tipo_Acceso" character varying, "Empresa_Visitante" character varying, "Responsable_Nombre" character varying, "Responsable_Correo" character varying, "Responsable_Area" character varying, "Motivo" character varying, "Motivo_Detalle" character varying, "Observaciones" character varying, "Zonas_Nombres" character varying, "Solicitante_Nombre" character varying, "Solicitante_Correo" character varying, "Exige_SCTR" character, "Exige_EPP" character, "Total_Personas" integer, "Autorizadas" integer, "Observadas" integer, "Pendientes" integer, "Rechazadas" integer, "Retiradas" integer, "Observacion_Coordinador" character varying, "Motivo_Cancelacion" character varying, "Version" bigint, "Fecha_Envio" timestamp without time zone, "Asunto_Hilo" character varying, "Tipo_Acceso_Codigo" character varying, "Requiere_Cochera" character, "Placa_Vehiculo" character varying, "Area_Detalle" character varying, "Contacto_Nombre" character varying, "Contacto_Telefonos" character varying, "Contacto_Correos" character varying, "Hora_Hasta" character varying, "Dias_Texto" character varying)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.5 2026-11-30 (D-284): + Dias_Texto (todas las fechas de la franja del contratista, «dd/mm/aaaa, dd/mm/aaaa»; vacío si es un solo día)
    -- V1.4 2026-11-23 (D-268): + Empresas_Receptoras (nombres de las empresas que reciben la entrega; el correo de proveedor las muestra)
    -- V1.3 2026-11-13 (D-237): + OC, empresa transportista y franja «Hasta» (entrega de proveedor)
    -- V1.2 2026-10-29
    IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" <> 0 THEN RETURN; END IF;
    RETURN QUERY
    SELECT S."ID_Solicitud", S."Codigo", S."Estado", S."Fecha_Hora_Prevista",
           SE."Descripcion", TA."Descripcion", S."Empresa_Visitante",
           CAST(R."Apellido_Paterno" || COALESCE(' ' || R."Apellido_Materno", '') || ', ' || R."Nombres" AS VARCHAR),
           R."Email", AR."Descripcion",
           MV."Descripcion", S."Motivo_Detalle", S."Observaciones",
           CAST((SELECT STRING_AGG(ZA."Descripcion", ', ' ORDER BY ZA."Orden", ZA."ID_Catalogo_Zona_Acceso")
                   FROM "CAF_Solicitud_Zona" Z
                   JOIN "Catalogo_Zona_Acceso" ZA ON ZA."ID_Catalogo_Zona_Acceso" = Z."ID_Catalogo_Zona_Acceso"
                  WHERE Z."ID_Solicitud" = S."ID_Solicitud" AND Z."Eliminado" = 'N') AS VARCHAR),
           CAST(US."Apellido_Paterno" || COALESCE(' ' || US."Apellido_Materno", '') || ', ' || US."Nombres" AS VARCHAR),
           US."Email",
           S."Exige_SCTR", S."Exige_EPP",
           I."Total_Personas", I."Autorizadas", I."Observadas", I."Pendientes", I."Rechazadas", I."Retiradas",
           S."Observacion_Coordinador", S."Motivo_Cancelacion", S."Version", S."Fecha_Envio",
           -- Asunto con el que salió el aviso de solicitud nueva (código + empresa de la creación). Vacío en solicitudes anteriores a D-179.
           CAST((SELECT C."Asunto" FROM "CAF_Correo_Pendiente" C
                  WHERE C."ID_Solicitud" = S."ID_Solicitud" AND C."Tipo" = 'SOLICITUD_NUEVA' AND C."Eliminado" = 'N'
                    AND C."Asunto" LIKE 'Solicitud ' || S."Codigo" || ' · %'
                  ORDER BY C."ID_Correo_Pendiente" LIMIT 1) AS VARCHAR),
           TA."Codigo", S."Requiere_Cochera", S."Placa_Vehiculo", S."Area_Detalle",
           S."Contacto_Nombre", S."Contacto_Telefonos", S."Contacto_Correos",
           CAST(TO_CHAR(S."Hora_Hasta_Prevista", 'HH24:MI') AS VARCHAR),
           CAST(CASE WHEN (SELECT COUNT(*) FROM "CAF_Solicitud_Dia" DD WHERE DD."ID_Solicitud" = S."ID_Solicitud" AND DD."Eliminado" = 'N') > 1
                     THEN (SELECT STRING_AGG(TO_CHAR(DD."Fecha", 'DD/MM/YYYY'), ', ' ORDER BY DD."Fecha") FROM "CAF_Solicitud_Dia" DD WHERE DD."ID_Solicitud" = S."ID_Solicitud" AND DD."Eliminado" = 'N') END AS VARCHAR)
      FROM "CAF_Solicitud" S
      JOIN "ERP_CAF_SOLICITUD_INDICADORES"("HV_ID_Solicitud") I ON I."ID_Solicitud" = S."ID_Solicitud"
      LEFT JOIN "CAF_GOVERNANCE"."Catalogo_Sede" SE ON SE."ID_Catalogo_Sede" = S."ID_Catalogo_Sede"
      LEFT JOIN "Catalogo_Tipo_Acceso" TA ON TA."ID_Catalogo_Tipo_Acceso" = S."ID_Catalogo_Tipo_Acceso"
      LEFT JOIN "CAF_GOVERNANCE"."Personal" R ON R."ID_Personal" = S."ID_Personal_Responsable"
      LEFT JOIN "CAF_GOVERNANCE"."Catalogo_Area" AR ON AR."ID_Area" = R."ID_Area"
      LEFT JOIN "Catalogo_Motivo_Visita" MV ON MV."ID_Catalogo_Motivo_Visita" = S."ID_Catalogo_Motivo_Visita"
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" US ON US."UsuarioID" = S."ID_Usuario_Solicitante"
     WHERE S."ID_Solicitud" = "HV_ID_Solicitud" AND S."Eliminado" = 'N';
END;
$$;

-- Name: ERP_CAF_CORREO_SOLICITUD_PERSONAS(bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_CORREO_SOLICITUD_PERSONAS"("HV_UsuarioID" bigint, "HV_ID_Solicitud" bigint) RETURNS TABLE("ID_Solicitud_Persona" bigint, "Tipo_Documento" character varying, "Numero_Documento" character varying, "Nombre_Completo" character varying, "Aprobacion" character varying, "Aprobacion_Mensaje" character varying, "Trae_Equipos" character, "Trae_Herramientas" character)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-24
    IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" <> 0 THEN RETURN; END IF;
    RETURN QUERY
    SELECT P."ID_Solicitud_Persona", "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_ETIQUETA_DOCUMENTO"(TD."ID_Tipo_Documento"), PE."Numero_Documento",
           CAST(PE."Apellido_Paterno" || COALESCE(' ' || PE."Apellido_Materno", '') || ', ' || PE."Nombres" AS VARCHAR),
           P."Aprobacion", P."Aprobacion_Mensaje", P."Trae_Equipos", P."Trae_Herramientas"
      FROM "CAF_Solicitud_Persona" P
      JOIN "CAF_Persona_Externa" PE ON PE."ID_Persona_Externa" = P."ID_Persona_Externa"
      LEFT JOIN "CAF_GOVERNANCE"."Catalogo_Tipo_Documento" TD ON TD."ID_Tipo_Documento" = PE."ID_Tipo_Documento"
     WHERE P."ID_Solicitud" = "HV_ID_Solicitud" AND P."Eliminado" = 'N' AND P."Aprobacion" <> 'RETIRADA'
     ORDER BY P."ID_Solicitud_Persona";
END;
$$;

-- Name: ERP_CAF_CORREO_TOMAR(bigint, integer, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_CORREO_TOMAR"(IN "HV_ID_Correo_Pendiente" bigint, IN "HV_Segundos" integer, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_filas INT := 0;
BEGIN
    -- V1.0 2026-12-10 (D-293)
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_CORREO_TOMAR';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" <> 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Solo el proceso de envío puede tomar correos.'; RETURN;
        END IF;
        IF "HV_Segundos" IS NULL OR "HV_Segundos" < 1 OR "HV_Segundos" > 3600 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El plazo debe estar entre 1 y 3600 segundos.'; RETURN;
        END IF;
        UPDATE "CAF_Correo_Pendiente"
           SET "Tomado_Hasta" = CURRENT_TIMESTAMP + "HV_Segundos" * INTERVAL '1 second'
         WHERE "ID_Correo_Pendiente" = "HV_ID_Correo_Pendiente" AND "Eliminado" = 'N' AND "Estado" = 'PENDIENTE'
           AND ("Tomado_Hasta" IS NULL OR "Tomado_Hasta" < CURRENT_TIMESTAMP);
        GET DIAGNOSTICS lv_filas = ROW_COUNT;
        IF lv_filas = 1 THEN
            "HV_Codigo_Resp" := 100; "HV_Mensaje" := 'Correo tomado.';
        ELSE
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'El correo ya lo tomó otro proceso o ya no está pendiente.';
        END IF;
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_CORREO_TOMAR';
    END;
END;
$$;

-- Name: ERP_CAF_DESVIACION_CONFORMIDAD_DAR(bigint, character varying, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_DESVIACION_CONFORMIDAD_DAR"(IN "HV_ID_Desviacion" bigint, IN "HV_Comentario" character varying, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_n      INT := 0;
    lv_estado VARCHAR(20);
    lv_sede   BIGINT;
    lv_sol    BIGINT;
    lv_cod    VARCHAR(20);
    lv_c      INT;
    lv_m      VARCHAR(250);
BEGIN
    -- V1.0 2026-10-17
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_DESVIACION_CONFORMIDAD_DAR';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        IF "HV_Comentario" IS NOT NULL AND LENGTH(TRIM("HV_Comentario")) > 1000 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El comentario no puede superar 1000 caracteres.'; RETURN;
        END IF;
        -- Serializa: si dos Coordinadores dan conformidad a la vez, el segundo ve «ya revisada»
        UPDATE "CAF_Desviacion" SET "UpdateDate" = "UpdateDate" WHERE "ID_Desviacion" = "HV_ID_Desviacion";
        SELECT COUNT(*), MAX(D."Estado"), MAX(R."ID_Catalogo_Sede"), MAX(P."ID_Solicitud"), MAX(D."Codigo")
          INTO lv_n, lv_estado, lv_sede, lv_sol, lv_cod
          FROM "CAF_Desviacion" D
          JOIN "CAF_Registro_Acceso" R ON R."ID_Registro_Acceso" = D."ID_Registro_Acceso"
          JOIN "CAF_Solicitud_Persona" P ON P."ID_Solicitud_Persona" = R."ID_Solicitud_Persona"
         WHERE D."ID_Desviacion" = "HV_ID_Desviacion" AND D."Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'La desviación no existe.'; RETURN;
        END IF;
        IF "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_DESVIACION_CONFORMIDAD', lv_sede) <> 'Y' THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'No tiene permiso para dar conformidad a desviaciones de esta sede.'; RETURN;
        END IF;
        IF lv_estado <> 'POR_REVISAR' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La desviación ya fue revisada.'; RETURN;
        END IF;

        UPDATE "CAF_Desviacion"
           SET "Estado" = 'REVISADA', "ID_Usuario_Conformidad" = "HV_UsuarioID", "Fecha_Conformidad" = CURRENT_TIMESTAMP,
               "Comentario_Conformidad" = NULLIF(TRIM(COALESCE("HV_Comentario", '')), ''),
               "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Desviacion" = "HV_ID_Desviacion";

        CALL "ERP_CAF_EVENTO_REGISTRAR"('DESVIACION', "HV_ID_Desviacion", lv_sol, 'CONFORMIDAD',
             lv_cod || COALESCE(' · ' || NULLIF(TRIM(COALESCE("HV_Comentario", '')), ''), ''), "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'evento: %', lv_m; END IF;

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Conformidad registrada.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_DESVIACION_CONFORMIDAD_DAR';
    END;
END;
$$;

-- Name: ERP_CAF_DESVIACION_CONTADORES(bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_DESVIACION_CONTADORES"("HV_UsuarioID" bigint, "HV_ID_Catalogo_Sede" bigint) RETURNS TABLE("Por_Revisar" bigint, "Revisadas" bigint)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-17
    IF "HV_ID_Catalogo_Sede" IS NULL OR NOT (
          "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_DESVIACION_CONFORMIDAD', "HV_ID_Catalogo_Sede") = 'Y'
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_DESVIACION_REGISTRAR', "HV_ID_Catalogo_Sede") = 'Y'
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_PORTERIA_VER', "HV_ID_Catalogo_Sede") = 'Y'
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_REPORTE_VER', "HV_ID_Catalogo_Sede") = 'Y') THEN
        RETURN;
    END IF;
    RETURN QUERY
    SELECT CAST(COALESCE(SUM(CASE WHEN D."Estado" = 'POR_REVISAR' THEN 1 ELSE 0 END), 0) AS BIGINT),
           CAST(COALESCE(SUM(CASE WHEN D."Estado" = 'REVISADA' THEN 1 ELSE 0 END), 0) AS BIGINT)
      FROM "CAF_Desviacion" D JOIN "CAF_Registro_Acceso" A ON A."ID_Registro_Acceso" = D."ID_Registro_Acceso"
     WHERE D."Eliminado" = 'N' AND A."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede";
END;
$$;

-- Name: ERP_CAF_DESVIACION_COORDINADORES_DROPDOWN(bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_DESVIACION_COORDINADORES_DROPDOWN"("HV_UsuarioID" bigint, "HV_ID_Catalogo_Sede" bigint) RETURNS TABLE("UsuarioID" bigint, "Nombre" character varying)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-17
    IF "HV_ID_Catalogo_Sede" IS NULL OR NOT (
          "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_PORTERIA_REGISTRAR', "HV_ID_Catalogo_Sede") = 'Y'
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_DESVIACION_REGISTRAR', "HV_ID_Catalogo_Sede") = 'Y') THEN
        RETURN;
    END IF;
    RETURN QUERY
    SELECT U."UsuarioID",
           CAST(U."Apellido_Paterno" || COALESCE(' ' || U."Apellido_Materno", '') || ', ' || U."Nombres" AS VARCHAR)
      FROM "CAF_GOVERNANCE"."Usuario" U
     WHERE U."Eliminado" = 'N' AND U."Activo" = 'S'
       AND "ERP_CAF_FN_USUARIO_TIENE_PERMISO"(U."UsuarioID", 'LIC_CAF_DESVIACION_CONFORMIDAD', "HV_ID_Catalogo_Sede") = 'Y'
     ORDER BY U."Apellido_Paterno", U."Nombres", U."UsuarioID";
END;
$$;

-- Name: ERP_CAF_DESVIACION_CREAR(bigint, bigint, character varying, bigint, bigint, character varying, character varying, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_DESVIACION_CREAR"(IN "HV_ID_Registro_Acceso" bigint, IN "HV_ID_Solicitud" bigint, IN "HV_Descripcion" character varying, IN "HV_ID_Coordinador" bigint, IN "HV_ID_Tratamiento" bigint, IN "HV_Tratamiento_Detalle" character varying, IN "HV_Resultado" character varying, IN "HV_UsuarioID" bigint, INOUT "HV_ID_Desviacion_Result" bigint DEFAULT NULL::bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_id BIGINT;
    lv_c  INT;
    lv_m  VARCHAR(250);
BEGIN
    -- V1.0 2026-10-17
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_DESVIACION_CREAR';
    "HV_ID_Desviacion_Result" := 0;
    BEGIN
        INSERT INTO "CAF_Desviacion" ("ID_Registro_Acceso","Descripcion","ID_Usuario_Coordinador_Consultado",
                                      "ID_Catalogo_Tratamiento_Desviacion","Tratamiento_Detalle","Resultado","Estado","UsuarioID_Create")
        VALUES ("HV_ID_Registro_Acceso", TRIM("HV_Descripcion"), "HV_ID_Coordinador", "HV_ID_Tratamiento",
                NULLIF(TRIM(COALESCE("HV_Tratamiento_Detalle", '')), ''), "HV_Resultado", 'POR_REVISAR', "HV_UsuarioID")
        RETURNING "ID_Desviacion" INTO lv_id;

        UPDATE "CAF_Desviacion" SET "Codigo" = 'DES-' || LPAD(CAST(lv_id AS VARCHAR), 5, '0') WHERE "ID_Desviacion" = lv_id;

        CALL "ERP_CAF_EVENTO_REGISTRAR"('DESVIACION', lv_id, "HV_ID_Solicitud", 'REGISTRAR',
             'DES-' || LPAD(CAST(lv_id AS VARCHAR), 5, '0') || ' · ' || "HV_Resultado" || ' · ' || LEFT(TRIM("HV_Descripcion"), 200),
             "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'evento: %', lv_m; END IF;

        "HV_ID_Desviacion_Result" := lv_id;
        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Desviación registrada.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_DESVIACION_CREAR';
    END;
END;
$$;

-- Name: ERP_CAF_DESVIACION_DETALLE(bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_DESVIACION_DETALLE"("HV_UsuarioID" bigint, "HV_ID_Desviacion" bigint) RETURNS TABLE("ID_Desviacion" bigint, "Codigo" character varying, "ID_Registro_Acceso" bigint, "ID_Solicitud" bigint, "Codigo_Solicitud" character varying, "Tipo_Movimiento" character varying, "Resultado" character varying, "Fecha_Hora" timestamp without time zone, "Persona_Nombre" character varying, "Numero_Documento" character varying, "Empresa_Visitante" character varying, "Descripcion" character varying, "ID_Catalogo_Tratamiento_Desviacion" bigint, "Tratamiento" character varying, "Tratamiento_Detalle" character varying, "ID_Usuario_Coordinador_Consultado" bigint, "Coordinador_Nombre" character varying, "Registrado_Por_Nombre" character varying, "Estado" character varying, "Conformidad_Nombre" character varying, "Fecha_Conformidad" timestamp without time zone, "Comentario_Conformidad" character varying, "ID_Incidencia" bigint, "Puede_Dar_Conformidad" character, "Motivo_No_Conformidad" character varying)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE lv_sede BIGINT; lv_conf CHAR(1);
BEGIN
    -- V1.0 2026-10-17
    SELECT A."ID_Catalogo_Sede" INTO lv_sede
      FROM "CAF_Desviacion" D JOIN "CAF_Registro_Acceso" A ON A."ID_Registro_Acceso" = D."ID_Registro_Acceso"
     WHERE D."ID_Desviacion" = "HV_ID_Desviacion" AND D."Eliminado" = 'N';
    IF lv_sede IS NULL THEN RETURN; END IF;
    lv_conf := "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_DESVIACION_CONFORMIDAD', lv_sede);
    IF NOT (lv_conf = 'Y'
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_DESVIACION_REGISTRAR', lv_sede) = 'Y'
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_PORTERIA_VER', lv_sede) = 'Y'
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_REPORTE_VER', lv_sede) = 'Y') THEN
        RETURN;
    END IF;
    RETURN QUERY
    SELECT D."ID_Desviacion", D."Codigo", A."ID_Registro_Acceso", S."ID_Solicitud", S."Codigo", A."Tipo_Movimiento",
           A."Resultado", A."Fecha_Hora",
           CAST(PE."Apellido_Paterno" || COALESCE(' ' || PE."Apellido_Materno", '') || ', ' || PE."Nombres" AS VARCHAR),
           PE."Numero_Documento", S."Empresa_Visitante", D."Descripcion",
           T."ID_Catalogo_Tratamiento_Desviacion", T."Descripcion", D."Tratamiento_Detalle",
           D."ID_Usuario_Coordinador_Consultado",
           CAST(C."Apellido_Paterno" || COALESCE(' ' || C."Apellido_Materno", '') || ', ' || C."Nombres" AS VARCHAR),
           CAST(V."Apellido_Paterno" || COALESCE(' ' || V."Apellido_Materno", '') || ', ' || V."Nombres" AS VARCHAR),
           D."Estado",
           CAST(K."Apellido_Paterno" || COALESCE(' ' || K."Apellido_Materno", '') || ', ' || K."Nombres" AS VARCHAR),
           D."Fecha_Conformidad", D."Comentario_Conformidad", D."ID_Incidencia",
           CAST(CASE WHEN lv_conf = 'Y' AND D."Estado" = 'POR_REVISAR' THEN 'Y' ELSE 'N' END AS CHAR(1)),
           CAST(CASE WHEN lv_conf <> 'Y' THEN 'No tiene permiso para dar conformidad.'
                     WHEN D."Estado" = 'REVISADA' THEN 'La desviación ya fue revisada.'
                     ELSE NULL END AS VARCHAR)
      FROM "CAF_Desviacion" D
      JOIN "CAF_Registro_Acceso" A ON A."ID_Registro_Acceso" = D."ID_Registro_Acceso"
      JOIN "CAF_Solicitud_Persona" P ON P."ID_Solicitud_Persona" = A."ID_Solicitud_Persona"
      JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = P."ID_Solicitud"
      JOIN "CAF_Persona_Externa" PE ON PE."ID_Persona_Externa" = P."ID_Persona_Externa"
      JOIN "Catalogo_Tratamiento_Desviacion" T ON T."ID_Catalogo_Tratamiento_Desviacion" = D."ID_Catalogo_Tratamiento_Desviacion"
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" C ON C."UsuarioID" = D."ID_Usuario_Coordinador_Consultado"
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" V ON V."UsuarioID" = A."ID_Usuario_Vigilante"
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" K ON K."UsuarioID" = D."ID_Usuario_Conformidad"
     WHERE D."ID_Desviacion" = "HV_ID_Desviacion";
END;
$$;

-- Name: ERP_CAF_DESVIACION_LISTAR(bigint, bigint, character varying, date, date, character varying); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_DESVIACION_LISTAR"("HV_UsuarioID" bigint, "HV_ID_Catalogo_Sede" bigint, "HV_Estado" character varying DEFAULT NULL::character varying, "HV_Fecha_Desde" date DEFAULT NULL::date, "HV_Fecha_Hasta" date DEFAULT NULL::date, "HV_Texto" character varying DEFAULT NULL::character varying) RETURNS TABLE("ID_Desviacion" bigint, "Codigo" character varying, "ID_Registro_Acceso" bigint, "Tipo_Movimiento" character varying, "Resultado" character varying, "Fecha_Hora" timestamp without time zone, "Persona_Nombre" character varying, "Numero_Documento" character varying, "Empresa_Visitante" character varying, "Codigo_Solicitud" character varying, "Descripcion" character varying, "Tratamiento" character varying, "Coordinador_Nombre" character varying, "Estado" character varying, "Fecha_Conformidad" timestamp without time zone)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE
    lv_est VARCHAR(20)  := UPPER(TRIM(COALESCE("HV_Estado", '')));
    lv_txt VARCHAR(300) := "ERP_CAF_FN_NORMALIZAR"(TRIM(COALESCE("HV_Texto", '')));
BEGIN
    -- V1.0 2026-10-17
    IF "HV_ID_Catalogo_Sede" IS NULL OR NOT (
          "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_DESVIACION_CONFORMIDAD', "HV_ID_Catalogo_Sede") = 'Y'
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_DESVIACION_REGISTRAR', "HV_ID_Catalogo_Sede") = 'Y'
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_PORTERIA_VER', "HV_ID_Catalogo_Sede") = 'Y'
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_REPORTE_VER', "HV_ID_Catalogo_Sede") = 'Y') THEN
        RETURN;
    END IF;
    IF lv_est NOT IN ('', 'POR_REVISAR', 'REVISADA') THEN RETURN; END IF;
    RETURN QUERY
    SELECT D."ID_Desviacion", D."Codigo", A."ID_Registro_Acceso", A."Tipo_Movimiento", A."Resultado", A."Fecha_Hora",
           CAST(PE."Apellido_Paterno" || COALESCE(' ' || PE."Apellido_Materno", '') || ', ' || PE."Nombres" AS VARCHAR),
           PE."Numero_Documento", S."Empresa_Visitante", S."Codigo", D."Descripcion",
           CAST(CASE WHEN T."Es_Otro" = 'Y' THEN T."Descripcion" || ': ' || COALESCE(D."Tratamiento_Detalle", '') ELSE T."Descripcion" END AS VARCHAR),
           CAST(C."Apellido_Paterno" || COALESCE(' ' || C."Apellido_Materno", '') || ', ' || C."Nombres" AS VARCHAR),
           D."Estado", D."Fecha_Conformidad"
      FROM "CAF_Desviacion" D
      JOIN "CAF_Registro_Acceso" A ON A."ID_Registro_Acceso" = D."ID_Registro_Acceso"
      JOIN "CAF_Solicitud_Persona" P ON P."ID_Solicitud_Persona" = A."ID_Solicitud_Persona"
      JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = P."ID_Solicitud"
      JOIN "CAF_Persona_Externa" PE ON PE."ID_Persona_Externa" = P."ID_Persona_Externa"
      JOIN "Catalogo_Tratamiento_Desviacion" T ON T."ID_Catalogo_Tratamiento_Desviacion" = D."ID_Catalogo_Tratamiento_Desviacion"
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" C ON C."UsuarioID" = D."ID_Usuario_Coordinador_Consultado"
     WHERE D."Eliminado" = 'N' AND A."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede"
       AND (lv_est = '' OR D."Estado" = lv_est)
       AND ("HV_Fecha_Desde" IS NULL OR CAST(A."Fecha_Hora" AS DATE) >= "HV_Fecha_Desde")
       AND ("HV_Fecha_Hasta" IS NULL OR CAST(A."Fecha_Hora" AS DATE) <= "HV_Fecha_Hasta")
       AND (lv_txt = '' OR "ERP_CAF_FN_NORMALIZAR"(D."Codigo" || ' ' || PE."Numero_Documento" || ' ' || PE."Apellido_Paterno" || ' '
                                                    || COALESCE(PE."Apellido_Materno", '') || ' ' || PE."Nombres" || ' '
                                                    || COALESCE(S."Empresa_Visitante", '') || ' ' || S."Codigo") LIKE '%' || lv_txt || '%')
     ORDER BY CASE D."Estado" WHEN 'POR_REVISAR' THEN 0 ELSE 1 END,
              CASE D."Estado" WHEN 'POR_REVISAR' THEN EXTRACT(EPOCH FROM A."Fecha_Hora") ELSE -EXTRACT(EPOCH FROM A."Fecha_Hora") END,
              D."ID_Desviacion";
END;
$$;

-- Name: ERP_CAF_DESVIACION_TRATAMIENTOS_DROPDOWN(character varying); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_DESVIACION_TRATAMIENTOS_DROPDOWN"("HV_Etapa" character varying) RETURNS TABLE("ID_Catalogo_Tratamiento_Desviacion" bigint, "Codigo" character varying, "Descripcion" character varying, "Es_Otro" character, "Resultado" character varying)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE lv_etapa VARCHAR(10) := UPPER(TRIM(COALESCE("HV_Etapa", '')));
BEGIN
    -- V1.0 2026-10-17
    IF lv_etapa NOT IN ('INGRESO','SALIDA') THEN RETURN; END IF;
    RETURN QUERY
    SELECT T."ID_Catalogo_Tratamiento_Desviacion", T."Codigo", T."Descripcion", T."Es_Otro",
           CAST(CASE lv_etapa WHEN 'INGRESO' THEN T."Resultado_Ingreso" ELSE T."Resultado_Salida" END AS VARCHAR)
      FROM "Catalogo_Tratamiento_Desviacion" T
     WHERE T."Eliminado" = 'N' AND T."Activo" = 'Y'
       AND ((lv_etapa = 'INGRESO' AND T."Aplica_Ingreso" = 'Y') OR (lv_etapa = 'SALIDA' AND T."Aplica_Salida" = 'Y'))
     ORDER BY T."Orden", T."ID_Catalogo_Tratamiento_Desviacion";
END;
$$;

-- Name: ERP_CAF_DESVIACION_VALIDAR(character varying, character varying, bigint, bigint, character varying, character varying, bigint, character varying, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_DESVIACION_VALIDAR"(IN "HV_Etapa" character varying, IN "HV_Descripcion" character varying, IN "HV_ID_Coordinador" bigint, IN "HV_ID_Tratamiento" bigint, IN "HV_Tratamiento_Detalle" character varying, IN "HV_Resultado_Elegido" character varying, IN "HV_ID_Catalogo_Sede" bigint, INOUT "HV_Resultado_Result" character varying DEFAULT NULL::character varying, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_n        INT := 0;
    lv_aplica   CHAR(1);
    lv_otro     CHAR(1);
    lv_res_cat  VARCHAR(30);
    lv_eleg     VARCHAR(30);
BEGIN
    -- V1.0 2026-10-17
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_DESVIACION_VALIDAR';
    "HV_Resultado_Result" := NULL;
    BEGIN
        IF "HV_Descripcion" IS NULL OR LENGTH(TRIM("HV_Descripcion")) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Describa la desviación.'; RETURN;
        END IF;
        IF LENGTH(TRIM("HV_Descripcion")) > 2000 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La descripción no puede superar 2000 caracteres.'; RETURN;
        END IF;
        IF "HV_ID_Coordinador" IS NULL THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Indique al Coordinador consultado.'; RETURN;
        END IF;
        IF "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_ID_Coordinador", 'LIC_CAF_DESVIACION_CONFORMIDAD', "HV_ID_Catalogo_Sede") <> 'Y' THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'La persona consultada no es Coordinador de esta sede.'; RETURN;
        END IF;
        IF "HV_ID_Tratamiento" IS NULL THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Elija el tratamiento de la desviación.'; RETURN;
        END IF;

        SELECT COUNT(*),
               MAX(CASE "HV_Etapa" WHEN 'INGRESO' THEN "Aplica_Ingreso" ELSE "Aplica_Salida" END),
               MAX("Es_Otro"),
               MAX(CASE "HV_Etapa" WHEN 'INGRESO' THEN "Resultado_Ingreso" ELSE "Resultado_Salida" END)
          INTO lv_n, lv_aplica, lv_otro, lv_res_cat
          FROM "Catalogo_Tratamiento_Desviacion"
         WHERE "ID_Catalogo_Tratamiento_Desviacion" = "HV_ID_Tratamiento" AND "Eliminado" = 'N' AND "Activo" = 'Y';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El tratamiento no existe o está inactivo.'; RETURN;
        END IF;
        IF lv_aplica <> 'Y' THEN
            "HV_Codigo_Resp" := 101;
            "HV_Mensaje" := CASE "HV_Etapa" WHEN 'INGRESO' THEN 'Ese tratamiento no se aplica a un ingreso.' ELSE 'Ese tratamiento no se aplica a una salida.' END;
            RETURN;
        END IF;

        lv_eleg := NULLIF(UPPER(TRIM(COALESCE("HV_Resultado_Elegido", ''))), '');
        IF lv_otro = 'Y' THEN
            IF "HV_Tratamiento_Detalle" IS NULL OR LENGTH(TRIM("HV_Tratamiento_Detalle")) = 0 THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Explique en qué consiste el tratamiento «Otro».'; RETURN;
            END IF;
            IF lv_eleg IS NULL THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Elija el efecto del tratamiento «Otro».'; RETURN;
            END IF;
            IF "HV_Etapa" = 'INGRESO' AND lv_eleg NOT IN ('INGRESA','INGRESA_RESTRINGIDO','NO_INGRESA') THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El efecto de un ingreso debe ser INGRESA, INGRESA_RESTRINGIDO o NO_INGRESA.'; RETURN;
            END IF;
            IF "HV_Etapa" = 'SALIDA' AND lv_eleg NOT IN ('SALE','SALE_RETIENE_ELEMENTO') THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El efecto de una salida debe ser SALE o SALE_RETIENE_ELEMENTO.'; RETURN;
            END IF;
            "HV_Resultado_Result" := lv_eleg;
        ELSE
            IF lv_res_cat IS NULL THEN
                "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'El tratamiento no define un efecto para esta etapa.'; RETURN;
            END IF;
            IF lv_eleg IS NOT NULL AND lv_eleg <> lv_res_cat THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El efecto no corresponde al tratamiento elegido.'; RETURN;
            END IF;
            "HV_Resultado_Result" := lv_res_cat;
        END IF;

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Desviación válida.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_DESVIACION_VALIDAR';
    END;
END;
$$;

-- Name: ERP_CAF_DOC_INGRESO_AGREGAR(bigint, date, character varying, character varying, character varying, bytea, character varying, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_DOC_INGRESO_AGREGAR"(IN "HV_ID_Catalogo_Sede" bigint, IN "HV_Fecha" date, IN "HV_Tipo" character varying, IN "HV_Nombre_Archivo" character varying, IN "HV_Tipo_Contenido" character varying, IN "HV_Contenido" bytea, IN "HV_Personas" character varying, IN "HV_UsuarioID" bigint, INOUT "HV_ID_Result" bigint DEFAULT NULL::bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $_$
DECLARE
    lv_nombre VARCHAR(500); lv_ext VARCHAR(10); lv_hash VARCHAR(64); lv_max INT; lv_err VARCHAR; lv_n INT;
    lv_c INT; lv_m VARCHAR(250); r RECORD;
BEGIN
    -- V1.0 2026-11-22 (D-265)
    "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_DOC_INGRESO_AGREGAR'; "HV_ID_Result" := 0;
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" <= 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN; END IF;
        IF "ERP_CAF_FN_DOC_INGRESO_PUEDE_SUBIR"("HV_UsuarioID", "HV_ID_Catalogo_Sede") <> 'Y' THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Solo Vigilancia puede subir documentos de ingreso.'; RETURN;
        END IF;
        IF "HV_Fecha" IS NULL OR "HV_Fecha" > CURRENT_DATE THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Elija un día que no sea futuro.'; RETURN; END IF;
        IF COALESCE("HV_Tipo", '') NOT IN ('EQUIPOS','HERRAMIENTAS','GUIA','OTRO') THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Tipo de documento no válido.'; RETURN; END IF;
        lv_nombre := TRIM(REGEXP_REPLACE(COALESCE("HV_Nombre_Archivo", ''), '^.*[\\/]', ''));
        lv_nombre := REGEXP_REPLACE(lv_nombre, '[[:cntrl:]]', '', 'g');
        IF LENGTH(lv_nombre) = 0 OR LENGTH(lv_nombre) > 200 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El nombre del archivo debe tener entre 1 y 200 caracteres.'; RETURN; END IF;
        lv_ext := LOWER(SUBSTRING(lv_nombre FROM '\.([^.]+)$'));
        IF lv_ext IS NULL OR lv_ext NOT IN ('pdf','jpg','jpeg','png') THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Solo se permiten archivos PDF, JPG y PNG.'; RETURN; END IF;
        IF "HV_Contenido" IS NULL OR LENGTH("HV_Contenido") = 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El archivo está vacío.'; RETURN; END IF;
        lv_max := COALESCE(NULLIF("ERP_CAF_PARAMETRO_VALOR"('DOCUMENTO_INGRESO_MAX_MB'), '')::INT, 10);
        IF LENGTH("HV_Contenido") > lv_max::BIGINT * 1048576 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El archivo supera el máximo de ' || lv_max || ' MB.'; RETURN;
        END IF;
        lv_err := "ERP_CAF_FN_DOC_INGRESO_PERSONAS_ERROR"("HV_ID_Catalogo_Sede", "HV_Fecha", "HV_Personas");
        IF lv_err IS NOT NULL THEN "HV_Codigo_Resp" := CASE WHEN lv_err LIKE 'Elija%' OR lv_err LIKE 'Un documento%' THEN 400 ELSE 409 END; "HV_Mensaje" := lv_err; RETURN; END IF;
        lv_hash := ENCODE(SHA256("HV_Contenido"), 'hex');
        SELECT COUNT(*) INTO lv_n FROM "CAF_Documento_Ingreso" D
         WHERE D."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede" AND D."Fecha_Registro" = "HV_Fecha" AND D."Eliminado" = 'N' AND D."Hash_SHA256" = lv_hash;
        IF lv_n > 0 THEN "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'Ese documento ya fue subido para ese día.'; RETURN; END IF;

        INSERT INTO "CAF_Documento_Ingreso" ("ID_Catalogo_Sede","Fecha_Registro","Tipo","Nombre_Archivo","Extension","Tipo_Contenido","Tamano_Bytes","Hash_SHA256","Contenido","UsuarioID_Create")
        VALUES ("HV_ID_Catalogo_Sede", "HV_Fecha", "HV_Tipo", lv_nombre, lv_ext,
                CASE lv_ext WHEN 'pdf' THEN 'application/pdf' WHEN 'png' THEN 'image/png' ELSE 'image/jpeg' END,
                LENGTH("HV_Contenido"), lv_hash, "HV_Contenido", "HV_UsuarioID")
        RETURNING "ID_Documento_Ingreso" INTO "HV_ID_Result";
        INSERT INTO "CAF_Documento_Ingreso_Persona" ("ID_Documento_Ingreso","ID_Solicitud_Persona","UsuarioID_Create")
        SELECT DISTINCT "HV_ID_Result", X.v::BIGINT, "HV_UsuarioID" FROM UNNEST(STRING_TO_ARRAY("HV_Personas", ',')) AS X(v);
        -- bitácora: una vez por solicitud tocada (reutiliza ADJUNTO_AGREGAR del historial; el detalle lo distingue)
        FOR r IN SELECT DISTINCT P."ID_Solicitud" AS s FROM "CAF_Solicitud_Persona" P
                  WHERE P."ID_Solicitud_Persona" IN (SELECT X.v::BIGINT FROM UNNEST(STRING_TO_ARRAY("HV_Personas", ',')) AS X(v)) LOOP
            CALL "ERP_CAF_EVENTO_REGISTRAR"('SOLICITUD', r.s, r.s, 'ADJUNTO_AGREGAR', 'Documento de ingreso (Vigilancia): ' || lv_nombre, "HV_UsuarioID", lv_c, lv_m);
            IF lv_c <> 100 THEN RAISE EXCEPTION 'evento: %', lv_m; END IF;
        END LOOP;
        "HV_Codigo_Resp" := 100; "HV_Mensaje" := 'Documento subido.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_DOC_INGRESO_AGREGAR';
    END;
END;
$_$;

-- Name: ERP_CAF_DOC_INGRESO_BUSCAR(bigint, bigint, date, date, character varying); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_DOC_INGRESO_BUSCAR"("HV_UsuarioID" bigint, "HV_ID_Catalogo_Sede" bigint, "HV_Desde" date, "HV_Hasta" date, "HV_Texto" character varying) RETURNS TABLE("ID_Documento_Ingreso" bigint, "Fecha_Registro" date, "Tipo" character varying, "Nombre_Archivo" character varying, "Extension" character varying, "Tamano_Bytes" bigint, "Fecha_Subida" timestamp without time zone, "Subido_Por" character varying, "Personas" character varying, "Puede_Modificar" character)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE
    lv_h DATE := COALESCE("HV_Hasta", CURRENT_DATE);
    lv_d DATE := COALESCE("HV_Desde", COALESCE("HV_Hasta", CURRENT_DATE) - 30);
    lv_t VARCHAR := NULLIF(TRIM(COALESCE("HV_Texto", '')), '');
BEGIN
    -- V1.0 2026-11-23 (D-269). Personas = «idPersona~Apellidos, Nombres~Documento~SOL-xxxx~Empresa» separadas por «|»
    IF "ERP_CAF_FN_DOC_INGRESO_PUEDE_VER"("HV_UsuarioID", "HV_ID_Catalogo_Sede") <> 'Y' THEN RETURN; END IF;
    IF lv_d > lv_h THEN RETURN; END IF;
    IF lv_h - lv_d > 366 THEN lv_d := lv_h - 366; END IF;
    RETURN QUERY
    SELECT D."ID_Documento_Ingreso", D."Fecha_Registro", CAST(D."Tipo" AS VARCHAR), CAST(D."Nombre_Archivo" AS VARCHAR), CAST(D."Extension" AS VARCHAR), D."Tamano_Bytes", D."CreateDate",
           "ERP_CAF_FN_USUARIO_NOMBRE"(D."UsuarioID_Create"),
           CAST((SELECT STRING_AGG(P."ID_Solicitud_Persona" || '~' || PE."Apellido_Paterno" || COALESCE(' ' || PE."Apellido_Materno", '') || ', ' || PE."Nombres" || '~' || PE."Numero_Documento"
                                   || '~' || S."Codigo" || '~' || COALESCE(S."Empresa_Visitante", ''), '|' ORDER BY PE."Apellido_Paterno", PE."Nombres")
                   FROM "CAF_Documento_Ingreso_Persona" L
                   JOIN "CAF_Solicitud_Persona" P ON P."ID_Solicitud_Persona" = L."ID_Solicitud_Persona"
                   JOIN "CAF_Persona_Externa" PE ON PE."ID_Persona_Externa" = P."ID_Persona_Externa"
                   JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = P."ID_Solicitud"
                  WHERE L."ID_Documento_Ingreso" = D."ID_Documento_Ingreso" AND L."Eliminado" = 'N') AS VARCHAR),
           CAST("ERP_CAF_FN_DOC_INGRESO_PUEDE_SUBIR"("HV_UsuarioID", D."ID_Catalogo_Sede") AS CHAR)
      FROM "CAF_Documento_Ingreso" D
     WHERE D."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede" AND D."Eliminado" = 'N' AND D."Fecha_Registro" BETWEEN lv_d AND lv_h
       AND (lv_t IS NULL
            OR D."Nombre_Archivo" ILIKE '%' || lv_t || '%'
            OR EXISTS (SELECT 1 FROM "CAF_Documento_Ingreso_Persona" L
                         JOIN "CAF_Solicitud_Persona" P ON P."ID_Solicitud_Persona" = L."ID_Solicitud_Persona"
                         JOIN "CAF_Persona_Externa" PE ON PE."ID_Persona_Externa" = P."ID_Persona_Externa"
                         JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = P."ID_Solicitud"
                        WHERE L."ID_Documento_Ingreso" = D."ID_Documento_Ingreso" AND L."Eliminado" = 'N'
                          AND (PE."Apellido_Paterno" || ' ' || COALESCE(PE."Apellido_Materno", '') || ' ' || PE."Nombres" || ' ' || PE."Nombres" || ' ' || PE."Apellido_Paterno" ILIKE '%' || lv_t || '%'
                               OR PE."Numero_Documento" ILIKE '%' || lv_t || '%' OR S."Codigo" ILIKE '%' || lv_t || '%' OR COALESCE(S."Empresa_Visitante", '') ILIKE '%' || lv_t || '%')))
     ORDER BY D."Fecha_Registro" DESC, D."CreateDate" DESC, D."ID_Documento_Ingreso" DESC
     LIMIT 200;
END;
$$;

-- Name: ERP_CAF_DOC_INGRESO_DE_SOLICITUD(bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_DOC_INGRESO_DE_SOLICITUD"("HV_UsuarioID" bigint, "HV_ID_Solicitud" bigint) RETURNS TABLE("ID_Documento_Ingreso" bigint, "Tipo" character varying, "Nombre_Archivo" character varying, "Extension" character varying, "Tamano_Bytes" bigint, "Fecha_Registro" date, "Subido_Por" character varying, "Personas" character varying)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE lv_sede BIGINT;
BEGIN
    -- V1.0 2026-11-22 (D-265): documentos vinculados a personas de ESTA solicitud (Personas = solo las de esta solicitud: «Apellidos, Nombres» separadas por «|»)
    SELECT S."ID_Catalogo_Sede" INTO lv_sede FROM "CAF_Solicitud" S WHERE S."ID_Solicitud" = "HV_ID_Solicitud" AND S."Eliminado" = 'N';
    IF lv_sede IS NULL OR "ERP_CAF_FN_DOC_INGRESO_PUEDE_VER"("HV_UsuarioID", lv_sede) <> 'Y' THEN RETURN; END IF;
    RETURN QUERY
    SELECT D."ID_Documento_Ingreso", CAST(D."Tipo" AS VARCHAR), CAST(D."Nombre_Archivo" AS VARCHAR), CAST(D."Extension" AS VARCHAR), D."Tamano_Bytes", D."Fecha_Registro",
           "ERP_CAF_FN_USUARIO_NOMBRE"(D."UsuarioID_Create"),
           CAST((SELECT STRING_AGG(PE."Apellido_Paterno" || COALESCE(' ' || PE."Apellido_Materno", '') || ', ' || PE."Nombres", '|' ORDER BY PE."Apellido_Paterno", PE."Nombres")
                   FROM "CAF_Documento_Ingreso_Persona" L
                   JOIN "CAF_Solicitud_Persona" P ON P."ID_Solicitud_Persona" = L."ID_Solicitud_Persona" AND P."ID_Solicitud" = "HV_ID_Solicitud"
                   JOIN "CAF_Persona_Externa" PE ON PE."ID_Persona_Externa" = P."ID_Persona_Externa"
                  WHERE L."ID_Documento_Ingreso" = D."ID_Documento_Ingreso" AND L."Eliminado" = 'N') AS VARCHAR)
      FROM "CAF_Documento_Ingreso" D
     WHERE D."Eliminado" = 'N'
       AND EXISTS (SELECT 1 FROM "CAF_Documento_Ingreso_Persona" L JOIN "CAF_Solicitud_Persona" P ON P."ID_Solicitud_Persona" = L."ID_Solicitud_Persona"
                    WHERE L."ID_Documento_Ingreso" = D."ID_Documento_Ingreso" AND L."Eliminado" = 'N' AND P."ID_Solicitud" = "HV_ID_Solicitud")
     ORDER BY D."Fecha_Registro" DESC, D."ID_Documento_Ingreso" DESC;
END;
$$;

-- Name: ERP_CAF_DOC_INGRESO_LISTAR(bigint, bigint, date); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_DOC_INGRESO_LISTAR"("HV_UsuarioID" bigint, "HV_ID_Catalogo_Sede" bigint, "HV_Fecha" date) RETURNS TABLE("ID_Documento_Ingreso" bigint, "Tipo" character varying, "Nombre_Archivo" character varying, "Extension" character varying, "Tamano_Bytes" bigint, "Fecha_Subida" timestamp without time zone, "Subido_Por" character varying, "Personas" character varying, "Puede_Modificar" character)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-11-22 (D-265): Personas = «idPersona~Apellidos, Nombres~Documento~SOL-xxxx~Empresa» separadas por «|»
    IF "ERP_CAF_FN_DOC_INGRESO_PUEDE_VER"("HV_UsuarioID", "HV_ID_Catalogo_Sede") <> 'Y' THEN RETURN; END IF;
    RETURN QUERY
    SELECT D."ID_Documento_Ingreso", CAST(D."Tipo" AS VARCHAR), CAST(D."Nombre_Archivo" AS VARCHAR), CAST(D."Extension" AS VARCHAR), D."Tamano_Bytes", D."CreateDate",
           "ERP_CAF_FN_USUARIO_NOMBRE"(D."UsuarioID_Create"),
           CAST((SELECT STRING_AGG(P."ID_Solicitud_Persona" || '~' || PE."Apellido_Paterno" || COALESCE(' ' || PE."Apellido_Materno", '') || ', ' || PE."Nombres" || '~' || PE."Numero_Documento"
                                   || '~' || S."Codigo" || '~' || COALESCE(S."Empresa_Visitante", ''), '|' ORDER BY PE."Apellido_Paterno", PE."Nombres")
                   FROM "CAF_Documento_Ingreso_Persona" L
                   JOIN "CAF_Solicitud_Persona" P ON P."ID_Solicitud_Persona" = L."ID_Solicitud_Persona"
                   JOIN "CAF_Persona_Externa" PE ON PE."ID_Persona_Externa" = P."ID_Persona_Externa"
                   JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = P."ID_Solicitud"
                  WHERE L."ID_Documento_Ingreso" = D."ID_Documento_Ingreso" AND L."Eliminado" = 'N') AS VARCHAR),
           CAST("ERP_CAF_FN_DOC_INGRESO_PUEDE_SUBIR"("HV_UsuarioID", D."ID_Catalogo_Sede") AS CHAR)
      FROM "CAF_Documento_Ingreso" D
     WHERE D."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede" AND D."Fecha_Registro" = "HV_Fecha" AND D."Eliminado" = 'N'
     ORDER BY D."CreateDate" DESC, D."ID_Documento_Ingreso" DESC;
END;
$$;

-- Name: ERP_CAF_DOC_INGRESO_OBTENER(bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_DOC_INGRESO_OBTENER"("HV_UsuarioID" bigint, "HV_ID_Documento_Ingreso" bigint) RETURNS TABLE("ID_Documento_Ingreso" bigint, "Nombre_Archivo" character varying, "Extension" character varying, "Tamano_Bytes" bigint, "Contenido" bytea, "Almacen" character varying, "Drive_Archivo_Id" character varying)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.1 2026-12-04 (D-288). V1.0 2026-11-22 (D-265): sin permiso, no devuelve nada (la descarga responde 404 sin revelar si existe)
    RETURN QUERY
    SELECT D."ID_Documento_Ingreso", CAST(D."Nombre_Archivo" AS VARCHAR), CAST(D."Extension" AS VARCHAR), D."Tamano_Bytes", D."Contenido",
           CAST(D."Almacen" AS VARCHAR), CAST(D."Drive_Archivo_Id" AS VARCHAR)
      FROM "CAF_Documento_Ingreso" D
     WHERE D."ID_Documento_Ingreso" = "HV_ID_Documento_Ingreso" AND D."Eliminado" = 'N'
       AND "ERP_CAF_FN_DOC_INGRESO_PUEDE_VER"("HV_UsuarioID", D."ID_Catalogo_Sede") = 'Y';
END;
$$;

-- Name: ERP_CAF_DOC_INGRESO_PERSONAS_ASIGNAR(bigint, character varying, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_DOC_INGRESO_PERSONAS_ASIGNAR"(IN "HV_ID_Documento_Ingreso" bigint, IN "HV_Personas" character varying, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_sede BIGINT; lv_fecha DATE; lv_err VARCHAR;
BEGIN
    -- V1.0 2026-11-22 (D-265): deja exactamente las personas indicadas (añade las nuevas y quita las que faltan); mínimo 1
    "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_DOC_INGRESO_PERSONAS_ASIGNAR';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" <= 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN; END IF;
        SELECT D."ID_Catalogo_Sede", D."Fecha_Registro" INTO lv_sede, lv_fecha FROM "CAF_Documento_Ingreso" D WHERE D."ID_Documento_Ingreso" = "HV_ID_Documento_Ingreso" AND D."Eliminado" = 'N';
        IF lv_sede IS NULL THEN "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El documento no existe.'; RETURN; END IF;
        IF "ERP_CAF_FN_DOC_INGRESO_PUEDE_SUBIR"("HV_UsuarioID", lv_sede) <> 'Y' THEN "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Solo Vigilancia puede modificar documentos de ingreso.'; RETURN; END IF;
        lv_err := "ERP_CAF_FN_DOC_INGRESO_PERSONAS_ERROR"(lv_sede, lv_fecha, "HV_Personas");
        IF lv_err IS NOT NULL THEN "HV_Codigo_Resp" := CASE WHEN lv_err LIKE 'Elija%' OR lv_err LIKE 'Un documento%' THEN 400 ELSE 409 END; "HV_Mensaje" := lv_err; RETURN; END IF;
        UPDATE "CAF_Documento_Ingreso_Persona" SET "Eliminado" = 'Y', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Documento_Ingreso" = "HV_ID_Documento_Ingreso" AND "Eliminado" = 'N'
           AND "ID_Solicitud_Persona" NOT IN (SELECT X.v::BIGINT FROM UNNEST(STRING_TO_ARRAY("HV_Personas", ',')) AS X(v));
        INSERT INTO "CAF_Documento_Ingreso_Persona" ("ID_Documento_Ingreso","ID_Solicitud_Persona","UsuarioID_Create")
        SELECT DISTINCT "HV_ID_Documento_Ingreso", X.v::BIGINT, "HV_UsuarioID" FROM UNNEST(STRING_TO_ARRAY("HV_Personas", ',')) AS X(v)
         WHERE NOT EXISTS (SELECT 1 FROM "CAF_Documento_Ingreso_Persona" L WHERE L."ID_Documento_Ingreso" = "HV_ID_Documento_Ingreso" AND L."ID_Solicitud_Persona" = X.v::BIGINT AND L."Eliminado" = 'N');
        "HV_Codigo_Resp" := 100; "HV_Mensaje" := 'Personas del documento actualizadas.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_DOC_INGRESO_PERSONAS_ASIGNAR';
    END;
END;
$$;

-- Name: ERP_CAF_DOC_INGRESO_PERSONAS_DIA(bigint, bigint, date, character varying, character); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_DOC_INGRESO_PERSONAS_DIA"("HV_UsuarioID" bigint, "HV_ID_Catalogo_Sede" bigint, "HV_Fecha" date, "HV_Texto" character varying, "HV_Solo_Con_Equipos" character) RETURNS TABLE("ID_Solicitud_Persona" bigint, "Nombre" character varying, "Documento" character varying, "Solicitud" character varying, "Empresa" character varying, "Trae_Equipos" character, "Trae_Herramientas" character, "Documentos" integer)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE lv_t VARCHAR := LOWER(TRIM(COALESCE("HV_Texto", '')));
BEGIN
    -- V1.0 2026-11-22 (D-265): personas que ingresaron ese día; texto = parte del nombre, del documento o del código de solicitud (autocompletar); máx. 50
    IF "ERP_CAF_FN_DOC_INGRESO_PUEDE_VER"("HV_UsuarioID", "HV_ID_Catalogo_Sede") <> 'Y' THEN RETURN; END IF;
    RETURN QUERY
    SELECT P."ID_Solicitud_Persona",
           CAST(PE."Apellido_Paterno" || COALESCE(' ' || PE."Apellido_Materno", '') || ', ' || PE."Nombres" AS VARCHAR), CAST(PE."Numero_Documento" AS VARCHAR),
           CAST(S."Codigo" AS VARCHAR), CAST(S."Empresa_Visitante" AS VARCHAR), CAST(P."Trae_Equipos" AS CHAR), CAST(P."Trae_Herramientas" AS CHAR),
           CAST((SELECT COUNT(*) FROM "CAF_Documento_Ingreso_Persona" L JOIN "CAF_Documento_Ingreso" D ON D."ID_Documento_Ingreso" = L."ID_Documento_Ingreso" AND D."Eliminado" = 'N'
                  WHERE L."ID_Solicitud_Persona" = P."ID_Solicitud_Persona" AND L."Eliminado" = 'N') AS INT)
      FROM "CAF_Solicitud_Persona" P
      JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = P."ID_Solicitud" AND S."Eliminado" = 'N'
      JOIN "CAF_Persona_Externa" PE ON PE."ID_Persona_Externa" = P."ID_Persona_Externa"
     WHERE P."Eliminado" = 'N' AND S."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede"
       AND P."Fecha_Hora_Ingreso" IS NOT NULL AND CAST(P."Fecha_Hora_Ingreso" AS DATE) = "HV_Fecha"
       AND ("HV_Solo_Con_Equipos" IS DISTINCT FROM 'Y' OR P."Trae_Equipos" = 'Y' OR P."Trae_Herramientas" = 'Y')
       AND (lv_t = '' OR LOWER(PE."Apellido_Paterno" || ' ' || COALESCE(PE."Apellido_Materno", '') || ' ' || PE."Nombres") LIKE '%' || lv_t || '%'
            OR LOWER(PE."Numero_Documento") LIKE '%' || lv_t || '%' OR LOWER(S."Codigo") LIKE '%' || lv_t || '%')
     ORDER BY PE."Apellido_Paterno", PE."Nombres", P."ID_Solicitud_Persona"
     LIMIT 50;
END;
$$;

-- Name: ERP_CAF_DOC_INGRESO_QUITAR(bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_DOC_INGRESO_QUITAR"(IN "HV_ID_Documento_Ingreso" bigint, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_sede BIGINT; lv_nom VARCHAR; lv_c INT; lv_m VARCHAR(250); r RECORD;
BEGIN
    -- V1.0 2026-11-22 (D-265)
    "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_DOC_INGRESO_QUITAR';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" <= 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN; END IF;
        SELECT D."ID_Catalogo_Sede", D."Nombre_Archivo" INTO lv_sede, lv_nom FROM "CAF_Documento_Ingreso" D WHERE D."ID_Documento_Ingreso" = "HV_ID_Documento_Ingreso" AND D."Eliminado" = 'N';
        IF lv_sede IS NULL THEN "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El documento no existe.'; RETURN; END IF;
        IF "ERP_CAF_FN_DOC_INGRESO_PUEDE_SUBIR"("HV_UsuarioID", lv_sede) <> 'Y' THEN "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Solo Vigilancia puede retirar documentos de ingreso.'; RETURN; END IF;
        FOR r IN SELECT DISTINCT P."ID_Solicitud" AS s FROM "CAF_Documento_Ingreso_Persona" L JOIN "CAF_Solicitud_Persona" P ON P."ID_Solicitud_Persona" = L."ID_Solicitud_Persona"
                  WHERE L."ID_Documento_Ingreso" = "HV_ID_Documento_Ingreso" AND L."Eliminado" = 'N' LOOP
            CALL "ERP_CAF_EVENTO_REGISTRAR"('SOLICITUD', r.s, r.s, 'ADJUNTO_QUITAR', 'Documento de ingreso (Vigilancia): ' || lv_nom, "HV_UsuarioID", lv_c, lv_m);
            IF lv_c <> 100 THEN RAISE EXCEPTION 'evento: %', lv_m; END IF;
        END LOOP;
        UPDATE "CAF_Documento_Ingreso_Persona" SET "Eliminado" = 'Y', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Documento_Ingreso" = "HV_ID_Documento_Ingreso" AND "Eliminado" = 'N';
        UPDATE "CAF_Documento_Ingreso" SET "Eliminado" = 'Y', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP WHERE "ID_Documento_Ingreso" = "HV_ID_Documento_Ingreso";
        "HV_Codigo_Resp" := 100; "HV_Mensaje" := 'Documento retirado.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_DOC_INGRESO_QUITAR';
    END;
END;
$$;

-- Name: ERP_CAF_DOC_INGRESO_RESUMEN(bigint, bigint, date); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_DOC_INGRESO_RESUMEN"("HV_UsuarioID" bigint, "HV_ID_Catalogo_Sede" bigint, "HV_Fecha" date) RETURNS TABLE("Ingresaron" integer, "Con_Equipos" integer, "Sin_Documento" integer, "Documentos" integer, "Obligatorio" character, "Max_MB" integer, "Puede_Subir" character)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-11-22 (D-265): Sin_Documento = personas que traen equipos o herramientas y no tienen ningún documento ese día
    IF "ERP_CAF_FN_DOC_INGRESO_PUEDE_VER"("HV_UsuarioID", "HV_ID_Catalogo_Sede") <> 'Y' THEN RETURN; END IF;
    RETURN QUERY
    SELECT CAST(COUNT(*) AS INT),
           CAST(COUNT(*) FILTER (WHERE P."Trae_Equipos" = 'Y' OR P."Trae_Herramientas" = 'Y') AS INT),
           CAST(COUNT(*) FILTER (WHERE (P."Trae_Equipos" = 'Y' OR P."Trae_Herramientas" = 'Y')
                 AND NOT EXISTS (SELECT 1 FROM "CAF_Documento_Ingreso_Persona" L JOIN "CAF_Documento_Ingreso" D ON D."ID_Documento_Ingreso" = L."ID_Documento_Ingreso" AND D."Eliminado" = 'N'
                                  WHERE L."ID_Solicitud_Persona" = P."ID_Solicitud_Persona" AND L."Eliminado" = 'N')) AS INT),
           CAST((SELECT COUNT(*) FROM "CAF_Documento_Ingreso" D WHERE D."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede" AND D."Fecha_Registro" = "HV_Fecha" AND D."Eliminado" = 'N') AS INT),
           CAST(CASE WHEN COALESCE("ERP_CAF_PARAMETRO_VALOR"('DOCUMENTO_INGRESO_OBLIGATORIO'), 'N') = 'Y' THEN 'Y' ELSE 'N' END AS CHAR),
           CAST(COALESCE(NULLIF("ERP_CAF_PARAMETRO_VALOR"('DOCUMENTO_INGRESO_MAX_MB'), '')::INT, 10) AS INT),
           CAST("ERP_CAF_FN_DOC_INGRESO_PUEDE_SUBIR"("HV_UsuarioID", "HV_ID_Catalogo_Sede") AS CHAR)
      FROM "CAF_Solicitud_Persona" P
      JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = P."ID_Solicitud" AND S."Eliminado" = 'N'
     WHERE P."Eliminado" = 'N' AND S."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede"
       AND P."Fecha_Hora_Ingreso" IS NOT NULL AND CAST(P."Fecha_Hora_Ingreso" AS DATE) = "HV_Fecha";
END;
$$;

-- Name: ERP_CAF_EVENTO_REGISTRAR(character varying, bigint, bigint, character varying, character varying, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_EVENTO_REGISTRAR"(IN "HV_Entidad" character varying, IN "HV_ID_Entidad" bigint, IN "HV_ID_Solicitud" bigint, IN "HV_Accion" character varying, IN "HV_Detalle" character varying, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_matriz VARCHAR(2000) := '|SOLICITUD:CREAR|SOLICITUD:EDITAR|SOLICITUD:CANCELAR|SOLICITUD:VENCER|SOLICITUD:CORREO_REENVIAR|SOLICITUD:ADJUNTO_AGREGAR|SOLICITUD:ADJUNTO_QUITAR'
        || '|SOLICITUD_PERSONA:AGREGAR|SOLICITUD_PERSONA:AGREGAR_APROBADA|SOLICITUD_PERSONA:RETIRAR'
        || '|SOLICITUD_PERSONA:AGREGAR_EMERGENCIA|SOLICITUD_PERSONA:RETIRAR_EMERGENCIA'
        || '|SOLICITUD_PERSONA:CORREGIR_EMERGENCIA|SOLICITUD:RECHAZAR_EMERGENCIA|SOLICITUD:EXTENDER_DIAS|SOLICITUD_PERSONA:CIERRE_FORZADO|SOLICITUD:SALIDA_ANTICIPADA'
        || '|SOLICITUD_PERSONA:CORREGIR|SOLICITUD_PERSONA:REENVIAR|SOLICITUD_PERSONA:NO_SE_PRESENTO'
        || '|SOLICITUD_DECISION:APROBAR|SOLICITUD_DECISION:OBSERVAR|SOLICITUD_DECISION:RECHAZAR'
        || '|REGISTRO_ACCESO:INGRESO|REGISTRO_ACCESO:SALIDA|REGISTRO_ACCESO:DENEGAR'
        || '|DESVIACION:REGISTRAR|DESVIACION:CONFORMIDAD'
        || '|INCIDENCIA:REGISTRAR|INCIDENCIA:CONFIRMAR|INCIDENCIA:DESESTIMAR'
        || '|PERSONA_EXTERNA:CREAR|PERSONA_EXTERNA:CORREGIR_DATOS|';
BEGIN
    -- V1.0 2026-10-16
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_EVENTO_REGISTRAR';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        IF "HV_ID_Entidad" IS NULL THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Falta el identificador de la entidad.'; RETURN;
        END IF;
        IF POSITION('|' || UPPER(TRIM(COALESCE("HV_Entidad",''))) || ':' || UPPER(TRIM(COALESCE("HV_Accion",''))) || '|' IN lv_matriz) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La combinación de entidad y acción no está permitida en la bitácora.'; RETURN;
        END IF;

        INSERT INTO "CAF_Evento" ("Entidad","ID_Entidad","ID_Solicitud","Accion","Detalle","UsuarioID","UsuarioID_Create")
        VALUES (UPPER(TRIM("HV_Entidad")), "HV_ID_Entidad", "HV_ID_Solicitud", UPPER(TRIM("HV_Accion")),
                LEFT("HV_Detalle", 2000), "HV_UsuarioID", "HV_UsuarioID");

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Evento registrado.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_EVENTO_REGISTRAR';
    END;
END;
$$;

-- Name: ERP_CAF_FN_ADJUNTO_VISIBLE(bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_ADJUNTO_VISIBLE"("HV_ID_Usuario" bigint, "HV_ID_Solicitud" bigint) RETURNS character
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_n    INT := 0;
    lv_sede BIGINT;
    lv_est  VARCHAR(20);
BEGIN
    -- V1.0 2026-10-29
    IF "HV_ID_Usuario" IS NULL OR "HV_ID_Usuario" <= 0 THEN RETURN 'N'; END IF;
    IF "ERP_CAF_FN_SOLICITUD_VISIBLE"("HV_ID_Usuario", "HV_ID_Solicitud") = 'Y' THEN RETURN 'Y'; END IF;
    SELECT COUNT(*), MAX("ID_Catalogo_Sede"), MAX("Estado") INTO lv_n, lv_sede, lv_est
      FROM "CAF_Solicitud" WHERE "ID_Solicitud" = "HV_ID_Solicitud" AND "Eliminado" = 'N';
    IF lv_n = 0 OR lv_est = 'CANCELADA' THEN RETURN 'N'; END IF;
    IF "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_ID_Usuario", 'LIC_CAF_PORTERIA_VER', lv_sede) = 'Y'
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_ID_Usuario", 'LIC_CAF_PORTERIA_REGISTRAR', lv_sede) = 'Y' THEN
        SELECT COUNT(*) INTO lv_n FROM "CAF_Solicitud_Persona" P
         WHERE P."ID_Solicitud" = "HV_ID_Solicitud" AND P."Eliminado" = 'N' AND P."Aprobacion" = 'APROBADA';
        IF lv_n > 0 THEN RETURN 'Y'; END IF;
    END IF;
    RETURN 'N';
END;
$$;

-- Name: ERP_CAF_FN_ARCHIVO_ADMIN(bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_ARCHIVO_ADMIN"("HV_UsuarioID" bigint) RETURNS character
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_n INT := 0;
BEGIN
    -- V1.0 2026-12-04 (D-288): el usuario 0 es el proceso del sistema
    IF "HV_UsuarioID" IS NOT NULL AND "HV_UsuarioID" = 0 THEN RETURN 'Y'; END IF;
    IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN RETURN 'N'; END IF;
    SELECT COUNT(*) INTO lv_n
      FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" UL
      JOIN "CAF_GOVERNANCE"."Usuario" U           ON U."UsuarioID" = UL."UsuarioID" AND U."Eliminado" = 'N' AND U."Activo" = 'S'
      JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" L ON L."ID_Rol" = UL."ID_Rol" AND L."Eliminado" = 'N'
      JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" LP ON LP."ID_Rol" = L."ID_Rol" AND LP."Eliminado" = 'N'
      JOIN "CAF_GOVERNANCE"."Catalogo_Licencia" P  ON P."ID_Licencia" = LP."ID_Licencia" AND P."Eliminado" = 'N' AND 1=1
     WHERE UL."UsuarioID" = "HV_UsuarioID" AND UL."Eliminado" = 'N' AND P."Codigo" = 'LIC_CAF_ADMIN_CATALOGOS';
    RETURN CASE WHEN lv_n > 0 THEN 'Y' ELSE 'N' END;
END;
$$;

-- Name: ERP_CAF_FN_COPIAS_VALIDAS(character varying); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_COPIAS_VALIDAS"("HV_Copias" character varying) RETURNS character
    LANGUAGE plpgsql IMMUTABLE
    AS $_$
DECLARE
    lv_x VARCHAR(2100);
BEGIN
    -- V1.0 2026-10-16
    lv_x := REPLACE(REPLACE(COALESCE("HV_Copias", ''), ' ', ''), ';', ',');
    IF LENGTH(lv_x) = 0 THEN RETURN 'Y'; END IF;
    IF LENGTH(lv_x) > 2000 THEN RETURN 'N'; END IF;
    IF lv_x ~ '^[^@,]+@[^@,.]+(\.[^@,.]+)+(,[^@,]+@[^@,.]+(\.[^@,.]+)+)*$' THEN RETURN 'Y'; END IF;
    RETURN 'N';
END;
$_$;

-- Name: ERP_CAF_FN_COPIA_CORREO(bigint, character, character, character, character); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_COPIA_CORREO"("HV_ID_Solicitud" bigint, "HV_Solicitante" character, "HV_Aprobadores" character, "HV_Porteria" character, "HV_Copias" character) RETURNS character varying
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_res VARCHAR(4000) := NULL;
    lv_x   VARCHAR(2000);
    lv_c   INT;
    lv_m   VARCHAR(250);
BEGIN
    IF "HV_Solicitante" = 'Y' THEN
        CALL "ERP_CAF_SOLICITUD_DESTINATARIOS"("HV_ID_Solicitud", 'SOLICITANTE', NULL, lv_x, lv_c, lv_m);
        IF lv_x IS NOT NULL THEN lv_res := CASE WHEN lv_res IS NULL THEN lv_x ELSE lv_res || '; ' || lv_x END; END IF;
    END IF;
    IF "HV_Aprobadores" = 'Y' THEN
        CALL "ERP_CAF_SOLICITUD_DESTINATARIOS"("HV_ID_Solicitud", 'APROBADORES', NULL, lv_x, lv_c, lv_m);
        IF lv_x IS NOT NULL THEN lv_res := CASE WHEN lv_res IS NULL THEN lv_x ELSE lv_res || '; ' || lv_x END; END IF;
    END IF;
    IF "HV_Porteria" = 'Y' THEN
        CALL "ERP_CAF_SOLICITUD_DESTINATARIOS"("HV_ID_Solicitud", 'PORTERIA', NULL, lv_x, lv_c, lv_m);
        IF lv_x IS NOT NULL THEN lv_res := CASE WHEN lv_res IS NULL THEN lv_x ELSE lv_res || '; ' || lv_x END; END IF;
    END IF;
    IF "HV_Copias" = 'Y' THEN
        CALL "ERP_CAF_SOLICITUD_DESTINATARIOS"("HV_ID_Solicitud", 'COPIAS', NULL, lv_x, lv_c, lv_m);
        IF lv_x IS NOT NULL THEN lv_res := CASE WHEN lv_res IS NULL THEN lv_x ELSE lv_res || '; ' || lv_x END; END IF;
    END IF;
    RETURN NULLIF(LEFT(lv_res, 2000), '');
END;
$$;

-- Name: ERP_CAF_FN_DOC_INGRESO_PERSONAS_ERROR(bigint, date, character varying); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_DOC_INGRESO_PERSONAS_ERROR"("HV_ID_Catalogo_Sede" bigint, "HV_Fecha" date, "HV_IDs" character varying) RETURNS character varying
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $_$
DECLARE
    lv_n INT; lv_ok INT;
BEGIN
    -- V1.0 2026-11-22 (D-265)
    IF COALESCE("HV_IDs", '') !~ '^[0-9]+(,[0-9]+)*$' THEN RETURN 'Elija al menos una persona.'; END IF;
    SELECT COUNT(DISTINCT X.v::BIGINT) INTO lv_n FROM UNNEST(STRING_TO_ARRAY("HV_IDs", ',')) AS X(v);
    IF lv_n > 100 THEN RETURN 'Un documento admite como máximo 100 personas.'; END IF;
    SELECT COUNT(DISTINCT P."ID_Solicitud_Persona") INTO lv_ok
      FROM "CAF_Solicitud_Persona" P JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = P."ID_Solicitud" AND S."Eliminado" = 'N'
     WHERE P."ID_Solicitud_Persona" IN (SELECT X.v::BIGINT FROM UNNEST(STRING_TO_ARRAY("HV_IDs", ',')) AS X(v))
       AND P."Eliminado" = 'N' AND S."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede"
       AND P."Fecha_Hora_Ingreso" IS NOT NULL AND CAST(P."Fecha_Hora_Ingreso" AS DATE) = "HV_Fecha";
    IF lv_ok <> lv_n THEN RETURN 'Alguna persona no ingresó ese día en esta sede.'; END IF;
    RETURN NULL;
END;
$_$;

-- Name: ERP_CAF_FN_DOC_INGRESO_PUEDE_SUBIR(bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_DOC_INGRESO_PUEDE_SUBIR"("HV_UsuarioID" bigint, "HV_ID_Catalogo_Sede" bigint) RETURNS character
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
BEGIN
    -- V1.0 2026-11-22 (D-265)
    IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" <= 0 THEN RETURN 'N'; END IF;
    RETURN CASE WHEN "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_PORTERIA_REGISTRAR', "HV_ID_Catalogo_Sede") = 'Y' THEN 'Y' ELSE 'N' END;
END;
$$;

-- Name: ERP_CAF_FN_DOC_INGRESO_PUEDE_VER(bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_DOC_INGRESO_PUEDE_VER"("HV_UsuarioID" bigint, "HV_ID_Catalogo_Sede" bigint) RETURNS character
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
BEGIN
    -- V1.2 2026-11-24 (D-272): consulta quien tiene la licencia aparte LIC_CAF_DOC_INGRESO_CONSULTAR; Almacén y la aprobación de solicitudes ya no dan acceso. V1.1 (D-270): consultaba el Coordinador aprobador. V1.0 (D-265): Vigilancia sube; Almacén y quien tiene el historial de Almacén solo consultan. PORTERIA_VER no basta: lo tiene también Coordinación
    IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" <= 0 THEN RETURN 'N'; END IF;
    RETURN CASE WHEN "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_PORTERIA_REGISTRAR', "HV_ID_Catalogo_Sede") = 'Y'
                  OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_DOC_INGRESO_CONSULTAR', "HV_ID_Catalogo_Sede") = 'Y' THEN 'Y' ELSE 'N' END;
END;
$$;

-- Name: ERP_CAF_FN_ES_FRANJA(bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_ES_FRANJA"("HV_ID_Solicitud" bigint) RETURNS character
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_n INT := 0;
BEGIN
    -- V1.0 2026-11-09 (D-227)
    SELECT COUNT(*) INTO lv_n FROM "CAF_Solicitud_Dia" D WHERE D."ID_Solicitud" = "HV_ID_Solicitud" AND D."Eliminado" = 'N';
    RETURN CASE WHEN lv_n > 0 THEN 'Y' ELSE 'N' END;
END;
$$;

-- Name: ERP_CAF_FN_ES_SOLICITANTE(bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_ES_SOLICITANTE"("HV_UsuarioID" bigint, "HV_ID_Catalogo_Sede" bigint) RETURNS character
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
BEGIN
    -- V2.0 mudanza: solo la licencia de solicitante propio
    RETURN "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_SOLICITUD_PROPIA', "HV_ID_Catalogo_Sede");
END;
$$;

-- Name: ERP_CAF_FN_ETIQUETA_DOCUMENTO(bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_ETIQUETA_DOCUMENTO"("HV_ID_Tipo_Documento" bigint) RETURNS character varying
    LANGUAGE sql STABLE
    AS $$
    SELECT CAST(COALESCE(R."Etiqueta", T."Codigo") AS VARCHAR)
      FROM "CAF_GOVERNANCE"."Catalogo_Tipo_Documento" T
      LEFT JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Tipo_Documento_Regla" R ON R."ID_Tipo_Documento" = T."ID_Tipo_Documento"
     WHERE T."ID_Tipo_Documento" = "HV_ID_Tipo_Documento";
$$;

-- Name: ERP_CAF_FN_FRANJA_ESTADO(bigint, timestamp without time zone); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_FRANJA_ESTADO"("HV_ID_Solicitud" bigint, "HV_Momento" timestamp without time zone) RETURNS character varying
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_n INT := 0;
    lv_h INT := 0;
BEGIN
    -- V1.0 2026-11-09 (D-227)
    IF "ERP_CAF_FN_ES_FRANJA"("HV_ID_Solicitud") <> 'Y' THEN RETURN 'NA'; END IF;
    SELECT COUNT(*) INTO lv_n FROM "CAF_Solicitud_Dia" D
     WHERE D."ID_Solicitud" = "HV_ID_Solicitud" AND D."Eliminado" = 'N' AND D."Fecha" = CAST("HV_Momento" AS DATE);
    RETURN CASE WHEN lv_n > 0 THEN 'DENTRO' ELSE 'FUERA' END;
END;
$$;

-- Name: ERP_CAF_FN_FRANJA_FIN(bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_FRANJA_FIN"("HV_ID_Solicitud" bigint) RETURNS date
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_f DATE;
BEGIN
    SELECT MAX(D."Fecha") INTO lv_f FROM "CAF_Solicitud_Dia" D WHERE D."ID_Solicitud" = "HV_ID_Solicitud" AND D."Eliminado" = 'N';
    RETURN lv_f;
END;
$$;

-- Name: ERP_CAF_FN_ITEM_ASIGNAR_FILA(bigint, bigint, bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_ITEM_ASIGNAR_FILA"("HV_Item" bigint, "HV_Tipo" bigint, "HV_Subtipo" bigint, "HV_UsuarioID" bigint) RETURNS integer
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_fila BIGINT;
BEGIN
    SELECT MAX("ID_Tipo_Acceso_Item_Checklist") INTO lv_fila FROM "Tipo_Acceso_Item_Checklist"
     WHERE "ID_Catalogo_Tipo_Acceso" = "HV_Tipo" AND "ID_Catalogo_Item_Checklist" = "HV_Item" AND COALESCE("ID_Tipo_Acceso_Subtipo", 0) = COALESCE("HV_Subtipo", 0);
    IF lv_fila IS NULL THEN
        INSERT INTO "Tipo_Acceso_Item_Checklist" ("ID_Catalogo_Tipo_Acceso","ID_Catalogo_Item_Checklist","ID_Tipo_Acceso_Subtipo","UsuarioID_Create")
        VALUES ("HV_Tipo", "HV_Item", "HV_Subtipo", "HV_UsuarioID");
    ELSE
        UPDATE "Tipo_Acceso_Item_Checklist" SET "Eliminado" = 'N', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Tipo_Acceso_Item_Checklist" = lv_fila AND "Eliminado" = 'Y';
    END IF;
    RETURN 1;
END;
$$;

-- Name: ERP_CAF_FN_NORMALIZAR(character varying); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_NORMALIZAR"("HV_Texto" character varying) RETURNS character varying
    LANGUAGE plpgsql IMMUTABLE
    AS $$
BEGIN
    -- V1.0 2026-10-17
    RETURN LOWER(TRANSLATE(COALESCE("HV_Texto", ''), 'ÁÉÍÓÚÜÑáéíóúüñ', 'AEIOUUNaeiouun'));
END;
$$;

-- Name: ERP_CAF_FN_PERMISO_TIPO(bigint, character varying, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_PERMISO_TIPO"("HV_UsuarioID" bigint, "HV_Tipo_Codigo" character varying, "HV_ID_Catalogo_Sede" bigint) RETURNS character
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
BEGIN
    -- V2.0 mudanza: todos los tipos de ingreso de personas se piden con la misma licencia
    RETURN "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_SOLICITUD_PROPIA', "HV_ID_Catalogo_Sede");
END;
$$;

-- Name: ERP_CAF_FN_PERSONAS_RESUMEN(bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_PERSONAS_RESUMEN"("HV_ID_Solicitud" bigint) RETURNS character varying
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_r VARCHAR(2000);
BEGIN
    -- V1.0 2026-11-11
    SELECT CAST(LEFT(STRING_AGG(PE."Apellido_Paterno" || COALESCE(' ' || PE."Apellido_Materno", '') || ', ' || PE."Nombres"
                                || ' · ' || COALESCE("TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_ETIQUETA_DOCUMENTO"(TD."ID_Tipo_Documento"), 'Doc') || ' ' || PE."Numero_Documento",
                                ' | ' ORDER BY P."ID_Solicitud_Persona"), 2000) AS VARCHAR)
      INTO lv_r
      FROM "CAF_Solicitud_Persona" P
      JOIN "CAF_Persona_Externa" PE ON PE."ID_Persona_Externa" = P."ID_Persona_Externa"
      LEFT JOIN "CAF_GOVERNANCE"."Catalogo_Tipo_Documento" TD ON TD."ID_Tipo_Documento" = PE."ID_Tipo_Documento"
     WHERE P."ID_Solicitud" = "HV_ID_Solicitud" AND P."Eliminado" = 'N' AND P."Aprobacion" <> 'RETIRADA';
    RETURN lv_r;
END;
$$;

-- Name: ERP_CAF_FN_PLACA_NORMALIZAR(character varying); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_PLACA_NORMALIZAR"("HV_Placa" character varying) RETURNS character varying
    LANGUAGE plpgsql IMMUTABLE
    AS $$
BEGIN
    -- V1.0 2026-10-29
    RETURN NULLIF(UPPER(REPLACE(REPLACE(TRIM(COALESCE("HV_Placa", '')), ' ', ''), '-', '')), '');
END;
$$;

-- Name: ERP_CAF_FN_PORTERIA_PERMISO(bigint, bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_PORTERIA_PERMISO"("HV_UsuarioID" bigint, "HV_ID_Solicitud_Persona" bigint, "HV_ID_Catalogo_Sede" bigint) RETURNS character
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
BEGIN
    -- V2.0 mudanza: registra Vigilancia con la licencia de portería
    RETURN "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_PORTERIA_REGISTRAR', "HV_ID_Catalogo_Sede");
END;
$$;

-- Name: ERP_CAF_FN_SOLICITUD_CORREO_ESTADO(bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_SOLICITUD_CORREO_ESTADO"("HV_ID_Solicitud" bigint) RETURNS character varying
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    r VARCHAR;
BEGIN
    -- V1.0 2026-11-19
    SELECT CAST(C."Estado" || ':' || CASE WHEN C."Tipo" = 'SOLICITUD_REENVIO' THEN 'M' ELSE 'A' END AS VARCHAR) INTO r
      FROM "CAF_Correo_Pendiente" C
     WHERE C."ID_Solicitud" = "HV_ID_Solicitud" AND C."Eliminado" = 'N'
     ORDER BY C."CreateDate" DESC, C."ID_Correo_Pendiente" DESC
     LIMIT 1;
    RETURN r;
END;
$$;

-- Name: ERP_CAF_FN_SOLICITUD_DIAS_ATRASO(bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_SOLICITUD_DIAS_ATRASO"("HV_ID_Solicitud" bigint) RETURNS integer
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_corte VARCHAR := COALESCE("ERP_CAF_PARAMETRO_VALOR"('SOLICITUD_HORA_CORTE_VENCIMIENTO'), '00:00');
    lv_dia   DATE     := CAST(CAST(CURRENT_TIMESTAMP AS TIMESTAMP) - CAST(lv_corte AS INTERVAL) AS DATE);
    lv_fin   DATE;
BEGIN
    -- V1.0 2026-11-19 (D-251)
    lv_fin := "ERP_CAF_FN_SOLICITUD_FIN_DIA"("HV_ID_Solicitud");
    IF lv_fin IS NULL THEN RETURN 0; END IF;
    RETURN GREATEST(0, CAST(lv_dia - lv_fin AS INT));
END;
$$;

-- Name: ERP_CAF_FN_SOLICITUD_FIN_DIA(bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_SOLICITUD_FIN_DIA"("HV_ID_Solicitud" bigint) RETURNS date
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_f DATE;
BEGIN
    -- V1.0 2026-11-19 (D-251)
    SELECT COALESCE((SELECT MAX(D."Fecha") FROM "CAF_Solicitud_Dia" D WHERE D."ID_Solicitud" = S."ID_Solicitud" AND D."Eliminado" = 'N'),
                    CAST(S."Fecha_Hora_Prevista" AS DATE))
      INTO lv_f FROM "CAF_Solicitud" S WHERE S."ID_Solicitud" = "HV_ID_Solicitud";
    RETURN lv_f;
END;
$$;

-- Name: ERP_CAF_FN_SOLICITUD_FRANJA_SIN_APROBAR(bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_SOLICITUD_FRANJA_SIN_APROBAR"("HV_ID_Solicitud" bigint) RETURNS integer
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_est VARCHAR(20);
    lv_ini DATE;
    lv_n   INT := 0;
BEGIN
    -- V1.0 2026-11-19 (D-251)
    SELECT S."Estado" INTO lv_est FROM "CAF_Solicitud" S WHERE S."ID_Solicitud" = "HV_ID_Solicitud" AND S."Eliminado" = 'N';
    IF lv_est IS NULL OR lv_est NOT IN ('PENDIENTE','OBSERVADA') THEN RETURN 0; END IF;
    SELECT MIN(D."Fecha"), COUNT(*) INTO lv_ini, lv_n FROM "CAF_Solicitud_Dia" D WHERE D."ID_Solicitud" = "HV_ID_Solicitud" AND D."Eliminado" = 'N';
    IF lv_n < 2 OR lv_ini IS NULL OR lv_ini >= CURRENT_DATE THEN RETURN 0; END IF;
    IF "ERP_CAF_FN_SOLICITUD_FUERA_DE_PLAZO"("HV_ID_Solicitud") = 'Y' THEN RETURN 0; END IF;
    RETURN CAST(CURRENT_DATE - lv_ini AS INT);
END;
$$;

-- Name: ERP_CAF_FN_SOLICITUD_FT_VISIBLE(bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_SOLICITUD_FT_VISIBLE"("HV_UsuarioID" bigint, "HV_ID_Solicitud" bigint) RETURNS character
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_sede BIGINT;
    lv_tipo BIGINT;
    lv_n    INT := 0;
BEGIN
    -- V1.0 2026-11-19 (D-251)
    SELECT S."ID_Catalogo_Sede", S."ID_Catalogo_Tipo_Acceso" INTO lv_sede, lv_tipo
      FROM "CAF_Solicitud" S WHERE S."ID_Solicitud" = "HV_ID_Solicitud" AND S."Eliminado" = 'N';
    IF lv_sede IS NULL THEN RETURN 'N'; END IF;
    IF "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_SOLICITUD_VER_TODAS', lv_sede) = 'Y' THEN RETURN 'Y'; END IF;
    IF "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_SOLICITUD_APROBAR', lv_sede) <> 'Y' THEN RETURN 'N'; END IF;
    SELECT COUNT(*) INTO lv_n FROM "Tipo_Acceso_Paso_Aprobacion" PA
     WHERE PA."ID_Catalogo_Tipo_Acceso" = lv_tipo AND PA."Eliminado" = 'N' AND PA."Activo" = 'Y' AND PA."ID_Rol" IS NOT NULL
       AND "ERP_CAF_FN_USUARIO_TIENE_ROL"("HV_UsuarioID", PA."ID_Rol", lv_sede) = 'Y';
    RETURN CASE WHEN lv_n > 0 THEN 'Y' ELSE 'N' END;
END;
$$;

-- Name: ERP_CAF_FN_SOLICITUD_FUERA_DE_PLAZO(bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_SOLICITUD_FUERA_DE_PLAZO"("HV_ID_Solicitud" bigint) RETURNS character
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $_$
DECLARE
    lv_corte VARCHAR := COALESCE("ERP_CAF_PARAMETRO_VALOR"('SOLICITUD_HORA_CORTE_VENCIMIENTO'), '00:00');
    lv_horas INT      := CASE WHEN COALESCE("ERP_CAF_PARAMETRO_VALOR"('SOLICITUD_HORAS_ANTICIPACION_APROBAR'), '0') ~ '^[0-9]{1,3}$'
                               THEN CAST("ERP_CAF_PARAMETRO_VALOR"('SOLICITUD_HORAS_ANTICIPACION_APROBAR') AS INT) ELSE 0 END;
    lv_dia   DATE     := CAST(CAST(CURRENT_TIMESTAMP AS TIMESTAMP) - CAST(lv_corte AS INTERVAL) AS DATE);
    lv_fin   DATE;
    lv_ini   TIMESTAMP;
BEGIN
    -- V1.0 2026-11-19 (D-251)
    SELECT S."Fecha_Hora_Prevista" INTO lv_ini FROM "CAF_Solicitud" S WHERE S."ID_Solicitud" = "HV_ID_Solicitud";
    IF lv_ini IS NULL THEN RETURN 'N'; END IF;
    lv_fin := "ERP_CAF_FN_SOLICITUD_FIN_DIA"("HV_ID_Solicitud");
    IF lv_fin < lv_dia THEN RETURN 'Y'; END IF;
    IF lv_horas > 0 AND CAST(CURRENT_TIMESTAMP AS TIMESTAMP) > lv_ini - CAST(lv_horas || ' hours' AS INTERVAL) THEN RETURN 'Y'; END IF;
    RETURN 'N';
END;
$_$;

-- Name: ERP_CAF_FN_SOLICITUD_VISIBLE(bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_SOLICITUD_VISIBLE"("HV_ID_Usuario" bigint, "HV_ID_Solicitud" bigint) RETURNS character
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_n     INT := 0;
    lv_sede  BIGINT;
    lv_tipo  BIGINT;
    lv_owner BIGINT;
BEGIN
    -- V1.0 2026-10-17
    SELECT COUNT(*), MAX("ID_Catalogo_Sede"), MAX("ID_Catalogo_Tipo_Acceso"), MAX("ID_Usuario_Solicitante")
      INTO lv_n, lv_sede, lv_tipo, lv_owner
      FROM "CAF_Solicitud" WHERE "ID_Solicitud" = "HV_ID_Solicitud" AND "Eliminado" = 'N';
    IF lv_n = 0 OR "HV_ID_Usuario" IS NULL THEN RETURN 'N'; END IF;

    IF lv_owner = "HV_ID_Usuario"
       AND "ERP_CAF_FN_ES_SOLICITANTE"("HV_ID_Usuario", lv_sede) = 'Y' THEN
        RETURN 'Y';
    END IF;
    IF "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_ID_Usuario", 'LIC_CAF_SOLICITUD_VER_TODAS', lv_sede) = 'Y' THEN
        RETURN 'Y';
    END IF;
    IF "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_ID_Usuario", 'LIC_CAF_SOLICITUD_APROBAR', lv_sede) = 'Y' THEN
        SELECT COUNT(*) INTO lv_n FROM "Tipo_Acceso_Paso_Aprobacion" S
         WHERE S."ID_Catalogo_Tipo_Acceso" = lv_tipo AND S."Eliminado" = 'N' AND S."Activo" = 'Y'
           AND S."ID_Rol" IS NOT NULL
           AND "ERP_CAF_FN_USUARIO_TIENE_ROL"("HV_ID_Usuario", S."ID_Rol", lv_sede) = 'Y';
        IF lv_n > 0 THEN RETURN 'Y'; END IF;
    END IF;
    RETURN 'N';
END;
$$;

-- Name: ERP_CAF_FN_SUBTIPO_PERSONA(bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_SUBTIPO_PERSONA"("HV_ID_Solicitud_Persona" bigint) RETURNS bigint
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_sub  BIGINT;
    lv_tipo BIGINT;
BEGIN
    SELECT P."ID_Tipo_Acceso_Subtipo", S."ID_Catalogo_Tipo_Acceso" INTO lv_sub, lv_tipo
      FROM "CAF_Solicitud_Persona" P JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = P."ID_Solicitud"
     WHERE P."ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona";
    IF lv_sub IS NULL AND lv_tipo IS NOT NULL THEN
        SELECT X."ID_Tipo_Acceso_Subtipo" INTO lv_sub FROM "Tipo_Acceso_Subtipo" X
         WHERE X."ID_Catalogo_Tipo_Acceso" = lv_tipo AND X."Es_Predeterminado" = 'Y' AND X."Eliminado" = 'N';
    END IF;
    RETURN lv_sub;
END;
$$;

-- Name: ERP_CAF_FN_TIPO_INGRESO_VALIDAR(character varying, bigint, character, character varying, character varying, character varying, character varying, character varying); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_TIPO_INGRESO_VALIDAR"("HV_Tipo_Codigo" character varying, "HV_ID_Catalogo_Sede" bigint, "HV_Requiere_Cochera" character, "HV_Placa_Vehiculo" character varying, "HV_Area_Detalle" character varying, "HV_Contacto_Nombre" character varying, "HV_Contacto_Telefonos" character varying, "HV_Contacto_Correos" character varying) RETURNS character varying
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $_$
DECLARE
    lv_n      INT := 0;
    lv_aplica CHAR(1);
    lv_coch   CHAR(1);
    lv_placa  VARCHAR(15);
BEGIN
    -- V1.0 2026-10-29
    SELECT COUNT(*), MAX("Aplica_Cochera") INTO lv_n, lv_aplica
      FROM "CAF_GOVERNANCE"."Catalogo_Sede"
     WHERE "ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede" AND "Eliminado" = 'N' AND "Activo" = 'Y';
    IF lv_n = 0 THEN RETURN 'La sede no existe o está inactiva.'; END IF;

    lv_coch  := COALESCE(NULLIF(UPPER(TRIM("HV_Requiere_Cochera")), ''), 'N');
    lv_placa := "ERP_CAF_FN_PLACA_NORMALIZAR"("HV_Placa_Vehiculo");
    IF lv_coch NOT IN ('Y','N') THEN RETURN 'Indique si requiere cochera (Sí o No).'; END IF;
    IF lv_coch = 'Y' THEN
        IF lv_aplica <> 'Y' THEN RETURN 'Esa sede no ofrece cochera.'; END IF;
        IF lv_placa IS NULL OR lv_placa !~ '^[A-Z0-9]{5,8}$' THEN
            RETURN 'Indique la placa del vehículo (de 5 a 8 letras o números).';
        END IF;
    ELSIF lv_placa IS NOT NULL THEN
        RETURN 'La placa solo se indica si requiere cochera.';
    END IF;

    IF "HV_Tipo_Codigo" = 'CONTRATISTA' THEN
        IF NULLIF(TRIM(COALESCE("HV_Contacto_Nombre", '')), '') IS NULL THEN
            RETURN 'Indique el nombre del contacto de la empresa contratista.';
        END IF;
        IF LENGTH(REGEXP_REPLACE(COALESCE("HV_Contacto_Telefonos", ''), '[^0-9]', '', 'g')) < 6 THEN
            RETURN 'Indique al menos un teléfono de contacto (mínimo 6 dígitos).';
        END IF;
        IF NULLIF(TRIM(COALESCE("HV_Contacto_Correos", '')), '') IS NULL OR "ERP_CAF_FN_COPIAS_VALIDAS"("HV_Contacto_Correos") <> 'Y' THEN
            RETURN 'Indique correos de contacto válidos, separados por «;».';
        END IF;
    ELSIF NULLIF(TRIM(COALESCE("HV_Area_Detalle", '')), '') IS NOT NULL
       OR NULLIF(TRIM(COALESCE("HV_Contacto_Nombre", '')), '') IS NOT NULL
       OR NULLIF(TRIM(COALESCE("HV_Contacto_Telefonos", '')), '') IS NOT NULL
       OR NULLIF(TRIM(COALESCE("HV_Contacto_Correos", '')), '') IS NOT NULL THEN
        RETURN 'Esos datos corresponden solo al ingreso de contratistas.';
    END IF;
    RETURN '';
END;
$_$;

-- Name: ERP_CAF_FN_USUARIO_NOMBRE(bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_USUARIO_NOMBRE"("HV_ID_Usuario" bigint) RETURNS character varying
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE lv_n VARCHAR;
BEGIN
    SELECT CAST(U."Apellido_Paterno" || COALESCE(' ' || U."Apellido_Materno", '') || ', ' || U."Nombres" AS VARCHAR) INTO lv_n
      FROM "CAF_GOVERNANCE"."Usuario" U WHERE U."UsuarioID" = "HV_ID_Usuario";
    RETURN lv_n;
END;
$$;

-- Name: ERP_CAF_FN_USUARIO_TIENE_PERMISO(bigint, character varying, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_ID_Usuario" bigint, "HV_Codigo_Permiso" character varying, "HV_ID_Catalogo_Sede" bigint) RETURNS character
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_n INT := 0;
BEGIN
    -- V1.0 2026-10-16
    SELECT COUNT(*) INTO lv_n
      FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" UL
      JOIN "CAF_GOVERNANCE"."Usuario" U           ON U."UsuarioID" = UL."UsuarioID" AND U."Eliminado" = 'N' AND U."Activo" = 'S'
      JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" L ON L."ID_Rol" = UL."ID_Rol" AND L."Eliminado" = 'N'
      JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" LP ON LP."ID_Rol" = L."ID_Rol" AND LP."Eliminado" = 'N'
      JOIN "CAF_GOVERNANCE"."Catalogo_Licencia" P  ON P."ID_Licencia" = LP."ID_Licencia" AND P."Eliminado" = 'N' AND 1=1
     WHERE UL."UsuarioID" = "HV_ID_Usuario" AND UL."Eliminado" = 'N'
       AND UL."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede" AND P."Codigo" = "HV_Codigo_Permiso";
    IF lv_n > 0 THEN RETURN 'Y'; END IF;
    RETURN 'N';
END;
$$;

-- Name: ERP_CAF_FN_USUARIO_TIENE_ROL(bigint, bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_USUARIO_TIENE_ROL"("HV_ID_Usuario" bigint, "HV_ID_Rol" bigint, "HV_ID_Catalogo_Sede" bigint) RETURNS character
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_n INT := 0;
BEGIN
    -- V1.0 2026-10-16
    SELECT COUNT(*) INTO lv_n
      FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" UL
      JOIN "CAF_GOVERNANCE"."Usuario" U           ON U."UsuarioID" = UL."UsuarioID" AND U."Eliminado" = 'N' AND U."Activo" = 'S'
      JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" L ON L."ID_Rol" = UL."ID_Rol" AND L."Eliminado" = 'N'
     WHERE UL."UsuarioID" = "HV_ID_Usuario" AND UL."Eliminado" = 'N'
       AND UL."ID_Rol" = "HV_ID_Rol"
       AND UL."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede";
    IF lv_n > 0 THEN RETURN 'Y'; END IF;
    RETURN 'N';
END;
$$;

-- Name: ERP_CAF_INCIDENCIA_CONTADORES(bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_INCIDENCIA_CONTADORES"("HV_UsuarioID" bigint, "HV_ID_Catalogo_Sede" bigint) RETURNS TABLE("Registradas" bigint, "Confirmadas" bigint, "Desestimadas" bigint)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-18
    IF "HV_ID_Catalogo_Sede" IS NULL OR NOT (
          "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_INCIDENCIA_REGISTRAR', "HV_ID_Catalogo_Sede") = 'Y'
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_INCIDENCIA_DECIDIR', "HV_ID_Catalogo_Sede") = 'Y'
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_PORTERIA_VER', "HV_ID_Catalogo_Sede") = 'Y'
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_REPORTE_VER', "HV_ID_Catalogo_Sede") = 'Y') THEN
        RETURN;
    END IF;
    RETURN QUERY
    SELECT COUNT(CASE WHEN I."Estado" = 'REGISTRADA' THEN 1 END),
           COUNT(CASE WHEN I."Estado" = 'CONFIRMADA' THEN 1 END),
           COUNT(CASE WHEN I."Estado" = 'DESESTIMADA' THEN 1 END)
      FROM "CAF_Incidencia" I
     WHERE I."Eliminado" = 'N' AND I."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede";
END;
$$;

-- Name: ERP_CAF_INCIDENCIA_DECIDIR(bigint, character varying, character varying, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_INCIDENCIA_DECIDIR"(IN "HV_ID_Incidencia" bigint, IN "HV_Decision" character varying, IN "HV_Sustento" character varying, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_dec    VARCHAR(20) := UPPER(TRIM(COALESCE("HV_Decision", '')));
    lv_n      INT := 0;
    lv_estado VARCHAR(20);
    lv_sede   BIGINT;
    lv_cod    VARCHAR(20);
    lv_nsol   INT := 0;
    lv_sol    BIGINT;
    lv_c      INT;
    lv_m      VARCHAR(250);
BEGIN
    -- V1.0 2026-10-18
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_INCIDENCIA_DECIDIR';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        IF lv_dec NOT IN ('CONFIRMAR','DESESTIMAR') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La decisión debe ser CONFIRMAR o DESESTIMAR.'; RETURN;
        END IF;
        IF "HV_Sustento" IS NULL OR LENGTH(TRIM("HV_Sustento")) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Escriba el sustento de la decisión.'; RETURN;
        END IF;
        IF LENGTH(TRIM("HV_Sustento")) > 2000 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El sustento no puede superar 2000 caracteres.'; RETURN;
        END IF;
        -- Serializa decisiones simultáneas
        UPDATE "CAF_Incidencia" SET "UpdateDate" = "UpdateDate" WHERE "ID_Incidencia" = "HV_ID_Incidencia";
        SELECT COUNT(*), MAX("Estado"), MAX("ID_Catalogo_Sede"), MAX("Codigo")
          INTO lv_n, lv_estado, lv_sede, lv_cod
          FROM "CAF_Incidencia" WHERE "ID_Incidencia" = "HV_ID_Incidencia" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'La incidencia no existe.'; RETURN;
        END IF;
        IF "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_INCIDENCIA_DECIDIR', lv_sede) <> 'Y' THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'No tiene permiso para decidir incidencias de esta sede.'; RETURN;
        END IF;
        IF lv_estado <> 'REGISTRADA' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La incidencia ya fue decidida.'; RETURN;
        END IF;

        UPDATE "CAF_Incidencia"
           SET "Estado" = CASE lv_dec WHEN 'CONFIRMAR' THEN 'CONFIRMADA' ELSE 'DESESTIMADA' END,
               "ID_Usuario_Decision" = "HV_UsuarioID", "Fecha_Decision" = CURRENT_TIMESTAMP,
               "Sustento_Decision" = TRIM("HV_Sustento"),
               "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Incidencia" = "HV_ID_Incidencia";

        SELECT COUNT(DISTINCT P."ID_Solicitud"), MAX(P."ID_Solicitud") INTO lv_nsol, lv_sol
          FROM "CAF_Incidencia_Persona" IP
          JOIN "CAF_Solicitud_Persona" P ON P."ID_Solicitud_Persona" = IP."ID_Solicitud_Persona"
         WHERE IP."ID_Incidencia" = "HV_ID_Incidencia" AND IP."Eliminado" = 'N';
        IF lv_nsol <> 1 THEN lv_sol := NULL; END IF;

        CALL "ERP_CAF_EVENTO_REGISTRAR"('INCIDENCIA', "HV_ID_Incidencia", lv_sol, lv_dec,
             lv_cod || ' · ' || LEFT(TRIM("HV_Sustento"), 200), "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'evento: %', lv_m; END IF;

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := CASE lv_dec WHEN 'CONFIRMAR' THEN 'Incidencia confirmada.' ELSE 'Incidencia desestimada.' END;
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_INCIDENCIA_DECIDIR';
    END;
END;
$$;

-- Name: ERP_CAF_INCIDENCIA_DETALLE(bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_INCIDENCIA_DETALLE"("HV_UsuarioID" bigint, "HV_ID_Incidencia" bigint) RETURNS TABLE("ID_Incidencia" bigint, "Codigo" character varying, "ID_Catalogo_Sede" bigint, "Fecha_Hora_Hecho" timestamp without time zone, "ID_Catalogo_Tipo_Incidencia" bigint, "Tipo_Descripcion" character varying, "Tipo_Detalle" character varying, "ID_Catalogo_Zona_Acceso" bigint, "Zona_Descripcion" character varying, "Lugar_Detalle" character varying, "Descripcion" character varying, "Origen" character varying, "Registrador_Nombre" character varying, "Estado" character varying, "Decisor_Nombre" character varying, "Fecha_Decision" timestamp without time zone, "Sustento_Decision" character varying, "Puede_Decidir" character)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE
    lv_sede BIGINT;
BEGIN
    -- V1.0 2026-10-18
    SELECT MAX(I."ID_Catalogo_Sede") INTO lv_sede
      FROM "CAF_Incidencia" I WHERE I."ID_Incidencia" = "HV_ID_Incidencia" AND I."Eliminado" = 'N';
    IF lv_sede IS NULL OR NOT (
          "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_INCIDENCIA_REGISTRAR', lv_sede) = 'Y'
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_INCIDENCIA_DECIDIR', lv_sede) = 'Y'
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_PORTERIA_VER', lv_sede) = 'Y'
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_REPORTE_VER', lv_sede) = 'Y') THEN
        RETURN;
    END IF;
    RETURN QUERY
    SELECT I."ID_Incidencia", I."Codigo", I."ID_Catalogo_Sede", I."Fecha_Hora_Hecho",
           I."ID_Catalogo_Tipo_Incidencia", T."Descripcion", I."Tipo_Detalle",
           I."ID_Catalogo_Zona_Acceso", Z."Descripcion", I."Lugar_Detalle",
           I."Descripcion", I."Origen",
           CAST(U."Apellido_Paterno" || COALESCE(' ' || U."Apellido_Materno", '') || ', ' || U."Nombres" AS VARCHAR),
           I."Estado",
           CAST(D."Apellido_Paterno" || COALESCE(' ' || D."Apellido_Materno", '') || ', ' || D."Nombres" AS VARCHAR),
           I."Fecha_Decision", I."Sustento_Decision",
           CAST(CASE WHEN I."Estado" = 'REGISTRADA'
                      AND "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_INCIDENCIA_DECIDIR', I."ID_Catalogo_Sede") = 'Y'
                     THEN 'Y' ELSE 'N' END AS CHAR(1))
      FROM "CAF_Incidencia" I
      JOIN "Catalogo_Tipo_Incidencia" T ON T."ID_Catalogo_Tipo_Incidencia" = I."ID_Catalogo_Tipo_Incidencia"
      LEFT JOIN "Catalogo_Zona_Acceso" Z ON Z."ID_Catalogo_Zona_Acceso" = I."ID_Catalogo_Zona_Acceso"
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" U ON U."UsuarioID" = I."ID_Usuario_Registro"
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" D ON D."UsuarioID" = I."ID_Usuario_Decision"
     WHERE I."ID_Incidencia" = "HV_ID_Incidencia" AND I."Eliminado" = 'N';
END;
$$;

-- Name: ERP_CAF_INCIDENCIA_LISTAR(bigint, bigint, character varying, date, date, character varying); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_INCIDENCIA_LISTAR"("HV_UsuarioID" bigint, "HV_ID_Catalogo_Sede" bigint, "HV_Estado" character varying DEFAULT NULL::character varying, "HV_Fecha_Desde" date DEFAULT NULL::date, "HV_Fecha_Hasta" date DEFAULT NULL::date, "HV_Texto" character varying DEFAULT NULL::character varying) RETURNS TABLE("ID_Incidencia" bigint, "Codigo" character varying, "Fecha_Hora_Hecho" timestamp without time zone, "Tipo_Codigo" character varying, "Tipo_Descripcion" character varying, "Zona_Descripcion" character varying, "Lugar_Detalle" character varying, "Descripcion" character varying, "Origen" character varying, "Registrador_Nombre" character varying, "Estado" character varying, "Cantidad_Personas" bigint, "Fecha_Decision" timestamp without time zone)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE
    lv_est VARCHAR(20)  := UPPER(TRIM(COALESCE("HV_Estado", '')));
    lv_txt VARCHAR(300) := "ERP_CAF_FN_NORMALIZAR"(TRIM(COALESCE("HV_Texto", '')));
BEGIN
    -- V1.0 2026-10-18
    IF "HV_ID_Catalogo_Sede" IS NULL OR NOT (
          "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_INCIDENCIA_REGISTRAR', "HV_ID_Catalogo_Sede") = 'Y'
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_INCIDENCIA_DECIDIR', "HV_ID_Catalogo_Sede") = 'Y'
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_PORTERIA_VER', "HV_ID_Catalogo_Sede") = 'Y'
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_REPORTE_VER', "HV_ID_Catalogo_Sede") = 'Y') THEN
        RETURN;
    END IF;
    IF lv_est NOT IN ('', 'REGISTRADA', 'CONFIRMADA', 'DESESTIMADA') THEN RETURN; END IF;
    RETURN QUERY
    SELECT I."ID_Incidencia", I."Codigo", I."Fecha_Hora_Hecho", T."Codigo",
           CAST(CASE WHEN T."Es_Otro" = 'Y' THEN T."Descripcion" || ': ' || COALESCE(I."Tipo_Detalle", '') ELSE T."Descripcion" END AS VARCHAR),
           Z."Descripcion", I."Lugar_Detalle", I."Descripcion", I."Origen",
           CAST(U."Apellido_Paterno" || COALESCE(' ' || U."Apellido_Materno", '') || ', ' || U."Nombres" AS VARCHAR),
           I."Estado",
           (SELECT COUNT(*) FROM "CAF_Incidencia_Persona" IP WHERE IP."ID_Incidencia" = I."ID_Incidencia" AND IP."Eliminado" = 'N'),
           I."Fecha_Decision"
      FROM "CAF_Incidencia" I
      JOIN "Catalogo_Tipo_Incidencia" T ON T."ID_Catalogo_Tipo_Incidencia" = I."ID_Catalogo_Tipo_Incidencia"
      LEFT JOIN "Catalogo_Zona_Acceso" Z ON Z."ID_Catalogo_Zona_Acceso" = I."ID_Catalogo_Zona_Acceso"
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" U ON U."UsuarioID" = I."ID_Usuario_Registro"
     WHERE I."Eliminado" = 'N' AND I."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede"
       AND (lv_est = '' OR I."Estado" = lv_est)
       AND ("HV_Fecha_Desde" IS NULL OR CAST(I."Fecha_Hora_Hecho" AS DATE) >= "HV_Fecha_Desde")
       AND ("HV_Fecha_Hasta" IS NULL OR CAST(I."Fecha_Hora_Hecho" AS DATE) <= "HV_Fecha_Hasta")
       AND (lv_txt = '' OR "ERP_CAF_FN_NORMALIZAR"(I."Codigo" || ' ' || I."Descripcion" || ' ' || T."Descripcion" || ' '
                                                    || COALESCE(I."Lugar_Detalle", '') || ' ' || COALESCE(Z."Descripcion", '')) LIKE '%' || lv_txt || '%')
     ORDER BY CASE I."Estado" WHEN 'REGISTRADA' THEN 0 ELSE 1 END,
              CASE I."Estado" WHEN 'REGISTRADA' THEN EXTRACT(EPOCH FROM I."Fecha_Hora_Hecho") ELSE -EXTRACT(EPOCH FROM I."Fecha_Hora_Hecho") END,
              I."ID_Incidencia";
END;
$$;

-- Name: ERP_CAF_INCIDENCIA_PERSONAS_BUSCAR(bigint, bigint, date, date, character varying); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_INCIDENCIA_PERSONAS_BUSCAR"("HV_UsuarioID" bigint, "HV_ID_Catalogo_Sede" bigint, "HV_Fecha_Desde" date DEFAULT NULL::date, "HV_Fecha_Hasta" date DEFAULT NULL::date, "HV_Texto" character varying DEFAULT NULL::character varying) RETURNS TABLE("ID_Solicitud_Persona" bigint, "ID_Solicitud" bigint, "Codigo_Solicitud" character varying, "Fecha_Hora_Prevista" timestamp without time zone, "Tipo_Documento" character varying, "Numero_Documento" character varying, "Persona_Nombre" character varying, "Empresa_Visitante" character varying, "Estado_Persona" character varying)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE
    lv_d1  DATE := COALESCE("HV_Fecha_Desde", CURRENT_DATE - 1);
    lv_d2  DATE := COALESCE("HV_Fecha_Hasta", COALESCE("HV_Fecha_Desde", CURRENT_DATE));
    lv_txt VARCHAR(300) := "ERP_CAF_FN_NORMALIZAR"(TRIM(COALESCE("HV_Texto", '')));
    lv_post CHAR(1);
BEGIN
    -- V1.2 2026-11-20 (D-259): con INCIDENCIA_POST_SALIDA en N tampoco el Coordinador ve en la búsqueda a quienes ya salieron
    -- V1.1 2026-11-19 (D-257): con INCIDENCIA_POST_SALIDA en N no se ve en la búsqueda a quienes ya salieron
    -- V1.0 2026-10-18
    IF "HV_ID_Catalogo_Sede" IS NULL
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_INCIDENCIA_REGISTRAR', "HV_ID_Catalogo_Sede") <> 'Y' THEN
        RETURN;
    END IF;
    IF lv_d2 < lv_d1 THEN RETURN; END IF;
    lv_post := CASE WHEN COALESCE("ERP_CAF_PARAMETRO_VALOR"('INCIDENCIA_POST_SALIDA'), 'N') = 'Y' THEN 'Y' ELSE 'N' END;
    RETURN QUERY
    SELECT P."ID_Solicitud_Persona", S."ID_Solicitud", S."Codigo", S."Fecha_Hora_Prevista", "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_ETIQUETA_DOCUMENTO"(TD."ID_Tipo_Documento"), PE."Numero_Documento",
           CAST(PE."Apellido_Paterno" || COALESCE(' ' || PE."Apellido_Materno", '') || ', ' || PE."Nombres" AS VARCHAR),
           S."Empresa_Visitante", P."Estado"
      FROM "CAF_Solicitud_Persona" P
      JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = P."ID_Solicitud" AND S."Eliminado" = 'N'
      JOIN "CAF_Persona_Externa" PE ON PE."ID_Persona_Externa" = P."ID_Persona_Externa"
      LEFT JOIN "CAF_GOVERNANCE"."Catalogo_Tipo_Documento" TD ON TD."ID_Tipo_Documento" = PE."ID_Tipo_Documento"
     WHERE P."Eliminado" = 'N' AND S."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede"
       AND (lv_post = 'Y' OR P."Estado" <> 'SALIO')
       AND CAST(S."Fecha_Hora_Prevista" AS DATE) BETWEEN lv_d1 AND lv_d2
       AND (lv_txt = '' OR "ERP_CAF_FN_NORMALIZAR"(PE."Numero_Documento" || ' ' || PE."Apellido_Paterno" || ' ' || COALESCE(PE."Apellido_Materno", '')
                                                    || ' ' || PE."Nombres" || ' ' || COALESCE(S."Empresa_Visitante", '') || ' ' || S."Codigo") LIKE '%' || lv_txt || '%')
     ORDER BY S."Fecha_Hora_Prevista" DESC, PE."Apellido_Paterno", PE."Nombres", P."ID_Solicitud_Persona";
END;
$$;

-- Name: ERP_CAF_INCIDENCIA_PERSONAS_LISTAR(bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_INCIDENCIA_PERSONAS_LISTAR"("HV_UsuarioID" bigint, "HV_ID_Incidencia" bigint) RETURNS TABLE("ID_Solicitud_Persona" bigint, "ID_Solicitud" bigint, "Codigo_Solicitud" character varying, "Tipo_Documento" character varying, "Numero_Documento" character varying, "Persona_Nombre" character varying, "Empresa_Visitante" character varying, "Estado_Persona" character varying)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE
    lv_sede BIGINT;
BEGIN
    -- V1.0 2026-10-18
    SELECT MAX(I."ID_Catalogo_Sede") INTO lv_sede
      FROM "CAF_Incidencia" I WHERE I."ID_Incidencia" = "HV_ID_Incidencia" AND I."Eliminado" = 'N';
    IF lv_sede IS NULL OR NOT (
          "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_INCIDENCIA_REGISTRAR', lv_sede) = 'Y'
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_INCIDENCIA_DECIDIR', lv_sede) = 'Y'
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_PORTERIA_VER', lv_sede) = 'Y'
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_REPORTE_VER', lv_sede) = 'Y') THEN
        RETURN;
    END IF;
    RETURN QUERY
    SELECT P."ID_Solicitud_Persona", S."ID_Solicitud", S."Codigo", "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_ETIQUETA_DOCUMENTO"(TD."ID_Tipo_Documento"), PE."Numero_Documento",
           CAST(PE."Apellido_Paterno" || COALESCE(' ' || PE."Apellido_Materno", '') || ', ' || PE."Nombres" AS VARCHAR),
           S."Empresa_Visitante", P."Estado"
      FROM "CAF_Incidencia_Persona" IP
      JOIN "CAF_Solicitud_Persona" P ON P."ID_Solicitud_Persona" = IP."ID_Solicitud_Persona"
      JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = P."ID_Solicitud"
      JOIN "CAF_Persona_Externa" PE ON PE."ID_Persona_Externa" = P."ID_Persona_Externa"
      LEFT JOIN "CAF_GOVERNANCE"."Catalogo_Tipo_Documento" TD ON TD."ID_Tipo_Documento" = PE."ID_Tipo_Documento"
     WHERE IP."ID_Incidencia" = "HV_ID_Incidencia" AND IP."Eliminado" = 'N'
     ORDER BY PE."Apellido_Paterno", PE."Nombres", P."ID_Solicitud_Persona";
END;
$$;

-- Name: ERP_CAF_INCIDENCIA_REGISTRAR(bigint, bigint, character varying, timestamp without time zone, bigint, character varying, character varying, character varying, bigint, bigint, character varying, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_INCIDENCIA_REGISTRAR"(IN "HV_ID_Catalogo_Sede" bigint, IN "HV_ID_Catalogo_Tipo_Incidencia" bigint, IN "HV_Tipo_Detalle" character varying, IN "HV_Fecha_Hora_Hecho" timestamp without time zone, IN "HV_ID_Catalogo_Zona_Acceso" bigint, IN "HV_Lugar_Detalle" character varying, IN "HV_Descripcion" character varying, IN "HV_IDs_Solicitud_Persona" character varying, IN "HV_UsuarioID" bigint, INOUT "HV_ID_Incidencia_Result" bigint DEFAULT NULL::bigint, INOUT "HV_Codigo_Result" character varying DEFAULT NULL::character varying, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $_$
DECLARE
    lv_lista  VARCHAR(600) := ',' || REPLACE(COALESCE("HV_IDs_Solicitud_Persona", ''), ' ', '') || ',';
    lv_hay    CHAR(1) := 'N';
    lv_tokens INT := 0;
    lv_dbl    VARCHAR(1200);
    lv_dup    INT := 0;
    lv_id     BIGINT := 0;
    lv_total  INT := 0;
    lv_validas INT := 0;
    lv_sol    BIGINT;
    lv_nsol   INT := 0;
    lv_n      INT := 0;
    lv_otro   CHAR(1);
    lv_detalle VARCHAR(4000) := NULLIF(TRIM(COALESCE("HV_Tipo_Detalle", '')), '');
    lv_lugar  VARCHAR(4000) := NULLIF(TRIM(COALESCE("HV_Lugar_Detalle", '')), '');
    lv_origen VARCHAR(20);
    lv_inc    BIGINT;
    lv_cod    VARCHAR(20);
    lv_c      INT;
    lv_m      VARCHAR(250);
BEGIN
    -- V1.0 2026-10-18
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_INCIDENCIA_REGISTRAR';
    "HV_ID_Incidencia_Result" := 0;
    "HV_Codigo_Result" := NULL;
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        IF "HV_ID_Catalogo_Sede" IS NULL THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Indique la sede.'; RETURN;
        END IF;
        IF "HV_ID_Catalogo_Tipo_Incidencia" IS NULL THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Elija el tipo de incidencia.'; RETURN;
        END IF;
        IF "HV_Fecha_Hora_Hecho" IS NULL THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Indique cuándo ocurrió el hecho.'; RETURN;
        END IF;
        IF "HV_Fecha_Hora_Hecho" > LOCALTIMESTAMP + INTERVAL '5 minutes' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La fecha y hora del hecho no puede ser futura.'; RETURN;
        END IF;
        IF "HV_Descripcion" IS NULL OR LENGTH(TRIM("HV_Descripcion")) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Describa lo ocurrido.'; RETURN;
        END IF;
        IF LENGTH(TRIM("HV_Descripcion")) > 2000 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La descripción no puede superar 2000 caracteres.'; RETURN;
        END IF;
        IF lv_detalle IS NOT NULL AND LENGTH(lv_detalle) > 500 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El detalle del tipo no puede superar 500 caracteres.'; RETURN;
        END IF;
        IF lv_lugar IS NOT NULL AND LENGTH(lv_lugar) > 200 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El lugar no puede superar 200 caracteres.'; RETURN;
        END IF;
        IF "HV_ID_Catalogo_Zona_Acceso" IS NULL AND lv_lugar IS NULL THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Indique la zona o describa el lugar.'; RETURN;
        END IF;

        IF "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_INCIDENCIA_REGISTRAR', "HV_ID_Catalogo_Sede") <> 'Y' THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'No tiene permiso para registrar incidencias en esta sede.'; RETURN;
        END IF;

        -- Tipo
        SELECT COUNT(*), MAX("Es_Otro") INTO lv_n, lv_otro
          FROM "Catalogo_Tipo_Incidencia"
         WHERE "ID_Catalogo_Tipo_Incidencia" = "HV_ID_Catalogo_Tipo_Incidencia" AND "Eliminado" = 'N' AND "Activo" = 'Y';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El tipo de incidencia no existe o está inactivo.'; RETURN;
        END IF;
        IF lv_otro = 'Y' AND lv_detalle IS NULL THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Explique de qué tipo de incidencia se trata («Otro»).'; RETURN;
        END IF;
        IF lv_otro <> 'Y' THEN lv_detalle := NULL; END IF;

        -- Zona (de la misma sede)
        IF "HV_ID_Catalogo_Zona_Acceso" IS NOT NULL THEN
            SELECT COUNT(*) INTO lv_n FROM "Catalogo_Zona_Acceso"
             WHERE "ID_Catalogo_Zona_Acceso" = "HV_ID_Catalogo_Zona_Acceso" AND "ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede"
               AND "Eliminado" = 'N' AND "Activo" = 'Y';
            IF lv_n = 0 THEN
                "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'La zona no existe en esta sede o está inactiva.'; RETURN;
            END IF;
        END IF;

        -- Personas (opcionales)
        IF lv_lista <> ',,' THEN
            lv_hay := 'Y';
            IF lv_lista !~ '^,([0-9]+,)+$' THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Indique las personas como lista de números separados por coma.'; RETURN;
            END IF;
            lv_tokens := LENGTH(lv_lista) - LENGTH(REPLACE(lv_lista, ',', '')) - 1;
            lv_dbl := REPLACE(lv_lista, ',', ',,');
            LOOP
                SELECT MIN(P."ID_Solicitud_Persona") INTO lv_id
                  FROM "CAF_Solicitud_Persona" P
                 WHERE P."ID_Solicitud_Persona" > lv_id AND lv_lista LIKE '%,' || CAST(P."ID_Solicitud_Persona" AS VARCHAR) || ',%';
                EXIT WHEN lv_id IS NULL;
                lv_total := lv_total + 1;
                IF LENGTH(lv_dbl) - LENGTH(REPLACE(lv_dbl, ',' || CAST(lv_id AS VARCHAR) || ',', '')) > LENGTH(',' || CAST(lv_id AS VARCHAR) || ',') THEN
                    lv_dup := 1;
                END IF;
            END LOOP;
            IF lv_dup = 1 THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Una persona está repetida en la lista.'; RETURN;
            END IF;
            IF lv_total <> lv_tokens THEN
                "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'Alguna persona indicada no existe.'; RETURN;
            END IF;
            SELECT COUNT(*), COUNT(DISTINCT S."ID_Solicitud"), MAX(S."ID_Solicitud")
              INTO lv_validas, lv_nsol, lv_sol
              FROM "CAF_Solicitud_Persona" P
              JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = P."ID_Solicitud" AND S."Eliminado" = 'N'
                                    AND S."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede"
             WHERE P."Eliminado" = 'N' AND lv_lista LIKE '%,' || CAST(P."ID_Solicitud_Persona" AS VARCHAR) || ',%';
            IF lv_validas <> lv_total THEN
                "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'Todas las personas deben ser de visitas de esta sede.'; RETURN;
            END IF;
            IF lv_nsol <> 1 THEN lv_sol := NULL; END IF;
        END IF;

        lv_origen := CASE WHEN "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_INCIDENCIA_DECIDIR', "HV_ID_Catalogo_Sede") = 'Y'
                          THEN 'COORDINADOR' ELSE 'VIGILANCIA' END;

        -- V1.2 2026-11-20 (D-259): la regla vale igual para Vigilancia y para Coordinación (se quitó la exención del Coordinador).
        -- V1.1 2026-11-19 (D-257): no se registran incidencias a quien ya salió, salvo que el parámetro INCIDENCIA_POST_SALIDA sea Y.
        IF lv_hay = 'Y' AND COALESCE("ERP_CAF_PARAMETRO_VALOR"('INCIDENCIA_POST_SALIDA'), 'N') <> 'Y' THEN
            SELECT COUNT(*) INTO lv_n FROM "CAF_Solicitud_Persona" P
             WHERE P."Eliminado" = 'N' AND P."Estado" = 'SALIO' AND lv_lista LIKE '%,' || CAST(P."ID_Solicitud_Persona" AS VARCHAR) || ',%';
            IF lv_n > 0 THEN
                "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'No se pueden registrar incidencias a personas que ya salieron del establecimiento.'; RETURN;
            END IF;
        END IF;

        INSERT INTO "CAF_Incidencia" ("ID_Catalogo_Sede","ID_Catalogo_Tipo_Incidencia","Tipo_Detalle","Fecha_Hora_Hecho",
                                      "ID_Catalogo_Zona_Acceso","Lugar_Detalle","Descripcion","Origen","ID_Usuario_Registro",
                                      "Estado","ID_Usuario_Decision","Fecha_Decision","Sustento_Decision","UsuarioID_Create")
        VALUES ("HV_ID_Catalogo_Sede","HV_ID_Catalogo_Tipo_Incidencia", lv_detalle, "HV_Fecha_Hora_Hecho",
                "HV_ID_Catalogo_Zona_Acceso", lv_lugar, TRIM("HV_Descripcion"), lv_origen, "HV_UsuarioID",
                -- D-165: lo que registra el Coordinador nace CONFIRMADA (él mismo es quien decide); lo de Vigilancia espera su decisión.
                CASE WHEN lv_origen = 'COORDINADOR' THEN 'CONFIRMADA' ELSE 'REGISTRADA' END,
                CASE WHEN lv_origen = 'COORDINADOR' THEN "HV_UsuarioID" END,
                CASE WHEN lv_origen = 'COORDINADOR' THEN CURRENT_TIMESTAMP END,
                CASE WHEN lv_origen = 'COORDINADOR' THEN 'Registrada por el Coordinador: confirmada directamente.' END,
                "HV_UsuarioID")
        RETURNING "ID_Incidencia" INTO lv_inc;

        lv_cod := 'INC-' || LPAD(CAST(lv_inc AS VARCHAR), 5, '0');
        UPDATE "CAF_Incidencia" SET "Codigo" = lv_cod WHERE "ID_Incidencia" = lv_inc;

        IF lv_hay = 'Y' THEN
            INSERT INTO "CAF_Incidencia_Persona" ("ID_Incidencia","ID_Solicitud_Persona","UsuarioID_Create")
            SELECT lv_inc, P."ID_Solicitud_Persona", "HV_UsuarioID"
              FROM "CAF_Solicitud_Persona" P
             WHERE lv_lista LIKE '%,' || CAST(P."ID_Solicitud_Persona" AS VARCHAR) || ',%';
        END IF;

        CALL "ERP_CAF_EVENTO_REGISTRAR"('INCIDENCIA', lv_inc, lv_sol, 'REGISTRAR',
             lv_cod || ' · ' || lv_origen || ' · ' || LEFT(TRIM("HV_Descripcion"), 200), "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'evento: %', lv_m; END IF;

        "HV_ID_Incidencia_Result" := lv_inc;
        "HV_Codigo_Result" := lv_cod;
        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Incidencia ' || lv_cod || ' registrada.';
    EXCEPTION WHEN OTHERS THEN
        "HV_ID_Incidencia_Result" := 0;
        "HV_Codigo_Result" := NULL;
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_INCIDENCIA_REGISTRAR';
    END;
END;
$_$;

-- Name: ERP_CAF_ITEM_CHECKLIST_ADMIN_LISTAR(); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_ITEM_CHECKLIST_ADMIN_LISTAR"() RETURNS TABLE("ID_Catalogo_Item_Checklist" bigint, "Codigo" character varying, "Descripcion" character varying, "Ayuda" character varying, "Etapa" character varying, "Condicion" character varying, "Es_Critico" character, "Orden" bigint, "Activo" character, "Tipos_IDs" character varying, "Usos" bigint)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.1 2026-11-11 (Tipos_IDs = «tipo» o «tipo:subtipo») · V1.0 2026-11-10
    RETURN QUERY
    SELECT I."ID_Catalogo_Item_Checklist", I."Codigo", I."Descripcion", I."Ayuda", I."Etapa", I."Condicion", I."Es_Critico", I."Orden", I."Activo",
           CAST((SELECT STRING_AGG(CAST(T."ID_Catalogo_Tipo_Acceso" AS VARCHAR) || CASE WHEN T."ID_Tipo_Acceso_Subtipo" IS NULL THEN '' ELSE ':' || CAST(T."ID_Tipo_Acceso_Subtipo" AS VARCHAR) END,
                                    ',' ORDER BY T."ID_Catalogo_Tipo_Acceso")
                   FROM "Tipo_Acceso_Item_Checklist" T
                  WHERE T."ID_Catalogo_Item_Checklist" = I."ID_Catalogo_Item_Checklist" AND T."Eliminado" = 'N') AS VARCHAR),
           CAST((SELECT COUNT(*) FROM "CAF_Registro_Checklist" R WHERE R."ID_Catalogo_Item_Checklist" = I."ID_Catalogo_Item_Checklist") AS BIGINT)
      FROM "Catalogo_Item_Checklist" I
     WHERE I."Eliminado" = 'N'
     ORDER BY I."Etapa", I."Orden", I."ID_Catalogo_Item_Checklist";   -- INGRESO antes que SALIDA
END;
$$;

-- Name: ERP_CAF_ITEM_CHECKLIST_ASIGNAR_TIPOS(bigint, character varying, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_ITEM_CHECKLIST_ASIGNAR_TIPOS"(IN "HV_ID_Catalogo_Item_Checklist" bigint, IN "HV_IDs_Tipo" character varying, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $_$
DECLARE
    lv_n      INT := 0;
    lv_resto  VARCHAR(520);
    lv_item   VARCHAR(40);
    lv_tipo   BIGINT;
    lv_sub    BIGINT;
    lv_x      BIGINT;
    lv_pase   INT;
    lv_p      INT;
BEGIN
    -- V1.2 2026-11-12 (varios subtipos por tipo) · V1.1 2026-11-11 (subtipo) · V1.0 2026-11-10
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_ITEM_CHECKLIST_ASIGNAR_TIPOS';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        SELECT COUNT(*) INTO lv_n FROM "Catalogo_Item_Checklist" WHERE "ID_Catalogo_Item_Checklist" = "HV_ID_Catalogo_Item_Checklist" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El ítem no existe.'; RETURN; END IF;

        IF COALESCE(TRIM("HV_IDs_Tipo"), '') <> '' AND REPLACE(TRIM("HV_IDs_Tipo"), ' ', '') !~ '^[0-9]+(:[0-9]+)?(,[0-9]+(:[0-9]+)?)*$' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La lista de tipos de ingreso no es válida.'; RETURN;
        END IF;

        -- Pase 1: validar (no cambia nada). Pase 2: quitar todo lo del ítem y reasignar lo pedido (todo en una transacción).
        FOR lv_pase IN 1..2 LOOP
            IF lv_pase = 2 THEN
                UPDATE "Tipo_Acceso_Item_Checklist" SET "Eliminado" = 'Y', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
                 WHERE "ID_Catalogo_Item_Checklist" = "HV_ID_Catalogo_Item_Checklist" AND "Eliminado" = 'N'
                   AND ("ID_Tipo_Acceso_Subtipo" IS NULL OR NOT (',' || REPLACE(TRIM(COALESCE("HV_IDs_Tipo", '')), ' ', '') || ',' LIKE
                        '%,' || "ID_Catalogo_Tipo_Acceso" || ':' || "ID_Tipo_Acceso_Subtipo" || ',%'));
                -- (lo que quedó activo es exactamente lo pedido con subtipo; el resto se reasigna abajo)
            END IF;
            lv_resto := REPLACE(TRIM(COALESCE("HV_IDs_Tipo", '')), ' ', '');
            WHILE lv_resto <> '' LOOP
                lv_p := POSITION(',' IN lv_resto);
                IF lv_p = 0 THEN lv_item := lv_resto; lv_resto := ''; ELSE lv_item := SUBSTRING(lv_resto FROM 1 FOR lv_p - 1); lv_resto := SUBSTRING(lv_resto FROM lv_p + 1); END IF;
                IF POSITION(':' IN lv_item) > 0 THEN
                    lv_tipo := CAST(SUBSTRING(lv_item FROM 1 FOR POSITION(':' IN lv_item) - 1) AS BIGINT);
                    lv_sub  := CAST(SUBSTRING(lv_item FROM POSITION(':' IN lv_item) + 1) AS BIGINT);
                ELSE
                    lv_tipo := CAST(lv_item AS BIGINT); lv_sub := NULL;
                END IF;
                SELECT COUNT(*) INTO lv_n FROM "Catalogo_Tipo_Acceso" WHERE "ID_Catalogo_Tipo_Acceso" = lv_tipo AND "Eliminado" = 'N';
                CONTINUE WHEN lv_n = 0;   -- un tipo que no existe se ignora (igual que antes)
                IF lv_sub IS NOT NULL THEN
                    SELECT COUNT(*) INTO lv_n FROM "Tipo_Acceso_Subtipo" WHERE "ID_Tipo_Acceso_Subtipo" = lv_sub AND "ID_Catalogo_Tipo_Acceso" = lv_tipo AND "Eliminado" = 'N';
                    IF lv_n = 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El subtipo elegido no pertenece a ese tipo de ingreso.'; RETURN; END IF;
                END IF;
                CONTINUE WHEN lv_pase = 1;

                IF lv_sub IS NOT NULL THEN
                    PERFORM "ERP_CAF_FN_ITEM_ASIGNAR_FILA"("HV_ID_Catalogo_Item_Checklist", lv_tipo, lv_sub, "HV_UsuarioID");
                ELSE
                    SELECT COUNT(*) INTO lv_n FROM "Tipo_Acceso_Subtipo" WHERE "ID_Catalogo_Tipo_Acceso" = lv_tipo AND "Eliminado" = 'N' AND "Activo" = 'Y';
                    IF lv_n = 0 THEN
                        PERFORM "ERP_CAF_FN_ITEM_ASIGNAR_FILA"("HV_ID_Catalogo_Item_Checklist", lv_tipo, NULL, "HV_UsuarioID");
                    ELSE
                        lv_x := 0;
                        LOOP
                            SELECT MIN("ID_Tipo_Acceso_Subtipo") INTO lv_x FROM "Tipo_Acceso_Subtipo"
                             WHERE "ID_Catalogo_Tipo_Acceso" = lv_tipo AND "Eliminado" = 'N' AND "Activo" = 'Y' AND "ID_Tipo_Acceso_Subtipo" > lv_x;
                            EXIT WHEN lv_x IS NULL;
                            PERFORM "ERP_CAF_FN_ITEM_ASIGNAR_FILA"("HV_ID_Catalogo_Item_Checklist", lv_tipo, lv_x, "HV_UsuarioID");
                        END LOOP;
                    END IF;
                END IF;
            END LOOP;
        END LOOP;

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Tipos de ingreso del ítem actualizados.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_ITEM_CHECKLIST_ASIGNAR_TIPOS';
    END;
END;
$_$;

-- Name: ERP_CAF_PARAMETRO_GUARDAR(character varying, character varying, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_PARAMETRO_GUARDAR"(IN "HV_Clave" character varying, IN "HV_Valor" character varying, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $_$
DECLARE
    lv_n INT := 0;
BEGIN
    -- V2.0 mudanza: solo los parámetros de personas
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_PARAMETRO_GUARDAR';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        SELECT COUNT(*) INTO lv_n FROM "CAF_Parametro" WHERE "Clave" = "HV_Clave" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El parámetro no existe.'; RETURN;
        END IF;
        IF "HV_Clave" IN ('INCIDENCIA_POST_SALIDA','CORREO_ENVIO_AUTOMATICO','DOCUMENTO_INGRESO_OBLIGATORIO','PLACA_OBLIGATORIA') AND COALESCE("HV_Valor", '') NOT IN ('Y','N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El valor debe ser Y o N.'; RETURN;
        END IF;
        IF "HV_Clave" = 'DOCUMENTO_INGRESO_MAX_MB' AND COALESCE("HV_Valor", '') !~ '^([1-9]|[12][0-9]|30)$' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El tamaño máximo del documento de ingreso debe ser un número entero de 1 a 30 (MB).'; RETURN;
        END IF;
        IF "HV_Clave" = 'SOLICITUD_HORA_CORTE_VENCIMIENTO' AND COALESCE("HV_Valor", '') !~ '^([01][0-9]|2[0-3]):[0-5][0-9]$' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La hora de corte debe tener el formato HH:MM (de 00:00 a 23:59).'; RETURN;
        END IF;
        IF "HV_Clave" = 'SOLICITUD_HORAS_ANTICIPACION_APROBAR' AND COALESCE("HV_Valor", '') !~ '^(0|[1-9][0-9]{0,2})$' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Las horas de anticipación deben ser un número entero de 0 a 999 (0 = apagado).'; RETURN;
        END IF;
        UPDATE "CAF_Parametro" SET "Valor" = "HV_Valor", "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "Clave" = "HV_Clave";
        "HV_Codigo_Resp" := 100; "HV_Mensaje" := 'Parámetro guardado.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_PARAMETRO_GUARDAR';
    END;
END;
$_$;

-- Name: ERP_CAF_PARAMETRO_LISTAR(); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_PARAMETRO_LISTAR"() RETURNS TABLE("Clave" character varying, "Valor" character varying, "Descripcion" character varying)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
BEGIN
    RETURN QUERY
    SELECT CAST(P."Clave" AS VARCHAR), CAST(P."Valor" AS VARCHAR), CAST(COALESCE(P."Descripcion", '') AS VARCHAR)
      FROM "CAF_Parametro" P WHERE P."Eliminado" = 'N' ORDER BY P."Clave";
END;
$$;

-- Name: ERP_CAF_PARAMETRO_VALOR(character varying); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_PARAMETRO_VALOR"("HV_Clave" character varying) RETURNS character varying
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_v VARCHAR;
BEGIN
    SELECT "Valor" INTO lv_v FROM "CAF_Parametro" WHERE "Clave" = "HV_Clave" AND "Eliminado" = 'N';
    RETURN lv_v;
END;
$$;

-- Name: ERP_CAF_PERSONA_EXTERNA_ACTUALIZAR(bigint, bigint, character varying, character varying, character varying, character varying, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_PERSONA_EXTERNA_ACTUALIZAR"(IN "HV_ID_Persona_Externa" bigint, IN "HV_ID_Tipo_Documento" bigint, IN "HV_Numero_Documento" character varying, IN "HV_Apellido_Paterno" character varying, IN "HV_Apellido_Materno" character varying, IN "HV_Nombres" character varying, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_min  BIGINT;
    lv_max  BIGINT;
    lv_solo CHAR(1);
    lv_n    INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_PERSONA_EXTERNA_ACTUALIZAR';
    BEGIN
        IF "HV_Apellido_Paterno" IS NULL OR LENGTH(TRIM("HV_Apellido_Paterno")) = 0
        OR "HV_Nombres" IS NULL OR LENGTH(TRIM("HV_Nombres")) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Apellido paterno y nombres son obligatorios.'; RETURN;
        END IF;
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_n FROM "CAF_Persona_Externa" WHERE "ID_Persona_Externa" = "HV_ID_Persona_Externa" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'La persona no existe.'; RETURN;
        END IF;

        SELECT MAX(R."Longitud_Min"), MAX(R."Longitud_Max"), MAX(R."Solo_Numeros") INTO lv_min, lv_max, lv_solo
          FROM "CAF_GOVERNANCE"."Catalogo_Tipo_Documento" T
          JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Tipo_Documento_Regla" R ON R."ID_Tipo_Documento" = T."ID_Tipo_Documento"
         WHERE T."ID_Tipo_Documento" = "HV_ID_Tipo_Documento" AND T."Eliminado" = 'N';
        IF lv_min IS NULL THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El tipo de documento no existe o está inactivo.'; RETURN;
        END IF;
        IF "HV_Numero_Documento" IS NULL OR LENGTH(TRIM("HV_Numero_Documento")) NOT BETWEEN lv_min AND lv_max THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El documento debe tener entre ' || lv_min || ' y ' || lv_max || ' caracteres.'; RETURN;
        END IF;
        IF lv_solo = 'Y' AND LTRIM(TRIM("HV_Numero_Documento"), '0123456789') <> '' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El documento solo admite números.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_n FROM "CAF_Persona_Externa"
         WHERE "ID_Tipo_Documento" = "HV_ID_Tipo_Documento" AND "Numero_Documento" = TRIM("HV_Numero_Documento")
           AND "ID_Persona_Externa" <> "HV_ID_Persona_Externa";
        IF lv_n > 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Ya existe otra persona con ese documento.'; RETURN;
        END IF;

        UPDATE "CAF_Persona_Externa"
           SET "ID_Tipo_Documento" = "HV_ID_Tipo_Documento", "Numero_Documento" = TRIM("HV_Numero_Documento"),
               "Apellido_Paterno" = UPPER(TRIM("HV_Apellido_Paterno")), "Apellido_Materno" = NULLIF(UPPER(TRIM("HV_Apellido_Materno")),''),
               "Nombres" = UPPER(TRIM("HV_Nombres")), "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Persona_Externa" = "HV_ID_Persona_Externa";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Persona actualizada correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_PERSONA_EXTERNA_ACTUALIZAR';
    END;
END;
$$;

-- Name: ERP_CAF_PERSONA_EXTERNA_CREAR(bigint, character varying, character varying, character varying, character varying, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_PERSONA_EXTERNA_CREAR"(IN "HV_ID_Tipo_Documento" bigint, IN "HV_Numero_Documento" character varying, IN "HV_Apellido_Paterno" character varying, IN "HV_Apellido_Materno" character varying, IN "HV_Nombres" character varying, IN "HV_UsuarioID_Create" bigint, INOUT "HV_ID_Persona_Externa_Result" bigint DEFAULT NULL::bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_min  BIGINT;
    lv_max  BIGINT;
    lv_solo CHAR(1);
    lv_n    INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_PERSONA_EXTERNA_CREAR';
    "HV_ID_Persona_Externa_Result" := 0;
    BEGIN
        -- Obligatorios
        IF "HV_Apellido_Paterno" IS NULL OR LENGTH(TRIM("HV_Apellido_Paterno")) = 0
        OR "HV_Nombres" IS NULL OR LENGTH(TRIM("HV_Nombres")) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Apellido paterno y nombres son obligatorios.'; RETURN;
        END IF;
        IF "HV_UsuarioID_Create" IS NULL OR "HV_UsuarioID_Create" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        -- Documento según su tipo (schema transversal)
        SELECT MAX(R."Longitud_Min"), MAX(R."Longitud_Max"), MAX(R."Solo_Numeros") INTO lv_min, lv_max, lv_solo
          FROM "CAF_GOVERNANCE"."Catalogo_Tipo_Documento" T
          JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Tipo_Documento_Regla" R ON R."ID_Tipo_Documento" = T."ID_Tipo_Documento"
         WHERE T."ID_Tipo_Documento" = "HV_ID_Tipo_Documento" AND T."Eliminado" = 'N';
        IF lv_min IS NULL THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El tipo de documento no existe o está inactivo.'; RETURN;
        END IF;
        IF "HV_Numero_Documento" IS NULL OR LENGTH(TRIM("HV_Numero_Documento")) NOT BETWEEN lv_min AND lv_max THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El documento debe tener entre ' || lv_min || ' y ' || lv_max || ' caracteres.'; RETURN;
        END IF;
        IF lv_solo = 'Y' AND LTRIM(TRIM("HV_Numero_Documento"), '0123456789') <> '' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El documento solo admite números.'; RETURN;
        END IF;

        -- Duplicado (el UNIQUE es tipo + número)
        SELECT COUNT(*) INTO lv_n FROM "CAF_Persona_Externa"
         WHERE "ID_Tipo_Documento" = "HV_ID_Tipo_Documento" AND "Numero_Documento" = TRIM("HV_Numero_Documento");
        IF lv_n > 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Ya existe una persona con ese documento. Búsquela por documento y actualice sus datos.'; RETURN;
        END IF;

        INSERT INTO "CAF_Persona_Externa" ("ID_Tipo_Documento","Numero_Documento","Apellido_Paterno","Apellido_Materno","Nombres","UsuarioID_Create")
        VALUES ("HV_ID_Tipo_Documento", TRIM("HV_Numero_Documento"), UPPER(TRIM("HV_Apellido_Paterno")),
                NULLIF(UPPER(TRIM("HV_Apellido_Materno")),''), UPPER(TRIM("HV_Nombres")), "HV_UsuarioID_Create")   -- D-286: mayúsculas
        RETURNING "ID_Persona_Externa" INTO "HV_ID_Persona_Externa_Result";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Persona registrada correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_PERSONA_EXTERNA_CREAR';
        "HV_ID_Persona_Externa_Result" := 0;
    END;
END;
$$;

-- Name: ERP_CAF_PERSONA_EXTERNA_DETALLE_POR_DOCUMENTO(bigint, character varying); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_PERSONA_EXTERNA_DETALLE_POR_DOCUMENTO"("HV_ID_Tipo_Documento" bigint, "HV_Numero_Documento" character varying) RETURNS TABLE("ID_Persona_Externa" bigint, "ID_Tipo_Documento" bigint, "Tipo_Documento" character varying, "Numero_Documento" character varying, "Apellido_Paterno" character varying, "Apellido_Materno" character varying, "Nombres" character varying, "Nombre_Completo" character varying, "Fecha_Ultima_Visita" timestamp without time zone, "Eliminado" character, "UsuarioID_Create" bigint, "Nombre_Usuario" character varying, "UsuarioID_Update" bigint, "CreateDate" timestamp without time zone, "UpdateDate" timestamp without time zone)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Persona_Externa", T0."ID_Tipo_Documento", "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_ETIQUETA_DOCUMENTO"(TD."ID_Tipo_Documento"), T0."Numero_Documento",
           T0."Apellido_Paterno", T0."Apellido_Materno", T0."Nombres",
           CAST(T0."Apellido_Paterno" || COALESCE(' ' || T0."Apellido_Materno", '') || ', ' || T0."Nombres" AS VARCHAR),
           T0."Fecha_Ultima_Visita", T0."Eliminado", T0."UsuarioID_Create",
           CAST(CASE WHEN T0."UsuarioID_Create" = 0 THEN 'Sistema' ELSE T1."Nombres" || ' ' || T1."Apellido_Paterno" END AS VARCHAR),
           T0."UsuarioID_Update", T0."CreateDate", T0."UpdateDate"
      FROM "CAF_Persona_Externa" T0
      LEFT JOIN "CAF_GOVERNANCE"."Catalogo_Tipo_Documento" TD ON TD."ID_Tipo_Documento" = T0."ID_Tipo_Documento"
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" T1                 ON T1."UsuarioID" = T0."UsuarioID_Create"
     WHERE T0."ID_Tipo_Documento" = "HV_ID_Tipo_Documento"
       AND T0."Numero_Documento" = TRIM("HV_Numero_Documento")
       AND T0."Eliminado" = 'N';
END;
$$;

-- Name: ERP_CAF_PERSONA_EXTERNA_LISTAR(character varying, character); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_PERSONA_EXTERNA_LISTAR"("HV_Filtro_Nombre" character varying DEFAULT NULL::character varying, "HV_Incluir_Eliminados" character DEFAULT 'N'::bpchar) RETURNS TABLE("ID_Persona_Externa" bigint, "ID_Tipo_Documento" bigint, "Tipo_Documento" character varying, "Numero_Documento" character varying, "Apellido_Paterno" character varying, "Apellido_Materno" character varying, "Nombres" character varying, "Nombre_Completo" character varying, "Fecha_Ultima_Visita" timestamp without time zone, "Eliminado" character, "UsuarioID_Create" bigint, "Nombre_Usuario" character varying, "UsuarioID_Update" bigint, "CreateDate" timestamp without time zone, "UpdateDate" timestamp without time zone)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Persona_Externa", T0."ID_Tipo_Documento", "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_ETIQUETA_DOCUMENTO"(TD."ID_Tipo_Documento"), T0."Numero_Documento",
           T0."Apellido_Paterno", T0."Apellido_Materno", T0."Nombres",
           CAST(T0."Apellido_Paterno" || COALESCE(' ' || T0."Apellido_Materno", '') || ', ' || T0."Nombres" AS VARCHAR),
           T0."Fecha_Ultima_Visita", T0."Eliminado", T0."UsuarioID_Create",
           CAST(CASE WHEN T0."UsuarioID_Create" = 0 THEN 'Sistema' ELSE T1."Nombres" || ' ' || T1."Apellido_Paterno" END AS VARCHAR),
           T0."UsuarioID_Update", T0."CreateDate", T0."UpdateDate"
      FROM "CAF_Persona_Externa" T0
      LEFT JOIN "CAF_GOVERNANCE"."Catalogo_Tipo_Documento" TD ON TD."ID_Tipo_Documento" = T0."ID_Tipo_Documento"
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" T1                 ON T1."UsuarioID" = T0."UsuarioID_Create"
     WHERE ("HV_Incluir_Eliminados" = 'Y' OR T0."Eliminado" = 'N')
       AND ("HV_Filtro_Nombre" IS NULL OR UPPER(T0."Apellido_Paterno" || ' ' || COALESCE(T0."Apellido_Materno",'') || ' ' || T0."Nombres") LIKE '%' || UPPER(TRIM("HV_Filtro_Nombre")) || '%')
     ORDER BY T0."Apellido_Paterno", T0."Apellido_Materno", T0."Nombres";
END;
$$;

-- Name: ERP_CAF_PORTERIA_CHECKLIST_OBTENER(bigint, bigint, character varying, character, character); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_PORTERIA_CHECKLIST_OBTENER"("HV_UsuarioID" bigint, "HV_ID_Solicitud_Persona" bigint, "HV_Etapa" character varying, "HV_Trae_Equipos" character DEFAULT 'N'::bpchar, "HV_Trae_Herramientas" character DEFAULT 'N'::bpchar) RETURNS TABLE("ID_Catalogo_Item_Checklist" bigint, "Codigo" character varying, "Descripcion" character varying, "Ayuda" character varying, "Es_Critico" character, "Orden" bigint)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE
    lv_sede BIGINT; lv_eq CHAR(1); lv_he CHAR(1);
    lv_etapa VARCHAR(10) := UPPER(TRIM(COALESCE("HV_Etapa", '')));
BEGIN
    -- V1.0 2026-10-17
    SELECT S."ID_Catalogo_Sede", P."Trae_Equipos", P."Trae_Herramientas" INTO lv_sede, lv_eq, lv_he
      FROM "CAF_Solicitud_Persona" P JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = P."ID_Solicitud"
     WHERE P."ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND P."Eliminado" = 'N' AND S."Eliminado" = 'N';
    IF lv_sede IS NULL OR lv_etapa NOT IN ('INGRESO','SALIDA')
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_PORTERIA_REGISTRAR', lv_sede) <> 'Y' THEN
        RETURN;
    END IF;
    IF lv_etapa = 'INGRESO' THEN lv_eq := COALESCE("HV_Trae_Equipos", 'N'); lv_he := COALESCE("HV_Trae_Herramientas", 'N'); END IF;
    RETURN QUERY SELECT * FROM "ERP_CAF_PORTERIA_ITEMS_APLICABLES"("HV_ID_Solicitud_Persona", lv_etapa, lv_eq, lv_he);
END;
$$;

-- Name: ERP_CAF_PORTERIA_FICHA(bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_PORTERIA_FICHA"("HV_UsuarioID" bigint, "HV_ID_Solicitud_Persona" bigint) RETURNS TABLE("ID_Solicitud_Persona" bigint, "ID_Solicitud" bigint, "Codigo" character varying, "ID_Catalogo_Sede" bigint, "Fecha_Hora_Prevista" timestamp without time zone, "Empresa_Visitante" character varying, "Responsable_Nombre" character varying, "Tipo_Documento" character varying, "Numero_Documento" character varying, "Persona_Nombre" character varying, "Estado" character varying, "Fecha_Hora_Ingreso" timestamp without time zone, "Fecha_Hora_Salida" timestamp without time zone, "Acceso_Restringido" character, "Trae_Equipos" character, "Trae_Herramientas" character, "Exige_SCTR" character, "Exige_EPP" character, "Zonas_Nombres" character varying, "Tiene_Respaldo_Equipos" character, "Tiene_Respaldo_Herramientas" character, "Puede_Registrar_Ingreso" character, "Motivo_No_Ingreso" character varying, "Puede_Registrar_Ingreso_Tardio" character, "Puede_Registrar_Salida" character, "Motivo_No_Salida" character varying, "Fuera_Franja" character)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE
    lv_sede BIGINT; lv_puede CHAR(1);
BEGIN
    -- V1.1 2026-11-09 (D-227): + Fuera_Franja ('Y' si el contratista llega fuera de sus días u horario: el ingreso exige desviación)
    -- V1.0 2026-10-17
    SELECT S."ID_Catalogo_Sede" INTO lv_sede
      FROM "CAF_Solicitud_Persona" P JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = P."ID_Solicitud"
     WHERE P."ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND P."Eliminado" = 'N' AND S."Eliminado" = 'N';
    IF lv_sede IS NULL THEN RETURN; END IF;
    IF "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_PORTERIA_REGISTRAR', lv_sede) = 'Y' THEN
        lv_puede := 'Y';
    ELSIF "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_PORTERIA_VER', lv_sede) = 'Y' THEN
        lv_puede := 'N';
    ELSE
        RETURN;
    END IF;

    RETURN QUERY
    SELECT P."ID_Solicitud_Persona", S."ID_Solicitud", S."Codigo", S."ID_Catalogo_Sede",
           S."Fecha_Hora_Prevista", S."Empresa_Visitante",
           CAST(R."Apellido_Paterno" || COALESCE(' ' || R."Apellido_Materno", '') || ', ' || R."Nombres" AS VARCHAR),
           "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_ETIQUETA_DOCUMENTO"(TD."ID_Tipo_Documento"), PE."Numero_Documento",
           CAST(PE."Apellido_Paterno" || COALESCE(' ' || PE."Apellido_Materno", '') || ', ' || PE."Nombres" AS VARCHAR),
           P."Estado", P."Fecha_Hora_Ingreso", P."Fecha_Hora_Salida",
           P."Acceso_Restringido", P."Trae_Equipos", P."Trae_Herramientas",
           S."Exige_SCTR", S."Exige_EPP",
           CAST((SELECT STRING_AGG(ZA."Descripcion", ', ' ORDER BY ZA."Orden", ZA."ID_Catalogo_Zona_Acceso")
                   FROM "CAF_Solicitud_Zona" Z
                   JOIN "Catalogo_Zona_Acceso" ZA ON ZA."ID_Catalogo_Zona_Acceso" = Z."ID_Catalogo_Zona_Acceso"
                  WHERE Z."ID_Solicitud" = S."ID_Solicitud" AND Z."Eliminado" = 'N') AS VARCHAR),
           CAST(CASE WHEN EXISTS (SELECT 1 FROM "CAF_Respaldo_Persona" RP JOIN "CAF_Respaldo" RS ON RS."ID_Respaldo" = RP."ID_Respaldo"
                                   WHERE RP."ID_Solicitud_Persona" = P."ID_Solicitud_Persona" AND RP."Eliminado" = 'N'
                                     AND RS."Eliminado" = 'N' AND RS."Categoria" = 'EQUIPOS') THEN 'Y' ELSE 'N' END AS CHAR(1)),
           CAST(CASE WHEN EXISTS (SELECT 1 FROM "CAF_Respaldo_Persona" RP JOIN "CAF_Respaldo" RS ON RS."ID_Respaldo" = RP."ID_Respaldo"
                                   WHERE RP."ID_Solicitud_Persona" = P."ID_Solicitud_Persona" AND RP."Eliminado" = 'N'
                                     AND RS."Eliminado" = 'N' AND RS."Categoria" = 'HERRAMIENTAS_MATERIALES') THEN 'Y' ELSE 'N' END AS CHAR(1)),
           CAST(CASE WHEN lv_puede = 'Y' THEN RI."Permitido" ELSE 'N' END AS CHAR(1)),
           CAST(CASE WHEN lv_puede <> 'Y' THEN 'Solo tiene permiso de consulta.' WHEN RI."Permitido" = 'Y' THEN NULL ELSE RI."Mensaje" END AS VARCHAR),
           CAST(CASE WHEN lv_puede = 'Y' AND RT."Permitido" = 'Y' AND RI."Permitido" <> 'Y' THEN 'Y' ELSE 'N' END AS CHAR(1)),
           CAST(CASE WHEN lv_puede = 'Y' THEN RS."Permitido" ELSE 'N' END AS CHAR(1)),
           CAST(CASE WHEN lv_puede <> 'Y' THEN 'Solo tiene permiso de consulta.' WHEN RS."Permitido" = 'Y' THEN NULL ELSE RS."Mensaje" END AS VARCHAR),
           CAST(CASE WHEN "ERP_CAF_FN_FRANJA_ESTADO"(S."ID_Solicitud", CAST(CURRENT_TIMESTAMP AS TIMESTAMP)) = 'FUERA' THEN 'Y' ELSE 'N' END AS CHAR(1))
      FROM "CAF_Solicitud_Persona" P
      JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = P."ID_Solicitud"
      JOIN "CAF_Persona_Externa" PE ON PE."ID_Persona_Externa" = P."ID_Persona_Externa"
      LEFT JOIN "CAF_GOVERNANCE"."Catalogo_Tipo_Documento" TD ON TD."ID_Tipo_Documento" = PE."ID_Tipo_Documento"
      LEFT JOIN "CAF_GOVERNANCE"."Personal" R ON R."ID_Personal" = S."ID_Personal_Responsable"
      CROSS JOIN LATERAL "ERP_CAF_PORTERIA_REGLA_MOVIMIENTO"(P."ID_Solicitud_Persona", 'INGRESO', 'N') RI
      CROSS JOIN LATERAL "ERP_CAF_PORTERIA_REGLA_MOVIMIENTO"(P."ID_Solicitud_Persona", 'INGRESO', 'Y') RT
      CROSS JOIN LATERAL "ERP_CAF_PORTERIA_REGLA_MOVIMIENTO"(P."ID_Solicitud_Persona", 'SALIDA', 'N') RS
     WHERE P."ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona";
END;
$$;

-- Name: ERP_CAF_PORTERIA_INGRESO_REGISTRAR(bigint, character varying, character, character, character varying, character varying, bigint, bigint, character varying, character varying, timestamp without time zone, bigint, bigint, bigint, character varying, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_PORTERIA_INGRESO_REGISTRAR"(IN "HV_ID_Solicitud_Persona" bigint, IN "HV_Items" character varying, IN "HV_Trae_Equipos" character, IN "HV_Trae_Herramientas" character, IN "HV_Observacion" character varying, IN "HV_Desv_Descripcion" character varying, IN "HV_ID_Coordinador" bigint, IN "HV_ID_Tratamiento" bigint, IN "HV_Tratamiento_Detalle" character varying, IN "HV_Resultado_Elegido" character varying, IN "HV_Fecha_Hora_Hecho" timestamp without time zone, IN "HV_UsuarioID" bigint, INOUT "HV_ID_Registro_Acceso_Result" bigint DEFAULT NULL::bigint, INOUT "HV_ID_Desviacion_Result" bigint DEFAULT NULL::bigint, INOUT "HV_Resultado_Result" character varying DEFAULT NULL::character varying, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_n        INT := 0;
    lv_sede     BIGINT;
    lv_sol      BIGINT;
    lv_codsol   VARCHAR(20);
    lv_prevista TIMESTAMP;
    lv_nombre   VARCHAR(400);
    lv_trae_eq  CHAR(1) := COALESCE("HV_Trae_Equipos", 'N');
    lv_trae_h   CHAR(1) := COALESCE("HV_Trae_Herramientas", 'N');
    lv_tardio   CHAR(1) := 'N';
    lv_hecho    TIMESTAMP;
    lv_lista    VARCHAR(2100);
    lv_tokens   INT;
    lv_aplic    INT;
    lv_cubre    INT;
    lv_incumple INT;
    lv_critico  INT;
    lv_res      VARCHAR(30);
    lv_reg      BIGINT;
    lv_des      BIGINT := 0;
    lv_perm     CHAR(1);
    lv_cod_r    INT;
    lv_msg_r    VARCHAR(250);
    lv_c        INT;
    lv_m        VARCHAR(250);
    lv_estado   VARCHAR(20);
    lv_franja   CHAR(1) := 'N';
    lv_fuera    BOOLEAN := FALSE;
    lv_desc     VARCHAR(2100);
BEGIN
    -- V1.1 2026-11-09 (D-227): contratista con franja: ingresos repetidos y desviación si llega fuera de franja
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_PORTERIA_INGRESO_REGISTRAR';
    "HV_ID_Registro_Acceso_Result" := 0;
    "HV_ID_Desviacion_Result" := 0;
    "HV_Resultado_Result" := NULL;
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        IF lv_trae_eq NOT IN ('Y','N') OR lv_trae_h NOT IN ('Y','N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Equipos y herramientas deben ser Y o N.'; RETURN;
        END IF;
        -- Serializa por persona: dos vigilantes sobre la misma persona no se pisan
        UPDATE "CAF_Solicitud_Persona" SET "UpdateDate" = "UpdateDate" WHERE "ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona";
        SELECT COUNT(*), MAX(S."ID_Catalogo_Sede"), MAX(S."ID_Solicitud"), MAX(S."Codigo"), MAX(S."Fecha_Hora_Prevista"),
               MAX(PE."Apellido_Paterno" || COALESCE(' ' || PE."Apellido_Materno", '') || ', ' || PE."Nombres")
          INTO lv_n, lv_sede, lv_sol, lv_codsol, lv_prevista, lv_nombre
          FROM "CAF_Solicitud_Persona" P
          JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = P."ID_Solicitud" AND S."Eliminado" = 'N'
          JOIN "CAF_Persona_Externa" PE ON PE."ID_Persona_Externa" = P."ID_Persona_Externa"
         WHERE P."ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND P."Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'La persona no figura en ninguna solicitud.'; RETURN;
        END IF;
        IF "ERP_CAF_FN_PORTERIA_PERMISO"("HV_UsuarioID", "HV_ID_Solicitud_Persona", lv_sede) <> 'Y' THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'No tiene permiso para registrar ingresos en esta sede.'; RETURN;
        END IF;

        -- Registro tardío: la hora del hecho la indica Vigilancia (RN-18)
        IF "HV_Fecha_Hora_Hecho" IS NOT NULL THEN
            lv_tardio := 'Y';
            lv_hecho  := "HV_Fecha_Hora_Hecho";
            IF lv_hecho > CURRENT_TIMESTAMP THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La hora indicada es futura.'; RETURN;
            END IF;
            IF "ERP_CAF_FN_ES_FRANJA"(lv_sol) = 'Y' THEN
                IF NOT EXISTS (SELECT 1 FROM "CAF_Solicitud_Dia" D WHERE D."ID_Solicitud" = lv_sol AND D."Eliminado" = 'N' AND D."Fecha" = CAST(lv_hecho AS DATE)) THEN
                    "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La fecha del registro tardío debe ser uno de los días autorizados.'; RETURN;
                END IF;
            ELSIF CAST(lv_hecho AS DATE) <> CAST(lv_prevista AS DATE) THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La fecha del registro tardío debe ser la de la visita.'; RETURN;
            END IF;
            IF "HV_Observacion" IS NULL OR LENGTH(TRIM("HV_Observacion")) = 0 THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Explique por qué el registro es tardío.'; RETURN;
            END IF;
        ELSE
            lv_hecho := CURRENT_TIMESTAMP;
        END IF;
        IF "HV_Observacion" IS NOT NULL AND LENGTH(TRIM("HV_Observacion")) > 1000 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La observación no puede superar 1000 caracteres.'; RETURN;
        END IF;

        -- La regla única: ¿puede ingresar?
        SELECT R."Permitido", R."Codigo_Resp", R."Mensaje" INTO lv_perm, lv_cod_r, lv_msg_r
          FROM "ERP_CAF_PORTERIA_REGLA_MOVIMIENTO"("HV_ID_Solicitud_Persona", 'INGRESO', lv_tardio) R;
        IF lv_perm <> 'Y' THEN
            "HV_Codigo_Resp" := lv_cod_r; "HV_Mensaje" := lv_msg_r; RETURN;
        END IF;

        -- D-227: ¿llega fuera de la franja autorizada? (solo contratistas con días; el registro tardío ya validó su fecha)
        lv_franja := "ERP_CAF_FN_ES_FRANJA"(lv_sol);
        lv_fuera  := (lv_franja = 'Y' AND lv_tardio = 'N' AND "ERP_CAF_FN_FRANJA_ESTADO"(lv_sol, lv_hecho) = 'FUERA');
        lv_desc   := "HV_Desv_Descripcion";

        -- Checklist: todos los ítems aplicables, ni uno más ni uno menos
        lv_lista  := ',' || REPLACE(UPPER(COALESCE("HV_Items", '')), ' ', '') || ',';
        lv_tokens := CASE WHEN LENGTH(REPLACE(lv_lista, ',', '')) = 0 THEN 0
                          ELSE LENGTH(lv_lista) - LENGTH(REPLACE(lv_lista, ',', '')) - 1 END;
        SELECT COUNT(*),
               SUM(CASE WHEN lv_lista LIKE '%,' || CAST(A."ID_Catalogo_Item_Checklist" AS VARCHAR) || ':Y,%'
                          OR lv_lista LIKE '%,' || CAST(A."ID_Catalogo_Item_Checklist" AS VARCHAR) || ':N,%' THEN 1 ELSE 0 END),
               SUM(CASE WHEN lv_lista LIKE '%,' || CAST(A."ID_Catalogo_Item_Checklist" AS VARCHAR) || ':N,%' THEN 1 ELSE 0 END),
               SUM(CASE WHEN lv_lista LIKE '%,' || CAST(A."ID_Catalogo_Item_Checklist" AS VARCHAR) || ':N,%' AND A."Es_Critico" = 'Y' THEN 1 ELSE 0 END)
          INTO lv_aplic, lv_cubre, lv_incumple, lv_critico
          FROM "ERP_CAF_PORTERIA_ITEMS_APLICABLES"("HV_ID_Solicitud_Persona", 'INGRESO', lv_trae_eq, lv_trae_h) A;
        lv_cubre := COALESCE(lv_cubre, 0); lv_incumple := COALESCE(lv_incumple, 0); lv_critico := COALESCE(lv_critico, 0);
        IF lv_aplic = 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'No hay ítems de checklist configurados para este tipo de acceso.'; RETURN;
        END IF;
        IF lv_cubre <> lv_aplic OR lv_tokens <> lv_aplic THEN
            "HV_Codigo_Resp" := 400;
            "HV_Mensaje" := 'Responda todos los ítems del checklist, ni más ni menos, con el formato id:Y o id:N.'; RETURN;
        END IF;

        IF lv_incumple = 0 AND NOT lv_fuera THEN
            IF ("HV_Desv_Descripcion" IS NOT NULL AND LENGTH(TRIM("HV_Desv_Descripcion")) > 0) OR "HV_ID_Tratamiento" IS NOT NULL THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Todos los ítems cumplen: no corresponde registrar una desviación.'; RETURN;
            END IF;
            lv_res := 'INGRESA';
        ELSE
            IF "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_DESVIACION_REGISTRAR', lv_sede) <> 'Y' THEN
                "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'No tiene permiso para registrar desviaciones en esta sede.'; RETURN;
            END IF;
            CALL "ERP_CAF_DESVIACION_VALIDAR"('INGRESO', "HV_Desv_Descripcion", "HV_ID_Coordinador", "HV_ID_Tratamiento",
                 "HV_Tratamiento_Detalle", "HV_Resultado_Elegido", lv_sede, lv_res, lv_c, lv_m);
            IF lv_c <> 100 THEN "HV_Codigo_Resp" := lv_c; "HV_Mensaje" := lv_m; RETURN; END IF;
            IF lv_critico > 0 AND lv_res <> 'NO_INGRESA' THEN
                "HV_Codigo_Resp" := 101;
                "HV_Mensaje" := 'Un ítem crítico no se cumple (identidad): el ingreso debe denegarse.'; RETURN;
            END IF;
            IF lv_fuera THEN
                lv_desc := 'Ingreso fuera de la franja autorizada. ' || COALESCE(TRIM("HV_Desv_Descripcion"), '');
            END IF;
        END IF;

        -- Quien trae equipos o herramientas y entra necesita su respaldo registrado (RN-14)
        IF lv_res IN ('INGRESA','INGRESA_RESTRINGIDO') THEN
            IF lv_trae_eq = 'Y' AND NOT EXISTS (
                   SELECT 1 FROM "CAF_Respaldo_Persona" RP JOIN "CAF_Respaldo" RS ON RS."ID_Respaldo" = RP."ID_Respaldo"
                    WHERE RP."ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND RP."Eliminado" = 'N'
                      AND RS."Eliminado" = 'N' AND RS."Categoria" = 'EQUIPOS') THEN
                "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Registre primero el respaldo de los equipos (formato G-FSCA-009).'; RETURN;
            END IF;
            IF lv_trae_h = 'Y' AND NOT EXISTS (
                   SELECT 1 FROM "CAF_Respaldo_Persona" RP JOIN "CAF_Respaldo" RS ON RS."ID_Respaldo" = RP."ID_Respaldo"
                    WHERE RP."ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND RP."Eliminado" = 'N'
                      AND RS."Eliminado" = 'N' AND RS."Categoria" = 'HERRAMIENTAS_MATERIALES') THEN
                "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Registre primero el respaldo de herramientas o materiales (guía de remisión o G-FSCA-010).'; RETURN;
            END IF;
        END IF;

        -- Se escribe el movimiento y su checklist
        INSERT INTO "CAF_Registro_Acceso" ("ID_Solicitud_Persona","ID_Catalogo_Sede","Tipo_Movimiento","Resultado","Fecha_Hora",
                                           "Es_Registro_Tardio","ID_Usuario_Vigilante","Observacion","UsuarioID_Create")
        VALUES ("HV_ID_Solicitud_Persona", lv_sede, 'INGRESO', lv_res, lv_hecho, lv_tardio, "HV_UsuarioID",
                NULLIF(TRIM(COALESCE("HV_Observacion", '')), ''), "HV_UsuarioID")
        RETURNING "ID_Registro_Acceso" INTO lv_reg;

        INSERT INTO "CAF_Registro_Checklist" ("ID_Registro_Acceso","ID_Catalogo_Item_Checklist","Cumple","UsuarioID_Create")
        SELECT lv_reg, A."ID_Catalogo_Item_Checklist",
               CASE WHEN lv_lista LIKE '%,' || CAST(A."ID_Catalogo_Item_Checklist" AS VARCHAR) || ':Y,%' THEN 'Y' ELSE 'N' END,
               "HV_UsuarioID"
          FROM "ERP_CAF_PORTERIA_ITEMS_APLICABLES"("HV_ID_Solicitud_Persona", 'INGRESO', lv_trae_eq, lv_trae_h) A;

        IF lv_incumple > 0 OR lv_fuera THEN
            CALL "ERP_CAF_DESVIACION_CREAR"(lv_reg, lv_sol, lv_desc, "HV_ID_Coordinador", "HV_ID_Tratamiento",
                 "HV_Tratamiento_Detalle", lv_res, "HV_UsuarioID", lv_des, lv_c, lv_m);
            IF lv_c <> 100 THEN RAISE EXCEPTION 'desviacion: %', lv_m; END IF;
        END IF;

        -- La persona: resumen para las pantallas (D-18)
        lv_estado := CASE WHEN lv_res = 'NO_INGRESA' THEN 'DENEGADA' ELSE 'DENTRO' END;
        UPDATE "CAF_Solicitud_Persona"
           SET "Estado" = lv_estado,
               "Acceso_Restringido" = CASE WHEN lv_res = 'INGRESA_RESTRINGIDO' THEN 'Y' ELSE 'N' END,
               "Trae_Equipos"      = CASE WHEN lv_res = 'NO_INGRESA' THEN 'N' ELSE lv_trae_eq END,
               "Trae_Herramientas" = CASE WHEN lv_res = 'NO_INGRESA' THEN 'N' ELSE lv_trae_h END,
               "Fecha_Hora_Ingreso" = CASE WHEN lv_res = 'NO_INGRESA' THEN NULL ELSE lv_hecho END,
               "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona";

        CALL "ERP_CAF_EVENTO_REGISTRAR"('REGISTRO_ACCESO', lv_reg, lv_sol,
             CASE WHEN lv_res = 'NO_INGRESA' THEN 'DENEGAR' ELSE 'INGRESO' END,
             lv_nombre || ' · ' || lv_res || CASE WHEN lv_tardio = 'Y' THEN ' · registro tardío' ELSE '' END,
             "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'evento: %', lv_m; END IF;

        "HV_ID_Registro_Acceso_Result" := lv_reg;
        "HV_ID_Desviacion_Result" := lv_des;
        "HV_Resultado_Result" := lv_res;
        "HV_Codigo_Resp" := 100;
        "HV_Mensaje" := CASE lv_res WHEN 'INGRESA' THEN 'Ingreso registrado.'
                                    WHEN 'INGRESA_RESTRINGIDO' THEN 'Ingreso registrado con restricción a la zona administrativa.'
                                    ELSE 'Ingreso denegado y registrado.' END;
    EXCEPTION WHEN OTHERS THEN
        "HV_ID_Registro_Acceso_Result" := 0; "HV_ID_Desviacion_Result" := 0; "HV_Resultado_Result" := NULL;
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_PORTERIA_INGRESO_REGISTRAR';
    END;
END;
$$;

-- Name: ERP_CAF_PORTERIA_ITEMS_APLICABLES(bigint, character varying, character, character); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_PORTERIA_ITEMS_APLICABLES"("HV_ID_Solicitud_Persona" bigint, "HV_Etapa" character varying, "HV_Trae_Equipos" character, "HV_Trae_Herramientas" character) RETURNS TABLE("ID_Catalogo_Item_Checklist" bigint, "Codigo" character varying, "Descripcion" character varying, "Ayuda" character varying, "Es_Critico" character, "Orden" bigint)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.2 2026-11-11 (subtipo por asignación, D-232) · V1.1 (SOLO_AYUDANTE) · V1.0 2026-10-17
    RETURN QUERY
    SELECT I."ID_Catalogo_Item_Checklist", I."Codigo", I."Descripcion", I."Ayuda", I."Es_Critico", I."Orden"
      FROM "CAF_Solicitud_Persona" P
      JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = P."ID_Solicitud"
      JOIN "Tipo_Acceso_Item_Checklist" T ON T."ID_Catalogo_Tipo_Acceso" = S."ID_Catalogo_Tipo_Acceso" AND T."Eliminado" = 'N'
      JOIN "Catalogo_Item_Checklist" I ON I."ID_Catalogo_Item_Checklist" = T."ID_Catalogo_Item_Checklist"
                                      AND I."Eliminado" = 'N' AND I."Activo" = 'Y'
     WHERE P."ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona"
       AND I."Etapa" = UPPER(TRIM(COALESCE("HV_Etapa", '')))
       AND (T."ID_Tipo_Acceso_Subtipo" IS NULL OR T."ID_Tipo_Acceso_Subtipo" = "ERP_CAF_FN_SUBTIPO_PERSONA"(P."ID_Solicitud_Persona"))   -- D-232: ítem solo para un subtipo
       AND (I."Condicion" = 'SIEMPRE'
            OR (I."Condicion" = 'ZONA_EXIGE_SCTR'   AND S."Exige_SCTR" = 'Y')
            OR (I."Condicion" = 'ZONA_EXIGE_EPP'    AND S."Exige_EPP" = 'Y')
            OR (I."Condicion" = 'TRAE_EQUIPOS'      AND COALESCE("HV_Trae_Equipos", 'N') = 'Y')
            OR (I."Condicion" = 'TRAE_HERRAMIENTAS' AND COALESCE("HV_Trae_Herramientas", 'N') = 'Y'))
     ORDER BY I."Orden", I."ID_Catalogo_Item_Checklist";
END;
$$;

-- Name: ERP_CAF_PORTERIA_MOVIMIENTOS_LISTAR(bigint, bigint, date, date, character varying, character varying); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_PORTERIA_MOVIMIENTOS_LISTAR"("HV_UsuarioID" bigint, "HV_ID_Catalogo_Sede" bigint, "HV_Fecha_Desde" date DEFAULT NULL::date, "HV_Fecha_Hasta" date DEFAULT NULL::date, "HV_Tipo" character varying DEFAULT NULL::character varying, "HV_Texto" character varying DEFAULT NULL::character varying) RETURNS TABLE("ID_Registro_Acceso" bigint, "ID_Solicitud_Persona" bigint, "ID_Solicitud" bigint, "Codigo_Solicitud" character varying, "Fecha_Hora" timestamp without time zone, "Tipo_Movimiento" character varying, "Resultado" character varying, "Es_Registro_Tardio" character, "Tipo_Documento" character varying, "Numero_Documento" character varying, "Persona_Nombre" character varying, "Empresa_Visitante" character varying, "Vigilante_Nombre" character varying, "Observacion" character varying, "Tiene_Desviacion" character, "Codigo_Desviacion" character varying)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE
    lv_d1  DATE := COALESCE("HV_Fecha_Desde", CURRENT_DATE);
    lv_d2  DATE := COALESCE("HV_Fecha_Hasta", COALESCE("HV_Fecha_Desde", CURRENT_DATE));
    lv_tip VARCHAR(10) := UPPER(TRIM(COALESCE("HV_Tipo", '')));
    lv_txt VARCHAR(300) := "ERP_CAF_FN_NORMALIZAR"(TRIM(COALESCE("HV_Texto", '')));
BEGIN
    -- V1.0 2026-10-17
    IF "HV_ID_Catalogo_Sede" IS NULL OR NOT (
          "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_PORTERIA_VER', "HV_ID_Catalogo_Sede") = 'Y'
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_PORTERIA_REGISTRAR', "HV_ID_Catalogo_Sede") = 'Y'
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_REPORTE_VER', "HV_ID_Catalogo_Sede") = 'Y') THEN
        RETURN;
    END IF;
    IF lv_d2 < lv_d1 THEN RETURN; END IF;
    RETURN QUERY
    SELECT A."ID_Registro_Acceso", A."ID_Solicitud_Persona", S."ID_Solicitud", S."Codigo", A."Fecha_Hora",
           A."Tipo_Movimiento", A."Resultado", A."Es_Registro_Tardio",
           "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_ETIQUETA_DOCUMENTO"(TD."ID_Tipo_Documento"), PE."Numero_Documento",
           CAST(PE."Apellido_Paterno" || COALESCE(' ' || PE."Apellido_Materno", '') || ', ' || PE."Nombres" AS VARCHAR),
           S."Empresa_Visitante",
           CAST(U."Apellido_Paterno" || COALESCE(' ' || U."Apellido_Materno", '') || ', ' || U."Nombres" AS VARCHAR),
           A."Observacion",
           CAST(CASE WHEN D."ID_Desviacion" IS NULL THEN 'N' ELSE 'Y' END AS CHAR(1)), D."Codigo"
      FROM "CAF_Registro_Acceso" A
      JOIN "CAF_Solicitud_Persona" P ON P."ID_Solicitud_Persona" = A."ID_Solicitud_Persona"
      JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = P."ID_Solicitud"
      JOIN "CAF_Persona_Externa" PE ON PE."ID_Persona_Externa" = P."ID_Persona_Externa"
      LEFT JOIN "CAF_GOVERNANCE"."Catalogo_Tipo_Documento" TD ON TD."ID_Tipo_Documento" = PE."ID_Tipo_Documento"
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" U ON U."UsuarioID" = A."ID_Usuario_Vigilante"
      LEFT JOIN "CAF_Desviacion" D ON D."ID_Registro_Acceso" = A."ID_Registro_Acceso" AND D."Eliminado" = 'N'
     WHERE A."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede" AND A."Eliminado" = 'N'
       AND CAST(A."Fecha_Hora" AS DATE) BETWEEN lv_d1 AND lv_d2
       AND (lv_tip = '' OR A."Tipo_Movimiento" = lv_tip)
       AND (lv_txt = '' OR "ERP_CAF_FN_NORMALIZAR"(PE."Numero_Documento" || ' ' || PE."Apellido_Paterno" || ' ' || COALESCE(PE."Apellido_Materno", '')
                                                    || ' ' || PE."Nombres" || ' ' || COALESCE(S."Empresa_Visitante", '') || ' ' || S."Codigo") LIKE '%' || lv_txt || '%')
     ORDER BY A."Fecha_Hora" DESC, A."ID_Registro_Acceso" DESC;
END;
$$;

-- Name: ERP_CAF_PORTERIA_NO_SE_PRESENTO_MARCAR(date, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_PORTERIA_NO_SE_PRESENTO_MARCAR"(IN "HV_Fecha_Corte" date, IN "HV_UsuarioID" bigint, INOUT "HV_Cantidad_Result" bigint DEFAULT NULL::bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_corte DATE := COALESCE("HV_Fecha_Corte", CURRENT_DATE);
    lv_id    BIGINT := 0;
    lv_sol   BIGINT;
    lv_nom   VARCHAR(400);
    lv_cant  BIGINT := 0;
    lv_c     INT;
    lv_m     VARCHAR(250);
BEGIN
    -- V1.0 2026-10-17
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_PORTERIA_NO_SE_PRESENTO_MARCAR';
    "HV_Cantidad_Result" := 0;
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" <> 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Solo el proceso automático (usuario 0) puede cerrar el día.'; RETURN;
        END IF;
        IF lv_corte > CURRENT_DATE THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La fecha de corte no puede ser futura.'; RETURN;
        END IF;

        LOOP
            SELECT MIN(P."ID_Solicitud_Persona") INTO lv_id
              FROM "CAF_Solicitud_Persona" P
              JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = P."ID_Solicitud" AND S."Eliminado" = 'N' AND S."Estado" <> 'CANCELADA'
             WHERE P."ID_Solicitud_Persona" > lv_id AND P."Eliminado" = 'N' AND P."Estado" = 'ESPERADA' AND P."Aprobacion" = 'APROBADA'
               AND ((NOT EXISTS (SELECT 1 FROM "CAF_Solicitud_Dia" D0 WHERE D0."ID_Solicitud" = S."ID_Solicitud" AND D0."Eliminado" = 'N')
                     AND CAST(S."Fecha_Hora_Prevista" AS DATE) < lv_corte)
                 -- D-227: contratista con franja: solo cuando terminó su ÚLTIMO día y nunca ingresó
                 OR (EXISTS (SELECT 1 FROM "CAF_Solicitud_Dia" D1 WHERE D1."ID_Solicitud" = S."ID_Solicitud" AND D1."Eliminado" = 'N')
                     AND (SELECT MAX(D2."Fecha") FROM "CAF_Solicitud_Dia" D2 WHERE D2."ID_Solicitud" = S."ID_Solicitud" AND D2."Eliminado" = 'N') < lv_corte
                     AND NOT EXISTS (SELECT 1 FROM "CAF_Registro_Acceso" R WHERE R."ID_Solicitud_Persona" = P."ID_Solicitud_Persona"
                                        AND R."Tipo_Movimiento" = 'INGRESO' AND R."Resultado" IN ('INGRESA','INGRESA_RESTRINGIDO') AND R."Eliminado" = 'N')));
            EXIT WHEN lv_id IS NULL;

            UPDATE "CAF_Solicitud_Persona"
               SET "Estado" = 'NO_SE_PRESENTO', "UsuarioID_Update" = 0, "UpdateDate" = CURRENT_TIMESTAMP
             WHERE "ID_Solicitud_Persona" = lv_id;
            SELECT MAX(P."ID_Solicitud"), MAX(PE."Apellido_Paterno" || COALESCE(' ' || PE."Apellido_Materno", '') || ', ' || PE."Nombres")
              INTO lv_sol, lv_nom
              FROM "CAF_Solicitud_Persona" P JOIN "CAF_Persona_Externa" PE ON PE."ID_Persona_Externa" = P."ID_Persona_Externa"
             WHERE P."ID_Solicitud_Persona" = lv_id;
            CALL "ERP_CAF_EVENTO_REGISTRAR"('SOLICITUD_PERSONA', lv_id, lv_sol, 'NO_SE_PRESENTO', lv_nom, 0, lv_c, lv_m);
            IF lv_c <> 100 THEN RAISE EXCEPTION 'evento: %', lv_m; END IF;
            lv_cant := lv_cant + 1;
        END LOOP;

        -- D-227: contratista con franja terminada que ingresó alguna vez y quedó ESPERADA (le sobraban días): cierra como SALIO
        UPDATE "CAF_Solicitud_Persona" P
           SET "Estado" = 'SALIO', "UsuarioID_Update" = 0, "UpdateDate" = CURRENT_TIMESTAMP
         WHERE P."Eliminado" = 'N' AND P."Estado" = 'ESPERADA' AND P."Aprobacion" = 'APROBADA'
           AND (SELECT MAX(D2."Fecha") FROM "CAF_Solicitud_Dia" D2 WHERE D2."ID_Solicitud" = P."ID_Solicitud" AND D2."Eliminado" = 'N') < lv_corte
           AND EXISTS (SELECT 1 FROM "CAF_Registro_Acceso" R WHERE R."ID_Solicitud_Persona" = P."ID_Solicitud_Persona"
                          AND R."Tipo_Movimiento" = 'INGRESO' AND R."Resultado" IN ('INGRESA','INGRESA_RESTRINGIDO') AND R."Eliminado" = 'N');

        "HV_Cantidad_Result" := lv_cant;
        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := CASE WHEN lv_cant = 0 THEN 'No había personas por marcar.'
                                 ELSE 'Se marcaron ' || CAST(lv_cant AS VARCHAR) || ' persona(s) como «no se presentó».' END;
    EXCEPTION WHEN OTHERS THEN
        "HV_Cantidad_Result" := 0;
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_PORTERIA_NO_SE_PRESENTO_MARCAR';
    END;
END;
$$;

-- Name: ERP_CAF_PORTERIA_REGISTRO_CHECKLIST_LISTAR(bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_PORTERIA_REGISTRO_CHECKLIST_LISTAR"("HV_UsuarioID" bigint, "HV_ID_Registro_Acceso" bigint) RETURNS TABLE("ID_Catalogo_Item_Checklist" bigint, "Codigo" character varying, "Descripcion" character varying, "Es_Critico" character, "Cumple" character, "Orden" bigint)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE lv_sede BIGINT;
BEGIN
    -- V1.0 2026-10-17
    SELECT A."ID_Catalogo_Sede" INTO lv_sede FROM "CAF_Registro_Acceso" A
     WHERE A."ID_Registro_Acceso" = "HV_ID_Registro_Acceso" AND A."Eliminado" = 'N';
    IF lv_sede IS NULL OR NOT (
          "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_PORTERIA_VER', lv_sede) = 'Y'
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_PORTERIA_REGISTRAR', lv_sede) = 'Y'
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_REPORTE_VER', lv_sede) = 'Y') THEN
        RETURN;
    END IF;
    RETURN QUERY
    SELECT I."ID_Catalogo_Item_Checklist", I."Codigo", I."Descripcion", I."Es_Critico", C."Cumple", I."Orden"
      FROM "CAF_Registro_Checklist" C
      JOIN "Catalogo_Item_Checklist" I ON I."ID_Catalogo_Item_Checklist" = C."ID_Catalogo_Item_Checklist"
     WHERE C."ID_Registro_Acceso" = "HV_ID_Registro_Acceso" AND C."Eliminado" = 'N'
     ORDER BY I."Orden", I."ID_Catalogo_Item_Checklist";
END;
$$;

-- Name: ERP_CAF_PORTERIA_REGISTRO_DETALLE(bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_PORTERIA_REGISTRO_DETALLE"("HV_UsuarioID" bigint, "HV_ID_Registro_Acceso" bigint) RETURNS TABLE("ID_Registro_Acceso" bigint, "ID_Solicitud_Persona" bigint, "ID_Solicitud" bigint, "Codigo_Solicitud" character varying, "ID_Catalogo_Sede" bigint, "Fecha_Hora" timestamp without time zone, "Fecha_Hora_Sistema" timestamp without time zone, "Tipo_Movimiento" character varying, "Resultado" character varying, "Es_Registro_Tardio" character, "Persona_Nombre" character varying, "Numero_Documento" character varying, "Empresa_Visitante" character varying, "Vigilante_Nombre" character varying, "Observacion" character varying, "ID_Desviacion" bigint, "Codigo_Desviacion" character varying)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE lv_sede BIGINT;
BEGIN
    -- V1.0 2026-10-17
    SELECT A."ID_Catalogo_Sede" INTO lv_sede FROM "CAF_Registro_Acceso" A
     WHERE A."ID_Registro_Acceso" = "HV_ID_Registro_Acceso" AND A."Eliminado" = 'N';
    IF lv_sede IS NULL OR NOT (
          "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_PORTERIA_VER', lv_sede) = 'Y'
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_PORTERIA_REGISTRAR', lv_sede) = 'Y'
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_REPORTE_VER', lv_sede) = 'Y') THEN
        RETURN;
    END IF;
    RETURN QUERY
    SELECT A."ID_Registro_Acceso", A."ID_Solicitud_Persona", S."ID_Solicitud", S."Codigo", A."ID_Catalogo_Sede",
           A."Fecha_Hora", A."Fecha_Hora_Sistema", A."Tipo_Movimiento", A."Resultado", A."Es_Registro_Tardio",
           CAST(PE."Apellido_Paterno" || COALESCE(' ' || PE."Apellido_Materno", '') || ', ' || PE."Nombres" AS VARCHAR),
           PE."Numero_Documento", S."Empresa_Visitante",
           CAST(U."Apellido_Paterno" || COALESCE(' ' || U."Apellido_Materno", '') || ', ' || U."Nombres" AS VARCHAR),
           A."Observacion", D."ID_Desviacion", D."Codigo"
      FROM "CAF_Registro_Acceso" A
      JOIN "CAF_Solicitud_Persona" P ON P."ID_Solicitud_Persona" = A."ID_Solicitud_Persona"
      JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = P."ID_Solicitud"
      JOIN "CAF_Persona_Externa" PE ON PE."ID_Persona_Externa" = P."ID_Persona_Externa"
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" U ON U."UsuarioID" = A."ID_Usuario_Vigilante"
      LEFT JOIN "CAF_Desviacion" D ON D."ID_Registro_Acceso" = A."ID_Registro_Acceso" AND D."Eliminado" = 'N'
     WHERE A."ID_Registro_Acceso" = "HV_ID_Registro_Acceso";
END;
$$;

-- Name: ERP_CAF_PORTERIA_REGLA_MOVIMIENTO(bigint, character varying, character); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_PORTERIA_REGLA_MOVIMIENTO"("HV_ID_Solicitud_Persona" bigint, "HV_Etapa" character varying, "HV_Tardio" character DEFAULT 'N'::bpchar) RETURNS TABLE("Permitido" character, "Codigo_Resp" integer, "Mensaje" character varying)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE
    lv_n      INT := 0;
    lv_est_p  VARCHAR(20);
    lv_apr    VARCHAR(20);
    lv_est_s  VARCHAR(20);
    lv_fecha  DATE;
    lv_etapa  VARCHAR(10) := UPPER(TRIM(COALESCE("HV_Etapa", '')));
    lv_msg    VARCHAR(250) := NULL;
    lv_cod    INT := 100;
    lv_sol    BIGINT;
    lv_franja CHAR(1) := 'N';
BEGIN
    -- V1.1 2026-11-09 (D-227): contratista con franja de días: la fecha no bloquea (fuera de franja = desviación)
    SELECT COUNT(*), MAX(P."Estado"), MAX(P."Aprobacion"), MAX(S."Estado"), MAX(CAST(S."Fecha_Hora_Prevista" AS DATE)), MAX(S."ID_Solicitud")
      INTO lv_n, lv_est_p, lv_apr, lv_est_s, lv_fecha, lv_sol
      FROM "CAF_Solicitud_Persona" P
      JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = P."ID_Solicitud" AND S."Eliminado" = 'N'
     WHERE P."ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND P."Eliminado" = 'N';

    IF lv_n > 0 THEN lv_franja := "ERP_CAF_FN_ES_FRANJA"(lv_sol); END IF;

    IF lv_n = 0 THEN
        lv_cod := 404; lv_msg := 'La persona no figura en ninguna solicitud.';
    ELSIF lv_etapa NOT IN ('INGRESO','SALIDA') THEN
        lv_cod := 400; lv_msg := 'La etapa debe ser INGRESO o SALIDA.';
    ELSIF lv_est_s = 'CANCELADA' THEN
        lv_cod := 409; lv_msg := 'La solicitud está cancelada.';
    ELSIF lv_etapa = 'INGRESO' THEN
        IF lv_apr <> 'APROBADA' THEN
            lv_cod := 409; lv_msg := 'La persona no está autorizada para ingresar.';
        ELSIF lv_est_p = 'DENTRO' THEN
            lv_cod := 409; lv_msg := 'La persona ya ingresó.';
        ELSIF lv_est_p = 'SALIO' THEN
            lv_cod := 409; lv_msg := 'La persona ya ingresó y salió.';
        ELSIF lv_est_p = 'DENEGADA' THEN
            lv_cod := 409; lv_msg := 'Ya se le denegó el ingreso en esta visita.';
        ELSIF lv_est_p = 'NO_SE_PRESENTO' THEN
            lv_cod := 409; lv_msg := 'La persona figura como «no se presentó».';
        ELSIF lv_franja = 'Y' THEN
            NULL;   -- la franja se evalúa al registrar el ingreso: fuera de ella se exige desviación
        ELSIF COALESCE("HV_Tardio", 'N') = 'Y' THEN
            IF lv_fecha > CURRENT_DATE THEN
                lv_cod := 409; lv_msg := 'La visita todavía no ocurre: no corresponde un registro tardío.';
            END IF;
        ELSIF lv_fecha < CURRENT_DATE THEN
            lv_cod := 409; lv_msg := 'La fecha de la visita ya pasó. Si el ingreso ocurrió y no se registró, use el registro tardío.';
        ELSIF lv_fecha > CURRENT_DATE THEN
            lv_cod := 409; lv_msg := 'La visita es para otra fecha.';
        END IF;
    ELSE
        IF lv_est_p = 'ESPERADA' THEN
            lv_cod := 409; lv_msg := 'La persona aún no ingresó.';
        ELSIF lv_est_p = 'SALIO' THEN
            lv_cod := 409; lv_msg := 'La persona ya salió.';
        ELSIF lv_est_p = 'DENEGADA' THEN
            lv_cod := 409; lv_msg := 'A la persona se le denegó el ingreso.';
        ELSIF lv_est_p = 'NO_SE_PRESENTO' THEN
            lv_cod := 409; lv_msg := 'La persona figura como «no se presentó».';
        END IF;
    END IF;

    RETURN QUERY
    SELECT CAST(CASE WHEN lv_cod = 100 THEN 'Y' ELSE 'N' END AS CHAR(1)), lv_cod,
           CAST(COALESCE(lv_msg, 'Puede registrarse.') AS VARCHAR);
END;
$$;

-- Name: ERP_CAF_PORTERIA_SALIDA_GRUPO(bigint, character varying, character varying, character varying, character varying, bigint, bigint, character varying, character varying, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_PORTERIA_SALIDA_GRUPO"(IN "HV_ID_Solicitud" bigint, IN "HV_IDs_Persona" character varying, IN "HV_Items" character varying, IN "HV_Observacion" character varying, IN "HV_Desv_Descripcion" character varying, IN "HV_ID_Coordinador" bigint, IN "HV_ID_Tratamiento" bigint, IN "HV_Tratamiento_Detalle" character varying, IN "HV_Resultado_Elegido" character varying, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $_$
DECLARE
    lv_arr    BIGINT[];
    lv_id     BIGINT;
    lv_n      INT := 0;
    lv_lista  VARCHAR(2100);
    lv_items  VARCHAR(2000);
    lv_falta  INT;
    lv_reg    BIGINT;
    lv_des    BIGINT;
    lv_res    VARCHAR(30);
    lv_c      INT;
    lv_m      VARCHAR(250);
    lv_nom    VARCHAR(200);
    lv_te     CHAR(1);
    lv_th     CHAR(1);
    lv_cod_f  INT := NULL;
    lv_msg_f  VARCHAR(250) := NULL;
    lv_nombres VARCHAR(1500) := '';
BEGIN
    -- V1.1 2026-11-16 (D-245): + HV_Motivo_Anticipada (salida anticipada, solo sin ingreso vehicular y antes de que Almacén termine)
    -- V1.0 2026-11-09
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_PORTERIA_SALIDA_GRUPO';
    BEGIN
        IF COALESCE(TRIM("HV_IDs_Persona"), '') = '' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Seleccione al menos una persona.'; RETURN;
        END IF;
        IF REPLACE("HV_IDs_Persona", ' ', '') !~ '^[0-9]+(,[0-9]+)*$' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La lista de personas no es válida.'; RETURN;
        END IF;
        lv_arr := CAST(STRING_TO_ARRAY(REPLACE("HV_IDs_Persona", ' ', ''), ',') AS BIGINT[]);
        SELECT COUNT(*) INTO lv_n FROM "CAF_Solicitud_Persona"
         WHERE "ID_Solicitud_Persona" = ANY(lv_arr) AND "ID_Solicitud" = "HV_ID_Solicitud" AND "Eliminado" = 'N';
        IF lv_n <> CARDINALITY(ARRAY(SELECT DISTINCT X FROM UNNEST(lv_arr) AS X)) THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'Alguna de las personas no pertenece a esta entrega.'; RETURN;
        END IF;
        lv_lista := ',' || REPLACE(UPPER(COALESCE("HV_Items", '')), ' ', '') || ',';
        FOR lv_id IN SELECT DISTINCT X FROM UNNEST(lv_arr) AS X ORDER BY X LOOP
            SELECT PE."Apellido_Paterno" || ' ' || PE."Nombres", P."Trae_Equipos", P."Trae_Herramientas" INTO lv_nom, lv_te, lv_th
              FROM "CAF_Solicitud_Persona" P JOIN "CAF_Persona_Externa" PE ON PE."ID_Persona_Externa" = P."ID_Persona_Externa"
             WHERE P."ID_Solicitud_Persona" = lv_id;
            SELECT STRING_AGG(CAST(A."ID_Catalogo_Item_Checklist" AS VARCHAR) || ':' ||
                              CASE WHEN lv_lista LIKE '%,' || CAST(A."ID_Catalogo_Item_Checklist" AS VARCHAR) || ':Y,%' THEN 'Y' ELSE 'N' END, ','),
                   SUM(CASE WHEN lv_lista LIKE '%,' || CAST(A."ID_Catalogo_Item_Checklist" AS VARCHAR) || ':Y,%'
                              OR lv_lista LIKE '%,' || CAST(A."ID_Catalogo_Item_Checklist" AS VARCHAR) || ':N,%' THEN 0 ELSE 1 END)
              INTO lv_items, lv_falta
              FROM "ERP_CAF_PORTERIA_ITEMS_APLICABLES"(lv_id, 'SALIDA', lv_te, lv_th) A;
            lv_items := COALESCE(lv_items, '');   -- la salida del proveedor puede no tener ítems configurados
            IF COALESCE(lv_falta, 0) > 0 THEN
                lv_cod_f := 400; lv_msg_f := 'Responda todos los ítems del checklist.'; RAISE EXCEPTION 'grupo';
            END IF;
            lv_reg := 0; lv_des := 0; lv_res := NULL;
            CALL "ERP_CAF_PORTERIA_SALIDA_REGISTRAR"(lv_id, lv_items, "HV_Observacion", "HV_Desv_Descripcion", "HV_ID_Coordinador",
                 "HV_ID_Tratamiento", "HV_Tratamiento_Detalle", "HV_Resultado_Elegido", NULL, "HV_UsuarioID", lv_reg, lv_des, lv_res, lv_c, lv_m);
            IF lv_c <> 100 THEN
                lv_cod_f := lv_c; lv_msg_f := LEFT(lv_nom || ': ' || lv_m, 250); RAISE EXCEPTION 'grupo';
            END IF;
            lv_nombres := lv_nombres || CASE WHEN lv_nombres = '' THEN '' ELSE ', ' END || lv_nom;
        END LOOP;
        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Salida registrada' || ' (' || CARDINALITY(ARRAY(SELECT DISTINCT X FROM UNNEST(lv_arr) AS X)) || ' persona(s)).';
    EXCEPTION WHEN OTHERS THEN
        IF lv_cod_f IS NOT NULL THEN
            "HV_Codigo_Resp" := lv_cod_f; "HV_Mensaje" := lv_msg_f;
        ELSE
            "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_PORTERIA_SALIDA_GRUPO';
        END IF;
    END;
END;
$_$;

-- Name: ERP_CAF_PORTERIA_SALIDA_REGISTRAR(bigint, character varying, character varying, character varying, bigint, bigint, character varying, character varying, timestamp without time zone, bigint, bigint, bigint, character varying, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_PORTERIA_SALIDA_REGISTRAR"(IN "HV_ID_Solicitud_Persona" bigint, IN "HV_Items" character varying, IN "HV_Observacion" character varying, IN "HV_Desv_Descripcion" character varying, IN "HV_ID_Coordinador" bigint, IN "HV_ID_Tratamiento" bigint, IN "HV_Tratamiento_Detalle" character varying, IN "HV_Resultado_Elegido" character varying, IN "HV_Fecha_Hora_Hecho" timestamp without time zone, IN "HV_UsuarioID" bigint, INOUT "HV_ID_Registro_Acceso_Result" bigint DEFAULT NULL::bigint, INOUT "HV_ID_Desviacion_Result" bigint DEFAULT NULL::bigint, INOUT "HV_Resultado_Result" character varying DEFAULT NULL::character varying, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_n        INT := 0;
    lv_sede     BIGINT;
    lv_sol      BIGINT;
    lv_nombre   VARCHAR(400);
    lv_trae_eq  CHAR(1);
    lv_trae_h   CHAR(1);
    lv_ingreso  TIMESTAMP;
    lv_tardio   CHAR(1) := 'N';
    lv_hecho    TIMESTAMP;
    lv_lista    VARCHAR(2100);
    lv_tokens   INT;
    lv_aplic    INT;
    lv_cubre    INT;
    lv_incumple INT;
    lv_res      VARCHAR(30);
    lv_reg      BIGINT;
    lv_des      BIGINT := 0;
    lv_perm     CHAR(1);
    lv_cod_r    INT;
    lv_msg_r    VARCHAR(250);
    lv_c        INT;
    lv_m        VARCHAR(250);
BEGIN
    -- V1.0 2026-10-17
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_PORTERIA_SALIDA_REGISTRAR';
    "HV_ID_Registro_Acceso_Result" := 0;
    "HV_ID_Desviacion_Result" := 0;
    "HV_Resultado_Result" := NULL;
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        UPDATE "CAF_Solicitud_Persona" SET "UpdateDate" = "UpdateDate" WHERE "ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona";
        SELECT COUNT(*), MAX(S."ID_Catalogo_Sede"), MAX(S."ID_Solicitud"), MAX(P."Trae_Equipos"), MAX(P."Trae_Herramientas"),
               MAX(P."Fecha_Hora_Ingreso"),
               MAX(PE."Apellido_Paterno" || COALESCE(' ' || PE."Apellido_Materno", '') || ', ' || PE."Nombres")
          INTO lv_n, lv_sede, lv_sol, lv_trae_eq, lv_trae_h, lv_ingreso, lv_nombre
          FROM "CAF_Solicitud_Persona" P
          JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = P."ID_Solicitud" AND S."Eliminado" = 'N'
          JOIN "CAF_Persona_Externa" PE ON PE."ID_Persona_Externa" = P."ID_Persona_Externa"
         WHERE P."ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND P."Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'La persona no figura en ninguna solicitud.'; RETURN;
        END IF;
        IF "ERP_CAF_FN_PORTERIA_PERMISO"("HV_UsuarioID", "HV_ID_Solicitud_Persona", lv_sede) <> 'Y' THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'No tiene permiso para registrar salidas en esta sede.'; RETURN;
        END IF;

        IF "HV_Fecha_Hora_Hecho" IS NOT NULL THEN
            lv_tardio := 'Y';
            lv_hecho  := "HV_Fecha_Hora_Hecho";
            IF lv_hecho > CURRENT_TIMESTAMP THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La hora indicada es futura.'; RETURN;
            END IF;
            IF lv_ingreso IS NOT NULL AND lv_hecho < lv_ingreso THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La salida no puede ser anterior al ingreso.'; RETURN;
            END IF;
            IF "HV_Observacion" IS NULL OR LENGTH(TRIM("HV_Observacion")) = 0 THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Explique por qué el registro es tardío.'; RETURN;
            END IF;
        ELSE
            lv_hecho := CURRENT_TIMESTAMP;
        END IF;
        IF "HV_Observacion" IS NOT NULL AND LENGTH(TRIM("HV_Observacion")) > 1000 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La observación no puede superar 1000 caracteres.'; RETURN;
        END IF;

        SELECT R."Permitido", R."Codigo_Resp", R."Mensaje" INTO lv_perm, lv_cod_r, lv_msg_r
          FROM "ERP_CAF_PORTERIA_REGLA_MOVIMIENTO"("HV_ID_Solicitud_Persona", 'SALIDA', lv_tardio) R;
        IF lv_perm <> 'Y' THEN
            "HV_Codigo_Resp" := lv_cod_r; "HV_Mensaje" := lv_msg_r; RETURN;
        END IF;

        lv_lista  := ',' || REPLACE(UPPER(COALESCE("HV_Items", '')), ' ', '') || ',';
        lv_tokens := CASE WHEN LENGTH(REPLACE(lv_lista, ',', '')) = 0 THEN 0
                          ELSE LENGTH(lv_lista) - LENGTH(REPLACE(lv_lista, ',', '')) - 1 END;
        SELECT COUNT(*),
               SUM(CASE WHEN lv_lista LIKE '%,' || CAST(A."ID_Catalogo_Item_Checklist" AS VARCHAR) || ':Y,%'
                          OR lv_lista LIKE '%,' || CAST(A."ID_Catalogo_Item_Checklist" AS VARCHAR) || ':N,%' THEN 1 ELSE 0 END),
               SUM(CASE WHEN lv_lista LIKE '%,' || CAST(A."ID_Catalogo_Item_Checklist" AS VARCHAR) || ':N,%' THEN 1 ELSE 0 END)
          INTO lv_aplic, lv_cubre, lv_incumple
          FROM "ERP_CAF_PORTERIA_ITEMS_APLICABLES"("HV_ID_Solicitud_Persona", 'SALIDA', lv_trae_eq, lv_trae_h) A;
        lv_cubre := COALESCE(lv_cubre, 0); lv_incumple := COALESCE(lv_incumple, 0);
        IF lv_aplic = 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'No hay ítems de checklist de salida configurados para este tipo de acceso.'; RETURN;
        END IF;
        IF lv_cubre <> lv_aplic OR lv_tokens <> lv_aplic THEN
            "HV_Codigo_Resp" := 400;
            "HV_Mensaje" := 'Responda todos los ítems del checklist, ni más ni menos, con el formato id:Y o id:N.'; RETURN;
        END IF;

        IF lv_incumple = 0 THEN
            IF ("HV_Desv_Descripcion" IS NOT NULL AND LENGTH(TRIM("HV_Desv_Descripcion")) > 0) OR "HV_ID_Tratamiento" IS NOT NULL THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Todos los ítems cumplen: no corresponde registrar una desviación.'; RETURN;
            END IF;
            lv_res := 'SALE';
        ELSE
            IF "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_DESVIACION_REGISTRAR', lv_sede) <> 'Y' THEN
                "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'No tiene permiso para registrar desviaciones en esta sede.'; RETURN;
            END IF;
            CALL "ERP_CAF_DESVIACION_VALIDAR"('SALIDA', "HV_Desv_Descripcion", "HV_ID_Coordinador", "HV_ID_Tratamiento",
                 "HV_Tratamiento_Detalle", "HV_Resultado_Elegido", lv_sede, lv_res, lv_c, lv_m);
            IF lv_c <> 100 THEN "HV_Codigo_Resp" := lv_c; "HV_Mensaje" := lv_m; RETURN; END IF;
        END IF;

        INSERT INTO "CAF_Registro_Acceso" ("ID_Solicitud_Persona","ID_Catalogo_Sede","Tipo_Movimiento","Resultado","Fecha_Hora",
                                           "Es_Registro_Tardio","ID_Usuario_Vigilante","Observacion","UsuarioID_Create")
        VALUES ("HV_ID_Solicitud_Persona", lv_sede, 'SALIDA', lv_res, lv_hecho, lv_tardio, "HV_UsuarioID",
                NULLIF(TRIM(COALESCE("HV_Observacion", '')), ''), "HV_UsuarioID")
        RETURNING "ID_Registro_Acceso" INTO lv_reg;

        INSERT INTO "CAF_Registro_Checklist" ("ID_Registro_Acceso","ID_Catalogo_Item_Checklist","Cumple","UsuarioID_Create")
        SELECT lv_reg, A."ID_Catalogo_Item_Checklist",
               CASE WHEN lv_lista LIKE '%,' || CAST(A."ID_Catalogo_Item_Checklist" AS VARCHAR) || ':Y,%' THEN 'Y' ELSE 'N' END,
               "HV_UsuarioID"
          FROM "ERP_CAF_PORTERIA_ITEMS_APLICABLES"("HV_ID_Solicitud_Persona", 'SALIDA', lv_trae_eq, lv_trae_h) A;

        IF lv_incumple > 0 THEN
            CALL "ERP_CAF_DESVIACION_CREAR"(lv_reg, lv_sol, "HV_Desv_Descripcion", "HV_ID_Coordinador", "HV_ID_Tratamiento",
                 "HV_Tratamiento_Detalle", lv_res, "HV_UsuarioID", lv_des, lv_c, lv_m);
            IF lv_c <> 100 THEN RAISE EXCEPTION 'desviacion: %', lv_m; END IF;
        END IF;

        -- D-227: en una franja de días la persona vuelve a ESPERADA mientras le queden días (de hoy en adelante)
        UPDATE "CAF_Solicitud_Persona" P
           SET "Estado" = CASE WHEN "ERP_CAF_FN_ES_FRANJA"(P."ID_Solicitud") = 'Y'
                                AND EXISTS (SELECT 1 FROM "CAF_Solicitud_Dia" D WHERE D."ID_Solicitud" = P."ID_Solicitud" AND D."Eliminado" = 'N'
                                               AND D."Fecha" >= CAST(lv_hecho AS DATE))
                               THEN 'ESPERADA' ELSE 'SALIO' END,
               "Fecha_Hora_Salida" = lv_hecho,
               "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE P."ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona";

        CALL "ERP_CAF_EVENTO_REGISTRAR"('REGISTRO_ACCESO', lv_reg, lv_sol, 'SALIDA',
             lv_nombre || ' · ' || lv_res || CASE WHEN lv_tardio = 'Y' THEN ' · registro tardío' ELSE '' END,
             "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'evento: %', lv_m; END IF;

        "HV_ID_Registro_Acceso_Result" := lv_reg;
        "HV_ID_Desviacion_Result" := lv_des;
        "HV_Resultado_Result" := lv_res;
        "HV_Codigo_Resp" := 100;
        "HV_Mensaje" := CASE lv_res WHEN 'SALE' THEN 'Salida registrada.' ELSE 'Salida registrada; se retiene el elemento.' END;
    EXCEPTION WHEN OTHERS THEN
        "HV_ID_Registro_Acceso_Result" := 0; "HV_ID_Desviacion_Result" := 0; "HV_Resultado_Result" := NULL;
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_PORTERIA_SALIDA_REGISTRAR';
    END;
END;
$$;

-- Name: ERP_CAF_PORTERIA_VERIFICAR_GRUPO(bigint, character varying, character varying, character varying, character varying, bigint, bigint, character varying, character varying, character varying, character varying, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_PORTERIA_VERIFICAR_GRUPO"(IN "HV_ID_Solicitud" bigint, IN "HV_IDs_Persona" character varying, IN "HV_Items" character varying, IN "HV_Observacion" character varying, IN "HV_Desv_Descripcion" character varying, IN "HV_ID_Coordinador" bigint, IN "HV_ID_Tratamiento" bigint, IN "HV_Tratamiento_Detalle" character varying, IN "HV_Resultado_Elegido" character varying, IN "HV_IDs_Con_Equipos" character varying, IN "HV_IDs_Con_Herramientas" character varying, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $_$
DECLARE
    lv_eq     BIGINT[] := ARRAY[]::BIGINT[];
    lv_he     BIGINT[] := ARRAY[]::BIGINT[];
    lv_te     CHAR(1);
    lv_th     CHAR(1);
    lv_arr    BIGINT[];
    lv_id     BIGINT;
    lv_n      INT := 0;
    lv_lista  VARCHAR(2100);
    lv_items  VARCHAR(2000);
    lv_falta  INT;
    lv_reg    BIGINT;
    lv_des    BIGINT;
    lv_res    VARCHAR(30);
    lv_c      INT;
    lv_m      VARCHAR(250);
    lv_nom    VARCHAR(200);
    lv_den    INT := 0;
    lv_cod_f  INT := NULL;
    lv_msg_f  VARCHAR(250) := NULL;
BEGIN
    -- V1.1 2026-11-24 (D-275): + HV_IDs_Con_Equipos / HV_IDs_Con_Herramientas (subconjunto de la selección): cada persona se registra con lo que ella trae y a cada una le aplican sus ítems condicionales
    -- V1.0 2026-11-09
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_PORTERIA_VERIFICAR_GRUPO';
    BEGIN
        IF COALESCE(TRIM("HV_IDs_Persona"), '') = '' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Seleccione al menos una persona.'; RETURN;
        END IF;
        IF REPLACE("HV_IDs_Persona", ' ', '') !~ '^[0-9]+(,[0-9]+)*$' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La lista de personas no es válida.'; RETURN;
        END IF;
        lv_arr := CAST(STRING_TO_ARRAY(REPLACE("HV_IDs_Persona", ' ', ''), ',') AS BIGINT[]);
        SELECT COUNT(*) INTO lv_n FROM "CAF_Solicitud_Persona"
         WHERE "ID_Solicitud_Persona" = ANY(lv_arr) AND "ID_Solicitud" = "HV_ID_Solicitud" AND "Eliminado" = 'N';
        IF lv_n <> CARDINALITY(ARRAY(SELECT DISTINCT X FROM UNNEST(lv_arr) AS X)) THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'Alguna de las personas no pertenece a esta entrega.'; RETURN;
        END IF;
        -- D-275: quién trae equipos / herramientas (lista opcional, solo ids de la selección)
        IF COALESCE(TRIM("HV_IDs_Con_Equipos"), '') <> '' THEN
            IF REPLACE("HV_IDs_Con_Equipos", ' ', '') !~ '^[0-9]+(,[0-9]+)*$' THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La lista de personas con equipos no es válida.'; RETURN;
            END IF;
            lv_eq := CAST(STRING_TO_ARRAY(REPLACE("HV_IDs_Con_Equipos", ' ', ''), ',') AS BIGINT[]);
        END IF;
        IF COALESCE(TRIM("HV_IDs_Con_Herramientas"), '') <> '' THEN
            IF REPLACE("HV_IDs_Con_Herramientas", ' ', '') !~ '^[0-9]+(,[0-9]+)*$' THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La lista de personas con herramientas no es válida.'; RETURN;
            END IF;
            lv_he := CAST(STRING_TO_ARRAY(REPLACE("HV_IDs_Con_Herramientas", ' ', ''), ',') AS BIGINT[]);
        END IF;
        IF EXISTS (SELECT 1 FROM UNNEST(lv_eq) AS X WHERE X <> ALL(lv_arr)) OR EXISTS (SELECT 1 FROM UNNEST(lv_he) AS X WHERE X <> ALL(lv_arr)) THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Equipos y herramientas solo pueden marcarse para las personas seleccionadas.'; RETURN;
        END IF;
        lv_lista := ',' || REPLACE(UPPER(COALESCE("HV_Items", '')), ' ', '') || ',';
        FOR lv_id IN SELECT DISTINCT X FROM UNNEST(lv_arr) AS X ORDER BY X LOOP
            SELECT PE."Apellido_Paterno" || ' ' || PE."Nombres" INTO lv_nom
              FROM "CAF_Solicitud_Persona" P JOIN "CAF_Persona_Externa" PE ON PE."ID_Persona_Externa" = P."ID_Persona_Externa"
             WHERE P."ID_Solicitud_Persona" = lv_id;
            lv_te := CASE WHEN lv_id = ANY(lv_eq) THEN 'Y' ELSE 'N' END;
            lv_th := CASE WHEN lv_id = ANY(lv_he) THEN 'Y' ELSE 'N' END;
            SELECT STRING_AGG(CAST(A."ID_Catalogo_Item_Checklist" AS VARCHAR) || ':' ||
                              CASE WHEN lv_lista LIKE '%,' || CAST(A."ID_Catalogo_Item_Checklist" AS VARCHAR) || ':Y,%' THEN 'Y' ELSE 'N' END, ','),
                   SUM(CASE WHEN lv_lista LIKE '%,' || CAST(A."ID_Catalogo_Item_Checklist" AS VARCHAR) || ':Y,%'
                              OR lv_lista LIKE '%,' || CAST(A."ID_Catalogo_Item_Checklist" AS VARCHAR) || ':N,%' THEN 0 ELSE 1 END)
              INTO lv_items, lv_falta
              FROM "ERP_CAF_PORTERIA_ITEMS_APLICABLES"(lv_id, 'INGRESO', lv_te, lv_th) A;
            IF lv_items IS NULL OR COALESCE(lv_falta, 0) > 0 THEN
                lv_cod_f := 400; lv_msg_f := 'Responda todos los ítems del checklist.'; RAISE EXCEPTION 'grupo';
            END IF;
            lv_reg := 0; lv_des := 0; lv_res := NULL;
            CALL "ERP_CAF_PORTERIA_INGRESO_REGISTRAR"(lv_id, lv_items, lv_te, lv_th, "HV_Observacion", "HV_Desv_Descripcion", "HV_ID_Coordinador",
                 "HV_ID_Tratamiento", "HV_Tratamiento_Detalle", "HV_Resultado_Elegido", NULL, "HV_UsuarioID", lv_reg, lv_des, lv_res, lv_c, lv_m);
            IF lv_c <> 100 THEN
                lv_cod_f := lv_c; lv_msg_f := LEFT(lv_nom || ': ' || lv_m, 250); RAISE EXCEPTION 'grupo';
            END IF;
            IF lv_res = 'NO_INGRESA' THEN lv_den := lv_den + 1; END IF;
        END LOOP;
        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Verificación registrada (' || CARDINALITY(ARRAY(SELECT DISTINCT X FROM UNNEST(lv_arr) AS X)) || ' persona(s)' ||
                            CASE WHEN lv_den > 0 THEN ', ' || lv_den || ' con ingreso denegado' ELSE '' END || ').';
    EXCEPTION WHEN OTHERS THEN
        IF lv_cod_f IS NOT NULL THEN
            "HV_Codigo_Resp" := lv_cod_f; "HV_Mensaje" := lv_msg_f;
        ELSE
            "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_PORTERIA_VERIFICAR_GRUPO';
        END IF;
    END;
END;
$_$;

-- Name: ERP_CAF_REPORTE_ACCESOS(bigint, bigint, date, date, character varying, character varying, character varying); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_REPORTE_ACCESOS"("HV_UsuarioID" bigint, "HV_ID_Catalogo_Sede" bigint, "HV_Fecha_Desde" date, "HV_Fecha_Hasta" date, "HV_Tipo" character varying DEFAULT NULL::character varying, "HV_Resultado" character varying DEFAULT NULL::character varying, "HV_Texto" character varying DEFAULT NULL::character varying) RETURNS TABLE("ID_Registro_Acceso" bigint, "Fecha_Hora" timestamp without time zone, "Tipo_Movimiento" character varying, "Resultado" character varying, "Es_Registro_Tardio" character, "Codigo_Solicitud" character varying, "Tipo_Documento" character varying, "Numero_Documento" character varying, "Persona_Nombre" character varying, "Empresa_Visitante" character varying, "Zonas" character varying, "Vigilante_Nombre" character varying, "Items_Incumplidos" bigint, "Codigo_Desviacion" character varying, "Estado_Desviacion" character varying, "Observacion" character varying)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE
    lv_tip VARCHAR(10)  := UPPER(TRIM(COALESCE("HV_Tipo", '')));
    lv_res VARCHAR(30)  := UPPER(TRIM(COALESCE("HV_Resultado", '')));
    lv_txt VARCHAR(300) := "ERP_CAF_FN_NORMALIZAR"(TRIM(COALESCE("HV_Texto", '')));
BEGIN
    -- V1.0 2026-10-18
    IF "HV_ID_Catalogo_Sede" IS NULL OR "HV_Fecha_Desde" IS NULL OR "HV_Fecha_Hasta" IS NULL
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_REPORTE_VER', "HV_ID_Catalogo_Sede") <> 'Y' THEN
        RETURN;
    END IF;
    IF "HV_Fecha_Hasta" < "HV_Fecha_Desde" OR "HV_Fecha_Hasta" - "HV_Fecha_Desde" > 92 THEN RETURN; END IF;
    IF lv_tip NOT IN ('', 'INGRESO', 'SALIDA') THEN RETURN; END IF;
    RETURN QUERY
    SELECT A."ID_Registro_Acceso", A."Fecha_Hora", A."Tipo_Movimiento", A."Resultado", A."Es_Registro_Tardio",
           S."Codigo", "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_ETIQUETA_DOCUMENTO"(TD."ID_Tipo_Documento"), PE."Numero_Documento",
           CAST(PE."Apellido_Paterno" || COALESCE(' ' || PE."Apellido_Materno", '') || ', ' || PE."Nombres" AS VARCHAR),
           S."Empresa_Visitante",
           CAST((SELECT STRING_AGG(Z."Descripcion", ', ' ORDER BY Z."Orden", Z."ID_Catalogo_Zona_Acceso")
                   FROM "CAF_Solicitud_Zona" SZ
                   JOIN "Catalogo_Zona_Acceso" Z ON Z."ID_Catalogo_Zona_Acceso" = SZ."ID_Catalogo_Zona_Acceso"
                  WHERE SZ."ID_Solicitud" = S."ID_Solicitud" AND SZ."Eliminado" = 'N') AS VARCHAR),
           CAST(U."Apellido_Paterno" || COALESCE(' ' || U."Apellido_Materno", '') || ', ' || U."Nombres" AS VARCHAR),
           (SELECT COUNT(*) FROM "CAF_Registro_Checklist" RC
             WHERE RC."ID_Registro_Acceso" = A."ID_Registro_Acceso" AND RC."Eliminado" = 'N' AND RC."Cumple" = 'N'),
           D."Codigo", D."Estado", A."Observacion"
      FROM "CAF_Registro_Acceso" A
      JOIN "CAF_Solicitud_Persona" P ON P."ID_Solicitud_Persona" = A."ID_Solicitud_Persona"
      JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = P."ID_Solicitud"
      JOIN "CAF_Persona_Externa" PE ON PE."ID_Persona_Externa" = P."ID_Persona_Externa"
      LEFT JOIN "CAF_GOVERNANCE"."Catalogo_Tipo_Documento" TD ON TD."ID_Tipo_Documento" = PE."ID_Tipo_Documento"
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" U ON U."UsuarioID" = A."ID_Usuario_Vigilante"
      LEFT JOIN "CAF_Desviacion" D ON D."ID_Registro_Acceso" = A."ID_Registro_Acceso" AND D."Eliminado" = 'N'
     WHERE A."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede" AND A."Eliminado" = 'N'
       AND CAST(A."Fecha_Hora" AS DATE) BETWEEN "HV_Fecha_Desde" AND "HV_Fecha_Hasta"
       AND (lv_tip = '' OR A."Tipo_Movimiento" = lv_tip)
       AND (lv_res = '' OR A."Resultado" = lv_res)
       AND (lv_txt = '' OR "ERP_CAF_FN_NORMALIZAR"(PE."Numero_Documento" || ' ' || PE."Apellido_Paterno" || ' ' || COALESCE(PE."Apellido_Materno", '')
                                                    || ' ' || PE."Nombres" || ' ' || COALESCE(S."Empresa_Visitante", '') || ' ' || S."Codigo") LIKE '%' || lv_txt || '%')
     ORDER BY A."Fecha_Hora", A."ID_Registro_Acceso";
END;
$$;

-- Name: ERP_CAF_REPORTE_AUTORIZADOS_POR_ZONA(bigint, bigint, bigint, date); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_REPORTE_AUTORIZADOS_POR_ZONA"("HV_UsuarioID" bigint, "HV_ID_Catalogo_Sede" bigint, "HV_ID_Catalogo_Zona_Acceso" bigint, "HV_Fecha" date) RETURNS TABLE("ID_Solicitud_Persona" bigint, "Codigo_Solicitud" character varying, "Fecha_Hora_Prevista" timestamp without time zone, "Tipo_Documento" character varying, "Numero_Documento" character varying, "Persona_Nombre" character varying, "Empresa_Visitante" character varying, "Estado_Persona" character varying, "Acceso_Restringido" character, "Fecha_Hora_Ingreso" timestamp without time zone, "Fecha_Hora_Salida" timestamp without time zone)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-18
    IF "HV_ID_Catalogo_Sede" IS NULL OR "HV_ID_Catalogo_Zona_Acceso" IS NULL OR "HV_Fecha" IS NULL
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_REPORTE_VER', "HV_ID_Catalogo_Sede") <> 'Y' THEN
        RETURN;
    END IF;
    RETURN QUERY
    SELECT P."ID_Solicitud_Persona", S."Codigo", S."Fecha_Hora_Prevista", "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_ETIQUETA_DOCUMENTO"(TD."ID_Tipo_Documento"), PE."Numero_Documento",
           CAST(PE."Apellido_Paterno" || COALESCE(' ' || PE."Apellido_Materno", '') || ', ' || PE."Nombres" AS VARCHAR),
           S."Empresa_Visitante", P."Estado", P."Acceso_Restringido", P."Fecha_Hora_Ingreso", P."Fecha_Hora_Salida"
      FROM "CAF_Solicitud_Zona" SZ
      JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = SZ."ID_Solicitud" AND S."Eliminado" = 'N' AND S."Estado" <> 'CANCELADA'
                            AND S."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede"
      JOIN "CAF_Solicitud_Persona" P ON P."ID_Solicitud" = S."ID_Solicitud" AND P."Eliminado" = 'N' AND P."Aprobacion" = 'APROBADA'
      JOIN "CAF_Persona_Externa" PE ON PE."ID_Persona_Externa" = P."ID_Persona_Externa"
      LEFT JOIN "CAF_GOVERNANCE"."Catalogo_Tipo_Documento" TD ON TD."ID_Tipo_Documento" = PE."ID_Tipo_Documento"
     WHERE SZ."Eliminado" = 'N' AND SZ."ID_Catalogo_Zona_Acceso" = "HV_ID_Catalogo_Zona_Acceso"
       AND CAST(S."Fecha_Hora_Prevista" AS DATE) = "HV_Fecha"
     ORDER BY S."Fecha_Hora_Prevista", PE."Apellido_Paterno", PE."Nombres", P."ID_Solicitud_Persona";
END;
$$;

-- Name: ERP_CAF_REPORTE_RESUMEN_DIARIO(bigint, bigint, date, date); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_REPORTE_RESUMEN_DIARIO"("HV_UsuarioID" bigint, "HV_ID_Catalogo_Sede" bigint, "HV_Fecha_Desde" date, "HV_Fecha_Hasta" date) RETURNS TABLE("Fecha" date, "Ingresos" bigint, "Ingresos_Restringidos" bigint, "Ingresos_Denegados" bigint, "Salidas" bigint, "Desviaciones" bigint, "Incidencias" bigint)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-18
    IF "HV_ID_Catalogo_Sede" IS NULL OR "HV_Fecha_Desde" IS NULL OR "HV_Fecha_Hasta" IS NULL
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_REPORTE_VER', "HV_ID_Catalogo_Sede") <> 'Y' THEN
        RETURN;
    END IF;
    IF "HV_Fecha_Hasta" < "HV_Fecha_Desde" OR "HV_Fecha_Hasta" - "HV_Fecha_Desde" > 92 THEN RETURN; END IF;
    RETURN QUERY
    SELECT X."Dia",
           CAST(SUM(X."I") AS BIGINT), CAST(SUM(X."IR") AS BIGINT), CAST(SUM(X."ID") AS BIGINT),
           CAST(SUM(X."S") AS BIGINT), CAST(SUM(X."D") AS BIGINT), CAST(SUM(X."N") AS BIGINT)
      FROM (
            SELECT CAST(A."Fecha_Hora" AS DATE) AS "Dia",
                   CAST(CASE WHEN A."Resultado" IN ('INGRESA','INGRESA_RESTRINGIDO') THEN 1 ELSE 0 END AS BIGINT) AS "I",
                   CAST(CASE WHEN A."Resultado" = 'INGRESA_RESTRINGIDO' THEN 1 ELSE 0 END AS BIGINT) AS "IR",
                   CAST(CASE WHEN A."Resultado" = 'NO_INGRESA' THEN 1 ELSE 0 END AS BIGINT) AS "ID",
                   CAST(CASE WHEN A."Tipo_Movimiento" = 'SALIDA' THEN 1 ELSE 0 END AS BIGINT) AS "S",
                   CAST((SELECT COUNT(*) FROM "CAF_Desviacion" D WHERE D."ID_Registro_Acceso" = A."ID_Registro_Acceso" AND D."Eliminado" = 'N') AS BIGINT) AS "D",
                   CAST(0 AS BIGINT) AS "N"
              FROM "CAF_Registro_Acceso" A
             WHERE A."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede" AND A."Eliminado" = 'N'
               AND CAST(A."Fecha_Hora" AS DATE) BETWEEN "HV_Fecha_Desde" AND "HV_Fecha_Hasta"
            UNION ALL
            SELECT CAST(I."Fecha_Hora_Hecho" AS DATE), 0, 0, 0, 0, 0, 1
              FROM "CAF_Incidencia" I
             WHERE I."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede" AND I."Eliminado" = 'N' AND I."Estado" <> 'DESESTIMADA'
               AND CAST(I."Fecha_Hora_Hecho" AS DATE) BETWEEN "HV_Fecha_Desde" AND "HV_Fecha_Hasta"
           ) X
     GROUP BY X."Dia"
     ORDER BY X."Dia";
END;
$$;

-- Name: ERP_CAF_RESPALDO_LISTAR_POR_PERSONA(bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_RESPALDO_LISTAR_POR_PERSONA"("HV_UsuarioID" bigint, "HV_ID_Solicitud_Persona" bigint) RETURNS TABLE("ID_Respaldo" bigint, "Categoria" character varying, "Tipo_Respaldo" character varying, "Numero_Documento" character varying, "Fecha_Hora" timestamp without time zone, "Vigilante_Nombre" character varying, "Observacion" character varying, "Cantidad_Personas" bigint)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE lv_sede BIGINT;
BEGIN
    -- V1.0 2026-10-17
    SELECT S."ID_Catalogo_Sede" INTO lv_sede
      FROM "CAF_Solicitud_Persona" P JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = P."ID_Solicitud"
     WHERE P."ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND P."Eliminado" = 'N' AND S."Eliminado" = 'N';
    IF lv_sede IS NULL OR NOT (
          "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_PORTERIA_VER', lv_sede) = 'Y'
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_PORTERIA_REGISTRAR', lv_sede) = 'Y') THEN
        RETURN;
    END IF;
    RETURN QUERY
    SELECT RS."ID_Respaldo", RS."Categoria", RS."Tipo_Respaldo", RS."Numero_Documento", RS."Fecha_Hora",
           CAST(U."Apellido_Paterno" || COALESCE(' ' || U."Apellido_Materno", '') || ', ' || U."Nombres" AS VARCHAR),
           RS."Observacion",
           (SELECT COUNT(*) FROM "CAF_Respaldo_Persona" X WHERE X."ID_Respaldo" = RS."ID_Respaldo" AND X."Eliminado" = 'N')
      FROM "CAF_Respaldo_Persona" RP
      JOIN "CAF_Respaldo" RS ON RS."ID_Respaldo" = RP."ID_Respaldo" AND RS."Eliminado" = 'N'
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" U ON U."UsuarioID" = RS."ID_Usuario_Vigilante"
     WHERE RP."ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND RP."Eliminado" = 'N'
     ORDER BY RS."Fecha_Hora" DESC, RS."ID_Respaldo" DESC;
END;
$$;

-- Name: ERP_CAF_RESPALDO_REGISTRAR(character varying, character varying, character varying, character varying, character varying, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_RESPALDO_REGISTRAR"(IN "HV_Categoria" character varying, IN "HV_Tipo_Respaldo" character varying, IN "HV_Numero_Documento" character varying, IN "HV_IDs_Solicitud_Persona" character varying, IN "HV_Observacion" character varying, IN "HV_UsuarioID" bigint, INOUT "HV_ID_Respaldo_Result" bigint DEFAULT NULL::bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $_$
DECLARE
    lv_cat    VARCHAR(30) := UPPER(TRIM(COALESCE("HV_Categoria", '')));
    lv_tipo   VARCHAR(30) := UPPER(TRIM(COALESCE("HV_Tipo_Respaldo", '')));
    lv_num    VARCHAR(50) := NULLIF(TRIM(COALESCE("HV_Numero_Documento", '')), '');
    lv_lista  VARCHAR(600) := ',' || REPLACE(COALESCE("HV_IDs_Solicitud_Persona", ''), ' ', '') || ',';
    lv_tokens INT;
    lv_dbl    VARCHAR(1200);
    lv_dup    INT := 0;
    lv_id     BIGINT := 0;
    lv_total  INT := 0;
    lv_validas INT := 0;
    lv_sedes  INT := 0;
    lv_sede   BIGINT;
    lv_resp   BIGINT;
BEGIN
    -- V1.0 2026-10-17
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_RESPALDO_REGISTRAR';
    "HV_ID_Respaldo_Result" := 0;
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        IF lv_cat NOT IN ('EQUIPOS','HERRAMIENTAS_MATERIALES') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La categoría debe ser EQUIPOS o HERRAMIENTAS_MATERIALES.'; RETURN;
        END IF;
        IF NOT ((lv_cat = 'EQUIPOS' AND lv_tipo = 'G_FSCA_009')
             OR (lv_cat = 'HERRAMIENTAS_MATERIALES' AND lv_tipo IN ('GUIA_REMISION','GUIA_MANUAL_G_FSCA_010'))) THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El tipo de respaldo no corresponde a la categoría.'; RETURN;
        END IF;
        IF lv_tipo = 'GUIA_REMISION' AND lv_num IS NULL THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Indique el número de la guía de remisión.'; RETURN;
        END IF;
        IF lv_tipo <> 'GUIA_REMISION' AND lv_num IS NOT NULL THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Solo la guía de remisión lleva número de documento.'; RETURN;
        END IF;
        IF "HV_Observacion" IS NOT NULL AND LENGTH(TRIM("HV_Observacion")) > 500 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La observación no puede superar 500 caracteres.'; RETURN;
        END IF;
        IF lv_lista !~ '^,([0-9]+,)+$' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Indique las personas como lista de números separados por coma.'; RETURN;
        END IF;
        lv_tokens := LENGTH(lv_lista) - LENGTH(REPLACE(lv_lista, ',', '')) - 1;

        lv_dbl := REPLACE(lv_lista, ',', ',,');
        -- Recorre las personas (sin cursor): cuenta, valida estado y sede
        LOOP
            SELECT MIN(P."ID_Solicitud_Persona") INTO lv_id
              FROM "CAF_Solicitud_Persona" P
             WHERE P."ID_Solicitud_Persona" > lv_id AND lv_lista LIKE '%,' || CAST(P."ID_Solicitud_Persona" AS VARCHAR) || ',%';
            EXIT WHEN lv_id IS NULL;
            lv_total := lv_total + 1;
            -- ¿repetida? (en el texto con las comas duplicadas, ',id,' no se superpone consigo mismo)
            IF LENGTH(lv_dbl) - LENGTH(REPLACE(lv_dbl, ',' || CAST(lv_id AS VARCHAR) || ',', '')) > LENGTH(',' || CAST(lv_id AS VARCHAR) || ',') THEN
                lv_dup := 1;
            END IF;
        END LOOP;
        SELECT COUNT(*), COUNT(DISTINCT S."ID_Catalogo_Sede"), MAX(S."ID_Catalogo_Sede")
          INTO lv_validas, lv_sedes, lv_sede
          FROM "CAF_Solicitud_Persona" P
          JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = P."ID_Solicitud" AND S."Eliminado" = 'N' AND S."Estado" <> 'CANCELADA'
         WHERE P."Eliminado" = 'N' AND P."Aprobacion" = 'APROBADA' AND P."Estado" IN ('ESPERADA','DENTRO')
           AND lv_lista LIKE '%,' || CAST(P."ID_Solicitud_Persona" AS VARCHAR) || ',%';

        IF lv_dup = 1 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Una persona está repetida en la lista.'; RETURN;
        END IF;
        IF lv_total <> lv_tokens THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'Alguna persona indicada no existe.'; RETURN;
        END IF;
        IF lv_validas <> lv_total THEN
            "HV_Codigo_Resp" := 409;
            "HV_Mensaje" := 'Todas las personas deben estar autorizadas, en una visita vigente y sin haber salido ni sido denegadas.'; RETURN;
        END IF;
        IF lv_sedes <> 1 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Todas las personas deben ser de la misma sede.'; RETURN;
        END IF;
        IF "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_PORTERIA_REGISTRAR', lv_sede) <> 'Y' THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'No tiene permiso para registrar respaldos en esta sede.'; RETURN;
        END IF;

        INSERT INTO "CAF_Respaldo" ("ID_Catalogo_Sede","Categoria","Tipo_Respaldo","Numero_Documento","Fecha_Hora",
                                    "ID_Usuario_Vigilante","Observacion","UsuarioID_Create")
        VALUES (lv_sede, lv_cat, lv_tipo, lv_num, CURRENT_TIMESTAMP, "HV_UsuarioID",
                NULLIF(TRIM(COALESCE("HV_Observacion", '')), ''), "HV_UsuarioID")
        RETURNING "ID_Respaldo" INTO lv_resp;

        INSERT INTO "CAF_Respaldo_Persona" ("ID_Respaldo","ID_Solicitud_Persona","UsuarioID_Create")
        SELECT lv_resp, P."ID_Solicitud_Persona", "HV_UsuarioID"
          FROM "CAF_Solicitud_Persona" P
         WHERE lv_lista LIKE '%,' || CAST(P."ID_Solicitud_Persona" AS VARCHAR) || ',%';

        "HV_ID_Respaldo_Result" := lv_resp;
        "HV_Codigo_Resp" := 100;
        "HV_Mensaje" := 'Respaldo registrado.';
    EXCEPTION WHEN OTHERS THEN
        "HV_ID_Respaldo_Result" := 0;
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_RESPALDO_REGISTRAR';
    END;
END;
$_$;

-- Name: ERP_CAF_SOLICITUD_ADJUNTO_AGREGAR(bigint, character varying, character varying, bytea, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_ADJUNTO_AGREGAR"(IN "HV_ID_Solicitud" bigint, IN "HV_Nombre_Archivo" character varying, IN "HV_Tipo_Contenido" character varying, IN "HV_Contenido" bytea, IN "HV_UsuarioID" bigint, INOUT "HV_ID_Adjunto_Result" bigint DEFAULT NULL::bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $_$
DECLARE
    lv_n      INT := 0;
    lv_owner  BIGINT;
    lv_nombre VARCHAR(500);
    lv_ext    VARCHAR(10);
    lv_hash   VARCHAR(64);
    lv_tot    BIGINT := 0;
    lv_ed     CHAR(1);
    lv_motivo VARCHAR(250);
    lv_c      INT;
    lv_m      VARCHAR(250);
BEGIN
    -- V1.0 2026-10-29
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_ADJUNTO_AGREGAR';
    "HV_ID_Adjunto_Result" := 0;
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" <= 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        SELECT COUNT(*), MAX("ID_Usuario_Solicitante") INTO lv_n, lv_owner
          FROM "CAF_Solicitud" WHERE "ID_Solicitud" = "HV_ID_Solicitud" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'La solicitud no existe.'; RETURN; END IF;
        IF lv_owner <> "HV_UsuarioID" THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Solo quien creó la solicitud puede adjuntar documentos.'; RETURN;
        END IF;
        SELECT I."Editar_Datos", I."Motivo_Editar_Datos" INTO lv_ed, lv_motivo FROM "ERP_CAF_SOLICITUD_INDICADORES"("HV_ID_Solicitud") I;
        IF lv_ed IS DISTINCT FROM 'Y' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := LEFT('No se pueden modificar los documentos: ' || COALESCE(lv_motivo, 'la solicitud ya no admite cambios.'), 250); RETURN;
        END IF;

        -- Nombre: sin carpetas, sin caracteres de control, con extensión permitida
        lv_nombre := TRIM(REGEXP_REPLACE(COALESCE("HV_Nombre_Archivo", ''), '^.*[\\/]', ''));
        lv_nombre := REGEXP_REPLACE(lv_nombre, '[[:cntrl:]]', '', 'g');
        IF LENGTH(lv_nombre) = 0 OR LENGTH(lv_nombre) > 200 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El nombre del archivo debe tener entre 1 y 200 caracteres.'; RETURN;
        END IF;
        lv_ext := LOWER(SUBSTRING(lv_nombre FROM '\.([^.]+)$'));
        IF lv_ext IS NULL OR lv_ext NOT IN ('pdf','doc','docx','xls','xlsx') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Solo se permiten archivos PDF, Word (DOC, DOCX) y Excel (XLS, XLSX).'; RETURN;
        END IF;
        IF "HV_Contenido" IS NULL OR LENGTH("HV_Contenido") = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El archivo está vacío.'; RETURN;
        END IF;
        IF LENGTH("HV_Contenido") > 5242880 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El archivo supera el máximo de 5 MB.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_n FROM "CAF_Solicitud_Adjunto" WHERE "ID_Solicitud" = "HV_ID_Solicitud" AND "Eliminado" = 'N';
        IF lv_n >= 10 THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'Una solicitud admite como máximo 10 documentos. Retire uno para agregar otro.'; RETURN;
        END IF;
        -- El correo lleva los documentos como adjuntos (tope 20 MB): se corta aquí para que nunca falle el envío.
        SELECT COALESCE(SUM("Tamano_Bytes"), 0) INTO lv_tot FROM "CAF_Solicitud_Adjunto" WHERE "ID_Solicitud" = "HV_ID_Solicitud" AND "Eliminado" = 'N';
        IF lv_tot + LENGTH("HV_Contenido") > 20971520 THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'Los documentos de una solicitud no pueden sumar más de 20 MB. Retire alguno o use un archivo más liviano.'; RETURN;
        END IF;
        lv_hash := ENCODE(SHA256("HV_Contenido"), 'hex');
        SELECT COUNT(*) INTO lv_n FROM "CAF_Solicitud_Adjunto" WHERE "ID_Solicitud" = "HV_ID_Solicitud" AND "Eliminado" = 'N' AND "Hash_SHA256" = lv_hash;
        IF lv_n > 0 THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'Ese documento ya está adjunto a la solicitud.'; RETURN;
        END IF;

        INSERT INTO "CAF_Solicitud_Adjunto" ("ID_Solicitud","Nombre_Archivo","Extension","Tipo_Contenido","Tamano_Bytes","Hash_SHA256","Contenido","UsuarioID_Create")
        VALUES ("HV_ID_Solicitud", lv_nombre, lv_ext, LEFT(COALESCE("HV_Tipo_Contenido", 'application/octet-stream'), 100), LENGTH("HV_Contenido"), lv_hash, "HV_Contenido", "HV_UsuarioID")
        RETURNING "ID_Solicitud_Adjunto" INTO "HV_ID_Adjunto_Result";

        CALL "ERP_CAF_EVENTO_REGISTRAR"('SOLICITUD', "HV_ID_Solicitud", "HV_ID_Solicitud", 'ADJUNTO_AGREGAR', 'Documento: ' || lv_nombre, "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'evento: %', lv_m; END IF;

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Documento adjuntado.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_ADJUNTO_AGREGAR';
        "HV_ID_Adjunto_Result" := 0;
    END;
END;
$_$;

-- Name: ERP_CAF_SOLICITUD_ADJUNTO_CORREO(bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_ADJUNTO_CORREO"("HV_UsuarioID" bigint, "HV_ID_Solicitud" bigint) RETURNS TABLE("ID_Solicitud_Adjunto" bigint, "Nombre_Archivo" character varying, "Extension" character varying, "Contenido" bytea, "Almacen" character varying, "Drive_Archivo_Id" character varying)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.1 2026-12-04 (D-288). V1.0 2026-10-29
    IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" <> 0 THEN RETURN; END IF;
    RETURN QUERY
    SELECT A."ID_Solicitud_Adjunto", A."Nombre_Archivo", A."Extension", A."Contenido", CAST(A."Almacen" AS VARCHAR), CAST(A."Drive_Archivo_Id" AS VARCHAR)
      FROM "CAF_Solicitud_Adjunto" A WHERE A."ID_Solicitud" = "HV_ID_Solicitud" AND A."Eliminado" = 'N'
     ORDER BY A."ID_Solicitud_Adjunto";
END;
$$;

-- Name: ERP_CAF_SOLICITUD_ADJUNTO_LISTAR(bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_ADJUNTO_LISTAR"("HV_UsuarioID" bigint, "HV_ID_Solicitud" bigint) RETURNS TABLE("ID_Solicitud_Adjunto" bigint, "ID_Solicitud" bigint, "Nombre_Archivo" character varying, "Extension" character varying, "Tamano_Bytes" bigint, "Fecha" timestamp without time zone, "Puede_Quitar" character, "Almacen" character varying, "Drive_Intentos" integer, "Drive_Error" character varying)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE
    lv_owner BIGINT;
    lv_ed    CHAR(1);
BEGIN
    -- V1.0 2026-10-29 · V1.1 2026-12-14 (D-318): se agrega el estado de Drive (Almacen, Drive_Intentos, Drive_Error)
    IF "ERP_CAF_FN_ADJUNTO_VISIBLE"("HV_UsuarioID", "HV_ID_Solicitud") <> 'Y' THEN RETURN; END IF;
    SELECT S."ID_Usuario_Solicitante" INTO lv_owner FROM "CAF_Solicitud" S WHERE S."ID_Solicitud" = "HV_ID_Solicitud";
    SELECT I."Editar_Datos" INTO lv_ed FROM "ERP_CAF_SOLICITUD_INDICADORES"("HV_ID_Solicitud") I;
    RETURN QUERY
    SELECT A."ID_Solicitud_Adjunto", A."ID_Solicitud", A."Nombre_Archivo", A."Extension", A."Tamano_Bytes", A."CreateDate",
           CAST(CASE WHEN lv_owner = "HV_UsuarioID" AND lv_ed = 'Y' THEN 'Y' ELSE 'N' END AS CHAR(1)),
           CAST(A."Almacen" AS VARCHAR), A."Drive_Intentos", CAST(A."Drive_Error" AS VARCHAR)
      FROM "CAF_Solicitud_Adjunto" A
     WHERE A."ID_Solicitud" = "HV_ID_Solicitud" AND A."Eliminado" = 'N'
     ORDER BY A."ID_Solicitud_Adjunto";
END;
$$;

-- Name: ERP_CAF_SOLICITUD_ADJUNTO_OBTENER(bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_ADJUNTO_OBTENER"("HV_UsuarioID" bigint, "HV_ID_Solicitud_Adjunto" bigint) RETURNS TABLE("ID_Solicitud_Adjunto" bigint, "ID_Solicitud" bigint, "Nombre_Archivo" character varying, "Extension" character varying, "Tamano_Bytes" bigint, "Contenido" bytea, "Almacen" character varying, "Drive_Archivo_Id" character varying)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE
    lv_sol BIGINT;
BEGIN
    -- V1.1 2026-12-04 (D-288). V1.0 2026-10-29
    SELECT A."ID_Solicitud" INTO lv_sol FROM "CAF_Solicitud_Adjunto" A WHERE A."ID_Solicitud_Adjunto" = "HV_ID_Solicitud_Adjunto" AND A."Eliminado" = 'N';
    IF lv_sol IS NULL OR "ERP_CAF_FN_ADJUNTO_VISIBLE"("HV_UsuarioID", lv_sol) <> 'Y' THEN RETURN; END IF;
    RETURN QUERY
    SELECT A."ID_Solicitud_Adjunto", A."ID_Solicitud", A."Nombre_Archivo", A."Extension", A."Tamano_Bytes", A."Contenido",
           CAST(A."Almacen" AS VARCHAR), CAST(A."Drive_Archivo_Id" AS VARCHAR)
      FROM "CAF_Solicitud_Adjunto" A WHERE A."ID_Solicitud_Adjunto" = "HV_ID_Solicitud_Adjunto" AND A."Eliminado" = 'N';
END;
$$;

-- Name: ERP_CAF_SOLICITUD_ADJUNTO_QUITAR(bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_ADJUNTO_QUITAR"(IN "HV_ID_Solicitud_Adjunto" bigint, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_sol    BIGINT;
    lv_nombre VARCHAR(200);
    lv_owner  BIGINT;
    lv_ed     CHAR(1);
    lv_motivo VARCHAR(250);
    lv_c      INT;
    lv_m      VARCHAR(250);
BEGIN
    -- V1.0 2026-10-29
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_ADJUNTO_QUITAR';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" <= 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        SELECT A."ID_Solicitud", A."Nombre_Archivo", S."ID_Usuario_Solicitante" INTO lv_sol, lv_nombre, lv_owner
          FROM "CAF_Solicitud_Adjunto" A JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = A."ID_Solicitud"
         WHERE A."ID_Solicitud_Adjunto" = "HV_ID_Solicitud_Adjunto" AND A."Eliminado" = 'N';
        IF lv_sol IS NULL THEN "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El documento no existe.'; RETURN; END IF;
        IF lv_owner <> "HV_UsuarioID" THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Solo quien creó la solicitud puede retirar documentos.'; RETURN;
        END IF;
        SELECT I."Editar_Datos", I."Motivo_Editar_Datos" INTO lv_ed, lv_motivo FROM "ERP_CAF_SOLICITUD_INDICADORES"(lv_sol) I;
        IF lv_ed IS DISTINCT FROM 'Y' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := LEFT('No se pueden modificar los documentos: ' || COALESCE(lv_motivo, 'la solicitud ya no admite cambios.'), 250); RETURN;
        END IF;

        UPDATE "CAF_Solicitud_Adjunto" SET "Eliminado" = 'Y', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Solicitud_Adjunto" = "HV_ID_Solicitud_Adjunto";
        CALL "ERP_CAF_EVENTO_REGISTRAR"('SOLICITUD', lv_sol, lv_sol, 'ADJUNTO_QUITAR', 'Documento: ' || lv_nombre, "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'evento: %', lv_m; END IF;

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Documento retirado.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_ADJUNTO_QUITAR';
    END;
END;
$$;

-- Name: ERP_CAF_SOLICITUD_BANDEJA_LISTAR(bigint, bigint, character varying, character varying, character varying, character varying, date, character varying, integer, integer); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_BANDEJA_LISTAR"("HV_UsuarioID" bigint, "HV_ID_Catalogo_Sede" bigint DEFAULT NULL::bigint, "HV_Pestana" character varying DEFAULT 'TODAS'::character varying, "HV_Empresa" character varying DEFAULT NULL::character varying, "HV_Solicitante" character varying DEFAULT NULL::character varying, "HV_Persona" character varying DEFAULT NULL::character varying, "HV_Fecha" date DEFAULT NULL::date, "HV_Estado" character varying DEFAULT NULL::character varying, "HV_Pagina" integer DEFAULT 1, "HV_Tamano" integer DEFAULT 0) RETURNS TABLE("ID_Solicitud" bigint, "Codigo" character varying, "ID_Catalogo_Sede" bigint, "Sede" character varying, "Tipo_Acceso" character varying, "Fecha_Hora_Prevista" timestamp without time zone, "Es_Hoy" character, "Empresa_Visitante" character varying, "ID_Usuario_Solicitante" bigint, "Solicitante_Nombre" character varying, "Estado" character varying, "Avance" character varying, "Total_Personas" integer, "Autorizadas" integer, "Observadas" integer, "Pendientes" integer, "Rechazadas" integer, "Retiradas" integer, "Por_Decidir_Mis" integer, "Personas_Nombres" character varying, "Fecha_Envio" timestamp without time zone, "Tipo_Acceso_Codigo" character varying, "Dias_Atraso" integer, "Franja_Sin_Aprobar" integer, "Correo_Estado" character varying, "Dias_Fechas" character varying, "Total_Filas" bigint)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE
    lv_pag  INT := GREATEST(COALESCE("HV_Pagina", 1), 1);
    lv_tam  INT := GREATEST(COALESCE("HV_Tamano", 0), 0);
    lv_pest VARCHAR(20)  := UPPER(TRIM(COALESCE("HV_Pestana", 'TODAS')));
    lv_emp  VARCHAR(300) := "ERP_CAF_FN_NORMALIZAR"(TRIM(COALESCE("HV_Empresa", '')));
    lv_sol  VARCHAR(300) := "ERP_CAF_FN_NORMALIZAR"(TRIM(COALESCE("HV_Solicitante", '')));
    lv_per  VARCHAR(300) := "ERP_CAF_FN_NORMALIZAR"(TRIM(COALESCE("HV_Persona", '')));
BEGIN
    -- V1.2 2026-11-27: + Dias_Fechas (fechas de los días si hay varios)
    -- V1.1 2026-11-11 (D-233): + Tipo_Acceso_Codigo y Empresa_Destino_Codigo (etiquetas); Personas_Nombres ahora trae el documento
    -- V1.0 2026-10-17
    IF lv_pest NOT IN ('POR_DECIDIR', 'TODAS', 'FUERA_DE_TIEMPO') THEN RETURN; END IF;
    -- D-296: primero se eligen (y se numeran) las solicitudes que pasan el filtro; los indicadores y el resto
    -- se calculan solo para la página pedida. HV_Tamano = 0 devuelve todas. Total_Filas = cuántas pasan el filtro.
    RETURN QUERY
    WITH C AS (
        SELECT S."ID_Solicitud" AS id_sol, CAST(ROW_NUMBER() OVER (ORDER BY CASE WHEN lv_pest = 'FUERA_DE_TIEMPO' THEN S."Fecha_Hora_Prevista" END DESC,
              CASE WHEN lv_pest = 'POR_DECIDIR' THEN S."Fecha_Hora_Prevista" END ASC,
              CASE WHEN lv_pest = 'POR_DECIDIR' THEN S."ID_Solicitud" END ASC,
              S."Fecha_Hora_Prevista" DESC, S."ID_Solicitud" DESC) AS BIGINT) AS rn,
               CAST(COUNT(*) OVER () AS BIGINT) AS total
          FROM "CAF_Solicitud" S
      LEFT JOIN (SELECT X."ID_Solicitud" AS id_sol, COUNT(DISTINCT X."ID_Solicitud_Persona") AS n
                   FROM "ERP_CAF_SOLICITUD_PASOS_DECIDIBLES"("HV_UsuarioID", NULL) X
                  WHERE lv_pest = 'POR_DECIDIR'   -- D-296: solo esta pestaña necesita «lo que puedo decidir» de todas las solicitudes
                  GROUP BY X."ID_Solicitud") D ON D.id_sol = S."ID_Solicitud"
      LEFT JOIN "CAF_GOVERNANCE"."Catalogo_Sede" SE ON SE."ID_Catalogo_Sede" = S."ID_Catalogo_Sede"
      LEFT JOIN "Catalogo_Tipo_Acceso" TA ON TA."ID_Catalogo_Tipo_Acceso" = S."ID_Catalogo_Tipo_Acceso"
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" U ON U."UsuarioID" = S."ID_Usuario_Solicitante"
     WHERE S."Eliminado" = 'N'
         AND ("HV_ID_Catalogo_Sede" IS NULL OR S."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede")
         AND ((lv_pest = 'POR_DECIDIR' AND D.n IS NOT NULL)
              OR (lv_pest = 'TODAS' AND S."ID_Catalogo_Sede" IN (SELECT SD."ID_Catalogo_Sede" FROM "CAF_GOVERNANCE"."Catalogo_Sede" SD   -- D-296: el permiso se evalúa una vez por sede, no por solicitud
                                                         WHERE "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_SOLICITUD_VER_TODAS', SD."ID_Catalogo_Sede") = 'Y'))
              OR (lv_pest = 'FUERA_DE_TIEMPO' AND S."Estado" = 'VENCIDA' AND "ERP_CAF_FN_SOLICITUD_FT_VISIBLE"("HV_UsuarioID", S."ID_Solicitud") = 'Y'))
         AND ("HV_Estado" IS NULL OR LENGTH(TRIM("HV_Estado")) = 0 OR S."Estado" = UPPER(TRIM("HV_Estado")))
         AND ("HV_Fecha" IS NULL OR CAST(S."Fecha_Hora_Prevista" AS DATE) = "HV_Fecha")
         AND (LENGTH(lv_emp) = 0 OR "ERP_CAF_FN_NORMALIZAR"(S."Empresa_Visitante") LIKE '%' || lv_emp || '%')
         AND (LENGTH(lv_sol) = 0 OR "ERP_CAF_FN_NORMALIZAR"(U."Apellido_Paterno" || ' ' || COALESCE(U."Apellido_Materno", '') || ' ' || U."Nombres") LIKE '%' || lv_sol || '%')
         AND (LENGTH(lv_per) = 0
              OR EXISTS (SELECT 1 FROM "CAF_Solicitud_Persona" P
                           JOIN "CAF_Persona_Externa" PE ON PE."ID_Persona_Externa" = P."ID_Persona_Externa"
                          WHERE P."ID_Solicitud" = S."ID_Solicitud" AND P."Eliminado" = 'N'
                            AND ("ERP_CAF_FN_NORMALIZAR"(PE."Apellido_Paterno" || ' ' || COALESCE(PE."Apellido_Materno", '') || ' ' || PE."Nombres") LIKE '%' || lv_per || '%'
                                 OR LOWER(PE."Numero_Documento") LIKE '%' || lv_per || '%')))
  
    )
    SELECT S."ID_Solicitud", S."Codigo", S."ID_Catalogo_Sede", SE."Descripcion",
           TA."Descripcion", S."Fecha_Hora_Prevista",
           CAST(CASE WHEN CAST(S."Fecha_Hora_Prevista" AS DATE) = CURRENT_DATE THEN 'Y' ELSE 'N' END AS CHAR(1)),
           S."Empresa_Visitante", S."ID_Usuario_Solicitante",
           CAST(CASE WHEN U."UsuarioID" IS NULL THEN NULL
                     ELSE U."Apellido_Paterno" || COALESCE(' ' || U."Apellido_Materno", '') || ', ' || U."Nombres" END AS VARCHAR),
           S."Estado", I."Avance",
           I."Total_Personas", I."Autorizadas", I."Observadas", I."Pendientes", I."Rechazadas", I."Retiradas",
           CAST((SELECT COUNT(DISTINCT X."ID_Solicitud_Persona") FROM "ERP_CAF_SOLICITUD_PASOS_DECIDIBLES"("HV_UsuarioID", S."ID_Solicitud") X) AS INT),
           "ERP_CAF_FN_PERSONAS_RESUMEN"(S."ID_Solicitud"),
           S."Fecha_Envio", CAST(TA."Codigo" AS VARCHAR),
           I."Dias_Atraso", I."Franja_Sin_Aprobar", "ERP_CAF_FN_SOLICITUD_CORREO_ESTADO"(S."ID_Solicitud"),
           CAST(CASE WHEN (SELECT COUNT(*) FROM "CAF_Solicitud_Dia" DD WHERE DD."ID_Solicitud" = S."ID_Solicitud" AND DD."Eliminado" = 'N') > 1
                     THEN (SELECT STRING_AGG(TO_CHAR(DD."Fecha", 'YYYY-MM-DD'), ',' ORDER BY DD."Fecha") FROM "CAF_Solicitud_Dia" DD WHERE DD."ID_Solicitud" = S."ID_Solicitud" AND DD."Eliminado" = 'N') END AS VARCHAR),
           C.total
      FROM C
      JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = C.id_sol
      CROSS JOIN LATERAL "ERP_CAF_SOLICITUD_INDICADORES"(S."ID_Solicitud") I   -- D-294: solo para las que pasan el filtro
      LEFT JOIN "CAF_GOVERNANCE"."Catalogo_Sede" SE ON SE."ID_Catalogo_Sede" = S."ID_Catalogo_Sede"
      LEFT JOIN "Catalogo_Tipo_Acceso" TA ON TA."ID_Catalogo_Tipo_Acceso" = S."ID_Catalogo_Tipo_Acceso"
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" U ON U."UsuarioID" = S."ID_Usuario_Solicitante"
     WHERE lv_tam = 0 OR (C.rn > (lv_pag - 1) * lv_tam AND C.rn <= lv_pag * lv_tam)
     ORDER BY C.rn;
END;
$$;

-- Name: ERP_CAF_SOLICITUD_CANCELAR(bigint, character varying, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_CANCELAR"(IN "HV_ID_Solicitud" bigint, IN "HV_Motivo_Cancelacion" character varying, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_n      INT := 0;
    lv_sede   BIGINT;
    lv_owner  BIGINT;
    lv_estado VARCHAR(20);
    lv_fecha  TIMESTAMP;
    lv_codsol VARCHAR(20);
    lv_aut    INT := 0;
    lv_c      INT;
    lv_m      VARCHAR(250);
    lv_dest   VARCHAR(2000);
    lv_port   VARCHAR(2000);
    lv_copia  VARCHAR(2000);
    lv_tipo   BIGINT;
    lv_tcod   VARCHAR(50);
    lv_eop    VARCHAR(20);
BEGIN
    -- V2.0 mudanza (solo personas)
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_CANCELAR';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        -- Serializa por solicitud: si dos personas deciden a la vez, la segunda espera y ve lo ya registrado
        UPDATE "CAF_Solicitud" SET "UpdateDate" = "UpdateDate" WHERE "ID_Solicitud" = "HV_ID_Solicitud";
        SELECT COUNT(*), MAX("ID_Catalogo_Sede"), MAX("ID_Usuario_Solicitante"), MAX("Estado"), MAX("Fecha_Hora_Prevista"), MAX("Codigo"),
               MAX("ID_Catalogo_Tipo_Acceso")
          INTO lv_n, lv_sede, lv_owner, lv_estado, lv_fecha, lv_codsol, lv_tipo
          FROM "CAF_Solicitud" WHERE "ID_Solicitud" = "HV_ID_Solicitud" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'La solicitud no existe.'; RETURN;
        END IF;
        SELECT "Codigo" INTO lv_tcod FROM "Catalogo_Tipo_Acceso" WHERE "ID_Catalogo_Tipo_Acceso" = lv_tipo;
        IF lv_owner <> "HV_UsuarioID" OR "ERP_CAF_FN_PERMISO_TIPO"("HV_UsuarioID", lv_tcod, lv_sede) <> 'Y' THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'La solicitud no es suya o no tiene permiso para cancelarla.'; RETURN;
        END IF;
        IF lv_estado = 'CANCELADA' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La solicitud ya está cancelada.'; RETURN;
        END IF;
        IF lv_estado = 'VENCIDA' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La solicitud está vencida: nadie la decidió a tiempo. El solicitante debe usar «Reutilizar» con una fecha nueva.'; RETURN;
        END IF;
        IF CAST(lv_fecha AS DATE) < CURRENT_DATE THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La fecha de la visita ya pasó.'; RETURN;
        END IF;
        SELECT COUNT(*) INTO lv_n FROM "CAF_Solicitud_Persona"
         WHERE "ID_Solicitud" = "HV_ID_Solicitud" AND "Eliminado" = 'N' AND "Estado" <> 'ESPERADA';
        IF lv_n > 0 THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'Ya ingresó una persona: no se puede cancelar. Retire a quienes faltan.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_aut FROM "CAF_Solicitud_Persona"
         WHERE "ID_Solicitud" = "HV_ID_Solicitud" AND "Eliminado" = 'N' AND "Aprobacion" = 'APROBADA';

        UPDATE "CAF_Solicitud"
           SET "Estado" = 'CANCELADA', "Motivo_Cancelacion" = NULLIF(TRIM("HV_Motivo_Cancelacion"), ''),
               "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Solicitud" = "HV_ID_Solicitud";

        CALL "ERP_CAF_EVENTO_REGISTRAR"('SOLICITUD', "HV_ID_Solicitud", "HV_ID_Solicitud", 'CANCELAR',
             COALESCE(NULLIF(TRIM("HV_Motivo_Cancelacion"), ''), 'Sin motivo indicado'), "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'evento: %', lv_m; END IF;

        -- Si ya había personas autorizadas, Vigilancia y los aprobadores deben enterarse
        IF lv_aut > 0 THEN
            CALL "ERP_CAF_SOLICITUD_DESTINATARIOS"("HV_ID_Solicitud", 'APROBADORES', NULL, lv_dest, lv_c, lv_m);
            CALL "ERP_CAF_SOLICITUD_DESTINATARIOS"("HV_ID_Solicitud", 'PORTERIA', NULL, lv_port, lv_c, lv_m);
            CALL "ERP_CAF_CORREO_ENCOLAR"('SOLICITUD_CANCELADA', "HV_ID_Solicitud",
                 CASE WHEN lv_dest IS NULL THEN lv_port WHEN lv_port IS NULL THEN lv_dest ELSE lv_dest || '; ' || lv_port END,
                 "ERP_CAF_FN_COPIA_CORREO"("HV_ID_Solicitud", 'Y', 'N', 'N', 'Y'),
                 'Solicitud ' || lv_codsol || ' cancelada',
                 'La solicitud fue cancelada. ' || COALESCE(NULLIF(TRIM("HV_Motivo_Cancelacion"), ''), ''),
                 "HV_UsuarioID", lv_c, lv_m);
        END IF;

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Solicitud cancelada correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_CANCELAR';
    END;
END;
$$;

-- Name: ERP_CAF_SOLICITUD_CONTADORES(bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_CONTADORES"("HV_UsuarioID" bigint, "HV_ID_Catalogo_Sede" bigint DEFAULT NULL::bigint) RETURNS TABLE("Mis_Con_Observadas" integer, "Por_Decidir_Solicitudes" integer, "Por_Decidir_Personas" integer, "Fuera_De_Tiempo" integer)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE
    lv_obs INT := 0;
    lv_sol INT := 0;
    lv_per INT := 0;
    lv_ft  INT := 0;
BEGIN
    -- V1.1 2026-11-19 (D-251): + Fuera_De_Tiempo y las vencidas ya no cuentan como observadas
    -- V1.0 2026-10-17
    SELECT CAST(COUNT(*) AS INT) INTO lv_obs
      FROM "CAF_Solicitud" S
     WHERE S."Eliminado" = 'N' AND S."ID_Usuario_Solicitante" = "HV_UsuarioID" AND S."Estado" NOT IN ('CANCELADA','VENCIDA')
       AND ("HV_ID_Catalogo_Sede" IS NULL OR S."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede")
       AND "ERP_CAF_FN_ES_SOLICITANTE"("HV_UsuarioID", S."ID_Catalogo_Sede") = 'Y'
       AND EXISTS (SELECT 1 FROM "CAF_Solicitud_Persona" P
                    WHERE P."ID_Solicitud" = S."ID_Solicitud" AND P."Eliminado" = 'N' AND P."Aprobacion" = 'OBSERVADA');

    SELECT CAST(COUNT(DISTINCT X."ID_Solicitud") AS INT), CAST(COUNT(DISTINCT X."ID_Solicitud_Persona") AS INT) INTO lv_sol, lv_per
      FROM "ERP_CAF_SOLICITUD_PASOS_DECIDIBLES"("HV_UsuarioID", NULL) X
      JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = X."ID_Solicitud"
     WHERE ("HV_ID_Catalogo_Sede" IS NULL OR S."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede");

    SELECT CAST(COUNT(*) AS INT) INTO lv_ft
      FROM "CAF_Solicitud" S
     WHERE S."Eliminado" = 'N' AND S."Estado" = 'VENCIDA'
       AND ("HV_ID_Catalogo_Sede" IS NULL OR S."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede")
       AND "ERP_CAF_FN_SOLICITUD_FT_VISIBLE"("HV_UsuarioID", S."ID_Solicitud") = 'Y';

    RETURN QUERY SELECT lv_obs, lv_sol, lv_per, lv_ft;
END;
$$;

-- Name: ERP_CAF_SOLICITUD_COPIAS_GUARDAR(bigint, character varying, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_COPIAS_GUARDAR"(IN "HV_ID_Solicitud" bigint, IN "HV_Copias" character varying, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_resto VARCHAR(2100);
    lv_item  VARCHAR(200);
    lv_pos   INT := 0;
    lv_n     INT := 0;
BEGIN
    -- V1.0 2026-10-16
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_COPIAS_GUARDAR';
    BEGIN
        IF "ERP_CAF_FN_COPIAS_VALIDAS"("HV_Copias") <> 'Y' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La lista de correos en copia no es válida.'; RETURN;
        END IF;

        lv_resto := LOWER(REPLACE(REPLACE(COALESCE("HV_Copias", ''), ' ', ''), ';', ','));

        -- Se retiran todas; luego se reactivan o agregan las que vienen
        UPDATE "CAF_Solicitud_Copia_Correo"
           SET "Eliminado" = 'Y', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Solicitud" = "HV_ID_Solicitud" AND "Eliminado" = 'N';

        WHILE LENGTH(lv_resto) > 0 LOOP
            lv_pos := POSITION(',' IN lv_resto);
            IF lv_pos = 0 THEN
                lv_item  := lv_resto;
                lv_resto := '';
            ELSE
                lv_item  := SUBSTRING(lv_resto FROM 1 FOR lv_pos - 1);
                lv_resto := SUBSTRING(lv_resto FROM lv_pos + 1);
            END IF;

            SELECT COUNT(*) INTO lv_n FROM "CAF_Solicitud_Copia_Correo"
             WHERE "ID_Solicitud" = "HV_ID_Solicitud" AND LOWER("Correo") = lv_item;
            IF lv_n > 0 THEN
                UPDATE "CAF_Solicitud_Copia_Correo"
                   SET "Eliminado" = 'N', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
                 WHERE "ID_Solicitud" = "HV_ID_Solicitud" AND LOWER("Correo") = lv_item;
            ELSE
                INSERT INTO "CAF_Solicitud_Copia_Correo" ("ID_Solicitud","Correo","UsuarioID_Create")
                VALUES ("HV_ID_Solicitud", lv_item, "HV_UsuarioID");
            END IF;
        END LOOP;

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Copias de correo guardadas.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_COPIAS_GUARDAR';
    END;
END;
$$;

-- Name: ERP_CAF_SOLICITUD_CORREOS_LISTAR(bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_CORREOS_LISTAR"("HV_UsuarioID" bigint, "HV_ID_Solicitud" bigint) RETURNS TABLE("ID_Correo_Pendiente" bigint, "Tipo" character varying, "Destinatarios" character varying, "Copia" character varying, "Asunto" character varying, "Estado" character varying, "Intentos" bigint, "Ultimo_Error" character varying, "CreateDate" timestamp without time zone, "Fecha_Envio" timestamp without time zone, "Es_Reenvio" character, "Enviado_Por" character varying)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-11-19
    IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" <= 0
       OR "ERP_CAF_FN_SOLICITUD_VISIBLE"("HV_UsuarioID", "HV_ID_Solicitud") <> 'Y' THEN RETURN; END IF;
    RETURN QUERY
    SELECT C."ID_Correo_Pendiente", C."Tipo", C."Destinatarios", C."Copia", C."Asunto", C."Estado", C."Intentos",
           CAST(CASE WHEN C."Estado" = 'ERROR' THEN LEFT(C."Ultimo_Error", 400) ELSE NULL END AS VARCHAR),
           C."CreateDate", C."Fecha_Envio",
           CAST(CASE WHEN C."Tipo" = 'SOLICITUD_REENVIO' THEN 'Y' ELSE 'N' END AS CHAR(1)),
           CAST(CASE WHEN C."Tipo" = 'SOLICITUD_REENVIO' AND U."UsuarioID" IS NOT NULL
                     THEN U."Nombres" || ' ' || U."Apellido_Paterno" ELSE NULL END AS VARCHAR)
      FROM "CAF_Correo_Pendiente" C
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" U ON U."UsuarioID" = C."UsuarioID_Create" AND C."UsuarioID_Create" > 0
     WHERE C."ID_Solicitud" = "HV_ID_Solicitud" AND C."Eliminado" = 'N'
     ORDER BY C."CreateDate" DESC, C."ID_Correo_Pendiente" DESC;
END;
$$;

-- Name: ERP_CAF_SOLICITUD_CORREOS_SUGERIR(character varying); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_CORREOS_SUGERIR"("HV_Texto" character varying DEFAULT NULL::character varying) RETURNS TABLE("Correo" character varying, "Nombre" character varying, "Origen" character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE
    lv_txt VARCHAR := "ERP_CAF_FN_NORMALIZAR"(COALESCE(TRIM("HV_Texto"), ''));
BEGIN
    -- V1.0 2026-11-05
    IF LENGTH(lv_txt) < 2 THEN RETURN; END IF;
    RETURN QUERY
    SELECT Z."Correo", Z."Nombre", Z."Origen"
      FROM (
        SELECT CAST(LOWER(TRIM(U."Email")) AS VARCHAR) AS "Correo",
               CAST(U."Apellido_Paterno" || COALESCE(' ' || U."Apellido_Materno", '') || ', ' || U."Nombres" AS VARCHAR) AS "Nombre",
               CAST('USUARIO' AS VARCHAR) AS "Origen", 1 AS "Rango"
          FROM "CAF_GOVERNANCE"."Usuario" U
         WHERE U."Eliminado" = 'N' AND U."Activo" = 'S' AND U."UsuarioID" > 0
        UNION ALL
        SELECT X."Correo", CAST(NULL AS VARCHAR), CAST('USADO' AS VARCHAR), 2
          FROM (SELECT DISTINCT LOWER(TRIM(C."Correo")) AS "Correo"
                  FROM "CAF_Solicitud_Copia_Correo" C WHERE C."Eliminado" = 'N'
                UNION
                SELECT DISTINCT LOWER(TRIM(P.pc))
                  FROM (SELECT REGEXP_SPLIT_TO_TABLE(COALESCE(S."Contacto_Correos", ''), '[;,]') AS pc
                          FROM "CAF_Solicitud" S WHERE S."Eliminado" = 'N') P) X
         WHERE X."Correo" LIKE '%@%'
           AND NOT EXISTS (SELECT 1 FROM "CAF_GOVERNANCE"."Usuario" U2 WHERE LOWER(TRIM(U2."Email")) = X."Correo")
      ) Z
     WHERE "ERP_CAF_FN_NORMALIZAR"(Z."Correo" || ' ' || COALESCE(Z."Nombre", '')) LIKE '%' || lv_txt || '%'
     ORDER BY Z."Rango", Z."Nombre", Z."Correo"
     LIMIT 12;
END;
$$;

-- Name: ERP_CAF_SOLICITUD_CORREO_REENVIAR(bigint, bigint, character, character varying, character, character varying, character varying, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_CORREO_REENVIAR"(IN "HV_UsuarioID" bigint, IN "HV_ID_Solicitud" bigint, IN "HV_Mismos" character, IN "HV_Adicionales" character varying, IN "HV_Con_Adjuntos" character, IN "HV_Token" character varying, INOUT "HV_Destinatarios" character varying DEFAULT NULL::character varying, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $_$
DECLARE
    lv_mismos  CHAR(1) := UPPER(COALESCE("HV_Mismos", ''));
    lv_adic    VARCHAR(2000) := LOWER(TRIM(COALESCE("HV_Adicionales", '')));
    lv_malo    VARCHAR(200);
    lv_n_adic  INT := 0;
    lv_lista   VARCHAR(4000);
    lv_cod     VARCHAR(30);
    lv_nom     VARCHAR(200);
    lv_cor     VARCHAR(200);
    lv_c       INT;
    lv_m       VARCHAR(250);
    lv_con     CHAR(1) := CASE WHEN UPPER(COALESCE("HV_Con_Adjuntos", 'N')) = 'Y' THEN 'Y' ELSE 'N' END;
    lv_tok     VARCHAR(40) := TRIM(COALESCE("HV_Token", ''));
    lv_idc     BIGINT;
    lv_extra   INT := 0;
BEGIN
    -- V1.0 2026-11-19. V1.1 2026-12-04 (D-289): HV_Con_Adjuntos y HV_Token (archivos extra solo para este correo).
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_CORREO_REENVIAR';
    "HV_Destinatarios" := NULL;
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" <= 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        IF "ERP_CAF_FN_SOLICITUD_VISIBLE"("HV_UsuarioID", "HV_ID_Solicitud") <> 'Y' THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'La solicitud no existe o no puede verla.'; RETURN;
        END IF;
        IF lv_mismos NOT IN ('Y', 'N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Indique si se reenvía a los mismos destinatarios.'; RETURN;
        END IF;

        -- Correos adicionales: separados por «;», «,» o espacios; cada uno debe tener formato de correo.
        DROP TABLE IF EXISTS tmp_reenvio_dest;
        CREATE TEMP TABLE tmp_reenvio_dest ("Correo" VARCHAR(200) NOT NULL) ON COMMIT DROP;
        IF lv_adic <> '' THEN
            INSERT INTO tmp_reenvio_dest ("Correo")
            SELECT DISTINCT TRIM(x) FROM regexp_split_to_table(lv_adic, '[;,[:space:]]+') AS x WHERE TRIM(x) <> '';
            SELECT MAX("Correo") INTO lv_malo FROM tmp_reenvio_dest WHERE "Correo" !~ '^[^[:space:]@;,]+@[^[:space:]@;,]+\.[^[:space:]@;,]+$';
            IF lv_malo IS NOT NULL THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := LEFT('«' || lv_malo || '» no parece un correo válido.', 250); RETURN;
            END IF;
            SELECT COUNT(*) INTO lv_n_adic FROM tmp_reenvio_dest;
        END IF;
        IF lv_mismos = 'N' AND lv_n_adic = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Si no reenvía a los mismos destinatarios, indique al menos un correo adicional.'; RETURN;
        END IF;

        -- Un reenvío a la vez: si el anterior sigue en cola, se espera a que salga.
        IF EXISTS (SELECT 1 FROM "CAF_Correo_Pendiente"
                    WHERE "ID_Solicitud" = "HV_ID_Solicitud" AND "Tipo" = 'SOLICITUD_REENVIO' AND "Estado" = 'PENDIENTE' AND "Eliminado" = 'N') THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'Ya hay un reenvío en cola para esta solicitud. Espere a que se envíe.'; RETURN;
        END IF;

        IF lv_mismos = 'Y' THEN
            -- Los que ya recibieron algún correo de esta solicitud (Para y Cc), el solicitante y las copias.
            INSERT INTO tmp_reenvio_dest ("Correo")
            SELECT DISTINCT LOWER(TRIM(x))
              FROM "CAF_Correo_Pendiente" C,
                   LATERAL regexp_split_to_table(COALESCE(C."Destinatarios", '') || ';' || COALESCE(C."Copia", ''), '[;,[:space:]]+') AS x
             WHERE C."ID_Solicitud" = "HV_ID_Solicitud" AND C."Eliminado" = 'N' AND C."Tipo" <> 'SOLICITUD_REENVIO' AND TRIM(x) <> '';
            INSERT INTO tmp_reenvio_dest ("Correo")
            SELECT LOWER(TRIM(U."Email")) FROM "CAF_Solicitud" S
              JOIN "CAF_GOVERNANCE"."Usuario" U ON U."UsuarioID" = S."ID_Usuario_Solicitante" AND U."Eliminado" = 'N' AND U."Activo" = 'S'
             WHERE S."ID_Solicitud" = "HV_ID_Solicitud" AND COALESCE(TRIM(U."Email"), '') <> '';
            INSERT INTO tmp_reenvio_dest ("Correo")
            SELECT LOWER(TRIM(K."Correo")) FROM "CAF_Solicitud_Copia_Correo" K
             WHERE K."ID_Solicitud" = "HV_ID_Solicitud" AND K."Eliminado" = 'N' AND COALESCE(TRIM(K."Correo"), '') <> '';
        END IF;

        SELECT STRING_AGG(Z."Correo", '; ' ORDER BY Z."Correo") INTO lv_lista
          FROM (SELECT DISTINCT "Correo" FROM tmp_reenvio_dest) Z;
        IF lv_lista IS NULL OR LENGTH(lv_lista) = 0 THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'No hay destinatarios para reenviar. Agregue al menos un correo adicional.'; RETURN;
        END IF;
        IF LENGTH(lv_lista) > 2000 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Son demasiados destinatarios para un solo reenvío.'; RETURN;
        END IF;

        SELECT S."Codigo" INTO lv_cod FROM "CAF_Solicitud" S WHERE S."ID_Solicitud" = "HV_ID_Solicitud";
        SELECT U."Nombres" || ' ' || U."Apellido_Paterno", U."Email" INTO lv_nom, lv_cor
          FROM "CAF_GOVERNANCE"."Usuario" U WHERE U."UsuarioID" = "HV_UsuarioID";

        INSERT INTO "CAF_Correo_Pendiente" ("Tipo","ID_Solicitud","Destinatarios","Asunto","Cuerpo","Con_Adjuntos","UsuarioID_Create")
        VALUES ('SOLICITUD_REENVIO', "HV_ID_Solicitud", lv_lista, LEFT('Reenvío de la solicitud ' || lv_cod, 500),
                'Este aviso fue reenviado manualmente por ' || COALESCE(lv_nom, 'un usuario') || '.' || CHR(10)
                || 'Muestra el estado de la solicitud al momento del reenvío.', lv_con, "HV_UsuarioID")
        RETURNING "ID_Correo_Pendiente" INTO lv_idc;

        -- Archivos extra: solo los que subió esta misma persona para esta solicitud con este token y aún no están en otro correo
        IF lv_tok <> '' THEN
            UPDATE "CAF_Correo_Adjunto" SET "ID_Correo_Pendiente" = lv_idc, "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
             WHERE "Token" = lv_tok AND "ID_Solicitud" = "HV_ID_Solicitud" AND "UsuarioID_Create" = "HV_UsuarioID"
               AND "ID_Correo_Pendiente" IS NULL AND "Eliminado" = 'N';
            GET DIAGNOSTICS lv_extra = ROW_COUNT;
        END IF;

        CALL "ERP_CAF_EVENTO_REGISTRAR"('SOLICITUD', "HV_ID_Solicitud", "HV_ID_Solicitud", 'CORREO_REENVIAR',
             'Reenvió el correo con el estado actual a: ' || lv_lista || CASE WHEN lv_mismos = 'N' THEN ' (solo a los correos indicados)' ELSE '' END
             || CASE WHEN lv_con = 'Y' THEN ' · con los documentos de la solicitud' ELSE '' END
             || CASE WHEN lv_extra > 0 THEN ' · con ' || lv_extra || ' archivo(s) adicional(es)' ELSE '' END,
             "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'evento: %', lv_m; END IF;

        "HV_Destinatarios" := lv_lista;
        "HV_Codigo_Resp"   := 100;
        "HV_Mensaje"       := 'Reenvío en cola. Saldrá en unos instantes.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_CORREO_REENVIAR';
    END;
END;
$_$;

-- Name: ERP_CAF_SOLICITUD_CREAR(bigint, bigint, bigint, timestamp without time zone, character varying, bigint, character varying, character varying, character varying, character varying, character varying, bigint, character, character varying, character varying, character varying, character varying, character varying, bigint, bigint, character varying, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_CREAR"(IN "HV_ID_Catalogo_Sede" bigint, IN "HV_ID_Catalogo_Tipo_Acceso" bigint, IN "HV_ID_Personal_Responsable" bigint, IN "HV_Fecha_Hora_Prevista" timestamp without time zone, IN "HV_Empresa_Visitante" character varying, IN "HV_ID_Catalogo_Motivo_Visita" bigint, IN "HV_Motivo_Detalle" character varying, IN "HV_Observaciones" character varying, IN "HV_IDs_Zona" character varying, IN "HV_IDs_Persona_Externa" character varying, IN "HV_Copias" character varying, IN "HV_ID_Solicitud_Origen" bigint, IN "HV_Requiere_Cochera" character, IN "HV_Placa_Vehiculo" character varying, IN "HV_Area_Detalle" character varying, IN "HV_Contacto_Nombre" character varying, IN "HV_Contacto_Telefonos" character varying, IN "HV_Contacto_Correos" character varying, IN "HV_UsuarioID" bigint, INOUT "HV_ID_Solicitud_Result" bigint DEFAULT NULL::bigint, INOUT "HV_Codigo_Solicitud_Result" character varying DEFAULT NULL::character varying, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_n       INT := 0;
    lv_otro    CHAR(1);
    lv_disp    CHAR(1);
    lv_req     CHAR(1);
    lv_z       VARCHAR(2100);
    lv_p       VARCHAR(2100);
    lv_listaZ  VARCHAR(2100);
    lv_listaP  VARCHAR(2100);
    lv_cntZ    INT := 0;
    lv_cntP    INT := 0;
    lv_sctr    CHAR(1);
    lv_epp     CHAR(1);
    lv_id      BIGINT;
    lv_codsol  VARCHAR(20);
    lv_c       INT;
    lv_m       VARCHAR(250);
    lv_estado  VARCHAR(20);
    lv_dest    VARCHAR(2000);
    lv_detalle VARCHAR(500);
    lv_tcod    VARCHAR(50);
    lv_motid   BIGINT;
    lv_motcod  VARCHAR(50);
    lv_coch    CHAR(1);
    lv_placa   VARCHAR(15);
    lv_err     VARCHAR(250);
BEGIN
    -- V2.0 mudanza (solo personas)
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_CREAR';
    "HV_ID_Solicitud_Result" := 0;
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        IF "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_SOLICITUD_PROPIA', "HV_ID_Catalogo_Sede") <> 'Y' THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'No tiene permiso para crear solicitudes en esta sede.'; RETURN;
        END IF;

        SELECT COUNT(*), MAX("Disponible"), MAX("Requiere_Aprobacion"), MAX("Codigo") INTO lv_n, lv_disp, lv_req, lv_tcod
          FROM "Catalogo_Tipo_Acceso" WHERE "ID_Catalogo_Tipo_Acceso" = "HV_ID_Catalogo_Tipo_Acceso" AND "Eliminado" = 'N' AND "Activo" = 'Y';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El tipo de acceso no existe o está inactivo.'; RETURN;
        END IF;
        IF lv_disp <> 'Y' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Ese tipo de acceso todavía no está disponible.'; RETURN;
        END IF;
        IF lv_req = 'Y' THEN
            SELECT COUNT(*) INTO lv_n FROM "Tipo_Acceso_Paso_Aprobacion"
             WHERE "ID_Catalogo_Tipo_Acceso" = "HV_ID_Catalogo_Tipo_Acceso" AND "Eliminado" = 'N' AND "Activo" = 'Y' AND "Obligatorio" = 'Y';
            IF lv_n = 0 THEN
                "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'El tipo de acceso no tiene pasos de aprobación configurados.'; RETURN;
            END IF;
        END IF;

        IF "HV_Fecha_Hora_Prevista" IS NULL THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Indique la fecha y la hora de la visita.'; RETURN;
        END IF;
        IF CAST("HV_Fecha_Hora_Prevista" AS DATE) < CURRENT_DATE THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La fecha de la visita no puede ser anterior a hoy.'; RETURN;
        END IF;
        IF "HV_Empresa_Visitante" IS NULL OR LENGTH(TRIM("HV_Empresa_Visitante")) = 0 THEN
            "HV_Codigo_Resp" := 400;
            "HV_Mensaje" := CASE WHEN lv_tcod = 'CONTRATISTA' THEN 'La empresa contratista es obligatoria.' ELSE 'La empresa o procedencia es obligatoria.' END; RETURN;
        END IF;
        -- D-227: el responsable de atención es opcional para el contratista (si se indica, se valida)
        IF NOT (lv_tcod = 'CONTRATISTA' AND "HV_ID_Personal_Responsable" IS NULL) THEN
            SELECT COUNT(*) INTO lv_n FROM "CAF_GOVERNANCE"."Personal" PR
              JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Personal_Extension" PX ON PX."ID_Personal" = PR."ID_Personal"
             WHERE PR."ID_Personal" = "HV_ID_Personal_Responsable" AND PR."Eliminado" = 'N' AND PX."Activo" = 'Y';
            IF lv_n = 0 THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El responsable de atención no existe o está inactivo.'; RETURN;
            END IF;
        END IF;

        -- Motivo: el contratista tiene uno fijo y describe sus actividades en el detalle; ese motivo no se admite en los demás tipos.
        lv_motid := "HV_ID_Catalogo_Motivo_Visita";
        IF lv_tcod = 'CONTRATISTA' THEN
            SELECT MAX("ID_Catalogo_Motivo_Visita") INTO lv_motid FROM "Catalogo_Motivo_Visita"
             WHERE "Codigo" = 'SERVICIO_CONTRATISTA' AND "Eliminado" = 'N' AND "Activo" = 'Y';
        END IF;
        SELECT COUNT(*), MAX("Es_Otro"), MAX("Codigo") INTO lv_n, lv_otro, lv_motcod FROM "Catalogo_Motivo_Visita"
         WHERE "ID_Catalogo_Motivo_Visita" = lv_motid AND "Eliminado" = 'N' AND "Activo" = 'Y';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El motivo no existe o está inactivo.'; RETURN;
        END IF;
        IF lv_tcod <> 'CONTRATISTA' AND lv_motcod = 'SERVICIO_CONTRATISTA' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Ese motivo es solo para contratistas.'; RETURN;
        END IF;
        IF lv_tcod = 'CONTRATISTA' THEN
            IF "HV_Motivo_Detalle" IS NULL OR LENGTH(TRIM("HV_Motivo_Detalle")) = 0 THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Indique la actividad o actividades que se realizarán.'; RETURN;
            END IF;
        ELSIF lv_otro = 'Y' AND ("HV_Motivo_Detalle" IS NULL OR LENGTH(TRIM("HV_Motivo_Detalle")) = 0) THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Describa el motivo de la visita.'; RETURN;
        END IF;
        IF "ERP_CAF_FN_COPIAS_VALIDAS"("HV_Copias") <> 'Y' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La lista de correos en copia no es válida.'; RETURN;
        END IF;

        -- Cochera, placa y datos propios del tipo de ingreso
        lv_err := "ERP_CAF_FN_TIPO_INGRESO_VALIDAR"(lv_tcod, "HV_ID_Catalogo_Sede", "HV_Requiere_Cochera", "HV_Placa_Vehiculo",
                                                    "HV_Area_Detalle", "HV_Contacto_Nombre", "HV_Contacto_Telefonos", "HV_Contacto_Correos");
        IF lv_err <> '' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := lv_err; RETURN;
        END IF;
        lv_coch  := COALESCE(NULLIF(UPPER(TRIM("HV_Requiere_Cochera")), ''), 'N');
        lv_placa := "ERP_CAF_FN_PLACA_NORMALIZAR"("HV_Placa_Vehiculo");

        -- Zonas (para el contratista son el área donde se ejecuta el trabajo): al menos una, todas activas y de esa sede.
        lv_z := REPLACE(REPLACE(COALESCE("HV_IDs_Zona", ''), ' ', ''), ';', ',');
        lv_cntZ := CASE WHEN LENGTH(lv_z) = 0 THEN 0 ELSE LENGTH(lv_z) - LENGTH(REPLACE(lv_z, ',', '')) + 1 END;
        lv_listaZ := ',' || lv_z || ',';
        IF lv_cntZ = 0 THEN
            "HV_Codigo_Resp" := 400;
            "HV_Mensaje" := CASE WHEN lv_tcod = 'CONTRATISTA' THEN 'Marque al menos un área de trabajo.' ELSE 'Marque al menos una zona.' END; RETURN;
        END IF;
        SELECT COUNT(*) INTO lv_n FROM "Catalogo_Zona_Acceso" Z
         WHERE Z."Eliminado" = 'N' AND Z."Activo" = 'Y' AND Z."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede"
           AND lv_listaZ LIKE '%,' || CAST(Z."ID_Catalogo_Zona_Acceso" AS VARCHAR) || ',%';
        IF lv_n <> lv_cntZ THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Alguna zona no existe, está inactiva, está repetida o es de otra sede.'; RETURN;
        END IF;

        -- Personas: al menos una, todas en el registro de personas externas
        lv_p := REPLACE(REPLACE(COALESCE("HV_IDs_Persona_Externa", ''), ' ', ''), ';', ',');
        lv_cntP := CASE WHEN LENGTH(lv_p) = 0 THEN 0 ELSE LENGTH(lv_p) - LENGTH(REPLACE(lv_p, ',', '')) + 1 END;
        lv_listaP := ',' || lv_p || ',';
        IF lv_cntP = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Agregue al menos una persona.'; RETURN;
        END IF;
        SELECT COUNT(*) INTO lv_n FROM "CAF_Persona_Externa" PE
         WHERE PE."Eliminado" = 'N' AND lv_listaP LIKE '%,' || CAST(PE."ID_Persona_Externa" AS VARCHAR) || ',%';
        IF lv_n <> lv_cntP THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Alguna persona no está registrada o está repetida.'; RETURN;
        END IF;

        -- Origen («Reutilizar»): debe ser una solicitud del mismo usuario
        IF "HV_ID_Solicitud_Origen" IS NOT NULL THEN
            SELECT COUNT(*) INTO lv_n FROM "CAF_Solicitud"
             WHERE "ID_Solicitud" = "HV_ID_Solicitud_Origen" AND "Eliminado" = 'N' AND "ID_Usuario_Solicitante" = "HV_UsuarioID";
            IF lv_n = 0 THEN
                "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'La solicitud de origen no existe o no es suya.'; RETURN;
            END IF;
        END IF;

        -- Qué exigen las zonas elegidas (se copia: un cambio posterior en el catálogo no altera lo ya enviado, D-18)
        SELECT CASE WHEN SUM(CASE WHEN Z."Exige_SCTR" = 'Y' THEN 1 ELSE 0 END) > 0 THEN 'Y' ELSE 'N' END,
               CASE WHEN SUM(CASE WHEN Z."Exige_EPP"  = 'Y' THEN 1 ELSE 0 END) > 0 THEN 'Y' ELSE 'N' END
          INTO lv_sctr, lv_epp
          FROM "Catalogo_Zona_Acceso" Z
         WHERE lv_listaZ LIKE '%,' || CAST(Z."ID_Catalogo_Zona_Acceso" AS VARCHAR) || ',%';

        lv_detalle := CASE WHEN lv_tcod = 'CONTRATISTA' THEN TRIM("HV_Motivo_Detalle") WHEN lv_otro = 'Y' THEN UPPER(TRIM("HV_Motivo_Detalle")) ELSE NULL END;   -- D-286

        INSERT INTO "CAF_Solicitud" ("ID_Catalogo_Sede","ID_Catalogo_Tipo_Acceso","ID_Usuario_Solicitante","ID_Personal_Responsable",
                                     "Fecha_Hora_Prevista","Empresa_Visitante","ID_Catalogo_Motivo_Visita","Motivo_Detalle","Observaciones",
                                     "Exige_SCTR","Exige_EPP","Estado","Version","Fecha_Envio","ID_Solicitud_Origen",
                                     "Requiere_Cochera","Placa_Vehiculo","Area_Detalle","Contacto_Nombre","Contacto_Telefonos","Contacto_Correos","UsuarioID_Create")
        VALUES ("HV_ID_Catalogo_Sede", "HV_ID_Catalogo_Tipo_Acceso", "HV_UsuarioID", "HV_ID_Personal_Responsable",
                "HV_Fecha_Hora_Prevista", UPPER(TRIM("HV_Empresa_Visitante")), lv_motid, lv_detalle, NULLIF(TRIM("HV_Observaciones"), ''),
                lv_sctr, lv_epp, 'PENDIENTE', 1, CURRENT_TIMESTAMP, "HV_ID_Solicitud_Origen",
                lv_coch, lv_placa, NULLIF(UPPER(TRIM("HV_Area_Detalle")), ''),
                NULLIF(UPPER(TRIM("HV_Contacto_Nombre")), ''),   -- D-286: mayúsculas
                NULLIF(TRIM("HV_Contacto_Telefonos"), ''), NULLIF(TRIM("HV_Contacto_Correos"), ''), "HV_UsuarioID")
        RETURNING "ID_Solicitud" INTO lv_id;

        lv_codsol := 'SOL-' || LPAD(CAST(lv_id AS VARCHAR), 5, '0');
        UPDATE "CAF_Solicitud" SET "Codigo" = lv_codsol WHERE "ID_Solicitud" = lv_id;

        INSERT INTO "CAF_Solicitud_Zona" ("ID_Solicitud","ID_Catalogo_Zona_Acceso","UsuarioID_Create")
        SELECT lv_id, Z."ID_Catalogo_Zona_Acceso", "HV_UsuarioID" FROM "Catalogo_Zona_Acceso" Z
         WHERE lv_listaZ LIKE '%,' || CAST(Z."ID_Catalogo_Zona_Acceso" AS VARCHAR) || ',%';

        INSERT INTO "CAF_Solicitud_Persona" ("ID_Solicitud","ID_Persona_Externa","Aprobacion","Origen","Es_Principal","UsuarioID_Create")
        SELECT lv_id, PE."ID_Persona_Externa", 'PENDIENTE', 'SOLICITUD', 'N', "HV_UsuarioID" FROM "CAF_Persona_Externa" PE
         WHERE lv_listaP LIKE '%,' || CAST(PE."ID_Persona_Externa" AS VARCHAR) || ',%';

        CALL "ERP_CAF_SOLICITUD_COPIAS_GUARDAR"(lv_id, "HV_Copias", "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'copias: %', lv_m; END IF;

        CALL "ERP_CAF_SOLICITUD_RECALCULAR"(lv_id, "HV_UsuarioID", lv_estado, lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'recalcular: %', lv_m; END IF;

        CALL "ERP_CAF_EVENTO_REGISTRAR"('SOLICITUD', lv_id, lv_id, 'CREAR',
             'Creó y envió la solicitud' || CASE WHEN "HV_ID_Solicitud_Origen" IS NULL THEN '' ELSE ' a partir de la solicitud ' || "HV_ID_Solicitud_Origen" END,
             "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'evento: %', lv_m; END IF;

        -- Aviso a quienes deciden el primer paso (si el flujo no requería aprobación ya quedó aprobada)
        IF lv_estado = 'PENDIENTE' THEN
            CALL "ERP_CAF_SOLICITUD_DESTINATARIOS"(lv_id, 'PRIMER_PASO', NULL, lv_dest, lv_c, lv_m);
            CALL "ERP_CAF_CORREO_ENCOLAR"('SOLICITUD_NUEVA', lv_id, lv_dest,
                 "ERP_CAF_FN_COPIA_CORREO"(lv_id, 'Y', 'N', 'N', 'Y'),
                 'Solicitud ' || lv_codsol || ' · ' || UPPER(TRIM("HV_Empresa_Visitante")),
                 CASE WHEN lv_tcod = 'CONTRATISTA'
                      THEN 'Se registró una solicitud de ingreso de contratista y está por aprobar: ' || lv_cntP || ' persona(s) de '
                           || UPPER(TRIM("HV_Empresa_Visitante")) || ', servicio previsto el ' || TO_CHAR("HV_Fecha_Hora_Prevista", 'DD/MM/YYYY HH24:MI') || '.'
                      ELSE 'Se registró una nueva solicitud de acceso y está por aprobar: ' || lv_cntP || ' persona(s) de '
                           || UPPER(TRIM("HV_Empresa_Visitante")) || ', visita prevista el ' || TO_CHAR("HV_Fecha_Hora_Prevista", 'DD/MM/YYYY HH24:MI') || '.'
                 END
                 || CASE WHEN lv_coch = 'Y' THEN ' Requiere cochera (placa ' || lv_placa || ').' ELSE '' END,
                 "HV_UsuarioID", lv_c, lv_m);
        END IF;

        "HV_ID_Solicitud_Result"     := lv_id;
        "HV_Codigo_Solicitud_Result" := lv_codsol;
        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Solicitud ' || lv_codsol || ' registrada y enviada a aprobación.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_CREAR';
        "HV_ID_Solicitud_Result" := 0;
        "HV_Codigo_Solicitud_Result" := NULL;
    END;
END;
$$;

-- Name: ERP_CAF_SOLICITUD_CREAR_CONTRATISTA(bigint, bigint, character varying, character varying, character varying, character varying, character varying, character varying, bigint, character, character varying, character varying, character varying, character varying, character varying, character varying, character varying, character varying, bigint, bigint, character varying, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_CREAR_CONTRATISTA"(IN "HV_ID_Catalogo_Sede" bigint, IN "HV_ID_Personal_Responsable" bigint, IN "HV_Empresa_Visitante" character varying, IN "HV_Motivo_Detalle" character varying, IN "HV_Observaciones" character varying, IN "HV_IDs_Zona" character varying, IN "HV_IDs_Persona_Externa" character varying, IN "HV_Copias" character varying, IN "HV_ID_Solicitud_Origen" bigint, IN "HV_Requiere_Cochera" character, IN "HV_Placa_Vehiculo" character varying, IN "HV_Area_Detalle" character varying, IN "HV_Contacto_Nombre" character varying, IN "HV_Contacto_Telefonos" character varying, IN "HV_Contacto_Correos" character varying, IN "HV_Dias" character varying, IN "HV_Hora_Desde" character varying, IN "HV_Hora_Hasta" character varying, IN "HV_UsuarioID" bigint, INOUT "HV_ID_Solicitud_Result" bigint DEFAULT NULL::bigint, INOUT "HV_Codigo_Solicitud_Result" character varying DEFAULT NULL::character varying, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $_$
DECLARE
    lv_tipo   BIGINT;
    lv_toks   TEXT[];
    lv_n      INT;
    lv_i      INT;
    lv_t      TEXT;
    lv_f      DATE;
    lv_min    DATE;
    lv_desde  TIME;
    lv_hasta  TIME;
    lv_hd     VARCHAR(5) := NULLIF(TRIM(COALESCE("HV_Hora_Desde", '')), '');
    lv_hh     VARCHAR(5) := NULLIF(TRIM(COALESCE("HV_Hora_Hasta", '')), '');
    lv_prev   TIMESTAMP;
    lv_c      INT;
    lv_m      VARCHAR(250);
BEGIN
    -- V1.0 2026-11-09 (D-227)
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_CREAR_CONTRATISTA';
    "HV_ID_Solicitud_Result" := 0;
    BEGIN
        SELECT MAX("ID_Catalogo_Tipo_Acceso") INTO lv_tipo FROM "Catalogo_Tipo_Acceso" WHERE "Codigo" = 'CONTRATISTA' AND "Eliminado" = 'N';
        IF lv_tipo IS NULL THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El tipo de acceso de contratistas no existe.'; RETURN;
        END IF;

        -- Horas aproximadas de ingreso y de salida: opcionales e independientes, HH:MM; si van las dos, la salida es posterior
        IF (lv_hd IS NOT NULL AND lv_hd !~ '^([01][0-9]|2[0-3]):[0-5][0-9]$') OR (lv_hh IS NOT NULL AND lv_hh !~ '^([01][0-9]|2[0-3]):[0-5][0-9]$') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Las horas deben tener el formato HH:MM.'; RETURN;
        END IF;
        IF lv_hd IS NOT NULL THEN lv_desde := CAST(lv_hd AS TIME); END IF;
        IF lv_hh IS NOT NULL THEN lv_hasta := CAST(lv_hh AS TIME); END IF;
        IF lv_desde IS NOT NULL AND lv_hasta IS NOT NULL AND lv_desde >= lv_hasta THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La hora de salida debe ser posterior a la de ingreso.'; RETURN;
        END IF;

        -- Días: formato, existencia real de la fecha, sin repetir, no anteriores a hoy
        lv_toks := STRING_TO_ARRAY(NULLIF(REPLACE(REPLACE(COALESCE("HV_Dias", ''), ' ', ''), ';', ','), ''), ',');
        lv_n := COALESCE(ARRAY_LENGTH(lv_toks, 1), 0);
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Indique al menos un día de trabajo.'; RETURN;
        END IF;
        IF lv_n > 92 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Una solicitud no puede pasar de 92 días. Para más tiempo, cree otra solicitud.'; RETURN;
        END IF;
        FOR lv_i IN 1..lv_n LOOP
            lv_t := lv_toks[lv_i];
            IF lv_t !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Cada día debe tener el formato AAAA-MM-DD.'; RETURN;
            END IF;
            BEGIN
                lv_f := CAST(lv_t AS DATE);
            EXCEPTION WHEN OTHERS THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Hay un día que no existe en el calendario: ' || lv_t || '.'; RETURN;
            END;
            IF lv_f < CURRENT_DATE THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Los días de trabajo no pueden ser anteriores a hoy.'; RETURN;
            END IF;
            IF lv_i > 1 AND lv_t = ANY (lv_toks[1:lv_i - 1]) THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El día ' || lv_t || ' está repetido.'; RETURN;
            END IF;
            IF lv_min IS NULL OR lv_f < lv_min THEN lv_min := lv_f; END IF;
        END LOOP;
        lv_prev := CAST(lv_min AS TIMESTAMP) + COALESCE(CAST(lv_desde AS INTERVAL), INTERVAL '0 hours');

        CALL "ERP_CAF_SOLICITUD_CREAR"("HV_ID_Catalogo_Sede", lv_tipo, "HV_ID_Personal_Responsable", lv_prev, "HV_Empresa_Visitante", NULL,
                                       "HV_Motivo_Detalle", "HV_Observaciones", "HV_IDs_Zona", "HV_IDs_Persona_Externa", "HV_Copias",
                                       "HV_ID_Solicitud_Origen", "HV_Requiere_Cochera", "HV_Placa_Vehiculo", "HV_Area_Detalle",
                                       "HV_Contacto_Nombre", "HV_Contacto_Telefonos", "HV_Contacto_Correos", NULL, NULL, NULL, NULL, NULL,
                                       NULL, "HV_UsuarioID", "HV_ID_Solicitud_Result", "HV_Codigo_Solicitud_Result", lv_c, lv_m);
        IF lv_c <> 100 THEN
            "HV_Codigo_Resp" := lv_c; "HV_Mensaje" := lv_m; "HV_ID_Solicitud_Result" := 0; "HV_Codigo_Solicitud_Result" := NULL; RETURN;
        END IF;

        INSERT INTO "CAF_Solicitud_Dia" ("ID_Solicitud","Fecha","Hora_Desde","Hora_Hasta","Origen","UsuarioID_Create")
        SELECT "HV_ID_Solicitud_Result", CAST(X.t AS DATE), lv_desde, lv_hasta, 'SOLICITUD', "HV_UsuarioID"
          FROM UNNEST(lv_toks) AS X(t);

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := lv_m;
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_CREAR_CONTRATISTA';
        "HV_ID_Solicitud_Result" := 0;
        "HV_Codigo_Solicitud_Result" := NULL;
    END;
END;
$_$;

-- Name: ERP_CAF_SOLICITUD_DECIDIR(bigint, bigint, character varying, character varying, character varying, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_DECIDIR"(IN "HV_ID_Solicitud" bigint, IN "HV_ID_Tipo_Acceso_Paso_Aprobacion" bigint, IN "HV_Decision" character varying, IN "HV_Mensaje_Decision" character varying, IN "HV_IDs_Solicitud_Persona" character varying, IN "HV_UsuarioID" bigint, INOUT "HV_Cantidad_Result" bigint DEFAULT NULL::bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_n        INT := 0;
    lv_sede     BIGINT;
    lv_tipo     BIGINT;
    lv_estado   VARCHAR(20);
    lv_fecha    TIMESTAMP;
    lv_codsol   VARCHAR(20);
    lv_solic    BIGINT;
    lv_p_tipo   BIGINT;
    lv_alcance  VARCHAR(20);
    lv_orden    BIGINT;
    lv_lic      BIGINT;
    lv_codpaso  VARCHAR(50);
    lv_ids      VARCHAR(4000);
    lv_lista    VARCHAR(4100);
    lv_cnt      INT := 0;
    lv_tokens   INT := 0;
    lv_viol     INT := 0;
    lv_acc      VARCHAR(20);
    lv_c        INT;
    lv_m        VARCHAR(250);
    lv_est2     VARCHAR(20);
    lv_nombres  VARCHAR(2000);
    lv_dest     VARCHAR(2000);
    lv_pend     INT := 0;
    lv_texto    VARCHAR(500);
    lv_apr      INT := 0;
    lv_apr_ids  VARCHAR(2000);
BEGIN
    -- V1.0 2026-10-16
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_DECIDIR';
    "HV_Cantidad_Result" := 0;
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        IF "HV_Decision" IS NULL OR "HV_Decision" NOT IN ('APROBADA','OBSERVADA','RECHAZADA') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La decisión debe ser APROBADA, OBSERVADA o RECHAZADA.'; RETURN;
        END IF;
        IF "HV_Decision" <> 'APROBADA' AND ("HV_Mensaje_Decision" IS NULL OR LENGTH(TRIM("HV_Mensaje_Decision")) = 0) THEN
            "HV_Codigo_Resp" := 400;
            "HV_Mensaje" := CASE WHEN "HV_Decision" = 'OBSERVADA' THEN 'Escriba qué debe corregir el solicitante.' ELSE 'Escriba el motivo del rechazo.' END;
            RETURN;
        END IF;

        -- Serializa por solicitud: si dos personas deciden a la vez, la segunda espera y ve lo ya registrado
        UPDATE "CAF_Solicitud" SET "UpdateDate" = "UpdateDate" WHERE "ID_Solicitud" = "HV_ID_Solicitud";
        SELECT COUNT(*), MAX("ID_Catalogo_Sede"), MAX("ID_Catalogo_Tipo_Acceso"), MAX("Estado"), MAX("Fecha_Hora_Prevista"), MAX("Codigo"), MAX("ID_Usuario_Solicitante")
          INTO lv_n, lv_sede, lv_tipo, lv_estado, lv_fecha, lv_codsol, lv_solic
          FROM "CAF_Solicitud" WHERE "ID_Solicitud" = "HV_ID_Solicitud" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'La solicitud no existe.'; RETURN;
        END IF;

        SELECT COUNT(*), MAX("ID_Catalogo_Tipo_Acceso"), MAX("Alcance"), MAX("Orden"), MAX("ID_Rol"), MAX("Codigo")
          INTO lv_n, lv_p_tipo, lv_alcance, lv_orden, lv_lic, lv_codpaso
          FROM "Tipo_Acceso_Paso_Aprobacion"
         WHERE "ID_Tipo_Acceso_Paso_Aprobacion" = "HV_ID_Tipo_Acceso_Paso_Aprobacion" AND "Eliminado" = 'N' AND "Activo" = 'Y';
        IF lv_n = 0 OR lv_p_tipo <> lv_tipo THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El paso no existe, está inactivo o no corresponde al tipo de acceso de esta solicitud.'; RETURN;
        END IF;

        IF "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_SOLICITUD_APROBAR', lv_sede) <> 'Y'
           OR "ERP_CAF_FN_USUARIO_TIENE_ROL"("HV_UsuarioID", lv_lic, lv_sede) <> 'Y' THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'No le corresponde decidir este paso de la solicitud.'; RETURN;
        END IF;

        IF lv_estado = 'CANCELADA' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La solicitud está cancelada.'; RETURN;
        END IF;
        IF lv_estado = 'VENCIDA' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La solicitud está vencida: nadie la decidió a tiempo. El solicitante debe usar «Reutilizar» con una fecha nueva.'; RETURN;
        END IF;
        -- D-251: el plazo termina al acabar el ÚLTIMO día de la visita (una franja en curso sigue decidible) y, si el parámetro
        -- SOLICITUD_HORAS_ANTICIPACION_APROBAR está encendido, N horas antes de la hora prevista.
        IF "ERP_CAF_FN_SOLICITUD_FUERA_DE_PLAZO"("HV_ID_Solicitud") = 'Y' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'Ya venció el plazo para decidir esta solicitud. El solicitante puede usar «Reutilizar» con una fecha nueva.'; RETURN;
        END IF;

        -- A quiénes se decide
        IF lv_alcance = 'PERSONA' THEN
            lv_ids := REPLACE(REPLACE(COALESCE("HV_IDs_Solicitud_Persona", ''), ' ', ''), ';', ',');
            lv_tokens := CASE WHEN LENGTH(lv_ids) = 0 THEN 0 ELSE LENGTH(lv_ids) - LENGTH(REPLACE(lv_ids, ',', '')) + 1 END;
            IF lv_tokens = 0 THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Elija al menos una persona.'; RETURN;
            END IF;
            lv_lista := ',' || lv_ids || ',';
            SELECT COUNT(*) INTO lv_cnt FROM "CAF_Solicitud_Persona" P
             WHERE P."ID_Solicitud" = "HV_ID_Solicitud" AND P."Eliminado" = 'N' AND P."Aprobacion" = 'PENDIENTE' AND P."Estado" = 'ESPERADA'
               AND lv_lista LIKE '%,' || CAST(P."ID_Solicitud_Persona" AS VARCHAR) || ',%';
            IF lv_cnt <> lv_tokens THEN
                "HV_Codigo_Resp" := 409;
                "HV_Mensaje" := 'Alguna persona no está en la solicitud, está repetida o ya no está pendiente.'; RETURN;
            END IF;
        ELSE
            -- Paso por solicitud: todas las pendientes que aún no tienen decisión en ese paso
            SELECT STRING_AGG(CAST(P."ID_Solicitud_Persona" AS VARCHAR), ',' ORDER BY P."ID_Solicitud_Persona"), COUNT(*)
              INTO lv_ids, lv_cnt
              FROM "CAF_Solicitud_Persona" P
             WHERE P."ID_Solicitud" = "HV_ID_Solicitud" AND P."Eliminado" = 'N' AND P."Aprobacion" = 'PENDIENTE' AND P."Estado" = 'ESPERADA'
               AND NOT EXISTS (SELECT 1 FROM "CAF_Solicitud_Decision" D
                                WHERE D."ID_Solicitud_Persona" = P."ID_Solicitud_Persona"
                                  AND D."ID_Tipo_Acceso_Paso_Aprobacion" = "HV_ID_Tipo_Acceso_Paso_Aprobacion"
                                  AND D."Vigente" = 'Y' AND D."Eliminado" = 'N');
            IF lv_cnt = 0 THEN
                "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'No hay personas pendientes en este paso.'; RETURN;
            END IF;
            lv_lista := ',' || lv_ids || ',';
        END IF;

        -- Ninguna debe tener ya decisión en este paso
        SELECT COUNT(*) INTO lv_n FROM "CAF_Solicitud_Persona" P
         WHERE lv_lista LIKE '%,' || CAST(P."ID_Solicitud_Persona" AS VARCHAR) || ',%'
           AND EXISTS (SELECT 1 FROM "CAF_Solicitud_Decision" D
                        WHERE D."ID_Solicitud_Persona" = P."ID_Solicitud_Persona"
                          AND D."ID_Tipo_Acceso_Paso_Aprobacion" = "HV_ID_Tipo_Acceso_Paso_Aprobacion"
                          AND D."Vigente" = 'Y' AND D."Eliminado" = 'N');
        IF lv_n > 0 THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'Alguna persona ya tiene decisión en este paso.'; RETURN;
        END IF;

        -- Los pasos anteriores deben estar aprobados para cada persona
        SELECT COUNT(*) INTO lv_viol FROM "CAF_Solicitud_Persona" P
         WHERE lv_lista LIKE '%,' || CAST(P."ID_Solicitud_Persona" AS VARCHAR) || ',%'
           AND EXISTS (SELECT 1 FROM "Tipo_Acceso_Paso_Aprobacion" L
                        WHERE L."ID_Catalogo_Tipo_Acceso" = lv_tipo AND L."Eliminado" = 'N' AND L."Activo" = 'Y'
                          AND L."Obligatorio" = 'Y' AND L."Orden" < lv_orden
                          AND NOT EXISTS (SELECT 1 FROM "CAF_Solicitud_Decision" D2
                                           WHERE D2."ID_Solicitud_Persona" = P."ID_Solicitud_Persona"
                                             AND D2."ID_Tipo_Acceso_Paso_Aprobacion" = L."ID_Tipo_Acceso_Paso_Aprobacion"
                                             AND D2."Vigente" = 'Y' AND D2."Eliminado" = 'N' AND D2."Decision" = 'APROBADA'));
        IF lv_viol > 0 THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'Falta aprobar un paso anterior para alguna de las personas.'; RETURN;
        END IF;

        -- Se registran las decisiones
        INSERT INTO "CAF_Solicitud_Decision"
               ("ID_Solicitud_Persona","ID_Tipo_Acceso_Paso_Aprobacion","Decision","Mensaje","UsuarioID","Fecha_Decision","UsuarioID_Create")
        SELECT P."ID_Solicitud_Persona", "HV_ID_Tipo_Acceso_Paso_Aprobacion", "HV_Decision",
               CASE WHEN "HV_Decision" = 'APROBADA' THEN NULL ELSE TRIM("HV_Mensaje_Decision") END,
               "HV_UsuarioID", CURRENT_TIMESTAMP, "HV_UsuarioID"
          FROM "CAF_Solicitud_Persona" P
         WHERE lv_lista LIKE '%,' || CAST(P."ID_Solicitud_Persona" AS VARCHAR) || ',%';

        -- Resumen de la última decisión en la cabecera (D-45)
        UPDATE "CAF_Solicitud"
           SET "ID_Usuario_Decision" = "HV_UsuarioID", "Fecha_Decision" = CURRENT_TIMESTAMP,
               "Observacion_Coordinador" = CASE WHEN "HV_Decision" = 'APROBADA' THEN "Observacion_Coordinador" ELSE TRIM("HV_Mensaje_Decision") END,
               "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Solicitud" = "HV_ID_Solicitud";

        CALL "ERP_CAF_SOLICITUD_RECALCULAR"("HV_ID_Solicitud", "HV_UsuarioID", lv_est2, lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'recalcular: %', lv_m; END IF;
        CALL "ERP_CAF_SOLICITUD_VERSION_GUARDAR"("HV_ID_Solicitud", "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'version: %', lv_m; END IF;

        -- Bitácora
        lv_acc := CASE "HV_Decision" WHEN 'APROBADA' THEN 'APROBAR' WHEN 'OBSERVADA' THEN 'OBSERVAR' ELSE 'RECHAZAR' END;
        SELECT STRING_AGG(PE."Apellido_Paterno" || COALESCE(' ' || PE."Apellido_Materno", '') || ', ' || PE."Nombres", '; ' ORDER BY P."ID_Solicitud_Persona")
          INTO lv_nombres
          FROM "CAF_Solicitud_Persona" P JOIN "CAF_Persona_Externa" PE ON PE."ID_Persona_Externa" = P."ID_Persona_Externa"
         WHERE lv_lista LIKE '%,' || CAST(P."ID_Solicitud_Persona" AS VARCHAR) || ',%';
        CALL "ERP_CAF_EVENTO_REGISTRAR"('SOLICITUD_DECISION', "HV_ID_Tipo_Acceso_Paso_Aprobacion", "HV_ID_Solicitud", lv_acc,
             'Paso ' || lv_codpaso || ': ' || LEFT(lv_nombres, 1400)
             || CASE WHEN "HV_Decision" = 'APROBADA' THEN '' ELSE ' · ' || TRIM("HV_Mensaje_Decision") END,
             "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'evento: %', lv_m; END IF;

        -- Aviso al solicitante con el resumen de lo decidido
        lv_texto := lv_cnt || CASE WHEN lv_cnt = 1 THEN ' persona ' ELSE ' personas ' END
                    || CASE "HV_Decision" WHEN 'APROBADA' THEN 'aprobada(s)' WHEN 'OBSERVADA' THEN 'observada(s)' ELSE 'rechazada(s)' END;
        -- V1.1 (D-181): Vigilancia ya NO va en copia de este aviso (recibe el suyo, solo con las aprobadas).
        -- V1.1 (D-182): si el mismo usuario decide otro grupo de la misma solicitud en los últimos 2 minutos y el
        -- aviso anterior sigue PENDIENTE y sin intentos, se agrega una línea a ese aviso en vez de encolar otro.
        lv_n := 0;
        UPDATE "CAF_Correo_Pendiente"
           SET "Cuerpo" = "Cuerpo" || CHR(10) || 'Además: ' || lv_texto || '.'
                          || CASE WHEN "HV_Decision" = 'APROBADA' THEN '' ELSE CHR(10) || TRIM("HV_Mensaje_Decision") END,
               "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "Tipo" = 'SOLICITUD_DECISION' AND "ID_Solicitud" = "HV_ID_Solicitud" AND "Estado" = 'PENDIENTE'
           AND "Intentos" = 0 AND "Eliminado" = 'N' AND "UsuarioID_Create" = "HV_UsuarioID"
           AND "CreateDate" > CURRENT_TIMESTAMP - INTERVAL '2 minutes';
        GET DIAGNOSTICS lv_n = ROW_COUNT;
        IF lv_n = 0 THEN
            CALL "ERP_CAF_SOLICITUD_DESTINATARIOS"("HV_ID_Solicitud", 'SOLICITANTE', NULL, lv_dest, lv_c, lv_m);
            CALL "ERP_CAF_CORREO_ENCOLAR"('SOLICITUD_DECISION', "HV_ID_Solicitud", lv_dest,
                 "ERP_CAF_FN_COPIA_CORREO"("HV_ID_Solicitud", 'N', 'Y', 'N', 'Y'),
                 'Decisión sobre ' || lv_codsol || ': ' || lv_texto,
                 'Sobre la solicitud: ' || lv_texto || '.'
                 || CASE WHEN "HV_Decision" = 'APROBADA' THEN '' ELSE CHR(10) || TRIM("HV_Mensaje_Decision") END
                 ,
                 "HV_UsuarioID", lv_c, lv_m);
        END IF;

        -- V1.1 (D-181): aviso a Vigilancia con SOLO las personas que esta decisión dejó APROBADAS
        -- (aprobación completa, es decir, sin pasos pendientes). No depende del estado de la solicitud.
        IF "HV_Decision" = 'APROBADA' THEN
            SELECT COUNT(*), STRING_AGG(CAST(P."ID_Solicitud_Persona" AS VARCHAR), ',' ORDER BY P."ID_Solicitud_Persona")
              INTO lv_apr, lv_apr_ids
              FROM "CAF_Solicitud_Persona" P
             WHERE lv_lista LIKE '%,' || CAST(P."ID_Solicitud_Persona" AS VARCHAR) || ',%'
               AND P."Aprobacion" = 'APROBADA' AND P."Eliminado" = 'N';
            IF lv_apr > 0 THEN
                CALL "ERP_CAF_SOLICITUD_DESTINATARIOS"("HV_ID_Solicitud", 'PORTERIA', NULL, lv_dest, lv_c, lv_m);
                IF lv_dest IS NOT NULL THEN
                    lv_n := 0;
                    UPDATE "CAF_Correo_Pendiente"
                       SET "IDs_Personas" = LEFT("IDs_Personas" || ',' || lv_apr_ids, 2000), "UpdateDate" = CURRENT_TIMESTAMP
                     WHERE "Tipo" = 'SOLICITUD_VIGILANCIA' AND "ID_Solicitud" = "HV_ID_Solicitud" AND "Estado" = 'PENDIENTE'
                       AND "Intentos" = 0 AND "Eliminado" = 'N' AND "UsuarioID_Create" = "HV_UsuarioID"
                       AND "CreateDate" > CURRENT_TIMESTAMP - INTERVAL '2 minutes';
                    GET DIAGNOSTICS lv_n = ROW_COUNT;
                    IF lv_n = 0 THEN
                        CALL "ERP_CAF_CORREO_ENCOLAR"('SOLICITUD_VIGILANCIA', "HV_ID_Solicitud", lv_dest, NULL,
                             'Ingreso autorizado ' || lv_codsol,
                             'Personas autorizadas para ingresar según la última revisión.',
                             "HV_UsuarioID", lv_c, lv_m);
                        IF lv_c = 100 THEN
                            UPDATE "CAF_Correo_Pendiente" SET "IDs_Personas" = lv_apr_ids
                             WHERE "ID_Correo_Pendiente" = (SELECT MAX(X."ID_Correo_Pendiente") FROM "CAF_Correo_Pendiente" X
                                                             WHERE X."Tipo" = 'SOLICITUD_VIGILANCIA' AND X."ID_Solicitud" = "HV_ID_Solicitud"
                                                               AND X."UsuarioID_Create" = "HV_UsuarioID");
                        END IF;
                    END IF;
                END IF;
            END IF;
        END IF;

        -- Si aprobó y todavía faltan pasos, se avisa a quienes deciden el siguiente
        IF "HV_Decision" = 'APROBADA' THEN
            SELECT COUNT(*) INTO lv_pend FROM "CAF_Solicitud_Persona"
             WHERE "ID_Solicitud" = "HV_ID_Solicitud" AND "Eliminado" = 'N' AND "Aprobacion" = 'PENDIENTE';
            IF lv_pend > 0 THEN
                CALL "ERP_CAF_SOLICITUD_DESTINATARIOS"("HV_ID_Solicitud", 'SIGUIENTE_PASO', lv_orden, lv_dest, lv_c, lv_m);
                CALL "ERP_CAF_CORREO_ENCOLAR"('PERSONA_POR_APROBAR', "HV_ID_Solicitud", lv_dest, NULL,
                     'Personas por aprobar en ' || lv_codsol,
                     'La solicitud tiene ' || lv_pend || ' persona(s) esperando el siguiente paso.',
                     "HV_UsuarioID", lv_c, lv_m);
            END IF;
        END IF;

        "HV_Cantidad_Result" := lv_cnt;
        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Decisión registrada: ' || lv_texto || '. Estado de la solicitud: ' || lv_est2 || '.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_DECIDIR';
        "HV_Cantidad_Result" := 0;
    END;
END;
$$;

-- Name: ERP_CAF_SOLICITUD_DESTINATARIOS(bigint, character varying, bigint, character varying, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_DESTINATARIOS"(IN "HV_ID_Solicitud" bigint, IN "HV_Modo" character varying, IN "HV_Referencia" bigint, INOUT "HV_Destinatarios" character varying DEFAULT NULL::character varying, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_sede   BIGINT;
    lv_tipo   BIGINT;
    lv_solic  BIGINT;
    lv_orden  BIGINT;
    lv_n      INT := 0;
    lv_dest   VARCHAR(4000);
BEGIN
    -- V1.0 2026-10-16
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_DESTINATARIOS';
    "HV_Destinatarios" := NULL;
    BEGIN
        SELECT COUNT(*), MAX("ID_Catalogo_Sede"), MAX("ID_Catalogo_Tipo_Acceso"), MAX("ID_Usuario_Solicitante")
          INTO lv_n, lv_sede, lv_tipo, lv_solic
          FROM "CAF_Solicitud" WHERE "ID_Solicitud" = "HV_ID_Solicitud" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'La solicitud no existe.'; RETURN;
        END IF;

        IF "HV_Modo" = 'SOLICITANTE' THEN
            SELECT U."Email" INTO lv_dest FROM "CAF_GOVERNANCE"."Usuario" U
             WHERE U."UsuarioID" = lv_solic AND U."Eliminado" = 'N' AND U."Activo" = 'S';

        ELSIF "HV_Modo" = 'COPIAS' THEN
            SELECT STRING_AGG(C."Correo", '; ' ORDER BY C."Correo") INTO lv_dest
              FROM "CAF_Solicitud_Copia_Correo" C
             WHERE C."ID_Solicitud" = "HV_ID_Solicitud" AND C."Eliminado" = 'N';

        ELSIF "HV_Modo" = 'PORTERIA' THEN
            SELECT STRING_AGG(X."Correo", '; ' ORDER BY X."Correo") INTO lv_dest
              FROM (SELECT DISTINCT U."Email" AS "Correo"
                      FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" UL
                      JOIN "CAF_GOVERNANCE"."Usuario" U ON U."UsuarioID" = UL."UsuarioID" AND U."Eliminado" = 'N' AND U."Activo" = 'S'
                      JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" LP ON LP."ID_Rol" = UL."ID_Rol" AND LP."Eliminado" = 'N'
                      JOIN "CAF_GOVERNANCE"."Catalogo_Licencia" P ON P."ID_Licencia" = LP."ID_Licencia"
                       AND P."Codigo" = 'LIC_CAF_PORTERIA_REGISTRAR'
                     WHERE UL."Eliminado" = 'N' AND UL."ID_Catalogo_Sede" = lv_sede) X;

        ELSE
            IF "HV_Modo" = 'PRIMER_PASO' THEN
                SELECT MIN(S."Orden") INTO lv_orden FROM "Tipo_Acceso_Paso_Aprobacion" S
                 WHERE S."ID_Catalogo_Tipo_Acceso" = lv_tipo AND S."Eliminado" = 'N' AND S."Activo" = 'Y' AND S."Obligatorio" = 'Y';
            ELSIF "HV_Modo" = 'PASO_PENDIENTE' THEN
                SELECT MIN(S."Orden") INTO lv_orden FROM "Tipo_Acceso_Paso_Aprobacion" S
                 WHERE S."ID_Catalogo_Tipo_Acceso" = lv_tipo AND S."Eliminado" = 'N' AND S."Activo" = 'Y' AND S."Obligatorio" = 'Y'
                   AND NOT EXISTS (SELECT 1 FROM "CAF_Solicitud_Decision" D
                                    WHERE D."ID_Solicitud_Persona" = "HV_Referencia"
                                      AND D."ID_Tipo_Acceso_Paso_Aprobacion" = S."ID_Tipo_Acceso_Paso_Aprobacion"
                                      AND D."Vigente" = 'Y' AND D."Eliminado" = 'N' AND D."Decision" = 'APROBADA');
            ELSIF "HV_Modo" = 'SIGUIENTE_PASO' THEN
                SELECT MIN(S."Orden") INTO lv_orden FROM "Tipo_Acceso_Paso_Aprobacion" S
                 WHERE S."ID_Catalogo_Tipo_Acceso" = lv_tipo AND S."Eliminado" = 'N' AND S."Activo" = 'Y' AND S."Obligatorio" = 'Y'
                   AND S."Orden" > "HV_Referencia";
            ELSIF "HV_Modo" <> 'APROBADORES' THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Modo de destinatarios no reconocido.'; RETURN;
            END IF;

            IF "HV_Modo" = 'APROBADORES' OR lv_orden IS NOT NULL THEN
                SELECT STRING_AGG(X."Correo", '; ' ORDER BY X."Correo") INTO lv_dest
                  FROM (SELECT DISTINCT U."Email" AS "Correo"
                          FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" UL
                          JOIN "CAF_GOVERNANCE"."Usuario" U ON U."UsuarioID" = UL."UsuarioID" AND U."Eliminado" = 'N' AND U."Activo" = 'S'
                          JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" L ON L."ID_Rol" = UL."ID_Rol" AND L."Eliminado" = 'N'
                         WHERE UL."Eliminado" = 'N' AND UL."ID_Catalogo_Sede" = lv_sede
                           AND UL."ID_Rol" IN (
                                 SELECT S."ID_Rol" FROM "Tipo_Acceso_Paso_Aprobacion" S
                                  WHERE S."ID_Catalogo_Tipo_Acceso" = lv_tipo AND S."Eliminado" = 'N' AND S."Activo" = 'Y'
                                    AND S."Obligatorio" = 'Y' AND S."ID_Rol" IS NOT NULL
                                    AND ("HV_Modo" = 'APROBADORES' OR S."Orden" = lv_orden)
                                    -- Para una persona concreta, solo los pasos que AÚN le faltan:
                                    -- el área que ya aprobó su parte no necesita otro aviso
                                    AND ("HV_Modo" <> 'PASO_PENDIENTE'
                                         OR NOT EXISTS (SELECT 1 FROM "CAF_Solicitud_Decision" D
                                                         WHERE D."ID_Solicitud_Persona" = "HV_Referencia"
                                                           AND D."ID_Tipo_Acceso_Paso_Aprobacion" = S."ID_Tipo_Acceso_Paso_Aprobacion"
                                                           AND D."Vigente" = 'Y' AND D."Eliminado" = 'N' AND D."Decision" = 'APROBADA')))) X;
            END IF;
        END IF;

        "HV_Destinatarios" := LEFT(lv_dest, 2000);
        "HV_Codigo_Resp"   := 100;
        "HV_Mensaje"       := 'Destinatarios calculados.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_DESTINATARIOS';
    END;
END;
$$;

-- Name: ERP_CAF_SOLICITUD_DETALLE(bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_DETALLE"("HV_UsuarioID" bigint, "HV_ID_Solicitud" bigint) RETURNS TABLE("ID_Solicitud" bigint, "Codigo" character varying, "ID_Catalogo_Sede" bigint, "Sede" character varying, "ID_Catalogo_Tipo_Acceso" bigint, "Tipo_Acceso" character varying, "Fecha_Hora_Prevista" timestamp without time zone, "Empresa_Visitante" character varying, "ID_Personal_Responsable" bigint, "Responsable_Nombre" character varying, "Responsable_Correo" character varying, "Responsable_Area" character varying, "ID_Catalogo_Motivo_Visita" bigint, "Motivo" character varying, "Motivo_Detalle" character varying, "Observaciones" character varying, "Exige_SCTR" character, "Exige_EPP" character, "Estado" character varying, "Avance" character varying, "Version" bigint, "Fecha_Envio" timestamp without time zone, "ID_Usuario_Solicitante" bigint, "Solicitante_Nombre" character varying, "Solicitante_Correo" character varying, "Fecha_Decision" timestamp without time zone, "Usuario_Decision_Nombre" character varying, "Observacion_Coordinador" character varying, "Motivo_Cancelacion" character varying, "ID_Solicitud_Origen" bigint, "Codigo_Origen" character varying, "Zonas_IDs" character varying, "Zonas_Nombres" character varying, "Copias" character varying, "CreateDate" timestamp without time zone, "Total_Personas" integer, "Autorizadas" integer, "Observadas" integer, "Pendientes" integer, "Rechazadas" integer, "Retiradas" integer, "Es_Propia" character, "Puede_Editar_Datos" character, "Motivo_No_Editar_Datos" character varying, "Puede_Modificar_Personal" character, "Motivo_No_Modificar_Personal" character varying, "Puede_Cancelar" character, "Motivo_No_Cancelar" character varying, "Puede_Reutilizar" character, "Puede_Decidir" character, "Por_Decidir_Mis" integer, "Tipo_Acceso_Codigo" character varying, "Requiere_Cochera" character, "Placa_Vehiculo" character varying, "Area_Detalle" character varying, "Contacto_Nombre" character varying, "Contacto_Telefonos" character varying, "Contacto_Correos" character varying, "Hora_Hasta_Prevista" character varying, "Dias_Atraso" integer, "Franja_Sin_Aprobar" integer, "Correo_Estado" character varying)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE
    lv_dec INT := 0;
BEGIN
    -- V1.2 2026-11-06 (D-223: empresa del grupo que recibe la entrega de proveedor)
    -- V1.1 2026-10-29 (Entrega H: tipo de ingreso, cochera y datos del contratista)
    IF "ERP_CAF_FN_SOLICITUD_VISIBLE"("HV_UsuarioID", "HV_ID_Solicitud") <> 'Y' THEN RETURN; END IF;
    SELECT CAST(COUNT(DISTINCT X."ID_Solicitud_Persona") AS INT) INTO lv_dec
      FROM "ERP_CAF_SOLICITUD_PASOS_DECIDIBLES"("HV_UsuarioID", "HV_ID_Solicitud") X;

    RETURN QUERY
    SELECT S."ID_Solicitud", S."Codigo", S."ID_Catalogo_Sede", SE."Descripcion",
           S."ID_Catalogo_Tipo_Acceso", TA."Descripcion", S."Fecha_Hora_Prevista",
           S."Empresa_Visitante",
           S."ID_Personal_Responsable",
           CAST(R."Apellido_Paterno" || COALESCE(' ' || R."Apellido_Materno", '') || ', ' || R."Nombres" AS VARCHAR),
           R."Email", AR."Descripcion",
           S."ID_Catalogo_Motivo_Visita", MV."Descripcion", S."Motivo_Detalle", S."Observaciones",
           S."Exige_SCTR", S."Exige_EPP",
           S."Estado", I."Avance", S."Version", S."Fecha_Envio",
           S."ID_Usuario_Solicitante",
           CAST(US."Apellido_Paterno" || COALESCE(' ' || US."Apellido_Materno", '') || ', ' || US."Nombres" AS VARCHAR),
           US."Email",
           S."Fecha_Decision",
           CAST(CASE WHEN S."ID_Usuario_Decision" IS NULL THEN NULL
                     WHEN S."ID_Usuario_Decision" = 0 THEN 'Sistema'
                     ELSE UD."Apellido_Paterno" || COALESCE(' ' || UD."Apellido_Materno", '') || ', ' || UD."Nombres" END AS VARCHAR),
           S."Observacion_Coordinador",
           S."Motivo_Cancelacion", S."ID_Solicitud_Origen", O."Codigo",
           CAST((SELECT STRING_AGG(CAST(Z."ID_Catalogo_Zona_Acceso" AS VARCHAR), ',' ORDER BY ZA."Orden", ZA."ID_Catalogo_Zona_Acceso")
                   FROM "CAF_Solicitud_Zona" Z
                   JOIN "Catalogo_Zona_Acceso" ZA ON ZA."ID_Catalogo_Zona_Acceso" = Z."ID_Catalogo_Zona_Acceso"
                  WHERE Z."ID_Solicitud" = S."ID_Solicitud" AND Z."Eliminado" = 'N') AS VARCHAR),
           CAST((SELECT STRING_AGG(ZA."Descripcion", ', ' ORDER BY ZA."Orden", ZA."ID_Catalogo_Zona_Acceso")
                   FROM "CAF_Solicitud_Zona" Z
                   JOIN "Catalogo_Zona_Acceso" ZA ON ZA."ID_Catalogo_Zona_Acceso" = Z."ID_Catalogo_Zona_Acceso"
                  WHERE Z."ID_Solicitud" = S."ID_Solicitud" AND Z."Eliminado" = 'N') AS VARCHAR),
           CAST((SELECT STRING_AGG(C."Correo", '; ' ORDER BY C."Correo")
                   FROM "CAF_Solicitud_Copia_Correo" C
                  WHERE C."ID_Solicitud" = S."ID_Solicitud" AND C."Eliminado" = 'N') AS VARCHAR),
           S."CreateDate",
           I."Total_Personas", I."Autorizadas", I."Observadas", I."Pendientes", I."Rechazadas", I."Retiradas",
           CAST(CASE WHEN S."ID_Usuario_Solicitante" = "HV_UsuarioID"
                      AND "ERP_CAF_FN_ES_SOLICITANTE"("HV_UsuarioID", S."ID_Catalogo_Sede") = 'Y'
                     THEN 'Y' ELSE 'N' END AS CHAR(1)),
           CAST(CASE WHEN S."ID_Usuario_Solicitante" = "HV_UsuarioID"
                      AND "ERP_CAF_FN_ES_SOLICITANTE"("HV_UsuarioID", S."ID_Catalogo_Sede") = 'Y'
                     THEN I."Editar_Datos" ELSE 'N' END AS CHAR(1)),
           CASE WHEN S."ID_Usuario_Solicitante" = "HV_UsuarioID" THEN I."Motivo_Editar_Datos" END,
           CAST(CASE WHEN S."ID_Usuario_Solicitante" = "HV_UsuarioID"
                      AND "ERP_CAF_FN_ES_SOLICITANTE"("HV_UsuarioID", S."ID_Catalogo_Sede") = 'Y'
                     THEN I."Modificar_Personal" ELSE 'N' END AS CHAR(1)),
           CASE WHEN S."ID_Usuario_Solicitante" = "HV_UsuarioID" THEN I."Motivo_Modificar_Personal" END,
           CAST(CASE WHEN S."ID_Usuario_Solicitante" = "HV_UsuarioID"
                      AND "ERP_CAF_FN_ES_SOLICITANTE"("HV_UsuarioID", S."ID_Catalogo_Sede") = 'Y'
                     THEN I."Cancelar" ELSE 'N' END AS CHAR(1)),
           CASE WHEN S."ID_Usuario_Solicitante" = "HV_UsuarioID" THEN I."Motivo_Cancelar" END,
           CAST(CASE WHEN S."ID_Usuario_Solicitante" = "HV_UsuarioID"
                      AND "ERP_CAF_FN_ES_SOLICITANTE"("HV_UsuarioID", S."ID_Catalogo_Sede") = 'Y'
                     THEN 'Y' ELSE 'N' END AS CHAR(1)),
           CAST(CASE WHEN lv_dec > 0 THEN 'Y' ELSE 'N' END AS CHAR(1)), lv_dec,
           TA."Codigo", S."Requiere_Cochera", S."Placa_Vehiculo", S."Area_Detalle",
           S."Contacto_Nombre", S."Contacto_Telefonos", S."Contacto_Correos",
           CAST(TO_CHAR(S."Hora_Hasta_Prevista", 'HH24:MI') AS VARCHAR),
           I."Dias_Atraso", I."Franja_Sin_Aprobar", "ERP_CAF_FN_SOLICITUD_CORREO_ESTADO"(S."ID_Solicitud")
      FROM "CAF_Solicitud" S
      JOIN "ERP_CAF_SOLICITUD_INDICADORES"("HV_ID_Solicitud") I ON I."ID_Solicitud" = S."ID_Solicitud"
      LEFT JOIN "CAF_GOVERNANCE"."Catalogo_Sede" SE ON SE."ID_Catalogo_Sede" = S."ID_Catalogo_Sede"
      LEFT JOIN "Catalogo_Tipo_Acceso" TA ON TA."ID_Catalogo_Tipo_Acceso" = S."ID_Catalogo_Tipo_Acceso"
      LEFT JOIN "CAF_GOVERNANCE"."Personal" R ON R."ID_Personal" = S."ID_Personal_Responsable"
      LEFT JOIN "CAF_GOVERNANCE"."Catalogo_Area" AR ON AR."ID_Area" = R."ID_Area"
      LEFT JOIN "Catalogo_Motivo_Visita" MV ON MV."ID_Catalogo_Motivo_Visita" = S."ID_Catalogo_Motivo_Visita"
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" US ON US."UsuarioID" = S."ID_Usuario_Solicitante"
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" UD ON UD."UsuarioID" = S."ID_Usuario_Decision"
      LEFT JOIN "CAF_Solicitud" O ON O."ID_Solicitud" = S."ID_Solicitud_Origen"
     WHERE S."ID_Solicitud" = "HV_ID_Solicitud" AND S."Eliminado" = 'N';
END;
$$;

-- Name: ERP_CAF_SOLICITUD_DIAS(bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_DIAS"("HV_UsuarioID" bigint, "HV_ID_Solicitud" bigint) RETURNS TABLE("Fecha" date, "Hora_Desde" character varying, "Hora_Hasta" character varying, "Origen" character varying)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-11-09 (D-227)
    IF "ERP_CAF_FN_ADJUNTO_VISIBLE"("HV_UsuarioID", "HV_ID_Solicitud") <> 'Y' THEN
        IF NOT EXISTS (SELECT 1 FROM "CAF_Solicitud" S WHERE S."ID_Solicitud" = "HV_ID_Solicitud" AND S."Eliminado" = 'N'
                          AND S."ID_Usuario_Solicitante" = "HV_UsuarioID") THEN
            RETURN;
        END IF;
    END IF;
    RETURN QUERY
    SELECT D."Fecha", CAST(TO_CHAR(D."Hora_Desde", 'HH24:MI') AS VARCHAR), CAST(TO_CHAR(D."Hora_Hasta", 'HH24:MI') AS VARCHAR), D."Origen"
      FROM "CAF_Solicitud_Dia" D
     WHERE D."ID_Solicitud" = "HV_ID_Solicitud" AND D."Eliminado" = 'N'
     ORDER BY D."Fecha";
END;
$$;

-- Name: ERP_CAF_SOLICITUD_DIAS_EXTENDER(bigint, character varying, character varying, character varying, character varying, bigint, integer, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_DIAS_EXTENDER"(IN "HV_ID_Solicitud" bigint, IN "HV_Dias" character varying, IN "HV_Hora_Desde" character varying, IN "HV_Hora_Hasta" character varying, IN "HV_Sustento" character varying, IN "HV_UsuarioID" bigint, INOUT "HV_Agregados" integer DEFAULT NULL::integer, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $_$
DECLARE
    lv_n      INT := 0;
    lv_sede   BIGINT;
    lv_tipo   BIGINT;
    lv_estado VARCHAR(20);
    lv_codsol VARCHAR(20);
    lv_tcod   VARCHAR(30);
    lv_sus    VARCHAR(2000);
    lv_toks   TEXT[];
    lv_i      INT;
    lv_t      TEXT;
    lv_f      DATE;
    lv_desde  TIME;
    lv_hasta  TIME;
    lv_hd     VARCHAR(5) := NULLIF(TRIM(COALESCE("HV_Hora_Desde", '')), '');
    lv_hh     VARCHAR(5) := NULLIF(TRIM(COALESCE("HV_Hora_Hasta", '')), '');
    lv_quien  VARCHAR(400);
    lv_dest   VARCHAR(2000);
    lv_dest2  VARCHAR(2000);
    lv_lista  VARCHAR(2000);
    lv_c      INT;
    lv_m      VARCHAR(250);
BEGIN
    -- V1.0 2026-11-09 (D-227)
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_DIAS_EXTENDER';
    "HV_Agregados"   := 0;
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        lv_sus := TRIM(COALESCE("HV_Sustento", ''));
        IF LENGTH(lv_sus) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Escriba el sustento de la extensión.'; RETURN;
        END IF;
        IF LENGTH(lv_sus) > 300 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El sustento no puede pasar de 300 caracteres.'; RETURN;
        END IF;
        UPDATE "CAF_Solicitud" SET "UpdateDate" = "UpdateDate" WHERE "ID_Solicitud" = "HV_ID_Solicitud";
        SELECT COUNT(*), MAX("ID_Catalogo_Sede"), MAX("ID_Catalogo_Tipo_Acceso"), MAX("Estado"), MAX("Codigo")
          INTO lv_n, lv_sede, lv_tipo, lv_estado, lv_codsol
          FROM "CAF_Solicitud" WHERE "ID_Solicitud" = "HV_ID_Solicitud" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'La solicitud no existe.'; RETURN;
        END IF;
        IF "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_SOLICITUD_APROBAR', lv_sede) <> 'Y' THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'No tiene permiso para aprobar en esta sede.'; RETURN;
        END IF;
        SELECT MAX("Codigo") INTO lv_tcod FROM "Catalogo_Tipo_Acceso" WHERE "ID_Catalogo_Tipo_Acceso" = lv_tipo;
        IF lv_tcod <> 'CONTRATISTA' OR "ERP_CAF_FN_ES_FRANJA"("HV_ID_Solicitud") <> 'Y' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'Solo se amplían los días de una solicitud de contratista con franja de tiempo.'; RETURN;
        END IF;
        SELECT COUNT(*) INTO lv_n FROM "Tipo_Acceso_Paso_Aprobacion" S
         WHERE S."ID_Catalogo_Tipo_Acceso" = lv_tipo AND S."Eliminado" = 'N' AND S."Activo" = 'Y' AND S."Obligatorio" = 'Y'
           AND "ERP_CAF_FN_USUARIO_TIENE_ROL"("HV_UsuarioID", S."ID_Rol", lv_sede) = 'Y';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Su rol no decide ningún paso de este tipo de acceso.'; RETURN;
        END IF;
        IF lv_estado NOT IN ('APROBADA','APROBADA_PARCIAL') THEN
            "HV_Codigo_Resp" := 409;
            "HV_Mensaje" := CASE WHEN lv_estado = 'CANCELADA' THEN 'La solicitud está cancelada.'
                                 WHEN lv_estado = 'VENCIDA' THEN 'La solicitud venció sin decisión.'
                                 ELSE 'Solo se amplía una solicitud ya aprobada.' END;
            RETURN;
        END IF;
        SELECT COUNT(*) INTO lv_n FROM "CAF_Solicitud_Dia" D
         WHERE D."ID_Solicitud" = "HV_ID_Solicitud" AND D."Eliminado" = 'N' AND D."Fecha" >= CURRENT_DATE;
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La franja ya terminó: el solicitante debe crear una nueva solicitud.'; RETURN;
        END IF;

        IF (lv_hd IS NOT NULL AND lv_hd !~ '^([01][0-9]|2[0-3]):[0-5][0-9]$') OR (lv_hh IS NOT NULL AND lv_hh !~ '^([01][0-9]|2[0-3]):[0-5][0-9]$') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Las horas deben tener el formato HH:MM.'; RETURN;
        END IF;
        IF lv_hd IS NOT NULL THEN lv_desde := CAST(lv_hd AS TIME); END IF;
        IF lv_hh IS NOT NULL THEN lv_hasta := CAST(lv_hh AS TIME); END IF;
        IF lv_desde IS NOT NULL AND lv_hasta IS NOT NULL AND lv_desde >= lv_hasta THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La hora de salida debe ser posterior a la de ingreso.'; RETURN;
        END IF;

        lv_toks := STRING_TO_ARRAY(NULLIF(REPLACE(REPLACE(COALESCE("HV_Dias", ''), ' ', ''), ';', ','), ''), ',');
        lv_n := COALESCE(ARRAY_LENGTH(lv_toks, 1), 0);
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Indique al menos un día para agregar.'; RETURN;
        END IF;
        IF lv_n > 92 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'No se pueden agregar más de 92 días a la vez.'; RETURN;
        END IF;
        lv_lista := '';
        FOR lv_i IN 1..lv_n LOOP
            lv_t := lv_toks[lv_i];
            IF lv_t !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Cada día debe tener el formato AAAA-MM-DD.'; RETURN;
            END IF;
            BEGIN
                lv_f := CAST(lv_t AS DATE);
            EXCEPTION WHEN OTHERS THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Hay un día que no existe en el calendario: ' || lv_t || '.'; RETURN;
            END;
            IF lv_f < CURRENT_DATE THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Los días nuevos no pueden ser anteriores a hoy.'; RETURN;
            END IF;
            IF lv_i > 1 AND lv_t = ANY (lv_toks[1:lv_i - 1]) THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El día ' || lv_t || ' está repetido.'; RETURN;
            END IF;
            IF EXISTS (SELECT 1 FROM "CAF_Solicitud_Dia" D WHERE D."ID_Solicitud" = "HV_ID_Solicitud" AND D."Fecha" = lv_f) THEN
                "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'El día ' || TO_CHAR(lv_f, 'DD/MM/YYYY') || ' ya está autorizado.'; RETURN;
            END IF;
            lv_lista := lv_lista || CASE WHEN lv_i > 1 THEN ', ' ELSE '' END || TO_CHAR(lv_f, 'DD/MM');
        END LOOP;

        INSERT INTO "CAF_Solicitud_Dia" ("ID_Solicitud","Fecha","Hora_Desde","Hora_Hasta","Origen","UsuarioID_Create")
        SELECT "HV_ID_Solicitud", CAST(X.t AS DATE), lv_desde, lv_hasta, 'EXTENSION', "HV_UsuarioID"
          FROM UNNEST(lv_toks) AS X(t);
        "HV_Agregados" := lv_n;

        CALL "ERP_CAF_SOLICITUD_VERSION_GUARDAR"("HV_ID_Solicitud", "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'version: %', lv_m; END IF;
        CALL "ERP_CAF_EVENTO_REGISTRAR"('SOLICITUD', "HV_ID_Solicitud", "HV_ID_Solicitud", 'EXTENDER_DIAS',
             'Se agregaron ' || CAST(lv_n AS VARCHAR) || ' día(s): ' || lv_lista || ' · Sustento: ' || lv_sus, "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'evento: %', lv_m; END IF;

        SELECT U."Apellido_Paterno" || COALESCE(' ' || U."Apellido_Materno", '') || ', ' || U."Nombres" INTO lv_quien
          FROM "CAF_GOVERNANCE"."Usuario" U WHERE U."UsuarioID" = "HV_UsuarioID";
        CALL "ERP_CAF_SOLICITUD_DESTINATARIOS"("HV_ID_Solicitud", 'SOLICITANTE', NULL, lv_dest, lv_c, lv_m);
        CALL "ERP_CAF_SOLICITUD_DESTINATARIOS"("HV_ID_Solicitud", 'PORTERIA', NULL, lv_dest2, lv_c, lv_m);
        lv_dest := CASE WHEN lv_dest IS NULL THEN lv_dest2 WHEN lv_dest2 IS NULL THEN lv_dest ELSE lv_dest || '; ' || lv_dest2 END;
        CALL "ERP_CAF_CORREO_ENCOLAR"('SOLICITUD_CORRECCION', "HV_ID_Solicitud", lv_dest,
             "ERP_CAF_FN_COPIA_CORREO"("HV_ID_Solicitud", 'N', 'Y', 'N', 'Y'),
             'Se amplió el plazo autorizado de ' || lv_codsol,
             'EXTENSIÓN DE DÍAS AUTORIZADOS' || CHR(10)
             || 'Se agregaron ' || CAST(lv_n AS VARCHAR) || ' día(s) a la solicitud ' || lv_codsol || ': ' || lv_lista || '.' || CHR(10)
             || 'Sustento: ' || lv_sus || CHR(10)
             || 'Registrado por: ' || COALESCE(lv_quien, 'el Coordinador') || '.',
             "HV_UsuarioID", lv_c, lv_m);

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Se agregaron ' || CAST(lv_n AS VARCHAR) || ' día(s) a la franja.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_DIAS_EXTENDER';
        "HV_Agregados"   := 0;
    END;
END;
$_$;

-- Name: ERP_CAF_SOLICITUD_EDITAR_DATOS(bigint, timestamp without time zone, character varying, bigint, bigint, character varying, character varying, character varying, character varying, character, character varying, character varying, character varying, character varying, character varying, bigint, character, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_EDITAR_DATOS"(IN "HV_ID_Solicitud" bigint, IN "HV_Fecha_Hora_Prevista" timestamp without time zone, IN "HV_Empresa_Visitante" character varying, IN "HV_ID_Personal_Responsable" bigint, IN "HV_ID_Catalogo_Motivo_Visita" bigint, IN "HV_Motivo_Detalle" character varying, IN "HV_Observaciones" character varying, IN "HV_IDs_Zona" character varying, IN "HV_Copias" character varying, IN "HV_Requiere_Cochera" character, IN "HV_Placa_Vehiculo" character varying, IN "HV_Area_Detalle" character varying, IN "HV_Contacto_Nombre" character varying, IN "HV_Contacto_Telefonos" character varying, IN "HV_Contacto_Correos" character varying, IN "HV_UsuarioID" bigint, INOUT "HV_Reabierta_Result" character DEFAULT NULL::bpchar, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_n        INT := 0;
    lv_n2       INT := 0;
    lv_sede     BIGINT;
    lv_tipo     BIGINT;
    lv_owner    BIGINT;
    lv_estado   VARCHAR(20);
    lv_fecha    TIMESTAMP;
    lv_emp      VARCHAR(500);
    lv_mot      BIGINT;
    lv_det_old  VARCHAR(500);
    lv_resp_old BIGINT;
    lv_codsol   VARCHAR(20);
    lv_otro     CHAR(1);
    lv_detalle  VARCHAR(500);
    lv_z        VARCHAR(2100);
    lv_listaZ   VARCHAR(2100);
    lv_cntZ     INT := 0;
    lv_cambia   CHAR(1) := 'N';
    lv_sctr     CHAR(1);
    lv_epp      CHAR(1);
    lv_c        INT;
    lv_m        VARCHAR(250);
    lv_est2     VARCHAR(20);
    lv_dest     VARCHAR(2000);
    lv_copia    VARCHAR(2000);
    lv_desc     VARCHAR(2000) := '';
    lv_tcod     VARCHAR(50);
    lv_motid    BIGINT;
    lv_err      VARCHAR(250);
    lv_coch     CHAR(1);
    lv_placa    VARCHAR(15);
    lv_coch_old  CHAR(1);
    lv_placa_old VARCHAR(15);
    lv_area_old  VARCHAR(300);
    lv_cn_old    VARCHAR(200);
    lv_ct_old    VARCHAR(100);
    lv_cc_old    VARCHAR(500);
BEGIN
    -- V2.0 mudanza (solo personas)
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_EDITAR_DATOS';
    "HV_Reabierta_Result" := 'N';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        -- Serializa por solicitud: si dos personas deciden a la vez, la segunda espera y ve lo ya registrado
        UPDATE "CAF_Solicitud" SET "UpdateDate" = "UpdateDate" WHERE "ID_Solicitud" = "HV_ID_Solicitud";
        SELECT COUNT(*), MAX("ID_Catalogo_Sede"), MAX("ID_Catalogo_Tipo_Acceso"), MAX("ID_Usuario_Solicitante"), MAX("Estado"),
               MAX("Fecha_Hora_Prevista"), MAX("Empresa_Visitante"), MAX("ID_Catalogo_Motivo_Visita"), MAX("Motivo_Detalle"),
               MAX("ID_Personal_Responsable"), MAX("Codigo"),
               MAX("Requiere_Cochera"), MAX("Placa_Vehiculo"), MAX("Area_Detalle"), MAX("Contacto_Nombre"), MAX("Contacto_Telefonos"), MAX("Contacto_Correos")
          INTO lv_n, lv_sede, lv_tipo, lv_owner, lv_estado, lv_fecha, lv_emp, lv_mot, lv_det_old, lv_resp_old, lv_codsol,
               lv_coch_old, lv_placa_old, lv_area_old, lv_cn_old, lv_ct_old, lv_cc_old
          FROM "CAF_Solicitud" WHERE "ID_Solicitud" = "HV_ID_Solicitud" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'La solicitud no existe.'; RETURN;
        END IF;
        SELECT "Codigo" INTO lv_tcod FROM "Catalogo_Tipo_Acceso" WHERE "ID_Catalogo_Tipo_Acceso" = lv_tipo;
        IF lv_owner <> "HV_UsuarioID" OR "ERP_CAF_FN_PERMISO_TIPO"("HV_UsuarioID", lv_tcod, lv_sede) <> 'Y' THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'La solicitud no es suya o no tiene permiso para modificarla.'; RETURN;
        END IF;
        IF lv_estado = 'CANCELADA' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La solicitud está cancelada.'; RETURN;
        END IF;
        IF lv_estado = 'VENCIDA' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La solicitud está vencida: nadie la decidió a tiempo. El solicitante debe usar «Reutilizar» con una fecha nueva.'; RETURN;
        END IF;
        IF lv_estado = 'RECHAZADA' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'Todas las personas fueron rechazadas. Use «Reutilizar» para crear una solicitud nueva.'; RETURN;
        END IF;
        IF CAST(lv_fecha AS DATE) < CURRENT_DATE THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La fecha de la visita ya pasó. Use «Reutilizar».'; RETURN;
        END IF;
        SELECT COUNT(*) INTO lv_n FROM "CAF_Solicitud_Persona"
         WHERE "ID_Solicitud" = "HV_ID_Solicitud" AND "Eliminado" = 'N' AND "Estado" <> 'ESPERADA';
        IF lv_n > 0 THEN
            "HV_Codigo_Resp" := 409;
            "HV_Mensaje" := 'Ya ingresó una persona: los datos de la visita no se cambian. Puede modificar el personal.'; RETURN;
        END IF;
        -- D-227: contratista con franja de días: aprobada no se modifica (se pide una solicitud nueva o el Coordinador
        -- amplía los días); y los días no se cambian por esta vía.
        IF "ERP_CAF_FN_ES_FRANJA"("HV_ID_Solicitud") = 'Y' THEN
            IF lv_estado IN ('APROBADA','APROBADA_PARCIAL') THEN
                "HV_Codigo_Resp" := 409;
                "HV_Mensaje" := 'Una solicitud de contratista aprobada no se modifica. Para ampliar el plazo cree una solicitud nueva o pida al Coordinador que agregue días.'; RETURN;
            END IF;
            IF CAST("HV_Fecha_Hora_Prevista" AS DATE) IS DISTINCT FROM CAST(lv_fecha AS DATE) THEN
                "HV_Codigo_Resp" := 400;
                "HV_Mensaje" := 'Los días de una solicitud de contratista no se cambian: cancele la solicitud y cree otra con los días correctos.'; RETURN;
            END IF;
        END IF;

        -- Validación de los valores nuevos (mismas reglas que al crear)
        IF "HV_Fecha_Hora_Prevista" IS NULL OR CAST("HV_Fecha_Hora_Prevista" AS DATE) < CURRENT_DATE THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Indique una fecha y hora de visita que no sea anterior a hoy.'; RETURN;
        END IF;
        IF "HV_Empresa_Visitante" IS NULL OR LENGTH(TRIM("HV_Empresa_Visitante")) = 0 THEN
            "HV_Codigo_Resp" := 400;
            "HV_Mensaje" := CASE WHEN lv_tcod = 'CONTRATISTA' THEN 'La empresa contratista es obligatoria.' ELSE 'La empresa o procedencia es obligatoria.' END; RETURN;
        END IF;
        -- D-227: el responsable de atención es opcional para el contratista (si se indica, se valida)
        IF NOT (lv_tcod = 'CONTRATISTA' AND "HV_ID_Personal_Responsable" IS NULL) THEN
            SELECT COUNT(*) INTO lv_n FROM "CAF_GOVERNANCE"."Personal" PR
              JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Personal_Extension" PX ON PX."ID_Personal" = PR."ID_Personal"
             WHERE PR."ID_Personal" = "HV_ID_Personal_Responsable" AND PR."Eliminado" = 'N' AND PX."Activo" = 'Y';
            IF lv_n = 0 THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El responsable de atención no existe o está inactivo.'; RETURN;
            END IF;
        END IF;
        -- El tipo de ingreso no se cambia al editar; el motivo del contratista es fijo
        lv_motid := CASE WHEN lv_tcod = 'CONTRATISTA' THEN lv_mot ELSE "HV_ID_Catalogo_Motivo_Visita" END;
        SELECT COUNT(*), MAX("Es_Otro") INTO lv_n, lv_otro FROM "Catalogo_Motivo_Visita"
         WHERE "ID_Catalogo_Motivo_Visita" = lv_motid AND "Eliminado" = 'N' AND ("Activo" = 'Y' OR "ID_Catalogo_Motivo_Visita" = lv_mot);
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El motivo no existe.'; RETURN;
        END IF;
        IF lv_tcod <> 'CONTRATISTA' AND lv_motid <> lv_mot AND
           (SELECT "Codigo" FROM "Catalogo_Motivo_Visita" WHERE "ID_Catalogo_Motivo_Visita" = lv_motid) = 'SERVICIO_CONTRATISTA' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Ese motivo es solo para contratistas.'; RETURN;
        END IF;
        IF lv_tcod = 'CONTRATISTA' THEN
            IF "HV_Motivo_Detalle" IS NULL OR LENGTH(TRIM("HV_Motivo_Detalle")) = 0 THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Indique la actividad o actividades que se realizarán.'; RETURN;
            END IF;
        ELSIF lv_otro = 'Y' AND ("HV_Motivo_Detalle" IS NULL OR LENGTH(TRIM("HV_Motivo_Detalle")) = 0) THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Describa el motivo de la visita.'; RETURN;
        END IF;
        IF "ERP_CAF_FN_COPIAS_VALIDAS"("HV_Copias") <> 'Y' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La lista de correos en copia no es válida.'; RETURN;
        END IF;
        lv_err := "ERP_CAF_FN_TIPO_INGRESO_VALIDAR"(lv_tcod, lv_sede, "HV_Requiere_Cochera", "HV_Placa_Vehiculo",
                                                    "HV_Area_Detalle", "HV_Contacto_Nombre", "HV_Contacto_Telefonos", "HV_Contacto_Correos");
        IF lv_err <> '' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := lv_err; RETURN;
        END IF;
        lv_coch  := COALESCE(NULLIF(UPPER(TRIM("HV_Requiere_Cochera")), ''), 'N');
        lv_placa := "ERP_CAF_FN_PLACA_NORMALIZAR"("HV_Placa_Vehiculo");

        lv_z := REPLACE(REPLACE(COALESCE("HV_IDs_Zona", ''), ' ', ''), ';', ',');
        lv_cntZ := CASE WHEN LENGTH(lv_z) = 0 THEN 0 ELSE LENGTH(lv_z) - LENGTH(REPLACE(lv_z, ',', '')) + 1 END;
        lv_listaZ := ',' || lv_z || ',';
        IF lv_cntZ = 0 THEN
            "HV_Codigo_Resp" := 400;
            "HV_Mensaje" := CASE WHEN lv_tcod = 'CONTRATISTA' THEN 'Marque al menos un área de trabajo.' ELSE 'Marque al menos una zona.' END; RETURN;
        END IF;
        SELECT COUNT(*) INTO lv_n FROM "Catalogo_Zona_Acceso" Z
         WHERE Z."Eliminado" = 'N' AND Z."ID_Catalogo_Sede" = lv_sede
           AND lv_listaZ LIKE '%,' || CAST(Z."ID_Catalogo_Zona_Acceso" AS VARCHAR) || ',%'
           AND (Z."Activo" = 'Y' OR EXISTS (SELECT 1 FROM "CAF_Solicitud_Zona" W
                                             WHERE W."ID_Solicitud" = "HV_ID_Solicitud" AND W."Eliminado" = 'N'
                                               AND W."ID_Catalogo_Zona_Acceso" = Z."ID_Catalogo_Zona_Acceso"));
        IF lv_n <> lv_cntZ THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Alguna zona no existe, está inactiva, está repetida o es de otra sede.'; RETURN;
        END IF;

        -- ¿Cambió algo que obligue a volver a aprobar?
        lv_detalle := CASE WHEN lv_tcod = 'CONTRATISTA' THEN TRIM("HV_Motivo_Detalle") WHEN lv_otro = 'Y' THEN UPPER(TRIM("HV_Motivo_Detalle")) ELSE NULL END;   -- D-286
        IF "HV_Fecha_Hora_Prevista" <> lv_fecha THEN
            lv_cambia := 'Y';
            lv_desc := lv_desc || 'Visita ' || TO_CHAR(lv_fecha, 'DD/MM/YYYY HH24:MI') || ' → ' || TO_CHAR("HV_Fecha_Hora_Prevista", 'DD/MM/YYYY HH24:MI') || '. ';
        END IF;
        IF UPPER(TRIM("HV_Empresa_Visitante")) <> UPPER(lv_emp) THEN   -- D-286: pasar a mayúsculas un dato antiguo no cuenta como cambio
            lv_cambia := 'Y'; lv_desc := lv_desc || 'Empresa: ' || lv_emp || ' → ' || UPPER(TRIM("HV_Empresa_Visitante")) || '. ';
        END IF;
        IF lv_motid <> lv_mot OR COALESCE(lv_detalle, '') <> COALESCE(lv_det_old, '') THEN
            lv_cambia := 'Y'; lv_desc := lv_desc || CASE WHEN lv_tcod = 'CONTRATISTA' THEN 'Actividades modificadas. ' ELSE 'Motivo modificado. ' END;
        END IF;
        SELECT COUNT(*) INTO lv_n FROM "CAF_Solicitud_Zona" W
         WHERE W."ID_Solicitud" = "HV_ID_Solicitud" AND W."Eliminado" = 'N'
           AND lv_listaZ NOT LIKE '%,' || CAST(W."ID_Catalogo_Zona_Acceso" AS VARCHAR) || ',%';
        SELECT COUNT(*) INTO lv_n2 FROM "Catalogo_Zona_Acceso" Z
         WHERE lv_listaZ LIKE '%,' || CAST(Z."ID_Catalogo_Zona_Acceso" AS VARCHAR) || ',%'
           AND NOT EXISTS (SELECT 1 FROM "CAF_Solicitud_Zona" W
                            WHERE W."ID_Solicitud" = "HV_ID_Solicitud" AND W."Eliminado" = 'N'
                              AND W."ID_Catalogo_Zona_Acceso" = Z."ID_Catalogo_Zona_Acceso");
        IF lv_n > 0 OR lv_n2 > 0 THEN
            lv_cambia := 'Y'; lv_desc := lv_desc || 'Zonas modificadas. ';
        END IF;
        IF "HV_ID_Personal_Responsable" IS DISTINCT FROM lv_resp_old THEN
            lv_desc := lv_desc || 'Responsable de atención cambiado. ';
        END IF;
        -- Cochera, placa, detalle del área y contacto: se registran pero no obligan a volver a aprobar
        IF lv_coch <> lv_coch_old OR COALESCE(lv_placa, '') <> COALESCE(lv_placa_old, '')
           OR COALESCE(NULLIF(TRIM("HV_Area_Detalle"), ''), '') <> COALESCE(lv_area_old, '')
           OR COALESCE(NULLIF(TRIM("HV_Contacto_Nombre"), ''), '') <> COALESCE(lv_cn_old, '')
           OR COALESCE(NULLIF(TRIM("HV_Contacto_Telefonos"), ''), '') <> COALESCE(lv_ct_old, '')
           OR COALESCE(NULLIF(TRIM("HV_Contacto_Correos"), ''), '') <> COALESCE(lv_cc_old, '') THEN
            lv_desc := lv_desc || 'Estacionamiento o datos de contacto modificados. ';
        END IF;
        IF lv_desc = '' THEN lv_desc := 'Observaciones o copias de correo.'; END IF;

        -- Zonas: retirar las que ya no vienen, reactivar las quitadas, agregar las nuevas
        UPDATE "CAF_Solicitud_Zona"
           SET "Eliminado" = 'Y', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Solicitud" = "HV_ID_Solicitud" AND "Eliminado" = 'N'
           AND lv_listaZ NOT LIKE '%,' || CAST("ID_Catalogo_Zona_Acceso" AS VARCHAR) || ',%';
        UPDATE "CAF_Solicitud_Zona"
           SET "Eliminado" = 'N', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Solicitud" = "HV_ID_Solicitud" AND "Eliminado" = 'Y'
           AND lv_listaZ LIKE '%,' || CAST("ID_Catalogo_Zona_Acceso" AS VARCHAR) || ',%';
        INSERT INTO "CAF_Solicitud_Zona" ("ID_Solicitud","ID_Catalogo_Zona_Acceso","UsuarioID_Create")
        SELECT "HV_ID_Solicitud", Z."ID_Catalogo_Zona_Acceso", "HV_UsuarioID" FROM "Catalogo_Zona_Acceso" Z
         WHERE lv_listaZ LIKE '%,' || CAST(Z."ID_Catalogo_Zona_Acceso" AS VARCHAR) || ',%'
           AND NOT EXISTS (SELECT 1 FROM "CAF_Solicitud_Zona" W
                            WHERE W."ID_Solicitud" = "HV_ID_Solicitud" AND W."ID_Catalogo_Zona_Acceso" = Z."ID_Catalogo_Zona_Acceso");

        SELECT CASE WHEN SUM(CASE WHEN Z."Exige_SCTR" = 'Y' THEN 1 ELSE 0 END) > 0 THEN 'Y' ELSE 'N' END,
               CASE WHEN SUM(CASE WHEN Z."Exige_EPP"  = 'Y' THEN 1 ELSE 0 END) > 0 THEN 'Y' ELSE 'N' END
          INTO lv_sctr, lv_epp
          FROM "Catalogo_Zona_Acceso" Z
         WHERE lv_listaZ LIKE '%,' || CAST(Z."ID_Catalogo_Zona_Acceso" AS VARCHAR) || ',%';

        UPDATE "CAF_Solicitud"
           SET "Fecha_Hora_Prevista" = "HV_Fecha_Hora_Prevista", "Empresa_Visitante" = UPPER(TRIM("HV_Empresa_Visitante")),
               "ID_Personal_Responsable" = "HV_ID_Personal_Responsable", "ID_Catalogo_Motivo_Visita" = lv_motid,
               "Motivo_Detalle" = lv_detalle, "Observaciones" = NULLIF(TRIM("HV_Observaciones"), ''),
               "Exige_SCTR" = lv_sctr, "Exige_EPP" = lv_epp,
               "Requiere_Cochera" = lv_coch, "Placa_Vehiculo" = lv_placa,
               "Area_Detalle" = NULLIF(UPPER(TRIM("HV_Area_Detalle")), ''),
               "Contacto_Nombre" = NULLIF(UPPER(TRIM("HV_Contacto_Nombre")), ''),
               "Contacto_Telefonos" = NULLIF(TRIM("HV_Contacto_Telefonos"), ''),
               "Contacto_Correos" = NULLIF(TRIM("HV_Contacto_Correos"), ''),
               "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Solicitud" = "HV_ID_Solicitud";

        CALL "ERP_CAF_SOLICITUD_COPIAS_GUARDAR"("HV_ID_Solicitud", "HV_Copias", "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'copias: %', lv_m; END IF;

        -- Reabrir la aprobación si cambió lo que se había autorizado
        IF lv_cambia = 'Y' THEN
            UPDATE "CAF_Solicitud_Persona"
               SET "Origen" = 'REABIERTA', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
             WHERE "ID_Solicitud" = "HV_ID_Solicitud" AND "Eliminado" = 'N'
               AND "Aprobacion" IN ('APROBADA','PENDIENTE') AND "Estado" = 'ESPERADA';

            UPDATE "CAF_Solicitud_Decision" D
               SET "Vigente" = 'N', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
             WHERE D."Vigente" = 'Y' AND D."Eliminado" = 'N'
               AND D."ID_Solicitud_Persona" IN (SELECT P."ID_Solicitud_Persona" FROM "CAF_Solicitud_Persona" P
                                                 WHERE P."ID_Solicitud" = "HV_ID_Solicitud" AND P."Eliminado" = 'N' AND P."Estado" = 'ESPERADA')
               AND (D."ID_Tipo_Acceso_Paso_Aprobacion" IN (SELECT S."ID_Tipo_Acceso_Paso_Aprobacion" FROM "Tipo_Acceso_Paso_Aprobacion" S
                                                            WHERE S."ID_Catalogo_Tipo_Acceso" = lv_tipo AND S."Alcance" = 'SOLICITUD')
                    OR D."ID_Solicitud_Persona" IN (SELECT P2."ID_Solicitud_Persona" FROM "CAF_Solicitud_Persona" P2
                                                     WHERE P2."ID_Solicitud" = "HV_ID_Solicitud" AND P2."Aprobacion" IN ('APROBADA','PENDIENTE')));

            UPDATE "CAF_Solicitud" SET "Version" = "Version" + 1 WHERE "ID_Solicitud" = "HV_ID_Solicitud";
        END IF;

        CALL "ERP_CAF_SOLICITUD_RECALCULAR"("HV_ID_Solicitud", "HV_UsuarioID", lv_est2, lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'recalcular: %', lv_m; END IF;

        CALL "ERP_CAF_EVENTO_REGISTRAR"('SOLICITUD', "HV_ID_Solicitud", "HV_ID_Solicitud", 'EDITAR', TRIM(lv_desc), "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'evento: %', lv_m; END IF;

        IF lv_cambia = 'Y' AND lv_est2 IN ('PENDIENTE','APROBADA_PARCIAL') THEN
            CALL "ERP_CAF_SOLICITUD_DESTINATARIOS"("HV_ID_Solicitud", 'PRIMER_PASO', NULL, lv_dest, lv_c, lv_m);
            CALL "ERP_CAF_CORREO_ENCOLAR"('SOLICITUD_EDITADA', "HV_ID_Solicitud", lv_dest,
                 "ERP_CAF_FN_COPIA_CORREO"("HV_ID_Solicitud", 'Y', 'N', 'N', 'Y'),
                 'Solicitud ' || lv_codsol || ' modificada: hay personas por aprobar',
                 'Se modificaron los datos de la solicitud y hay personas por aprobar. ' || TRIM(lv_desc),
                 "HV_UsuarioID", lv_c, lv_m);
        END IF;

        "HV_Reabierta_Result" := lv_cambia;
        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := CASE WHEN lv_cambia = 'Y' THEN 'Solicitud actualizada. Vuelve a aprobación.' ELSE 'Solicitud actualizada.' END;
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_EDITAR_DATOS';
        "HV_Reabierta_Result" := 'N';
    END;
END;
$$;

-- Name: ERP_CAF_SOLICITUD_EMPRESAS_BUSCAR(character varying); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_EMPRESAS_BUSCAR"("HV_Texto" character varying DEFAULT NULL::character varying) RETURNS TABLE("Empresa" character varying, "Veces" integer)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE
    lv_txt VARCHAR := LOWER(COALESCE(TRIM("HV_Texto"), ''));
BEGIN
    -- V1.0 2026-10-26
    RETURN QUERY
    SELECT X."Empresa", X."Veces"
      FROM (SELECT CAST(MIN(TRIM(S."Empresa_Visitante")) AS VARCHAR) AS "Empresa", CAST(COUNT(*) AS INT) AS "Veces",
                   LOWER(TRIM(S."Empresa_Visitante")) AS "Clave"
              FROM "CAF_Solicitud" S
             WHERE S."Eliminado" = 'N' AND TRIM(S."Empresa_Visitante") <> ''
             GROUP BY LOWER(TRIM(S."Empresa_Visitante"))) X
     WHERE lv_txt = '' OR "ERP_CAF_FN_NORMALIZAR"(X."Empresa") LIKE '%' || "ERP_CAF_FN_NORMALIZAR"(lv_txt) || '%'
     ORDER BY X."Veces" DESC, X."Empresa"
     LIMIT 10;
END;
$$;

-- Name: ERP_CAF_SOLICITUD_HEREDAR_PASOS(bigint, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_HEREDAR_PASOS"(IN "HV_ID_Solicitud" bigint, IN "HV_ID_Solicitud_Persona" bigint, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
BEGIN
    -- V1.0 2026-10-16
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_HEREDAR_PASOS';
    BEGIN
        INSERT INTO "CAF_Solicitud_Decision"
               ("ID_Solicitud_Persona","ID_Tipo_Acceso_Paso_Aprobacion","Decision","Mensaje","UsuarioID","Fecha_Decision","UsuarioID_Create")
        SELECT "HV_ID_Solicitud_Persona", S."ID_Tipo_Acceso_Paso_Aprobacion", 'APROBADA', 'Heredada de la solicitud',
               (SELECT D2."UsuarioID" FROM "CAF_Solicitud_Decision" D2
                  JOIN "CAF_Solicitud_Persona" P2 ON P2."ID_Solicitud_Persona" = D2."ID_Solicitud_Persona"
                 WHERE P2."ID_Solicitud" = "HV_ID_Solicitud" AND P2."Eliminado" = 'N'
                   AND D2."ID_Tipo_Acceso_Paso_Aprobacion" = S."ID_Tipo_Acceso_Paso_Aprobacion"
                   AND D2."Vigente" = 'Y' AND D2."Eliminado" = 'N' AND D2."Decision" = 'APROBADA'
                 ORDER BY D2."Fecha_Decision" DESC, D2."ID_Solicitud_Decision" DESC LIMIT 1),
               CURRENT_TIMESTAMP, "HV_UsuarioID"
          FROM "Tipo_Acceso_Paso_Aprobacion" S
         WHERE S."ID_Catalogo_Tipo_Acceso" = (SELECT "ID_Catalogo_Tipo_Acceso" FROM "CAF_Solicitud" WHERE "ID_Solicitud" = "HV_ID_Solicitud")
           AND S."Alcance" = 'SOLICITUD' AND S."Eliminado" = 'N' AND S."Activo" = 'Y'
           AND NOT EXISTS (SELECT 1 FROM "CAF_Solicitud_Decision" D
                            WHERE D."ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona"
                              AND D."ID_Tipo_Acceso_Paso_Aprobacion" = S."ID_Tipo_Acceso_Paso_Aprobacion"
                              AND D."Vigente" = 'Y' AND D."Eliminado" = 'N')
           AND EXISTS (SELECT 1 FROM "CAF_Solicitud_Decision" D3
                         JOIN "CAF_Solicitud_Persona" P3 ON P3."ID_Solicitud_Persona" = D3."ID_Solicitud_Persona"
                        WHERE P3."ID_Solicitud" = "HV_ID_Solicitud" AND P3."Eliminado" = 'N'
                          AND D3."ID_Tipo_Acceso_Paso_Aprobacion" = S."ID_Tipo_Acceso_Paso_Aprobacion"
                          AND D3."Vigente" = 'Y' AND D3."Eliminado" = 'N' AND D3."Decision" = 'APROBADA');

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Pasos heredados.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_HEREDAR_PASOS';
    END;
END;
$$;

-- Name: ERP_CAF_SOLICITUD_HISTORIAL_LISTAR(bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_HISTORIAL_LISTAR"("HV_UsuarioID" bigint, "HV_ID_Solicitud" bigint) RETURNS TABLE("ID_Evento" bigint, "Fecha_Evento" timestamp without time zone, "Entidad" character varying, "Accion" character varying, "Accion_Texto" character varying, "Detalle" character varying, "UsuarioID" bigint, "Usuario_Nombre" character varying)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-17
    IF "ERP_CAF_FN_SOLICITUD_VISIBLE"("HV_UsuarioID", "HV_ID_Solicitud") <> 'Y' THEN RETURN; END IF;
    RETURN QUERY
    SELECT E."ID_Evento", E."Fecha_Evento", E."Entidad", E."Accion",
           CAST(CASE E."Entidad" || ':' || E."Accion"
                WHEN 'SOLICITUD:CREAR'                      THEN 'Creó y envió la solicitud'
                WHEN 'SOLICITUD:EDITAR'                     THEN 'Editó los datos de la solicitud'
                WHEN 'SOLICITUD:CANCELAR'                   THEN 'Canceló la solicitud'
                WHEN 'SOLICITUD:VENCER'                     THEN 'La solicitud venció: nadie la decidió a tiempo'
                WHEN 'SOLICITUD:CORREO_REENVIAR'            THEN 'Reenvió el correo de la solicitud'
                WHEN 'SOLICITUD:ADJUNTO_AGREGAR'            THEN 'Adjuntó un documento'
                WHEN 'SOLICITUD:ADJUNTO_QUITAR'             THEN 'Retiró un documento'
                WHEN 'SOLICITUD_PERSONA:AGREGAR'            THEN 'Agregó a una persona'
                WHEN 'SOLICITUD_PERSONA:AGREGAR_APROBADA'   THEN 'Agregó a una persona ya aprobada'
                WHEN 'SOLICITUD_PERSONA:RETIRAR'            THEN 'Retiró a una persona'
                WHEN 'SOLICITUD_PERSONA:AGREGAR_EMERGENCIA' THEN 'Agregó a una persona (corrección de emergencia)'
                WHEN 'SOLICITUD_PERSONA:RETIRAR_EMERGENCIA' THEN 'Retiró a una persona (corrección de emergencia)'
                WHEN 'SOLICITUD_PERSONA:CORREGIR_EMERGENCIA' THEN 'Corrigió los datos de una persona (corrección de emergencia)'
                WHEN 'SOLICITUD:RECHAZAR_EMERGENCIA'        THEN 'Rechazó la solicitud (se retiró a la única persona)'
                WHEN 'SOLICITUD_PERSONA:CORREGIR'           THEN 'Corrigió los datos de una persona'
                WHEN 'SOLICITUD_PERSONA:REENVIAR'           THEN 'Reenvió a una persona a aprobación'
                WHEN 'SOLICITUD_PERSONA:NO_SE_PRESENTO'     THEN 'Marcó que una persona no se presentó'
                WHEN 'SOLICITUD_DECISION:APROBAR'           THEN 'Aprobó'
                WHEN 'SOLICITUD_DECISION:OBSERVAR'          THEN 'Observó'
                WHEN 'SOLICITUD_DECISION:RECHAZAR'          THEN 'Rechazó'
                WHEN 'REGISTRO_ACCESO:INGRESO'              THEN 'Registró un ingreso'
                WHEN 'REGISTRO_ACCESO:SALIDA'               THEN 'Registró una salida'
                WHEN 'SOLICITUD:SALIDA_ANTICIPADA'          THEN 'Registró una SALIDA ANTICIPADA (Almacén aún no terminaba)'
                WHEN 'REGISTRO_ACCESO:DENEGAR'              THEN 'Denegó el ingreso'
                WHEN 'DESVIACION:REGISTRAR'                 THEN 'Registró una desviación'
                WHEN 'DESVIACION:CONFORMIDAD'               THEN 'Dio conformidad a una desviación'
                WHEN 'INCIDENCIA:REGISTRAR'                 THEN 'Registró una incidencia'
                WHEN 'INCIDENCIA:CONFIRMAR'                 THEN 'Confirmó una incidencia'
                WHEN 'INCIDENCIA:DESESTIMAR'                THEN 'Desestimó una incidencia'
                ELSE E."Accion" END AS VARCHAR),
           E."Detalle", E."UsuarioID",
           CAST(CASE WHEN E."UsuarioID" = 0 THEN 'Sistema'
                     ELSE U."Apellido_Paterno" || COALESCE(' ' || U."Apellido_Materno", '') || ', ' || U."Nombres" END AS VARCHAR)
      FROM "CAF_Evento" E
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" U ON U."UsuarioID" = E."UsuarioID"
     WHERE E."ID_Solicitud" = "HV_ID_Solicitud"
     ORDER BY E."Fecha_Evento" DESC, E."ID_Evento" DESC;
END;
$$;

-- Name: ERP_CAF_SOLICITUD_INDICADORES(bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_INDICADORES"("HV_ID_Solicitud" bigint DEFAULT NULL::bigint) RETURNS TABLE("ID_Solicitud" bigint, "Total_Personas" integer, "Autorizadas" integer, "Observadas" integer, "Pendientes" integer, "Rechazadas" integer, "Retiradas" integer, "Con_Movimientos" integer, "Avance" character varying, "Editar_Datos" character, "Motivo_Editar_Datos" character varying, "Modificar_Personal" character, "Motivo_Modificar_Personal" character varying, "Cancelar" character, "Motivo_Cancelar" character varying, "Dias_Atraso" integer, "Franja_Sin_Aprobar" integer)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-17
    RETURN QUERY
    WITH PC AS (
        SELECT P."ID_Solicitud" AS id_sol,
               CAST(SUM(CASE WHEN P."Aprobacion" <> 'RETIRADA' THEN 1 ELSE 0 END) AS INT) AS total,
               CAST(SUM(CASE WHEN P."Aprobacion" = 'APROBADA'  THEN 1 ELSE 0 END) AS INT) AS aut,
               CAST(SUM(CASE WHEN P."Aprobacion" = 'OBSERVADA' THEN 1 ELSE 0 END) AS INT) AS obs,
               CAST(SUM(CASE WHEN P."Aprobacion" = 'PENDIENTE' THEN 1 ELSE 0 END) AS INT) AS pen,
               CAST(SUM(CASE WHEN P."Aprobacion" = 'RECHAZADA' THEN 1 ELSE 0 END) AS INT) AS rec,
               CAST(SUM(CASE WHEN P."Aprobacion" = 'RETIRADA'  THEN 1 ELSE 0 END) AS INT) AS ret,
               CAST(SUM(CASE WHEN P."Estado" <> 'ESPERADA' THEN 1 ELSE 0 END) AS INT) AS mov,
               CAST(SUM(CASE WHEN P."Aprobacion" = 'APROBADA' AND P."Estado" = 'NO_SE_PRESENTO' THEN 1 ELSE 0 END) AS INT) AS nsp,
               CAST(SUM(CASE WHEN P."Aprobacion" = 'APROBADA' AND P."Estado" IN ('SALIO','DENEGADA','NO_SE_PRESENTO') THEN 1 ELSE 0 END) AS INT) AS fin,
               CAST(SUM(CASE WHEN P."Aprobacion" = 'APROBADA' AND P."Estado" <> 'ESPERADA' THEN 1 ELSE 0 END) AS INT) AS alguno
          FROM "CAF_Solicitud_Persona" P
         WHERE P."Eliminado" = 'N' AND ("HV_ID_Solicitud" IS NULL OR P."ID_Solicitud" = "HV_ID_Solicitud")
         GROUP BY P."ID_Solicitud"
    )
    SELECT S."ID_Solicitud",
           COALESCE(PC.total, 0), COALESCE(PC.aut, 0), COALESCE(PC.obs, 0),
           COALESCE(PC.pen, 0), COALESCE(PC.rec, 0), COALESCE(PC.ret, 0), COALESCE(PC.mov, 0),
           CAST(CASE WHEN S."Estado" IN ('APROBADA','APROBADA_PARCIAL') AND COALESCE(PC.aut, 0) > 0 THEN
                  CASE WHEN PC.nsp = PC.aut THEN 'NO_SE_PRESENTO'
                       WHEN PC.fin = PC.aut THEN 'FINALIZADA'
                       WHEN PC.alguno > 0   THEN 'EN_CURSO'
                       ELSE 'POR_INICIAR' END
                END AS VARCHAR),
           -- Editar los datos de la visita
           CAST(CASE WHEN S."Estado" IN ('CANCELADA','RECHAZADA','VENCIDA') OR COALESCE("ERP_CAF_FN_FRANJA_FIN"(S."ID_Solicitud"), CAST(S."Fecha_Hora_Prevista" AS DATE)) < CURRENT_DATE
                          OR COALESCE(PC.mov, 0) > 0 THEN 'N' ELSE 'Y' END AS CHAR(1)),
           CAST(CASE WHEN S."Estado" = 'CANCELADA' THEN 'La solicitud está cancelada.'
                     WHEN S."Estado" = 'RECHAZADA' THEN 'Todas las personas fueron rechazadas. Use «Reutilizar» para crear una solicitud nueva.'
                     WHEN S."Estado" = 'VENCIDA' THEN 'La solicitud venció sin decisión. Use «Reutilizar» con una fecha nueva.'
                     WHEN COALESCE("ERP_CAF_FN_FRANJA_FIN"(S."ID_Solicitud"), CAST(S."Fecha_Hora_Prevista" AS DATE)) < CURRENT_DATE THEN 'La fecha de la visita ya pasó. Use «Reutilizar».'
                     WHEN COALESCE(PC.mov, 0) > 0 THEN 'Ya ingresó una persona: los datos de la visita no se cambian. Puede modificar el personal.'
                END AS VARCHAR),
           -- Agregar, retirar o corregir personas
           CAST(CASE WHEN S."Estado" IN ('CANCELADA','VENCIDA') OR COALESCE("ERP_CAF_FN_FRANJA_FIN"(S."ID_Solicitud"), CAST(S."Fecha_Hora_Prevista" AS DATE)) < CURRENT_DATE THEN 'N' ELSE 'Y' END AS CHAR(1)),
           CAST(CASE WHEN S."Estado" = 'CANCELADA' THEN 'La solicitud está cancelada.'
                     WHEN S."Estado" = 'VENCIDA' THEN 'La solicitud venció sin decisión. Use «Reutilizar» con una fecha nueva.'
                     WHEN COALESCE("ERP_CAF_FN_FRANJA_FIN"(S."ID_Solicitud"), CAST(S."Fecha_Hora_Prevista" AS DATE)) < CURRENT_DATE THEN 'La fecha de la visita ya pasó.'
                END AS VARCHAR),
           -- Cancelar la solicitud
           CAST(CASE WHEN S."Estado" IN ('CANCELADA','VENCIDA') OR COALESCE("ERP_CAF_FN_FRANJA_FIN"(S."ID_Solicitud"), CAST(S."Fecha_Hora_Prevista" AS DATE)) < CURRENT_DATE
                          OR COALESCE(PC.mov, 0) > 0 THEN 'N' ELSE 'Y' END AS CHAR(1)),
           CAST(CASE WHEN S."Estado" = 'CANCELADA' THEN 'La solicitud ya está cancelada.'
                     WHEN S."Estado" = 'VENCIDA' THEN 'La solicitud venció sin decisión. Use «Reutilizar» con una fecha nueva.'
                     WHEN COALESCE("ERP_CAF_FN_FRANJA_FIN"(S."ID_Solicitud"), CAST(S."Fecha_Hora_Prevista" AS DATE)) < CURRENT_DATE THEN 'La fecha de la visita ya pasó.'
                     WHEN COALESCE(PC.mov, 0) > 0 THEN 'Ya ingresó una persona: no se puede cancelar. Retire a quienes faltan.'
                END AS VARCHAR),
           -- D-251: días de atraso de una solicitud vencida y días de una franja en curso que sigue sin aprobar
           CASE WHEN S."Estado" = 'VENCIDA' THEN "ERP_CAF_FN_SOLICITUD_DIAS_ATRASO"(S."ID_Solicitud") ELSE 0 END,
           "ERP_CAF_FN_SOLICITUD_FRANJA_SIN_APROBAR"(S."ID_Solicitud")
      FROM "CAF_Solicitud" S
      LEFT JOIN PC ON PC.id_sol = S."ID_Solicitud"
     WHERE S."Eliminado" = 'N' AND ("HV_ID_Solicitud" IS NULL OR S."ID_Solicitud" = "HV_ID_Solicitud");
END;
$$;

-- Name: ERP_CAF_SOLICITUD_MIS_LISTAR(bigint, bigint, character varying, character varying, date, date, integer, integer); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_MIS_LISTAR"("HV_UsuarioID" bigint, "HV_ID_Catalogo_Sede" bigint DEFAULT NULL::bigint, "HV_Texto" character varying DEFAULT NULL::character varying, "HV_Estado" character varying DEFAULT NULL::character varying, "HV_Fecha_Desde" date DEFAULT NULL::date, "HV_Fecha_Hasta" date DEFAULT NULL::date, "HV_Pagina" integer DEFAULT 1, "HV_Tamano" integer DEFAULT 0) RETURNS TABLE("ID_Solicitud" bigint, "Codigo" character varying, "ID_Catalogo_Sede" bigint, "Sede" character varying, "ID_Catalogo_Tipo_Acceso" bigint, "Tipo_Acceso" character varying, "Fecha_Hora_Prevista" timestamp without time zone, "Empresa_Visitante" character varying, "Estado" character varying, "Avance" character varying, "Total_Personas" integer, "Autorizadas" integer, "Observadas" integer, "Pendientes" integer, "Rechazadas" integer, "Retiradas" integer, "Responsable_Nombre" character varying, "Codigo_Origen" character varying, "Fecha_Envio" timestamp without time zone, "CreateDate" timestamp without time zone, "Puede_Editar_Datos" character, "Motivo_No_Editar_Datos" character varying, "Puede_Modificar_Personal" character, "Motivo_No_Modificar_Personal" character varying, "Puede_Cancelar" character, "Motivo_No_Cancelar" character varying, "Puede_Reutilizar" character, "Tipo_Acceso_Codigo" character varying, "Personas_Resumen" character varying, "Dias_Atraso" integer, "Franja_Sin_Aprobar" integer, "Correo_Estado" character varying, "Dias_Fechas" character varying, "Total_Filas" bigint)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE
    lv_pag  INT := GREATEST(COALESCE("HV_Pagina", 1), 1);
    lv_tam  INT := GREATEST(COALESCE("HV_Tamano", 0), 0);
    lv_txt VARCHAR(300) := "ERP_CAF_FN_NORMALIZAR"(TRIM(COALESCE("HV_Texto", '')));
BEGIN
    -- V1.3 2026-11-27: + Dias_Fechas (fechas de los días separadas por coma si hay más de uno; nulo si es uno solo)
    -- V1.2 2026-11-19 (D-251): + Dias_Atraso y Franja_Sin_Aprobar
    -- V1.1 2026-11-11 (D-233): + Tipo_Acceso_Codigo, Empresa_Destino_Codigo (etiquetas) y Personas_Resumen (personas con su documento)
    -- V1.0 2026-10-17
    -- D-296: primero se eligen (y se numeran) las solicitudes que pasan el filtro; los indicadores y el resto
    -- se calculan solo para la página pedida. HV_Tamano = 0 devuelve todas. Total_Filas = cuántas pasan el filtro.
    RETURN QUERY
    WITH C AS (
        SELECT S."ID_Solicitud" AS id_sol, CAST(ROW_NUMBER() OVER (ORDER BY S."CreateDate" DESC, S."ID_Solicitud" DESC) AS BIGINT) AS rn,
               CAST(COUNT(*) OVER () AS BIGINT) AS total
          FROM "CAF_Solicitud" S
     WHERE S."Eliminado" = 'N' AND S."ID_Usuario_Solicitante" = "HV_UsuarioID"
         AND "ERP_CAF_FN_ES_SOLICITANTE"("HV_UsuarioID", S."ID_Catalogo_Sede") = 'Y'
         AND ("HV_ID_Catalogo_Sede" IS NULL OR S."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede")
         AND ("HV_Estado" IS NULL OR LENGTH(TRIM("HV_Estado")) = 0 OR S."Estado" = UPPER(TRIM("HV_Estado")))
         AND ("HV_Fecha_Desde" IS NULL OR CAST(S."Fecha_Hora_Prevista" AS DATE) >= "HV_Fecha_Desde")
         AND ("HV_Fecha_Hasta" IS NULL OR CAST(S."Fecha_Hora_Prevista" AS DATE) <= "HV_Fecha_Hasta")
         AND (LENGTH(lv_txt) = 0
              OR "ERP_CAF_FN_NORMALIZAR"(S."Codigo") LIKE '%' || lv_txt || '%'
              OR "ERP_CAF_FN_NORMALIZAR"(S."Empresa_Visitante") LIKE '%' || lv_txt || '%'
              OR EXISTS (SELECT 1 FROM "CAF_Solicitud_Persona" P
                           JOIN "CAF_Persona_Externa" PE ON PE."ID_Persona_Externa" = P."ID_Persona_Externa"
                          WHERE P."ID_Solicitud" = S."ID_Solicitud" AND P."Eliminado" = 'N'
                            AND ("ERP_CAF_FN_NORMALIZAR"(PE."Apellido_Paterno" || ' ' || COALESCE(PE."Apellido_Materno", '') || ' ' || PE."Nombres") LIKE '%' || lv_txt || '%'
                                 OR LOWER(PE."Numero_Documento") LIKE '%' || lv_txt || '%')))
  
    )
    SELECT S."ID_Solicitud", S."Codigo", S."ID_Catalogo_Sede", SE."Descripcion",
           S."ID_Catalogo_Tipo_Acceso", TA."Descripcion", S."Fecha_Hora_Prevista",
           S."Empresa_Visitante", S."Estado", I."Avance",
           I."Total_Personas", I."Autorizadas", I."Observadas", I."Pendientes", I."Rechazadas", I."Retiradas",
           CAST(R."Apellido_Paterno" || COALESCE(' ' || R."Apellido_Materno", '') || ', ' || R."Nombres" AS VARCHAR),
           O."Codigo", S."Fecha_Envio", S."CreateDate",
           I."Editar_Datos", I."Motivo_Editar_Datos", I."Modificar_Personal", I."Motivo_Modificar_Personal",
           I."Cancelar", I."Motivo_Cancelar", CAST('Y' AS CHAR(1)),
           CAST(TA."Codigo" AS VARCHAR), "ERP_CAF_FN_PERSONAS_RESUMEN"(S."ID_Solicitud"),
           I."Dias_Atraso", I."Franja_Sin_Aprobar", "ERP_CAF_FN_SOLICITUD_CORREO_ESTADO"(S."ID_Solicitud"),
           CAST(CASE WHEN (SELECT COUNT(*) FROM "CAF_Solicitud_Dia" DD WHERE DD."ID_Solicitud" = S."ID_Solicitud" AND DD."Eliminado" = 'N') > 1
                     THEN (SELECT STRING_AGG(TO_CHAR(DD."Fecha", 'YYYY-MM-DD'), ',' ORDER BY DD."Fecha") FROM "CAF_Solicitud_Dia" DD WHERE DD."ID_Solicitud" = S."ID_Solicitud" AND DD."Eliminado" = 'N') END AS VARCHAR),
           C.total
      FROM C
      JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = C.id_sol
      CROSS JOIN LATERAL "ERP_CAF_SOLICITUD_INDICADORES"(S."ID_Solicitud") I   -- D-294: solo para las que pasan el filtro
      LEFT JOIN "CAF_GOVERNANCE"."Catalogo_Sede" SE ON SE."ID_Catalogo_Sede" = S."ID_Catalogo_Sede"
      LEFT JOIN "Catalogo_Tipo_Acceso" TA ON TA."ID_Catalogo_Tipo_Acceso" = S."ID_Catalogo_Tipo_Acceso"
      LEFT JOIN "CAF_GOVERNANCE"."Personal" R ON R."ID_Personal" = S."ID_Personal_Responsable"
      LEFT JOIN "CAF_Solicitud" O ON O."ID_Solicitud" = S."ID_Solicitud_Origen"
     WHERE lv_tam = 0 OR (C.rn > (lv_pag - 1) * lv_tam AND C.rn <= lv_pag * lv_tam)
     ORDER BY C.rn;
END;
$$;

-- Name: ERP_CAF_SOLICITUD_PASOS_DECIDIBLES(bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_PASOS_DECIDIBLES"("HV_ID_Usuario" bigint, "HV_ID_Solicitud" bigint DEFAULT NULL::bigint) RETURNS TABLE("ID_Solicitud" bigint, "ID_Solicitud_Persona" bigint, "ID_Tipo_Acceso_Paso_Aprobacion" bigint, "Paso_Codigo" character varying, "Paso_Descripcion" character varying, "Paso_Orden" bigint, "Paso_Alcance" character varying)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-17
    RETURN QUERY
    SELECT S."ID_Solicitud", P."ID_Solicitud_Persona", PA."ID_Tipo_Acceso_Paso_Aprobacion",
           PA."Codigo", PA."Descripcion", PA."Orden", PA."Alcance"
      FROM "CAF_Solicitud" S
      JOIN "CAF_Solicitud_Persona" P
        ON P."ID_Solicitud" = S."ID_Solicitud" AND P."Eliminado" = 'N' AND P."Aprobacion" = 'PENDIENTE' AND P."Estado" = 'ESPERADA'
      JOIN "Tipo_Acceso_Paso_Aprobacion" PA
        ON PA."ID_Catalogo_Tipo_Acceso" = S."ID_Catalogo_Tipo_Acceso" AND PA."Eliminado" = 'N' AND PA."Activo" = 'Y'
       AND PA."Obligatorio" = 'Y' AND PA."ID_Rol" IS NOT NULL
     WHERE S."Eliminado" = 'N' AND S."Estado" NOT IN ('CANCELADA','VENCIDA')
       AND "ERP_CAF_FN_SOLICITUD_FUERA_DE_PLAZO"(S."ID_Solicitud") = 'N'   -- D-251: dentro de plazo (la franja en curso sigue decidible)
       AND ("HV_ID_Solicitud" IS NULL OR S."ID_Solicitud" = "HV_ID_Solicitud")
       AND "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_ID_Usuario", 'LIC_CAF_SOLICITUD_APROBAR', S."ID_Catalogo_Sede") = 'Y'
       AND "ERP_CAF_FN_USUARIO_TIENE_ROL"("HV_ID_Usuario", PA."ID_Rol", S."ID_Catalogo_Sede") = 'Y'
       AND NOT EXISTS (SELECT 1 FROM "CAF_Solicitud_Decision" D
                        WHERE D."ID_Solicitud_Persona" = P."ID_Solicitud_Persona"
                          AND D."ID_Tipo_Acceso_Paso_Aprobacion" = PA."ID_Tipo_Acceso_Paso_Aprobacion"
                          AND D."Vigente" = 'Y' AND D."Eliminado" = 'N')
       AND NOT EXISTS (SELECT 1 FROM "Tipo_Acceso_Paso_Aprobacion" L
                        WHERE L."ID_Catalogo_Tipo_Acceso" = S."ID_Catalogo_Tipo_Acceso" AND L."Eliminado" = 'N' AND L."Activo" = 'Y'
                          AND L."Obligatorio" = 'Y' AND L."Orden" < PA."Orden"
                          AND NOT EXISTS (SELECT 1 FROM "CAF_Solicitud_Decision" D2
                                           WHERE D2."ID_Solicitud_Persona" = P."ID_Solicitud_Persona"
                                             AND D2."ID_Tipo_Acceso_Paso_Aprobacion" = L."ID_Tipo_Acceso_Paso_Aprobacion"
                                             AND D2."Vigente" = 'Y' AND D2."Eliminado" = 'N' AND D2."Decision" = 'APROBADA'));
END;
$$;

-- Name: ERP_CAF_SOLICITUD_PASOS_LISTAR(bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_PASOS_LISTAR"("HV_UsuarioID" bigint, "HV_ID_Solicitud" bigint) RETURNS TABLE("ID_Solicitud_Persona" bigint, "Persona_Nombre" character varying, "ID_Tipo_Acceso_Paso_Aprobacion" bigint, "Paso_Orden" bigint, "Paso_Codigo" character varying, "Paso_Descripcion" character varying, "Paso_Alcance" character varying, "Obligatorio" character, "Rol_Aprobador" character varying, "Decision" character varying, "Mensaje" character varying, "Decidio_Nombre" character varying, "Fecha_Decision" timestamp without time zone, "Es_Mi_Turno" character)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-17
    IF "ERP_CAF_FN_SOLICITUD_VISIBLE"("HV_UsuarioID", "HV_ID_Solicitud") <> 'Y' THEN RETURN; END IF;
    RETURN QUERY
    SELECT P."ID_Solicitud_Persona",
           CAST(PE."Apellido_Paterno" || COALESCE(' ' || PE."Apellido_Materno", '') || ', ' || PE."Nombres" AS VARCHAR),
           PA."ID_Tipo_Acceso_Paso_Aprobacion", PA."Orden", PA."Codigo", PA."Descripcion", PA."Alcance", PA."Obligatorio",
           L."Descripcion",
           CAST(COALESCE(D."Decision", 'PENDIENTE') AS VARCHAR), D."Mensaje",
           CAST(CASE WHEN D."ID_Solicitud_Decision" IS NULL THEN NULL
                     WHEN D."UsuarioID" = 0 THEN 'Sistema'
                     ELSE UD."Apellido_Paterno" || COALESCE(' ' || UD."Apellido_Materno", '') || ', ' || UD."Nombres" END AS VARCHAR),
           D."Fecha_Decision",
           CAST(CASE WHEN EXISTS (SELECT 1 FROM "ERP_CAF_SOLICITUD_PASOS_DECIDIBLES"("HV_UsuarioID", "HV_ID_Solicitud") X
                                   WHERE X."ID_Solicitud_Persona" = P."ID_Solicitud_Persona"
                                     AND X."ID_Tipo_Acceso_Paso_Aprobacion" = PA."ID_Tipo_Acceso_Paso_Aprobacion")
                     THEN 'Y' ELSE 'N' END AS CHAR(1))
      FROM "CAF_Solicitud" S
      JOIN "CAF_Solicitud_Persona" P ON P."ID_Solicitud" = S."ID_Solicitud" AND P."Eliminado" = 'N' AND P."Aprobacion" <> 'RETIRADA'
      JOIN "CAF_Persona_Externa" PE ON PE."ID_Persona_Externa" = P."ID_Persona_Externa"
      JOIN "Tipo_Acceso_Paso_Aprobacion" PA ON PA."ID_Catalogo_Tipo_Acceso" = S."ID_Catalogo_Tipo_Acceso" AND PA."Eliminado" = 'N' AND PA."Activo" = 'Y'
      LEFT JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" L ON L."ID_Rol" = PA."ID_Rol"
      LEFT JOIN "CAF_Solicitud_Decision" D ON D."ID_Solicitud_Persona" = P."ID_Solicitud_Persona"
                 AND D."ID_Tipo_Acceso_Paso_Aprobacion" = PA."ID_Tipo_Acceso_Paso_Aprobacion" AND D."Vigente" = 'Y' AND D."Eliminado" = 'N'
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" UD ON UD."UsuarioID" = D."UsuarioID"
     WHERE S."ID_Solicitud" = "HV_ID_Solicitud" AND S."Eliminado" = 'N'
     ORDER BY P."ID_Solicitud_Persona", PA."Orden", PA."ID_Tipo_Acceso_Paso_Aprobacion";
END;
$$;

-- Name: ERP_CAF_SOLICITUD_PERSONAS_LISTAR(bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_PERSONAS_LISTAR"("HV_UsuarioID" bigint, "HV_ID_Solicitud" bigint) RETURNS TABLE("ID_Solicitud_Persona" bigint, "ID_Persona_Externa" bigint, "ID_Tipo_Documento" bigint, "Tipo_Documento" character varying, "Numero_Documento" character varying, "Apellido_Paterno" character varying, "Apellido_Materno" character varying, "Nombres" character varying, "Nombre_Completo" character varying, "Aprobacion" character varying, "Aprobacion_Mensaje" character varying, "Aprobado_Por_Nombre" character varying, "Fecha_Aprobacion" timestamp without time zone, "Origen" character varying, "Estado" character varying, "Acceso_Restringido" character, "Trae_Equipos" character, "Trae_Herramientas" character, "Fecha_Hora_Ingreso" timestamp without time zone, "Fecha_Hora_Salida" timestamp without time zone, "Puede_Retirar" character, "Puede_Corregir" character, "Puede_Reactivar" character, "Puede_Decidir" character, "Pasos_Mis_Decidir" character varying, "ID_Tipo_Acceso_Subtipo" bigint, "Subtipo" character varying)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE
    lv_owner CHAR(1) := 'N';
BEGIN
    -- V1.1 2026-11-12 (D-234: + ID_Tipo_Acceso_Subtipo y Subtipo, el rol de la persona) · V1.0 2026-10-17
    IF "ERP_CAF_FN_SOLICITUD_VISIBLE"("HV_UsuarioID", "HV_ID_Solicitud") <> 'Y' THEN RETURN; END IF;
    SELECT CASE WHEN S."ID_Usuario_Solicitante" = "HV_UsuarioID"
                 AND "ERP_CAF_FN_ES_SOLICITANTE"("HV_UsuarioID", S."ID_Catalogo_Sede") = 'Y'
                THEN 'Y' ELSE 'N' END
      INTO lv_owner FROM "CAF_Solicitud" S WHERE S."ID_Solicitud" = "HV_ID_Solicitud";

    RETURN QUERY
    SELECT P."ID_Solicitud_Persona", P."ID_Persona_Externa", PE."ID_Tipo_Documento",
           "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_ETIQUETA_DOCUMENTO"(TD."ID_Tipo_Documento"), PE."Numero_Documento",
           PE."Apellido_Paterno", PE."Apellido_Materno", PE."Nombres",
           CAST(PE."Apellido_Paterno" || COALESCE(' ' || PE."Apellido_Materno", '') || ', ' || PE."Nombres" AS VARCHAR),
           P."Aprobacion", P."Aprobacion_Mensaje",
           CAST(CASE WHEN P."ID_Usuario_Aprobacion" IS NULL THEN NULL
                     WHEN P."ID_Usuario_Aprobacion" = 0 THEN 'Sistema'
                     ELSE UA."Apellido_Paterno" || COALESCE(' ' || UA."Apellido_Materno", '') || ', ' || UA."Nombres" END AS VARCHAR),
           P."Fecha_Aprobacion",
           P."Origen", P."Estado", P."Acceso_Restringido", P."Trae_Equipos", P."Trae_Herramientas",
           P."Fecha_Hora_Ingreso", P."Fecha_Hora_Salida",
           CAST(CASE WHEN lv_owner = 'Y' AND I."Modificar_Personal" = 'Y' AND P."Estado" = 'ESPERADA'
                          AND P."Aprobacion" NOT IN ('RETIRADA','RECHAZADA') AND I."Total_Personas" > 1
                     THEN 'Y' ELSE 'N' END AS CHAR(1)),
           CAST(CASE WHEN lv_owner = 'Y' AND I."Modificar_Personal" = 'Y' AND P."Estado" = 'ESPERADA'
                          AND P."Aprobacion" IN ('PENDIENTE','OBSERVADA')
                     THEN 'Y' ELSE 'N' END AS CHAR(1)),
           CAST(CASE WHEN lv_owner = 'Y' AND I."Modificar_Personal" = 'Y' AND P."Aprobacion" = 'RETIRADA'
                     THEN 'Y' ELSE 'N' END AS CHAR(1)),
           CAST(CASE WHEN EXISTS (SELECT 1 FROM "ERP_CAF_SOLICITUD_PASOS_DECIDIBLES"("HV_UsuarioID", "HV_ID_Solicitud") X
                                   WHERE X."ID_Solicitud_Persona" = P."ID_Solicitud_Persona")
                     THEN 'Y' ELSE 'N' END AS CHAR(1)),
           CAST((SELECT STRING_AGG(CAST(X."ID_Tipo_Acceso_Paso_Aprobacion" AS VARCHAR), ',' ORDER BY X."Paso_Orden", X."ID_Tipo_Acceso_Paso_Aprobacion")
                   FROM "ERP_CAF_SOLICITUD_PASOS_DECIDIBLES"("HV_UsuarioID", "HV_ID_Solicitud") X
                  WHERE X."ID_Solicitud_Persona" = P."ID_Solicitud_Persona") AS VARCHAR),
           P."ID_Tipo_Acceso_Subtipo", CAST(SB."Descripcion" AS VARCHAR)
      FROM "CAF_Solicitud_Persona" P
      JOIN "ERP_CAF_SOLICITUD_INDICADORES"("HV_ID_Solicitud") I ON I."ID_Solicitud" = P."ID_Solicitud"
      LEFT JOIN "Tipo_Acceso_Subtipo" SB ON SB."ID_Tipo_Acceso_Subtipo" = P."ID_Tipo_Acceso_Subtipo"
      JOIN "CAF_Persona_Externa" PE ON PE."ID_Persona_Externa" = P."ID_Persona_Externa"
      LEFT JOIN "CAF_GOVERNANCE"."Catalogo_Tipo_Documento" TD ON TD."ID_Tipo_Documento" = PE."ID_Tipo_Documento"
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" UA ON UA."UsuarioID" = P."ID_Usuario_Aprobacion"
     WHERE P."ID_Solicitud" = "HV_ID_Solicitud" AND P."Eliminado" = 'N'
     ORDER BY P."ID_Solicitud_Persona";
END;
$$;

-- Name: ERP_CAF_SOLICITUD_PERSONA_AGREGAR(bigint, bigint, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_PERSONA_AGREGAR"(IN "HV_ID_Solicitud" bigint, IN "HV_ID_Persona_Externa" bigint, IN "HV_UsuarioID" bigint, INOUT "HV_ID_Solicitud_Persona_Result" bigint DEFAULT NULL::bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_n      INT := 0;
    lv_sede   BIGINT;
    lv_owner  BIGINT;
    lv_estado VARCHAR(20);
    lv_fecha  TIMESTAMP;
    lv_codsol VARCHAR(20);
    lv_sp     BIGINT;
    lv_apr    VARCHAR(20);
    lv_apr2   VARCHAR(20);
    lv_nom    VARCHAR(400);
    lv_c      INT;
    lv_m      VARCHAR(250);
    lv_est2   VARCHAR(20);
    lv_dest   VARCHAR(2000);
BEGIN
    -- V1.0 2026-10-16
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_PERSONA_AGREGAR';
    "HV_ID_Solicitud_Persona_Result" := 0;
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        -- Serializa por solicitud: si dos personas deciden a la vez, la segunda espera y ve lo ya registrado
        UPDATE "CAF_Solicitud" SET "UpdateDate" = "UpdateDate" WHERE "ID_Solicitud" = "HV_ID_Solicitud";
        SELECT COUNT(*), MAX("ID_Catalogo_Sede"), MAX("ID_Usuario_Solicitante"), MAX("Estado"), MAX("Fecha_Hora_Prevista"), MAX("Codigo")
          INTO lv_n, lv_sede, lv_owner, lv_estado, lv_fecha, lv_codsol
          FROM "CAF_Solicitud" WHERE "ID_Solicitud" = "HV_ID_Solicitud" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'La solicitud no existe.'; RETURN;
        END IF;
        IF lv_owner <> "HV_UsuarioID" OR "ERP_CAF_FN_ES_SOLICITANTE"("HV_UsuarioID", lv_sede) <> 'Y' THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'La solicitud no es suya o no tiene permiso para modificarla.'; RETURN;
        END IF;
        IF lv_estado = 'VENCIDA' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La solicitud está vencida: nadie la decidió a tiempo. El solicitante debe usar «Reutilizar» con una fecha nueva.'; RETURN;
        END IF;
        IF lv_estado = 'CANCELADA' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La solicitud está cancelada.'; RETURN;
        END IF;
        IF COALESCE("ERP_CAF_FN_FRANJA_FIN"("HV_ID_Solicitud"), CAST(lv_fecha AS DATE)) < CURRENT_DATE THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La fecha de la visita ya pasó.'; RETURN;
        END IF;

        SELECT COUNT(*), MAX("Apellido_Paterno" || COALESCE(' ' || "Apellido_Materno", '') || ', ' || "Nombres")
          INTO lv_n, lv_nom FROM "CAF_Persona_Externa"
         WHERE "ID_Persona_Externa" = "HV_ID_Persona_Externa" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La persona no está registrada.'; RETURN;
        END IF;

        SELECT COUNT(*), MAX("ID_Solicitud_Persona"), MAX("Aprobacion") INTO lv_n, lv_sp, lv_apr
          FROM "CAF_Solicitud_Persona"
         WHERE "ID_Solicitud" = "HV_ID_Solicitud" AND "ID_Persona_Externa" = "HV_ID_Persona_Externa" AND "Eliminado" = 'N';

        IF lv_n > 0 AND lv_apr <> 'RETIRADA' THEN
            "HV_Codigo_Resp" := 101;
            "HV_Mensaje" := CASE WHEN lv_apr = 'RECHAZADA' THEN 'Esa persona figura en la solicitud como rechazada.'
                                 ELSE 'Esa persona ya está en la solicitud.' END;
            RETURN;
        END IF;

        IF lv_n > 0 THEN
            -- Vuelve a agregarse a quien se había retirado: se reactiva la misma fila
            UPDATE "CAF_Solicitud_Persona"
               SET "Aprobacion" = 'PENDIENTE', "Aprobacion_Mensaje" = NULL, "ID_Usuario_Aprobacion" = NULL, "Fecha_Aprobacion" = NULL,
                   "Origen" = 'AGREGADA', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
             WHERE "ID_Solicitud_Persona" = lv_sp;
        ELSE
            INSERT INTO "CAF_Solicitud_Persona" ("ID_Solicitud","ID_Persona_Externa","Aprobacion","Origen","UsuarioID_Create")
            VALUES ("HV_ID_Solicitud", "HV_ID_Persona_Externa", 'PENDIENTE', 'AGREGADA', "HV_UsuarioID")
            RETURNING "ID_Solicitud_Persona" INTO lv_sp;
        END IF;

        CALL "ERP_CAF_SOLICITUD_HEREDAR_PASOS"("HV_ID_Solicitud", lv_sp, "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'heredar: %', lv_m; END IF;
        CALL "ERP_CAF_SOLICITUD_RECALCULAR"("HV_ID_Solicitud", "HV_UsuarioID", lv_est2, lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'recalcular: %', lv_m; END IF;
        CALL "ERP_CAF_EVENTO_REGISTRAR"('SOLICITUD_PERSONA', lv_sp, "HV_ID_Solicitud", 'AGREGAR',
             lv_nom || CASE WHEN lv_n > 0 THEN ' (volvió a agregarse)' ELSE '' END, "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'evento: %', lv_m; END IF;

        SELECT "Aprobacion" INTO lv_apr2 FROM "CAF_Solicitud_Persona" WHERE "ID_Solicitud_Persona" = lv_sp;
        IF lv_apr2 = 'PENDIENTE' THEN
            CALL "ERP_CAF_SOLICITUD_DESTINATARIOS"("HV_ID_Solicitud", 'PASO_PENDIENTE', lv_sp, lv_dest, lv_c, lv_m);
            CALL "ERP_CAF_CORREO_ENCOLAR"('PERSONA_POR_APROBAR', "HV_ID_Solicitud", lv_dest, NULL,
                 'Persona por aprobar en ' || lv_codsol,
                 'Se agregó a ' || lv_nom || ' a la solicitud y espera su decisión.', "HV_UsuarioID", lv_c, lv_m);
        END IF;

        "HV_ID_Solicitud_Persona_Result" := lv_sp;
        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Persona agregada a la solicitud.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_PERSONA_AGREGAR';
        "HV_ID_Solicitud_Persona_Result" := 0;
    END;
END;
$$;

-- Name: ERP_CAF_SOLICITUD_PERSONA_AGREGAR_EMERGENCIA(bigint, bigint, character varying, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_PERSONA_AGREGAR_EMERGENCIA"(IN "HV_ID_Solicitud" bigint, IN "HV_ID_Persona_Externa" bigint, IN "HV_Sustento" character varying, IN "HV_UsuarioID" bigint, INOUT "HV_ID_Solicitud_Persona_Result" bigint DEFAULT NULL::bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_n      INT := 0;
    lv_sede   BIGINT;
    lv_tipo   BIGINT;
    lv_estado VARCHAR(20);
    lv_fecha  TIMESTAMP;
    lv_codsol VARCHAR(20);
    lv_sp     BIGINT;
    lv_apr    VARCHAR(20);
    lv_apr2   VARCHAR(20);
    lv_nom    VARCHAR(400);
    lv_quien  VARCHAR(400);
    lv_sus    VARCHAR(2000);
    lv_c      INT;
    lv_m      VARCHAR(250);
    lv_est2   VARCHAR(20);
    lv_dest   VARCHAR(2000);
    lv_dest2  VARCHAR(2000);
BEGIN
    -- V2.0 mudanza (solo personas)
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_PERSONA_AGREGAR_EMERGENCIA';
    "HV_ID_Solicitud_Persona_Result" := 0;
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        lv_sus := TRIM(COALESCE("HV_Sustento", ''));
        IF LENGTH(lv_sus) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Escriba el sustento de la corrección de emergencia.'; RETURN;
        END IF;
        IF LENGTH(lv_sus) > 300 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El sustento no puede pasar de 300 caracteres.'; RETURN;
        END IF;
        -- Serializa por solicitud: si dos personas deciden a la vez, la segunda espera y ve lo ya registrado
        UPDATE "CAF_Solicitud" SET "UpdateDate" = "UpdateDate" WHERE "ID_Solicitud" = "HV_ID_Solicitud";
        SELECT COUNT(*), MAX("ID_Catalogo_Sede"), MAX("ID_Catalogo_Tipo_Acceso"), MAX("Estado"), MAX("Fecha_Hora_Prevista"), MAX("Codigo")
          INTO lv_n, lv_sede, lv_tipo, lv_estado, lv_fecha, lv_codsol
          FROM "CAF_Solicitud" WHERE "ID_Solicitud" = "HV_ID_Solicitud" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'La solicitud no existe.'; RETURN;
        END IF;
        IF "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_SOLICITUD_APROBAR', lv_sede) <> 'Y' THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'No tiene permiso para aprobar en esta sede.'; RETURN;
        END IF;
        SELECT COUNT(*) INTO lv_n FROM "Tipo_Acceso_Paso_Aprobacion" S
         WHERE S."ID_Catalogo_Tipo_Acceso" = lv_tipo AND S."Eliminado" = 'N' AND S."Activo" = 'Y' AND S."Obligatorio" = 'Y'
           AND "ERP_CAF_FN_USUARIO_TIENE_ROL"("HV_UsuarioID", S."ID_Rol", lv_sede) = 'Y';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Su rol no decide ningún paso de este tipo de acceso.'; RETURN;
        END IF;
        IF lv_estado = 'VENCIDA' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La solicitud está vencida: nadie la decidió a tiempo. El solicitante debe usar «Reutilizar» con una fecha nueva.'; RETURN;
        END IF;
        IF lv_estado = 'CANCELADA' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La solicitud está cancelada.'; RETURN;
        END IF;
        IF lv_estado NOT IN ('APROBADA', 'APROBADA_PARCIAL') THEN
            "HV_Codigo_Resp" := 409;
            "HV_Mensaje" := 'La corrección de emergencia solo aplica a una solicitud ya aprobada. Mientras esté por decidir, apruebe u observe a las personas desde la revisión.';
            RETURN;
        END IF;
        IF COALESCE("ERP_CAF_FN_FRANJA_FIN"("HV_ID_Solicitud"), CAST(lv_fecha AS DATE)) < CURRENT_DATE THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La fecha de la visita ya pasó: la solicitud no se modifica.'; RETURN;
        END IF;

        SELECT COUNT(*), MAX("Apellido_Paterno" || COALESCE(' ' || "Apellido_Materno", '') || ', ' || "Nombres")
          INTO lv_n, lv_nom FROM "CAF_Persona_Externa"
         WHERE "ID_Persona_Externa" = "HV_ID_Persona_Externa" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La persona no está registrada.'; RETURN;
        END IF;

        SELECT COUNT(*), MAX("ID_Solicitud_Persona"), MAX("Aprobacion") INTO lv_n, lv_sp, lv_apr
          FROM "CAF_Solicitud_Persona"
         WHERE "ID_Solicitud" = "HV_ID_Solicitud" AND "ID_Persona_Externa" = "HV_ID_Persona_Externa" AND "Eliminado" = 'N';
        IF lv_n > 0 AND lv_apr <> 'RETIRADA' THEN
            "HV_Codigo_Resp" := 101;
            "HV_Mensaje" := CASE WHEN lv_apr = 'RECHAZADA' THEN 'Esa persona figura en la solicitud como rechazada.'
                                 ELSE 'Esa persona ya está en la solicitud.' END;
            RETURN;
        END IF;

        IF lv_n > 0 THEN
            UPDATE "CAF_Solicitud_Persona"
               SET "Aprobacion" = 'PENDIENTE', "Aprobacion_Mensaje" = NULL, "ID_Usuario_Aprobacion" = NULL, "Fecha_Aprobacion" = NULL,
                   "Origen" = 'AGREGADA_COORDINADOR', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
             WHERE "ID_Solicitud_Persona" = lv_sp;
        ELSE
            INSERT INTO "CAF_Solicitud_Persona" ("ID_Solicitud","ID_Persona_Externa","Aprobacion","Origen","UsuarioID_Create")
            VALUES ("HV_ID_Solicitud", "HV_ID_Persona_Externa", 'PENDIENTE', 'AGREGADA_COORDINADOR', "HV_UsuarioID")
            RETURNING "ID_Solicitud_Persona" INTO lv_sp;
        END IF;

        CALL "ERP_CAF_SOLICITUD_HEREDAR_PASOS"("HV_ID_Solicitud", lv_sp, "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'heredar: %', lv_m; END IF;

        -- Aprueba los pasos por persona que le corresponden por rol, sin saltarse el orden
        INSERT INTO "CAF_Solicitud_Decision"
               ("ID_Solicitud_Persona","ID_Tipo_Acceso_Paso_Aprobacion","Decision","Mensaje","UsuarioID","Fecha_Decision","UsuarioID_Create")
        SELECT lv_sp, S."ID_Tipo_Acceso_Paso_Aprobacion", 'APROBADA', 'Agregada por corrección de emergencia',
               "HV_UsuarioID", CURRENT_TIMESTAMP, "HV_UsuarioID"
          FROM "Tipo_Acceso_Paso_Aprobacion" S
         WHERE S."ID_Catalogo_Tipo_Acceso" = lv_tipo AND S."Eliminado" = 'N' AND S."Activo" = 'Y' AND S."Alcance" = 'PERSONA'
           AND "ERP_CAF_FN_USUARIO_TIENE_ROL"("HV_UsuarioID", S."ID_Rol", lv_sede) = 'Y'
           AND NOT EXISTS (SELECT 1 FROM "CAF_Solicitud_Decision" D
                            WHERE D."ID_Solicitud_Persona" = lv_sp AND D."ID_Tipo_Acceso_Paso_Aprobacion" = S."ID_Tipo_Acceso_Paso_Aprobacion"
                              AND D."Vigente" = 'Y' AND D."Eliminado" = 'N')
           AND NOT EXISTS (SELECT 1 FROM "Tipo_Acceso_Paso_Aprobacion" L
                            WHERE L."ID_Catalogo_Tipo_Acceso" = lv_tipo AND L."Eliminado" = 'N' AND L."Activo" = 'Y'
                              AND L."Obligatorio" = 'Y' AND L."Orden" < S."Orden"
                              AND NOT EXISTS (SELECT 1 FROM "CAF_Solicitud_Decision" D2
                                               WHERE D2."ID_Solicitud_Persona" = lv_sp AND D2."ID_Tipo_Acceso_Paso_Aprobacion" = L."ID_Tipo_Acceso_Paso_Aprobacion"
                                                 AND D2."Vigente" = 'Y' AND D2."Eliminado" = 'N' AND D2."Decision" = 'APROBADA')
                              AND NOT (L."Alcance" = 'PERSONA'
                                       AND "ERP_CAF_FN_USUARIO_TIENE_ROL"("HV_UsuarioID", L."ID_Rol", lv_sede) = 'Y'));

        CALL "ERP_CAF_SOLICITUD_RECALCULAR"("HV_ID_Solicitud", "HV_UsuarioID", lv_est2, lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'recalcular: %', lv_m; END IF;
        CALL "ERP_CAF_SOLICITUD_VERSION_GUARDAR"("HV_ID_Solicitud", "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'version: %', lv_m; END IF;
        CALL "ERP_CAF_EVENTO_REGISTRAR"('SOLICITUD_PERSONA', lv_sp, "HV_ID_Solicitud", 'AGREGAR_EMERGENCIA',
             lv_nom || ' · Emergencia: ' || lv_sus, "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'evento: %', lv_m; END IF;

        SELECT "Aprobacion" INTO lv_apr2 FROM "CAF_Solicitud_Persona" WHERE "ID_Solicitud_Persona" = lv_sp;
        SELECT U."Apellido_Paterno" || COALESCE(' ' || U."Apellido_Materno", '') || ', ' || U."Nombres" INTO lv_quien
          FROM "CAF_GOVERNANCE"."Usuario" U WHERE U."UsuarioID" = "HV_UsuarioID";

        -- Para: solicitante y Vigilancia. Copia: aprobadores y correos adicionales de la solicitud.
        CALL "ERP_CAF_SOLICITUD_DESTINATARIOS"("HV_ID_Solicitud", 'SOLICITANTE', NULL, lv_dest, lv_c, lv_m);
        CALL "ERP_CAF_SOLICITUD_DESTINATARIOS"("HV_ID_Solicitud", 'PORTERIA', NULL, lv_dest2, lv_c, lv_m);
        lv_dest := CASE WHEN lv_dest IS NULL THEN lv_dest2 WHEN lv_dest2 IS NULL THEN lv_dest ELSE lv_dest || '; ' || lv_dest2 END;
        CALL "ERP_CAF_CORREO_ENCOLAR"('SOLICITUD_CORRECCION', "HV_ID_Solicitud", lv_dest,
             "ERP_CAF_FN_COPIA_CORREO"("HV_ID_Solicitud", 'N', 'Y', 'N', 'Y'),
             'Corrección de emergencia en ' || lv_codsol || ': se agregó a una persona',
             'CORRECCIÓN DE EMERGENCIA' || CHR(10)
             || 'Se agregó a ' || lv_nom || ' a la solicitud ' || lv_codsol
             || CASE WHEN lv_apr2 = 'APROBADA' THEN ' y queda autorizada para ingresar.' ELSE ' y espera la aprobación de otros aprobadores.' END || CHR(10)
             || 'Sustento: ' || lv_sus || CHR(10)
             || 'Registrado por: ' || COALESCE(lv_quien, 'el Coordinador') || '.',
             "HV_UsuarioID", lv_c, lv_m);
        IF lv_apr2 = 'PENDIENTE' THEN
            CALL "ERP_CAF_SOLICITUD_DESTINATARIOS"("HV_ID_Solicitud", 'PASO_PENDIENTE', lv_sp, lv_dest, lv_c, lv_m);
            CALL "ERP_CAF_CORREO_ENCOLAR"('PERSONA_POR_APROBAR', "HV_ID_Solicitud", lv_dest, NULL,
                 'Persona por aprobar en ' || lv_codsol,
                 lv_nom || ' llegó sin estar en la solicitud y espera su decisión.', "HV_UsuarioID", lv_c, lv_m);
        END IF;

        "HV_ID_Solicitud_Persona_Result" := lv_sp;
        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := CASE WHEN lv_apr2 = 'APROBADA' THEN 'Persona agregada y aprobada (corrección de emergencia).'
                                 ELSE 'Persona agregada; faltan pasos de otros aprobadores.' END;
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_PERSONA_AGREGAR_EMERGENCIA';
        "HV_ID_Solicitud_Persona_Result" := 0;
    END;
END;
$$;

-- Name: ERP_CAF_SOLICITUD_PERSONA_CORREGIR(bigint, bigint, bigint, character, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_PERSONA_CORREGIR"(IN "HV_ID_Solicitud_Persona" bigint, IN "HV_ID_Persona_Externa_Nueva" bigint, IN "HV_UsuarioID" bigint, INOUT "HV_Reenviada_Result" character DEFAULT NULL::bpchar, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_n      INT := 0;
    lv_sol    BIGINT;
    lv_apr    VARCHAR(20);
    lv_ing    VARCHAR(20);
    lv_ext    BIGINT;
    lv_tipo   BIGINT;
    lv_sede   BIGINT;
    lv_owner  BIGINT;
    lv_estado VARCHAR(20);
    lv_fecha  TIMESTAMP;
    lv_codsol VARCHAR(20);
    lv_nom    VARCHAR(400);
    lv_c      INT;
    lv_m      VARCHAR(250);
    lv_est2   VARCHAR(20);
    lv_dest   VARCHAR(2000);
    lv_cambia CHAR(1) := 'N';
BEGIN
    -- V1.0 2026-10-16
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_PERSONA_CORREGIR';
    "HV_Reenviada_Result" := 'N';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        -- Serializa por solicitud (se toma desde la persona): la segunda operación espera y ve lo ya registrado
        SELECT MAX("ID_Solicitud") INTO lv_sol FROM "CAF_Solicitud_Persona"
         WHERE "ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND "Eliminado" = 'N';
        UPDATE "CAF_Solicitud" SET "UpdateDate" = "UpdateDate" WHERE "ID_Solicitud" = lv_sol;
        SELECT COUNT(*), MAX("ID_Solicitud"), MAX("Aprobacion"), MAX("Estado"), MAX("ID_Persona_Externa")
          INTO lv_n, lv_sol, lv_apr, lv_ing, lv_ext
          FROM "CAF_Solicitud_Persona" WHERE "ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'La persona no está en la solicitud.'; RETURN;
        END IF;
        SELECT MAX("ID_Catalogo_Sede"), MAX("ID_Catalogo_Tipo_Acceso"), MAX("ID_Usuario_Solicitante"), MAX("Estado"), MAX("Fecha_Hora_Prevista"), MAX("Codigo")
          INTO lv_sede, lv_tipo, lv_owner, lv_estado, lv_fecha, lv_codsol FROM "CAF_Solicitud" WHERE "ID_Solicitud" = lv_sol;
        IF lv_owner <> "HV_UsuarioID" OR "ERP_CAF_FN_ES_SOLICITANTE"("HV_UsuarioID", lv_sede) <> 'Y' THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'La solicitud no es suya o no tiene permiso para modificarla.'; RETURN;
        END IF;
        IF lv_estado = 'VENCIDA' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La solicitud está vencida: nadie la decidió a tiempo. El solicitante debe usar «Reutilizar» con una fecha nueva.'; RETURN;
        END IF;
        IF lv_estado = 'CANCELADA' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La solicitud está cancelada.'; RETURN;
        END IF;
        IF COALESCE("ERP_CAF_FN_FRANJA_FIN"(lv_sol), CAST(lv_fecha AS DATE)) < CURRENT_DATE THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La fecha de la visita ya pasó.'; RETURN;
        END IF;
        IF lv_apr = 'APROBADA' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'Una persona autorizada no se edita: retírela y agregue otra persona.'; RETURN;
        END IF;
        IF lv_apr = 'RECHAZADA' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La persona fue rechazada: está cerrada y no se modifica.'; RETURN;
        END IF;
        IF lv_apr = 'RETIRADA' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La persona está retirada. Vuelva a agregarla primero.'; RETURN;
        END IF;
        IF lv_ing <> 'ESPERADA' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La persona ya tiene movimientos en portería: no se modifica.'; RETURN;
        END IF;

        SELECT COUNT(*), MAX("Apellido_Paterno" || COALESCE(' ' || "Apellido_Materno", '') || ', ' || "Nombres")
          INTO lv_n, lv_nom FROM "CAF_Persona_Externa"
         WHERE "ID_Persona_Externa" = "HV_ID_Persona_Externa_Nueva" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La persona indicada no está registrada.'; RETURN;
        END IF;

        IF "HV_ID_Persona_Externa_Nueva" <> lv_ext THEN
            SELECT COUNT(*) INTO lv_n FROM "CAF_Solicitud_Persona"
             WHERE "ID_Solicitud" = lv_sol AND "ID_Persona_Externa" = "HV_ID_Persona_Externa_Nueva" AND "Eliminado" = 'N';
            IF lv_n > 0 THEN
                "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Esa persona ya figura en la solicitud.'; RETURN;
            END IF;
            lv_cambia := 'Y';
            UPDATE "CAF_Solicitud_Persona"
               SET "ID_Persona_Externa" = "HV_ID_Persona_Externa_Nueva", "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
             WHERE "ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona";
        END IF;

        IF lv_apr = 'OBSERVADA' OR lv_cambia = 'Y' THEN
            -- Se reabren solo los pasos por persona; los de la solicitud se conservan
            UPDATE "CAF_Solicitud_Decision"
               SET "Vigente" = 'N', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
             WHERE "ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND "Vigente" = 'Y' AND "Eliminado" = 'N'
               AND "ID_Tipo_Acceso_Paso_Aprobacion" IN (SELECT S."ID_Tipo_Acceso_Paso_Aprobacion" FROM "Tipo_Acceso_Paso_Aprobacion" S
                                                         WHERE S."ID_Catalogo_Tipo_Acceso" = lv_tipo AND S."Alcance" = 'PERSONA');
            IF lv_apr = 'OBSERVADA' THEN
                UPDATE "CAF_Solicitud_Persona"
                   SET "Origen" = 'REENVIADA', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
                 WHERE "ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona";
                "HV_Reenviada_Result" := 'Y';
            END IF;

            CALL "ERP_CAF_SOLICITUD_RECALCULAR"(lv_sol, "HV_UsuarioID", lv_est2, lv_c, lv_m);
            IF lv_c <> 100 THEN RAISE EXCEPTION 'recalcular: %', lv_m; END IF;
            CALL "ERP_CAF_EVENTO_REGISTRAR"('SOLICITUD_PERSONA', "HV_ID_Solicitud_Persona", lv_sol,
                 CASE WHEN lv_apr = 'OBSERVADA' THEN 'REENVIAR' ELSE 'CORREGIR' END, lv_nom, "HV_UsuarioID", lv_c, lv_m);
            IF lv_c <> 100 THEN RAISE EXCEPTION 'evento: %', lv_m; END IF;

            IF lv_apr = 'OBSERVADA' THEN
                CALL "ERP_CAF_SOLICITUD_DESTINATARIOS"(lv_sol, 'PASO_PENDIENTE', "HV_ID_Solicitud_Persona", lv_dest, lv_c, lv_m);
                CALL "ERP_CAF_CORREO_ENCOLAR"('PERSONA_POR_APROBAR', lv_sol, lv_dest, NULL,
                     'Persona corregida en ' || lv_codsol,
                     lv_nom || ' fue corregida y reenviada en la solicitud.', "HV_UsuarioID", lv_c, lv_m);
            END IF;
        END IF;

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := CASE WHEN lv_apr = 'OBSERVADA' THEN 'Persona corregida y reenviada a aprobación.'
                                 WHEN lv_cambia = 'Y' THEN 'Persona corregida.'
                                 ELSE 'Sin cambios.' END;
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_PERSONA_CORREGIR';
        "HV_Reenviada_Result" := 'N';
    END;
END;
$$;

-- Name: ERP_CAF_SOLICITUD_PERSONA_CORREGIR_EMERGENCIA(bigint, bigint, character varying, character varying, character varying, character varying, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_PERSONA_CORREGIR_EMERGENCIA"(IN "HV_ID_Solicitud_Persona" bigint, IN "HV_ID_Tipo_Documento" bigint, IN "HV_Apellido_Paterno" character varying, IN "HV_Apellido_Materno" character varying, IN "HV_Nombres" character varying, IN "HV_Sustento" character varying, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_n      INT := 0;
    lv_sol    BIGINT;
    lv_apr    VARCHAR(20);
    lv_ing    VARCHAR(20);
    lv_ext    BIGINT;
    lv_tipo   BIGINT;
    lv_sede   BIGINT;
    lv_estado VARCHAR(20);
    lv_fecha  TIMESTAMP;
    lv_codsol VARCHAR(20);
    lv_doc    VARCHAR(20);
    lv_tdoc0  BIGINT;
    lv_ap0    VARCHAR(100);
    lv_am0    VARCHAR(100);
    lv_no0    VARCHAR(200);
    lv_ap     VARCHAR(100);
    lv_am     VARCHAR(100);
    lv_no     VARCHAR(200);
    lv_min    BIGINT;
    lv_max    BIGINT;
    lv_solo   CHAR(1);
    lv_antes  VARCHAR(500);
    lv_desp   VARCHAR(500);
    lv_quien  VARCHAR(400);
    lv_sus    VARCHAR(2000);
    lv_c      INT;
    lv_m      VARCHAR(250);
    lv_dest   VARCHAR(2000);
    lv_dest2  VARCHAR(2000);
BEGIN
    -- V1.0 2026-11-05 (D-215)
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_PERSONA_CORREGIR_EMERGENCIA';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        lv_sus := TRIM(COALESCE("HV_Sustento", ''));
        IF LENGTH(lv_sus) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Escriba el sustento de la corrección de emergencia.'; RETURN;
        END IF;
        IF LENGTH(lv_sus) > 300 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El sustento no puede pasar de 300 caracteres.'; RETURN;
        END IF;
        lv_ap := UPPER(TRIM(COALESCE("HV_Apellido_Paterno", '')));   -- D-286: mayúsculas
        lv_am := NULLIF(UPPER(TRIM(COALESCE("HV_Apellido_Materno", ''))), '');
        lv_no := UPPER(TRIM(COALESCE("HV_Nombres", '')));
        IF LENGTH(lv_ap) = 0 OR LENGTH(lv_no) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Apellido paterno y nombres son obligatorios.'; RETURN;
        END IF;

        SELECT MAX("ID_Solicitud") INTO lv_sol FROM "CAF_Solicitud_Persona"
         WHERE "ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND "Eliminado" = 'N';
        UPDATE "CAF_Solicitud" SET "UpdateDate" = "UpdateDate" WHERE "ID_Solicitud" = lv_sol;
        SELECT COUNT(*), MAX("ID_Solicitud"), MAX("Aprobacion"), MAX("Estado"), MAX("ID_Persona_Externa")
          INTO lv_n, lv_sol, lv_apr, lv_ing, lv_ext
          FROM "CAF_Solicitud_Persona" WHERE "ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'La persona no está en la solicitud.'; RETURN;
        END IF;
        SELECT MAX("ID_Catalogo_Sede"), MAX("ID_Catalogo_Tipo_Acceso"), MAX("Estado"), MAX("Fecha_Hora_Prevista"), MAX("Codigo")
          INTO lv_sede, lv_tipo, lv_estado, lv_fecha, lv_codsol FROM "CAF_Solicitud" WHERE "ID_Solicitud" = lv_sol;
        IF "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_SOLICITUD_APROBAR', lv_sede) <> 'Y' THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'No tiene permiso para aprobar en esta sede.'; RETURN;
        END IF;
        SELECT COUNT(*) INTO lv_n FROM "Tipo_Acceso_Paso_Aprobacion" S
         WHERE S."ID_Catalogo_Tipo_Acceso" = lv_tipo AND S."Eliminado" = 'N' AND S."Activo" = 'Y' AND S."Obligatorio" = 'Y'
           AND "ERP_CAF_FN_USUARIO_TIENE_ROL"("HV_UsuarioID", S."ID_Rol", lv_sede) = 'Y';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Su rol no decide ningún paso de este tipo de acceso.'; RETURN;
        END IF;
        IF lv_estado = 'VENCIDA' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La solicitud está vencida: nadie la decidió a tiempo. El solicitante debe usar «Reutilizar» con una fecha nueva.'; RETURN;
        END IF;
        IF lv_estado = 'CANCELADA' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La solicitud está cancelada.'; RETURN;
        END IF;
        IF lv_estado NOT IN ('APROBADA', 'APROBADA_PARCIAL') THEN
            "HV_Codigo_Resp" := 409;
            "HV_Mensaje" := 'La corrección de emergencia solo aplica a una solicitud ya aprobada.';
            RETURN;
        END IF;
        IF COALESCE("ERP_CAF_FN_FRANJA_FIN"(lv_sol), CAST(lv_fecha AS DATE)) < CURRENT_DATE THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La fecha de la visita ya pasó: la solicitud no se modifica.'; RETURN;
        END IF;
        IF lv_apr <> 'APROBADA' THEN
            "HV_Codigo_Resp" := 409;
            "HV_Mensaje" := 'Solo se corrige por emergencia a una persona autorizada. Las demás se resuelven con la decisión normal.';
            RETURN;
        END IF;
        IF lv_ing <> 'ESPERADA' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La persona ya tiene movimientos en portería: sus datos no se corrigen aquí.'; RETURN;
        END IF;
        SELECT "ID_Tipo_Documento", "Numero_Documento", "Apellido_Paterno", "Apellido_Materno", "Nombres"
          INTO lv_tdoc0, lv_doc, lv_ap0, lv_am0, lv_no0
          FROM "CAF_Persona_Externa" WHERE "ID_Persona_Externa" = lv_ext;

        SELECT MAX(R."Longitud_Min"), MAX(R."Longitud_Max"), MAX(R."Solo_Numeros") INTO lv_min, lv_max, lv_solo
          FROM "CAF_GOVERNANCE"."Catalogo_Tipo_Documento" T
          JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Tipo_Documento_Regla" R ON R."ID_Tipo_Documento" = T."ID_Tipo_Documento"
         WHERE T."ID_Tipo_Documento" = "HV_ID_Tipo_Documento" AND T."Eliminado" = 'N';
        IF lv_min IS NULL THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El tipo de documento no existe o está inactivo.'; RETURN;
        END IF;
        IF LENGTH(lv_doc) NOT BETWEEN lv_min AND lv_max THEN
            "HV_Codigo_Resp" := 400;
            "HV_Mensaje" := 'El número de documento actual no es válido para ese tipo (debe tener entre ' || lv_min || ' y ' || lv_max || ' caracteres).';
            RETURN;
        END IF;
        IF lv_solo = 'Y' AND LTRIM(lv_doc, '0123456789') <> '' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Ese tipo de documento solo admite números y el documento actual tiene letras.'; RETURN;
        END IF;
        SELECT COUNT(*) INTO lv_n FROM "CAF_Persona_Externa"
         WHERE "ID_Tipo_Documento" = "HV_ID_Tipo_Documento" AND "Numero_Documento" = lv_doc
           AND "ID_Persona_Externa" <> lv_ext;
        IF lv_n > 0 THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'Ya existe otra persona con ese tipo y número de documento.'; RETURN;
        END IF;
        IF lv_tdoc0 = "HV_ID_Tipo_Documento" AND lv_ap0 = lv_ap AND COALESCE(lv_am0, '') = COALESCE(lv_am, '') AND lv_no0 = lv_no THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'No hay cambios que guardar.'; RETURN;
        END IF;

        lv_antes := lv_ap0 || COALESCE(' ' || lv_am0, '') || ', ' || lv_no0 || ' (tipo doc. ' || lv_tdoc0 || ')';
        lv_desp  := lv_ap  || COALESCE(' ' || lv_am,  '') || ', ' || lv_no  || ' (tipo doc. ' || "HV_ID_Tipo_Documento" || ')';

        UPDATE "CAF_Persona_Externa"
           SET "ID_Tipo_Documento" = "HV_ID_Tipo_Documento",
               "Apellido_Paterno" = lv_ap, "Apellido_Materno" = lv_am, "Nombres" = lv_no,
               "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Persona_Externa" = lv_ext;

        CALL "ERP_CAF_SOLICITUD_VERSION_GUARDAR"(lv_sol, "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'version: %', lv_m; END IF;
        CALL "ERP_CAF_EVENTO_REGISTRAR"('SOLICITUD_PERSONA', "HV_ID_Solicitud_Persona", lv_sol, 'CORREGIR_EMERGENCIA',
             'Antes: ' || lv_antes || ' · Ahora: ' || lv_desp || ' · Emergencia: ' || lv_sus, "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'evento: %', lv_m; END IF;

        SELECT U."Apellido_Paterno" || COALESCE(' ' || U."Apellido_Materno", '') || ', ' || U."Nombres" INTO lv_quien
          FROM "CAF_GOVERNANCE"."Usuario" U WHERE U."UsuarioID" = "HV_UsuarioID";

        CALL "ERP_CAF_SOLICITUD_DESTINATARIOS"(lv_sol, 'SOLICITANTE', NULL, lv_dest, lv_c, lv_m);
        CALL "ERP_CAF_SOLICITUD_DESTINATARIOS"(lv_sol, 'PORTERIA', NULL, lv_dest2, lv_c, lv_m);
        lv_dest := CASE WHEN lv_dest IS NULL THEN lv_dest2 WHEN lv_dest2 IS NULL THEN lv_dest ELSE lv_dest || '; ' || lv_dest2 END;
        CALL "ERP_CAF_CORREO_ENCOLAR"('SOLICITUD_CORRECCION', lv_sol, lv_dest,
             "ERP_CAF_FN_COPIA_CORREO"(lv_sol, 'N', 'Y', 'N', 'Y'),
             'Corrección de emergencia en ' || lv_codsol || ': se corrigieron los datos de una persona',
             'CORRECCIÓN DE EMERGENCIA' || CHR(10)
             || 'En la solicitud ' || lv_codsol || ' se corrigieron los datos de una persona (el documento ' || lv_doc || ' no cambia).' || CHR(10)
             || 'Antes: ' || lv_antes || CHR(10)
             || 'Ahora: ' || lv_desp || CHR(10)
             || 'Sustento: ' || lv_sus || CHR(10)
             || 'Registrado por: ' || COALESCE(lv_quien, 'el Coordinador') || '.',
             "HV_UsuarioID", lv_c, lv_m);

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Datos de la persona corregidos por emergencia.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_PERSONA_CORREGIR_EMERGENCIA';
    END;
END;
$$;

-- Name: ERP_CAF_SOLICITUD_PERSONA_RETIRAR(bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_PERSONA_RETIRAR"(IN "HV_ID_Solicitud_Persona" bigint, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_n      INT := 0;
    lv_sol    BIGINT;
    lv_apr    VARCHAR(20);
    lv_ing    VARCHAR(20);
    lv_ext    BIGINT;
    lv_sede   BIGINT;
    lv_owner  BIGINT;
    lv_estado VARCHAR(20);
    lv_fecha  TIMESTAMP;
    lv_nom    VARCHAR(400);
    lv_c      INT;
    lv_m      VARCHAR(250);
    lv_est2   VARCHAR(20);
BEGIN
    -- V1.0 2026-10-16
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_PERSONA_RETIRAR';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        -- Serializa por solicitud (se toma desde la persona): la segunda operación espera y ve lo ya registrado
        SELECT MAX("ID_Solicitud") INTO lv_sol FROM "CAF_Solicitud_Persona"
         WHERE "ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND "Eliminado" = 'N';
        UPDATE "CAF_Solicitud" SET "UpdateDate" = "UpdateDate" WHERE "ID_Solicitud" = lv_sol;
        SELECT COUNT(*), MAX("ID_Solicitud"), MAX("Aprobacion"), MAX("Estado"), MAX("ID_Persona_Externa")
          INTO lv_n, lv_sol, lv_apr, lv_ing, lv_ext
          FROM "CAF_Solicitud_Persona" WHERE "ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'La persona no está en la solicitud.'; RETURN;
        END IF;
        SELECT MAX("ID_Catalogo_Sede"), MAX("ID_Usuario_Solicitante"), MAX("Estado"), MAX("Fecha_Hora_Prevista")
          INTO lv_sede, lv_owner, lv_estado, lv_fecha FROM "CAF_Solicitud" WHERE "ID_Solicitud" = lv_sol;
        IF lv_owner <> "HV_UsuarioID" OR "ERP_CAF_FN_ES_SOLICITANTE"("HV_UsuarioID", lv_sede) <> 'Y' THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'La solicitud no es suya o no tiene permiso para modificarla.'; RETURN;
        END IF;
        IF lv_estado = 'VENCIDA' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La solicitud está vencida: nadie la decidió a tiempo. El solicitante debe usar «Reutilizar» con una fecha nueva.'; RETURN;
        END IF;
        IF lv_estado = 'CANCELADA' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La solicitud está cancelada.'; RETURN;
        END IF;
        IF COALESCE("ERP_CAF_FN_FRANJA_FIN"(lv_sol), CAST(lv_fecha AS DATE)) < CURRENT_DATE THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La fecha de la visita ya pasó.'; RETURN;
        END IF;
        IF lv_apr = 'RETIRADA' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La persona ya está retirada.'; RETURN;
        END IF;
        IF lv_apr = 'RECHAZADA' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La persona fue rechazada: está cerrada y no se modifica.'; RETURN;
        END IF;
        IF lv_ing <> 'ESPERADA' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La persona ya tiene movimientos en portería: no se retira.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_n FROM "CAF_Solicitud_Persona"
         WHERE "ID_Solicitud" = lv_sol AND "Eliminado" = 'N' AND "Aprobacion" <> 'RETIRADA'
           AND "ID_Solicitud_Persona" <> "HV_ID_Solicitud_Persona";
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Es la última persona de la solicitud. Cancele la solicitud en su lugar.'; RETURN;
        END IF;

        SELECT "Apellido_Paterno" || COALESCE(' ' || "Apellido_Materno", '') || ', ' || "Nombres" INTO lv_nom
          FROM "CAF_Persona_Externa" WHERE "ID_Persona_Externa" = lv_ext;

        UPDATE "CAF_Solicitud_Decision"
           SET "Vigente" = 'N', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND "Vigente" = 'Y' AND "Eliminado" = 'N';
        UPDATE "CAF_Solicitud_Persona"
           SET "Aprobacion" = 'RETIRADA', "Aprobacion_Mensaje" = NULL,
               "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona";

        CALL "ERP_CAF_SOLICITUD_RECALCULAR"(lv_sol, "HV_UsuarioID", lv_est2, lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'recalcular: %', lv_m; END IF;
        CALL "ERP_CAF_EVENTO_REGISTRAR"('SOLICITUD_PERSONA', "HV_ID_Solicitud_Persona", lv_sol, 'RETIRAR', lv_nom, "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'evento: %', lv_m; END IF;

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Persona retirada. No necesitó aprobación.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_PERSONA_RETIRAR';
    END;
END;
$$;

-- Name: ERP_CAF_SOLICITUD_PERSONA_RETIRAR_EMERGENCIA(bigint, character varying, character, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_PERSONA_RETIRAR_EMERGENCIA"(IN "HV_ID_Solicitud_Persona" bigint, IN "HV_Sustento" character varying, IN "HV_Confirmar_Rechazo" character, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_n      INT := 0;
    lv_sol    BIGINT;
    lv_apr    VARCHAR(20);
    lv_ing    VARCHAR(20);
    lv_ext    BIGINT;
    lv_tipo   BIGINT;
    lv_sede   BIGINT;
    lv_estado VARCHAR(20);
    lv_fecha  TIMESTAMP;
    lv_codsol VARCHAR(20);
    lv_nom    VARCHAR(400);
    lv_quien  VARCHAR(400);
    lv_sus    VARCHAR(2000);
    lv_c      INT;
    lv_m      VARCHAR(250);
    lv_est2   VARCHAR(20);
    lv_dest   VARCHAR(2000);
    lv_dest2  VARCHAR(2000);
    lv_ultima CHAR(1) := 'N';
BEGIN
    -- V2.0 2026-11-05 (D-215: única persona = rechazo con confirmación; bloqueo si la entrega ya está en curso)
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_PERSONA_RETIRAR_EMERGENCIA';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        lv_sus := TRIM(COALESCE("HV_Sustento", ''));
        IF LENGTH(lv_sus) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Escriba el sustento de la corrección de emergencia.'; RETURN;
        END IF;
        IF LENGTH(lv_sus) > 300 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El sustento no puede pasar de 300 caracteres.'; RETURN;
        END IF;
        -- Serializa por solicitud (se toma desde la persona): la segunda operación espera y ve lo ya registrado
        SELECT MAX("ID_Solicitud") INTO lv_sol FROM "CAF_Solicitud_Persona"
         WHERE "ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND "Eliminado" = 'N';
        UPDATE "CAF_Solicitud" SET "UpdateDate" = "UpdateDate" WHERE "ID_Solicitud" = lv_sol;
        SELECT COUNT(*), MAX("ID_Solicitud"), MAX("Aprobacion"), MAX("Estado"), MAX("ID_Persona_Externa")
          INTO lv_n, lv_sol, lv_apr, lv_ing, lv_ext
          FROM "CAF_Solicitud_Persona" WHERE "ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'La persona no está en la solicitud.'; RETURN;
        END IF;
        SELECT MAX("ID_Catalogo_Sede"), MAX("ID_Catalogo_Tipo_Acceso"), MAX("Estado"), MAX("Fecha_Hora_Prevista"), MAX("Codigo")
          INTO lv_sede, lv_tipo, lv_estado, lv_fecha, lv_codsol FROM "CAF_Solicitud" WHERE "ID_Solicitud" = lv_sol;
        IF "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_SOLICITUD_APROBAR', lv_sede) <> 'Y' THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'No tiene permiso para aprobar en esta sede.'; RETURN;
        END IF;
        SELECT COUNT(*) INTO lv_n FROM "Tipo_Acceso_Paso_Aprobacion" S
         WHERE S."ID_Catalogo_Tipo_Acceso" = lv_tipo AND S."Eliminado" = 'N' AND S."Activo" = 'Y' AND S."Obligatorio" = 'Y'
           AND "ERP_CAF_FN_USUARIO_TIENE_ROL"("HV_UsuarioID", S."ID_Rol", lv_sede) = 'Y';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Su rol no decide ningún paso de este tipo de acceso.'; RETURN;
        END IF;
        IF lv_estado = 'VENCIDA' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La solicitud está vencida: nadie la decidió a tiempo. El solicitante debe usar «Reutilizar» con una fecha nueva.'; RETURN;
        END IF;
        IF lv_estado = 'CANCELADA' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La solicitud está cancelada.'; RETURN;
        END IF;
        IF lv_estado NOT IN ('APROBADA', 'APROBADA_PARCIAL') THEN
            "HV_Codigo_Resp" := 409;
            "HV_Mensaje" := 'La corrección de emergencia solo aplica a una solicitud ya aprobada. Mientras esté por decidir, observe o rechace desde la revisión.';
            RETURN;
        END IF;
        IF COALESCE("ERP_CAF_FN_FRANJA_FIN"(lv_sol), CAST(lv_fecha AS DATE)) < CURRENT_DATE THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La fecha de la visita ya pasó: la solicitud no se modifica.'; RETURN;
        END IF;
        IF lv_apr = 'RETIRADA' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La persona ya está retirada.'; RETURN;
        END IF;
        IF lv_apr <> 'APROBADA' THEN
            "HV_Codigo_Resp" := 409;
            "HV_Mensaje" := 'Solo se retira por emergencia a una persona autorizada. Las pendientes, observadas o rechazadas se resuelven con la decisión normal.';
            RETURN;
        END IF;
        IF lv_ing <> 'ESPERADA' THEN
            "HV_Codigo_Resp" := 409;
            "HV_Mensaje" := CASE WHEN lv_ing = 'DENTRO'
                                 THEN 'La persona ya ingresó: no se retira. Vigilancia debe registrar su salida con una observación.'
                                 ELSE 'La persona ya tiene movimientos en portería: no se retira.' END;
            RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_n FROM "CAF_Solicitud_Persona"
         WHERE "ID_Solicitud" = lv_sol AND "Eliminado" = 'N' AND "Aprobacion" <> 'RETIRADA'
           AND "ID_Solicitud_Persona" <> "HV_ID_Solicitud_Persona";
        IF lv_n = 0 THEN
            IF COALESCE("HV_Confirmar_Rechazo", 'N') <> 'Y' THEN
                "HV_Codigo_Resp" := 409;
                "HV_Mensaje" := CASE WHEN lv_n = 0
                    THEN 'Es la única persona de la solicitud: si la retira, la solicitud quedará RECHAZADA. Confirme para continuar.'
                    ELSE 'Es el único conductor: sin él no hay entrega y la solicitud quedará RECHAZADA. Si fue un error de nombre use «Corregir datos»; si ya no viene, cancele. Confirme para continuar.' END;
                RETURN;
            END IF;
            lv_ultima := 'Y';
        END IF;

        SELECT "Apellido_Paterno" || COALESCE(' ' || "Apellido_Materno", '') || ', ' || "Nombres" INTO lv_nom
          FROM "CAF_Persona_Externa" WHERE "ID_Persona_Externa" = lv_ext;

        UPDATE "CAF_Solicitud_Decision"
           SET "Vigente" = 'N', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND "Vigente" = 'Y' AND "Eliminado" = 'N';
        UPDATE "CAF_Solicitud_Persona"
           SET "Aprobacion" = 'RETIRADA', "Aprobacion_Mensaje" = NULL,
               "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona";

        CALL "ERP_CAF_SOLICITUD_RECALCULAR"(lv_sol, "HV_UsuarioID", lv_est2, lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'recalcular: %', lv_m; END IF;
        IF lv_ultima = 'Y' THEN
            -- Sin personas vigentes RECALCULAR no cambia el estado: aquí se rechaza expresamente
            UPDATE "CAF_Solicitud" SET "Estado" = 'RECHAZADA', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
             WHERE "ID_Solicitud" = lv_sol;
        END IF;
        CALL "ERP_CAF_SOLICITUD_VERSION_GUARDAR"(lv_sol, "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'version: %', lv_m; END IF;
        CALL "ERP_CAF_EVENTO_REGISTRAR"('SOLICITUD_PERSONA', "HV_ID_Solicitud_Persona", lv_sol, 'RETIRAR_EMERGENCIA',
             lv_nom || ' · Emergencia: ' || lv_sus, "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'evento: %', lv_m; END IF;
        IF lv_ultima = 'Y' THEN
            CALL "ERP_CAF_EVENTO_REGISTRAR"('SOLICITUD', lv_sol, lv_sol, 'RECHAZAR_EMERGENCIA',
                 'Se retiró a la única persona (' || lv_nom || ') · Emergencia: ' || lv_sus, "HV_UsuarioID", lv_c, lv_m);
            IF lv_c <> 100 THEN RAISE EXCEPTION 'evento: %', lv_m; END IF;
        END IF;

        SELECT U."Apellido_Paterno" || COALESCE(' ' || U."Apellido_Materno", '') || ', ' || U."Nombres" INTO lv_quien
          FROM "CAF_GOVERNANCE"."Usuario" U WHERE U."UsuarioID" = "HV_UsuarioID";

        -- Para: solicitante y Vigilancia. Copia: aprobadores y correos adicionales de la solicitud.
        CALL "ERP_CAF_SOLICITUD_DESTINATARIOS"(lv_sol, 'SOLICITANTE', NULL, lv_dest, lv_c, lv_m);
        CALL "ERP_CAF_SOLICITUD_DESTINATARIOS"(lv_sol, 'PORTERIA', NULL, lv_dest2, lv_c, lv_m);
        lv_dest := CASE WHEN lv_dest IS NULL THEN lv_dest2 WHEN lv_dest2 IS NULL THEN lv_dest ELSE lv_dest || '; ' || lv_dest2 END;
        CALL "ERP_CAF_CORREO_ENCOLAR"('SOLICITUD_CORRECCION', lv_sol, lv_dest,
             "ERP_CAF_FN_COPIA_CORREO"(lv_sol, 'N', 'Y', 'N', 'Y'),
             CASE WHEN lv_ultima = 'Y' THEN 'Corrección de emergencia en ' || lv_codsol || ': la solicitud fue rechazada'
                  ELSE 'Corrección de emergencia en ' || lv_codsol || ': se retiró a una persona' END,
             'CORRECCIÓN DE EMERGENCIA' || CHR(10)
             || 'Se retiró a ' || lv_nom || ' de la solicitud ' || lv_codsol || ': ya no está autorizada para ingresar.' || CHR(10)
             || CASE WHEN lv_ultima = 'Y' THEN 'Era la única persona o el único conductor: la solicitud quedó RECHAZADA.' || CHR(10) ELSE '' END
             || 'Sustento: ' || lv_sus || CHR(10)
             || 'Registrado por: ' || COALESCE(lv_quien, 'el Coordinador') || '.',
             "HV_UsuarioID", lv_c, lv_m);

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := CASE WHEN lv_ultima = 'Y' THEN 'Persona retirada: la solicitud quedó rechazada.' ELSE 'Persona retirada por corrección de emergencia.' END;
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_PERSONA_RETIRAR_EMERGENCIA';
    END;
END;
$$;

-- Name: ERP_CAF_SOLICITUD_PERSONA_SUBTIPO_ASIGNAR(bigint, bigint, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_PERSONA_SUBTIPO_ASIGNAR"(IN "HV_ID_Solicitud" bigint, IN "HV_ID_Persona_Externa" bigint, IN "HV_ID_Tipo_Acceso_Subtipo" bigint, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_tipo   BIGINT;
    lv_estado VARCHAR(30);
    lv_sp     BIGINT;
    lv_cod    VARCHAR(50);

BEGIN
    -- V1.0 2026-11-12
    "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_SOLICITUD_PERSONA_SUBTIPO_ASIGNAR';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN; END IF;
        SELECT S."ID_Catalogo_Tipo_Acceso", S."Estado" INTO lv_tipo, lv_estado FROM "CAF_Solicitud" S WHERE S."ID_Solicitud" = "HV_ID_Solicitud" AND S."Eliminado" = 'N';
        IF lv_tipo IS NULL THEN "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'La solicitud no existe.'; RETURN; END IF;
        IF lv_estado = 'CANCELADA' THEN "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La solicitud está cancelada.'; RETURN; END IF;
        SELECT MAX(P."ID_Solicitud_Persona") INTO lv_sp FROM "CAF_Solicitud_Persona" P
         WHERE P."ID_Solicitud" = "HV_ID_Solicitud" AND P."ID_Persona_Externa" = "HV_ID_Persona_Externa" AND P."Eliminado" = 'N' AND P."Aprobacion" <> 'RETIRADA';
        IF lv_sp IS NULL THEN "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'La persona no figura en la solicitud.'; RETURN; END IF;
        SELECT X."Codigo" INTO lv_cod FROM "Tipo_Acceso_Subtipo" X
         WHERE X."ID_Tipo_Acceso_Subtipo" = "HV_ID_Tipo_Acceso_Subtipo" AND X."ID_Catalogo_Tipo_Acceso" = lv_tipo AND X."Eliminado" = 'N' AND X."Activo" = 'Y';
        IF lv_cod IS NULL THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El rol elegido no es válido para este tipo de ingreso.'; RETURN; END IF;
        UPDATE "CAF_Solicitud_Persona" SET "ID_Tipo_Acceso_Subtipo" = "HV_ID_Tipo_Acceso_Subtipo", "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Solicitud_Persona" = lv_sp AND "ID_Tipo_Acceso_Subtipo" IS DISTINCT FROM "HV_ID_Tipo_Acceso_Subtipo";
        "HV_Codigo_Resp" := 100; "HV_Mensaje" := 'Rol de la persona registrado.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_SOLICITUD_PERSONA_SUBTIPO_ASIGNAR';
    END;
END;
$$;

-- Name: ERP_CAF_SOLICITUD_REABRIR(bigint, character varying, bigint, character varying, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_REABRIR"(IN "HV_ID_Solicitud" bigint, IN "HV_Motivo" character varying, IN "HV_UsuarioID" bigint, INOUT "HV_Estado" character varying DEFAULT NULL::character varying, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_est   VARCHAR(20);
    lv_ant   VARCHAR(20);
    lv_det   VARCHAR(2000);
    lv_mot   VARCHAR(250) := NULLIF(TRIM(COALESCE("HV_Motivo", '')), '');
BEGIN
    -- V1.0 2026-11-27 (D-259)
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_REABRIR';
    "HV_Estado"      := NULL;
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" <= 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN; END IF;
        IF lv_mot IS NULL THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Escriba el motivo para reabrir la solicitud.'; RETURN; END IF;
        SELECT S."Estado" INTO lv_est FROM "CAF_Solicitud" S WHERE S."ID_Solicitud" = "HV_ID_Solicitud" AND S."Eliminado" = 'N';
        IF lv_est IS NULL THEN "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'La solicitud no existe.'; RETURN; END IF;
        IF "ERP_CAF_FN_SOLICITUD_FT_VISIBLE"("HV_UsuarioID", "HV_ID_Solicitud") <> 'Y' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'No tiene permiso para reabrir esta solicitud.'; RETURN;
        END IF;
        IF lv_est <> 'VENCIDA' THEN "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'Solo se reabren solicitudes vencidas (está ' || lv_est || ').'; RETURN; END IF;
        IF "ERP_CAF_FN_SOLICITUD_DIAS_ATRASO"("HV_ID_Solicitud") > 0 THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'Ya pasó su último día de visita. Use «Reutilizar» con una fecha nueva.'; RETURN;
        END IF;
        IF "ERP_CAF_FN_SOLICITUD_FUERA_DE_PLAZO"("HV_ID_Solicitud") = 'Y' THEN
            "HV_Codigo_Resp" := 409;
            "HV_Mensaje" := 'Con la configuración actual (horas de anticipación) volvería a vencer. Desactive primero la anticipación.'; RETURN;
        END IF;
        SELECT CASE WHEN E."Detalle" LIKE '%estaba OBSERVADA%' THEN 'OBSERVADA' ELSE 'PENDIENTE' END INTO lv_ant
          FROM "CAF_Evento" E WHERE E."ID_Solicitud" = "HV_ID_Solicitud" AND E."Accion" = 'VENCER'
         ORDER BY E."ID_Evento" DESC LIMIT 1;
        lv_ant := COALESCE(lv_ant, 'PENDIENTE');
        UPDATE "CAF_Solicitud" SET "Estado" = lv_ant, "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Solicitud" = "HV_ID_Solicitud";
        lv_det := 'Reabierta a ' || lv_ant || '. Motivo: ' || lv_mot;
        INSERT INTO "CAF_Evento" ("Entidad","ID_Entidad","ID_Solicitud","Accion","Detalle","UsuarioID","UsuarioID_Create")
        VALUES ('SOLICITUD', "HV_ID_Solicitud", "HV_ID_Solicitud", 'REABRIR', lv_det, "HV_UsuarioID", "HV_UsuarioID");
        "HV_Estado" := lv_ant; "HV_Codigo_Resp" := 100; "HV_Mensaje" := 'Solicitud reabierta: vuelve a ' || lv_ant || '.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_SOLICITUD_REABRIR';
    END;
END;
$$;

-- Name: ERP_CAF_SOLICITUD_RECALCULAR(bigint, bigint, character varying, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_RECALCULAR"(IN "HV_ID_Solicitud" bigint, IN "HV_UsuarioID" bigint, INOUT "HV_Estado_Result" character varying DEFAULT NULL::character varying, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_existe   INT := 0;
    lv_tipo     BIGINT;
    lv_estado   VARCHAR(20);
    lv_requiere CHAR(1);
    lv_nreq     INT := 0;
    lv_apr      INT := 0;
    lv_pen      INT := 0;
    lv_obs      INT := 0;
    lv_rec      INT := 0;
    lv_pc       INT;
    lv_pm       VARCHAR(250);
BEGIN
    -- V1.1 2026-11-02 (sincroniza la operación del proveedor)
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_RECALCULAR';
    BEGIN
        SELECT COUNT(*), MAX("ID_Catalogo_Tipo_Acceso"), MAX("Estado") INTO lv_existe, lv_tipo, lv_estado
          FROM "CAF_Solicitud" WHERE "ID_Solicitud" = "HV_ID_Solicitud" AND "Eliminado" = 'N';
        IF lv_existe = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'La solicitud no existe.'; RETURN;
        END IF;

        SELECT "Requiere_Aprobacion" INTO lv_requiere FROM "Catalogo_Tipo_Acceso" WHERE "ID_Catalogo_Tipo_Acceso" = lv_tipo;
        SELECT COUNT(*) INTO lv_nreq FROM "Tipo_Acceso_Paso_Aprobacion" S
         WHERE S."ID_Catalogo_Tipo_Acceso" = lv_tipo AND S."Eliminado" = 'N' AND S."Activo" = 'Y'
           AND S."Obligatorio" = 'Y' AND S."Condicion" = 'SIEMPRE';

        -- 1. Todas las personas vigentes y sin movimientos parten de PENDIENTE
        UPDATE "CAF_Solicitud_Persona"
           SET "Aprobacion" = 'PENDIENTE', "Aprobacion_Mensaje" = NULL, "ID_Usuario_Aprobacion" = NULL, "Fecha_Aprobacion" = NULL
         WHERE "ID_Solicitud" = "HV_ID_Solicitud" AND "Eliminado" = 'N'
           AND "Aprobacion" <> 'RETIRADA' AND "Estado" = 'ESPERADA';

        -- 2. APROBADA: todos los pasos obligatorios aprobados (o el flujo no requiere aprobación)
        UPDATE "CAF_Solicitud_Persona" SP
           SET "Aprobacion" = 'APROBADA'
         WHERE SP."ID_Solicitud" = "HV_ID_Solicitud" AND SP."Eliminado" = 'N'
           AND SP."Aprobacion" = 'PENDIENTE' AND SP."Estado" = 'ESPERADA'
           AND (lv_requiere = 'N'
                OR (lv_nreq > 0 AND (SELECT COUNT(DISTINCT S."ID_Tipo_Acceso_Paso_Aprobacion")
                                       FROM "CAF_Solicitud_Decision" D
                                       JOIN "Tipo_Acceso_Paso_Aprobacion" S ON S."ID_Tipo_Acceso_Paso_Aprobacion" = D."ID_Tipo_Acceso_Paso_Aprobacion"
                                      WHERE D."ID_Solicitud_Persona" = SP."ID_Solicitud_Persona"
                                        AND D."Vigente" = 'Y' AND D."Eliminado" = 'N' AND D."Decision" = 'APROBADA'
                                        AND S."ID_Catalogo_Tipo_Acceso" = lv_tipo AND S."Eliminado" = 'N' AND S."Activo" = 'Y'
                                        AND S."Obligatorio" = 'Y' AND S."Condicion" = 'SIEMPRE') >= lv_nreq));

        -- 3. OBSERVADA (pisa a PENDIENTE y APROBADA); el mensaje sale de la decisión más reciente
        UPDATE "CAF_Solicitud_Persona" SP
           SET "Aprobacion" = 'OBSERVADA',
               "Aprobacion_Mensaje" = (SELECT D."Mensaje" FROM "CAF_Solicitud_Decision" D
                                         JOIN "Tipo_Acceso_Paso_Aprobacion" S ON S."ID_Tipo_Acceso_Paso_Aprobacion" = D."ID_Tipo_Acceso_Paso_Aprobacion"
                                        WHERE D."ID_Solicitud_Persona" = SP."ID_Solicitud_Persona"
                                          AND D."Vigente" = 'Y' AND D."Eliminado" = 'N' AND D."Decision" = 'OBSERVADA'
                                          AND S."Eliminado" = 'N' AND S."Activo" = 'Y' AND S."Obligatorio" = 'Y'
                                        ORDER BY D."Fecha_Decision" DESC, D."ID_Solicitud_Decision" DESC LIMIT 1)
         WHERE SP."ID_Solicitud" = "HV_ID_Solicitud" AND SP."Eliminado" = 'N'
           AND SP."Aprobacion" IN ('PENDIENTE','APROBADA') AND SP."Estado" = 'ESPERADA'
           AND EXISTS (SELECT 1 FROM "CAF_Solicitud_Decision" D
                         JOIN "Tipo_Acceso_Paso_Aprobacion" S ON S."ID_Tipo_Acceso_Paso_Aprobacion" = D."ID_Tipo_Acceso_Paso_Aprobacion"
                        WHERE D."ID_Solicitud_Persona" = SP."ID_Solicitud_Persona"
                          AND D."Vigente" = 'Y' AND D."Eliminado" = 'N' AND D."Decision" = 'OBSERVADA'
                          AND S."Eliminado" = 'N' AND S."Activo" = 'Y' AND S."Obligatorio" = 'Y');

        -- 4. RECHAZADA (pisa a todas; es la decisión más fuerte)
        UPDATE "CAF_Solicitud_Persona" SP
           SET "Aprobacion" = 'RECHAZADA',
               "Aprobacion_Mensaje" = (SELECT D."Mensaje" FROM "CAF_Solicitud_Decision" D
                                         JOIN "Tipo_Acceso_Paso_Aprobacion" S ON S."ID_Tipo_Acceso_Paso_Aprobacion" = D."ID_Tipo_Acceso_Paso_Aprobacion"
                                        WHERE D."ID_Solicitud_Persona" = SP."ID_Solicitud_Persona"
                                          AND D."Vigente" = 'Y' AND D."Eliminado" = 'N' AND D."Decision" = 'RECHAZADA'
                                          AND S."Eliminado" = 'N' AND S."Activo" = 'Y' AND S."Obligatorio" = 'Y'
                                        ORDER BY D."Fecha_Decision" DESC, D."ID_Solicitud_Decision" DESC LIMIT 1)
         WHERE SP."ID_Solicitud" = "HV_ID_Solicitud" AND SP."Eliminado" = 'N'
           AND SP."Aprobacion" IN ('PENDIENTE','APROBADA','OBSERVADA') AND SP."Estado" = 'ESPERADA'
           AND EXISTS (SELECT 1 FROM "CAF_Solicitud_Decision" D
                         JOIN "Tipo_Acceso_Paso_Aprobacion" S ON S."ID_Tipo_Acceso_Paso_Aprobacion" = D."ID_Tipo_Acceso_Paso_Aprobacion"
                        WHERE D."ID_Solicitud_Persona" = SP."ID_Solicitud_Persona"
                          AND D."Vigente" = 'Y' AND D."Eliminado" = 'N' AND D."Decision" = 'RECHAZADA'
                          AND S."Eliminado" = 'N' AND S."Activo" = 'Y' AND S."Obligatorio" = 'Y');

        -- 5. Quién y cuándo decidió por última vez, para quien ya tiene una decisión final
        UPDATE "CAF_Solicitud_Persona" SP
           SET "ID_Usuario_Aprobacion" = (SELECT D."UsuarioID" FROM "CAF_Solicitud_Decision" D
                                           WHERE D."ID_Solicitud_Persona" = SP."ID_Solicitud_Persona" AND D."Vigente" = 'Y' AND D."Eliminado" = 'N'
                                           ORDER BY D."Fecha_Decision" DESC, D."ID_Solicitud_Decision" DESC LIMIT 1),
               "Fecha_Aprobacion"      = (SELECT D."Fecha_Decision" FROM "CAF_Solicitud_Decision" D
                                           WHERE D."ID_Solicitud_Persona" = SP."ID_Solicitud_Persona" AND D."Vigente" = 'Y' AND D."Eliminado" = 'N'
                                           ORDER BY D."Fecha_Decision" DESC, D."ID_Solicitud_Decision" DESC LIMIT 1)
         WHERE SP."ID_Solicitud" = "HV_ID_Solicitud" AND SP."Eliminado" = 'N'
           AND SP."Aprobacion" IN ('APROBADA','OBSERVADA','RECHAZADA') AND SP."Estado" = 'ESPERADA';

        -- 6. Estado de la solicitud
        SELECT COALESCE(SUM(CASE WHEN "Aprobacion" = 'APROBADA'  THEN 1 ELSE 0 END), 0),
               COALESCE(SUM(CASE WHEN "Aprobacion" = 'PENDIENTE' THEN 1 ELSE 0 END), 0),
               COALESCE(SUM(CASE WHEN "Aprobacion" = 'OBSERVADA' THEN 1 ELSE 0 END), 0),
               COALESCE(SUM(CASE WHEN "Aprobacion" = 'RECHAZADA' THEN 1 ELSE 0 END), 0)
          INTO lv_apr, lv_pen, lv_obs, lv_rec
          FROM "CAF_Solicitud_Persona"
         WHERE "ID_Solicitud" = "HV_ID_Solicitud" AND "Eliminado" = 'N' AND "Aprobacion" <> 'RETIRADA';

        IF lv_estado NOT IN ('CANCELADA','VENCIDA') AND (lv_apr + lv_pen + lv_obs + lv_rec) > 0 THEN
            IF lv_apr > 0 THEN
                IF lv_pen + lv_obs > 0 THEN lv_estado := 'APROBADA_PARCIAL'; ELSE lv_estado := 'APROBADA'; END IF;
            ELSIF lv_pen > 0 THEN lv_estado := 'PENDIENTE';
            ELSIF lv_obs > 0 THEN lv_estado := 'OBSERVADA';
            ELSE lv_estado := 'RECHAZADA';
            END IF;
            UPDATE "CAF_Solicitud"
               SET "Estado" = lv_estado, "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
             WHERE "ID_Solicitud" = "HV_ID_Solicitud" AND "Estado" <> lv_estado;
        END IF;

        "HV_Estado_Result" := lv_estado;
        "HV_Codigo_Resp"   := 100;
        "HV_Mensaje"       := 'Aprobación recalculada.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_RECALCULAR';
    END;
END;
$$;

-- Name: ERP_CAF_SOLICITUD_SEDES_OPCIONES(bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_SEDES_OPCIONES"("HV_UsuarioID" bigint) RETURNS TABLE("ID_Catalogo_Sede" bigint, "Codigo" character varying, "Descripcion" character varying, "Aplica_Cochera" character)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
BEGIN
    -- V1.2 2026-11-27 (D-276): sedes donde el usuario puede solicitar despachos
    -- V1.1 2026-11-02
    RETURN QUERY
    SELECT S."ID_Catalogo_Sede", S."Codigo", S."Descripcion", S."Aplica_Cochera"
      FROM "CAF_GOVERNANCE"."Catalogo_Sede" S
     WHERE S."Eliminado" = 'N' AND S."Activo" = 'Y'
       AND "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_SOLICITUD_PROPIA', S."ID_Catalogo_Sede") = 'Y'
     ORDER BY S."Orden", S."ID_Catalogo_Sede";
END;
$$;

-- Name: ERP_CAF_SOLICITUD_TIPOS_OPCIONES(bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_TIPOS_OPCIONES"("HV_UsuarioID" bigint) RETURNS TABLE("ID_Catalogo_Tipo_Acceso" bigint, "Codigo" character varying, "Descripcion" character varying, "Usable" character, "Leyenda" character varying)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
BEGIN
    -- V1.3 2026-11-27 (D-276): DESPACHO solo a quien tiene LIC_CAF_DESPACHO_SOLICITAR en una sede
    -- V1.2 2026-11-09: cada usuario solo ve los tipos para los que tiene permiso (D-224)
    RETURN QUERY
    SELECT T."ID_Catalogo_Tipo_Acceso", T."Codigo", T."Descripcion", T."Disponible",
           CAST(CASE WHEN T."Disponible" = 'Y' THEN NULL ELSE 'Próximamente: pendiente de definición' END AS VARCHAR)
      FROM "Catalogo_Tipo_Acceso" T
     WHERE T."Eliminado" = 'N' AND T."Activo" = 'Y'
       AND EXISTS (SELECT 1 FROM "CAF_GOVERNANCE"."Catalogo_Sede" S2
                    WHERE S2."Eliminado" = 'N' AND S2."Activo" = 'Y'
                      AND "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_SOLICITUD_PROPIA', S2."ID_Catalogo_Sede") = 'Y')
     ORDER BY T."Orden", T."ID_Catalogo_Tipo_Acceso";
END;
$$;

-- Name: ERP_CAF_SOLICITUD_VENCER(bigint, integer, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_VENCER"(IN "HV_UsuarioID" bigint, INOUT "HV_Vencidas" integer DEFAULT NULL::integer, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_dia  DATE := CAST(CAST(CURRENT_TIMESTAMP AS TIMESTAMP) - CAST(COALESCE("ERP_CAF_PARAMETRO_VALOR"('SOLICITUD_HORA_CORTE_VENCIMIENTO'), '00:00') AS INTERVAL) AS DATE);
    lv_cer  INT;
    lv_c    INT;
    lv_m    VARCHAR(250);
BEGIN
    -- V1.0 2026-11-19 (D-251)
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_VENCER';
    "HV_Vencidas"    := 0;
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        CREATE TEMP TABLE IF NOT EXISTS "tmp_vencer" ("ID_Solicitud" BIGINT, "Anterior" VARCHAR(20)) ON COMMIT DROP;
        DELETE FROM "tmp_vencer";
        INSERT INTO "tmp_vencer" ("ID_Solicitud", "Anterior")
        SELECT S."ID_Solicitud", S."Estado"
          FROM "CAF_Solicitud" S
         WHERE S."Eliminado" = 'N' AND S."Estado" IN ('PENDIENTE','OBSERVADA')
           AND "ERP_CAF_FN_SOLICITUD_FUERA_DE_PLAZO"(S."ID_Solicitud") = 'Y';
        SELECT CAST(COUNT(*) AS INT) INTO "HV_Vencidas" FROM "tmp_vencer";
        IF "HV_Vencidas" > 0 THEN
            UPDATE "CAF_Solicitud" S SET "Estado" = 'VENCIDA', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
             WHERE S."ID_Solicitud" IN (SELECT T."ID_Solicitud" FROM "tmp_vencer" T);
            INSERT INTO "CAF_Evento" ("Entidad","ID_Entidad","ID_Solicitud","Accion","Detalle","UsuarioID","UsuarioID_Create")
            SELECT 'SOLICITUD', T."ID_Solicitud", T."ID_Solicitud", 'VENCER',
                   'Venció sin decisión (estaba ' || T."Anterior" || ').', "HV_UsuarioID", "HV_UsuarioID"
              FROM "tmp_vencer" T;
        END IF;
        -- Mudanza: el cierre forzado del día del contratista ya no lo dispara el cierre de proveedores (que salió): lo hace este vencimiento
        CALL "ERP_CAF_CONTRATISTA_CIERRE_DIA"(lv_dia, "HV_UsuarioID", lv_cer, lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'contratista: %', lv_m; END IF;
        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Solicitudes vencidas: ' || "HV_Vencidas" || '.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_VENCER';
    END;
END;
$$;

-- Name: ERP_CAF_SOLICITUD_VENCIMIENTO_SIMULAR(integer, character varying); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_VENCIMIENTO_SIMULAR"("HV_Horas" integer, "HV_Corte" character varying DEFAULT NULL::character varying) RETURNS TABLE("ID_Solicitud" bigint, "Codigo" character varying, "Fecha_Hora_Prevista" timestamp without time zone, "Estado" character varying, "Empresa_Visitante" character varying)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $_$
DECLARE
    lv_corte VARCHAR := COALESCE(NULLIF(TRIM("HV_Corte"), ''), COALESCE("ERP_CAF_PARAMETRO_VALOR"('SOLICITUD_HORA_CORTE_VENCIMIENTO'), '00:00'));
    lv_horas INT      := GREATEST(0, COALESCE("HV_Horas", 0));
    lv_dia   DATE;
BEGIN
    -- V1.0 2026-11-27 (D-259)
    IF lv_corte !~ '^([01][0-9]|2[0-3]):[0-5][0-9]$' THEN lv_corte := '00:00'; END IF;
    lv_dia := CAST(CAST(CURRENT_TIMESTAMP AS TIMESTAMP) - CAST(lv_corte AS INTERVAL) AS DATE);
    RETURN QUERY
    SELECT S."ID_Solicitud", S."Codigo", S."Fecha_Hora_Prevista", S."Estado", S."Empresa_Visitante"
      FROM "CAF_Solicitud" S
     WHERE S."Eliminado" = 'N' AND S."Estado" IN ('PENDIENTE','OBSERVADA') AND S."Fecha_Hora_Prevista" IS NOT NULL
       AND "ERP_CAF_FN_SOLICITUD_FUERA_DE_PLAZO"(S."ID_Solicitud") = 'N'                       -- hoy siguen en plazo...
       AND ( "ERP_CAF_FN_SOLICITUD_FIN_DIA"(S."ID_Solicitud") < lv_dia                          -- ...y con el valor nuevo dejarían de estarlo
             OR (lv_horas > 0 AND CAST(CURRENT_TIMESTAMP AS TIMESTAMP) > S."Fecha_Hora_Prevista" - CAST(lv_horas || ' hours' AS INTERVAL)) )
     ORDER BY S."Fecha_Hora_Prevista";
END;
$_$;

-- Name: ERP_CAF_SOLICITUD_VERSION_GUARDAR(bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_VERSION_GUARDAR"(IN "HV_ID_Solicitud" bigint, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_n    INT := 0;
    lv_ver  BIGINT;
    lv_json TEXT;
BEGIN
    -- V1.1 2026-10-29 (Entrega H: la foto incluye tipo, cochera, actividad y contacto)
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_VERSION_GUARDAR';
    BEGIN
        SELECT COUNT(*) INTO lv_n FROM "CAF_Solicitud_Persona"
         WHERE "ID_Solicitud" = "HV_ID_Solicitud" AND "Eliminado" = 'N' AND "Aprobacion" = 'APROBADA';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 100; "HV_Mensaje" := 'Sin personas aprobadas: no se guarda versión.'; RETURN;
        END IF;

        SELECT SO."Version",
               '{"codigo":"' || COALESCE(SO."Codigo",'') || '","version":' || SO."Version"
               || ',"fecha_hora":"' || TO_CHAR(SO."Fecha_Hora_Prevista", 'YYYY-MM-DD HH24:MI')
               || '","empresa":"' || REPLACE(REPLACE(SO."Empresa_Visitante", '\', '\\'), '"', '\"')
               || '","tipo":"' || COALESCE((SELECT TA."Codigo" FROM "Catalogo_Tipo_Acceso" TA WHERE TA."ID_Catalogo_Tipo_Acceso" = SO."ID_Catalogo_Tipo_Acceso"), '')
               || '","cochera":"' || SO."Requiere_Cochera" || '","placa":"' || COALESCE(SO."Placa_Vehiculo", '')
               || '","detalle":"' || REPLACE(REPLACE(COALESCE(SO."Motivo_Detalle", ''), '\', '\\'), '"', '\"')
               || '","contacto":"' || REPLACE(REPLACE(COALESCE(SO."Contacto_Nombre", '') || ' ' || COALESCE(SO."Contacto_Telefonos", '') || ' ' || COALESCE(SO."Contacto_Correos", ''), '\', '\\'), '"', '\"')
               || '","zonas":[' || COALESCE((SELECT STRING_AGG('"' || REPLACE(REPLACE(Z."Descripcion", '\', '\\'), '"', '\"') || '"', ',' ORDER BY Z."ID_Catalogo_Zona_Acceso")
                                               FROM "CAF_Solicitud_Zona" SZ
                                               JOIN "Catalogo_Zona_Acceso" Z ON Z."ID_Catalogo_Zona_Acceso" = SZ."ID_Catalogo_Zona_Acceso"
                                              WHERE SZ."ID_Solicitud" = SO."ID_Solicitud" AND SZ."Eliminado" = 'N'), '')
               || '],"personas":[' || COALESCE((SELECT STRING_AGG('{"documento":"' || PE."Numero_Documento"
                                                               || '","nombre":"' || REPLACE(REPLACE(PE."Apellido_Paterno" || COALESCE(' ' || PE."Apellido_Materno",'') || ', ' || PE."Nombres", '\', '\\'), '"', '\"')
                                                               || '","aprobacion":"' || SP."Aprobacion" || '"}', ',' ORDER BY SP."ID_Solicitud_Persona")
                                                  FROM "CAF_Solicitud_Persona" SP
                                                  JOIN "CAF_Persona_Externa" PE ON PE."ID_Persona_Externa" = SP."ID_Persona_Externa"
                                                 WHERE SP."ID_Solicitud" = SO."ID_Solicitud" AND SP."Eliminado" = 'N' AND SP."Aprobacion" <> 'RETIRADA'), '')
               || ']}'
          INTO lv_ver, lv_json
          FROM "CAF_Solicitud" SO WHERE SO."ID_Solicitud" = "HV_ID_Solicitud";

        SELECT COUNT(*) INTO lv_n FROM "CAF_Solicitud_Version" WHERE "ID_Solicitud" = "HV_ID_Solicitud" AND "Version" = lv_ver;
        IF lv_n > 0 THEN
            UPDATE "CAF_Solicitud_Version"
               SET "Contenido_JSON" = lv_json, "ID_Usuario_Aprobador" = "HV_UsuarioID", "Fecha_Aprobacion" = CURRENT_TIMESTAMP,
                   "Eliminado" = 'N', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
             WHERE "ID_Solicitud" = "HV_ID_Solicitud" AND "Version" = lv_ver;
        ELSE
            INSERT INTO "CAF_Solicitud_Version" ("ID_Solicitud","Version","Contenido_JSON","ID_Usuario_Aprobador","Fecha_Aprobacion","UsuarioID_Create")
            VALUES ("HV_ID_Solicitud", lv_ver, lv_json, "HV_UsuarioID", CURRENT_TIMESTAMP, "HV_UsuarioID");
        END IF;

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Versión ' || lv_ver || ' guardada.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_SOLICITUD_VERSION_GUARDAR';
    END;
END;
$$;

-- Name: ERP_CAF_SOLICITUD_VERSION_LISTAR(bigint, bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_VERSION_LISTAR"("HV_UsuarioID" bigint, "HV_ID_Solicitud" bigint) RETURNS TABLE("Version" bigint, "Fecha_Aprobacion" timestamp without time zone, "ID_Usuario_Aprobador" bigint, "Aprobador_Nombre" character varying, "Contenido_JSON" text)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-17
    IF "ERP_CAF_FN_SOLICITUD_VISIBLE"("HV_UsuarioID", "HV_ID_Solicitud") <> 'Y' THEN RETURN; END IF;
    RETURN QUERY
    SELECT V."Version", V."Fecha_Aprobacion", V."ID_Usuario_Aprobador",
           CAST(CASE WHEN V."ID_Usuario_Aprobador" IS NULL THEN NULL
                     WHEN V."ID_Usuario_Aprobador" = 0 THEN 'Sistema'
                     ELSE U."Apellido_Paterno" || COALESCE(' ' || U."Apellido_Materno", '') || ', ' || U."Nombres" END AS VARCHAR),
           V."Contenido_JSON"
      FROM "CAF_Solicitud_Version" V
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" U ON U."UsuarioID" = V."ID_Usuario_Aprobador"
     WHERE V."ID_Solicitud" = "HV_ID_Solicitud" AND V."Eliminado" = 'N'
     ORDER BY V."Version" DESC;
END;
$$;

-- Name: ERP_CAF_SOLICITUD_VIGILANCIA_APROBADAS(bigint, bigint, date, date, character varying); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_VIGILANCIA_APROBADAS"("HV_UsuarioID" bigint, "HV_ID_Catalogo_Sede" bigint DEFAULT NULL::bigint, "HV_Fecha_Desde" date DEFAULT NULL::date, "HV_Fecha_Hasta" date DEFAULT NULL::date, "HV_Texto" character varying DEFAULT NULL::character varying) RETURNS TABLE("ID_Solicitud_Persona" bigint, "ID_Solicitud" bigint, "Codigo" character varying, "ID_Catalogo_Sede" bigint, "Fecha_Hora_Prevista" timestamp without time zone, "Empresa_Visitante" character varying, "Responsable_Nombre" character varying, "Tipo_Documento" character varying, "Numero_Documento" character varying, "Persona_Nombre" character varying, "Estado" character varying, "Grupo" character varying, "Fecha_Hora_Ingreso" timestamp without time zone, "Fecha_Hora_Salida" timestamp without time zone, "Acceso_Restringido" character, "Trae_Equipos" character, "Trae_Herramientas" character, "Exige_SCTR" character, "Exige_EPP" character, "Zonas_Nombres" character varying, "Tipo_Acceso" character varying, "Verificada" character, "Franja_Estado" character varying, "Tipo_Acceso_Codigo" character varying)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE
    lv_txt VARCHAR(300) := "ERP_CAF_FN_NORMALIZAR"(TRIM(COALESCE("HV_Texto", '')));
BEGIN
    -- V1.0 2026-10-21
    RETURN QUERY
    SELECT P."ID_Solicitud_Persona", S."ID_Solicitud", S."Codigo", S."ID_Catalogo_Sede",
           S."Fecha_Hora_Prevista", S."Empresa_Visitante",
           CAST(R."Apellido_Paterno" || COALESCE(' ' || R."Apellido_Materno", '') || ', ' || R."Nombres" AS VARCHAR),
           "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_ETIQUETA_DOCUMENTO"(TD."ID_Tipo_Documento"), PE."Numero_Documento",
           CAST(PE."Apellido_Paterno" || COALESCE(' ' || PE."Apellido_Materno", '') || ', ' || PE."Nombres" AS VARCHAR),
           P."Estado",
           CAST(CASE P."Estado" WHEN 'ESPERADA' THEN 'POR_INGRESAR' WHEN 'DENTRO' THEN 'DENTRO' WHEN 'SALIO' THEN 'SALIERON'
                                ELSE 'DENEGADOS_NO_VINIERON' END AS VARCHAR),
           P."Fecha_Hora_Ingreso", P."Fecha_Hora_Salida",
           P."Acceso_Restringido", P."Trae_Equipos", P."Trae_Herramientas",
           S."Exige_SCTR", S."Exige_EPP",
           CAST((SELECT STRING_AGG(ZA."Descripcion", ', ' ORDER BY ZA."Orden", ZA."ID_Catalogo_Zona_Acceso")
                   FROM "CAF_Solicitud_Zona" Z
                   JOIN "Catalogo_Zona_Acceso" ZA ON ZA."ID_Catalogo_Zona_Acceso" = Z."ID_Catalogo_Zona_Acceso"
                  WHERE Z."ID_Solicitud" = S."ID_Solicitud" AND Z."Eliminado" = 'N') AS VARCHAR),
           CAST(TX."Descripcion" AS VARCHAR),
           CAST('N' AS CHAR(1)),   -- consulta: sin verificación
           CAST("ERP_CAF_FN_FRANJA_ESTADO"(S."ID_Solicitud", CAST(CURRENT_TIMESTAMP AS TIMESTAMP)) AS VARCHAR),
           CAST(TX."Codigo" AS VARCHAR)
      FROM "CAF_Solicitud" S
      LEFT JOIN "Catalogo_Tipo_Acceso" TX ON TX."ID_Catalogo_Tipo_Acceso" = S."ID_Catalogo_Tipo_Acceso"
      JOIN "CAF_Solicitud_Persona" P ON P."ID_Solicitud" = S."ID_Solicitud" AND P."Eliminado" = 'N' AND P."Aprobacion" = 'APROBADA'
      JOIN "CAF_Persona_Externa" PE ON PE."ID_Persona_Externa" = P."ID_Persona_Externa"
      LEFT JOIN "CAF_GOVERNANCE"."Catalogo_Tipo_Documento" TD ON TD."ID_Tipo_Documento" = PE."ID_Tipo_Documento"
      LEFT JOIN "CAF_GOVERNANCE"."Personal" R ON R."ID_Personal" = S."ID_Personal_Responsable"
     WHERE S."Eliminado" = 'N' AND S."Estado" <> 'CANCELADA'
       AND (CASE WHEN "ERP_CAF_FN_ES_FRANJA"(S."ID_Solicitud") = 'Y'   -- D-227: contratista por franja: algún día autorizado dentro del rango
                 THEN EXISTS (SELECT 1 FROM "CAF_Solicitud_Dia" D WHERE D."ID_Solicitud" = S."ID_Solicitud" AND D."Eliminado" = 'N'
                                 AND ("HV_Fecha_Desde" IS NULL OR D."Fecha" >= "HV_Fecha_Desde") AND ("HV_Fecha_Hasta" IS NULL OR D."Fecha" <= "HV_Fecha_Hasta"))
                 ELSE (("HV_Fecha_Desde" IS NULL OR CAST(S."Fecha_Hora_Prevista" AS DATE) >= "HV_Fecha_Desde")
                   AND ("HV_Fecha_Hasta" IS NULL OR CAST(S."Fecha_Hora_Prevista" AS DATE) <= "HV_Fecha_Hasta")) END)
       AND ("HV_ID_Catalogo_Sede" IS NULL OR S."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede")
       AND ("ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_PORTERIA_REGISTRAR', S."ID_Catalogo_Sede") = 'Y'
            OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_PORTERIA_VER', S."ID_Catalogo_Sede") = 'Y')
       AND (LENGTH(lv_txt) = 0
            OR LOWER(PE."Numero_Documento") LIKE '%' || lv_txt || '%'
            OR "ERP_CAF_FN_NORMALIZAR"(PE."Apellido_Paterno" || ' ' || COALESCE(PE."Apellido_Materno", '') || ' ' || PE."Nombres") LIKE '%' || lv_txt || '%'
            OR "ERP_CAF_FN_NORMALIZAR"(S."Empresa_Visitante") LIKE '%' || lv_txt || '%')
     ORDER BY S."Fecha_Hora_Prevista", S."Empresa_Visitante", P."ID_Solicitud_Persona"
     LIMIT 500;
END;
$$;

-- Name: ERP_CAF_SOLICITUD_VIGILANCIA_LISTAR(bigint, bigint, date, character varying, character varying); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_VIGILANCIA_LISTAR"("HV_UsuarioID" bigint, "HV_ID_Catalogo_Sede" bigint DEFAULT NULL::bigint, "HV_Fecha" date DEFAULT NULL::date, "HV_Texto" character varying DEFAULT NULL::character varying, "HV_Grupo" character varying DEFAULT NULL::character varying) RETURNS TABLE("ID_Solicitud_Persona" bigint, "ID_Solicitud" bigint, "Codigo" character varying, "ID_Catalogo_Sede" bigint, "Fecha_Hora_Prevista" timestamp without time zone, "Empresa_Visitante" character varying, "Responsable_Nombre" character varying, "Tipo_Documento" character varying, "Numero_Documento" character varying, "Persona_Nombre" character varying, "Estado" character varying, "Grupo" character varying, "Fecha_Hora_Ingreso" timestamp without time zone, "Fecha_Hora_Salida" timestamp without time zone, "Acceso_Restringido" character, "Trae_Equipos" character, "Trae_Herramientas" character, "Exige_SCTR" character, "Exige_EPP" character, "Zonas_Nombres" character varying, "Tipo_Acceso" character varying, "Verificada" character, "Franja_Estado" character varying, "Tipo_Acceso_Codigo" character varying)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE
    lv_fecha DATE         := COALESCE("HV_Fecha", CURRENT_DATE);
    lv_txt   VARCHAR(300) := "ERP_CAF_FN_NORMALIZAR"(TRIM(COALESCE("HV_Texto", '')));
    lv_grupo VARCHAR(30)  := UPPER(TRIM(COALESCE("HV_Grupo", 'TODOS')));
BEGIN
    -- V1.7 2026-11-16 (D-245): + Modo_Ingreso (CON / SIN ingreso vehicular, null si Almacén aún no confirma): Vigilancia sabe cuándo aplica la salida anticipada
    -- V1.6 2026-11-11 (D-233): + Tipo_Acceso_Codigo y Empresa_Destino_Codigo (etiquetas de tipo y de empresa que recibe)
    -- V1.5 2026-11-09 (D-227): contratista por franja: aparece en cada día autorizado; con texto de búsqueda también hoy aunque
    --   no sea día autorizado (llegada fuera de franja). + Franja_Estado (NA / DENTRO / FUERA según el momento actual)
    -- V1.4 2026-11-09 (D-225): + Es_Transportista y Verificada; el estado operativo de la entrega viaja en TODAS sus personas
    -- V1.3 2026-11-06: + Tipo_Acceso (filtro por tipo en pantalla)
    -- V1.2 2026-11-06: + quien sigue DENTRO de una entrega con CIERRE_FORZADO (salida tardía)
    IF LENGTH(lv_grupo) = 0 THEN lv_grupo := 'TODOS'; END IF;
    RETURN QUERY
    SELECT P."ID_Solicitud_Persona", S."ID_Solicitud", S."Codigo", S."ID_Catalogo_Sede",
           S."Fecha_Hora_Prevista", S."Empresa_Visitante",
           CAST(R."Apellido_Paterno" || COALESCE(' ' || R."Apellido_Materno", '') || ', ' || R."Nombres" AS VARCHAR),
           "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_FN_ETIQUETA_DOCUMENTO"(TD."ID_Tipo_Documento"), PE."Numero_Documento",
           CAST(PE."Apellido_Paterno" || COALESCE(' ' || PE."Apellido_Materno", '') || ', ' || PE."Nombres" AS VARCHAR),
           P."Estado",
           CAST(CASE P."Estado" WHEN 'ESPERADA' THEN 'POR_INGRESAR' WHEN 'DENTRO' THEN 'DENTRO' WHEN 'SALIO' THEN 'SALIERON'
                                ELSE 'DENEGADOS_NO_VINIERON' END AS VARCHAR),
           P."Fecha_Hora_Ingreso", P."Fecha_Hora_Salida",
           P."Acceso_Restringido", P."Trae_Equipos", P."Trae_Herramientas",
           S."Exige_SCTR", S."Exige_EPP",
           CAST((SELECT STRING_AGG(ZA."Descripcion", ', ' ORDER BY ZA."Orden", ZA."ID_Catalogo_Zona_Acceso")
                   FROM "CAF_Solicitud_Zona" Z
                   JOIN "Catalogo_Zona_Acceso" ZA ON ZA."ID_Catalogo_Zona_Acceso" = Z."ID_Catalogo_Zona_Acceso"
                  WHERE Z."ID_Solicitud" = S."ID_Solicitud" AND Z."Eliminado" = 'N') AS VARCHAR),
           CAST(TX."Descripcion" AS VARCHAR),
           CAST(CASE WHEN P."Fecha_Verificacion" IS NOT NULL THEN 'Y' ELSE 'N' END AS CHAR(1)),
           CAST("ERP_CAF_FN_FRANJA_ESTADO"(S."ID_Solicitud", CAST(CURRENT_TIMESTAMP AS TIMESTAMP)) AS VARCHAR),
           CAST(TX."Codigo" AS VARCHAR)
      FROM "CAF_Solicitud" S
      LEFT JOIN "Catalogo_Tipo_Acceso" TX ON TX."ID_Catalogo_Tipo_Acceso" = S."ID_Catalogo_Tipo_Acceso"
      JOIN "CAF_Solicitud_Persona" P ON P."ID_Solicitud" = S."ID_Solicitud" AND P."Eliminado" = 'N' AND P."Aprobacion" = 'APROBADA'
      JOIN "CAF_Persona_Externa" PE ON PE."ID_Persona_Externa" = P."ID_Persona_Externa"
      LEFT JOIN "CAF_GOVERNANCE"."Catalogo_Tipo_Documento" TD ON TD."ID_Tipo_Documento" = PE."ID_Tipo_Documento"
      LEFT JOIN "CAF_GOVERNANCE"."Personal" R ON R."ID_Personal" = S."ID_Personal_Responsable"
     WHERE S."Eliminado" = 'N' AND S."Estado" <> 'CANCELADA'
       AND (CASE WHEN "ERP_CAF_FN_ES_FRANJA"(S."ID_Solicitud") = 'Y'
                 THEN (EXISTS (SELECT 1 FROM "CAF_Solicitud_Dia" D WHERE D."ID_Solicitud" = S."ID_Solicitud" AND D."Eliminado" = 'N' AND D."Fecha" = lv_fecha)
                       OR (lv_fecha = CURRENT_DATE AND LENGTH(lv_txt) > 0
                           AND EXISTS (SELECT 1 FROM "CAF_Solicitud_Dia" D WHERE D."ID_Solicitud" = S."ID_Solicitud" AND D."Eliminado" = 'N' AND D."Fecha" >= CURRENT_DATE)))
                 ELSE CAST(S."Fecha_Hora_Prevista" AS DATE) = lv_fecha END)
       AND ("HV_ID_Catalogo_Sede" IS NULL OR S."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede")
       AND ("ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_PORTERIA_REGISTRAR', S."ID_Catalogo_Sede") = 'Y'
            OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_PORTERIA_VER', S."ID_Catalogo_Sede") = 'Y')
       AND (lv_grupo = 'TODOS'
            OR (lv_grupo = 'POR_INGRESAR' AND P."Estado" = 'ESPERADA')
            OR (lv_grupo = 'DENTRO'       AND P."Estado" = 'DENTRO')
            OR (lv_grupo = 'SALIERON'     AND P."Estado" = 'SALIO')
            OR (lv_grupo = 'DENEGADOS_NO_VINIERON' AND P."Estado" IN ('DENEGADA','NO_SE_PRESENTO')))
       AND (LENGTH(lv_txt) = 0
            OR LOWER(PE."Numero_Documento") LIKE '%' || lv_txt || '%'
            OR "ERP_CAF_FN_NORMALIZAR"(PE."Apellido_Paterno" || ' ' || COALESCE(PE."Apellido_Materno", '') || ' ' || PE."Nombres") LIKE '%' || lv_txt || '%'
            OR "ERP_CAF_FN_NORMALIZAR"(S."Empresa_Visitante") LIKE '%' || lv_txt || '%')
     ORDER BY S."Fecha_Hora_Prevista", S."Empresa_Visitante", P."ID_Solicitud_Persona";
END;
$$;

-- Name: ERP_CAF_SOLICITUD_VIGILANCIA_NO_AUTORIZADA_BUSCAR(bigint, bigint, date, character varying); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SOLICITUD_VIGILANCIA_NO_AUTORIZADA_BUSCAR"("HV_UsuarioID" bigint, "HV_ID_Catalogo_Sede" bigint, "HV_Fecha" date, "HV_Texto" character varying) RETURNS TABLE("Codigo" character varying, "Persona_Nombre" character varying, "Numero_Documento" character varying, "Empresa_Visitante" character varying, "Motivo_Codigo" character varying, "Motivo_Texto" character varying)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE
    lv_fecha DATE         := COALESCE("HV_Fecha", CURRENT_DATE);
    lv_txt   VARCHAR(300) := "ERP_CAF_FN_NORMALIZAR"(TRIM(COALESCE("HV_Texto", '')));
BEGIN
    -- V1.0 2026-10-17
    IF LENGTH(lv_txt) < 3 THEN RETURN; END IF;
    RETURN QUERY
    SELECT S."Codigo",
           CAST(PE."Apellido_Paterno" || COALESCE(' ' || PE."Apellido_Materno", '') || ', ' || PE."Nombres" AS VARCHAR),
           PE."Numero_Documento", S."Empresa_Visitante",
           CAST(CASE WHEN S."Estado" IN ('CANCELADA','VENCIDA') THEN S."Estado" ELSE P."Aprobacion" END AS VARCHAR),
           CAST(CASE WHEN S."Estado" = 'CANCELADA' THEN 'La solicitud fue cancelada.'
                     WHEN S."Estado" = 'VENCIDA' THEN 'La solicitud venció sin que nadie la aprobara.'
                     WHEN P."Aprobacion" = 'PENDIENTE' THEN 'Su solicitud está pendiente de aprobación.'
                     WHEN P."Aprobacion" = 'OBSERVADA' THEN 'Su solicitud fue observada y aún no se corrige.'
                     WHEN P."Aprobacion" = 'RECHAZADA' THEN 'Su ingreso fue rechazado.'
                     WHEN P."Aprobacion" = 'RETIRADA'  THEN 'Fue retirada de la solicitud.'
                END AS VARCHAR)
      FROM "CAF_Solicitud" S
      JOIN "CAF_Solicitud_Persona" P ON P."ID_Solicitud" = S."ID_Solicitud" AND P."Eliminado" = 'N'
      JOIN "CAF_Persona_Externa" PE ON PE."ID_Persona_Externa" = P."ID_Persona_Externa"
     WHERE S."Eliminado" = 'N' AND CAST(S."Fecha_Hora_Prevista" AS DATE) = lv_fecha
       AND S."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede"
       AND (S."Estado" IN ('CANCELADA','VENCIDA') OR P."Aprobacion" <> 'APROBADA')
       AND ("ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_PORTERIA_REGISTRAR', S."ID_Catalogo_Sede") = 'Y'
            OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_PORTERIA_VER', S."ID_Catalogo_Sede") = 'Y')
       AND (LOWER(PE."Numero_Documento") LIKE '%' || lv_txt || '%'
            OR "ERP_CAF_FN_NORMALIZAR"(PE."Apellido_Paterno" || ' ' || COALESCE(PE."Apellido_Materno", '') || ' ' || PE."Nombres") LIKE '%' || lv_txt || '%')
     ORDER BY S."Codigo", P."ID_Solicitud_Persona";
END;
$$;

-- Name: ERP_CAF_SUBTIPO_ACTUALIZAR(bigint, character varying, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SUBTIPO_ACTUALIZAR"(IN "HV_ID_Tipo_Acceso_Subtipo" bigint, IN "HV_Descripcion" character varying, IN "HV_Orden" bigint, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_n INT;
BEGIN
    -- V1.0 2026-11-12
    "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_SUBTIPO_ACTUALIZAR';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN; END IF;
        IF TRIM(COALESCE("HV_Descripcion", '')) = '' THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Escriba el nombre del subtipo.'; RETURN; END IF;
        SELECT COUNT(*) INTO lv_n FROM "Tipo_Acceso_Subtipo" WHERE "ID_Tipo_Acceso_Subtipo" = "HV_ID_Tipo_Acceso_Subtipo" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El subtipo no existe.'; RETURN; END IF;
        UPDATE "Tipo_Acceso_Subtipo" SET "Descripcion" = TRIM("HV_Descripcion"), "Orden" = COALESCE("HV_Orden", "Orden"),
               "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Tipo_Acceso_Subtipo" = "HV_ID_Tipo_Acceso_Subtipo";
        "HV_Codigo_Resp" := 100; "HV_Mensaje" := 'Subtipo actualizado.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_SUBTIPO_ACTUALIZAR';
    END;
END;
$$;

-- Name: ERP_CAF_SUBTIPO_CREAR(bigint, character varying, character varying, bigint, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SUBTIPO_CREAR"(IN "HV_ID_Catalogo_Tipo_Acceso" bigint, IN "HV_Codigo" character varying, IN "HV_Descripcion" character varying, IN "HV_ID_Subtipo_Copiar" bigint, IN "HV_UsuarioID" bigint, INOUT "HV_ID_Subtipo_Result" bigint DEFAULT NULL::bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $_$
DECLARE
    lv_n      INT;
    lv_cod    VARCHAR(50);
    lv_desc   VARCHAR(200);
    lv_primer BOOLEAN;
    lv_id     BIGINT;
    lv_orden  BIGINT;
BEGIN
    -- V1.0 2026-11-12
    "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_SUBTIPO_CREAR'; "HV_ID_Subtipo_Result" := NULL;
    BEGIN
        lv_cod  := UPPER(TRIM(COALESCE("HV_Codigo", '')));
        lv_desc := TRIM(COALESCE("HV_Descripcion", ''));
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN; END IF;
        IF lv_cod !~ '^[A-Z][A-Z0-9_]{1,49}$' THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El código admite letras, números y guion bajo (2 a 50), empezando por letra.'; RETURN; END IF;
        IF lv_desc = '' THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Escriba el nombre del subtipo.'; RETURN; END IF;
        SELECT COUNT(*) INTO lv_n FROM "Catalogo_Tipo_Acceso" WHERE "ID_Catalogo_Tipo_Acceso" = "HV_ID_Catalogo_Tipo_Acceso" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El tipo de ingreso no existe.'; RETURN; END IF;
        SELECT COUNT(*) INTO lv_n FROM "Tipo_Acceso_Subtipo" WHERE "ID_Catalogo_Tipo_Acceso" = "HV_ID_Catalogo_Tipo_Acceso" AND "Codigo" = lv_cod;
        IF lv_n > 0 THEN "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'Ya existe un subtipo con ese código en este tipo de ingreso.'; RETURN; END IF;
        SELECT COUNT(*) INTO lv_n FROM "Tipo_Acceso_Subtipo" WHERE "ID_Catalogo_Tipo_Acceso" = "HV_ID_Catalogo_Tipo_Acceso" AND "Eliminado" = 'N' AND "Activo" = 'Y';
        lv_primer := (lv_n = 0);
        IF "HV_ID_Subtipo_Copiar" IS NOT NULL AND NOT lv_primer THEN
            SELECT COUNT(*) INTO lv_n FROM "Tipo_Acceso_Subtipo"
             WHERE "ID_Tipo_Acceso_Subtipo" = "HV_ID_Subtipo_Copiar" AND "ID_Catalogo_Tipo_Acceso" = "HV_ID_Catalogo_Tipo_Acceso" AND "Eliminado" = 'N';
            IF lv_n = 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El subtipo del que se copia el checklist no pertenece a este tipo de ingreso.'; RETURN; END IF;
        END IF;

        SELECT COALESCE(MAX("Orden"), 0) + 1 INTO lv_orden FROM "Tipo_Acceso_Subtipo" WHERE "ID_Catalogo_Tipo_Acceso" = "HV_ID_Catalogo_Tipo_Acceso";
        INSERT INTO "Tipo_Acceso_Subtipo" ("ID_Catalogo_Tipo_Acceso","Codigo","Descripcion","Orden","Es_Predeterminado","UsuarioID_Create")
        VALUES ("HV_ID_Catalogo_Tipo_Acceso", lv_cod, lv_desc, lv_orden, CASE WHEN lv_primer THEN 'Y' ELSE 'N' END, "HV_UsuarioID")
        RETURNING "ID_Tipo_Acceso_Subtipo" INTO lv_id;

        IF lv_primer THEN
            -- El checklist «de todo el tipo» pasa a este subtipo y las personas ya registradas son de este subtipo
            UPDATE "Tipo_Acceso_Item_Checklist" SET "ID_Tipo_Acceso_Subtipo" = lv_id, "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
             WHERE "ID_Catalogo_Tipo_Acceso" = "HV_ID_Catalogo_Tipo_Acceso" AND "ID_Tipo_Acceso_Subtipo" IS NULL;
            UPDATE "CAF_Solicitud_Persona" P SET "ID_Tipo_Acceso_Subtipo" = lv_id
              FROM "CAF_Solicitud" S
             WHERE S."ID_Solicitud" = P."ID_Solicitud" AND S."ID_Catalogo_Tipo_Acceso" = "HV_ID_Catalogo_Tipo_Acceso" AND P."ID_Tipo_Acceso_Subtipo" IS NULL;
        ELSIF "HV_ID_Subtipo_Copiar" IS NOT NULL THEN
            INSERT INTO "Tipo_Acceso_Item_Checklist" ("ID_Catalogo_Tipo_Acceso","ID_Catalogo_Item_Checklist","ID_Tipo_Acceso_Subtipo","UsuarioID_Create")
            SELECT O."ID_Catalogo_Tipo_Acceso", O."ID_Catalogo_Item_Checklist", lv_id, "HV_UsuarioID"
              FROM "Tipo_Acceso_Item_Checklist" O
             WHERE O."ID_Tipo_Acceso_Subtipo" = "HV_ID_Subtipo_Copiar" AND O."Eliminado" = 'N';
        END IF;

        "HV_ID_Subtipo_Result" := lv_id; "HV_Codigo_Resp" := 100; "HV_Mensaje" := 'Subtipo creado.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_SUBTIPO_CREAR'; "HV_ID_Subtipo_Result" := NULL;
    END;
END;
$_$;

-- Name: ERP_CAF_SUBTIPO_ESTADO(bigint, character, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SUBTIPO_ESTADO"(IN "HV_ID_Tipo_Acceso_Subtipo" bigint, IN "HV_Activo" character, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_cod  VARCHAR(50);
    lv_pred CHAR(1);
    lv_n    INT;
BEGIN
    -- V1.0 2026-11-12
    "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_SUBTIPO_ESTADO';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN; END IF;
        IF "HV_Activo" IS NULL OR "HV_Activo" NOT IN ('Y','N') THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Estado no válido.'; RETURN; END IF;
        SELECT "Codigo", "Es_Predeterminado" INTO lv_cod, lv_pred FROM "Tipo_Acceso_Subtipo" WHERE "ID_Tipo_Acceso_Subtipo" = "HV_ID_Tipo_Acceso_Subtipo" AND "Eliminado" = 'N';
        IF lv_cod IS NULL THEN "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El subtipo no existe.'; RETURN; END IF;
        IF "HV_Activo" = 'N' THEN
            IF lv_pred = 'Y' THEN "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'Es el subtipo predeterminado: marque antes otro como predeterminado.'; RETURN; END IF;
        END IF;
        UPDATE "Tipo_Acceso_Subtipo" SET "Activo" = "HV_Activo", "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Tipo_Acceso_Subtipo" = "HV_ID_Tipo_Acceso_Subtipo";
        "HV_Codigo_Resp" := 100; "HV_Mensaje" := CASE WHEN "HV_Activo" = 'Y' THEN 'Subtipo activado.' ELSE 'Subtipo desactivado.' END;
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_SUBTIPO_ESTADO';
    END;
END;
$$;

-- Name: ERP_CAF_SUBTIPO_LISTAR(character); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SUBTIPO_LISTAR"("HV_Incluir_Inactivos" character DEFAULT 'N'::bpchar) RETURNS TABLE("ID_Tipo_Acceso_Subtipo" bigint, "ID_Catalogo_Tipo_Acceso" bigint, "Codigo" character varying, "Descripcion" character varying, "Orden" bigint, "Activo" character, "Es_Predeterminado" character, "Es_Sistema" character, "Personas" bigint)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.1 2026-11-12 (D-234: + Orden, Activo, Es_Predeterminado, Es_Sistema, Personas) · V1.0 2026-11-11
    RETURN QUERY
    SELECT X."ID_Tipo_Acceso_Subtipo", X."ID_Catalogo_Tipo_Acceso", X."Codigo", X."Descripcion", X."Orden", X."Activo", X."Es_Predeterminado",
           CAST('N' AS CHAR(1)),
           CAST((SELECT COUNT(*) FROM "CAF_Solicitud_Persona" P WHERE P."ID_Tipo_Acceso_Subtipo" = X."ID_Tipo_Acceso_Subtipo") AS BIGINT)
      FROM "Tipo_Acceso_Subtipo" X
     WHERE X."Eliminado" = 'N' AND (X."Activo" = 'Y' OR COALESCE("HV_Incluir_Inactivos", 'N') = 'Y')
     ORDER BY X."ID_Catalogo_Tipo_Acceso", X."Orden", X."ID_Tipo_Acceso_Subtipo";
END;
$$;

-- Name: ERP_CAF_SUBTIPO_PREDETERMINADO(bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_SUBTIPO_PREDETERMINADO"(IN "HV_ID_Tipo_Acceso_Subtipo" bigint, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_tipo BIGINT;
    lv_act  CHAR(1);
BEGIN
    -- V1.0 2026-11-12
    "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_SUBTIPO_PREDETERMINADO';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN; END IF;
        SELECT "ID_Catalogo_Tipo_Acceso", "Activo" INTO lv_tipo, lv_act FROM "Tipo_Acceso_Subtipo" WHERE "ID_Tipo_Acceso_Subtipo" = "HV_ID_Tipo_Acceso_Subtipo" AND "Eliminado" = 'N';
        IF lv_tipo IS NULL THEN "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El subtipo no existe.'; RETURN; END IF;
        IF lv_act <> 'Y' THEN "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'Active el subtipo antes de marcarlo como predeterminado.'; RETURN; END IF;
        UPDATE "Tipo_Acceso_Subtipo" SET "Es_Predeterminado" = 'N', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Catalogo_Tipo_Acceso" = lv_tipo AND "Es_Predeterminado" = 'Y' AND "ID_Tipo_Acceso_Subtipo" <> "HV_ID_Tipo_Acceso_Subtipo";
        UPDATE "Tipo_Acceso_Subtipo" SET "Es_Predeterminado" = 'Y', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Tipo_Acceso_Subtipo" = "HV_ID_Tipo_Acceso_Subtipo";
        "HV_Codigo_Resp" := 100; "HV_Mensaje" := 'Subtipo predeterminado actualizado.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_SUBTIPO_PREDETERMINADO';
    END;
END;
$$;

-- Name: ERP_CAF_TIPO_ACCESO_ADMIN_LISTAR(); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_TIPO_ACCESO_ADMIN_LISTAR"() RETURNS TABLE("ID_Catalogo_Tipo_Acceso" bigint, "Codigo" character varying, "Descripcion" character varying, "Requiere_Aprobacion" character, "Disponible" character, "Orden" bigint, "Activo" character, "Subtipos" character varying, "Pasos" bigint, "Items" bigint, "Solicitudes" bigint)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-11-11
    RETURN QUERY
    SELECT T."ID_Catalogo_Tipo_Acceso", T."Codigo", T."Descripcion", T."Requiere_Aprobacion", T."Disponible", T."Orden", T."Activo",
           CAST((SELECT STRING_AGG(X."Descripcion", ', ' ORDER BY X."Orden", X."ID_Tipo_Acceso_Subtipo") FROM "Tipo_Acceso_Subtipo" X
                  WHERE X."ID_Catalogo_Tipo_Acceso" = T."ID_Catalogo_Tipo_Acceso" AND X."Eliminado" = 'N' AND X."Activo" = 'Y') AS VARCHAR),
           CAST((SELECT COUNT(*) FROM "Tipo_Acceso_Paso_Aprobacion" P WHERE P."ID_Catalogo_Tipo_Acceso" = T."ID_Catalogo_Tipo_Acceso" AND P."Eliminado" = 'N') AS BIGINT),
           CAST((SELECT COUNT(*) FROM "Tipo_Acceso_Item_Checklist" I WHERE I."ID_Catalogo_Tipo_Acceso" = T."ID_Catalogo_Tipo_Acceso" AND I."Eliminado" = 'N') AS BIGINT),
           CAST((SELECT COUNT(*) FROM "CAF_Solicitud" S WHERE S."ID_Catalogo_Tipo_Acceso" = T."ID_Catalogo_Tipo_Acceso") AS BIGINT)
      FROM "Catalogo_Tipo_Acceso" T
     WHERE T."Eliminado" = 'N'
     ORDER BY T."Orden", T."ID_Catalogo_Tipo_Acceso";
END;
$$;

-- Name: ERP_CAF_TIPO_ACCESO_PASO_ACTUALIZAR(bigint, bigint, character varying, character varying, bigint, character, character, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_TIPO_ACCESO_PASO_ACTUALIZAR"(IN "HV_ID_Tipo_Acceso_Paso_Aprobacion" bigint, IN "HV_Orden" bigint, IN "HV_Descripcion" character varying, IN "HV_Alcance" character varying, IN "HV_ID_Rol" bigint, IN "HV_Obligatorio" character, IN "HV_Activo" character, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_n          INT := 0;
    lv_decisiones INT := 0;
    lv_alcance    VARCHAR(20);
BEGIN
    -- V1.0 2026-10-16
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_TIPO_ACCESO_PASO_ACTUALIZAR';
    BEGIN
        IF "HV_Descripcion" IS NULL OR LENGTH(TRIM("HV_Descripcion")) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La descripción es obligatoria.'; RETURN;
        END IF;
        IF "HV_Orden" IS NULL OR "HV_Orden" < 1 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El orden debe ser 1 o más.'; RETURN;
        END IF;
        IF COALESCE("HV_Alcance",'PERSONA') NOT IN ('PERSONA','SOLICITUD') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El alcance debe ser PERSONA o SOLICITUD.'; RETURN;
        END IF;
        IF COALESCE("HV_Obligatorio",'Y') NOT IN ('Y','N') OR COALESCE("HV_Activo",'Y') NOT IN ('Y','N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Obligatorio y Activo deben ser Y o N.'; RETURN;
        END IF;
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*), MAX("Alcance") INTO lv_n, lv_alcance FROM "Tipo_Acceso_Paso_Aprobacion"
         WHERE "ID_Tipo_Acceso_Paso_Aprobacion" = "HV_ID_Tipo_Acceso_Paso_Aprobacion" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El paso no existe o ya fue quitado.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_decisiones FROM "CAF_Solicitud_Decision"
         WHERE "ID_Tipo_Acceso_Paso_Aprobacion" = "HV_ID_Tipo_Acceso_Paso_Aprobacion" AND "Eliminado" = 'N';
        IF lv_decisiones > 0 AND lv_alcance <> COALESCE("HV_Alcance", lv_alcance) THEN
            "HV_Codigo_Resp" := 101;
            "HV_Mensaje" := 'Ya tiene ' || lv_decisiones || ' decisiones: no se puede cambiar su alcance.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_n FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol"
         WHERE "ID_Rol" = "HV_ID_Rol" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El rol que aprueba no existe.'; RETURN;
        END IF;

        UPDATE "Tipo_Acceso_Paso_Aprobacion"
           SET "Orden" = "HV_Orden", "Descripcion" = TRIM("HV_Descripcion"),
               "Alcance" = COALESCE("HV_Alcance", "Alcance"), "ID_Rol" = "HV_ID_Rol",
               "Obligatorio" = COALESCE("HV_Obligatorio",'Y'), "Activo" = COALESCE("HV_Activo",'Y'),
               "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Tipo_Acceso_Paso_Aprobacion" = "HV_ID_Tipo_Acceso_Paso_Aprobacion";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Paso de aprobación actualizado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_TIPO_ACCESO_PASO_ACTUALIZAR';
    END;
END;
$$;

-- Name: ERP_CAF_TIPO_ACCESO_PASO_AGREGAR(bigint, bigint, character varying, character varying, character varying, character varying, bigint, character varying, character, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_TIPO_ACCESO_PASO_AGREGAR"(IN "HV_ID_Catalogo_Tipo_Acceso" bigint, IN "HV_Orden" bigint, IN "HV_Codigo" character varying, IN "HV_Descripcion" character varying, IN "HV_Alcance" character varying, IN "HV_Tipo_Aprobador" character varying, IN "HV_ID_Rol" bigint, IN "HV_Condicion" character varying, IN "HV_Obligatorio" character, IN "HV_UsuarioID_Create" bigint, INOUT "HV_ID_Tipo_Acceso_Paso_Aprobacion_Result" bigint DEFAULT NULL::bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_n INT := 0;
BEGIN
    -- V1.0 2026-10-16
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_TIPO_ACCESO_PASO_AGREGAR';
    "HV_ID_Tipo_Acceso_Paso_Aprobacion_Result" := 0;
    BEGIN
        IF "HV_Codigo" IS NULL OR LENGTH(TRIM("HV_Codigo")) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El código del paso es obligatorio.'; RETURN;
        END IF;
        IF "HV_Descripcion" IS NULL OR LENGTH(TRIM("HV_Descripcion")) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La descripción es obligatoria.'; RETURN;
        END IF;
        IF "HV_Orden" IS NULL OR "HV_Orden" < 1 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El orden debe ser 1 o más.'; RETURN;
        END IF;
        IF COALESCE("HV_Alcance",'PERSONA') NOT IN ('PERSONA','SOLICITUD') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El alcance debe ser PERSONA o SOLICITUD.'; RETURN;
        END IF;
        IF COALESCE("HV_Tipo_Aprobador",'ROL') NOT IN ('ROL') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Tipo de aprobador no admitido todavía.'; RETURN;
        END IF;
        IF COALESCE("HV_Condicion",'SIEMPRE') NOT IN ('SIEMPRE') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Condición no admitida todavía.'; RETURN;
        END IF;
        IF COALESCE("HV_Obligatorio",'Y') NOT IN ('Y','N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Obligatorio debe ser Y o N.'; RETURN;
        END IF;
        IF "HV_UsuarioID_Create" IS NULL OR "HV_UsuarioID_Create" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_n FROM "Catalogo_Tipo_Acceso"
         WHERE "ID_Catalogo_Tipo_Acceso" = "HV_ID_Catalogo_Tipo_Acceso" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El tipo de acceso no existe.'; RETURN;
        END IF;

        IF COALESCE("HV_Tipo_Aprobador",'ROL') = 'ROL' THEN
            SELECT COUNT(*) INTO lv_n FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol"
             WHERE "ID_Rol" = "HV_ID_Rol" AND "Eliminado" = 'N';
            IF lv_n = 0 THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El rol que aprueba no existe o está inactivo.'; RETURN;
            END IF;
        END IF;

        SELECT COUNT(*) INTO lv_n FROM "Tipo_Acceso_Paso_Aprobacion"
         WHERE "ID_Catalogo_Tipo_Acceso" = "HV_ID_Catalogo_Tipo_Acceso"
           AND UPPER(TRIM("Codigo")) = UPPER(TRIM("HV_Codigo"));
        IF lv_n > 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Ese tipo de acceso ya tiene un paso con ese código.'; RETURN;
        END IF;

        INSERT INTO "Tipo_Acceso_Paso_Aprobacion"
          ("ID_Catalogo_Tipo_Acceso","Orden","Codigo","Descripcion","Alcance","Tipo_Aprobador","ID_Rol","Condicion","Obligatorio","UsuarioID_Create")
        VALUES ("HV_ID_Catalogo_Tipo_Acceso", "HV_Orden", UPPER(TRIM("HV_Codigo")), TRIM("HV_Descripcion"),
                COALESCE("HV_Alcance",'PERSONA'), COALESCE("HV_Tipo_Aprobador",'ROL'), "HV_ID_Rol",
                COALESCE("HV_Condicion",'SIEMPRE'), COALESCE("HV_Obligatorio",'Y'), "HV_UsuarioID_Create")
        RETURNING "ID_Tipo_Acceso_Paso_Aprobacion" INTO "HV_ID_Tipo_Acceso_Paso_Aprobacion_Result";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Paso de aprobación agregado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_TIPO_ACCESO_PASO_AGREGAR';
        "HV_ID_Tipo_Acceso_Paso_Aprobacion_Result" := 0;
    END;
END;
$$;

-- Name: ERP_CAF_TIPO_ACCESO_PASO_LISTAR_POR_PADRE(bigint, character); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_TIPO_ACCESO_PASO_LISTAR_POR_PADRE"("HV_ID_Catalogo_Tipo_Acceso" bigint, "HV_Incluir_Inactivos" character DEFAULT 'N'::bpchar) RETURNS TABLE("ID_Tipo_Acceso_Paso_Aprobacion" bigint, "ID_Catalogo_Tipo_Acceso" bigint, "Orden" bigint, "Codigo" character varying, "Descripcion" character varying, "Alcance" character varying, "Tipo_Aprobador" character varying, "ID_Rol" bigint, "Codigo_Licencia" character varying, "Rol" character varying, "Condicion" character varying, "Obligatorio" character, "Activo" character, "CreateDate" timestamp without time zone)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-16
    RETURN QUERY
    SELECT T0."ID_Tipo_Acceso_Paso_Aprobacion", T0."ID_Catalogo_Tipo_Acceso", T0."Orden",
           T0."Codigo", T0."Descripcion", T0."Alcance", T0."Tipo_Aprobador",
           T0."ID_Rol", L."Codigo", L."Descripcion",
           T0."Condicion", T0."Obligatorio", T0."Activo", T0."CreateDate"
      FROM "Tipo_Acceso_Paso_Aprobacion" T0
      LEFT JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" L ON L."ID_Rol" = T0."ID_Rol"
     WHERE T0."ID_Catalogo_Tipo_Acceso" = "HV_ID_Catalogo_Tipo_Acceso"
       AND T0."Eliminado" = 'N'
       AND ("HV_Incluir_Inactivos" = 'Y' OR T0."Activo" = 'Y')
     ORDER BY T0."Orden", T0."Codigo";
END;
$$;

-- Name: ERP_CAF_TIPO_ACCESO_PASO_QUITAR(bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_TIPO_ACCESO_PASO_QUITAR"(IN "HV_ID_Tipo_Acceso_Paso_Aprobacion" bigint, IN "HV_UsuarioID_Update" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_n          INT := 0;
    lv_tipo       BIGINT;
    lv_decisiones INT := 0;
    lv_quedan     INT := 0;
    lv_disponible CHAR(1);
BEGIN
    -- V1.0 2026-10-16
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_TIPO_ACCESO_PASO_QUITAR';
    BEGIN
        IF "HV_UsuarioID_Update" IS NULL OR "HV_UsuarioID_Update" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        SELECT COUNT(*), MAX("ID_Catalogo_Tipo_Acceso") INTO lv_n, lv_tipo
          FROM "Tipo_Acceso_Paso_Aprobacion"
         WHERE "ID_Tipo_Acceso_Paso_Aprobacion" = "HV_ID_Tipo_Acceso_Paso_Aprobacion" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El paso no existe o ya fue quitado.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_decisiones FROM "CAF_Solicitud_Decision"
         WHERE "ID_Tipo_Acceso_Paso_Aprobacion" = "HV_ID_Tipo_Acceso_Paso_Aprobacion" AND "Eliminado" = 'N';
        IF lv_decisiones > 0 THEN
            "HV_Codigo_Resp" := 101;
            "HV_Mensaje" := 'Tiene ' || lv_decisiones || ' decisiones registradas. Desactívelo en vez de quitarlo.'; RETURN;
        END IF;

        SELECT MAX("Disponible") INTO lv_disponible FROM "Catalogo_Tipo_Acceso"
         WHERE "ID_Catalogo_Tipo_Acceso" = lv_tipo;
        SELECT COUNT(*) INTO lv_quedan FROM "Tipo_Acceso_Paso_Aprobacion"
         WHERE "ID_Catalogo_Tipo_Acceso" = lv_tipo AND "Eliminado" = 'N' AND "Activo" = 'Y' AND "Obligatorio" = 'Y'
           AND "ID_Tipo_Acceso_Paso_Aprobacion" <> "HV_ID_Tipo_Acceso_Paso_Aprobacion";
        IF lv_disponible = 'Y' AND lv_quedan = 0 THEN
            "HV_Codigo_Resp" := 101;
            "HV_Mensaje" := 'Es el único paso obligatorio de un tipo de acceso disponible; no se puede quitar.'; RETURN;
        END IF;

        UPDATE "Tipo_Acceso_Paso_Aprobacion"
           SET "Eliminado" = 'Y', "UsuarioID_Update" = "HV_UsuarioID_Update", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Tipo_Acceso_Paso_Aprobacion" = "HV_ID_Tipo_Acceso_Paso_Aprobacion";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Paso de aprobación quitado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_TIPO_ACCESO_PASO_QUITAR';
    END;
END;
$$;

-- Name: ERP_CAF_TIPO_ACCESO_PREPARAR(bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CAF_TIPO_ACCESO_PREPARAR"(IN "HV_ID_Catalogo_Tipo_Acceso" bigint, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_n    INT := 0;
    lv_base BIGINT;
BEGIN
    -- V1.0 2026-11-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_TIPO_ACCESO_PREPARAR';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        SELECT COUNT(*) INTO lv_n FROM "Catalogo_Tipo_Acceso" WHERE "ID_Catalogo_Tipo_Acceso" = "HV_ID_Catalogo_Tipo_Acceso" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El tipo de ingreso no existe.'; RETURN; END IF;
        SELECT MAX("ID_Catalogo_Tipo_Acceso") INTO lv_base FROM "Catalogo_Tipo_Acceso" WHERE "Codigo" = 'VISITA_EXTERNA' AND "Eliminado" = 'N';
        IF lv_base IS NULL OR lv_base = "HV_ID_Catalogo_Tipo_Acceso" THEN
            "HV_Codigo_Resp" := 100; "HV_Mensaje" := 'Nada que preparar.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_n FROM "Tipo_Acceso_Paso_Aprobacion" WHERE "ID_Catalogo_Tipo_Acceso" = "HV_ID_Catalogo_Tipo_Acceso" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN
            INSERT INTO "Tipo_Acceso_Paso_Aprobacion" ("ID_Catalogo_Tipo_Acceso","Orden","Codigo","Descripcion","Alcance","Tipo_Aprobador","ID_Rol","Condicion","Obligatorio","Activo","UsuarioID_Create")
            SELECT "HV_ID_Catalogo_Tipo_Acceso", P."Orden", P."Codigo", P."Descripcion", P."Alcance", P."Tipo_Aprobador", P."ID_Rol", P."Condicion", P."Obligatorio", P."Activo", "HV_UsuarioID"
              FROM "Tipo_Acceso_Paso_Aprobacion" P
             WHERE P."ID_Catalogo_Tipo_Acceso" = lv_base AND P."Eliminado" = 'N'
               AND NOT EXISTS (SELECT 1 FROM "Tipo_Acceso_Paso_Aprobacion" Q WHERE Q."ID_Catalogo_Tipo_Acceso" = "HV_ID_Catalogo_Tipo_Acceso" AND Q."Codigo" = P."Codigo");
        END IF;

        SELECT COUNT(*) INTO lv_n FROM "Tipo_Acceso_Item_Checklist" WHERE "ID_Catalogo_Tipo_Acceso" = "HV_ID_Catalogo_Tipo_Acceso" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN
            INSERT INTO "Tipo_Acceso_Item_Checklist" ("ID_Catalogo_Tipo_Acceso","ID_Catalogo_Item_Checklist","UsuarioID_Create")
            SELECT "HV_ID_Catalogo_Tipo_Acceso", I."ID_Catalogo_Item_Checklist", "HV_UsuarioID"
              FROM "Tipo_Acceso_Item_Checklist" I
             WHERE I."ID_Catalogo_Tipo_Acceso" = lv_base AND I."Eliminado" = 'N' AND I."ID_Tipo_Acceso_Subtipo" IS NULL
               AND NOT EXISTS (SELECT 1 FROM "Tipo_Acceso_Item_Checklist" Q WHERE Q."ID_Catalogo_Tipo_Acceso" = "HV_ID_Catalogo_Tipo_Acceso" AND Q."ID_Catalogo_Item_Checklist" = I."ID_Catalogo_Item_Checklist");
        END IF;

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Tipo de ingreso preparado con los pasos y el checklist de Visita externa.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CAF_TIPO_ACCESO_PREPARAR';
    END;
END;
$$;

-- Name: ERP_CATALOGO_ITEM_CHECKLIST_ACTUALIZAR(bigint, character varying, character varying, character varying, character varying, character varying, character, bigint, character, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_ITEM_CHECKLIST_ACTUALIZAR"(IN "HV_ID_Catalogo_Item_Checklist" bigint, IN "HV_Codigo" character varying, IN "HV_Descripcion" character varying, IN "HV_Ayuda" character varying, IN "HV_Etapa" character varying, IN "HV_Condicion" character varying, IN "HV_Es_Critico" character, IN "HV_Orden" bigint, IN "HV_Activo" character, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_existe    INT := 0;
    lv_duplicado INT := 0;
    lv_usado     INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_ITEM_CHECKLIST_ACTUALIZAR';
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
        IF "HV_Etapa" IS NULL OR UPPER(TRIM("HV_Etapa")) NOT IN ('INGRESO','SALIDA') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La etapa debe ser INGRESO o SALIDA.'; RETURN;
        END IF;
        IF "HV_Condicion" IS NULL OR UPPER(TRIM("HV_Condicion")) NOT IN ('SIEMPRE','ZONA_EXIGE_SCTR','ZONA_EXIGE_EPP','TRAE_EQUIPOS','TRAE_HERRAMIENTAS','SOLO_PRINCIPAL') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La condición debe ser SIEMPRE, ZONA_EXIGE_SCTR, ZONA_EXIGE_EPP, TRAE_EQUIPOS, TRAE_HERRAMIENTAS o SOLO_PRINCIPAL.'; RETURN;
        END IF;
        IF COALESCE("HV_Es_Critico",'N') NOT IN ('Y','N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Es_Critico debe ser Y o N.'; RETURN;
        END IF;
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_existe FROM "Catalogo_Item_Checklist" WHERE "ID_Catalogo_Item_Checklist" = "HV_ID_Catalogo_Item_Checklist" AND "Eliminado" = 'N';
        IF lv_existe = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El registro no existe o ya fue eliminado.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_duplicado FROM "Catalogo_Item_Checklist"
         WHERE UPPER(TRIM("Codigo")) = UPPER(TRIM("HV_Codigo")) AND "ID_Catalogo_Item_Checklist" <> "HV_ID_Catalogo_Item_Checklist";
        IF lv_duplicado > 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Ya existe otro registro con ese código.'; RETURN;
        END IF;

        -- V1.1: la etapa no se cambia si el ítem ya se usó en algún registro (se alteraría el historial)
        SELECT COUNT(*) INTO lv_usado FROM "Catalogo_Item_Checklist" I
         WHERE I."ID_Catalogo_Item_Checklist" = "HV_ID_Catalogo_Item_Checklist" AND I."Etapa" <> UPPER(TRIM("HV_Etapa"))
           AND EXISTS (SELECT 1 FROM "CAF_Registro_Checklist" R WHERE R."ID_Catalogo_Item_Checklist" = I."ID_Catalogo_Item_Checklist");
        IF lv_usado > 0 THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'El ítem ya se usó en registros: no se puede cambiar su etapa. Desactívelo y cree otro.'; RETURN;
        END IF;

        UPDATE "Catalogo_Item_Checklist"
           SET "Codigo" = UPPER(TRIM("HV_Codigo")), "Descripcion" = TRIM("HV_Descripcion"), "Ayuda" = NULLIF(TRIM("HV_Ayuda"),''), "Etapa" = UPPER(TRIM("HV_Etapa")), "Condicion" = UPPER(TRIM("HV_Condicion")), "Es_Critico" = COALESCE("HV_Es_Critico",'N'), 
               "Orden" = COALESCE("HV_Orden",0), "Activo" = COALESCE("HV_Activo",'Y'),
               "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Catalogo_Item_Checklist" = "HV_ID_Catalogo_Item_Checklist";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Ítem de checklist actualizado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_ITEM_CHECKLIST_ACTUALIZAR';
    END;
END;
$$;

-- Name: ERP_CATALOGO_ITEM_CHECKLIST_CREAR(character varying, character varying, character varying, character varying, character varying, character, bigint, character, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_ITEM_CHECKLIST_CREAR"(IN "HV_Codigo" character varying, IN "HV_Descripcion" character varying, IN "HV_Ayuda" character varying, IN "HV_Etapa" character varying, IN "HV_Condicion" character varying, IN "HV_Es_Critico" character, IN "HV_Orden" bigint, IN "HV_Activo" character, IN "HV_UsuarioID_Create" bigint, INOUT "HV_ID_Catalogo_Item_Checklist_Result" bigint DEFAULT NULL::bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_duplicado INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_ITEM_CHECKLIST_CREAR';
    "HV_ID_Catalogo_Item_Checklist_Result" := 0;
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
        IF "HV_Etapa" IS NULL OR UPPER(TRIM("HV_Etapa")) NOT IN ('INGRESO','SALIDA') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La etapa debe ser INGRESO o SALIDA.'; RETURN;
        END IF;
        IF "HV_Condicion" IS NULL OR UPPER(TRIM("HV_Condicion")) NOT IN ('SIEMPRE','ZONA_EXIGE_SCTR','ZONA_EXIGE_EPP','TRAE_EQUIPOS','TRAE_HERRAMIENTAS','SOLO_PRINCIPAL') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La condición debe ser SIEMPRE, ZONA_EXIGE_SCTR, ZONA_EXIGE_EPP, TRAE_EQUIPOS, TRAE_HERRAMIENTAS o SOLO_PRINCIPAL.'; RETURN;
        END IF;
        IF COALESCE("HV_Es_Critico",'N') NOT IN ('Y','N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Es_Critico debe ser Y o N.'; RETURN;
        END IF;
        IF "HV_UsuarioID_Create" IS NULL OR "HV_UsuarioID_Create" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_duplicado FROM "Catalogo_Item_Checklist"
         WHERE UPPER(TRIM("Codigo")) = UPPER(TRIM("HV_Codigo"));
        IF lv_duplicado > 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Ya existe un registro con ese código (puede estar eliminado).'; RETURN;
        END IF;

        INSERT INTO "Catalogo_Item_Checklist" ("Codigo","Descripcion","Ayuda","Etapa","Condicion","Es_Critico","Orden","Activo","UsuarioID_Create")
        VALUES (UPPER(TRIM("HV_Codigo")), TRIM("HV_Descripcion"), NULLIF(TRIM("HV_Ayuda"),''), UPPER(TRIM("HV_Etapa")), UPPER(TRIM("HV_Condicion")), COALESCE("HV_Es_Critico",'N'), COALESCE("HV_Orden",0), COALESCE("HV_Activo",'Y'), "HV_UsuarioID_Create")
        RETURNING "ID_Catalogo_Item_Checklist" INTO "HV_ID_Catalogo_Item_Checklist_Result";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Ítem de checklist registrado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_ITEM_CHECKLIST_CREAR';
        "HV_ID_Catalogo_Item_Checklist_Result" := 0;
    END;
END;
$$;

-- Name: ERP_CATALOGO_ITEM_CHECKLIST_DETALLE(bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_ITEM_CHECKLIST_DETALLE"("HV_ID_Catalogo_Item_Checklist" bigint) RETURNS TABLE("ID_Catalogo" bigint, "Codigo" character varying, "Descripcion" character varying, "Tipo_Entidad" character varying, "Ayuda" character varying, "Etapa" character varying, "Condicion" character varying, "Es_Critico" character, "Orden" bigint, "Activo" character, "Eliminado" character, "UsuarioID_Create" bigint, "Nombre_Usuario" character varying, "UsuarioID_Update" bigint, "CreateDate" timestamp without time zone, "UpdateDate" timestamp without time zone)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Catalogo_Item_Checklist", T0."Codigo", T0."Descripcion", CAST(NULL AS VARCHAR), T0."Ayuda", T0."Etapa", T0."Condicion", T0."Es_Critico", T0."Orden", T0."Activo", T0."Eliminado",
           T0."UsuarioID_Create",
           CAST(CASE WHEN T0."UsuarioID_Create" = 0 THEN 'Sistema' ELSE T1."Nombres" || ' ' || T1."Apellido_Paterno" END AS VARCHAR),
           T0."UsuarioID_Update", T0."CreateDate", T0."UpdateDate"
      FROM "Catalogo_Item_Checklist" T0
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" T1 ON T1."UsuarioID" = T0."UsuarioID_Create"
     WHERE T0."ID_Catalogo_Item_Checklist" = "HV_ID_Catalogo_Item_Checklist";
END;
$$;

-- Name: ERP_CATALOGO_ITEM_CHECKLIST_DROPDOWN(character varying); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_ITEM_CHECKLIST_DROPDOWN"("HV_Etapa" character varying DEFAULT NULL::character varying) RETURNS TABLE("ID_Catalogo" bigint, "Codigo" character varying, "Descripcion" character varying, "Ayuda" character varying, "Etapa" character varying, "Condicion" character varying, "Es_Critico" character)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE
    lv_etapa VARCHAR(10) := '%';
BEGIN
    -- V1.0 2026-10-11
    IF LENGTH(TRIM("HV_Etapa")) > 0 THEN
        lv_etapa := UPPER(TRIM("HV_Etapa"));
    END IF;
    RETURN QUERY
    SELECT T0."ID_Catalogo_Item_Checklist", T0."Codigo", T0."Descripcion", T0."Ayuda", T0."Etapa", T0."Condicion", T0."Es_Critico"
      FROM "Catalogo_Item_Checklist" T0
     WHERE T0."Eliminado" = 'N' AND T0."Activo" = 'Y' AND T0."Etapa" LIKE lv_etapa
     ORDER BY T0."Etapa", T0."Orden", T0."Codigo";
END;
$$;

-- Name: ERP_CATALOGO_ITEM_CHECKLIST_ELIMINAR(bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_ITEM_CHECKLIST_ELIMINAR"(IN "HV_ID_Catalogo_Item_Checklist" bigint, IN "HV_UsuarioID_Update" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_existe INT := 0;
    lv_en_uso INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_ITEM_CHECKLIST_ELIMINAR';
    BEGIN
        IF "HV_UsuarioID_Update" IS NULL OR "HV_UsuarioID_Update" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_existe FROM "Catalogo_Item_Checklist" WHERE "ID_Catalogo_Item_Checklist" = "HV_ID_Catalogo_Item_Checklist" AND "Eliminado" = 'N';
        IF lv_existe = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El registro no existe o ya fue eliminado.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_en_uso FROM "Tipo_Acceso_Item_Checklist" WHERE "ID_Catalogo_Item_Checklist" = "HV_ID_Catalogo_Item_Checklist" AND "Eliminado" = 'N';
        IF lv_en_uso > 0 THEN
            "HV_Codigo_Resp" := 101;
            "HV_Mensaje" := 'Está en uso por ' || lv_en_uso || ' tipo(s) de acceso. Desactívelo en vez de eliminarlo.'; RETURN;
        END IF;
        -- Uso por tablas de los Hitos 2 a 4 (CAF_Registro_Checklist): se agrega aquí cuando existan.

        UPDATE "Catalogo_Item_Checklist"
           SET "Eliminado" = 'Y', "UsuarioID_Update" = "HV_UsuarioID_Update", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Catalogo_Item_Checklist" = "HV_ID_Catalogo_Item_Checklist";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Ítem de checklist eliminado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_ITEM_CHECKLIST_ELIMINAR';
    END;
END;
$$;

-- Name: ERP_CATALOGO_ITEM_CHECKLIST_LISTAR(character); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_ITEM_CHECKLIST_LISTAR"("HV_Incluir_Eliminados" character DEFAULT 'N'::bpchar) RETURNS TABLE("ID_Catalogo" bigint, "Codigo" character varying, "Descripcion" character varying, "Tipo_Entidad" character varying, "Ayuda" character varying, "Etapa" character varying, "Condicion" character varying, "Es_Critico" character, "Orden" bigint, "Activo" character, "Eliminado" character, "UsuarioID_Create" bigint, "Nombre_Usuario" character varying, "UsuarioID_Update" bigint, "CreateDate" timestamp without time zone, "UpdateDate" timestamp without time zone)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Catalogo_Item_Checklist", T0."Codigo", T0."Descripcion", CAST(NULL AS VARCHAR), T0."Ayuda", T0."Etapa", T0."Condicion", T0."Es_Critico", T0."Orden", T0."Activo", T0."Eliminado",
           T0."UsuarioID_Create",
           CAST(CASE WHEN T0."UsuarioID_Create" = 0 THEN 'Sistema' ELSE T1."Nombres" || ' ' || T1."Apellido_Paterno" END AS VARCHAR),
           T0."UsuarioID_Update", T0."CreateDate", T0."UpdateDate"
      FROM "Catalogo_Item_Checklist" T0
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" T1 ON T1."UsuarioID" = T0."UsuarioID_Create"
     WHERE ("HV_Incluir_Eliminados" = 'Y' OR T0."Eliminado" = 'N')
     ORDER BY T0."Etapa", T0."Orden", T0."Codigo";
END;
$$;

-- Name: ERP_CATALOGO_MOTIVO_VISITA_ACTUALIZAR(bigint, character varying, character varying, character, bigint, character, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_MOTIVO_VISITA_ACTUALIZAR"(IN "HV_ID_Catalogo_Motivo_Visita" bigint, IN "HV_Codigo" character varying, IN "HV_Descripcion" character varying, IN "HV_Es_Otro" character, IN "HV_Orden" bigint, IN "HV_Activo" character, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_existe    INT := 0;
    lv_duplicado INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_MOTIVO_VISITA_ACTUALIZAR';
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
        IF COALESCE("HV_Es_Otro",'N') NOT IN ('Y','N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Es_Otro debe ser Y o N.'; RETURN;
        END IF;
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_existe FROM "Catalogo_Motivo_Visita" WHERE "ID_Catalogo_Motivo_Visita" = "HV_ID_Catalogo_Motivo_Visita" AND "Eliminado" = 'N';
        IF lv_existe = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El registro no existe o ya fue eliminado.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_duplicado FROM "Catalogo_Motivo_Visita"
         WHERE UPPER(TRIM("Codigo")) = UPPER(TRIM("HV_Codigo")) AND "ID_Catalogo_Motivo_Visita" <> "HV_ID_Catalogo_Motivo_Visita";
        IF lv_duplicado > 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Ya existe otro registro con ese código.'; RETURN;
        END IF;

        UPDATE "Catalogo_Motivo_Visita"
           SET "Codigo" = UPPER(TRIM("HV_Codigo")), "Descripcion" = TRIM("HV_Descripcion"), "Es_Otro" = COALESCE("HV_Es_Otro",'N'), 
               "Orden" = COALESCE("HV_Orden",0), "Activo" = COALESCE("HV_Activo",'Y'),
               "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Catalogo_Motivo_Visita" = "HV_ID_Catalogo_Motivo_Visita";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Motivo de visita actualizado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_MOTIVO_VISITA_ACTUALIZAR';
    END;
END;
$$;

-- Name: ERP_CATALOGO_MOTIVO_VISITA_CREAR(character varying, character varying, character, bigint, character, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_MOTIVO_VISITA_CREAR"(IN "HV_Codigo" character varying, IN "HV_Descripcion" character varying, IN "HV_Es_Otro" character, IN "HV_Orden" bigint, IN "HV_Activo" character, IN "HV_UsuarioID_Create" bigint, INOUT "HV_ID_Catalogo_Motivo_Visita_Result" bigint DEFAULT NULL::bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_duplicado INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_MOTIVO_VISITA_CREAR';
    "HV_ID_Catalogo_Motivo_Visita_Result" := 0;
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
        IF COALESCE("HV_Es_Otro",'N') NOT IN ('Y','N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Es_Otro debe ser Y o N.'; RETURN;
        END IF;
        IF "HV_UsuarioID_Create" IS NULL OR "HV_UsuarioID_Create" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_duplicado FROM "Catalogo_Motivo_Visita"
         WHERE UPPER(TRIM("Codigo")) = UPPER(TRIM("HV_Codigo"));
        IF lv_duplicado > 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Ya existe un registro con ese código (puede estar eliminado).'; RETURN;
        END IF;

        INSERT INTO "Catalogo_Motivo_Visita" ("Codigo","Descripcion","Es_Otro","Orden","Activo","UsuarioID_Create")
        VALUES (UPPER(TRIM("HV_Codigo")), TRIM("HV_Descripcion"), COALESCE("HV_Es_Otro",'N'), COALESCE("HV_Orden",0), COALESCE("HV_Activo",'Y'), "HV_UsuarioID_Create")
        RETURNING "ID_Catalogo_Motivo_Visita" INTO "HV_ID_Catalogo_Motivo_Visita_Result";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Motivo de visita registrado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_MOTIVO_VISITA_CREAR';
        "HV_ID_Catalogo_Motivo_Visita_Result" := 0;
    END;
END;
$$;

-- Name: ERP_CATALOGO_MOTIVO_VISITA_DETALLE(bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_MOTIVO_VISITA_DETALLE"("HV_ID_Catalogo_Motivo_Visita" bigint) RETURNS TABLE("ID_Catalogo" bigint, "Codigo" character varying, "Descripcion" character varying, "Tipo_Entidad" character varying, "Es_Otro" character, "Orden" bigint, "Activo" character, "Eliminado" character, "UsuarioID_Create" bigint, "Nombre_Usuario" character varying, "UsuarioID_Update" bigint, "CreateDate" timestamp without time zone, "UpdateDate" timestamp without time zone)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Catalogo_Motivo_Visita", T0."Codigo", T0."Descripcion", CAST(NULL AS VARCHAR), T0."Es_Otro", T0."Orden", T0."Activo", T0."Eliminado",
           T0."UsuarioID_Create",
           CAST(CASE WHEN T0."UsuarioID_Create" = 0 THEN 'Sistema' ELSE T1."Nombres" || ' ' || T1."Apellido_Paterno" END AS VARCHAR),
           T0."UsuarioID_Update", T0."CreateDate", T0."UpdateDate"
      FROM "Catalogo_Motivo_Visita" T0
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" T1 ON T1."UsuarioID" = T0."UsuarioID_Create"
     WHERE T0."ID_Catalogo_Motivo_Visita" = "HV_ID_Catalogo_Motivo_Visita";
END;
$$;

-- Name: ERP_CATALOGO_MOTIVO_VISITA_DROPDOWN(); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_MOTIVO_VISITA_DROPDOWN"() RETURNS TABLE("ID_Catalogo" bigint, "Codigo" character varying, "Descripcion" character varying, "Es_Otro" character)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Catalogo_Motivo_Visita", T0."Codigo", T0."Descripcion", T0."Es_Otro"
      FROM "Catalogo_Motivo_Visita" T0
     WHERE T0."Eliminado" = 'N' AND T0."Activo" = 'Y'
     ORDER BY T0."Orden", T0."Codigo";
END;
$$;

-- Name: ERP_CATALOGO_MOTIVO_VISITA_ELIMINAR(bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_MOTIVO_VISITA_ELIMINAR"(IN "HV_ID_Catalogo_Motivo_Visita" bigint, IN "HV_UsuarioID_Update" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_existe INT := 0;
    lv_en_uso INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_MOTIVO_VISITA_ELIMINAR';
    BEGIN
        IF "HV_UsuarioID_Update" IS NULL OR "HV_UsuarioID_Update" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_existe FROM "Catalogo_Motivo_Visita" WHERE "ID_Catalogo_Motivo_Visita" = "HV_ID_Catalogo_Motivo_Visita" AND "Eliminado" = 'N';
        IF lv_existe = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El registro no existe o ya fue eliminado.'; RETURN;
        END IF;

        -- Uso por tablas de los Hitos 2 a 4 (CAF_Solicitud): se agrega aquí cuando existan.

        UPDATE "Catalogo_Motivo_Visita"
           SET "Eliminado" = 'Y', "UsuarioID_Update" = "HV_UsuarioID_Update", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Catalogo_Motivo_Visita" = "HV_ID_Catalogo_Motivo_Visita";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Motivo de visita eliminado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_MOTIVO_VISITA_ELIMINAR';
    END;
END;
$$;

-- Name: ERP_CATALOGO_MOTIVO_VISITA_LISTAR(character); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_MOTIVO_VISITA_LISTAR"("HV_Incluir_Eliminados" character DEFAULT 'N'::bpchar) RETURNS TABLE("ID_Catalogo" bigint, "Codigo" character varying, "Descripcion" character varying, "Tipo_Entidad" character varying, "Es_Otro" character, "Orden" bigint, "Activo" character, "Eliminado" character, "UsuarioID_Create" bigint, "Nombre_Usuario" character varying, "UsuarioID_Update" bigint, "CreateDate" timestamp without time zone, "UpdateDate" timestamp without time zone)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Catalogo_Motivo_Visita", T0."Codigo", T0."Descripcion", CAST(NULL AS VARCHAR), T0."Es_Otro", T0."Orden", T0."Activo", T0."Eliminado",
           T0."UsuarioID_Create",
           CAST(CASE WHEN T0."UsuarioID_Create" = 0 THEN 'Sistema' ELSE T1."Nombres" || ' ' || T1."Apellido_Paterno" END AS VARCHAR),
           T0."UsuarioID_Update", T0."CreateDate", T0."UpdateDate"
      FROM "Catalogo_Motivo_Visita" T0
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" T1 ON T1."UsuarioID" = T0."UsuarioID_Create"
     WHERE ("HV_Incluir_Eliminados" = 'Y' OR T0."Eliminado" = 'N')
     ORDER BY T0."Orden", T0."Codigo";
END;
$$;

-- Name: ERP_CATALOGO_TIPO_ACCESO_ACTUALIZAR(bigint, character varying, character varying, character, character, bigint, character, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_TIPO_ACCESO_ACTUALIZAR"(IN "HV_ID_Catalogo_Tipo_Acceso" bigint, IN "HV_Codigo" character varying, IN "HV_Descripcion" character varying, IN "HV_Requiere_Aprobacion" character, IN "HV_Disponible" character, IN "HV_Orden" bigint, IN "HV_Activo" character, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_existe    INT := 0;
    lv_duplicado INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_TIPO_ACCESO_ACTUALIZAR';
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
        IF COALESCE("HV_Requiere_Aprobacion",'Y') NOT IN ('Y','N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Requiere_Aprobacion debe ser Y o N.'; RETURN;
        END IF;
        IF COALESCE("HV_Disponible",'N') NOT IN ('Y','N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Disponible debe ser Y o N.'; RETURN;
        END IF;
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_existe FROM "Catalogo_Tipo_Acceso" WHERE "ID_Catalogo_Tipo_Acceso" = "HV_ID_Catalogo_Tipo_Acceso" AND "Eliminado" = 'N';
        IF lv_existe = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El registro no existe o ya fue eliminado.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_duplicado FROM "Catalogo_Tipo_Acceso"
         WHERE UPPER(TRIM("Codigo")) = UPPER(TRIM("HV_Codigo")) AND "ID_Catalogo_Tipo_Acceso" <> "HV_ID_Catalogo_Tipo_Acceso";
        IF lv_duplicado > 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Ya existe otro registro con ese código.'; RETURN;
        END IF;

        UPDATE "Catalogo_Tipo_Acceso"
           SET "Codigo" = UPPER(TRIM("HV_Codigo")), "Descripcion" = TRIM("HV_Descripcion"), "Requiere_Aprobacion" = COALESCE("HV_Requiere_Aprobacion",'Y'), "Disponible" = COALESCE("HV_Disponible",'N'), 
               "Orden" = COALESCE("HV_Orden",0), "Activo" = COALESCE("HV_Activo",'Y'),
               "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Catalogo_Tipo_Acceso" = "HV_ID_Catalogo_Tipo_Acceso";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Tipo de acceso actualizado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_TIPO_ACCESO_ACTUALIZAR';
    END;
END;
$$;

-- Name: ERP_CATALOGO_TIPO_ACCESO_CREAR(character varying, character varying, character, character, bigint, character, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_TIPO_ACCESO_CREAR"(IN "HV_Codigo" character varying, IN "HV_Descripcion" character varying, IN "HV_Requiere_Aprobacion" character, IN "HV_Disponible" character, IN "HV_Orden" bigint, IN "HV_Activo" character, IN "HV_UsuarioID_Create" bigint, INOUT "HV_ID_Catalogo_Tipo_Acceso_Result" bigint DEFAULT NULL::bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_duplicado INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_TIPO_ACCESO_CREAR';
    "HV_ID_Catalogo_Tipo_Acceso_Result" := 0;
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
        IF COALESCE("HV_Requiere_Aprobacion",'Y') NOT IN ('Y','N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Requiere_Aprobacion debe ser Y o N.'; RETURN;
        END IF;
        IF COALESCE("HV_Disponible",'N') NOT IN ('Y','N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Disponible debe ser Y o N.'; RETURN;
        END IF;
        IF "HV_UsuarioID_Create" IS NULL OR "HV_UsuarioID_Create" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_duplicado FROM "Catalogo_Tipo_Acceso"
         WHERE UPPER(TRIM("Codigo")) = UPPER(TRIM("HV_Codigo"));
        IF lv_duplicado > 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Ya existe un registro con ese código (puede estar eliminado).'; RETURN;
        END IF;

        INSERT INTO "Catalogo_Tipo_Acceso" ("Codigo","Descripcion","Requiere_Aprobacion","Disponible","Orden","Activo","UsuarioID_Create")
        VALUES (UPPER(TRIM("HV_Codigo")), TRIM("HV_Descripcion"), COALESCE("HV_Requiere_Aprobacion",'Y'), COALESCE("HV_Disponible",'N'), COALESCE("HV_Orden",0), COALESCE("HV_Activo",'Y'), "HV_UsuarioID_Create")
        RETURNING "ID_Catalogo_Tipo_Acceso" INTO "HV_ID_Catalogo_Tipo_Acceso_Result";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Tipo de acceso registrado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_TIPO_ACCESO_CREAR';
        "HV_ID_Catalogo_Tipo_Acceso_Result" := 0;
    END;
END;
$$;

-- Name: ERP_CATALOGO_TIPO_ACCESO_DETALLE(bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_TIPO_ACCESO_DETALLE"("HV_ID_Catalogo_Tipo_Acceso" bigint) RETURNS TABLE("ID_Catalogo" bigint, "Codigo" character varying, "Descripcion" character varying, "Tipo_Entidad" character varying, "Requiere_Aprobacion" character, "Disponible" character, "Orden" bigint, "Activo" character, "Eliminado" character, "UsuarioID_Create" bigint, "Nombre_Usuario" character varying, "UsuarioID_Update" bigint, "CreateDate" timestamp without time zone, "UpdateDate" timestamp without time zone)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Catalogo_Tipo_Acceso", T0."Codigo", T0."Descripcion", CAST(NULL AS VARCHAR), T0."Requiere_Aprobacion", T0."Disponible", T0."Orden", T0."Activo", T0."Eliminado",
           T0."UsuarioID_Create",
           CAST(CASE WHEN T0."UsuarioID_Create" = 0 THEN 'Sistema' ELSE T1."Nombres" || ' ' || T1."Apellido_Paterno" END AS VARCHAR),
           T0."UsuarioID_Update", T0."CreateDate", T0."UpdateDate"
      FROM "Catalogo_Tipo_Acceso" T0
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" T1 ON T1."UsuarioID" = T0."UsuarioID_Create"
     WHERE T0."ID_Catalogo_Tipo_Acceso" = "HV_ID_Catalogo_Tipo_Acceso";
END;
$$;

-- Name: ERP_CATALOGO_TIPO_ACCESO_DROPDOWN(); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_TIPO_ACCESO_DROPDOWN"() RETURNS TABLE("ID_Catalogo" bigint, "Codigo" character varying, "Descripcion" character varying, "Requiere_Aprobacion" character, "Disponible" character)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Catalogo_Tipo_Acceso", T0."Codigo", T0."Descripcion", T0."Requiere_Aprobacion", T0."Disponible"
      FROM "Catalogo_Tipo_Acceso" T0
     WHERE T0."Eliminado" = 'N' AND T0."Activo" = 'Y'
     ORDER BY T0."Orden", T0."Codigo";
END;
$$;

-- Name: ERP_CATALOGO_TIPO_ACCESO_ELIMINAR(bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_TIPO_ACCESO_ELIMINAR"(IN "HV_ID_Catalogo_Tipo_Acceso" bigint, IN "HV_UsuarioID_Update" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_existe INT := 0;
    lv_en_uso INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_TIPO_ACCESO_ELIMINAR';
    BEGIN
        IF "HV_UsuarioID_Update" IS NULL OR "HV_UsuarioID_Update" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_existe FROM "Catalogo_Tipo_Acceso" WHERE "ID_Catalogo_Tipo_Acceso" = "HV_ID_Catalogo_Tipo_Acceso" AND "Eliminado" = 'N';
        IF lv_existe = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El registro no existe o ya fue eliminado.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_en_uso FROM "Tipo_Acceso_Item_Checklist" WHERE "ID_Catalogo_Tipo_Acceso" = "HV_ID_Catalogo_Tipo_Acceso" AND "Eliminado" = 'N';
        IF lv_en_uso > 0 THEN
            "HV_Codigo_Resp" := 101;
            "HV_Mensaje" := 'Está en uso por ' || lv_en_uso || ' ítem(s) de checklist asignado(s). Desactívelo en vez de eliminarlo.'; RETURN;
        END IF;
        -- Uso por tablas de los Hitos 2 a 4 (CAF_Solicitud): se agrega aquí cuando existan.

        UPDATE "Catalogo_Tipo_Acceso"
           SET "Eliminado" = 'Y', "UsuarioID_Update" = "HV_UsuarioID_Update", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Catalogo_Tipo_Acceso" = "HV_ID_Catalogo_Tipo_Acceso";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Tipo de acceso eliminado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_TIPO_ACCESO_ELIMINAR';
    END;
END;
$$;

-- Name: ERP_CATALOGO_TIPO_ACCESO_LISTAR(character); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_TIPO_ACCESO_LISTAR"("HV_Incluir_Eliminados" character DEFAULT 'N'::bpchar) RETURNS TABLE("ID_Catalogo" bigint, "Codigo" character varying, "Descripcion" character varying, "Tipo_Entidad" character varying, "Requiere_Aprobacion" character, "Disponible" character, "Orden" bigint, "Activo" character, "Eliminado" character, "UsuarioID_Create" bigint, "Nombre_Usuario" character varying, "UsuarioID_Update" bigint, "CreateDate" timestamp without time zone, "UpdateDate" timestamp without time zone)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Catalogo_Tipo_Acceso", T0."Codigo", T0."Descripcion", CAST(NULL AS VARCHAR), T0."Requiere_Aprobacion", T0."Disponible", T0."Orden", T0."Activo", T0."Eliminado",
           T0."UsuarioID_Create",
           CAST(CASE WHEN T0."UsuarioID_Create" = 0 THEN 'Sistema' ELSE T1."Nombres" || ' ' || T1."Apellido_Paterno" END AS VARCHAR),
           T0."UsuarioID_Update", T0."CreateDate", T0."UpdateDate"
      FROM "Catalogo_Tipo_Acceso" T0
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" T1 ON T1."UsuarioID" = T0."UsuarioID_Create"
     WHERE ("HV_Incluir_Eliminados" = 'Y' OR T0."Eliminado" = 'N')
     ORDER BY T0."Orden", T0."Codigo";
END;
$$;

-- Name: ERP_CATALOGO_TIPO_INCIDENCIA_ACTUALIZAR(bigint, character varying, character varying, character, bigint, character, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_TIPO_INCIDENCIA_ACTUALIZAR"(IN "HV_ID_Catalogo_Tipo_Incidencia" bigint, IN "HV_Codigo" character varying, IN "HV_Descripcion" character varying, IN "HV_Es_Otro" character, IN "HV_Orden" bigint, IN "HV_Activo" character, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_existe    INT := 0;
    lv_duplicado INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_TIPO_INCIDENCIA_ACTUALIZAR';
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
        IF COALESCE("HV_Es_Otro",'N') NOT IN ('Y','N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Es_Otro debe ser Y o N.'; RETURN;
        END IF;
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_existe FROM "Catalogo_Tipo_Incidencia" WHERE "ID_Catalogo_Tipo_Incidencia" = "HV_ID_Catalogo_Tipo_Incidencia" AND "Eliminado" = 'N';
        IF lv_existe = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El registro no existe o ya fue eliminado.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_duplicado FROM "Catalogo_Tipo_Incidencia"
         WHERE UPPER(TRIM("Codigo")) = UPPER(TRIM("HV_Codigo")) AND "ID_Catalogo_Tipo_Incidencia" <> "HV_ID_Catalogo_Tipo_Incidencia";
        IF lv_duplicado > 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Ya existe otro registro con ese código.'; RETURN;
        END IF;

        UPDATE "Catalogo_Tipo_Incidencia"
           SET "Codigo" = UPPER(TRIM("HV_Codigo")), "Descripcion" = TRIM("HV_Descripcion"), "Es_Otro" = COALESCE("HV_Es_Otro",'N'), 
               "Orden" = COALESCE("HV_Orden",0), "Activo" = COALESCE("HV_Activo",'Y'),
               "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Catalogo_Tipo_Incidencia" = "HV_ID_Catalogo_Tipo_Incidencia";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Tipo de incidencia actualizado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_TIPO_INCIDENCIA_ACTUALIZAR';
    END;
END;
$$;

-- Name: ERP_CATALOGO_TIPO_INCIDENCIA_CREAR(character varying, character varying, character, bigint, character, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_TIPO_INCIDENCIA_CREAR"(IN "HV_Codigo" character varying, IN "HV_Descripcion" character varying, IN "HV_Es_Otro" character, IN "HV_Orden" bigint, IN "HV_Activo" character, IN "HV_UsuarioID_Create" bigint, INOUT "HV_ID_Catalogo_Tipo_Incidencia_Result" bigint DEFAULT NULL::bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_duplicado INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_TIPO_INCIDENCIA_CREAR';
    "HV_ID_Catalogo_Tipo_Incidencia_Result" := 0;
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
        IF COALESCE("HV_Es_Otro",'N') NOT IN ('Y','N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Es_Otro debe ser Y o N.'; RETURN;
        END IF;
        IF "HV_UsuarioID_Create" IS NULL OR "HV_UsuarioID_Create" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_duplicado FROM "Catalogo_Tipo_Incidencia"
         WHERE UPPER(TRIM("Codigo")) = UPPER(TRIM("HV_Codigo"));
        IF lv_duplicado > 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Ya existe un registro con ese código (puede estar eliminado).'; RETURN;
        END IF;

        INSERT INTO "Catalogo_Tipo_Incidencia" ("Codigo","Descripcion","Es_Otro","Orden","Activo","UsuarioID_Create")
        VALUES (UPPER(TRIM("HV_Codigo")), TRIM("HV_Descripcion"), COALESCE("HV_Es_Otro",'N'), COALESCE("HV_Orden",0), COALESCE("HV_Activo",'Y'), "HV_UsuarioID_Create")
        RETURNING "ID_Catalogo_Tipo_Incidencia" INTO "HV_ID_Catalogo_Tipo_Incidencia_Result";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Tipo de incidencia registrado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_TIPO_INCIDENCIA_CREAR';
        "HV_ID_Catalogo_Tipo_Incidencia_Result" := 0;
    END;
END;
$$;

-- Name: ERP_CATALOGO_TIPO_INCIDENCIA_DETALLE(bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_TIPO_INCIDENCIA_DETALLE"("HV_ID_Catalogo_Tipo_Incidencia" bigint) RETURNS TABLE("ID_Catalogo" bigint, "Codigo" character varying, "Descripcion" character varying, "Tipo_Entidad" character varying, "Es_Otro" character, "Orden" bigint, "Activo" character, "Eliminado" character, "UsuarioID_Create" bigint, "Nombre_Usuario" character varying, "UsuarioID_Update" bigint, "CreateDate" timestamp without time zone, "UpdateDate" timestamp without time zone)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Catalogo_Tipo_Incidencia", T0."Codigo", T0."Descripcion", CAST(NULL AS VARCHAR), T0."Es_Otro", T0."Orden", T0."Activo", T0."Eliminado",
           T0."UsuarioID_Create",
           CAST(CASE WHEN T0."UsuarioID_Create" = 0 THEN 'Sistema' ELSE T1."Nombres" || ' ' || T1."Apellido_Paterno" END AS VARCHAR),
           T0."UsuarioID_Update", T0."CreateDate", T0."UpdateDate"
      FROM "Catalogo_Tipo_Incidencia" T0
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" T1 ON T1."UsuarioID" = T0."UsuarioID_Create"
     WHERE T0."ID_Catalogo_Tipo_Incidencia" = "HV_ID_Catalogo_Tipo_Incidencia";
END;
$$;

-- Name: ERP_CATALOGO_TIPO_INCIDENCIA_DROPDOWN(); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_TIPO_INCIDENCIA_DROPDOWN"() RETURNS TABLE("ID_Catalogo" bigint, "Codigo" character varying, "Descripcion" character varying, "Es_Otro" character)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Catalogo_Tipo_Incidencia", T0."Codigo", T0."Descripcion", T0."Es_Otro"
      FROM "Catalogo_Tipo_Incidencia" T0
     WHERE T0."Eliminado" = 'N' AND T0."Activo" = 'Y'
     ORDER BY T0."Orden", T0."Codigo";
END;
$$;

-- Name: ERP_CATALOGO_TIPO_INCIDENCIA_ELIMINAR(bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_TIPO_INCIDENCIA_ELIMINAR"(IN "HV_ID_Catalogo_Tipo_Incidencia" bigint, IN "HV_UsuarioID_Update" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_existe INT := 0;
    lv_en_uso INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_TIPO_INCIDENCIA_ELIMINAR';
    BEGIN
        IF "HV_UsuarioID_Update" IS NULL OR "HV_UsuarioID_Update" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_existe FROM "Catalogo_Tipo_Incidencia" WHERE "ID_Catalogo_Tipo_Incidencia" = "HV_ID_Catalogo_Tipo_Incidencia" AND "Eliminado" = 'N';
        IF lv_existe = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El registro no existe o ya fue eliminado.'; RETURN;
        END IF;

        -- Uso por tablas de los Hitos 2 a 4 (CAF_Incidencia): se agrega aquí cuando existan.

        UPDATE "Catalogo_Tipo_Incidencia"
           SET "Eliminado" = 'Y', "UsuarioID_Update" = "HV_UsuarioID_Update", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Catalogo_Tipo_Incidencia" = "HV_ID_Catalogo_Tipo_Incidencia";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Tipo de incidencia eliminado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_TIPO_INCIDENCIA_ELIMINAR';
    END;
END;
$$;

-- Name: ERP_CATALOGO_TIPO_INCIDENCIA_LISTAR(character); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_TIPO_INCIDENCIA_LISTAR"("HV_Incluir_Eliminados" character DEFAULT 'N'::bpchar) RETURNS TABLE("ID_Catalogo" bigint, "Codigo" character varying, "Descripcion" character varying, "Tipo_Entidad" character varying, "Es_Otro" character, "Orden" bigint, "Activo" character, "Eliminado" character, "UsuarioID_Create" bigint, "Nombre_Usuario" character varying, "UsuarioID_Update" bigint, "CreateDate" timestamp without time zone, "UpdateDate" timestamp without time zone)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Catalogo_Tipo_Incidencia", T0."Codigo", T0."Descripcion", CAST(NULL AS VARCHAR), T0."Es_Otro", T0."Orden", T0."Activo", T0."Eliminado",
           T0."UsuarioID_Create",
           CAST(CASE WHEN T0."UsuarioID_Create" = 0 THEN 'Sistema' ELSE T1."Nombres" || ' ' || T1."Apellido_Paterno" END AS VARCHAR),
           T0."UsuarioID_Update", T0."CreateDate", T0."UpdateDate"
      FROM "Catalogo_Tipo_Incidencia" T0
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" T1 ON T1."UsuarioID" = T0."UsuarioID_Create"
     WHERE ("HV_Incluir_Eliminados" = 'Y' OR T0."Eliminado" = 'N')
     ORDER BY T0."Orden", T0."Codigo";
END;
$$;

-- Name: ERP_CATALOGO_TRATAMIENTO_DESVIACION_ACTUALIZAR(bigint, character varying, character varying, character, character, character varying, character varying, character, bigint, character, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_TRATAMIENTO_DESVIACION_ACTUALIZAR"(IN "HV_ID_Catalogo_Tratamiento_Desviacion" bigint, IN "HV_Codigo" character varying, IN "HV_Descripcion" character varying, IN "HV_Aplica_Ingreso" character, IN "HV_Aplica_Salida" character, IN "HV_Resultado_Ingreso" character varying, IN "HV_Resultado_Salida" character varying, IN "HV_Es_Otro" character, IN "HV_Orden" bigint, IN "HV_Activo" character, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_existe    INT := 0;
    lv_duplicado INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_TRATAMIENTO_DESVIACION_ACTUALIZAR';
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
        IF COALESCE("HV_Aplica_Ingreso",'N') NOT IN ('Y','N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Aplica_Ingreso debe ser Y o N.'; RETURN;
        END IF;
        IF COALESCE("HV_Aplica_Salida",'N') NOT IN ('Y','N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Aplica_Salida debe ser Y o N.'; RETURN;
        END IF;
        IF NULLIF(TRIM("HV_Resultado_Ingreso"),'') IS NOT NULL AND UPPER(TRIM("HV_Resultado_Ingreso")) NOT IN ('INGRESA','INGRESA_RESTRINGIDO','NO_INGRESA') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El resultado de ingreso debe ser INGRESA, INGRESA_RESTRINGIDO o NO_INGRESA.'; RETURN;
        END IF;
        IF NULLIF(TRIM("HV_Resultado_Salida"),'') IS NOT NULL AND UPPER(TRIM("HV_Resultado_Salida")) NOT IN ('SALE','SALE_RETIENE_ELEMENTO') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El resultado de salida debe ser SALE o SALE_RETIENE_ELEMENTO.'; RETURN;
        END IF;
        IF COALESCE("HV_Es_Otro",'N') NOT IN ('Y','N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Es_Otro debe ser Y o N.'; RETURN;
        END IF;
        IF COALESCE("HV_Aplica_Ingreso",'N') = 'N' AND COALESCE("HV_Aplica_Salida",'N') = 'N' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El tratamiento debe aplicar al ingreso, a la salida o a ambos.'; RETURN;
        END IF;
        IF COALESCE("HV_Aplica_Ingreso",'N') = 'N' AND NULLIF(TRIM("HV_Resultado_Ingreso"),'') IS NOT NULL THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Si no aplica al ingreso, no lleva resultado de ingreso.'; RETURN;
        END IF;
        IF COALESCE("HV_Aplica_Salida",'N') = 'N' AND NULLIF(TRIM("HV_Resultado_Salida"),'') IS NOT NULL THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Si no aplica a la salida, no lleva resultado de salida.'; RETURN;
        END IF;
        IF COALESCE("HV_Es_Otro",'N') = 'Y'
           AND (NULLIF(TRIM("HV_Resultado_Ingreso"),'') IS NOT NULL OR NULLIF(TRIM("HV_Resultado_Salida"),'') IS NOT NULL) THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El tratamiento "Otro" no lleva resultado fijo: Vigilancia lo elige al registrar.'; RETURN;
        END IF;
        IF COALESCE("HV_Es_Otro",'N') = 'N' AND COALESCE("HV_Aplica_Ingreso",'N') = 'Y' AND NULLIF(TRIM("HV_Resultado_Ingreso"),'') IS NULL THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Indique el resultado al ingreso.'; RETURN;
        END IF;
        IF COALESCE("HV_Es_Otro",'N') = 'N' AND COALESCE("HV_Aplica_Salida",'N') = 'Y' AND NULLIF(TRIM("HV_Resultado_Salida"),'') IS NULL THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Indique el resultado a la salida.'; RETURN;
        END IF;
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_existe FROM "Catalogo_Tratamiento_Desviacion" WHERE "ID_Catalogo_Tratamiento_Desviacion" = "HV_ID_Catalogo_Tratamiento_Desviacion" AND "Eliminado" = 'N';
        IF lv_existe = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El registro no existe o ya fue eliminado.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_duplicado FROM "Catalogo_Tratamiento_Desviacion"
         WHERE UPPER(TRIM("Codigo")) = UPPER(TRIM("HV_Codigo")) AND "ID_Catalogo_Tratamiento_Desviacion" <> "HV_ID_Catalogo_Tratamiento_Desviacion";
        IF lv_duplicado > 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Ya existe otro registro con ese código.'; RETURN;
        END IF;

        UPDATE "Catalogo_Tratamiento_Desviacion"
           SET "Codigo" = UPPER(TRIM("HV_Codigo")), "Descripcion" = TRIM("HV_Descripcion"), "Aplica_Ingreso" = COALESCE("HV_Aplica_Ingreso",'N'), "Aplica_Salida" = COALESCE("HV_Aplica_Salida",'N'), "Resultado_Ingreso" = NULLIF(UPPER(TRIM("HV_Resultado_Ingreso")),''), "Resultado_Salida" = NULLIF(UPPER(TRIM("HV_Resultado_Salida")),''), "Es_Otro" = COALESCE("HV_Es_Otro",'N'), 
               "Orden" = COALESCE("HV_Orden",0), "Activo" = COALESCE("HV_Activo",'Y'),
               "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Catalogo_Tratamiento_Desviacion" = "HV_ID_Catalogo_Tratamiento_Desviacion";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Tratamiento actualizado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_TRATAMIENTO_DESVIACION_ACTUALIZAR';
    END;
END;
$$;

-- Name: ERP_CATALOGO_TRATAMIENTO_DESVIACION_CREAR(character varying, character varying, character, character, character varying, character varying, character, bigint, character, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_TRATAMIENTO_DESVIACION_CREAR"(IN "HV_Codigo" character varying, IN "HV_Descripcion" character varying, IN "HV_Aplica_Ingreso" character, IN "HV_Aplica_Salida" character, IN "HV_Resultado_Ingreso" character varying, IN "HV_Resultado_Salida" character varying, IN "HV_Es_Otro" character, IN "HV_Orden" bigint, IN "HV_Activo" character, IN "HV_UsuarioID_Create" bigint, INOUT "HV_ID_Catalogo_Tratamiento_Desviacion_Result" bigint DEFAULT NULL::bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_duplicado INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_TRATAMIENTO_DESVIACION_CREAR';
    "HV_ID_Catalogo_Tratamiento_Desviacion_Result" := 0;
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
        IF COALESCE("HV_Aplica_Ingreso",'N') NOT IN ('Y','N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Aplica_Ingreso debe ser Y o N.'; RETURN;
        END IF;
        IF COALESCE("HV_Aplica_Salida",'N') NOT IN ('Y','N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Aplica_Salida debe ser Y o N.'; RETURN;
        END IF;
        IF NULLIF(TRIM("HV_Resultado_Ingreso"),'') IS NOT NULL AND UPPER(TRIM("HV_Resultado_Ingreso")) NOT IN ('INGRESA','INGRESA_RESTRINGIDO','NO_INGRESA') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El resultado de ingreso debe ser INGRESA, INGRESA_RESTRINGIDO o NO_INGRESA.'; RETURN;
        END IF;
        IF NULLIF(TRIM("HV_Resultado_Salida"),'') IS NOT NULL AND UPPER(TRIM("HV_Resultado_Salida")) NOT IN ('SALE','SALE_RETIENE_ELEMENTO') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El resultado de salida debe ser SALE o SALE_RETIENE_ELEMENTO.'; RETURN;
        END IF;
        IF COALESCE("HV_Es_Otro",'N') NOT IN ('Y','N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Es_Otro debe ser Y o N.'; RETURN;
        END IF;
        IF COALESCE("HV_Aplica_Ingreso",'N') = 'N' AND COALESCE("HV_Aplica_Salida",'N') = 'N' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El tratamiento debe aplicar al ingreso, a la salida o a ambos.'; RETURN;
        END IF;
        IF COALESCE("HV_Aplica_Ingreso",'N') = 'N' AND NULLIF(TRIM("HV_Resultado_Ingreso"),'') IS NOT NULL THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Si no aplica al ingreso, no lleva resultado de ingreso.'; RETURN;
        END IF;
        IF COALESCE("HV_Aplica_Salida",'N') = 'N' AND NULLIF(TRIM("HV_Resultado_Salida"),'') IS NOT NULL THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Si no aplica a la salida, no lleva resultado de salida.'; RETURN;
        END IF;
        IF COALESCE("HV_Es_Otro",'N') = 'Y'
           AND (NULLIF(TRIM("HV_Resultado_Ingreso"),'') IS NOT NULL OR NULLIF(TRIM("HV_Resultado_Salida"),'') IS NOT NULL) THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El tratamiento "Otro" no lleva resultado fijo: Vigilancia lo elige al registrar.'; RETURN;
        END IF;
        IF COALESCE("HV_Es_Otro",'N') = 'N' AND COALESCE("HV_Aplica_Ingreso",'N') = 'Y' AND NULLIF(TRIM("HV_Resultado_Ingreso"),'') IS NULL THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Indique el resultado al ingreso.'; RETURN;
        END IF;
        IF COALESCE("HV_Es_Otro",'N') = 'N' AND COALESCE("HV_Aplica_Salida",'N') = 'Y' AND NULLIF(TRIM("HV_Resultado_Salida"),'') IS NULL THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Indique el resultado a la salida.'; RETURN;
        END IF;
        IF "HV_UsuarioID_Create" IS NULL OR "HV_UsuarioID_Create" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_duplicado FROM "Catalogo_Tratamiento_Desviacion"
         WHERE UPPER(TRIM("Codigo")) = UPPER(TRIM("HV_Codigo"));
        IF lv_duplicado > 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Ya existe un registro con ese código (puede estar eliminado).'; RETURN;
        END IF;

        INSERT INTO "Catalogo_Tratamiento_Desviacion" ("Codigo","Descripcion","Aplica_Ingreso","Aplica_Salida","Resultado_Ingreso","Resultado_Salida","Es_Otro","Orden","Activo","UsuarioID_Create")
        VALUES (UPPER(TRIM("HV_Codigo")), TRIM("HV_Descripcion"), COALESCE("HV_Aplica_Ingreso",'N'), COALESCE("HV_Aplica_Salida",'N'), NULLIF(UPPER(TRIM("HV_Resultado_Ingreso")),''), NULLIF(UPPER(TRIM("HV_Resultado_Salida")),''), COALESCE("HV_Es_Otro",'N'), COALESCE("HV_Orden",0), COALESCE("HV_Activo",'Y'), "HV_UsuarioID_Create")
        RETURNING "ID_Catalogo_Tratamiento_Desviacion" INTO "HV_ID_Catalogo_Tratamiento_Desviacion_Result";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Tratamiento registrado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_TRATAMIENTO_DESVIACION_CREAR';
        "HV_ID_Catalogo_Tratamiento_Desviacion_Result" := 0;
    END;
END;
$$;

-- Name: ERP_CATALOGO_TRATAMIENTO_DESVIACION_DETALLE(bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_TRATAMIENTO_DESVIACION_DETALLE"("HV_ID_Catalogo_Tratamiento_Desviacion" bigint) RETURNS TABLE("ID_Catalogo" bigint, "Codigo" character varying, "Descripcion" character varying, "Tipo_Entidad" character varying, "Aplica_Ingreso" character, "Aplica_Salida" character, "Resultado_Ingreso" character varying, "Resultado_Salida" character varying, "Es_Otro" character, "Orden" bigint, "Activo" character, "Eliminado" character, "UsuarioID_Create" bigint, "Nombre_Usuario" character varying, "UsuarioID_Update" bigint, "CreateDate" timestamp without time zone, "UpdateDate" timestamp without time zone)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Catalogo_Tratamiento_Desviacion", T0."Codigo", T0."Descripcion", CAST(NULL AS VARCHAR), T0."Aplica_Ingreso", T0."Aplica_Salida", T0."Resultado_Ingreso", T0."Resultado_Salida", T0."Es_Otro", T0."Orden", T0."Activo", T0."Eliminado",
           T0."UsuarioID_Create",
           CAST(CASE WHEN T0."UsuarioID_Create" = 0 THEN 'Sistema' ELSE T1."Nombres" || ' ' || T1."Apellido_Paterno" END AS VARCHAR),
           T0."UsuarioID_Update", T0."CreateDate", T0."UpdateDate"
      FROM "Catalogo_Tratamiento_Desviacion" T0
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" T1 ON T1."UsuarioID" = T0."UsuarioID_Create"
     WHERE T0."ID_Catalogo_Tratamiento_Desviacion" = "HV_ID_Catalogo_Tratamiento_Desviacion";
END;
$$;

-- Name: ERP_CATALOGO_TRATAMIENTO_DESVIACION_DROPDOWN(character varying); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_TRATAMIENTO_DESVIACION_DROPDOWN"("HV_Etapa" character varying DEFAULT NULL::character varying) RETURNS TABLE("ID_Catalogo" bigint, "Codigo" character varying, "Descripcion" character varying, "Aplica_Ingreso" character, "Aplica_Salida" character, "Resultado_Ingreso" character varying, "Resultado_Salida" character varying, "Es_Otro" character)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
DECLARE
    lv_ingreso VARCHAR(1) := '%';
    lv_salida  VARCHAR(1) := '%';
BEGIN
    -- V1.0 2026-10-11
    IF UPPER(TRIM("HV_Etapa")) = 'INGRESO' THEN
        lv_ingreso := 'Y';
    ELSIF UPPER(TRIM("HV_Etapa")) = 'SALIDA' THEN
        lv_salida := 'Y';
    ELSIF LENGTH(TRIM("HV_Etapa")) > 0 THEN
        lv_ingreso := '~';   -- etapa desconocida: ninguna fila
    END IF;
    RETURN QUERY
    SELECT T0."ID_Catalogo_Tratamiento_Desviacion", T0."Codigo", T0."Descripcion", T0."Aplica_Ingreso", T0."Aplica_Salida", T0."Resultado_Ingreso", T0."Resultado_Salida", T0."Es_Otro"
      FROM "Catalogo_Tratamiento_Desviacion" T0
     WHERE T0."Eliminado" = 'N' AND T0."Activo" = 'Y' AND T0."Aplica_Ingreso" LIKE lv_ingreso AND T0."Aplica_Salida" LIKE lv_salida
     ORDER BY T0."Orden", T0."Codigo";
END;
$$;

-- Name: ERP_CATALOGO_TRATAMIENTO_DESVIACION_ELIMINAR(bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_TRATAMIENTO_DESVIACION_ELIMINAR"(IN "HV_ID_Catalogo_Tratamiento_Desviacion" bigint, IN "HV_UsuarioID_Update" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_existe INT := 0;
    lv_en_uso INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_TRATAMIENTO_DESVIACION_ELIMINAR';
    BEGIN
        IF "HV_UsuarioID_Update" IS NULL OR "HV_UsuarioID_Update" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_existe FROM "Catalogo_Tratamiento_Desviacion" WHERE "ID_Catalogo_Tratamiento_Desviacion" = "HV_ID_Catalogo_Tratamiento_Desviacion" AND "Eliminado" = 'N';
        IF lv_existe = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El registro no existe o ya fue eliminado.'; RETURN;
        END IF;

        -- Uso por tablas de los Hitos 2 a 4 (CAF_Desviacion): se agrega aquí cuando existan.

        UPDATE "Catalogo_Tratamiento_Desviacion"
           SET "Eliminado" = 'Y', "UsuarioID_Update" = "HV_UsuarioID_Update", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Catalogo_Tratamiento_Desviacion" = "HV_ID_Catalogo_Tratamiento_Desviacion";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Tratamiento eliminado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_TRATAMIENTO_DESVIACION_ELIMINAR';
    END;
END;
$$;

-- Name: ERP_CATALOGO_TRATAMIENTO_DESVIACION_LISTAR(character); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_TRATAMIENTO_DESVIACION_LISTAR"("HV_Incluir_Eliminados" character DEFAULT 'N'::bpchar) RETURNS TABLE("ID_Catalogo" bigint, "Codigo" character varying, "Descripcion" character varying, "Tipo_Entidad" character varying, "Aplica_Ingreso" character, "Aplica_Salida" character, "Resultado_Ingreso" character varying, "Resultado_Salida" character varying, "Es_Otro" character, "Orden" bigint, "Activo" character, "Eliminado" character, "UsuarioID_Create" bigint, "Nombre_Usuario" character varying, "UsuarioID_Update" bigint, "CreateDate" timestamp without time zone, "UpdateDate" timestamp without time zone)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Catalogo_Tratamiento_Desviacion", T0."Codigo", T0."Descripcion", CAST(NULL AS VARCHAR), T0."Aplica_Ingreso", T0."Aplica_Salida", T0."Resultado_Ingreso", T0."Resultado_Salida", T0."Es_Otro", T0."Orden", T0."Activo", T0."Eliminado",
           T0."UsuarioID_Create",
           CAST(CASE WHEN T0."UsuarioID_Create" = 0 THEN 'Sistema' ELSE T1."Nombres" || ' ' || T1."Apellido_Paterno" END AS VARCHAR),
           T0."UsuarioID_Update", T0."CreateDate", T0."UpdateDate"
      FROM "Catalogo_Tratamiento_Desviacion" T0
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" T1 ON T1."UsuarioID" = T0."UsuarioID_Create"
     WHERE ("HV_Incluir_Eliminados" = 'Y' OR T0."Eliminado" = 'N')
     ORDER BY T0."Orden", T0."Codigo";
END;
$$;

-- Name: ERP_CATALOGO_ZONA_ACCESO_ACTUALIZAR(bigint, character varying, character varying, bigint, character varying, character, character, bigint, character, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_ZONA_ACCESO_ACTUALIZAR"(IN "HV_ID_Catalogo_Zona_Acceso" bigint, IN "HV_Codigo" character varying, IN "HV_Descripcion" character varying, IN "HV_ID_Catalogo_Sede" bigint, IN "HV_Tipo_Zona" character varying, IN "HV_Exige_SCTR" character, IN "HV_Exige_EPP" character, IN "HV_Orden" bigint, IN "HV_Activo" character, IN "HV_UsuarioID" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_existe    INT := 0;
    lv_duplicado INT := 0;
    lv_n         INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_ZONA_ACCESO_ACTUALIZAR';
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
        IF "HV_Tipo_Zona" IS NULL OR UPPER(TRIM("HV_Tipo_Zona")) NOT IN ('ADMINISTRATIVA','OPERATIVA') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El tipo de zona debe ser ADMINISTRATIVA u OPERATIVA.'; RETURN;
        END IF;
        IF COALESCE("HV_Exige_SCTR",'N') NOT IN ('Y','N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Exige_SCTR debe ser Y o N.'; RETURN;
        END IF;
        IF COALESCE("HV_Exige_EPP",'N') NOT IN ('Y','N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Exige_EPP debe ser Y o N.'; RETURN;
        END IF;
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_existe FROM "Catalogo_Zona_Acceso" WHERE "ID_Catalogo_Zona_Acceso" = "HV_ID_Catalogo_Zona_Acceso" AND "Eliminado" = 'N';
        IF lv_existe = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El registro no existe o ya fue eliminado.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_n FROM "CAF_GOVERNANCE"."Catalogo_Sede"
         WHERE "ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La sede no existe.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_duplicado FROM "Catalogo_Zona_Acceso"
         WHERE UPPER(TRIM("Codigo")) = UPPER(TRIM("HV_Codigo")) AND "ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede" AND "ID_Catalogo_Zona_Acceso" <> "HV_ID_Catalogo_Zona_Acceso";
        IF lv_duplicado > 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Ya existe otra zona con ese código en esa sede.'; RETURN;
        END IF;

        UPDATE "Catalogo_Zona_Acceso"
           SET "Codigo" = UPPER(TRIM("HV_Codigo")), "Descripcion" = TRIM("HV_Descripcion"), "ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede", "Tipo_Zona" = UPPER(TRIM("HV_Tipo_Zona")), "Exige_SCTR" = COALESCE("HV_Exige_SCTR",'N'), "Exige_EPP" = COALESCE("HV_Exige_EPP",'N'), 
               "Orden" = COALESCE("HV_Orden",0), "Activo" = COALESCE("HV_Activo",'Y'),
               "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Catalogo_Zona_Acceso" = "HV_ID_Catalogo_Zona_Acceso";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Zona actualizada correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_ZONA_ACCESO_ACTUALIZAR';
    END;
END;
$$;

-- Name: ERP_CATALOGO_ZONA_ACCESO_CREAR(character varying, character varying, bigint, character varying, character, character, bigint, character, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_ZONA_ACCESO_CREAR"(IN "HV_Codigo" character varying, IN "HV_Descripcion" character varying, IN "HV_ID_Catalogo_Sede" bigint, IN "HV_Tipo_Zona" character varying, IN "HV_Exige_SCTR" character, IN "HV_Exige_EPP" character, IN "HV_Orden" bigint, IN "HV_Activo" character, IN "HV_UsuarioID_Create" bigint, INOUT "HV_ID_Catalogo_Zona_Acceso_Result" bigint DEFAULT NULL::bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_duplicado INT := 0;
    lv_n         INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_ZONA_ACCESO_CREAR';
    "HV_ID_Catalogo_Zona_Acceso_Result" := 0;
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
        IF "HV_Tipo_Zona" IS NULL OR UPPER(TRIM("HV_Tipo_Zona")) NOT IN ('ADMINISTRATIVA','OPERATIVA') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El tipo de zona debe ser ADMINISTRATIVA u OPERATIVA.'; RETURN;
        END IF;
        IF COALESCE("HV_Exige_SCTR",'N') NOT IN ('Y','N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Exige_SCTR debe ser Y o N.'; RETURN;
        END IF;
        IF COALESCE("HV_Exige_EPP",'N') NOT IN ('Y','N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Exige_EPP debe ser Y o N.'; RETURN;
        END IF;
        IF "HV_UsuarioID_Create" IS NULL OR "HV_UsuarioID_Create" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_n FROM "CAF_GOVERNANCE"."Catalogo_Sede"
         WHERE "ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede" AND "Eliminado" = 'N' AND "Activo" = 'Y';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La sede no existe o está inactiva.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_duplicado FROM "Catalogo_Zona_Acceso"
         WHERE UPPER(TRIM("Codigo")) = UPPER(TRIM("HV_Codigo")) AND "ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede";
        IF lv_duplicado > 0 THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Ya existe una zona con ese código en esa sede (puede estar eliminada).'; RETURN;
        END IF;

        INSERT INTO "Catalogo_Zona_Acceso" ("Codigo","Descripcion","ID_Catalogo_Sede","Tipo_Zona","Exige_SCTR","Exige_EPP","Orden","Activo","UsuarioID_Create")
        VALUES (UPPER(TRIM("HV_Codigo")), TRIM("HV_Descripcion"), "HV_ID_Catalogo_Sede", UPPER(TRIM("HV_Tipo_Zona")), COALESCE("HV_Exige_SCTR",'N'), COALESCE("HV_Exige_EPP",'N'), COALESCE("HV_Orden",0), COALESCE("HV_Activo",'Y'), "HV_UsuarioID_Create")
        RETURNING "ID_Catalogo_Zona_Acceso" INTO "HV_ID_Catalogo_Zona_Acceso_Result";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Zona registrada correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_ZONA_ACCESO_CREAR';
        "HV_ID_Catalogo_Zona_Acceso_Result" := 0;
    END;
END;
$$;

-- Name: ERP_CATALOGO_ZONA_ACCESO_DETALLE(bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_ZONA_ACCESO_DETALLE"("HV_ID_Catalogo_Zona_Acceso" bigint) RETURNS TABLE("ID_Catalogo" bigint, "Codigo" character varying, "Descripcion" character varying, "Tipo_Entidad" character varying, "ID_Catalogo_Sede" bigint, "Codigo_Sede" character varying, "Sede" character varying, "Tipo_Zona" character varying, "Exige_SCTR" character, "Exige_EPP" character, "Orden" bigint, "Activo" character, "Eliminado" character, "UsuarioID_Create" bigint, "Nombre_Usuario" character varying, "UsuarioID_Update" bigint, "CreateDate" timestamp without time zone, "UpdateDate" timestamp without time zone)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Catalogo_Zona_Acceso", T0."Codigo", T0."Descripcion", CAST(NULL AS VARCHAR), T0."ID_Catalogo_Sede", S."Codigo", S."Descripcion", T0."Tipo_Zona", T0."Exige_SCTR", T0."Exige_EPP", T0."Orden", T0."Activo", T0."Eliminado",
           T0."UsuarioID_Create",
           CAST(CASE WHEN T0."UsuarioID_Create" = 0 THEN 'Sistema' ELSE T1."Nombres" || ' ' || T1."Apellido_Paterno" END AS VARCHAR),
           T0."UsuarioID_Update", T0."CreateDate", T0."UpdateDate"
      FROM "Catalogo_Zona_Acceso" T0
      LEFT JOIN "CAF_GOVERNANCE"."Catalogo_Sede" S ON S."ID_Catalogo_Sede" = T0."ID_Catalogo_Sede"
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" T1 ON T1."UsuarioID" = T0."UsuarioID_Create"
     WHERE T0."ID_Catalogo_Zona_Acceso" = "HV_ID_Catalogo_Zona_Acceso";
END;
$$;

-- Name: ERP_CATALOGO_ZONA_ACCESO_DROPDOWN(bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_ZONA_ACCESO_DROPDOWN"("HV_ID_Catalogo_Sede" bigint) RETURNS TABLE("ID_Catalogo" bigint, "Codigo" character varying, "Descripcion" character varying, "Tipo_Zona" character varying, "Exige_SCTR" character, "Exige_EPP" character)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Catalogo_Zona_Acceso", T0."Codigo", T0."Descripcion", T0."Tipo_Zona", T0."Exige_SCTR", T0."Exige_EPP"
      FROM "Catalogo_Zona_Acceso" T0
     WHERE T0."Eliminado" = 'N' AND T0."Activo" = 'Y' AND T0."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede"
     ORDER BY T0."Orden", T0."Codigo";
END;
$$;

-- Name: ERP_CATALOGO_ZONA_ACCESO_ELIMINAR(bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_ZONA_ACCESO_ELIMINAR"(IN "HV_ID_Catalogo_Zona_Acceso" bigint, IN "HV_UsuarioID_Update" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_existe INT := 0;
    lv_en_uso INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_ZONA_ACCESO_ELIMINAR';
    BEGIN
        IF "HV_UsuarioID_Update" IS NULL OR "HV_UsuarioID_Update" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;

        SELECT COUNT(*) INTO lv_existe FROM "Catalogo_Zona_Acceso" WHERE "ID_Catalogo_Zona_Acceso" = "HV_ID_Catalogo_Zona_Acceso" AND "Eliminado" = 'N';
        IF lv_existe = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El registro no existe o ya fue eliminado.'; RETURN;
        END IF;

        -- Uso por tablas de los Hitos 2 a 4 (CAF_Solicitud_Zona): se agrega aquí cuando existan.

        UPDATE "Catalogo_Zona_Acceso"
           SET "Eliminado" = 'Y', "UsuarioID_Update" = "HV_UsuarioID_Update", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Catalogo_Zona_Acceso" = "HV_ID_Catalogo_Zona_Acceso";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Zona eliminada correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en ERP_CATALOGO_ZONA_ACCESO_ELIMINAR';
    END;
END;
$$;

-- Name: ERP_CATALOGO_ZONA_ACCESO_LISTAR(bigint, character); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."ERP_CATALOGO_ZONA_ACCESO_LISTAR"("HV_ID_Catalogo_Sede" bigint DEFAULT NULL::bigint, "HV_Incluir_Eliminados" character DEFAULT 'N'::bpchar) RETURNS TABLE("ID_Catalogo" bigint, "Codigo" character varying, "Descripcion" character varying, "Tipo_Entidad" character varying, "ID_Catalogo_Sede" bigint, "Codigo_Sede" character varying, "Sede" character varying, "Tipo_Zona" character varying, "Exige_SCTR" character, "Exige_EPP" character, "Orden" bigint, "Activo" character, "Eliminado" character, "UsuarioID_Create" bigint, "Nombre_Usuario" character varying, "UsuarioID_Update" bigint, "CreateDate" timestamp without time zone, "UpdateDate" timestamp without time zone)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Catalogo_Zona_Acceso", T0."Codigo", T0."Descripcion", CAST(NULL AS VARCHAR), T0."ID_Catalogo_Sede", S."Codigo", S."Descripcion", T0."Tipo_Zona", T0."Exige_SCTR", T0."Exige_EPP", T0."Orden", T0."Activo", T0."Eliminado",
           T0."UsuarioID_Create",
           CAST(CASE WHEN T0."UsuarioID_Create" = 0 THEN 'Sistema' ELSE T1."Nombres" || ' ' || T1."Apellido_Paterno" END AS VARCHAR),
           T0."UsuarioID_Update", T0."CreateDate", T0."UpdateDate"
      FROM "Catalogo_Zona_Acceso" T0
      LEFT JOIN "CAF_GOVERNANCE"."Catalogo_Sede" S ON S."ID_Catalogo_Sede" = T0."ID_Catalogo_Sede"
      LEFT JOIN "CAF_GOVERNANCE"."Usuario" T1 ON T1."UsuarioID" = T0."UsuarioID_Create"
     WHERE ("HV_Incluir_Eliminados" = 'Y' OR T0."Eliminado" = 'N')
       AND ("HV_ID_Catalogo_Sede" IS NULL OR T0."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede")
     ORDER BY S."Orden", S."Codigo", T0."Orden", T0."Codigo";
END;
$$;

-- Name: TEST_TIPO_ACCESO_ITEM_CHECKLIST_AGREGAR(bigint, bigint, bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."TEST_TIPO_ACCESO_ITEM_CHECKLIST_AGREGAR"(IN "HV_ID_Catalogo_Tipo_Acceso" bigint, IN "HV_ID_Catalogo_Item_Checklist" bigint, IN "HV_UsuarioID_Create" bigint, INOUT "HV_ID_Tipo_Acceso_Item_Checklist_Result" bigint DEFAULT NULL::bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_n         INT := 0;
    lv_id        BIGINT;
    lv_eliminado CHAR(1);
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en TEST_TIPO_ACCESO_ITEM_CHECKLIST_AGREGAR';
    "HV_ID_Tipo_Acceso_Item_Checklist_Result" := 0;
    BEGIN
        IF "HV_UsuarioID_Create" IS NULL OR "HV_UsuarioID_Create" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        -- El tipo de acceso puede estar inactivo o no disponible: su checklist se prepara antes de habilitarlo
        SELECT COUNT(*) INTO lv_n FROM "Catalogo_Tipo_Acceso" WHERE "ID_Catalogo_Tipo_Acceso" = "HV_ID_Catalogo_Tipo_Acceso" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El tipo de acceso no existe.'; RETURN; END IF;
        SELECT COUNT(*) INTO lv_n FROM "Catalogo_Item_Checklist" WHERE "ID_Catalogo_Item_Checklist" = "HV_ID_Catalogo_Item_Checklist" AND "Eliminado" = 'N' AND "Activo" = 'Y';
        IF lv_n = 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El ítem de checklist no existe o está inactivo.'; RETURN; END IF;

        SELECT MAX("ID_Tipo_Acceso_Item_Checklist"), MAX("Eliminado") INTO lv_id, lv_eliminado
          FROM "Tipo_Acceso_Item_Checklist"
         WHERE "ID_Catalogo_Tipo_Acceso" = "HV_ID_Catalogo_Tipo_Acceso" AND "ID_Catalogo_Item_Checklist" = "HV_ID_Catalogo_Item_Checklist";

        IF lv_id IS NOT NULL AND lv_eliminado = 'N' THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'El ítem ya está asignado a ese tipo de acceso.'; RETURN;
        ELSIF lv_id IS NOT NULL THEN
            UPDATE "Tipo_Acceso_Item_Checklist"
               SET "Eliminado" = 'N', "UsuarioID_Update" = "HV_UsuarioID_Create", "UpdateDate" = CURRENT_TIMESTAMP
             WHERE "ID_Tipo_Acceso_Item_Checklist" = lv_id;
            "HV_ID_Tipo_Acceso_Item_Checklist_Result" := lv_id;
        ELSE
            INSERT INTO "Tipo_Acceso_Item_Checklist" ("ID_Catalogo_Tipo_Acceso","ID_Catalogo_Item_Checklist","UsuarioID_Create")
            VALUES ("HV_ID_Catalogo_Tipo_Acceso", "HV_ID_Catalogo_Item_Checklist", "HV_UsuarioID_Create")
            RETURNING "ID_Tipo_Acceso_Item_Checklist" INTO "HV_ID_Tipo_Acceso_Item_Checklist_Result";
        END IF;

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Ítem asignado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en TEST_TIPO_ACCESO_ITEM_CHECKLIST_AGREGAR';
        "HV_ID_Tipo_Acceso_Item_Checklist_Result" := 0;
    END;
END;
$$;

-- Name: TEST_TIPO_ACCESO_ITEM_CHECKLIST_LISTAR_POR_PADRE(bigint); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."TEST_TIPO_ACCESO_ITEM_CHECKLIST_LISTAR_POR_PADRE"("HV_ID_Catalogo_Tipo_Acceso" bigint) RETURNS TABLE("ID_Tipo_Acceso_Item_Checklist" bigint, "ID_Catalogo_Tipo_Acceso" bigint, "ID_Catalogo_Item_Checklist" bigint, "Codigo_Item_Checklist" character varying, "Item_Checklist" character varying, "Ayuda" character varying, "Etapa" character varying, "Condicion" character varying, "Es_Critico" character, "Orden" bigint, "Activo" character, "CreateDate" timestamp without time zone)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-11
    RETURN QUERY
    SELECT T0."ID_Tipo_Acceso_Item_Checklist", T0."ID_Catalogo_Tipo_Acceso", T0."ID_Catalogo_Item_Checklist",
           I."Codigo", I."Descripcion", I."Ayuda", I."Etapa", I."Condicion", I."Es_Critico", I."Orden", I."Activo",
           T0."CreateDate"
      FROM "Tipo_Acceso_Item_Checklist" T0
      JOIN "Catalogo_Item_Checklist" I ON I."ID_Catalogo_Item_Checklist" = T0."ID_Catalogo_Item_Checklist"
     WHERE T0."ID_Catalogo_Tipo_Acceso" = "HV_ID_Catalogo_Tipo_Acceso" AND T0."Eliminado" = 'N'
     ORDER BY I."Etapa", I."Orden", I."Codigo";
END;
$$;

-- Name: TEST_TIPO_ACCESO_ITEM_CHECKLIST_QUITAR(bigint, bigint, integer, character varying); Type: PROCEDURE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE PROCEDURE "TRIANONSATELITAL_CAF_PRODD"."TEST_TIPO_ACCESO_ITEM_CHECKLIST_QUITAR"(IN "HV_ID_Tipo_Acceso_Item_Checklist" bigint, IN "HV_UsuarioID_Update" bigint, INOUT "HV_Codigo_Resp" integer DEFAULT NULL::integer, INOUT "HV_Mensaje" character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
DECLARE
    lv_n INT := 0;
BEGIN
    -- V1.0 2026-10-11
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en TEST_TIPO_ACCESO_ITEM_CHECKLIST_QUITAR';
    BEGIN
        IF "HV_UsuarioID_Update" IS NULL OR "HV_UsuarioID_Update" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        SELECT COUNT(*) INTO lv_n FROM "Tipo_Acceso_Item_Checklist"
         WHERE "ID_Tipo_Acceso_Item_Checklist" = "HV_ID_Tipo_Acceso_Item_Checklist" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'La asignación no existe o ya fue quitada.'; RETURN;
        END IF;

        UPDATE "Tipo_Acceso_Item_Checklist"
           SET "Eliminado" = 'Y', "UsuarioID_Update" = "HV_UsuarioID_Update", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Tipo_Acceso_Item_Checklist" = "HV_ID_Tipo_Acceso_Item_Checklist";

        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'Ítem retirado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en TEST_TIPO_ACCESO_ITEM_CHECKLIST_QUITAR';
    END;
END;
$$;

-- Name: TRG_CAF_Solicitud_Persona_Subtipo(); Type: FUNCTION; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."TRG_CAF_Solicitud_Persona_Subtipo"() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'TRIANONSATELITAL_CAF_PRODD'
    AS $$
BEGIN
    IF NEW."ID_Tipo_Acceso_Subtipo" IS NULL THEN
        SELECT X."ID_Tipo_Acceso_Subtipo" INTO NEW."ID_Tipo_Acceso_Subtipo"
          FROM "CAF_Solicitud" S JOIN "Tipo_Acceso_Subtipo" X ON X."ID_Catalogo_Tipo_Acceso" = S."ID_Catalogo_Tipo_Acceso"
         WHERE S."ID_Solicitud" = NEW."ID_Solicitud" AND X."Es_Predeterminado" = 'Y' AND X."Eliminado" = 'N';
    END IF;
    RETURN NEW;
END;
$$;

-- Name: CAF_Correo_Adjunto; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Correo_Adjunto" (
    "ID_Correo_Adjunto" bigint NOT NULL,
    "ID_Correo_Pendiente" bigint,
    "ID_Solicitud" bigint NOT NULL,
    "Token" character varying(40) NOT NULL,
    "Nombre_Archivo" character varying(200) NOT NULL,
    "Extension" character varying(10) NOT NULL,
    "Tipo_Contenido" character varying(100) NOT NULL,
    "Tamano_Bytes" bigint NOT NULL,
    "Hash_SHA256" character varying(64) NOT NULL,
    "Contenido" bytea NOT NULL,
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    CONSTRAINT "CK_CAF_Correo_Adjunto_Flags" CHECK (("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar]))),
    CONSTRAINT "CK_CAF_Correo_Adjunto_Tamano" CHECK ((("Tamano_Bytes" > 0) AND ("Tamano_Bytes" <= 5242880)))
);

-- Name: CAF_Correo_Adjunto_ID_Correo_Adjunto_seq; Type: SEQUENCE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Correo_Adjunto" ALTER COLUMN "ID_Correo_Adjunto" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "TRIANONSATELITAL_CAF_PRODD"."CAF_Correo_Adjunto_ID_Correo_Adjunto_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: CAF_Correo_Alias; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Correo_Alias" (
    "ID_Correo_Alias" bigint NOT NULL,
    "UsuarioID" bigint CONSTRAINT "CAF_Correo_Alias_ID_Usuario_not_null" NOT NULL,
    "Nombre" character varying(40) NOT NULL,
    "Correos" character varying(8000) NOT NULL,
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    CONSTRAINT "CK_CAF_Correo_Alias_Elim" CHECK (("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])))
);

-- Name: CAF_Correo_Alias_ID_Correo_Alias_seq; Type: SEQUENCE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Correo_Alias" ALTER COLUMN "ID_Correo_Alias" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "TRIANONSATELITAL_CAF_PRODD"."CAF_Correo_Alias_ID_Correo_Alias_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: CAF_Correo_Pendiente; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Correo_Pendiente" (
    "ID_Correo_Pendiente" bigint NOT NULL,
    "Tipo" character varying(50) NOT NULL,
    "ID_Solicitud" bigint,
    "Destinatarios" character varying(2000) NOT NULL,
    "Copia" character varying(2000),
    "Asunto" character varying(500) NOT NULL,
    "Cuerpo" text NOT NULL,
    "Estado" character varying(20) DEFAULT 'PENDIENTE'::character varying NOT NULL,
    "Intentos" bigint DEFAULT 0 NOT NULL,
    "Ultimo_Error" character varying(1000),
    "Fecha_Envio" timestamp without time zone,
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    "IDs_Personas" character varying(2000),
    "Con_Adjuntos" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "Tomado_Hasta" timestamp without time zone,
    CONSTRAINT "CK_CAF_Correo_Pendiente_Con_Adjuntos" CHECK (("Con_Adjuntos" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar]))),
    CONSTRAINT "CK_CAF_Correo_Pendiente_Estado" CHECK ((("Estado")::text = ANY (ARRAY[('PENDIENTE'::character varying)::text, ('ENVIADO'::character varying)::text, ('ERROR'::character varying)::text]))),
    CONSTRAINT "CK_CAF_Correo_Pendiente_Flags" CHECK (("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar]))),
    CONSTRAINT "CK_CAF_Correo_Pendiente_Intentos" CHECK (("Intentos" >= 0)),
    CONSTRAINT "CK_CAF_Correo_Pendiente_Tipo" CHECK ((("Tipo")::text = ANY (ARRAY[('SOLICITUD_NUEVA'::character varying)::text, ('SOLICITUD_EDITADA'::character varying)::text, ('SOLICITUD_OBSERVADA'::character varying)::text, ('SOLICITUD_APROBADA'::character varying)::text, ('SOLICITUD_CANCELADA'::character varying)::text, ('USUARIO_DEFINIR_PASSWORD'::character varying)::text, ('SOLICITUD_DECISION'::character varying)::text, ('PERSONA_POR_APROBAR'::character varying)::text, ('SOLICITUD_CORRECCION'::character varying)::text, ('SOLICITUD_VIGILANCIA'::character varying)::text, ('PROVEEDOR_AVISO'::character varying)::text, ('SOLICITUD_REENVIO'::character varying)::text])))
);

-- Name: CAF_Correo_Pendiente_ID_Correo_Pendiente_seq; Type: SEQUENCE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Correo_Pendiente" ALTER COLUMN "ID_Correo_Pendiente" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "TRIANONSATELITAL_CAF_PRODD"."CAF_Correo_Pendiente_ID_Correo_Pendiente_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: CAF_Desviacion; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Desviacion" (
    "ID_Desviacion" bigint NOT NULL,
    "Codigo" character varying(20),
    "ID_Registro_Acceso" bigint NOT NULL,
    "Descripcion" character varying(2000) NOT NULL,
    "ID_Usuario_Coordinador_Consultado" bigint NOT NULL,
    "ID_Catalogo_Tratamiento_Desviacion" bigint NOT NULL,
    "Tratamiento_Detalle" character varying(500),
    "Resultado" character varying(30) NOT NULL,
    "Estado" character varying(20) DEFAULT 'POR_REVISAR'::character varying NOT NULL,
    "ID_Usuario_Conformidad" bigint,
    "Fecha_Conformidad" timestamp without time zone,
    "Comentario_Conformidad" character varying(1000),
    "ID_Incidencia" bigint,
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    CONSTRAINT "CK_CAF_Desviacion_Conformidad" CHECK (((("Estado")::text = 'POR_REVISAR'::text) OR (("ID_Usuario_Conformidad" IS NOT NULL) AND ("Fecha_Conformidad" IS NOT NULL)))),
    CONSTRAINT "CK_CAF_Desviacion_Estado" CHECK ((("Estado")::text = ANY (ARRAY[('POR_REVISAR'::character varying)::text, ('REVISADA'::character varying)::text]))),
    CONSTRAINT "CK_CAF_Desviacion_Flags" CHECK (("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar]))),
    CONSTRAINT "CK_CAF_Desviacion_Resultado" CHECK ((("Resultado")::text = ANY (ARRAY[('INGRESA'::character varying)::text, ('INGRESA_RESTRINGIDO'::character varying)::text, ('NO_INGRESA'::character varying)::text, ('SALE'::character varying)::text, ('SALE_RETIENE_ELEMENTO'::character varying)::text])))
);

-- Name: CAF_Desviacion_ID_Desviacion_seq; Type: SEQUENCE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Desviacion" ALTER COLUMN "ID_Desviacion" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "TRIANONSATELITAL_CAF_PRODD"."CAF_Desviacion_ID_Desviacion_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: CAF_Documento_Ingreso; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Documento_Ingreso" (
    "ID_Documento_Ingreso" bigint NOT NULL,
    "ID_Catalogo_Sede" bigint NOT NULL,
    "Fecha_Registro" date NOT NULL,
    "Tipo" character varying(20) NOT NULL,
    "Nombre_Archivo" character varying(200) NOT NULL,
    "Extension" character varying(10) NOT NULL,
    "Tipo_Contenido" character varying(100) NOT NULL,
    "Tamano_Bytes" bigint NOT NULL,
    "Hash_SHA256" character(64) NOT NULL,
    "Contenido" bytea,
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    "Almacen" character varying(10) DEFAULT 'BD'::character varying NOT NULL,
    "Drive_Archivo_Id" character varying(100),
    "Drive_Fecha" timestamp without time zone,
    "Drive_Intentos" integer DEFAULT 0 NOT NULL,
    "Drive_Error" character varying(200),
    "Drive_Ultimo_Intento" timestamp without time zone,
    CONSTRAINT "CK_CAF_Documento_Ingreso_Almacen" CHECK ((((("Almacen")::text = 'BD'::text) AND ("Contenido" IS NOT NULL)) OR ((("Almacen")::text = 'DRIVE'::text) AND ("Drive_Archivo_Id" IS NOT NULL)))),
    CONSTRAINT "CK_CAF_Documento_Ingreso_Flags" CHECK (("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar]))),
    CONSTRAINT "CK_CAF_Documento_Ingreso_Tamano" CHECK (("Tamano_Bytes" > 0)),
    CONSTRAINT "CK_CAF_Documento_Ingreso_Tipo" CHECK ((("Tipo")::text = ANY (ARRAY[('EQUIPOS'::character varying)::text, ('HERRAMIENTAS'::character varying)::text, ('GUIA'::character varying)::text, ('OTRO'::character varying)::text])))
);

-- Name: CAF_Documento_Ingreso_ID_Documento_Ingreso_seq; Type: SEQUENCE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Documento_Ingreso" ALTER COLUMN "ID_Documento_Ingreso" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "TRIANONSATELITAL_CAF_PRODD"."CAF_Documento_Ingreso_ID_Documento_Ingreso_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: CAF_Documento_Ingreso_Persona; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Documento_Ingreso_Persona" (
    "ID_Documento_Ingreso_Persona" bigint CONSTRAINT "CAF_Documento_Ingreso_Perso_ID_Documento_Ingreso_Perso_not_null" NOT NULL,
    "ID_Documento_Ingreso" bigint NOT NULL,
    "ID_Solicitud_Persona" bigint NOT NULL,
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    CONSTRAINT "CK_CAF_Documento_Ingreso_Persona_Flags" CHECK (("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])))
);

-- Name: CAF_Documento_Ingreso_Persona_ID_Documento_Ingreso_Persona_seq; Type: SEQUENCE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Documento_Ingreso_Persona" ALTER COLUMN "ID_Documento_Ingreso_Persona" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "TRIANONSATELITAL_CAF_PRODD"."CAF_Documento_Ingreso_Persona_ID_Documento_Ingreso_Persona_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: CAF_Evento; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Evento" (
    "ID_Evento" bigint NOT NULL,
    "Entidad" character varying(50) NOT NULL,
    "ID_Entidad" bigint NOT NULL,
    "ID_Solicitud" bigint,
    "Accion" character varying(50) NOT NULL,
    "Detalle" character varying(2000),
    "UsuarioID" bigint CONSTRAINT "CAF_Evento_ID_Usuario_not_null" NOT NULL,
    "Fecha_Evento" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT "CK_CAF_Evento_Entidad" CHECK ((("Entidad")::text = ANY (ARRAY[('SOLICITUD'::character varying)::text, ('SOLICITUD_PERSONA'::character varying)::text, ('SOLICITUD_DECISION'::character varying)::text, ('REGISTRO_ACCESO'::character varying)::text, ('DESVIACION'::character varying)::text, ('INCIDENCIA'::character varying)::text, ('PERSONA_EXTERNA'::character varying)::text])))
);

-- Name: CAF_Evento_ID_Evento_seq; Type: SEQUENCE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Evento" ALTER COLUMN "ID_Evento" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "TRIANONSATELITAL_CAF_PRODD"."CAF_Evento_ID_Evento_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: CAF_Incidencia; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Incidencia" (
    "ID_Incidencia" bigint NOT NULL,
    "Codigo" character varying(20),
    "ID_Catalogo_Sede" bigint NOT NULL,
    "ID_Catalogo_Tipo_Incidencia" bigint NOT NULL,
    "Tipo_Detalle" character varying(500),
    "Fecha_Hora_Hecho" timestamp without time zone NOT NULL,
    "ID_Catalogo_Zona_Acceso" bigint,
    "Lugar_Detalle" character varying(200),
    "Descripcion" character varying(2000) NOT NULL,
    "Origen" character varying(20) NOT NULL,
    "ID_Usuario_Registro" bigint NOT NULL,
    "Estado" character varying(20) NOT NULL,
    "ID_Usuario_Decision" bigint,
    "Fecha_Decision" timestamp without time zone,
    "Sustento_Decision" character varying(2000),
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    CONSTRAINT "CK_CAF_Incidencia_Decision" CHECK (((("Estado")::text = 'REGISTRADA'::text) OR (("ID_Usuario_Decision" IS NOT NULL) AND ("Fecha_Decision" IS NOT NULL)))),
    CONSTRAINT "CK_CAF_Incidencia_Estado" CHECK ((("Estado")::text = ANY (ARRAY[('REGISTRADA'::character varying)::text, ('CONFIRMADA'::character varying)::text, ('DESESTIMADA'::character varying)::text]))),
    CONSTRAINT "CK_CAF_Incidencia_Flags" CHECK (("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar]))),
    CONSTRAINT "CK_CAF_Incidencia_Lugar" CHECK ((("ID_Catalogo_Zona_Acceso" IS NOT NULL) OR ("Lugar_Detalle" IS NOT NULL))),
    CONSTRAINT "CK_CAF_Incidencia_Origen" CHECK ((("Origen")::text = ANY (ARRAY[('VIGILANCIA'::character varying)::text, ('COORDINADOR'::character varying)::text])))
);

-- Name: CAF_Incidencia_ID_Incidencia_seq; Type: SEQUENCE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Incidencia" ALTER COLUMN "ID_Incidencia" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "TRIANONSATELITAL_CAF_PRODD"."CAF_Incidencia_ID_Incidencia_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: CAF_Incidencia_Persona; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Incidencia_Persona" (
    "ID_Incidencia_Persona" bigint NOT NULL,
    "ID_Incidencia" bigint NOT NULL,
    "ID_Solicitud_Persona" bigint NOT NULL,
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    CONSTRAINT "CK_CAF_Incidencia_Persona_Flags" CHECK (("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])))
);

-- Name: CAF_Incidencia_Persona_ID_Incidencia_Persona_seq; Type: SEQUENCE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Incidencia_Persona" ALTER COLUMN "ID_Incidencia_Persona" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "TRIANONSATELITAL_CAF_PRODD"."CAF_Incidencia_Persona_ID_Incidencia_Persona_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: CAF_Parametro; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Parametro" (
    "ID_Parametro" bigint NOT NULL,
    "Clave" character varying(60) NOT NULL,
    "Valor" character varying(200) NOT NULL,
    "Descripcion" character varying(300),
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    CONSTRAINT "CK_CAF_Parametro_Flags" CHECK (("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])))
);

-- Name: CAF_Parametro_ID_Parametro_seq; Type: SEQUENCE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Parametro" ALTER COLUMN "ID_Parametro" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "TRIANONSATELITAL_CAF_PRODD"."CAF_Parametro_ID_Parametro_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: CAF_Persona_Externa; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Persona_Externa" (
    "ID_Persona_Externa" bigint NOT NULL,
    "ID_Tipo_Documento" bigint CONSTRAINT "CAF_Persona_Externa_ID_Catalogo_Tipo_Documento_not_null" NOT NULL,
    "Numero_Documento" character varying(20) NOT NULL,
    "Apellido_Paterno" character varying(100) NOT NULL,
    "Apellido_Materno" character varying(100),
    "Nombres" character varying(200) NOT NULL,
    "Fecha_Ultima_Visita" timestamp without time zone,
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    CONSTRAINT "CK_CAF_Persona_Externa_Flags" CHECK (("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])))
);

-- Name: CAF_Persona_Externa_ID_Persona_Externa_seq; Type: SEQUENCE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Persona_Externa" ALTER COLUMN "ID_Persona_Externa" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "TRIANONSATELITAL_CAF_PRODD"."CAF_Persona_Externa_ID_Persona_Externa_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: CAF_Personal_Extension; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Personal_Extension" (
    "ID_Personal" bigint NOT NULL,
    "ID_Catalogo_Sede" bigint NOT NULL,
    "Anexo" character varying(20),
    "Activo" character(1) DEFAULT 'Y'::bpchar NOT NULL,
    CONSTRAINT "CK_CAF_Personal_Extension_Activo" CHECK (("Activo" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])))
);

-- Name: CAF_Registro_Acceso; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Registro_Acceso" (
    "ID_Registro_Acceso" bigint NOT NULL,
    "ID_Solicitud_Persona" bigint NOT NULL,
    "ID_Catalogo_Sede" bigint NOT NULL,
    "Tipo_Movimiento" character varying(10) NOT NULL,
    "Resultado" character varying(30) NOT NULL,
    "Fecha_Hora" timestamp without time zone NOT NULL,
    "Es_Registro_Tardio" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "Fecha_Hora_Sistema" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "ID_Usuario_Vigilante" bigint NOT NULL,
    "Observacion" character varying(1000),
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    CONSTRAINT "CK_CAF_Registro_Acceso_Flags" CHECK ((("Es_Registro_Tardio" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])) AND ("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])))),
    CONSTRAINT "CK_CAF_Registro_Acceso_Resultado" CHECK ((((("Tipo_Movimiento")::text = 'INGRESO'::text) AND (("Resultado")::text = ANY (ARRAY[('INGRESA'::character varying)::text, ('INGRESA_RESTRINGIDO'::character varying)::text, ('NO_INGRESA'::character varying)::text]))) OR ((("Tipo_Movimiento")::text = 'SALIDA'::text) AND (("Resultado")::text = ANY (ARRAY[('SALE'::character varying)::text, ('SALE_RETIENE_ELEMENTO'::character varying)::text]))))),
    CONSTRAINT "CK_CAF_Registro_Acceso_Tipo" CHECK ((("Tipo_Movimiento")::text = ANY (ARRAY[('INGRESO'::character varying)::text, ('SALIDA'::character varying)::text])))
);

-- Name: CAF_Registro_Acceso_ID_Registro_Acceso_seq; Type: SEQUENCE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Registro_Acceso" ALTER COLUMN "ID_Registro_Acceso" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "TRIANONSATELITAL_CAF_PRODD"."CAF_Registro_Acceso_ID_Registro_Acceso_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: CAF_Registro_Checklist; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Registro_Checklist" (
    "ID_Registro_Checklist" bigint NOT NULL,
    "ID_Registro_Acceso" bigint NOT NULL,
    "ID_Catalogo_Item_Checklist" bigint NOT NULL,
    "Cumple" character(1) NOT NULL,
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    CONSTRAINT "CK_CAF_Registro_Checklist_Flags" CHECK ((("Cumple" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])) AND ("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar]))))
);

-- Name: CAF_Registro_Checklist_ID_Registro_Checklist_seq; Type: SEQUENCE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Registro_Checklist" ALTER COLUMN "ID_Registro_Checklist" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "TRIANONSATELITAL_CAF_PRODD"."CAF_Registro_Checklist_ID_Registro_Checklist_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: CAF_Respaldo; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Respaldo" (
    "ID_Respaldo" bigint NOT NULL,
    "ID_Catalogo_Sede" bigint NOT NULL,
    "Categoria" character varying(30) NOT NULL,
    "Tipo_Respaldo" character varying(30) NOT NULL,
    "Numero_Documento" character varying(50),
    "Fecha_Hora" timestamp without time zone NOT NULL,
    "ID_Usuario_Vigilante" bigint NOT NULL,
    "Observacion" character varying(1000),
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    CONSTRAINT "CK_CAF_Respaldo_Flags" CHECK (("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar]))),
    CONSTRAINT "CK_CAF_Respaldo_Tipo" CHECK ((((("Categoria")::text = 'EQUIPOS'::text) AND (("Tipo_Respaldo")::text = 'G_FSCA_009'::text)) OR ((("Categoria")::text = 'HERRAMIENTAS_MATERIALES'::text) AND (("Tipo_Respaldo")::text = ANY (ARRAY[('GUIA_REMISION'::character varying)::text, ('GUIA_MANUAL_G_FSCA_010'::character varying)::text])))))
);

-- Name: CAF_Respaldo_ID_Respaldo_seq; Type: SEQUENCE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Respaldo" ALTER COLUMN "ID_Respaldo" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "TRIANONSATELITAL_CAF_PRODD"."CAF_Respaldo_ID_Respaldo_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: CAF_Respaldo_Persona; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Respaldo_Persona" (
    "ID_Respaldo_Persona" bigint NOT NULL,
    "ID_Respaldo" bigint NOT NULL,
    "ID_Solicitud_Persona" bigint NOT NULL,
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    CONSTRAINT "CK_CAF_Respaldo_Persona_Flags" CHECK (("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])))
);

-- Name: CAF_Respaldo_Persona_ID_Respaldo_Persona_seq; Type: SEQUENCE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Respaldo_Persona" ALTER COLUMN "ID_Respaldo_Persona" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "TRIANONSATELITAL_CAF_PRODD"."CAF_Respaldo_Persona_ID_Respaldo_Persona_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: CAF_Rol; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" (
    "ID_Rol" bigint CONSTRAINT "Catalogo_Licencia_ID_Catalogo_Licencia_not_null" NOT NULL,
    "Codigo" character varying(50) CONSTRAINT "Catalogo_Licencia_Codigo_not_null" NOT NULL,
    "Descripcion" character varying(500) CONSTRAINT "Catalogo_Licencia_Descripcion_not_null" NOT NULL,
    "Modulo" character varying(100) CONSTRAINT "Catalogo_Licencia_Modulo_not_null" NOT NULL,
    "Orden" bigint DEFAULT 0 CONSTRAINT "Catalogo_Licencia_Orden_not_null" NOT NULL,
    "Eliminado" character(1) DEFAULT 'N'::bpchar CONSTRAINT "Catalogo_Licencia_Eliminado_not_null" NOT NULL,
    "UsuarioID_Create" bigint CONSTRAINT "Catalogo_Licencia_UsuarioID_Create_not_null" NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP CONSTRAINT "Catalogo_Licencia_CreateDate_not_null" NOT NULL,
    "UpdateDate" timestamp without time zone,
    "Es_Sistema" character(1) DEFAULT 'N'::bpchar CONSTRAINT "Catalogo_Licencia_Es_Sistema_not_null" NOT NULL,
    CONSTRAINT "CK_Catalogo_Licencia_Flags" CHECK (("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar]))),
    CONSTRAINT "CK_Catalogo_Licencia_Sistema" CHECK (("Es_Sistema" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])))
);

-- Name: CAF_Rol_ID_Licencia_seq; Type: SEQUENCE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" ALTER COLUMN "ID_Rol" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_ID_Licencia_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: CAF_Rol_Licencia; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" (
    "ID_Rol_Licencia" bigint CONSTRAINT "Licencia_Permiso_ID_Licencia_Permiso_not_null" NOT NULL,
    "ID_Rol" bigint CONSTRAINT "Licencia_Permiso_ID_Catalogo_Licencia_not_null" NOT NULL,
    "Eliminado" character(1) DEFAULT 'N'::bpchar CONSTRAINT "Licencia_Permiso_Eliminado_not_null" NOT NULL,
    "UsuarioID_Create" bigint CONSTRAINT "Licencia_Permiso_UsuarioID_Create_not_null" NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP CONSTRAINT "Licencia_Permiso_CreateDate_not_null" NOT NULL,
    "UpdateDate" timestamp without time zone,
    "ID_Licencia" bigint NOT NULL,
    CONSTRAINT "CK_Licencia_Permiso_Flags" CHECK (("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])))
);

-- Name: CAF_Solicitud; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud" (
    "ID_Solicitud" bigint NOT NULL,
    "Codigo" character varying(20),
    "ID_Catalogo_Sede" bigint NOT NULL,
    "ID_Catalogo_Tipo_Acceso" bigint NOT NULL,
    "ID_Usuario_Solicitante" bigint NOT NULL,
    "ID_Personal_Responsable" bigint,
    "Fecha_Hora_Prevista" timestamp without time zone NOT NULL,
    "Empresa_Visitante" character varying(500) NOT NULL,
    "ID_Catalogo_Motivo_Visita" bigint NOT NULL,
    "Motivo_Detalle" character varying(500),
    "Observaciones" character varying(2000),
    "Exige_SCTR" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "Exige_EPP" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "Estado" character varying(20) NOT NULL,
    "Version" bigint DEFAULT 1 NOT NULL,
    "Fecha_Envio" timestamp without time zone,
    "ID_Usuario_Decision" bigint,
    "Fecha_Decision" timestamp without time zone,
    "Observacion_Coordinador" character varying(2000),
    "Motivo_Cancelacion" character varying(500),
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    "ID_Solicitud_Origen" bigint,
    "Requiere_Cochera" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "Placa_Vehiculo" character varying(15),
    "Area_Detalle" character varying(300),
    "Contacto_Nombre" character varying(200),
    "Contacto_Telefonos" character varying(100),
    "Contacto_Correos" character varying(500),
    "Hora_Hasta_Prevista" time without time zone,
    CONSTRAINT "CK_CAF_Solicitud_Cochera" CHECK (("Requiere_Cochera" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar]))),
    CONSTRAINT "CK_CAF_Solicitud_Estado" CHECK ((("Estado")::text = ANY (ARRAY[('PENDIENTE'::character varying)::text, ('OBSERVADA'::character varying)::text, ('APROBADA'::character varying)::text, ('APROBADA_PARCIAL'::character varying)::text, ('RECHAZADA'::character varying)::text, ('CANCELADA'::character varying)::text, ('VENCIDA'::character varying)::text]))),
    CONSTRAINT "CK_CAF_Solicitud_Flags" CHECK ((("Exige_SCTR" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])) AND ("Exige_EPP" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])) AND ("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])))),
    CONSTRAINT "CK_CAF_Solicitud_Version" CHECK (("Version" >= 1))
);

-- Name: CAF_Solicitud_Adjunto; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Adjunto" (
    "ID_Solicitud_Adjunto" bigint NOT NULL,
    "ID_Solicitud" bigint NOT NULL,
    "Nombre_Archivo" character varying(200) NOT NULL,
    "Extension" character varying(10) NOT NULL,
    "Tipo_Contenido" character varying(100) NOT NULL,
    "Tamano_Bytes" bigint NOT NULL,
    "Hash_SHA256" character(64) NOT NULL,
    "Contenido" bytea,
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    "Almacen" character varying(10) DEFAULT 'BD'::character varying NOT NULL,
    "Drive_Archivo_Id" character varying(100),
    "Drive_Fecha" timestamp without time zone,
    "Drive_Intentos" integer DEFAULT 0 NOT NULL,
    "Drive_Error" character varying(200),
    "Drive_Ultimo_Intento" timestamp without time zone,
    CONSTRAINT "CK_CAF_Solicitud_Adjunto_Almacen" CHECK ((((("Almacen")::text = 'BD'::text) AND ("Contenido" IS NOT NULL)) OR ((("Almacen")::text = 'DRIVE'::text) AND ("Drive_Archivo_Id" IS NOT NULL)))),
    CONSTRAINT "CK_CAF_Solicitud_Adjunto_Flags" CHECK (("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar]))),
    CONSTRAINT "CK_CAF_Solicitud_Adjunto_Tamano" CHECK ((("Tamano_Bytes" > 0) AND ("Tamano_Bytes" <= 5242880)))
);

-- Name: CAF_Solicitud_Adjunto_ID_Solicitud_Adjunto_seq; Type: SEQUENCE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Adjunto" ALTER COLUMN "ID_Solicitud_Adjunto" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Adjunto_ID_Solicitud_Adjunto_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: CAF_Solicitud_Copia_Correo; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Copia_Correo" (
    "ID_Solicitud_Copia_Correo" bigint NOT NULL,
    "ID_Solicitud" bigint NOT NULL,
    "Correo" character varying(200) NOT NULL,
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    CONSTRAINT "CK_CAF_Solicitud_Copia_Correo_Flags" CHECK (("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])))
);

-- Name: CAF_Solicitud_Copia_Correo_ID_Solicitud_Copia_Correo_seq; Type: SEQUENCE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Copia_Correo" ALTER COLUMN "ID_Solicitud_Copia_Correo" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Copia_Correo_ID_Solicitud_Copia_Correo_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: CAF_Solicitud_Decision; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Decision" (
    "ID_Solicitud_Decision" bigint NOT NULL,
    "ID_Solicitud_Persona" bigint NOT NULL,
    "ID_Tipo_Acceso_Paso_Aprobacion" bigint NOT NULL,
    "Decision" character varying(20) NOT NULL,
    "Mensaje" character varying(2000),
    "UsuarioID" bigint CONSTRAINT "CAF_Solicitud_Decision_ID_Usuario_not_null" NOT NULL,
    "Fecha_Decision" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "Vigente" character(1) DEFAULT 'Y'::bpchar NOT NULL,
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    CONSTRAINT "CK_CAF_Solicitud_Decision_Flags" CHECK ((("Vigente" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])) AND ("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])))),
    CONSTRAINT "CK_CAF_Solicitud_Decision_Motivo" CHECK (((("Decision")::text = 'APROBADA'::text) OR (("Mensaje" IS NOT NULL) AND (length(TRIM(BOTH FROM "Mensaje")) > 0)))),
    CONSTRAINT "CK_CAF_Solicitud_Decision_Valor" CHECK ((("Decision")::text = ANY (ARRAY[('APROBADA'::character varying)::text, ('OBSERVADA'::character varying)::text, ('RECHAZADA'::character varying)::text])))
);

-- Name: CAF_Solicitud_Decision_ID_Solicitud_Decision_seq; Type: SEQUENCE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Decision" ALTER COLUMN "ID_Solicitud_Decision" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Decision_ID_Solicitud_Decision_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: CAF_Solicitud_Dia; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Dia" (
    "ID_Solicitud_Dia" bigint NOT NULL,
    "ID_Solicitud" bigint NOT NULL,
    "Fecha" date NOT NULL,
    "Hora_Desde" time without time zone,
    "Hora_Hasta" time without time zone,
    "Origen" character varying(10) DEFAULT 'SOLICITUD'::character varying NOT NULL,
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    CONSTRAINT "CK_CAF_Solicitud_Dia_Flags" CHECK (("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar]))),
    CONSTRAINT "CK_CAF_Solicitud_Dia_Horas" CHECK ((("Hora_Desde" IS NULL) OR ("Hora_Hasta" IS NULL) OR ("Hora_Desde" < "Hora_Hasta"))),
    CONSTRAINT "CK_CAF_Solicitud_Dia_Origen" CHECK ((("Origen")::text = ANY (ARRAY[('SOLICITUD'::character varying)::text, ('EXTENSION'::character varying)::text])))
);

-- Name: CAF_Solicitud_Dia_ID_Solicitud_Dia_seq; Type: SEQUENCE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Dia" ALTER COLUMN "ID_Solicitud_Dia" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Dia_ID_Solicitud_Dia_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: CAF_Solicitud_ID_Solicitud_seq; Type: SEQUENCE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud" ALTER COLUMN "ID_Solicitud" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_ID_Solicitud_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: CAF_Solicitud_Persona; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Persona" (
    "ID_Solicitud_Persona" bigint NOT NULL,
    "ID_Solicitud" bigint NOT NULL,
    "ID_Persona_Externa" bigint NOT NULL,
    "Estado" character varying(20) DEFAULT 'ESPERADA'::character varying NOT NULL,
    "Acceso_Restringido" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "Trae_Equipos" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "Trae_Herramientas" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "Fecha_Hora_Ingreso" timestamp without time zone,
    "Fecha_Hora_Salida" timestamp without time zone,
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    "Aprobacion" character varying(20) DEFAULT 'PENDIENTE'::character varying NOT NULL,
    "Aprobacion_Mensaje" character varying(2000),
    "ID_Usuario_Aprobacion" bigint,
    "Fecha_Aprobacion" timestamp without time zone,
    "Origen" character varying(20) DEFAULT 'SOLICITUD'::character varying NOT NULL,
    "Es_Principal" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "Fecha_Verificacion" timestamp without time zone,
    "ID_Tipo_Acceso_Subtipo" bigint,
    CONSTRAINT "CK_CAF_Solicitud_Persona_Aprobacion" CHECK ((("Aprobacion")::text = ANY (ARRAY[('PENDIENTE'::character varying)::text, ('APROBADA'::character varying)::text, ('OBSERVADA'::character varying)::text, ('RECHAZADA'::character varying)::text, ('RETIRADA'::character varying)::text]))),
    CONSTRAINT "CK_CAF_Solicitud_Persona_Estado" CHECK ((("Estado")::text = ANY (ARRAY[('ESPERADA'::character varying)::text, ('DENTRO'::character varying)::text, ('SALIO'::character varying)::text, ('DENEGADA'::character varying)::text, ('NO_SE_PRESENTO'::character varying)::text]))),
    CONSTRAINT "CK_CAF_Solicitud_Persona_Flags" CHECK ((("Acceso_Restringido" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])) AND ("Trae_Equipos" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])) AND ("Trae_Herramientas" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])) AND ("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])))),
    CONSTRAINT "CK_CAF_Solicitud_Persona_Ingreso" CHECK (((("Estado")::text = 'ESPERADA'::text) OR (("Aprobacion")::text = 'APROBADA'::text))),
    CONSTRAINT "CK_CAF_Solicitud_Persona_Motivo" CHECK (((("Aprobacion")::text <> ALL (ARRAY[('OBSERVADA'::character varying)::text, ('RECHAZADA'::character varying)::text])) OR (("Aprobacion_Mensaje" IS NOT NULL) AND (length(TRIM(BOTH FROM "Aprobacion_Mensaje")) > 0)))),
    CONSTRAINT "CK_CAF_Solicitud_Persona_Origen" CHECK ((("Origen")::text = ANY (ARRAY[('SOLICITUD'::character varying)::text, ('AGREGADA'::character varying)::text, ('AGREGADA_COORDINADOR'::character varying)::text, ('REENVIADA'::character varying)::text, ('REABIERTA'::character varying)::text]))),
    CONSTRAINT "CK_CAF_Solicitud_Persona_Principal" CHECK (("Es_Principal" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])))
);

-- Name: CAF_Solicitud_Persona_ID_Solicitud_Persona_seq; Type: SEQUENCE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Persona" ALTER COLUMN "ID_Solicitud_Persona" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Persona_ID_Solicitud_Persona_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: CAF_Solicitud_Version; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Version" (
    "ID_Solicitud_Version" bigint NOT NULL,
    "ID_Solicitud" bigint NOT NULL,
    "Version" bigint NOT NULL,
    "Contenido_JSON" text NOT NULL,
    "ID_Usuario_Aprobador" bigint,
    "Fecha_Aprobacion" timestamp without time zone NOT NULL,
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    CONSTRAINT "CK_CAF_Solicitud_Version_Flags" CHECK (("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])))
);

-- Name: CAF_Solicitud_Version_ID_Solicitud_Version_seq; Type: SEQUENCE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Version" ALTER COLUMN "ID_Solicitud_Version" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Version_ID_Solicitud_Version_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: CAF_Solicitud_Zona; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Zona" (
    "ID_Solicitud_Zona" bigint NOT NULL,
    "ID_Solicitud" bigint NOT NULL,
    "ID_Catalogo_Zona_Acceso" bigint NOT NULL,
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    CONSTRAINT "CK_CAF_Solicitud_Zona_Flags" CHECK (("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])))
);

-- Name: CAF_Solicitud_Zona_ID_Solicitud_Zona_seq; Type: SEQUENCE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Zona" ALTER COLUMN "ID_Solicitud_Zona" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Zona_ID_Solicitud_Zona_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: CAF_Tipo_Documento_Regla; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Tipo_Documento_Regla" (
    "ID_Tipo_Documento" bigint CONSTRAINT "CAF_Tipo_Documento_Regla_ID_Catalogo_Tipo_Documento_not_null" NOT NULL,
    "Longitud_Min" bigint NOT NULL,
    "Longitud_Max" bigint NOT NULL,
    "Solo_Numeros" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "Etiqueta" character varying(20),
    CONSTRAINT "CK_CAF_Tipo_Documento_Regla_Flags" CHECK (("Solo_Numeros" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar]))),
    CONSTRAINT "CK_CAF_Tipo_Documento_Regla_Longitud" CHECK ((("Longitud_Min" > 0) AND ("Longitud_Max" >= "Longitud_Min")))
);

-- Name: CAF_Usuario_Externo; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Externo" (
    "UsuarioID" bigint NOT NULL,
    "Empresa_Externa" character varying(500)
);

-- Name: CAF_Usuario_Rol; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" (
    "ID_Usuario_Rol" bigint CONSTRAINT "Usuario_Licencia_ID_Usuario_Licencia_not_null" NOT NULL,
    "UsuarioID" bigint CONSTRAINT "Usuario_Licencia_ID_Usuario_not_null" NOT NULL,
    "ID_Rol" bigint CONSTRAINT "Usuario_Licencia_ID_Catalogo_Licencia_not_null" NOT NULL,
    "ID_Catalogo_Sede" bigint CONSTRAINT "Usuario_Licencia_ID_Catalogo_Sede_not_null" NOT NULL,
    "Eliminado" character(1) DEFAULT 'N'::bpchar CONSTRAINT "Usuario_Licencia_Eliminado_not_null" NOT NULL,
    "UsuarioID_Create" bigint CONSTRAINT "Usuario_Licencia_UsuarioID_Create_not_null" NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP CONSTRAINT "Usuario_Licencia_CreateDate_not_null" NOT NULL,
    "UpdateDate" timestamp without time zone,
    CONSTRAINT "CK_Usuario_Licencia_Flags" CHECK (("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])))
);

-- Name: CAF_Usuario_Sesion; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Sesion" (
    "UsuarioID" bigint NOT NULL,
    "Password_Hash" character varying(500),
    "Password_Requiere_Cambio" character(1) DEFAULT 'Y'::bpchar NOT NULL,
    "Token_Restablecer_Hash" character varying(500),
    "Token_Restablecer_Expira" timestamp without time zone,
    "Intentos_Fallidos" bigint DEFAULT 0 NOT NULL,
    "Bloqueado_Hasta" timestamp without time zone,
    "Ultimo_Ingreso" timestamp without time zone,
    CONSTRAINT "CK_CAF_Usuario_Sesion_Cambio" CHECK (("Password_Requiere_Cambio" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar]))),
    CONSTRAINT "CK_CAF_Usuario_Sesion_Intentos" CHECK (("Intentos_Fallidos" >= 0))
);

-- Name: Catalogo_Item_Checklist; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Item_Checklist" (
    "ID_Catalogo_Item_Checklist" bigint NOT NULL,
    "Codigo" character varying(50) NOT NULL,
    "Descripcion" character varying(500) NOT NULL,
    "Ayuda" character varying(500),
    "Etapa" character varying(10) NOT NULL,
    "Condicion" character varying(30) NOT NULL,
    "Es_Critico" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "Orden" bigint DEFAULT 0 NOT NULL,
    "Activo" character(1) DEFAULT 'Y'::bpchar NOT NULL,
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    CONSTRAINT "CK_Catalogo_Item_Checklist_Condicion" CHECK ((("Condicion")::text = ANY (ARRAY[('SIEMPRE'::character varying)::text, ('ZONA_EXIGE_SCTR'::character varying)::text, ('ZONA_EXIGE_EPP'::character varying)::text, ('TRAE_EQUIPOS'::character varying)::text, ('TRAE_HERRAMIENTAS'::character varying)::text, ('SOLO_PRINCIPAL'::character varying)::text, ('SOLO_AYUDANTE'::character varying)::text]))),
    CONSTRAINT "CK_Catalogo_Item_Checklist_Etapa" CHECK ((("Etapa")::text = ANY (ARRAY[('INGRESO'::character varying)::text, ('SALIDA'::character varying)::text]))),
    CONSTRAINT "CK_Catalogo_Item_Checklist_Flags" CHECK ((("Es_Critico" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])) AND ("Activo" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])) AND ("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar]))))
);

-- Name: Catalogo_Item_Checklist_ID_Catalogo_Item_Checklist_seq; Type: SEQUENCE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Item_Checklist" ALTER COLUMN "ID_Catalogo_Item_Checklist" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Item_Checklist_ID_Catalogo_Item_Checklist_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: Catalogo_Motivo_Visita; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Motivo_Visita" (
    "ID_Catalogo_Motivo_Visita" bigint NOT NULL,
    "Codigo" character varying(50) NOT NULL,
    "Descripcion" character varying(500) NOT NULL,
    "Es_Otro" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "Orden" bigint DEFAULT 0 NOT NULL,
    "Activo" character(1) DEFAULT 'Y'::bpchar NOT NULL,
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    CONSTRAINT "CK_Catalogo_Motivo_Visita_Flags" CHECK ((("Es_Otro" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])) AND ("Activo" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])) AND ("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar]))))
);

-- Name: Catalogo_Motivo_Visita_ID_Catalogo_Motivo_Visita_seq; Type: SEQUENCE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Motivo_Visita" ALTER COLUMN "ID_Catalogo_Motivo_Visita" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Motivo_Visita_ID_Catalogo_Motivo_Visita_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: Catalogo_Tipo_Acceso; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tipo_Acceso" (
    "ID_Catalogo_Tipo_Acceso" bigint NOT NULL,
    "Codigo" character varying(50) NOT NULL,
    "Descripcion" character varying(500) NOT NULL,
    "Requiere_Aprobacion" character(1) DEFAULT 'Y'::bpchar NOT NULL,
    "Disponible" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "Orden" bigint DEFAULT 0 NOT NULL,
    "Activo" character(1) DEFAULT 'Y'::bpchar NOT NULL,
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    CONSTRAINT "CK_Catalogo_Tipo_Acceso_Flags" CHECK ((("Requiere_Aprobacion" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])) AND ("Disponible" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])) AND ("Activo" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])) AND ("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar]))))
);

-- Name: Catalogo_Tipo_Acceso_ID_Catalogo_Tipo_Acceso_seq; Type: SEQUENCE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tipo_Acceso" ALTER COLUMN "ID_Catalogo_Tipo_Acceso" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tipo_Acceso_ID_Catalogo_Tipo_Acceso_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: Catalogo_Tipo_Incidencia; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tipo_Incidencia" (
    "ID_Catalogo_Tipo_Incidencia" bigint NOT NULL,
    "Codigo" character varying(50) NOT NULL,
    "Descripcion" character varying(500) NOT NULL,
    "Es_Otro" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "Orden" bigint DEFAULT 0 NOT NULL,
    "Activo" character(1) DEFAULT 'Y'::bpchar NOT NULL,
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    CONSTRAINT "CK_Catalogo_Tipo_Incidencia_Flags" CHECK ((("Es_Otro" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])) AND ("Activo" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])) AND ("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar]))))
);

-- Name: Catalogo_Tipo_Incidencia_ID_Catalogo_Tipo_Incidencia_seq; Type: SEQUENCE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tipo_Incidencia" ALTER COLUMN "ID_Catalogo_Tipo_Incidencia" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tipo_Incidencia_ID_Catalogo_Tipo_Incidencia_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: Catalogo_Tratamiento_Desviacion; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tratamiento_Desviacion" (
    "ID_Catalogo_Tratamiento_Desviacion" bigint CONSTRAINT "Catalogo_Tratamiento_Desvia_ID_Catalogo_Tratamiento_De_not_null" NOT NULL,
    "Codigo" character varying(50) NOT NULL,
    "Descripcion" character varying(500) NOT NULL,
    "Aplica_Ingreso" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "Aplica_Salida" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "Resultado_Ingreso" character varying(30),
    "Resultado_Salida" character varying(30),
    "Es_Otro" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "Orden" bigint DEFAULT 0 NOT NULL,
    "Activo" character(1) DEFAULT 'Y'::bpchar NOT NULL,
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    CONSTRAINT "CK_Catalogo_Tratamiento_Desviacion_Flags" CHECK ((("Aplica_Ingreso" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])) AND ("Aplica_Salida" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])) AND ("Es_Otro" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])) AND ("Activo" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])) AND ("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])))),
    CONSTRAINT "CK_Catalogo_Tratamiento_Desviacion_Res_Ing" CHECK ((("Resultado_Ingreso" IS NULL) OR (("Resultado_Ingreso")::text = ANY (ARRAY[('INGRESA'::character varying)::text, ('INGRESA_RESTRINGIDO'::character varying)::text, ('NO_INGRESA'::character varying)::text])))),
    CONSTRAINT "CK_Catalogo_Tratamiento_Desviacion_Res_Sal" CHECK ((("Resultado_Salida" IS NULL) OR (("Resultado_Salida")::text = ANY (ARRAY[('SALE'::character varying)::text, ('SALE_RETIENE_ELEMENTO'::character varying)::text]))))
);

-- Name: Catalogo_Tratamiento_Desviaci_ID_Catalogo_Tratamiento_Desvi_seq; Type: SEQUENCE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tratamiento_Desviacion" ALTER COLUMN "ID_Catalogo_Tratamiento_Desviacion" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tratamiento_Desviaci_ID_Catalogo_Tratamiento_Desvi_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: Catalogo_Zona_Acceso; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Zona_Acceso" (
    "ID_Catalogo_Zona_Acceso" bigint NOT NULL,
    "ID_Catalogo_Sede" bigint NOT NULL,
    "Codigo" character varying(50) NOT NULL,
    "Descripcion" character varying(500) NOT NULL,
    "Tipo_Zona" character varying(20) NOT NULL,
    "Exige_SCTR" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "Exige_EPP" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "Orden" bigint DEFAULT 0 NOT NULL,
    "Activo" character(1) DEFAULT 'Y'::bpchar NOT NULL,
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    CONSTRAINT "CK_Catalogo_Zona_Acceso_Flags" CHECK ((("Exige_SCTR" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])) AND ("Exige_EPP" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])) AND ("Activo" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])) AND ("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])))),
    CONSTRAINT "CK_Catalogo_Zona_Acceso_Tipo" CHECK ((("Tipo_Zona")::text = ANY (ARRAY[('ADMINISTRATIVA'::character varying)::text, ('OPERATIVA'::character varying)::text])))
);

-- Name: Catalogo_Zona_Acceso_ID_Catalogo_Zona_Acceso_seq; Type: SEQUENCE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Zona_Acceso" ALTER COLUMN "ID_Catalogo_Zona_Acceso" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Zona_Acceso_ID_Catalogo_Zona_Acceso_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: Licencia_Permiso_ID_Licencia_Permiso_seq; Type: SEQUENCE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" ALTER COLUMN "ID_Rol_Licencia" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "TRIANONSATELITAL_CAF_PRODD"."Licencia_Permiso_ID_Licencia_Permiso_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: Tipo_Acceso_Item_Checklist; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Item_Checklist" (
    "ID_Tipo_Acceso_Item_Checklist" bigint CONSTRAINT "Tipo_Acceso_Item_Checklist_ID_Tipo_Acceso_Item_Checkli_not_null" NOT NULL,
    "ID_Catalogo_Tipo_Acceso" bigint NOT NULL,
    "ID_Catalogo_Item_Checklist" bigint NOT NULL,
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    "ID_Tipo_Acceso_Subtipo" bigint,
    CONSTRAINT "CK_Tipo_Acceso_Item_Checklist_Flags" CHECK (("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])))
);

-- Name: Tipo_Acceso_Item_Checklist_ID_Tipo_Acceso_Item_Checklist_seq; Type: SEQUENCE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Item_Checklist" ALTER COLUMN "ID_Tipo_Acceso_Item_Checklist" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Item_Checklist_ID_Tipo_Acceso_Item_Checklist_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: Tipo_Acceso_Paso_Aprobacion; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Paso_Aprobacion" (
    "ID_Tipo_Acceso_Paso_Aprobacion" bigint CONSTRAINT "Tipo_Acceso_Paso_Aprobacion_ID_Tipo_Acceso_Paso_Aproba_not_null" NOT NULL,
    "ID_Catalogo_Tipo_Acceso" bigint NOT NULL,
    "Orden" bigint NOT NULL,
    "Codigo" character varying(50) NOT NULL,
    "Descripcion" character varying(500) NOT NULL,
    "Alcance" character varying(20) DEFAULT 'PERSONA'::character varying NOT NULL,
    "Tipo_Aprobador" character varying(20) DEFAULT 'ROL'::character varying NOT NULL,
    "ID_Rol" bigint,
    "Condicion" character varying(30) DEFAULT 'SIEMPRE'::character varying NOT NULL,
    "Obligatorio" character(1) DEFAULT 'Y'::bpchar NOT NULL,
    "Activo" character(1) DEFAULT 'Y'::bpchar NOT NULL,
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    CONSTRAINT "CK_Tipo_Acceso_Paso_Alcance" CHECK ((("Alcance")::text = ANY (ARRAY[('PERSONA'::character varying)::text, ('SOLICITUD'::character varying)::text]))),
    CONSTRAINT "CK_Tipo_Acceso_Paso_Aprobador" CHECK ((("Tipo_Aprobador")::text = 'ROL'::text)),
    CONSTRAINT "CK_Tipo_Acceso_Paso_Condicion" CHECK ((("Condicion")::text = 'SIEMPRE'::text)),
    CONSTRAINT "CK_Tipo_Acceso_Paso_Flags" CHECK ((("Obligatorio" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])) AND ("Activo" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])) AND ("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])))),
    CONSTRAINT "CK_Tipo_Acceso_Paso_Orden" CHECK (("Orden" >= 1)),
    CONSTRAINT "CK_Tipo_Acceso_Paso_Rol" CHECK (((("Tipo_Aprobador")::text <> 'ROL'::text) OR ("ID_Rol" IS NOT NULL)))
);

-- Name: Tipo_Acceso_Paso_Aprobacion_ID_Tipo_Acceso_Paso_Aprobacion_seq; Type: SEQUENCE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Paso_Aprobacion" ALTER COLUMN "ID_Tipo_Acceso_Paso_Aprobacion" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Paso_Aprobacion_ID_Tipo_Acceso_Paso_Aprobacion_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: Tipo_Acceso_Subtipo; Type: TABLE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TABLE "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Subtipo" (
    "ID_Tipo_Acceso_Subtipo" bigint NOT NULL,
    "ID_Catalogo_Tipo_Acceso" bigint NOT NULL,
    "Codigo" character varying(50) NOT NULL,
    "Descripcion" character varying(200) NOT NULL,
    "Orden" bigint DEFAULT 0 NOT NULL,
    "Activo" character(1) DEFAULT 'Y'::bpchar NOT NULL,
    "Eliminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    "UsuarioID_Create" bigint NOT NULL,
    "UsuarioID_Update" bigint,
    "CreateDate" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "UpdateDate" timestamp without time zone,
    "Es_Predeterminado" character(1) DEFAULT 'N'::bpchar NOT NULL,
    CONSTRAINT "CK_Tipo_Acceso_Subtipo_Flags" CHECK ((("Activo" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])) AND ("Eliminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])))),
    CONSTRAINT "CK_Tipo_Acceso_Subtipo_Pred" CHECK (("Es_Predeterminado" = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])))
);

-- Name: Tipo_Acceso_Subtipo_ID_Tipo_Acceso_Subtipo_seq; Type: SEQUENCE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Subtipo" ALTER COLUMN "ID_Tipo_Acceso_Subtipo" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Subtipo_ID_Tipo_Acceso_Subtipo_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: Usuario_Licencia_ID_Usuario_Licencia_seq; Type: SEQUENCE; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" ALTER COLUMN "ID_Usuario_Rol" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "TRIANONSATELITAL_CAF_PRODD"."Usuario_Licencia_ID_Usuario_Licencia_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Name: CAF_Personal_Extension CAF_Personal_Extension_pkey; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Personal_Extension"
    ADD CONSTRAINT "CAF_Personal_Extension_pkey" PRIMARY KEY ("ID_Personal");

-- Name: CAF_Rol CAF_Rol_Codigo_key; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol"
    ADD CONSTRAINT "CAF_Rol_Codigo_key" UNIQUE ("Codigo");

-- Name: CAF_Rol CAF_Rol_pkey; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol"
    ADD CONSTRAINT "CAF_Rol_pkey" PRIMARY KEY ("ID_Rol");

-- Name: CAF_Tipo_Documento_Regla CAF_Tipo_Documento_Regla_pkey; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Tipo_Documento_Regla"
    ADD CONSTRAINT "CAF_Tipo_Documento_Regla_pkey" PRIMARY KEY ("ID_Tipo_Documento");

-- Name: CAF_Usuario_Externo CAF_Usuario_Externo_pkey; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Externo"
    ADD CONSTRAINT "CAF_Usuario_Externo_pkey" PRIMARY KEY ("UsuarioID");

-- Name: CAF_Usuario_Sesion CAF_Usuario_Sesion_pkey; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Sesion"
    ADD CONSTRAINT "CAF_Usuario_Sesion_pkey" PRIMARY KEY ("UsuarioID");

-- Name: CAF_Correo_Adjunto PK_CAF_Correo_Adjunto; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Correo_Adjunto"
    ADD CONSTRAINT "PK_CAF_Correo_Adjunto" PRIMARY KEY ("ID_Correo_Adjunto");

-- Name: CAF_Correo_Alias PK_CAF_Correo_Alias; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Correo_Alias"
    ADD CONSTRAINT "PK_CAF_Correo_Alias" PRIMARY KEY ("ID_Correo_Alias");

-- Name: CAF_Correo_Pendiente PK_CAF_Correo_Pendiente; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Correo_Pendiente"
    ADD CONSTRAINT "PK_CAF_Correo_Pendiente" PRIMARY KEY ("ID_Correo_Pendiente");

-- Name: CAF_Desviacion PK_CAF_Desviacion; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Desviacion"
    ADD CONSTRAINT "PK_CAF_Desviacion" PRIMARY KEY ("ID_Desviacion");

-- Name: CAF_Documento_Ingreso PK_CAF_Documento_Ingreso; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Documento_Ingreso"
    ADD CONSTRAINT "PK_CAF_Documento_Ingreso" PRIMARY KEY ("ID_Documento_Ingreso");

-- Name: CAF_Documento_Ingreso_Persona PK_CAF_Documento_Ingreso_Persona; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Documento_Ingreso_Persona"
    ADD CONSTRAINT "PK_CAF_Documento_Ingreso_Persona" PRIMARY KEY ("ID_Documento_Ingreso_Persona");

-- Name: CAF_Evento PK_CAF_Evento; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Evento"
    ADD CONSTRAINT "PK_CAF_Evento" PRIMARY KEY ("ID_Evento");

-- Name: CAF_Incidencia PK_CAF_Incidencia; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Incidencia"
    ADD CONSTRAINT "PK_CAF_Incidencia" PRIMARY KEY ("ID_Incidencia");

-- Name: CAF_Incidencia_Persona PK_CAF_Incidencia_Persona; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Incidencia_Persona"
    ADD CONSTRAINT "PK_CAF_Incidencia_Persona" PRIMARY KEY ("ID_Incidencia_Persona");

-- Name: CAF_Parametro PK_CAF_Parametro; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Parametro"
    ADD CONSTRAINT "PK_CAF_Parametro" PRIMARY KEY ("ID_Parametro");

-- Name: CAF_Persona_Externa PK_CAF_Persona_Externa; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Persona_Externa"
    ADD CONSTRAINT "PK_CAF_Persona_Externa" PRIMARY KEY ("ID_Persona_Externa");

-- Name: CAF_Registro_Acceso PK_CAF_Registro_Acceso; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Registro_Acceso"
    ADD CONSTRAINT "PK_CAF_Registro_Acceso" PRIMARY KEY ("ID_Registro_Acceso");

-- Name: CAF_Registro_Checklist PK_CAF_Registro_Checklist; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Registro_Checklist"
    ADD CONSTRAINT "PK_CAF_Registro_Checklist" PRIMARY KEY ("ID_Registro_Checklist");

-- Name: CAF_Respaldo PK_CAF_Respaldo; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Respaldo"
    ADD CONSTRAINT "PK_CAF_Respaldo" PRIMARY KEY ("ID_Respaldo");

-- Name: CAF_Respaldo_Persona PK_CAF_Respaldo_Persona; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Respaldo_Persona"
    ADD CONSTRAINT "PK_CAF_Respaldo_Persona" PRIMARY KEY ("ID_Respaldo_Persona");

-- Name: CAF_Solicitud PK_CAF_Solicitud; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud"
    ADD CONSTRAINT "PK_CAF_Solicitud" PRIMARY KEY ("ID_Solicitud");

-- Name: CAF_Solicitud_Adjunto PK_CAF_Solicitud_Adjunto; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Adjunto"
    ADD CONSTRAINT "PK_CAF_Solicitud_Adjunto" PRIMARY KEY ("ID_Solicitud_Adjunto");

-- Name: CAF_Solicitud_Copia_Correo PK_CAF_Solicitud_Copia_Correo; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Copia_Correo"
    ADD CONSTRAINT "PK_CAF_Solicitud_Copia_Correo" PRIMARY KEY ("ID_Solicitud_Copia_Correo");

-- Name: CAF_Solicitud_Decision PK_CAF_Solicitud_Decision; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Decision"
    ADD CONSTRAINT "PK_CAF_Solicitud_Decision" PRIMARY KEY ("ID_Solicitud_Decision");

-- Name: CAF_Solicitud_Dia PK_CAF_Solicitud_Dia; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Dia"
    ADD CONSTRAINT "PK_CAF_Solicitud_Dia" PRIMARY KEY ("ID_Solicitud_Dia");

-- Name: CAF_Solicitud_Persona PK_CAF_Solicitud_Persona; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Persona"
    ADD CONSTRAINT "PK_CAF_Solicitud_Persona" PRIMARY KEY ("ID_Solicitud_Persona");

-- Name: CAF_Solicitud_Version PK_CAF_Solicitud_Version; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Version"
    ADD CONSTRAINT "PK_CAF_Solicitud_Version" PRIMARY KEY ("ID_Solicitud_Version");

-- Name: CAF_Solicitud_Zona PK_CAF_Solicitud_Zona; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Zona"
    ADD CONSTRAINT "PK_CAF_Solicitud_Zona" PRIMARY KEY ("ID_Solicitud_Zona");

-- Name: Catalogo_Item_Checklist PK_Catalogo_Item_Checklist; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Item_Checklist"
    ADD CONSTRAINT "PK_Catalogo_Item_Checklist" PRIMARY KEY ("ID_Catalogo_Item_Checklist");

-- Name: Catalogo_Motivo_Visita PK_Catalogo_Motivo_Visita; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Motivo_Visita"
    ADD CONSTRAINT "PK_Catalogo_Motivo_Visita" PRIMARY KEY ("ID_Catalogo_Motivo_Visita");

-- Name: Catalogo_Tipo_Acceso PK_Catalogo_Tipo_Acceso; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tipo_Acceso"
    ADD CONSTRAINT "PK_Catalogo_Tipo_Acceso" PRIMARY KEY ("ID_Catalogo_Tipo_Acceso");

-- Name: Catalogo_Tipo_Incidencia PK_Catalogo_Tipo_Incidencia; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tipo_Incidencia"
    ADD CONSTRAINT "PK_Catalogo_Tipo_Incidencia" PRIMARY KEY ("ID_Catalogo_Tipo_Incidencia");

-- Name: Catalogo_Tratamiento_Desviacion PK_Catalogo_Tratamiento_Desviacion; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tratamiento_Desviacion"
    ADD CONSTRAINT "PK_Catalogo_Tratamiento_Desviacion" PRIMARY KEY ("ID_Catalogo_Tratamiento_Desviacion");

-- Name: Catalogo_Zona_Acceso PK_Catalogo_Zona_Acceso; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Zona_Acceso"
    ADD CONSTRAINT "PK_Catalogo_Zona_Acceso" PRIMARY KEY ("ID_Catalogo_Zona_Acceso");

-- Name: CAF_Rol_Licencia PK_Licencia_Permiso; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia"
    ADD CONSTRAINT "PK_Licencia_Permiso" PRIMARY KEY ("ID_Rol_Licencia");

-- Name: Tipo_Acceso_Item_Checklist PK_Tipo_Acceso_Item_Checklist; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Item_Checklist"
    ADD CONSTRAINT "PK_Tipo_Acceso_Item_Checklist" PRIMARY KEY ("ID_Tipo_Acceso_Item_Checklist");

-- Name: Tipo_Acceso_Paso_Aprobacion PK_Tipo_Acceso_Paso_Aprobacion; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Paso_Aprobacion"
    ADD CONSTRAINT "PK_Tipo_Acceso_Paso_Aprobacion" PRIMARY KEY ("ID_Tipo_Acceso_Paso_Aprobacion");

-- Name: Tipo_Acceso_Subtipo PK_Tipo_Acceso_Subtipo; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Subtipo"
    ADD CONSTRAINT "PK_Tipo_Acceso_Subtipo" PRIMARY KEY ("ID_Tipo_Acceso_Subtipo");

-- Name: CAF_Usuario_Rol PK_Usuario_Licencia; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol"
    ADD CONSTRAINT "PK_Usuario_Licencia" PRIMARY KEY ("ID_Usuario_Rol");

-- Name: CAF_Desviacion UQ_CAF_Desviacion_Codigo; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Desviacion"
    ADD CONSTRAINT "UQ_CAF_Desviacion_Codigo" UNIQUE ("Codigo");

-- Name: CAF_Desviacion UQ_CAF_Desviacion_Registro; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Desviacion"
    ADD CONSTRAINT "UQ_CAF_Desviacion_Registro" UNIQUE ("ID_Registro_Acceso");

-- Name: CAF_Incidencia UQ_CAF_Incidencia_Codigo; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Incidencia"
    ADD CONSTRAINT "UQ_CAF_Incidencia_Codigo" UNIQUE ("Codigo");

-- Name: CAF_Incidencia_Persona UQ_CAF_Incidencia_Persona; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Incidencia_Persona"
    ADD CONSTRAINT "UQ_CAF_Incidencia_Persona" UNIQUE ("ID_Incidencia", "ID_Solicitud_Persona");

-- Name: CAF_Parametro UQ_CAF_Parametro_Clave; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Parametro"
    ADD CONSTRAINT "UQ_CAF_Parametro_Clave" UNIQUE ("Clave");

-- Name: CAF_Persona_Externa UQ_CAF_Persona_Externa_Documento; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Persona_Externa"
    ADD CONSTRAINT "UQ_CAF_Persona_Externa_Documento" UNIQUE ("ID_Tipo_Documento", "Numero_Documento");

-- Name: CAF_Registro_Checklist UQ_CAF_Registro_Checklist; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Registro_Checklist"
    ADD CONSTRAINT "UQ_CAF_Registro_Checklist" UNIQUE ("ID_Registro_Acceso", "ID_Catalogo_Item_Checklist");

-- Name: CAF_Respaldo_Persona UQ_CAF_Respaldo_Persona; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Respaldo_Persona"
    ADD CONSTRAINT "UQ_CAF_Respaldo_Persona" UNIQUE ("ID_Respaldo", "ID_Solicitud_Persona");

-- Name: CAF_Rol_Licencia UQ_CAF_Rol_Licencia; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia"
    ADD CONSTRAINT "UQ_CAF_Rol_Licencia" UNIQUE ("ID_Rol", "ID_Licencia");

-- Name: CAF_Solicitud UQ_CAF_Solicitud_Codigo; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud"
    ADD CONSTRAINT "UQ_CAF_Solicitud_Codigo" UNIQUE ("Codigo");

-- Name: CAF_Solicitud_Copia_Correo UQ_CAF_Solicitud_Copia_Correo; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Copia_Correo"
    ADD CONSTRAINT "UQ_CAF_Solicitud_Copia_Correo" UNIQUE ("ID_Solicitud", "Correo");

-- Name: CAF_Solicitud_Dia UQ_CAF_Solicitud_Dia_Fecha; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Dia"
    ADD CONSTRAINT "UQ_CAF_Solicitud_Dia_Fecha" UNIQUE ("ID_Solicitud", "Fecha");

-- Name: CAF_Solicitud_Persona UQ_CAF_Solicitud_Persona; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Persona"
    ADD CONSTRAINT "UQ_CAF_Solicitud_Persona" UNIQUE ("ID_Solicitud", "ID_Persona_Externa");

-- Name: CAF_Solicitud_Version UQ_CAF_Solicitud_Version; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Version"
    ADD CONSTRAINT "UQ_CAF_Solicitud_Version" UNIQUE ("ID_Solicitud", "Version");

-- Name: CAF_Solicitud_Zona UQ_CAF_Solicitud_Zona; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Zona"
    ADD CONSTRAINT "UQ_CAF_Solicitud_Zona" UNIQUE ("ID_Solicitud", "ID_Catalogo_Zona_Acceso");

-- Name: Catalogo_Item_Checklist UQ_Catalogo_Item_Checklist_Codigo; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Item_Checklist"
    ADD CONSTRAINT "UQ_Catalogo_Item_Checklist_Codigo" UNIQUE ("Codigo");

-- Name: Catalogo_Motivo_Visita UQ_Catalogo_Motivo_Visita_Codigo; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Motivo_Visita"
    ADD CONSTRAINT "UQ_Catalogo_Motivo_Visita_Codigo" UNIQUE ("Codigo");

-- Name: Catalogo_Tipo_Acceso UQ_Catalogo_Tipo_Acceso_Codigo; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tipo_Acceso"
    ADD CONSTRAINT "UQ_Catalogo_Tipo_Acceso_Codigo" UNIQUE ("Codigo");

-- Name: Catalogo_Tipo_Incidencia UQ_Catalogo_Tipo_Incidencia_Codigo; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tipo_Incidencia"
    ADD CONSTRAINT "UQ_Catalogo_Tipo_Incidencia_Codigo" UNIQUE ("Codigo");

-- Name: Catalogo_Tratamiento_Desviacion UQ_Catalogo_Tratamiento_Desviacion_Codigo; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tratamiento_Desviacion"
    ADD CONSTRAINT "UQ_Catalogo_Tratamiento_Desviacion_Codigo" UNIQUE ("Codigo");

-- Name: Catalogo_Zona_Acceso UQ_Catalogo_Zona_Acceso_Sede_Codigo; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Zona_Acceso"
    ADD CONSTRAINT "UQ_Catalogo_Zona_Acceso_Sede_Codigo" UNIQUE ("ID_Catalogo_Sede", "Codigo");

-- Name: Tipo_Acceso_Paso_Aprobacion UQ_Tipo_Acceso_Paso_Aprobacion; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Paso_Aprobacion"
    ADD CONSTRAINT "UQ_Tipo_Acceso_Paso_Aprobacion" UNIQUE ("ID_Catalogo_Tipo_Acceso", "Codigo");

-- Name: Tipo_Acceso_Subtipo UQ_Tipo_Acceso_Subtipo; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Subtipo"
    ADD CONSTRAINT "UQ_Tipo_Acceso_Subtipo" UNIQUE ("ID_Catalogo_Tipo_Acceso", "Codigo");

-- Name: CAF_Usuario_Rol UQ_Usuario_Licencia; Type: CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol"
    ADD CONSTRAINT "UQ_Usuario_Licencia" UNIQUE ("UsuarioID", "ID_Rol", "ID_Catalogo_Sede");

-- Name: IX_CAF_Correo_Adjunto_Correo; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_CAF_Correo_Adjunto_Correo" ON "TRIANONSATELITAL_CAF_PRODD"."CAF_Correo_Adjunto" USING btree ("ID_Correo_Pendiente");

-- Name: IX_CAF_Correo_Adjunto_Token; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_CAF_Correo_Adjunto_Token" ON "TRIANONSATELITAL_CAF_PRODD"."CAF_Correo_Adjunto" USING btree ("Token", "ID_Solicitud");

-- Name: IX_CAF_Correo_Pendiente_Estado; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_CAF_Correo_Pendiente_Estado" ON "TRIANONSATELITAL_CAF_PRODD"."CAF_Correo_Pendiente" USING btree ("Estado", "CreateDate");

-- Name: IX_CAF_Desviacion_Estado; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_CAF_Desviacion_Estado" ON "TRIANONSATELITAL_CAF_PRODD"."CAF_Desviacion" USING btree ("Estado", "Eliminado", "CreateDate");

-- Name: IX_CAF_Documento_Ingreso_Almacen; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_CAF_Documento_Ingreso_Almacen" ON "TRIANONSATELITAL_CAF_PRODD"."CAF_Documento_Ingreso" USING btree ("Almacen", "ID_Documento_Ingreso");

-- Name: IX_CAF_Documento_Ingreso_Dia; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_CAF_Documento_Ingreso_Dia" ON "TRIANONSATELITAL_CAF_PRODD"."CAF_Documento_Ingreso" USING btree ("ID_Catalogo_Sede", "Fecha_Registro", "Eliminado");

-- Name: IX_CAF_Documento_Ingreso_Persona_Per; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_CAF_Documento_Ingreso_Persona_Per" ON "TRIANONSATELITAL_CAF_PRODD"."CAF_Documento_Ingreso_Persona" USING btree ("ID_Solicitud_Persona") WHERE ("Eliminado" = 'N'::bpchar);

-- Name: IX_CAF_Evento_Entidad; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_CAF_Evento_Entidad" ON "TRIANONSATELITAL_CAF_PRODD"."CAF_Evento" USING btree ("Entidad", "ID_Entidad");

-- Name: IX_CAF_Evento_Solicitud; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_CAF_Evento_Solicitud" ON "TRIANONSATELITAL_CAF_PRODD"."CAF_Evento" USING btree ("ID_Solicitud", "Fecha_Evento");

-- Name: IX_CAF_Incidencia_Estado; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_CAF_Incidencia_Estado" ON "TRIANONSATELITAL_CAF_PRODD"."CAF_Incidencia" USING btree ("ID_Catalogo_Sede", "Estado", "Fecha_Hora_Hecho");

-- Name: IX_CAF_Incidencia_Persona_Persona; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_CAF_Incidencia_Persona_Persona" ON "TRIANONSATELITAL_CAF_PRODD"."CAF_Incidencia_Persona" USING btree ("ID_Solicitud_Persona");

-- Name: IX_CAF_Persona_Externa_Nombre; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_CAF_Persona_Externa_Nombre" ON "TRIANONSATELITAL_CAF_PRODD"."CAF_Persona_Externa" USING btree ("Apellido_Paterno", "Nombres");

-- Name: IX_CAF_Personal_Extension_Sede; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_CAF_Personal_Extension_Sede" ON "TRIANONSATELITAL_CAF_PRODD"."CAF_Personal_Extension" USING btree ("ID_Catalogo_Sede");

-- Name: IX_CAF_Registro_Acceso_Persona; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_CAF_Registro_Acceso_Persona" ON "TRIANONSATELITAL_CAF_PRODD"."CAF_Registro_Acceso" USING btree ("ID_Solicitud_Persona", "Tipo_Movimiento");

-- Name: IX_CAF_Registro_Acceso_Reporte; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_CAF_Registro_Acceso_Reporte" ON "TRIANONSATELITAL_CAF_PRODD"."CAF_Registro_Acceso" USING btree ("ID_Catalogo_Sede", "Fecha_Hora");

-- Name: IX_CAF_Respaldo_Persona_Persona; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_CAF_Respaldo_Persona_Persona" ON "TRIANONSATELITAL_CAF_PRODD"."CAF_Respaldo_Persona" USING btree ("ID_Solicitud_Persona");

-- Name: IX_CAF_Respaldo_Sede_Fecha; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_CAF_Respaldo_Sede_Fecha" ON "TRIANONSATELITAL_CAF_PRODD"."CAF_Respaldo" USING btree ("ID_Catalogo_Sede", "Fecha_Hora");

-- Name: IX_CAF_Solicitud_Adjunto_Almacen; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_CAF_Solicitud_Adjunto_Almacen" ON "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Adjunto" USING btree ("Almacen", "ID_Solicitud_Adjunto");

-- Name: IX_CAF_Solicitud_Adjunto_Solicitud; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_CAF_Solicitud_Adjunto_Solicitud" ON "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Adjunto" USING btree ("ID_Solicitud", "Eliminado");

-- Name: IX_CAF_Solicitud_Decision_Paso; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_CAF_Solicitud_Decision_Paso" ON "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Decision" USING btree ("ID_Tipo_Acceso_Paso_Aprobacion", "Vigente");

-- Name: IX_CAF_Solicitud_Decision_Persona; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_CAF_Solicitud_Decision_Persona" ON "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Decision" USING btree ("ID_Solicitud_Persona", "Vigente");

-- Name: IX_CAF_Solicitud_Dia_Fecha; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_CAF_Solicitud_Dia_Fecha" ON "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Dia" USING btree ("Fecha", "ID_Solicitud");

-- Name: IX_CAF_Solicitud_Persona_Aprobacion; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_CAF_Solicitud_Persona_Aprobacion" ON "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Persona" USING btree ("ID_Solicitud", "Aprobacion", "Eliminado");

-- Name: IX_CAF_Solicitud_Persona_Estado; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_CAF_Solicitud_Persona_Estado" ON "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Persona" USING btree ("Estado", "Eliminado");

-- Name: IX_CAF_Solicitud_Persona_Persona; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_CAF_Solicitud_Persona_Persona" ON "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Persona" USING btree ("ID_Persona_Externa", "Estado");

-- Name: IX_CAF_Solicitud_Sede_Estado_Fecha; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_CAF_Solicitud_Sede_Estado_Fecha" ON "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud" USING btree ("ID_Catalogo_Sede", "Estado", "Fecha_Hora_Prevista");

-- Name: IX_CAF_Solicitud_Solicitante; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_CAF_Solicitud_Solicitante" ON "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud" USING btree ("ID_Usuario_Solicitante", "Eliminado", "Fecha_Hora_Prevista");

-- Name: IX_CAF_Usuario_Sesion_Token; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_CAF_Usuario_Sesion_Token" ON "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Sesion" USING btree ("Token_Restablecer_Hash");

-- Name: IX_Catalogo_Item_Checklist_Activa; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_Catalogo_Item_Checklist_Activa" ON "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Item_Checklist" USING btree ("Etapa", "Eliminado", "Activo", "Orden");

-- Name: IX_Catalogo_Motivo_Visita_Activa; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_Catalogo_Motivo_Visita_Activa" ON "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Motivo_Visita" USING btree ("Eliminado", "Activo", "Orden");

-- Name: IX_Catalogo_Tipo_Acceso_Activa; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_Catalogo_Tipo_Acceso_Activa" ON "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tipo_Acceso" USING btree ("Eliminado", "Activo", "Orden");

-- Name: IX_Catalogo_Tipo_Incidencia_Activa; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_Catalogo_Tipo_Incidencia_Activa" ON "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tipo_Incidencia" USING btree ("Eliminado", "Activo", "Orden");

-- Name: IX_Catalogo_Tratamiento_Desviacion_Activa; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_Catalogo_Tratamiento_Desviacion_Activa" ON "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tratamiento_Desviacion" USING btree ("Eliminado", "Activo", "Orden");

-- Name: IX_Catalogo_Zona_Acceso_Activa; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_Catalogo_Zona_Acceso_Activa" ON "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Zona_Acceso" USING btree ("ID_Catalogo_Sede", "Eliminado", "Activo", "Orden");

-- Name: IX_Licencia_Permiso_Licencia; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_Licencia_Permiso_Licencia" ON "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" USING btree ("ID_Rol", "Eliminado");

-- Name: IX_Tipo_Acceso_Item_Checklist_Tipo; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_Tipo_Acceso_Item_Checklist_Tipo" ON "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Item_Checklist" USING btree ("ID_Catalogo_Tipo_Acceso", "Eliminado");

-- Name: IX_Tipo_Acceso_Paso_Tipo; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_Tipo_Acceso_Paso_Tipo" ON "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Paso_Aprobacion" USING btree ("ID_Catalogo_Tipo_Acceso", "Eliminado", "Orden");

-- Name: IX_Usuario_Licencia_Usuario; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE INDEX "IX_Usuario_Licencia_Usuario" ON "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" USING btree ("UsuarioID", "Eliminado");

-- Name: UX_CAF_Documento_Ingreso_Persona; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE UNIQUE INDEX "UX_CAF_Documento_Ingreso_Persona" ON "TRIANONSATELITAL_CAF_PRODD"."CAF_Documento_Ingreso_Persona" USING btree ("ID_Documento_Ingreso", "ID_Solicitud_Persona") WHERE ("Eliminado" = 'N'::bpchar);

-- Name: UX_Tipo_Acceso_Item_Checklist; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE UNIQUE INDEX "UX_Tipo_Acceso_Item_Checklist" ON "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Item_Checklist" USING btree ("ID_Catalogo_Tipo_Acceso", "ID_Catalogo_Item_Checklist", COALESCE("ID_Tipo_Acceso_Subtipo", (0)::bigint));

-- Name: UX_Tipo_Acceso_Subtipo_Pred; Type: INDEX; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE UNIQUE INDEX "UX_Tipo_Acceso_Subtipo_Pred" ON "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Subtipo" USING btree ("ID_Catalogo_Tipo_Acceso") WHERE (("Es_Predeterminado" = 'Y'::bpchar) AND ("Eliminado" = 'N'::bpchar));

-- Name: CAF_Solicitud_Persona TR_CAF_Solicitud_Persona_Subtipo; Type: TRIGGER; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

CREATE TRIGGER "TR_CAF_Solicitud_Persona_Subtipo" BEFORE INSERT ON "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Persona" FOR EACH ROW EXECUTE FUNCTION "TRIANONSATELITAL_CAF_PRODD"."TRG_CAF_Solicitud_Persona_Subtipo"();

-- Name: CAF_Correo_Adjunto FK_CAF_Correo_Adjunto_Correo; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Correo_Adjunto"
    ADD CONSTRAINT "FK_CAF_Correo_Adjunto_Correo" FOREIGN KEY ("ID_Correo_Pendiente") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."CAF_Correo_Pendiente"("ID_Correo_Pendiente");

-- Name: CAF_Correo_Adjunto FK_CAF_Correo_Adjunto_Solicitud; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Correo_Adjunto"
    ADD CONSTRAINT "FK_CAF_Correo_Adjunto_Solicitud" FOREIGN KEY ("ID_Solicitud") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud"("ID_Solicitud");

-- Name: CAF_Correo_Pendiente FK_CAF_Correo_Pendiente_Solicitud; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Correo_Pendiente"
    ADD CONSTRAINT "FK_CAF_Correo_Pendiente_Solicitud" FOREIGN KEY ("ID_Solicitud") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud"("ID_Solicitud");

-- Name: CAF_Desviacion FK_CAF_Desviacion_Incidencia; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Desviacion"
    ADD CONSTRAINT "FK_CAF_Desviacion_Incidencia" FOREIGN KEY ("ID_Incidencia") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."CAF_Incidencia"("ID_Incidencia");

-- Name: CAF_Desviacion FK_CAF_Desviacion_Registro; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Desviacion"
    ADD CONSTRAINT "FK_CAF_Desviacion_Registro" FOREIGN KEY ("ID_Registro_Acceso") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."CAF_Registro_Acceso"("ID_Registro_Acceso");

-- Name: CAF_Desviacion FK_CAF_Desviacion_Tratamiento; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Desviacion"
    ADD CONSTRAINT "FK_CAF_Desviacion_Tratamiento" FOREIGN KEY ("ID_Catalogo_Tratamiento_Desviacion") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tratamiento_Desviacion"("ID_Catalogo_Tratamiento_Desviacion");

-- Name: CAF_Documento_Ingreso_Persona FK_CAF_Doc_Ingreso_Persona_Doc; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Documento_Ingreso_Persona"
    ADD CONSTRAINT "FK_CAF_Doc_Ingreso_Persona_Doc" FOREIGN KEY ("ID_Documento_Ingreso") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."CAF_Documento_Ingreso"("ID_Documento_Ingreso");

-- Name: CAF_Documento_Ingreso_Persona FK_CAF_Doc_Ingreso_Persona_Per; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Documento_Ingreso_Persona"
    ADD CONSTRAINT "FK_CAF_Doc_Ingreso_Persona_Per" FOREIGN KEY ("ID_Solicitud_Persona") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Persona"("ID_Solicitud_Persona");

-- Name: CAF_Incidencia_Persona FK_CAF_Incidencia_Persona_Incidencia; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Incidencia_Persona"
    ADD CONSTRAINT "FK_CAF_Incidencia_Persona_Incidencia" FOREIGN KEY ("ID_Incidencia") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."CAF_Incidencia"("ID_Incidencia");

-- Name: CAF_Incidencia_Persona FK_CAF_Incidencia_Persona_Persona; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Incidencia_Persona"
    ADD CONSTRAINT "FK_CAF_Incidencia_Persona_Persona" FOREIGN KEY ("ID_Solicitud_Persona") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Persona"("ID_Solicitud_Persona");

-- Name: CAF_Incidencia FK_CAF_Incidencia_Tipo; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Incidencia"
    ADD CONSTRAINT "FK_CAF_Incidencia_Tipo" FOREIGN KEY ("ID_Catalogo_Tipo_Incidencia") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tipo_Incidencia"("ID_Catalogo_Tipo_Incidencia");

-- Name: CAF_Incidencia FK_CAF_Incidencia_Zona; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Incidencia"
    ADD CONSTRAINT "FK_CAF_Incidencia_Zona" FOREIGN KEY ("ID_Catalogo_Zona_Acceso") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Zona_Acceso"("ID_Catalogo_Zona_Acceso");

-- Name: CAF_Personal_Extension FK_CAF_Personal_Extension_Personal; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Personal_Extension"
    ADD CONSTRAINT "FK_CAF_Personal_Extension_Personal" FOREIGN KEY ("ID_Personal") REFERENCES "CAF_GOVERNANCE"."Personal"("ID_Personal");

-- Name: CAF_Personal_Extension FK_CAF_Personal_Extension_Sede; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Personal_Extension"
    ADD CONSTRAINT "FK_CAF_Personal_Extension_Sede" FOREIGN KEY ("ID_Catalogo_Sede") REFERENCES "CAF_GOVERNANCE"."Catalogo_Sede"("ID_Catalogo_Sede");

-- Name: CAF_Registro_Acceso FK_CAF_Registro_Acceso_Solicitud_Persona; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Registro_Acceso"
    ADD CONSTRAINT "FK_CAF_Registro_Acceso_Solicitud_Persona" FOREIGN KEY ("ID_Solicitud_Persona") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Persona"("ID_Solicitud_Persona");

-- Name: CAF_Registro_Checklist FK_CAF_Registro_Checklist_Item; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Registro_Checklist"
    ADD CONSTRAINT "FK_CAF_Registro_Checklist_Item" FOREIGN KEY ("ID_Catalogo_Item_Checklist") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Item_Checklist"("ID_Catalogo_Item_Checklist");

-- Name: CAF_Registro_Checklist FK_CAF_Registro_Checklist_Registro; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Registro_Checklist"
    ADD CONSTRAINT "FK_CAF_Registro_Checklist_Registro" FOREIGN KEY ("ID_Registro_Acceso") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."CAF_Registro_Acceso"("ID_Registro_Acceso");

-- Name: CAF_Respaldo_Persona FK_CAF_Respaldo_Persona_Persona; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Respaldo_Persona"
    ADD CONSTRAINT "FK_CAF_Respaldo_Persona_Persona" FOREIGN KEY ("ID_Solicitud_Persona") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Persona"("ID_Solicitud_Persona");

-- Name: CAF_Respaldo_Persona FK_CAF_Respaldo_Persona_Respaldo; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Respaldo_Persona"
    ADD CONSTRAINT "FK_CAF_Respaldo_Persona_Respaldo" FOREIGN KEY ("ID_Respaldo") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."CAF_Respaldo"("ID_Respaldo");

-- Name: CAF_Rol_Licencia FK_CAF_Rol_Licencia_Licencia; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia"
    ADD CONSTRAINT "FK_CAF_Rol_Licencia_Licencia" FOREIGN KEY ("ID_Licencia") REFERENCES "CAF_GOVERNANCE"."Catalogo_Licencia"("ID_Licencia");

-- Name: CAF_Rol_Licencia FK_CAF_Rol_Licencia_Rol; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia"
    ADD CONSTRAINT "FK_CAF_Rol_Licencia_Rol" FOREIGN KEY ("ID_Rol") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol"("ID_Rol");

-- Name: CAF_Solicitud_Adjunto FK_CAF_Solicitud_Adjunto_Solicitud; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Adjunto"
    ADD CONSTRAINT "FK_CAF_Solicitud_Adjunto_Solicitud" FOREIGN KEY ("ID_Solicitud") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud"("ID_Solicitud");

-- Name: CAF_Solicitud_Copia_Correo FK_CAF_Solicitud_Copia_Correo_Solicitud; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Copia_Correo"
    ADD CONSTRAINT "FK_CAF_Solicitud_Copia_Correo_Solicitud" FOREIGN KEY ("ID_Solicitud") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud"("ID_Solicitud");

-- Name: CAF_Solicitud_Decision FK_CAF_Solicitud_Decision_Paso; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Decision"
    ADD CONSTRAINT "FK_CAF_Solicitud_Decision_Paso" FOREIGN KEY ("ID_Tipo_Acceso_Paso_Aprobacion") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Paso_Aprobacion"("ID_Tipo_Acceso_Paso_Aprobacion");

-- Name: CAF_Solicitud_Decision FK_CAF_Solicitud_Decision_Persona; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Decision"
    ADD CONSTRAINT "FK_CAF_Solicitud_Decision_Persona" FOREIGN KEY ("ID_Solicitud_Persona") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Persona"("ID_Solicitud_Persona");

-- Name: CAF_Solicitud_Dia FK_CAF_Solicitud_Dia_Solicitud; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Dia"
    ADD CONSTRAINT "FK_CAF_Solicitud_Dia_Solicitud" FOREIGN KEY ("ID_Solicitud") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud"("ID_Solicitud");

-- Name: CAF_Solicitud FK_CAF_Solicitud_Motivo; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud"
    ADD CONSTRAINT "FK_CAF_Solicitud_Motivo" FOREIGN KEY ("ID_Catalogo_Motivo_Visita") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Motivo_Visita"("ID_Catalogo_Motivo_Visita");

-- Name: CAF_Solicitud FK_CAF_Solicitud_Origen; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud"
    ADD CONSTRAINT "FK_CAF_Solicitud_Origen" FOREIGN KEY ("ID_Solicitud_Origen") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud"("ID_Solicitud");

-- Name: CAF_Solicitud_Persona FK_CAF_Solicitud_Persona_Persona; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Persona"
    ADD CONSTRAINT "FK_CAF_Solicitud_Persona_Persona" FOREIGN KEY ("ID_Persona_Externa") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."CAF_Persona_Externa"("ID_Persona_Externa");

-- Name: CAF_Solicitud_Persona FK_CAF_Solicitud_Persona_Solicitud; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Persona"
    ADD CONSTRAINT "FK_CAF_Solicitud_Persona_Solicitud" FOREIGN KEY ("ID_Solicitud") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud"("ID_Solicitud");

-- Name: CAF_Solicitud_Persona FK_CAF_Solicitud_Persona_Subtipo; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Persona"
    ADD CONSTRAINT "FK_CAF_Solicitud_Persona_Subtipo" FOREIGN KEY ("ID_Tipo_Acceso_Subtipo") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Subtipo"("ID_Tipo_Acceso_Subtipo");

-- Name: CAF_Solicitud FK_CAF_Solicitud_Tipo_Acceso; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud"
    ADD CONSTRAINT "FK_CAF_Solicitud_Tipo_Acceso" FOREIGN KEY ("ID_Catalogo_Tipo_Acceso") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tipo_Acceso"("ID_Catalogo_Tipo_Acceso");

-- Name: CAF_Solicitud_Version FK_CAF_Solicitud_Version_Solicitud; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Version"
    ADD CONSTRAINT "FK_CAF_Solicitud_Version_Solicitud" FOREIGN KEY ("ID_Solicitud") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud"("ID_Solicitud");

-- Name: CAF_Solicitud_Zona FK_CAF_Solicitud_Zona_Solicitud; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Zona"
    ADD CONSTRAINT "FK_CAF_Solicitud_Zona_Solicitud" FOREIGN KEY ("ID_Solicitud") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud"("ID_Solicitud");

-- Name: CAF_Solicitud_Zona FK_CAF_Solicitud_Zona_Zona; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Solicitud_Zona"
    ADD CONSTRAINT "FK_CAF_Solicitud_Zona_Zona" FOREIGN KEY ("ID_Catalogo_Zona_Acceso") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Zona_Acceso"("ID_Catalogo_Zona_Acceso");

-- Name: CAF_Usuario_Externo FK_CAF_Usuario_Externo_Usuario; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Externo"
    ADD CONSTRAINT "FK_CAF_Usuario_Externo_Usuario" FOREIGN KEY ("UsuarioID") REFERENCES "CAF_GOVERNANCE"."Usuario"("UsuarioID");

-- Name: CAF_Usuario_Rol FK_CAF_Usuario_Rol_Rol; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol"
    ADD CONSTRAINT "FK_CAF_Usuario_Rol_Rol" FOREIGN KEY ("ID_Rol") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol"("ID_Rol");

-- Name: CAF_Usuario_Sesion FK_CAF_Usuario_Sesion_Usuario; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Sesion"
    ADD CONSTRAINT "FK_CAF_Usuario_Sesion_Usuario" FOREIGN KEY ("UsuarioID") REFERENCES "CAF_GOVERNANCE"."Usuario"("UsuarioID");

-- Name: Tipo_Acceso_Item_Checklist FK_Tipo_Acceso_Item_Checklist_Item; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Item_Checklist"
    ADD CONSTRAINT "FK_Tipo_Acceso_Item_Checklist_Item" FOREIGN KEY ("ID_Catalogo_Item_Checklist") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Item_Checklist"("ID_Catalogo_Item_Checklist");

-- Name: Tipo_Acceso_Item_Checklist FK_Tipo_Acceso_Item_Checklist_Subtipo; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Item_Checklist"
    ADD CONSTRAINT "FK_Tipo_Acceso_Item_Checklist_Subtipo" FOREIGN KEY ("ID_Tipo_Acceso_Subtipo") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Subtipo"("ID_Tipo_Acceso_Subtipo");

-- Name: Tipo_Acceso_Item_Checklist FK_Tipo_Acceso_Item_Checklist_Tipo; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Item_Checklist"
    ADD CONSTRAINT "FK_Tipo_Acceso_Item_Checklist_Tipo" FOREIGN KEY ("ID_Catalogo_Tipo_Acceso") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tipo_Acceso"("ID_Catalogo_Tipo_Acceso");

-- Name: Tipo_Acceso_Paso_Aprobacion FK_Tipo_Acceso_Paso_Tipo; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Paso_Aprobacion"
    ADD CONSTRAINT "FK_Tipo_Acceso_Paso_Tipo" FOREIGN KEY ("ID_Catalogo_Tipo_Acceso") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tipo_Acceso"("ID_Catalogo_Tipo_Acceso");

-- Name: Tipo_Acceso_Subtipo FK_Tipo_Acceso_Subtipo_Tipo; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Subtipo"
    ADD CONSTRAINT "FK_Tipo_Acceso_Subtipo_Tipo" FOREIGN KEY ("ID_Catalogo_Tipo_Acceso") REFERENCES "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tipo_Acceso"("ID_Catalogo_Tipo_Acceso");

-- Name: CAF_Usuario_Rol FK_Usuario_Licencia_Sede; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol"
    ADD CONSTRAINT "FK_Usuario_Licencia_Sede" FOREIGN KEY ("ID_Catalogo_Sede") REFERENCES "CAF_GOVERNANCE"."Catalogo_Sede"("ID_Catalogo_Sede");

-- Name: CAF_Usuario_Rol FK_Usuario_Licencia_Usuario; Type: FK CONSTRAINT; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -

ALTER TABLE ONLY "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol"
    ADD CONSTRAINT "FK_Usuario_Licencia_Usuario" FOREIGN KEY ("UsuarioID") REFERENCES "CAF_GOVERNANCE"."Usuario"("UsuarioID");

-- PostgreSQL database dump complete

