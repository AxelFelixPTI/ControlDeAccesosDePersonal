-- =============================================================================
-- 11_F5E_EQUIPOS_HERRAMIENTAS.sql · Fase F5e (D-033)
-- Qué agrega:
--   1. Esquema TRIANONSATELITAL: ESPEJO con DATOS FICTICIOS del inventario de equipos de SAP HANA (mismas tablas y columnas útiles,
--      mismo nombre de esquema). Sirve para desarrollar y probar la búsqueda; en producción se reemplaza por el inventario real.
--      No tiene Asignado, Ubicacion ni datos de personas. Las series y los IMEI son inventados.
--   2. Tablas propias en TRIANONSATELITAL_CAF_PRODD:
--        CAF_Equipo_Conocido  catálogo de equipos y herramientas ya vistos (la «caché» de la búsqueda; sin datos de personas).
--        CAF_Persona_Item     lo que cada persona de una solicitud declara que trae (formatos G-FSCA-009 equipos y G-FSCA-010 herramientas).
--        CAF_Persona_Firma    firma en pantalla de quien ingresa o sale cuando tiene ítems.
--   3. Parámetro EQUIPO_TIPOS_INVENTARIO: códigos de tipo de equipo del inventario que se ofrecen en la búsqueda.
-- Idempotente. Una sola ejecución por base en el restaurador (va después del 10).
-- =============================================================================
CREATE SCHEMA IF NOT EXISTS "TRIANONSATELITAL";

CREATE TABLE IF NOT EXISTS "TRIANONSATELITAL"."Inventario_Tipo_Equipo" (
    "Codigo"      VARCHAR(50)  NOT NULL PRIMARY KEY,
    "Descripcion" VARCHAR(200) NOT NULL,
    "Serie"       VARCHAR(50),
    "Eliminado"   VARCHAR(2)   NOT NULL DEFAULT 'NO'
);
CREATE TABLE IF NOT EXISTS "TRIANONSATELITAL"."Inventario_Tipo_Marca" (
    "Codigo"      VARCHAR(50)  NOT NULL PRIMARY KEY,
    "Descripcion" VARCHAR(200) NOT NULL,
    "Eliminado"   VARCHAR(2)   NOT NULL DEFAULT 'NO'
);
CREATE TABLE IF NOT EXISTS "TRIANONSATELITAL"."Inventario_Equipo" (
    "EquipoID"           INT          NOT NULL PRIMARY KEY,
    "Codigo_Tipo_Equipo" VARCHAR(50)  NOT NULL,
    "Serie_Activo"       VARCHAR(50),
    "Correlativo_Activo" INT,
    "Codigo_Activo"      VARCHAR(50),
    "Codigo_Marca"       VARCHAR(50),
    "Modelo"             VARCHAR(500),
    "Serie"              VARCHAR(500),
    "IMEI"               VARCHAR(50),
    "Eliminado"          VARCHAR(2)   NOT NULL DEFAULT 'NO'
);

INSERT INTO "TRIANONSATELITAL"."Inventario_Tipo_Equipo" ("Codigo","Descripcion","Serie","Eliminado")
SELECT * FROM (VALUES
  ('01','Anexo ','EC006','SI'),
  ('02','Central Telefónica','EC006','SI'),
  ('03','Celulares','EC006','SI'),
  ('04','CPU','PC006','SI'),
  ('05','Disco Externo','EC006','SI'),
  ('06','Impresora','IM006','SI'),
  ('07','Laptop','LP006','SI'),
  ('08','Monitor','PT006','SI'),
  ('09','Plotter','PL006','SI'),
  ('10','Proyectores','EC006','SI'),
  ('11','Servidor','SV006','SI'),
  ('12','Switch','EC006','SI'),
  ('13','UPS','EC006','SI'),
  ('14','Teléfono Celular','TEL06','SI'),
  ('15','Tablet','EC006','SI'),
  ('16','USB WIFI','EC006','SI'),
  ('17','Módem','EC006','SI'),
  ('18','Anexo','EC007','NO'),
  ('19','Central Telefónica','EC007','NO'),
  ('20','CPU','PC007','NO'),
  ('21','Disco Externo','EC007','NO'),
  ('22','Impresora','IM007','NO'),
  ('23','Laptop','LP007','NO'),
  ('24','Monitor','PT007','NO'),
  ('25','Plotter','PL007','NO'),
  ('26','Proyectores','EC007','NO'),
  ('27','Servidor','SV007','NO'),
  ('28','Switch','EC007','NO'),
  ('29','UPS','EC007','NO'),
  ('30','Teléfono Celular','TEL06','NO'),
  ('31','Tablet','EC007','NO'),
  ('32','USB WIFI','EC007','NO'),
  ('33','Módem','EC007','NO')
) AS V(c,d,s,e) WHERE NOT EXISTS (SELECT 1 FROM "TRIANONSATELITAL"."Inventario_Tipo_Equipo" X WHERE X."Codigo" = V.c);

