# F3 · Inventario de la poda de base de datos (mudanza a «solo personas»)

Estado: en curso. Decisión del usuario: **podar la BD en una base de prueba, regenerar la línea base (F4) y escribir una suite reducida nueva** (no recortar las suites antiguas).

## 1. Rutinas que se borran por completo (104)

```
ERP_CAF_ALMACEN_EMPRESA_LISTAR
ERP_CAF_ATENCION_ASEGURAR
ERP_CAF_ATENCION_CUPO_MOTIVO
ERP_CAF_ATENCION_DESPACHO_AGREGAR
ERP_CAF_ATENCION_DESPACHO_INICIAR
ERP_CAF_ATENCION_DESPACHO_LISTAR
ERP_CAF_ATENCION_DESPACHO_SELECCION
ERP_CAF_ATENCION_DESPACHO_TERMINAR
ERP_CAF_ATENCION_FINALIZAR
ERP_CAF_ATENCION_LISTAR
ERP_CAF_ATENCION_MULTI
ERP_CAF_ATENCION_VALIDAR
ERP_CAF_DESPACHO_BUSCAR_DIA
ERP_CAF_DESPACHO_BUSCAR_OF
ERP_CAF_DESPACHO_BUSCAR_VALIDAR
ERP_CAF_DESPACHO_CONFIG_GUARDAR
ERP_CAF_DESPACHO_CONFIG_LISTAR
ERP_CAF_DESPACHO_EQUIV_GUARDAR
ERP_CAF_DESPACHO_ITEMS_GUARDAR
ERP_CAF_DESPACHO_ITEM_LISTAR
ERP_CAF_DESPACHO_ITEM_QUITAR
ERP_CAF_DESPACHO_MODO_GUARDAR
ERP_CAF_DESPACHO_MODO_LISTAR
ERP_CAF_DESPACHO_RESUMEN_SINCRONIZAR
ERP_CAF_EMPRESA_TRANSPORTE_BUSCAR
ERP_CAF_EMPRESA_TRANSPORTE_REGISTRAR
ERP_CAF_FN_ATENCION_ACTIVAS
ERP_CAF_FN_ATENCION_AUTORIZADO
ERP_CAF_FN_ATENCION_DESPACHO_ACTIVA
ERP_CAF_FN_ATENCION_ESTADO
ERP_CAF_FN_ATENCION_INICIO
ERP_CAF_FN_ATENCION_PUEDE_CERRAR_SIN
ERP_CAF_FN_CUPO_ALMACENERO_LIMITE
ERP_CAF_FN_CUPO_ALMACENERO_MOTIVO
ERP_CAF_FN_CUPO_EMPRESA
ERP_CAF_FN_CUPO_OCUPA
ERP_CAF_FN_CUPO_VALOR
ERP_CAF_FN_DESPACHO_DATOS_VALIDAR
ERP_CAF_FN_DESPACHO_MODO
ERP_CAF_FN_DESPACHO_SIN_OF_PERMITIDO
ERP_CAF_FN_DESPACHO_TRANSPORTES
ERP_CAF_FN_DESPACHO_TRANSPORTE_RESOLVER
ERP_CAF_FN_EMPRESA_TRANSPORTE_VALIDAR
ERP_CAF_FN_ES_PROVEEDOR
ERP_CAF_FN_ES_TRANSPORTISTA
ERP_CAF_FN_EXCLUSA_CAPACIDAD
ERP_CAF_FN_EXCLUSA_RESERVAS
ERP_CAF_FN_PROVEEDOR_DATOS_VALIDAR
ERP_CAF_FN_PROVEEDOR_VALIDAR
ERP_CAF_FN_TRANSPORTISTA_VALIDAR
ERP_CAF_MOTIVO_SIN_ATENCION_LISTAR
ERP_CAF_PROVEEDOR_ATENCION_EVENTOS
ERP_CAF_PROVEEDOR_ATENCION_RESUMEN
ERP_CAF_PROVEEDOR_ATENDER
ERP_CAF_PROVEEDOR_ATENDER_EMPRESA
ERP_CAF_PROVEEDOR_ATENDER_EMPRESAS
ERP_CAF_PROVEEDOR_AVISOS_SALIDA
ERP_CAF_PROVEEDOR_CALENDARIO
ERP_CAF_PROVEEDOR_CERRAR_SIN_ATENCION
ERP_CAF_PROVEEDOR_CIERRE_DIA
ERP_CAF_PROVEEDOR_CUPOS
ERP_CAF_PROVEEDOR_DETENER_EMPRESA
ERP_CAF_PROVEEDOR_DETENER_EMPRESAS
ERP_CAF_PROVEEDOR_DISPONIBILIDAD_MODO
ERP_CAF_PROVEEDOR_DISPONIBILIDAD_PLAZAS
ERP_CAF_PROVEEDOR_EXCLUSA_ESTADO
ERP_CAF_PROVEEDOR_HISTORIAL_ALMACEN
ERP_CAF_PROVEEDOR_INGRESO_FISICO
ERP_CAF_PROVEEDOR_INGRESO_VALIDAR
ERP_CAF_PROVEEDOR_INGRESO_VEH_ESTADO
ERP_CAF_PROVEEDOR_INGRESO_VEH_LISTAR
ERP_CAF_PROVEEDOR_INGRESO_VEH_RESPONDER
ERP_CAF_PROVEEDOR_INGRESO_VEH_RETIRAR
ERP_CAF_PROVEEDOR_INGRESO_VEH_SOLICITAR
ERP_CAF_PROVEEDOR_MOVER
ERP_CAF_PROVEEDOR_PLAZAS_LISTAR
ERP_CAF_PROVEEDOR_PLAZA_LIBERAR
ERP_CAF_PROVEEDOR_PORTERIA_POST
ERP_CAF_PROVEEDOR_PROGRAMAR
ERP_CAF_PROVEEDOR_REANUDAR_EMPRESA
ERP_CAF_PROVEEDOR_REANUDAR_EMPRESAS
ERP_CAF_PROVEEDOR_RECALCULAR
ERP_CAF_PROVEEDOR_RECEPCION
ERP_CAF_PROVEEDOR_RECEPCION_EMPRESA
ERP_CAF_PROVEEDOR_RECEPCION_EMPRESAS
ERP_CAF_PROVEEDOR_REGLA
ERP_CAF_PROVEEDOR_RESERVA_CEDER
ERP_CAF_PROVEEDOR_RESERVA_TOMAR
ERP_CAF_PROVEEDOR_RESPONSABLES
ERP_CAF_PROVEEDOR_RETIRO_PERSONAS
ERP_CAF_PROVEEDOR_RETIRO_SIN_INGRESO
ERP_CAF_PROVEEDOR_SINCRONIZAR
ERP_CAF_PROVEEDOR_VEHICULOS_LISTAR
ERP_CAF_SOLICITUD_CREAR_DESPACHO
ERP_CAF_SOLICITUD_CREAR_PROVEEDOR
ERP_CAF_SOLICITUD_DESPACHO_DATOS_GUARDAR
ERP_CAF_SOLICITUD_PROVEEDOR_DATOS_GUARDAR
ERP_CAF_SOLICITUD_TRANSPORTE_RUC_GUARDAR
ERP_CAF_SOLICITUD_TRANSPORTISTAS
ERP_CAF_SOLICITUD_TRANSPORTISTA_QUITAR
TEST_CAF_PROVEEDOR_DISPONIBILIDAD_CANCELAR
TEST_CAF_PROVEEDOR_DISPONIBILIDAD_CONFIRMAR
TRG_CAF_Solicitud_Transportista_Sutipo
﻿ERP_CAF_ALMACEN_EMPRESA_GUARDAR
```

