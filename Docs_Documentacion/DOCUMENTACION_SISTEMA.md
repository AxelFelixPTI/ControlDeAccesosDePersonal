# Sistema de Control de Accesos · Grupo Trianon (sede VES)

**Documentación general del sistema, en lenguaje no técnico**
Estado documentado: 15 de diciembre de 2026 · Última decisión registrada: D-323 · Último script de base de datos: 75

> Cómo leer este documento. Está pensado para quien **no es programador**: gerencia, coordinación, vigilancia, almacén, auditoría o un nuevo integrante del equipo. Primero explica *qué es y cómo funciona* el sistema (secciones 1 a 9) y después explica *cada tabla de la base de datos*: por qué existe y para qué se usa (sección 10). Al final hay un resumen honesto de qué está probado y qué falta (sección 12).

---

## Índice

1. Qué es el sistema y por qué existe
2. Visión general (el mapa completo)
3. Palabras que se usan en el sistema (glosario)
4. Quién usa el sistema: roles y permisos
5. Los cinco tipos de ingreso
6. El recorrido de una solicitud, paso a paso
7. Las pantallas del sistema
8. Correos, archivos y procesos automáticos
9. Parámetros: lo que el administrador puede ajustar
10. **La base de datos: las 68 tablas explicadas**
11. Cómo está construido (versión sencilla) e integraciones
12. Estado actual: qué está probado, qué no y qué sigue

---

## 1. Qué es el sistema y por qué existe

### El problema que resuelve

Sede VES (Villa El Salvador) recibe todos los días personas y vehículos que no son del Grupo Trianon: **proveedores que traen mercadería, contratistas que hacen un trabajo, visitantes y camiones que vienen a recoger productos vendidos** (despachos). Antes de este sistema, el control dependía de papeles y de llamadas: no quedaba claro quién autorizó la visita, quién entró, a qué hora, qué trajo, quién lo atendió en almacén ni si salió con lo que correspondía.

### Qué hace el sistema

Es una aplicación web que registra **todo el ciclo de una visita externa**, desde que alguien la pide hasta que la persona sale:

1. **Se solicita** la visita (un trabajador de Trianon llena un formulario).
2. **Se aprueba** (un coordinador autoriza, observa o rechaza).
3. **Se verifica y se registra el ingreso** en la puerta (Vigilancia, con una lista de comprobación).
4. **Se atiende** en Almacén (en el caso de proveedores y despachos).
5. **Se registra la salida** (Vigilancia, otra vez con lista de comprobación).
6. Todo lo anormal queda como **desviación** (algo que no cumplió la regla) o **incidencia** (un hecho grave como un hurto), y todo queda en un **historial** que se puede consultar y exportar.

El sistema se basa en dos procedimientos internos de la empresa: **G-PSCA-002** y **G-PSCA-003** (control de ingreso y salida).

### Reglas de oro del sistema

- **Nada se borra.** Cuando algo "se elimina", en realidad se marca como eliminado y se conserva. Así siempre se puede saber qué pasó.
- **Todo deja huella:** cada cambio importante guarda quién lo hizo y cuándo.
- **Las reglas viven en la base de datos**, no en la pantalla. Aunque alguien manipule la pantalla, la base de datos rechaza lo que no cumpla la regla.
- **Los textos de nombres y empresas se guardan en MAYÚSCULAS** para que no haya duplicados por escribir distinto.

### Dónde está y hacia dónde va

- Hoy funciona sobre **PostgreSQL** (base de datos de prueba/piloto).
- El destino final es **SAP HANA**: todo lo que se construye se escribe de forma que pueda trasladarse.
- Es un sistema **independiente** (tiene su propio inicio de sesión). Integrarlo al portal Trianon Satelital queda para más adelante.
- Alcance actual = **Etapa 1: visitante externo** (proveedor, contratista, visitante normal y despacho).

---

## 2. Visión general (el mapa completo)

```
   SOLICITANTE                COORDINADOR                VIGILANCIA                 ALMACÉN
   (pide la visita)           (autoriza)                 (puerta)                   (atiende la mercadería)
        │                          │                          │                          │
        ▼                          ▼                          ▼                          ▼
 ┌──────────────┐  envía   ┌──────────────┐  aprobada  ┌──────────────┐  ingresó   ┌──────────────┐
 │  SOLICITUD   │ ───────► │  APROBACIÓN  │ ─────────► │  VERIFICACIÓN│ ─────────► │   ATENCIÓN   │
 │  (formulario)│          │ (por persona)│            │  + INGRESO   │            │ (proveedor / │
 └──────────────┘          └──────────────┘            └──────────────┘            │  despacho)   │
        ▲                          │                          │                    └──────┬───────┘
        │ observada / corrige      │ rechazada                │ desviación                │ termina
        └──────────────────────────┘                          ▼                          ▼
                                                      ┌──────────────┐           ┌──────────────┐
                                                      │  DESVIACIÓN  │           │    SALIDA    │ ──► historial,
                                                      │  INCIDENCIA  │           │ (Vigilancia) │     reportes,
                                                      └──────────────┘           └──────────────┘     correos
```

**Piezas de apoyo que atraviesan todo el recorrido:**

| Pieza | Para qué sirve |
|---|---|
| **Roles y licencias** | Deciden qué puede ver y hacer cada persona. |
| **Catálogos** | Listas administrables (tipos de visita, zonas, motivos, empresas…) para no escribir a mano. |
| **Parámetros** | Interruptores y números que el administrador ajusta sin tocar el programa. |
| **Correos** | Avisos automáticos o manuales a solicitantes, coordinadores y vigilancia. |
| **Archivos adjuntos** | Documentos que acompañan la solicitud (guías, listas, fichas). Se guardan en la base o en Google Drive. |
| **Bitácora de eventos** | Registro de lo que ocurre, para auditoría. |
| **Sistema de despachos (otro sistema)** | De él se leen las órdenes de despacho ya cargadas; **el control de accesos solo las lee, nunca las escribe**. |

---

## 3. Palabras que se usan en el sistema (glosario)

