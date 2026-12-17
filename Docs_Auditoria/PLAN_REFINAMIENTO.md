# Plan de refinamiento: introspección y pruebas funcionales

Fecha: 2026-12-10. Estado: Fase 1 hecha; el resto, pendiente de aprobación. Regla general: **todo es de solo lectura hasta que el usuario apruebe una lista clasificada de cambios.**

## Contexto aportado por el usuario (decide qué importa)
- Sistema **nuevo**, sin importar datos; empieza limpio (solo usuarios y permisos).
- Uso interno: ~12 usuarios en total, hasta ~15 simultáneos (exagerando), hasta ~15 solicitudes por día. Vigilancia máx. 2 simultáneos; coordinador 1 a 2; Almacén hasta 5. Flujos frecuentes: despacho y proveedores.
- HANA es una **posibilidad**, no un hecho.
- Consecuencia: el rendimiento es un riesgo mínimo; el criterio dominante es la **mantenibilidad y proporcionalidad**. Al no haber datos que migrar, simplificar el esquema es más barato ahora que después.

## Fases
1. **Inventario estructural y de rutinas** (solo lectura). HECHA: ver `FASE1_HALLAZGOS.md` y `datos/`.
2. **Capas .NET y web.** HECHA: ver `FASE2_HALLAZGOS.md`. Servicios que solo reenvían, código muerto, repetición en C# y JS, ubicación de cada regla, manejo de errores, transacciones y concurrencia. Parte de esta revisión la hará un **subagente con contexto limpio** (sin las conclusiones previas) para tener una segunda opinión independiente; sus hallazgos se verifican antes de aceptarlos.
3. **Eficiencia (comprobación corta).** Carga descartable de ~5 años de uso (~27 000 solicitudes) y `EXPLAIN ANALYZE` de las consultas críticas (listados, calendario, disponibilidad de plazas, filtros de borrado lógico).
4. **Proporcionalidad.** Cada hallazgo se clasifica: correcto / mejorable / complejidad innecesaria / problema de arquitectura / riesgo a investigar. Se responde: «si se reconstruyera con los mismos requisitos, ¿se haría igual?». Se estima el costo real de portar a HANA.
5. **Informe y decisión.** Recomendaciones priorizadas; el usuario decide; cada cambio sigue el flujo normal con sus pruebas.

## Pruebas funcionales (en paralelo)
- Recorrido **manual** por Claude en el navegador, con matriz escrita de escenarios por rol (solicitante, coordinador, vigilancia, almacén, administrador) y por flujo (visita, contratista, proveedor, despacho), con resultado y evidencia por caso.
- Casos de borde y seguridad: acciones sin permiso por URL directa, doble clic/doble envío, concurrencia de dos vigilantes, estados límite (vencida, observada, cancelada con gente dentro), cupos.
- Automatización (Playwright) solo para ~10 flujos críticos y **solo si el usuario aprueba instalar el paquete**.
