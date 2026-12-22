-- =============================================================================
-- DEMO_SOLICITUDES_2.sql · SOLO PILOTO / PRUEBAS · MANUAL (restaurar_bd.ps1 NO lo ejecuta)
-- Segundo juego de demostración, MÁS GRANDE que DEMO_SOLICITUDES.sql y con equipos, herramientas, guías y firmas:
-- 24 solicitudes (marca [DEMO2]) de los cuatro tipos (visitante externo, contratista por franja, personal interno visitante e ingreso
-- fuera de horario) en todos los estados: pendiente, aprobada, parcial, observada, rechazada, cancelada, vencida, con personas por
-- ingresar, dentro, que salieron (salida normal o definitiva) y que no se presentaron; con ítems conformes, cotejados y firmados.
-- Usa las mismas rutinas que la aplicación. Es independiente del primer seed (no lo necesita), pero sí los scripts 03, 06, 08, 09, 11-16 y las rutinas.
--   psql -U postgres -d <base> -v ON_ERROR_STOP=1 -f DEMO_SOLICITUDES_2.sql
-- Una sola vez por base: si ya hay solicitudes [DEMO2] no hace nada. Todo en una transacción.
-- Para quitar los datos: LIMPIAR_DATOS_PRUEBA.sql (borra TODAS las solicitudes).
-- =============================================================================
SET client_encoding TO 'UTF8';
SET search_path TO "TRIANONSATELITAL_CAF_PRODD", "CAF_GOVERNANCE";

CREATE FUNCTION pg_temp.ok(p_que TEXT, p_cod INT, p_msg TEXT) RETURNS VOID LANGUAGE plpgsql AS $f$
BEGIN IF p_cod NOT IN (100, 207) THEN RAISE EXCEPTION 'DEMO2: falló «%» (código %): %', p_que, p_cod, p_msg; END IF; END $f$;
CREATE FUNCTION pg_temp.sp(p_sol BIGINT, p_ext BIGINT) RETURNS BIGINT LANGUAGE sql AS $f$
    SELECT "ID_Solicitud_Persona" FROM "CAF_Solicitud_Persona" WHERE "ID_Solicitud" = p_sol AND "ID_Persona_Externa" = p_ext $f$;
CREATE FUNCTION pg_temp.paso(p_tipo TEXT) RETURNS BIGINT LANGUAGE sql AS $f$
    SELECT P."ID_Tipo_Acceso_Paso_Aprobacion" FROM "Tipo_Acceso_Paso_Aprobacion" P JOIN "Catalogo_Tipo_Acceso" T ON T."ID_Catalogo_Tipo_Acceso" = P."ID_Catalogo_Tipo_Acceso"
     WHERE T."Codigo" = p_tipo ORDER BY P."Orden" LIMIT 1 $f$;
CREATE FUNCTION pg_temp.tipo(p_cod TEXT) RETURNS BIGINT LANGUAGE sql AS $f$ SELECT "ID_Catalogo_Tipo_Acceso" FROM "Catalogo_Tipo_Acceso" WHERE "Codigo" = p_cod $f$;
CREATE FUNCTION pg_temp.mot(p_cod TEXT) RETURNS BIGINT LANGUAGE sql AS $f$ SELECT "ID_Catalogo_Motivo_Visita" FROM "Catalogo_Motivo_Visita" WHERE "Codigo" = p_cod $f$;
CREATE FUNCTION pg_temp.usu(p_mail TEXT) RETURNS BIGINT LANGUAGE sql AS $f$ SELECT "UsuarioID" FROM "Usuario" WHERE "Email" = p_mail $f$;
CREATE FUNCTION pg_temp.per(p_doc TEXT) RETURNS BIGINT LANGUAGE sql AS $f$ SELECT "ID_Personal" FROM "Personal" WHERE "DNI" = p_doc $f$;
-- ítems de checklist de la etapa, todos conformes (eq / he = 'Y' cuando la persona trae equipos / herramientas)
CREATE FUNCTION pg_temp.items(p BIGINT, etapa TEXT, eq TEXT, he TEXT) RETURNS TEXT LANGUAGE sql AS $f$
    SELECT STRING_AGG(A."ID_Catalogo_Item_Checklist" || ':Y', ',' ORDER BY A."Orden") FROM "ERP_CAF_PORTERIA_ITEMS_APLICABLES"(p, etapa, eq, he) A $f$;
-- firma de ejemplo (garabato PNG)
CREATE FUNCTION pg_temp.firma() RETURNS TEXT LANGUAGE sql AS $f$ SELECT 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAANwAAABGCAAAAACCzKV4AAAB6UlEQVR42u2a4a7DIAiFeQje/1VZsuTmtioIinY2p7+2Vp2fwgHpSF58EeAABzjAAQ5wgAMc4NIu/l7vhGPu09HhbCYdnc5m0dHR/tahOxiu+PQWuAuRuXfHwjVA18B5ZDne1MVm0tEuWa5ULgvOoKNdslw15dF9LRushHPKct2UB/e1eqx2oE2q3GrLxrayn03/ZcpTZfEsOatp7z+UTbcP7j5sf8lZTeq5DF5+NrUDpR47IvZ079v4FoBTOtBUIGO3KjeecemCruBl6ewQnObn7Ttue2JdPVU46/7fWCE4TcY0xfNtnK2PViR0bwBFA1nHMWLmZEi/7lv+PIkionHr7fNC132/RPTleACu6m9OSiQ2K/dWB5NSikWyfhoR2YcwXXAUunZ0mVMvQ4qb06NwsYphgjlZGbKMwvGPmJMV9pPh5Cm4VsImg+X0QLq92JwMMcuD43FzSoGT6hwhM3CcZU2cwRY6LXbinL84sdhX1AqlzMFxljVxBttlKJ6E8xcEs6qmwaxdZuFSJlX6Sk7hUOberJZwW2pieSXfPhxnWJPcKlnbivX2qWDKfxu+wglwkvbC318+3vFWYAVcyqSeZ6sPq3kL/jhb4yT+/ILjTzaAAxzgAAc4wAEOcIADHOAABzjAHQn3AWQTp+8ySFHeAAAAAElFTkSuQmCC' $f$;

