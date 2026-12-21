-- =============================================================================
-- Archivo : PRUEBAS_FASE1_EQUIPOS_HERRAMIENTAS.sql
-- Versión : V1.0 2026-12-21 (F5e, D-033)
-- Qué prueba: declaración de equipos (G-FSCA-009) y herramientas (G-FSCA-010) por persona, validaciones, permisos por rol, catálogo propio,
--   búsqueda (conocidos primero; inventario del Grupo solo para personal interno), conformidad de Vigilancia, bloqueo del ingreso hasta
--   dar conformidad y firmar, cotejo y firma a la salida, y desviación cuando un ítem no se presenta.
-- Requiere: scripts 01 a 11 (03 y 06 para los usuarios y trabajadores ficticios del caso de fuera de horario) y los SP de los Hitos 0 a 3.
-- Termina en ROLLBACK.
-- =============================================================================
SET client_encoding TO 'UTF8';
BEGIN;
SET LOCAL search_path TO "TRIANONSATELITAL_CAF_PRODD", "CAF_GOVERNANCE";
DELETE FROM "CAF_Usuario_Rol" WHERE "ID_Rol" IN (SELECT "ID_Rol" FROM "CAF_Rol" WHERE "Codigo" IN ('ROL_CAF_SOLICITUD_FUERA_HORARIO'));
CREATE TEMP TABLE "_Prueba" ("N" SERIAL, "Caso" VARCHAR(200), "Esperado" VARCHAR(200), "Obtenido" VARCHAR(200), "Mensaje" VARCHAR(250));
CREATE FUNCTION pg_temp.chk(p_caso TEXT, p_esp TEXT, p_obt TEXT, p_msg TEXT DEFAULT NULL) RETURNS VOID LANGUAGE sql AS $$
    INSERT INTO "_Prueba" ("Caso","Esperado","Obtenido","Mensaje") VALUES (p_caso, p_esp, COALESCE(p_obt,'(nulo)'), p_msg); $$;
CREATE FUNCTION pg_temp.q(p_sql TEXT) RETURNS TEXT LANGUAGE plpgsql AS $$ DECLARE r TEXT; BEGIN EXECUTE p_sql INTO r; RETURN r; END $$;
CREATE FUNCTION pg_temp.sp(sol BIGINT, ext BIGINT) RETURNS BIGINT LANGUAGE sql
AS $f$ SELECT "ID_Solicitud_Persona" FROM "CAF_Solicitud_Persona" WHERE "ID_Solicitud" = sol AND "ID_Persona_Externa" = ext $f$;
CREATE FUNCTION pg_temp.items(p BIGINT, etapa TEXT, eq TEXT, he TEXT, fallan TEXT) RETURNS TEXT LANGUAGE sql
AS $f$ SELECT STRING_AGG(A."ID_Catalogo_Item_Checklist" || ':' || CASE WHEN A."Codigo" = ANY(STRING_TO_ARRAY(fallan, ',')) THEN 'N' ELSE 'Y' END, ',' ORDER BY A."Orden")
         FROM "ERP_CAF_PORTERIA_ITEMS_APLICABLES"(p, etapa, eq, he) A $f$;
CREATE FUNCTION pg_temp.firma() RETURNS TEXT LANGUAGE sql AS $f$ SELECT 'data:image/png;base64,' || REPEAT('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg', 4) $f$;

DO $$
DECLARE
    v_cod INT; v_msg VARCHAR(250); v_cant BIGINT; v_cs VARCHAR(20); v_reg BIGINT; v_des BIGINT; v_res VARCHAR(30); v_resp BIGINT;
    v_ves BIGINT; v_dni BIGINT; v_area BIGINT; v_emp BIGINT; v_per BIGINT; v_ul BIGINT;
    v_r_sol BIGINT; v_r_coo BIGINT; v_r_vig BIGINT;
    v_u_sol BIGINT; v_u_coo BIGINT; v_u_vig BIGINT; v_u_nada BIGINT; v_u_otro BIGINT;
    v_e BIGINT[]; v_z BIGINT; v_mot BIGINT; v_ext BIGINT; v_t5 BIGINT; v_paso BIGINT; v_t_ret BIGINT;
    v_s1 BIGINT; v_s2 BIGINT; v_sf BIGINT; v_p1 BIGINT; v_p2 BIGINT; v_p3 BIGINT; v_p4 BIGINT; v_pf BIGINT;
    v_hoy TIMESTAMP; v_cs1 VARCHAR(20);
    v_i1 BIGINT; v_i2 BIGINT; v_i3 BIGINT; v_i4 BIGINT; v_i5 BIGINT; v_id BIGINT; v_conoc BIGINT;
    v_r_edi BIGINT; v_u_edi BIGINT; v_lic BIGINT; v_n BIGINT;
    v_demo_sol BIGINT; v_inv2_act TEXT; v_pa BIGINT; v_efh BIGINT; v_inv_serie TEXT; v_inv_id BIGINT; v_inv_id2 BIGINT; v_inv_act TEXT;
