-- =============================================================================
-- DEMO_SOLICITUDES.sql · SOLO PILOTO / PRUEBAS · MANUAL (restaurar_bd.ps1 NO lo ejecuta)
-- Carga ~20 solicitudes de demostración con personas FICTICIAS (documentos 7200xxxx) para recorrer los tres roles:
--   Solicitante (solicitante1|2|3.demo), Coordinador (coordinador.demo) y Vigilancia (vigilante1|2|3.demo), todo en la sede VES.
-- Usa las mismas rutinas que la aplicación (crear, decidir, ingreso y salida de portería, incidencias): los estados son reales.
-- Cubre los 5 tipos de ingreso (visitante externo, contratista por franja, personal interno visitante, ingreso fuera de horario),
-- de 1 a 5 personas por solicitud y los estados: pendiente, aprobada, aprobada parcial, observada, rechazada, cancelada,
-- vencida, con personas esperadas / dentro / que ya salieron / que no se presentaron, y una incidencia pendiente.
-- Requisitos: scripts 03 y 06 aplicados (usuarios y personal demo), scripts 08 y 09, y las rutinas instaladas (-SoloRutinas).
--   psql -U postgres -d <base> -v ON_ERROR_STOP=1 -f DEMO_SOLICITUDES.sql
-- Es de una sola vez: si ya hay solicitudes con la marca [DEMO] no hace nada. Va todo en una sola transacción.
-- Además asigna, solo para la demo: el rol «jefe de área» (fuera de horario) a solicitante2.demo y el rol de horario/feriados a coordinador.demo.
-- Para quitar los datos de operación después: LIMPIAR_DATOS_PRUEBA.sql (borra TODAS las solicitudes, no solo las de la demo).
-- =============================================================================
SET client_encoding TO 'UTF8';
SET search_path TO "TRIANONSATELITAL_CAF_PRODD", "CAF_GOVERNANCE";

CREATE FUNCTION pg_temp.ok(p_que TEXT, p_cod INT, p_msg TEXT) RETURNS VOID LANGUAGE plpgsql AS $f$
BEGIN IF p_cod NOT IN (100, 207) THEN RAISE EXCEPTION 'DEMO: falló «%» (código %): %', p_que, p_cod, p_msg; END IF; END $f$;
CREATE FUNCTION pg_temp.sp(p_sol BIGINT, p_ext BIGINT) RETURNS BIGINT LANGUAGE sql AS $f$
    SELECT "ID_Solicitud_Persona" FROM "CAF_Solicitud_Persona" WHERE "ID_Solicitud" = p_sol AND "ID_Persona_Externa" = p_ext $f$;
CREATE FUNCTION pg_temp.paso(p_tipo TEXT) RETURNS BIGINT LANGUAGE sql AS $f$
    SELECT P."ID_Tipo_Acceso_Paso_Aprobacion" FROM "Tipo_Acceso_Paso_Aprobacion" P JOIN "Catalogo_Tipo_Acceso" T ON T."ID_Catalogo_Tipo_Acceso" = P."ID_Catalogo_Tipo_Acceso"
     WHERE T."Codigo" = p_tipo ORDER BY P."Orden" LIMIT 1 $f$;
CREATE FUNCTION pg_temp.tipo(p_cod TEXT) RETURNS BIGINT LANGUAGE sql AS $f$ SELECT "ID_Catalogo_Tipo_Acceso" FROM "Catalogo_Tipo_Acceso" WHERE "Codigo" = p_cod $f$;
CREATE FUNCTION pg_temp.mot(p_cod TEXT) RETURNS BIGINT LANGUAGE sql AS $f$ SELECT "ID_Catalogo_Motivo_Visita" FROM "Catalogo_Motivo_Visita" WHERE "Codigo" = p_cod $f$;
CREATE FUNCTION pg_temp.usu(p_mail TEXT) RETURNS BIGINT LANGUAGE sql AS $f$ SELECT "UsuarioID" FROM "Usuario" WHERE "Email" = p_mail $f$;
CREATE FUNCTION pg_temp.per(p_doc TEXT) RETURNS BIGINT LANGUAGE sql AS $f$ SELECT "ID_Personal" FROM "Personal" WHERE "DNI" = p_doc $f$;
-- «id:Y,id:Y,...» con todos los ítems de la etapa, todos conformes
CREATE FUNCTION pg_temp.items(p BIGINT, etapa TEXT) RETURNS TEXT LANGUAGE sql AS $f$
    SELECT STRING_AGG(A."ID_Catalogo_Item_Checklist" || ':Y', ',' ORDER BY A."Orden") FROM "ERP_CAF_PORTERIA_ITEMS_APLICABLES"(p, etapa, 'N', 'N') A $f$;