| Palabra | Significado sencillo |
|---|---|
| **Solicitud** | El pedido formal de que una o más personas externas ingresen. Tiene un código tipo `SOL-00304`. |
| **Solicitante** | Trabajador de Trianon que crea la solicitud. |
| **Responsable** | Trabajador de Trianon que recibirá a la visita y responde por ella. |
| **Coordinador** | Quien aprueba, observa o rechaza solicitudes y revisa desviaciones. |
| **Vigilancia** | Personal de la puerta: verifica identidad, registra ingreso y salida. |
| **Almacén / almacenero** | Personal que recibe la mercadería de proveedores o entrega los productos del despacho. |
| **Persona externa** | Cualquiera que no es trabajador de Trianon (se identifica por tipo y número de documento). Se registra una sola vez y se reutiliza. |
| **Tipo de acceso** | La categoría de la visita: Visitante externo, Contratista, Proveedor, Despacho (y Personal interno visitante, aún no habilitado). |
| **Subtipo / rol de la persona** | Dentro de un tipo, el papel de cada persona: por ejemplo, en Proveedor, *Transportista* o *Ayudante de descarga*. |
| **Aprobación por persona** | Cada persona de la solicitud se aprueba por separado; por eso una solicitud puede quedar **aprobada parcialmente**. |
| **Checklist** | Lista de comprobación que Vigilancia marca al dejar ingresar o salir a alguien (¿identidad verificada?, ¿EPP completo?). |
| **Ítem crítico** | Punto del checklist que, si no se cumple, obliga a registrar una desviación. |
| **Desviación** | Situación donde algo del checklist no se cumplió; un coordinador decide qué hacer (dejar ingresar, regularizar, denegar…). |
| **Incidencia** | Hecho grave (hurto, robo, daño). Se registra, y un coordinador la confirma o desestima. |
| **Respaldo** | Documento que sustenta que una persona trae equipos o herramientas (guía de remisión, formato G-FSCA-009, etc.). |
| **Exclusa (esclusa)** | El espacio de control por donde pasan los vehículos al entrar. Es un recurso **único por sede**: tiene capacidad limitada (hoy 1 vehículo a la vez). |
| **Disponibilidad** | Almacén avisa "estoy listo para recibir esta entrega". Al confirmarla, reserva la exclusa. |
| **Con / Sin ingreso vehicular** | Si el camión entra a la exclusa o se atiende afuera. En despachos siempre es **con** ingreso vehicular. |
| **Cupo** | Cuántas entregas puede atender a la vez un almacenero o una empresa del grupo (hoy 1). |
| **Atención** | El trabajo de Almacén con una empresa receptora: iniciar, detener, reanudar, terminar. |
| **Cerrar sin atención** | Dar por cerrada una empresa de la entrega sin haber recibido nada (con un motivo). |
| **OC / OF / OV** | Orden de compra / orden de fabricación / orden de venta: los números que identifican qué se recibe o qué se despacha. |
| **Guía de remisión** | Documento que ampara el traslado de la mercadería. En despachos se identifica con **serie + correlativo** (ej. `TS02-00000220`). |
| **Despacho (de la lista)** | Cada orden de salida de productos que forma parte de una solicitud de despacho. Una solicitud puede llevar varios. |
| **Serie** | La parte inicial de la guía (ej. `TS02`). Cada empresa tiene la suya. |
| **Sede** | Lugar físico: **VES** (Villa El Salvador: proveedores y despachos) y **MAG** (Oficinas de Magdalena: visitas con cochera). |
| **Empresa del grupo** | Trianon Energo (TE), Power Technology (PT), Trianon Ascensores (TA), Trianon Sostenible (TS). |
| **Hora de corte** | Hora en que "termina el día" para efectos de cierre automático (hoy 00:00). |

---

## 4. Quién usa el sistema: roles y permisos

### Cómo funcionan los permisos

El sistema usa tres niveles, de lo más fino a lo más amplio:

1. **Licencia** = un permiso concreto (por ejemplo, "Registrar ingresos y salidas").
2. **Rol** = un paquete de licencias con un nombre humano (por ejemplo, "Vigilancia de proveedores").
3. **Usuario** = una persona con uno o varios roles, por sede.

Las pantallas que una persona ve en el menú dependen de sus licencias. Si no tiene la licencia, **la opción ni aparece**. Una persona con varios roles puede alternar entre ellos desde la barra superior (esto solo filtra el menú; la seguridad real sigue siendo por licencias).

### Los 20 roles del sistema

| Rol | Qué hace en la práctica |
|---|---|
| **Solicitante** | Crea y gestiona sus propias solicitudes de visita. |
| **Solicitante de proveedores** | Pide la entrada de proveedores de abastecimiento. |
| **Solicitante de despachos** | Pide el despacho (salida de productos) a un cliente. |
| **Coordinador** | Aprueba u observa solicitudes, ve todas, revisa desviaciones e incidencias, ve el reporte y puede agregar despachos durante la atención. |
| **Coordinador de proveedores** | Aprueba solicitudes de proveedores y decide sus desviaciones. |
| **Coordinador de despachos** | Aprueba solicitudes de despacho, decide desviaciones y agrega despachos en emergencias. |
| **Coordinador de Almacén** | Decide los pedidos de "ingreso vehicular" entre almaceneros. |
| **Vigilancia** | Registra ingresos y salidas, desviaciones e incidencias en portería. |
| **Vigilancia de proveedores** | Verifica datos, registra llegada/ingreso/salida y revisa documentos de proveedores. |
| **Vigilancia de despachos** | Lo mismo para despachos, además revisa que la guía de remisión coincida con lo que sale. |
| **Almacén (proveedores)** | Confirma disponibilidad, atiende y recepciona entregas de proveedores. |
| **Almacén de despachos** | Confirma disponibilidad, atiende y entrega los productos de los despachos. |
| **Calendario de proveedores / de despachos** | Solo ven el calendario de entregas (lectura). |
| **Historial de Almacén** | Consulta quién atendió cada entrega y su línea de tiempo. |
| **Cerrar sin atención** | Puede cerrar sin atención cualquier empresa asignada de una entrega. |
| **Consultar documentos de ingreso** | Ve los documentos que sube Vigilancia, sin subirlos. |
| **Cupos de atención** | Ajusta cuántas entregas simultáneas atiende cada empresa y cada almacenero. |
| **Configuración** | Administra catálogos y parámetros (sin administrar usuarios). |
| **Administrador** | Administra usuarios, roles, trabajadores y catálogos (rol de sistema, protegido). |

### Las 29 licencias (permisos finos)

Agrupadas por tema: **solicitudes** (crear las propias, ver todas, aprobar), **portería** (registrar, ver), **desviaciones** (registrar, dar conformidad), **incidencias** (registrar, decidir), **proveedores** (solicitar, ver, vigilancia, almacén, calendario, historial, cerrar sin atención, coordinación de almacén), **despachos** (solicitar, vigilancia, almacén, calendario, agregar durante la atención), **documentos de ingreso** (consultar), **reporte**, **cupos** y **administración** (usuarios, trabajadores, catálogos, configuración).

### Protecciones de cuentas

- Contraseñas guardadas con **cifrado irreversible** (nadie, ni el administrador, puede verlas).
- **5 intentos fallidos bloquean la cuenta 15 minutos.**
- La contraseña se define con un **enlace de un solo uso** enviado por correo; se puede obligar a cambiarla en el primer ingreso.
- **Nadie puede desactivarse a sí mismo** y **nunca queda el sistema sin un administrador activo.**
- Las pantallas de usuarios nunca devuelven contraseñas ni enlaces.

---

## 5. Los cinco tipos de ingreso

| Tipo | Para quién | Particularidades |
|---|---|---|
| **Visitante externo** | Visitas de reunión, auditoría, presentación, etc. | Aprobación por Coordinador de Control de Activos y SST. Zonas a visitar; exigencias de SCTR/EPP según la zona. |
| **Contratista** | Quien hace un trabajo o servicio. | Misma aprobación. Se exige un responsable designado del área usuaria; puede traer equipos y herramientas. |
| **Proveedor de abastecimiento** | Quien trae mercadería. | Se identifica por **orden de compra**. Lleva transportistas y ayudantes de descarga. Pasa por la **exclusa** y por **Almacén**. Puede involucrar de 1 a 4 empresas receptoras. |
| **Despacho (salida de productos)** | Camión/servicio que recoge productos vendidos. | Se identifica por **OF/OV** y se puede **traer desde el sistema de despachos**. Siempre con ingreso vehicular. Almacén entrega despacho por despacho y confirma la **guía de remisión**. |
| **Personal interno visitante** | Trabajadores de otra sede. | Existe en el catálogo pero **aún no está disponible**. |

### Cómo se identifican los despachos en una solicitud de despacho

Cada solicitud de despacho lleva una **lista de despachos** (cada uno es una orden de salida). Hay dos formas de cargarlos:

- **Buscarlos en el sistema de despachos** (otro sistema): el solicitante busca por OF/OV/cliente y trae los datos ya cargados (cliente, proyecto, técnico, prioridad, fecha, franja horaria, estado). El control de accesos **solo lee** esos datos.
- **Agregarlos a mano**, cuando no existen en el otro sistema (por ejemplo, una emergencia o una empresa sin OF).

Por empresa del grupo hay una configuración que dice: qué transportes se permiten (servicio por aplicación, propio del cliente, contratado, otro), cuál es el predeterminado, si el modo de despacho es *manual*, *buscar* o *ambos*, y si esa empresa puede despachar **sin número de OF**.

