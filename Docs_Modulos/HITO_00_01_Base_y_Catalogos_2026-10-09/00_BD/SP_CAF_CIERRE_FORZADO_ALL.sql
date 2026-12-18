-- =============================================================================
-- SP_CAF_CIERRE_FORZADO_ALL.sql · F5d (D-032) · re-aplicable
--   ERP_CAF_CIERRE_HORA_CONSULTAR  hora vigente (cualquier usuario autenticado)
--   ERP_CAF_CIERRE_HORA_VER        lo mismo para la pantalla (licencia de horario)
--   ERP_CAF_CIERRE_HORA_GUARDAR    cambia la hora (licencia LIC_CAF_HORARIO_CONFIG)
--   ERP_CAF_CIERRE_FORZADO         cierra a todos los tipos de ingreso (reemplaza a ERP_CAF_CONTRATISTA_CIERRE_DIA)
-- Regla: quien sigue DENTRO se cierra en la primera «hora de cierre» posterior a su ingreso. El «Ingreso fuera de horario» se
--   cierra a esa misma hora pero del día siguiente (entra de noche y sale de mañana). La salida queda como registro tardío.
-- =============================================================================
SET search_path TO "TRIANONSATELITAL_CAF_PRODD";
DROP PROCEDURE IF EXISTS "ERP_CAF_CONTRATISTA_CIERRE_DIA"(DATE, BIGINT, INT, INT, VARCHAR);

CREATE OR REPLACE FUNCTION "ERP_CAF_CIERRE_HORA_CONSULTAR"()
RETURNS VARCHAR
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE lv_h VARCHAR;
BEGIN
    -- V1.0 2026-12-18 (D-032)
    lv_h := "ERP_CAF_PARAMETRO_VALOR"('CIERRE_FORZADO_HORA');
    IF lv_h IS NULL OR lv_h !~ '^([01][0-9]|2[0-3]):[0-5][0-9]$' THEN RETURN '23:59'; END IF;
    RETURN lv_h;
END;
$$;

CREATE OR REPLACE FUNCTION "ERP_CAF_CIERRE_HORA_VER"("HV_UsuarioID" BIGINT)
RETURNS TABLE ("Hora" VARCHAR)
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
BEGIN
    -- V1.0 2026-12-18 (D-032): para la pantalla «Horario y feriados»; solo con la licencia de horario
    IF "HV_UsuarioID" IS NULL OR "ERP_CAF_FN_TIENE_PERMISO_ALGUNA_SEDE"("HV_UsuarioID", 'LIC_CAF_HORARIO_CONFIG') <> 'Y' THEN RETURN; END IF;
    RETURN QUERY SELECT "ERP_CAF_CIERRE_HORA_CONSULTAR"();
END;
$$;

CREATE OR REPLACE PROCEDURE "ERP_CAF_CIERRE_HORA_GUARDAR"(
    IN    "HV_UsuarioID"    BIGINT,
    IN    "HV_Hora"         VARCHAR,
    INOUT "HV_Codigo_Resp"  INT DEFAULT NULL,
    INOUT "HV_Mensaje"      VARCHAR(250) DEFAULT NULL
)
LANGUAGE plpgsql SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE lv_h VARCHAR(10);
BEGIN
    -- V1.0 2026-12-18 (D-032)
    "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_CIERRE_HORA_GUARDAR';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN; END IF;
        IF "ERP_CAF_FN_TIENE_PERMISO_ALGUNA_SEDE"("HV_UsuarioID", 'LIC_CAF_HORARIO_CONFIG') <> 'Y' THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'No tiene permiso para configurar la hora de cierre.'; RETURN;
        END IF;
        lv_h := TRIM(COALESCE("HV_Hora", ''));
        IF lv_h !~ '^([01][0-9]|2[0-3]):[0-5][0-9]$' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Indique la hora de cierre con el formato HH:MM (de 00:00 a 23:59).'; RETURN;
        END IF;
        UPDATE "CAF_Parametro" SET "Valor" = lv_h, "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "Clave" = 'CIERRE_FORZADO_HORA' AND "Eliminado" = 'N';
        IF NOT FOUND THEN
            INSERT INTO "CAF_Parametro" ("ID_Parametro","Clave","Valor","Descripcion","Eliminado","UsuarioID_Create")
            VALUES (COALESCE((SELECT MAX("ID_Parametro") FROM "CAF_Parametro"), 0) + 1, 'CIERRE_FORZADO_HORA', lv_h,
                    'Hora (HH:MM) a la que el sistema registra la salida de quien siguió dentro sin salida. El ingreso fuera de horario se cierra a esa hora del día siguiente.', 'N', "HV_UsuarioID");
        END IF;
        "HV_Codigo_Resp" := 100; "HV_Mensaje" := 'Hora de cierre guardada.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_CIERRE_HORA_GUARDAR';
    END;