-- hora de HOY: si ya pasó, se adelanta a dentro de 15 minutos (así el seed sirve a cualquier hora del día)
CREATE FUNCTION pg_temp.hoy(p_hora TIME) RETURNS TIMESTAMP LANGUAGE sql AS $f$
    SELECT GREATEST(CURRENT_DATE + p_hora, DATE_TRUNC('minute', LOCALTIMESTAMP) + INTERVAL '15 minutes') $f$;

-- solicitud de visitante externo / interno / fuera de horario
CREATE FUNCTION pg_temp.crear(p_tipo TEXT, p_sede BIGINT, p_resp BIGINT, p_cuando TIMESTAMP, p_empresa TEXT, p_motivo TEXT, p_obs TEXT, p_zonas TEXT, p_personas TEXT, p_solicitante BIGINT)
RETURNS BIGINT LANGUAGE plpgsql AS $f$
DECLARE v_s BIGINT; v_cs VARCHAR(20); v_cod INT; v_msg VARCHAR(250);
BEGIN
    CALL "ERP_CAF_SOLICITUD_CREAR"(p_sede, pg_temp.tipo(p_tipo), p_resp, NULL, p_cuando, p_empresa, pg_temp.mot(p_motivo), NULL, p_obs, p_zonas, p_personas,
        NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, p_solicitante, v_s, v_cs, v_cod, v_msg);
    PERFORM pg_temp.ok('crear ' || p_obs, v_cod, v_msg);
    RETURN v_s;
END $f$;
-- solicitud de contratista con franja de días consecutivos (desde p_desde, p_n días, 00:00 a 23:59 para que no dependa de la hora)
CREATE FUNCTION pg_temp.crear_con(p_sede BIGINT, p_resp BIGINT, p_empresa TEXT, p_actividad TEXT, p_obs TEXT, p_zonas TEXT, p_personas TEXT, p_desde DATE, p_n INT, p_solicitante BIGINT)
RETURNS BIGINT LANGUAGE plpgsql AS $f$
DECLARE v_s BIGINT; v_cs VARCHAR(20); v_cod INT; v_msg VARCHAR(250); v_dias TEXT := '';
BEGIN
    FOR k IN 0..p_n - 1 LOOP v_dias := v_dias || CASE WHEN k > 0 THEN ',' ELSE '' END || TO_CHAR(p_desde + k, 'YYYY-MM-DD'); END LOOP;
    CALL "ERP_CAF_SOLICITUD_CREAR_CONTRATISTA"(p_sede, p_resp, NULL, p_empresa, p_actividad, p_obs, p_zonas, p_personas, NULL, NULL, 'N', NULL,
        'Zona de trabajo', 'Contacto de la empresa', '999 111 222', 'contacto@empresa.test', v_dias, '00:00', '23:59', p_solicitante, v_s, v_cs, v_cod, v_msg);
    PERFORM pg_temp.ok('crear contratista ' || p_obs, v_cod, v_msg);
    RETURN v_s;
END $f$;
CREATE FUNCTION pg_temp.decidir(p_sol BIGINT, p_paso BIGINT, p_estado TEXT, p_motivo TEXT, p_personas TEXT, p_coord BIGINT) RETURNS VOID LANGUAGE plpgsql AS $f$
DECLARE v_cant BIGINT; v_cod INT; v_msg VARCHAR(250);
BEGIN
    CALL "ERP_CAF_SOLICITUD_DECIDIR"(p_sol, p_paso, p_estado, p_motivo, p_personas, p_coord, v_cant, v_cod, v_msg);
    PERFORM pg_temp.ok('decidir ' || p_estado, v_cod, v_msg);
END $f$;
-- «id1,id2» de personas de solicitud a partir de personas externas
CREATE FUNCTION pg_temp.sps(p_sol BIGINT, p_ext BIGINT[]) RETURNS TEXT LANGUAGE sql AS $f$
    SELECT STRING_AGG(pg_temp.sp(p_sol, x)::TEXT, ',') FROM UNNEST(p_ext) x $f$;

-- declara un equipo o una herramienta (lo hace el solicitante o Vigilancia)
CREATE FUNCTION pg_temp.item(p_p BIGINT, p_clase TEXT, p_nombre TEXT, p_marca TEXT, p_modelo TEXT, p_serie TEXT, p_cant INT, p_usuario BIGINT) RETURNS VOID LANGUAGE plpgsql AS $f$
DECLARE v_id BIGINT; v_cod INT; v_msg VARCHAR(250);
BEGIN
    CALL "ERP_CAF_ITEM_DECLARAR"(p_p, p_clase, p_nombre, p_marca, p_modelo, p_serie, p_cant, NULL, NULL, NULL, p_usuario, v_id, v_cod, v_msg);
    PERFORM pg_temp.ok('ítem ' || p_nombre, v_cod, v_msg);
END $f$;
CREATE FUNCTION pg_temp.guia(p_p BIGINT, p_tipo TEXT, p_num TEXT, p_usuario BIGINT) RETURNS VOID LANGUAGE plpgsql AS $f$
DECLARE v_cod INT; v_msg VARCHAR(250);
BEGIN
    CALL "ERP_CAF_ITEM_GUIA_GUARDAR"(p_p, p_tipo, p_num, p_usuario, v_cod, v_msg);
    PERFORM pg_temp.ok('guía', v_cod, v_msg);