---

## 6. El recorrido de una solicitud, paso a paso

### 6.1 Crear la solicitud

El solicitante elige el tipo de ingreso y llena el formulario: fecha y hora prevista (con franja), sede, empresa visitante, motivo, personas (con documento), responsable, zonas a visitar, contactos, y los datos propios de cada tipo (OC, OF/OV, transportistas, placas, etc.). Puede adjuntar documentos y poner correos en copia. La solicitud se puede **reutilizar** (copiar una anterior) o editar mientras esté pendiente.

El sistema valida en el momento: longitud y formato del documento según su tipo (por ejemplo, el DNI exige 8 dígitos), mayúsculas, campos obligatorios por tipo.

### 6.2 Los estados de la solicitud

| Estado | Significado |
|---|---|
| **Pendiente** | Enviada; espera decisión. |
| **Observada** | El coordinador pidió una corrección; vuelve al solicitante. |
| **Aprobada** | Autorizada; puede ingresar en la fecha indicada. |
| **Aprobada parcial** | Algunas personas fueron aprobadas y otras no. |
| **Rechazada** | No se autoriza. |
| **Cancelada** | El solicitante la canceló (con motivo). |
| **Vencida** | Pasó el último día de la visita sin ser aprobada ni rechazada (lo hace un proceso automático). |

### 6.3 Aprobación

- Cada tipo de acceso tiene un **paso de aprobación**: hoy es **uno solo** ("Autorización del Coordinador"), por **persona**, asignado a un rol.
- El coordinador puede **aprobar**, **observar** (con mensaje obligatorio) o **rechazar** (con mensaje obligatorio), persona por persona.
- Existe una regla opcional de **anticipación mínima** (horas antes de la visita) para poder aprobar.
- Cada aprobación guarda una **fotografía de la solicitud tal como se aprobó** (versión), por si luego se edita.
- **Corrección de emergencia:** el coordinador puede agregar o retirar personas en una solicitud ya aprobada hasta el día de la visita, con un sustento obligatorio.

### 6.4 Portería: Vigilancia verifica y registra el ingreso

1. **Verificación de datos:** Vigilancia confirma la identidad de cada persona contra su documento físico.
2. **Checklist de ingreso:** identidad verificada, responsable confirmó la llegada, SCTR vigente (si la zona lo exige), EPP completos (si la zona lo exige), pertenencias revisadas, pasó por arco detector, ficha de visita entregada, **placa del vehículo verificada**.
3. **Respaldo:** si la persona trae equipos o herramientas, se registra el documento que lo sustenta (formato G-FSCA-009, guía de remisión o guía manual G-FSCA-010).
4. **Resultado del ingreso:** *Ingresa*, *Ingresa restringido* (solo zona administrativa) o *No ingresa*.
5. Se puede verificar **a un grupo** de personas con un solo checklist.
6. **Registro tardío:** si el ingreso o la salida se anotó después, queda marcado como tardío (con la hora real del hecho y la hora en que se registró en el sistema).
7. **Documentos de ingreso:** Vigilancia puede subir documentos (equipos, herramientas, guías) que luego consultan los coordinadores o Almacén.

### 6.5 Desviaciones

Si un ítem **crítico** del checklist no se cumple, Vigilancia registra una **desviación**. Un coordinador la revisa y elige un **tratamiento**:

| Tratamiento | Efecto |
|---|---|
| **Liberación** | Se permite el ingreso/salida. |
| **Regularización** | Se permite, regularizando el faltante. |
| **Restricción a zona administrativa** | Ingresa, pero solo a oficinas. |
| **Denegatoria de acceso** | No ingresa. |
| **Retención del elemento** | En la salida, sale pero se queda el elemento. |
| **Otro** | Con detalle libre. |

La desviación pasa de **Por revisar** a **Revisada** cuando el coordinador da su conformidad.

### 6.6 Incidencias

Un hecho grave (**hurto, robo, uso no autorizado de área o de equipos, daño a instalaciones, otro**) lo registra Vigilancia o un coordinador, con las personas involucradas. Una incidencia nace **Registrada** y un coordinador la **Confirma** o **Desestima** con sustento (la que registra el coordinador nace ya confirmada). Un parámetro permite registrar incidencias a personas que **ya salieron**.

### 6.7 Salida

Vigilancia registra la salida con otro checklist: responsable acompañó, ficha devuelta y firmada, arco detector, no retira elementos sin autorización, equipos y herramientas verificados contra su guía, en proveedores que el vehículo se retire con la documentación correspondiente, y en **despachos que la guía de remisión coincide con lo que sale** (ítem crítico). Si algo no cumple: nueva desviación.

### 6.8 Proveedores en Almacén (después del ingreso a puerta)

El recorrido operativo de un proveedor tiene su propio estado, que se ve en el **calendario de entregas**:

| Estado operativo | Qué significa |
|---|---|
| **Programado** | Aprobado y agendado; el proveedor aún no llega o no pasó la verificación. |
| **En espera** | Vigilancia verificó; espera que Almacén confirme disponibilidad. |
| **Ingreso** | Ya entró físicamente; espera que Almacén inicie. |
| **En atención** | Almacén lo está recibiendo en la exclusa. |
| **Recepcionado (Atención culminada)** | Almacén terminó; el camión sigue dentro hasta que Vigilancia registre su salida. |
| **Salió** | Entrega cerrada. |
| **No se presentó** | No llegó en el día. |
| **Ingreso denegado** | El coordinador denegó el ingreso. |
| **Retiro sin ingreso** | Se retiró sin haber entrado. |
| **Cierre forzado** | El día terminó sin registrar salida: el sistema cerró y liberó la exclusa. |

**Cómo trabaja Almacén:**

1. **Confirmar disponibilidad** (solo tras la verificación de Vigilancia): el almacenero avisa que puede recibir. Elige **Con** o **Sin** ingreso vehicular (una decisión irreversible). *Con* ingreso **reserva la exclusa**.
2. **Cupos:** un almacenero tiene un máximo de entregas simultáneas (hoy 1) y cada empresa del grupo también (hoy 1). Si se alcanza el tope, hay que terminar una antes de iniciar otra. Se puede **ceder/tomar** una reserva y la entrega puede quedar **pausada**.
3. **Coordinación de ingreso vehicular:** un almacenero puede pedir a otro que decida el ingreso del vehículo; el **Coordinador de Almacén** puede decidir por otro.
4. **Iniciar atención**, **detener** (con motivo), **reanudar**, **terminar** (resultado *Conforme* o *Con observación*).
5. **Liberar plazas** de la exclusa cuando una entrega trae varios vehículos.
6. **Cerrar sin atención** una empresa (motivos: no llegó mercadería para esa empresa, rechazada por Almacén, se atenderá en otra entrega, otro con descripción).
7. **Salida anticipada** con motivo obligatorio cuando el vehículo sin ingreso se retira antes de que Almacén termine.

Cada cambio de estado queda registrado en un **historial** (quién, cuándo, de qué estado a cuál).

### 6.9 Despachos en Almacén (atención por despacho)

Es el flujo más reciente y es distinto al de proveedores porque se trabaja **despacho por despacho**:

