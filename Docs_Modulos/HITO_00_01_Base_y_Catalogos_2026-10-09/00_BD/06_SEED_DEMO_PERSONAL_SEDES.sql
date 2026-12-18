-- =============================================================================
-- 06_SEED_DEMO_PERSONAL_SEDES.sql · SOLO PILOTO / PRUEBAS (F5b)
-- Trabajadores FICTICIOS (documentos 900001xx) para probar la búsqueda de «Personal interno visitante»:
--   Magdalena (MAG): Mariana Quispe, Martín Rojas, Marisol Cano, Mateo Vidal (este también trabaja en VES: sede adicional)
--   Villa El Salvador (VES): Vicente Salas, Valentina Ruiz (no deben aparecer al buscar para una visita a VES)
-- No crea usuarios del sistema. Elimínelos antes de datos reales. Va después del 05.
-- =============================================================================
SET search_path TO "CAF_GOVERNANCE";
DO $$
DECLARE
    v_ves BIGINT; v_mag BIGINT; v_id BIGINT;
    r RECORD;
BEGIN
    SELECT "ID_Catalogo_Sede" INTO v_ves FROM "Catalogo_Sede" WHERE "Codigo" = 'VES';
    SELECT "ID_Catalogo_Sede" INTO v_mag FROM "Catalogo_Sede" WHERE "Codigo" = 'MAG';
    IF v_ves IS NULL OR v_mag IS NULL THEN RAISE EXCEPTION 'Faltan las sedes VES o MAG'; END IF;
    FOR r IN SELECT * FROM (VALUES
        ('90000101','QUISPE','MAMANI','MARIANA',4,NULL::BIGINT,1,v_mag,'mariana.quispe@trianon.test'),
        ('90000102','ROJAS','DIAZ','MARTIN',1,NULL,2,v_mag,'martin.rojas@trianon.test'),
        ('90000103','CANO','LUNA','MARISOL',6,NULL,3,v_mag,'marisol.cano@trianon.test'),
        ('90000104','VIDAL','PAZ','MATEO',8,NULL,4,v_mag,'mateo.vidal@trianon.test'),
        ('90000111','SALAS','TORRES','VICENTE',7,NULL,1,v_ves,'vicente.salas@trianon.test'),
        ('90000112','RUIZ','VEGA','VALENTINA',2,NULL,2,v_ves,'valentina.ruiz@trianon.test')
    ) AS t(doc, ap, am, nom, area, cargo, emp, sede, mail) LOOP
        IF NOT EXISTS (SELECT 1 FROM "Personal" WHERE "DNI" = r.doc) THEN
            -- inserción directa: los scripts NN_ corren antes que las rutinas
            INSERT INTO "Personal" ("ID_Tipo_Documento","DNI","Apellido_Paterno","Apellido_Materno","Nombres","ID_Area","ID_Cargo","ID_Empresa","Email","UsuarioID_Create")
            VALUES (1, r.doc, r.ap, r.am, r.nom, r.area, r.cargo, r.emp, r.mail, 0) RETURNING "ID_Personal" INTO v_id;
            INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Personal_Extension" ("ID_Personal","ID_Catalogo_Sede","Anexo","Activo") VALUES (v_id, r.sede, NULL, 'Y');
        END IF;
    END LOOP;
    -- Mateo Vidal también trabaja en VES (sede adicional)
    INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Personal_Sede_Adicional" ("ID_Personal","ID_Catalogo_Sede","UsuarioID_Create")
    SELECT P."ID_Personal", v_ves, 0 FROM "Personal" P WHERE P."DNI" = '90000104'
       AND NOT EXISTS (SELECT 1 FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Personal_Sede_Adicional" A WHERE A."ID_Personal" = P."ID_Personal" AND A."ID_Catalogo_Sede" = v_ves);
END $$;