END;
$$;

CREATE OR REPLACE PROCEDURE "ERP_CAF_CIERRE_FORZADO"(
    IN    "HV_UsuarioID"      BIGINT,
    INOUT "HV_Cerradas"       INT DEFAULT NULL,
    INOUT "HV_Codigo_Resp"    INT DEFAULT NULL,
    INOUT "HV_Mensaje"        VARCHAR(250) DEFAULT NULL
)
LANGUAGE plpgsql SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_id     BIGINT := 0;
    lv_sol    BIGINT;
    lv_sede   BIGINT;
    lv_tcod   VARCHAR(40);
    lv_nom    VARCHAR(400);
    lv_ing    TIMESTAMP;
    lv_fin    TIMESTAMP;
    lv_hora   TIME := CAST("ERP_CAF_CIERRE_HORA_CONSULTAR"() AS TIME);
    lv_quedan INT;
    lv_cod    VARCHAR(20);
    lv_dest   VARCHAR(2000);
    lv_nombres VARCHAR(2000);
    lv_c      INT;
    lv_m      VARCHAR(250);
BEGIN
    -- V1.0 2026-12-18 (D-032): todos los tipos; hora por parámetro; fuera de horario al día siguiente
    "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_CIERRE_FORZADO'; "HV_Cerradas" := 0;
    BEGIN
        CREATE TEMP TABLE IF NOT EXISTS "tmp_cierre_forzado" ("ID_Solicitud" BIGINT, "Nombre" VARCHAR(400), "Hora" VARCHAR(5)) ON COMMIT DROP;
        DELETE FROM "tmp_cierre_forzado";
        LOOP
            SELECT MIN(P."ID_Solicitud_Persona") INTO lv_id
              FROM "CAF_Solicitud_Persona" P
             WHERE P."ID_Solicitud_Persona" > lv_id AND P."Eliminado" = 'N' AND P."Estado" = 'DENTRO' AND P."Fecha_Hora_Ingreso" IS NOT NULL
               AND CAST(P."Fecha_Hora_Ingreso" AS DATE) <= CAST(LOCALTIMESTAMP AS DATE);
            EXIT WHEN lv_id IS NULL;

            SELECT S."ID_Solicitud", S."ID_Catalogo_Sede", T."Codigo", P."Fecha_Hora_Ingreso",
                   PE."Apellido_Paterno" || COALESCE(' ' || PE."Apellido_Materno", '') || ', ' || PE."Nombres"
              INTO lv_sol, lv_sede, lv_tcod, lv_ing, lv_nom
              FROM "CAF_Solicitud_Persona" P
              JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = P."ID_Solicitud"
              JOIN "Catalogo_Tipo_Acceso" T ON T."ID_Catalogo_Tipo_Acceso" = S."ID_Catalogo_Tipo_Acceso"
              JOIN "CAF_Persona_Externa" PE ON PE."ID_Persona_Externa" = P."ID_Persona_Externa"
             WHERE P."ID_Solicitud_Persona" = lv_id;

            -- primera hora de cierre posterior al ingreso; el ingreso fuera de horario, la del día siguiente
            lv_fin := CAST(CAST(lv_ing AS DATE) AS TIMESTAMP) + lv_hora;
            IF lv_fin <= lv_ing THEN lv_fin := lv_fin + INTERVAL '1 day'; END IF;
            IF lv_tcod = 'INGRESO_FUERA_HORARIO' THEN lv_fin := lv_fin + INTERVAL '1 day'; END IF;
            CONTINUE WHEN lv_fin > LOCALTIMESTAMP;

            INSERT INTO "CAF_Registro_Acceso" ("ID_Solicitud_Persona","ID_Catalogo_Sede","Tipo_Movimiento","Resultado","Fecha_Hora",
                                               "Es_Registro_Tardio","ID_Usuario_Vigilante","Observacion","UsuarioID_Create")
            VALUES (lv_id, lv_sede, 'SALIDA', 'SALE', lv_fin, 'Y', "HV_UsuarioID",
                    'Cierre forzado: no se registró la salida (ingresó el ' || TO_CHAR(lv_ing, 'DD/MM/YYYY HH24:MI') || ')', "HV_UsuarioID");

            SELECT COUNT(*) INTO lv_quedan FROM "CAF_Solicitud_Dia" D
             WHERE D."ID_Solicitud" = lv_sol AND D."Eliminado" = 'N' AND D."Fecha" > CAST(lv_fin AS DATE);
            UPDATE "CAF_Solicitud_Persona"
               SET "Estado" = CASE WHEN lv_quedan > 0 THEN 'ESPERADA' ELSE 'SALIO' END, "Fecha_Hora_Salida" = lv_fin,
                   "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
             WHERE "ID_Solicitud_Persona" = lv_id;

            CALL "ERP_CAF_EVENTO_REGISTRAR"('SOLICITUD_PERSONA', lv_id, lv_sol, 'CIERRE_FORZADO',
                 lv_nom || ' · salida forzada de las ' || TO_CHAR(lv_fin, 'DD/MM/YYYY HH24:MI'), "HV_UsuarioID", lv_c, lv_m);
            IF lv_c <> 100 THEN RAISE EXCEPTION 'evento: %', lv_m; END IF;
            INSERT INTO "tmp_cierre_forzado" ("ID_Solicitud","Nombre","Hora") VALUES (lv_sol, lv_nom, TO_CHAR(lv_fin, 'HH24:MI'));
            "HV_Cerradas" := "HV_Cerradas" + 1;
        END LOOP;

        -- Un aviso por solicitud con el nombre de quienes se cerraron
        lv_sol := 0;
        LOOP
            SELECT MIN(T."ID_Solicitud") INTO lv_sol FROM "tmp_cierre_forzado" T WHERE T."ID_Solicitud" > lv_sol;
            EXIT WHEN lv_sol IS NULL;
            SELECT STRING_AGG(T."Nombre", '; ' ORDER BY T."Nombre") INTO lv_nombres FROM "tmp_cierre_forzado" T WHERE T."ID_Solicitud" = lv_sol;
            SELECT S."Codigo" INTO lv_cod FROM "CAF_Solicitud" S WHERE S."ID_Solicitud" = lv_sol;
            CALL "ERP_CAF_SOLICITUD_DESTINATARIOS"(lv_sol, 'APROBADORES', NULL, lv_dest, lv_c, lv_m);
            IF lv_dest IS NOT NULL AND LENGTH(lv_dest) > 0 THEN
                CALL "ERP_CAF_CORREO_ENCOLAR"('PROVEEDOR_AVISO', lv_sol, lv_dest, NULL,
                     'Salida no registrada en ' || lv_cod || ': se cerró a la fuerza',
                     'CIERRE FORZADO' || CHR(10)
                     || 'Seguían dentro y no tenían salida registrada: ' || lv_nombres || '.' || CHR(10)
                     || 'El sistema registró su salida a la hora de cierre configurada (' || "ERP_CAF_CIERRE_HORA_CONSULTAR"() || '). La solicitud ' || lv_cod || ' sigue vigente para los días que le queden.' || CHR(10)
                     || 'Se informa para que tome las medidas que correspondan.',
                     "HV_UsuarioID", lv_c, lv_m);
            END IF;
        END LOOP;

        "HV_Codigo_Resp" := 100; "HV_Mensaje" := 'Cierre forzado revisado.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_CIERRE_FORZADO'; "HV_Cerradas" := 0;
    END;
END;
$$;
