# Working context · Control de Accesos (solo personas)

Actualizado: 2026-12-17 · rama `Develop` (base `main`)

## Dónde estamos
- Mudanza a «solo personas» hecha hasta F4; cierre de poda (F6) en curso. El detalle vive en `ESTADO_PROYECTO.md` y `PROXIMOS_PASOS.md`; las decisiones, en `DECISIONES_MUDANZA.md` (D-001 en adelante).
- 2026-12-17: suite `PRUEBAS_FASE1_CHECKLIST_ADMIN.sql` rehecha (crea su propio tipo `PRB_TIPO` con dos subtipos) y reincorporada al restaurador: **14 suites**. `INDICE_CODIGO.md` regenerado. Documentos depurados (`CLAUDE.md`).
- Ayuda técnica regenerada (`tecnica.js`: 19 pantallas, 267 rutinas). Pendiente: validar el recorrido con Vigilancia y la Coordinadora; luego F5.

## Cosas a tener presente
- El seed deja ítems de checklist heredados de mercadería sin tipo asignado (`ING_PLACA`, `SAL_PROVEEDOR_DOCUMENTOS`, `SAL_DESPACHO_GUIA`, `SAL_AYUDANTE_VERIFICADO`); inofensivos, pero conviene revisarlos en una limpieza del seed.
- `render.yaml` apunta a la rama `main-remoto-desarrollo-estable`, que no existe aquí; revisar antes de desplegar. No se tocó Render.
- Historia del sistema completo: `HISTORIAL_SISTEMA_COMPLETO.md`.
