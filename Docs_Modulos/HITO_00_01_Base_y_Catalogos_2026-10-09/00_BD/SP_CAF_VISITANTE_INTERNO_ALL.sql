-- =============================================================================
-- SP_CAF_VISITANTE_INTERNO_ALL.sql · F5b (D-017, D-026)
-- Estado  : CANDIDATO. Requiere 04, 05 y SP_CAF_SEDE_CONTROL_ALL.sql.
-- Regla: el «Personal interno visitante» es un trabajador del grupo que visita una sede a la que NO pertenece
--        (ni como sede principal ni como adicional). Ej.: para una visita a VES solo se ofrece personal de Magdalena.
-- Rutinas:
--   1 ERP_CAF_VISITANTE_INTERNO_BUSCAR     busca trabajadores por nombre o documento que no pertenecen a la sede visitada; devuelve sus sedes
--   2 ERP_CAF_VISITANTE_INTERNO_REGISTRAR  deja al trabajador listo como persona de la solicitud (crea o reutiliza el registro por documento)
--   3 ERP_CAF_FN_VISITANTE_INTERNO_VALIDAR '' si todas las personas indicadas son trabajadores válidos para esa sede; si no, el motivo
-- =============================================================================
SET search_path TO "TRIANONSATELITAL_CAF_PRODD";

-- 3 (primero: la usan las solicitudes) ----------------------------------------
DROP FUNCTION IF EXISTS "ERP_CAF_FN_VISITANTE_INTERNO_VALIDAR"(BIGINT, VARCHAR);
CREATE OR REPLACE FUNCTION "ERP_CAF_FN_VISITANTE_INTERNO_VALIDAR"("HV_ID_Catalogo_Sede" BIGINT, "HV_Lista_Personas_Externas" VARCHAR)
RETURNS VARCHAR
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_l VARCHAR(2100);
    lv_n INT;
BEGIN
    -- V1.0 2026-12-18
    lv_l := ',' || REPLACE(REPLACE(COALESCE("HV_Lista_Personas_Externas", ''), ' ', ''), ';', ',') || ',';
    SELECT COUNT(*) INTO lv_n FROM "CAF_Persona_Externa" PE
     WHERE lv_l LIKE '%,' || CAST(PE."ID_Persona_Externa" AS VARCHAR) || ',%'
       AND PE."ID_Personal" IS NULL;
    IF lv_n > 0 THEN RETURN 'Para este tipo de ingreso solo se pueden agregar trabajadores del grupo, elegidos desde la búsqueda.'; END IF;
    SELECT COUNT(*) INTO lv_n FROM "CAF_Persona_Externa" PE
      JOIN "CAF_GOVERNANCE"."Personal" P ON P."ID_Personal" = PE."ID_Personal"
     WHERE lv_l LIKE '%,' || CAST(PE."ID_Persona_Externa" AS VARCHAR) || ',%'
       AND (P."Eliminado" = 'Y' OR "ERP_CAF_FN_PERSONAL_PERTENECE_SEDE"(P."ID_Personal", "HV_ID_Catalogo_Sede") = 'Y'
            OR NOT EXISTS (SELECT 1 FROM "CAF_Personal_Extension" X WHERE X."ID_Personal" = P."ID_Personal" AND X."Activo" = 'Y'));
    IF lv_n > 0 THEN RETURN 'Alguna persona está inactiva o pertenece a la sede visitada: el personal de esa sede no es visitante interno.'; END IF;
    RETURN '';
END;
$$;

-- 1 ---------------------------------------------------------------------------
DROP FUNCTION IF EXISTS "ERP_CAF_VISITANTE_INTERNO_BUSCAR"(BIGINT, VARCHAR);
CREATE OR REPLACE FUNCTION "ERP_CAF_VISITANTE_INTERNO_BUSCAR"("HV_ID_Catalogo_Sede" BIGINT, "HV_Texto" VARCHAR)
RETURNS TABLE ("ID_Personal" BIGINT, "Documento" VARCHAR, "Nombre_Completo" VARCHAR, "Area" VARCHAR, "Cargo" VARCHAR, "Empresa" VARCHAR, "Sedes" VARCHAR)
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
#variable_conflict use_column
DECLARE
    lv_q VARCHAR(200);
