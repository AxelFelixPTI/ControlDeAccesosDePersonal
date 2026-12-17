# Comparación CAF_GOVERNANCE ↔ TRIANONSATELITAL_GOVERNANCE (SAP HANA)

Fecha: 2026-12-10. Fuente HANA: `ESCANEO ESTRUCTURAL/*.csv` (catálogo del sistema, solo estructura, sin datos). Fuente CAF: la base de pruebas reconstruida con `restaurar_bd`. **Solo diagnóstico: no se cambió nada.**
Los tipos de CAF se muestran con su equivalente HANA (`character varying`→`NVARCHAR`, `timestamp`→`TIMESTAMP`, etc.).

## 1. Tamaño de cada lado

| | CAF_GOVERNANCE | TRIANONSATELITAL_GOVERNANCE (HANA) |
| --- | --- | --- |
| Tablas | 14 | 240 (+ 4 vistas) |
| Procedimientos | 63 rutinas | 668 |
| Llaves foráneas declaradas | varias | solo 10 |
| Triggers | — | 46 (42 del sistema) |

HANA tiene muchos más módulos (archivos, BI, correo, mensajería, proveedores, calendario, seguridad…). CAF solo necesita una parte pequeña.

## 2. Emparejamiento de tablas

| Tabla CAF | Equivalente en HANA | Calidad del encaje |
| --- | --- | --- |
| `Catalogo_Area` | `Catalogo_Area` | casi idéntica |
| `Catalogo_Cargo` | `Catalogo_Cargo` | casi idéntica |
| `Catalogo_Licencia` | `Catalogo_Licencia` | casi idéntica |
| `Catalogo_Tipo_Documento` | `Catalogo_Tipo_Documento` | cercana (HANA trae 2 columnas más, CAF 4) |
| `Catalogo_Empresa_Grupo` | `Catalogo_Empresa` | cercana (parece la misma idea) |
| `Personal` | `Personal` | mismo propósito, HANA tiene el doble de columnas |
| `Usuario_Licencia` | `Personal_Usuario_Licencia` | cercana |
| `Usuario` | `Personal_Usuario` **+** `Personal` | **distinta** (ver 4) |
| `Catalogo_Sede`, `Catalogo_Rol`, `Catalogo_Permiso`, `Licencia_Permiso`, `Rol_Licencia`, `Usuario_Rol` | **no existe equivalente** | son de CAF |

## 3. Diferencias por tabla (solo columnas que no coinciden)

Se omiten las columnas iguales. «Solo en CAF» y «solo en HANA» son columnas que no existen en el otro lado.


#### Catalogo_Area  ↔  Catalogo_Area

CAF: 10 columnas · HANA: 9 columnas

| Columna CAF | Tipo CAF | Columna HANA | Tipo HANA | Estado |
|---|---|---|---|---|
| ID_Catalogo_Area | BIGINT | ID_Area | BIGINT | (nombre distinto) igual |
| Activo | CHAR(1) | — | — | solo en CAF |

#### Catalogo_Cargo  ↔  Catalogo_Cargo

CAF: 10 columnas · HANA: 9 columnas

| Columna CAF | Tipo CAF | Columna HANA | Tipo HANA | Estado |
|---|---|---|---|---|
| ID_Catalogo_Cargo | BIGINT | ID_Cargo | BIGINT | (nombre distinto) igual |
| Activo | CHAR(1) | — | — | solo en CAF |

#### Catalogo_Licencia  ↔  Catalogo_Licencia

CAF: 12 columnas · HANA: 10 columnas

| Columna CAF | Tipo CAF | Columna HANA | Tipo HANA | Estado |
|---|---|---|---|---|
| ID_Catalogo_Licencia | BIGINT | ID_Licencia | BIGINT | (nombre distinto) igual |
| Modulo | NVARCHAR(50) | Modulo | NVARCHAR(100) | tipo/largo distinto |
| Activo | CHAR(1) | — | — | solo en CAF |
| Es_Sistema | CHAR(1) | — | — | solo en CAF |

#### Catalogo_Tipo_Documento  ↔  Catalogo_Tipo_Documento

CAF: 13 columnas · HANA: 11 columnas

| Columna CAF | Tipo CAF | Columna HANA | Tipo HANA | Estado |
|---|---|---|---|---|
| ID_Catalogo_Tipo_Documento | BIGINT | ID_Tipo_Documento | BIGINT | (nombre distinto) igual |
| Codigo | NVARCHAR(50) | Codigo | NVARCHAR(60) | tipo/largo distinto |
| Longitud_Min | BIGINT | — | — | solo en CAF |
| Longitud_Max | BIGINT | — | — | solo en CAF |
| Solo_Numeros | CHAR(1) | — | — | solo en CAF |
| Activo | CHAR(1) | — | — | solo en CAF |
| — | — | Requiere_Aprobacion | CHAR(1) NOT NULL | solo en HANA |
| — | — | Codigo_Sunat | NVARCHAR(2) NULL | solo en HANA |