END $f$;
-- ingreso con ítems: conformidad de cada ítem, firma y registro del ingreso (p_hecho NULL = ahora)
CREATE FUNCTION pg_temp.ingreso(p_p BIGINT, p_vig BIGINT, p_hecho TIMESTAMP) RETURNS VOID LANGUAGE plpgsql AS $f$
DECLARE v_cod INT; v_msg VARCHAR(250); v_reg BIGINT; v_des BIGINT; v_res VARCHAR(30); r RECORD; v_eq TEXT := 'N'; v_he TEXT := 'N';
BEGIN
    FOR r IN SELECT "ID_Persona_Item", "Clase" FROM "CAF_Persona_Item" WHERE "ID_Solicitud_Persona" = p_p AND "Eliminado" = 'N' ORDER BY 1 LOOP
        CALL "ERP_CAF_ITEM_CONFORMIDAD"(p_p, r."ID_Persona_Item", p_vig, v_cod, v_msg); PERFORM pg_temp.ok('conformidad', v_cod, v_msg);
        IF r."Clase" = 'EQUIPO' THEN v_eq := 'Y'; ELSE v_he := 'Y'; END IF;
    END LOOP;
    IF v_eq = 'Y' OR v_he = 'Y' THEN
        CALL "ERP_CAF_ITEM_FIRMAR"(p_p, 'INGRESO', pg_temp.firma(), p_vig, v_cod, v_msg); PERFORM pg_temp.ok('firma ingreso', v_cod, v_msg);
    END IF;
    CALL "ERP_CAF_PORTERIA_INGRESO_REGISTRAR"(p_p, pg_temp.items(p_p, 'INGRESO', v_eq, v_he), v_eq, v_he,
        CASE WHEN p_hecho IS NULL THEN NULL ELSE 'Registro posterior (demo).' END, NULL, NULL, NULL, NULL, NULL, p_hecho, p_vig, v_reg, v_des, v_res, v_cod, v_msg);
    PERFORM pg_temp.ok('ingreso', v_cod, v_msg);
END $f$;
-- salida con cotejo de cada ítem (presentado), firma y registro; p_def = salida definitiva
CREATE FUNCTION pg_temp.salida(p_p BIGINT, p_vig BIGINT, p_hecho TIMESTAMP, p_def BOOLEAN) RETURNS VOID LANGUAGE plpgsql AS $f$
DECLARE v_cod INT; v_msg VARCHAR(250); v_reg BIGINT; v_des BIGINT; v_res VARCHAR(30); r RECORD; v_eq TEXT := 'N'; v_he TEXT := 'N';
BEGIN
    FOR r IN SELECT "ID_Persona_Item", "Clase" FROM "CAF_Persona_Item" WHERE "ID_Solicitud_Persona" = p_p AND "Eliminado" = 'N' ORDER BY 1 LOOP
        CALL "ERP_CAF_ITEM_COTEJAR"(p_p, r."ID_Persona_Item", 'Y', p_vig, v_cod, v_msg); PERFORM pg_temp.ok('cotejo', v_cod, v_msg);
        IF r."Clase" = 'EQUIPO' THEN v_eq := 'Y'; ELSE v_he := 'Y'; END IF;
    END LOOP;
    IF v_eq = 'Y' OR v_he = 'Y' THEN
        CALL "ERP_CAF_ITEM_FIRMAR"(p_p, 'SALIDA', pg_temp.firma(), p_vig, v_cod, v_msg); PERFORM pg_temp.ok('firma salida', v_cod, v_msg);
    END IF;
    CALL "ERP_CAF_PORTERIA_SALIDA_REGISTRAR"(p_p, pg_temp.items(p_p, 'SALIDA', v_eq, v_he),
        CASE WHEN p_hecho IS NULL THEN NULL ELSE 'Registro posterior (demo).' END, NULL, NULL, NULL, NULL, NULL, p_hecho, p_vig, v_reg, v_des, v_res, v_cod, v_msg);
    PERFORM pg_temp.ok('salida', v_cod, v_msg);
    IF p_def THEN
        CALL "ERP_CAF_PORTERIA_SALIDA_DEFINITIVA"(p_p, p_vig, v_cod, v_msg); PERFORM pg_temp.ok('salida definitiva', v_cod, v_msg);
    END IF;
END $f$;

DO $$
DECLARE
    v_cod INT; v_msg VARCHAR(250); v_cant BIGINT; v_n INT; v_x BIGINT; v_s BIGINT; v_p BIGINT; v_hoy DATE := CURRENT_DATE;
    v_ves BIGINT; v_dni BIGINT; v_zadm BIGINT; v_zpt BIGINT; v_zdep BIGINT; v_zlab BIGINT;
    v_sol1 BIGINT; v_sol2 BIGINT; v_sol3 BIGINT; v_coo BIGINT; v_vig BIGINT; v_r1 BIGINT; v_r2 BIGINT;
    v_p_ext BIGINT; v_p_con BIGINT; v_p_int BIGINT; v_p_fh BIGINT;
    v_e BIGINT[] := ARRAY[]::BIGINT[]; v_i BIGINT[] := ARRAY[]::BIGINT[]; v_rol_fh BIGINT; v_rol_hc BIGINT;
    v_nom TEXT[] := ARRAY['ADRIAN','BEATRIZ','CESAR','DANIELA','ERICK','FIORELLA','GONZALO','HELENA','IGOR','JIMENA','KEVIN','LORENA','MANUEL','NATALY','OMAR','PAOLA','RICARDO','SILVANA','TEODORO','URSULA','VALERIO','WENDY','XIMENA','YAIR','ZOILA','ALDO','BRENDA','CRISTIAN','DAYANA','EDGAR','FABIOLA','GIANCARLO','HILDA','ISMAEL','JULIA','KARLA','LEONARDO','MIRIAM','NELSON','OLGA'];
    v_ape TEXT[] := ARRAY['ABANTO','BALCAZAR','CABRERA','DELGADO','ESPINOZA','FARFAN','GALVEZ','HIDALGO','IBARRA','JARA','LEON','MALDONADO','NAVARRO','OBANDO','PALOMINO','QUIROZ','REYES','SANCHEZ','TAPIA','URBINA','VALDIVIA','YUPANQUI','ZEGARRA','AGUILAR','BENAVIDES','CARBAJAL','DAVILA','ESCOBAR','FUENTES','GAMARRA','HERRERA','INGA','JIMENEZ','LAZARO','MONTOYA','NUNEZ','OLIVERA','PORTILLA','RAMIREZ','SOTO'];
