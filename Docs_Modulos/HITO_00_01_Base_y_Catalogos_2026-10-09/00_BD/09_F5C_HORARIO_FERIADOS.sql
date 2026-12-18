-- =============================================================================
-- 09_F5C_HORARIO_FERIADOS.sql · Fase F5c (D-029, D-030)
-- Qué agrega:
--   1. CAF_Horario_Regular   horario regular por sede y día de la semana (1 = lunes ... 7 = domingo). Lo edita el coordinador.
--                            Sirve para exigir que un «Ingreso fuera de horario» caiga realmente fuera del horario.
--   2. CAF_Feriado           feriados y días no laborables (de todo el país). Origen: PRECARGADO, IMPORTADO (archivo .ics) o MANUAL.
--                            Un feriado desactivado (Activo = 'N') no cuenta; así se «quita» uno sin perder el rastro.
--   3. Licencia LIC_CAF_HORARIO_CONFIG y rol ROL_CAF_HORARIO_CONFIG (para el coordinador; solo ve y edita horario y feriados).
-- Precarga: horario de ejemplo en cada sede (lunes a jueves 08:00-17:00, viernes 08:00-14:00, sábado y domingo no laborables) y los
--   feriados nacionales de 2026 a 2030. SON UNA BASE: el coordinador debe ajustar el horario real y contrastar los feriados
--   (por ejemplo importando el .ics del calendario oficial).
-- Idempotente. Una sola ejecución por base en el restaurador (va después del 08).
-- =============================================================================
SET search_path TO "TRIANONSATELITAL_CAF_PRODD";

-- 1. Horario regular ---------------------------------------------------------
CREATE TABLE IF NOT EXISTS "CAF_Horario_Regular" (
    "ID_Catalogo_Sede"  BIGINT    NOT NULL,
    "Dia_Semana"        SMALLINT  NOT NULL,
    "Es_Laborable"      CHAR(1)   NOT NULL DEFAULT 'Y',
    "Hora_Inicio"       TIME,
    "Hora_Fin"          TIME,
    "UsuarioID_Create"  BIGINT    NOT NULL DEFAULT 0,
    "UsuarioID_Update"  BIGINT,
    "CreateDate"        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "UpdateDate"        TIMESTAMP,
    CONSTRAINT "PK_CAF_Horario_Regular" PRIMARY KEY ("ID_Catalogo_Sede", "Dia_Semana"),
    CONSTRAINT "FK_CAF_Horario_Regular_Sede" FOREIGN KEY ("ID_Catalogo_Sede") REFERENCES "CAF_GOVERNANCE"."Catalogo_Sede"("ID_Catalogo_Sede"),
    CONSTRAINT "CK_CAF_Horario_Regular_Dia" CHECK ("Dia_Semana" BETWEEN 1 AND 7),
    CONSTRAINT "CK_CAF_Horario_Regular_Lab" CHECK ("Es_Laborable" IN ('Y','N')),
    CONSTRAINT "CK_CAF_Horario_Regular_Horas" CHECK (("Es_Laborable" = 'N') OR ("Hora_Inicio" IS NOT NULL AND "Hora_Fin" IS NOT NULL AND "Hora_Inicio" < "Hora_Fin"))
);
INSERT INTO "CAF_Horario_Regular" ("ID_Catalogo_Sede","Dia_Semana","Es_Laborable","Hora_Inicio","Hora_Fin","UsuarioID_Create")
SELECT S."ID_Catalogo_Sede", D.dia,
       CASE WHEN D.dia <= 5 THEN 'Y' ELSE 'N' END,
       CASE WHEN D.dia <= 5 THEN TIME '08:00' END,
       CASE WHEN D.dia <= 4 THEN TIME '17:00' WHEN D.dia = 5 THEN TIME '14:00' END, 0
  FROM "CAF_GOVERNANCE"."Catalogo_Sede" S
 CROSS JOIN (VALUES (1),(2),(3),(4),(5),(6),(7)) AS D(dia)
 WHERE NOT EXISTS (SELECT 1 FROM "CAF_Horario_Regular" H WHERE H."ID_Catalogo_Sede" = S."ID_Catalogo_Sede" AND H."Dia_Semana" = D.dia);

