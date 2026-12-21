# ESTADO_PROYECTO.md · Control de Accesos · Grupo Trianon (sede VES) · rama `Develop` (base `main`)

Fecha: 2026-12-17. El sistema se reduce el sistema a **«solo personas»**. El sistema completo (con proveedor, despacho y almacén) sigue intacto en el repositorio `ControlAccesos`, rama `claude/mejoras-control-accesos`; su historial de decisiones D-001…D-288b vive allí.

## 1. Alcance vigente

Visitante externo, contratista (por franja de días), visitante interno y personal interno de la sede. **Fuera:** proveedor, despacho, almacén, exclusa, cupos, transporte y el espejo `TRIANONSATELITAL_DESPACHOS_PRODD`. Se mantienen los nombres `CAF_` y el esquema `TRIANONSATELITAL_CAF_PRODD`. Sin «rol atómico»: solo se quitaron los roles y licencias de mercadería (quedan 6 roles y 15 licencias).

## 2. Hecho en la mudanza

| Fase | Resultado |
| --- | --- |
| F0 | Documentos: plan de mudanza y recorrido del proceso (`Docs_Documentacion/`). |
| F2 | Web y .NET: menú, pantallas, JS, controladores, servicios, repositorios y DTO de mercadería fuera. |
| F3 | Rutinas compartidas recortadas, 104 rutinas borradas, script de poda probado, Repo/DTO/controladores alineados. Inventario en `Docs_Documentacion/F3_INVENTARIO_PODA_BD.md`. |
| F4 | Línea base nueva: `01_ESQUEMA_BASE.sql`, `02_SEED_BASE.sql`, `03_SEED_DEMO_USUARIOS.sql` (47 tablas). |
| F5a | (2026-12-18) Script `04_F5A_SEDES_MODO_ORIGEN.sql` (+2 tablas: `CAF_Sede_Config`, `CAF_Personal_Sede_Adicional`; columna `Origen_Registro`; 49 tablas), rutinas `SP_CAF_SEDE_CONTROL_ALL.sql`, suite `PRUEBAS_FASE1_SEDE_CONTROL.sql` (30/30), capa .NET `*_SedeControl`, sección «Control del personal interno por sede» en Catálogos y «Sedes donde trabaja» en Personal. Decisiones D-023 a D-025. **Falta probar en navegador y que algo lea el modo** (F5b, F5g). |
| F5b | (2026-12-18) **Responsable de atención solo de la sede visitada o escrito a mano (D-028, script `07_`).**  Tipo «Personal interno visitante» activo: `05_F5B_VISITANTE_INTERNO.sql` (vínculo `ID_Personal` en `CAF_Persona_Externa`, flujo y checklist copiados), `06_SEED_DEMO_PERSONAL_SEDES.sql` (6 trabajadores ficticios VES/MAG), rutinas `SP_CAF_VISITANTE_INTERNO_ALL.sql`, regla en `ERP_CAF_SOLICITUD_CREAR` y `_PERSONA_AGREGAR`, suite `PRUEBAS_FASE1_VISITANTE_INTERNO.sql` (25/25), buscador en «Nueva solicitud» y en el detalle. D-026 y D-027. Probado en navegador la creación y el agregar persona; **falta** aprobar y recorrer portería con este tipo. La lista de Personal muestra la columna «Sedes» (`MAG`, `VES`, `MAG + VES`) con `ERP_CAF_PERSONAL_SEDES_RESUMEN`; suite SEDE_CONTROL 32/32 (no verificada aún en navegador). |
| F5c | (2026-12-18) **Ingreso fuera de horario (D-029).** Script `08_F5C_FUERA_HORARIO.sql` (licencia `LIC_CAF_SOLICITUD_FUERA_HORARIO`, rol `ROL_CAF_SOLICITUD_FUERA_HORARIO`, tipo 5 con paso y checklist copiados del visitante externo), rutinas `SP_CAF_FUERA_HORARIO_ALL.sql` (validar, buscar y registrar trabajadores de cualquier sede), licencia exigida en `ERP_CAF_SOLICITUD_CREAR` y en `ERP_CAF_SOLICITUD_TIPOS_OPCIONES`; web: endpoints `FueraHorarioBuscar/Registrar`, formulario igual al del interno visitante. Suite `PRUEBAS_FASE1_FUERA_HORARIO.sql` (17 casos); 17 suites en verde en base nueva (8 scripts de tablas, 51 de rutinas); build 0 errores. Navegador: con el rol el tipo aparece y se envió SOL-00050. Recorrido completo en navegador (2026-12-18): Coordinación aprobó, Vigilancia lo vio con las fichas, ingreso y salida registrados con el checklist del visitante externo. **No probado:** correo real; observar/rechazar con este tipo. |
| F5c · horario | (2026-12-18) **Pasos 1 a 3 de 4 (D-030).** Script `09_` (tablas de horario regular por sede y día y de feriados, precarga de ejemplo **a contrastar**, licencia `LIC_CAF_HORARIO_CONFIG`, rol `ROL_CAF_HORARIO_CONFIG`); rutinas `SP_CAF_HORARIO_FERIADOS_ALL.sql` (¿fuera de horario?, listar y guardar horario y feriados, importar feriado, consultar el día); `CREAR` y `EDITAR_DATOS` rechazan el tipo fuera de horario si cae en horario regular. **Pantalla «Horario y feriados»** (menú del Coordinador): editar los 7 días por sede, lista de feriados por año (agregar, editar, activar y desactivar) e importación de archivo `.ics` con vista previa y casillas (`LectorIcs`, `Srv_Horario`, `HorarioController`). En la solicitud, aviso con el horario de ese día. Suite `HORARIO_FERIADOS` 74 casos; 18 suites en verde; compila con 0 errores. Recorrido en navegador sobre base de pruebas: guardar horario, importar `.ics` de ejemplo, alta manual y aviso del formulario. **Falta** paso 4 (ayuda de la pantalla, revisión final). No probado: calendario real de Google, PostgreSQL 14 a 16, HANA. |
| Demo de solicitudes | (2026-12-18) `DEMO_SOLICITUDES.sql` (manual, no lo corre `restaurar_bd`): 15 solicitudes y 1 incidencia ficticias, marca `[DEMO]`, todos los tipos de ingreso, de 1 a 5 personas y los estados pendiente, aprobada, aprobada parcial, observada, rechazada, cancelada, vencida, con personas esperadas, dentro, salidas y no presentadas. Probado en base nueva y repetible (no duplica). |
| F5c · ajustes | (2026-12-18) D-031: el ingreso fuera de horario no tiene responsable de atención (formulario, SQL, detalle, Coordinación y correo) y cada tipo tiene su color de etiqueta (personal interno visitante azul, fuera de horario rosa). Suite `HORARIO_FERIADOS` 77 casos. |
| F5c · paso 4 | (2026-12-18) Ayuda: entrada «Horario y feriados» en `ayuda/manual.js`, nota de fuera de horario y de la hora referencial en «Nueva solicitud», ficha técnica regenerada (21 pantallas). Con esto **F5c queda cerrada**; falta contrastar el horario y los feriados precargados con el calendario oficial. |
| F5d · cierre forzado | (2026-12-18) D-032: script `10_F5D_CIERRE_FORZADO.sql` (parámetro `CIERRE_FORZADO_HORA`), `SP_CAF_CIERRE_FORZADO_ALL.sql` (cierre para todos los tipos; fuera de horario al día siguiente), tarjeta «Cierre forzado» en Horario y feriados, ayuda, suite `PRUEBAS_FASE1_CIERRE_FORZADO.sql` (28 casos). 19 suites en verde en base nueva. Pendiente: probar en un día real con el worker en marcha. |
| Docs | `Docs_BD/` regenerado desde la base limpia. |

