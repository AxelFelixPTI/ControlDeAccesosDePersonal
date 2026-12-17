# Plan de mudanza: del sistema actual al sistema de control de acceso de personas

**Cómo pasar de lo que ya está construido a un sistema más acotado, simple y entendible**

> **Estado: APROBADO en sus decisiones de base (ver sección 8).** Aún no se ha tocado ningún archivo del sistema. El plan sale de revisar el repositorio, los procedimientos y la base de datos tal como están hoy, y se apoya en el documento «Recorrido de una persona que ingresa a Trianon». Lo que dependa de la reunión con Vigilancia está marcado.

---

## 1. Objetivo y principios

**Objetivo:** partir del sistema actual (que ya resuelve la mayor parte del funcionamiento base) y obtener uno **solo de personas**, con el visitante interno incluido, control de equipos y herramientas como módulo propio, roles más finos y un esquema reducido que se pueda entender.

**Principios**
1. **El sistema actual no se modifica.** La rama `claude/mejoras-control-accesos` queda como está, como referencia y respaldo. La poda se hace en la rama **`mudanza`** y su resultado se copia limpio al repositorio nuevo.
2. **Primero el proceso, después el código.** No se agrega nada nuevo hasta que el recorrido esté validado con Vigilancia. Sí se puede podar antes, porque lo que se quita ya se sabe que sobra.
3. **Quitar de arriba hacia abajo:** pantallas, luego código .NET, luego procedimientos, luego tablas. Así el sistema compila y funciona después de cada paso.
4. **Cada paso termina en verde:** compila y pasan las pruebas de la base de datos. Si algo se rompe, se sabe en qué paso fue.
5. **Compatible con HANA desde el primer día.** Todo lo nuevo sigue las reglas de siempre (sin sobrecargas, sin triggers nuevos, sin SQL exclusivo de PostgreSQL sin dejar nota).
6. **Nada se hace sobre bases reales ni se sube a Render o Neon sin tu confirmación.**

---

## 2. Decisiones ya tomadas

| Decisión | Detalle |
|---|---|
| Alcance | **Solo personas.** Sale todo lo de mercadería. |
| Sede | Solo VES por ahora; sumar otra debe ser **configuración**. |
| Tipos de ingreso | Visitante externo, contratista y **visitante interno** (se habilita). Personal interno de la sede, sin solicitud. |
| Personal interno | **Tres modos por sede:** solo casos especiales (inicial), registro de todos, apagado. |
| Integraciones | **Ninguna** con sistemas biométricos. Se deja previsto un origen del registro (hoy «manual») para el futuro, sin programarlo. |
| Equipos y herramientas | Pasan a ser un **módulo propio** (G-FSCA-009, G-FSCA-010 y guía de remisión). |
| Repositorio | **Nuevo repositorio con copia limpia (sin historial).** El trabajo se hace en la rama `mudanza` de este proyecto y el resultado se copia al nuevo. |
| Base de datos | **Línea base nueva** (esquema único reducido, numeración de scripts desde cero). |
| Nombres | Se **mantienen** `CAF_` y `TRIANONSATELITAL_CAF_PRODD`. |
| Decisiones | Se **reinicia** la numeración, con un índice de las antiguas que siguen vigentes. |
| Datos de demostración | Se **rehacen** con los casos nuevos. |
| Permisos y roles | **Sin permisos más finos y sin «rol atómico»** por ahora: solo se quitan los roles y licencias que dejan de servir. |
| Validación del proceso | Con **Vigilancia y la Coordinadora**. |

---

## 3. Punto de partida: qué hay hoy

| Elemento | Cantidad actual |
|---|---|
| Tablas | 68 (en 3 esquemas) |
| Rutinas de base de datos (`ERP_*`) | 371, de las cuales unas **106** son de mercadería, almacén, cupos o transporte, según su nombre |
| Archivos de procedimientos (`SP_*.sql`) | 56 |
| Scripts de estructura y datos (`NN_*.sql`) | 75 |
| Controladores web | 22 (tres son íntegramente de mercadería) |
| Carpetas de JavaScript por pantalla | 14 |
| Procesos en segundo plano | Correo, cierre de proveedores, traslado a Drive, vencimiento |
| Decisiones registradas | Más de 320 |

