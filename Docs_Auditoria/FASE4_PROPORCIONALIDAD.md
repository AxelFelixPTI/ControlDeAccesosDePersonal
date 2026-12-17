# P-195 · Fase 4: proporcionalidad, reconstrucción y costo de portar a HANA (2026-12-10)

Contexto de dimensión: sistema nuevo, ~12 usuarios, ≤15 concurrentes, ≤15 solicitudes/día. HANA es una posibilidad, no un hecho. Se basa en las Fases 1 a 3 y en el informe de pruebas; no se aplicó ningún cambio.

## 1. Clasificación de lo encontrado

| Área | Veredicto | Motivo |
| --- | --- | --- |
| Arquitectura en capas (Controller → Srv → Repo → Ejecutor → SP) | **Correcto** | Sencilla, una sola pieza conoce el motor; sin ORM, coherente. |
| Todo acceso a datos por SP `ERP_*` | **Correcto, algo pesado** | Da el límite de seguridad y la portabilidad, pero 370 rutinas son muchas para 15 solicitudes/día. Es el costo de la decisión de portabilidad, no un error. |
| Modelo de datos (57 tablas, 63 FK, sin tablas huérfanas) | **Correcto** | Borrado lógico y auditoría casi en todas. 6 tablas sin FK son de configuración. |
| Seguridad (PBKDF2, bloqueo, CSP, antifalsificación, permisos) | **Correcto** | Verificado en pruebas. |
| Documentación y trazabilidad (D-nnn, pruebas SQL) | **Correcto, sobresaliente para el tamaño** | Más de 5 000 pruebas SQL verdes. |
| 3 triggers activos (H1) | **Mejorable** | Contradicen la regla propia «sin triggers». Decidir: pasar la regla a SP o declarar la excepción. |
| 14 rutinas sin consumidor (H2) | **Complejidad innecesaria** | Código y pruebas que nadie llama. Candidatas a retirar. |
| Rutinas largas (`SOLICITUD_EDITAR_DATOS` 350 líneas, `SOLICITUD_CREAR` 290) | **Mejorable** | Funcionan; son difíciles de mantener. Tocar solo con las pruebas en verde. |
| `PlantillaCorreo.Armar` (complejidad 66) y 6 métodos más | **Mejorable** | Se pueden dividir sin cambiar el comportamiento. |
| `[FromBody]` con JSON mal formado → 500 con traza (D1) | **Defecto** | Arreglo pequeño y general (filtro global). |
| Modal que cierra por el fondo (D2), 5 botones sin deshabilitar | **Mejorable (bajo)** | Cambio mínimo. |
| Bandeja que filtra después de calcular (3,5 s con 27 000) | **Riesgo a vigilar** | Sin problema hoy; aparece hacia el año 3. |
| Correo: «retención» sin bloqueo | **Riesgo a investigar** | Con un solo proceso no pasa; con dos instancias podría duplicar envíos. |
| `appsettings.Local.json` versionado | **Mejorable (higiene)** | Sin secretos detectados; falta `.gitignore`. |
| Integración con despachos (P-194) | **En pausa** | Necesita aprobación; no se toca. |

Resumen: ningún problema de arquitectura. Lo que sobra es pequeño (14 rutinas, 3 triggers, código largo); lo que falta es endurecer el borde HTTP (D1).

## 2. ¿Se haría igual si se reconstruyera?

Con los mismos requisitos y la misma escala, **la forma general sí; el tamaño no**.
- **Igual:** capas, SP como única vía a los datos, borrado lógico, permisos por licencia, correo asíncrono con cola, trazabilidad.
- **Distinto:** (1) menos rutinas: muchas `_LISTAR/_DETALLE/_DROPDOWN` casi iguales podrían compartir una; (2) sin código sin uso desde el inicio; (3) filtros y límites de fecha en SQL desde el primer listado; (4) un solo manejo de errores HTTP; (5) pruebas .NET para la parte pura (plantillas).
- **No reconstruir:** el costo sería alto frente a lo ya probado, y los defectos son localizables. Recomendación: **refactorizar por piezas**, no reescribir.

## 3. Costo de portar a HANA (estimación, no medida)

Qué ya está resuelto: tipos y DDL (`EQUIVALENCIAS_POSTGRESQL_HANA.md`), sin sobrecargas ni parámetros por defecto, `UPPER(x) LIKE`, ejecutor aislado.

Qué hay que traducir, contado en los scripts exportados (líneas, aproximado):

| Construcción de PostgreSQL | Apariciones | Qué implica |
| --- | --- | --- |
| `RETURN QUERY` / `RETURNS TABLE` | ~182 líneas; **213 funciones** | Reescribir cada lectura como `PROCEDURE` con salida de tabla |
| `::tipo` (conversiones) | ~557 | Cambiar a `CAST(... AS ...)` |
| `EXCEPTION` | ~258 | Pasar a `EXIT HANDLER` al inicio del SP |
| `RETURNING` | ~57 | `CURRENT_IDENTITY_VALUE()` |
| `ARRAY[]`, `unnest`, `ANY(...)` | ~65 | Reescribir con listas o tablas temporales |
| `string_agg` | ~44 | `STRING_AGG` existe en HANA, revisar el orden |
| `INTERVAL` / fechas (`to_char`, `extract`) | ~38 | Funciones de fecha de HANA |
| `LATERAL`, `regexp`, `json`, `COMMENT ON` | ~14 | Casos puntuales |
| Triggers | 3 | HANA los soporta, pero la regla del proyecto lo evita |

Estimación gruesa: las 157 rutinas de escritura y las 213 de lectura requieren traducción mecánica más repaso; los 3 triggers, los índices parciales y las plantillas con `VALUES` requieren decisión. Se necesita **una instancia HANA de pruebas** para validar (no existe ni se tocará producción). Orden de magnitud: **varias semanas de una persona** más pruebas de regresión; la mayor parte del esfuerzo es repetitiva. Reducir antes las rutinas sin uso (H2) y las duplicadas baja ese costo, otra razón para refactorizar primero.

Como solo la capa SQL y el ejecutor cambian, **.NET y la web no se reescriben**.

## 4. Conclusión para la decisión
1. No reescribir.
2. Refactorizar en este orden: (a) borde HTTP (D1) y detalles de interfaz, (b) retirar H2, decidir H1, (c) dividir `PlantillaCorreo.Armar` con prueba de instantánea, (d) filtros de fecha en bandejas, (e) cerrar el posible doble envío de correos.
3. Postergar la decisión de HANA hasta que sea un hecho; entonces hacer una prueba piloto con 5 rutinas para medir el costo real.

No medido: el costo de HANA es una estimación; no se ejecutó nada contra HANA.
