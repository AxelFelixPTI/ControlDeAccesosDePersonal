-- =============================================================================
-- Archivo : SP_CAF_ITEM_EQUIPO_ALL.sql
-- Proyecto: Control de Accesos (piloto PostgreSQL, destino SAP HANA)
-- Schema  : TRIANONSATELITAL_CAF_PRODD
-- Fase    : F5e - Equipos y herramientas (D-033)
-- Entidad : CAF_Persona_Item, CAF_Equipo_Conocido, CAF_Persona_Firma
-- Versión : V1.0 2026-12-21
-- Requiere: scripts 01 a 11 y los SP de los Hitos 0 a 3.
-- =============================================================================
-- Qué hace
--   Cada persona de una solicitud puede traer EQUIPOS (formato G-FSCA-009: nombre, marca/modelo, N° de serie) y HERRAMIENTAS o
--   MATERIALES (formato G-FSCA-010: descripción, cantidad, N° de serie opcional, observación). Los declara el solicitante (opcional,
--   mientras la persona está ESPERADA) o Vigilancia en la puerta. Vigilancia da conformidad a cada ítem antes del ingreso y los
--   coteja a la salida; la firma en pantalla queda guardada.
-- Piezas internas
--   ERP_CAF_FN_SERIE_UTIL               serie normalizada (NULL si es basura: S/N, -, muy corta)
--   ERP_CAF_FN_ITEM_ACCESO              rol del usuario sobre una solicitud: VIGILANCIA, SOLICITANTE, LECTURA o NINGUNO
--   ERP_CAF_FN_ITEM_ESTADO_EDICION      '' si el rol puede cambiar los ítems de esa persona ahora; si no, el motivo
--   ERP_CAF_EQUIPO_CONOCIDO_REGISTRAR   alimenta el catálogo propio (la caché de la búsqueda)
-- Para la aplicación
--   ERP_CAF_EQUIPO_BUSCAR / _PREVIO   sugerencias: primero lo ya conocido, después el inventario del Grupo (solo personal interno)
--   ERP_CAF_ITEM_LISTAR         ítems de una persona o de toda una solicitud
--   ERP_CAF_ITEM_DECLARAR       agrega un ítem a una persona
--   ERP_CAF_ITEM_ACTUALIZAR     corrige un ítem (vuelve a pedir conformidad)
--   ERP_CAF_ITEM_QUITAR         quita un ítem (borrado lógico)
--   ERP_CAF_ITEM_CONFORMIDAD    Vigilancia da conformidad a un ítem o a todos los de la persona (HV_ID_Persona_Item = 0)
--   ERP_CAF_ITEM_COTEJAR        Vigilancia compara a la salida: PRESENTADO (Y) o NO_PRESENTADO (N); 0 = todos los pendientes
--   ERP_CAF_ITEM_FIRMAR         guarda la firma en pantalla (PNG en base64) del ingreso o de la salida
-- Reglas en el ingreso y la salida: ver ERP_CAF_PORTERIA_INGRESO_REGISTRAR y ERP_CAF_PORTERIA_SALIDA_REGISTRAR.
-- =============================================================================

SET search_path TO "TRIANONSATELITAL_CAF_PRODD";

-- -----------------------------------------------------------------------------
-- 1. ERP_CAF_FN_SERIE_UTIL
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION "ERP_CAF_FN_SERIE_UTIL"("HV_Serie" VARCHAR)
RETURNS VARCHAR
LANGUAGE plpgsql IMMUTABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_s VARCHAR := UPPER(TRIM(COALESCE("HV_Serie", '')));
BEGIN
    IF LENGTH(lv_s) < 4 OR lv_s IN ('S/N','SN','N/A','NA','SIN SERIE','NO TIENE','NINGUNA','NINGUNO','----','?') THEN
        RETURN NULL;
    END IF;
    RETURN lv_s;
END;
$$;

-- -----------------------------------------------------------------------------
-- 2. ERP_CAF_FN_ITEM_ACCESO(usuario, solicitud)
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION "ERP_CAF_FN_ITEM_ACCESO"("HV_UsuarioID" BIGINT, "HV_ID_Solicitud" BIGINT)
RETURNS VARCHAR
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_sede  BIGINT;
    lv_owner BIGINT;
BEGIN
    SELECT S."ID_Catalogo_Sede", S."ID_Usuario_Solicitante" INTO lv_sede, lv_owner
      FROM "CAF_Solicitud" S WHERE S."ID_Solicitud" = "HV_ID_Solicitud" AND S."Eliminado" = 'N';
    IF lv_sede IS NULL THEN RETURN 'NINGUNO'; END IF;
    IF "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_PORTERIA_REGISTRAR', lv_sede) = 'Y' THEN RETURN 'VIGILANCIA'; END IF;
    IF "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_ITEMS_EDITAR', lv_sede) = 'Y' THEN RETURN 'EDITOR'; END IF;
    IF lv_owner = "HV_UsuarioID" AND "ERP_CAF_FN_ES_SOLICITANTE"("HV_UsuarioID", lv_sede) = 'Y' THEN RETURN 'SOLICITANTE'; END IF;
    IF lv_owner = "HV_UsuarioID"
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_ITEMS_VER', lv_sede) = 'Y'
       OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_PORTERIA_VER', lv_sede) = 'Y' THEN RETURN 'LECTURA'; END IF;
    RETURN 'NINGUNO';
END;
$$;

-- -----------------------------------------------------------------------------
-- 3. ERP_CAF_FN_ITEM_ESTADO_EDICION(rol, persona)
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION "ERP_CAF_FN_ITEM_ESTADO_EDICION"("HV_Rol" VARCHAR, "HV_ID_Solicitud_Persona" BIGINT)
RETURNS VARCHAR
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_est   VARCHAR(20);
    lv_apr   VARCHAR(20);
    lv_sol   BIGINT;
    lv_sest  VARCHAR(20);
    lv_fecha TIMESTAMP;
BEGIN
    SELECT P."Estado", P."Aprobacion", P."ID_Solicitud", S."Estado", S."Fecha_Hora_Prevista"
      INTO lv_est, lv_apr, lv_sol, lv_sest, lv_fecha
      FROM "CAF_Solicitud_Persona" P JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = P."ID_Solicitud"
     WHERE P."ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND P."Eliminado" = 'N' AND S."Eliminado" = 'N';
    IF lv_est IS NULL THEN RETURN 'La persona no figura en ninguna solicitud.'; END IF;
    -- El editor de activos (LIC_CAF_ITEMS_EDITAR) y la conformidad de Vigilancia también actúan con la persona dentro.
    IF lv_est <> 'ESPERADA' AND NOT (lv_est = 'DENTRO' AND "HV_Rol" IN ('EDITOR','CONFORMIDAD')) THEN
        RETURN 'La persona ya tiene movimientos en portería: los ítems ya no se modifican.';
    END IF;
    IF "HV_Rol" IN ('VIGILANCIA','CONFORMIDAD') THEN
        IF lv_apr <> 'APROBADA' THEN RETURN 'La persona no está autorizada.'; END IF;
        RETURN '';
    END IF;
    IF "HV_Rol" IN ('SOLICITANTE','EDITOR') THEN
        IF lv_apr IN ('RETIRADA','RECHAZADA') THEN RETURN 'La persona está retirada o rechazada.'; END IF;
        IF lv_sest IN ('VENCIDA','CANCELADA') THEN RETURN 'La solicitud está vencida o cancelada.'; END IF;
        IF lv_est = 'ESPERADA' AND COALESCE("ERP_CAF_FN_FRANJA_FIN"(lv_sol), CAST(lv_fecha AS DATE)) < CURRENT_DATE THEN RETURN 'La fecha de la visita ya pasó.'; END IF;
        RETURN '';
    END IF;
    RETURN 'No tiene permiso para modificar los ítems.';
END;
$$;

-- -----------------------------------------------------------------------------
-- 4. ERP_CAF_EQUIPO_CONOCIDO_REGISTRAR  (interna)
--    Busca por serie útil (o por nombre y marca/modelo si no hay) y suma un uso; si no existe, lo crea.
--    HV_ID_Inventario > 0: viene del inventario del Grupo (se verifica que exista y no esté dado de baja).
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS "ERP_CAF_EQUIPO_CONOCIDO_REGISTRAR"(VARCHAR, VARCHAR, VARCHAR, VARCHAR, BIGINT, BIGINT, BIGINT, INT, VARCHAR);
CREATE OR REPLACE PROCEDURE "ERP_CAF_EQUIPO_CONOCIDO_REGISTRAR"(
    IN    "HV_Clase"            VARCHAR(12),
    IN    "HV_Nombre"           VARCHAR(150),
    IN    "HV_Marca"            VARCHAR(100),
    IN    "HV_Modelo"           VARCHAR(150),
    IN    "HV_Serie"            VARCHAR(100),
    IN    "HV_ID_Inventario"    BIGINT,
    IN    "HV_UsuarioID"        BIGINT,
    INOUT "HV_ID_Equipo_Conocido_Result" BIGINT DEFAULT NULL,
    INOUT "HV_Codigo_Resp"      INT DEFAULT NULL,
    INOUT "HV_Mensaje"          VARCHAR(250) DEFAULT NULL
)
LANGUAGE plpgsql SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_id     BIGINT;
    lv_serie  VARCHAR(100) := "ERP_CAF_FN_SERIE_UTIL"("HV_Serie");
    lv_activo VARCHAR(50);
    lv_origen VARCHAR(12) := 'DECLARADO';
    lv_inv    BIGINT := NULLIF("HV_ID_Inventario", 0);
    lv_n      INT;
    lv_mm     VARCHAR(250) := NULLIF(TRIM(COALESCE("HV_Marca", '') || ' ' || COALESCE("HV_Modelo", '')), '');