---

## 4. Qué se queda, qué se quita, qué se transforma y qué se agrega

### 4.1 Tablas

**Se queda (47 tablas):**

| Grupo | Tablas |
|---|---|
| Gobierno (8) | Empresa del grupo, Sede, Área, Cargo, Tipo de documento, Licencia, Personal, Usuario |
| Seguridad (7) | Rol, Rol–Licencia, Usuario–Rol, Usuario–Sesión, Usuario externo, Personal extensión (anexo), Alias de correo |
| Catálogos y reglas (10) | Tipo de acceso, Subtipo, Paso de aprobación, Ítem de checklist, Tipo–Ítem, Zona, Motivo de visita, Tipo de incidencia, Tratamiento de desviación, Regla de tipo de documento |
| Solicitud y aprobación (10) | Solicitud, Persona, Persona externa, Decisión, Versión, Día, Zona, Copia de correo, Adjunto, Evento |
| Portería (6) | Registro de acceso, Registro de checklist, Respaldo, Respaldo–Persona, Documento de ingreso, Documento de ingreso–Persona |
| Desviaciones e incidencias (3) | Desviación, Incidencia, Incidencia–Persona |
| Correo y parámetros (3) | Correo pendiente, Correo adjunto, Parámetro |

**Se quita (21 tablas):**

| Grupo | Tablas |
|---|---|
| Proveedores y almacén (8) | Solicitud–Empresa, Solicitud–Transportista, Empresa de transporte, Usuario–Empresa de almacén, Motivo sin atención, Solicitud–Atención, Solicitud–Operación, Solicitud–Operación–Evento |
| Exclusa e ingreso vehicular (2) | Exclusa, Solicitud–Ingreso vehicular |
| Despachos (4) | Solicitud–Despacho, Despacho–Config empresa, Despacho–Correlativo manual, Despacho–Empresa equivalencia |
| Espejo del sistema de despachos (7 + 3 vistas) | Todo el esquema `TRIANONSATELITAL_DESPACHOS_PRODD` |

**Se transforma (dentro de las 47):**

| Tabla | Cambio |
|---|---|
| **Solicitud** (47 columnas) | Se **recorta** a lo de personas: salen OC, OF, OV, transporte, placa de proveedor, empresas receptoras, contacto de entrega. Queda sin el 40 % de sus columnas. |
| **Registro de acceso** | Hoy cuelga de una solicitud y de una persona de la solicitud. Debe poder existir **sin solicitud** (personal interno de la sede). Es el cambio estructural más delicado. |
| **Respaldo** y **Documento de ingreso** | Se unifican en el módulo de **control de equipos y herramientas** (ver 4.3). |
| **Subtipo** | Salen *transportista* y *ayudante de descarga* (eran de mercadería). El «rol más atómico» queda descartado por ahora. |
| **Catálogo de sede** | Pierde las marcas «proveedor» y «despacho»; gana el **modo de control del personal interno** y los controles que aplican a esa sede. |
| **Tipo de acceso** | Salen *Proveedor* y *Despacho*; se habilita *Interno visitante* y se define el *personal interno de la sede*. |

### 4.2 Rutinas, código y pantallas

| Capa | Se quita completo | Se recorta |
|---|---|---|
| **Procedimientos** | Proveedor (calendario, dashboard, grupo, ingreso vehicular, historial), despacho (atención, items, lista), atención y cupos, empresas y transporte de la solicitud, franja de contratista de proveedor | Crear, detalle y lista de solicitud, portería, parámetros, correo y plantillas, reporte |
| **Controladores** | Proveedores, Almacén por empresa, Historial de almacén | Solicitudes, Vigilancia, Coordinación, Parámetros, Catálogos, Reportes |
| **Pantallas y JS** | Carpetas `proveedores` y `almacen`; Entregas, Cupos, Historial de Almacén | `solicitudes`, `vigilancia`, `coordinacion`, `catalogos` |
| **Procesos de fondo** | Cierre de proveedores y su liberación de exclusa | Se mantienen correo, Drive y vencimiento |
| **Roles y licencias** | Los de proveedores, despachos, almacén y cupos (unos 14 roles y 15 licencias) | Los demás se quedan como están |
| **Parámetros** | Los de atención, cupos, exclusa, proveedor y despacho | Los de correo, documentos de ingreso, incidencias y vencimiento se quedan |

