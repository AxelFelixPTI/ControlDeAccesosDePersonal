# Working context · Control de Accesos (solo personas)

Actualizado: 2026-12-17 (cierre de sesión) · rama de trabajo `Develop` (base `main`)

## 1. Dónde estamos

- **Mudanza a «solo personas»: F0 a F4 y el cierre de poda (F6) están hechos.** Compila con 0 errores; las 16 suites SQL están en verde sobre una base nueva; recorrido en navegador del flujo principal verificado (solicitud → aprobación → ingreso → salida). Detalle y qué no se probó: `ESTADO_PROYECTO.md` §3 y §5.
- **Validación del recorrido hecha con el usuario (17-12-2026):** los 10 puntos de la sección 8 de `Docs_Documentacion/RECORRIDO_PROCESO_ACCESO_PERSONAS.md` tienen respuesta. Decisiones **D-012 a D-022** en `DECISIONES_MUDANZA.md`.
- **F5c hecha (ingreso fuera de horario, D-029):** tipo propio con licencia y rol de jefe de área; las personas son trabajadores de cualquier sede. El rol `ROL_CAF_SOLICITUD_FUERA_HORARIO` se asigna desde «Usuarios y roles». Siguiente: F5d.
- **F5 en marcha.** Interno visitante: empresa = selector de las 4 empresas del grupo; el responsable muestra cargo, área, empresa y sede; en «Personas» se agrega arriba y la lista conserva la ficha del trabajador (`ERP_CAF_FN_PERSONAL_FICHA_LINEA`, columna `Detalle_Interno`). Pantalla Personal: selector de **sede principal** (antes el controlador forzaba VES al guardar, también al editar); las otras sedes se marcan al editar. Responsable de atención: solo personal de la sede visitada o «escrito a mano» (sin verificar; D-028; `07_F5B_RESPONSABLE_MANUAL.sql`; no verificado: aprobación y portería con responsable manual). **F5a hecha (2026-12-18):** `04_F5A_SEDES_MODO_ORIGEN.sql`, `SP_CAF_SEDE_CONTROL_ALL.sql`, `PRUEBAS_FASE1_SEDE_CONTROL.sql` (30/30), capa .NET `SedeControl`, pantallas en Catálogos y Personal; D-023 a D-025. Sin probar en navegador. **F5b hecha (2026-12-18):** interno visitante con búsqueda (solo personal de otra sede, muestra la sede), `05_`, `06_` (trabajadores ficticios), `SP_CAF_VISITANTE_INTERNO_ALL.sql`, D-026 y D-027; falta recorrer aprobación y portería con ese tipo. **Siguiente: F5c** (ingreso fuera de horario). **El registro rápido (F5g) va al final y puede descartarse: no hay tablas suyas todavía; si se hace, script y tablas aparte (D-025).**
- **Nada publicado:** `Develop` existe solo en local; ver sección 4 para el `push`.

## 2. Alcance de F5 (lo acordado, listo para planificar)

Orden sugerido (de base de datos hacia la web: tablas → SP → .NET → web; cada paso con su suite en verde):

1. **Sede de pertenencia del personal** y **modo de control por sede** (1 solo casos especiales, 2 registro de todos, 3 apagado). VES arranca en modo 1 (D-006, D-020). Configuración del administrador por sede.
2. **Visitante interno con búsqueda** en la base de trabajadores (los practicantes figuran allí con sede; entran como interno visitante, D-017). Hoy el formulario solo ofrece «Visitante externo» y «Contratista», aunque el tipo `INTERNO_VISITANTE` ya existe en el catálogo.
3. **Registro rápido** de ingreso y salida de personal interno (solo útil en modo 2).
4. **Ingreso fuera de horario** (D-015, D-022): licencia aparte para jefes de área; el jefe registra la solicitud como solicitante y se asume aprobada por él, pero **Coordinación decide igual** (aprobar, observar o rechazar).
5. **Control de equipos y herramientas** (D-018): formatos G-FSCA-009 (equipos) y G-FSCA-010 (guía manual) o guía de remisión; **no** se construye control de activos (G-PSCA-001).
6. **Ayudas por zona, sin rastreo** (D-014, D-021): zonas autorizadas destacadas en la tarjeta de Vigilancia; pantalla de consulta con la tabla de responsables por zona; ítem de checklist de ingreso «se informó a la persona qué zonas tiene autorizadas»; incidencia existente si se la ve fuera de su zona.
7. **Cierre forzado para todos los tipos** (D-019): salida a las 23:59 del día del ingreso, como ya hace `ERP_CAF_CONTRATISTA_CIERRE_DIA`; hoy solo contratistas.
8. **Ficha de visita G-FSCA-011** (D-013): ítem especial del checklist del visitante externo; el escaneo se adjunta en «Documentos de ingreso» (probablemente ya cubierto por el checklist existente: confirmarlo).
9. **Origen del registro** (D-005): columna «manual» por defecto, sin integraciones.

