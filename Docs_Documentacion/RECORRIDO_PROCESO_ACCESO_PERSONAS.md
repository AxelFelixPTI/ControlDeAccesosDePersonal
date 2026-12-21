# Recorrido de una persona que ingresa a Trianon

**Del pedido de acceso a la reconciliación de lo que trajo y se lleva**

> **Versión 1.2 · 2026-12-21:** la etapa 4 (equipos, herramientas y materiales) ya está construida: declaración por persona, conformidad, firma en pantalla, cotejo a la salida, guía de remisión o manual y formatos G-FSCA-009/010 en PDF; se define el **modo mixto** (digital como principal, papel solo en contingencia o con guía física). Las 8 etapas no cambian. Ver sección 2 bis y la etapa 4.
>
> **Actualizado el 2026-12-17:** se agregó la sección «2 bis» con lo que ya cubre el sistema «solo personas» y lo que falta (F5); el proceso en sí no cambió.
>
> **Estado: BORRADOR para validar con Vigilancia y con el Coordinador de Control de Activos y SST.** Construido a partir de los procedimientos G-PSCA-002 (personal interno, V1 28.05.26) y G-PSCA-003 (externos), los formularios G-FSCA-009 (equipos) y G-FSCA-010 (guía manual) y el formato del «Recorrido del proceso» de Trianon Satelital. No es todavía el diseño del sistema: primero se acuerda el proceso y de él se derivará el sistema. Lo marcado con **(?)** es una duda a resolver con quien opera la puerta.

Desde que una persona necesita ingresar (o simplemente llega a la puerta) hasta que sale y se comprueba que no se lleva nada que no trajo: quién participa en cada etapa, qué reglas aplican, qué pasa cuando el camino cambia y qué queda registrado.

| Etapas | Participantes | Desvíos | Decisiones |
|---|---|---|---|
| 8 | 7 | 9 | 9 |

---

## 1. A quién aplica: los cuatro caminos

El recorrido es **uno solo**; lo que cambia según el tipo de persona es qué etapas se activan.

| Tipo de persona | Ejemplos | ¿Solicitud y autorización? | Etapas que recorre |
|---|---|---|---|
| **Personal interno** (de la sede) | Trabajadores de VES | **No.** Solo se verifica ingreso y salida. | 3, 4, 5, 6, 7, 8 |
| **Personal interno de ambas sedes** | Quien trabaja en VES y Magdalena | **No.** Funciona como personal interno de la sede. | 3, 4, 5, 6, 7, 8 |
| **Personal interno visitante** | Trabajador de Magdalena que visita VES; practicante | **Sí** en VES: se programa y el Coordinador valida. | 1 a 8 |
| **Visitante externo** | Visita, cliente, familiar | **Sí.** | 1 a 8 |
| **Contratista** | Quien hace un trabajo o servicio | **Sí**, con responsable del área usuaria. | 1 a 8 |

**Regla de pertenencia:** una persona interna debe tener registrado a qué sede pertenece. Si pertenece a la sede donde ingresa, es personal interno (sin solicitud). Si pertenece a otra, es *interno visitante*. Si pertenece a ambas, no necesita solicitud en ninguna.

**Fuera de este sistema:** la asistencia laboral por reconocimiento facial (en VES, un lector biométrico de huella) es de otro sistema. **Este sistema no se integra con él** (decisión tomada): no hay acceso al software de Magdalena y en VES se prevé un sistema biométrico propio. Solo queda previsto un punto de extensión para una integración futura (ver sección 7).

---

## 2. Mapa del recorrido

```
 1 PROGRAMACIÓN ─► 2 AUTORIZACIÓN ─► 3 LLEGADA E ─► 4 EQUIPOS Y ─► 5 CONTROLES ─► 6 PERMANENCIA ─► 7 SALIDA ─► 8 RECONCILIACIÓN
   (se pide)         (se decide)      IDENTIDAD      HERRAMIENTAS    DE SEGURIDAD    EN ZONA          (se registra)  Y CIERRE
                                      (Vigilancia)   (se declaran)   (arco, EPP…)    (con acceso)                    (se compara)

 Camino corto del personal interno de la sede:  ────────────────► 3 ─► 4 ─► 5 ─► 6 ─► 7 ─► 8
```

---

## 2 bis. Qué cubre hoy el sistema (actualizado 2026-12-17)