## 3. Verificado (honestidad)

- **F5b (2026-12-18):** base nueva con `restaurar_bd.ps1`: «Pruebas: todas en OK» (16 suites); `dotnet build` 0 errores. Navegador (solicitante demo): el tipo aparece, la búsqueda de «mar» ofrece solo a las 3 de Magdalena con su sede, «salas» (VES) y «vidal» (MAG + VES) no salen, se creó SOL-00046 y se probó «Agregar persona» en su detalle. **No probado:** aprobación por Coordinación y portería con este tipo; la edición de la persona vinculada (muestra el formulario normal).

- **F5a (2026-12-18):** base nueva con `restaurar_bd.ps1`: 15 suites en verde (las 14 anteriores + SEDE_CONTROL 30/30); `dotnet build` 0 errores; `node --check` de los JS nuevos. **No probado en navegador** (pantallas de Catálogos y Personal) ni `Docs_BD/` regenerado.

- `dotnet build`: 0 errores, 0 advertencias.
- `restaurar_bd.ps1 -Crear` en PostgreSQL 18: sin errores; 13 suites en verde: HITO0 61/61, HITO1 143/143, CORREO_ALIAS 18/18, HITO2_CORREO_REENVIO 48/48, PERMISOS 45/45, ROLES 30/30, PERSONAS 409/409 (nueva), HITO2_LECTURA 215/215, HITO2_VENCIDA 94/94, HITO3 ESCRITURA 140/140 y LECTURA 100/100, HITO4 ESCRITURA 151/151 y LECTURA 115/115.
- Navegador (2026-12-17, base local `accesos_personas_dev`, correo Simulado): recorrido completo con usuarios demo: solicitante crea SOL-00042 (visitante externo, 1 persona) → coordinadora aprueba (decisión por persona) → vigilante ve «Aprobadas (todas las fechas)», valida ingreso con checklist, registra ingreso y salida. Sin errores en el log. Para poder probar la portería se movió la fecha de la visita a hoy con un `UPDATE` en la base local. No recorrido: contratista, observar/rechazar, grupos, desviaciones, incidencias, reporte.
- **No probado:** PostgreSQL 14–16 con la línea base (generada con pg_dump 18); cierre del día del contratista con datos reales; correo real; despliegue en Render/Neon.

