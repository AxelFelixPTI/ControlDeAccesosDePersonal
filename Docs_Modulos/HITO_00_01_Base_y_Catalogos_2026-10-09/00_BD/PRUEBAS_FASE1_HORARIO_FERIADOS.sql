-- =============================================================================
-- Archivo : PRUEBAS_FASE1_HORARIO_FERIADOS.sql
-- Versión : V1.2 2026-12-18 (F5c, pasos 1 a 3)
-- Qué prueba: horario regular por sede y día, feriados precargados, restricciones de las tablas, licencia y rol del coordinador (paso 1) y
--   las rutinas de F5c paso 2: función de fuera de horario, listar y guardar horario y feriados, y la validación al crear y editar el tipo
--   «Ingreso fuera de horario». Termina en ROLLBACK.
-- =============================================================================
SET client_encoding TO 'UTF8';
BEGIN;
SET LOCAL search_path TO "TRIANONSATELITAL_CAF_PRODD", "CAF_GOVERNANCE";
-- Parte de cero: si la base ya tiene estos roles asignados a alguien (por uso real), se quitan solo dentro de esta prueba (termina en ROLLBACK).
DELETE FROM "CAF_Usuario_Rol" WHERE "ID_Rol" IN (SELECT "ID_Rol" FROM "CAF_Rol" WHERE "Codigo" IN ('ROL_CAF_SOLICITUD_FUERA_HORARIO','ROL_CAF_HORARIO_CONFIG'));
CREATE TEMP TABLE "_Prueba" ("N" SERIAL, "Caso" VARCHAR(200), "Esperado" VARCHAR(200), "Obtenido" VARCHAR(200), "Mensaje" VARCHAR(250));
CREATE FUNCTION pg_temp.chk(p_caso TEXT, p_esp TEXT, p_obt TEXT, p_msg TEXT DEFAULT NULL) RETURNS VOID LANGUAGE sql AS $$
    INSERT INTO "_Prueba" ("Caso","Esperado","Obtenido","Mensaje") VALUES (p_caso, p_esp, COALESCE(p_obt,'(nulo)'), p_msg); $$;
CREATE FUNCTION pg_temp.q(p_sql TEXT) RETURNS TEXT LANGUAGE plpgsql AS $$ DECLARE r TEXT; BEGIN EXECUTE p_sql INTO r; RETURN r; END $$;
CREATE FUNCTION pg_temp.falla(p_sql TEXT) RETURNS TEXT LANGUAGE plpgsql AS $$ BEGIN EXECUTE p_sql; RETURN 'acepto'; EXCEPTION WHEN OTHERS THEN RETURN 'error'; END $$;

DO $$
DECLARE
    v_ves BIGINT; v_rol BIGINT; v_sedes INT; v_cod INT; v_msg VARCHAR(250);
    v_coord BIGINT; v_sol BIGINT; v_sol2 BIGINT; v_lun TIMESTAMP; v_mie DATE; v_t5 BIGINT; v_t1 BIGINT; v_resp BIGINT; v_zona BIGINT; v_mot BIGINT; v_ext BIGINT; v_dni BIGINT;
    v_id BIGINT; v_codsol VARCHAR(20); v_rolfh BIGINT; v_sat TIMESTAMP; v_reab CHAR(1);