DO $$
DECLARE
    v_cod INT; v_n INT; v_msg VARCHAR(250); v_cant BIGINT; v_cs VARCHAR(20); v_reg BIGINT; v_des BIGINT; v_res VARCHAR(30); v_x BIGINT; v_cx VARCHAR(20);
    v_ves BIGINT; v_dni BIGINT; v_zadm BIGINT; v_zpt BIGINT; v_zlab BIGINT; v_zdep BIGINT;
    v_sol1 BIGINT; v_sol2 BIGINT; v_sol3 BIGINT; v_coo BIGINT; v_vig BIGINT;
    v_r1 BIGINT; v_r2 BIGINT;                       -- responsables de atención (Personal de VES)
    v_t_ext BIGINT; v_t_con BIGINT; v_t_int BIGINT; v_t_fh BIGINT;
    v_p_ext BIGINT; v_p_con BIGINT; v_p_int BIGINT; v_p_fh BIGINT;
    v_e BIGINT[] := ARRAY[]::BIGINT[];              -- 30 personas externas ficticias
    v_i BIGINT[] := ARRAY[]::BIGINT[];              -- personas internas como solicitud (Personal -> persona externa)
    v_hoy DATE := CURRENT_DATE;
    v_s BIGINT; v_dias TEXT; v_rol_fh BIGINT; v_rol_hc BIGINT; v_sede_adm TEXT;
    v_nom TEXT[] := ARRAY['LUIS','ANA','JORGE','ROSA','CARLOS','MARTHA','PEDRO','LUCIA','DIEGO','ELENA','RAUL','SOFIA','HUGO','CARMEN','IVAN','PATRICIA','OSCAR','VERONICA','MARIO','GLORIA','TOMAS','ALICIA','NESTOR','BEATRIZ','FELIPE','ROXANA','GUSTAVO','MIRIAM','ERIK','LILIANA'];
    v_ape TEXT[] := ARRAY['TORRES','QUISPE','FLORES','HUAMAN','CHAVEZ','CONDORI','RAMOS','MENDOZA','GUTIERREZ','CASTRO','VARGAS','SILVA','ROMERO','ORTIZ','PAREDES','SALAZAR','CAMPOS','RIOS','VEGA','MEDINA','AGUILAR','PAZ','LEON','CRUZ','NINA','SOTO','VILCA','ROJAS','CAMA','ALVA'];
    v_p BIGINT;