## 4. Pendiente

- ~~Suite de checklist de administración~~ **hecha (2026-12-17):** `PRUEBAS_FASE1_CHECKLIST_ADMIN.sql` (48/48), con tipo y subtipos creados en la propia prueba; ya entra al restaurador (14 suites, todas en verde sobre una base nueva).
- `render.yaml` y el despliegue: no se tocaron. Ojo: `render.yaml` apunta a la rama `main-remoto-desarrollo-estable`, que no existe en este repositorio; decidir la rama antes de desplegar. `restaurar_bd.sh` se revisó (sin restos de mercadería) pero no se ejecutó (no hay Linux aquí).
- ~~Ayuda técnica~~ **regenerada (2026-12-17):** `tecnica.js` con 19 pantallas y 267 rutinas, sin mercadería (Python 3.15).
- ~~Numeración y documentos~~ **hecho (2026-12-17):** `CLAUDE.md` depurado, `WORKING_CONTEXT.md` nuevo (el anterior pasó a `HISTORIAL_SISTEMA_COMPLETO.md`), `INDICE_CODIGO.md` generado, `PENDIENTES_VALIDACION.md` marcado como histórico. Revisar en una limpieza del seed los ítems de checklist heredados de mercadería sin tipo (`ING_PLACA`, `SAL_PROVEEDOR_DOCUMENTOS`, `SAL_DESPACHO_GUIA`, `SAL_AYUDANTE_VERIFICADO`).
- Hoja de la reunión de validación (ya respondida, histórico): `Docs_Documentacion/HOJA_REUNION_VALIDACION_RECORRIDO.md`.
- **Validación del recorrido (2026-12-17): terminada.** Los 10 puntos de la sección 8 tienen respuesta (decisiones D-012 a D-022). Siguiente: F5; el alcance está en `Docs_Cerebro/WORKING_CONTEXT.md` §2.
- Copia limpia (sin historial) al repositorio nuevo privado: excluir `.git`, `bin/`, `obj/`, `ESCANEO*/` y todo `appsettings.Local.json`. Nada se publica sin confirmación.