1. **Iniciar entrega:** el almacenero ve la lista de despachos **agrupada por empresa**, con la misma tabla que se ve en el detalle de la solicitud (cliente, OF/OV, tipo, fecha y franja, estado y prioridad, técnico). Marca los que va a entregar ahora (marcar la empresa marca todos los suyos). Aparece si cada despacho ya fue **enviado a SAP** por el otro sistema o aún no.
2. **Durante la atención**, un coordinador con la licencia correspondiente puede **agregar un despacho de emergencia** (a su nombre, ya despachado, sin revisión de Almacén).
3. **Terminar entrega:** se marcan los que **sí se entregaron** (puede marcar uno que no eligió al iniciar). Para cada uno se confirma la **guía de remisión**:
   - Si el otro sistema ya lo dio por **enviado a SAP**, la guía viene **ya cargada y bloqueada**; se puede corregir con «Editar/corregir código de guía (manual)».
   - Si **aún no figura como enviado**, Almacén escribe la guía a mano: la **serie** de la empresa ya viene puesta (ej. `TS02`, tomada de la configuración del otro sistema) y solo se escribe el **correlativo**; se completa con ceros (`220` → `TS02-00000220`) y una **vista previa** muestra cómo quedará, para compararla con la guía impresa.
   - Una **nota** es obligatoria cuando quedan despachos sin entregar (se guarda como motivo del cierre) o cuando hay despachos no enviados a SAP.
4. Lo que no se marca se cierra como **sin entregar** (no se puede deshacer).
5. Se guardan: quién entregó, cuándo, la guía encontrada, la guía final, si fue corregida y —como referencia para cruzar con SAP— el **DocEntry** y **DocNum** de la guía.

---

## 7. Las pantallas del sistema

El menú lateral se arma por permisos. Estas son todas las pantallas:

| Pantalla | Quién la usa | Para qué |
|---|---|---|
| **Inicio** | Todos | Saludo, mis roles/licencias y mis permisos por sede. |
| **Mis solicitudes** | Solicitantes | Ver, editar, cancelar, reutilizar y seguir el estado de mis solicitudes. |
| **Nueva solicitud** | Solicitantes | Formulario de solicitud (cambia según el tipo). |
| **Solicitudes (bandeja)** | Coordinadores | Bandeja por pestañas: revisar, aprobar, observar, rechazar, corregir emergencias. |
| **Detalle de solicitud** | Varios | Datos, personas, adjuntos, historial, versiones, correos. |
| **Control de accesos** | Vigilancia (y consulta para Coordinación) | Lista del día; verificar, registrar ingreso/salida, checklist, respaldos, desviaciones, registro tardío. |
| **Entregas** | Almacén, coordinación, vigilancia | **Calendario** de entregas (mes/semana/día), tarjetas con estado, filtros, cupos; aquí se atiende. |
| **Historial de Almacén** | Quien tenga la licencia | Quién atendió cada entrega, tiempos, pausas, resultado. Exporta CSV e imprime. |
| **Cupos de atención** | Quien tenga la licencia | Ajustar cupos por empresa y por almacenero. |
| **Documentos de ingreso** | Vigilancia (subir) y consulta | Subir y consultar documentos de equipos/herramientas/guías. |
| **Desviaciones** | Coordinadores | Revisar y dar conformidad; pestañas "Por revisar / Revisadas". |
| **Incidencias** | Vigilancia y coordinadores | Registrar, confirmar o desestimar. |
| **Reporte de accesos** | Coordinación | Filtros, resumen del rango, exportar CSV, imprimir. |
| **Alias de correo** | Quien solicita/aprueba | Listas de correos con nombre propio para reutilizarlas. |
| **Usuarios y roles** | Administrador | Crear y editar usuarios, asignar roles y empresas de almacén, restablecer contraseña. |
| **Personal** | Administrador | Trabajadores de Trianon (áreas, cargos, anexos). |
| **Catálogos** | Administrador / Configuración | Administrar los catálogos y los parámetros del sistema. |
| **Ayuda (bombilla)** | Todos | Manual de la pantalla y ficha técnica. |

**Detalles de uso pensados para el día a día:** iconos automáticos, acciones no disponibles se **ocultan**, buscador compacto (OC, empresa, conductor, placa), tablas que se vuelven tarjetas en celular, modo claro/oscuro, hora del servidor en zona Lima.

---

## 8. Correos, archivos y procesos automáticos

### 8.1 Correos

El sistema prepara avisos HTML con una plantilla sobria. Tipos: **solicitud nueva, editada, observada, aprobada, cancelada, decisión, corrección, persona por aprobar, aviso a Vigilancia, aviso de proveedor, reenvío manual y definir contraseña de usuario.**

- Los correos se **guardan primero en una cola** (con destinatarios, copia, asunto y cuerpo) y se envían después; si falla, se **reintenta** y queda el último error visible.
- Los envíos de una misma solicitud mantienen el **hilo** (mismo asunto, "responder a todos").
- **Por defecto el envío automático está APAGADO** (`CORREO_ENVIO_AUTOMATICO = N`): solo salen los **reenvíos manuales**. Así se evita enviar correos por accidente mientras se prueba.
- Tres modos de envío: **SMTP**, **Simulado** (no envía nada, solo registra) y **Resend** (servicio por internet). Con Resend sin dominio verificado solo entrega a la cuenta dueña; para pruebas existe una dirección de redirección.
- Cada solicitud muestra la **nota del estado de su correo** y el botón «Reenviar correo».

### 8.2 Archivos adjuntos y Google Drive

- Se pueden adjuntar documentos a una solicitud y subir documentos de ingreso (límite por defecto 10 MB).
- Cada archivo guarda su **huella digital** (para detectar alteraciones) y se almacena en la **base de datos** o en **Google Drive**, en subcarpetas por solicitud y por día.
- Si Drive falla, el archivo queda **guardado provisionalmente en la base** y un proceso reintenta trasladarlo; también hay un botón de traslado manual en Catálogos.
- Se pueden **descargar todos los adjuntos** de una solicitud en un ZIP.

### 8.3 Procesos automáticos (trabajan solos en segundo plano)

| Proceso | Qué hace |
|---|---|
| **Envío de correos** | Toma la cola de correos pendientes y los envía (si el envío automático está activo), con reintentos. |
| **Cierre de proveedores** | A la hora de corte, cierra a la fuerza lo que quedó abierto de un día anterior y **libera la exclusa**. |
| **Vencimiento de solicitudes** | Pasa a *Vencida* la solicitud que nadie decidió antes de terminar el último día de la visita (se aplica periódicamente, a la hora de corte). |
| **Traslado a Drive** | Reintenta subir a Google Drive los archivos guardados provisionalmente en la base. |

---

## 9. Parámetros: lo que el administrador puede ajustar

Se cambian desde la pantalla **Catálogos** (sin tocar el programa). Valores actuales por defecto:

| Parámetro | Valor | Qué controla |
|---|---|---|
| `CORREO_ENVIO_AUTOMATICO` | N | Si la app envía sola los avisos por correo. |
| `ATENCION_POR_DESPACHO` | Y | Almacén atiende los despachos uno por uno (si es N, vuelve al flujo por empresa). |
| `DESPACHO_GUIA_MANUAL_OBLIGATORIA` | N | Exigir guía en los despachos hechos a mano. |
| `DESPACHO_PERMITE_SIN_INGRESO_VEHICULAR` | N | Si un despacho puede atenderse sin ingreso vehicular. |
| `PROVEEDOR_PERMITE_SIN_INGRESO_VEHICULAR` | Y | Lo mismo para proveedores. |
| `DESPACHO_SERVICIO_APP_NOMBRE` | Cabify | Nombre que se muestra como "servicio por aplicación". |
| `DESPACHO_SIN_OF:<empresa>` | PT=Y, TA=Y, TE=N, TS=N | Si la empresa puede despachar sin número de OF. |
| `ATENCIONES_SIMULTANEAS_ALMACENERO` | 1 | Entregas que un almacenero puede tener a la vez. |
| `ATENCIONES_SIMULTANEAS_EMPRESA` | 1 | Entregas que una empresa puede atender a la vez. |
| `CUPO_EMPRESA:<código>` | — | Cupo específico de una empresa (reemplaza el general). |
| `EXCLUSA_CAPACIDAD` | 1 | Vehículos dentro de la exclusa a la vez. |
| `PROVEEDOR_HORA_CORTE` | 00:00 | Hora en que se cierra el día operativo de proveedores. |
| `SOLICITUD_HORA_CORTE_VENCIMIENTO` | 00:00 | Hora en que vencen las solicitudes sin decisión. |
| `SOLICITUD_HORAS_ANTICIPACION_APROBAR` | 0 | Horas mínimas de anticipación para aprobar (0 = apagado). |
| `PLACA_OBLIGATORIA` | Y | Si la placa es obligatoria en proveedores. |
| `DOCUMENTO_INGRESO_OBLIGATORIO` | N | Exigir documento de ingreso a quien trae equipos/herramientas (solo marca pendiente). |
| `DOCUMENTO_INGRESO_MAX_MB` | 10 | Tamaño máximo de un documento de ingreso. |
| `INCIDENCIA_POST_SALIDA` | N | Permitir registrar incidencias a quien ya salió. |
| `DASHBOARD_ENTREGAS_MODO` | AMBOS | Qué muestra el calendario: proveedores, despachos o ambos. |

