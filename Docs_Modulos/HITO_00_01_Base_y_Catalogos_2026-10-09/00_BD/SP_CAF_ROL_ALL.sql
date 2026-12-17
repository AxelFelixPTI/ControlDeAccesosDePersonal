-- =============================================================================
-- Archivo : SP_CAF_ROL_ALL.sql   (2026-12-10, D-305; reemplaza a SP_GOVERNANCE_ROL_ALL de D-280)
-- Schema  : CAF_GOVERNANCE (rutinas) sobre TRIANONSATELITAL_CAF_PRODD | Entidad: CAF_Rol + CAF_Rol_Licencia (roles de CAF = conjuntos de licencias finas)
-- Rutinas : 1 LISTAR · 2 LICENCIAS_LISTAR · 3 GUARDAR · 4 ELIMINAR
-- Idea    : un ROL es un conjunto de licencias finas (LIC_CAF_*) de GOVERNANCE. «Crear un rol a partir de otros» es solo una ayuda
--           de la pantalla (precarga la unión de las licencias de los roles elegidos): en la BD el rol guarda sus licencias sueltas,
--           sin rol dentro de rol. A un usuario se le asigna el rol (CAF_Usuario_Rol) y los SP validan por licencia.
-- Nombre  : Descripcion se guarda como «Nombre: detalle» (convención de los roles base); el nombre no admite «:».
-- HANA    : POSITION(':' IN x) -> LOCATE(x, ':'); UNNEST(STRING_TO_ARRAY()) como en el resto del proyecto.
-- =============================================================================
SET search_path TO "CAF_GOVERNANCE";

-- 1. Roles con sus licencias y cuántos usuarios los tienen ------------------------------------------------------------------
DROP FUNCTION IF EXISTS "ERP_CATALOGO_ROL_LISTAR";
CREATE OR REPLACE FUNCTION "ERP_CATALOGO_ROL_LISTAR"()
RETURNS TABLE ("ID_Rol" BIGINT, "Codigo" VARCHAR, "Descripcion" VARCHAR, "Es_Sistema" CHAR,
               "NLicencias" BIGINT, "NUsuarios" BIGINT)