BEGIN
    -- ===================================================== PREPARACIÓN
    SELECT "ID_Catalogo_Sede" INTO v_ves FROM "Catalogo_Sede" WHERE "Codigo" = 'VES';
    SELECT "ID_Tipo_Documento" INTO v_dni FROM "Catalogo_Tipo_Documento" WHERE "Codigo" = '01';
    SELECT MIN("ID_Area") INTO v_area FROM "Catalogo_Area";
    SELECT MIN("ID_Empresa") INTO v_emp FROM "Catalogo_Empresa_Grupo";
    SELECT "ID_Rol" INTO v_r_sol FROM "CAF_Rol" WHERE "Codigo" = 'ROL_CAF_SOLICITANTE';
    SELECT "ID_Rol" INTO v_r_coo FROM "CAF_Rol" WHERE "Codigo" = 'ROL_CAF_COORDINADOR';
    SELECT "ID_Rol" INTO v_r_vig FROM "CAF_Rol" WHERE "Codigo" = 'ROL_CAF_VIGILANCIA';
    SELECT "ID_Catalogo_Zona_Acceso" INTO v_z FROM "Catalogo_Zona_Acceso" WHERE "Codigo" = 'OFICINAS_ADM' AND "ID_Catalogo_Sede" = v_ves;
    SELECT "ID_Catalogo_Motivo_Visita" INTO v_mot FROM "Catalogo_Motivo_Visita" WHERE "Codigo" = 'REUNION_COORDINACION';
    SELECT "ID_Catalogo_Tipo_Acceso" INTO v_ext FROM "Catalogo_Tipo_Acceso" WHERE "Codigo" = 'VISITA_EXTERNA';
    SELECT "ID_Catalogo_Tipo_Acceso" INTO v_t5 FROM "Catalogo_Tipo_Acceso" WHERE "Codigo" = 'INGRESO_FUERA_HORARIO';
    SELECT "ID_Tipo_Acceso_Paso_Aprobacion" INTO v_paso FROM "Tipo_Acceso_Paso_Aprobacion" WHERE "ID_Catalogo_Tipo_Acceso" = v_ext LIMIT 1;
    SELECT "ID_Catalogo_Tratamiento_Desviacion" INTO v_t_ret FROM "Catalogo_Tratamiento_Desviacion" WHERE "Codigo" = 'RETENCION_ELEMENTO';
    v_hoy := CAST(CURRENT_DATE AS TIMESTAMP) + INTERVAL '23 hours';

    INSERT INTO "Personal" ("ID_Tipo_Documento","DNI","Apellido_Paterno","Nombres","ID_Area","ID_Empresa","Email","UsuarioID_Create")
    VALUES (v_dni,'10101011','Resp','Atención',v_area,v_emp,'resp2@ejemplo.pe',0) RETURNING "ID_Personal" INTO v_per;
    INSERT INTO "CAF_Personal_Extension" ("ID_Personal","ID_Catalogo_Sede") VALUES (v_per, v_ves);
    CALL "ERP_USUARIO_CREAR"('carlos2@ejemplo.pe',  v_dni,'20100001','Solicitante','Uno','Carlos', NULL,'Ejemplo','S',0, v_u_sol,  v_cod, v_msg);
    CALL "ERP_USUARIO_CREAR"('roberto2@ejemplo.pe', v_dni,'20100003','Coordinador','Uno','Roberto',NULL,'Ejemplo','S',0, v_u_coo,  v_cod, v_msg);
    CALL "ERP_USUARIO_CREAR"('maria2@ejemplo.pe',   v_dni,'20100004','Vigilante','Uno','María',   NULL,'Ejemplo','S',0, v_u_vig,  v_cod, v_msg);
    CALL "ERP_USUARIO_CREAR"('nadie2@ejemplo.pe',   v_dni,'20100006','Sin','Rol','Nadie',         NULL,'Ejemplo','S',0, v_u_nada, v_cod, v_msg);
    CALL "ERP_USUARIO_CREAR"('otro2@ejemplo.pe',    v_dni,'20100008','Solicitante','Dos','Otro',  NULL,'Ejemplo','S',0, v_u_otro, v_cod, v_msg);
    CALL "ERP_USUARIO_LICENCIA_AGREGAR"(v_u_sol,  v_r_sol, v_ves, 0, v_ul, v_cod, v_msg);
    CALL "ERP_USUARIO_LICENCIA_AGREGAR"(v_u_coo,  v_r_coo, v_ves, 0, v_ul, v_cod, v_msg);
    CALL "ERP_USUARIO_LICENCIA_AGREGAR"(v_u_vig,  v_r_vig, v_ves, 0, v_ul, v_cod, v_msg);
    CALL "ERP_USUARIO_LICENCIA_AGREGAR"(v_u_otro, v_r_sol, v_ves, 0, v_ul, v_cod, v_msg);
    v_e := ARRAY[]::BIGINT[];
    FOR i IN 1..4 LOOP
        CALL "ERP_CAF_PERSONA_EXTERNA_CREAR"(v_dni, '7200' || LPAD(i::TEXT, 4, '0'), 'ApellidoEq' || i, 'Materno' || i, 'Nombre' || i, 0, v_resp, v_cod, v_msg);
        v_e := v_e || v_resp;
    END LOOP;
    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_ext, v_per, NULL, v_hoy, 'Energía Verde S.A.C.', v_mot, NULL, NULL, v_z::TEXT,
                                   v_e[1] || ',' || v_e[2] || ',' || v_e[3] || ',' || v_e[4], NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, v_u_sol, v_s1, v_cs1, v_cod, v_msg);
    PERFORM pg_temp.chk('Prep.: solicitud de visita externa con 4 personas', '100', v_cod::TEXT, v_msg);
    v_p1 := pg_temp.sp(v_s1, v_e[1]); v_p2 := pg_temp.sp(v_s1, v_e[2]); v_p3 := pg_temp.sp(v_s1, v_e[3]); v_p4 := pg_temp.sp(v_s1, v_e[4]);
    CALL "ERP_CAF_SOLICITUD_DECIDIR"(v_s1, v_paso, 'APROBADA', NULL, v_p1||','||v_p2||','||v_p3||','||v_p4, v_u_coo, v_cant, v_cod, v_msg);
    PERFORM pg_temp.chk('Prep.: personas aprobadas', '100', v_cod::TEXT, v_msg);

    -- ===================================================== A. SERIE ÚTIL
    PERFORM pg_temp.chk('Serie útil: «S/N» no sirve', '(nulo)', COALESCE("ERP_CAF_FN_SERIE_UTIL"('s/n'), '(nulo)'));
    PERFORM pg_temp.chk('Serie útil: «-» no sirve', '(nulo)', COALESCE("ERP_CAF_FN_SERIE_UTIL"('-'), '(nulo)'));
    PERFORM pg_temp.chk('Serie útil: muy corta no sirve', '(nulo)', COALESCE("ERP_CAF_FN_SERIE_UTIL"('AB1'), '(nulo)'));
    PERFORM pg_temp.chk('Serie útil: se normaliza a mayúsculas', 'PF1ABC99', "ERP_CAF_FN_SERIE_UTIL"(' pf1abc99 '));

    -- ===================================================== B. DECLARAR (solicitante)
    CALL "ERP_CAF_ITEM_DECLARAR"(v_p1, 'EQUIPO', 'laptop', 'lenovo', 'v15', 'pf1abc99', 1, NULL, 'GRUPO', NULL, v_u_sol, v_i1, v_cod, v_msg);
    PERFORM pg_temp.chk('Declarar equipo (solicitante)', '100', v_cod::TEXT, v_msg);
    PERFORM pg_temp.chk('Se guarda en mayúsculas', 'LAPTOP|LENOVO V15|PF1ABC99', pg_temp.q('SELECT "Nombre" || ''|'' || "Marca_Modelo" || ''|'' || "Serie" FROM "CAF_Persona_Item" WHERE "ID_Persona_Item" = ' || v_i1));
    PERFORM pg_temp.chk('Nace pendiente de conformidad, declarado en la solicitud', 'PENDIENTE|PENDIENTE|SOLICITUD', pg_temp.q('SELECT "Estado_Ingreso" || ''|'' || "Estado_Salida" || ''|'' || "Origen_Declaracion" FROM "CAF_Persona_Item" WHERE "ID_Persona_Item" = ' || v_i1));
    CALL "ERP_CAF_ITEM_DECLARAR"(v_p1, 'EQUIPO', 'Laptop', 'Lenovo', 'V15', 'PF1ABC99', 1, NULL, NULL, NULL, v_u_sol, v_id, v_cod, v_msg);
    PERFORM pg_temp.chk('Misma serie para la misma persona: se rechaza', '409', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_DECLARAR"(v_p1, 'EQUIPO', 'Laptop', 'Lenovo', 'V15', NULL, 1, NULL, NULL, NULL, v_u_sol, v_id, v_cod, v_msg);
    PERFORM pg_temp.chk('Equipo sin serie: se rechaza', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_DECLARAR"(v_p1, 'EQUIPO', 'Laptop', NULL, NULL, 'XYZ12345', 1, NULL, NULL, NULL, v_u_sol, v_id, v_cod, v_msg);
    PERFORM pg_temp.chk('Equipo sin marca ni modelo: se rechaza', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_DECLARAR"(v_p1, 'EQUIPO', '   ', 'Lenovo', 'MOD1', 'XYZ12345', 1, NULL, NULL, NULL, v_u_sol, v_id, v_cod, v_msg);
    PERFORM pg_temp.chk('Sin nombre: se rechaza', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_DECLARAR"(v_p1, 'MAQUINA', 'X', 'Y', 'MOD1', 'XYZ12345', 1, NULL, NULL, NULL, v_u_sol, v_id, v_cod, v_msg);
    PERFORM pg_temp.chk('Clase inválida', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_DECLARAR"(v_p1, 'HERRAMIENTA', 'Taladro', NULL, NULL, NULL, 0, NULL, NULL, NULL, v_u_sol, v_id, v_cod, v_msg);
    PERFORM pg_temp.chk('Herramienta con cantidad 0: se rechaza', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_DECLARAR"(v_p1, 'HERRAMIENTA', 'Taladro', NULL, NULL, NULL, 1, NULL, 'MIO', NULL, v_u_sol, v_id, v_cod, v_msg);
    PERFORM pg_temp.chk('Propietario inválido', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_DECLARAR"(v_p1, 'HERRAMIENTA', 'Taladro percutor', NULL, NULL, NULL, 3, 'Con maletín', NULL, NULL, v_u_sol, v_i2, v_cod, v_msg);
    PERFORM pg_temp.chk('Herramienta sin serie y con cantidad 3', '100', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_DECLARAR"(v_p1, 'HERRAMIENTA', 'Alicate', NULL, NULL, NULL, 2, NULL, NULL, NULL, v_u_sol, v_i3, v_cod, v_msg);
    PERFORM pg_temp.chk('Dos herramientas sin serie en la misma persona se permiten', '100', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_DECLARAR"(999999, 'EQUIPO', 'X', 'Y', 'MOD1', 'XYZ12345', 1, NULL, NULL, NULL, v_u_sol, v_id, v_cod, v_msg);
    PERFORM pg_temp.chk('Persona inexistente', '404', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_DECLARAR"(v_p1, 'EQUIPO', 'X', 'Y', 'MOD1', 'XYZ12345', 1, NULL, NULL, NULL, v_u_nada, v_id, v_cod, v_msg);
    PERFORM pg_temp.chk('Usuario sin rol: sin permiso', '101', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_DECLARAR"(v_p1, 'EQUIPO', 'X', 'Y', 'MOD1', 'XYZ12345', 1, NULL, NULL, NULL, v_u_otro, v_id, v_cod, v_msg);
    PERFORM pg_temp.chk('Otro solicitante (no es el dueño): sin permiso', '101', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_DECLARAR"(v_p1, 'EQUIPO', 'X', 'Y', 'MOD1', 'XYZ12345', 1, NULL, NULL, NULL, v_u_coo, v_id, v_cod, v_msg);
    PERFORM pg_temp.chk('Coordinador: solo lectura, no declara', '101', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_DECLARAR"(v_p1, 'EQUIPO', 'X', 'Y', 'MOD1', 'XYZ12345', 1, NULL, NULL, 5, v_u_sol, v_id, v_cod, v_msg);
    PERFORM pg_temp.chk('El inventario del Grupo no se usa en una visita externa', '400', v_cod::TEXT, v_msg);
    PERFORM pg_temp.chk('Catálogo propio: una fila para esa serie', '1', pg_temp.q('SELECT COUNT(*) FROM "CAF_Equipo_Conocido" WHERE "Serie" = ''PF1ABC99'' AND "Eliminado" = ''N'''));
    CALL "ERP_CAF_ITEM_DECLARAR"(v_p2, 'EQUIPO', 'Laptop', 'Lenovo', 'V15', 'PF1ABC99', 1, NULL, NULL, NULL, v_u_sol, v_i4, v_cod, v_msg);
    PERFORM pg_temp.chk('La misma serie en otra persona se permite', '100', v_cod::TEXT, v_msg);
    PERFORM pg_temp.chk('Catálogo: sigue una sola fila y suma usos', '1|2', pg_temp.q('SELECT COUNT(*) || ''|'' || MAX("Veces_Usado") FROM "CAF_Equipo_Conocido" WHERE "Serie" = ''PF1ABC99'' AND "Eliminado" = ''N'''));
    PERFORM pg_temp.chk('Catálogo: la herramienta sin serie también se aprende', '1', pg_temp.q('SELECT COUNT(*) FROM "CAF_Equipo_Conocido" WHERE "Clase" = ''HERRAMIENTA'' AND "Nombre" = ''TALADRO PERCUTOR'' AND "Serie" IS NULL'));
    PERFORM pg_temp.chk('Catálogo: sin datos de personas (solo origen declarado)', 'DECLARADO', pg_temp.q('SELECT "Origen" FROM "CAF_Equipo_Conocido" WHERE "Serie" = ''PF1ABC99'''));
    PERFORM pg_temp.chk('Bitácora: tres declaraciones de la persona 1', '3', pg_temp.q('SELECT COUNT(*) FROM "CAF_Evento" WHERE "Accion" = ''ITEM_DECLARAR'' AND "ID_Entidad" = ' || v_p1));

    -- ===================================================== C. LISTAR
    PERFORM pg_temp.chk('Listar (dueño): sus 4 ítems de la solicitud', '4', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_ITEM_LISTAR"(' || v_s1 || ', 0, ' || v_u_sol || ')'));
    PERFORM pg_temp.chk('Listar una persona', '3', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_ITEM_LISTAR"(' || v_s1 || ',' || v_p1 || ', ' || v_u_sol || ')'));
    PERFORM pg_temp.chk('Listar (Vigilancia) ve todo', '4', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_ITEM_LISTAR"(' || v_s1 || ', 0, ' || v_u_vig || ')'));
    PERFORM pg_temp.chk('Listar (Coordinador) ve todo, sin editar', '4|0', pg_temp.q('SELECT COUNT(*) || ''|'' || SUM(CASE WHEN "Puede_Editar" = ''Y'' THEN 1 ELSE 0 END) FROM "ERP_CAF_ITEM_LISTAR"(' || v_s1 || ', 0, ' || v_u_coo || ')'));
    PERFORM pg_temp.chk('Listar (dueño) puede editar', '4', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_ITEM_LISTAR"(' || v_s1 || ', 0, ' || v_u_sol || ') WHERE "Puede_Editar" = ''Y'''));
    PERFORM pg_temp.chk('Listar (otro solicitante) no ve nada', '0', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_ITEM_LISTAR"(' || v_s1 || ', 0, ' || v_u_otro || ')'));
    PERFORM pg_temp.chk('Listar (sin rol) no ve nada', '0', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_ITEM_LISTAR"(' || v_s1 || ', 0, ' || v_u_nada || ')'));

    -- ===================================================== D. BUSCAR
    PERFORM pg_temp.chk('Buscar con menos de 3 letras: nada', '0', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_EQUIPO_BUSCAR"(''pf'', ''EQUIPO'', ' || v_p1 || ', ' || v_u_sol || ')'));
    PERFORM pg_temp.chk('Buscar por inicio de serie (conocido)', 'CONOCIDO|1', pg_temp.q('SELECT MAX("Fuente") || ''|'' || COUNT(*) FROM "ERP_CAF_EQUIPO_BUSCAR"(''pf1abc'', ''EQUIPO'', ' || v_p3 || ', ' || v_u_vig || ')'));
    PERFORM pg_temp.chk('Buscar por los últimos caracteres de la serie', '1', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_EQUIPO_BUSCAR"(''bc99'', ''EQUIPO'', ' || v_p3 || ', ' || v_u_vig || ')'));
    PERFORM pg_temp.chk('Buscar por parte del nombre de una herramienta', '1', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_EQUIPO_BUSCAR"(''percut'', ''HERRAMIENTA'', ' || v_p3 || ', ' || v_u_vig || ')'));
    PERFORM pg_temp.chk('Buscar sin permiso: nada', '0', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_EQUIPO_BUSCAR"(''pf1abc'', ''EQUIPO'', ' || v_p3 || ', ' || v_u_nada || ')'));
    SELECT E."Serie", E."EquipoID", E."Codigo_Activo" INTO v_inv_serie, v_inv_id, v_inv_act FROM "TRIANONSATELITAL"."Inventario_Equipo" E
     WHERE E."Codigo_Tipo_Equipo" = '07' AND E."Eliminado" = 'NO' AND E."Serie" LIKE 'PF%' ORDER BY E."EquipoID" LIMIT 1;
    SELECT E."EquipoID" INTO v_inv_id2 FROM "TRIANONSATELITAL"."Inventario_Equipo" E
     WHERE E."Codigo_Tipo_Equipo" = '30' AND E."Eliminado" = 'NO' ORDER BY E."EquipoID" LIMIT 1;
    SELECT E."Codigo_Activo" INTO v_inv2_act FROM "TRIANONSATELITAL"."Inventario_Equipo" E WHERE E."EquipoID" = v_inv_id2;
    PERFORM pg_temp.chk('Prep.: hay un laptop en el espejo del inventario', 'S', CASE WHEN v_inv_serie IS NOT NULL AND v_inv_id2 IS NOT NULL THEN 'S' ELSE 'N' END);
    PERFORM pg_temp.chk('Visita externa: el inventario del Grupo NO se ofrece', '0', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_EQUIPO_BUSCAR"(''' || v_inv_serie || ''', ''EQUIPO'', ' || v_p3 || ', ' || v_u_vig || ')'));

    -- personal interno: ingreso fuera de horario (trabajador ficticio del seed 06)
    SELECT "UsuarioID" INTO v_demo_sol FROM "Usuario" WHERE "Email" = 'solicitante1.demo@trianon.test';
    INSERT INTO "CAF_Usuario_Rol" ("UsuarioID","ID_Rol","ID_Catalogo_Sede","UsuarioID_Create")
    SELECT v_demo_sol, R."ID_Rol", v_ves, 0 FROM "CAF_Rol" R WHERE R."Codigo" = 'ROL_CAF_SOLICITUD_FUERA_HORARIO';
    SELECT "ID_Personal" INTO v_pa FROM "Personal" WHERE "DNI" = '90000111';
    CALL "ERP_CAF_PERSONA_EXTERNA_CREAR"(v_dni, '72009999', 'Interno', 'Prueba', 'Equipos', 0, v_efh, v_cod, v_msg);
    CALL "ERP_CAF_FUERA_HORARIO_REGISTRAR"(v_pa, v_ves, v_demo_sol, v_efh, v_cod, v_msg);
    PERFORM pg_temp.chk('Prep.: trabajador como persona de fuera de horario', '100', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_SOLICITUD_CREAR"(v_ves, v_t5, NULL, NULL, CAST(CURRENT_DATE AS TIMESTAMP) + INTERVAL '2 days 23 hours', 'TRIANON', v_mot, NULL, NULL, v_z::TEXT, v_efh::TEXT, NULL, NULL, 'N', NULL, NULL, NULL, NULL, NULL, v_demo_sol, v_sf, v_cs, v_cod, v_msg);
    PERFORM pg_temp.chk('Prep.: solicitud de fuera de horario', '100', v_cod::TEXT, v_msg);
    v_pf := pg_temp.sp(v_sf, v_efh);
    PERFORM pg_temp.chk('Fuera de horario: se ofrece el equipo del inventario (por serie)', 'INVENTARIO|1', pg_temp.q('SELECT MAX("Fuente") || ''|'' || COUNT(*) FROM "ERP_CAF_EQUIPO_BUSCAR"(''' || v_inv_serie || ''', ''EQUIPO'', ' || v_pf || ', ' || v_demo_sol || ')'));
    PERFORM pg_temp.chk('Inventario: por los últimos caracteres de la serie', '1', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_EQUIPO_BUSCAR"(''' || RIGHT(v_inv_serie, 5) || ''', ''EQUIPO'', ' || v_pf || ', ' || v_demo_sol || ') WHERE "ID_Inventario" = ' || v_inv_id));
    PERFORM pg_temp.chk('Inventario: por el código de activo', '1', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_EQUIPO_BUSCAR"(''' || v_inv_act || ''', ''EQUIPO'', ' || v_pf || ', ' || v_demo_sol || ') WHERE "ID_Inventario" = ' || v_inv_id));
    PERFORM pg_temp.chk('Inventario: se devuelve el tipo como nombre y la marca con el modelo', 'LAPTOP', pg_temp.q('SELECT "Nombre" FROM "ERP_CAF_EQUIPO_BUSCAR"(''' || v_inv_act || ''', ''EQUIPO'', ' || v_pf || ', ' || v_demo_sol || ') WHERE "ID_Inventario" = ' || v_inv_id));
    PERFORM pg_temp.chk('Inventario: un tipo fuera de la lista (switch) no se ofrece', '0', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_EQUIPO_BUSCAR"(''TEG-448'', ''EQUIPO'', ' || v_pf || ', ' || v_demo_sol || ')'));
    PERFORM pg_temp.chk('Inventario: un equipo dado de baja no se ofrece', '0', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_EQUIPO_BUSCAR"(''iphone 13'', ''EQUIPO'', ' || v_pf || ', ' || v_demo_sol || ')'));
    PERFORM pg_temp.chk('Inventario: las herramientas no lo usan', '0', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_EQUIPO_BUSCAR"(''' || v_inv_serie || ''', ''HERRAMIENTA'', ' || v_pf || ', ' || v_demo_sol || ')'));
    UPDATE "CAF_Parametro" SET "Valor" = '99' WHERE "Clave" = 'EQUIPO_TIPOS_INVENTARIO';
    PERFORM pg_temp.chk('Inventario: el parámetro limita los tipos ofrecidos', '0', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_EQUIPO_BUSCAR"(''' || v_inv_serie || ''', ''EQUIPO'', ' || v_pf || ', ' || v_demo_sol || ')'));
    UPDATE "CAF_Parametro" SET "Valor" = '03,05,06,07,08,10,14,15,16,17,21,22,23,24,26,30,31,32,33' WHERE "Clave" = 'EQUIPO_TIPOS_INVENTARIO';
    CALL "ERP_CAF_PARAMETRO_GUARDAR"('EQUIPO_TIPOS_INVENTARIO', 'abc', v_u_coo, v_cod, v_msg);
    PERFORM pg_temp.chk('Parámetro de tipos: texto inválido', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_PARAMETRO_GUARDAR"('EQUIPO_TIPOS_INVENTARIO', '7,14', v_u_coo, v_cod, v_msg);
    PERFORM pg_temp.chk('Parámetro de tipos: sin ceros a la izquierda', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_PARAMETRO_GUARDAR"('EQUIPO_TIPOS_INVENTARIO', '07,14', v_u_coo, v_cod, v_msg);
    PERFORM pg_temp.chk('Parámetro de tipos: válido', '100', v_cod::TEXT, v_msg);
    UPDATE "CAF_Parametro" SET "Valor" = '03,05,06,07,08,10,14,15,16,17,21,22,23,24,26,30,31,32,33' WHERE "Clave" = 'EQUIPO_TIPOS_INVENTARIO';
    CALL "ERP_CAF_ITEM_DECLARAR"(v_pf, 'EQUIPO', 'Laptop', 'Lenovo', 'V15', v_inv_serie, 1, NULL, 'GRUPO', 999999, v_demo_sol, v_id, v_cod, v_msg);
    PERFORM pg_temp.chk('Inventario inexistente', '404', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_DECLARAR"(v_pf, 'HERRAMIENTA', 'Taladro', NULL, NULL, NULL, 1, NULL, NULL, v_inv_id, v_demo_sol, v_id, v_cod, v_msg);
    PERFORM pg_temp.chk('Una herramienta no sale del inventario', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_DECLARAR"(v_pf, 'EQUIPO', 'Laptop', 'Lenovo', 'V15', v_inv_serie, 1, NULL, 'GRUPO', v_inv_id, v_demo_sol, v_id, v_cod, v_msg);
    PERFORM pg_temp.chk('Declarar un equipo del inventario (personal interno)', '100', v_cod::TEXT, v_msg);
    PERFORM pg_temp.chk('Se copia al catálogo propio con su origen y su código de activo', 'INVENTARIO|' || v_inv_act, pg_temp.q('SELECT "Origen" || ''|'' || "Codigo_Activo" FROM "CAF_Equipo_Conocido" WHERE "ID_Inventario" = ' || v_inv_id));
    PERFORM pg_temp.chk('Después de usarlo sale como conocido y no repetido del inventario', 'CONOCIDO|1', pg_temp.q('SELECT MAX("Fuente") || ''|'' || COUNT(*) FROM "ERP_CAF_EQUIPO_BUSCAR"(''' || v_inv_serie || ''', ''EQUIPO'', ' || v_pf || ', ' || v_demo_sol || ')'));
    PERFORM pg_temp.chk('Ahora también lo encuentran los de visita externa (catálogo propio)', 'CONOCIDO|1', pg_temp.q('SELECT MAX("Fuente") || ''|'' || COUNT(*) FROM "ERP_CAF_EQUIPO_BUSCAR"(''' || v_inv_serie || ''', ''EQUIPO'', ' || v_p3 || ', ' || v_u_vig || ')'));

    -- búsqueda previa (el asistente «Nueva solicitud» aún no tiene personas guardadas)
    PERFORM pg_temp.chk('Previo: visita externa solo ve lo conocido', 'CONOCIDO|1', pg_temp.q('SELECT MAX("Fuente") || ''|'' || COUNT(*) FROM "ERP_CAF_EQUIPO_BUSCAR_PREVIO"(''pf1abc'', ''EQUIPO'', ' || v_ext || ', ' || v_ves || ', ' || v_u_sol || ')'));
    PERFORM pg_temp.chk('Previo: fuera de horario ve también el inventario', 'INVENTARIO', pg_temp.q('SELECT MAX("Fuente") FROM "ERP_CAF_EQUIPO_BUSCAR_PREVIO"(''' || v_inv2_act || ''', ''EQUIPO'', ' || v_t5 || ', ' || v_ves || ', ' || v_demo_sol || ')'));
    PERFORM pg_temp.chk('Previo: sin ser solicitante no ve nada', '0', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_EQUIPO_BUSCAR_PREVIO"(''pf1abc'', ''EQUIPO'', ' || v_ext || ', ' || v_ves || ', ' || v_u_nada || ')'));

    -- ===================================================== E. CONFORMIDAD, ACTUALIZAR, QUITAR
    CALL "ERP_CAF_ITEM_CONFORMIDAD"(v_p1, v_i1, v_u_sol, v_cod, v_msg);
    PERFORM pg_temp.chk('Conformidad: el solicitante no la da', '101', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_CONFORMIDAD"(v_p1, v_i4, v_u_vig, v_cod, v_msg);
    PERFORM pg_temp.chk('Conformidad: el ítem es de otra persona', '404', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_CONFORMIDAD"(v_p1, v_i1, v_u_vig, v_cod, v_msg);
    PERFORM pg_temp.chk('Conformidad de un ítem (Vigilancia)', '100', v_cod::TEXT, v_msg);
    PERFORM pg_temp.chk('El ítem queda conforme con su fecha y usuario', 'CONFORME|' || v_u_vig, pg_temp.q('SELECT "Estado_Ingreso" || ''|'' || "ID_Usuario_Conformidad" FROM "CAF_Persona_Item" WHERE "ID_Persona_Item" = ' || v_i1));
    CALL "ERP_CAF_ITEM_ACTUALIZAR"(v_i1, 'Laptop', 'Lenovo', 'V15 G5', 'PF1ABC99', 1, NULL, 'GRUPO', v_u_vig, v_cod, v_msg);
    PERFORM pg_temp.chk('Corregir un ítem conforme', '100', v_cod::TEXT, v_msg);
    PERFORM pg_temp.chk('Corregir lo devuelve a pendiente de conformidad', 'PENDIENTE', pg_temp.q('SELECT "Estado_Ingreso" FROM "CAF_Persona_Item" WHERE "ID_Persona_Item" = ' || v_i1));
    CALL "ERP_CAF_ITEM_ACTUALIZAR"(v_i1, 'Laptop', 'Lenovo', 'V15 G5', 'PF1ABC99', 1, NULL, 'GRUPO', v_u_nada, v_cod, v_msg);
    PERFORM pg_temp.chk('Corregir sin permiso', '101', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_ACTUALIZAR"(v_i1, 'Laptop', NULL, NULL, 'PF1ABC99', 1, NULL, NULL, v_u_vig, v_cod, v_msg);
    PERFORM pg_temp.chk('Corregir un equipo sin marca: se rechaza', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_ACTUALIZAR"(v_i3, 'Alicate', NULL, NULL, NULL, 5, NULL, NULL, v_u_sol, v_cod, v_msg);
    PERFORM pg_temp.chk('Corregir la cantidad de una herramienta', '5', pg_temp.q('SELECT "Cantidad" FROM "CAF_Persona_Item" WHERE "ID_Persona_Item" = ' || v_i3));
    CALL "ERP_CAF_ITEM_DECLARAR"(v_p1, 'EQUIPO', 'Tablet', 'Samsung', 'Tab A9', 'R9TX0001', 1, NULL, NULL, NULL, v_u_vig, v_i5, v_cod, v_msg);
    PERFORM pg_temp.chk('Vigilancia declara un equipo en la puerta', '100|PORTERIA', v_cod || '|' || pg_temp.q('SELECT "Origen_Declaracion" FROM "CAF_Persona_Item" WHERE "ID_Persona_Item" = ' || v_i5), v_msg);
    CALL "ERP_CAF_ITEM_QUITAR"(v_i5, v_u_otro, v_cod, v_msg);
    PERFORM pg_temp.chk('Quitar sin permiso', '101', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_QUITAR"(v_i5, v_u_vig, v_cod, v_msg);
    PERFORM pg_temp.chk('Quitar un ítem (Vigilancia)', '100', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_QUITAR"(v_i5, v_u_vig, v_cod, v_msg);
    PERFORM pg_temp.chk('Quitar de nuevo: ya no existe', '404', v_cod::TEXT, v_msg);
    PERFORM pg_temp.chk('Quitar es borrado lógico', 'Y', pg_temp.q('SELECT "Eliminado" FROM "CAF_Persona_Item" WHERE "ID_Persona_Item" = ' || v_i5));

    -- ===================================================== F. EL INGRESO SE DETIENE HASTA LA CONFORMIDAD Y LA FIRMA
    CALL "ERP_CAF_PORTERIA_INGRESO_REGISTRAR"(v_p1, pg_temp.items(v_p1, 'INGRESO', 'Y', 'Y', ''), 'Y', 'Y', NULL, NULL, NULL, NULL, NULL, NULL, NULL, v_u_vig, v_reg, v_des, v_res, v_cod, v_msg);
    PERFORM pg_temp.chk('Ingreso con ítems sin conformidad: se detiene', '101', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_CONFORMIDAD"(v_p1, 0, v_u_vig, v_cod, v_msg);
    PERFORM pg_temp.chk('Conformidad de todos los pendientes', '100', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_CONFORMIDAD"(v_p1, 0, v_u_vig, v_cod, v_msg);
    PERFORM pg_temp.chk('Conformidad otra vez: nada pendiente', '409', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_PORTERIA_INGRESO_REGISTRAR"(v_p1, pg_temp.items(v_p1, 'INGRESO', 'Y', 'Y', ''), 'Y', 'Y', NULL, NULL, NULL, NULL, NULL, NULL, NULL, v_u_vig, v_reg, v_des, v_res, v_cod, v_msg);
    PERFORM pg_temp.chk('Ingreso sin firma: se detiene', '101', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_FIRMAR"(v_p1, 'INGRESO', 'hola', v_u_vig, v_cod, v_msg);
    PERFORM pg_temp.chk('Firma que no es una imagen', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_FIRMAR"(v_p1, 'INGRESO', pg_temp.firma(), v_u_sol, v_cod, v_msg);
    PERFORM pg_temp.chk('Firma: solo Vigilancia', '101', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_FIRMAR"(v_p1, 'SALIDA', pg_temp.firma(), v_u_vig, v_cod, v_msg);
    PERFORM pg_temp.chk('Firma de salida con la persona aún sin ingresar', '409', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_FIRMAR"(v_p1, 'OTRO', pg_temp.firma(), v_u_vig, v_cod, v_msg);
    PERFORM pg_temp.chk('Firma con momento inválido', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_FIRMAR"(v_p1, 'INGRESO', pg_temp.firma(), v_u_vig, v_cod, v_msg);
    PERFORM pg_temp.chk('Firma de ingreso (Vigilancia)', '100', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_PORTERIA_INGRESO_REGISTRAR"(v_p1, pg_temp.items(v_p1, 'INGRESO', 'N', 'N', ''), 'N', 'N', NULL, NULL, NULL, NULL, NULL, NULL, NULL, v_u_vig, v_reg, v_des, v_res, v_cod, v_msg);
    PERFORM pg_temp.chk('Ingreso diciendo que no trae nada teniendo equipos declarados: se rechaza', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_PORTERIA_INGRESO_REGISTRAR"(v_p1, pg_temp.items(v_p1, 'INGRESO', 'Y', 'N', ''), 'Y', 'N', NULL, NULL, NULL, NULL, NULL, NULL, NULL, v_u_vig, v_reg, v_des, v_res, v_cod, v_msg);
    PERFORM pg_temp.chk('Ingreso olvidando las herramientas declaradas: se rechaza', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_PORTERIA_INGRESO_REGISTRAR"(v_p1, pg_temp.items(v_p1, 'INGRESO', 'Y', 'Y', ''), 'Y', 'Y', NULL, NULL, NULL, NULL, NULL, NULL, NULL, v_u_vig, v_reg, v_des, v_res, v_cod, v_msg);
    PERFORM pg_temp.chk('Ingreso con todo conforme y firmado (sin respaldo en papel: la lista lo reemplaza)', '100|INGRESA', v_cod || '|' || COALESCE(v_res, ''), v_msg);
    CALL "ERP_CAF_ITEM_DECLARAR"(v_p1, 'EQUIPO', 'Tablet', 'Samsung', 'MOD1', 'R9TX0002', 1, NULL, NULL, NULL, v_u_vig, v_id, v_cod, v_msg);
    PERFORM pg_temp.chk('Con la persona dentro ya no se declaran ítems', '409', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_CONFORMIDAD"(v_p1, 0, v_u_vig, v_cod, v_msg);
    PERFORM pg_temp.chk('Con la persona dentro ya no se da conformidad', '409', v_cod::TEXT, v_msg);

    -- ===================================================== G. SALIDA: COTEJO, FIRMA Y DESVIACIÓN
    CALL "ERP_CAF_PORTERIA_SALIDA_REGISTRAR"(v_p1, pg_temp.items(v_p1, 'SALIDA', 'Y', 'Y', ''), NULL, NULL, NULL, NULL, NULL, NULL, NULL, v_u_vig, v_reg, v_des, v_res, v_cod, v_msg);
    PERFORM pg_temp.chk('Salida sin cotejar los ítems: se detiene', '101', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_COTEJAR"(v_p1, 0, 'Y', v_u_sol, v_cod, v_msg);
    PERFORM pg_temp.chk('Cotejo: el solicitante no lo hace', '101', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_COTEJAR"(v_p1, 0, 'X', v_u_vig, v_cod, v_msg);
    PERFORM pg_temp.chk('Cotejo con respuesta inválida', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_COTEJAR"(v_p1, v_i1, 'Y', v_u_vig, v_cod, v_msg);
    PERFORM pg_temp.chk('Cotejo del equipo: se presenta', '100', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_COTEJAR"(v_p1, 0, 'N', v_u_vig, v_cod, v_msg);
    PERFORM pg_temp.chk('Cotejo de lo que falta: no se presenta', '100', v_cod::TEXT, v_msg);
    PERFORM pg_temp.chk('Estados de salida del equipo y de la herramienta', 'PRESENTADO|NO_PRESENTADO', pg_temp.q('SELECT (SELECT "Estado_Salida" FROM "CAF_Persona_Item" WHERE "ID_Persona_Item" = ' || v_i1 || ') || ''|'' || (SELECT "Estado_Salida" FROM "CAF_Persona_Item" WHERE "ID_Persona_Item" = ' || v_i2 || ')'));
    CALL "ERP_CAF_PORTERIA_SALIDA_REGISTRAR"(v_p1, pg_temp.items(v_p1, 'SALIDA', 'Y', 'Y', ''), NULL, NULL, NULL, NULL, NULL, NULL, NULL, v_u_vig, v_reg, v_des, v_res, v_cod, v_msg);
    PERFORM pg_temp.chk('Salida sin la firma de salida: se detiene', '101', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_FIRMAR"(v_p1, 'SALIDA', pg_temp.firma(), v_u_vig, v_cod, v_msg);
    PERFORM pg_temp.chk('Firma de salida', '100', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_PORTERIA_SALIDA_REGISTRAR"(v_p1, pg_temp.items(v_p1, 'SALIDA', 'Y', 'Y', ''), NULL, NULL, NULL, NULL, NULL, NULL, NULL, v_u_vig, v_reg, v_des, v_res, v_cod, v_msg);
    PERFORM pg_temp.chk('Ítem que no se presenta y checklist todo cumplido: exige la desviación', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_PORTERIA_SALIDA_REGISTRAR"(v_p1, pg_temp.items(v_p1, 'SALIDA', 'Y', 'Y', 'SAL_SIN_ELEMENTOS'), NULL, 'No presenta el taladro y el alicate.', v_u_coo, v_t_ret, NULL, NULL, NULL, v_u_vig, v_reg, v_des, v_res, v_cod, v_msg);
    PERFORM pg_temp.chk('Salida con desviación: se retiene el elemento', '100|SALE_RETIENE_ELEMENTO', v_cod || '|' || COALESCE(v_res, ''), v_msg);
    PERFORM pg_temp.chk('La persona quedó como salió', 'SALIO', pg_temp.q('SELECT "Estado" FROM "CAF_Solicitud_Persona" WHERE "ID_Solicitud_Persona" = ' || v_p1));
    PERFORM pg_temp.chk('Se creó la desviación', '1', pg_temp.q('SELECT COUNT(*) FROM "CAF_Desviacion" WHERE "ID_Registro_Acceso" = ' || v_reg));
    PERFORM pg_temp.chk('Bitácora del flujo (2 conformidades, 2 cotejos, 2 firmas)', '6', pg_temp.q('SELECT COUNT(*) FROM "CAF_Evento" WHERE "Entidad" = ''SOLICITUD_PERSONA'' AND "ID_Entidad" = ' || v_p1 || ' AND "Accion" IN (''ITEM_CONFORMIDAD'',''ITEM_COTEJO'',''ITEM_FIRMA'')'));

    -- ===================================================== H. CAMINO FELIZ DE OTRA PERSONA
    CALL "ERP_CAF_ITEM_DECLARAR"(v_p3, 'EQUIPO', 'Celular', 'Samsung', 'Galaxy A36', 'RFGYB3AVQPF', 1, NULL, 'PERSONAL', NULL, v_u_vig, v_i1, v_cod, v_msg);
    PERFORM pg_temp.chk('Camino feliz: Vigilancia declara en la puerta', '100', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_CONFORMIDAD"(v_p3, 0, v_u_vig, v_cod, v_msg);
    CALL "ERP_CAF_ITEM_FIRMAR"(v_p3, 'INGRESO', pg_temp.firma(), v_u_vig, v_cod, v_msg);
    CALL "ERP_CAF_PORTERIA_INGRESO_REGISTRAR"(v_p3, pg_temp.items(v_p3, 'INGRESO', 'Y', 'N', ''), 'Y', 'N', NULL, NULL, NULL, NULL, NULL, NULL, NULL, v_u_vig, v_reg, v_des, v_res, v_cod, v_msg);
    PERFORM pg_temp.chk('Camino feliz: ingreso', '100|INGRESA', v_cod || '|' || COALESCE(v_res, ''), v_msg);
    CALL "ERP_CAF_ITEM_COTEJAR"(v_p3, 0, 'Y', v_u_vig, v_cod, v_msg);
    CALL "ERP_CAF_ITEM_FIRMAR"(v_p3, 'SALIDA', pg_temp.firma(), v_u_vig, v_cod, v_msg);
    CALL "ERP_CAF_PORTERIA_SALIDA_REGISTRAR"(v_p3, pg_temp.items(v_p3, 'SALIDA', 'Y', 'N', ''), NULL, NULL, NULL, NULL, NULL, NULL, NULL, v_u_vig, v_reg, v_des, v_res, v_cod, v_msg);
    PERFORM pg_temp.chk('Camino feliz: salida sin desviación', '100|SALE', v_cod || '|' || COALESCE(v_res, ''), v_msg);

    -- ===================================================== I. QUIEN NO TRAE NADA NO CAMBIA
    CALL "ERP_CAF_PORTERIA_INGRESO_REGISTRAR"(v_p4, pg_temp.items(v_p4, 'INGRESO', 'N', 'N', ''), 'N', 'N', NULL, NULL, NULL, NULL, NULL, NULL, NULL, v_u_vig, v_reg, v_des, v_res, v_cod, v_msg);
    PERFORM pg_temp.chk('Sin ítems declarados el ingreso funciona como siempre', '100|INGRESA', v_cod || '|' || COALESCE(v_res, ''), v_msg);
    -- ===================================================== J. EDITOR DE ACTIVOS (LIC_CAF_ITEMS_EDITAR), VISTA (LIC_CAF_ITEMS_VER) Y FIRMA OPCIONAL
    -- El rol del editor aún no existe en el sistema: la prueba arma uno solo con la licencia (se deshace con el ROLLBACK).
    SELECT "ID_Licencia" INTO v_lic FROM "CAF_GOVERNANCE"."Catalogo_Licencia" WHERE "Codigo" = 'LIC_CAF_ITEMS_EDITAR';
    INSERT INTO "CAF_Rol" ("Codigo","Descripcion","Modulo","Orden","UsuarioID_Create") VALUES ('ROL_PRUEBA_EDITOR_ITEMS', 'Prueba', 'CAF', 99, 0) RETURNING "ID_Rol" INTO v_r_edi;
    INSERT INTO "CAF_Rol_Licencia" ("ID_Rol","ID_Licencia","UsuarioID_Create") VALUES (v_r_edi, v_lic, 0);
    CALL "ERP_USUARIO_CREAR"('editor2@ejemplo.pe', v_dni,'20100009','Editor','Activos','Ernesto', NULL,'Ejemplo','S',0, v_u_edi, v_cod, v_msg);
    CALL "ERP_USUARIO_LICENCIA_AGREGAR"(v_u_edi, v_r_edi, v_ves, 0, v_ul, v_cod, v_msg);
    PERFORM pg_temp.chk('Licencias nuevas: el Coordinador tiene VER y no EDITAR', 'Y|N', "ERP_CAF_FN_USUARIO_TIENE_PERMISO"(v_u_coo, 'LIC_CAF_ITEMS_VER', v_ves) || '|' || "ERP_CAF_FN_USUARIO_TIENE_PERMISO"(v_u_coo, 'LIC_CAF_ITEMS_EDITAR', v_ves));
    CALL "ERP_CAF_ITEM_DECLARAR"(v_p4, 'EQUIPO', 'Laptop', 'Dell', 'Latitude', 'DL778899', 1, NULL, 'GRUPO', NULL, v_u_coo, v_id, v_cod, v_msg);
    PERFORM pg_temp.chk('Coordinador que solo aprueba: no declara ítems', '101', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_DECLARAR"(v_p4, 'EQUIPO', 'Laptop', 'Dell', 'Latitude', 'DL778899', 1, NULL, 'GRUPO', NULL, v_u_sol, v_id, v_cod, v_msg);
    PERFORM pg_temp.chk('Solicitante: con la persona dentro ya no declara', '409', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_DECLARAR"(v_p4, 'EQUIPO', 'Laptop', 'Dell', 'Latitude', 'DL778899', 1, NULL, 'GRUPO', NULL, v_u_edi, v_id, v_cod, v_msg);
    PERFORM pg_temp.chk('Editor de activos: declara con la persona dentro', '100', v_cod::TEXT, v_msg);
    PERFORM pg_temp.chk('El ítem del editor queda como declarado en portería, pendiente de conformidad', 'PORTERIA|PENDIENTE', pg_temp.q('SELECT "Origen_Declaracion" || ''|'' || "Estado_Ingreso" FROM "CAF_Persona_Item" WHERE "ID_Persona_Item" = ' || v_id));
    CALL "ERP_CAF_ITEM_ACTUALIZAR"(v_id, 'Laptop', 'Dell', 'Latitude 5420', 'DL778899', 1, NULL, 'GRUPO', v_u_edi, v_cod, v_msg);
    PERFORM pg_temp.chk('Editor de activos: modifica', '100', v_cod::TEXT, v_msg);
    PERFORM pg_temp.chk('El coordinador que solo aprueba ve la lista', '1', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_ITEM_LISTAR"(' || v_s1 || ', ' || v_p4 || ', ' || v_u_coo || ')'));
    PERFORM pg_temp.chk('...pero no puede editarla', 'N', pg_temp.q('SELECT MAX("Puede_Editar") FROM "ERP_CAF_ITEM_LISTAR"(' || v_s1 || ', ' || v_p4 || ', ' || v_u_coo || ')'));
    PERFORM pg_temp.chk('...y el editor sí', 'Y', pg_temp.q('SELECT MAX("Puede_Editar") FROM "ERP_CAF_ITEM_LISTAR"(' || v_s1 || ', ' || v_p4 || ', ' || v_u_edi || ')'));
    CALL "ERP_CAF_ITEM_QUITAR"(v_id, v_u_coo, v_cod, v_msg);
    PERFORM pg_temp.chk('Coordinador que solo aprueba: no retira', '101', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_PORTERIA_SALIDA_REGISTRAR"(v_p4, pg_temp.items(v_p4, 'SALIDA', 'N', 'N', ''), NULL, NULL, NULL, NULL, NULL, NULL, NULL, v_u_vig, v_reg, v_des, v_res, v_cod, v_msg);
    PERFORM pg_temp.chk('Salida con un ítem agregado adentro sin conformidad: se detiene', '101', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_CONFORMIDAD"(v_p4, 0, v_u_vig, v_cod, v_msg);
    PERFORM pg_temp.chk('Vigilancia da conformidad con la persona dentro', '100', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_COTEJAR"(v_p4, 0, 'Y', v_u_vig, v_cod, v_msg);
    CALL "ERP_CAF_ITEM_FIRMAR"(v_p4, 'SALIDA', pg_temp.firma(), v_u_vig, v_cod, v_msg);
    PERFORM pg_temp.chk('Ver firmas: el coordinador que solo aprueba las ve', '1', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_ITEM_FIRMAS"(' || v_p4 || ', ' || v_u_coo || ')'));
    PERFORM pg_temp.chk('Ver firmas: el solicitante no', '0', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_ITEM_FIRMAS"(' || v_p4 || ', ' || v_u_sol || ')'));
    PERFORM pg_temp.chk('Firma requerida por defecto', 'Y', pg_temp.q('SELECT "Requerida" FROM "ERP_CAF_ITEM_FIRMA_REQUERIDA"()'));
    CALL "ERP_CAF_PARAMETRO_GUARDAR"('ITEMS_FIRMA_REQUERIDA', 'X', v_u_coo, v_cod, v_msg);
    PERFORM pg_temp.chk('Parámetro de firma: valor inválido', '400', v_cod::TEXT, v_msg);
    UPDATE "CAF_Parametro" SET "Valor" = 'N' WHERE "Clave" = 'ITEMS_FIRMA_REQUERIDA';
    PERFORM pg_temp.chk('Firma opcional: el parámetro lo indica', 'N', pg_temp.q('SELECT "Requerida" FROM "ERP_CAF_ITEM_FIRMA_REQUERIDA"()'));
    DELETE FROM "CAF_Persona_Firma" WHERE "ID_Solicitud_Persona" = v_p4;
    CALL "ERP_CAF_PORTERIA_SALIDA_REGISTRAR"(v_p4, pg_temp.items(v_p4, 'SALIDA', 'N', 'N', ''), NULL, NULL, NULL, NULL, NULL, NULL, NULL, v_u_vig, v_reg, v_des, v_res, v_cod, v_msg);
    PERFORM pg_temp.chk('Con la firma opcional, la salida no la exige', '100|SALE', v_cod || '|' || COALESCE(v_res, ''), v_msg);
    UPDATE "CAF_Parametro" SET "Valor" = 'Y' WHERE "Clave" = 'ITEMS_FIRMA_REQUERIDA';

    -- ===================================================== K. REPETIR LOS ÍTEMS DE LA ÚLTIMA VISITA Y BUSCAR POR EL FINAL DEL CÓDIGO DE ACTIVO
    -- Otra visita de la misma persona (se clona su fila en la solicitud de fuera de horario; se deshace con el ROLLBACK).
    INSERT INTO "CAF_Solicitud_Persona"
    SELECT (jsonb_populate_record(NULL::"CAF_Solicitud_Persona", to_jsonb(r) || jsonb_build_object('ID_Solicitud_Persona', (SELECT MAX("ID_Solicitud_Persona") + 1 FROM "CAF_Solicitud_Persona"), 'ID_Solicitud', v_sf, 'Estado', 'ESPERADA'))).*
      FROM "CAF_Solicitud_Persona" r WHERE r."ID_Solicitud_Persona" = v_p4
    RETURNING "ID_Solicitud_Persona" INTO v_n;
    PERFORM pg_temp.chk('Última visita: se ofrece lo declarado antes (Vigilancia)', '1', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_ITEM_ULTIMOS"(' || v_n || ', ' || v_u_vig || ')'));
    PERFORM pg_temp.chk('Última visita: el coordinador que solo aprueba no la ve', '0', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_ITEM_ULTIMOS"(' || v_n || ', ' || v_u_coo || ')'));
    CALL "ERP_CAF_ITEM_DECLARAR"(v_n, 'EQUIPO', 'Laptop', 'Dell', 'Latitude 5420', 'DL778899', 1, NULL, 'GRUPO', NULL, v_u_vig, v_id, v_cod, v_msg);
    PERFORM pg_temp.chk('Última visita: se repite el equipo con las mismas reglas', '100', v_cod::TEXT, v_msg);
    PERFORM pg_temp.chk('Última visita: ya no se ofrece lo que ya está declarado', '0', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_ITEM_ULTIMOS"(' || v_n || ', ' || v_u_vig || ')'));
    PERFORM pg_temp.chk('Búsqueda por el final del código de activo', 'INVENTARIO', pg_temp.q('SELECT MAX("Fuente") FROM "ERP_CAF_EQUIPO_BUSCAR_PREVIO"(''' || RIGHT(v_inv2_act, 4) || ''', ''EQUIPO'', ' || v_t5 || ', ' || v_ves || ', ' || v_demo_sol || ')'));

    -- ===================================================== L. SALIDA FORZADA (con ítems sin cotejar, solo Vigilancia, queda en el historial)
    UPDATE "CAF_Solicitud_Persona" SET "Estado" = 'DENTRO', "Fecha_Hora_Ingreso" = CURRENT_TIMESTAMP - INTERVAL '1 hour' WHERE "ID_Solicitud_Persona" = v_n;
    UPDATE "CAF_Persona_Item" SET "Estado_Ingreso" = 'CONFORME', "Fecha_Conformidad" = CURRENT_TIMESTAMP - INTERVAL '50 minutes' WHERE "ID_Solicitud_Persona" = v_n AND "Estado_Ingreso" = 'PENDIENTE';
    INSERT INTO "CAF_Persona_Item" ("ID_Solicitud_Persona","Clase","Nombre","Cantidad","Origen_Declaracion","Estado_Ingreso","Estado_Salida","Fecha_Conformidad","UsuarioID_Create")
    VALUES (v_n, 'EQUIPO', 'Proyector', 1, 'SOLICITUD', 'CONFORME', 'PENDIENTE', CURRENT_TIMESTAMP - INTERVAL '50 minutes', 0),
           (v_n, 'HERRAMIENTA', 'Amoladora', 2, 'SOLICITUD', 'CONFORME', 'PENDIENTE', CURRENT_TIMESTAMP - INTERVAL '50 minutes', 0);
    CALL "ERP_CAF_PORTERIA_SALIDA_REGISTRAR"(v_n, pg_temp.items(v_n, 'SALIDA', 'N', 'N', ''), NULL, NULL, NULL, NULL, NULL, NULL, NULL, v_u_vig, v_reg, v_des, v_res, v_cod, v_msg);
    PERFORM pg_temp.chk('Salida normal con ítems sin cotejar: se detiene', '101', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_PORTERIA_SALIDA_FORZAR"(v_n, pg_temp.items(v_n, 'SALIDA', 'N', 'N', ''), NULL, NULL, NULL, NULL, NULL, NULL, NULL, v_u_sol, v_reg, v_des, v_res, v_cod, v_msg);
    PERFORM pg_temp.chk('Salida forzada: el solicitante no puede', '101', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_PORTERIA_SALIDA_FORZAR"(v_n, '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, v_u_vig, v_reg, v_des, v_res, v_cod, v_msg);
    PERFORM pg_temp.chk('Salida forzada con el checklist incompleto: se rechaza', '400', v_cod::TEXT, v_msg);
    PERFORM pg_temp.chk('...y no deja nada omitido (se deshace)', '0|0', pg_temp.q('SELECT (SELECT COUNT(*) FROM "CAF_Persona_Item" WHERE "ID_Solicitud_Persona" = ' || v_n || ' AND "Estado_Salida" = ''OMITIDO'') || ''|'' || (SELECT COUNT(*) FROM "CAF_Evento" WHERE "ID_Entidad" = ' || v_n || ' AND "Accion" = ''ITEM_COTEJO_OMITIDO'')'));
    CALL "ERP_CAF_PORTERIA_SALIDA_FORZAR"(v_n, pg_temp.items(v_n, 'SALIDA', 'N', 'N', ''), NULL, NULL, NULL, NULL, NULL, NULL, NULL, v_u_vig, v_reg, v_des, v_res, v_cod, v_msg);
    PERFORM pg_temp.chk('Salida forzada de Vigilancia (sin firma: ya no hay nada cotejado)', '100|SALE', v_cod || '|' || COALESCE(v_res, ''), v_msg);
    PERFORM pg_temp.chk('Los tres ítems (el repetido y los dos nuevos) quedan OMITIDOS', '3', pg_temp.q('SELECT COUNT(*) FROM "CAF_Persona_Item" WHERE "ID_Solicitud_Persona" = ' || v_n || ' AND "Estado_Salida" = ''OMITIDO'''));
    PERFORM pg_temp.chk('Queda en el historial con el nombre de los ítems', '1', pg_temp.q('SELECT COUNT(*) FROM "CAF_Evento" WHERE "ID_Entidad" = ' || v_n || ' AND "Accion" = ''ITEM_COTEJO_OMITIDO'' AND "Detalle" LIKE ''%Proyector%'' AND "Detalle" LIKE ''%Amoladora%'''));
    PERFORM pg_temp.chk('La persona salió', 'SALIO', pg_temp.q('SELECT "Estado" FROM "CAF_Solicitud_Persona" WHERE "ID_Solicitud_Persona" = ' || v_n));

    -- ===================================================== M. MARCA Y MODELO SEPARADOS Y SUGERENCIAS
    CALL "ERP_CAF_ITEM_DECLARAR"(v_pf, 'EQUIPO', 'Notepad', 'Acme', NULL, 'ZZ12345', 1, NULL, 'PERSONAL', NULL, v_demo_sol, v_id, v_cod, v_msg);
    PERFORM pg_temp.chk('Equipo sin modelo: se rechaza', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_DECLARAR"(v_pf, 'EQUIPO', 'Notepad', 'Acme', 'Nx-1', 'ZZ12345', 1, NULL, 'PERSONAL', NULL, v_demo_sol, v_id, v_cod, v_msg);
    PERFORM pg_temp.chk('Equipo con marca y modelo', '100', v_cod::TEXT, v_msg);
    PERFORM pg_temp.chk('Marca y modelo se guardan por separado, en mayúsculas, y juntos para imprimir', 'ACME|NX-1|ACME NX-1', pg_temp.q('SELECT "Marca" || ''|'' || "Modelo" || ''|'' || "Marca_Modelo" FROM "CAF_Persona_Item" WHERE "ID_Persona_Item" = ' || v_id));
    PERFORM pg_temp.chk('El listado devuelve marca, modelo y el texto unido', 'ACME|NX-1|ACME NX-1', pg_temp.q('SELECT "Marca" || ''|'' || "Modelo" || ''|'' || "Marca_Modelo" FROM "ERP_CAF_ITEM_LISTAR"(' || v_sf || ', ' || v_pf || ', ' || v_demo_sol || ') WHERE "ID_Persona_Item" = ' || v_id));
    CALL "ERP_CAF_ITEM_ACTUALIZAR"(v_id, 'Notepad', 'Acme', 'Nx-2', 'ZZ12345', 1, NULL, 'PERSONAL', v_demo_sol, v_cod, v_msg);
    PERFORM pg_temp.chk('Cambiar el modelo actualiza también el texto unido', 'NX-2|ACME NX-2', pg_temp.q('SELECT "Modelo" || ''|'' || "Marca_Modelo" FROM "CAF_Persona_Item" WHERE "ID_Persona_Item" = ' || v_id));
    PERFORM pg_temp.chk('Sugerencias de equipo: lo de siempre aunque no se escriba nada', '1', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_ITEM_SUGERIR"(''NOMBRE'', ''EQUIPO'', '''', '''') WHERE "Valor" = ''LAPTOP'''));
    PERFORM pg_temp.chk('Sugerencias de equipo: lo ya declarado (no restrictivo)', '1', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_ITEM_SUGERIR"(''NOMBRE'', ''EQUIPO'', '''', ''notep'') WHERE "Valor" = ''NOTEPAD'''));
    PERFORM pg_temp.chk('Sugerencias de marca: la ya usada', '1', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_ITEM_SUGERIR"(''MARCA'', ''EQUIPO'', '''', ''acm'') WHERE "Valor" = ''ACME'''));
    PERFORM pg_temp.chk('Sugerencias de marca: también las del inventario del Grupo', '1', pg_temp.q('SELECT CASE WHEN COUNT(*) > 0 THEN 1 ELSE 0 END FROM "ERP_CAF_ITEM_SUGERIR"(''MARCA'', ''EQUIPO'', '''', ''dell'')'));
    PERFORM pg_temp.chk('Sugerencias de modelo: solo los de la marca indicada', '1|0', pg_temp.q('SELECT (SELECT COUNT(*) FROM "ERP_CAF_ITEM_SUGERIR"(''MODELO'', ''EQUIPO'', ''acme'', '''') WHERE "Valor" = ''NX-1'') || ''|'' || (SELECT COUNT(*) FROM "ERP_CAF_ITEM_SUGERIR"(''MODELO'', ''EQUIPO'', ''lenovo'', '''') WHERE "Valor" = ''NX-1'')'));
    PERFORM pg_temp.chk('Sugerencias con clase o campo inválido: nada', '0', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_ITEM_SUGERIR"(''XX'', ''EQUIPO'', '''', '''')'));

    -- ===================================================== N. GUÍA DE REMISIÓN O GUÍA MANUAL DE LAS HERRAMIENTAS
    CALL "ERP_CAF_ITEM_GUIA_GUARDAR"(v_pf, 'REMISION', NULL, v_demo_sol, v_cod, v_msg);
    PERFORM pg_temp.chk('Guía de remisión sin número: se rechaza', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_GUIA_GUARDAR"(v_pf, 'OTRA', '1', v_demo_sol, v_cod, v_msg);
    PERFORM pg_temp.chk('Tipo de guía inválido: se rechaza', '400', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_GUIA_GUARDAR"(v_pf, 'REMISION', 'T001-000123', v_u_nada, v_cod, v_msg);
    PERFORM pg_temp.chk('Guía sin permiso sobre la solicitud', '101', v_cod::TEXT, v_msg);
    CALL "ERP_CAF_ITEM_GUIA_GUARDAR"(v_pf, 'REMISION', 't001-000123', v_demo_sol, v_cod, v_msg);
    PERFORM pg_temp.chk('Guía de remisión con número', '100', v_cod::TEXT, v_msg);
    PERFORM pg_temp.chk('Se lee la guía guardada (número en mayúsculas)', 'REMISION|T001-000123', pg_temp.q('SELECT "Guia_Tipo" || ''|'' || "Guia_Numero" FROM "ERP_CAF_ITEM_GUIA_OBTENER"(' || v_pf || ', ' || v_demo_sol || ')'));
    CALL "ERP_CAF_ITEM_GUIA_GUARDAR"(v_pf, 'MANUAL', '', v_demo_sol, v_cod, v_msg);
    PERFORM pg_temp.chk('Guía manual puede ir sin número', '100|MANUAL|', v_cod || '|' || pg_temp.q('SELECT "Guia_Tipo" || ''|'' || "Guia_Numero" FROM "ERP_CAF_ITEM_GUIA_OBTENER"(' || v_pf || ', ' || v_demo_sol || ')'));
    PERFORM pg_temp.chk('Sin permiso no se lee la guía', '0', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_ITEM_GUIA_OBTENER"(' || v_pf || ', ' || v_u_nada || ')'));
    CALL "ERP_CAF_ITEM_GUIA_GUARDAR"(v_pf, '', '', v_demo_sol, v_cod, v_msg);
    PERFORM pg_temp.chk('Quitar la guía', '100|', v_cod || '|' || pg_temp.q('SELECT "Guia_Tipo" FROM "ERP_CAF_ITEM_GUIA_OBTENER"(' || v_pf || ', ' || v_demo_sol || ')'));

    -- ===================================================== O. DATOS PARA IMPRIMIR LOS FORMATOS
    PERFORM pg_temp.chk('Formato por solicitud: devuelve los equipos con su responsable', '1', pg_temp.q('SELECT CASE WHEN COUNT(*) > 0 THEN 1 ELSE 0 END FROM "ERP_CAF_ITEM_FORMATO"(''EQUIPO'', ' || v_sf || ', NULL, ' || v_demo_sol || ')'));
    PERFORM pg_temp.chk('Formato por solicitud: sin acceso no devuelve nada', '0', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_ITEM_FORMATO"(''EQUIPO'', ' || v_sf || ', NULL, ' || v_u_nada || ')'));
    PERFORM pg_temp.chk('Formato consolidado del día: sin permiso de reporte no devuelve nada', '0', pg_temp.q('SELECT COUNT(*) FROM "ERP_CAF_ITEM_FORMATO"(''EQUIPO'', 0, CURRENT_DATE, ' || v_u_nada || ')'));
    
END $$;

SELECT "N", "Caso", "Esperado", "Obtenido", CASE WHEN "Esperado" = "Obtenido" THEN 'OK' ELSE '*** FALLA ***' END AS "Estado", "Mensaje" FROM "_Prueba" ORDER BY "N";
SELECT 'RESULTADO: ' || COUNT(*) FILTER (WHERE "Esperado" = "Obtenido") || ' de ' || COUNT(*) || ' OK' AS "Resumen" FROM "_Prueba";
ROLLBACK;
