# Plan de alineación de CAF con TRIANONSATELITAL_GOVERNANCE (HANA)

Fecha: 2026-12-10. Estado: **propuesto, sin ejecutar**. Punto de retorno: commit `59b8309`.

## Decisiones tomadas
1. Quitar `Activo` de los catálogos compartidos (Area, Cargo, Tipo_Documento, Empresa, Licencia). `Eliminado` Y/N ya coincide con HANA.
2. Los 28 permisos `PER_CAF_*` pasan a licencias `LIC_CAF_*` (Modulo `Web.ControlAccesos`) en GOVERNANCE. Las 20 licencias actuales pasan a ser roles de CAF (base propia).
3. Llaves al estilo HANA solo en tablas emparejadas (`ID_Area`, `ID_Cargo`, `ID_Licencia`, `ID_Tipo_Documento`, `ID_Empresa`, `UsuarioID`).
4. Usuarios externos en tabla propia de CAF (con enlace opcional a HANA). `Personal`/`Personal_Usuario` son autoridad: solo lectura.
5. `Activo` de usuario y licencia de usuario: `S/N`. Resto de `Y/N` de CAF sin cambio.
6. Catálogo de empresa: `Codigo` = RUC. Largos de columnas = los de HANA.

## Fases (una por commit; suites en verde en base nueva al cerrar cada una)
| Fase | Contenido | Riesgo |
| --- | --- | --- |
| A | Quitar `Activo` de los 5 catálogos; ajustar SP, DTO, JS, pruebas | bajo |
| B | Renombrar llaves de las tablas emparejadas (tabla, SP, DTO/Repo por posición, JS) | medio-alto (muchos archivos) |
| C | Largos de HANA (apellidos 150, nombres 300, correo 500, Codigo 60, Modulo 100) | bajo |
| D | Empresa: Codigo = RUC; migrar `CUPO_EMPRESA:` y `DESPACHO_SIN_OF:`; quitar RUC | medio |
| E | Tipo de documento: códigos SUNAT (01, 02, 07, 00...); tabla de extensión con longitudes | medio |
| F | Permisos → licencias `LIC_CAF_*`; licencias actuales → roles CAF; unificar Modulo | alto |
| G | Usuario: separar `Personal`/`Personal_Usuario` (HANA) de externos y sesión/bloqueo (CAF) | alto |
| H | Base de despachos emulada (tercera BD) | aparte |

Orden recomendado: A, C, D, E, B, F, G. Cada fase: script `NN_*.sql` idempotente, rutinas, pruebas, documentación.
Nada se crea en HANA: toda adaptación se hace en PostgreSQL; de HANA solo se hacen SELECT de consulta (decisión del usuario 2026-12-10). Roles anidados (Rol_Rol) se evalúan en la Fase F.