LANGUAGE plpgsql SET search_path TO "CAF_GOVERNANCE" AS $$
#variable_conflict use_column
BEGIN
    RETURN QUERY
    SELECT R."ID_Rol", R."Codigo", R."Descripcion", R."Es_Sistema",
           (SELECT COUNT(*) FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" RL WHERE RL."ID_Rol" = R."ID_Rol" AND RL."Eliminado" = 'N'),
           (SELECT COUNT(DISTINCT UR."UsuarioID") FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" UR WHERE UR."ID_Rol" = R."ID_Rol" AND UR."Eliminado" = 'N')
      FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" R
     WHERE R."Eliminado" = 'N'
     ORDER BY R."Orden", R."Descripcion";
END;
$$;

-- 2. Todas las licencias finas, marcando las que incluye el rol (0 = rol nuevo: ninguna) -------------------------------------
DROP FUNCTION IF EXISTS "ERP_CATALOGO_ROL_LICENCIAS_LISTAR";
CREATE OR REPLACE FUNCTION "ERP_CATALOGO_ROL_LICENCIAS_LISTAR"("HV_ID_Rol" BIGINT)
RETURNS TABLE ("ID_Licencia" BIGINT, "Codigo" VARCHAR, "Descripcion" VARCHAR, "Modulo" VARCHAR, "Orden" BIGINT, "Incluida" CHAR)
LANGUAGE plpgsql SET search_path TO "CAF_GOVERNANCE" AS $$
#variable_conflict use_column
BEGIN
    RETURN QUERY
    SELECT L."ID_Licencia", L."Codigo", L."Descripcion", L."Modulo", L."Orden",
           CAST(CASE WHEN EXISTS (SELECT 1 FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" RL WHERE RL."ID_Rol" = "HV_ID_Rol"
                                     AND RL."ID_Licencia" = L."ID_Licencia" AND RL."Eliminado" = 'N') THEN 'Y' ELSE 'N' END AS CHAR(1))
      FROM "CAF_GOVERNANCE"."Catalogo_Licencia" L
     WHERE L."Eliminado" = 'N' AND L."Codigo" LIKE 'LIC\_CAF\_%'
     ORDER BY L."Orden", L."Descripcion";
END;
$$;

-- 3. Crear o modificar un rol y reemplazar su conjunto de licencias (IDs separados por coma) -------------------------------
DROP PROCEDURE IF EXISTS "ERP_CATALOGO_ROL_GUARDAR";
CREATE OR REPLACE PROCEDURE "ERP_CATALOGO_ROL_GUARDAR"(
    IN    "HV_ID_Rol"        BIGINT,      -- 0 = crear
    IN    "HV_Nombre"        VARCHAR(100),
    IN    "HV_Detalle"       VARCHAR(300),
    IN    "HV_IDs_Licencia"  VARCHAR(2000),
    IN    "HV_UsuarioID"     BIGINT,
    INOUT "HV_ID_Result"     BIGINT DEFAULT NULL,
    INOUT "HV_Codigo_Resp"   INT DEFAULT NULL,
    INOUT "HV_Mensaje"       VARCHAR(250) DEFAULT NULL
)
LANGUAGE plpgsql SET search_path TO "CAF_GOVERNANCE" AS $$
DECLARE
    lv_id BIGINT; lv_n INT; lv_cod VARCHAR(50); lv_desc VARCHAR(500); lv_admin_antes INT; lv_admin_ahora INT; lv_otros INT;
BEGIN
    "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CATALOGO_ROL_GUARDAR'; "HV_ID_Result" := 0;
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN; END IF;
        IF NULLIF(TRIM(COALESCE("HV_Nombre", '')), '') IS NULL OR LENGTH(TRIM("HV_Nombre")) > 100 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El nombre del rol es obligatorio (hasta 100 caracteres).'; RETURN;
        END IF;
        IF POSITION(':' IN "HV_Nombre") > 0 THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'El nombre del rol no puede llevar dos puntos (:).'; RETURN;
        END IF;
        IF COALESCE("HV_IDs_Licencia", '') !~ '^[0-9]+(,[0-9]+)*$' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Elija al menos una licencia para el rol.'; RETURN;
        END IF;
        SELECT COUNT(*) INTO lv_n FROM "CAF_GOVERNANCE"."Catalogo_Licencia" L
         WHERE L."ID_Licencia" IN (SELECT CAST(x AS BIGINT) FROM UNNEST(STRING_TO_ARRAY("HV_IDs_Licencia", ',')) AS x)
           AND L."Eliminado" = 'N' AND L."Codigo" LIKE 'LIC\_CAF\_%';
        IF lv_n <> (SELECT COUNT(DISTINCT x) FROM UNNEST(STRING_TO_ARRAY("HV_IDs_Licencia", ',')) AS x) THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Alguna licencia elegida no existe.'; RETURN;
        END IF;
        SELECT COUNT(*) INTO lv_n FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" R
         WHERE R."Eliminado" = 'N' AND R."ID_Rol" <> COALESCE("HV_ID_Rol", 0)
           AND UPPER(TRIM(CASE WHEN POSITION(':' IN R."Descripcion") > 0 THEN SUBSTRING(R."Descripcion" FROM 1 FOR POSITION(':' IN R."Descripcion") - 1) ELSE R."Descripcion" END)) = UPPER(TRIM("HV_Nombre"));
        IF lv_n > 0 THEN "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'Ya existe un rol con ese nombre.'; RETURN; END IF;
        lv_desc := TRIM("HV_Nombre") || CASE WHEN NULLIF(TRIM(COALESCE("HV_Detalle", '')), '') IS NULL THEN '' ELSE ': ' || TRIM("HV_Detalle") END;

        IF COALESCE("HV_ID_Rol", 0) = 0 THEN
            lv_cod := 'ROL_CAF_' || UPPER(REGEXP_REPLACE(TRIM("HV_Nombre"), '[^A-Za-z0-9]+', '_', 'g'));
            lv_cod := SUBSTRING(lv_cod, 1, 41) || '_' || SUBSTRING(MD5(RANDOM()::TEXT || CLOCK_TIMESTAMP()::TEXT), 1, 8);
            INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" ("Codigo","Descripcion","Modulo","Orden","UsuarioID_Create")
            VALUES (lv_cod, lv_desc, 'ACCESOS', 100, "HV_UsuarioID") RETURNING "ID_Rol" INTO lv_id;
        ELSE
            SELECT COUNT(*) INTO lv_n FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" WHERE "ID_Rol" = "HV_ID_Rol" AND "Eliminado" = 'N';
            IF lv_n = 0 THEN "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El rol no existe.'; RETURN; END IF;
            lv_id := "HV_ID_Rol";
            -- Nunca dejar el sistema sin quien administre usuarios (D-29)
            SELECT COUNT(*) INTO lv_admin_antes FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" RL
              JOIN "CAF_GOVERNANCE"."Catalogo_Licencia" L ON L."ID_Licencia" = RL."ID_Licencia"
             WHERE RL."ID_Rol" = lv_id AND RL."Eliminado" = 'N' AND L."Codigo" = 'LIC_CAF_ADMIN_USUARIOS';
            SELECT COUNT(*) INTO lv_admin_ahora FROM "CAF_GOVERNANCE"."Catalogo_Licencia" L
             WHERE L."Codigo" = 'LIC_CAF_ADMIN_USUARIOS'
               AND L."ID_Licencia" IN (SELECT CAST(x AS BIGINT) FROM UNNEST(STRING_TO_ARRAY("HV_IDs_Licencia", ',')) AS x);
            IF lv_admin_antes > 0 AND lv_admin_ahora = 0 THEN
                SELECT COUNT(DISTINCT UL."UsuarioID") INTO lv_otros
                  FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" UL
                  JOIN "CAF_GOVERNANCE"."Usuario" U ON U."UsuarioID" = UL."UsuarioID" AND U."Eliminado" = 'N' AND U."Activo" = 'S'
                  JOIN "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" RL ON RL."ID_Rol" = UL."ID_Rol" AND RL."Eliminado" = 'N'
                  JOIN "CAF_GOVERNANCE"."Catalogo_Licencia" L ON L."ID_Licencia" = RL."ID_Licencia" AND L."Codigo" = 'LIC_CAF_ADMIN_USUARIOS'
                 WHERE UL."Eliminado" = 'N' AND UL."ID_Rol" <> lv_id;
                IF lv_otros = 0 THEN
                    "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'Es el único rol que administra usuarios; no se puede quitar esa licencia.'; RETURN;
                END IF;
            END IF;
            UPDATE "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" SET "Descripcion" = lv_desc, "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
             WHERE "ID_Rol" = lv_id;
        END IF;

        -- Conjunto de licencias: se retiran las que sobran y se agregan o reactivan las elegidas.
        UPDATE "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" SET "Eliminado" = 'Y', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Rol" = lv_id AND "Eliminado" = 'N'
           AND "ID_Licencia" NOT IN (SELECT CAST(x AS BIGINT) FROM UNNEST(STRING_TO_ARRAY("HV_IDs_Licencia", ',')) AS x);
        UPDATE "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" SET "Eliminado" = 'N', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
         WHERE "ID_Rol" = lv_id AND "Eliminado" = 'Y'
           AND "ID_Licencia" IN (SELECT CAST(x AS BIGINT) FROM UNNEST(STRING_TO_ARRAY("HV_IDs_Licencia", ',')) AS x);
        INSERT INTO "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" ("ID_Rol","ID_Licencia","UsuarioID_Create")
        SELECT lv_id, CAST(q.x AS BIGINT), "HV_UsuarioID" FROM (SELECT DISTINCT x FROM UNNEST(STRING_TO_ARRAY("HV_IDs_Licencia", ',')) AS x) q
         WHERE NOT EXISTS (SELECT 1 FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" RL WHERE RL."ID_Rol" = lv_id AND RL."ID_Licencia" = CAST(q.x AS BIGINT));

        "HV_ID_Result" := lv_id; "HV_Codigo_Resp" := 100; "HV_Mensaje" := 'Rol guardado correctamente.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CATALOGO_ROL_GUARDAR'; "HV_ID_Result" := 0;
    END;
END;
$$;

-- 4. Eliminar un rol (solo si es propio y nadie lo tiene) --------------------------------------------------------------------
DROP PROCEDURE IF EXISTS "ERP_CATALOGO_ROL_ELIMINAR";
CREATE OR REPLACE PROCEDURE "ERP_CATALOGO_ROL_ELIMINAR"(
    IN    "HV_ID_Rol"      BIGINT,
    IN    "HV_UsuarioID"   BIGINT,
    INOUT "HV_Codigo_Resp" INT DEFAULT NULL,
    INOUT "HV_Mensaje"     VARCHAR(250) DEFAULT NULL
)
LANGUAGE plpgsql SET search_path TO "CAF_GOVERNANCE" AS $$
DECLARE lv_n INT; lv_sis CHAR(1);
BEGIN
    "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CATALOGO_ROL_ELIMINAR';
    BEGIN
        SELECT COUNT(*), MAX("Es_Sistema") INTO lv_n, lv_sis FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" WHERE "ID_Rol" = "HV_ID_Rol" AND "Eliminado" = 'N';
        IF lv_n = 0 THEN "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El rol no existe.'; RETURN; END IF;
        IF lv_sis = 'Y' THEN "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'Es un rol del sistema; no se puede eliminar.'; RETURN; END IF;
        SELECT COUNT(*) INTO lv_n FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" WHERE "ID_Rol" = "HV_ID_Rol" AND "Eliminado" = 'N';
        IF lv_n > 0 THEN "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'El rol está asignado a ' || lv_n || ' asignación(es); retírelo primero.'; RETURN; END IF;
        SELECT COUNT(*) INTO lv_n FROM "TRIANONSATELITAL_CAF_PRODD"."Tipo_Acceso_Paso_Aprobacion" WHERE "ID_Rol" = "HV_ID_Rol" AND "Eliminado" = 'N';
        IF lv_n > 0 THEN "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'El rol aprueba ' || lv_n || ' paso(s) de aprobación; cámbielos primero.'; RETURN; END IF;
        UPDATE "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol_Licencia" SET "Eliminado" = 'Y', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP WHERE "ID_Rol" = "HV_ID_Rol" AND "Eliminado" = 'N';
        UPDATE "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" SET "Eliminado" = 'Y', "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP WHERE "ID_Rol" = "HV_ID_Rol";
        "HV_Codigo_Resp" := 100; "HV_Mensaje" := 'Rol eliminado.';
    EXCEPTION WHEN OTHERS THEN "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CATALOGO_ROL_ELIMINAR';
    END;
END;
$$;