## 2. Tablas que se borran

CAF_Despacho_Config_Empresa, CAF_Despacho_Correlativo_Manual, CAF_Despacho_Empresa_Equiv, CAF_Empresa_Transporte, CAF_Exclusa, CAF_Motivo_Sin_Atencion, CAF_Solicitud_Atencion, CAF_Solicitud_Despacho, CAF_Solicitud_Transportista, CAF_Usuario_Empresa_Almacen y todo el esquema TRIANONSATELITAL_DESPACHOS_PRODD (Catalogo_Tipo_Despacho, Catalogo_Tipo_Transporte, Despacho_Franja_Horaria).

## 3. Rutinas compartidas que hay que recortar a mano (23)

ARCHIVO_CARPETA_SOLICITUD, FN_ATENDIDO_POR*, FN_DISPONIBLE*, FN_PORTERIA_PERMISO (ya rescatada), PORTERIA_INGRESO_REGISTRAR, PORTERIA_ITEMS_APLICABLES, PORTERIA_NO_SE_PRESENTO_MARCAR, PORTERIA_REGLA_MOVIMIENTO, PORTERIA_SALIDA_REGISTRAR, SOLICITUD_CANCELAR, SOLICITUD_CREAR (19 k caracteres), SOLICITUD_EDITAR_DATOS (24 k), SOLICITUD_PERSONA_AGREGAR_EMERGENCIA, SOLICITUD_PERSONA_RETIRAR, SOLICITUD_PERSONA_RETIRAR_EMERGENCIA, SOLICITUD_PERSONA_SUBTIPO_ASIGNAR, SOLICITUD_RECALCULAR, SOLICITUD_VIGILANCIA_LISTAR (*se borran con sus archivos).