BEGIN
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_EQUIPO_CONOCIDO_REGISTRAR';
    "HV_ID_Equipo_Conocido_Result" := 0;
    BEGIN
        IF lv_inv IS NOT NULL THEN
            SELECT COUNT(*), MAX(E."Codigo_Activo") INTO lv_n, lv_activo
              FROM "TRIANONSATELITAL"."Inventario_Equipo" E WHERE E."EquipoID" = lv_inv AND E."Eliminado" = 'NO';
            IF lv_n = 0 THEN
                "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El equipo no existe en el inventario.'; RETURN;
            END IF;
            lv_origen := 'INVENTARIO';
        END IF;

        -- ¿ya lo conocemos? primero por inventario, luego por serie útil, luego por nombre y modelo
        IF lv_inv IS NOT NULL THEN
            SELECT MAX(K."ID_Equipo_Conocido") INTO lv_id FROM "CAF_Equipo_Conocido" K
             WHERE K."ID_Inventario" = lv_inv AND K."Eliminado" = 'N';
        END IF;
        IF lv_id IS NULL AND lv_serie IS NOT NULL THEN
            SELECT MAX(K."ID_Equipo_Conocido") INTO lv_id FROM "CAF_Equipo_Conocido" K
             WHERE K."Clase" = "HV_Clase" AND UPPER(K."Serie") = lv_serie AND K."Eliminado" = 'N';
        END IF;
        IF lv_id IS NULL AND lv_serie IS NULL THEN
            SELECT MAX(K."ID_Equipo_Conocido") INTO lv_id FROM "CAF_Equipo_Conocido" K
             WHERE K."Clase" = "HV_Clase" AND K."Serie" IS NULL AND K."Eliminado" = 'N'
               AND UPPER(K."Nombre") = UPPER("HV_Nombre") AND COALESCE(UPPER(K."Marca_Modelo"), '') = COALESCE(UPPER(lv_mm), '');
        END IF;

        IF lv_id IS NOT NULL THEN
            UPDATE "CAF_Equipo_Conocido"
               SET "Veces_Usado" = "Veces_Usado" + 1, "Ultima_Vez" = CURRENT_TIMESTAMP,
                   "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
             WHERE "ID_Equipo_Conocido" = lv_id;
        ELSE
            INSERT INTO "CAF_Equipo_Conocido" ("Clase","Nombre","Marca","Modelo","Marca_Modelo","Serie","Codigo_Activo","Origen","ID_Inventario",
                                               "Fecha_Verificacion","UsuarioID_Create")
            VALUES ("HV_Clase", "HV_Nombre", NULLIF("HV_Marca", ''), NULLIF("HV_Modelo", ''), lv_mm, lv_serie, lv_activo, lv_origen, lv_inv,
                    CASE WHEN lv_inv IS NULL THEN NULL ELSE CURRENT_TIMESTAMP END, "HV_UsuarioID")
            RETURNING "ID_Equipo_Conocido" INTO lv_id;
        END IF;
        "HV_ID_Equipo_Conocido_Result" := lv_id;
        "HV_Codigo_Resp" := 100;
        "HV_Mensaje" := 'Equipo registrado en el catálogo.';
    EXCEPTION WHEN OTHERS THEN
        "HV_ID_Equipo_Conocido_Result" := 0;
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje" := 'Error interno en ERP_CAF_EQUIPO_CONOCIDO_REGISTRAR';
    END;
END;
$$;

-- -----------------------------------------------------------------------------
-- 5. Búsqueda de equipos
--    Texto de 3 o más caracteres: por inicio o FINAL de la serie, por código de activo, por IMEI o por parte del nombre o modelo.
--    Primero lo ya conocido (sirve a todos los tipos de solicitud). El inventario del Grupo solo se ofrece para personal interno
--    (visitante interno e ingreso fuera de horario), solo para equipos y solo de los tipos del parámetro EQUIPO_TIPOS_INVENTARIO.
--    5a. ERP_CAF_EQUIPO_BUSCAR_BASE  (interna, sin permisos: la usan las dos de abajo)
--    5b. ERP_CAF_EQUIPO_BUSCAR       con una persona ya incluida en la solicitud (detalle de la solicitud, Vigilancia)
--    5c. ERP_CAF_EQUIPO_BUSCAR_PREVIO  mientras se arma la solicitud (todavía no hay personas guardadas): por tipo de ingreso y sede
-- -----------------------------------------------------------------------------
DROP FUNCTION IF EXISTS "ERP_CAF_EQUIPO_BUSCAR_PREVIO"(VARCHAR, VARCHAR, BIGINT, BIGINT, BIGINT);
DROP FUNCTION IF EXISTS "ERP_CAF_EQUIPO_BUSCAR"(VARCHAR, VARCHAR, BIGINT, BIGINT);
DROP FUNCTION IF EXISTS "ERP_CAF_EQUIPO_BUSCAR_BASE"(VARCHAR, VARCHAR, VARCHAR);
CREATE OR REPLACE FUNCTION "ERP_CAF_EQUIPO_BUSCAR_BASE"(
    "HV_Texto"       VARCHAR,
    "HV_Clase"       VARCHAR,
    "HV_Tipo_Codigo" VARCHAR
)
RETURNS TABLE ("Fuente" VARCHAR, "ID_Equipo_Conocido" BIGINT, "ID_Inventario" BIGINT, "Nombre" VARCHAR,
               "Marca" VARCHAR, "Modelo" VARCHAR, "Marca_Modelo" VARCHAR, "Serie" VARCHAR, "Codigo_Activo" VARCHAR, "Veces_Usado" INT)
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_t      VARCHAR := UPPER(TRIM(REPLACE(REPLACE(COALESCE("HV_Texto", ''), '%', ''), '_', '')));
    lv_tipos  VARCHAR(200);
BEGIN
    -- V1.0 2026-12-21 (F5e)
    IF LENGTH(lv_t) < 3 OR "HV_Clase" NOT IN ('EQUIPO','HERRAMIENTA') THEN RETURN; END IF;
    RETURN QUERY
    SELECT CAST('CONOCIDO' AS VARCHAR), K."ID_Equipo_Conocido", K."ID_Inventario", CAST(K."Nombre" AS VARCHAR),
           CAST(K."Marca" AS VARCHAR), CAST(K."Modelo" AS VARCHAR), CAST(K."Marca_Modelo" AS VARCHAR), CAST(K."Serie" AS VARCHAR), CAST(K."Codigo_Activo" AS VARCHAR), K."Veces_Usado"
      FROM "CAF_Equipo_Conocido" K
     WHERE K."Eliminado" = 'N' AND K."Clase" = "HV_Clase"
       AND (UPPER(K."Serie") LIKE lv_t || '%' OR UPPER(K."Serie") LIKE '%' || lv_t
            OR UPPER(K."Codigo_Activo") LIKE lv_t || '%' OR UPPER(K."Codigo_Activo") LIKE '%' || lv_t
            OR UPPER(K."Nombre") LIKE '%' || lv_t || '%' OR UPPER(K."Marca_Modelo") LIKE '%' || lv_t || '%')
     ORDER BY K."Veces_Usado" DESC, K."Nombre"
     LIMIT 10;

    IF "HV_Clase" = 'EQUIPO' AND "HV_Tipo_Codigo" IN ('INTERNO_VISITANTE','INGRESO_FUERA_HORARIO') THEN
        lv_tipos := ',' || COALESCE("ERP_CAF_PARAMETRO_VALOR"('EQUIPO_TIPOS_INVENTARIO'), '') || ',';
        RETURN QUERY
        SELECT CAST('INVENTARIO' AS VARCHAR), CAST(0 AS BIGINT), CAST(E."EquipoID" AS BIGINT),
               CAST(UPPER(TRIM(T."Descripcion")) AS VARCHAR),
               CAST(TRIM(M."Descripcion") AS VARCHAR), CAST(TRIM(E."Modelo") AS VARCHAR),
               CAST(CASE WHEN M."Descripcion" IS NULL THEN TRIM(COALESCE(E."Modelo", ''))
                         WHEN UPPER(COALESCE(E."Modelo", '')) LIKE UPPER(M."Descripcion") || '%' THEN TRIM(E."Modelo")
                         ELSE TRIM(M."Descripcion" || ' ' || COALESCE(E."Modelo", '')) END AS VARCHAR),
               CAST(COALESCE("ERP_CAF_FN_SERIE_UTIL"(E."Serie"), "ERP_CAF_FN_SERIE_UTIL"(E."IMEI")) AS VARCHAR),
               CAST(E."Codigo_Activo" AS VARCHAR), CAST(0 AS INT)
          FROM "TRIANONSATELITAL"."Inventario_Equipo" E
          JOIN "TRIANONSATELITAL"."Inventario_Tipo_Equipo" T ON T."Codigo" = E."Codigo_Tipo_Equipo"
          LEFT JOIN "TRIANONSATELITAL"."Inventario_Tipo_Marca" M ON M."Codigo" = E."Codigo_Marca"
         WHERE E."Eliminado" = 'NO'
           AND POSITION(',' || E."Codigo_Tipo_Equipo" || ',' IN lv_tipos) > 0
           AND NOT EXISTS (SELECT 1 FROM "CAF_Equipo_Conocido" K WHERE K."ID_Inventario" = E."EquipoID" AND K."Eliminado" = 'N')
           AND (UPPER(E."Serie") LIKE lv_t || '%' OR UPPER(E."Serie") LIKE '%' || lv_t
                OR UPPER(E."IMEI") LIKE lv_t || '%' OR UPPER(E."IMEI") LIKE '%' || lv_t
                OR UPPER(E."Codigo_Activo") LIKE lv_t || '%' OR UPPER(E."Codigo_Activo") LIKE '%' || lv_t
                OR UPPER(E."Modelo") LIKE '%' || lv_t || '%')
         ORDER BY E."Codigo_Activo"
         LIMIT 10;
    END IF;
END;
$$;

CREATE OR REPLACE FUNCTION "ERP_CAF_EQUIPO_BUSCAR"(
    "HV_Texto"                VARCHAR,
    "HV_Clase"                VARCHAR,
    "HV_ID_Solicitud_Persona" BIGINT,
    "HV_UsuarioID"            BIGINT
)
RETURNS TABLE ("Fuente" VARCHAR, "ID_Equipo_Conocido" BIGINT, "ID_Inventario" BIGINT, "Nombre" VARCHAR,
               "Marca" VARCHAR, "Modelo" VARCHAR, "Marca_Modelo" VARCHAR, "Serie" VARCHAR, "Codigo_Activo" VARCHAR, "Veces_Usado" INT)
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_sol  BIGINT;
    lv_tipo VARCHAR(40);
    lv_rol  VARCHAR(12);
BEGIN
    -- V1.0 2026-12-21 (F5e)
    SELECT P."ID_Solicitud", A."Codigo" INTO lv_sol, lv_tipo
      FROM "CAF_Solicitud_Persona" P JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = P."ID_Solicitud"
      JOIN "Catalogo_Tipo_Acceso" A ON A."ID_Catalogo_Tipo_Acceso" = S."ID_Catalogo_Tipo_Acceso"
     WHERE P."ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND P."Eliminado" = 'N';
    IF lv_sol IS NULL THEN RETURN; END IF;
    lv_rol := "ERP_CAF_FN_ITEM_ACCESO"("HV_UsuarioID", lv_sol);
    IF lv_rol NOT IN ('VIGILANCIA','SOLICITANTE','EDITOR') THEN RETURN; END IF;
    RETURN QUERY SELECT * FROM "ERP_CAF_EQUIPO_BUSCAR_BASE"("HV_Texto", "HV_Clase", lv_tipo);
END;
$$;

