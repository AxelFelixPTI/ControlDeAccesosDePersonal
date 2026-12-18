# F5e · Equipos y herramientas — diseño y contexto para retomar

Fecha: 2026-12-18. Estado: **diseño acordado en lo general, mockups hechos, pendiente el visto bueno del usuario sobre los mockups. No hay código ni SQL de F5e todavía.**
Mockups (HTML con el `site.css` real, se abren con doble clic): `Docs_Documentacion/mockups_F5e/MOCKUP_SOLICITANTE_EQUIPOS_HERRAMIENTAS.html` y `MOCKUP_VIGILANCIA_CELULAR.html`. Son maquetas: nada funciona, los datos son inventados y los textos son propuesta.

## 1. Qué pidió el usuario

Dos momentos para declarar lo que se trae:
1. **En la solicitud** (paso 2 «Personas»): apartado **opcional**, asociado a las personas ya declaradas. Lo ven Coordinación y Vigilancia para contrastar.
2. **En portería (Vigilancia)**: casi siempre se llega a saber lo que traen recién en la puerta, así que Vigilancia también declara ahí.

**Equipos y herramientas son dos secciones SEPARADAS**, cada una con los campos de su formato en papel:
- **Equipos — G-FSCA-009** «Control de ingreso y salida de equipos» (V1 01/07/26): N°, ingreso (fecha, hora), nombre del equipo, marca/modelo, N° de serie, nombre del responsable, empresa, firma ingreso, salida (fecha, hora), firma salida.
- **Herramientas y materiales — G-FSCA-010** «Guía manual de ingreso y salida» (V2 07/08/26): cabecera fecha, empresa, tipo de movimiento (ingreso/salida), motivo; filas N°, descripción, cantidad, N° serie, observación; solicitante (nombres, DNI/CE, cargo, firma); comentarios.
- **Guía de remisión**: Vigilancia la verifica físicamente y la sube como «documento de ingreso» (ya existe: `CAF_Documento_Ingreso`, `CAF_Documento_Ingreso_Persona`). No se modela como equipo.

## 2. Reglas de negocio acordadas

- Vigilancia registra el equipo al **ingreso**; el **ingreso queda detenido hasta que Vigilancia esté conforme con todos los ítems declarados** (botón «Registrar ingreso» deshabilitado hasta dar conformidad).
- En la **salida** se coteja ítem por ítem. Si hay diferencia: se detiene el elemento y el Coordinador decide (liberar / regularizar / retener); reutiliza el bloque de «Desviación» que ya existe (coordinador consultado + tratamiento; hay resultado `SALE_RETIENE_ELEMENTO`).
- Dispositivo: **celular**. Despliegue final bajo **https** (la cámara funciona). **Firma con el dedo** en pantalla, al ingreso y a la salida.
- Ya existen en portería las casillas «Trae equipos» / «Trae herramientas o materiales» (condiciones `TRAE_EQUIPOS` / `TRAE_HERRAMIENTAS` en `SP_CAF_PORTERIA_ALL.sql`): esas casillas abrirán las dos secciones.

## 3. Búsqueda y autocompletado (idea del usuario, aprobada)

- **Tabla propia «catálogo de equipos conocidos»** (caché) en `TRIANONSATELITAL_CAF_PRODD`, alimentada cada vez que se guarda una declaración. Sirve a todos los tipos de solicitud.
- Orden de búsqueda: 1) tabla propia; 2) **inventario del Grupo solo para personal interno** (interno visitante, fuera de horario). Lo que viene del inventario se copia a la tabla propia en su primer uso (guardar origen, ID del inventario, fecha de última verificación; revalidar estado al usarlo).
- La declaración **copia una instantánea** de los datos; el catálogo es solo sugerencia. Sin DNI ni nombres en el catálogo. Filas sin serie útil: clave por código de activo o descripción.
- Búsqueda por **prefijo y por los últimos caracteres** de la serie (cuando el código no se lee).
- **Lector de barras:** cámara con librería JS (p. ej. ZXing, copiada localmente; aceptar Code128/Code39/QR/DataMatrix, ignorar EAN/UPC) y lector USB que funciona como teclado. Pendiente de confirmar: tamaño real del código de barras de los equipos (el usuario dijo que los equipos suelen traerlo). **OCR queda fuera** salvo que se pida.

## 4. Inventario en SAP HANA (solo lectura; nunca crear objetos en HANA)