Además: PROVEEDOR_VERIFICAR_GRUPO y PROVEEDOR_SALIDA_GRUPO (se conservan, a renombrar PORTERIA_*_GRUPO y limpiar de «verificada/almacén listo»).

## 4. Rutinas rescatadas de los archivos de mercadería

Ya están en `SP_CAF_COMUN_ALL.sql` (HITO_02): FN_ES_SOLICITANTE, FN_PERMISO_TIPO, FN_PORTERIA_PERMISO, FN_SUBTIPO_PERSONA, FN_USUARIO_NOMBRE, PARAMETRO_VALOR, PARAMETRO_LISTAR, PARAMETRO_GUARDAR (solo claves de personas).

## 5. Pendiente

1. Recortar las 23 rutinas compartidas y las columnas de mercadería de CAF_Solicitud / CAF_Solicitud_Persona / Catalogo_*; 2. script de poda sobre una base de prueba; 3. ajustar Repo/DTO a las firmas nuevas; 4. quitar roles, licencias, parámetros, motivos y tipos PROVEEDOR/DESPACHO; 5. suite reducida; 6. exportar línea base (F4).

## 6. Avance (2.ª tanda)

Recortados y cargados sin error en `accesos_prueba_m1` (solo se probó que compilan; aún no hay suites):
`SP_CAF_SOLICITUD_ALL` (CREAR sin 6 parámetros de proveedor: empresa destino, RUC, dirección, marca, licencia y conductor principal; EDITAR_DATOS sin 5; CANCELAR sin sincronizar proveedor), `SP_CAF_SOLICITUD_BASE_ALL`, `SP_CAF_SOLICITUD_PERSONA_ALL` (AGREGAR_EMERGENCIA sin los 7 parámetros de conductor), `SP_CAF_SUBTIPO_ALL`, `SP_CAF_ARCHIVO_DRIVE_ALL`.

Pendiente de recortar (cambian columnas devueltas, así que obligan a tocar Repo/DTO a la vez):
`SP_CAF_PORTERIA_ALL` (REGLA_MOVIMIENTO, INGRESO/SALIDA_REGISTRAR, NO_SE_PRESENTO_MARCAR, ITEMS_APLICABLES), `SP_CAF_SOLICITUD_LECTURA_ALL` (DETALLE y VIGILANCIA_LISTAR devuelven columnas de mercadería), `SP_CAF_SOLICITUD_TIPO_INGRESO_ALL`, `SP_CAF_SOLICITUD_VIGILANCIA_APROBADAS`, `SP_CAF_CORREO_PLANTILLA_ALL`, `SP_CAF_CONTRATISTA_FRANJA_ALL` (cierre de día), `SP_CAF_PROVEEDOR_GRUPO_ALL` (conservar solo VERIFICAR_GRUPO y SALIDA_GRUPO), `SP_CAF_SOLICITUD_EMPRESAS_ALL` (borrar), y tabla `CAF_Solicitud_Operacion` (operación de proveedor; no estaba en la lista de tablas).
Ojo: las firmas antiguas de CREAR/EDITAR/AGREGAR_EMERGENCIA siguen existiendo en `accesos_prueba_m1` junto a las nuevas; el script de poda debe borrar por nombre todas las versiones.