#### Catalogo_Empresa_Grupo  ↔  Catalogo_Empresa

CAF: 11 columnas · HANA: 9 columnas

| Columna CAF | Tipo CAF | Columna HANA | Tipo HANA | Estado |
|---|---|---|---|---|
| ID_Catalogo_Empresa_Grupo | BIGINT | ID_Empresa | BIGINT | (nombre distinto) igual |
| Codigo | NVARCHAR(50) | Codigo | NVARCHAR(60) | tipo/largo distinto |
| RUC | NVARCHAR(11) | — | — | solo en CAF |
| Activo | CHAR(1) | — | — | solo en CAF |

#### Personal  ↔  Personal

CAF: 18 columnas · HANA: 37 columnas

| Columna CAF | Tipo CAF | Columna HANA | Tipo HANA | Estado |
|---|---|---|---|---|
| ID_Catalogo_Tipo_Documento | BIGINT | ID_Tipo_Documento | BIGINT | (nombre distinto) igual |
| Numero_Documento | NVARCHAR(20) | DNI | NVARCHAR(20) | (nombre distinto) igual |
| Apellido_Paterno | NVARCHAR(100) | Apellido_Paterno | NVARCHAR(150) | tipo/largo distinto |
| Apellido_Materno | NVARCHAR(100) | Apellido_Materno | NVARCHAR(150) | tipo/largo distinto |
| Nombres | NVARCHAR(200) | Nombres | NVARCHAR(300) | tipo/largo distinto |
| ID_Catalogo_Area | BIGINT | — | — | solo en CAF |
| ID_Catalogo_Cargo | BIGINT | — | — | solo en CAF |
| ID_Catalogo_Empresa_Grupo | BIGINT | — | — | solo en CAF |
| ID_Catalogo_Sede | BIGINT | — | — | solo en CAF |
| Correo | NVARCHAR(200) | Email | NVARCHAR(500) | (nombre distinto) tipo/largo distinto |
| Anexo | NVARCHAR(20) | — | — | solo en CAF |
| Activo | CHAR(1) | — | — | solo en CAF |
| — | — | Telefono | NVARCHAR(15) NULL | solo en HANA |
| — | — | Telefono2 | NVARCHAR(15) NULL | solo en HANA |
| — | — | ID_Empresa | BIGINT NULL | solo en HANA |
| — | — | ID_Area | BIGINT NULL | solo en HANA |
| — | — | ID_Cargo | BIGINT NULL | solo en HANA |
| — | — | Url_Imagen | NVARCHAR(500) NULL | solo en HANA |
| — | — | Firma_Usuario | BLOB NULL | solo en HANA |
| — | — | Firma_Registrada | CHAR(1) NOT NULL | solo en HANA |
| — | — | RUC_Planilla | NVARCHAR(11) NULL | solo en HANA |
| — | — | Codigo_Area | NVARCHAR(50) NULL | solo en HANA |
| — | — | Codigo_Cargo | NVARCHAR(50) NULL | solo en HANA |
| — | — | Informacion_Actualizada | NVARCHAR(3) NULL | solo en HANA |
| — | — | Importe_Movilidad | DECIMAL(19,6) NULL | solo en HANA |
| — | — | Codigo_Departamento | NVARCHAR(50) NULL | solo en HANA |
| — | — | Codigo_Provincia | NVARCHAR(50) NULL | solo en HANA |
| — | — | Codigo_Distrito | NVARCHAR(50) NULL | solo en HANA |
| — | — | Direccion_Residencia | NCLOB NULL | solo en HANA |
| — | — | Latitud_Residencia | DECIMAL(19,6) NULL | solo en HANA |
| — | — | Longitud_Residencia | DECIMAL(19,6) NULL | solo en HANA |
| — | — | Residencia_Actualizacion_Informacion | NVARCHAR(3) NULL | solo en HANA |
| — | — | Fecha_Actualizacion_Informacion | TIMESTAMP NULL | solo en HANA |
| — | — | Fecha_Actualizacion_Residencia | TIMESTAMP NULL | solo en HANA |
| — | — | Email_Verificado | NVARCHAR(3) NULL | solo en HANA |
| — | — | Codigo_Tipo_Documento | NVARCHAR(50) NULL | solo en HANA |
| — | — | Email_Encriptado | NVARCHAR(500) NULL | solo en HANA |