### 4.3 Qué se agrega (a validar con Vigilancia)

| Novedad | Idea de diseño |
|---|---|
| **Sede de pertenencia del personal** | Cada trabajador queda ligado a una o más sedes. Si pertenece a las dos, no necesita solicitud. |
| **Modo de control por sede** | Un valor por sede (modo 1, 2 o 3) editable desde el panel de administración, más los controles que aplican a cada sede. |
| **Visitante interno** | Formulario con **búsqueda de trabajadores** para autocompletar y verificación de sede. |
| **Registro rápido de personal interno** | Pantalla ágil para Vigilancia, activa solo en el modo 2. |
| **Ingreso fuera de horario** | Autorización previa del jefe inmediato, visible para Vigilancia. |
| **Control de equipos y herramientas** | Declaración al ingreso (formatos G-FSCA-009 y G-FSCA-010 o guía de remisión), comparación al salir y tratamiento de diferencias (liberar, regularizar, retener). |
| **Origen del registro** | Una columna que hoy vale siempre «manual» y deja abierta una integración futura. |

---

## 5. Estrategia

### 5.1 Dos repositorios y un marcador

| Dónde | Qué se hace |
|---|---|
| **Rama `claude/mejoras-control-accesos`** | Queda **intacta**, con el sistema completo. |
| **Rama `mudanza`** (este repositorio) | Se parte de ese mismo estado; aquí se poda y se reorienta, con commits en cada paso. |
| **Repositorio nuevo** | Recibe una **copia limpia** (sin historial) del resultado de `mudanza`, dejando fuera `.git`, `bin/`, `obj/`, las carpetas de escaneo y cualquier `appsettings.Local.json`. |

### 5.2 Un punto de partida limpio para la base de datos

Esta es la decisión más importante del plan. Hay dos caminos:

| Camino | Cómo funciona | Ventaja | Inconveniente |
|---|---|---|---|
| **A · Seguir con scripts de borrado** | Agregar scripts 76, 77… que eliminan las tablas y columnas. | Fácil de seguir. | Conserva los 75 scripts con tablas que ya no existen: confuso y largo. |
| **B · Línea base nueva** *(recomendada)* | Después de podar, **generar un script de estructura único** con el esquema reducido y empezar la numeración desde cero. | Esquema limpio y entendible; restaurar una base es más rápido. | Se pierde el historial de scripts en el repositorio nuevo (queda en el antiguo). |

Con B, el repositorio nuevo no arrastra 75 scripts de migración de un sistema que ya no existe, y se alinea con el objetivo de «reducir el esquema y hacerlo más simple».

### 5.3 Orden de la poda

Se quita siempre **de lo más cercano al usuario hacia lo más profundo**:

```
 1. Menú, pantallas y JavaScript   ─►  el sistema sigue compilando
 2. Controladores y vistas
 3. Servicios, repositorios y DTOs  (.NET)
 4. Registro de dependencias y procesos de fondo
 5. Procedimientos almacenados
 6. Tablas, vistas y scripts de datos
 7. Datos de demostración, pruebas y documentación
```

Así nunca queda código llamando a algo que ya no existe.

---

## 6. Fases