INSERT INTO "TRIANONSATELITAL"."Inventario_Tipo_Marca" ("Codigo","Descripcion","Eliminado")
SELECT * FROM (VALUES
  ('01','AOC','NO'),
  ('02','Apple','NO'),
  ('03','Asus','NO'),
  ('04','Benq','NO'),
  ('05','Cisco','NO'),
  ('06','Dell','NO'),
  ('07','D-Link','NO'),
  ('08','Epson','NO'),
  ('09','Fortinate','NO'),
  ('10','Forza Power Technologies','NO'),
  ('11','Huawei','NO'),
  ('12','HP','NO'),
  ('13','IBM','NO'),
  ('14','Lenovo','NO'),
  ('15','LG','NO'),
  ('16','Panasonic','NO'),
  ('17','Ricoh','NO'),
  ('18','Samsung','NO'),
  ('19','Seagate','NO'),
  ('20','Smart-UPS','NO'),
  ('21','Sony','NO'),
  ('22','Toshiba','NO'),
  ('23','Trendnet','NO'),
  ('24','Viewsonic','NO'),
  ('25','Western Digital','NO'),
  ('26','Tp-Link','NO'),
  ('27','YEALINK','NO'),
  ('28','Xiaomi','NO'),
  ('29','Motorola','NO'),
  ('30','MSI','NO')
) AS V(c,d,e) WHERE NOT EXISTS (SELECT 1 FROM "TRIANONSATELITAL"."Inventario_Tipo_Marca" X WHERE X."Codigo" = V.c);