**Fuera de alcance:** permiso de salida dentro del horario laboral (D-016), verificación de zona o rastreo, integración biométrica, control de activos.

## 3. Cosas a tener presente

- **Datos de prueba que se conservan a propósito:** el catálogo de zonas aún trae zonas de mercadería («Esclusa vehicular», almacenes, «Corte Cu (planta)») y «Oficinas administrativas» está duplicada; el seed también deja ítems de checklist heredados sin tipo (`ING_PLACA`, `SAL_PROVEEDOR_DOCUMENTOS`, `SAL_DESPACHO_GUIA`, `SAL_AYUDANTE_VERIFICADO`). El usuario los usa como prueba y **actualizará los catálogos él mismo cuando todo funcione**: no limpiarlos sin que lo pida.
- `render.yaml` apunta a la rama `main-remoto-desarrollo-estable`, que no existe aquí; decidir la rama antes de desplegar. No se tocó Render, Neon ni Resend.
- No probado: PostgreSQL 14 a 16 con la línea base, correo real, despliegue, ingreso en grupo, contratista, observar/rechazar, desviaciones, incidencias y reportes en navegador.
- La hoja `Docs_Documentacion/HOJA_REUNION_VALIDACION_RECORRIDO.md` (y PDF) fue la guía de la reunión; ya está respondida y queda como histórico.
- Historia del sistema completo anterior: `HISTORIAL_SISTEMA_COMPLETO.md` (no manda).

## 4. Retomar en otra PC (receta)

1. `git fetch` y `git checkout Develop` (tras el `push`; ver abajo).
2. Requisitos: .NET 10 SDK, PostgreSQL 18 con `psql`, Node, Chrome o Edge (solo para PDF), Python 3 (solo para regenerar `tecnica.js`).
3. Clave de PostgreSQL: variable de entorno `PGPASSWORD` definida **antes** de abrir la app de Claude (Windows no se la pasa a procesos ya abiertos). Nunca en archivos del repo.
4. Base local de pruebas: `.\restaurar_bd.ps1 -Database accesos_personas_dev -Crear` (16 suites; debe terminar «Pruebas: todas en OK»). Una base ya usada se rechaza: usar otro nombre.
5. Levantar la app (desde `src/Web.ControlAccesos`), con variables de entorno: `CAF_DB_BASE_TEST=<base>`, `CAF_DB_USUARIO=postgres`, `CAF_DB_CLAVE=<la clave>`, `Correo__Modo=Simulado`; `dotnet run --no-launch-profile --urls http://localhost:5081`.
6. Usuarios demo (solo local, ver cabecera de `03_SEED_DEMO_USUARIOS.sql`): administrador, coordinador, 3 vigilantes y 3 solicitantes; la clave de cada rol está en esa cabecera.
7. PDF de un `.md`: `.\Docs_Cerebro\herramientas\md_a_pdf.ps1 -Entrada <archivo.md>`. Ayuda técnica: `python Docs_Cerebro/herramientas/generar_ayuda_tecnica.py`.
8. Para probar la portería con una solicitud creada hoy para mañana, la «Hoy» de Vigilancia solo muestra visitas de la fecha actual: crear la solicitud con fecha de hoy y hora futura, o mover la fecha en la base local de pruebas.