BEGIN
    IF EXISTS (SELECT 1 FROM "CAF_Solicitud" WHERE "Observaciones" LIKE '[DEMO2]%') THEN
        RAISE NOTICE 'DEMO2: ya existen solicitudes [DEMO2]; no se hace nada.'; RETURN;
    END IF;
    SELECT "ID_Catalogo_Sede" INTO v_ves FROM "Catalogo_Sede" WHERE "Codigo" = 'VES';
    SELECT "ID_Tipo_Documento" INTO v_dni FROM "Catalogo_Tipo_Documento" WHERE "Codigo" = '01';
    SELECT "ID_Catalogo_Zona_Acceso" INTO v_zadm FROM "Catalogo_Zona_Acceso" WHERE "Codigo" = 'OFICINAS_ADM' AND "ID_Catalogo_Sede" = v_ves;
    SELECT "ID_Catalogo_Zona_Acceso" INTO v_zpt  FROM "Catalogo_Zona_Acceso" WHERE "Codigo" = 'PRODUCTO_TERMINADO' AND "ID_Catalogo_Sede" = v_ves;
    SELECT MIN("ID_Catalogo_Zona_Acceso") INTO v_zlab FROM "Catalogo_Zona_Acceso" WHERE "ID_Catalogo_Sede" = v_ves AND "Eliminado" = 'N' AND "Activo" = 'Y' AND "ID_Catalogo_Zona_Acceso" NOT IN (v_zadm, COALESCE(v_zpt, 0));
    v_zdep := COALESCE(v_zlab, v_zadm);
    v_sol1 := pg_temp.usu('solicitante1.demo@trianon.test'); v_sol2 := pg_temp.usu('solicitante2.demo@trianon.test'); v_sol3 := pg_temp.usu('solicitante3.demo@trianon.test');
    v_coo := pg_temp.usu('coordinador.demo@trianon.test'); v_vig := pg_temp.usu('vigilante1.demo@trianon.test');
    v_r1 := pg_temp.per('90000112'); v_r2 := pg_temp.per('90000111');
    IF v_ves IS NULL OR v_sol1 IS NULL OR v_sol2 IS NULL OR v_sol3 IS NULL OR v_coo IS NULL OR v_vig IS NULL OR v_r1 IS NULL OR v_r2 IS NULL OR v_zadm IS NULL THEN
        RAISE EXCEPTION 'DEMO2: faltan datos base (usuarios demo del script 03, personal demo del 06, sede VES o zonas).';
    END IF;
    v_p_ext := pg_temp.paso('VISITA_EXTERNA'); v_p_con := pg_temp.paso('CONTRATISTA'); v_p_int := pg_temp.paso('INTERNO_VISITANTE'); v_p_fh := pg_temp.paso('INGRESO_FUERA_HORARIO');
    IF v_p_fh IS NULL THEN RAISE EXCEPTION 'DEMO2: falta el tipo «Ingreso fuera de horario» (script 08).'; END IF;

    SELECT "ID_Rol" INTO v_rol_fh FROM "CAF_Rol" WHERE "Codigo" = 'ROL_CAF_SOLICITUD_FUERA_HORARIO';
    INSERT INTO "CAF_Usuario_Rol" ("UsuarioID","ID_Rol","ID_Catalogo_Sede","UsuarioID_Create")
    SELECT v_sol2, v_rol_fh, v_ves, 0 WHERE NOT EXISTS (SELECT 1 FROM "CAF_Usuario_Rol" WHERE "UsuarioID" = v_sol2 AND "ID_Rol" = v_rol_fh AND "ID_Catalogo_Sede" = v_ves);

    -- 40 personas externas ficticias (documentos 72001001 a 72001040)
    FOR k IN 1..40 LOOP
        CALL "ERP_CAF_PERSONA_EXTERNA_CREAR"(v_dni, '7200' || LPAD((1000 + k)::TEXT, 4, '0'), v_ape[k], v_ape[1 + (k * 11) % 40], v_nom[k], 0, v_x, v_cod, v_msg);
        PERFORM pg_temp.ok('persona externa ' || k, v_cod, v_msg); v_e := v_e || v_x;
    END LOOP;
    -- trabajadores internos como personas de solicitud: v_i[1..3] visitantes internos (MAG a VES), v_i[4..6] fuera de horario
    FOREACH v_p IN ARRAY ARRAY[pg_temp.per('90000101'), pg_temp.per('90000102'), pg_temp.per('90000103')] LOOP
        CALL "ERP_CAF_VISITANTE_INTERNO_REGISTRAR"(v_p, v_ves, v_sol2, v_x, v_cod, v_msg); PERFORM pg_temp.ok('visitante interno', v_cod, v_msg); v_i := v_i || v_x;
    END LOOP;
    FOREACH v_p IN ARRAY ARRAY[pg_temp.per('90000111'), pg_temp.per('90000112'), pg_temp.per('90000104')] LOOP
        CALL "ERP_CAF_FUERA_HORARIO_REGISTRAR"(v_p, v_ves, v_sol2, v_x, v_cod, v_msg); PERFORM pg_temp.ok('trabajador fuera de horario', v_cod, v_msg); v_i := v_i || v_x;
    END LOOP;

    -- =========================================================== VISITANTE EXTERNO
    -- N01 · HOY · 3 personas · APROBADA · 2 dentro con equipos y herramientas (guía electrónica), 1 por ingresar
    v_s := pg_temp.crear('VISITA_EXTERNA', v_ves, v_r1, pg_temp.hoy(TIME '08:00'), 'REDES Y SISTEMAS DEL PERU S.A.C.', 'VISITA_TECNICA', '[DEMO2] N01 aprobada hoy: 2 dentro con equipos y herramientas, 1 por ingresar.', v_zadm::TEXT, v_e[1] || ',' || v_e[2] || ',' || v_e[3], v_sol1);
    PERFORM pg_temp.item(pg_temp.sp(v_s, v_e[1]), 'EQUIPO', 'LAPTOP', 'DELL', 'LATITUDE 5420', 'DL5420' || '-8841', 1, v_sol1);
    PERFORM pg_temp.item(pg_temp.sp(v_s, v_e[1]), 'EQUIPO', 'ANALIZADOR DE REDES', 'FLUKE', 'DSX-5000', 'FK-2297710', 1, v_sol1);
    PERFORM pg_temp.item(pg_temp.sp(v_s, v_e[2]), 'HERRAMIENTA', 'JUEGO DE DESTORNILLADORES', NULL, NULL, NULL, 5, v_sol1);
    PERFORM pg_temp.item(pg_temp.sp(v_s, v_e[2]), 'HERRAMIENTA', 'CABLE UTP CAT6 (ROLLO)', NULL, NULL, NULL, 2, v_sol1);
    PERFORM pg_temp.guia(pg_temp.sp(v_s, v_e[2]), 'REMISION', 'T001-004512, T001-004513', v_sol1);
    PERFORM pg_temp.decidir(v_s, v_p_ext, 'APROBADA', NULL, pg_temp.sps(v_s, ARRAY[v_e[1], v_e[2], v_e[3]]), v_coo);
    PERFORM pg_temp.ingreso(pg_temp.sp(v_s, v_e[1]), v_vig, NULL);
    PERFORM pg_temp.ingreso(pg_temp.sp(v_s, v_e[2]), v_vig, NULL);
    -- N02 · HOY · 2 personas · APROBADA · ya salieron, con equipos cotejados y firmados (salen en los formatos del día)
    v_s := pg_temp.crear('VISITA_EXTERNA', v_ves, v_r2, pg_temp.hoy(TIME '07:30'), 'AUDIOVISUAL ANDINA E.I.R.L.', 'PRESENTACION_COMERCIAL', '[DEMO2] N02 aprobada hoy: 2 personas ya salieron con equipos.', v_zadm::TEXT, v_e[4] || ',' || v_e[5], v_sol2);
    PERFORM pg_temp.item(pg_temp.sp(v_s, v_e[4]), 'EQUIPO', 'PROYECTOR', 'EPSON', 'POWERLITE X49', 'EP-X49-30918', 1, v_sol2);
    PERFORM pg_temp.item(pg_temp.sp(v_s, v_e[4]), 'EQUIPO', 'LAPTOP', 'LENOVO', 'THINKPAD T14', 'LN-T14-5521', 1, v_sol2);
    PERFORM pg_temp.item(pg_temp.sp(v_s, v_e[5]), 'EQUIPO', 'TABLET', 'SAMSUNG', 'GALAXY TAB A8', 'SM-A8-77120', 1, v_sol2);
    PERFORM pg_temp.decidir(v_s, v_p_ext, 'APROBADA', NULL, pg_temp.sps(v_s, ARRAY[v_e[4], v_e[5]]), v_coo);
    FOREACH v_p IN ARRAY ARRAY[pg_temp.sp(v_s, v_e[4]), pg_temp.sp(v_s, v_e[5])] LOOP
        PERFORM pg_temp.ingreso(v_p, v_vig, NULL); PERFORM pg_temp.salida(v_p, v_vig, NULL, FALSE);
    END LOOP;
    -- N03 · HOY 14:00 · 4 personas · PENDIENTE
    v_s := pg_temp.crear('VISITA_EXTERNA', v_ves, v_r1, pg_temp.hoy(TIME '14:00'), 'LOGISTICA INTEGRAL DEL CENTRO S.A.', 'REUNION_COORDINACION', '[DEMO2] N03 pendiente: 4 personas, hoy.', v_zadm::TEXT, v_e[6] || ',' || v_e[7] || ',' || v_e[8] || ',' || v_e[9], v_sol3);
    -- N04 · MAÑANA · 2 personas · APROBADA · equipos declarados (por ingresar)
    v_s := pg_temp.crear('VISITA_EXTERNA', v_ves, v_r2, v_hoy + 1 + TIME '09:00', 'CALIBRACIONES Y MEDICIONES S.A.C.', 'AUDITORIA_INSPECCION', '[DEMO2] N04 aprobada para mañana: equipos declarados.', v_zadm::TEXT || ',' || v_zpt::TEXT, v_e[10] || ',' || v_e[11], v_sol1);
    PERFORM pg_temp.item(pg_temp.sp(v_s, v_e[10]), 'EQUIPO', 'MULTIMETRO', 'FLUKE', '87V', 'FK-87V-440192', 1, v_sol1);
    PERFORM pg_temp.item(pg_temp.sp(v_s, v_e[11]), 'EQUIPO', 'CAMARA TERMOGRAFICA', 'FLIR', 'E6', 'FL-E6-120877', 1, v_sol1);
    PERFORM pg_temp.decidir(v_s, v_p_ext, 'APROBADA', NULL, pg_temp.sps(v_s, ARRAY[v_e[10], v_e[11]]), v_coo);
    -- N05 · +1 día · 1 persona · OBSERVADA
    v_s := pg_temp.crear('VISITA_EXTERNA', v_ves, v_r1, v_hoy + 1 + TIME '11:00', 'SEGURIDAD PATRIMONIAL DEL SUR S.A.C.', 'AUDITORIA_INSPECCION', '[DEMO2] N05 observada: falta el motivo detallado.', v_zadm::TEXT, v_e[12]::TEXT, v_sol2);
    PERFORM pg_temp.decidir(v_s, v_p_ext, 'OBSERVADA', 'Detalle el motivo de la inspección y el área a visitar.', pg_temp.sp(v_s, v_e[12])::TEXT, v_coo);
    -- N06 · +4 días · 3 personas · RECHAZADA
    v_s := pg_temp.crear('VISITA_EXTERNA', v_ves, v_r2, v_hoy + 4 + TIME '10:00', 'PROMOCIONES Y EVENTOS DEL NORTE S.A.', 'PRESENTACION_COMERCIAL', '[DEMO2] N06 rechazada.', v_zadm::TEXT, v_e[13] || ',' || v_e[14] || ',' || v_e[15], v_sol3);
    PERFORM pg_temp.decidir(v_s, v_p_ext, 'RECHAZADA', 'La fecha coincide con el inventario general.', pg_temp.sps(v_s, ARRAY[v_e[13], v_e[14], v_e[15]]), v_coo);
    -- N07 · +2 días · 4 personas · APROBADA PARCIAL (2 aprobadas, 1 observada, 1 rechazada)
    v_s := pg_temp.crear('VISITA_EXTERNA', v_ves, v_r1, v_hoy + 2 + TIME '09:30', 'INGENIERIA Y CONTROL S.A.C.', 'VISITA_TECNICA', '[DEMO2] N07 aprobada parcial: 4 personas.', v_zadm::TEXT, v_e[16] || ',' || v_e[17] || ',' || v_e[18] || ',' || v_e[19], v_sol1);
    PERFORM pg_temp.decidir(v_s, v_p_ext, 'OBSERVADA', 'Falta adjuntar el documento de identidad legible.', pg_temp.sp(v_s, v_e[18])::TEXT, v_coo);
    PERFORM pg_temp.decidir(v_s, v_p_ext, 'RECHAZADA', 'Persona con restricción de acceso.', pg_temp.sp(v_s, v_e[19])::TEXT, v_coo);
    PERFORM pg_temp.decidir(v_s, v_p_ext, 'APROBADA', NULL, pg_temp.sps(v_s, ARRAY[v_e[16], v_e[17]]), v_coo);
    -- N08 · AYER · 2 personas · APROBADA · entraron y salieron con herramientas y guía manual (registro posterior)
    v_s := pg_temp.crear('VISITA_EXTERNA', v_ves, v_r2, v_hoy + 1 + TIME '10:00', 'MANTENIMIENTO Y SOLDADURA INDUSTRIAL S.A.C.', 'VISITA_TECNICA', '[DEMO2] N08 visita de ayer: 2 entraron y salieron con herramientas.', v_zadm::TEXT || ',' || v_zpt::TEXT, v_e[20] || ',' || v_e[21], v_sol3);
    PERFORM pg_temp.item(pg_temp.sp(v_s, v_e[20]), 'HERRAMIENTA', 'AMOLADORA', NULL, NULL, NULL, 1, v_sol3);
    PERFORM pg_temp.item(pg_temp.sp(v_s, v_e[20]), 'HERRAMIENTA', 'TALADRO PERCUTOR', NULL, NULL, NULL, 1, v_sol3);
    PERFORM pg_temp.item(pg_temp.sp(v_s, v_e[21]), 'HERRAMIENTA', 'ESCALERA TIJERA', NULL, NULL, NULL, 1, v_sol3);
    PERFORM pg_temp.guia(pg_temp.sp(v_s, v_e[20]), 'MANUAL', NULL, v_sol3);
    PERFORM pg_temp.decidir(v_s, v_p_ext, 'APROBADA', NULL, pg_temp.sps(v_s, ARRAY[v_e[20], v_e[21]]), v_coo);
    UPDATE "CAF_Solicitud" SET "Fecha_Hora_Prevista" = CAST(v_hoy - 1 AS TIMESTAMP) + INTERVAL '10 hours' WHERE "ID_Solicitud" = v_s;
    FOREACH v_p IN ARRAY ARRAY[pg_temp.sp(v_s, v_e[20]), pg_temp.sp(v_s, v_e[21])] LOOP
        PERFORM pg_temp.ingreso(v_p, v_vig, CAST(v_hoy - 1 AS TIMESTAMP) + INTERVAL '10 hours 5 minutes');
        PERFORM pg_temp.salida(v_p, v_vig, CAST(v_hoy - 1 AS TIMESTAMP) + INTERVAL '14 hours', FALSE);
    END LOOP;
    -- N09 · AYER · 2 personas · APROBADA · no se presentaron (se marcan al final)
    v_s := pg_temp.crear('VISITA_EXTERNA', v_ves, v_r1, v_hoy + 1 + TIME '09:00', 'TEXTILES DEL VALLE S.A.', 'PRESENTACION_COMERCIAL', '[DEMO2] N09 visita de ayer: nadie se presentó.', v_zadm::TEXT, v_e[22] || ',' || v_e[23], v_sol2);
    PERFORM pg_temp.decidir(v_s, v_p_ext, 'APROBADA', NULL, pg_temp.sps(v_s, ARRAY[v_e[22], v_e[23]]), v_coo);
    UPDATE "CAF_Solicitud" SET "Fecha_Hora_Prevista" = CAST(v_hoy - 1 AS TIMESTAMP) + INTERVAL '9 hours' WHERE "ID_Solicitud" = v_s;
    -- N10 · pasada sin decisión · VENCIDA
    v_s := pg_temp.crear('VISITA_EXTERNA', v_ves, v_r2, v_hoy + 1 + TIME '12:00', 'COMERCIAL ORIENTE S.R.L.', 'REUNION_COORDINACION', '[DEMO2] N10 vencida: nadie decidió a tiempo.', v_zadm::TEXT, v_e[24]::TEXT, v_sol3);
    UPDATE "CAF_Solicitud" SET "Fecha_Hora_Prevista" = CAST(v_hoy - 4 AS TIMESTAMP) + INTERVAL '12 hours' WHERE "ID_Solicitud" = v_s;
    -- N11 · PENDIENTE y luego CANCELADA por el solicitante
    v_s := pg_temp.crear('VISITA_EXTERNA', v_ves, v_r1, v_hoy + 3 + TIME '16:00', 'CONSULTORIA ESTRATEGICA LIMA S.A.C.', 'REUNION_COORDINACION', '[DEMO2] N11 cancelada antes de aprobar.', v_zadm::TEXT, v_e[25]::TEXT, v_sol3);
    CALL "ERP_CAF_SOLICITUD_CANCELAR"(v_s, 'La reunión se canceló.', v_sol3, v_cod, v_msg); PERFORM pg_temp.ok('N11 cancelar', v_cod, v_msg);

    -- =========================================================== CONTRATISTA (franja de días)
    -- C01 · franja HOY y 2 días más · 3 personas · APROBADA · uno dentro, otro salió y puede reingresar, otro con salida definitiva
    v_s := pg_temp.crear_con(v_ves, v_r1, 'ELECTRICIDAD Y AUTOMATIZACION S.A.C.', 'Cableado y tableros de la línea 2', '[DEMO2] C01 contratista aprobada: franja de 3 días desde hoy, 3 personas.', v_zdep::TEXT, v_e[26] || ',' || v_e[27] || ',' || v_e[28], v_hoy, 3, v_sol2);
    PERFORM pg_temp.item(pg_temp.sp(v_s, v_e[26]), 'EQUIPO', 'LAPTOP', 'HP', 'PROBOOK 450', 'HP-450-99120', 1, v_sol2);
    PERFORM pg_temp.item(pg_temp.sp(v_s, v_e[26]), 'HERRAMIENTA', 'CAUTIN', NULL, NULL, NULL, 2, v_sol2);
    PERFORM pg_temp.item(pg_temp.sp(v_s, v_e[27]), 'HERRAMIENTA', 'ALICATE UNIVERSAL', NULL, NULL, NULL, 3, v_sol2);
    PERFORM pg_temp.item(pg_temp.sp(v_s, v_e[27]), 'HERRAMIENTA', 'CABLE ELECTRICO 10 AWG (ROLLO)', NULL, NULL, NULL, 4, v_sol2);
    PERFORM pg_temp.guia(pg_temp.sp(v_s, v_e[27]), 'REMISION', 'T002-000871', v_sol2);
    PERFORM pg_temp.item(pg_temp.sp(v_s, v_e[28]), 'HERRAMIENTA', 'TALADRO INALAMBRICO', NULL, NULL, NULL, 1, v_sol2);
    PERFORM pg_temp.decidir(v_s, v_p_con, 'APROBADA', NULL, pg_temp.sps(v_s, ARRAY[v_e[26], v_e[27], v_e[28]]), v_coo);
    PERFORM pg_temp.ingreso(pg_temp.sp(v_s, v_e[26]), v_vig, NULL);                                   -- dentro
    PERFORM pg_temp.ingreso(pg_temp.sp(v_s, v_e[27]), v_vig, NULL); PERFORM pg_temp.salida(pg_temp.sp(v_s, v_e[27]), v_vig, NULL, FALSE);   -- salió, puede reingresar
    PERFORM pg_temp.ingreso(pg_temp.sp(v_s, v_e[28]), v_vig, NULL); PERFORM pg_temp.salida(pg_temp.sp(v_s, v_e[28]), v_vig, NULL, TRUE);    -- salida definitiva de hoy
    -- C02 · franja hoy y mañana · 2 personas · OBSERVADA
    v_s := pg_temp.crear_con(v_ves, v_r2, 'CLIMATIZACION INDUSTRIAL DEL PERU S.A.C.', 'Mantenimiento de equipos de aire acondicionado', '[DEMO2] C02 contratista observada: falta el SCTR vigente.', v_zadm::TEXT, v_e[29] || ',' || v_e[30], v_hoy, 2, v_sol1);
    PERFORM pg_temp.decidir(v_s, v_p_con, 'OBSERVADA', 'Adjunte el SCTR vigente de ambos trabajadores.', pg_temp.sps(v_s, ARRAY[v_e[29], v_e[30]]), v_coo);
    -- C03 · franja desde +2 durante 4 días · 4 personas · PENDIENTE
    v_s := pg_temp.crear_con(v_ves, v_r1, 'CONSTRUCCIONES Y MONTAJES METALICOS S.A.C.', 'Montaje de estructura metálica del almacén', '[DEMO2] C03 contratista pendiente: 4 días desde pasado mañana.', v_zdep::TEXT, v_e[31] || ',' || v_e[32] || ',' || v_e[33] || ',' || v_e[34], v_hoy + 2, 4, v_sol3);
    -- C04 · franja desde +1 durante 2 días · 2 personas · APROBADA con herramientas declaradas
    v_s := pg_temp.crear_con(v_ves, v_r2, 'JARDINES Y AREAS VERDES DEL SUR E.I.R.L.', 'Poda y mantenimiento de jardines', '[DEMO2] C04 contratista aprobada: empieza mañana, herramientas declaradas.', v_zdep::TEXT, v_e[35] || ',' || v_e[36], v_hoy + 1, 2, v_sol3);
    PERFORM pg_temp.item(pg_temp.sp(v_s, v_e[35]), 'HERRAMIENTA', 'CORTADORA DE CESPED', NULL, NULL, NULL, 1, v_sol3);
    PERFORM pg_temp.item(pg_temp.sp(v_s, v_e[35]), 'HERRAMIENTA', 'TIJERA DE PODAR', NULL, NULL, NULL, 4, v_sol3);
    PERFORM pg_temp.item(pg_temp.sp(v_s, v_e[36]), 'HERRAMIENTA', 'MANGUERA 25 M', NULL, NULL, NULL, 2, v_sol3);
    PERFORM pg_temp.guia(pg_temp.sp(v_s, v_e[35]), 'REMISION', 'F001-002210', v_sol3);
    PERFORM pg_temp.decidir(v_s, v_p_con, 'APROBADA', NULL, pg_temp.sps(v_s, ARRAY[v_e[35], v_e[36]]), v_coo);
    -- C05 · franja hoy · 1 persona · RECHAZADA
    v_s := pg_temp.crear_con(v_ves, v_r1, 'LIMPIEZA Y SERVICIOS GENERALES OMEGA S.A.C.', 'Limpieza profunda de oficinas', '[DEMO2] C05 contratista rechazada.', v_zadm::TEXT, v_e[37]::TEXT, v_hoy, 1, v_sol1);
    PERFORM pg_temp.decidir(v_s, v_p_con, 'RECHAZADA', 'Ya hay otra empresa de limpieza asignada ese día.', pg_temp.sp(v_s, v_e[37])::TEXT, v_coo);

    -- =========================================================== PERSONAL INTERNO VISITANTE
    -- I01 · +1 día · 3 personas de MAG · APROBADA · con laptop declarada
    v_s := pg_temp.crear('INTERNO_VISITANTE', v_ves, v_r1, v_hoy + 1 + TIME '08:30', 'TRIANON ENERGO', 'REUNION_COORDINACION', '[DEMO2] I01 interno visitante aprobada para mañana: 3 personas con equipos.', v_zadm::TEXT, v_i[1] || ',' || v_i[2] || ',' || v_i[3], v_sol2);
    PERFORM pg_temp.item(pg_temp.sp(v_s, v_i[1]), 'EQUIPO', 'LAPTOP', 'LENOVO', 'THINKPAD E14', 'LN-E14-60031', 1, v_sol2);
    PERFORM pg_temp.item(pg_temp.sp(v_s, v_i[3]), 'EQUIPO', 'LAPTOP', 'HP', 'ELITEBOOK 840', 'HP-840-51120', 1, v_sol2);
    PERFORM pg_temp.decidir(v_s, v_p_int, 'APROBADA', NULL, pg_temp.sps(v_s, ARRAY[v_i[1], v_i[2], v_i[3]]), v_coo);
    -- I02 · +3 días · 2 personas · OBSERVADA
    v_s := pg_temp.crear('INTERNO_VISITANTE', v_ves, v_r2, v_hoy + 3 + TIME '10:00', 'TRIANON ENERGO', 'VISITA_TECNICA', '[DEMO2] I02 interno visitante observada.', v_zadm::TEXT, v_i[1] || ',' || v_i[2], v_sol2);
    PERFORM pg_temp.decidir(v_s, v_p_int, 'OBSERVADA', 'Indique la persona de la sede que los recibirá.', pg_temp.sps(v_s, ARRAY[v_i[1], v_i[2]]), v_coo);
    -- I03 · +5 días · 1 persona · PENDIENTE
    v_s := pg_temp.crear('INTERNO_VISITANTE', v_ves, v_r1, v_hoy + 5 + TIME '15:00', 'TRIANON ENERGO', 'REUNION_COORDINACION', '[DEMO2] I03 interno visitante pendiente.', v_zadm::TEXT, v_i[3]::TEXT, v_sol2);
    -- I04 · +6 días · 2 personas · RECHAZADA
    v_s := pg_temp.crear('INTERNO_VISITANTE', v_ves, v_r2, v_hoy + 6 + TIME '09:00', 'TRIANON ENERGO', 'VISITA_TECNICA', '[DEMO2] I04 interno visitante rechazada.', v_zadm::TEXT || ',' || v_zpt::TEXT, v_i[2] || ',' || v_i[3], v_sol2);
    PERFORM pg_temp.decidir(v_s, v_p_int, 'RECHAZADA', 'El área no recibe visitas esa semana.', pg_temp.sps(v_s, ARRAY[v_i[2], v_i[3]]), v_coo);

    -- =========================================================== INGRESO FUERA DE HORARIO
    -- F01 · HOY 20:00 · 2 trabajadores · PENDIENTE
    v_s := pg_temp.crear('INGRESO_FUERA_HORARIO', v_ves, v_r1, pg_temp.hoy(TIME '20:00'), 'TRIANON ENERGO', 'VISITA_TECNICA', '[DEMO2] F01 fuera de horario pendiente: hoy 20:00.', v_zadm::TEXT, v_i[4] || ',' || v_i[5], v_sol2);
    -- F02 · +1 día 21:00 · 1 trabajador · APROBADA con herramientas declaradas
    v_s := pg_temp.crear('INGRESO_FUERA_HORARIO', v_ves, v_r2, v_hoy + 1 + TIME '21:00', 'TRIANON ENERGO', 'VISITA_TECNICA', '[DEMO2] F02 fuera de horario aprobada para mañana con herramientas.', v_zadm::TEXT, v_i[6]::TEXT, v_sol2);
    PERFORM pg_temp.item(pg_temp.sp(v_s, v_i[6]), 'HERRAMIENTA', 'LLAVES MIXTAS (JUEGO)', NULL, NULL, NULL, 1, v_sol2);
    PERFORM pg_temp.decidir(v_s, v_p_fh, 'APROBADA', NULL, pg_temp.sp(v_s, v_i[6])::TEXT, v_coo);
    -- F03 · HOY 18:30 · 1 trabajador · RECHAZADA
    v_s := pg_temp.crear('INGRESO_FUERA_HORARIO', v_ves, v_r1, pg_temp.hoy(TIME '18:30'), 'TRIANON ENERGO', 'REUNION_COORDINACION', '[DEMO2] F03 fuera de horario rechazada.', v_zadm::TEXT, v_i[4]::TEXT, v_sol2);
    PERFORM pg_temp.decidir(v_s, v_p_fh, 'RECHAZADA', 'No se justifica trabajar fuera de horario.', pg_temp.sp(v_s, v_i[4])::TEXT, v_coo);
    -- F04 · AYER 19:00 · 1 trabajador · APROBADA · entró y salió (registro posterior)
    v_s := pg_temp.crear('INGRESO_FUERA_HORARIO', v_ves, v_r2, v_hoy + 1 + TIME '19:00', 'TRIANON ENERGO', 'VISITA_TECNICA', '[DEMO2] F04 fuera de horario de ayer: entró y salió.', v_zadm::TEXT, v_i[5]::TEXT, v_sol2);
    PERFORM pg_temp.decidir(v_s, v_p_fh, 'APROBADA', NULL, pg_temp.sp(v_s, v_i[5])::TEXT, v_coo);
    UPDATE "CAF_Solicitud" SET "Fecha_Hora_Prevista" = CAST(v_hoy - 1 AS TIMESTAMP) + INTERVAL '19 hours' WHERE "ID_Solicitud" = v_s;
    v_p := pg_temp.sp(v_s, v_i[5]);
    PERFORM pg_temp.ingreso(v_p, v_vig, CAST(v_hoy - 1 AS TIMESTAMP) + INTERVAL '19 hours 5 minutes');
    PERFORM pg_temp.salida(v_p, v_vig, CAST(v_hoy - 1 AS TIMESTAMP) + INTERVAL '22 hours', FALSE);

    -- vencer lo que corresponda y marcar a quienes no se presentaron
    CALL "ERP_CAF_SOLICITUD_VENCER"(0, v_n, v_cod, v_msg); PERFORM pg_temp.ok('vencer', v_cod, v_msg);
    CALL "ERP_CAF_PORTERIA_NO_SE_PRESENTO_MARCAR"(NULL, 0, v_cant, v_cod, v_msg); PERFORM pg_temp.ok('no se presentó', v_cod, v_msg);
    RAISE NOTICE 'DEMO2: solicitudes cargadas (marca [DEMO2] en Observaciones).';
END $$;

-- Resumen
SELECT S."Codigo" AS "Código", T."Descripcion" AS "Tipo", S."Estado", TO_CHAR(S."Fecha_Hora_Prevista", 'DD/MM HH24:MI') AS "Prevista",
       (SELECT COUNT(*) FROM "CAF_Solicitud_Persona" X WHERE X."ID_Solicitud" = S."ID_Solicitud") AS "Personas",
       (SELECT COUNT(*) FROM "CAF_Persona_Item" I JOIN "CAF_Solicitud_Persona" X ON X."ID_Solicitud_Persona" = I."ID_Solicitud_Persona" WHERE X."ID_Solicitud" = S."ID_Solicitud" AND I."Eliminado" = 'N') AS "Ítems",
       LEFT(S."Observaciones", 70) AS "Observaciones"
  FROM "CAF_Solicitud" S JOIN "Catalogo_Tipo_Acceso" T ON T."ID_Catalogo_Tipo_Acceso" = S."ID_Catalogo_Tipo_Acceso"
 WHERE S."Observaciones" LIKE '[DEMO2]%' ORDER BY S."ID_Solicitud";