INSERT INTO "TRIANONSATELITAL"."Inventario_Equipo" ("EquipoID","Codigo_Tipo_Equipo","Serie_Activo","Correlativo_Activo","Codigo_Activo","Codigo_Marca","Modelo","Serie","IMEI","Eliminado")
SELECT * FROM (VALUES
  (1,'07','LP006',1,'LP006-001','14','Lenovo V15 G5 IRL','PF4548NM86',NULL,'NO'),
  (2,'07','LP006',2,'LP006-002','14','Lenovo ideapad 5-15IIL05 Laptop - Type 81YK','PFMG4VKFC1',NULL,'NO'),
  (3,'07','LP006',3,'LP006-003','14','Lenovo Legion Y545','PF4LA9EDCN',NULL,'NO'),
  (4,'07','LP006',4,'LP006-004','14','ThinkPad T16 i7-1355U 32GB 512GB SSD W11P','PFRB5W4N9Q',NULL,'NO'),
  (5,'07','LP006',5,'LP006-005','12','HP 250 G6 Notebook PC','U7AF5T2FS',NULL,'NO'),
  (6,'07','LP006',6,'LP006-006','06','INSPIRON 14','WQ8UBEG1G',NULL,'NO'),
  (7,'07','LP006',7,'LP006-007','14','ThinkPad P16v 17-13800H 32GB','-',NULL,'NO'),
  (8,'23','LP007',1,'LP007-001','14','Lenovo V15 G5 IRL','PFU0EBAPPD',NULL,'NO'),
  (9,'23','LP007',2,'LP007-002','14','Lenovo ideapad 5-15IIL05 Laptop - Type 81YK','PF6012ENTX',NULL,'NO'),
  (10,'23','LP007',3,'LP007-003','14','Lenovo Legion Y545','PFFVXA2HJR',NULL,'NO'),
  (11,'23','LP007',4,'LP007-004','14','ThinkPad T16 i7-1355U 32GB 512GB SSD W11P','PFGAD57MN4',NULL,'NO'),
  (12,'23','LP007',5,'LP007-005','12','HP 250 G6 Notebook PC','8NJ20H12P',NULL,'NO'),
  (13,'23','LP007',6,'LP007-006','06','INSPIRON 14','ATVBPM1GC',NULL,'NO'),
  (14,'23','LP007',7,'LP007-007','14','ThinkPad P16v 17-13800H 32GB','-',NULL,'NO'),
  (15,'14','TEL06',1,'TEL06-001','18','Galaxy A36 5G SM-A366E','R5KP4SAXU0EEF','353930955972979','NO'),
  (16,'14','TEL06',2,'TEL06-002','18','Samsung Galaxy A26 5G','R5J0MKVQRNLN0','357916011084364','NO'),
  (17,'14','TEL06',3,'TEL06-003','18','Samsung Galaxy A24 SM-A245M/N','R527U9MEJQ6ET','353301467300245','NO'),
  (18,'14','TEL06',4,'TEL06-004','18','GALAXY A36 5G','R59JFZJ4X9JCB','357540091714521','NO'),
  (19,'30','TEL06',5,'TEL06-005','18','Galaxy A36 5G SM-A366E','R5E4ZCJXYF6E2','350790966909111','NO'),
  (20,'30','TEL06',6,'TEL06-006','18','Samsung Galaxy A26 5G','R5HS2X0545F98','350491703179740','NO'),
  (21,'30','TEL06',7,'TEL06-007','18','Samsung Galaxy A24 SM-A245M/N','R5ZVKN9LX47RW','356436336395322','NO'),
  (22,'30','TEL06',8,'TEL06-008','18','GALAXY A36 5G','R57YCETLH46TP','356687597510490','NO'),
  (23,'30','TEL06',9,'TEL06-009','28','Redmi Note 13','TYVBJ15NBT','353201718513374','NO'),
  (24,'30','TEL06',10,'TEL06-010','29','Moto G54','MA6CMQTY98','359263166277306','NO'),
  (25,'03','EC006',1,'EC006-001','02','iPhone 13',NULL,'358985753113361','SI'),
  (26,'15','EC006',2,'EC006-002','18','GALAXY TAB A9+','R9VWSBY8FC4X','-','NO'),
  (27,'15','EC006',3,'EC006-003','18','Samsung Galaxy Tab A11+ SM-X230','R92T7BPE3CMX','-','NO'),
  (28,'15','EC006',4,'EC006-004','18','Galaxy Tab A','R9J6K9947FQ4','-','NO'),
  (29,'31','EC007',1,'EC007-001','18','GALAXY TAB A9+','R99UL98SV0PV',NULL,'NO'),
  (30,'31','EC007',2,'EC007-002','18','Samsung Galaxy Tab A11+ SM-X230','R9K9T7N2H8A0',NULL,'NO'),
  (31,'31','EC007',3,'EC007-003','18','Galaxy Tab A','R9BC91H7FLE5',NULL,'NO'),
  (32,'05','EC006',5,'EC006-005','19','EXPANSION DESKTOP DRIVE SRD00F2','NA21TR67JX',NULL,'NO'),
  (33,'05','EC006',6,'EC006-006','25','EX4100','WU369WGN2BSJBC',NULL,'NO'),
  (34,'05','EC006',7,'EC006-007','22','Canvio Basics 1TB','S/N',NULL,'NO'),
  (35,'21','EC007',4,'EC007-004','19','EXPANSION DESKTOP DRIVE SRD00F2','NANKQAUWYR',NULL,'NO'),
  (36,'21','EC007',5,'EC007-005','25','EX4100','WU7G7H8SN93B02',NULL,'NO'),
  (37,'21','EC007',6,'EC007-006','22','Canvio Basics 1TB','S/N',NULL,'NO'),
  (38,'06','IM006',1,'IM006-001','17','RICOH IM C2010','9LPP9PJQYMW',NULL,'NO'),
  (39,'06','IM006',2,'IM006-002','08','FX-2190','WNPNGJRJFS',NULL,'NO'),
  (40,'22','IM007',1,'IM007-001','17','RICOH IM C2010','0G32JN1BGNY',NULL,'NO'),
  (41,'22','IM007',2,'IM007-002','08','FX-2190','ZH8X8NE6GB',NULL,'NO'),
  (42,'08','PT006',1,'PT006-001','30','MSI MAG-275UPD-E14 - 27" 4K/FHD Dual Mode IPS 1ms','CEC86KNMHPMLUGD',NULL,'NO'),
  (43,'08','PT006',2,'PT006-002','06','DELL','CN-J5EGW1-538Y3-PZA',NULL,'NO'),
  (44,'08','PT006',3,'PT006-003','14','Monitor Lenovo ThinkVision T24i','V5CNM25ZZ1',NULL,'NO'),
  (45,'24','PT007',1,'PT007-001','30','MSI MAG-275UPD-E14 - 27" 4K/FHD Dual Mode IPS 1ms','CENLG8AWF1N8XST',NULL,'NO'),
  (46,'24','PT007',2,'PT007-002','06','DELL','CN-HL1JXZ-3M1PM-EXV',NULL,'NO'),
  (47,'24','PT007',3,'PT007-003','14','Monitor Lenovo ThinkVision T24i','V56GAYDQTV',NULL,'NO'),
  (48,'10','EC006',8,'EC006-008','08','H428A','XP1ME087PH',NULL,'NO'),
  (49,'10','EC006',9,'EC006-009','08','H764A',NULL,NULL,'NO'),
  (50,'26','EC006',10,'EC006-010','08','H428A','1BHGRS418D',NULL,'NO'),
  (51,'26','EC006',11,'EC006-011','08','H764A',NULL,NULL,'NO'),
  (52,'16','EC006',12,'EC006-012','26','TL-WN725N USB WIFI',NULL,NULL,'NO'),
  (53,'32','EC006',13,'EC006-013','26','TL-WN725N USB WIFI',NULL,NULL,'NO'),
  (54,'17','EC006',14,'EC006-014','11','Módem Huawei E5576-508','KFN0AGSSTX829G4E','358906267278990','NO'),
  (55,'33','EC006',15,'EC006-015','11','Módem Huawei E5576-508','KF372U91VZ9U6TUU','350039026605609','NO'),
  (56,'12','EC007',7,'EC007-007','23','TEG-448WS SWITCH 48 PUERTOS',NULL,NULL,'NO'),
  (57,'18','EC007',8,'EC007-008','05','OFFICE SERV SMT-I3100','15310E-WEQ36SRC9G5KRH',NULL,'NO'),
  (58,'27','SV007',1,'SV007-001','06','PowerEdge R740','D25HPDY',NULL,'NO')
) AS V(id,t,sa,co,ca,m,mo,se,im,e) WHERE NOT EXISTS (SELECT 1 FROM "TRIANONSATELITAL"."Inventario_Equipo" X WHERE X."EquipoID" = V.id);

