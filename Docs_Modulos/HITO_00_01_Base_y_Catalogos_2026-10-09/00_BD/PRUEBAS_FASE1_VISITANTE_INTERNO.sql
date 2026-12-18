-- =============================================================================
-- Archivo : PRUEBAS_FASE1_VISITANTE_INTERNO.sql
-- Versión : V1.0 2026-12-18 (F5b)
-- Qué prueba: búsqueda de personal interno visitante (solo trabajadores de otra sede), su registro como persona de la solicitud,
--   y las reglas de ERP_CAF_SOLICITUD_CREAR / ERP_CAF_SOLICITUD_PERSONA_AGREGAR para el tipo INTERNO_VISITANTE.
-- Requiere los trabajadores ficticios de 06_SEED_DEMO_PERSONAL_SEDES.sql y los usuarios de 03. Termina en ROLLBACK.
-- =============================================================================
SET client_encoding TO 'UTF8';
BEGIN;
SET LOCAL search_path TO "TRIANONSATELITAL_CAF_PRODD", "CAF_GOVERNANCE";
CREATE TEMP TABLE "_Prueba" ("N" SERIAL, "Caso" VARCHAR(200), "Esperado" VARCHAR(200), "Obtenido" VARCHAR(200), "Mensaje" VARCHAR(250));
CREATE FUNCTION pg_temp.chk(p_caso TEXT, p_esp TEXT, p_obt TEXT, p_msg TEXT DEFAULT NULL) RETURNS VOID LANGUAGE sql AS $$
    INSERT INTO "_Prueba" ("Caso","Esperado","Obtenido","Mensaje") VALUES (p_caso, p_esp, COALESCE(p_obt,'(nulo)'), p_msg); $$;
CREATE FUNCTION pg_temp.q(p_sql TEXT) RETURNS TEXT LANGUAGE plpgsql AS $$ DECLARE r TEXT; BEGIN EXECUTE p_sql INTO r; RETURN r; END $$;

DO $$
DECLARE
    v_cod INT; v_msg VARCHAR(250); v_ves BIGINT; v_mag BIGINT; v_t4 BIGINT; v_t1 BIGINT; v_usu BIGINT; v_resp BIGINT; v_zona BIGINT; v_mot BIGINT;
    v_mar BIGINT; v_mat BIGINT; v_vic BIGINT; v_mrs BIGINT; v_ext1 BIGINT; v_ext1b BIGINT; v_ext2 BIGINT; v_extv BIGINT; v_extx BIGINT; v_dni BIGINT;
    v_sol BIGINT; v_codsol VARCHAR(20); v_sp BIGINT; v_fut TIMESTAMP := CURRENT_DATE + INTERVAL '2 days 10 hours';
