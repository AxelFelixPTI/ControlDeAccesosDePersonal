-- =============================================================================
-- 03_SEED_DEMO_USUARIOS.sql  ·  SOLO PILOTO / PRUEBAS
-- 8 personas y 8 usuarios TODOS FICTICIOS (correos @trianon.test, documentos 900000xx) con rol en la sede VES:
--   admin.demo@trianon.test / Admin.Demo#2026 · coordinador.demo@trianon.test / Coord.Demo#2026
--   vigilante1|2|3.demo@trianon.test / Vigi.Demo#2026 · solicitante1|2|3.demo@trianon.test / Solic.Demo#2026
-- Contraseñas públicas (PBKDF2-SHA256). NO USAR EN PRODUCCIÓN: antes de datos reales cambie las contraseñas o elimine estos usuarios.
-- Va después del 02. Generado con pg_dump --data-only de la base de demostración.
-- =============================================================================
--
-- PostgreSQL database dump
--


-- Dumped from database version 18.6
-- Dumped by pg_dump version 18.6


--
-- Data for Name: Personal; Type: TABLE DATA; Schema: CAF_GOVERNANCE; Owner: -
--

INSERT INTO "CAF_GOVERNANCE"."Personal" ("ID_Personal", "ID_Tipo_Documento", "DNI", "Apellido_Paterno", "Apellido_Materno", "Nombres", "ID_Area", "ID_Cargo", "ID_Empresa", "Email", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (1, 1, '90000002', 'Coordinadora', 'Demo', 'Carla', 5, 1, 1, 'coordinador.demo@trianon.test', 'N', 0, NULL, '2026-12-17 13:24:37.783488', NULL);
INSERT INTO "CAF_GOVERNANCE"."Personal" ("ID_Personal", "ID_Tipo_Documento", "DNI", "Apellido_Paterno", "Apellido_Materno", "Nombres", "ID_Area", "ID_Cargo", "ID_Empresa", "Email", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (2, 1, '90000021', 'Solicitante', 'Uno', 'Sergio', 6, 3, 2, 'solicitante1.demo@trianon.test', 'N', 0, NULL, '2026-12-17 13:24:37.783488', NULL);
INSERT INTO "CAF_GOVERNANCE"."Personal" ("ID_Personal", "ID_Tipo_Documento", "DNI", "Apellido_Paterno", "Apellido_Materno", "Nombres", "ID_Area", "ID_Cargo", "ID_Empresa", "Email", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (3, 1, '90000023', 'Solicitante', 'Tres', 'Samuel', 2, 4, 1, 'solicitante3.demo@trianon.test', 'N', 0, NULL, '2026-12-17 13:24:37.783488', NULL);
INSERT INTO "CAF_GOVERNANCE"."Personal" ("ID_Personal", "ID_Tipo_Documento", "DNI", "Apellido_Paterno", "Apellido_Materno", "Nombres", "ID_Area", "ID_Cargo", "ID_Empresa", "Email", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (4, 1, '90000001', 'Administrador', 'Demo', 'Alex', 8, 5, 1, 'admin.demo@trianon.test', 'N', 0, NULL, '2026-12-17 13:24:37.783488', NULL);
INSERT INTO "CAF_GOVERNANCE"."Personal" ("ID_Personal", "ID_Tipo_Documento", "DNI", "Apellido_Paterno", "Apellido_Materno", "Nombres", "ID_Area", "ID_Cargo", "ID_Empresa", "Email", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (5, 1, '90000013', 'Vigilante', 'Tres', 'Victoria', 5, NULL, 1, 'vigilante3.demo@trianon.test', 'N', 0, NULL, '2026-12-17 13:24:37.783488', NULL);
INSERT INTO "CAF_GOVERNANCE"."Personal" ("ID_Personal", "ID_Tipo_Documento", "DNI", "Apellido_Paterno", "Apellido_Materno", "Nombres", "ID_Area", "ID_Cargo", "ID_Empresa", "Email", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (6, 1, '90000012', 'Vigilante', 'Dos', 'Valeria', 5, NULL, 1, 'vigilante2.demo@trianon.test', 'N', 0, NULL, '2026-12-17 13:24:37.783488', NULL);
INSERT INTO "CAF_GOVERNANCE"."Personal" ("ID_Personal", "ID_Tipo_Documento", "DNI", "Apellido_Paterno", "Apellido_Materno", "Nombres", "ID_Area", "ID_Cargo", "ID_Empresa", "Email", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (7, 1, '90000011', 'Vigilante', 'Uno', 'Victor', 5, NULL, 1, 'vigilante1.demo@trianon.test', 'N', 0, NULL, '2026-12-17 13:24:37.783488', NULL);
INSERT INTO "CAF_GOVERNANCE"."Personal" ("ID_Personal", "ID_Tipo_Documento", "DNI", "Apellido_Paterno", "Apellido_Materno", "Nombres", "ID_Area", "ID_Cargo", "ID_Empresa", "Email", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (8, 1, '90000022', 'Solicitante', 'Dos', 'Sofia', 4, NULL, 3, 'solicitante2.demo@trianon.test', 'N', 0, NULL, '2026-12-17 13:24:37.783488', NULL);


--
-- Data for Name: Usuario; Type: TABLE DATA; Schema: CAF_GOVERNANCE; Owner: -
--

INSERT INTO "CAF_GOVERNANCE"."Usuario" ("UsuarioID", "Email", "ID_Tipo_Documento", "DNI", "Apellido_Paterno", "Apellido_Materno", "Nombres", "ID_Personal", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (1, 'admin.demo@trianon.test', 1, '90000001', 'Administrador', 'Demo', 'Alex', 4, 'S', 'N', 0, NULL, '2026-12-17 13:24:37.788575', NULL);
INSERT INTO "CAF_GOVERNANCE"."Usuario" ("UsuarioID", "Email", "ID_Tipo_Documento", "DNI", "Apellido_Paterno", "Apellido_Materno", "Nombres", "ID_Personal", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (2, 'coordinador.demo@trianon.test', 1, '90000002', 'Coordinadora', 'Demo', 'Carla', 1, 'S', 'N', 0, NULL, '2026-12-17 13:24:37.788575', NULL);
INSERT INTO "CAF_GOVERNANCE"."Usuario" ("UsuarioID", "Email", "ID_Tipo_Documento", "DNI", "Apellido_Paterno", "Apellido_Materno", "Nombres", "ID_Personal", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (3, 'vigilante1.demo@trianon.test', 1, '90000011', 'Vigilante', 'Uno', 'Victor', 7, 'S', 'N', 0, NULL, '2026-12-17 13:24:37.788575', NULL);
INSERT INTO "CAF_GOVERNANCE"."Usuario" ("UsuarioID", "Email", "ID_Tipo_Documento", "DNI", "Apellido_Paterno", "Apellido_Materno", "Nombres", "ID_Personal", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (4, 'vigilante2.demo@trianon.test', 1, '90000012', 'Vigilante', 'Dos', 'Valeria', 6, 'S', 'N', 0, NULL, '2026-12-17 13:24:37.788575', NULL);
INSERT INTO "CAF_GOVERNANCE"."Usuario" ("UsuarioID", "Email", "ID_Tipo_Documento", "DNI", "Apellido_Paterno", "Apellido_Materno", "Nombres", "ID_Personal", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (5, 'vigilante3.demo@trianon.test', 1, '90000013', 'Vigilante', 'Tres', 'Victoria', 5, 'S', 'N', 0, NULL, '2026-12-17 13:24:37.788575', NULL);
INSERT INTO "CAF_GOVERNANCE"."Usuario" ("UsuarioID", "Email", "ID_Tipo_Documento", "DNI", "Apellido_Paterno", "Apellido_Materno", "Nombres", "ID_Personal", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (6, 'solicitante1.demo@trianon.test', 1, '90000021', 'Solicitante', 'Uno', 'Sergio', 2, 'S', 'N', 0, NULL, '2026-12-17 13:24:37.788575', NULL);
INSERT INTO "CAF_GOVERNANCE"."Usuario" ("UsuarioID", "Email", "ID_Tipo_Documento", "DNI", "Apellido_Paterno", "Apellido_Materno", "Nombres", "ID_Personal", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (7, 'solicitante2.demo@trianon.test', 1, '90000022', 'Solicitante', 'Dos', 'Sofia', 8, 'S', 'N', 0, NULL, '2026-12-17 13:24:37.788575', NULL);
INSERT INTO "CAF_GOVERNANCE"."Usuario" ("UsuarioID", "Email", "ID_Tipo_Documento", "DNI", "Apellido_Paterno", "Apellido_Materno", "Nombres", "ID_Personal", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (8, 'solicitante3.demo@trianon.test', 1, '90000023', 'Solicitante', 'Tres', 'Samuel', 3, 'S', 'N', 0, NULL, '2026-12-17 13:24:37.788575', NULL);


--
-- Data for Name: CAF_Personal_Extension; Type: TABLE DATA; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -
--

INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Personal_Extension" ("ID_Personal", "ID_Catalogo_Sede", "Anexo", "Activo") VALUES (1, 1, NULL, 'Y');
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Personal_Extension" ("ID_Personal", "ID_Catalogo_Sede", "Anexo", "Activo") VALUES (2, 1, NULL, 'Y');
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Personal_Extension" ("ID_Personal", "ID_Catalogo_Sede", "Anexo", "Activo") VALUES (3, 1, NULL, 'Y');
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Personal_Extension" ("ID_Personal", "ID_Catalogo_Sede", "Anexo", "Activo") VALUES (4, 1, NULL, 'Y');
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Personal_Extension" ("ID_Personal", "ID_Catalogo_Sede", "Anexo", "Activo") VALUES (5, 1, NULL, 'Y');
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Personal_Extension" ("ID_Personal", "ID_Catalogo_Sede", "Anexo", "Activo") VALUES (6, 1, NULL, 'Y');
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Personal_Extension" ("ID_Personal", "ID_Catalogo_Sede", "Anexo", "Activo") VALUES (7, 1, NULL, 'Y');
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Personal_Extension" ("ID_Personal", "ID_Catalogo_Sede", "Anexo", "Activo") VALUES (8, 1, NULL, 'Y');


--
-- Data for Name: CAF_Usuario_Rol; Type: TABLE DATA; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -
--

INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" ("ID_Usuario_Rol", "UsuarioID", "ID_Rol", "ID_Catalogo_Sede", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (1, 8, 1, 1, 'N', 0, NULL, '2026-12-17 13:24:37.790416', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" ("ID_Usuario_Rol", "UsuarioID", "ID_Rol", "ID_Catalogo_Sede", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (2, 7, 1, 1, 'N', 0, NULL, '2026-12-17 13:24:37.790416', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" ("ID_Usuario_Rol", "UsuarioID", "ID_Rol", "ID_Catalogo_Sede", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (3, 6, 1, 1, 'N', 0, NULL, '2026-12-17 13:24:37.790416', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" ("ID_Usuario_Rol", "UsuarioID", "ID_Rol", "ID_Catalogo_Sede", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (4, 2, 2, 1, 'N', 0, NULL, '2026-12-17 13:24:37.790416', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" ("ID_Usuario_Rol", "UsuarioID", "ID_Rol", "ID_Catalogo_Sede", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (5, 5, 3, 1, 'N', 0, NULL, '2026-12-17 13:24:37.790416', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" ("ID_Usuario_Rol", "UsuarioID", "ID_Rol", "ID_Catalogo_Sede", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (6, 4, 3, 1, 'N', 0, NULL, '2026-12-17 13:24:37.790416', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" ("ID_Usuario_Rol", "UsuarioID", "ID_Rol", "ID_Catalogo_Sede", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (7, 3, 3, 1, 'N', 0, NULL, '2026-12-17 13:24:37.790416', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" ("ID_Usuario_Rol", "UsuarioID", "ID_Rol", "ID_Catalogo_Sede", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (8, 1, 4, 1, 'N', 0, NULL, '2026-12-17 13:24:37.790416', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" ("ID_Usuario_Rol", "UsuarioID", "ID_Rol", "ID_Catalogo_Sede", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (9, 2, 14, 1, 'N', 0, NULL, '2026-12-17 13:24:40.917799', NULL);


--
-- Data for Name: CAF_Usuario_Sesion; Type: TABLE DATA; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -
--

INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Sesion" ("UsuarioID", "Password_Hash", "Password_Requiere_Cambio", "Token_Restablecer_Hash", "Token_Restablecer_Expira", "Intentos_Fallidos", "Bloqueado_Hasta", "Ultimo_Ingreso") VALUES (1, 'PBKDF2$SHA256$210000$H2nbvQ0Dr+XM17gyNjQJ7w==$qfW6lM3VWKipIXw03H5CYY2vd5vPuSDclLClP/+lDnQ=', 'N', NULL, NULL, 0, NULL, NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Sesion" ("UsuarioID", "Password_Hash", "Password_Requiere_Cambio", "Token_Restablecer_Hash", "Token_Restablecer_Expira", "Intentos_Fallidos", "Bloqueado_Hasta", "Ultimo_Ingreso") VALUES (2, 'PBKDF2$SHA256$210000$hFpgSPgrw0hR+5Y1P6cxsQ==$6ZFx1KDK3Z1CEiud0NU/bt8oFNf8m8ue7PDU26veJyc=', 'N', NULL, NULL, 0, NULL, NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Sesion" ("UsuarioID", "Password_Hash", "Password_Requiere_Cambio", "Token_Restablecer_Hash", "Token_Restablecer_Expira", "Intentos_Fallidos", "Bloqueado_Hasta", "Ultimo_Ingreso") VALUES (3, 'PBKDF2$SHA256$210000$KNiRvsV2LdsfcdhsmHGaCA==$CVDBIOufh/UqgGLWNCmRgWAAcwPI48i9ViXXf+3++5s=', 'N', NULL, NULL, 0, NULL, NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Sesion" ("UsuarioID", "Password_Hash", "Password_Requiere_Cambio", "Token_Restablecer_Hash", "Token_Restablecer_Expira", "Intentos_Fallidos", "Bloqueado_Hasta", "Ultimo_Ingreso") VALUES (4, 'PBKDF2$SHA256$210000$kTVTO6LUUljItAJ6iug79g==$6pGXK6oeSzYK6N9XMZGfwyccKEdiBcn7p1y3Lr/duXI=', 'N', NULL, NULL, 0, NULL, NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Sesion" ("UsuarioID", "Password_Hash", "Password_Requiere_Cambio", "Token_Restablecer_Hash", "Token_Restablecer_Expira", "Intentos_Fallidos", "Bloqueado_Hasta", "Ultimo_Ingreso") VALUES (5, 'PBKDF2$SHA256$210000$iiBRJdRZ97dKIlrV4ARHfw==$OrRjotKXhWU2fYde0JgrGs17+KAG8rPB82XGQKwxfwI=', 'N', NULL, NULL, 0, NULL, NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Sesion" ("UsuarioID", "Password_Hash", "Password_Requiere_Cambio", "Token_Restablecer_Hash", "Token_Restablecer_Expira", "Intentos_Fallidos", "Bloqueado_Hasta", "Ultimo_Ingreso") VALUES (6, 'PBKDF2$SHA256$210000$O/JbAbQkkQwrJol6GAVZgw==$yiqNCKEPDr9CIA18aWsr/e/733uO/RP0OOYpxCRidS8=', 'N', NULL, NULL, 0, NULL, NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Sesion" ("UsuarioID", "Password_Hash", "Password_Requiere_Cambio", "Token_Restablecer_Hash", "Token_Restablecer_Expira", "Intentos_Fallidos", "Bloqueado_Hasta", "Ultimo_Ingreso") VALUES (7, 'PBKDF2$SHA256$210000$7tkDeqWfF6RK+74p+ZTdLA==$avSEQK6q44xOyHkcFn/SvqmWrfbzL1R47EVvA7HwkJs=', 'N', NULL, NULL, 0, NULL, NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Sesion" ("UsuarioID", "Password_Hash", "Password_Requiere_Cambio", "Token_Restablecer_Hash", "Token_Restablecer_Expira", "Intentos_Fallidos", "Bloqueado_Hasta", "Ultimo_Ingreso") VALUES (8, 'PBKDF2$SHA256$210000$2ddkRcnaOS+FlQ/Zf3UFnQ==$x/GjGPh2TdEKvB/F8T6DCuO88wSQhg+0Atxll7ZSsmI=', 'N', NULL, NULL, 0, NULL, NULL);


--
-- Name: Personal_ID_Personal_seq; Type: SEQUENCE SET; Schema: CAF_GOVERNANCE; Owner: -
--

SELECT pg_catalog.setval('"CAF_GOVERNANCE"."Personal_ID_Personal_seq"', 28, true);


--
-- Name: Usuario_ID_Usuario_seq; Type: SEQUENCE SET; Schema: CAF_GOVERNANCE; Owner: -
--

SELECT pg_catalog.setval('"CAF_GOVERNANCE"."Usuario_ID_Usuario_seq"', 110, true);


--
-- Name: Usuario_Licencia_ID_Usuario_Licencia_seq; Type: SEQUENCE SET; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -
--

SELECT pg_catalog.setval('"TRIANONSATELITAL_CAF_PRODD"."Usuario_Licencia_ID_Usuario_Licencia_seq"', 102, true);


--
-- PostgreSQL database dump complete
--



-- Las claves generadas siguen del máximo cargado (los ids se insertaron explícitos)
DO $$
DECLARE r RECORD; q TEXT;
BEGIN
    FOR r IN SELECT n.nspname, c.relname, a.attname
               FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace JOIN pg_attribute a ON a.attrelid = c.oid
              WHERE c.relkind = 'r' AND a.attnum > 0 AND NOT a.attisdropped AND pg_get_serial_sequence(quote_ident(n.nspname) || '.' || quote_ident(c.relname), a.attname) IS NOT NULL
                AND (quote_ident(n.nspname) || '.' || quote_ident(c.relname)) IN ('"CAF_GOVERNANCE"."Personal"', '"CAF_GOVERNANCE"."Usuario"', '"TRIANONSATELITAL_CAF_PRODD"."CAF_Personal_Extension"', '"TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol"', '"TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Sesion"')
    LOOP
        q := format('SELECT setval(pg_get_serial_sequence(%L, %L), GREATEST(COALESCE((SELECT MAX(%I) FROM %I.%I), 0), 1))',
                    quote_ident(r.nspname) || '.' || quote_ident(r.relname), r.attname, r.attname, r.nspname, r.relname);
        EXECUTE q;
    END LOOP;
END $$;