SET search_path TO "TRIANONSATELITAL_CAF_PRODD";

-- 2. Tablas propias ------------------------------------------------------------
-- Sin índice único parcial (HANA no lo tiene): la unicidad por serie la cuida el procedimiento de declaración.
CREATE TABLE IF NOT EXISTS "CAF_Equipo_Conocido" (
    "ID_Equipo_Conocido" BIGINT       GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
    "Clase"              VARCHAR(12)  NOT NULL,
    "Nombre"             VARCHAR(150) NOT NULL,
    "Marca_Modelo"       VARCHAR(200),
    "Serie"              VARCHAR(100),
    "Codigo_Activo"      VARCHAR(50),
    "Origen"             VARCHAR(12)  NOT NULL DEFAULT 'DECLARADO',
    "ID_Inventario"      BIGINT,
    "Fecha_Verificacion"  TIMESTAMP,
    "Veces_Usado"        INT          NOT NULL DEFAULT 1,
    "Ultima_Vez"         TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "Eliminado"          CHAR(1)      NOT NULL DEFAULT 'N',
    "UsuarioID_Create"   BIGINT       NOT NULL,
    "UsuarioID_Update"   BIGINT,
    "CreateDate"         TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "UpdateDate"         TIMESTAMP,
    CONSTRAINT "CK_CAF_Equipo_Conocido_Clase"  CHECK ("Clase" IN ('EQUIPO','HERRAMIENTA')),
    CONSTRAINT "CK_CAF_Equipo_Conocido_Origen" CHECK ("Origen" IN ('DECLARADO','INVENTARIO')),
    CONSTRAINT "CK_CAF_Equipo_Conocido_Elim"   CHECK ("Eliminado" IN ('Y','N'))
);
CREATE INDEX IF NOT EXISTS "IX_CAF_Equipo_Conocido_Serie" ON "CAF_Equipo_Conocido" ("Clase", "Serie");
CREATE INDEX IF NOT EXISTS "IX_CAF_Equipo_Conocido_Activo" ON "CAF_Equipo_Conocido" ("Codigo_Activo");