## 5. Hallazgos del recorrido en navegador (2026-12-17)

- El catálogo de zonas del formulario aún ofrece zonas de mercadería («Esclusa vehicular», almacenes, «Corte Cu (planta)») y «Oficinas administrativas» está duplicada. Se conserva como dato de prueba: el usuario actualizará los catálogos cuando todo funcione.
- El nombre del usuario demo se muestra distinto según la pantalla («Sergio Solicitante» en la cabecera, «Solicitante Uno, Sergio» en el detalle): solo datos demo.
- Ítems de checklist heredados sin tipo (ver §4) no aparecen en portería: el checklist de ingreso y salida muestra solo los de personas.

## F5e · Equipos y herramientas (2026-12-18)

Solo diseño y mockups; **sin código ni SQL todavía**. Ver `Docs_Documentacion/DISENO_F5E_EQUIPOS_Y_HERRAMIENTAS.md` (reglas, búsqueda con caché propia e inventario HANA, espejo ficticio, fases) y `Docs_Documentacion/mockups_F5e/`.

## F5e · Equipos y herramientas — parte 1 de BD hecha (2026-12-21)

Hecho (D-033), sin .NET ni web todavía: script `11_F5E_EQUIPOS_HERRAMIENTAS.sql` (espejo ficticio `TRIANONSATELITAL`, `CAF_Equipo_Conocido`, `CAF_Persona_Item`, `CAF_Persona_Firma`, parámetro `EQUIPO_TIPOS_INVENTARIO`), `SP_CAF_ITEM_EQUIPO_ALL.sql` (búsqueda, declarar, actualizar, quitar, conformidad, cotejo, firma, listar), ingreso y salida de portería con bloqueo y cotejo, suite `PRUEBAS_FASE1_EQUIPOS_HERRAMIENTAS.sql` (108/108). Falta: capas .NET, pantallas (solicitud y Vigilancia en celular), lectura de código de barras y firma en pantalla, lista de equipos en Coordinación y la ayuda. Diseño en `Docs_Documentacion/DISENO_F5E_EQUIPOS_Y_HERRAMIENTAS.md`.

## F5e · parte 2: capas .NET y declaración en la solicitud (2026-12-21)

Hecho: `ISrv_ItemEquipo`/`Srv_ItemEquipo`, `IRepo_ItemEquipo`/`Repo_ItemEquipo`, `Dto_ItemEquipo`, `ItemsController` (Buscar, Listar, Declarar, Actualizar, Quitar, Conformidad, Cotejar, Firmar) y el componente web `solicitudes/items.js` (ventana «Equipos y herramientas» con dos listas, formatos G-FSCA-009 y G-FSCA-010, búsqueda de lo ya conocido). Se usa en el detalle de la solicitud (guarda en el servidor) y en el paso 2 del asistente (borrador en memoria que se guarda al enviar). Nueva rutina `ERP_CAF_EQUIPO_BUSCAR_PREVIO` (búsqueda mientras la solicitud aún no tiene personas guardadas). Suite EQUIPOS_HERRAMIENTAS: 111/111. Compila sin errores ni avisos. Probado en navegador (base local de pruebas): ventana, regla de «ya tiene movimientos», declarar, listar y buscar en el detalle. **No probado en navegador:** el borrador del asistente «Nueva solicitud» de punta a punta (solo sintaxis y sin errores de consola al cargar). Falta: pantallas de Vigilancia (conformidad, cotejo, firma), cámara para códigos de barras, firma en pantalla, vista del Coordinador y ayuda.

## F5e · parte 3: Vigilancia (2026-12-21)

