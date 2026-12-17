# P-195 · Informe final del refinamiento (2026-12-10)

Consolida las Fases 1 a 4 y las pruebas. Documentos de detalle: `FASE1_HALLAZGOS.md`, `FASE2_HALLAZGOS.md`, `FASE_PRUEBAS_INFORME.md`, `FASE4_PROPORCIONALIDAD.md`, `datos/`. **No se cambió código ni base de datos en esta etapa.**

## 1. Veredicto
El sistema es **sólido y proporcionado** para ~12 usuarios y ≤15 solicitudes/día. No hay problemas de arquitectura. Hay un defecto real del borde HTTP, un conjunto pequeño de código sobrante y algunos riesgos a vigilar. Recomendación: **no reescribir; refactorizar por piezas**.

## 2. Qué se hizo y con qué resultado
| Fase | Resultado |
| --- | --- |
| 1 Inventario | 57 tablas (sin huérfanas, 63 FK), 370 rutinas; H1: 3 triggers; H2: 14 rutinas sin consumidor |
| 2 Revisión .NET y web | Capas proporcionadas; antifalsificación en 73 de 74 POST; «secretos en git» refutado |
| Pruebas | Suites SQL verdes (salvo HITO2_LECTURA 185, preexistente); rutas por rol coherentes; aislamiento entre usuarios, bloqueo de cuenta y encabezados OK; flujo solicitud → aprobación → ingreso → salida OK |
| 3 Rendimiento | Vigilancia 17 ms; bandeja 3,6 s con 27 000 solicitudes (no depende del filtro) |
| 4 Proporcionalidad | Sin reconstrucción; HANA = varias semanas de traducción, solo en SQL |

## 3. Lista de hallazgos para decidir (ninguno aplicado)
| # | Hallazgo | Tipo | Esfuerzo | Prioridad |
| --- | --- | --- | --- | --- |
| 1 | D1: JSON mal formado → 500 con traza (filtro global de modelo/errores) | Defecto | Bajo | Alta |
| 2 | `/HistorialAlmacen` no abre a ningún rol demo (¿dato demo?) | Verificar | Bajo | Media |
| 3 | 14 rutinas sin consumidor (H2) | Sobrante | Medio | Media |
| 4 | 3 triggers vs regla «sin triggers» (H1) | Decisión | Medio | Media |
| 5 | `PlantillaCorreo.Armar` complejidad 66 + 6 métodos > 26 | Mantenibilidad | Medio | Media |
| 6 | Bandeja/«Mis solicitudes» filtran tarde y sin paginar | Riesgo futuro | Medio | Baja (año 2-3) |
| 7 | Correo: retención sin bloqueo (doble envío con 2 instancias) | Riesgo | Medio | Baja |
| 8 | Modal cierra por el fondo; 5 botones sin deshabilitar | Interfaz | Bajo | Baja |
| 9 | `appsettings.Local.json` versionado, sin `.gitignore` | Higiene (toca git) | Bajo | Baja |
| 10 | `ex.Message` hacia el usuario, `window.confirm`, exportaciones sin uso | Limpieza | Bajo | Baja |
| 11 | Rutinas de 290-350 líneas | Mantenibilidad | Alto | Solo si se tocan |

## 4. Lo que no se pudo verificar
Concurrencia real, proveedor/despacho completos en navegador, casos vencida/observada/cupos, Drive y Resend en fallo, móvil, pruebas unitarias .NET y E2E (requieren aprobar paquetes), y cualquier ejecución en HANA.

## 5. Propuesta para la etapa de refactorización
Orden: **1 → 2 → 8** (borde HTTP, un solo cambio general), luego **3 y 4** (decisión tuya sobre cada una), **5** con prueba de comparación previa, y **6 y 7** al final. Cada paso: cambio mínimo, suites SQL verdes, compilación y recorrido en navegador, un commit por paso. Nada de `push` sin tu confirmación.