#### Usuario_Licencia  ↔  Personal_Usuario_Licencia

CAF: 10 columnas · HANA: 11 columnas

| Columna CAF | Tipo CAF | Columna HANA | Tipo HANA | Estado |
|---|---|---|---|---|
| ID_Usuario | BIGINT | UsuarioID | BIGINT | (nombre distinto) igual |
| ID_Catalogo_Licencia | BIGINT | ID_Licencia | BIGINT | (nombre distinto) igual |
| ID_Catalogo_Sede | BIGINT | — | — | solo en CAF |
| Directa | CHAR(1) | — | — | solo en CAF |
| — | — | Activo | CHAR(1) NOT NULL | solo en HANA |
| — | — | Fecha_Inicio | DATE NOT NULL | solo en HANA |
| — | — | Fecha_Fin | DATE NULL | solo en HANA |

## 4. Hallazgos importantes

### 4.1 Convención de nombres de llave (el cambio más repetido)
HANA nombra la llave primaria sin la palabra `Catalogo`: `ID_Area`, `ID_Cargo`, `ID_Licencia`, `ID_Tipo_Documento`, `ID_Empresa`. CAF usa `ID_Catalogo_Area`, `ID_Catalogo_Cargo`, etc. En las tablas de relación HANA usa `ID_Licencia` y `UsuarioID`; CAF usa `ID_Catalogo_Licencia` e `ID_Usuario`. Es un cambio mecánico, pero toca muchas rutinas y todo el .NET que enlaza columnas por nombre.

### 4.2 El modelo de usuario es distinto
- **HANA:** `Personal` (datos de la persona, llave `ID_Personal` y además único por `DNI`) y `Personal_Usuario` (cuenta: llave `UsuarioID`, se une a `Personal` **por DNI**, no por `ID_Personal`). La contraseña se guarda en `PWD_ALGO`, `PWD_SALT`, `PWD_HASH`, `PWD_ITER` (PBKDF2, 210 000 iteraciones). El correo está en `Personal.Email`.
- **CAF:** una sola tabla `Usuario` con correo, nombres, documento, contraseña (`Password_Hash` en un solo texto con formato `PBKDF2$SHA256$210000$salt$hash`), bloqueo por intentos, token de recuperación y `Empresa_Externa`. `Personal` es opcional (`ID_Personal`).
- **Consecuencia:** en HANA todo usuario es empleado (`Personal`). CAF también atiende a personas externas (coordinadores o solicitantes sin ficha de personal). Esto hay que decidirlo (ver 6).
- **Faltan en HANA** (CAF los necesita): bloqueo por intentos fallidos (`Intentos_Fallidos`, `Bloqueado_Hasta`), token de recuperación de contraseña y cambio forzado de contraseña (`Password_Requiere_Cambio`). HANA tiene `Contrasena_Actualizada`/`Contrasena_Nunca_Vence`, pero no un bloqueo equivalente en esta tabla. Hay una tabla `SEG_Sesion` y otras `SEG_*` que habría que mirar.

### 4.3 Valores, no solo columnas
- **`Activo`:** en `Personal_Usuario` y `Personal_Usuario_Licencia` HANA usa `'S'` por defecto (`S`/`N`); CAF usa `'Y'`/`'N'`. **No sé si el dato real usa `S` o `Y`: hay que mirarlo con una consulta (sección 7).**
- **`Eliminado`:** en casi todas HANA usa `CHAR(1)` con `'N'` por defecto (como CAF), **pero la tabla `Licencias` usa `NVARCHAR(3)` con `'NO'`**. Hay que revisar el valor real en cada tabla que adoptemos.
- **`Activo` en catálogos:** `Catalogo_Area`, `Catalogo_Cargo`, `Catalogo_Licencia`, `Catalogo_Tipo_Documento` y `Catalogo_Empresa` **no tienen `Activo`**: en HANA solo existe `Eliminado`. CAF tiene ambas columnas.

### 4.4 Tipos
- Casi todo coincide (`BIGINT`, `CHAR(1)`, `TIMESTAMP`). Las diferencias son de **largo**: apellidos 100 vs 150, nombres 200 vs 300, correo 200 vs 500, `Codigo` 50 vs 60, `Modulo` 50 vs 100. Conviene que CAF **adopte los largos de HANA** (son mayores, no se pierden datos).
- Las columnas de auditoría (`UsuarioID_Create`, `UsuarioID_Update`, `CreateDate`, `UpdateDate`, `Eliminado`) son **idénticas en nombre y tipo**: eso ya está alineado.

