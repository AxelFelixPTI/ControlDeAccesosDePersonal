-- =============================================================================
-- Archivo : PRUEBAS_FASE1_FUERA_HORARIO.sql
-- Versión : V1.0 2026-12-18 (F5c)
-- Qué prueba: licencia y rol de jefe de área, tipo INGRESO_FUERA_HORARIO (se ofrece y se crea solo con la licencia), búsqueda de
--   trabajadores de cualquier sede y reglas de ERP_CAF_SOLICITUD_CREAR / ERP_CAF_SOLICITUD_PERSONA_AGREGAR para ese tipo.
-- Requiere los trabajadores ficticios de 06_SEED_DEMO_PERSONAL_SEDES.sql y los usuarios de 03. Termina en ROLLBACK.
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

DO $$
DECLARE
    v_cod INT; v_msg VARCHAR(250); v_ves BIGINT; v_t5 BIGINT; v_usu BIGINT; v_usu2 BIGINT; v_resp BIGINT; v_zona BIGINT; v_mot BIGINT; v_rol BIGINT;
    v_mar BIGINT; v_vic BIGINT; v_dni BIGINT; v_ext1 BIGINT; v_ext2 BIGINT; v_extx BIGINT;
    v_sol BIGINT; v_codsol VARCHAR(20); v_sp BIGINT; v_fut TIMESTAMP := CURRENT_DATE + INTERVAL '2 days 23 hours';   -- 23:00: siempre fuera del horario regular