CREATE OR REPLACE FUNCTION "ERP_CAF_EQUIPO_BUSCAR_PREVIO"(
    "HV_Texto"                VARCHAR,
    "HV_Clase"                VARCHAR,
    "HV_ID_Catalogo_Tipo_Acceso" BIGINT,
    "HV_ID_Catalogo_Sede"     BIGINT,
    "HV_UsuarioID"            BIGINT
)
RETURNS TABLE ("Fuente" VARCHAR, "ID_Equipo_Conocido" BIGINT, "ID_Inventario" BIGINT, "Nombre" VARCHAR,
               "Marca" VARCHAR, "Modelo" VARCHAR, "Marca_Modelo" VARCHAR, "Serie" VARCHAR, "Codigo_Activo" VARCHAR, "Veces_Usado" INT)
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_tipo VARCHAR(40);
BEGIN
    -- V1.0 2026-12-21 (F5e): para el asistente «Nueva solicitud», cuando las personas aún no están guardadas
    IF "ERP_CAF_FN_ES_SOLICITANTE"("HV_UsuarioID", "HV_ID_Catalogo_Sede") <> 'Y' THEN RETURN; END IF;
    SELECT A."Codigo" INTO lv_tipo FROM "Catalogo_Tipo_Acceso" A WHERE A."ID_Catalogo_Tipo_Acceso" = "HV_ID_Catalogo_Tipo_Acceso" AND A."Eliminado" = 'N';
    IF lv_tipo IS NULL THEN RETURN; END IF;
    RETURN QUERY SELECT * FROM "ERP_CAF_EQUIPO_BUSCAR_BASE"("HV_Texto", "HV_Clase", lv_tipo);
END;
$$;

-- -----------------------------------------------------------------------------
-- 6. ERP_CAF_ITEM_LISTAR
--    HV_ID_Solicitud_Persona = 0: todas las personas de la solicitud. Sin acceso a la solicitud: ninguna fila.
--    «Puede_Editar»: Y si el usuario puede cambiar los ítems de esa persona ahora.
-- -----------------------------------------------------------------------------
DROP FUNCTION IF EXISTS "ERP_CAF_ITEM_LISTAR"(BIGINT, BIGINT, BIGINT);
CREATE OR REPLACE FUNCTION "ERP_CAF_ITEM_LISTAR"(
    "HV_ID_Solicitud"         BIGINT,
    "HV_ID_Solicitud_Persona" BIGINT,
    "HV_UsuarioID"            BIGINT
)
RETURNS TABLE ("ID_Persona_Item" BIGINT, "ID_Solicitud_Persona" BIGINT, "Persona" VARCHAR, "Clase" VARCHAR, "Nombre" VARCHAR,
               "Marca" VARCHAR, "Modelo" VARCHAR, "Marca_Modelo" VARCHAR, "Serie" VARCHAR, "Cantidad" INT, "Observacion" VARCHAR, "Propietario" VARCHAR,
               "Origen_Declaracion" VARCHAR, "Estado_Ingreso" VARCHAR, "Estado_Salida" VARCHAR, "Puede_Editar" CHAR)
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_rol VARCHAR(12);
BEGIN
    -- V1.0 2026-12-21 (F5e)
    lv_rol := "ERP_CAF_FN_ITEM_ACCESO"("HV_UsuarioID", "HV_ID_Solicitud");
    IF lv_rol = 'NINGUNO' THEN RETURN; END IF;
    RETURN QUERY
    SELECT I."ID_Persona_Item", I."ID_Solicitud_Persona",
           CAST(PE."Apellido_Paterno" || COALESCE(' ' || PE."Apellido_Materno", '') || ', ' || PE."Nombres" AS VARCHAR),
           CAST(I."Clase" AS VARCHAR), CAST(I."Nombre" AS VARCHAR), CAST(I."Marca" AS VARCHAR), CAST(I."Modelo" AS VARCHAR), CAST(I."Marca_Modelo" AS VARCHAR), CAST(I."Serie" AS VARCHAR),
           I."Cantidad", CAST(I."Observacion" AS VARCHAR), CAST(I."Propietario" AS VARCHAR), CAST(I."Origen_Declaracion" AS VARCHAR),
           CAST(I."Estado_Ingreso" AS VARCHAR), CAST(I."Estado_Salida" AS VARCHAR),
           CAST(CASE WHEN lv_rol IN ('VIGILANCIA','SOLICITANTE','EDITOR') AND "ERP_CAF_FN_ITEM_ESTADO_EDICION"(lv_rol, I."ID_Solicitud_Persona") = ''
                     THEN 'Y' ELSE 'N' END AS CHAR)
      FROM "CAF_Persona_Item" I
      JOIN "CAF_Solicitud_Persona" P ON P."ID_Solicitud_Persona" = I."ID_Solicitud_Persona" AND P."Eliminado" = 'N'
      JOIN "CAF_Persona_Externa" PE ON PE."ID_Persona_Externa" = P."ID_Persona_Externa"
     WHERE I."Eliminado" = 'N' AND P."ID_Solicitud" = "HV_ID_Solicitud"
       AND ("HV_ID_Solicitud_Persona" = 0 OR I."ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona")
     ORDER BY PE."Apellido_Paterno", PE."Nombres", I."ID_Solicitud_Persona", I."Clase", I."ID_Persona_Item";
END;
$$;

-- -----------------------------------------------------------------------------
-- 7. ERP_CAF_ITEM_DECLARAR
--    Equipo: nombre, marca/modelo y N° de serie obligatorios (G-FSCA-009); cantidad siempre 1.
--    Herramienta o material: descripción y cantidad obligatorias; serie y observación opcionales (G-FSCA-010).
--    Nombre, marca/modelo y serie se guardan en MAYÚSCULAS. HV_ID_Inventario > 0 solo para personal interno.
--    HV_Propietario (opcional): GRUPO, PERSONAL o EMPRESA.
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS "ERP_CAF_ITEM_DECLARAR"(BIGINT, VARCHAR, VARCHAR, VARCHAR, VARCHAR, INT, VARCHAR, VARCHAR, BIGINT, BIGINT, BIGINT, INT, VARCHAR);
CREATE OR REPLACE PROCEDURE "ERP_CAF_ITEM_DECLARAR"(
    IN    "HV_ID_Solicitud_Persona" BIGINT,
    IN    "HV_Clase"                VARCHAR(12),
    IN    "HV_Nombre"               VARCHAR(150),
    IN    "HV_Marca"                VARCHAR(100),
    IN    "HV_Modelo"               VARCHAR(150),
    IN    "HV_Serie"                VARCHAR(100),
    IN    "HV_Cantidad"             INT,
    IN    "HV_Observacion"          VARCHAR(300),
    IN    "HV_Propietario"          VARCHAR(10),
    IN    "HV_ID_Inventario"        BIGINT,
    IN    "HV_UsuarioID"            BIGINT,
    INOUT "HV_ID_Persona_Item_Result" BIGINT DEFAULT NULL,
    INOUT "HV_Codigo_Resp"          INT DEFAULT NULL,
    INOUT "HV_Mensaje"              VARCHAR(250) DEFAULT NULL
)
LANGUAGE plpgsql SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_clase  VARCHAR(12)  := UPPER(TRIM(COALESCE("HV_Clase", '')));
    lv_nombre VARCHAR(150) := UPPER(TRIM(COALESCE("HV_Nombre", '')));
    lv_marca  VARCHAR(100) := NULLIF(UPPER(TRIM(COALESCE("HV_Marca", ''))), '');
    lv_modelo VARCHAR(150) := NULLIF(UPPER(TRIM(COALESCE("HV_Modelo", ''))), '');
    lv_mm     VARCHAR(250) := NULLIF(TRIM(COALESCE(UPPER(TRIM(COALESCE("HV_Marca", ''))), '') || ' ' || COALESCE(UPPER(TRIM(COALESCE("HV_Modelo", ''))), '')), '');
    lv_serie  VARCHAR(100) := NULLIF(UPPER(TRIM(COALESCE("HV_Serie", ''))), '');
    lv_obs    VARCHAR(300) := NULLIF(TRIM(COALESCE("HV_Observacion", '')), '');
    lv_prop   VARCHAR(10)  := NULLIF(UPPER(TRIM(COALESCE("HV_Propietario", ''))), '');
    lv_cant   INT := COALESCE("HV_Cantidad", 1);
    lv_sol    BIGINT;
    lv_tipo   VARCHAR(40);
    lv_rol    VARCHAR(12);
    lv_motivo VARCHAR(250);
    lv_n      INT;
    lv_inv    BIGINT := NULLIF("HV_ID_Inventario", 0);
    lv_conoc  BIGINT;
    lv_id     BIGINT;
    lv_nom    VARCHAR(400);
    lv_c      INT;
    lv_m      VARCHAR(250);
