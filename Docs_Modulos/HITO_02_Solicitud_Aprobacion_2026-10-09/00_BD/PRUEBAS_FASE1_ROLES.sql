-- =============================================================================
-- Archivo : PRUEBAS_FASE1_ROLES.sql  (D-305; antes D-280) — pruebas de los roles de CAF (conjuntos de licencias finas). Termina en ROLLBACK.
-- Requiere: SP_CAF_ROL_ALL / SP_GOVERNANCE_USUARIO_LICENCIA_ALL / SP_GOVERNANCE_PERMISO_ALL.
-- =============================================================================
BEGIN;
CREATE TEMP TABLE pruebas (n SERIAL, prueba TEXT, esperado TEXT, obtenido TEXT, detalle TEXT) ON COMMIT DROP;
DO $$
DECLARE
    c INT; m VARCHAR(250); id BIGINT; rol BIGINT; ul BIGINT; v_n INT; v_t TEXT;
    u BIGINT; ves BIGINT; l1 BIGINT; l2 BIGINT; l3 BIGINT; ladm BIGINT; cod1 VARCHAR; cod2 VARCHAR; cod3 VARCHAR; adm BIGINT;
BEGIN
    SELECT "ID_Catalogo_Sede" INTO ves FROM "CAF_GOVERNANCE"."Catalogo_Sede" WHERE "Codigo" = 'VES';
    SELECT MIN("UsuarioID") INTO u FROM "CAF_GOVERNANCE"."Usuario" WHERE "Eliminado" = 'N' AND "Activo" = 'S';
    SELECT "ID_Rol" INTO adm FROM "TRIANONSATELITAL_CAF_PRODD"."CAF_Rol" WHERE "Codigo" = 'ROL_CAF_ADMIN';
    SELECT "ID_Licencia" INTO ladm FROM "CAF_GOVERNANCE"."Catalogo_Licencia" WHERE "Codigo" = 'LIC_CAF_ADMIN_USUARIOS';
    -- partida limpia: nadie tiene ningún rol (todo se deshace con el ROLLBACK)
    UPDATE "TRIANONSATELITAL_CAF_PRODD"."CAF_Usuario_Rol" SET "Eliminado" = 'Y';
    SELECT x[1], x[2], x[3] INTO l1, l2, l3 FROM (SELECT ARRAY_AGG("ID_Licencia" ORDER BY "ID_Licencia") AS x FROM (
        SELECT "ID_Licencia" FROM "CAF_GOVERNANCE"."Catalogo_Licencia" WHERE "Eliminado" = 'N' AND "Codigo" LIKE 'LIC\_CAF\_%' AND "ID_Licencia" <> ladm ORDER BY "ID_Licencia" LIMIT 3) z) q;
    SELECT "Codigo" INTO cod1 FROM "CAF_GOVERNANCE"."Catalogo_Licencia" WHERE "ID_Licencia" = l1;
    SELECT "Codigo" INTO cod2 FROM "CAF_GOVERNANCE"."Catalogo_Licencia" WHERE "ID_Licencia" = l2;
    SELECT "Codigo" INTO cod3 FROM "CAF_GOVERNANCE"."Catalogo_Licencia" WHERE "ID_Licencia" = l3;

    -- 1. Validaciones al crear
    CALL "CAF_GOVERNANCE"."ERP_CATALOGO_ROL_GUARDAR"(0, '', NULL, l1::TEXT, 0, id, c, m);
    INSERT INTO pruebas (prueba,esperado,obtenido) VALUES ('Rol sin nombre: 400', '400', c::TEXT);
    CALL "CAF_GOVERNANCE"."ERP_CATALOGO_ROL_GUARDAR"(0, 'Rol: Prueba', NULL, l1::TEXT, 0, id, c, m);
    INSERT INTO pruebas (prueba,esperado,obtenido) VALUES ('Nombre con dos puntos: 400', '400', c::TEXT);
    CALL "CAF_GOVERNANCE"."ERP_CATALOGO_ROL_GUARDAR"(0, 'Rol Prueba', NULL, '', 0, id, c, m);
    INSERT INTO pruebas (prueba,esperado,obtenido) VALUES ('Rol sin licencias: 400', '400', c::TEXT);
    CALL "CAF_GOVERNANCE"."ERP_CATALOGO_ROL_GUARDAR"(0, 'Rol Prueba', NULL, l1 || ',' || l2 || ',999999', 0, id, c, m);
    INSERT INTO pruebas (prueba,esperado,obtenido) VALUES ('Licencia inexistente: 400', '400', c::TEXT);
    CALL "CAF_GOVERNANCE"."ERP_CATALOGO_ROL_GUARDAR"(0, 'Rol Prueba', 'Conjunto de prueba', l1 || ',' || l2, 0, rol, c, m);
    INSERT INTO pruebas (prueba,esperado,obtenido) VALUES ('Crear rol con 2 licencias: 100', '100', c::TEXT);
    CALL "CAF_GOVERNANCE"."ERP_CATALOGO_ROL_GUARDAR"(0, 'rol prueba', NULL, l1::TEXT, 0, id, c, m);
    INSERT INTO pruebas (prueba,esperado,obtenido) VALUES ('Nombre repetido (sin distinguir mayúsculas): 409', '409', c::TEXT);
    SELECT "NLicencias" INTO v_n FROM "CAF_GOVERNANCE"."ERP_CATALOGO_ROL_LISTAR"() WHERE "ID_Rol" = rol;
    INSERT INTO pruebas (prueba,esperado,obtenido) VALUES ('La lista muestra 2 licencias', '2', v_n::TEXT);
    SELECT COUNT(*) INTO v_n FROM "CAF_GOVERNANCE"."ERP_CATALOGO_ROL_LICENCIAS_LISTAR"(rol) WHERE "Incluida" = 'Y';
    INSERT INTO pruebas (prueba,esperado,obtenido) VALUES ('Edición: 2 marcadas', '2', v_n::TEXT);
    SELECT COUNT(*) INTO v_n FROM "CAF_GOVERNANCE"."ERP_CATALOGO_ROL_LICENCIAS_LISTAR"(0);
    INSERT INTO pruebas (prueba,esperado,obtenido) VALUES ('Rol nuevo: se ofrecen las 19 licencias finas, ninguna marcada', '19', v_n::TEXT);
    SELECT "Descripcion" INTO v_t FROM "CAF_GOVERNANCE"."ERP_CATALOGO_ROL_LISTAR"() WHERE "ID_Rol" = rol;
    INSERT INTO pruebas (prueba,esperado,obtenido) VALUES ('La descripción guarda «Nombre: detalle»', 'Rol Prueba: Conjunto de prueba', v_t);

    -- 2. Asignar el rol (un solo registro; los SP validan por licencia fina)
    CALL "CAF_GOVERNANCE"."ERP_USUARIO_LICENCIA_AGREGAR"(u, rol, ves, 0, ul, c, m);
    INSERT INTO pruebas (prueba,esperado,obtenido) VALUES ('Asignar rol: 100', '100', c::TEXT);
    SELECT "Tiene" INTO v_t FROM "CAF_GOVERNANCE"."ERP_USUARIO_PERMISO_VERIFICAR"(u, cod1, ves);
    INSERT INTO pruebas (prueba,esperado,obtenido) VALUES ('El usuario tiene la 1.ª licencia del rol', 'Y', v_t);
    SELECT "Tiene" INTO v_t FROM "CAF_GOVERNANCE"."ERP_USUARIO_PERMISO_VERIFICAR"(u, cod2, ves);
    INSERT INTO pruebas (prueba,esperado,obtenido) VALUES ('Y la 2.ª', 'Y', v_t);
    SELECT "Tiene" INTO v_t FROM "CAF_GOVERNANCE"."ERP_USUARIO_PERMISO_VERIFICAR"(u, cod3, ves);
    INSERT INTO pruebas (prueba,esperado,obtenido) VALUES ('Y no tiene la que el rol no incluye', 'N', v_t);
    CALL "CAF_GOVERNANCE"."ERP_USUARIO_LICENCIA_AGREGAR"(u, rol, ves, 0, id, c, m);
    INSERT INTO pruebas (prueba,esperado,obtenido) VALUES ('Asignar dos veces: 101', '101', c::TEXT);
    SELECT COUNT(*) INTO v_n FROM "CAF_GOVERNANCE"."ERP_USUARIO_LICENCIA_LISTAR_POR_PADRE"(u);
    INSERT INTO pruebas (prueba,esperado,obtenido) VALUES ('El usuario lista 1 rol', '1', v_n::TEXT);

    -- 3. Cambiar el rol: agrega l3 y quita l2; quien lo tiene recibe el cambio sin tocar nada más
    CALL "CAF_GOVERNANCE"."ERP_CATALOGO_ROL_GUARDAR"(rol, 'Rol Prueba', NULL, l1 || ',' || l3, 0, id, c, m);
    INSERT INTO pruebas (prueba,esperado,obtenido) VALUES ('Modificar rol: 100', '100', c::TEXT);
    SELECT "Tiene" INTO v_t FROM "CAF_GOVERNANCE"."ERP_USUARIO_PERMISO_VERIFICAR"(u, cod3, ves);
    INSERT INTO pruebas (prueba,esperado,obtenido) VALUES ('Quien tiene el rol recibe la licencia nueva', 'Y', v_t);
    SELECT "Tiene" INTO v_t FROM "CAF_GOVERNANCE"."ERP_USUARIO_PERMISO_VERIFICAR"(u, cod2, ves);
    INSERT INTO pruebas (prueba,esperado,obtenido) VALUES ('Y pierde la que el rol ya no incluye', 'N', v_t);

    -- 4. Quitar el rol
    CALL "CAF_GOVERNANCE"."ERP_USUARIO_LICENCIA_QUITAR"(ul, 0, c, m);
    INSERT INTO pruebas (prueba,esperado,obtenido) VALUES ('Quitar el rol: 100', '100', c::TEXT);
    SELECT "Tiene" INTO v_t FROM "CAF_GOVERNANCE"."ERP_USUARIO_PERMISO_VERIFICAR"(u, cod1, ves);
    INSERT INTO pruebas (prueba,esperado,obtenido) VALUES ('Sin el rol deja de tener sus licencias', 'N', v_t);
    CALL "CAF_GOVERNANCE"."ERP_USUARIO_LICENCIA_AGREGAR"(u, rol, ves, 0, ul, c, m);
    INSERT INTO pruebas (prueba,esperado,obtenido) VALUES ('Reasignar el rol quitado reactiva la misma fila: 100', '100', c::TEXT);

    -- 5. Eliminar
    CALL "CAF_GOVERNANCE"."ERP_CATALOGO_ROL_ELIMINAR"(rol, 0, c, m);
    INSERT INTO pruebas (prueba,esperado,obtenido) VALUES ('Eliminar un rol asignado: 409', '409', c::TEXT);
    CALL "CAF_GOVERNANCE"."ERP_USUARIO_LICENCIA_QUITAR"(ul, 0, c, m);
    CALL "CAF_GOVERNANCE"."ERP_CATALOGO_ROL_ELIMINAR"(rol, 0, c, m);
    INSERT INTO pruebas (prueba,esperado,obtenido) VALUES ('Eliminar un rol sin asignar: 100', '100', c::TEXT);
    SELECT COUNT(*) INTO v_n FROM "CAF_GOVERNANCE"."ERP_CATALOGO_ROL_LISTAR"() WHERE "ID_Rol" = rol;
    INSERT INTO pruebas (prueba,esperado,obtenido) VALUES ('Ya no aparece en la lista', '0', v_n::TEXT);
    CALL "CAF_GOVERNANCE"."ERP_CATALOGO_ROL_ELIMINAR"(adm, 0, c, m);
    INSERT INTO pruebas (prueba,esperado,obtenido) VALUES ('Un rol del sistema no se elimina: 409', '409', c::TEXT);

    -- 6. Último administrador (la regla va por la licencia LIC_CAF_ADMIN_USUARIOS, no por el nombre del rol)
    CALL "CAF_GOVERNANCE"."ERP_CATALOGO_ROL_GUARDAR"(0, 'Rol Administradores', NULL, ladm::TEXT, 0, rol, c, m);
    CALL "CAF_GOVERNANCE"."ERP_USUARIO_LICENCIA_AGREGAR"(u, rol, ves, 0, ul, c, m);
    INSERT INTO pruebas (prueba,esperado,obtenido) VALUES ('Rol de administrador asignado: 100', '100', c::TEXT);
    CALL "CAF_GOVERNANCE"."ERP_USUARIO_LICENCIA_QUITAR"(ul, 0, c, m);
    INSERT INTO pruebas (prueba,esperado,obtenido) VALUES ('No se puede quitar el último administrador (rol propio): 101', '101', c::TEXT);
    SELECT COUNT(*) INTO v_n FROM "CAF_GOVERNANCE"."ERP_USUARIO_LICENCIA_LISTAR_POR_PADRE"(u) WHERE "ID_Usuario_Rol" = ul;
    INSERT INTO pruebas (prueba,esperado,obtenido) VALUES ('El rol sigue asignado tras el rechazo', '1', v_n::TEXT);
    CALL "CAF_GOVERNANCE"."ERP_CATALOGO_ROL_GUARDAR"(rol, 'Rol Administradores', NULL, l1::TEXT, 0, id, c, m);
    INSERT INTO pruebas (prueba,esperado,obtenido) VALUES ('Tampoco se puede editar el rol dejando sin administrador: 101', '101', c::TEXT);
END $$;

SELECT n AS "N°", prueba AS "Prueba", esperado AS "Esperado", obtenido AS "Obtenido",
       CASE WHEN esperado = obtenido THEN 'OK' ELSE 'FALLA' END AS "Resultado", detalle AS "Mensaje" FROM pruebas ORDER BY n;
SELECT 'RESULTADO: ' || SUM(CASE WHEN esperado = obtenido THEN 1 ELSE 0 END) || ' de ' || COUNT(*) ||
       CASE WHEN COUNT(*) = SUM(CASE WHEN esperado = obtenido THEN 1 ELSE 0 END) THEN ' OK' ELSE ' (HAY FALLAS)' END FROM pruebas;
ROLLBACK;