## 7. Avance (3.ª y 4.ª tanda) — SQL terminado

- Todas las rutinas compartidas recortadas; `PROVEEDOR_VERIFICAR_GRUPO` y `PROVEEDOR_SALIDA_GRUPO` pasan a `PORTERIA_*_GRUPO` (archivo `SP_CAF_PORTERIA_GRUPO_ALL.sql`, sin salida anticipada).
- `ERP_CAF_SOLICITUD_VENCER` dispara el cierre de día del contratista (antes lo hacía el cierre de proveedor).
- `76_PODA_MERCADERIA.sql`: idempotente; borra rutinas por nombre, 14 tablas (incl. `CAF_Solicitud_Operacion`, `CAF_Solicitud_Empresa`, `CAF_Solicitud_Ingreso_Vehicular`), el esquema espejo, columnas de `CAF_Solicitud` y `Catalogo_Sede`, tipos PROVEEDOR/DESPACHO, motivos, subtipos, parámetros, 14 licencias y 13 roles. Se probó dos veces seguidas sobre una copia.
- Borrados los SP, demos y suites de mercadería. Los scripts `NN_` 17–75 se conservan hasta F4 (la base nueva los reemplazará por un esquema único).
- Base nueva con `restaurar_bd.ps1 -Crear`: sin errores. Suites en verde: HITO0 61/61, HITO1 143/143, CORREO_ALIAS 18/18, PERMISOS 45/45 (ahora 15 licencias), ROLES 30/30, **PERSONAS 409/409** (nueva, derivada de la antigua ESCRITURA: bitácora, crear, decidir, corregir, emergencias, editar, cancelar, contratista, adjuntos y Drive).
- Suites adaptadas y devueltas a su carpeta (ver ESTADO_PROYECTO). Hallazgo: `ERP_CAF_SOLICITUD_CREAR_CONTRATISTA` seguía llamando a `ERP_CAF_SOLICITUD_CREAR` con la firma vieja (error 500); corregido.
- Sin probar aún: portería (ingreso/salida/grupo) y el cierre del contratista desde el vencimiento, ni la web en navegador tras estos cambios.

## 8. F4 — línea base nueva

- Los 76 scripts `NN_` antiguos se reemplazaron por 3 (en `HITO_00_01.../00_BD`): `01_ESQUEMA_BASE.sql` (pg_dump del esquema de una base podada, sin rutinas ERP_/TEST_; conserva el disparador de integridad `TRG_CAF_Solicitud_Persona_Subtipo`), `02_SEED_BASE.sql` (catálogos, roles, licencias, tipos, pasos, checklist, parámetros; ajusta las claves generadas) y `03_SEED_DEMO_USUARIOS.sql` (8 usuarios ficticios). El historial anterior queda en la rama `claude/mejoras-control-accesos`.
- `76_PODA_MERCADERIA.sql` ya no existe: la base nace sin mercadería.
- Verificado: base vacía + 01 + 02 + 03 sin error; `restaurar_bd.ps1 -Crear` completo en 6 s con todas las suites en verde (HITO0 61/61, HITO1 143/143, CORREO_ALIAS 18/18, PERMISOS 45/45, PERSONAS 409/409, ROLES 30/30). 47 tablas.
- Los scripts de base se generan con pg_dump 18 sobre PostgreSQL 18; no se probaron aún en PostgreSQL 14-16 (el filtro quita las líneas `SET transaction_timeout`, propias de 17+).
- Pendiente: `Docs_BD/` (export por schema) sigue siendo el del sistema completo; hay que regenerarlo. Y `scripts/restaurar_bd.sh` no se revisó.