Estado del sistema «solo personas» frente a cada etapa. **Verificado en navegador** (base local, correo simulado): solicitud → aprobación por persona → ingreso con checklist → salida. **Verificado solo por pruebas SQL o por lectura del código:** el resto de lo marcado «Existe».

| Etapa | Estado | Detalle |
|---|---|---|
| 1 · Programación | **Existe** para visitante externo y contratista | Formulario por pasos (datos, personas, revisión), reutilizar una solicitud con fecha nueva. **Falta (F5):** interno visitante con búsqueda en la base de trabajadores; ingreso no programado. |
| 2 · Autorización | **Existe** | Bandeja del Coordinador: aprobar, observar o rechazar por persona; historial; aviso a Vigilancia. **Falta (F5):** autorización de ingreso fuera de horario. |
| 3 · Llegada e identidad | **Existe** para quien tiene solicitud aprobada | Lista «Hoy» y «Aprobadas (todas las fechas)», búsqueda, ingreso individual y en grupo. **Falta (F5):** personal interno sin solicitud; registro rápido; ingreso temporal sin fotocheck. |
| 4 · Equipos y herramientas | **Existe (v1.2)** | Lista por persona de equipos (descripción, marca, modelo, serie, cantidad) y de herramientas y materiales (sin marca ni modelo); el solicitante declara desde la solicitud y Vigilancia también en la puerta; conformidad al ingreso (individual o «Todos conformes»), firma en pantalla opcional (parámetro), cotejo y segunda firma a la salida; guía de remisión (con N°) o guía manual (N° opcional); sugerencias por lo ya registrado, búsqueda en el inventario de equipos conocidos y lectura de código de barras con la cámara. Formatos G-FSCA-009 y 010 por solicitud o por día, en PDF. **Falta:** firma desde PC, adjuntar el archivo de la guía dentro del ítem, probar la cámara en un celular real. |
| 5 · Controles de seguridad | **Existe** | Checklist de ingreso por tipo, con ítems críticos y ítems condicionados a la zona (EPP, SCTR); la identidad no cumplida solo permite denegar. Administración del checklist por tipo y subtipo. |
| 6 · Permanencia | **Parcial** | Se registran las zonas de la solicitud. **No verifica** el acceso por zona (ver punto 5 de la sección 8). Incidencias: existe. |
| 7 · Salida | **Existe** | Salida individual y en grupo, con checklist de salida y registro tardío con la hora real. |
| 8 · Reconciliación | **Existe** en lo básico | Desviaciones con tratamiento (liberación, regularización, retención, otro) y consulta del Coordinador; reporte de accesos. |

**Otros puntos:** cierre forzado del día **solo para contratistas** (la salida se fija a las 23:59); para visitantes externos se extenderá en F5 (D-019, punto 10 de la sección 8). Vencimiento automático de solicitudes cada minuto. Correo de avisos (nueva, decisión, aviso a Vigilancia) con reenvío manual. Documentos de ingreso. Origen del registro: aún no existe la columna (F5).

**Pendiente de limpieza de datos:** el catálogo de zonas todavía ofrece zonas de mercadería (esclusa vehicular, almacenes, corte Cu); se actualizará cuando Vigilancia y la Coordinadora confirmen las zonas válidas (punto 5).

---

## 3. Las 8 etapas

### Etapa 1 · Programación del ingreso
**Participan:** Solicitante (o Administración) · **Pantalla:** Nueva solicitud

**Qué pasa**
- Se informa con anticipación el ingreso de la persona.
- **Datos mínimos** (del procedimiento): nombre completo, DNI o carné de extranjería, fecha y hora estimada, motivo, zona a visitar, responsable de atención y, si corresponde, los equipos, herramientas o materiales que traerá.
- **Personal interno visitante:** los datos se **autocompletan buscando en la base de datos** de trabajadores, porque ya están registrados.
- **Externos y contratistas:** se llena el formulario y la persona se reutiliza si ya visitó antes.

**Reglas clave**
- Interno visitante: se verifica que pertenezca a la sede de origen que corresponde (visita de Magdalena a VES).
- No se pide solicitud al personal interno de la sede ni al de ambas sedes.

**Queda registrado:** la solicitud con sus personas, fecha, motivo, zonas, responsable y equipos anunciados.

**DESVÍO · Ingreso no programado** (Vigilancia)
La persona llega sin haber sido programada. Vigilancia la mantiene **en espera** hasta recibir la autorización.

---

### Etapa 2 · Autorización
**Participan:** Coordinador de Control de Activos y SST · **Pantalla:** Solicitudes (bandeja)

