-- =============================================================================
-- Archivo : SP_CAF_COMUN_ALL.sql
-- Proyecto: Control de Accesos (mudanza a «solo personas»)
-- Contenido: rutinas compartidas que vivían dentro de los archivos de proveedor/despacho/almacén y que SÍ se conservan:
--   ERP_CAF_FN_ES_SOLICITANTE, ERP_CAF_FN_PERMISO_TIPO, ERP_CAF_FN_PORTERIA_PERMISO, ERP_CAF_FN_SUBTIPO_PERSONA,
--   ERP_CAF_FN_USUARIO_NOMBRE, ERP_CAF_PARAMETRO_VALOR, ERP_CAF_PARAMETRO_LISTAR, ERP_CAF_PARAMETRO_GUARDAR.
-- Re-aplicable. Sin sobrecargas ni parámetros por defecto en funciones (compatibilidad HANA).
-- =============================================================================
SET search_path TO "TRIANONSATELITAL_CAF_PRODD";

CREATE OR REPLACE FUNCTION "ERP_CAF_FN_ES_SOLICITANTE"("HV_UsuarioID" BIGINT, "HV_ID_Catalogo_Sede" BIGINT)
RETURNS CHAR(1)
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
BEGIN
    -- V2.0 mudanza: solo la licencia de solicitante propio
    RETURN "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_SOLICITUD_PROPIA', "HV_ID_Catalogo_Sede");
END;
$$;

CREATE OR REPLACE FUNCTION "ERP_CAF_FN_PERMISO_TIPO"("HV_UsuarioID" BIGINT, "HV_Tipo_Codigo" VARCHAR, "HV_ID_Catalogo_Sede" BIGINT)
RETURNS CHAR(1)
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
BEGIN
    -- V2.1 F5c: el ingreso fuera de horario pide además la licencia de jefe de área (D-029)
    -- V2.0 mudanza: todos los tipos de ingreso de personas se piden con la misma licencia
    IF "HV_Tipo_Codigo" = 'INGRESO_FUERA_HORARIO'
       AND "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_SOLICITUD_FUERA_HORARIO', "HV_ID_Catalogo_Sede") <> 'Y' THEN
        RETURN 'N';
    END IF;
    RETURN "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_SOLICITUD_PROPIA', "HV_ID_Catalogo_Sede");
END;
$$;

CREATE OR REPLACE FUNCTION "ERP_CAF_FN_PORTERIA_PERMISO"("HV_UsuarioID" BIGINT, "HV_ID_Solicitud_Persona" BIGINT, "HV_ID_Catalogo_Sede" BIGINT)
RETURNS CHAR(1)
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
BEGIN
    -- V2.0 mudanza: registra Vigilancia con la licencia de portería
    RETURN "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_PORTERIA_REGISTRAR', "HV_ID_Catalogo_Sede");
END;
$$;

CREATE OR REPLACE FUNCTION "ERP_CAF_FN_SUBTIPO_PERSONA"("HV_ID_Solicitud_Persona" BIGINT)
RETURNS BIGINT
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_sub  BIGINT;
    lv_tipo BIGINT;
BEGIN
    SELECT P."ID_Tipo_Acceso_Subtipo", S."ID_Catalogo_Tipo_Acceso" INTO lv_sub, lv_tipo
      FROM "CAF_Solicitud_Persona" P JOIN "CAF_Solicitud" S ON S."ID_Solicitud" = P."ID_Solicitud"
     WHERE P."ID_Solicitud_Persona" = "HV_ID_Solicitud_Persona";
    IF lv_sub IS NULL AND lv_tipo IS NOT NULL THEN
        SELECT X."ID_Tipo_Acceso_Subtipo" INTO lv_sub FROM "Tipo_Acceso_Subtipo" X
         WHERE X."ID_Catalogo_Tipo_Acceso" = lv_tipo AND X."Es_Predeterminado" = 'Y' AND X."Eliminado" = 'N';
    END IF;
    RETURN lv_sub;
END;
$$;

CREATE OR REPLACE FUNCTION "ERP_CAF_FN_USUARIO_NOMBRE"("HV_ID_Usuario" BIGINT)
RETURNS VARCHAR
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE lv_n VARCHAR;
BEGIN
    SELECT CAST(U."Apellido_Paterno" || COALESCE(' ' || U."Apellido_Materno", '') || ', ' || U."Nombres" AS VARCHAR) INTO lv_n
      FROM "CAF_GOVERNANCE"."Usuario" U WHERE U."UsuarioID" = "HV_ID_Usuario";
    RETURN lv_n;