## 5. Commits de esta sesión (en `Develop`, sin publicar)

Cierre de poda (suite de checklist, documentos, índice) · ayuda técnica regenerada · recorrido en navegador y hallazgos · recorrido actualizado con la sección «2 bis» y PDF · hoja de reunión · respuestas de la validación (D-012 a D-022) · herramienta `md_a_pdf`.

- **F5c horario (D-030), 2026-12-18:** hechos los pasos 1 a 3 (tablas, precarga, licencia, rutinas, validación y pantalla del coordinador con importación `.ics`). Falta el cierre (paso 4). Horario y feriados precargados son de ejemplo.
- **Demo de solicitudes (2026-12-18):** `Docs_Modulos/HITO_00_01_*/00_BD/DEMO_SOLICITUDES.sql`, manual y de una sola vez; requiere 03, 06, 08, 09 y las rutinas. Asigna además el rol de fuera de horario a `solicitante2.demo` y el de horario a `coordinador.demo`.
- **F5d cierre forzado (2026-12-18, D-032):** hora por parámetro `CIERRE_FORZADO_HORA`, todos los tipos, fuera de horario al día siguiente. Script 10 + rutinas. Siguiente: F5e (equipos y herramientas).

## F5e en diseño (2026-12-18)

Equipos y herramientas: secciones separadas (G-FSCA-009 / G-FSCA-010), declaración en la solicitud y en portería, ingreso detenido hasta la conformidad, cotejo en la salida, firma con el dedo, búsqueda con caché propia + inventario HANA (solo personal interno). Detalle en `Docs_Documentacion/DISENO_F5E_EQUIPOS_Y_HERRAMIENTAS.md`. Siguiente: aprobación de mockups y luego BD (`11_`).

## F5e parte 1 de BD hecha (2026-12-21)

Script 11, `SP_CAF_ITEM_EQUIPO_ALL.sql` y la suite `PRUEBAS_FASE1_EQUIPOS_HERRAMIENTAS.sql` (108/108). Portería: el ingreso se detiene con ítems sin conformidad o sin firma; la salida exige el cotejo y la firma, y un ítem «no presentado» obliga a registrar la desviación. Siguiente: capas .NET y pantallas (D-033).

## F5e parte 2 hecha (2026-12-21)

Capas .NET + `items.js` + integración en el detalle y en el paso 2 del asistente. Ver ESTADO_PROYECTO.md. Siguiente: Vigilancia (celular), cámara, firma, Coordinador, ayuda.

## F5e parte 3 hecha (2026-12-21)

Vigilancia individual con ítems, conformidad, cotejo y firma (items.js). Pendiente: grupo, cámara, Coordinador, ayuda.

- 2026-12-21 · F5e parte 9 (D-036): `Marca`/`Modelo` separados (script 13), `ERP_CAF_ITEM_SUGERIR`, lupa siempre y cámara solo si el navegador puede (BarcodeDetector).

- 2026-12-21 · F5e parte 10: visor de PDF sin «Cerrar» repetido; firma opcional recogida tras un botón; se quitó «Trae equipos/herramientas» (lo decide la lista declarada); conformidad y cotejo en bloque por lista.

- 2026-12-21 · F5e parte 11 (D-037): guía de remisión / guía manual por persona para las herramientas (script 14).

- 2026-12-21 · F5e parte 12 (D-038): impresión de G-FSCA-009/010 por solicitud y consolidado del día de equipos (Reportes).
- 2026-12-21 · F5e parte 13 (D-039): exportar a PDF los formatos 009/010 con PDFsharp-MigraDoc 6.2.4 (MIT; la 6.5 es AGPL). Logo PNG nuevo. Fuente para Linux pendiente.

- 2026-12-21 · Formatos impresos rehechos a imagen de los Excel G-FSCA-009/010 (cabecera azul, logo `wwwroot/img/logo-grupo-trianon.webp`, columnas y proporciones del original). La CSP ahora permite `img-src data:` (firmas).
