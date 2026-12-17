# P-195 · Informe de pruebas (2026-12-10)

Entorno: base local `accesos_prueba_f3` (datos demo), web en `localhost:5082`, correo Simulado, archivos en BaseDatos. Nada contra servicios reales.

## 1. Estrategia por tipo de prueba

| Tipo | Estado | Cómo |
| --- | --- | --- |
| Unitarias SQL (suites `PRUEBAS_FASE1_*`) | Hecho | Ver D-289: todas verdes salvo HITO2_LECTURA 216/217 (test 185, preexistente) |
| Integración HTTP (rutas, permisos, antifalsificación) | Hecho hoy | curl contra la web real |
| Funcional manual en navegador (flujo completo) | Hecho (un camino) | Contratista: aprobar → ingreso → salida |
| Seguridad básica | Hecho hoy | Ver §3 |
| Unitarias .NET (p. ej. `PlantillaCorreo`) | Pendiente | Requiere proyecto de pruebas = instalar paquetes (pide aprobación) |
| E2E automatizado (Playwright) | Pendiente | Solo si se aprueba |
| Rendimiento (~27 000 solicitudes), resiliencia (Drive/Resend caídos), respaldo/restauración, móvil | Pendiente | Fase 3 |

## 2. Matriz de rutas por rol (14 rutas GET)

Sin sesión: 0 abren. Resultado coherente con los permisos del menú:
- admin: Cupos, Usuarios, Catálogos, Personal.
- coordinador: Coordinación, Desviaciones, Incidencias, Reportes, Vigilancia, Proveedores, Documentos de ingreso.
- vigilante: Incidencias, Vigilancia, Documentos de ingreso.
- solicitante: Solicitudes, Nueva.
- almacén: Proveedores.
- `/HistorialAlmacen` no abre para ningún rol demo (ninguno tiene `PROVEEDOR_HIST_ALMACEN`; falta confirmar que es solo dato demo).
- Todo bloqueo redirige a `/Cuenta/SinAcceso`.

## 3. Seguridad

| Prueba | Resultado |
| --- | --- |
| POST sin token antifalsificación | 400 con admin (OK). Con solicitante da 403: se rechaza igual |
| POST sin permiso con token | 403 (OK) |
| Leer/cancelar solicitud ajena | Rechazado, estado intacto (OK) |
| Adjuntos de solicitud ajena | Lista vacía (OK) |
| Bloqueo tras 6 intentos fallidos | La clave correcta queda bloqueada (OK) |
| Encabezados XFO y CSP | Presentes (OK) |
| id negativo / no numérico | Sin 500 (OK) |

### Defectos encontrados
- **D1 (medio):** `Solicitudes/Cancelar` y `Catalogos/Guardar` con cuerpo JSON mal formado o vacío devuelven **500** con la traza completa (`NullReferenceException`, ruta de archivos). Debe dar 400 genérico. Probable en todos los `[FromBody]`. Además se ve que en este entorno se muestran trazas (revisar que en producción no sea así).
- **D2 (bajo):** el modal de catálogos se cierra al hacer mousedown en el fondo y pierde lo escrito (confirmado).
- **D3:** el doble clic en «Guardar» de Catálogos **no** duplicó el registro (1 fila). Los 5 botones sin deshabilitar quedan como riesgo bajo.

## 4. Funcional en navegador
Solicitud SOL-00106 (contratista, 2 días): el coordinador la aprobó, se encolaron avisos a Vigilancia y solicitante; Vigilancia la vio «Por ingresar»; el checklist bloquea con identidad sin marcar («solo corresponde denegar»); ingreso y salida registrados. Observación: ingreso y salida el mismo minuto se aceptan sin aviso (prueba, no defecto).

## 5. Complejidad de código (CA1502, copia aparte)
Solo 7 métodos superan 26: `PlantillaCorreo.Armar` **66**, `Consola/Program.Main` 63, `CatalogosController.Guardar` 36, `ChecklistPorteriaController.Guardar` 33, `UsuariosController.Guardar` 33, `ProveedoresController.Datos` 31, `ProcesadorCorreos.ArmarAsync` 27. Confirma lo recordado: `Armar` mezcla datos, HTML y texto plano; separar en tres métodos baja la complejidad sin cambiar el resultado. Candidato para la refactorización (con prueba de instantánea previa).

## 6. No probado
Roles proveedor/despacho completos, vencida/observada/cupos en navegador, Drive real, móvil, carga, y la matriz por rol sobre POST de todos los controladores.

## 7. Fase 3 · Rendimiento con ~27 000 solicitudes (2026-12-10)

Base `perf_f3` (copia de la de pruebas, ya eliminada) con 27 035 solicitudes y 27 060 personas sintéticas (copias de una real). Una sola sesión, sin concurrencia, PostgreSQL local.

| Rutina | Filas | Tiempo |
| --- | --- | --- |
| `SOLICITUD_BANDEJA_LISTAR` (todas) | 27 035 | 3,6 s |
| `SOLICITUD_BANDEJA_LISTAR` (por decidir) | 44 | 3,5 s |
| `SOLICITUD_BANDEJA_LISTAR` (filtro empresa) | 3 | 3,6 s |
| `SOLICITUD_MIS_LISTAR` (sin filtros) | 27 012 | 6,7 s |
| `SOLICITUD_VIGILANCIA_LISTAR` (hoy) | 5 | 17 ms |
| Reportes (datos sintéticos sin movimientos) | 0 | <1 ms |

Lectura:
- El tiempo de la bandeja **no depende del filtro**: calcula todo y filtra después (cuesta lo mismo devolviendo 3 filas). `MIS_LISTAR` devuelve todo sin paginar en SQL.
- Vigilancia, que filtra por día, es rápida: es la pantalla crítica y está bien.
- Al ritmo previsto (≤15 solicitudes/día ≈ 5 500 al año) el costo sería ~0,7 s en la bandeja tras un año y ~3,5 s tras cinco. **Proporcionado hoy, a vigilar** en el año 2 o 3.
- Mitigación barata (a decidir en la refactorización): filtrar por fechas/estado antes de calcular, o limitar por defecto a los últimos N meses.
- No medido: concurrencia (15 usuarios), `EXPLAIN` interno de las funciones, reportes con movimientos, datos reales (las filas clonadas comparten empresa y fechas de ingreso).