CREATE TABLE IF NOT EXISTS "CAF_Persona_Item" (
    "ID_Persona_Item"       BIGINT       GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
    "ID_Solicitud_Persona"  BIGINT       NOT NULL,
    "Clase"                 VARCHAR(12)  NOT NULL,
    "Nombre"                VARCHAR(150) NOT NULL,
    "Marca_Modelo"          VARCHAR(200),
    "Serie"                 VARCHAR(100),
    "Cantidad"              INT          NOT NULL DEFAULT 1,
    "Observacion"           VARCHAR(300),
    "Propietario"           VARCHAR(10),
    "Origen_Declaracion"    VARCHAR(10)  NOT NULL,
    "ID_Equipo_Conocido"    BIGINT,
    "Estado_Ingreso"        VARCHAR(10)  NOT NULL DEFAULT 'PENDIENTE',
    "Fecha_Conformidad"     TIMESTAMP,
    "ID_Usuario_Conformidad" BIGINT,
    "Estado_Salida"         VARCHAR(14)  NOT NULL DEFAULT 'PENDIENTE',
    "Fecha_Cotejo"          TIMESTAMP,
    "ID_Usuario_Cotejo"     BIGINT,
    "Eliminado"             CHAR(1)      NOT NULL DEFAULT 'N',
    "UsuarioID_Create"      BIGINT       NOT NULL,
    "UsuarioID_Update"      BIGINT,
    "CreateDate"            TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "UpdateDate"            TIMESTAMP,
    CONSTRAINT "FK_CAF_Persona_Item_Persona" FOREIGN KEY ("ID_Solicitud_Persona") REFERENCES "CAF_Solicitud_Persona"("ID_Solicitud_Persona"),
    CONSTRAINT "CK_CAF_Persona_Item_Clase"   CHECK ("Clase" IN ('EQUIPO','HERRAMIENTA')),
    CONSTRAINT "CK_CAF_Persona_Item_Cant"    CHECK ("Cantidad" BETWEEN 1 AND 9999),
    CONSTRAINT "CK_CAF_Persona_Item_Prop"    CHECK ("Propietario" IS NULL OR "Propietario" IN ('GRUPO','PERSONAL','EMPRESA')),
    CONSTRAINT "CK_CAF_Persona_Item_Origen"  CHECK ("Origen_Declaracion" IN ('SOLICITUD','PORTERIA')),
    CONSTRAINT "CK_CAF_Persona_Item_Ingreso" CHECK ("Estado_Ingreso" IN ('PENDIENTE','CONFORME')),
    CONSTRAINT "CK_CAF_Persona_Item_Salida"  CHECK ("Estado_Salida" IN ('PENDIENTE','PRESENTADO','NO_PRESENTADO','OMITIDO')),
    CONSTRAINT "CK_CAF_Persona_Item_Elim"    CHECK ("Eliminado" IN ('Y','N'))
);
CREATE INDEX IF NOT EXISTS "IX_CAF_Persona_Item_Persona" ON "CAF_Persona_Item" ("ID_Solicitud_Persona");

CREATE TABLE IF NOT EXISTS "CAF_Persona_Firma" (
    "ID_Persona_Firma"      BIGINT       GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
    "ID_Solicitud_Persona"  BIGINT       NOT NULL,
    "Momento"               VARCHAR(8)   NOT NULL,
    "Firma"                 TEXT         NOT NULL,
    "Fecha_Firma"           TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "UsuarioID_Create"      BIGINT       NOT NULL,
    "CreateDate"            TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "FK_CAF_Persona_Firma_Persona" FOREIGN KEY ("ID_Solicitud_Persona") REFERENCES "CAF_Solicitud_Persona"("ID_Solicitud_Persona"),
    CONSTRAINT "CK_CAF_Persona_Firma_Momento" CHECK ("Momento" IN ('INGRESO','SALIDA'))
);
CREATE INDEX IF NOT EXISTS "IX_CAF_Persona_Firma_Persona" ON "CAF_Persona_Firma" ("ID_Solicitud_Persona", "Momento");

-- 3. Parámetro: tipos de equipo del inventario que se ofrecen ---------------------
INSERT INTO "CAF_Parametro" ("ID_Parametro", "Clave", "Valor", "Descripcion", "Eliminado", "UsuarioID_Create")
SELECT COALESCE((SELECT MAX("ID_Parametro") FROM "CAF_Parametro"), 0) + 1, 'EQUIPO_TIPOS_INVENTARIO',
       '03,05,06,07,08,10,14,15,16,17,21,22,23,24,26,30,31,32,33',
       'Códigos de tipo de equipo del inventario del Grupo que se ofrecen al buscar equipos del personal interno (separados por coma, dos dígitos).', 'N', 0
 WHERE NOT EXISTS (SELECT 1 FROM "CAF_Parametro" WHERE "Clave" = 'EQUIPO_TIPOS_INVENTARIO');