---

## 10. La base de datos: las 68 tablas explicadas

### Cómo está organizada

La información vive en **tres "cajones" (esquemas)**:

| Cajón | Contenido |
|---|---|
| **CAF_GOVERNANCE** ("gobierno") | Lo que es **común a la empresa** y podría servir a otros sistemas: usuarios, trabajadores, empresas del grupo, sedes, áreas, cargos, tipos de documento y licencias. (8 tablas) |
| **TRIANONSATELITAL_CAF_PRODD** ("negocio") | Lo **propio del control de accesos**: solicitudes, ingresos, almacén, desviaciones, correos… Las tablas llevan el prefijo `CAF_` (Control de Accesos). (53 tablas) |
| **TRIANONSATELITAL_DESPACHOS_PRODD** ("espejo de despachos") | Una **copia reducida, solo para consulta**, de lo que el *otro sistema* (de despachos) guarda. En producción **no se copia nada**: se lee directamente de ese sistema por vistas. (7 tablas + 3 vistas) |

### Columnas que casi todas las tablas comparten (se explican una sola vez)

`Eliminado` (Y/N: borrado lógico), `UsuarioID_Create`, `CreateDate` (quién creó y cuándo), `UsuarioID_Update`, `UpdateDate` (quién modificó por última vez y cuándo). **Nada se borra físicamente.**

---

### 10.1 Gobierno (8 tablas, esquema CAF_GOVERNANCE)

| Tabla | Por qué existe | Cómo se usa |
|---|---|---|
| **Catalogo_Empresa_Grupo** | Lista las empresas del grupo (Energo, Power Technology, Ascensores, Sostenible) con su RUC como código. | Se elige como **empresa receptora** de una entrega, como empresa que despacha y como empresa a la que pertenece un trabajador. |
| **Catalogo_Sede** | Lista las sedes (VES, MAG) e indica qué se hace en cada una: ¿aplica cochera? ¿recibe proveedores? ¿hace despachos? | Define qué tipos de solicitud se ofrecen en cada sede y filtra todo el sistema por sede. |
| **Catalogo_Area** | Áreas de la empresa. | Dato de cada trabajador (Personal). |
| **Catalogo_Cargo** | Cargos de la empresa. | Dato de cada trabajador. |
| **Catalogo_Tipo_Documento** | Tipos de documento de identidad (DNI, carné de extranjería, pasaporte…) con su código SUNAT y si requiere aprobación. | Se usa al registrar trabajadores, usuarios y personas externas. |
| **Catalogo_Licencia** | El catálogo de **licencias** (los permisos finos, ej. "Registrar ingresos y salidas"). | Es la base de la seguridad: los roles se arman agrupando licencias. |
| **Personal** | Los **trabajadores de Trianon** (documento, nombre, área, cargo, empresa, correo). | Se elige como **responsable** de una visita y como persona detrás de un usuario. |
| **Usuario** | Las **cuentas de acceso** al sistema (correo, documento, nombre, si está activa). | Quien inicia sesión. Puede ser un trabajador (se vincula a Personal) o un **usuario externo**. |

### 10.2 Seguridad y personalización (8 tablas)

| Tabla | Por qué existe | Cómo se usa |
|---|---|---|
| **CAF_Rol** | Los **roles** del control de accesos (paquetes de licencias con nombre humano). | Se asignan a los usuarios. 20 roles de fábrica. |
| **CAF_Rol_Licencia** | Une cada rol con sus licencias. | Define qué permite cada rol; se ajusta por script, nunca "a mano en el código". |
| **CAF_Usuario_Rol** | Asigna roles a usuarios **por sede**. | Permite que alguien sea coordinador en una sede y solo consulta en otra. |
| **CAF_Usuario_Sesion** | Datos de **seguridad de la cuenta**: contraseña cifrada, si debe cambiarla, enlace de restablecimiento (cifrado y con vencimiento), intentos fallidos, bloqueo, último ingreso. | Inicio de sesión, bloqueo a los 5 intentos, recuperación de contraseña. Se guarda aparte para que **nunca** se devuelva en una lista de usuarios. |
| **CAF_Usuario_Externo** | Marca a un usuario como **externo** y guarda su empresa. | Para cuentas de personas que no son trabajadores de Trianon. |
| **CAF_Usuario_Empresa_Almacen** | Indica **de qué empresas es almacenero** cada usuario. | Un almacenero solo puede confirmar disponibilidad, iniciar, detener y terminar entregas de **sus** empresas. |
| **CAF_Personal_Extension** | Datos propios de control de accesos de un trabajador: **anexo telefónico** por sede. | Se muestra a Vigilancia para ubicar rápido al responsable de la visita. |
| **CAF_Correo_Alias** | **Listas de correos con nombre** que cada usuario guarda para reutilizar. | Al poner correos en copia, se escribe el alias en vez de repetir las direcciones. |

### 10.3 Catálogos del negocio (9 tablas + 2 de apoyo)

Son las **listas administrables** que alimentan los formularios, para que nadie escriba textos libres donde conviene tener opciones fijas.

| Tabla | Por qué existe | Cómo se usa |
|---|---|---|
| **Catalogo_Tipo_Acceso** | Los tipos de ingreso (visita, contratista, proveedor, despacho, interno visitante), si requieren aprobación y si están disponibles. | Primer paso de toda solicitud; define el formulario y el flujo. |
| **Tipo_Acceso_Subtipo** | Los **roles que puede tener cada persona** dentro de un tipo (en Proveedor: transportista, ayudante de descarga; en Despacho: transportista). | Cada persona de la solicitud lleva su subtipo y de él depende su checklist. |
| **Tipo_Acceso_Paso_Aprobacion** | Define **quién aprueba y en qué orden** para cada tipo de acceso (hoy un paso: el coordinador). | Cuando se envía una solicitud, de aquí sale a qué rol le toca decidir. Permite sumar pasos en el futuro sin reprogramar. |
| **Catalogo_Item_Checklist** | Los **puntos de comprobación** de ingreso y salida (¿identidad verificada?, ¿EPP?, ¿guía revisada?), con su etapa, condición y si son críticos. | Es la lista que Vigilancia marca en la puerta. |
| **Tipo_Acceso_Item_Checklist** | Dice **qué ítems aplican a qué tipo (y subtipo)** de acceso. | Para que un proveedor no vea preguntas de un contratista y viceversa. |
| **Catalogo_Zona_Acceso** | Las **zonas** de cada sede (oficinas, almacén general, producto terminado, esclusa vehicular…) con su tipo (administrativa u operativa) y si exigen SCTR y EPP. | El solicitante elige a qué zonas va; si son operativas, el checklist exige SCTR y EPP. |
| **Catalogo_Motivo_Visita** | Lista de **motivos** (presentación comercial, auditoría, servicio de contratista, entrega de proveedor, despacho de productos, otro…). | Se elige al crear la solicitud. |
| **Catalogo_Tipo_Incidencia** | Tipos de incidencia (hurto, robo, uso no autorizado, daño, otro). | Se elige al registrar una incidencia. |
| **Catalogo_Tratamiento_Desviacion** | Tratamientos posibles de una desviación (liberación, regularización, restricción, denegatoria, retención del elemento, otro), indicando si aplican al ingreso o a la salida y su resultado. | El coordinador elige uno al revisar una desviación. |

