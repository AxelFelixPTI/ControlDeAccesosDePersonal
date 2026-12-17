# Entrega · Mudanza a «solo personas» (rama `mudanza`)

## Qué cambia
El sistema queda reducido a personas: visitante externo, contratista, visitante interno y personal interno. Sin proveedor, despacho, almacén, exclusa ni cupos. Detalle: `ESTADO_PROYECTO.md`, `Docs_Cerebro/DECISIONES_MUDANZA.md`, `Docs_Documentacion/PLAN_MUDANZA_SISTEMA_PERSONAS.md`.

## Cómo levantar una base local
1. Base nueva y pruebas: `./restaurar_bd.ps1 -Database <base> -DbUser <usuario> -Crear` (PowerShell) o, en una base remota vacía, `DATABASE_URL=... ./scripts/restaurar_bd.sh`.
2. Aplica 3 scripts de base (`01_ESQUEMA_BASE`, `02_SEED_BASE`, `03_SEED_DEMO_USUARIOS`), carga las rutinas y corre las suites (`restaurar_bd.ps1`; `-SinPruebas` las omite).
3. Usuarios demo (solo local; ver cabecera del `03_`): cámbielos o elimínelos antes de datos reales.
4. Contraseñas, claves de API y cadenas de conexión van en variables de entorno o user-secrets; nunca en archivos del repo.

## Probado / no probado
Ver `ESTADO_PROYECTO.md` §3: compilación sin errores, 13 suites SQL en verde sobre PostgreSQL 18, portería probada en navegador. No probado: PostgreSQL 14–16 con la línea base, correo real, despliegue en Render/Neon.
