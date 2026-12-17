# Fase 1: inventario estructural y de rutinas (solo lectura)

Fecha: 2026-12-10. Fuente: base `accesos_prueba_f3` (reconstruida desde cero con `restaurar_bd.ps1`) y el código del repositorio. Datos en `datos/`: `tablas.csv`, `rutinas.csv`, `fk.csv`, `rutinas_sin_consumidor.txt`.

**Limitaciones del método (leer antes de las conclusiones):** la clasificación de rutinas usa el nombre; «tablas tocadas» y «llama a» se detectan por coincidencia de texto en la definición; «sin consumidor» busca el nombre literal en el C# y en otras rutinas, así que un nombre construido dinámicamente no se vería. Es evidencia para investigar, no una orden de borrar.

## 1. Tablas (57)
- **Ninguna tabla huérfana:** las 57 son usadas por al menos una rutina.
- **Relaciones:** 63 claves foráneas. Seis tablas sin ninguna relación declarada: `CAF_Correo_Alias`, `CAF_Despacho_Config_Empresa`, `CAF_Empresa_Transporte`, `CAF_Evento`, `CAF_Parametro`, `CAF_Usuario_Empresa_Almacen`. Cuatro son de configuración o bitácora y es esperable. **A revisar:** `CAF_Usuario_Empresa_Almacen` (vincula usuario y empresa; si su usuario vive en el otro schema, la relación depende solo de la aplicación) y `CAF_Despacho_Config_Empresa`.
- **Borrado lógico y auditoría:** se aplican a todas las tablas salvo `CAF_Evento` y `CAF_Solicitud_Operacion_Evento` (esta última sin columnas de auditoría). Son tablas de eventos de solo anexar, así que la excepción es razonable. El estándar universal no tiene excepciones para catálogos estáticos; está pendiente decidir si conviene (Fase 4).

## 2. Rutinas (370: 157 procedimientos y 213 funciones)
- **Tamaño:** 14 598 líneas de SQL en total. 244 rutinas tienen 40 líneas o menos; 103 entre 41 y 100; 18 entre 101 y 200; solo **5 superan las 200 líneas**. El diseño es de grano fino, no de monolitos. Las más grandes: `SOLICITUD_EDITAR_DATOS` (350 líneas), `SOLICITUD_CREAR` (290), `PROVEEDOR_CALENDARIO` (143, toca 12 tablas).
- **Distribución por módulo (prefijo):** 70 funciones auxiliares `CAF_FN_*`, 54 de solicitud, 46 de proveedor, 18 de tipo de acceso, 13 de correo, 10 de portería, 9 de documentos de ingreso, 8 de desviación, 7 de incidencia y el resto catálogos (6 cada uno aprox.).
- **Reutilización sana:** `ERP_CAF_FN_USUARIO_TIENE_PERMISO` la usan 59 rutinas, `ERP_CAF_EVENTO_REGISTRAR` 27, `ERP_CAF_FN_PERMISO_ENTREGA` 25 y `ERP_CAF_PARAMETRO_VALOR` 17. La validación de permisos y la bitácora están centralizadas, no repetidas.
- **Lectura frente a escritura:** 72 de lectura (listar/detalle), 59 de escritura CRUD y 236 «otras» (flujos, reglas, reportes y auxiliares). El CRUD repetitivo no es la mayoría.

## 3. Hallazgos concretos
| # | Hallazgo | Categoría provisional | Acción propuesta |
|---|---|---|---|
| H1 | **Existen 3 triggers activos** (`TR_CAF_Solicitud_Persona_Subtipo`, `TR_CAF_Solicitud_Transportista_Subtipo`, `TR_CAF_Solicitud_Empresa_Principal`) y funciones `TRG_*`. La regla del proyecto dice «sin triggers» por compatibilidad con HANA. | Riesgo / incoherencia con la norma | Decidir: pasar su lógica a las rutinas que escriben esas tablas, o registrar una excepción documentada. Si no se migra a HANA, la urgencia baja. |
| H2 | **14 rutinas `ERP_*` sin consumidor** en el C# ni en otras rutinas, aunque tienen pruebas: `PROVEEDOR_DISPONIBILIDAD_CONFIRMAR`/`_CANCELAR` (el flujo actual usa atención por empresa), `CATALOGO_PERMISO_LISTAR`, `LICENCIA_PERMISO_ASIGNAR`, `LICENCIA_PERMISO_LISTAR_POR_PADRE`, `PERSONAL_BUSCAR`, `PERSONAL_DETALLE_POR_DOCUMENTO`, `PERSONAL_ELIMINAR`, `TIPO_ACCESO_ITEM_CHECKLIST_AGREGAR`/`_QUITAR`/`_LISTAR_POR_PADRE`, `USUARIO_AUTENTICACION_POR_DOCUMENTO`, `USUARIO_ELIMINAR`, `USUARIO_LICENCIA_VERIFICAR`. | Posible código muerto: investigar antes de modificar | Confirmar una por una si es un resto de un flujo anterior o una pieza de una pantalla aún no hecha; las confirmadas muertas se retiran junto con sus pruebas. |
| H3 | La lógica de negocio está concentrada en pocas rutinas grandes (5 de más de 200 líneas, 15 de más de 8 000 caracteres). | Justificado, pero mejorable | Revisar si se pueden partir en pasos con nombre sin añadir objetos innecesarios (Fase 4). |
| H4 | 70 funciones auxiliares `CAF_FN_*`: unas 17 % de todas las rutinas. | A revisar | Comprobar si hay auxiliares casi iguales que se puedan unificar. |

## 4. Respuestas provisionales a las dudas del texto de evaluación
- **¿370 rutinas son demasiadas?** Por sí solo el número no es un defecto: la mayoría son pequeñas, están reutilizadas y el CRUD repetitivo es minoría. Lo que sí merece revisión: los 3 triggers, las 14 rutinas sin consumo y las 5 rutinas muy grandes.
- **¿57 tablas son fragmentación innecesaria?** Con este inventario no hay tablas huérfanas ni aparentemente duplicadas; falta la revisión funcional (Fase 4) de las tablas hijas de `CAF_Solicitud` (`_Dia`, `_Zona`, `_Empresa`, `_Version`, `_Operacion*`).
- **Pendiente (no se pudo concluir):** duplicación entre rutinas parecidas, ubicación de reglas en SQL frente a C# y volumen/índices. Son las Fases 2 a 4.
