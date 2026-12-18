-- =============================================================================
-- Archivo : PRUEBAS_FASE1_CIERRE_FORZADO.sql
-- Versión : V1.0 2026-12-18 (F5d, D-032)
-- Qué prueba: parámetro CIERRE_FORZADO_HORA (consulta, validación y permiso de la licencia de horario), y ERP_CAF_CIERRE_FORZADO:
--   cierra a todos los tipos a la hora configurada, deja el ingreso fuera de horario abierto hasta esa hora del día siguiente,
--   no toca a quien ya salió ni a quien aún no llegó a la hora de cierre.
-- Requiere 03 y 06 (usuarios y trabajadores ficticios), 08, 09 y 10. Termina en ROLLBACK.
-- =============================================================================
SET client_encoding TO 'UTF8';
BEGIN;
SET LOCAL search_path TO "TRIANONSATELITAL_CAF_PRODD", "CAF_GOVERNANCE";
DELETE FROM "CAF_Usuario_Rol" WHERE "ID_Rol" IN (SELECT "ID_Rol" FROM "CAF_Rol" WHERE "Codigo" IN ('ROL_CAF_SOLICITUD_FUERA_HORARIO','ROL_CAF_HORARIO_CONFIG'));
CREATE TEMP TABLE "_Prueba" ("N" SERIAL, "Caso" VARCHAR(200), "Esperado" VARCHAR(200), "Obtenido" VARCHAR(200), "Mensaje" VARCHAR(250));
CREATE FUNCTION pg_temp.chk(p_caso TEXT, p_esp TEXT, p_obt TEXT, p_msg TEXT DEFAULT NULL) RETURNS VOID LANGUAGE sql AS $$
    INSERT INTO "_Prueba" ("Caso","Esperado","Obtenido","Mensaje") VALUES (p_caso, p_esp, COALESCE(p_obt,'(nulo)'), p_msg); $$;
CREATE FUNCTION pg_temp.q(p_sql TEXT) RETURNS TEXT LANGUAGE plpgsql AS $$ DECLARE r TEXT; BEGIN EXECUTE p_sql INTO r; RETURN r; END $$;

DO $$
DECLARE
    v_cod INT; v_msg VARCHAR(250); v_ves BIGINT; v_t1 BIGINT; v_t5 BIGINT; v_usu BIGINT; v_coord BIGINT; v_resp BIGINT; v_zona BIGINT; v_mot BIGINT;
    v_rol BIGINT; v_dni BIGINT; v_e1 BIGINT; v_e2 BIGINT; v_e3 BIGINT; v_e4 BIGINT; v_s1 BIGINT; v_s2 BIGINT; v_s3 BIGINT; v_s4 BIGINT; v_cs VARCHAR(20);
    v_pa BIGINT; v_pb BIGINT; v_p1 BIGINT; v_p2 BIGINT; v_p3 BIGINT; v_p4 BIGINT; v_cerr INT; v_hoy DATE := CURRENT_DATE; v_dia TIMESTAMP;