BEGIN
    -- V1.0 2026-12-18
    lv_q := UPPER(TRIM(COALESCE("HV_Texto", '')));
    IF LENGTH(lv_q) < 3 THEN RETURN; END IF;
    RETURN QUERY
    SELECT P."ID_Personal", CAST(P."DNI" AS VARCHAR),
           CAST(P."Apellido_Paterno" || COALESCE(' ' || P."Apellido_Materno", '') || ', ' || P."Nombres" AS VARCHAR),
           CAST(A."Descripcion" AS VARCHAR), CAST(COALESCE(CG."Descripcion", '') AS VARCHAR), CAST(E."Descripcion" AS VARCHAR),
           CAST((SELECT STRING_AGG(S."Codigo", ' + ' ORDER BY (S."ID_Catalogo_Sede" <> X."ID_Catalogo_Sede"), S."Codigo")
                   FROM "CAF_GOVERNANCE"."Catalogo_Sede" S
                  WHERE S."ID_Catalogo_Sede" = X."ID_Catalogo_Sede"
                     OR S."ID_Catalogo_Sede" IN (SELECT AD."ID_Catalogo_Sede" FROM "CAF_Personal_Sede_Adicional" AD WHERE AD."ID_Personal" = P."ID_Personal" AND AD."Eliminado" = 'N')) AS VARCHAR)
      FROM "CAF_GOVERNANCE"."Personal" P
      JOIN "CAF_Personal_Extension" X ON X."ID_Personal" = P."ID_Personal" AND X."Activo" = 'Y'
      JOIN "CAF_GOVERNANCE"."Catalogo_Area" A ON A."ID_Area" = P."ID_Area"
      JOIN "CAF_GOVERNANCE"."Catalogo_Empresa_Grupo" E ON E."ID_Empresa" = P."ID_Empresa"
      LEFT JOIN "CAF_GOVERNANCE"."Catalogo_Cargo" CG ON CG."ID_Cargo" = P."ID_Cargo"
     WHERE P."Eliminado" = 'N'
       AND "ERP_CAF_FN_PERSONAL_PERTENECE_SEDE"(P."ID_Personal", "HV_ID_Catalogo_Sede") = 'N'
       AND (UPPER(P."Apellido_Paterno" || ' ' || COALESCE(P."Apellido_Materno", '') || ' ' || P."Nombres") LIKE '%' || lv_q || '%'
            OR UPPER(P."DNI") LIKE '%' || lv_q || '%')
     ORDER BY P."Apellido_Paterno", P."Apellido_Materno", P."Nombres"
     LIMIT 20;
END;
$$;

-- 2 ---------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS "ERP_CAF_VISITANTE_INTERNO_REGISTRAR"(BIGINT, BIGINT, BIGINT, BIGINT, INT, VARCHAR);
CREATE OR REPLACE PROCEDURE "ERP_CAF_VISITANTE_INTERNO_REGISTRAR"(
    IN    "HV_ID_Personal"        BIGINT,
    IN    "HV_ID_Catalogo_Sede"   BIGINT,
    IN    "HV_UsuarioID"          BIGINT,
    INOUT "HV_ID_Persona_Externa" BIGINT DEFAULT NULL,
    INOUT "HV_Codigo_Resp"        INT DEFAULT NULL,
    INOUT "HV_Mensaje"            VARCHAR(250) DEFAULT NULL
)
LANGUAGE plpgsql SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
DECLARE
    lv_n   INT;
    lv_td  BIGINT; lv_doc VARCHAR(20); lv_ap VARCHAR(150); lv_am VARCHAR(150); lv_nom VARCHAR(300);
    lv_ex  BIGINT; lv_exper BIGINT;
BEGIN
    -- V1.0 2026-12-18
    "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_VISITANTE_INTERNO_REGISTRAR'; "HV_ID_Persona_Externa" := 0;
    BEGIN
        IF "HV_UsuarioID" IS NULL OR "HV_UsuarioID" < 0 THEN "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Usuario no válido.'; RETURN; END IF;
        IF "ERP_CAF_FN_USUARIO_TIENE_PERMISO"("HV_UsuarioID", 'LIC_CAF_SOLICITUD_PROPIA', "HV_ID_Catalogo_Sede") <> 'Y' THEN
            "HV_Codigo_Resp" := 101; "HV_Mensaje" := 'No tiene permiso para crear solicitudes en esta sede.'; RETURN;
        END IF;
        SELECT COUNT(*), MAX(P."ID_Tipo_Documento"), MAX(P."DNI"), MAX(P."Apellido_Paterno"), MAX(P."Apellido_Materno"), MAX(P."Nombres")
          INTO lv_n, lv_td, lv_doc, lv_ap, lv_am, lv_nom
          FROM "CAF_GOVERNANCE"."Personal" P JOIN "CAF_Personal_Extension" X ON X."ID_Personal" = P."ID_Personal" AND X."Activo" = 'Y'
         WHERE P."ID_Personal" = "HV_ID_Personal" AND P."Eliminado" = 'N';
        IF lv_n = 0 THEN "HV_Codigo_Resp" := 404; "HV_Mensaje" := 'El trabajador no existe o está inactivo.'; RETURN; END IF;
        IF "ERP_CAF_FN_PERSONAL_PERTENECE_SEDE"("HV_ID_Personal", "HV_ID_Catalogo_Sede") = 'Y' THEN
            "HV_Codigo_Resp" := 400; "HV_Mensaje" := 'Ese trabajador pertenece a la sede visitada: no es visitante interno.'; RETURN;
        END IF;
        SELECT MAX("ID_Persona_Externa"), MAX("ID_Personal") INTO lv_ex, lv_exper FROM "CAF_Persona_Externa"
         WHERE "ID_Tipo_Documento" = lv_td AND "Numero_Documento" = lv_doc AND "Eliminado" = 'N';
        IF lv_ex IS NULL THEN
            INSERT INTO "CAF_Persona_Externa" ("ID_Tipo_Documento","Numero_Documento","Apellido_Paterno","Apellido_Materno","Nombres","ID_Personal","UsuarioID_Create")
            VALUES (lv_td, lv_doc, UPPER(TRIM(lv_ap)), NULLIF(UPPER(TRIM(COALESCE(lv_am, ''))), ''), UPPER(TRIM(lv_nom)), "HV_ID_Personal", "HV_UsuarioID")
            RETURNING "ID_Persona_Externa" INTO lv_ex;
        ELSIF lv_exper IS NULL THEN
            UPDATE "CAF_Persona_Externa" SET "ID_Personal" = "HV_ID_Personal", "UsuarioID_Update" = "HV_UsuarioID", "UpdateDate" = CURRENT_TIMESTAMP
             WHERE "ID_Persona_Externa" = lv_ex;
        ELSIF lv_exper <> "HV_ID_Personal" THEN
            "HV_Codigo_Resp" := 409; "HV_Mensaje" := 'Ese documento ya está vinculado a otro trabajador.'; RETURN;
        END IF;
        "HV_ID_Persona_Externa" := lv_ex; "HV_Codigo_Resp" := 100; "HV_Mensaje" := 'Trabajador listo para la solicitud.';
    EXCEPTION WHEN OTHERS THEN
        "HV_Codigo_Resp" := 500; "HV_Mensaje" := 'Error interno en ERP_CAF_VISITANTE_INTERNO_REGISTRAR'; "HV_ID_Persona_Externa" := 0;
    END;
