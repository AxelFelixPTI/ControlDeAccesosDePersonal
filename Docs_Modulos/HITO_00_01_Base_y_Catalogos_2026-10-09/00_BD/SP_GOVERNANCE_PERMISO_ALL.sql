-- =============================================================================
-- Archivo : SP_GOVERNANCE_PERMISO_ALL.sql
-- Proyecto: Control de Accesos (piloto PostgreSQL, destino SAP HANA)
-- Schema  : CAF_GOVERNANCE
-- Hito    : 0 - Base | Fase 1 - Procedimientos (ampliación del script 09)
-- Entidad : Catalogo_Licencia (catálogo de SISTEMA) y CAF_Rol_Licencia (pivot)
-- Versión : V1.0 2026-10-16
-- Estado  : CANDIDATO - probado en PostgreSQL 16 (ver PRUEBAS_FASE1_PERMISOS.sql)
-- Requiere: script 09 ejecutado.
-- =============================================================================
-- Catalogo_Licencia NO tiene CREAR, ACTUALIZAR ni ELIMINAR: cada permiso
-- corresponde a una acción del código, así que se carga por script (D-25).
-- Lo que sí se administra desde pantalla es qué permisos tiene cada ROL.
--
-- 1 (retirada en D-291)  ERP_CATALOGO_PERMISO_LISTAR
-- 2 TEST_LICENCIA_PERMISO_LISTAR_POR_PADRE permisos de un rol, con marca de asignado
-- 3 TEST_LICENCIA_PERMISO_ASIGNAR          reemplaza TODOS los permisos de un rol
-- 4 ERP_USUARIO_PERMISO_LISTAR            permisos efectivos de un usuario (menú)
-- 5 ERP_USUARIO_PERMISO_VERIFICAR         "¿puede hacer esto aquí?" (RNF-05)
--
-- REGLA: el servidor pregunta por PERMISO, nunca por el nombre del rol.
-- =============================================================================

SET search_path TO "CAF_GOVERNANCE";

-- (1. ERP_CATALOGO_PERMISO_LISTAR se retiro en D-291: la aplicacion no lo usaba.)

-- -----------------------------------------------------------------------------
-- 2. TEST_LICENCIA_PERMISO_LISTAR_POR_PADRE
--    Devuelve TODOS los permisos activos con Asignado = 'Y'/'N': así la pantalla
--    de roles dibuja las casillas en una sola lectura.
-- -----------------------------------------------------------------------------
-- D-291: rutina de apoyo para pruebas y demos; la aplicacion no la usa.
CREATE OR REPLACE FUNCTION "TEST_LICENCIA_PERMISO_LISTAR_POR_PADRE"("HV_ID_Rol" BIGINT)
RETURNS TABLE ("ID_Licencia" BIGINT, "Codigo" VARCHAR, "Descripcion" VARCHAR, "Modulo" VARCHAR,
               "Orden" BIGINT, "Asignado" CHAR(1))
LANGUAGE plpgsql SET search_path TO "CAF_GOVERNANCE" AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-16
    RETURN QUERY
    SELECT T0."ID_Licencia", T0."Codigo", T0."Descripcion", T0."Modulo", T0."Orden",
           CAST(CASE WHEN LP."ID_Rol_Licencia" IS NULL THEN 'N' ELSE 'Y' END AS CHAR(1))
      FROM "Catalogo_Licencia" T0
      LEFT JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" LP
             ON LP."ID_Licencia" = T0."ID_Licencia"
            AND LP."ID_Rol" = "HV_ID_Rol"
            AND LP."Eliminado" = 'N'
     WHERE T0."Eliminado" = 'N'
     ORDER BY T0."Orden", T0."Codigo";
END;
$$;
-- Prueba: SELECT * FROM "TEST_LICENCIA_PERMISO_LISTAR_POR_PADRE"(1);

-- -----------------------------------------------------------------------------
-- 3. TEST_LICENCIA_PERMISO_ASIGNAR
--    Recibe los códigos separados por comas y deja el rol EXACTAMENTE con esos
--    permisos: agrega los que faltan, reactiva los que estaban quitados y retira
--    los que ya no vienen. Una sola llamada por "Guardar" de la pantalla.
--    Lista vacía = quitar todos (permitido salvo la regla del administrador).
--    HANA: la separación de una lista en filas se traduce aparte; el contrato
--    (un texto con códigos separados por comas) no cambia.
-- -----------------------------------------------------------------------------
-- D-291: rutina de apoyo para pruebas y demos; la aplicacion no la usa.
CREATE OR REPLACE PROCEDURE "TEST_LICENCIA_PERMISO_ASIGNAR"(
    IN    "HV_ID_Rol" BIGINT,
    IN    "HV_Codigos_Permiso"      VARCHAR(2000),
    IN    "HV_UsuarioID"            BIGINT,
    INOUT "HV_Codigo_Resp"          INT DEFAULT NULL,
    INOUT "HV_Mensaje"              VARCHAR(250) DEFAULT NULL
)
LANGUAGE plpgsql SET search_path TO "CAF_GOVERNANCE" AS $$
DECLARE
    lv_n            INT := 0;
    lv_lista        VARCHAR(2100);
    lv_desconocidos VARCHAR(2000);
    lv_admins       INT := 0;
    lv_tiene_admin  INT := 0;