Además, dos tablas pequeñas de apoyo:

| Tabla | Por qué existe | Cómo se usa |
|---|---|---|
| **CAF_Tipo_Documento_Regla** | Reglas de **longitud y formato** de cada tipo de documento (ej. el DNI exige 8 números). | Valida el documento al registrar una persona, en pantalla y en la base. |
| **CAF_Motivo_Sin_Atencion** | Motivos por los que Almacén **cierra una empresa sin atenderla**. | Se elige al usar «Cerrar sin atención». |

### 10.4 La solicitud (la pieza central; 14 tablas)

| Tabla | Por qué existe | Cómo se usa |
|---|---|---|
| **CAF_Solicitud** | **El corazón del sistema:** una fila por solicitud (código, sede, tipo, solicitante, responsable, fecha y franja prevista, empresa visitante, motivo, estado, versión, decisión del coordinador y todos los datos propios de proveedor y despacho: OC, OF, OV, transporte, placa, contacto, empresa destino, etc.). Es la tabla más ancha (47 columnas). | Todo lo demás cuelga de ella. Mis solicitudes, bandeja del coordinador, calendario y reportes la leen. |
| **CAF_Solicitud_Persona** | Las **personas que ingresarían** bajo esa solicitud, con el estado de cada una (esperada, dentro, salió, denegada, no se presentó), la aprobación de cada una, si trae equipos o herramientas, horas reales de ingreso y salida, subtipo y si es la principal. | Aprobación **por persona**, control en portería y el reporte. Una solicitud con 3 personas tiene 3 filas. |
| **CAF_Persona_Externa** | El **registro único** de cada persona externa (documento, nombre, última visita). | Se crea la primera vez y se **reutiliza** en solicitudes futuras (autocompleta). Evita tener a la misma persona escrita de varias formas. |
| **CAF_Solicitud_Decision** | El **historial de decisiones** por persona y por paso de aprobación (aprobada, observada, rechazada, mensaje, quién y cuándo, si sigue vigente). | Permite ver la ruta de aprobación completa y reconstruir qué se decidió y cuándo. |
| **CAF_Solicitud_Version** | Una **fotografía** (texto JSON) de la solicitud en el momento de cada aprobación. | Si luego se edita la solicitud, se conserva lo que realmente fue aprobado. Para auditoría. |
| **CAF_Solicitud_Dia** | Los **días y horas** de la visita (una solicitud puede abarcar varios días; origen: solicitud o extensión). | Calendario, vencimiento y control de "hoy". |
| **CAF_Solicitud_Zona** | Las **zonas** que la visita pretende recorrer. | De aquí sale si el checklist pide SCTR y EPP. |
| **CAF_Solicitud_Empresa** | Las **empresas receptoras** de una entrega de proveedor (de 1 a 4). | Cada una se atiende por separado en Almacén y define quién puede actuar. |
| **CAF_Solicitud_Copia_Correo** | Los correos **en copia** de la solicitud. | Se agregan al enviar los avisos. |
| **CAF_Solicitud_Transportista** | Los **conductores y ayudantes** de una entrega de proveedor o despacho (empresa transportista, RUC, placa, marca, licencia). | Vigilancia valida placa y persona; Almacén ve el vehículo y conductor. |
| **CAF_Empresa_Transporte** | **Catálogo de empresas de transporte** (RUC único y nombre). | Se sugiere al llenar una solicitud nueva y evita duplicar la misma empresa escrita distinto. |
| **CAF_Solicitud_Adjunto** | Los **documentos adjuntos** de la solicitud (nombre, tipo, tamaño, huella digital, contenido o referencia a Drive y su estado de traslado). | Se ven y descargan desde el detalle; se incluyen en correos. |
| **CAF_Solicitud_Ingreso_Vehicular** | Los **pedidos de ingreso vehicular** entre almaceneros (quién pide, a quién, estado: pendiente, confirmada, rechazada, retirada, y si decidió el coordinador). | Cuando un almacenero necesita que otro (o el coordinador de Almacén) decida si el vehículo entra. |
| **CAF_Evento** | **Bitácora general** de acciones sobre solicitudes, incidencias y personas externas (qué acción, sobre qué, quién, cuándo, detalle). | Auditoría. Es de **solo escritura**: nadie la edita ni la borra. |

### 10.5 La operación en puerta y en Almacén (5 tablas)

| Tabla | Por qué existe | Cómo se usa |
|---|---|---|
| **CAF_Solicitud_Operacion** | El **estado "físico"** de la entrega (programado, en espera, ingreso, en atención, recepcionado, salió…) con todas sus marcas de tiempo y responsables: llegada, ingreso, inicio de atención, recepción y resultado, salida, programación, **disponibilidad** (y su cancelación), con/sin vehículo y último aviso de salida. | Calendario de Entregas y botones de cada tarjeta. Separa lo "administrativo" (la solicitud) de lo "operativo" (el camión en la puerta). |
| **CAF_Solicitud_Operacion_Evento** | **Historial** de cada cambio de estado operativo (de qué a qué estado, quién, cuándo, resultado, observación). | Línea de tiempo del Historial de Almacén y evidencia ante cualquier reclamo. |
| **CAF_Solicitud_Atencion** | La **atención por empresa** (una fila por solicitud y empresa): estado (pendiente, en atención, detenida, atendida, cerrada sin atención), quién inició y terminó, resultado, motivo de detención, motivo de cierre sin atención y, en despachos, **cuántos despachos se entregaron de cuántos** con el motivo y la nota del cierre parcial. | Permite que una entrega con 2 empresas se atienda en tiempos distintos y que cada una cierre con su propio resultado. |
| **CAF_Exclusa** | El **recurso único "exclusa"** de cada sede: qué solicitud la tiene reservada, desde cuándo y quién la ocupó. | Evita que dos entregas usen la exclusa a la vez; se reserva al confirmar disponibilidad y se libera al terminar o por el cierre forzado. |
| **CAF_Parametro** | Los **parámetros** configurables del sistema (clave, valor, descripción). | Sección 9 de este documento. Se cambian en pantalla, con validación por clave. |

### 10.6 Portería, respaldos y documentos de ingreso (6 tablas)

| Tabla | Por qué existe | Cómo se usa |
|---|---|---|
| **CAF_Registro_Acceso** | El **registro de cada ingreso o salida** de cada persona: tipo de movimiento, resultado (ingresa, restringido, no ingresa, sale…), hora del hecho, **si fue registro tardío**, hora real en que se anotó en el sistema, vigilante y observación. | Es el **corazón del control físico** y la fuente principal del reporte. |
| **CAF_Registro_Checklist** | Qué **ítems del checklist** se marcaron y si cumplieron, por cada registro de acceso. | Detalle exacto de lo verificado; si un ítem crítico no cumple, se abre una desviación. |
| **CAF_Respaldo** | Los **documentos que sustentan** equipos o herramientas (G-FSCA-009, guía de remisión o guía manual G-FSCA-010), con número, fecha y vigilante. | Se exige antes de dejar entrar con equipos; sin respaldo se rechaza. |
| **CAF_Respaldo_Persona** | A **qué personas** cubre cada respaldo (un solo respaldo puede amparar a un grupo). | Evita repetir el mismo documento por cada persona. |
| **CAF_Documento_Ingreso** | **Archivos** que sube Vigilancia (tipo: equipos, herramientas, guía, otro) con su huella digital, tamaño y ubicación (base o Drive). | Consulta posterior por coordinadores y Almacén; si el parámetro lo exige, marca pendiente. |
| **CAF_Documento_Ingreso_Persona** | A **qué personas** corresponde cada documento de ingreso. | Para saber qué persona trajo qué. |

