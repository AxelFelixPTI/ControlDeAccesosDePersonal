-- =============================================================================
-- Archivo : PRUEBAS_FASE1_HORARIO_FERIADOS.sql
-- Versión : V1.0 2026-12-18 (F5c, paso 1: estructura y precarga)
-- Qué prueba: horario regular por sede y día, feriados precargados, restricciones de las tablas, licencia y rol del coordinador.
-- Termina en ROLLBACK. (Las rutinas de lectura y escritura se prueban en el paso 2 de F5c.)
-- =============================================================================
SET client_encoding TO 'UTF8';
BEGIN;
SET LOCAL search_path TO "TRIANONSATELITAL_CAF_PRODD", "CAF_GOVERNANCE";
CREATE TEMP TABLE "_Prueba" ("N" SERIAL, "Caso" VARCHAR(200), "Esperado" VARCHAR(200), "Obtenido" VARCHAR(200), "Mensaje" VARCHAR(250));
CREATE FUNCTION pg_temp.chk(p_caso TEXT, p_esp TEXT, p_obt TEXT, p_msg TEXT DEFAULT NULL) RETURNS VOID LANGUAGE sql AS $$
    INSERT INTO "_Prueba" ("Caso","Esperado","Obtenido","Mensaje") VALUES (p_caso, p_esp, COALESCE(p_obt,'(nulo)'), p_msg); $$;
CREATE FUNCTION pg_temp.q(p_sql TEXT) RETURNS TEXT LANGUAGE plpgsql AS $$ DECLARE r TEXT; BEGIN EXECUTE p_sql INTO r; RETURN r; END $$;
CREATE FUNCTION pg_temp.falla(p_sql TEXT) RETURNS TEXT LANGUAGE plpgsql AS $$ BEGIN EXECUTE p_sql; RETURN 'acepto'; EXCEPTION WHEN OTHERS THEN RETURN 'error'; END $$;

DO $$
DECLARE
    v_ves BIGINT; v_rol BIGINT; v_sedes INT;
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
END $$;

SELECT "N", "Caso", "Esperado", "Obtenido", CASE WHEN "Esperado" = "Obtenido" THEN 'OK' ELSE '*** FALLA ***' END AS "Estado", "Mensaje" FROM "_Prueba" ORDER BY "N";
SELECT 'RESULTADO: ' || COUNT(*) FILTER (WHERE "Esperado" = "Obtenido") || ' de ' || COUNT(*) || ' OK' AS "Resumen" FROM "_Prueba";
ROLLBACK;