### 4.5 Relaciones
HANA declara solo 10 llaves foráneas en todo el esquema, y ninguna en las tablas que nos interesan. Las relaciones (por ejemplo `Personal_Usuario.DNI` → `Personal.DNI`) las mantiene la lógica de los procedimientos. CAF las declara. Se puede conservar la integridad en CAF aunque HANA no la declare, pero conviene saberlo.

### 4.6 Lo que HANA no tiene y CAF necesita
- **Sedes:** `Catalogo_Sede` no existe en HANA, y `Personal` en HANA no tiene sede.
- **Roles, licencias→permisos y permisos:** HANA no tiene `Catalogo_Rol`, `Catalogo_Permiso`, `Licencia_Permiso`, `Rol_Licencia` ni `Usuario_Rol`. Solo tiene licencias (`Catalogo_Licencia`, `Personal_Usuario_Licencia`, y la tabla antigua `Licencias`/`Licencias_Asignadas`) y `Licencia_Recurso`, que liga una licencia con una pantalla/acción (controlador, acción, ruta). **El modelo de permisos finos de CAF (`PER_CAF_*`) no tiene un equivalente directo.**
- Esto sugiere que esas tablas pasen a ser un **módulo propio de CAF** (como una pieza de lego que se agrega), usando como llave las tablas comunes de HANA.

## 5. Convenciones de procedimientos en HANA
Nombres `ERP_<MODULO>_<ENTIDAD>_<ACCION>` en mayúsculas, igual que CAF: `ERP_CATALOGO_AREA_CREAR / _ACTUALIZAR / _ELIMINAR / _LISTAR / _DETALLE`, `ERP_PERSONAL_*`, `ERP_PERSONAL_USUARIO_*`, `ERP_USUARIO_LICENCIA_ASIGNAR / _REVOCAR / _LISTAR`. Parámetros con prefijo `HV_` en mayúsculas (`HV_EMAIL`). Todos los procedimientos son tipo `SQLSCRIPT2`. **La nomenclatura de CAF ya coincide en el patrón**; faltaría revisar parámetro por parámetro.

## 6. Decisiones que necesito de ti
1. **Usuario externo:** ¿los usuarios de CAF deben existir todos como `Personal` + `Personal_Usuario` (como HANA), o los externos seguirán en una tabla aparte de CAF?
2. **Nombres de llave:** ¿pasamos todas las llaves de CAF al estilo HANA (`ID_Area` en vez de `ID_Catalogo_Area`)?
3. **`Activo`:** CAF usa `Activo` además de `Eliminado`; HANA solo `Eliminado`. ¿Mantenemos `Activo` como extensión o lo quitamos de las tablas que coinciden con HANA?
4. **Valores `S`/`Y`:** una vez veamos los datos reales (sección 7), ¿adoptamos el valor de HANA?
5. **Sedes, roles y permisos:** ¿los dejamos como módulo propio de CAF, unido a las tablas de HANA por sus llaves?

## 7. Consultas para ver el contenido en HANA (solo estas, sin datos sensibles)
Ejecuta en HANA Studio y pásame los resultados. **No incluyas contraseñas, correos, DNI ni firmas.** Todas son recuentos o valores de dominio.

```sql
-- Valores reales de «Activo» y «Eliminado»
SELECT 'Personal_Usuario' AS TABLA, "Activo" AS VALOR, COUNT(*) AS N FROM "TRIANONSATELITAL_GOVERNANCE"."Personal_Usuario" GROUP BY "Activo"
UNION ALL SELECT 'Personal_Usuario_Licencia', "Activo", COUNT(*) FROM "TRIANONSATELITAL_GOVERNANCE"."Personal_Usuario_Licencia" GROUP BY "Activo"
UNION ALL SELECT 'Personal.Eliminado', "Eliminado", COUNT(*) FROM "TRIANONSATELITAL_GOVERNANCE"."Personal" GROUP BY "Eliminado"
UNION ALL SELECT 'Licencias.Eliminado', "Eliminado", COUNT(*) FROM "TRIANONSATELITAL_GOVERNANCE"."Licencias" GROUP BY "Eliminado";

-- Catálogos pequeños completos (contenido que CAF debería respetar)
SELECT * FROM "TRIANONSATELITAL_GOVERNANCE"."Catalogo_Tipo_Documento";
SELECT * FROM "TRIANONSATELITAL_GOVERNANCE"."Catalogo_Licencia";
SELECT * FROM "TRIANONSATELITAL_GOVERNANCE"."Catalogo_Empresa";
SELECT * FROM "TRIANONSATELITAL_GOVERNANCE"."Catalogo_Area";
SELECT * FROM "TRIANONSATELITAL_GOVERNANCE"."Catalogo_Cargo";
```