BEGIN
    -- V1.0 2026-12-21 (F5e)
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_ITEM_DECLARAR';
    "HV_ID_Persona_Item_Result" := 0;
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        IF lv_clase NOT IN ('EQUIPO','HERRAMIENTA') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La clase debe ser EQUIPO o HERRAMIENTA.'; RETURN;
        END IF;
        IF LENGTH(lv_nombre) = 0 THEN
            "HV_Codigo_Resp" := 400;
            "HV_Mensaje" := CASE WHEN lv_clase = 'EQUIPO' THEN 'Indique el nombre del equipo.' ELSE 'Indique la descripción de la herramienta o material.' END;
            RETURN;
        END IF;
        IF LENGTH(lv_nombre) > 150 OR LENGTH(COALESCE(lv_marca, '')) > 100 OR LENGTH(COALESCE(lv_modelo, '')) > 150 OR LENGTH(COALESCE(lv_serie, '')) > 100 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Algún dato supera el largo permitido.'; RETURN;
        END IF;
        IF lv_obs IS NOT NULL AND LENGTH(lv_obs) > 300 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La observación no puede superar 300 caracteres.'; RETURN;
        END IF;
        IF lv_prop IS NOT NULL AND lv_prop NOT IN ('GRUPO','PERSONAL','EMPRESA') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El propietario debe ser GRUPO, PERSONAL o EMPRESA.'; RETURN;
        END IF;
        IF lv_clase = 'EQUIPO' THEN
            IF lv_marca IS NULL OR lv_modelo IS NULL THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Indique la marca y el modelo del equipo.'; RETURN;
            END IF;
            IF lv_serie IS NULL THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Indique el número de serie del equipo (si no tiene, escriba S/N).'; RETURN;
            END IF;
            lv_cant := 1;
        ELSE
            IF lv_cant < 1 OR lv_cant > 9999 THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La cantidad debe estar entre 1 y 9999.'; RETURN;
            END IF;
        END IF;

        SELECT COUNT(*), MAX(P."ID_Solicitud"), MAX(A."Codigo"),
               MAX(PE."Apellido_Paterno" || COALESCE(' ' || PE."Apellido_Materno", '') || ', ' || PE."Nombres")
          INTO lv_n, lv_sol, lv_tipo, lv_nom
          FROM "CAF_Solicitud_Persona" P JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = P."ID_Solicitud"
          JOIN "Catalogo_Tipo_Acceso" A ON A."ID_Catalogo_Tipo_Acceso" = S."ID_Catalogo_Tipo_Acceso"
          JOIN "CAF_Persona_Externa" PE ON PE."ID_Persona_Externa" = P."ID_Persona_Externa"
         WHERE P."ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND P."Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'La persona no figura en ninguna solicitud.'; RETURN;
        END IF;
        -- Serializa por persona
        UPDATE "CAF_Solicitud_Persona" SET "UpdateDate" = "UpdateDate" WHERE "ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona";
        lv_rol := "ERP_CAF_FN_ITEM_ACCESO"("HV_UsuarioID", lv_sol);
        IF lv_rol NOT IN ('VIGILANCIA','SOLICITANTE','EDITOR') THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'No tiene permiso para declarar equipos o herramientas en esta solicitud.'; RETURN;
        END IF;
        lv_motivo := "ERP_CAF_FN_ITEM_ESTADO_EDICION"(lv_rol, "HV_ID_Solicitud_Persona");
        IF lv_motivo <> '' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := lv_motivo; RETURN;
        END IF;
        IF lv_inv IS NOT NULL AND lv_tipo NOT IN ('INTERNO_VISITANTE','INGRESO_FUERA_HORARIO') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El inventario del Grupo solo se usa para personal interno.'; RETURN;
        END IF;
        IF lv_inv IS NOT NULL AND lv_clase <> 'EQUIPO' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El inventario solo contiene equipos.'; RETURN;
        END IF;
        IF "ERP_CAF_FN_SERIE_UTIL"(lv_serie) IS NOT NULL AND EXISTS (
               SELECT 1 FROM "CAF_Persona_Item" I
                WHERE I."ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND I."Eliminado" = 'N'
                  AND I."Clase" = lv_clase AND UPPER(I."Serie") = lv_serie) THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'Ese número de serie ya está declarado para esta persona.'; RETURN;
        END IF;

        CALL "ERP_CAF_EQUIPO_CONOCIDO_REGISTRAR"(lv_clase, lv_nombre, lv_marca, lv_modelo, lv_serie, lv_inv, "HV_UsuarioID", lv_conoc, lv_c, lv_m);
        IF lv_c <> 100 THEN "HV_Codigo_Resp" := lv_c; "HV_Mensaje" := lv_m; RETURN; END IF;

        INSERT INTO "CAF_Persona_Item" ("ID_Solicitud_Persona","Clase","Nombre","Marca","Modelo","Marca_Modelo","Serie","Cantidad","Observacion",
                                        "Propietario","Origen_Declaracion","ID_Equipo_Conocido","UsuarioID_Create")
        VALUES ("HV_ID_Solicitud_Persona", lv_clase, lv_nombre, lv_marca, lv_modelo, lv_mm, lv_serie, lv_cant, lv_obs, lv_prop,
                CASE WHEN lv_rol IN ('VIGILANCIA','EDITOR') THEN 'PORTERIA' ELSE 'SOLICITUD' END, NULLIF(lv_conoc, 0), "HV_UsuarioID")
        RETURNING "ID_Persona_Item" INTO lv_id;

        CALL "ERP_CAF_EVENTO_REGISTRAR"('SOLICITUD_PERSONA', "HV_ID_Solicitud_Persona", lv_sol, 'ITEM_DECLARAR',
             lv_nom || ' · ' || lv_clase || ' · ' || lv_nombre || CASE WHEN lv_serie IS NULL THEN '' ELSE ' · ' || lv_serie END,
             "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'evento: %', lv_m; END IF;

        "HV_ID_Persona_Item_Result" := lv_id;
        "HV_Codigo_Resp" := 100;
        "HV_Mensaje" := CASE WHEN lv_clase = 'EQUIPO' THEN 'Equipo agregado.' ELSE 'Herramienta o material agregado.' END;
    EXCEPTION WHEN OTHERS THEN
        "HV_ID_Persona_Item_Result" := 0;
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje" := 'Error interno en ERP_CAF_ITEM_DECLARAR';
    END;
END;
$$;

-- -----------------------------------------------------------------------------
-- 8. ERP_CAF_ITEM_ACTUALIZAR  (el ítem vuelve a PENDIENTE de conformidad)
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS "ERP_CAF_ITEM_ACTUALIZAR"(BIGINT, VARCHAR, VARCHAR, VARCHAR, INT, VARCHAR, VARCHAR, BIGINT, INT, VARCHAR);
CREATE OR REPLACE PROCEDURE "ERP_CAF_ITEM_ACTUALIZAR"(
    IN    "HV_ID_Persona_Item"      BIGINT,
    IN    "HV_Nombre"               VARCHAR(150),
    IN    "HV_Marca"                VARCHAR(100),
    IN    "HV_Modelo"               VARCHAR(150),
    IN    "HV_Serie"                VARCHAR(100),
    IN    "HV_Cantidad"             INT,
    IN    "HV_Observacion"          VARCHAR(300),
    IN    "HV_Propietario"          VARCHAR(10),
    IN    "HV_UsuarioID"            BIGINT,
    INOUT "HV_Codigo_Resp"          INT DEFAULT NULL,
    INOUT "HV_Mensaje"              VARCHAR(250) DEFAULT NULL
)
LANGUAGE plpgsql SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_nombre VARCHAR(150) := UPPER(TRIM(COALESCE("HV_Nombre", '')));
    lv_marca  VARCHAR(100) := NULLIF(UPPER(TRIM(COALESCE("HV_Marca", ''))), '');
    lv_modelo VARCHAR(150) := NULLIF(UPPER(TRIM(COALESCE("HV_Modelo", ''))), '');
    lv_mm     VARCHAR(250) := NULLIF(TRIM(COALESCE(UPPER(TRIM(COALESCE("HV_Marca", ''))), '') || ' ' || COALESCE(UPPER(TRIM(COALESCE("HV_Modelo", ''))), '')), '');
    lv_serie  VARCHAR(100) := NULLIF(UPPER(TRIM(COALESCE("HV_Serie", ''))), '');
    lv_obs    VARCHAR(300) := NULLIF(TRIM(COALESCE("HV_Observacion", '')), '');
    lv_prop   VARCHAR(10)  := NULLIF(UPPER(TRIM(COALESCE("HV_Propietario", ''))), '');
    lv_cant   INT := COALESCE("HV_Cantidad", 1);
    lv_per    BIGINT;
    lv_clase  VARCHAR(12);
    lv_sol    BIGINT;
    lv_rol    VARCHAR(12);
    lv_motivo VARCHAR(250);
    lv_c      INT;
    lv_m      VARCHAR(250);
BEGIN
    -- V1.0 2026-12-21 (F5e)
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_ITEM_ACTUALIZAR';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        SELECT I."ID_Solicitud_Persona", I."Clase", P."ID_Solicitud" INTO lv_per, lv_clase, lv_sol
          FROM "CAF_Persona_Item" I JOIN "CAF_Solicitud_Persona" P ON P."ID_Solicitud_Persona" = I."ID_Solicitud_Persona"
         WHERE I."ID_Persona_Item" = "HV_ID_Persona_Item" AND I."Eliminado" = 'N';
        IF lv_per IS NULL THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El ítem no existe.'; RETURN;
        END IF;
        UPDATE "CAF_Solicitud_Persona" SET "UpdateDate" = "UpdateDate" WHERE "ID_Solicitud_Persona" = lv_per;
        lv_rol := "ERP_CAF_FN_ITEM_ACCESO"("HV_UsuarioID", lv_sol);
        IF lv_rol NOT IN ('VIGILANCIA','SOLICITANTE','EDITOR') THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'No tiene permiso para modificar los ítems de esta solicitud.'; RETURN;
        END IF;
        lv_motivo := "ERP_CAF_FN_ITEM_ESTADO_EDICION"(lv_rol, lv_per);
        IF lv_motivo <> '' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := lv_motivo; RETURN;
        END IF;
        IF LENGTH(lv_nombre) = 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Indique el nombre o la descripción.'; RETURN;
        END IF;
        IF LENGTH(lv_nombre) > 150 OR LENGTH(COALESCE(lv_marca, '')) > 100 OR LENGTH(COALESCE(lv_modelo, '')) > 150 OR LENGTH(COALESCE(lv_serie, '')) > 100
           OR (lv_obs IS NOT NULL AND LENGTH(lv_obs) > 300) THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Algún dato supera el largo permitido.'; RETURN;
        END IF;
        IF lv_prop IS NOT NULL AND lv_prop NOT IN ('GRUPO','PERSONAL','EMPRESA') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El propietario debe ser GRUPO, PERSONAL o EMPRESA.'; RETURN;
        END IF;
        IF lv_clase = 'EQUIPO' THEN
            IF lv_marca IS NULL OR lv_modelo IS NULL OR lv_serie IS NULL THEN
                "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Un equipo necesita marca, modelo y número de serie.'; RETURN;
            END IF;
            lv_cant := 1;
        ELSIF lv_cant < 1 OR lv_cant > 9999 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La cantidad debe estar entre 1 y 9999.'; RETURN;
        END IF;
        IF "ERP_CAF_FN_SERIE_UTIL"(lv_serie) IS NOT NULL AND EXISTS (
               SELECT 1 FROM "CAF_Persona_Item" I
                WHERE I."ID_Solicitud_Persona" = lv_per AND I."Eliminado" = 'N' AND I."Clase" = lv_clase
                  AND UPPER(I."Serie") = lv_serie AND I."ID_Persona_Item" <> "HV_ID_Persona_Item") THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'Ese número de serie ya está declarado para esta persona.'; RETURN;
        END IF;

        UPDATE "CAF_Persona_Item"
           SET "Nombre" = lv_nombre, "Marca" = lv_marca, "Modelo" = lv_modelo, "Marca_Modelo" = lv_mm, "Serie" = lv_serie, "Cantidad" = lv_cant, "Observacion" = lv_obs,
               "Propietario" = lv_prop, "Estado_Ingreso" = 'PENDIENTE', "Fecha_Conformidad" = NULL, "ID_Usuario_Conformidad" = NULL,
               "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Persona_Item" = "HV_ID_Persona_Item";

        CALL "ERP_CAF_EVENTO_REGISTRAR"('SOLICITUD_PERSONA', lv_per, lv_sol, 'ITEM_ACTUALIZAR',
             lv_clase || ' · ' || lv_nombre || CASE WHEN lv_serie IS NULL THEN '' ELSE ' · ' || lv_serie END, "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'evento: %', lv_m; END IF;
        "HV_Codigo_Resp" := 100;
        "HV_Mensaje" := 'Ítem actualizado.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje" := 'Error interno en ERP_CAF_ITEM_ACTUALIZAR';
    END;
END;
$$;

-- -----------------------------------------------------------------------------
-- 9. ERP_CAF_ITEM_QUITAR  (borrado lógico)
-- -----------------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE "ERP_CAF_ITEM_QUITAR"(
    IN    "HV_ID_Persona_Item"      BIGINT,
    IN    "HV_UsuarioID"            BIGINT,
    INOUT "HV_Codigo_Resp"          INT DEFAULT NULL,
    INOUT "HV_Mensaje"              VARCHAR(250) DEFAULT NULL
)
LANGUAGE plpgsql SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_per    BIGINT;
    lv_clase  VARCHAR(12);
    lv_nombre VARCHAR(150);
    lv_sol    BIGINT;
    lv_rol    VARCHAR(12);
    lv_motivo VARCHAR(250);
    lv_c      INT;
    lv_m      VARCHAR(250);
BEGIN
    -- V1.0 2026-12-21 (F5e)
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_ITEM_QUITAR';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        SELECT I."ID_Solicitud_Persona", I."Clase", I."Nombre", P."ID_Solicitud" INTO lv_per, lv_clase, lv_nombre, lv_sol
          FROM "CAF_Persona_Item" I JOIN "CAF_Solicitud_Persona" P ON P."ID_Solicitud_Persona" = I."ID_Solicitud_Persona"
         WHERE I."ID_Persona_Item" = "HV_ID_Persona_Item" AND I."Eliminado" = 'N';
        IF lv_per IS NULL THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El ítem no existe.'; RETURN;
        END IF;
        UPDATE "CAF_Solicitud_Persona" SET "UpdateDate" = "UpdateDate" WHERE "ID_Solicitud_Persona" = lv_per;
        lv_rol := "ERP_CAF_FN_ITEM_ACCESO"("HV_UsuarioID", lv_sol);
        IF lv_rol NOT IN ('VIGILANCIA','SOLICITANTE','EDITOR') THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'No tiene permiso para modificar los ítems de esta solicitud.'; RETURN;
        END IF;
        lv_motivo := "ERP_CAF_FN_ITEM_ESTADO_EDICION"(lv_rol, lv_per);
        IF lv_motivo <> '' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := lv_motivo; RETURN;
        END IF;
        UPDATE "CAF_Persona_Item" SET "Eliminado" = 'Y', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Persona_Item" = "HV_ID_Persona_Item";
        CALL "ERP_CAF_EVENTO_REGISTRAR"('SOLICITUD_PERSONA', lv_per, lv_sol, 'ITEM_QUITAR', lv_clase || ' · ' || lv_nombre, "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'evento: %', lv_m; END IF;
        "HV_Codigo_Resp" := 100;
        "HV_Mensaje" := 'Ítem quitado.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje" := 'Error interno en ERP_CAF_ITEM_QUITAR';
    END;
END;
$$;

-- -----------------------------------------------------------------------------
-- 10. ERP_CAF_ITEM_CONFORMIDAD  (solo Vigilancia, persona ESPERADA y autorizada)
--     HV_ID_Persona_Item = 0: todos los ítems de la persona que aún no tienen conformidad.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE "ERP_CAF_ITEM_CONFORMIDAD"(
    IN    "HV_ID_Solicitud_Persona" BIGINT,
    IN    "HV_ID_Persona_Item"      BIGINT,
    IN    "HV_UsuarioID"            BIGINT,
    INOUT "HV_Codigo_Resp"          INT DEFAULT NULL,
    INOUT "HV_Mensaje"              VARCHAR(250) DEFAULT NULL
)
LANGUAGE plpgsql SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_sol    BIGINT;
    lv_motivo VARCHAR(250);
    lv_n      INT;
    lv_c      INT;
    lv_m      VARCHAR(250);
BEGIN
    -- V1.0 2026-12-21 (F5e)
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_ITEM_CONFORMIDAD';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        SELECT MAX(P."ID_Solicitud") INTO lv_sol FROM "CAF_Solicitud_Persona" P
         WHERE P."ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND P."Eliminado" = 'N';
        IF lv_sol IS NULL THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'La persona no figura en ninguna solicitud.'; RETURN;
        END IF;
        UPDATE "CAF_Solicitud_Persona" SET "UpdateDate" = "UpdateDate" WHERE "ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona";
        IF "ERP_CAF_FN_ITEM_ACCESO"("HV_UsuarioID", lv_sol) <> 'VIGILANCIA' THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Solo Vigilancia da conformidad a los ítems.'; RETURN;
        END IF;
        lv_motivo := "ERP_CAF_FN_ITEM_ESTADO_EDICION"('CONFORMIDAD', "HV_ID_Solicitud_Persona");
        IF lv_motivo <> '' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := lv_motivo; RETURN;
        END IF;
        IF COALESCE("HV_ID_Persona_Item", 0) <> 0 AND NOT EXISTS (
               SELECT 1 FROM "CAF_Persona_Item" I WHERE I."ID_Persona_Item" = "HV_ID_Persona_Item"
                  AND I."ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND I."Eliminado" = 'N') THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El ítem no existe en esta persona.'; RETURN;
        END IF;

        UPDATE "CAF_Persona_Item"
           SET "Estado_Ingreso" = 'CONFORME', "Fecha_Conformidad" = CURRENT_TIMESTAMP, "ID_Usuario_Conformidad" = "HV_UsuarioID",
               "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND "Eliminado" = 'N' AND "Estado_Ingreso" = 'PENDIENTE'
           AND ("HV_ID_Persona_Item" = 0 OR "ID_Persona_Item" = "HV_ID_Persona_Item");
        GET DIAGNOSTICS lv_n = ROW_COUNT;
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'No hay ítems pendientes de conformidad.'; RETURN;
        END IF;

        CALL "ERP_CAF_EVENTO_REGISTRAR"('SOLICITUD_PERSONA', "HV_ID_Solicitud_Persona", lv_sol, 'ITEM_CONFORMIDAD',
             'Conformidad de ' || CAST(lv_n AS VARCHAR) || ' ítem(s)', "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'evento: %', lv_m; END IF;
        "HV_Codigo_Resp" := 100;
        "HV_Mensaje" := 'Conformidad registrada.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje" := 'Error interno en ERP_CAF_ITEM_CONFORMIDAD';
    END;
END;
$$;

-- -----------------------------------------------------------------------------
-- 11. ERP_CAF_ITEM_COTEJAR  (a la salida: la persona debe estar DENTRO)
--     HV_Presentado: Y = sale con el ítem, N = no se presenta. HV_ID_Persona_Item = 0: todos los que faltan por cotejar.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE "ERP_CAF_ITEM_COTEJAR"(
    IN    "HV_ID_Solicitud_Persona" BIGINT,
    IN    "HV_ID_Persona_Item"      BIGINT,
    IN    "HV_Presentado"           CHAR(1),
    IN    "HV_UsuarioID"            BIGINT,
    INOUT "HV_Codigo_Resp"          INT DEFAULT NULL,
    INOUT "HV_Mensaje"              VARCHAR(250) DEFAULT NULL
)
LANGUAGE plpgsql SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_sol    BIGINT;
    lv_estado VARCHAR(20);
    lv_n      INT;
    lv_c      INT;
    lv_m      VARCHAR(250);
BEGIN
    -- V1.0 2026-12-21 (F5e)
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_ITEM_COTEJAR';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        IF COALESCE("HV_Presentado", '') NOT IN ('Y','N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Indique si el ítem se presenta (Y) o no (N).'; RETURN;
        END IF;
        SELECT MAX(P."ID_Solicitud"), MAX(P."Estado") INTO lv_sol, lv_estado FROM "CAF_Solicitud_Persona" P
         WHERE P."ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND P."Eliminado" = 'N';
        IF lv_sol IS NULL THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'La persona no figura en ninguna solicitud.'; RETURN;
        END IF;
        UPDATE "CAF_Solicitud_Persona" SET "UpdateDate" = "UpdateDate" WHERE "ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona";
        IF "ERP_CAF_FN_ITEM_ACCESO"("HV_UsuarioID", lv_sol) <> 'VIGILANCIA' THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Solo Vigilancia coteja los ítems.'; RETURN;
        END IF;
        IF lv_estado <> 'DENTRO' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'Los ítems se cotejan cuando la persona está dentro, al registrar su salida.'; RETURN;
        END IF;
        UPDATE "CAF_Persona_Item"
           SET "Estado_Salida" = CASE WHEN "HV_Presentado" = 'Y' THEN 'PRESENTADO' ELSE 'NO_PRESENTADO' END,
               "Fecha_Cotejo" = CURRENT_TIMESTAMP, "ID_Usuario_Cotejo" = "HV_UsuarioID",
               "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND "Eliminado" = 'N' AND "Estado_Ingreso" = 'CONFORME'
           AND (("HV_ID_Persona_Item" = 0 AND "Estado_Salida" = 'PENDIENTE') OR "ID_Persona_Item" = "HV_ID_Persona_Item");
        GET DIAGNOSTICS lv_n = ROW_COUNT;
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'No hay ítems por cotejar.'; RETURN;
        END IF;
        CALL "ERP_CAF_EVENTO_REGISTRAR"('SOLICITUD_PERSONA', "HV_ID_Solicitud_Persona", lv_sol, 'ITEM_COTEJO',
             CAST(lv_n AS VARCHAR) || ' ítem(s) ' || CASE WHEN "HV_Presentado" = 'Y' THEN 'presentado(s)' ELSE 'NO presentado(s)' END,
             "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'evento: %', lv_m; END IF;
        "HV_Codigo_Resp" := 100;
        "HV_Mensaje" := 'Cotejo registrado.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje" := 'Error interno en ERP_CAF_ITEM_COTEJAR';
    END;
END;
$$;

-- -----------------------------------------------------------------------------
-- 12. ERP_CAF_ITEM_FIRMAR
--     HV_Momento: INGRESO (persona ESPERADA y autorizada) o SALIDA (persona DENTRO).
--     HV_Firma: imagen PNG en base64 («data:image/png;base64,...»), hasta 300 000 caracteres.
--     El ingreso y la salida exigen una firma posterior a la última conformidad o cotejo (solo si la persona tiene ítems).
-- -----------------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE "ERP_CAF_ITEM_FIRMAR"(
    IN    "HV_ID_Solicitud_Persona" BIGINT,
    IN    "HV_Momento"              VARCHAR(8),
    IN    "HV_Firma"                TEXT,
    IN    "HV_UsuarioID"            BIGINT,
    INOUT "HV_Codigo_Resp"          INT DEFAULT NULL,
    INOUT "HV_Mensaje"              VARCHAR(250) DEFAULT NULL
)
LANGUAGE plpgsql SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_mom    VARCHAR(8) := UPPER(TRIM(COALESCE("HV_Momento", '')));
    lv_sol    BIGINT;
    lv_estado VARCHAR(20);
    lv_apr    VARCHAR(20);
    lv_c      INT;
    lv_m      VARCHAR(250);
BEGIN
    -- V1.0 2026-12-21 (F5e)
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_ITEM_FIRMAR';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        IF lv_mom NOT IN ('INGRESO','SALIDA') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El momento debe ser INGRESO o SALIDA.'; RETURN;
        END IF;
        IF "HV_Firma" IS NULL OR "HV_Firma" NOT LIKE 'data:image/png;base64,%' OR LENGTH("HV_Firma") < 200 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La firma no es válida: firme de nuevo.'; RETURN;
        END IF;
        IF LENGTH("HV_Firma") > 300000 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La firma es demasiado grande.'; RETURN;
        END IF;
        SELECT MAX(P."ID_Solicitud"), MAX(P."Estado"), MAX(P."Aprobacion") INTO lv_sol, lv_estado, lv_apr
          FROM "CAF_Solicitud_Persona" P WHERE P."ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND P."Eliminado" = 'N';
        IF lv_sol IS NULL THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'La persona no figura en ninguna solicitud.'; RETURN;
        END IF;
        UPDATE "CAF_Solicitud_Persona" SET "UpdateDate" = "UpdateDate" WHERE "ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona";
        IF "ERP_CAF_FN_ITEM_ACCESO"("HV_UsuarioID", lv_sol) <> 'VIGILANCIA' THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Solo Vigilancia registra la firma.'; RETURN;
        END IF;
        IF lv_mom = 'INGRESO' AND (lv_estado <> 'ESPERADA' OR lv_apr <> 'APROBADA') THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La firma de ingreso se toma antes de registrar el ingreso, con la persona autorizada.'; RETURN;
        END IF;
        IF lv_mom = 'SALIDA' AND lv_estado <> 'DENTRO' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La firma de salida se toma con la persona dentro.'; RETURN;
        END IF;
        INSERT INTO "CAF_Persona_Firma" ("ID_Solicitud_Persona","Momento","Firma","UsuarioID_Create")
        VALUES ("HV_ID_Solicitud_Persona", lv_mom, "HV_Firma", "HV_UsuarioID");
        CALL "ERP_CAF_EVENTO_REGISTRAR"('SOLICITUD_PERSONA', "HV_ID_Solicitud_Persona", lv_sol, 'ITEM_FIRMA',
             'Firma de ' || LOWER(lv_mom), "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'evento: %', lv_m; END IF;
        "HV_Codigo_Resp" := 100;
        "HV_Mensaje" := 'Firma registrada.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje" := 'Error interno en ERP_CAF_ITEM_FIRMAR';
    END;
END;
$$;

-- -----------------------------------------------------------------------------
-- 12. ERP_CAF_ITEM_FIRMA_REQUERIDA  (parámetro ITEMS_FIRMA_REQUERIDA: Y por defecto)
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION "ERP_CAF_ITEM_FIRMA_REQUERIDA"()
RETURNS TABLE ("Requerida" CHAR)
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
BEGIN
    -- V1.0 2026-12-21 (F5e)
    RETURN QUERY SELECT CAST(CASE WHEN COALESCE("ERP_CAF_PARAMETRO_VALOR"('ITEMS_FIRMA_REQUERIDA'), 'Y') = 'N' THEN 'N' ELSE 'Y' END AS CHAR);
END;
$$;

-- -----------------------------------------------------------------------------
-- 13. ERP_CAF_ITEM_FIRMAS  (ver las firmas registradas de una persona: Vigilancia, editor de activos o quien tiene LIC_CAF_ITEMS_VER)
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION "ERP_CAF_ITEM_FIRMAS"("HV_ID_Solicitud_Persona" BIGINT, "HV_UsuarioID" BIGINT)
RETURNS TABLE ("Momento" VARCHAR, "Fecha_Firma" TIMESTAMP, "Firma" TEXT)
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_sol BIGINT;
    lv_rol VARCHAR(12);
BEGIN
    -- V1.0 2026-12-21 (F5e)
    SELECT MAX(P."ID_Solicitud") INTO lv_sol FROM "CAF_Solicitud_Persona" P WHERE P."ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND P."Eliminado" = 'N';
    IF lv_sol IS NULL THEN RETURN; END IF;
    lv_rol := "ERP_CAF_FN_ITEM_ACCESO"("HV_UsuarioID", lv_sol);
    IF lv_rol NOT IN ('VIGILANCIA','EDITOR','LECTURA') THEN RETURN; END IF;
    RETURN QUERY
    SELECT CAST(F."Momento" AS VARCHAR), F."Fecha_Firma", F."Firma"
      FROM "CAF_Persona_Firma" F WHERE F."ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona"
     ORDER BY F."Fecha_Firma" DESC LIMIT 4;
END;
$$;

-- -----------------------------------------------------------------------------
-- 14. ERP_CAF_ITEM_PERMISOS  (qué puede hacer el usuario con los ítems de una persona; lo usa la pantalla para mostrar u ocultar acciones)
--     Rol: VIGILANCIA, SOLICITANTE, EDITOR, LECTURA o NINGUNO. Motivo: por qué no puede editar (vacío si puede).
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION "ERP_CAF_ITEM_PERMISOS"("HV_ID_Solicitud_Persona" BIGINT, "HV_UsuarioID" BIGINT)
RETURNS TABLE ("Rol" VARCHAR, "Puede_Editar" CHAR, "Motivo" VARCHAR, "Firma_Requerida" CHAR)
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_sol    BIGINT;
    lv_rol    VARCHAR(12);
    lv_motivo VARCHAR(250);
BEGIN
    -- V1.0 2026-12-21 (F5e)
    SELECT MAX(P."ID_Solicitud") INTO lv_sol FROM "CAF_Solicitud_Persona" P WHERE P."ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND P."Eliminado" = 'N';
    IF lv_sol IS NULL THEN RETURN; END IF;
    lv_rol := "ERP_CAF_FN_ITEM_ACCESO"("HV_UsuarioID", lv_sol);
    IF lv_rol IN ('VIGILANCIA','SOLICITANTE','EDITOR') THEN
        lv_motivo := "ERP_CAF_FN_ITEM_ESTADO_EDICION"(lv_rol, "HV_ID_Solicitud_Persona");
    ELSIF lv_rol = 'LECTURA' THEN
        lv_motivo := 'Solo puede ver los ítems.';
    ELSE
        lv_motivo := 'Sin acceso.';
    END IF;
    RETURN QUERY SELECT CAST(lv_rol AS VARCHAR), CAST(CASE WHEN lv_motivo = '' THEN 'Y' ELSE 'N' END AS CHAR), CAST(lv_motivo AS VARCHAR),
                        CAST(CASE WHEN COALESCE("ERP_CAF_PARAMETRO_VALOR"('ITEMS_FIRMA_REQUERIDA'), 'Y') = 'N' THEN 'N' ELSE 'Y' END AS CHAR);
END;
$$;

-- -----------------------------------------------------------------------------
-- 15. ERP_CAF_ITEM_ULTIMOS  (equipos y herramientas de la última visita anterior de la misma persona)
--     Para «Traer los de su última visita»: la pantalla los declara uno a uno con ERP_CAF_ITEM_DECLARAR (así se aplican las mismas reglas).
--     Solo para quien puede editar los ítems de esa persona; no devuelve lo que ya está declarado (misma serie o mismo nombre sin serie).
-- -----------------------------------------------------------------------------
DROP FUNCTION IF EXISTS "ERP_CAF_ITEM_ULTIMOS"(BIGINT, BIGINT);
CREATE OR REPLACE FUNCTION "ERP_CAF_ITEM_ULTIMOS"("HV_ID_Solicitud_Persona" BIGINT, "HV_UsuarioID" BIGINT)
RETURNS TABLE ("Clase" VARCHAR, "Nombre" VARCHAR, "Marca" VARCHAR, "Modelo" VARCHAR, "Marca_Modelo" VARCHAR, "Serie" VARCHAR, "Cantidad" INT, "Observacion" VARCHAR,
               "Propietario" VARCHAR, "ID_Inventario" BIGINT, "Fecha_Visita" TIMESTAMP)
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_sol  BIGINT;
    lv_ext  BIGINT;
    lv_rol  VARCHAR(12);
    lv_prev BIGINT;
BEGIN
    -- V1.0 2026-12-21 (F5e)
    SELECT P."ID_Solicitud", P."ID_Persona_Externa" INTO lv_sol, lv_ext
      FROM "CAF_Solicitud_Persona" P WHERE P."ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND P."Eliminado" = 'N';
    IF lv_sol IS NULL THEN RETURN; END IF;
    lv_rol := "ERP_CAF_FN_ITEM_ACCESO"("HV_UsuarioID", lv_sol);
    IF lv_rol NOT IN ('VIGILANCIA','SOLICITANTE','EDITOR') THEN RETURN; END IF;
    IF "ERP_CAF_FN_ITEM_ESTADO_EDICION"(lv_rol, "HV_ID_Solicitud_Persona") <> '' THEN RETURN; END IF;
    -- la visita anterior más reciente de la misma persona que tenga ítems
    SELECT P2."ID_Solicitud_Persona" INTO lv_prev
      FROM "CAF_Solicitud_Persona" P2
      JOIN "CAF_Solicitud" S2 ON S2."ID_Solicitud" = P2."ID_Solicitud"
     WHERE P2."ID_Persona_Externa" = lv_ext AND P2."Eliminado" = 'N' AND P2."ID_Solicitud_Persona" <> "HV_ID_Solicitud_Persona"
       AND EXISTS (SELECT 1 FROM "CAF_Persona_Item" I WHERE I."ID_Solicitud_Persona" = P2."ID_Solicitud_Persona" AND I."Eliminado" = 'N')
     ORDER BY S2."Fecha_Hora_Prevista" DESC, P2."ID_Solicitud_Persona" DESC LIMIT 1;
    IF lv_prev IS NULL THEN RETURN; END IF;
    RETURN QUERY
    SELECT CAST(I."Clase" AS VARCHAR), CAST(I."Nombre" AS VARCHAR), CAST(I."Marca" AS VARCHAR), CAST(I."Modelo" AS VARCHAR), CAST(I."Marca_Modelo" AS VARCHAR), CAST(I."Serie" AS VARCHAR),
           I."Cantidad", CAST(I."Observacion" AS VARCHAR), CAST(I."Propietario" AS VARCHAR),
           CAST(COALESCE((SELECT K."ID_Inventario" FROM "CAF_Equipo_Conocido" K WHERE K."ID_Equipo_Conocido" = I."ID_Equipo_Conocido"), 0) AS BIGINT),
           S3."Fecha_Hora_Prevista"
      FROM "CAF_Persona_Item" I
      JOIN "CAF_Solicitud_Persona" P3 ON P3."ID_Solicitud_Persona" = I."ID_Solicitud_Persona"
      JOIN "CAF_Solicitud" S3 ON S3."ID_Solicitud" = P3."ID_Solicitud"
     WHERE I."ID_Solicitud_Persona" = lv_prev AND I."Eliminado" = 'N'
       AND NOT EXISTS (SELECT 1 FROM "CAF_Persona_Item" X
                        WHERE X."ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND X."Eliminado" = 'N' AND X."Clase" = I."Clase"
                          AND ((I."Serie" IS NOT NULL AND UPPER(X."Serie") = UPPER(I."Serie"))
                               OR (I."Serie" IS NULL AND UPPER(X."Nombre") = UPPER(I."Nombre"))))
     ORDER BY I."Clase", I."ID_Persona_Item";
END;
$$;

-- -----------------------------------------------------------------------------
-- 16. ERP_CAF_ITEM_COTEJO_OMITIR  (salida forzada; la llama ERP_CAF_PORTERIA_SALIDA_FORZAR)
--     Vigilancia deja salir a una persona SIN cotejar los ítems que le quedan por cotejar: pasan a OMITIDO y queda en el historial
--     de la solicitud (acción ITEM_COTEJO_OMITIDO) con el nombre de cada ítem. Solo una persona a la vez, nunca en grupo.
--     409 = no había nada por cotejar (la salida sigue normal).
-- -----------------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE "ERP_CAF_ITEM_COTEJO_OMITIR"(
    IN    "HV_ID_Solicitud_Persona" BIGINT,
    IN    "HV_UsuarioID"            BIGINT,
    INOUT "HV_Codigo_Resp"          INT DEFAULT NULL,
    INOUT "HV_Mensaje"              VARCHAR(250) DEFAULT NULL
)
LANGUAGE plpgsql SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_sol    BIGINT;
    lv_estado VARCHAR(20);
    lv_n      INT;
    lv_nombres VARCHAR(1500);
    lv_c      INT;
    lv_m      VARCHAR(250);
BEGIN
    -- V1.0 2026-12-21 (F5e)
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_ITEM_COTEJO_OMITIR';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        SELECT MAX(P."ID_Solicitud"), MAX(P."Estado") INTO lv_sol, lv_estado FROM "CAF_Solicitud_Persona" P
         WHERE P."ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND P."Eliminado" = 'N';
        IF lv_sol IS NULL THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'La persona no figura en ninguna solicitud.'; RETURN;
        END IF;
        UPDATE "CAF_Solicitud_Persona" SET "UpdateDate" = "UpdateDate" WHERE "ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona";
        IF "ERP_CAF_FN_ITEM_ACCESO"("HV_UsuarioID", lv_sol) <> 'VIGILANCIA' THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Solo Vigilancia puede dar salida sin cotejar los ítems.'; RETURN;
        END IF;
        IF lv_estado <> 'DENTRO' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'La persona no está dentro.'; RETURN;
        END IF;
        SELECT COUNT(*), LEFT(STRING_AGG(I."Nombre" || CASE WHEN I."Serie" IS NOT NULL THEN ' (' || I."Serie" || ')' ELSE '' END ||
                              CASE WHEN I."Clase" = 'HERRAMIENTA' AND I."Cantidad" > 1 THEN ' x' || CAST(I."Cantidad" AS VARCHAR) ELSE '' END, ', ' ORDER BY I."ID_Persona_Item"), 1500)
          INTO lv_n, lv_nombres
          FROM "CAF_Persona_Item" I
         WHERE I."ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND I."Eliminado" = 'N' AND I."Estado_Ingreso" = 'CONFORME' AND I."Estado_Salida" = 'PENDIENTE';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'No hay ítems por cotejar.'; RETURN;
        END IF;
        UPDATE "CAF_Persona_Item"
           SET "Estado_Salida" = 'OMITIDO', "Fecha_Cotejo" = CURRENT_TIMESTAMP, "ID_Usuario_Cotejo" = "HV_UsuarioID",
               "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND "Eliminado" = 'N' AND "Estado_Ingreso" = 'CONFORME' AND "Estado_Salida" = 'PENDIENTE';
        CALL "ERP_CAF_EVENTO_REGISTRAR"('SOLICITUD_PERSONA', "HV_ID_Solicitud_Persona", lv_sol, 'ITEM_COTEJO_OMITIDO',
             'Salida SIN cotejar ' || CAST(lv_n AS VARCHAR) || ' ítem(s): ' || lv_nombres, "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'evento: %', lv_m; END IF;
        "HV_Codigo_Resp" := 100;
        "HV_Mensaje" := 'Ítems sin cotejar registrados en el historial.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje" := 'Error interno en ERP_CAF_ITEM_COTEJO_OMITIR';
    END;
END;
$$;

-- -----------------------------------------------------------------------------
-- 17. ERP_CAF_ITEM_SUGERIR  (sugerencias NO restrictivas para el formulario: la persona puede escribir otra cosa)
--     HV_Campo: NOMBRE (tipo de equipo o descripción), MARCA o MODELO (este último, de la marca indicada si se da).
--     Sale de lo ya declarado antes (primero lo más usado) y, para marcas y modelos, también del inventario del Grupo.
--     HV_Texto vacío devuelve lo más usado; hasta 10 valores.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION "ERP_CAF_ITEM_SUGERIR"("HV_Campo" VARCHAR, "HV_Clase" VARCHAR, "HV_Marca" VARCHAR, "HV_Texto" VARCHAR)
RETURNS TABLE ("Valor" VARCHAR)
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_t VARCHAR := UPPER(TRIM(REPLACE(REPLACE(COALESCE("HV_Texto", ''), '%', ''), '_', '')));
    lv_m VARCHAR := UPPER(TRIM(COALESCE("HV_Marca", '')));
BEGIN
    -- V1.1 2026-12-21: el consolidado del dia tambien lo pueden pedir Vigilancia (porteria) ademas de Reportes
    IF "HV_Clase" NOT IN ('EQUIPO','HERRAMIENTA') OR "HV_Campo" NOT IN ('NOMBRE','MARCA','MODELO') THEN RETURN; END IF;
    IF "HV_Campo" = 'NOMBRE' THEN
        RETURN QUERY
        SELECT CAST(X."V" AS VARCHAR) FROM (
            SELECT K."Nombre" AS "V", SUM(K."Veces_Usado") AS "P" FROM "CAF_Equipo_Conocido" K
             WHERE K."Eliminado" = 'N' AND K."Clase" = "HV_Clase" GROUP BY K."Nombre"
            UNION ALL
            SELECT B."V", 0 FROM (VALUES ('LAPTOP'), ('CELULAR'), ('TABLET'), ('IMPRESORA'), ('PROYECTOR'), ('CÁMARA'), ('EQUIPO DE MEDICIÓN')) AS B("V")
             WHERE "HV_Clase" = 'EQUIPO'
        ) X
         WHERE (lv_t = '' OR UPPER(X."V") LIKE '%' || lv_t || '%')
         GROUP BY X."V" ORDER BY SUM(X."P") DESC, X."V" LIMIT 10;
    ELSIF "HV_Campo" = 'MARCA' THEN
        RETURN QUERY
        SELECT CAST(X."V" AS VARCHAR) FROM (
            SELECT K."Marca" AS "V", SUM(K."Veces_Usado") AS "P" FROM "CAF_Equipo_Conocido" K
             WHERE K."Eliminado" = 'N' AND K."Clase" = "HV_Clase" AND K."Marca" IS NOT NULL GROUP BY K."Marca"
            UNION ALL
            SELECT UPPER(TRIM(M."Descripcion")), 0 FROM "TRIANONSATELITAL"."Inventario_Tipo_Marca" M
             WHERE M."Eliminado" = 'NO' AND "HV_Clase" = 'EQUIPO'
        ) X
         WHERE (lv_t = '' OR UPPER(X."V") LIKE '%' || lv_t || '%')
         GROUP BY X."V" ORDER BY SUM(X."P") DESC, X."V" LIMIT 10;
    ELSE
        RETURN QUERY
        SELECT CAST(X."V" AS VARCHAR) FROM (
            SELECT K."Modelo" AS "V", SUM(K."Veces_Usado") AS "P" FROM "CAF_Equipo_Conocido" K
             WHERE K."Eliminado" = 'N' AND K."Clase" = "HV_Clase" AND K."Modelo" IS NOT NULL
               AND (lv_m = '' OR UPPER(K."Marca") = lv_m) GROUP BY K."Modelo"
            UNION ALL
            SELECT UPPER(TRIM(E."Modelo")), 0 FROM "TRIANONSATELITAL"."Inventario_Equipo" E
              LEFT JOIN "TRIANONSATELITAL"."Inventario_Tipo_Marca" M ON M."Codigo" = E."Codigo_Marca"
             WHERE E."Eliminado" = 'NO' AND "HV_Clase" = 'EQUIPO' AND E."Modelo" IS NOT NULL AND TRIM(E."Modelo") <> ''
               AND (lv_m = '' OR UPPER(TRIM(M."Descripcion")) = lv_m)
        ) X
         WHERE (lv_t = '' OR UPPER(X."V") LIKE '%' || lv_t || '%')
         GROUP BY X."V" ORDER BY SUM(X."P") DESC, X."V" LIMIT 10;
    END IF;
END;
$$;

-- -----------------------------------------------------------------------------
-- 18. ERP_CAF_ITEM_GUIA_OBTENER / ERP_CAF_ITEM_GUIA_GUARDAR  (guía de remisión o guía manual de las herramientas, por persona)
--     Tipo vacío quita la guía. Edita quien puede editar los ítems de la persona (mismas reglas que ERP_CAF_ITEM_ACTUALIZAR).
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION "ERP_CAF_ITEM_GUIA_OBTENER"("HV_ID_Solicitud_Persona" BIGINT, "HV_UsuarioID" BIGINT)
RETURNS TABLE ("Guia_Tipo" VARCHAR, "Guia_Numero" VARCHAR, "Puede_Editar" CHAR)
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_sol BIGINT;
    lv_rol VARCHAR(12);
BEGIN
    -- V1.0 2026-12-21 (F5e)
    SELECT P."ID_Solicitud" INTO lv_sol FROM "CAF_Solicitud_Persona" P WHERE P."ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND P."Eliminado" = 'N';
    IF lv_sol IS NULL THEN RETURN; END IF;
    lv_rol := "ERP_CAF_FN_ITEM_ACCESO"("HV_UsuarioID", lv_sol);
    IF lv_rol = 'NINGUNO' THEN RETURN; END IF;
    RETURN QUERY
    SELECT CAST(COALESCE(P."Guia_Tipo", '') AS VARCHAR), CAST(COALESCE(P."Guia_Numero", '') AS VARCHAR),
           CAST(CASE WHEN lv_rol IN ('VIGILANCIA','SOLICITANTE','EDITOR') AND "ERP_CAF_FN_ITEM_ESTADO_EDICION"(lv_rol, P."ID_Solicitud_Persona") = '' THEN 'Y' ELSE 'N' END AS CHAR)
      FROM "CAF_Solicitud_Persona" P WHERE P."ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona";
END;
$$;

CREATE OR REPLACE PROCEDURE "ERP_CAF_ITEM_GUIA_GUARDAR"(
    IN    "HV_ID_Solicitud_Persona" BIGINT,
    IN    "HV_Tipo"                 VARCHAR(10),
    IN    "HV_Numero"               VARCHAR(200),
    IN    "HV_UsuarioID"            BIGINT,
    INOUT "HV_Codigo_Resp"          INT DEFAULT NULL,
    INOUT "HV_Mensaje"              VARCHAR(250) DEFAULT NULL
)
LANGUAGE plpgsql SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_tipo   VARCHAR(10) := NULLIF(UPPER(TRIM(COALESCE("HV_Tipo", ''))), '');
    lv_num    VARCHAR(200) := NULLIF(UPPER(TRIM(COALESCE("HV_Numero", ''))), '');
    lv_sol    BIGINT;
    lv_rol    VARCHAR(12);
    lv_motivo VARCHAR(250);
    lv_c      INT;
    lv_m      VARCHAR(250);
BEGIN
    -- V1.0 2026-12-21 (F5e)
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_ITEM_GUIA_GUARDAR';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        SELECT P."ID_Solicitud" INTO lv_sol FROM "CAF_Solicitud_Persona" P WHERE P."ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona" AND P."Eliminado" = 'N';
        IF lv_sol IS NULL THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'La persona no existe en la solicitud.'; RETURN;
        END IF;
        UPDATE "CAF_Solicitud_Persona" SET "UpdateDate" = "UpdateDate" WHERE "ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona";
        lv_rol := "ERP_CAF_FN_ITEM_ACCESO"("HV_UsuarioID", lv_sol);
        IF lv_rol NOT IN ('VIGILANCIA','SOLICITANTE','EDITOR') THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'No tiene permiso para modificar los ítems de esta solicitud.'; RETURN;
        END IF;
        lv_motivo := "ERP_CAF_FN_ITEM_ESTADO_EDICION"(lv_rol, "HV_ID_Solicitud_Persona");
        IF lv_motivo <> '' THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := lv_motivo; RETURN;
        END IF;
        IF lv_tipo IS NOT NULL AND lv_tipo NOT IN ('REMISION','MANUAL') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El tipo de guía debe ser REMISION o MANUAL.'; RETURN;
        END IF;
        IF lv_tipo IS NULL THEN lv_num := NULL; END IF;
        IF lv_num IS NOT NULL AND LENGTH(lv_num) > 200 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El número de guía supera el largo permitido.'; RETURN;
        END IF;
        IF lv_tipo = 'REMISION' AND lv_num IS NULL THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Indique el número de la guía de remisión (una guía manual puede ir sin número).'; RETURN;
        END IF;

        UPDATE "CAF_Solicitud_Persona" SET "Guia_Tipo" = lv_tipo, "Guia_Numero" = lv_num, "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona";

        CALL "ERP_CAF_EVENTO_REGISTRAR"('SOLICITUD_PERSONA', "HV_ID_Solicitud_Persona", lv_sol, 'ITEM_ACTUALIZAR',
             CASE WHEN lv_tipo IS NULL THEN 'Guía de herramientas: quitada'
                  ELSE 'Guía ' || CASE lv_tipo WHEN 'MANUAL' THEN 'manual' ELSE 'de remisión' END || COALESCE(' · ' || lv_num, ' · sin número') END,
             "HV_UsuarioID", lv_c, lv_m);
        IF lv_c <> 100 THEN RAISE EXCEPTION 'evento: %', lv_m; END IF;
        "HV_Codigo_Resp" := 100;
        "HV_Mensaje" := 'Guía guardada.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje" := 'Error interno en ERP_CAF_ITEM_GUIA_GUARDAR';
    END;
END;
$$;

-- -----------------------------------------------------------------------------
-- 19. ERP_CAF_ITEM_FORMATO  (datos para imprimir G-FSCA-009 equipos / G-FSCA-010 herramientas, a pedido)
--     HV_ID_Solicitud > 0: lo de esa solicitud (quien tiene acceso a sus ítems).
--     HV_ID_Solicitud = 0: consolidado del día HV_Fecha: lo de las personas que ingresaron o salieron ese día (exige LIC_CAF_REPORTE_VER en la sede).
--     Una fila por ítem; con la hora de ingreso y de salida del día y las firmas guardadas (imagen).
-- -----------------------------------------------------------------------------
DROP FUNCTION IF EXISTS "ERP_CAF_ITEM_FORMATO"(VARCHAR, BIGINT, DATE, BIGINT);
CREATE OR REPLACE FUNCTION "ERP_CAF_ITEM_FORMATO"("HV_Clase" VARCHAR, "HV_ID_Solicitud" BIGINT, "HV_Fecha" DATE, "HV_UsuarioID" BIGINT)
RETURNS TABLE ("ID_Persona_Item" BIGINT, "ID_Solicitud" BIGINT, "Codigo_Solicitud" VARCHAR, "Persona" VARCHAR, "Documento" VARCHAR, "Empresa" VARCHAR,
               "Motivo" VARCHAR, "Nombre" VARCHAR, "Marca_Modelo" VARCHAR, "Serie" VARCHAR, "Cantidad" INT, "Observacion" VARCHAR, "Propietario" VARCHAR,
               "Fecha_Ingreso" TIMESTAMP, "Fecha_Salida" TIMESTAMP, "Estado_Salida" VARCHAR, "Firma_Ingreso" TEXT, "Firma_Salida" TEXT,
               "Guia_Tipo" VARCHAR, "Guia_Numero" VARCHAR)
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
BEGIN
    -- V1.1 2026-12-21: el consolidado del dia tambien lo pueden pedir Vigilancia (porteria) ademas de Reportes
    IF "HV_Clase" NOT IN ('EQUIPO','HERRAMIENTA') THEN RETURN; END IF;
    IF "HV_ID_Solicitud" > 0 AND "ERP_CAF_FN_ITEM_ACCESO"("HV_UsuarioID", "HV_ID_Solicitud") = 'NINGUNO' THEN RETURN; END IF;
    IF "HV_ID_Solicitud" = 0 AND "HV_Fecha" IS NULL THEN RETURN; END IF;
    RETURN QUERY
    SELECT I."ID_Persona_Item", S."ID_Solicitud", CAST(S."Codigo" AS VARCHAR),
           CAST(PE."Apellido_Paterno" || COALESCE(' ' || PE."Apellido_Materno", '') || ', ' || PE."Nombres" AS VARCHAR),
           CAST(PE."Numero_Documento" AS VARCHAR), CAST(COALESCE(S."Empresa_Visitante", '') AS VARCHAR), CAST(COALESCE(S."Motivo_Detalle", '') AS VARCHAR),
           CAST(I."Nombre" AS VARCHAR), CAST(COALESCE(I."Marca_Modelo", '') AS VARCHAR), CAST(COALESCE(I."Serie", '') AS VARCHAR),
           I."Cantidad", CAST(COALESCE(I."Observacion", '') AS VARCHAR), CAST(COALESCE(I."Propietario", '') AS VARCHAR),
           (SELECT MIN(R."Fecha_Hora") FROM "CAF_Registro_Acceso" R WHERE R."ID_Solicitud_Persona" = I."ID_Solicitud_Persona" AND R."Eliminado" = 'N'
               AND R."Tipo_Movimiento" = 'INGRESO' AND ("HV_ID_Solicitud" > 0 OR CAST(R."Fecha_Hora" AS DATE) = "HV_Fecha")),
           (SELECT MAX(R."Fecha_Hora") FROM "CAF_Registro_Acceso" R WHERE R."ID_Solicitud_Persona" = I."ID_Solicitud_Persona" AND R."Eliminado" = 'N'
               AND R."Tipo_Movimiento" = 'SALIDA' AND ("HV_ID_Solicitud" > 0 OR CAST(R."Fecha_Hora" AS DATE) = "HV_Fecha")),
           CAST(I."Estado_Salida" AS VARCHAR),
           (SELECT F."Firma" FROM "CAF_Persona_Firma" F WHERE F."ID_Solicitud_Persona" = I."ID_Solicitud_Persona" AND F."Momento" = 'INGRESO' ORDER BY F."ID_Persona_Firma" DESC LIMIT 1),
           (SELECT F."Firma" FROM "CAF_Persona_Firma" F WHERE F."ID_Solicitud_Persona" = I."ID_Solicitud_Persona" AND F."Momento" = 'SALIDA' ORDER BY F."ID_Persona_Firma" DESC LIMIT 1),
           CAST(COALESCE(P."Guia_Tipo", '') AS VARCHAR), CAST(COALESCE(P."Guia_Numero", '') AS VARCHAR)
      FROM "CAF_Persona_Item" I
      JOIN "CAF_Solicitud_Persona" P ON P."ID_Solicitud_Persona" = I."ID_Solicitud_Persona" AND P."Eliminado" = 'N'
      JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = P."ID_Solicitud" AND S."Eliminado" = 'N'
      JOIN "CAF_Persona_Externa" PE ON PE."ID_Persona_Externa" = P."ID_Persona_Externa"
     WHERE I."Eliminado" = 'N' AND I."Clase" = "HV_Clase"
       AND ( ("HV_ID_Solicitud" > 0 AND S."ID_Solicitud" = "HV_ID_Solicitud")
          OR ("HV_ID_Solicitud" = 0
              AND ("ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_REPORTE_VER', S."ID_Catalogo_Sede") = 'Y'
                   OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_PORTERIA_REGISTRAR', S."ID_Catalogo_Sede") = 'Y'
                   OR "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_PORTERIA_VER', S."ID_Catalogo_Sede") = 'Y')
              AND EXISTS (SELECT 1 FROM "CAF_Registro_Acceso" R WHERE R."ID_Solicitud_Persona" = I."ID_Solicitud_Persona" AND R."Eliminado" = 'N'
                             AND CAST(R."Fecha_Hora" AS DATE) = "HV_Fecha")) )
     ORDER BY 14, S."Codigo", PE."Apellido_Paterno", I."ID_Persona_Item";
END;
$$;

-- ============================================================
-- 20. ERP_CAF_ITEM_RESUMEN  (cuántos equipos y herramientas tiene cada solicitud; decide qué botones de formato se ofrecen)
--     HV_IDs = lista de ID_Solicitud separada por comas (máx. 4000 caracteres). Solo devuelve solicitudes a las que el usuario tiene acceso.
-- ============================================================
DROP FUNCTION IF EXISTS "ERP_CAF_ITEM_RESUMEN"(VARCHAR, BIGINT);
CREATE OR REPLACE FUNCTION "ERP_CAF_ITEM_RESUMEN"("HV_IDs" VARCHAR, "HV_UsuarioID" BIGINT)
RETURNS TABLE ("ID_Solicitud" BIGINT, "Equipos" BIGINT, "Herramientas" BIGINT)
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
BEGIN
    -- V1.0 2026-12-21 (F5e)
    RETURN QUERY
    SELECT S."ID_Solicitud",
           CAST(COUNT(CASE WHEN I."Clase" = 'EQUIPO' THEN 1 END) AS BIGINT),
           CAST(COUNT(CASE WHEN I."Clase" = 'HERRAMIENTA' THEN 1 END) AS BIGINT)
      FROM "CAF_Solicitud" S
      JOIN "CAF_Solicitud_Persona" P ON P."ID_Solicitud" = S."ID_Solicitud" AND P."Eliminado" = 'N'
      JOIN "CAF_Persona_Item" I ON I."ID_Solicitud_Persona" = P."ID_Solicitud_Persona" AND I."Eliminado" = 'N'
     WHERE S."Eliminado" = 'N'
       AND POSITION(',' || CAST(S."ID_Solicitud" AS VARCHAR) || ',' IN ',' || COALESCE("HV_IDs", '') || ',') > 0
       AND "ERP_CAF_FN_ITEM_ACCESO"("HV_UsuarioID", S."ID_Solicitud") <> 'NINGUNO'
     GROUP BY S."ID_Solicitud";
END;
$$;