### 10.7 Desviaciones e incidencias (3 tablas)

| Tabla | Por qué existe | Cómo se usa |
|---|---|---|
| **CAF_Desviacion** | Cada **desviación**: código, registro de acceso en el que ocurrió, descripción, coordinador consultado, tratamiento elegido, detalle, resultado (ingresa, ingresa restringido, no ingresa, sale, sale reteniendo elemento), estado (por revisar / revisada) y la **conformidad** posterior con su comentario. | Mantiene trazable por qué se dejó pasar o no a alguien pese a un incumplimiento. |
| **CAF_Incidencia** | Cada **incidencia**: código, sede, tipo, fecha del hecho, zona y lugar, descripción, quién la registró (vigilancia o coordinador), estado (registrada, confirmada, desestimada) y la decisión con su sustento. | Registro formal de hechos graves. Una desestimada o confirmada **debe** tener decisor y fecha. |
| **CAF_Incidencia_Persona** | **Personas involucradas** en cada incidencia. | Una incidencia puede afectar a varias personas. |

### 10.8 Correo (2 tablas; el alias de correo está en 10.2)

| Tabla | Por qué existe | Cómo se usa |
|---|---|---|
| **CAF_Correo_Pendiente** | La **cola de correos**: tipo, solicitud, destinatarios, copia, asunto, cuerpo, estado (pendiente, enviado, error), intentos, último error, fecha de envío y reserva temporal para que dos procesos no envíen el mismo correo. | El envío automático y el reenvío manual leen de aquí; se ve el estado en cada solicitud. |
| **CAF_Correo_Adjunto** | Los **adjuntos de cada correo** en cola. | Para que los correos lleven los documentos de la solicitud. |

### 10.9 Despachos dentro del control de accesos (4 tablas)

| Tabla | Por qué existe | Cómo se usa |
|---|---|---|
| **CAF_Solicitud_Despacho** | **Cada despacho de la lista** de una solicitud de despacho. Guarda de dónde viene (**S** = traído del otro sistema, **M** = escrito a mano), su código, OF/OV, cliente, proyecto, tipo, prioridad, estado, fecha y franja requerida, **técnico**, almacén y dirección; y todo lo de Almacén: si fue **seleccionado** al iniciar, si fue **despachado**, quién y cuándo, la **guía encontrada**, la **guía final**, si fue **corregida**, si fue **agregado durante la atención** (y por quién), y el **DocEntry/DocNum de SAP**. | Es la lista que Almacén marca al iniciar y terminar, y la evidencia de qué salió y con qué guía. **Es una copia al momento de traerlo**: así la solicitud conserva lo aprobado aunque el otro sistema cambie después. |
| **CAF_Despacho_Config_Empresa** | **Configuración de despacho por empresa**: transportes permitidos, transporte predeterminado, modo (manual / buscar / ambos) y prefijo del código. | Ordena el formulario según cada empresa. |
| **CAF_Despacho_Correlativo_Manual** | Contador **por empresa y año** para numerar los despachos escritos a mano. | Para que cada despacho manual tenga un código único (ej. `SD-PT-2026-M0001`: prefijo de la empresa, año y número). |
| **CAF_Despacho_Empresa_Equiv** | **Equivalencia** entre las empresas del control de accesos y las del sistema de despachos (distinto número de identificación). | Permite leer los despachos y la serie de guías de la empresa correcta. **Solo guarda identificadores, jamás credenciales.** |

### 10.10 Espejo del sistema de despachos (7 tablas + 3 vistas, esquema TRIANONSATELITAL_DESPACHOS_PRODD)

> **Muy importante:** en el sistema real (HANA) estas tablas **ya existen y las administra otro sistema**. El control de accesos **no las escribe**: solo las lee. Aquí existen en versión reducida únicamente para poder probar sin conectarse al sistema real. Ninguna se crea en HANA desde este proyecto.

| Tabla | Por qué existe | Cómo se usa |
|---|---|---|
| **DSP_Solicitud** | Las **solicitudes de despacho** del otro sistema (44 columnas: cliente, OF/OV, proyecto, técnico, prioridad, estado, fecha y franja, dirección, ubicación…). | De aquí se buscan los despachos para agregarlos a una solicitud. |
| **DSP_Operacion_SAP** | Los **documentos enviados a SAP** por el otro sistema (tipo OIGE/OWTR/ODLN, estado OK o ERROR, DocEntry, DocNum, serie y correlativo). | Se usa para saber si un despacho ya fue **enviado a SAP** y cuál es su **guía**. |
| **DSP_CFG_Serie** | La **configuración de series de guía por empresa** (ej. `TS02-09`, tipo de documento, motivo SUNAT, activa). | Para que, al escribir una guía a mano, la **serie** ya venga puesta y solo se escriba el correlativo. |
| **Catalogo_Tipo_Despacho** | Tipos de despacho (Ventas, etc.). | Descripción en la lista. |
| **Catalogo_Subcategoria** | Subcategorías del despacho (Ventas-Instalación…). | Descripción en la lista. |
| **Catalogo_Tipo_Transporte** | Tipos de transporte del otro sistema. | Referencia para el formulario. |
| **Despacho_Franja_Horaria** | Franjas horarias de entrega (por ejemplo 10:00–11:00). | Se muestra la franja de cada despacho. |

**Las tres vistas (consultas ya armadas, de solo lectura):**

| Vista | Qué entrega |
|---|---|
| **V_CAF_Despacho** | Los despachos con sus datos de lectura. |
| **V_CAF_Despacho_Envio** | **Una fila por despacho** con su estado de envío calculado en el momento: **ENVIADO** (tiene guía emitida y sin errores), **ERROR** o **PENDIENTE**; el número de guía y el DocEntry/DocNum de la guía. |
| **V_CAF_Despacho_Serie** | La serie de guía de cada empresa (documento `OIGE`, activa). |

---

### 10.11 Resumen: cuántas tablas por tema

| Tema | Tablas |
|---|---|
| Gobierno (empresa, sede, área, cargo, documento, licencia, personal, usuario) | 8 |
| Seguridad y personalización | 8 |
| Catálogos del negocio y reglas | 11 |
| Solicitud y aprobación | 14 |
| Operación en puerta y Almacén (incluye parámetros) | 5 |
| Portería, respaldos y documentos | 6 |
| Desviaciones e incidencias | 3 |
| Correo | 2 |
| Despachos en el control de accesos | 4 |
| Espejo del sistema de despachos | 7 |
| **Total** | **68** *(el conteo agrupa cada tabla en un solo tema)* |

---

## 11. Cómo está construido (versión sencilla) e integraciones

### 11.1 Las "capas" del sistema

Piense en un restaurante:

| Capa | Equivale a | Qué hace |
|---|---|---|
| **Pantallas (web)** | El salón y la carta | Lo que ve el usuario: formularios, tablas, botones. |
| **Controladores** | El mesero | Recibe el pedido de la pantalla y lo pasa adelante. |
| **Servicios** | El jefe de sala | Coordina, pero **no inventa reglas**. |
| **Repositorios** | El encargado de bodega | Es quien pide los datos a la base. |
| **Procedimientos almacenados (en la base de datos)** | La cocina | **Aquí viven las reglas del negocio**: validar, guardar, decidir. Hay más de 370. |
| **Base de datos** | La despensa | Donde se guarda todo. |