END;
$$;

CREATE OR REPLACE FUNCTION "ERP_CAF_PARAMETRO_VALOR"("HV_Clave" VARCHAR)
RETURNS VARCHAR
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_v VARCHAR;
BEGIN
    SELECT "Valor" INTO lv_v FROM "CAF_Parametro" WHERE "Clave" = "HV_Clave" AND "Eliminado" = 'N';
    RETURN lv_v;
END;
$$;

CREATE OR REPLACE FUNCTION "ERP_CAF_PARAMETRO_LISTAR"()
RETURNS TABLE ("Clave" VARCHAR, "Valor" VARCHAR, "Descripcion" VARCHAR)
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
BEGIN
    RETURN QUERY
    SELECT CAST(P."Clave" AS VARCHAR), CAST(P."Valor" AS VARCHAR), CAST(COALESCE(P."Descripcion", '') AS VARCHAR)
      FROM "CAF_Parametro" P WHERE P."Eliminado" = 'N' AND P."Clave" <> 'CIERRE_FORZADO_HORA' ORDER BY P."Clave";   -- esa hora se edita en «Horario y feriados» (D-032)
END;
$$;

CREATE OR REPLACE PROCEDURE "ERP_CAF_PARAMETRO_GUARDAR"(
    IN    "HV_Clave"       VARCHAR(60),
    IN    "HV_Valor"       VARCHAR(200),
    IN    "HV_UsuarioID"   BIGINT,
    INOUT "HV_Codigo_Resp" INT DEFAULT NULL,
    INOUT "HV_Mensaje"     VARCHAR(250) DEFAULT NULL
)
LANGUAGE plpgsql SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_n INT := 0;
BEGIN
    -- V2.0 mudanza: solo los parámetros de personas
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en ERP_CAF_PARAMETRO_GUARDAR';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        SELECT COUNT(*) INTO lv_n FROM "CAF_Parametro" WHERE "Clave" = "HV_Clave" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El parámetro no existe.'; RETURN;
        END IF;
        IF "HV_Clave" = 'CIERRE_FORZADO_HORA' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La hora de cierre forzado se configura en «Horario y feriados».'; RETURN;
        END IF;
        IF "HV_Clave" IN ('INCIDENCIA_POST_SALIDA','CORREO_ENVIO_AUTOMATICO','DOCUMENTO_INGRESO_OBLIGATORIO','PLACA_OBLIGATORIA','ITEMS_FIRMA_REQUERIDA') AND COALESCE("HV_Valor", '') NOT IN ('Y','N') THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El valor debe ser Y o N.'; RETURN;
        END IF;
        IF "HV_Clave" = 'DOCUMENTO_INGRESO_MAX_MB' AND COALESCE("HV_Valor", '') !~ '^([1-9]|[12][0-9]|30)$' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El tamaño máximo del documento de ingreso debe ser un número entero de 1 a 30 (MB).'; RETURN;
        END IF;
        IF "HV_Clave" = 'EQUIPO_TIPOS_INVENTARIO' AND COALESCE("HV_Valor", '') !~ '^([0-9]{2})(,[0-9]{2})*$' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Escriba los códigos de tipo de equipo de dos dígitos separados por coma (por ejemplo 07,14,23).'; RETURN;
        END IF;
        IF "HV_Clave" = 'SOLICITUD_HORA_CORTE_VENCIMIENTO' AND COALESCE("HV_Valor", '') !~ '^([01][0-9]|2[0-3]):[0-5][0-9]$' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'La hora de corte debe tener el formato HH:MM (de 00:00 a 23:59).'; RETURN;
        END IF;
        IF "HV_Clave" = 'SOLICITUD_HORAS_ANTICIPACION_APROBAR' AND COALESCE("HV_Valor", '') !~ '^(0|[1-9][0-9]{0,2})$' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Las horas de anticipación deben ser un número entero de 0 a 999 (0 = apagado).'; RETURN;
        END IF;
        UPDATE "CAF_Parametro" SET "Valor" = "HV_Valor", "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "Clave" = "HV_Clave";
        "HV_Codigo_Resp" := 100; "HV_Mensaje" := 'Parámetro guardado.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_PARAMETRO_GUARDAR';
    END;
END;
$$;
