# PROXIMOS_PASOS.md · rama `Develop`

Fecha: 2026-12-18. Complementa `ESTADO_PROYECTO.md`, `CLAUDE.md` y `Docs_Cerebro/WORKING_CONTEXT.md` (alcance de F5 y receta para retomar en otra PC).

**F5d hecha (D-032) y F5e en diseño (2026-12-18):** lo siguiente es **F5e, equipos y herramientas**. El diseño completo, los formatos de papel (G-FSCA-009 y G-FSCA-010), la búsqueda con inventario HANA y las fases están en `Docs_Documentacion/DISENO_F5E_EQUIPOS_Y_HERRAMIENTAS.md`; mockups en `Docs_Documentacion/mockups_F5e/`. Mockups aprobados (2026-12-21); **parte 1 de BD hecha** (script `11_`, `SP_CAF_ITEM_EQUIPO_ALL.sql`, suite 108/108). Sigue: capas .NET, pantallas de solicitud y Vigilancia (celular), cámara y firma en pantalla.

1. **Publicar lo hecho** (lo hace el usuario o lo confirma): `git push -u origin Develop`. Hoy `Develop` solo existe en local.
2. **F5a hecha en local (2026-12-18, sin commit de push):** sede de pertenencia, modo por sede y origen del registro; falta probarla en navegador. **F5b hecha (2026-12-18):** interno visitante con búsqueda por sede; falta recorrer aprobación y portería con ese tipo. **F5c hecha (2026-12-18):** ingreso fuera de horario (D-029, script `08_`); falta recorrer aprobación y portería con ese tipo. **Antes de F5d, completar el horario de F5c (D-030):** pasos 1 a 3 hechos (script `09_`, rutinas y validación, pantalla del coordinador con importación `.ics`); falta el cierre (4: ayuda de la pantalla y revisión). Luego **F5d** (cierre forzado 23:59, sin afectar al fuera de horario). El registro diario de personal (F5g) va al final y puede descartarse (D-025).
   Plan original de F5 (ya con F5a): (la validación del recorrido ya está hecha: decisiones D-012 a D-022). Proponer el plan al usuario antes de tocar código; sugerido por pasos, cada uno con su suite en verde:
   sede de pertenencia y modo de control por sede (VES en modo 1) → visitante interno con búsqueda → registro rápido → ingreso fuera de horario (licencia de jefes; Coordinación decide igual) → control de equipos y herramientas → ayudas por zona sin rastreo → cierre forzado para todos los tipos → origen del registro.
3. **Pendientes técnicos menores:** decidir la rama de `render.yaml`; probar en navegador lo que no se recorrió (contratista, observar y rechazar, grupos, desviaciones, incidencias, reportes); probar PostgreSQL 14 a 16 y el correo real.
4. **Datos de catálogo:** el usuario actualizará zonas y demás catálogos cuando todo funcione; no limpiarlos antes.
5. Nada se publica ni se despliega sin confirmación explícita (`git push`, Render, Neon, Resend).

**F5e parte 2 hecha (2026-12-21):** quedan las pantallas de Vigilancia (conformidad al ingreso, cotejo y firma a la salida), lectura de código de barras con la cámara, firma con el dedo, vista del Coordinador y la ayuda.

**F5e parte 3 hecha (2026-12-21):** Vigilancia con conformidad, cotejo y firma. Quedan: cámara para códigos de barras, vista del Coordinador, ayuda y manejo de ítems en la verificación en grupo.

**F5e parte 4 hecha (2026-12-21):** permisos de ver/editar ítems, vista del Coordinador y firma opcional. Queda: cámara para códigos de barras, ayuda, ítems en la verificación en grupo; crear el rol del coordinador de activos y SST cuando se defina.

**F5e parte 5 hecha (2026-12-21):** repetir ítems de la última visita, búsqueda por final del código de activo, avisos de serie/IMEI y cámara. Queda: ayuda de la pantalla, ítems en la verificación en grupo, probar la cámara en un celular real.

**F5e parte 6 hecha (2026-12-21):** ayuda. Queda: ítems en la verificación en grupo, probar la cámara en un celular real, rol del coordinador de activos y SST, y la baja/RAE de activos (futuro).

**F5e parte 7 hecha (2026-12-21):** grupo. Queda: cámara en celular real, rol del coordinador de activos y SST, baja/RAE (futuro).

**F5e parte 8 hecha (2026-12-21):** grupo con ítems y salida forzada. Queda: cámara en celular real, rol del coordinador de activos y SST, baja/RAE (futuro).

**F5e parte 9 hecha (2026-12-21, D-036):** marca y modelo separados, sugerencias, lupa/cámara. Queda: probar la cámara en un teléfono real, correr todas las suites en base limpia, aplicar el script 13 en las bases reales.

**F5e parte 10 hecha (2026-12-21):** ajustes de Vigilancia (visor, firma opcional, sin casillas «trae», conformidad en bloque). Siguen: impresión de los formatos bajo demanda y guía de remisión en herramientas.

**F5e parte 11 hecha (2026-12-21, D-037):** guía de remisión o manual. Sigue: impresión de G-FSCA-009/010 (por solicitud y consolidada del día desde Reportes).

**F5e parte 12 hecha (2026-12-21, D-038):** impresión de formatos. Falta: probar con impresora/PDF real y ajustar el diseño al papel original, el botón en Vigilancia, y la foto de la guía.
**F5e parte 13 hecha (D-039):** exportar PDF. Falta: comparar con el usuario el PDF vs. la vista HTML; resolver la fuente para Render (Liberation Sans + `IFontResolver`) antes de desplegar.