**Qué pasa**
- El Coordinador **valida la necesidad de ingreso** y comunica la autorización a Vigilancia.
- Decide por persona: **aprueba, observa o rechaza** (con mensaje).
- En el sistema actual esto ya funciona por persona; se mantiene.

**Reglas clave**
- Aplica a externos, contratistas e **internos visitantes en VES**.
- Si el interno visitante va a **Magdalena**, el procedimiento no pide validación: pasa directo a la puerta.

**Queda registrado:** la decisión, quién y cuándo; una fotografía de la solicitud tal como se aprobó.

**DESVÍO · Ingreso fuera de horario** (Jefe inmediato → Vigilancia)
Antes o después del horario laboral, o en día no laborable. El trabajador pide autorización a su **jefe inmediato o responsable de área**, indicando motivo, fecha, hora estimada y área. El jefe autoriza y avisa a Vigilancia y, si corresponde, al Coordinador. Sin autorización, Vigilancia lo mantiene en espera.

---

### Etapa 3 · Llegada e identificación
**Participan:** Vigilancia, la persona · **Pantalla:** Control de accesos

**Qué pasa**
- La persona se presenta con su **fotocheck vigente** (interno) o su documento de identidad (externo).
- Vigilancia verifica la identidad y que la persona esté autorizada o programada.
- En VES, habilita el acceso a la esclusa de control de personal.

**Reglas clave**
- No ingresa quien haya cesado, tenga el acceso deshabilitado o no pueda identificarse.
- Todo ingreso y salida por los accesos autorizados únicamente.

**Queda registrado:** el registro de ingreso con la hora, el vigilante y el resultado.

**DESVÍO · Olvido, pérdida o deterioro del fotocheck** (RR.HH. y jefe inmediato)
El trabajador lo comunica de inmediato a RR.HH. y a su jefe, que autorizan un **ingreso temporal** con DNI u otro documento oficial aprobado.

**DESVÍO · Persona no autorizada o con vínculo cesado** (Vigilancia)
No ingresa; se comunica al Coordinador.

---

### Etapa 4 · Declaración de equipos, herramientas y materiales
**Participan:** la persona, Vigilancia · **Formularios:** G-FSCA-009 y G-FSCA-010

**Qué pasa**
- Todo lo que la persona trae (laptop o equipo electrónico personal, herramienta, material, otro elemento) se **declara y registra antes de entrar**.
- **Equipos** (laptops, equipos electrónicos): G-FSCA-009, *Control de ingreso y salida de equipos* (nombre, marca y modelo, serie, responsable, empresa, firma de ingreso y de salida).
- **Herramientas, materiales u otros:** guía de remisión del externo, o la **Guía manual de ingreso y salida G-FSCA-010** (fecha, empresa, motivo, movimiento, lista numerada con cantidad y serie, solicitante con DNI y cargo).

**Reglas clave**
- Sin guía, autorización o registro, no se retira ningún activo.
- Si el movimiento involucra activos de la empresa, aplica además G-PSCA-001.

**Cómo funciona hoy (v1.2)**
1. **Declaración.** El solicitante registra por persona lo que trae; si no lo hizo, Vigilancia lo agrega en la puerta. Los equipos llevan marca, modelo y serie; las herramientas y materiales solo descripción y cantidad (serie y observación opcionales).
2. **Guía.** Para herramientas se indica la guía de remisión (con número) o la guía manual (número opcional). Se ofrece siempre, aunque aún no haya ítems cargados.
3. **Ingreso.** Vigilancia da la conformidad ítem por ítem o con «Todos conformes»; si la firma está habilitada, la persona firma en pantalla.
4. **Salida.** Se coteja lo que sale contra lo que entró («Presenta todos») y se toma la segunda firma. Lo no presentado queda como desviación.
5. **Formatos.** G-FSCA-009 y G-FSCA-010 salen del sistema, por solicitud o por día (Vigilancia, Coordinación y Reportes), y se exportan a PDF. Solo se ofrecen los que tienen contenido.

**Modo mixto (digital principal, papel de contingencia)**
| Situación | Qué se hace |
|---|---|
| Normal | Todo en pantalla; el formato impreso sale del sistema. |
| Sistema caído o sin tableta | Se imprime o se usa el formato en papel, se firma a mano y después se escanea en «Documentos de ingreso». |
| El proveedor trae guía física o electrónica | Se registra el número de la guía en el sistema y se sube el archivo (escaneo, foto o PDF) en «Documentos de ingreso». |
| Archivo de guía de remisión sin subir | Aparece un aviso (burbuja) en «Documentos de ingreso». **Nunca bloquea** el ingreso ni la salida. |

