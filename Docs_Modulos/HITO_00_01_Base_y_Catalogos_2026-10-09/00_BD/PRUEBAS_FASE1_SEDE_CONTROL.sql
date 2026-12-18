-- =============================================================================
-- Archivo : PRUEBAS_FASE1_SEDE_CONTROL.sql
-- Versión : V1.0 2026-12-18 (F5a)
-- Qué prueba: modo de control del personal interno por sede (ERP_CAF_SEDE_CONFIG_LISTAR / _GUARDAR), sedes adicionales del trabajador
--   (ERP_CAF_PERSONAL_SEDES_LISTAR / _ASIGNAR / ERP_CAF_FN_PERSONAL_PERTENECE_SEDE) y el origen del registro (columna Origen_Registro).
-- Se ejecuta con psql -v ON_ERROR_STOP=1 -d <base> -f PRUEBAS_FASE1_SEDE_CONTROL.sql (hace ROLLBACK al final). Resultado: «RESULTADO: N de N OK».
-- =============================================================================
SET client_encoding TO 'UTF8';
BEGIN;
SET LOCAL search_path TO "TRIANONSATELITAL_CAF_PRODD";
CREATE TEMP TABLE "_Prueba" ("N" SERIAL, "Caso" VARCHAR(200), "Esperado" VARCHAR(100), "Obtenido" VARCHAR(100), "Mensaje" VARCHAR(250));
CREATE FUNCTION pg_temp.chk(p_caso TEXT, p_esp TEXT, p_obt TEXT, p_msg TEXT DEFAULT NULL) RETURNS VOID LANGUAGE sql AS $$
    INSERT INTO "_Prueba" ("Caso","Esperado","Obtenido","Mensaje") VALUES (p_caso, p_esp, COALESCE(p_obt,'(nulo)'), p_msg); $$;
CREATE FUNCTION pg_temp.q(p_sql TEXT) RETURNS TEXT LANGUAGE plpgsql AS $$ DECLARE r TEXT; BEGIN EXECUTE p_sql INTO r; RETURN r; END $$;

DO $$
DECLARE
    v_cod INT; v_msg VARCHAR(250);
    v_ves BIGINT; v_mag BIGINT; v_per BIGINT; v_nsedes BIGINT; v_otra BIGINT;