**Ventaja:** si las reglas están en la base de datos, cualquier pantalla futura (o un sistema en SAP) las respeta igual. Ningún código fuera de la base de datos escribe consultas SQL.

**Tecnología:** aplicación web **ASP.NET Core (.NET 10)** con páginas Razor y JavaScript sencillo (sin frameworks pesados); base de datos **PostgreSQL** (piloto) con destino **SAP HANA**.

### 11.2 Integraciones

| Con qué | Cómo | Estado |
|---|---|---|
| **Sistema de despachos / SAP** | **Solo lectura**: el control de accesos lee de las vistas qué despachos existen, si ya fueron enviados a SAP, su guía y la serie por empresa. Nunca escribe en ese sistema ni en SAP. | En el piloto se simula con el espejo. **La vista real en HANA debe crearla el administrador de base de datos.** |
| **Correo** | SMTP, Simulado o Resend. | Funcionó con Gmail/SMTP en pruebas; Resend preparado. |
| **Google Drive** | Almacén de archivos con subcarpetas por solicitud y día. | Programado; **nunca se probó contra Drive real**. |
| **Render + Neon + Resend** | Despliegue de prueba en la nube (Docker, base PostgreSQL, correo). | Preparado y documentado; **nunca desplegado ni verificado contra los servicios reales**. |
| **SAP HANA** | Destino final de la base de datos. | Pendiente: las diferencias PostgreSQL → HANA están anotadas en un documento de equivalencias. |

### 11.3 Cómo se prueba

Existen **suites de pruebas automáticas en la base de datos** (decenas de archivos `PRUEBAS_FASE1_*`, cerca de 2.000 comprobaciones en total) que se ejecutan sobre una base nueva y deben quedar todas en verde después de cada cambio. Ejemplos recientes: Hito 1 = 143, Despacho = 130, Escritura = 1.102, Búsqueda de despachos = 75, Espejo de despachos = 32.

También existen **datos de demostración** (usuarios, solicitudes, despachos y entregas listas para probar en Almacén) que se cargan y limpian con scripts; son **solo para pruebas locales**.

---

## 12. Estado actual: qué está probado, qué no y qué sigue

### 12.1 Qué está hecho (resumen)

- Solicitudes de los cuatro tipos, con aprobación por persona, observaciones, rechazos, versiones, reutilización y vencimiento automático.
- Portería completa: verificación (individual y en grupo), ingreso, checklist, respaldos, registro tardío, salida.
- Desviaciones e incidencias con su revisión por el coordinador.
- Reporte de accesos con exportación e impresión.
- Almacén de proveedores: disponibilidad, cupos, exclusa con capacidad, atención por empresa, detener/reanudar, cierre sin atención, ingreso vehicular coordinado, historial.
- **Almacén de despachos por despacho** (nuevo): iniciar con casillas, agregar despachos de emergencia, terminar con guía de remisión con serie de la empresa, vista previa de la guía y referencia a DocEntry/DocNum.
- Correos con cola, reintentos, reenvío manual y alias.
- Archivos adjuntos con Google Drive y respaldo provisional en base.
- Usuarios, roles, licencias, catálogos y parámetros administrables.
- Ayuda por pantalla (manual y ficha técnica).

### 12.2 Qué se probó y qué no (honestidad)

| Área | Probado | Pendiente de probar |
|---|---|---|
| **Base de datos (reglas, SP)** | Sí, en PostgreSQL, con suites automáticas en una base nueva. | Su traducción a HANA. |
| **Compilación de la web** | Sí (0 errores) en las últimas entregas. | — |
| **Pantallas en navegador** | Sí, el flujo de Almacén de despachos (iniciar, agregar, terminar, guía con serie) se recorrió en navegador. | Recorrido completo de **todas** las pantallas por **todos** los roles en navegador; Vigilancia de despachos de extremo a extremo; vista en celular de «Agregar despacho» y de los campos de guía. |
| **DocEntry/DocNum** | La vista los devuelve (probado en la base). | Que se guarden al terminar un despacho **ya enviado** (se verificó solo el caso "aún no enviado"). |
| **Correo real** | Pruebas con Gmail/SMTP y modo simulado. | Resend, dominio verificado y envío automático en uso real. |
| **Google Drive real** | — | Subida y traslado reales. |
| **Despliegue (Render + Neon)** | — | Nunca verificado contra los servicios reales. |
| **SAP HANA** | — | Las vistas del espejo deben crearse allí; el piloto no ha tocado HANA. |

### 12.3 Pendientes y decisiones abiertas

- **DBA (HANA):** crear la vista `V_CAF_Despacho_Serie` sobre `DSP_CFG_Serie` y actualizar `V_CAF_Despacho_Envio` con las columnas `DocEntry_Guia` y `DocNum_Guia`.
- **Decisión del usuario:** evaluar si conviene **conservar** DocEntry/DocNum en el control de accesos o basta con un identificador que relacione los esquemas (no se quiere información redundante de otro sistema).
- **Mejora pendiente:** botón para **ajustar la selección** de despachos *durante* la atención (la opción existe en el servidor, pero no tiene botón); **bloqueo a nivel de base de datos** de las acciones antiguas por empresa cuando la atención es por despacho; mostrar el **nombre** de quien agregó un despacho (hoy solo se guarda su identificador).
- **Datos del otro sistema:** 61 operaciones de envío traen serie pero no correlativo (a confirmar con el responsable de ese sistema); algunos textos del espejo muestran caracteres mal codificados.
- **Planificado, no hecho:** tabla hija de documentos (OC/OF/OV) para estadísticas y pegado múltiple desde Excel; correcciones del coordinador sobre personas de solicitudes aprobadas en más escenarios; hilo de correo ampliado; tiempo real en el calendario; "No se presentó" automático; pantalla para la hora de corte; plantillas de correo de despacho.
- **Traducción a HANA:** guía de equivalencias en `Docs_BD/EQUIVALENCIAS_POSTGRESQL_HANA.md` (por ejemplo, `SPLIT_PART` debe pasar a `SUBSTR_BEFORE`).

### 12.4 Dónde está cada cosa (para quien retome el proyecto)

| Qué | Dónde |
|---|---|
| Código de la aplicación | `src/` (solución `ControlAccesos.slnx`) |
| Scripts de base de datos (tablas, datos base) | `Docs_Modulos/HITO_02…/00_BD/NN_*.sql` (hasta el 75) |
| Procedimientos y pruebas | `…/00_BD/SP_*.sql` y `PRUEBAS_FASE1_*.sql` |
| Datos de demostración | `…/00_BD/DATOS_DEMO_*.sql` (y `LIMPIAR_DEMO_*.sql`) |
| Todas las decisiones (D-001 en adelante) | `Docs_Modulos/ARRANQUE_PASO1/DECISIONES_ARRANQUE.md` |
| Contexto vivo | `Docs_Cerebro/WORKING_CONTEXT.md` |
| Estado general y próximos pasos | `ESTADO_PROYECTO.md`, `PROXIMOS_PASOS.md` |
| Equivalencias PostgreSQL → HANA | `Docs_BD/EQUIVALENCIAS_POSTGRESQL_HANA.md` |
| Guías de correo y despliegue | `Docs_Modulos/ARRANQUE_PASO1/GUIA_CORREO.md`, `GUIA_DESPLIEGUE_RENDER_NEON_RESEND.md` |
| Reconstruir la base | `restaurar_bd.ps1` (Windows) o `scripts/restaurar_bd.sh` (Linux) |

> **Aviso de seguridad:** ninguna contraseña, clave de API, cadena de conexión ni credencial de Google Drive o Neon se documenta ni se guarda en el repositorio. Viven en variables de entorno o en los paneles de cada servicio.