**Queda registrado:** cada ítem con su descripción, marca y modelo (equipos), serie y cantidad, la conformidad y el cotejo con quién y cuándo, las firmas de ingreso y de salida, y la guía asociada.

---

### Etapa 5 · Controles de seguridad
**Participan:** Vigilancia, la persona

**Qué pasa**
- Revisión de mochila, bolso o paquetes **cuando corresponda**.
- Paso por el **arco detector de metales** (VES).
- Verificación de **EPP** si va a planta o almacén.
- Mochilas y bolsos **no** entran a planta ni almacén: se guardan en **locker**.

**Reglas clave**
- La empresa puede verificar bolsos y elementos, respetando la dignidad de las personas.
- No se permite fotografiar ni filmar en planta, almacén u otras zonas restringidas sin autorización expresa.

**Queda registrado:** el checklist de ingreso con lo que cumplió y lo que no.

**DESVÍO · Negativa a la revisión o al arco detector** (Vigilancia → Coordinador)
Se **restringe el ingreso** hasta que el responsable evalúe la situación. Queda como desviación.

---

### Etapa 6 · Permanencia en zona autorizada
**Participan:** la persona, responsable de atención, áreas con zona restringida

**Qué pasa**
- Una vez autorizada, la persona va **directamente a su puesto o a la zona autorizada**.
- El acceso a **zonas restringidas** se da por tarjeta, solo al personal que corresponde por perfil de puesto y necesidad operativa.
- El interno visitante y el externo permanecen **bajo responsabilidad o coordinación del área** que reciben.

**Reglas clave**
- Cada zona tiene responsables que la autorizan (esclusa de personal, esclusa vehicular, oficinas, almacén general, producto terminado, almacén de mantenimiento, corte Cu, salida de emergencia).
- El interno visitante coordina con RR.HH. su asistencia si está fuera de su sede habitual.

**Queda registrado:** las zonas autorizadas de la solicitud.

**DESVÍO · Incidente o condición insegura** (Coordinador y jefe inmediato)
Todo incidente o situación irregular se comunica de inmediato al Coordinador de Control de Activos y SST y al jefe inmediato. Queda como **incidencia**.

---

### Etapa 7 · Salida
**Participan:** la persona, Vigilancia

**Qué pasa**
- La persona va al punto de salida autorizado.
- Vigilancia verifica que no retire herramientas, materiales, equipos ni activos sin guía, autorización o registro.
- Se registra la **hora de salida**.
- Si sale en horario laboral por un motivo distinto al fin de jornada, se verifica la **autorización del jefe inmediato**.

**Reglas clave**
- En duda, Vigilancia consulta al jefe inmediato o al Coordinador.
- En Magdalena el personal marca con fotocheck para abrir la puerta de salida **(?)**.

**Queda registrado:** el registro de salida con la hora y el vigilante.

**DESVÍO · Salida en horario sin autorización** (Vigilancia → jefe inmediato)
No sale hasta verificar la autorización.

**DESVÍO · No registró la salida** (Sistema)
Si al terminar el día no hay salida, el sistema marca el cierre forzado y queda para revisión **(?)**.

---

### Etapa 8 · Reconciliación y cierre
**Participan:** Vigilancia, Coordinador de Control de Activos y SST, RR.HH.

**Qué pasa**
- La persona presenta lo que declaró al ingreso; Vigilancia lo **compara con el registro de ingreso** (equipos y guía manual).
- Si todo coincide, sale sin más trámite.
- Si hay **diferencias, activos no declarados o falta de sustento**, Vigilancia **detiene preventivamente** la salida del elemento y comunica al Coordinador y a RR.HH.
- El Coordinador **define el tratamiento** y deja evidencia.

**Reglas clave**
- Tratamientos posibles: **liberación**, **regularización** o **retención** del elemento.

**Queda registrado:** la diferencia detectada, el tratamiento elegido y su evidencia.

**DESVÍO · Diferencia entre lo declarado y lo que se lleva** (Coordinador)
Ver las decisiones del proceso.

---

## 4. Decisiones del proceso

Qué pasa en cada caso.