BEGIN
    SELECT "ID_Catalogo_Sede" INTO v_ves FROM "Catalogo_Sede" WHERE "Codigo" = 'VES';
    SELECT "ID_Catalogo_Sede" INTO v_mag FROM "Catalogo_Sede" WHERE "Codigo" = 'MAG';
    SELECT "ID_Catalogo_Tipo_Acceso" INTO v_t4 FROM "Catalogo_Tipo_Acceso" WHERE "Codigo" = 'INTERNO_VISITANTE';
    SELECT "ID_Catalogo_Tipo_Acceso" INTO v_t1 FROM "Catalogo_Tipo_Acceso" WHERE "Codigo" = 'VISITA_EXTERNA';
    SELECT "UsuarioID" INTO v_usu FROM "Usuario" WHERE "Email" = 'solicitante1.demo@trianon.test';
    SELECT "ID_Personal" INTO v_resp FROM "Personal" WHERE "DNI" = '90000001';
    SELECT MIN("ID_Catalogo_Zona_Acceso") INTO v_zona FROM "Catalogo_Zona_Acceso" WHERE "ID_Catalogo_Sede" = v_ves AND "Eliminado" = 'N' AND "Activo" = 'Y';
    SELECT MIN("ID_Catalogo_Motivo_Visita") INTO v_mot FROM "Catalogo_Motivo_Visita" WHERE "Es_Otro" = 'N' AND "Codigo" <> 'SERVICIO_CONTRATISTA' AND "Eliminado" = 'N' AND "Activo" = 'Y';
    SELECT "ID_Tipo_Documento" INTO v_dni FROM "Catalogo_Tipo_Documento" WHERE "Codigo" = '01';
    SELECT "ID_Personal" INTO v_mar FROM "Personal" WHERE "DNI" = '90000101';
    SELECT "ID_Personal" INTO v_mrs FROM "Personal" WHERE "DNI" = '90000103';
    SELECT "ID_Personal" INTO v_mat FROM "Personal" WHERE "DNI" = '90000104';
    SELECT "ID_Personal" INTO v_vic FROM "Personal" WHERE "DNI" = '90000111';

    PERFORM pg_temp.chk('Tipo interno visitante disponible', 'Y', pg_temp.q('SELECT "Disponible" FROM "Catalogo_Tipo_Acceso" WHERE "ID_Catalogo_Tipo_Acceso" = ' || v_t4));
    PERFORM pg_temp.chk('Tipo interno visitante con paso de aprobación', '1', pg_temp.q('SELECT COUNT(*) FROM "Tipo_Acceso_Paso_Aprobacion" WHERE "Eliminado"=''N'' AND "ID_Catalogo_Tipo_Acceso" = ' || v_t4));
    PERFORM pg_temp.chk('Tipo interno visitante con checklist copiado', '1', CASE WHEN pg_temp.q('SELECT COUNT(*) FROM "Tipo_Acceso_Item_Checklist" WHERE "Eliminado"=''N'' AND "ID_Catalogo_Tipo_Acceso" = ' || v_t4)::INT > 0 THEN '1' ELSE '0' END);

    -- ---------- BÚSQUEDA
    PERFORM pg_temp.chk('Buscar para VES «mar»: solo MAG (Mariana, Martín, Marisol)', '3|MAG', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_VISITANTE_INTERNO_BUSCAR"(' || v_ves || ',''mar'')') || '|' || pg_temp.q('SELECT MIN("Sedes") FROM "ERP_CAF_VISITANTE_INTERNO_BUSCAR"(' || v_ves || ',''mar'')'));
    PERFORM pg_temp.chk('Buscar para VES: no aparece personal de VES', '0', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_VISITANTE_INTERNO_BUSCAR"(' || v_ves || ',''salas'')'));
    PERFORM pg_temp.chk('Buscar para VES: no aparece quien tiene VES como sede adicional (Mateo)', '0', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_VISITANTE_INTERNO_BUSCAR"(' || v_ves || ',''vidal'')'));
    PERFORM pg_temp.chk('Buscar por documento', '1', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_VISITANTE_INTERNO_BUSCAR"(' || v_ves || ',''90000102'')'));
    PERFORM pg_temp.chk('Ficha en una línea: sede, área y empresa', 'Y', CASE WHEN pg_temp.q('SELECT "ERP_CAF_FN_PERSONAL_FICHA_LINEA"(' || v_mar || ')') LIKE 'Sede: MAG · %' THEN 'Y' ELSE 'N' END);
    PERFORM pg_temp.chk('Ficha en una línea: trabajador inexistente es nulo', 'nulo', COALESCE(pg_temp.q('SELECT "ERP_CAF_FN_PERSONAL_FICHA_LINEA"(999999)'), 'nulo'));
    -- Responsable de atención (D-028): solo personal de la sede visitada, desde 2 letras
    PERFORM pg_temp.chk('Responsable en VES «sa»: aparece Salas (VES)', '1', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_RESPONSABLE_BUSCAR"(' || v_ves || ',''salas'')'));
    PERFORM pg_temp.chk('Responsable en VES: no aparece personal solo de MAG', '0', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_RESPONSABLE_BUSCAR"(' || v_ves || ',''quispe'')'));
    PERFORM pg_temp.chk('Responsable en VES: sí aparece quien tiene VES como adicional (Mateo)', '1|MAG + VES', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_RESPONSABLE_BUSCAR"(' || v_ves || ',''vidal'')') || '|' || pg_temp.q('SELECT MIN("Sedes") FROM "ERP_CAF_RESPONSABLE_BUSCAR"(' || v_ves || ',''vidal'')'));
    PERFORM pg_temp.chk('Responsable en MAG: aparece Quispe', '1', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_RESPONSABLE_BUSCAR"(' || v_mag || ',''quispe'')'));
    PERFORM pg_temp.chk('Responsable: una sola letra no busca', '0', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_RESPONSABLE_BUSCAR"(' || v_ves || ',''s'')'));
    PERFORM pg_temp.chk('Buscar con menos de 3 letras no devuelve nada', '0', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_VISITANTE_INTERNO_BUSCAR"(' || v_ves || ',''ma'')'));
    PERFORM pg_temp.chk('Buscar para MAG «salas»: aparece Vicente, de VES', '1|VES', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_VISITANTE_INTERNO_BUSCAR"(' || v_mag || ',''salas'')') || '|' || pg_temp.q('SELECT MIN("Sedes") FROM "ERP_CAF_VISITANTE_INTERNO_BUSCAR"(' || v_mag || ',''salas'')'));
    PERFORM pg_temp.chk('Buscar para MAG: Mateo (MAG + VES) no aparece; Vicente sí; Mateo para VES tampoco', '0', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_VISITANTE_INTERNO_BUSCAR"(' || v_mag || ',''vidal'')'));
    UPDATE "CAF_Personal_Extension" SET "Activo" = 'N' WHERE "ID_Personal" = v_mar;
    PERFORM pg_temp.chk('Buscar: trabajador inactivo no aparece', '0', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_VISITANTE_INTERNO_BUSCAR"(' || v_ves || ',''90000101'')'));
    UPDATE "CAF_Personal_Extension" SET "Activo" = 'Y' WHERE "ID_Personal" = v_mar;

    -- ---------- REGISTRAR
    CALL "ERP_CAF_VISITANTE_INTERNO_REGISTRAR"(v_mar, v_ves, v_usu, v_ext1, v_cod, v_msg);
    PERFORM pg_temp.chk('Registrar: Mariana (MAG) para visita a VES', '100|' || v_mar, v_cod || '|' || pg_temp.q('SELECT "ID_Personal" FROM "CAF_Persona_Externa" WHERE "ID_Persona_Externa" = ' || COALESCE(v_ext1, 0)), v_msg);
    CALL "ERP_CAF_VISITANTE_INTERNO_REGISTRAR"(v_mar, v_ves, v_usu, v_ext1b, v_cod, v_msg);
    PERFORM pg_temp.chk('Registrar: repetir reutiliza el mismo registro', '100|Y', v_cod || '|' || CASE WHEN v_ext1b = v_ext1 THEN 'Y' ELSE 'N' END, v_msg);
    CALL "ERP_CAF_VISITANTE_INTERNO_REGISTRAR"(v_vic, v_ves, v_usu, v_extv, v_cod, v_msg);
    PERFORM pg_temp.chk('Registrar: trabajador de VES se rechaza', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_VISITANTE_INTERNO_REGISTRAR"(v_mat, v_ves, v_usu, v_extv, v_cod, v_msg);
    PERFORM pg_temp.chk('Registrar: quien tiene VES como sede adicional se rechaza', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_VISITANTE_INTERNO_REGISTRAR"(999999, v_ves, v_usu, v_extv, v_cod, v_msg);
    PERFORM pg_temp.chk('Registrar: trabajador inexistente', '404', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_VISITANTE_INTERNO_REGISTRAR"(v_mar, v_ves, -1, v_extv, v_cod, v_msg);
    PERFORM pg_temp.chk('Registrar: usuario no válido', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_VISITANTE_INTERNO_REGISTRAR"(v_mar, v_ves, 0, v_extv, v_cod, v_msg);
    PERFORM pg_temp.chk('Registrar: usuario sin permiso de solicitar', '101', v_cod::TEXT, v_msg);

    -- ---------- SOLICITUD
    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t4, v_resp, NULL, v_fut, 'TRIANON MAGDALENA', v_mot, NULL, NULL, v_zona::TEXT, v_ext1::TEXT, NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_usu, v_sol, v_codsol, v_cod, v_msg);
    PERFORM pg_temp.chk('Crear: solicitud de interno visitante con Mariana', '100|PENDIENTE', v_cod || '|' || pg_temp.q('SELECT "Estado" FROM "CAF_Solicitud" WHERE "ID_Solicitud" = ' || COALESCE(v_sol, 0)), v_msg);

    INSERT INTO "CAF_Persona_Externa" ("ID_Tipo_Documento","Numero_Documento","Apellido_Paterno","Nombres","UsuarioID_Create") VALUES (v_dni, '70099999', 'PRUEBA', 'SIN VINCULO', 0) RETURNING "ID_Persona_Externa" INTO v_extx;
    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t4, v_resp, NULL, v_fut, 'TRIANON MAGDALENA', v_mot, NULL, NULL, v_zona::TEXT, v_extx::TEXT, NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_usu, v_sol, v_codsol, v_cod, v_msg);
    PERFORM pg_temp.chk('Crear: persona externa común en un ingreso interno se rechaza', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t1, v_resp, NULL, v_fut, 'EMPRESA X', v_mot, NULL, NULL, v_zona::TEXT, v_extx::TEXT, NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_usu, v_sol, v_codsol, v_cod, v_msg);
    PERFORM pg_temp.chk('Crear: la misma persona sí vale en visita externa', '100', v_cod::TEXT, v_msg);

    -- un trabajador de VES vinculado a la fuerza (simula un dato viejo) también se rechaza
    INSERT INTO "CAF_Persona_Externa" ("ID_Tipo_Documento","Numero_Documento","Apellido_Paterno","Nombres","ID_Personal","UsuarioID_Create") VALUES (v_dni, '90000111', 'SALAS', 'VICENTE', v_vic, 0) RETURNING "ID_Persona_Externa" INTO v_extv;
    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t4, v_resp, NULL, v_fut, 'TRIANON', v_mot, NULL, NULL, v_zona::TEXT, v_extv::TEXT, NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_usu, v_sol, v_codsol, v_cod, v_msg);
    PERFORM pg_temp.chk('Crear: trabajador de la sede visitada se rechaza', '400', v_cod::TEXT, v_msg);

    -- agregar personas a una solicitud interna ya creada
    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t4, v_resp, NULL, v_fut, 'TRIANON MAGDALENA', v_mot, NULL, NULL, v_zona::TEXT, v_ext1::TEXT, NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_usu, v_sol, v_codsol, v_cod, v_msg);
    CALL "ERP_CAF_SOLICITUD_PERSONA_AGREGAR"(v_sol, v_extx, v_usu, v_sp, v_cod, v_msg);
    PERFORM pg_temp.chk('Agregar: persona sin vínculo a una solicitud interna se rechaza', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_SOLICITUD_PERSONA_AGREGAR"(v_sol, v_extv, v_usu, v_sp, v_cod, v_msg);
    PERFORM pg_temp.chk('Agregar: trabajador de VES a una solicitud interna se rechaza', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_VISITANTE_INTERNO_REGISTRAR"(v_mrs, v_ves, v_usu, v_ext2, v_cod, v_msg);
    CALL "ERP_CAF_SOLICITUD_PERSONA_AGREGAR"(v_sol, v_ext2, v_usu, v_sp, v_cod, v_msg);
    PERFORM pg_temp.chk('Agregar: Marisol (MAG) sí se agrega', '100|2', v_cod || '|' || pg_temp.q('SELECT COUNT(*) FROM "CAF_Solicitud_Persona" WHERE "ID_Solicitud" = ' || v_sol || ' AND "Eliminado"=''N'''), v_msg);
END $$;

SELECT "N", "Caso", "Esperado", "Obtenido", CASE WHEN "Esperado" = "Obtenido" THEN 'OK' ELSE '*** FALLA ***' END AS "Estado", "Mensaje" FROM "_Prueba" ORDER BY "N";
SELECT 'RESULTADO: ' || COUNT(*) FILTER (WHERE "Esperado" = "Obtenido") || ' de ' || COUNT(*) || ' OK' AS "Resumen" FROM "_Prueba";
ROLLBACK;