Hecho: en «Validar ingreso» y «Registrar salida» de una persona (pantalla Vigilancia) aparece el bloque «Equipos y herramientas» con los dos formatos: lista declarada, agregar en la puerta, «Conforme» por ítem o «Todo conforme» al ingreso, «Lo presenta / No lo presenta» a la salida y recuadro de firma con el dedo o mouse (ITM.vigilancia, ITM.firmaPad en solicitudes/items.js). Si hay ítems declarados, la lista reemplaza al respaldo en papel. Probado en navegador (base local): conformidad, firma, ingreso, intento de salida sin cotejo (bloqueado), cotejo, firma y salida. **No cubierto:** verificación en grupo (no gestiona ítems: el servidor lo detiene con aviso), cámara para códigos de barras, vista del Coordinador, ayuda, y prueba en celular real.

## F5e · parte 4: permisos de ítems y firma opcional (2026-12-21, D-034)

Script `12_F5E_ITEMS_PERMISOS_FIRMA.sql` (licencias `LIC_CAF_ITEMS_VER` al Coordinador y `LIC_CAF_ITEMS_EDITAR` sin rol, parámetro `ITEMS_FIRMA_REQUERIDA`). Rutinas: acceso `EDITOR`, edición con la persona dentro, conformidad de Vigilancia con la persona dentro, salida detenida con ítems sin conformidad, firma opcional por parámetro, `ERP_CAF_ITEM_PERMISOS` y `ERP_CAF_ITEM_FIRMAS`. Web: botón «Equipos y herramientas» en la pantalla del Coordinador (solo lectura con firmas; edición solo con la licencia) y parámetro en Administración. Suite EQUIPOS_HERRAMIENTAS 128/128; PERMISOS y ROLES actualizadas a 19 licencias. Probado en navegador: Coordinador ve y no puede declarar. **No probado en navegador:** el rol editor (solo SQL), el parámetro en pantalla y las firmas en la vista del Coordinador.

## F5e · parte 5: ayudas para registrar rápido (2026-12-21)

Hecho: «Traer los de su última visita» (ERP_CAF_ITEM_ULTIMOS, se declaran con las mismas reglas; lo ven solicitante, Vigilancia y editor de activos), búsqueda también por el FINAL del código de activo, aviso no bloqueante de serie genérica/corta y de IMEI con dígito de control incorrecto, y lectura de código con la cámara (detector del propio navegador, sin librerías; el botón solo aparece si el navegador lo trae, hay cámara y la página es https o localhost; el lector USB escribe en el campo Buscar). Suite EQUIPOS_HERRAMIENTAS 133/133; las 20 suites en verde en base nueva. Probado en navegador: traer los de la última visita y los avisos. **No probado:** la cámara (el navegador de prueba no trae el detector) ni en celular real.

## F5e · parte 6: ayuda (2026-12-21)

Manual (yuda/manual.js) con equipos y herramientas en Nueva solicitud, Coordinación y Vigilancia (incluye permisos, firma por parámetro, atajos de registro y la limitación de la verificación en grupo); ficha técnica regenerada. Solo se verificó la sintaxis (
ode --check); no se recorrió el panel de ayuda en navegador.

## F5e · parte 7: verificación en grupo (2026-12-21)

En la verificación en grupo de Vigilancia, quien tiene equipos o herramientas declarados (no «no presentados») se muestra bloqueado y sin marcar, con aviso, y se registra individualmente (conformidad, cotejo y firma). Solo cambia el JS (igilancia.js): el servidor ya bloqueaba. Probado en navegador con una persona con ítems; el contador del paso 1 aún cuenta a esa persona como elegible.

## F5e · parte 8: equipos en la verificación en grupo y salida forzada (2026-12-21)