BEGIN
    -- V1.0 2026-10-16
    "HV_Codigo_Resp" := 500;
    "HV_Mensaje"     := 'Error interno en TEST_LICENCIA_PERMISO_ASIGNAR';
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN;
        END IF;
        SELECT COUNT(*) INTO lv_n FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol"
         WHERE "ID_Rol" = "HV_ID_Rol" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN
            "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El rol no existe o ya fue eliminado.'; RETURN;
        END IF;

        -- Lista normalizada: ",COD1,COD2," para comparar con LIKE.
        -- Sin tablas temporales ni UNNEST: se traduce a HANA tal cual.
        lv_lista := ',' || UPPER(REPLACE(REPLACE(REPLACE(COALESCE("HV_Codigos_Permiso", ''), ' ', ''), CHR(9), ''), CHR(10), '')) || ',';

        SELECT STRING_AGG(x, ', ') INTO lv_desconocidos
          FROM (SELECT DISTINCT UPPER(TRIM(c)) AS x
                  FROM REGEXP_SPLIT_TO_TABLE(COALESCE("HV_Codigos_Permiso", ''), ',') AS c
                 WHERE LENGTH(TRIM(c)) > 0) AS pedidos
         WHERE NOT EXISTS (SELECT 1 FROM "Catalogo_Licencia" p
                            WHERE p."Codigo" = pedidos.x AND p."Eliminado" = 'N');
        IF lv_desconocidos IS NOT NULL THEN
            "HV_Codigo_Resp" := 400;
            "HV_Mensaje" := 'Permisos no reconocidos: ' || LEFT(lv_desconocidos, 180); RETURN;
        END IF;

        -- Nunca dejar el sistema sin quien administre usuarios (D-29)
        SELECT COUNT(*) INTO lv_tiene_admin FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" LP
          JOIN "Catalogo_Licencia" P ON P."ID_Licencia" = LP."ID_Licencia"
         WHERE LP."ID_Rol" = "HV_ID_Rol" AND LP."Eliminado" = 'N'
           AND P."Codigo" = 'LIC_CAF_ADMIN_USUARIOS';
        IF lv_tiene_admin > 0 AND lv_lista NOT LIKE '%,LIC_CAF_ADMIN_USUARIOS,%' THEN
            SELECT COUNT(DISTINCT UL."UsuarioID") INTO lv_admins
              FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" UL
              JOIN "Usuario" U ON U."UsuarioID" = UL."UsuarioID" AND U."Eliminado" = 'N' AND U."Activo" = 'S'
              JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" LP ON LP."ID_Rol" = UL."ID_Rol" AND LP."Eliminado" = 'N'
              JOIN "Catalogo_Licencia" P ON P."ID_Licencia" = LP."ID_Licencia" AND P."Codigo" = 'LIC_CAF_ADMIN_USUARIOS'
             WHERE UL."Eliminado" = 'N' AND UL."ID_Rol" <> "HV_ID_Rol";
            IF lv_admins = 0 THEN
                "HV_Codigo_Resp" := 101;
                "HV_Mensaje" := 'Es el único rol que administra usuarios; no se puede quitar ese permiso.'; RETURN;
            END IF;
        END IF;

        -- Retirar los que ya no vienen
        UPDATE "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" LP
           SET "Eliminado" = 'Y', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
          FROM "Catalogo_Licencia" P
         WHERE P."ID_Licencia" = LP."ID_Licencia"
           AND LP."ID_Rol" = "HV_ID_Rol" AND LP."Eliminado" = 'N'
           AND lv_lista NOT LIKE '%,' || P."Codigo" || ',%';

        -- Reactivar los que estaban quitados
        UPDATE "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" LP
           SET "Eliminado" = 'N', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
          FROM "Catalogo_Licencia" P
         WHERE P."ID_Licencia" = LP."ID_Licencia"
           AND LP."ID_Rol" = "HV_ID_Rol" AND LP."Eliminado" = 'Y'
           AND lv_lista LIKE '%,' || P."Codigo" || ',%';

        -- Agregar los nuevos
        INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" ("ID_Rol","ID_Licencia","UsuarioID_Create")
        SELECT "HV_ID_Rol", P."ID_Licencia", "HV_UsuarioID"
          FROM "Catalogo_Licencia" P
         WHERE lv_lista LIKE '%,' || P."Codigo" || ',%'
           AND P."Eliminado" = 'N' AND 1=1
           AND NOT EXISTS (SELECT 1 FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" LP
                            WHERE LP."ID_Rol" = "HV_ID_Rol"
                              AND LP."ID_Licencia" = P."ID_Licencia");

        SELECT COUNT(*) INTO lv_n FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia"
         WHERE "ID_Rol" = "HV_ID_Rol" AND "Eliminado" = 'N';
        "HV_Codigo_Resp" := 100;
        "HV_Mensaje"     := 'El rol quedó con ' || lv_n || ' permisos.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500;
        "HV_Mensaje"     := 'Error interno en TEST_LICENCIA_PERMISO_ASIGNAR';
    END;