END;
$$;

-- 4 ---------------------------------------------------------------------------
-- Buscador del responsable de atención (D-028): personal ACTIVO que pertenece a la sede visitada (principal o adicional), desde 2 letras.
DROP FUNCTION IF EXISTS "ERP_CAF_RESPONSABLE_BUSCAR"(BIGINT, VARCHAR);
CREATE OR REPLACE FUNCTION "ERP_CAF_RESPONSABLE_BUSCAR"("HV_ID_Catalogo_Sede" BIGINT, "HV_Texto" VARCHAR)
RETURNS TABLE ("ID_Personal" BIGINT, "Documento" VARCHAR, "Nombre_Completo" VARCHAR, "Area" VARCHAR, "Cargo" VARCHAR, "Empresa" VARCHAR, "Sedes" VARCHAR)
LANGUAGE plpgsql STABLE SET search_path TO "TRIANONSATELITAL_CAF_PRODD" AS $$
#variable_conflict use_column
DECLARE
    lv_q VARCHAR(200);
BEGIN
    -- V1.0 2026-12-18
    lv_q := UPPER(TRIM(COALESCE("HV_Texto", '')));
    IF LENGTH(lv_q) < 2 THEN RETURN; END IF;
    RETURN QUERY
    SELECT P."ID_Personal", CAST(P."DNI" AS VARCHAR),
           CAST(P."Apellido_Paterno" || COALESCE(' ' || P."Apellido_Materno", '') || ', ' || P."Nombres" AS VARCHAR),
           CAST(A."Descripcion" AS VARCHAR), CAST(COALESCE(CG."Descripcion", '') AS VARCHAR), CAST(E."Descripcion" AS VARCHAR),
           CAST((SELECT STRING_AGG(S."Codigo", ' + ' ORDER BY (S."ID_Catalogo_Sede" <> X."ID_Catalogo_Sede"), S."Codigo")
                   FROM "CAF_GOVERNANCE"."Catalogo_Sede" S
                  WHERE S."ID_Catalogo_Sede" = X."ID_Catalogo_Sede"
                     OR S."ID_Catalogo_Sede" IN (SELECT AD."ID_Catalogo_Sede" FROM "CAF_Personal_Sede_Adicional" AD WHERE AD."ID_Personal" = P."ID_Personal" AND AD."Eliminado" = 'N')) AS VARCHAR)
      FROM "CAF_GOVERNANCE"."Personal" P
      JOIN "CAF_Personal_Extension" X ON X."ID_Personal" = P."ID_Personal" AND X."Activo" = 'Y'
      JOIN "CAF_GOVERNANCE"."Catalogo_Area" A ON A."ID_Area" = P."ID_Area"
      JOIN "CAF_GOVERNANCE"."Catalogo_Empresa_Grupo" E ON E."ID_Empresa" = P."ID_Empresa"
      LEFT JOIN "CAF_GOVERNANCE"."Catalogo_Cargo" CG ON CG."ID_Cargo" = P."ID_Cargo"
     WHERE P."Eliminado" = 'N'
       AND "ERP_CAF_FN_PERSONAL_PERTENECE_SEDE"(P."ID_Personal", "HV_ID_Catalogo_Sede") = 'Y'
       AND (UPPER(P."Apellido_Paterno" || ' ' || COALESCE(P."Apellido_Materno", '') || ' ' || P."Nombres") LIKE '%' || lv_q || '%'
            OR UPPER(P."DNI") LIKE '%' || lv_q || '%')
     ORDER BY P."Apellido_Paterno", P."Apellido_Materno", P."Nombres"
     LIMIT 8;
END;
$$;
