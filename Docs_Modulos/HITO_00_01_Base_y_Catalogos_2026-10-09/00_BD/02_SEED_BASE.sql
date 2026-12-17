-- =============================================================================
-- 02_SEED_BASE.sql  ·  LÍNEA BASE «SOLO PERSONAS»  (fase F4 de la mudanza)
-- Datos mínimos para que el sistema arranque: catálogos de gobierno (sedes, áreas, cargos, empresas, tipos de documento,
-- licencias), roles y sus licencias, tipos de ingreso con sus pasos y checklist, zonas, motivos, incidencias,
-- tratamientos de desviación, parámetros y reglas de documento. SIN usuarios (los de demostración van en 03_SEED_DEMO_USUARIOS.sql).
-- Generado con pg_dump --data-only de una base construida y podada. Una sola vez por base, después del 01.
-- =============================================================================
--
-- PostgreSQL database dump
--


-- Dumped from database version 18.6
-- Dumped by pg_dump version 18.6


--
-- Data for Name: Catalogo_Area; Type: TABLE DATA; Schema: CAF_GOVERNANCE; Owner: -
--

INSERT INTO "CAF_GOVERNANCE"."Catalogo_Area" ("ID_Area", "Codigo", "Descripcion", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (1, 'ADMINISTRACION', 'Administración', 1, 'N', 0, NULL, '2026-12-17 13:24:37.150664', NULL);
INSERT INTO "CAF_GOVERNANCE"."Catalogo_Area" ("ID_Area", "Codigo", "Descripcion", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (2, 'ALMACEN', 'Almacén', 2, 'N', 0, NULL, '2026-12-17 13:24:37.150664', NULL);
INSERT INTO "CAF_GOVERNANCE"."Catalogo_Area" ("ID_Area", "Codigo", "Descripcion", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (3, 'CALIDAD', 'Calidad', 3, 'N', 0, NULL, '2026-12-17 13:24:37.150664', NULL);
INSERT INTO "CAF_GOVERNANCE"."Catalogo_Area" ("ID_Area", "Codigo", "Descripcion", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (4, 'COMPRAS', 'Compras', 4, 'N', 0, NULL, '2026-12-17 13:24:37.150664', NULL);
INSERT INTO "CAF_GOVERNANCE"."Catalogo_Area" ("ID_Area", "Codigo", "Descripcion", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (5, 'CONTROL_ACTIVOS_SST', 'Control de Activos y SST', 5, 'N', 0, NULL, '2026-12-17 13:24:37.150664', NULL);
INSERT INTO "CAF_GOVERNANCE"."Catalogo_Area" ("ID_Area", "Codigo", "Descripcion", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (6, 'INGENIERIA', 'Ingeniería', 6, 'N', 0, NULL, '2026-12-17 13:24:37.150664', NULL);
INSERT INTO "CAF_GOVERNANCE"."Catalogo_Area" ("ID_Area", "Codigo", "Descripcion", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (7, 'PLANTA', 'Planta', 7, 'N', 0, NULL, '2026-12-17 13:24:37.150664', NULL);
INSERT INTO "CAF_GOVERNANCE"."Catalogo_Area" ("ID_Area", "Codigo", "Descripcion", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (8, 'TI', 'Tecnologías de la información', 8, 'N', 0, NULL, '2026-12-17 13:24:37.150664', NULL);


--
-- Data for Name: Catalogo_Cargo; Type: TABLE DATA; Schema: CAF_GOVERNANCE; Owner: -
--

INSERT INTO "CAF_GOVERNANCE"."Catalogo_Cargo" ("ID_Cargo", "Codigo", "Descripcion", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (1, 'COORD_CONTROL_ACTIVOS_SST', 'Coordinador de Control de Activos y SST', 1, 'N', 0, NULL, '2026-12-17 13:24:37.151641', NULL);
INSERT INTO "CAF_GOVERNANCE"."Catalogo_Cargo" ("ID_Cargo", "Codigo", "Descripcion", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (2, 'GERENTE_ADMINISTRACION', 'Gerente de Administración', 2, 'N', 0, NULL, '2026-12-17 13:24:37.151641', NULL);
INSERT INTO "CAF_GOVERNANCE"."Catalogo_Cargo" ("ID_Cargo", "Codigo", "Descripcion", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (3, 'JEFE_PLANTA', 'Jefe de Planta', 3, 'N', 0, NULL, '2026-12-17 13:24:37.151641', NULL);
INSERT INTO "CAF_GOVERNANCE"."Catalogo_Cargo" ("ID_Cargo", "Codigo", "Descripcion", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (4, 'JEFE_ALMACEN', 'Jefe de Almacén', 4, 'N', 0, NULL, '2026-12-17 13:24:37.151641', NULL);
INSERT INTO "CAF_GOVERNANCE"."Catalogo_Cargo" ("ID_Cargo", "Codigo", "Descripcion", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (5, 'JEFE_TI', 'Jefe de TI', 5, 'N', 0, NULL, '2026-12-17 13:24:37.151641', NULL);


--
-- Data for Name: Catalogo_Empresa_Grupo; Type: TABLE DATA; Schema: CAF_GOVERNANCE; Owner: -
--

INSERT INTO "CAF_GOVERNANCE"."Catalogo_Empresa_Grupo" ("ID_Empresa", "Codigo", "Descripcion", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (2, '20498791728', 'Power Technology', 2, 'N', 0, NULL, '2026-12-17 13:24:37.149201', NULL);
INSERT INTO "CAF_GOVERNANCE"."Catalogo_Empresa_Grupo" ("ID_Empresa", "Codigo", "Descripcion", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (3, '20502306279', 'Trianon Ascensores', 3, 'N', 0, NULL, '2026-12-17 13:24:37.149201', NULL);
INSERT INTO "CAF_GOVERNANCE"."Catalogo_Empresa_Grupo" ("ID_Empresa", "Codigo", "Descripcion", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (1, '20502090161', 'Trianon Energo', 1, 'N', 0, NULL, '2026-12-17 13:24:37.149201', NULL);
INSERT INTO "CAF_GOVERNANCE"."Catalogo_Empresa_Grupo" ("ID_Empresa", "Codigo", "Descripcion", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (4, '20502720873', 'Trianon Sostenible', 4, 'N', 0, NULL, '2026-12-17 13:24:37.149201', NULL);


--
-- Data for Name: Catalogo_Licencia; Type: TABLE DATA; Schema: CAF_GOVERNANCE; Owner: -
--

INSERT INTO "CAF_GOVERNANCE"."Catalogo_Licencia" ("ID_Licencia", "Codigo", "Descripcion", "Modulo", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (21, 'LIC_CAF_SOLICITUD_PROPIA', 'Crear y gestionar mis solicitudes', 'Web.ControlAccesos', 1, 'N', 0, NULL, '2026-12-17 13:24:42.641826', NULL);
INSERT INTO "CAF_GOVERNANCE"."Catalogo_Licencia" ("ID_Licencia", "Codigo", "Descripcion", "Modulo", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (22, 'LIC_CAF_SOLICITUD_VER_TODAS', 'Ver todas las solicitudes', 'Web.ControlAccesos', 2, 'N', 0, NULL, '2026-12-17 13:24:42.641826', NULL);
INSERT INTO "CAF_GOVERNANCE"."Catalogo_Licencia" ("ID_Licencia", "Codigo", "Descripcion", "Modulo", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (23, 'LIC_CAF_SOLICITUD_APROBAR', 'Aprobar pasos de aprobación asignados a mi rol', 'Web.ControlAccesos', 3, 'N', 0, NULL, '2026-12-17 13:24:42.641826', NULL);
INSERT INTO "CAF_GOVERNANCE"."Catalogo_Licencia" ("ID_Licencia", "Codigo", "Descripcion", "Modulo", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (24, 'LIC_CAF_PORTERIA_REGISTRAR', 'Registrar ingresos y salidas', 'Web.ControlAccesos', 4, 'N', 0, NULL, '2026-12-17 13:24:42.641826', NULL);
INSERT INTO "CAF_GOVERNANCE"."Catalogo_Licencia" ("ID_Licencia", "Codigo", "Descripcion", "Modulo", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (25, 'LIC_CAF_PORTERIA_VER', 'Ver el detalle de lo registrado en portería', 'Web.ControlAccesos', 5, 'N', 0, NULL, '2026-12-17 13:24:42.641826', NULL);
INSERT INTO "CAF_GOVERNANCE"."Catalogo_Licencia" ("ID_Licencia", "Codigo", "Descripcion", "Modulo", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (26, 'LIC_CAF_DESVIACION_REGISTRAR', 'Registrar desviaciones', 'Web.ControlAccesos', 6, 'N', 0, NULL, '2026-12-17 13:24:42.641826', NULL);
INSERT INTO "CAF_GOVERNANCE"."Catalogo_Licencia" ("ID_Licencia", "Codigo", "Descripcion", "Modulo", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (27, 'LIC_CAF_DESVIACION_CONFORMIDAD', 'Dar conformidad a desviaciones', 'Web.ControlAccesos', 7, 'N', 0, NULL, '2026-12-17 13:24:42.641826', NULL);
INSERT INTO "CAF_GOVERNANCE"."Catalogo_Licencia" ("ID_Licencia", "Codigo", "Descripcion", "Modulo", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (28, 'LIC_CAF_INCIDENCIA_REGISTRAR', 'Registrar incidencias', 'Web.ControlAccesos', 8, 'N', 0, NULL, '2026-12-17 13:24:42.641826', NULL);
INSERT INTO "CAF_GOVERNANCE"."Catalogo_Licencia" ("ID_Licencia", "Codigo", "Descripcion", "Modulo", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (29, 'LIC_CAF_INCIDENCIA_DECIDIR', 'Confirmar o desestimar incidencias', 'Web.ControlAccesos', 9, 'N', 0, NULL, '2026-12-17 13:24:42.641826', NULL);
INSERT INTO "CAF_GOVERNANCE"."Catalogo_Licencia" ("ID_Licencia", "Codigo", "Descripcion", "Modulo", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (30, 'LIC_CAF_REPORTE_VER', 'Ver y exportar el reporte de accesos', 'Web.ControlAccesos', 10, 'N', 0, NULL, '2026-12-17 13:24:42.641826', NULL);
INSERT INTO "CAF_GOVERNANCE"."Catalogo_Licencia" ("ID_Licencia", "Codigo", "Descripcion", "Modulo", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (31, 'LIC_CAF_ADMIN_USUARIOS', 'Administrar usuarios y roles', 'Web.ControlAccesos', 11, 'N', 0, NULL, '2026-12-17 13:24:42.641826', NULL);
INSERT INTO "CAF_GOVERNANCE"."Catalogo_Licencia" ("ID_Licencia", "Codigo", "Descripcion", "Modulo", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (32, 'LIC_CAF_ADMIN_CATALOGOS', 'Administrar catálogos', 'Web.ControlAccesos', 12, 'N', 0, NULL, '2026-12-17 13:24:42.641826', NULL);
INSERT INTO "CAF_GOVERNANCE"."Catalogo_Licencia" ("ID_Licencia", "Codigo", "Descripcion", "Modulo", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (33, 'LIC_CAF_ADMIN_TRABAJADORES', 'Administrar trabajadores', 'Web.ControlAccesos', 13, 'N', 0, NULL, '2026-12-17 13:24:42.641826', NULL);
INSERT INTO "CAF_GOVERNANCE"."Catalogo_Licencia" ("ID_Licencia", "Codigo", "Descripcion", "Modulo", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (35, 'LIC_CAF_CONFIG_SISTEMA', 'Configurar catálogos y parámetros del sistema', 'Web.ControlAccesos', 14, 'N', 0, NULL, '2026-12-17 13:24:42.641826', NULL);
INSERT INTO "CAF_GOVERNANCE"."Catalogo_Licencia" ("ID_Licencia", "Codigo", "Descripcion", "Modulo", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (45, 'LIC_CAF_DOC_INGRESO_CONSULTAR', 'Consultar los documentos de ingreso que sube Vigilancia (sin subirlos ni retirarlos)', 'Web.ControlAccesos', 22, 'N', 0, NULL, '2026-12-17 13:24:42.641826', NULL);


--
-- Data for Name: Catalogo_Sede; Type: TABLE DATA; Schema: CAF_GOVERNANCE; Owner: -
--

INSERT INTO "CAF_GOVERNANCE"."Catalogo_Sede" ("ID_Catalogo_Sede", "Codigo", "Descripcion", "Direccion", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "Aplica_Cochera") VALUES (2, 'MAG', 'Oficinas de Magdalena', '[POR VALIDAR]', 2, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.146127', NULL, 'Y');
INSERT INTO "CAF_GOVERNANCE"."Catalogo_Sede" ("ID_Catalogo_Sede", "Codigo", "Descripcion", "Direccion", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "Aplica_Cochera") VALUES (1, 'VES', 'Villa El Salvador', '[POR VALIDAR]', 1, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.146127', NULL, 'N');


--
-- Data for Name: Catalogo_Tipo_Documento; Type: TABLE DATA; Schema: CAF_GOVERNANCE; Owner: -
--

INSERT INTO "CAF_GOVERNANCE"."Catalogo_Tipo_Documento" ("ID_Tipo_Documento", "Codigo", "Descripcion", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "Requiere_Aprobacion", "Codigo_Sunat") VALUES (1, '01', 'DNI', 1, 'N', 0, NULL, '2026-12-17 13:24:37.148163', NULL, 'N', '1');
INSERT INTO "CAF_GOVERNANCE"."Catalogo_Tipo_Documento" ("ID_Tipo_Documento", "Codigo", "Descripcion", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "Requiere_Aprobacion", "Codigo_Sunat") VALUES (2, '02', 'Carné de extranjería', 2, 'N', 0, NULL, '2026-12-17 13:24:37.148163', NULL, 'N', '4');
INSERT INTO "CAF_GOVERNANCE"."Catalogo_Tipo_Documento" ("ID_Tipo_Documento", "Codigo", "Descripcion", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "Requiere_Aprobacion", "Codigo_Sunat") VALUES (3, '07', 'Pasaporte', 3, 'N', 0, NULL, '2026-12-17 13:24:37.148163', NULL, 'N', '7');


--
-- Data for Name: CAF_Parametro; Type: TABLE DATA; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -
--

INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Parametro" ("ID_Parametro", "Clave", "Valor", "Descripcion", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (4, 'PLACA_OBLIGATORIA', 'Y', 'Si es Y, la placa del vehículo del conductor es obligatoria en la solicitud de proveedor. Con N ya no se exige.', 'N', 0, NULL, '2026-12-17 13:24:39.829217', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Parametro" ("ID_Parametro", "Clave", "Valor", "Descripcion", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (6, 'SOLICITUD_HORA_CORTE_VENCIMIENTO', '00:00', 'Hora (HH:MM) en que termina el día para las solicitudes: la que siga sin aprobar ni rechazar después del último día de la visita pasa a Vencida.', 'N', 0, NULL, '2026-12-17 13:24:40.088833', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Parametro" ("ID_Parametro", "Clave", "Valor", "Descripcion", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (7, 'SOLICITUD_HORAS_ANTICIPACION_APROBAR', '0', 'Horas mínimas de anticipación para aprobar una solicitud respecto de la hora de la visita. 0 = apagado (se puede aprobar hasta el final del día de la visita).', 'N', 0, NULL, '2026-12-17 13:24:40.089679', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Parametro" ("ID_Parametro", "Clave", "Valor", "Descripcion", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (8, 'INCIDENCIA_POST_SALIDA', 'N', 'Permitir que Vigilancia y Coordinación registren incidencias a personas que ya salieron del establecimiento (Y/N). Por defecto N.', 'N', 0, NULL, '2026-12-17 13:24:40.261477', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Parametro" ("ID_Parametro", "Clave", "Valor", "Descripcion", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (9, 'DOCUMENTO_INGRESO_OBLIGATORIO', 'N', 'Si cada persona que trae equipos o herramientas debe tener un documento de ingreso (Y/N). Por defecto N. Solo marca pendiente; no bloquea ingresos ni salidas.', 'N', 0, NULL, '2026-12-17 13:24:40.708084', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Parametro" ("ID_Parametro", "Clave", "Valor", "Descripcion", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (10, 'DOCUMENTO_INGRESO_MAX_MB', '10', 'Tamaño máximo en MB de un documento de ingreso (de 1 a 30). Por defecto 10.', 'N', 0, NULL, '2026-12-17 13:24:40.708979', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Parametro" ("ID_Parametro", "Clave", "Valor", "Descripcion", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (11, 'CORREO_ENVIO_AUTOMATICO', 'N', 'Si la aplicación envía sola los avisos por correo (Y/N). Por defecto N: solo salen los reenvíos manuales.', 'N', 0, NULL, '2026-12-17 13:24:40.792084', NULL);


--
-- Data for Name: CAF_Rol; Type: TABLE DATA; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -
--

INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" ("ID_Rol", "Codigo", "Descripcion", "Modulo", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "Es_Sistema") VALUES (1, 'ROL_CAF_SOLICITANTE', 'Solicitante: crea y gestiona solicitudes de visita', 'CAF', 1, 'N', 0, NULL, '2026-12-17 13:24:37.152544', NULL, 'N');
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" ("ID_Rol", "Codigo", "Descripcion", "Modulo", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "Es_Sistema") VALUES (2, 'ROL_CAF_COORDINADOR', 'Coordinador: aprueba u observa, desviaciones, incidencias y reporte', 'CAF', 2, 'N', 0, NULL, '2026-12-17 13:24:37.152544', NULL, 'N');
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" ("ID_Rol", "Codigo", "Descripcion", "Modulo", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "Es_Sistema") VALUES (3, 'ROL_CAF_VIGILANCIA', 'Vigilancia: ingreso, salida, desviaciones e incidencias en portería', 'CAF', 3, 'N', 0, NULL, '2026-12-17 13:24:37.152544', NULL, 'N');
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" ("ID_Rol", "Codigo", "Descripcion", "Modulo", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "Es_Sistema") VALUES (4, 'ROL_CAF_ADMIN', 'Administrador: usuarios, licencias y catálogos', 'CAF', 4, 'N', 0, NULL, '2026-12-17 13:24:37.152544', NULL, 'Y');
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" ("ID_Rol", "Codigo", "Descripcion", "Modulo", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "Es_Sistema") VALUES (10, 'ROL_CAF_CONFIGURACION', 'Configuración: catálogos y parámetros del sistema (sin administrar usuarios)', 'CAF', 25, 'N', 0, NULL, '2026-12-17 13:24:40.347343', NULL, 'N');
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" ("ID_Rol", "Codigo", "Descripcion", "Modulo", "Orden", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "Es_Sistema") VALUES (14, 'ROL_CAF_DOC_INGRESO_CONSULTA', 'Consultar documentos de ingreso: ver los documentos que sube Vigilancia (guías, listas de equipos o herramientas), sin subirlos', 'ACCESOS', 29, 'N', 0, NULL, '2026-12-17 13:24:40.916067', NULL, 'N');


--
-- Data for Name: CAF_Rol_Licencia; Type: TABLE DATA; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -
--

INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" ("ID_Rol_Licencia", "ID_Rol", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Licencia") VALUES (1, 1, 'N', 0, NULL, '2026-12-17 13:24:37.579094', NULL, 21);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" ("ID_Rol_Licencia", "ID_Rol", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Licencia") VALUES (2, 2, 'N', 0, NULL, '2026-12-17 13:24:37.579094', NULL, 22);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" ("ID_Rol_Licencia", "ID_Rol", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Licencia") VALUES (3, 2, 'N', 0, NULL, '2026-12-17 13:24:37.579094', NULL, 23);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" ("ID_Rol_Licencia", "ID_Rol", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Licencia") VALUES (4, 3, 'N', 0, NULL, '2026-12-17 13:24:37.579094', NULL, 24);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" ("ID_Rol_Licencia", "ID_Rol", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Licencia") VALUES (5, 3, 'N', 0, NULL, '2026-12-17 13:24:37.579094', NULL, 25);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" ("ID_Rol_Licencia", "ID_Rol", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Licencia") VALUES (6, 2, 'N', 0, NULL, '2026-12-17 13:24:37.579094', NULL, 25);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" ("ID_Rol_Licencia", "ID_Rol", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Licencia") VALUES (7, 3, 'N', 0, NULL, '2026-12-17 13:24:37.579094', NULL, 26);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" ("ID_Rol_Licencia", "ID_Rol", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Licencia") VALUES (8, 2, 'N', 0, NULL, '2026-12-17 13:24:37.579094', NULL, 27);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" ("ID_Rol_Licencia", "ID_Rol", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Licencia") VALUES (9, 3, 'N', 0, NULL, '2026-12-17 13:24:37.579094', NULL, 28);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" ("ID_Rol_Licencia", "ID_Rol", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Licencia") VALUES (10, 2, 'N', 0, NULL, '2026-12-17 13:24:37.579094', NULL, 28);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" ("ID_Rol_Licencia", "ID_Rol", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Licencia") VALUES (11, 2, 'N', 0, NULL, '2026-12-17 13:24:37.579094', NULL, 29);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" ("ID_Rol_Licencia", "ID_Rol", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Licencia") VALUES (12, 2, 'N', 0, NULL, '2026-12-17 13:24:37.579094', NULL, 30);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" ("ID_Rol_Licencia", "ID_Rol", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Licencia") VALUES (13, 4, 'N', 0, NULL, '2026-12-17 13:24:37.579094', NULL, 31);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" ("ID_Rol_Licencia", "ID_Rol", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Licencia") VALUES (14, 4, 'N', 0, NULL, '2026-12-17 13:24:37.579094', NULL, 32);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" ("ID_Rol_Licencia", "ID_Rol", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Licencia") VALUES (15, 4, 'N', 0, NULL, '2026-12-17 13:24:37.579094', NULL, 33);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" ("ID_Rol_Licencia", "ID_Rol", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Licencia") VALUES (30, 10, 'N', 0, NULL, '2026-12-17 13:24:40.348075', NULL, 35);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" ("ID_Rol_Licencia", "ID_Rol", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Licencia") VALUES (31, 4, 'N', 0, NULL, '2026-12-17 13:24:40.348075', NULL, 35);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" ("ID_Rol_Licencia", "ID_Rol", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Licencia") VALUES (35, 14, 'N', 0, NULL, '2026-12-17 13:24:40.916762', NULL, 45);


--
-- Data for Name: CAF_Tipo_Documento_Regla; Type: TABLE DATA; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -
--

INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Tipo_Documento_Regla" ("ID_Tipo_Documento", "Longitud_Min", "Longitud_Max", "Solo_Numeros", "Etiqueta") VALUES (1, 8, 8, 'Y', 'DNI');
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Tipo_Documento_Regla" ("ID_Tipo_Documento", "Longitud_Min", "Longitud_Max", "Solo_Numeros", "Etiqueta") VALUES (2, 9, 12, 'N', 'CE');
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Tipo_Documento_Regla" ("ID_Tipo_Documento", "Longitud_Min", "Longitud_Max", "Solo_Numeros", "Etiqueta") VALUES (3, 6, 12, 'N', 'PAS');


--
-- Data for Name: Catalogo_Item_Checklist; Type: TABLE DATA; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -
--

INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Item_Checklist" ("ID_Catalogo_Item_Checklist", "Codigo", "Descripcion", "Ayuda", "Etapa", "Condicion", "Es_Critico", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (1, 'ING_IDENTIDAD', 'Identidad verificada con documento físico', 'Compare DNI o CE con la solicitud.', 'INGRESO', 'SIEMPRE', 'Y', 1, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.158962', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Item_Checklist" ("ID_Catalogo_Item_Checklist", "Codigo", "Descripcion", "Ayuda", "Etapa", "Condicion", "Es_Critico", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (2, 'ING_RESPONSABLE_CONFIRMA', 'Responsable de atención confirmó la llegada', NULL, 'INGRESO', 'SIEMPRE', 'N', 2, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.158962', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Item_Checklist" ("ID_Catalogo_Item_Checklist", "Codigo", "Descripcion", "Ayuda", "Etapa", "Condicion", "Es_Critico", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (3, 'ING_SCTR', 'SCTR vigente', NULL, 'INGRESO', 'ZONA_EXIGE_SCTR', 'N', 3, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.158962', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Item_Checklist" ("ID_Catalogo_Item_Checklist", "Codigo", "Descripcion", "Ayuda", "Etapa", "Condicion", "Es_Critico", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (4, 'ING_EPP', 'EPP básicos completos', 'Casco, lentes, zapatos de seguridad y chaleco con cinta reflectiva.', 'INGRESO', 'ZONA_EXIGE_EPP', 'N', 4, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.158962', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Item_Checklist" ("ID_Catalogo_Item_Checklist", "Codigo", "Descripcion", "Ayuda", "Etapa", "Condicion", "Es_Critico", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (5, 'ING_PERTENENCIAS', 'Pertenencias revisadas', NULL, 'INGRESO', 'SIEMPRE', 'N', 5, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.158962', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Item_Checklist" ("ID_Catalogo_Item_Checklist", "Codigo", "Descripcion", "Ayuda", "Etapa", "Condicion", "Es_Critico", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (6, 'ING_ARCO', 'Pasó por el arco detector de metales', NULL, 'INGRESO', 'SIEMPRE', 'N', 6, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.158962', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Item_Checklist" ("ID_Catalogo_Item_Checklist", "Codigo", "Descripcion", "Ayuda", "Etapa", "Condicion", "Es_Critico", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (7, 'ING_FICHA_ENTREGADA', 'Ficha de visita G-FSCA-011 entregada', NULL, 'INGRESO', 'SIEMPRE', 'N', 7, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.158962', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Item_Checklist" ("ID_Catalogo_Item_Checklist", "Codigo", "Descripcion", "Ayuda", "Etapa", "Condicion", "Es_Critico", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (8, 'SAL_RESPONSABLE_ACOMPANA', 'Responsable de atención acompañó hasta la salida', NULL, 'SALIDA', 'SIEMPRE', 'N', 1, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.158962', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Item_Checklist" ("ID_Catalogo_Item_Checklist", "Codigo", "Descripcion", "Ayuda", "Etapa", "Condicion", "Es_Critico", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (9, 'SAL_FICHA_DEVUELTA', 'Ficha G-FSCA-011 devuelta, llenada y firmada', NULL, 'SALIDA', 'SIEMPRE', 'N', 2, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.158962', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Item_Checklist" ("ID_Catalogo_Item_Checklist", "Codigo", "Descripcion", "Ayuda", "Etapa", "Condicion", "Es_Critico", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (10, 'SAL_ARCO', 'Pasó por el arco detector de metales', NULL, 'SALIDA', 'SIEMPRE', 'N', 3, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.158962', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Item_Checklist" ("ID_Catalogo_Item_Checklist", "Codigo", "Descripcion", "Ayuda", "Etapa", "Condicion", "Es_Critico", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (11, 'SAL_SIN_ELEMENTOS', 'No retira elementos sin autorización o sustento', NULL, 'SALIDA', 'SIEMPRE', 'N', 4, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.158962', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Item_Checklist" ("ID_Catalogo_Item_Checklist", "Codigo", "Descripcion", "Ayuda", "Etapa", "Condicion", "Es_Critico", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (12, 'SAL_EQUIPOS', 'Equipos verificados contra el G-FSCA-009', NULL, 'SALIDA', 'TRAE_EQUIPOS', 'N', 5, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.158962', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Item_Checklist" ("ID_Catalogo_Item_Checklist", "Codigo", "Descripcion", "Ayuda", "Etapa", "Condicion", "Es_Critico", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (13, 'SAL_HERRAMIENTAS', 'Herramientas y materiales verificados contra la guía', NULL, 'SALIDA', 'TRAE_HERRAMIENTAS', 'N', 6, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.158962', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Item_Checklist" ("ID_Catalogo_Item_Checklist", "Codigo", "Descripcion", "Ayuda", "Etapa", "Condicion", "Es_Critico", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (14, 'ING_PLACA', 'Placa del vehículo verificada contra la solicitud', 'Solo se pide al transportista principal.', 'INGRESO', 'SIEMPRE', 'Y', 8, 'Y', 'N', 0, 0, '2026-12-17 13:24:38.33647', '2026-12-17 13:24:39.366413');
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Item_Checklist" ("ID_Catalogo_Item_Checklist", "Codigo", "Descripcion", "Ayuda", "Etapa", "Condicion", "Es_Critico", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (15, 'SAL_PROVEEDOR_DOCUMENTOS', 'Verifica que el vehículo se retire con la carga y documentación correspondiente, como guía de remisión, documento de despacho, acta de entrega u otro sustento aplicable.', 'Solo se pide al transportista principal.', 'SALIDA', 'SIEMPRE', 'N', 10, 'Y', 'N', 0, 0, '2026-12-17 13:24:38.723456', '2026-12-17 13:24:39.366413');
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Item_Checklist" ("ID_Catalogo_Item_Checklist", "Codigo", "Descripcion", "Ayuda", "Etapa", "Condicion", "Es_Critico", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (16, 'SAL_AYUDANTE_VERIFICADO', 'Verificó la salida del ayudante de descarga', 'Sale sin llevar materiales ni equipos de la empresa.', 'SALIDA', 'SIEMPRE', 'N', 20, 'Y', 'N', 0, 0, '2026-12-17 13:24:39.270813', '2026-12-17 13:24:39.366413');
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Item_Checklist" ("ID_Catalogo_Item_Checklist", "Codigo", "Descripcion", "Ayuda", "Etapa", "Condicion", "Es_Critico", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (17, 'SAL_DESPACHO_GUIA', 'Guía de remisión revisada: los productos que salen coinciden con la guía (OF/OV) y todo está correcto.', 'Revise la guía de remisión contra la carga antes de dejar salir el vehículo.', 'SALIDA', 'SIEMPRE', 'Y', 11, 'Y', 'N', 0, NULL, '2026-12-17 13:24:41.029725', NULL);


--
-- Data for Name: Catalogo_Motivo_Visita; Type: TABLE DATA; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -
--

INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Motivo_Visita" ("ID_Catalogo_Motivo_Visita", "Codigo", "Descripcion", "Es_Otro", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (1, 'PRESENTACION_COMERCIAL', 'Presentación de propuesta comercial', 'N', 1, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.155993', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Motivo_Visita" ("ID_Catalogo_Motivo_Visita", "Codigo", "Descripcion", "Es_Otro", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (2, 'REUNION_COORDINACION', 'Reunión de coordinación', 'N', 2, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.155993', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Motivo_Visita" ("ID_Catalogo_Motivo_Visita", "Codigo", "Descripcion", "Es_Otro", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (3, 'VISITA_TECNICA', 'Visita técnica', 'N', 3, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.155993', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Motivo_Visita" ("ID_Catalogo_Motivo_Visita", "Codigo", "Descripcion", "Es_Otro", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (4, 'AUDITORIA_INSPECCION', 'Auditoría o inspección', 'N', 4, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.155993', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Motivo_Visita" ("ID_Catalogo_Motivo_Visita", "Codigo", "Descripcion", "Es_Otro", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (5, 'OTRO', 'Otro', 'Y', 99, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.155993', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Motivo_Visita" ("ID_Catalogo_Motivo_Visita", "Codigo", "Descripcion", "Es_Otro", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (6, 'SERVICIO_CONTRATISTA', 'Servicio o trabajo de contratista', 'N', 90, 'Y', 'N', 0, NULL, '2026-12-17 13:24:38.241475', NULL);


--
-- Data for Name: Catalogo_Tipo_Acceso; Type: TABLE DATA; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -
--

INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tipo_Acceso" ("ID_Catalogo_Tipo_Acceso", "Codigo", "Descripcion", "Requiere_Aprobacion", "Disponible", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (1, 'VISITA_EXTERNA', 'Visitante externo', 'Y', 'Y', 1, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.153575', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tipo_Acceso" ("ID_Catalogo_Tipo_Acceso", "Codigo", "Descripcion", "Requiere_Aprobacion", "Disponible", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (2, 'CONTRATISTA', 'Contratista', 'Y', 'Y', 2, 'Y', 'N', 0, 0, '2026-12-17 13:24:37.153575', '2026-12-17 13:24:38.241475');
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tipo_Acceso" ("ID_Catalogo_Tipo_Acceso", "Codigo", "Descripcion", "Requiere_Aprobacion", "Disponible", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (4, 'INTERNO_VISITANTE', 'Personal interno visitante', 'Y', 'N', 4, 'N', 'N', 0, 0, '2026-12-17 13:24:37.153575', '2026-12-17 13:24:38.241475');


--
-- Data for Name: Catalogo_Tipo_Incidencia; Type: TABLE DATA; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -
--

INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tipo_Incidencia" ("ID_Catalogo_Tipo_Incidencia", "Codigo", "Descripcion", "Es_Otro", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (1, 'HURTO', 'Hurto', 'N', 1, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.157865', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tipo_Incidencia" ("ID_Catalogo_Tipo_Incidencia", "Codigo", "Descripcion", "Es_Otro", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (2, 'ROBO', 'Robo', 'N', 2, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.157865', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tipo_Incidencia" ("ID_Catalogo_Tipo_Incidencia", "Codigo", "Descripcion", "Es_Otro", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (3, 'USO_NO_AUTORIZADO_AREA', 'Uso no autorizado de área', 'N', 3, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.157865', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tipo_Incidencia" ("ID_Catalogo_Tipo_Incidencia", "Codigo", "Descripcion", "Es_Otro", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (4, 'USO_NO_AUTORIZADO_EQUIPO', 'Uso no autorizado de equipos', 'N', 4, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.157865', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tipo_Incidencia" ("ID_Catalogo_Tipo_Incidencia", "Codigo", "Descripcion", "Es_Otro", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (5, 'DANO_INSTALACIONES', 'Daño a instalaciones', 'N', 5, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.157865', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tipo_Incidencia" ("ID_Catalogo_Tipo_Incidencia", "Codigo", "Descripcion", "Es_Otro", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (6, 'OTRO', 'Otro', 'Y', 99, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.157865', NULL);


--
-- Data for Name: Catalogo_Tratamiento_Desviacion; Type: TABLE DATA; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -
--

INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tratamiento_Desviacion" ("ID_Catalogo_Tratamiento_Desviacion", "Codigo", "Descripcion", "Aplica_Ingreso", "Aplica_Salida", "Resultado_Ingreso", "Resultado_Salida", "Es_Otro", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (1, 'LIBERACION', 'Liberación', 'Y', 'Y', 'INGRESA', 'SALE', 'N', 1, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.156911', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tratamiento_Desviacion" ("ID_Catalogo_Tratamiento_Desviacion", "Codigo", "Descripcion", "Aplica_Ingreso", "Aplica_Salida", "Resultado_Ingreso", "Resultado_Salida", "Es_Otro", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (2, 'REGULARIZACION', 'Regularización', 'Y', 'Y', 'INGRESA', 'SALE', 'N', 2, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.156911', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tratamiento_Desviacion" ("ID_Catalogo_Tratamiento_Desviacion", "Codigo", "Descripcion", "Aplica_Ingreso", "Aplica_Salida", "Resultado_Ingreso", "Resultado_Salida", "Es_Otro", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (3, 'RESTRICCION_ZONA_ADM', 'Restricción a zona administrativa', 'Y', 'N', 'INGRESA_RESTRINGIDO', NULL, 'N', 3, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.156911', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tratamiento_Desviacion" ("ID_Catalogo_Tratamiento_Desviacion", "Codigo", "Descripcion", "Aplica_Ingreso", "Aplica_Salida", "Resultado_Ingreso", "Resultado_Salida", "Es_Otro", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (4, 'DENEGATORIA', 'Denegatoria de acceso', 'Y', 'N', 'NO_INGRESA', NULL, 'N', 4, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.156911', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tratamiento_Desviacion" ("ID_Catalogo_Tratamiento_Desviacion", "Codigo", "Descripcion", "Aplica_Ingreso", "Aplica_Salida", "Resultado_Ingreso", "Resultado_Salida", "Es_Otro", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (5, 'RETENCION_ELEMENTO', 'Retención del elemento', 'N', 'Y', NULL, 'SALE_RETIENE_ELEMENTO', 'N', 5, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.156911', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tratamiento_Desviacion" ("ID_Catalogo_Tratamiento_Desviacion", "Codigo", "Descripcion", "Aplica_Ingreso", "Aplica_Salida", "Resultado_Ingreso", "Resultado_Salida", "Es_Otro", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (6, 'OTRO', 'Otro', 'Y', 'Y', NULL, NULL, 'Y', 99, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.156911', NULL);


--
-- Data for Name: Catalogo_Zona_Acceso; Type: TABLE DATA; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -
--

INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Zona_Acceso" ("ID_Catalogo_Zona_Acceso", "ID_Catalogo_Sede", "Codigo", "Descripcion", "Tipo_Zona", "Exige_SCTR", "Exige_EPP", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (1, 1, 'OFICINAS_ADM', 'Oficinas administrativas', 'ADMINISTRATIVA', 'N', 'N', 1, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.154563', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Zona_Acceso" ("ID_Catalogo_Zona_Acceso", "ID_Catalogo_Sede", "Codigo", "Descripcion", "Tipo_Zona", "Exige_SCTR", "Exige_EPP", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (2, 1, 'OFICINA_1P', 'Oficina 1er piso', 'ADMINISTRATIVA', 'N', 'N', 2, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.154563', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Zona_Acceso" ("ID_Catalogo_Zona_Acceso", "ID_Catalogo_Sede", "Codigo", "Descripcion", "Tipo_Zona", "Exige_SCTR", "Exige_EPP", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (3, 1, 'OFICINA_2P', 'Oficina 2do piso', 'ADMINISTRATIVA', 'N', 'N', 3, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.154563', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Zona_Acceso" ("ID_Catalogo_Zona_Acceso", "ID_Catalogo_Sede", "Codigo", "Descripcion", "Tipo_Zona", "Exige_SCTR", "Exige_EPP", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (4, 1, 'ALMACEN_GENERAL', 'Almacén general', 'OPERATIVA', 'Y', 'Y', 4, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.154563', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Zona_Acceso" ("ID_Catalogo_Zona_Acceso", "ID_Catalogo_Sede", "Codigo", "Descripcion", "Tipo_Zona", "Exige_SCTR", "Exige_EPP", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (5, 1, 'PRODUCTO_TERMINADO', 'Producto terminado', 'OPERATIVA', 'Y', 'Y', 5, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.154563', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Zona_Acceso" ("ID_Catalogo_Zona_Acceso", "ID_Catalogo_Sede", "Codigo", "Descripcion", "Tipo_Zona", "Exige_SCTR", "Exige_EPP", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (6, 1, 'ALMACEN_MANTENIMIENTO', 'Almacén de material para mantenimiento y reparación', 'OPERATIVA', 'Y', 'Y', 6, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.154563', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Zona_Acceso" ("ID_Catalogo_Zona_Acceso", "ID_Catalogo_Sede", "Codigo", "Descripcion", "Tipo_Zona", "Exige_SCTR", "Exige_EPP", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (7, 1, 'CORTE_CU', 'Corte Cu (planta)', 'OPERATIVA', 'Y', 'Y', 7, 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.154563', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Zona_Acceso" ("ID_Catalogo_Zona_Acceso", "ID_Catalogo_Sede", "Codigo", "Descripcion", "Tipo_Zona", "Exige_SCTR", "Exige_EPP", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (8, 2, 'OFICINAS_ADM', 'Oficinas administrativas', 'ADMINISTRATIVA', 'N', 'N', 1, 'Y', 'N', 0, NULL, '2026-12-17 13:24:38.241475', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Catalogo_Zona_Acceso" ("ID_Catalogo_Zona_Acceso", "ID_Catalogo_Sede", "Codigo", "Descripcion", "Tipo_Zona", "Exige_SCTR", "Exige_EPP", "Orden", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (9, 1, 'ESCLUSA_VEHICULAR', 'Esclusa vehicular', 'OPERATIVA', 'Y', 'Y', 90, 'Y', 'N', 0, NULL, '2026-12-17 13:24:38.33647', NULL);


--
-- Data for Name: Tipo_Acceso_Item_Checklist; Type: TABLE DATA; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -
--

INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Item_Checklist" ("ID_Tipo_Acceso_Item_Checklist", "ID_Catalogo_Tipo_Acceso", "ID_Catalogo_Item_Checklist", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Tipo_Acceso_Subtipo") VALUES (1, 1, 1, 'N', 0, NULL, '2026-12-17 13:24:37.160148', NULL, NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Item_Checklist" ("ID_Tipo_Acceso_Item_Checklist", "ID_Catalogo_Tipo_Acceso", "ID_Catalogo_Item_Checklist", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Tipo_Acceso_Subtipo") VALUES (2, 1, 2, 'N', 0, NULL, '2026-12-17 13:24:37.160148', NULL, NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Item_Checklist" ("ID_Tipo_Acceso_Item_Checklist", "ID_Catalogo_Tipo_Acceso", "ID_Catalogo_Item_Checklist", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Tipo_Acceso_Subtipo") VALUES (3, 1, 3, 'N', 0, NULL, '2026-12-17 13:24:37.160148', NULL, NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Item_Checklist" ("ID_Tipo_Acceso_Item_Checklist", "ID_Catalogo_Tipo_Acceso", "ID_Catalogo_Item_Checklist", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Tipo_Acceso_Subtipo") VALUES (4, 1, 4, 'N', 0, NULL, '2026-12-17 13:24:37.160148', NULL, NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Item_Checklist" ("ID_Tipo_Acceso_Item_Checklist", "ID_Catalogo_Tipo_Acceso", "ID_Catalogo_Item_Checklist", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Tipo_Acceso_Subtipo") VALUES (5, 1, 5, 'N', 0, NULL, '2026-12-17 13:24:37.160148', NULL, NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Item_Checklist" ("ID_Tipo_Acceso_Item_Checklist", "ID_Catalogo_Tipo_Acceso", "ID_Catalogo_Item_Checklist", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Tipo_Acceso_Subtipo") VALUES (6, 1, 6, 'N', 0, NULL, '2026-12-17 13:24:37.160148', NULL, NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Item_Checklist" ("ID_Tipo_Acceso_Item_Checklist", "ID_Catalogo_Tipo_Acceso", "ID_Catalogo_Item_Checklist", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Tipo_Acceso_Subtipo") VALUES (7, 1, 7, 'N', 0, NULL, '2026-12-17 13:24:37.160148', NULL, NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Item_Checklist" ("ID_Tipo_Acceso_Item_Checklist", "ID_Catalogo_Tipo_Acceso", "ID_Catalogo_Item_Checklist", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Tipo_Acceso_Subtipo") VALUES (8, 1, 8, 'N', 0, NULL, '2026-12-17 13:24:37.160148', NULL, NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Item_Checklist" ("ID_Tipo_Acceso_Item_Checklist", "ID_Catalogo_Tipo_Acceso", "ID_Catalogo_Item_Checklist", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Tipo_Acceso_Subtipo") VALUES (9, 1, 9, 'N', 0, NULL, '2026-12-17 13:24:37.160148', NULL, NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Item_Checklist" ("ID_Tipo_Acceso_Item_Checklist", "ID_Catalogo_Tipo_Acceso", "ID_Catalogo_Item_Checklist", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Tipo_Acceso_Subtipo") VALUES (10, 1, 10, 'N', 0, NULL, '2026-12-17 13:24:37.160148', NULL, NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Item_Checklist" ("ID_Tipo_Acceso_Item_Checklist", "ID_Catalogo_Tipo_Acceso", "ID_Catalogo_Item_Checklist", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Tipo_Acceso_Subtipo") VALUES (11, 1, 11, 'N', 0, NULL, '2026-12-17 13:24:37.160148', NULL, NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Item_Checklist" ("ID_Tipo_Acceso_Item_Checklist", "ID_Catalogo_Tipo_Acceso", "ID_Catalogo_Item_Checklist", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Tipo_Acceso_Subtipo") VALUES (12, 1, 12, 'N', 0, NULL, '2026-12-17 13:24:37.160148', NULL, NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Item_Checklist" ("ID_Tipo_Acceso_Item_Checklist", "ID_Catalogo_Tipo_Acceso", "ID_Catalogo_Item_Checklist", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Tipo_Acceso_Subtipo") VALUES (13, 1, 13, 'N', 0, NULL, '2026-12-17 13:24:37.160148', NULL, NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Item_Checklist" ("ID_Tipo_Acceso_Item_Checklist", "ID_Catalogo_Tipo_Acceso", "ID_Catalogo_Item_Checklist", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Tipo_Acceso_Subtipo") VALUES (19, 2, 5, 'N', 0, NULL, '2026-12-17 13:24:39.18255', NULL, NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Item_Checklist" ("ID_Tipo_Acceso_Item_Checklist", "ID_Catalogo_Tipo_Acceso", "ID_Catalogo_Item_Checklist", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Tipo_Acceso_Subtipo") VALUES (20, 2, 13, 'N', 0, NULL, '2026-12-17 13:24:39.18255', NULL, NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Item_Checklist" ("ID_Tipo_Acceso_Item_Checklist", "ID_Catalogo_Tipo_Acceso", "ID_Catalogo_Item_Checklist", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Tipo_Acceso_Subtipo") VALUES (21, 2, 12, 'N', 0, NULL, '2026-12-17 13:24:39.18255', NULL, NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Item_Checklist" ("ID_Tipo_Acceso_Item_Checklist", "ID_Catalogo_Tipo_Acceso", "ID_Catalogo_Item_Checklist", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Tipo_Acceso_Subtipo") VALUES (22, 2, 10, 'N', 0, NULL, '2026-12-17 13:24:39.18255', NULL, NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Item_Checklist" ("ID_Tipo_Acceso_Item_Checklist", "ID_Catalogo_Tipo_Acceso", "ID_Catalogo_Item_Checklist", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Tipo_Acceso_Subtipo") VALUES (23, 2, 11, 'N', 0, NULL, '2026-12-17 13:24:39.18255', NULL, NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Item_Checklist" ("ID_Tipo_Acceso_Item_Checklist", "ID_Catalogo_Tipo_Acceso", "ID_Catalogo_Item_Checklist", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Tipo_Acceso_Subtipo") VALUES (24, 2, 7, 'N', 0, NULL, '2026-12-17 13:24:39.18255', NULL, NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Item_Checklist" ("ID_Tipo_Acceso_Item_Checklist", "ID_Catalogo_Tipo_Acceso", "ID_Catalogo_Item_Checklist", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Tipo_Acceso_Subtipo") VALUES (25, 2, 9, 'N', 0, NULL, '2026-12-17 13:24:39.18255', NULL, NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Item_Checklist" ("ID_Tipo_Acceso_Item_Checklist", "ID_Catalogo_Tipo_Acceso", "ID_Catalogo_Item_Checklist", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Tipo_Acceso_Subtipo") VALUES (26, 2, 3, 'N', 0, NULL, '2026-12-17 13:24:39.18255', NULL, NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Item_Checklist" ("ID_Tipo_Acceso_Item_Checklist", "ID_Catalogo_Tipo_Acceso", "ID_Catalogo_Item_Checklist", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Tipo_Acceso_Subtipo") VALUES (27, 2, 1, 'N', 0, NULL, '2026-12-17 13:24:39.18255', NULL, NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Item_Checklist" ("ID_Tipo_Acceso_Item_Checklist", "ID_Catalogo_Tipo_Acceso", "ID_Catalogo_Item_Checklist", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Tipo_Acceso_Subtipo") VALUES (28, 2, 4, 'N', 0, NULL, '2026-12-17 13:24:39.18255', NULL, NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Item_Checklist" ("ID_Tipo_Acceso_Item_Checklist", "ID_Catalogo_Tipo_Acceso", "ID_Catalogo_Item_Checklist", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate", "ID_Tipo_Acceso_Subtipo") VALUES (29, 2, 6, 'N', 0, NULL, '2026-12-17 13:24:39.18255', NULL, NULL);


--
-- Data for Name: Tipo_Acceso_Paso_Aprobacion; Type: TABLE DATA; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -
--

INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Paso_Aprobacion" ("ID_Tipo_Acceso_Paso_Aprobacion", "ID_Catalogo_Tipo_Acceso", "Orden", "Codigo", "Descripcion", "Alcance", "Tipo_Aprobador", "ID_Rol", "Condicion", "Obligatorio", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (1, 1, 1, 'AUTORIZACION', 'Autorización del Coordinador de Control de Activos y SST', 'PERSONA', 'ROL', 2, 'SIEMPRE', 'Y', 'Y', 'N', 0, NULL, '2026-12-17 13:24:37.579094', NULL);
INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Paso_Aprobacion" ("ID_Tipo_Acceso_Paso_Aprobacion", "ID_Catalogo_Tipo_Acceso", "Orden", "Codigo", "Descripcion", "Alcance", "Tipo_Aprobador", "ID_Rol", "Condicion", "Obligatorio", "Activo", "Eliminado", "UsuarioID_Create", "UsuarioID_Update", "CreateDate", "UpdateDate") VALUES (2, 2, 1, 'AUTORIZACION', 'Autorización del Coordinador de Control de Activos y SST', 'PERSONA', 'ROL', 2, 'SIEMPRE', 'Y', 'Y', 'N', 0, NULL, '2026-12-17 13:24:38.241475', NULL);


--
-- Name: Catalogo_Area_ID_Catalogo_Area_seq; Type: SEQUENCE SET; Schema: CAF_GOVERNANCE; Owner: -
--

SELECT pg_catalog.setval('"CAF_GOVERNANCE"."Catalogo_Area_ID_Catalogo_Area_seq"', 8, true);


--
-- Name: Catalogo_Cargo_ID_Catalogo_Cargo_seq; Type: SEQUENCE SET; Schema: CAF_GOVERNANCE; Owner: -
--

SELECT pg_catalog.setval('"CAF_GOVERNANCE"."Catalogo_Cargo_ID_Catalogo_Cargo_seq"', 5, true);


--
-- Name: Catalogo_Empresa_Grupo_ID_Catalogo_Empresa_Grupo_seq; Type: SEQUENCE SET; Schema: CAF_GOVERNANCE; Owner: -
--

SELECT pg_catalog.setval('"CAF_GOVERNANCE"."Catalogo_Empresa_Grupo_ID_Catalogo_Empresa_Grupo_seq"', 5, true);


--
-- Name: Catalogo_Licencia_ID_Catalogo_Licencia_seq; Type: SEQUENCE SET; Schema: CAF_GOVERNANCE; Owner: -
--

SELECT pg_catalog.setval('"CAF_GOVERNANCE"."Catalogo_Licencia_ID_Catalogo_Licencia_seq"', 49, true);


--
-- Name: Catalogo_Sede_ID_Catalogo_Sede_seq; Type: SEQUENCE SET; Schema: CAF_GOVERNANCE; Owner: -
--

SELECT pg_catalog.setval('"CAF_GOVERNANCE"."Catalogo_Sede_ID_Catalogo_Sede_seq"', 9, true);


--
-- Name: Catalogo_Tipo_Documento_ID_Catalogo_Tipo_Documento_seq; Type: SEQUENCE SET; Schema: CAF_GOVERNANCE; Owner: -
--

SELECT pg_catalog.setval('"CAF_GOVERNANCE"."Catalogo_Tipo_Documento_ID_Catalogo_Tipo_Documento_seq"', 7, true);


--
-- Name: CAF_Parametro_ID_Parametro_seq; Type: SEQUENCE SET; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -
--

SELECT pg_catalog.setval('"TRIANONSATELITAL_CAF_PRODD"."CAF_Parametro_ID_Parametro_seq"', 21, true);


--
-- Name: CAF_Rol_ID_Licencia_seq; Type: SEQUENCE SET; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -
--

SELECT pg_catalog.setval('"TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_ID_Licencia_seq"', 40, true);


--
-- Name: Catalogo_Item_Checklist_ID_Catalogo_Item_Checklist_seq; Type: SEQUENCE SET; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -
--

SELECT pg_catalog.setval('"TRIANONSATELITAL_CAF_PRODD"."Catalogo_Item_Checklist_ID_Catalogo_Item_Checklist_seq"', 24, true);


--
-- Name: Catalogo_Motivo_Visita_ID_Catalogo_Motivo_Visita_seq; Type: SEQUENCE SET; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -
--

SELECT pg_catalog.setval('"TRIANONSATELITAL_CAF_PRODD"."Catalogo_Motivo_Visita_ID_Catalogo_Motivo_Visita_seq"', 12, true);


--
-- Name: Catalogo_Tipo_Acceso_ID_Catalogo_Tipo_Acceso_seq; Type: SEQUENCE SET; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -
--

SELECT pg_catalog.setval('"TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tipo_Acceso_ID_Catalogo_Tipo_Acceso_seq"', 9, true);


--
-- Name: Catalogo_Tipo_Incidencia_ID_Catalogo_Tipo_Incidencia_seq; Type: SEQUENCE SET; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -
--

SELECT pg_catalog.setval('"TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tipo_Incidencia_ID_Catalogo_Tipo_Incidencia_seq"', 8, true);


--
-- Name: Catalogo_Tratamiento_Desviaci_ID_Catalogo_Tratamiento_Desvi_seq; Type: SEQUENCE SET; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -
--

SELECT pg_catalog.setval('"TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tratamiento_Desviaci_ID_Catalogo_Tratamiento_Desvi_seq"', 14, true);


--
-- Name: Catalogo_Zona_Acceso_ID_Catalogo_Zona_Acceso_seq; Type: SEQUENCE SET; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -
--

SELECT pg_catalog.setval('"TRIANONSATELITAL_CAF_PRODD"."Catalogo_Zona_Acceso_ID_Catalogo_Zona_Acceso_seq"', 17, true);


--
-- Name: Licencia_Permiso_ID_Licencia_Permiso_seq; Type: SEQUENCE SET; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -
--

SELECT pg_catalog.setval('"TRIANONSATELITAL_CAF_PRODD"."Licencia_Permiso_ID_Licencia_Permiso_seq"', 73, true);


--
-- Name: Tipo_Acceso_Item_Checklist_ID_Tipo_Acceso_Item_Checklist_seq; Type: SEQUENCE SET; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -
--

SELECT pg_catalog.setval('"TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Item_Checklist_ID_Tipo_Acceso_Item_Checklist_seq"', 44, true);


--
-- Name: Tipo_Acceso_Paso_Aprobacion_ID_Tipo_Acceso_Paso_Aprobacion_seq; Type: SEQUENCE SET; Schema: TRIANONSATELITAL_CAF_PRODD; Owner: -
--

SELECT pg_catalog.setval('"TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Paso_Aprobacion_ID_Tipo_Acceso_Paso_Aprobacion_seq"', 21, true);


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
                AND (quote_ident(n.nspname) || '.' || quote_ident(c.relname)) IN ('"CAF_GOVERNANCE"."Catalogo_Area"', '"CAF_GOVERNANCE"."Catalogo_Cargo"', '"CAF_GOVERNANCE"."Catalogo_Empresa_Grupo"', '"CAF_GOVERNANCE"."Catalogo_Licencia"', '"CAF_GOVERNANCE"."Catalogo_Sede"', '"CAF_GOVERNANCE"."Catalogo_Tipo_Documento"', '"TRIANONSATELITAL_CAF_PRODD"."CAF_Parametro"', '"TRIANONSATELITAL_CAF_PRODD"."CAF_Rol"', '"TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia"', '"TRIANONSATELITAL_CAF_PRODD"."CAF_Tipo_Documento_Regla"', '"TRIANONSATELITAL_CAF_PRODD"."Catalogo_Item_Checklist"', '"TRIANONSATELITAL_CAF_PRODD"."Catalogo_Motivo_Visita"', '"TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tipo_Acceso"', '"TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tipo_Incidencia"', '"TRIANONSATELITAL_CAF_PRODD"."Catalogo_Tratamiento_Desviacion"', '"TRIANONSATELITAL_CAF_PRODD"."Catalogo_Zona_Acceso"', '"TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Item_Checklist"', '"TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Paso_Aprobacion"')
    LOOP
        q := format('SELECT setval(pg_get_serial_sequence(%L, %L), GREATEST(COALESCE((SELECT MAX(%I) FROM %I.%I), 0), 1))',
                    quote_ident(r.nspname) || '.' || quote_ident(r.relname), r.attname, r.attname, r.nspname, r.relname);
        EXECUTE q;
    END LOOP;
END $$;