Hecho: (1) el modal de grupo trae el bloque de equipos y herramientas de cada persona (conformidad, cotejo, firma si está habilitada); quien queda pendiente se deja aparte, con aviso, y se registra a las demás; (2) salida forzada individual: advertencia que no impide, `ERP_CAF_PORTERIA_SALIDA_FORZAR` + `ERP_CAF_ITEM_COTEJO_OMITIR` (ítems `OMITIDO`, evento `ITEM_COTEJO_OMITIDO` en el historial). Decisión D-035. El estado `OMITIDO` entró en el script `11_F5E_` (no hace falta script nuevo).
Probado: SQL (EQUIPOS_HERRAMIENTAS 141/141; las 20 suites en verde en base nueva), compilación (0 errores) y navegador (salida forzada de punta a punta con historial; grupo de ingreso con una persona pendiente aparte). **No probado en navegador:** cotejo y firma dentro del modal de grupo (reutiliza el mismo componente del modal individual) y la salida en grupo. Pendiente menor: el contador del paso 1 del grupo cuenta a quien tiene ítems.

Ajuste (2026-12-21): el paso 1 de la verificación en grupo muestra «N con ítems pendientes» junto a cada acción. Probado en navegador.

## F5e · parte 9: marca/modelo separados, sugerencias, lupa y cámara (2026-12-21)

D-036. Script `13_F5E_MARCA_MODELO.sql` (último = 13; el siguiente es `14_`). SP: `DECLARAR`/`ACTUALIZAR`/`CONOCIDO_REGISTRAR` con `HV_Marca` y `HV_Modelo`; `Marca` y `Modelo` en `LISTAR`, `ULTIMOS` y `BUSCAR*`; nueva `ERP_CAF_ITEM_SUGERIR`. .NET: `Sugerir` en `ItemsController`. Web: formulario con lupa, cámara solo donde se puede usar, sugerencias (datalist) y propietario reetiquetado. Verificado: suite EQUIPOS_HERRAMIENTAS 152/152 en base limpia, `dotnet build` 0 errores, navegador (lupa sin cámara en PC, sugerencias, guardado de «NOTEPAD ACME NP-7»). **No verificado:** cámara en un teléfono real; las demás suites tras este cambio (solo se corrió la de equipos); PG 14–16 y HANA.

## F5e · parte 11: guía de remisión o manual (2026-12-21)

D-037, script `14_` (último = 14; el siguiente es `15_`). Suite EQUIPOS_HERRAMIENTAS 160/160 en base limpia; probado en navegador (Vigilancia). No probado: la guía en Nueva solicitud, Detalle y Coordinación (mismo componente, no recorridas), ni las demás suites tras este cambio.

## F5e · parte 12: impresión de formatos (2026-12-21)

D-038. `ERP_CAF_ITEM_FORMATO`, `ItemsController.Formato`, `Views/Items/Formato.cshtml`. Suite EQUIPOS_HERRAMIENTAS 163/163 en base limpia; vista revisada en el navegador (equipos y herramientas por solicitud). **No verificado:** impresión real o PDF, parecido exacto con el papel original (partí de las columnas del diseño y de la captura; no tuve el PDF), el consolidado del día desde Reportes en pantalla (solo la consulta SQL con el coordinador demo), firmas en el formato.
**F5e parte 13 (D-039):** botón «Exportar PDF» de los formatos (PDFsharp-MigraDoc 6.2.4). Probado en Windows con solicitud de prueba (009 con firmas, 010 con guía). Sin probar: Linux/Render (falta fuente), impresora real, modo consolidado del día en PDF desde pantalla.
**F5e parte 14 (D-040):** formatos del día para Vigilancia (rutina `ERP_CAF_ITEM_FORMATO` V1.1) y botones de impresión en su ventana por persona. Probado: vigilante demo obtiene el consolidado (SQL + HTTP + pantalla). Suites no repetidas tras este cambio.
**Reporte de accesos (D-041):** botón «Exportar» (xlsx, pdf, csv). El xlsx se abrió con Excel real por COM (12 filas, fecha correcta); el PDF se revisó a ojo. Sin probar: LibreOffice/Google Sheets, PDF en Linux (fuente).