END;
$$;
-- Prueba: CALL "TEST_LICENCIA_PERMISO_ASIGNAR"(1, 'LIC_CAF_SOLICITUD_PROPIA', 0);

-- -----------------------------------------------------------------------------
-- 4. ERP_USUARIO_PERMISO_LISTAR
--    Permisos efectivos de un usuario, con las sedes donde los tiene.
--    La aplicación la llama UNA vez al iniciar sesión y arma el menú con esto.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION "ERP_USUARIO_PERMISO_LISTAR"("HV_ID_Usuario" BIGINT)
RETURNS TABLE ("Codigo_Permiso" VARCHAR, "Descripcion" VARCHAR, "Modulo" VARCHAR, "Sedes" VARCHAR, "Roles" VARCHAR)
LANGUAGE plpgsql SET search_path TO "CAF_GOVERNANCE" AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-16
    RETURN QUERY
    SELECT P."Codigo", P."Descripcion", P."Modulo",
           CAST(STRING_AGG(DISTINCT S."Codigo", ', ') AS VARCHAR),
           CAST(STRING_AGG(DISTINCT L."Descripcion", ', ') AS VARCHAR)
      FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" UL
      JOIN "Usuario" U            ON U."UsuarioID" = UL."UsuarioID" AND U."Eliminado" = 'N' AND U."Activo" = 'S'
      JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" L  ON L."ID_Rol" = UL."ID_Rol" AND L."Eliminado" = 'N'
      JOIN "Catalogo_Sede" S      ON S."ID_Catalogo_Sede" = UL."ID_Catalogo_Sede" AND S."Eliminado" = 'N'
      JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" LP  ON LP."ID_Rol" = L."ID_Rol" AND LP."Eliminado" = 'N'
      JOIN "Catalogo_Licencia" P   ON P."ID_Licencia" = LP."ID_Licencia" AND P."Eliminado" = 'N' AND 1=1
     WHERE UL."UsuarioID" = "HV_ID_Usuario" AND UL."Eliminado" = 'N'
     GROUP BY P."Codigo", P."Descripcion", P."Modulo", P."Orden"
     ORDER BY P."Orden", P."Codigo";
END;
$$;
-- Prueba: SELECT * FROM "ERP_USUARIO_PERMISO_LISTAR"(1);

-- -----------------------------------------------------------------------------
-- 5. ERP_USUARIO_PERMISO_VERIFICAR
--    La pregunta que hace el servidor en CADA acción protegida (RNF-05):
--    "¿este usuario puede hacer esto en esta sede?". Reemplaza a preguntar por
--    el nombre del rol. TEST_USUARIO_LICENCIA_VERIFICAR sigue existiendo para
--    saber a qué rol pertenece alguien (lo usan los pasos de aprobación).
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION "ERP_USUARIO_PERMISO_VERIFICAR"(
    "HV_ID_Usuario"       BIGINT,
    "HV_Codigo_Permiso"   VARCHAR,
    "HV_ID_Catalogo_Sede" BIGINT
)
RETURNS TABLE ("Tiene" CHAR(1))
LANGUAGE plpgsql SET search_path TO "CAF_GOVERNANCE" AS $$
#variable_conflict use_column
BEGIN
    -- V1.0 2026-10-16
    RETURN QUERY
    SELECT CAST(CASE WHEN COUNT(*) > 0 THEN 'Y' ELSE 'N' END AS CHAR(1))
      FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" UL
      JOIN "Usuario" U           ON U."UsuarioID" = UL."UsuarioID" AND U."Eliminado" = 'N' AND U."Activo" = 'S'
      JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" L ON L."ID_Rol" = UL."ID_Rol" AND L."Eliminado" = 'N'
      JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" LP ON LP."ID_Rol" = L."ID_Rol" AND LP."Eliminado" = 'N'
      JOIN "Catalogo_Licencia" P  ON P."ID_Licencia" = LP."ID_Licencia" AND P."Eliminado" = 'N' AND 1=1
     WHERE UL."UsuarioID" = "HV_ID_Usuario"
       AND P."Codigo" = "HV_Codigo_Permiso"
       AND UL."ID_Catalogo_Sede" = "HV_ID_Catalogo_Sede"
       AND UL."Eliminado" = 'N';
END;
$$;
-- Prueba: SELECT * FROM "ERP_USUARIO_PERMISO_VERIFICAR"(1, 'LIC_CAF_ADMIN_USUARIOS', 1);