BEGIN
    SELECT "ID_Catalogo_Sede" INTO v_ves FROM "Catalogo_Sede" WHERE "Codigo" = 'VES';
    SELECT "ID_Catalogo_Tipo_Acceso" INTO v_t5 FROM "Catalogo_Tipo_Acceso" WHERE "Codigo" = 'INGRESO_FUERA_HORARIO';
    SELECT "UsuarioID" INTO v_usu FROM "Usuario" WHERE "Email" = 'solicitante1.demo@trianon.test';
    SELECT "UsuarioID" INTO v_usu2 FROM "Usuario" WHERE "Email" = 'solicitante2.demo@trianon.test';
    SELECT "ID_Personal" INTO v_resp FROM "Personal" WHERE "DNI" = '90000001';
    SELECT MIN("ID_Catalogo_Zona_Acceso") INTO v_zona FROM "Catalogo_Zona_Acceso" WHERE "ID_Catalogo_Sede" = v_ves AND "Eliminado" = 'N' AND "Activo" = 'Y';
    SELECT MIN("ID_Catalogo_Motivo_Visita") INTO v_mot FROM "Catalogo_Motivo_Visita" WHERE "Es_Otro" = 'N' AND "Codigo" <> 'SERVICIO_CONTRATISTA' AND "Eliminado" = 'N' AND "Activo" = 'Y';
    SELECT "ID_Tipo_Documento" INTO v_dni FROM "Catalogo_Tipo_Documento" WHERE "Codigo" = '01';
    SELECT "ID_Personal" INTO v_mar FROM "Personal" WHERE "DNI" = '90000101';
    SELECT "ID_Personal" INTO v_vic FROM "Personal" WHERE "DNI" = '90000111';
    SELECT "ID_Rol" INTO v_rol FROM "CAF_Rol" WHERE "Codigo" = 'ROL_CAF_SOLICITUD_FUERA_HORARIO';

    PERFORM pg_temp.chk('Tipo fuera de horario disponible', 'Y', pg_temp.q('SELECT "Disponible" FROM "Catalogo_Tipo_Acceso" WHERE "ID_Catalogo_Tipo_Acceso" = ' || v_t5));
    PERFORM pg_temp.chk('Tipo fuera de horario con paso de aprobación', '1', pg_temp.q('SELECT COUNT(*) FROM "Tipo_Acceso_Paso_Aprobacion" WHERE "Eliminado" = ''N'' AND "ID_Catalogo_Tipo_Acceso" = ' || v_t5));
    PERFORM pg_temp.chk('Licencia de jefe de área existe', '1', pg_temp.q('SELECT COUNT(*) FROM "Catalogo_Licencia" WHERE "Codigo" = ''LIC_CAF_SOLICITUD_FUERA_HORARIO'' AND "Eliminado" = ''N'''));
    PERFORM pg_temp.chk('El rol de jefe de área lleva esa licencia', '1', pg_temp.q('SELECT COUNT(*) FROM "CAF_Rol_Licencia" RL JOIN "Catalogo_Licencia" L ON L."ID_Licencia" = RL."ID_Licencia" WHERE RL."Eliminado" = ''N'' AND RL."ID_Rol" = ' || v_rol || ' AND L."Codigo" = ''LIC_CAF_SOLICITUD_FUERA_HORARIO'''));

    INSERT INTO "CAF_Persona_Externa" ("ID_Tipo_Documento","Numero_Documento","Apellido_Paterno","Nombres","UsuarioID_Create") VALUES (v_dni, '70088888', 'PRUEBA', 'SIN VINCULO', 0) RETURNING "ID_Persona_Externa" INTO v_extx;

    -- ---------- SIN LA LICENCIA
    PERFORM pg_temp.chk('Sin licencia: el tipo no se ofrece', '0', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_SOLICITUD_TIPOS_OPCIONES"(' || v_usu || ') WHERE "Codigo" = ''INGRESO_FUERA_HORARIO'''));
    CALL "ERP_CAF_FUERA_HORARIO_REGISTRAR"(v_vic, v_ves, v_usu, v_ext1, v_cod, v_msg);
    PERFORM pg_temp.chk('Sin licencia: no se puede registrar al trabajador', '101', v_cod::TEXT, v_msg);

    -- ---------- CON LA LICENCIA (rol asignado en VES)
    INSERT INTO "CAF_Usuario_Rol" ("UsuarioID","ID_Rol","ID_Catalogo_Sede","UsuarioID_Create") VALUES (v_usu, v_rol, v_ves, 0);
    PERFORM pg_temp.chk('Con licencia: el tipo se ofrece y es usable', '1|Y', pg_temp.q('SELECT COUNT(*) || ''|'' || MAX("Usable") FROM "ERP_CAF_SOLICITUD_TIPOS_OPCIONES"(' || v_usu || ') WHERE "Codigo" = ''INGRESO_FUERA_HORARIO'''));

    PERFORM pg_temp.chk('Buscar «salas»: aparece Vicente, de la propia sede VES', '1', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_FUERA_HORARIO_BUSCAR"(''salas'') WHERE "ID_Personal" = ' || v_vic));
    PERFORM pg_temp.chk('Buscar «quispe m»: aparece Mariana, de otra sede', '1', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_FUERA_HORARIO_BUSCAR"(''quispe m'') WHERE "ID_Personal" = ' || v_mar));
    PERFORM pg_temp.chk('Buscar con menos de 3 letras no devuelve nada', '0', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_FUERA_HORARIO_BUSCAR"(''sa'')'));

    CALL "ERP_CAF_FUERA_HORARIO_REGISTRAR"(v_vic, v_ves, v_usu, v_ext1, v_cod, v_msg);
    PERFORM pg_temp.chk('Registrar a Vicente (sede VES) como persona', '100', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_FUERA_HORARIO_REGISTRAR"(v_mar, v_ves, v_usu, v_ext2, v_cod, v_msg);
    PERFORM pg_temp.chk('Registrar a Mariana (otra sede) como persona', '100', v_cod::TEXT, v_msg);

    -- ---------- SOLICITUD
    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t5, v_resp, NULL, v_fut, 'TRIANON', v_mot, NULL, NULL, v_zona::TEXT, v_ext1::TEXT, NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_usu, v_sol, v_codsol, v_cod, v_msg);
    PERFORM pg_temp.chk('Crear: ingreso fuera de horario con un trabajador de la propia sede', '100|PENDIENTE', v_cod || '|' || pg_temp.q('SELECT "Estado" FROM "CAF_Solicitud" WHERE "ID_Solicitud" = ' || COALESCE(v_sol, 0)), v_msg);
    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t5, v_resp, NULL, v_fut, 'TRIANON', v_mot, NULL, NULL, v_zona::TEXT, v_extx::TEXT, NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_usu, v_sol, v_codsol, v_cod, v_msg);
    PERFORM pg_temp.chk('Crear: persona externa común se rechaza', '400', v_cod::TEXT, v_msg);

    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t5, v_resp, NULL, v_fut, 'TRIANON', v_mot, NULL, NULL, v_zona::TEXT, v_ext1::TEXT, NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_usu, v_sol, v_codsol, v_cod, v_msg);
    CALL "ERP_CAF_SOLICITUD_PERSONA_AGREGAR"(v_sol, v_extx, v_usu, v_sp, v_cod, v_msg);
    PERFORM pg_temp.chk('Agregar: persona sin vínculo se rechaza', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_SOLICITUD_PERSONA_AGREGAR"(v_sol, v_ext2, v_usu, v_sp, v_cod, v_msg);
    PERFORM pg_temp.chk('Agregar: Mariana sí se agrega', '100|2', v_cod || '|' || pg_temp.q('SELECT COUNT(*) FROM "CAF_Solicitud_Persona" WHERE "ID_Solicitud" = ' || v_sol || ' AND "Eliminado" = ''N'''));

    -- ---------- otro usuario sin la licencia no puede crear aunque pueda solicitar otros tipos
    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t5, v_resp, NULL, v_fut, 'TRIANON', v_mot, NULL, NULL, v_zona::TEXT, v_ext1::TEXT, NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_usu2, v_sol, v_codsol, v_cod, v_msg);
    PERFORM pg_temp.chk('Crear: sin la licencia se rechaza (aunque pueda solicitar otros tipos)', '101', v_cod::TEXT, v_msg);
END $$;

SELECT "N", "Caso", "Esperado", "Obtenido", CASE WHEN "Esperado" = "Obtenido" THEN 'OK' ELSE '*** FALLA ***' END AS "Estado", "Mensaje" FROM "_Prueba" ORDER BY "N";
SELECT 'RESULTADO: ' || COUNT(*) FILTER (WHERE "Esperado" = "Obtenido") || ' de ' || COUNT(*) || ' OK' AS "Resumen" FROM "_Prueba";
ROLLBACK;