BEGIN
    SELECT "ID_Catalogo_Sede" INTO v_ves FROM "Catalogo_Sede" WHERE "Codigo" = 'VES';
    SELECT COUNT(*) INTO v_sedes FROM "Catalogo_Sede";
    SELECT "ID_Rol" INTO v_rol FROM "CAF_Rol" WHERE "Codigo" = 'ROL_CAF_HORARIO_CONFIG';

    PERFORM pg_temp.chk('Horario: 7 días por cada sede', (7 * v_sedes)::TEXT, pg_temp.q('SELECT COUNT(*) FROM "CAF_Horario_Regular"'));
    PERFORM pg_temp.chk('Horario VES: lunes a viernes laborables', '5', pg_temp.q('SELECT COUNT(*) FROM "CAF_Horario_Regular" WHERE "ID_Catalogo_Sede" = ' || v_ves || ' AND "Dia_Semana" <= 5 AND "Es_Laborable" = ''Y'''));
    PERFORM pg_temp.chk('Horario VES: sábado y domingo no laborables', '2', pg_temp.q('SELECT COUNT(*) FROM "CAF_Horario_Regular" WHERE "ID_Catalogo_Sede" = ' || v_ves || ' AND "Dia_Semana" >= 6 AND "Es_Laborable" = ''N'' AND "Hora_Inicio" IS NULL'));
    PERFORM pg_temp.chk('Horario VES: el viernes termina antes que el jueves', 'Y', pg_temp.q('SELECT CASE WHEN V."Hora_Fin" < J."Hora_Fin" THEN ''Y'' ELSE ''N'' END FROM "CAF_Horario_Regular" V, "CAF_Horario_Regular" J WHERE V."ID_Catalogo_Sede" = ' || v_ves || ' AND J."ID_Catalogo_Sede" = ' || v_ves || ' AND V."Dia_Semana" = 5 AND J."Dia_Semana" = 4'));
    PERFORM pg_temp.chk('Horario: un día laborable sin horas se rechaza', 'error', pg_temp.falla('UPDATE "CAF_Horario_Regular" SET "Hora_Inicio" = NULL WHERE "ID_Catalogo_Sede" = ' || v_ves || ' AND "Dia_Semana" = 1'));
    PERFORM pg_temp.chk('Horario: inicio posterior al fin se rechaza', 'error', pg_temp.falla('UPDATE "CAF_Horario_Regular" SET "Hora_Inicio" = TIME ''18:00'' WHERE "ID_Catalogo_Sede" = ' || v_ves || ' AND "Dia_Semana" = 1'));
    PERFORM pg_temp.chk('Horario: día fuera de 1 a 7 se rechaza', 'error', pg_temp.falla('INSERT INTO "CAF_Horario_Regular" ("ID_Catalogo_Sede","Dia_Semana","Es_Laborable") VALUES (' || v_ves || ', 8, ''N'')'));

    PERFORM pg_temp.chk('Feriados: 14 por año durante 5 años + 2 de Semana Santa por año', '80', pg_temp.q('SELECT COUNT(*) FROM "CAF_Feriado" WHERE "Origen" = ''PRECARGADO'' AND "Fecha" BETWEEN DATE ''2026-01-01'' AND DATE ''2030-12-31'''));
    PERFORM pg_temp.chk('Feriados: Jueves Santo 2026 es 02/04', 'Jueves Santo', pg_temp.q('SELECT "Descripcion" FROM "CAF_Feriado" WHERE "Fecha" = DATE ''2026-04-02'''));
    PERFORM pg_temp.chk('Feriados: Navidad 2028', 'Navidad', pg_temp.q('SELECT "Descripcion" FROM "CAF_Feriado" WHERE "Fecha" = DATE ''2028-12-25'''));
    PERFORM pg_temp.chk('Feriados: no se repite una fecha', 'error', pg_temp.falla('INSERT INTO "CAF_Feriado" ("Fecha","Descripcion") VALUES (DATE ''2026-12-25'', ''Repetido'')'));
    PERFORM pg_temp.chk('Feriados: origen no válido se rechaza', 'error', pg_temp.falla('INSERT INTO "CAF_Feriado" ("Fecha","Descripcion","Origen") VALUES (DATE ''2031-01-02'', ''X'', ''OTRO'')'));
    PERFORM pg_temp.chk('Feriados: una fecha nueva manual se acepta', 'acepto', pg_temp.falla('INSERT INTO "CAF_Feriado" ("Fecha","Descripcion","Origen") VALUES (DATE ''2031-01-02'', ''Día no laborable'', ''MANUAL'')'));

    PERFORM pg_temp.chk('Licencia de horario existe', '1', pg_temp.q('SELECT COUNT(*) FROM "Catalogo_Licencia" WHERE "Codigo" = ''LIC_CAF_HORARIO_CONFIG'' AND "Eliminado" = ''N'''));
    PERFORM pg_temp.chk('El rol de horario lleva solo esa licencia', '1|LIC_CAF_HORARIO_CONFIG', pg_temp.q('SELECT COUNT(*) || ''|'' || MAX(L."Codigo") FROM "CAF_Rol_Licencia" RL JOIN "Catalogo_Licencia" L ON L."ID_Licencia" = RL."ID_Licencia" WHERE RL."Eliminado" = ''N'' AND RL."ID_Rol" = ' || v_rol));

    -- ====================== PASO 2 ======================
    SELECT "UsuarioID" INTO v_coord FROM "Usuario" WHERE "Email" = 'coordinador.demo@trianon.test';
    SELECT "UsuarioID" INTO v_sol FROM "Usuario" WHERE "Email" = 'solicitante1.demo@trianon.test';
    SELECT "UsuarioID" INTO v_sol2 FROM "Usuario" WHERE "Email" = 'solicitante2.demo@trianon.test';
    SELECT "ID_Catalogo_Tipo_Acceso" INTO v_t5 FROM "Catalogo_Tipo_Acceso" WHERE "Codigo" = 'INGRESO_FUERA_HORARIO';
    SELECT "ID_Catalogo_Tipo_Acceso" INTO v_t1 FROM "Catalogo_Tipo_Acceso" WHERE "Codigo" = 'VISITA_EXTERNA';
    SELECT "ID_Rol" INTO v_rolfh FROM "CAF_Rol" WHERE "Codigo" = 'ROL_CAF_SOLICITUD_FUERA_HORARIO';
    SELECT "ID_Personal" INTO v_resp FROM "Personal" WHERE "DNI" = '90000001';
    SELECT MIN("ID_Catalogo_Zona_Acceso") INTO v_zona FROM "Catalogo_Zona_Acceso" WHERE "ID_Catalogo_Sede" = v_ves AND "Eliminado" = 'N' AND "Activo" = 'Y';
    SELECT MIN("ID_Catalogo_Motivo_Visita") INTO v_mot FROM "Catalogo_Motivo_Visita" WHERE "Es_Otro" = 'N' AND "Codigo" <> 'SERVICIO_CONTRATISTA' AND "Eliminado" = 'N' AND "Activo" = 'Y';
    SELECT "ID_Tipo_Documento" INTO v_dni FROM "Catalogo_Tipo_Documento" WHERE "Codigo" = '01';
    -- un lunes futuro y su semana, sin feriados de por medio (se desactivan en la prueba para que sea determinista)
    v_lun := CAST(date_trunc('week', CURRENT_DATE + 9) AS TIMESTAMP);
    v_mie := CAST(v_lun AS DATE) + 2;
    v_sat := v_lun + INTERVAL '5 days';
    UPDATE "CAF_Feriado" SET "Activo" = 'N' WHERE "Fecha" BETWEEN CAST(v_lun AS DATE) AND CAST(v_sat AS DATE) + 1;

    -- ---------- Función ERP_CAF_FN_ES_FUERA_HORARIO (VES: lunes a jueves 08:00-17:00, viernes 08:00-14:00)
    PERFORM pg_temp.chk('Fuera de horario: lunes 10:00 es horario regular', 'N', "ERP_CAF_FN_ES_FUERA_HORARIO"(v_ves, v_lun + INTERVAL '10 hours')::TEXT);
    PERFORM pg_temp.chk('Fuera de horario: lunes 08:00 (justo al inicio) es regular', 'N', "ERP_CAF_FN_ES_FUERA_HORARIO"(v_ves, v_lun + INTERVAL '8 hours')::TEXT);
    PERFORM pg_temp.chk('Fuera de horario: lunes 07:59 es fuera de horario', 'Y', "ERP_CAF_FN_ES_FUERA_HORARIO"(v_ves, v_lun + INTERVAL '7 hours 59 minutes')::TEXT);
    PERFORM pg_temp.chk('Fuera de horario: lunes 17:00 (justo al fin) es fuera de horario', 'Y', "ERP_CAF_FN_ES_FUERA_HORARIO"(v_ves, v_lun + INTERVAL '17 hours')::TEXT);
    PERFORM pg_temp.chk('Fuera de horario: lunes 23:30 es fuera de horario', 'Y', "ERP_CAF_FN_ES_FUERA_HORARIO"(v_ves, v_lun + INTERVAL '23 hours 30 minutes')::TEXT);
    PERFORM pg_temp.chk('Fuera de horario: viernes 15:00 ya es fuera de horario (sale a las 14:00)', 'Y', "ERP_CAF_FN_ES_FUERA_HORARIO"(v_ves, v_lun + INTERVAL '4 days 15 hours')::TEXT);
    PERFORM pg_temp.chk('Fuera de horario: viernes 12:00 es regular', 'N', "ERP_CAF_FN_ES_FUERA_HORARIO"(v_ves, v_lun + INTERVAL '4 days 12 hours')::TEXT);
    PERFORM pg_temp.chk('Fuera de horario: sábado 10:00 es fuera de horario', 'Y', "ERP_CAF_FN_ES_FUERA_HORARIO"(v_ves, v_sat + INTERVAL '10 hours')::TEXT);
    INSERT INTO "CAF_Feriado" ("Fecha","Descripcion","Origen") VALUES (CAST('2031-06-04' AS DATE), 'Día de prueba', 'MANUAL');   -- un miércoles
    PERFORM pg_temp.chk('Fuera de horario: un feriado activo en día laborable lo es todo el día', 'Y', "ERP_CAF_FN_ES_FUERA_HORARIO"(v_ves, TIMESTAMP '2031-06-04 10:00')::TEXT);
    UPDATE "CAF_Feriado" SET "Activo" = 'N' WHERE "Fecha" = CAST('2031-06-04' AS DATE);
    PERFORM pg_temp.chk('Fuera de horario: el mismo feriado desactivado ya no cuenta', 'N', "ERP_CAF_FN_ES_FUERA_HORARIO"(v_ves, TIMESTAMP '2031-06-04 10:00')::TEXT);
    PERFORM pg_temp.chk('Fuera de horario: una sede sin horario configurado cuenta todo como fuera de horario', 'Y', "ERP_CAF_FN_ES_FUERA_HORARIO"(0, v_lun + INTERVAL '10 hours')::TEXT);

    PERFORM pg_temp.chk('Texto del día: lunes', 'Horario regular de ese día: 08:00 a 17:00', "ERP_CAF_HORARIO_DIA"(v_ves, CAST(v_lun AS DATE)));
    PERFORM pg_temp.chk('Texto del día: sábado', 'Día no laborable', "ERP_CAF_HORARIO_DIA"(v_ves, CAST(v_sat AS DATE)));
    PERFORM pg_temp.chk('Texto del día: feriado', 'Feriado: Navidad', "ERP_CAF_HORARIO_DIA"(v_ves, DATE '2028-12-25'));

    -- ---------- Listar y guardar el horario (licencia del coordinador)
    PERFORM pg_temp.chk('Horario: sin la licencia no se lista nada', '0', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_HORARIO_LISTAR"(' || v_coord || ', ' || v_ves || ')'));
    CALL "ERP_CAF_HORARIO_GUARDAR"(v_coord, v_ves, 1, 'Y', '08:00', '17:30', v_cod, v_msg);
    PERFORM pg_temp.chk('Horario: sin la licencia no se guarda', '101', v_cod::TEXT, v_msg);
    PERFORM pg_temp.chk('Feriados: sin la licencia no se lista nada', '0', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_FERIADO_LISTAR"(' || v_coord || ', 2026)'));
    CALL "ERP_CAF_FERIADO_GUARDAR"(v_coord, DATE '2031-02-03', 'X', 'Y', v_cod, v_msg);
    PERFORM pg_temp.chk('Feriados: sin la licencia no se guarda', '101', v_cod::TEXT, v_msg);

    INSERT INTO "CAF_Usuario_Rol" ("UsuarioID","ID_Rol","ID_Catalogo_Sede","UsuarioID_Create") VALUES (v_coord, v_rol, v_ves, 0);
    PERFORM pg_temp.chk('Horario: con la licencia se listan los 7 días', '7', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_HORARIO_LISTAR"(' || v_coord || ', ' || v_ves || ')'));
    PERFORM pg_temp.chk('Horario: el viernes se lista con su hora de fin', 'Viernes|14:00', pg_temp.q('SELECT "Dia_Nombre" || ''|'' || "Hora_Fin" FROM "ERP_CAF_HORARIO_LISTAR"(' || v_coord || ', ' || v_ves || ') WHERE "Dia_Semana" = 5'));
    PERFORM pg_temp.chk('Horario: sedes donde puede configurar', '1', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_HORARIO_SEDES"(' || v_coord || ')'));
    PERFORM pg_temp.chk('Horario: la licencia de VES no sirve en otra sede', '0', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_HORARIO_LISTAR"(' || v_coord || ', ' || (SELECT MAX("ID_Catalogo_Sede") FROM "Catalogo_Sede" WHERE "ID_Catalogo_Sede" <> v_ves) || ')'));

    CALL "ERP_CAF_HORARIO_GUARDAR"(v_coord, v_ves, 5, 'Y', '08:00', '13:00', v_cod, v_msg);
    PERFORM pg_temp.chk('Horario: guardar el viernes hasta las 13:00', '100|13:00', v_cod || '|' || pg_temp.q('SELECT TO_CHAR("Hora_Fin", ''HH24:MI'') FROM "CAF_Horario_Regular" WHERE "ID_Catalogo_Sede" = ' || v_ves || ' AND "Dia_Semana" = 5'), v_msg);
    PERFORM pg_temp.chk('Horario: el cambio se nota en la función (viernes 13:30)', 'Y', "ERP_CAF_FN_ES_FUERA_HORARIO"(v_ves, v_lun + INTERVAL '4 days 13 hours 30 minutes')::TEXT);
    CALL "ERP_CAF_HORARIO_GUARDAR"(v_coord, v_ves, 6, 'Y', '09:00', '12:00', v_cod, v_msg);
    PERFORM pg_temp.chk('Horario: habilitar el sábado de 09:00 a 12:00', '100|N', v_cod || '|' || "ERP_CAF_FN_ES_FUERA_HORARIO"(v_ves, v_sat + INTERVAL '10 hours'), v_msg);
    CALL "ERP_CAF_HORARIO_GUARDAR"(v_coord, v_ves, 6, 'N', NULL, NULL, v_cod, v_msg);
    PERFORM pg_temp.chk('Horario: volver el sábado a no laborable limpia las horas', '100|1', v_cod || '|' || pg_temp.q('SELECT COUNT(*) FROM "CAF_Horario_Regular" WHERE "ID_Catalogo_Sede" = ' || v_ves || ' AND "Dia_Semana" = 6 AND "Hora_Inicio" IS NULL'), v_msg);
    CALL "ERP_CAF_HORARIO_GUARDAR"(v_coord, v_ves, 1, 'Y', '18:00', '08:00', v_cod, v_msg);
    PERFORM pg_temp.chk('Horario: inicio posterior al fin se rechaza', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_HORARIO_GUARDAR"(v_coord, v_ves, 1, 'Y', '8 de la mañana', '17:00', v_cod, v_msg);
    PERFORM pg_temp.chk('Horario: una hora mal escrita se rechaza', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_HORARIO_GUARDAR"(v_coord, v_ves, 1, 'Y', NULL, NULL, v_cod, v_msg);
    PERFORM pg_temp.chk('Horario: laborable sin horas se rechaza', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_HORARIO_GUARDAR"(v_coord, v_ves, 9, 'Y', '08:00', '17:00', v_cod, v_msg);
    PERFORM pg_temp.chk('Horario: día 9 se rechaza', '400', v_cod::TEXT, v_msg);

    -- ---------- Feriados
    PERFORM pg_temp.chk('Feriados: se listan los de 2026 (precargados)', '14', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_FERIADO_LISTAR"(' || v_coord || ', 2026) WHERE "Origen" = ''PRECARGADO'' AND "Descripcion" <> ''Jueves Santo'' AND "Descripcion" <> ''Viernes Santo'''));
    PERFORM pg_temp.chk('Feriados: salen en orden y con el nombre del día', 'Jueves', pg_temp.q('SELECT "Dia_Nombre" FROM "ERP_CAF_FERIADO_LISTAR"(' || v_coord || ', 2026) WHERE "Fecha" = DATE ''2026-01-01'''));
    CALL "ERP_CAF_FERIADO_GUARDAR"(v_coord, DATE '2031-02-03', 'Día no laborable decretado', 'Y', v_cod, v_msg);
    PERFORM pg_temp.chk('Feriados: agregar uno nuevo queda como MANUAL', '100|MANUAL', v_cod || '|' || pg_temp.q('SELECT "Origen" FROM "CAF_Feriado" WHERE "Fecha" = DATE ''2031-02-03'''), v_msg);
    CALL "ERP_CAF_FERIADO_GUARDAR"(v_coord, DATE '2026-12-25', 'Navidad', 'N', v_cod, v_msg);
    PERFORM pg_temp.chk('Feriados: desactivar uno precargado conserva su origen', '100|PRECARGADO|N', v_cod || '|' || pg_temp.q('SELECT "Origen" || ''|'' || "Activo" FROM "CAF_Feriado" WHERE "Fecha" = DATE ''2026-12-25'''), v_msg);
    CALL "ERP_CAF_FERIADO_GUARDAR"(v_coord, DATE '2026-12-25', 'Navidad', 'Y', v_cod, v_msg);
    PERFORM pg_temp.chk('Feriados: volver a activarlo', '100|Y', v_cod || '|' || pg_temp.q('SELECT "Activo" FROM "CAF_Feriado" WHERE "Fecha" = DATE ''2026-12-25'''), v_msg);
    CALL "ERP_CAF_FERIADO_GUARDAR"(v_coord, DATE '2031-02-03', '   ', 'Y', v_cod, v_msg);
    PERFORM pg_temp.chk('Feriados: sin nombre se rechaza', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_FERIADO_GUARDAR"(v_coord, NULL, 'Sin fecha', 'Y', v_cod, v_msg);
    PERFORM pg_temp.chk('Feriados: sin fecha se rechaza', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_FERIADO_GUARDAR"(v_coord, DATE '2031-02-03', 'Algo', 'Q', v_cod, v_msg);
    PERFORM pg_temp.chk('Feriados: estado inválido se rechaza', '400', v_cod::TEXT, v_msg);

    -- ---------- Crear y editar solicitudes de «Ingreso fuera de horario»
    INSERT INTO "CAF_Usuario_Rol" ("UsuarioID","ID_Rol","ID_Catalogo_Sede","UsuarioID_Create") VALUES (v_sol, v_rolfh, v_ves, 0);
    INSERT INTO "CAF_Persona_Externa" ("ID_Tipo_Documento","Numero_Documento","Apellido_Paterno","Nombres","ID_Personal","UsuarioID_Create")
    SELECT v_dni, '90000111', 'SALAS', 'VICENTE', P."ID_Personal", 0 FROM "Personal" P WHERE P."DNI" = '90000111'
       AND NOT EXISTS (SELECT 1 FROM "CAF_Persona_Externa" X WHERE X."ID_Tipo_Documento" = v_dni AND X."Numero_Documento" = '90000111');
    SELECT "ID_Persona_Externa" INTO v_ext FROM "CAF_Persona_Externa" WHERE "ID_Tipo_Documento" = v_dni AND "Numero_Documento" = '90000111';

    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t5, v_resp, NULL, v_lun + INTERVAL '10 hours', 'TRIANON', v_mot, NULL, NULL, v_zona::TEXT, v_ext::TEXT, NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_sol, v_id, v_codsol, v_cod, v_msg);
    PERFORM pg_temp.chk('Crear fuera de horario: un lunes a las 10:00 se rechaza', '400', v_cod::TEXT, v_msg);
    PERFORM pg_temp.chk('Crear fuera de horario: el mensaje dice cuál es el horario de ese día', 'Y', CASE WHEN v_msg LIKE '%08:00 a 17:00%' THEN 'Y' ELSE 'N' END, v_msg);
    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t5, v_resp, NULL, v_lun + INTERVAL '19 hours', 'TRIANON', v_mot, NULL, NULL, v_zona::TEXT, v_ext::TEXT, NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_sol, v_id, v_codsol, v_cod, v_msg);
    PERFORM pg_temp.chk('Crear fuera de horario: un lunes a las 19:00 se acepta', '100', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t5, v_resp, NULL, v_sat + INTERVAL '10 hours', 'TRIANON', v_mot, NULL, NULL, v_zona::TEXT, v_ext::TEXT, NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_sol, v_id, v_codsol, v_cod, v_msg);
    PERFORM pg_temp.chk('Crear fuera de horario: un sábado a las 10:00 se acepta (no laborable)', '100', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t5, v_resp, NULL, v_sat + INTERVAL '10 hours', 'TRIANON', v_mot, NULL, NULL, v_zona::TEXT, v_ext::TEXT, NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_sol, v_id, v_codsol, v_cod, v_msg);

    -- Editar: mover a una hora dentro del horario se rechaza; a una fuera se acepta
    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t5, v_resp, NULL, v_lun + INTERVAL '20 hours', 'TRIANON', v_mot, NULL, NULL, v_zona::TEXT, v_ext::TEXT, NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_sol, v_id, v_codsol, v_cod, v_msg);
    CALL "ERP_CAF_SOLICITUD_EDITAR_DATOS"(v_id, v_lun + INTERVAL '11 hours', 'TRIANON', v_resp, NULL, v_mot, NULL, NULL, v_zona::TEXT, NULL, NULL, NULL, NULL, NULL, NULL, NULL, v_sol, v_reab, v_cod, v_msg);
    PERFORM pg_temp.chk('Editar fuera de horario: mover a las 11:00 se rechaza', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_SOLICITUD_EDITAR_DATOS"(v_id, v_lun + INTERVAL '21 hours', 'TRIANON', v_resp, NULL, v_mot, NULL, NULL, v_zona::TEXT, NULL, NULL, NULL, NULL, NULL, NULL, NULL, v_sol, v_reab, v_cod, v_msg);
    PERFORM pg_temp.chk('Editar fuera de horario: mover a las 21:00 se acepta', '100', v_cod::TEXT, v_msg);

    -- Sin responsable de atención (fuera de horario): no se pide; si llega uno, no se guarda
    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t5, NULL, NULL, v_lun + INTERVAL '22 hours', 'TRIANON', v_mot, NULL, NULL, v_zona::TEXT, v_ext::TEXT, NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_sol, v_id, v_codsol, v_cod, v_msg);
    PERFORM pg_temp.chk('Fuera de horario: se crea sin responsable de atención', '100', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t5, v_resp, NULL, v_lun + INTERVAL '22 hours', 'TRIANON', v_mot, NULL, NULL, v_zona::TEXT, v_ext::TEXT, NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_sol, v_id, v_codsol, v_cod, v_msg);
    PERFORM pg_temp.chk('Fuera de horario: un responsable que llegue no se guarda', '100|(nulo)', v_cod || '|' || pg_temp.q('SELECT COALESCE("ID_Personal_Responsable"::TEXT, ''(nulo)'') FROM "CAF_Solicitud" WHERE "ID_Solicitud" = ' || v_id), v_msg);
    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t1, NULL, NULL, v_lun + INTERVAL '10 hours', 'EMPRESA X', v_mot, NULL, NULL, v_zona::TEXT, v_ext::TEXT, NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_sol, v_id, v_codsol, v_cod, v_msg);
    PERFORM pg_temp.chk('Visita externa: sigue exigiendo responsable de atención', '400', v_cod::TEXT, v_msg);
    -- Los demás tipos no se ven afectados por el horario
    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t1, v_resp, NULL, v_lun + INTERVAL '10 hours', 'EMPRESA X', v_mot, NULL, NULL, v_zona::TEXT, v_ext::TEXT, NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_sol, v_id, v_codsol, v_cod, v_msg);
    PERFORM pg_temp.chk('Visita externa: sigue pudiendo pedirse en horario regular', '100', v_cod::TEXT, v_msg);
    -- El permiso del tipo: sin la licencia de jefe de área, ni siquiera el dueño puede tocar una solicitud de ese tipo
    PERFORM pg_temp.chk('Permiso del tipo: con la licencia de jefe de área', 'Y', "ERP_CAF_FN_PERMISO_TIPO"(v_sol, 'INGRESO_FUERA_HORARIO', v_ves)::TEXT);
    PERFORM pg_temp.chk('Permiso del tipo: sin la licencia de jefe de área', 'N', "ERP_CAF_FN_PERMISO_TIPO"(v_sol2, 'INGRESO_FUERA_HORARIO', v_ves)::TEXT);
    PERFORM pg_temp.chk('Permiso del tipo: los demás tipos solo piden solicitar', 'Y', "ERP_CAF_FN_PERMISO_TIPO"(v_sol2, 'VISITA_EXTERNA', v_ves)::TEXT);

    -- ---------- Importar feriados (F5c paso 3): ERP_CAF_FERIADO_IMPORTAR y ERP_CAF_HORARIO_CONSULTAR
    CALL "ERP_CAF_FERIADO_IMPORTAR"(v_sol, DATE '2031-03-03', 'Sin permiso', v_cod, v_msg);
    PERFORM pg_temp.chk('Importar: sin la licencia se rechaza', '101', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_FERIADO_IMPORTAR"(v_coord, DATE '2031-03-03', '  Feriado importado  ', v_cod, v_msg);
    PERFORM pg_temp.chk('Importar: fecha nueva queda IMPORTADO, activa y sin espacios sobrantes', '100|IMPORTADO|Y|Feriado importado', v_cod || '|' || pg_temp.q('SELECT "Origen" || ''|'' || "Activo" || ''|'' || "Descripcion" FROM "CAF_Feriado" WHERE "Fecha" = DATE ''2031-03-03'''), v_msg);
    UPDATE "CAF_Feriado" SET "Activo" = 'N' WHERE "Fecha" = DATE '2026-05-01';
    CALL "ERP_CAF_FERIADO_IMPORTAR"(v_coord, DATE '2026-05-01', 'Día del Trabajo (archivo)', v_cod, v_msg);
    PERFORM pg_temp.chk('Importar: fecha existente se actualiza, se reactiva y pasa a IMPORTADO', '100|IMPORTADO|Y|Día del Trabajo (archivo)', v_cod || '|' || pg_temp.q('SELECT "Origen" || ''|'' || "Activo" || ''|'' || "Descripcion" FROM "CAF_Feriado" WHERE "Fecha" = DATE ''2026-05-01'''), v_msg);
    PERFORM pg_temp.chk('Importar: no duplica la fecha', '1', pg_temp.q('SELECT COUNT(*) FROM "CAF_Feriado" WHERE "Fecha" = DATE ''2026-05-01'''));
    CALL "ERP_CAF_FERIADO_IMPORTAR"(v_coord, NULL, 'Sin fecha', v_cod, v_msg);
    PERFORM pg_temp.chk('Importar: sin fecha se rechaza', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_FERIADO_IMPORTAR"(v_coord, DATE '1999-01-01', 'Muy antiguo', v_cod, v_msg);
    PERFORM pg_temp.chk('Importar: fecha fuera de rango se rechaza', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_FERIADO_IMPORTAR"(v_coord, DATE '2031-03-04', '   ', v_cod, v_msg);
    PERFORM pg_temp.chk('Importar: sin nombre se rechaza', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_FERIADO_IMPORTAR"(v_coord, DATE '2031-03-05', REPEAT('X', 200), v_cod, v_msg);
    PERFORM pg_temp.chk('Importar: un nombre largo se recorta a 150', '150', pg_temp.q('SELECT LENGTH("Descripcion") FROM "CAF_Feriado" WHERE "Fecha" = DATE ''2031-03-05'''));
    CALL "ERP_CAF_FERIADO_GUARDAR"(v_coord, DATE '2031-03-06', REPEAT('X', 200), 'Y', v_cod, v_msg);
    PERFORM pg_temp.chk('Feriados: un nombre de más de 150 caracteres se rechaza con aviso', '400', v_cod::TEXT, v_msg);
    PERFORM pg_temp.chk('Consultar: lunes 19:00 trae el horario y fuera de horario', 'Horario regular de ese día: 08:00 a 17:00|Y', pg_temp.q('SELECT "Texto" || ''|'' || "Fuera_Horario" FROM "ERP_CAF_HORARIO_CONSULTAR"(' || v_ves || ', TIMESTAMP ''' || to_char(v_lun + INTERVAL '19 hours', 'YYYY-MM-DD HH24:MI') || ''')'));
    PERFORM pg_temp.chk('Consultar: lunes 10:00 es horario regular', 'N', pg_temp.q('SELECT "Fuera_Horario" FROM "ERP_CAF_HORARIO_CONSULTAR"(' || v_ves || ', TIMESTAMP ''' || to_char(v_lun + INTERVAL '10 hours', 'YYYY-MM-DD HH24:MI') || ''')'));
END $$;

SELECT "N", "Caso", "Esperado", "Obtenido", CASE WHEN "Esperado" = "Obtenido" THEN 'OK' ELSE '*** FALLA ***' END AS "Estado", "Mensaje" FROM "_Prueba" ORDER BY "N";
SELECT 'RESULTADO: ' || COUNT(*) FILTER (WHERE "Esperado" = "Obtenido") || ' de ' || COUNT(*) || ' OK' AS "Resumen" FROM "_Prueba";
ROLLBACK;