| Fase | Qué se hace | Cómo se sabe que terminó |
|---|---|---|
| **F0 · Preparar** | Rama `mudanza` creada (hecho), base de pruebas nueva desde cero con el sistema actual, `CLAUDE.md` adaptado al nuevo alcance. | La rama compila y pasan las suites tal cual están hoy. |
| **F1 · Proceso aprobado** | Reunión con Vigilancia y con el Coordinador; ajustar el recorrido; resolver las dudas de la sección 8 del recorrido. | Recorrido validado y firmado por quien opera la puerta. |
| **F2 · Poda de la capa web y .NET** | Pasos 1 a 4 del orden. | Compila sin errores y las pantallas que quedan abren. |
| **F3 · Poda de la base de datos** | Pasos 5 y 6: procedimientos, tablas, scripts, parámetros, roles y licencias. | Base nueva desde cero, con el esquema reducido, y suites verdes. |
| **F4 · Línea base nueva** | Generar los scripts de estructura únicos y renumerar. Probar la restauración de una base vacía. | `restaurar_bd` arma la base completa desde cero sin error. |
| **F5 · Reorientación** | Agregar lo de la sección 4.3, un bloque a la vez: sede de pertenencia y modo por sede, visitante interno, registro del personal interno sin solicitud, control de equipos, fuera de horario. | Cada bloque con sus pruebas SQL y recorrido en navegador. |
| **F6 · Documentación y cierre** | Documentación del sistema reducido, manual de ayuda, decisiones, PDF para tu jefe y tu área. | Documentación coherente con el sistema. |

**Tamaño relativo** (no son horas): F0 pequeña · F1 depende de la agenda de Vigilancia · F2 mediana · F3 grande · F4 pequeña · F5 grande (es donde está lo nuevo) · F6 mediana.

### Qué puede ir en paralelo
- **F1** puede avanzar mientras se hacen **F0, F2 y F3**, porque la poda no depende del proceso nuevo.
- **F5** no debe empezar hasta cerrar F1.

---

## 7. Riesgos y cómo se cubren

| Riesgo | Cómo se cubre |
|---|---|
| **Quitar algo que otra parte usa** (por ejemplo, un procedimiento compartido que menciona despachos) | Poda de arriba hacia abajo, compilar y probar tras cada paso; las suites de base de datos detectan lo roto. |
| **El Registro de acceso depende de la solicitud** | Es el cambio estructural principal de F5; se diseña antes de tocar el código y se prueba con su propia suite. |
| **Perder datos de prueba o demostración útiles** | Los datos demo de personas se conservan y se ajustan; los de mercadería se descartan. |
| **El procedimiento cambia después** (versiones, códigos de formularios) | Los ítems de checklist y los formatos son configurables, no fijos en el código. |
| **Sumar una sede nueva exige cambios** | Todo lo que depende de la sede (modo, controles, zonas) es dato configurable. |
| **Arrastrar errores del sistema actual** | Antes de podar, revisar pendientes conocidos (por ejemplo, textos con mala codificación) para no copiarlos. |

**Reglas que siguen vigentes**
- Nada de `push` a ramas que se despliegan, ni cambios en Render, Neon o Resend, sin tu confirmación.
- Nada de contraseñas, claves ni cadenas de conexión en el repositorio.
- Los borrados masivos se hacen solo sobre bases de prueba locales.
- No se instalan ni actualizan paquetes sin avisarte.

---

## 8. Decisiones tomadas

| # | Pregunta | Decisión |
|---|---|---|
| 1 | ¿Copia limpia o con historial? | **Copia limpia**, con una nota en el README que apunte al repositorio actual. |
| 2 | ¿Línea base nueva de la base de datos? | **Sí.** Esquema único reducido y numeración desde cero (fase F4). |
| 3 | ¿Mantener `CAF_` y `TRIANONSATELITAL_CAF_PRODD`? | **Sí**, para no rehacer nada. |
| 4 | ¿Reiniciar la numeración de decisiones? | **Sí**, con un índice de las decisiones antiguas que siguen vigentes. |
| 5 | ¿Rehacer los datos de demostración? | **Sí**, con los casos nuevos (interno visitante, fuera de horario, equipos y herramientas). |
| 6 | ¿Con quién se valida el proceso? | **Con Vigilancia y con la Coordinadora.** |
| 7 | ¿Rol más atómico y permisos más finos? | **Descartados por ahora.** |

---

## 9. Lo que NO incluye este plan

- No decide aún el diseño detallado de cada novedad de la sección 4.3: eso se hace bloque por bloque en F5, con tu revisión.
- No contempla la integración con sistemas biométricos ni con otras sedes.
- No contempla pasar el sistema a SAP HANA; se mantiene la compatibilidad, como siempre.
- No ha sido verificado contra el código línea por línea: la lista de qué se quita sale de nombres de tablas, procedimientos y controladores, y se afinará al podar (F2 y F3).