| Situación | Qué ocurre |
|---|---|
| **Persona interna de la sede** | No pide solicitud. Vigilancia verifica fotocheck y registra ingreso y salida. |
| **Interno de ambas sedes** | Igual que el anterior: no necesita solicitud en ninguna sede. |
| **Interno de otra sede** | Es *interno visitante*: se programa, el Coordinador valida en VES y recorre las 8 etapas. |
| **Externo o contratista** | Solicitud, autorización por persona y las 8 etapas. |
| **Llega sin programar** | Queda en espera hasta que llegue la autorización. |
| **Ingreso fuera de horario** | Requiere autorización previa del jefe inmediato, avisada a Vigilancia. |
| **Sin fotocheck** | RR.HH. y jefe autorizan ingreso temporal con DNI. |
| **Se niega a revisión o arco** | Se restringe el ingreso hasta que se evalúe. |
| **Salida con diferencia de equipos** | Se detiene el elemento; el Coordinador decide: liberar, regularizar o retener. |

---

## 5. Qué queda registrado y dónde

| Dato | Para qué sirve |
|---|---|
| **Solicitud y autorización** | Saber quién pidió, quién autorizó y cuándo. |
| **Registro de ingreso y salida** | Saber quién entró, a qué hora, quién lo recibió y si salió. |
| **Checklist de seguridad** | Qué se verificó (identidad, EPP, arco, pertenencias) y qué no cumplió. |
| **Equipos y herramientas declarados** | Poder comparar al salir lo que entró con lo que se lleva. |
| **Desviaciones** | Qué se dejó pasar o no pese a un incumplimiento, y por qué. |
| **Incidencias** | Hechos graves, con su decisión. |
| **Autorización fuera de horario** | Evidencia de que el ingreso estaba permitido. |
| **Reporte** | Consulta y exportación por rango de fechas. |

**Quién interviene:** Solicitante o Administración · Coordinador de Control de Activos y SST · Jefe inmediato o responsable de área · Vigilancia · la persona · Responsable de atención · RR.HH.

---

## 6. Diferencias entre sedes

El procedimiento describe controles **distintos por sede**. Esto es lo que debe poder configurarse:

| Control | VES | Magdalena |
|---|---|---|
| Esclusa de control de personal y arco detector | Sí | No aplica |
| Verificación de identidad | Fotocheck; Vigilancia habilita la esclusa | Fotocheck, o DNI en recepción |
| Registro del ingreso (formato G-FSCA-006) | Sí | **(?)** No lo cita |
| Declaración de equipos (G-FSCA-009 y G-FSCA-010) | Sí | **(?)** No lo cita |
| Revisión de pertenencias, locker y EPP | Sí | No aplica |
| Ingreso fuera de horario con autorización | Sí | No aplica |
| Interno visitante: validación del Coordinador | Sí | No: pasa directo a la puerta |
| Salida | Punto de salida autorizado | Marca fotocheck para abrir la puerta |

**Alcance acordado:** solo VES por ahora. Incorporar Magdalena después debería ser cuestión de **configuración** (qué controles aplican por sede), no de reprogramar.

---

## 7. Controles configurables por sede

Cada sede decide **cuánto control del personal interno quiere**. Es una configuración del administrador, por sede, con tres modos:

| Modo | Qué se registra del personal interno | Cuándo conviene |
|---|---|---|
| **1 · Solo casos especiales** (valor inicial) | Al **interno visitante**, a quien ingresa **fuera de horario**, a quien **declara equipos o herramientas**, y las excepciones (sin fotocheck, desviaciones, incidencias). | Cuando la sede ya controla la asistencia por otro medio. Es el modo más liviano. |
| **2 · Registro de todos** | Lo del modo 1, **más** cada ingreso y cada salida diaria de todo el personal, con una pantalla de registro rápido. | Cuando se quiere que este sistema sea el registro de la puerta. |
| **3 · Apagado** | Nada del personal interno; la sede controla solo a externos. | Sedes que no controlan personal propio. |

**Quién decide qué (dos mecanismos distintos):**
- **Configuración por sede (panel administrador):** *qué se hace* en esa sede. Por ejemplo, VES en modo 2 y Magdalena en modo 1.
- **Licencias:** *quién puede* registrar o consultar. Por ejemplo, solo Vigilancia registra ingresos del personal interno.