BEGIN
    SELECT "ID_Catalogo_Sede" INTO v_ves FROM "Catalogo_Sede" WHERE "Codigo" = 'VES';
    SELECT "ID_Catalogo_Tipo_Acceso" INTO v_t1 FROM "Catalogo_Tipo_Acceso" WHERE "Codigo" = 'VISITA_EXTERNA';
    SELECT "ID_Catalogo_Tipo_Acceso" INTO v_t5 FROM "Catalogo_Tipo_Acceso" WHERE "Codigo" = 'INGRESO_FUERA_HORARIO';
    SELECT "UsuarioID" INTO v_usu FROM "Usuario" WHERE "Email" = 'solicitante1.demo@trianon.test';
    SELECT "UsuarioID" INTO v_coord FROM "Usuario" WHERE "Email" = 'coordinador.demo@trianon.test';
    SELECT "ID_Personal" INTO v_resp FROM "Personal" WHERE "DNI" = '90000001';
    SELECT MIN("ID_Catalogo_Zona_Acceso") INTO v_zona FROM "Catalogo_Zona_Acceso" WHERE "ID_Catalogo_Sede" = v_ves AND "Eliminado" = 'N' AND "Activo" = 'Y';
    SELECT MIN("ID_Catalogo_Motivo_Visita") INTO v_mot FROM "Catalogo_Motivo_Visita" WHERE "Es_Otro" = 'N' AND "Codigo" <> 'SERVICIO_CONTRATISTA' AND "Eliminado" = 'N' AND "Activo" = 'Y';
    SELECT "ID_Tipo_Documento" INTO v_dni FROM "Catalogo_Tipo_Documento" WHERE "Codigo" = '01';
    SELECT "ID_Rol" INTO v_rol FROM "CAF_Rol" WHERE "Codigo" = 'ROL_CAF_HORARIO_CONFIG';
    FOR i IN 1..4 LOOP
        INSERT INTO "CAF_Persona_Externa" ("ID_Tipo_Documento","Numero_Documento","Apellido_Paterno","Nombres","UsuarioID_Create") VALUES (v_dni, '7009990' || i, 'CIERRE', 'PRUEBA ' || i, 0);
    END LOOP;
    SELECT "ID_Persona_Externa" INTO v_e1 FROM "CAF_Persona_Externa" WHERE "Numero_Documento" = '70099901';
    SELECT "ID_Persona_Externa" INTO v_e2 FROM "CAF_Persona_Externa" WHERE "Numero_Documento" = '70099902';
    SELECT "ID_Persona_Externa" INTO v_e3 FROM "CAF_Persona_Externa" WHERE "Numero_Documento" = '70099903';
    SELECT "ID_Persona_Externa" INTO v_e4 FROM "CAF_Persona_Externa" WHERE "Numero_Documento" = '70099904';

    -- ---------- el parámetro
    PERFORM pg_temp.chk('Hora de cierre por defecto', '23:59', "ERP_CAF_CIERRE_HORA_CONSULTAR"());
    CALL "ERP_CAF_CIERRE_HORA_GUARDAR"(v_usu, '22:00', v_cod, v_msg);
    PERFORM pg_temp.chk('Guardar la hora sin la licencia: se rechaza', '101', v_cod::TEXT, v_msg);
    INSERT INTO "CAF_Usuario_Rol" ("UsuarioID","ID_Rol","ID_Catalogo_Sede","UsuarioID_Create") VALUES (v_coord, v_rol, v_ves, 0);
    -- el solicitante necesita la licencia de fuera de horario para crear esas solicitudes
    INSERT INTO "CAF_Usuario_Rol" ("UsuarioID","ID_Rol","ID_Catalogo_Sede","UsuarioID_Create")
    SELECT v_usu, R."ID_Rol", v_ves, 0 FROM "CAF_Rol" R WHERE R."Codigo" = 'ROL_CAF_SOLICITUD_FUERA_HORARIO';
    CALL "ERP_CAF_CIERRE_HORA_GUARDAR"(v_coord, '24:00', v_cod, v_msg);
    PERFORM pg_temp.chk('Hora inválida (24:00)', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_CIERRE_HORA_GUARDAR"(v_coord, '9:30', v_cod, v_msg);
    PERFORM pg_temp.chk('Hora inválida (sin cero inicial)', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_CIERRE_HORA_GUARDAR"(v_coord, NULL, v_cod, v_msg);
    PERFORM pg_temp.chk('Hora vacía', '400', v_cod::TEXT, v_msg);
    PERFORM pg_temp.chk('Las inválidas no cambian el valor', '23:59', "ERP_CAF_CIERRE_HORA_CONSULTAR"());
    PERFORM pg_temp.chk('La pantalla de parámetros ya no lista la hora de cierre', '0', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_PARAMETRO_LISTAR"() WHERE "Clave" = ''CIERRE_FORZADO_HORA'''));
    CALL "ERP_CAF_PARAMETRO_GUARDAR"('CIERRE_FORZADO_HORA', '10:00', v_coord, v_cod, v_msg);
    PERFORM pg_temp.chk('Por parámetros genéricos no se puede cambiar esa hora', '400', v_cod::TEXT, v_msg);

    -- ---------- solicitudes con personas «dentro» (se fuerza el estado: la prueba es del cierre, no del ingreso)
    -- el ingreso fuera de horario solo admite trabajadores del grupo, registrados desde la búsqueda
    SELECT "ID_Personal" INTO v_pa FROM "Personal" WHERE "DNI" = '90000111';
    SELECT "ID_Personal" INTO v_pb FROM "Personal" WHERE "DNI" = '90000112';
    CALL "ERP_CAF_FUERA_HORARIO_REGISTRAR"(v_pa, v_ves, v_usu, v_e1, v_cod, v_msg);
    PERFORM pg_temp.chk('Prep.: trabajador 1 como persona', '100', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_FUERA_HORARIO_REGISTRAR"(v_pb, v_ves, v_usu, v_e2, v_cod, v_msg);
    PERFORM pg_temp.chk('Prep.: trabajador 2 como persona', '100', v_cod::TEXT, v_msg);
    v_dia := CAST(v_hoy AS TIMESTAMP) + INTERVAL '2 days 23 hours';
    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t5, NULL, NULL, v_dia, 'TRIANON', v_mot, NULL, NULL, v_zona::TEXT, v_e1::TEXT, NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_usu, v_s1, v_cs, v_cod, v_msg);
    PERFORM pg_temp.chk('Prep.: solicitud fuera de horario (persona 1)', '100', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t5, NULL, NULL, v_dia, 'TRIANON', v_mot, NULL, NULL, v_zona::TEXT, v_e2::TEXT, NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_usu, v_s2, v_cs, v_cod, v_msg);
    PERFORM pg_temp.chk('Prep.: solicitud fuera de horario (persona 2)', '100', v_cod::TEXT, v_msg);
    v_dia := CAST(v_hoy AS TIMESTAMP) + INTERVAL '2 days 10 hours';
    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t1, v_resp, NULL, v_dia, 'EMPRESA X', v_mot, NULL, NULL, v_zona::TEXT, v_e3::TEXT, NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_usu, v_s3, v_cs, v_cod, v_msg);
    PERFORM pg_temp.chk('Prep.: visita externa (persona 3)', '100', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t1, v_resp, NULL, v_dia, 'EMPRESA X', v_mot, NULL, NULL, v_zona::TEXT, v_e4::TEXT, NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_usu, v_s4, v_cs, v_cod, v_msg);
    PERFORM pg_temp.chk('Prep.: visita externa (persona 4)', '100', v_cod::TEXT, v_msg);
    SELECT MIN("ID_Solicitud_Persona") INTO v_p1 FROM "CAF_Solicitud_Persona" WHERE "ID_Solicitud" = v_s1;
    SELECT MIN("ID_Solicitud_Persona") INTO v_p2 FROM "CAF_Solicitud_Persona" WHERE "ID_Solicitud" = v_s2;
    SELECT MIN("ID_Solicitud_Persona") INTO v_p3 FROM "CAF_Solicitud_Persona" WHERE "ID_Solicitud" = v_s3;
    SELECT MIN("ID_Solicitud_Persona") INTO v_p4 FROM "CAF_Solicitud_Persona" WHERE "ID_Solicitud" = v_s4;
    -- p1: fuera de horario, ingresó ayer 23:00  -> su cierre es HOY a las 23:59: aún no
    -- p2: fuera de horario, ingresó hace 2 días 23:00 -> su cierre fue AYER 23:59: ya
    -- p3: visita externa, ingresó ayer 10:00 -> cierre ayer 23:59: ya
    -- p4: visita externa, ingresó hoy 00:00 (a hora de cierre 23:59) -> cierre hoy 23:59: aún no
    UPDATE "CAF_Solicitud_Persona" SET "Aprobacion" = 'APROBADA', "Estado" = 'DENTRO', "Fecha_Hora_Ingreso" = CAST(v_hoy - 1 AS TIMESTAMP) + INTERVAL '23 hours' WHERE "ID_Solicitud_Persona" = v_p1;
    UPDATE "CAF_Solicitud_Persona" SET "Aprobacion" = 'APROBADA', "Estado" = 'DENTRO', "Fecha_Hora_Ingreso" = CAST(v_hoy - 2 AS TIMESTAMP) + INTERVAL '23 hours' WHERE "ID_Solicitud_Persona" = v_p2;
    UPDATE "CAF_Solicitud_Persona" SET "Aprobacion" = 'APROBADA', "Estado" = 'DENTRO', "Fecha_Hora_Ingreso" = CAST(v_hoy - 1 AS TIMESTAMP) + INTERVAL '10 hours' WHERE "ID_Solicitud_Persona" = v_p3;
    UPDATE "CAF_Solicitud_Persona" SET "Aprobacion" = 'APROBADA', "Estado" = 'DENTRO', "Fecha_Hora_Ingreso" = CAST(v_hoy AS TIMESTAMP) WHERE "ID_Solicitud_Persona" = v_p4;

    CALL "ERP_CAF_CIERRE_FORZADO"(0, v_cerr, v_cod, v_msg);
    PERFORM pg_temp.chk('Cierre con 23:59: resultado', '100|2', v_cod || '|' || v_cerr, v_msg);
    PERFORM pg_temp.chk('Fuera de horario de ayer: sigue dentro (cierra mañana-hoy 23:59)', 'DENTRO', pg_temp.q('SELECT "Estado" FROM "CAF_Solicitud_Persona" WHERE "ID_Solicitud_Persona" = ' || v_p1));
    PERFORM pg_temp.chk('Fuera de horario de hace 2 días: se cerró', 'SALIO', pg_temp.q('SELECT "Estado" FROM "CAF_Solicitud_Persona" WHERE "ID_Solicitud_Persona" = ' || v_p2));
    PERFORM pg_temp.chk('Fuera de horario: salida a las 23:59 del día siguiente al ingreso', TO_CHAR(v_hoy - 1, 'YYYY-MM-DD') || ' 23:59', pg_temp.q('SELECT TO_CHAR("Fecha_Hora_Salida", ''YYYY-MM-DD HH24:MI'') FROM "CAF_Solicitud_Persona" WHERE "ID_Solicitud_Persona" = ' || v_p2));
    PERFORM pg_temp.chk('Visita externa de ayer: se cerró', 'SALIO', pg_temp.q('SELECT "Estado" FROM "CAF_Solicitud_Persona" WHERE "ID_Solicitud_Persona" = ' || v_p3));
    PERFORM pg_temp.chk('Visita externa: salida a las 23:59 del día del ingreso', TO_CHAR(v_hoy - 1, 'YYYY-MM-DD') || ' 23:59', pg_temp.q('SELECT TO_CHAR("Fecha_Hora_Salida", ''YYYY-MM-DD HH24:MI'') FROM "CAF_Solicitud_Persona" WHERE "ID_Solicitud_Persona" = ' || v_p3));
    PERFORM pg_temp.chk('La salida forzada queda como registro tardío', 'Y', pg_temp.q('SELECT "Es_Registro_Tardio" FROM "CAF_Registro_Acceso" WHERE "ID_Solicitud_Persona" = ' || v_p3 || ' AND "Tipo_Movimiento" = ''SALIDA'''));
    PERFORM pg_temp.chk('Queda el evento CIERRE_FORZADO', '1', pg_temp.q('SELECT COUNT(*) FROM "CAF_Evento" WHERE "Accion" = ''CIERRE_FORZADO'' AND "ID_Solicitud" = ' || v_s3));
    PERFORM pg_temp.chk('Visita de hoy: aún no llegó la hora de cierre', 'DENTRO', pg_temp.q('SELECT "Estado" FROM "CAF_Solicitud_Persona" WHERE "ID_Solicitud_Persona" = ' || v_p4));
    CALL "ERP_CAF_CIERRE_FORZADO"(0, v_cerr, v_cod, v_msg);
    PERFORM pg_temp.chk('Repetir el cierre no vuelve a cerrar a nadie', '100|0', v_cod || '|' || v_cerr, v_msg);

    -- ---------- cambiar la hora: 00:00 => todo lo de días anteriores ya pasó su hora de cierre
    CALL "ERP_CAF_CIERRE_HORA_GUARDAR"(v_coord, '00:00', v_cod, v_msg);
    PERFORM pg_temp.chk('Guardar 00:00 con la licencia', '100|00:00', v_cod || '|' || "ERP_CAF_CIERRE_HORA_CONSULTAR"(), v_msg);
    CALL "ERP_CAF_CIERRE_FORZADO"(0, v_cerr, v_cod, v_msg);
    PERFORM pg_temp.chk('Cierre con 00:00: se ejecuta sin error', '100', v_cod::TEXT, v_msg);
    PERFORM pg_temp.chk('Con 00:00 el fuera de horario de ayer 23:00 se cerraría mañana 00:00: sigue dentro', 'DENTRO', pg_temp.q('SELECT "Estado" FROM "CAF_Solicitud_Persona" WHERE "ID_Solicitud_Persona" = ' || v_p1));
    PERFORM pg_temp.chk('Con 00:00 la visita de hoy ingresada a las 00:00 se cierra a las 00:00 de mañana: sigue dentro', 'DENTRO', pg_temp.q('SELECT "Estado" FROM "CAF_Solicitud_Persona" WHERE "ID_Solicitud_Persona" = ' || v_p4));
END $$;

SELECT "N", "Caso", "Esperado", "Obtenido", CASE WHEN "Esperado" = "Obtenido" THEN 'OK' ELSE '*** FALLA ***' END AS "Estado", "Mensaje" FROM "_Prueba" ORDER BY "N";
SELECT 'RESULTADO: ' || COUNT(*) FILTER (WHERE "Esperado" = "Obtenido") || ' de ' || COUNT(*) || ' OK' AS "Resumen" FROM "_Prueba";
ROLLBACK;