-- 2. Feriados ----------------------------------------------------------------
CREATE TABLE IF NOT EXISTS "CAF_Feriado" (
    "Fecha"             DATE         NOT NULL,
    "Descripcion"       VARCHAR(150) NOT NULL,
    "Origen"            VARCHAR(12)  NOT NULL DEFAULT 'MANUAL',
    "Activo"            CHAR(1)      NOT NULL DEFAULT 'Y',
    "UsuarioID_Create"  BIGINT       NOT NULL DEFAULT 0,
    "UsuarioID_Update"  BIGINT,
    "CreateDate"        TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "UpdateDate"        TIMESTAMP,
    CONSTRAINT "PK_CAF_Feriado" PRIMARY KEY ("Fecha"),
    CONSTRAINT "CK_CAF_Feriado_Origen" CHECK ("Origen" IN ('PRECARGADO','IMPORTADO','MANUAL')),
    CONSTRAINT "CK_CAF_Feriado_Activo" CHECK ("Activo" IN ('Y','N'))
);
-- Feriados nacionales fijos, 2026 a 2030
INSERT INTO "CAF_Feriado" ("Fecha","Descripcion","Origen","UsuarioID_Create")
SELECT make_date(A.anio, F.mes, F.dia), F.nombre, 'PRECARGADO', 0
  FROM (VALUES (2026),(2027),(2028),(2029),(2030)) AS A(anio)
 CROSS JOIN (VALUES
        (1, 1,  'Año Nuevo'),
        (5, 1,  'Día del Trabajo'),
        (6, 29, 'San Pedro y San Pablo'),
        (7, 23, 'Día de la Fuerza Aérea del Perú'),
        (7, 28, 'Fiestas Patrias'),
        (7, 29, 'Fiestas Patrias'),
        (8, 6,  'Batalla de Junín'),
        (8, 30, 'Santa Rosa de Lima'),
        (10, 8, 'Combate de Angamos'),
        (10, 31,'Día de las Iglesias Evangélicas del Perú'),
        (11, 1, 'Todos los Santos'),
        (12, 8, 'Inmaculada Concepción'),
        (12, 9, 'Batalla de Ayacucho'),
        (12, 25,'Navidad')) AS F(mes, dia, nombre)
 WHERE NOT EXISTS (SELECT 1 FROM "CAF_Feriado" X WHERE X."Fecha" = make_date(A.anio, F.mes, F.dia));
-- Jueves y Viernes Santo (dependen de la Pascua de cada año)
INSERT INTO "CAF_Feriado" ("Fecha","Descripcion","Origen","UsuarioID_Create")
SELECT V.fecha, V.nombre, 'PRECARGADO', 0
  FROM (VALUES
        (DATE '2026-04-02','Jueves Santo'), (DATE '2026-04-03','Viernes Santo'),
        (DATE '2027-03-25','Jueves Santo'), (DATE '2027-03-26','Viernes Santo'),
        (DATE '2028-04-13','Jueves Santo'), (DATE '2028-04-14','Viernes Santo'),
        (DATE '2029-03-29','Jueves Santo'), (DATE '2029-03-30','Viernes Santo'),
        (DATE '2030-04-18','Jueves Santo'), (DATE '2030-04-19','Viernes Santo')) AS V(fecha, nombre)
 WHERE NOT EXISTS (SELECT 1 FROM "CAF_Feriado" X WHERE X."Fecha" = V.fecha);

-- 3. Licencia y rol del coordinador -----------------------------------------
INSERT INTO "CAF_GOVERNANCE"."Catalogo_Licencia" ("Codigo","Descripcion","Modulo","Orden","UsuarioID_Create")
SELECT 'LIC_CAF_HORARIO_CONFIG', 'Configurar el horario regular y los feriados', 'Web.ControlAccesos',
       (SELECT COALESCE(MAX("Orden"), 0) + 1 FROM "CAF_GOVERNANCE"."Catalogo_Licencia"), 0
 WHERE NOT EXISTS (SELECT 1 FROM "CAF_GOVERNANCE"."Catalogo_Licencia" WHERE "Codigo" = 'LIC_CAF_HORARIO_CONFIG');

INSERT INTO "CAF_Rol" ("Codigo","Descripcion","Modulo","Orden","UsuarioID_Create")
SELECT 'ROL_CAF_HORARIO_CONFIG', 'Horario y feriados: configurar el horario regular y el calendario de feriados (para el Coordinador)', 'CAF',
       (SELECT COALESCE(MAX("Orden"), 0) + 1 FROM "CAF_Rol"), 0
 WHERE NOT EXISTS (SELECT 1 FROM "CAF_Rol" WHERE "Codigo" = 'ROL_CAF_HORARIO_CONFIG');

INSERT INTO "CAF_Rol_Licencia" ("ID_Rol","ID_Licencia","UsuarioID_Create")
SELECT R."ID_Rol", L."ID_Licencia", 0
  FROM "CAF_Rol" R, "CAF_GOVERNANCE"."Catalogo_Licencia" L
 WHERE R."Codigo" = 'ROL_CAF_HORARIO_CONFIG' AND L."Codigo" = 'LIC_CAF_HORARIO_CONFIG'
   AND NOT EXISTS (SELECT 1 FROM "CAF_Rol_Licencia" X WHERE X."ID_Rol" = R."ID_Rol" AND X."ID_Licencia" = L."ID_Licencia" AND X."Eliminado" = 'N');