**Reglas que aplican en cualquier modo**
- Un trabajador que **declara equipos o herramientas** siempre queda registrado, aunque su sede esté en modo 1: de lo contrario no se podría comparar al salir.
- Cambiar el modo **no borra ni altera** lo ya registrado; solo cambia lo que se registra de ahí en adelante.
- Los controles de la sección 6 (arco, esclusa, EPP, formatos) se configuran **por sede** del mismo modo, para que sumar Magdalena u otra sede sea configuración y no programación.

**Integración futura (solo previsto, no se programa ahora)**
Cada registro de ingreso o salida guardará **de dónde viene** (hoy siempre «manual», hecho por Vigilancia). Si algún día se integra un lector biométrico u otro sistema, sus registros entrarían con otro origen, sin cambiar la estructura. **No se construye ninguna conexión ahora.**

---

## 8. Puntos a resolver con Vigilancia

**Son 10 puntos y los 10 tienen respuesta (D-012 a D-022). Lo que sigue es construir (F5).**

1. ~~Alcance del personal interno de la sede~~ **Resuelto:** tres modos por sede (sección 7). **VES arranca en el modo 1** (D-020); el administrador puede cambiarlo por sede.
2. ~~Asistencia facial~~ **Resuelto:** no hay integración; solo queda el punto de extensión previsto.
3. ~~Códigos de formularios~~ **Resuelto (2026-12-17):** error tipográfico del procedimiento; los formularios vigentes son **G-FSCA-009 (equipos, V1 01.07.26)** y **G-FSCA-010 (guía manual, V2 07.08.26)**.
4. ~~Ficha de visita (G-FSCA-011)~~ **Resuelto:** sigue vigente. Se mantiene como ítem especial del checklist del visitante externo; si se quiere subir el archivo, se escanea y se adjunta en «Documentos de ingreso».
5. ~~Zonas restringidas~~ **Resuelto en lo principal:** la tabla de responsables por zona es **referencial**; el sistema no verifica el acceso por zona (lo supervisa Vigilancia en persona). Ayudas en F5 sin rastreo (D-021): zonas destacadas en la tarjeta de Vigilancia, pantalla de consulta de responsables por zona, ítem de checklist «se informó las zonas autorizadas» e incidencia si se la ve fuera de su zona.
6. ~~Fuera de horario~~ **Resuelto:** habrá una **licencia aparte** para ciertos usuarios (jefes de área). El jefe registra la solicitud como solicitante; al ser él quien la hace, se asume aprobada por él y sigue el flujo normal hacia Coordinación. **Coordinación decide igual** (D-022): la aprobación del jefe no reemplaza la decisión de Coordinación.
7. ~~Salida dentro del horario laboral (permiso de salida)~~ **Resuelto:** queda **fuera del alcance** por ahora (no es un flujo crítico).
8. ~~Practicantes y personal temporal~~ **Resuelto:** los practicantes figuran en la base de trabajadores y tienen sede asignada: entran como **interno visitante**. El personal temporal se ajusta, según su naturaleza, a alguno de los tipos de ingreso existentes.
9. ~~Equipos de la empresa (no personales)~~ **Resuelto (2026-12-17):** no se corta con una regla propia; según lo que sea, se adecúa a uno de los formatos descritos (guía manual G-FSCA-010, formato de equipos G-FSCA-009 o guía de remisión) para poder sacarlo. **No se construye nada del control de activos (G-PSCA-001)** por ahora.
10. ~~Cierre forzado~~ **Resuelto (2026-12-17):** si a Vigilancia se le pasa cerrar una salida, se aplica el **cierre forzado igual que hoy con el contratista** (salida a las 23:59 del día del ingreso). La razón: la persona puede volver a ingresar otro día y no debe quedar «atascada» sin salida. Hoy existe solo para contratistas; en F5 se extiende a visitante externo, interno visitante y personal interno (modo 2).

---

## 9. Fuentes y límites de este borrador

- **Leído:** el texto de G-PSCA-002 (políticas, procedimiento 5.1 a 5.5, tabla de responsables por zona) y el texto de los formularios G-FSCA-009 y G-FSCA-010.
- **No leído:** los **cuatro flujogramas** del procedimiento (VES ingreso, VES salida, Magdalena ingreso, Magdalena salida) son imágenes y no pude verlos. Conviene contrastarlos con este mapa.
- **No incluido:** G-PSCA-001 (activos), G-FSCA-006 y G-FSCA-008, que el procedimiento cita pero no tengo.
- El orden de las etapas y los desvíos son una propuesta mía a partir del procedimiento; lo que dicen Vigilancia y el Coordinador manda.
