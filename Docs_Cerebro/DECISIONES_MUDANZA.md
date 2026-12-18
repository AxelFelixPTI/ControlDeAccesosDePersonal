# DECISIONES_MUDANZA.md · numeración reiniciada

Decisiones de la mudanza a «solo personas» (rama `mudanza`). La numeración empieza de nuevo en D-001. Las decisiones D-001…D-288b del sistema completo siguen en `Docs_Modulos/*/DECISIONES_*.md` y en la rama `claude/mejoras-control-accesos`; no se reutilizan aquí.

| N.º | Fecha | Decisión |
| --- | --- | --- |
| D-001 | 2026-12 | Alcance: solo personas (visitante externo, contratista, visitante interno, personal interno de la sede). Sale todo lo de mercadería: proveedor, despacho, almacén, exclusa, cupos, transporte y el espejo `TRIANONSATELITAL_DESPACHOS_PRODD`. |
| D-002 | 2026-12 | El resultado se copia limpio (sin historial) a un repositorio nuevo privado. La rama `claude/mejoras-control-accesos` queda intacta con el sistema completo. Nada se publica sin confirmación. |
| D-003 | 2026-12 | Se mantienen los nombres `CAF_` y el esquema `TRIANONSATELITAL_CAF_PRODD`. |
| D-004 | 2026-12 | Sin «rol atómico» ni permisos más finos: solo se quitan los roles y licencias de mercadería (quedan 6 roles y 15 licencias). |
| D-005 | 2026-12 | Sin integración con sistemas biométricos o de terceros; solo una columna futura «origen del registro» (hoy «manual»). |
| D-006 | 2026-12 | Personal interno: 3 modos de control por sede (1 solo casos especiales, 2 registro de todos, 3 apagado). Se implementa en F5, después de validar el recorrido con Vigilancia y la Coordinadora. |
| D-007 | 2026-12 | Método de poda: de arriba hacia abajo (menú/JS, controladores, servicios/repositorios/DTO, procedimientos, tablas, demos y documentación), compilando y pasando las suites en cada paso. |
| D-008 | 2026-12 | Poda de BD: script idempotente probado sobre una copia, y luego línea base nueva (3 scripts: esquema, semilla, usuarios demo) generada con `pg_dump`. Los scripts `NN_` 01–76 desaparecen; la numeración arranca de cero. |
| D-009 | 2026-12 | Las rutinas de portería en grupo pasan a `ERP_CAF_PORTERIA_VERIFICAR_GRUPO` y `ERP_CAF_PORTERIA_SALIDA_GRUPO`; se elimina la salida anticipada (era de proveedor). |
| D-010 | 2026-12 | El cierre del día del contratista (`ERP_CAF_CONTRATISTA_CIERRE_DIA`) lo dispara `ERP_CAF_SOLICITUD_VENCER` (cada minuto); antes lo hacía el cierre de proveedor. |
| D-011 | 2026-12 | Suites SQL: se retiran las de mercadería, se deriva `PRUEBAS_FASE1_PERSONAS.sql` de la antigua ESCRITURA y el resto se adapta a las firmas nuevas. Pendiente: rehacer la de checklist de administración. |
| D-012 | 2026-12-17 | Los formularios vigentes son G-FSCA-009 (equipos) y G-FSCA-010 (guía manual); los códigos del procedimiento G-PSCA-002 son un error tipográfico. |
| D-013 | 2026-12-17 | La ficha de visita G-FSCA-011 sigue vigente como ítem especial del checklist del visitante externo; el archivo escaneado se adjunta en «Documentos de ingreso». |
| D-014 | 2026-12-17 | Las zonas restringidas son **referenciales**: el sistema no verifica el acceso por zona; lo supervisa Vigilancia en persona. |
| D-015 | 2026-12-17 | Ingreso fuera de horario: licencia aparte para jefes de área; el jefe registra la solicitud (se asume aprobada por él) y sigue el flujo hacia Coordinación. Se implementa en F5. Pendiente precisar el papel de Coordinación. |
| D-016 | 2026-12-17 | El permiso de salida dentro del horario laboral queda fuera del alcance por ahora. |
| D-017 | 2026-12-17 | Practicantes: figuran en la base de trabajadores con sede asignada; entran como interno visitante. Personal temporal: según su naturaleza, uno de los tipos de ingreso existentes. |
| D-018 | 2026-12-17 | Equipos de la empresa (no personales): sin regla propia; según lo que sea, se adecúan a la guía manual, el formato de equipos o una guía de remisión. No se construye control de activos (G-PSCA-001). |
| D-019 | 2026-12-17 | Cierre forzado: si Vigilancia no registra una salida, se cierra automáticamente a las 23:59 del día del ingreso, como hoy con el contratista, para no bloquear el próximo ingreso. Se extiende en F5 a visitante externo, interno visitante y personal interno (modo 2). |
| D-020 | 2026-12-17 | VES arranca en el **modo 1** de control del personal interno (solo casos especiales); el administrador puede cambiarlo por sede. |
| D-021 | 2026-12-17 | Ayudas por zona en F5, sin rastreo: zonas autorizadas destacadas en la tarjeta de Vigilancia, pantalla de consulta con la tabla de responsables por zona, ítem de checklist de ingreso «se informó a la persona qué zonas tiene autorizadas», y la incidencia existente si se la ve fuera de su zona. |
| D-022 | 2026-12-17 | Ingreso fuera de horario: el jefe de área registra la solicitud (licencia aparte) y se asume aprobada por él, pero **Coordinación decide igual** (aprobar, observar o rechazar); la aprobación del jefe no la reemplaza. Corrige el «solo aviso» propuesto en D-015. |
| D-023 | 2026-12-18 | F5a, sede de pertenencia: cada trabajador tiene una sede **principal** (la que ya existía en `CAF_Personal_Extension`) y puede tener **sedes adicionales** (`CAF_Personal_Sede_Adicional`, borrado lógico). Sirve para el personal de ambas sedes (VES y Magdalena). |
| D-024 | 2026-12-18 | F5a, modo de control del personal interno por sede en tabla propia `CAF_Sede_Config` (no en `CAF_Parametro`, que es global): 1, 2 o 3; sede sin fila cuenta como modo 1; VES y MAG arrancan en 1. Se edita en Administración · Catálogos. Por ahora solo se guarda: lo leerán el interno visitante (F5b) y el registro rápido (F5g). |
| D-025 | 2026-12-18 | F5a, origen del registro: columna `CAF_Registro_Acceso.Origen_Registro` (por defecto `MANUAL`, sin integraciones). **El registro diario de personal interno (modo 2, F5g) se deja para el final y puede descartarse: por eso F5a NO crea ninguna de sus tablas.** Si se construye, irán en un script propio (`NN_*.sql`) y tablas separadas, para poder descartarlas sin tocar el núcleo. |