BEGIN
    IF EXISTS (SELECT 1 FROM "CAF_Solicitud" WHERE "Observaciones" LIKE '[DEMO]%') THEN
        RAISE NOTICE 'DEMO: ya existen solicitudes [DEMO]; no se hace nada.'; RETURN;
    END IF;

    SELECT "ID_Catalogo_Sede" INTO v_ves FROM "Catalogo_Sede" WHERE "Codigo" = 'VES';
    SELECT "ID_Tipo_Documento" INTO v_dni FROM "Catalogo_Tipo_Documento" WHERE "Codigo" = '01';
    SELECT "ID_Catalogo_Zona_Acceso" INTO v_zadm FROM "Catalogo_Zona_Acceso" WHERE "Codigo" = 'OFICINAS_ADM' AND "ID_Catalogo_Sede" = v_ves;
    SELECT "ID_Catalogo_Zona_Acceso" INTO v_zpt  FROM "Catalogo_Zona_Acceso" WHERE "Codigo" = 'PRODUCTO_TERMINADO' AND "ID_Catalogo_Sede" = v_ves;
    SELECT MIN("ID_Catalogo_Zona_Acceso") INTO v_zlab FROM "Catalogo_Zona_Acceso" WHERE "ID_Catalogo_Sede" = v_ves AND "Eliminado" = 'N' AND "Activo" = 'Y' AND "ID_Catalogo_Zona_Acceso" NOT IN (v_zadm, v_zpt);
    v_zdep := COALESCE(v_zlab, v_zadm);
    v_sol1 := pg_temp.usu('solicitante1.demo@trianon.test'); v_sol2 := pg_temp.usu('solicitante2.demo@trianon.test'); v_sol3 := pg_temp.usu('solicitante3.demo@trianon.test');
    v_coo := pg_temp.usu('coordinador.demo@trianon.test'); v_vig := pg_temp.usu('vigilante1.demo@trianon.test');
    v_r1 := pg_temp.per('90000112'); v_r2 := pg_temp.per('90000111');
    IF v_ves IS NULL OR v_sol1 IS NULL OR v_sol2 IS NULL OR v_sol3 IS NULL OR v_coo IS NULL OR v_vig IS NULL OR v_r1 IS NULL OR v_r2 IS NULL OR v_zadm IS NULL THEN
        RAISE EXCEPTION 'DEMO: faltan datos base (usuarios demo del script 03, personal demo del 06, sede VES o zonas).';
    END IF;
    v_t_ext := pg_temp.tipo('VISITA_EXTERNA'); v_t_con := pg_temp.tipo('CONTRATISTA'); v_t_int := pg_temp.tipo('INTERNO_VISITANTE'); v_t_fh := pg_temp.tipo('INGRESO_FUERA_HORARIO');
    IF v_t_fh IS NULL THEN RAISE EXCEPTION 'DEMO: falta el tipo «Ingreso fuera de horario» (script 08).'; END IF;
    v_p_ext := pg_temp.paso('VISITA_EXTERNA'); v_p_con := pg_temp.paso('CONTRATISTA'); v_p_int := pg_temp.paso('INTERNO_VISITANTE'); v_p_fh := pg_temp.paso('INGRESO_FUERA_HORARIO');

    -- Roles extra solo para la demo
    SELECT "ID_Rol" INTO v_rol_fh FROM "CAF_Rol" WHERE "Codigo" = 'ROL_CAF_SOLICITUD_FUERA_HORARIO';
    SELECT "ID_Rol" INTO v_rol_hc FROM "CAF_Rol" WHERE "Codigo" = 'ROL_CAF_HORARIO_CONFIG';
    INSERT INTO "CAF_Usuario_Rol" ("UsuarioID","ID_Rol","ID_Catalogo_Sede","UsuarioID_Create")
    SELECT v_sol2, v_rol_fh, v_ves, 0 WHERE NOT EXISTS (SELECT 1 FROM "CAF_Usuario_Rol" WHERE "UsuarioID" = v_sol2 AND "ID_Rol" = v_rol_fh AND "ID_Catalogo_Sede" = v_ves);
    INSERT INTO "CAF_Usuario_Rol" ("UsuarioID","ID_Rol","ID_Catalogo_Sede","UsuarioID_Create")
    SELECT v_coo, v_rol_hc, v_ves, 0 WHERE NOT EXISTS (SELECT 1 FROM "CAF_Usuario_Rol" WHERE "UsuarioID" = v_coo AND "ID_Rol" = v_rol_hc AND "ID_Catalogo_Sede" = v_ves);

    -- 30 personas externas ficticias
    FOR k IN 1..30 LOOP
        CALL "ERP_CAF_PERSONA_EXTERNA_CREAR"(v_dni, '7200' || LPAD(k::TEXT, 4, '0'), v_ape[k], v_ape[1 + (k * 7) % 30], v_nom[k], 0, v_x, v_cod, v_msg);
        PERFORM pg_temp.ok('persona externa ' || k, v_cod, v_msg);
        v_e := v_e || v_x;
    END LOOP;
    -- personal interno como persona de solicitud: Mariana, Martín y Marisol (MAG) visitan VES; Vicente (VES), Valentina (VES) y Mateo (MAG, también VES) para fuera de horario
    FOREACH v_p IN ARRAY ARRAY[pg_temp.per('90000101'), pg_temp.per('90000102'), pg_temp.per('90000103')] LOOP
        CALL "ERP_CAF_VISITANTE_INTERNO_REGISTRAR"(v_p, v_ves, v_sol2, v_x, v_cod, v_msg);
        PERFORM pg_temp.ok('visitante interno', v_cod, v_msg); v_i := v_i || v_x;
    END LOOP;
    FOREACH v_p IN ARRAY ARRAY[pg_temp.per('90000111'), pg_temp.per('90000112'), pg_temp.per('90000104')] LOOP
        CALL "ERP_CAF_FUERA_HORARIO_REGISTRAR"(v_p, v_ves, v_sol2, v_x, v_cod, v_msg);
        PERFORM pg_temp.ok('trabajador fuera de horario', v_cod, v_msg); v_i := v_i || v_x;
    END LOOP;
    -- v_i[1..3] = internos visitantes; v_i[4..6] = fuera de horario

    -- ===================================================== SOLICITANTE 1 (Sergio): visitas externas
    -- S01 · HOY · 3 personas · PENDIENTE (el Coordinador aún no decide)
    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t_ext, v_r1, NULL, v_hoy + TIME '15:00', 'ENERGIA VERDE S.A.C.', pg_temp.mot('REUNION_COORDINACION'), NULL, '[DEMO] S01 pendiente: 3 personas, hoy.',
        v_zadm::TEXT, v_e[1] || ',' || v_e[2] || ',' || v_e[3], NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_sol1, v_s, v_cs, v_cod, v_msg);
    PERFORM pg_temp.ok('S01', v_cod, v_msg);
    -- S02 · HOY · 4 personas · APROBADA · 1 dentro, 1 ya salió, 2 esperadas
    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t_ext, v_r1, NULL, v_hoy + TIME '09:30', 'SERVICIOS LOGISTICOS ANDINOS S.A.', pg_temp.mot('VISITA_TECNICA'), NULL, '[DEMO] S02 aprobada hoy: 1 dentro, 1 salió, 2 esperadas.',
        v_zadm::TEXT || ',' || v_zpt::TEXT, v_e[4] || ',' || v_e[5] || ',' || v_e[6] || ',' || v_e[7], NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_sol1, v_s, v_cs, v_cod, v_msg);
    PERFORM pg_temp.ok('S02', v_cod, v_msg);
    CALL "ERP_CAF_SOLICITUD_DECIDIR"(v_s, v_p_ext, 'APROBADA', NULL, pg_temp.sp(v_s, v_e[4]) || ',' || pg_temp.sp(v_s, v_e[5]) || ',' || pg_temp.sp(v_s, v_e[6]) || ',' || pg_temp.sp(v_s, v_e[7]), v_coo, v_cant, v_cod, v_msg);
    PERFORM pg_temp.ok('S02 aprobar', v_cod, v_msg);
    FOREACH v_p IN ARRAY ARRAY[pg_temp.sp(v_s, v_e[4]), pg_temp.sp(v_s, v_e[5])] LOOP
        CALL "ERP_CAF_PORTERIA_INGRESO_REGISTRAR"(v_p, pg_temp.items(v_p, 'INGRESO'), 'N', 'N', NULL, NULL, NULL, NULL, NULL, NULL, NULL, v_vig, v_reg, v_des, v_res, v_cod, v_msg);
        PERFORM pg_temp.ok('S02 ingreso', v_cod, v_msg);
    END LOOP;
    v_p := pg_temp.sp(v_s, v_e[4]);
    CALL "ERP_CAF_PORTERIA_SALIDA_REGISTRAR"(v_p, pg_temp.items(v_p, 'SALIDA'), NULL, NULL, NULL, NULL, NULL, NULL, NULL, v_vig, v_reg, v_des, v_res, v_cod, v_msg);
    PERFORM pg_temp.ok('S02 salida', v_cod, v_msg);
    -- S03 · MAÑANA · 2 personas · APROBADA
    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t_ext, v_r2, NULL, v_hoy + 1 + TIME '10:00', 'CONSULTORES ASOCIADOS DEL SUR E.I.R.L.', pg_temp.mot('PRESENTACION_COMERCIAL'), NULL, '[DEMO] S03 aprobada para mañana: 2 personas.',
        v_zadm::TEXT, v_e[8] || ',' || v_e[9], NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_sol1, v_s, v_cs, v_cod, v_msg);
    PERFORM pg_temp.ok('S03', v_cod, v_msg);
    CALL "ERP_CAF_SOLICITUD_DECIDIR"(v_s, v_p_ext, 'APROBADA', NULL, pg_temp.sp(v_s, v_e[8]) || ',' || pg_temp.sp(v_s, v_e[9]), v_coo, v_cant, v_cod, v_msg);
    PERFORM pg_temp.ok('S03 aprobar', v_cod, v_msg);
    -- S04 · HOY · 1 persona · OBSERVADA (el Coordinador pide corregir)
    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t_ext, v_r1, NULL, v_hoy + TIME '16:00', 'TECNOLOGIA INDUSTRIAL PERU S.A.C.', pg_temp.mot('AUDITORIA_INSPECCION'), NULL, '[DEMO] S04 observada: falta corregir un dato.',
        v_zadm::TEXT, v_e[10]::TEXT, NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_sol1, v_s, v_cs, v_cod, v_msg);
    PERFORM pg_temp.ok('S04', v_cod, v_msg);
    CALL "ERP_CAF_SOLICITUD_DECIDIR"(v_s, v_p_ext, 'OBSERVADA', 'Falta indicar la empresa completa y el motivo con más detalle.', pg_temp.sp(v_s, v_e[10])::TEXT, v_coo, v_cant, v_cod, v_msg);
    PERFORM pg_temp.ok('S04 observar', v_cod, v_msg);
    -- S05 · +2 días · 2 personas · RECHAZADA
    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t_ext, v_r2, NULL, v_hoy + 2 + TIME '11:00', 'DISTRIBUIDORA NORTE S.A.', pg_temp.mot('PRESENTACION_COMERCIAL'), NULL, '[DEMO] S05 rechazada.',
        v_zadm::TEXT, v_e[11] || ',' || v_e[12], NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_sol1, v_s, v_cs, v_cod, v_msg);
    PERFORM pg_temp.ok('S05', v_cod, v_msg);
    CALL "ERP_CAF_SOLICITUD_DECIDIR"(v_s, v_p_ext, 'RECHAZADA', 'No corresponde recibir esta visita en esa fecha.', pg_temp.sp(v_s, v_e[11]) || ',' || pg_temp.sp(v_s, v_e[12]), v_coo, v_cant, v_cod, v_msg);
    PERFORM pg_temp.ok('S05 rechazar', v_cod, v_msg);

    -- ===================================================== SOLICITANTE 2 (visitas con varias personas, contratistas, internos y fuera de horario)
    -- S06 · +3 días · 5 personas · APROBADA PARCIAL (3 aprobadas, 1 rechazada, 1 observada)
    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t_ext, v_r1, NULL, v_hoy + 3 + TIME '09:00', 'AUDITORES Y ASOCIADOS S.A.C.', pg_temp.mot('AUDITORIA_INSPECCION'), NULL, '[DEMO] S06 aprobada parcial: 5 personas.',
        v_zadm::TEXT, v_e[13] || ',' || v_e[14] || ',' || v_e[15] || ',' || v_e[16] || ',' || v_e[17], NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_sol2, v_s, v_cs, v_cod, v_msg);
    PERFORM pg_temp.ok('S06', v_cod, v_msg);
    CALL "ERP_CAF_SOLICITUD_DECIDIR"(v_s, v_p_ext, 'OBSERVADA', 'SCTR vencido: debe adjuntarse el vigente.', pg_temp.sp(v_s, v_e[17])::TEXT, v_coo, v_cant, v_cod, v_msg);
    PERFORM pg_temp.ok('S06 observar', v_cod, v_msg);
    CALL "ERP_CAF_SOLICITUD_DECIDIR"(v_s, v_p_ext, 'RECHAZADA', 'Documento no corresponde.', pg_temp.sp(v_s, v_e[16])::TEXT, v_coo, v_cant, v_cod, v_msg);
    PERFORM pg_temp.ok('S06 rechazar', v_cod, v_msg);
    CALL "ERP_CAF_SOLICITUD_DECIDIR"(v_s, v_p_ext, 'APROBADA', NULL, pg_temp.sp(v_s, v_e[13]) || ',' || pg_temp.sp(v_s, v_e[14]) || ',' || pg_temp.sp(v_s, v_e[15]), v_coo, v_cant, v_cod, v_msg);
    PERFORM pg_temp.ok('S06 aprobar', v_cod, v_msg);
    -- S07 · CONTRATISTA · franja de 4 días desde mañana · 3 personas · APROBADA
    v_dias := TO_CHAR(v_hoy + 1, 'YYYY-MM-DD') || ',' || TO_CHAR(v_hoy + 2, 'YYYY-MM-DD') || ',' || TO_CHAR(v_hoy + 3, 'YYYY-MM-DD') || ',' || TO_CHAR(v_hoy + 4, 'YYYY-MM-DD');
    CALL "ERP_CAF_SOLICITUD_CREAR_CONTRATISTA"(v_ves, v_r1, NULL, 'ELECTRICIDAD Y TABLEROS INDUSTRIALES S.A.C.', 'Cambio de tablero de distribución', '[DEMO] S07 contratista aprobada: 4 días, 3 personas.',
        v_zdep::TEXT, v_e[18] || ',' || v_e[19] || ',' || v_e[20], NULL, NULL, 'N', NULL, 'Sala de tableros', 'Juan Pérez', '999 888 777', 'juan.perez@electricidad.test', v_dias, '08:00', '17:00', v_sol2, v_s, v_cs, v_cod, v_msg);
    PERFORM pg_temp.ok('S07', v_cod, v_msg);
    CALL "ERP_CAF_SOLICITUD_DECIDIR"(v_s, v_p_con, 'APROBADA', NULL, pg_temp.sp(v_s, v_e[18]) || ',' || pg_temp.sp(v_s, v_e[19]) || ',' || pg_temp.sp(v_s, v_e[20]), v_coo, v_cant, v_cod, v_msg);
    PERFORM pg_temp.ok('S07 aprobar', v_cod, v_msg);
    -- S08 · CONTRATISTA · franja de 2 días · 2 personas · PENDIENTE
    CALL "ERP_CAF_SOLICITUD_CREAR_CONTRATISTA"(v_ves, v_r2, NULL, 'MANTENIMIENTO INTEGRAL PERU S.R.L.', 'Mantenimiento de aire acondicionado', '[DEMO] S08 contratista pendiente.',
        v_zadm::TEXT, v_e[21] || ',' || v_e[22], NULL, NULL, 'N', NULL, 'Oficinas', 'Rosa Medina', '988 777 666', 'rosa.medina@mantenimiento.test',
        TO_CHAR(v_hoy + 5, 'YYYY-MM-DD') || ',' || TO_CHAR(v_hoy + 6, 'YYYY-MM-DD'), '09:00', '16:00', v_sol2, v_s, v_cs, v_cod, v_msg);
    PERFORM pg_temp.ok('S08', v_cod, v_msg);
    -- S09 · PERSONAL INTERNO VISITANTE · HOY · 2 personas de MAG · APROBADA · 1 ya ingresó
    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t_int, v_r1, NULL, v_hoy + TIME '11:00', 'TRIANON ENERGO', pg_temp.mot('REUNION_COORDINACION'), NULL, '[DEMO] S09 interno visitante: 2 personas de Magdalena, 1 dentro.',
        v_zadm::TEXT, v_i[1] || ',' || v_i[2], NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_sol2, v_s, v_cs, v_cod, v_msg);
    PERFORM pg_temp.ok('S09', v_cod, v_msg);
    CALL "ERP_CAF_SOLICITUD_DECIDIR"(v_s, v_p_int, 'APROBADA', NULL, pg_temp.sp(v_s, v_i[1]) || ',' || pg_temp.sp(v_s, v_i[2]), v_coo, v_cant, v_cod, v_msg);
    PERFORM pg_temp.ok('S09 aprobar', v_cod, v_msg);
    v_p := pg_temp.sp(v_s, v_i[1]);
    CALL "ERP_CAF_PORTERIA_INGRESO_REGISTRAR"(v_p, pg_temp.items(v_p, 'INGRESO'), 'N', 'N', NULL, NULL, NULL, NULL, NULL, NULL, NULL, v_vig, v_reg, v_des, v_res, v_cod, v_msg);
    PERFORM pg_temp.ok('S09 ingreso', v_cod, v_msg);
    -- S10 · PERSONAL INTERNO VISITANTE · MAÑANA · 1 persona · PENDIENTE
    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t_int, v_r2, NULL, v_hoy + 1 + TIME '14:00', 'TRIANON ENERGO', pg_temp.mot('VISITA_TECNICA'), NULL, '[DEMO] S10 interno visitante pendiente.',
        v_zadm::TEXT, v_i[3]::TEXT, NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_sol2, v_s, v_cs, v_cod, v_msg);
    PERFORM pg_temp.ok('S10', v_cod, v_msg);
    -- S11 · INGRESO FUERA DE HORARIO · HOY 19:30 · 2 trabajadores · APROBADA · 1 dentro
    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t_fh, v_r1, NULL, v_hoy + TIME '19:30', 'TRIANON ENERGO', pg_temp.mot('REUNION_COORDINACION'), NULL, '[DEMO] S11 fuera de horario aprobada: hoy 19:30, 2 trabajadores.',
        v_zadm::TEXT, v_i[4] || ',' || v_i[5], NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_sol2, v_s, v_cs, v_cod, v_msg);
    PERFORM pg_temp.ok('S11', v_cod, v_msg);
    CALL "ERP_CAF_SOLICITUD_DECIDIR"(v_s, v_p_fh, 'APROBADA', NULL, pg_temp.sp(v_s, v_i[4]) || ',' || pg_temp.sp(v_s, v_i[5]), v_coo, v_cant, v_cod, v_msg);
    PERFORM pg_temp.ok('S11 aprobar', v_cod, v_msg);
    v_p := pg_temp.sp(v_s, v_i[4]);
    CALL "ERP_CAF_PORTERIA_INGRESO_REGISTRAR"(v_p, pg_temp.items(v_p, 'INGRESO'), 'N', 'N', NULL, NULL, NULL, NULL, NULL, NULL, NULL, v_vig, v_reg, v_des, v_res, v_cod, v_msg);
    PERFORM pg_temp.ok('S11 ingreso', v_cod, v_msg);
    -- S12 · INGRESO FUERA DE HORARIO · MAÑANA 06:30 · 1 trabajador · PENDIENTE
    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t_fh, v_r2, NULL, v_hoy + 1 + TIME '06:30', 'TRIANON ENERGO', pg_temp.mot('VISITA_TECNICA'), NULL, '[DEMO] S12 fuera de horario pendiente: mañana 06:30.',
        v_zadm::TEXT, v_i[6]::TEXT, NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_sol2, v_s, v_cs, v_cod, v_msg);
    PERFORM pg_temp.ok('S12', v_cod, v_msg);

    -- ===================================================== SOLICITANTE 3 (Sofía): cancelada, vencida, pasadas
    -- S13 · APROBADA y luego CANCELADA por el solicitante
    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t_ext, v_r1, NULL, v_hoy + 1 + TIME '15:00', 'IMPORTADORA DEL PACIFICO S.A.', pg_temp.mot('PRESENTACION_COMERCIAL'), NULL, '[DEMO] S13 cancelada por el solicitante.',
        v_zadm::TEXT, v_e[23] || ',' || v_e[24], NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_sol3, v_s, v_cs, v_cod, v_msg);
    PERFORM pg_temp.ok('S13', v_cod, v_msg);
    CALL "ERP_CAF_SOLICITUD_DECIDIR"(v_s, v_p_ext, 'APROBADA', NULL, pg_temp.sp(v_s, v_e[23]) || ',' || pg_temp.sp(v_s, v_e[24]), v_coo, v_cant, v_cod, v_msg);
    PERFORM pg_temp.ok('S13 aprobar', v_cod, v_msg);
    CALL "ERP_CAF_SOLICITUD_CANCELAR"(v_s, 'Se reprogramó la reunión.', v_sol3, v_cod, v_msg);
    PERFORM pg_temp.ok('S13 cancelar', v_cod, v_msg);
    -- S14 · PASADA sin decisión (hace 3 días): se marca VENCIDA
    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t_ext, v_r2, NULL, v_hoy + 1 + TIME '10:00', 'SOLUCIONES DIGITALES S.A.C.', pg_temp.mot('PRESENTACION_COMERCIAL'), NULL, '[DEMO] S14 vencida: nadie decidió a tiempo.',
        v_zadm::TEXT, v_e[25]::TEXT, NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_sol3, v_s, v_cs, v_cod, v_msg);
    PERFORM pg_temp.ok('S14', v_cod, v_msg);
    UPDATE "CAF_Solicitud" SET "Fecha_Hora_Prevista" = CAST(v_hoy - 3 AS TIMESTAMP) + INTERVAL '10 hours' WHERE "ID_Solicitud" = v_s;
    CALL "ERP_CAF_SOLICITUD_VENCER"(0, v_n, v_cod, v_msg);
    PERFORM pg_temp.ok('S14 vencer', v_cod, v_msg);
    -- S15 · PASADA (hace 2 días) · 2 personas entraron y salieron · 1 no se presentó
    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t_ext, v_r1, NULL, v_hoy + 1 + TIME '09:00', 'CONSTRUCTORA LIMA NORTE S.A.', pg_temp.mot('VISITA_TECNICA'), NULL, '[DEMO] S15 visita pasada: 2 entraron y salieron, 1 no se presentó.',
        v_zadm::TEXT || ',' || v_zpt::TEXT, v_e[26] || ',' || v_e[27] || ',' || v_e[28], NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_sol3, v_s, v_cs, v_cod, v_msg);
    PERFORM pg_temp.ok('S15', v_cod, v_msg);
    CALL "ERP_CAF_SOLICITUD_DECIDIR"(v_s, v_p_ext, 'APROBADA', NULL, pg_temp.sp(v_s, v_e[26]) || ',' || pg_temp.sp(v_s, v_e[27]) || ',' || pg_temp.sp(v_s, v_e[28]), v_coo, v_cant, v_cod, v_msg);
    PERFORM pg_temp.ok('S15 aprobar', v_cod, v_msg);
    UPDATE "CAF_Solicitud" SET "Fecha_Hora_Prevista" = CAST(v_hoy - 2 AS TIMESTAMP) + INTERVAL '9 hours' WHERE "ID_Solicitud" = v_s;
    FOREACH v_p IN ARRAY ARRAY[pg_temp.sp(v_s, v_e[26]), pg_temp.sp(v_s, v_e[27])] LOOP
        CALL "ERP_CAF_PORTERIA_INGRESO_REGISTRAR"(v_p, pg_temp.items(v_p, 'INGRESO'), 'N', 'N', 'Registro posterior: la visita fue hace dos días (demo).', NULL, NULL, NULL, NULL, NULL, CAST(v_hoy - 2 AS TIMESTAMP) + INTERVAL '9 hours 10 minutes', v_vig, v_reg, v_des, v_res, v_cod, v_msg);
        PERFORM pg_temp.ok('S15 ingreso', v_cod, v_msg);
        CALL "ERP_CAF_PORTERIA_SALIDA_REGISTRAR"(v_p, pg_temp.items(v_p, 'SALIDA'), 'Registro posterior (demo).', NULL, NULL, NULL, NULL, NULL, CAST(v_hoy - 2 AS TIMESTAMP) + INTERVAL '12 hours 30 minutes', v_vig, v_reg, v_des, v_res, v_cod, v_msg);
        PERFORM pg_temp.ok('S15 salida', v_cod, v_msg);
    END LOOP;
    CALL "ERP_CAF_PORTERIA_NO_SE_PRESENTO_MARCAR"(NULL, 0, v_cant, v_cod, v_msg);
    PERFORM pg_temp.ok('S15 no se presentó', v_cod, v_msg);

    -- ===================================================== Incidencia (Vigilancia) sobre una persona que está dentro (S02, persona 5)
    SELECT "ID_Solicitud" INTO v_s FROM "CAF_Solicitud" WHERE "Observaciones" LIKE '[DEMO] S02%';
    SELECT MIN("ID_Catalogo_Tipo_Incidencia") INTO v_x FROM "Catalogo_Tipo_Incidencia" WHERE "Codigo" = 'USO_NO_AUTORIZADO_AREA';
    v_reg := v_x;   -- el tipo se pasa en v_reg; v_x queda libre para el resultado
    CALL "ERP_CAF_INCIDENCIA_REGISTRAR"(v_ves, v_reg, NULL,
        LOCALTIMESTAMP, v_zpt, NULL, '[DEMO] Visitante encontrado en el área de producto terminado sin acompañante.', pg_temp.sp(v_s, v_e[5])::TEXT, v_vig, v_x, v_cx, v_cod, v_msg);
    PERFORM pg_temp.ok('incidencia', v_cod, v_msg);

    RAISE NOTICE 'DEMO: 15 solicitudes y 1 incidencia cargadas (marca [DEMO] en Observaciones).';
END $$;

-- Resumen
SELECT S."Codigo" AS "Código", T."Descripcion" AS "Tipo", S."Estado", TO_CHAR(S."Fecha_Hora_Prevista", 'DD/MM HH24:MI') AS "Prevista",
       (SELECT COUNT(*) FROM "CAF_Solicitud_Persona" X WHERE X."ID_Solicitud" = S."ID_Solicitud") AS "Personas", LEFT(S."Observaciones", 70) AS "Observaciones"
  FROM "CAF_Solicitud" S JOIN "Catalogo_Tipo_Acceso" T ON T."ID_Catalogo_Tipo_Acceso" = S."ID_Catalogo_Tipo_Acceso"
 WHERE S."Observaciones" LIKE '[DEMO]%' ORDER BY S."ID_Solicitud";