BEGIN
    SELECT "ID_Catalogo_Sede" INTO v_ves FROM "CAF_GOVERNANCE"."Catalogo_Sede" WHERE "Codigo" = 'VES';
    SELECT "ID_Catalogo_Sede" INTO v_mag FROM "CAF_GOVERNANCE"."Catalogo_Sede" WHERE "Codigo" = 'MAG';
    SELECT X."ID_Personal" INTO v_per FROM "CAF_Personal_Extension" X WHERE X."ID_Catalogo_Sede" = v_ves ORDER BY 1 LIMIT 1;
    SELECT COUNT(*) INTO v_nsedes FROM "CAF_GOVERNANCE"."Catalogo_Sede" WHERE "Eliminado" = 'N' AND "Activo" = 'Y';

    -- ---------- MODO DE CONTROL POR SEDE
    PERFORM pg_temp.chk('Listar: trae las sedes activas', v_nsedes::TEXT, pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_SEDE_CONFIG_LISTAR"()'));
    PERFORM pg_temp.chk('Listar: VES arranca en modo 1 (solo casos especiales)', '1|Solo casos especiales', pg_temp.q('SELECT "Modo_Control_Personal" || ''|'' || "Modo_Texto" FROM "ERP_CAF_SEDE_CONFIG_LISTAR"() WHERE "ID_Catalogo_Sede" = ' || v_ves));
    CALL "ERP_CAF_SEDE_CONFIG_GUARDAR"(v_ves, '2', 0, v_cod, v_msg);
    PERFORM pg_temp.chk('Guardar: VES pasa a modo 2', '100|2|Registro de todos', v_cod || '|' || pg_temp.q('SELECT "Modo_Control_Personal" || ''|'' || "Modo_Texto" FROM "ERP_CAF_SEDE_CONFIG_LISTAR"() WHERE "ID_Catalogo_Sede" = ' || v_ves), v_msg);
    PERFORM pg_temp.chk('Guardar: no cambia la otra sede', '1', pg_temp.q('SELECT "Modo_Control_Personal" FROM "ERP_CAF_SEDE_CONFIG_LISTAR"() WHERE "ID_Catalogo_Sede" = ' || v_mag));
    CALL "ERP_CAF_SEDE_CONFIG_GUARDAR"(v_ves, '3', 0, v_cod, v_msg);
    PERFORM pg_temp.chk('Guardar: modo 3 (apagado)', '100|Apagado', v_cod || '|' || pg_temp.q('SELECT "Modo_Texto" FROM "ERP_CAF_SEDE_CONFIG_LISTAR"() WHERE "ID_Catalogo_Sede" = ' || v_ves), v_msg);
    CALL "ERP_CAF_SEDE_CONFIG_GUARDAR"(v_ves, '4', 0, v_cod, v_msg);
    PERFORM pg_temp.chk('Guardar: un modo inventado se rechaza', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_SEDE_CONFIG_GUARDAR"(v_ves, NULL, 0, v_cod, v_msg);
    PERFORM pg_temp.chk('Guardar: modo vacío se rechaza', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_SEDE_CONFIG_GUARDAR"(999999, '1', 0, v_cod, v_msg);
    PERFORM pg_temp.chk('Guardar: sede inexistente', '404', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_SEDE_CONFIG_GUARDAR"(v_ves, '1', -1, v_cod, v_msg);
    PERFORM pg_temp.chk('Guardar: usuario no válido', '400', v_cod::TEXT, v_msg);
    PERFORM pg_temp.chk('Guardar: tras los rechazos el modo sigue en 3', '3', pg_temp.q('SELECT "Modo_Control_Personal" FROM "ERP_CAF_SEDE_CONFIG_LISTAR"() WHERE "ID_Catalogo_Sede" = ' || v_ves));
    -- una sede sin fila de configuración cuenta como modo 1 y al guardar se crea la fila
    DELETE FROM "CAF_Sede_Config" WHERE "ID_Catalogo_Sede" = v_mag;
    PERFORM pg_temp.chk('Listar: sede sin fila de configuración = modo 1', '1', pg_temp.q('SELECT "Modo_Control_Personal" FROM "ERP_CAF_SEDE_CONFIG_LISTAR"() WHERE "ID_Catalogo_Sede" = ' || v_mag));
    CALL "ERP_CAF_SEDE_CONFIG_GUARDAR"(v_mag, '2', 0, v_cod, v_msg);
    PERFORM pg_temp.chk('Guardar: crea la fila que faltaba', '100|2', v_cod || '|' || pg_temp.q('SELECT "Modo_Control_Personal" FROM "CAF_Sede_Config" WHERE "ID_Catalogo_Sede" = ' || v_mag), v_msg);

    -- ---------- SEDES DEL TRABAJADOR
    PERFORM pg_temp.chk('Prueba con un trabajador de VES', '1', CASE WHEN v_per IS NOT NULL THEN '1' ELSE '0' END);
    PERFORM pg_temp.chk('Sedes: sin adicionales solo trae la principal', '1|VES|Y', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_PERSONAL_SEDES_LISTAR"(' || v_per || ')') || '|' || pg_temp.q('SELECT "Codigo" FROM "ERP_CAF_PERSONAL_SEDES_LISTAR"(' || v_per || ')') || '|' || pg_temp.q('SELECT "Es_Principal" FROM "ERP_CAF_PERSONAL_SEDES_LISTAR"(' || v_per || ')'));
    PERFORM pg_temp.chk('Pertenece: a su sede principal', 'Y', "ERP_CAF_FN_PERSONAL_PERTENECE_SEDE"(v_per, v_ves));
    PERFORM pg_temp.chk('Pertenece: a otra sede, no', 'N', "ERP_CAF_FN_PERSONAL_PERTENECE_SEDE"(v_per, v_mag));
    CALL "ERP_CAF_PERSONAL_SEDES_ASIGNAR"(v_per, v_mag::TEXT, 0, v_cod, v_msg);
    PERFORM pg_temp.chk('Asignar: Magdalena como sede adicional', '100|2', v_cod || '|' || pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_PERSONAL_SEDES_LISTAR"(' || v_per || ')'), v_msg);
    PERFORM pg_temp.chk('Asignar: la principal sigue primera', 'VES|Y', pg_temp.q('SELECT "Codigo" || ''|'' || "Es_Principal" FROM "ERP_CAF_PERSONAL_SEDES_LISTAR"(' || v_per || ') LIMIT 1'));
    PERFORM pg_temp.chk('Pertenece: ahora también a Magdalena', 'Y', "ERP_CAF_FN_PERSONAL_PERTENECE_SEDE"(v_per, v_mag));
    CALL "ERP_CAF_PERSONAL_SEDES_ASIGNAR"(v_per, v_ves || ', ' || v_mag, 0, v_cod, v_msg);
    PERFORM pg_temp.chk('Asignar: la principal en la lista se ignora y acepta espacios', '100|2', v_cod || '|' || pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_PERSONAL_SEDES_LISTAR"(' || v_per || ')'), v_msg);
    CALL "ERP_CAF_PERSONAL_SEDES_ASIGNAR"(v_per, '', 0, v_cod, v_msg);
    PERFORM pg_temp.chk('Asignar: lista vacía quita las adicionales', '100|1|N', v_cod || '|' || pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_PERSONAL_SEDES_LISTAR"(' || v_per || ')') || '|' || "ERP_CAF_FN_PERSONAL_PERTENECE_SEDE"(v_per, v_mag), v_msg);
    PERFORM pg_temp.chk('Asignar: es borrado lógico (la fila queda marcada)', '1', pg_temp.q('SELECT COUNT(*) FROM "CAF_Personal_Sede_Adicional" WHERE "ID_Personal" = ' || v_per || ' AND "Eliminado" = ''Y'''));
    CALL "ERP_CAF_PERSONAL_SEDES_ASIGNAR"(v_per, v_mag::TEXT, 0, v_cod, v_msg);
    PERFORM pg_temp.chk('Asignar: volver a asignar reactiva sin duplicar', '100|2|1', v_cod || '|' || pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_PERSONAL_SEDES_LISTAR"(' || v_per || ')') || '|' || pg_temp.q('SELECT COUNT(*) FROM "CAF_Personal_Sede_Adicional" WHERE "ID_Personal" = ' || v_per), v_msg);
    CALL "ERP_CAF_PERSONAL_SEDES_ASIGNAR"(v_per, 'a,b', 0, v_cod, v_msg);
    PERFORM pg_temp.chk('Asignar: lista mal escrita', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_PERSONAL_SEDES_ASIGNAR"(v_per, '999999', 0, v_cod, v_msg);
    PERFORM pg_temp.chk('Asignar: sede inexistente', '400', v_cod::TEXT, v_msg);
    PERFORM pg_temp.chk('Asignar: tras los rechazos no cambió nada', '2', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_PERSONAL_SEDES_LISTAR"(' || v_per || ')'));
    CALL "ERP_CAF_PERSONAL_SEDES_ASIGNAR"(999999, v_mag::TEXT, 0, v_cod, v_msg);
    PERFORM pg_temp.chk('Asignar: trabajador inexistente', '404', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_PERSONAL_SEDES_ASIGNAR"(v_per, v_mag::TEXT, -1, v_cod, v_msg);
    PERFORM pg_temp.chk('Asignar: usuario no válido', '400', v_cod::TEXT, v_msg);

    -- ---------- RESUMEN DE SEDES (lista de Personal)
    PERFORM pg_temp.chk('Resumen: con adicional, la principal va primero', 'VES + MAG', pg_temp.q('SELECT "Sedes" FROM "ERP_CAF_PERSONAL_SEDES_RESUMEN"() WHERE "ID_Personal" = ' || v_per));
    CALL "ERP_CAF_PERSONAL_SEDES_ASIGNAR"(v_per, '', 0, v_cod, v_msg);
    PERFORM pg_temp.chk('Resumen: sin adicionales solo la principal', 'VES', pg_temp.q('SELECT "Sedes" FROM "ERP_CAF_PERSONAL_SEDES_RESUMEN"() WHERE "ID_Personal" = ' || v_per));

    -- ---------- ORIGEN DEL REGISTRO
    PERFORM pg_temp.chk('Origen: la columna existe y por defecto es MANUAL', 'MANUAL', pg_temp.q('SELECT REPLACE(SPLIT_PART(column_default, ''::'', 1), '''''''', '''') FROM information_schema.columns WHERE table_schema = ''TRIANONSATELITAL_CAF_PRODD'' AND table_name = ''CAF_Registro_Acceso'' AND column_name = ''Origen_Registro'''));
    PERFORM pg_temp.chk('Origen: no admite nulos', 'NO', pg_temp.q('SELECT is_nullable FROM information_schema.columns WHERE table_schema = ''TRIANONSATELITAL_CAF_PRODD'' AND table_name = ''CAF_Registro_Acceso'' AND column_name = ''Origen_Registro'''));
END $$;

SELECT "N", "Caso", "Esperado", "Obtenido", CASE WHEN "Esperado" = "Obtenido" THEN 'OK' ELSE '*** FALLA ***' END AS "Estado", "Mensaje" FROM "_Prueba" ORDER BY "N";
SELECT 'RESULTADO: ' || COUNT(*) FILTER (WHERE "Esperado" = "Obtenido") || ' de ' || COUNT(*) || ' OK' AS "Resumen" FROM "_Prueba";
ROLLBACK;