Esquema HANA `TRIANONSATELITAL`. Tablas: `Inventario_Equipo` (963 filas), `Inventario_Equipo_Asignado` (2 160; tiene DNI: **no copiar**), `Inventario_Tipo_Adquisicion` (2), `Inventario_Tipo_Equipo` (33), `Inventario_Tipo_Marca` (30), `Inventario_Tipo_Modelo` (5), `Inventario_Tipo_Ubicacion` (28), `Inventario_Venta_Equipo`.
`Inventario_Equipo`: EquipoID, Codigo_Tipo_Equipo, Serie_Activo (= prefijo de categoría tipo `LP006`, NO es la serie del aparato), Correlativo_Activo, Codigo_Activo (`LP006-022`), Codigo_Marca, Modelo, MAC, Serie, IP_Red, Numero, Codigo_Empresa_Adquiriente, Codigo_Tipo_Adquisicion (P/L), Numero_Guia, Codigo_Estado (`IV_E_O`, `IV_E_I`…), IMEI, Fecha_Compra, Asignado, Eliminado, auditoría. La serie real viene sucia (`S/N`, `-`, vacío).
Consulta de exportación sugerida: une Tipo_Equipo, Marca y Tipo_Adquisicion con `WHERE Eliminado='NO'`.
**Falta que el usuario pegue** los resultados de: catálogos Tipo_Equipo, Tipo_Adquisicion, Marca; catálogos de Estado y Empresa; calidad de la serie. Sirven para afinar los datos ficticios.

## 5. Espejo con datos ficticios en PostgreSQL (propuesto)

Un tercer esquema `TRIANONSATELITAL` (mismo nombre que en HANA para que el SP de búsqueda sea portable) con `Inventario_Equipo`, `Inventario_Tipo_Equipo`, `Inventario_Tipo_Marca`, `Inventario_Tipo_Adquisicion` y unas 50 filas inventadas que imiten la suciedad real (series basura, IMEI, códigos `LP006-022`). No se copian Asignado ni Ubicacion. **CLAUDE.md solo nombra dos esquemas: el usuario dijo «Sí» al plan, pero conviene reconfirmar el tercer esquema al implementar.**

## 6. Mockups: qué muestran

- **Solicitante, paso 2:** sección «Equipos que traerán (G-FSCA-009)» (persona, buscar equipo, nombre, marca/modelo, serie) y sección «Herramientas y materiales (G-FSCA-010)» (persona, descripción con sugerencias, cantidad, serie opcional, observación). Ambas opcionales, bajo «Personas de la visita».
- **Vigilancia (celular), 4 pantallas:** lista con etiqueta «Equipos 1 · Herramientas 0»; Validar ingreso con ítems por conformidad + firma; Agregar equipo (escanear / buscar / manual); Registrar salida con cotejo, desviación y firma.
- Pendiente opcional: mockup de la vista del Coordinador (declarado vs. real, diferencias).

## 7. Fases previstas (tras aprobar los mockups)

1. **BD:** espejo ficticio, catálogo propio (caché), ítems declarados por persona (estado de ingreso/salida, conformidad, firma), SP de búsqueda y de alta/baja/conformidad, pruebas SQL, script `11_*.sql` + `SP_*.sql` (con `SET search_path` al inicio).
2. **UI declaración en la solicitud + portería (celular)** con bloqueo del ingreso.
3. **Salida:** cotejo, diferencias, decisión del Coordinador.
4. **Cámara (código de barras) y firma en pantalla.**
Cada fase con su suite en verde, documentos actualizados y commit local.

## 8. Otras decisiones abiertas (no de F5e)

- Margen de tolerancia para la hora referencial del horario regular: el usuario no ha decidido.
- Verificar los feriados precargados 2026–2030 contra el calendario oficial.
- F5f (ayudas por zona) y F5g (registro rápido, posiblemente descartado).
- Regenerar `Docs_BD/` al final.
- Revalidar PostgreSQL 14–16, correo real y despliegue (Render/Neon/Resend) nunca verificados.

## 9. Para retomar en otra PC

`git pull` de `Develop`; leer `ESTADO_PROYECTO.md`, `PROXIMOS_PASOS.md` y este documento. Base propia del usuario: `accesos_piloto_v14` (scripts hasta el 10 aplicados). Nada de F5e se ha aplicado a ninguna base. Recordatorios: no hacer `git push` sin confirmación; con cada cambio decir qué hacer para verlo en la BD (scripts `NN_`, rutinas con `-SoloRutinas`, recompilar o F5, Ctrl+F5).
