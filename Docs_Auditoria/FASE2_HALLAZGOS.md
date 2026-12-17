# Fase 2: capas .NET y web (revisión independiente + verificación)

Fecha: 2026-12-10. Solo lectura. Dos revisores con contexto limpio (sin las conclusiones de la Fase 1) revisaron el backend C# y la web; **cada hallazgo importante se verificó después contra el código**. Estado de cada uno: VERIFICADO, REFUTADO, PARCIAL o SIN VERIFICAR.

## 1. Veredicto
Las dos capas son proporcionadas para un sistema de este tamaño. No hay problema arquitectónico grave. Los servicios `Srv_*` aportan (try/catch, log, traducción de códigos del SP a `Result`) y no son simples reenvíos; las 76 interfaces son parte del patrón declarado de DI; los 12 catálogos repetidos los genera un script; la web usa `textContent` y un único `CAF.pedir`. Lo que queda son mejoras baratas y algunos riesgos a decidir.

## 2. Hallazgos verificados
| # | Hallazgo | Estado | Categoría |
|---|---|---|---|
| F1 | 73 de 74 POST llevan `[ValidateAntiForgeryToken]`; la excepción es la página de error, correcta. No hay filtro global, así que una acción nueva podría olvidarlo. | VERIFICADO | Correcto; mejora barata: filtro global |
| F2 | Los modales se cierran con un clic en el fondo (`caf.js`, evento `mousedown`), y pueden perder lo escrito en un formulario largo. | VERIFICADO | Mejorable |
| F3 | Cinco pantallas (catálogos, personal, incidencias, desviaciones, alias) no deshabilitan el botón al guardar. El efecto real (doble registro) **no está comprobado**. | VERIFICADO el hecho; efecto SIN VERIFICAR | Riesgo: investigar en pruebas funcionales |
| F4 | Los mensajes de excepción se devuelven al usuario (`Fail(ex.Message)`, más de 200 sitios; 335 coincidencias con un patrón amplio); pueden exponer texto interno de la base. Algunos servicios (adjuntos, archivos) ya devuelven un mensaje genérico, así que el criterio es inconsistente. | PARCIAL (cifra y alcance por precisar) | Riesgo |
| F5 | El «retener» del envío de correo (`HV_Retener_Segundos`) solo retrasa por antigüedad; **no hay bloqueo ni estado «en proceso»**. Dos instancias de la aplicación, o un reinicio con solape, podrían tomar el mismo correo y duplicarlo. Con una sola instancia no ocurre. | VERIFICADO (el SP no tiene `FOR UPDATE`/estado de toma) | Riesgo |
| F6 | Si el correo se envía pero falla marcarlo como enviado, solo se registra un log y la siguiente vuelta puede reenviarlo. | SIN VERIFICAR (informe del revisor) | Riesgo aceptable, documentar |
| F7 | Sincronizar roles y licencias de un usuario son varios pasos sin transacción; un fallo a medias deja un conjunto parcial. Dos administradores pueden pisarse. | SIN VERIFICAR | Riesgo bajo con ~12 usuarios; un SP que reciba la lista completa lo resuelve |
| F8 | Límites de archivo repetidos en 3 sitios (validador C#, procesador de correos, SP) y en `RequestSizeLimit`: cambiar uno exige tocar todos. | SIN VERIFICAR en detalle | Mejorable |
| F9 | Cookie de sesión con `SecurePolicy = SameAsRequest`: tras un proxy HTTPS podría salir sin `Secure`. | SIN VERIFICAR en despliegue | Riesgo: comprobar al desplegar |
| F10 | `ISrv_Auth.TienePermisoAsync` no se llama desde ningún sitio. | VERIFICADO | Código muerto |
| F11 | `comun.js` (1 065 líneas) mezcla muchos dominios; 4 exportaciones sin uso externo (`chipAtraso`, `chipFranja`, `fechaVisita`, `SOL.el`); `CAF.sePuedeVer` se exporta sin uso externo (se usa internamente). | VERIFICADO (la afirmación «nadie la llama» sobre `sePuedeVer` era incorrecta) | Mejorable |
| F12 | El token antifalsificación se lee en 4 sitios; `usuarios.js` usa `window.confirm` nativo. | VERIFICADO (token: según el revisor) | Menor |
| F13 | Autorización de adjuntos y reenvío delegada al SP: `ADJUNTO_OBTENER` documenta que valida «si el usuario puede verlo». | PARCIAL (solo leí la cabecera del SP) | A confirmar en pruebas funcionales |
| F14 | Un permiso quitado no surte efecto hasta que el usuario vuelve a iniciar sesión (los permisos van en la cookie, vigencia de 8 h). | SIN VERIFICAR | Documentar; aceptable a esta escala |

## 3. Hallazgo REFUTADO
- **«Secretos versionados en git» (el revisor lo marcó como importante).** No es así: las cadenas de conexión usan marcadores `{CAF_DB_CLAVE}`, los campos `Clave` están vacíos y ninguna de las 3 versiones históricas de `appsettings.Local.json` ni las de `appsettings.json` contiene valores sensibles (comprobado por patrones, sin mostrar valores; no es un escaneo exhaustivo). **Sí queda una higiene pendiente:** `appsettings.Local.json` está versionado y no figura en `.gitignore`, de modo que si alguien escribe ahí una clave real, se subiría al repositorio.

## 4. Acciones propuestas (ninguna aplicada; requieren aprobación)
**Prioridad A: baratas y de buen retorno**
1. Filtro global `AutoValidateAntiforgeryToken` (F1).
2. No cerrar el modal por clic en el fondo cuando hay un formulario (F2).
3. Mensaje genérico al usuario y detalle solo en el log (F4), en un único punto.
4. Añadir `appsettings.Local.json` a `.gitignore` y sacarlo del índice sin borrar el archivo local (higiene del §3). *Toca git: requiere confirmación expresa.*
5. Confirmar o corregir el doble envío con las pruebas funcionales y, si procede, bloquear el botón en un único helper (F3).

**Prioridad B: decidir**
6. Bloqueo de toma en el envío de correos (F5) y comprobar que los SP de cierre y vencimiento son idempotentes: importante antes de cualquier despliegue con más de una instancia.
7. SP único para sincronizar roles/licencias (F7).
8. Centralizar los límites de tamaño de archivo (F8).
9. Cookie `Secure` siempre y cabeceras reenviadas al desplegar (F9).

**Prioridad C: limpieza cuando se toque el área**
10. Retirar `TienePermisoAsync` y las exportaciones sin uso (F10, F11); `CAF.token()` y modal en lugar de `confirm` (F12); extraer de `comun.js` el bloque de correos.

**No tocar:** fusionar Srv con Repo, el generador de catálogos y el patrón de interfaces.

## 5. Límites de esta fase
No se revisaron los SP (reglas y autorización por solicitud), ni la concurrencia entre dos usuarios sobre la misma solicitud, ni todas las acciones frente a sus vistas. Esto pasa a las pruebas funcionales y a la Fase 4. Tampoco se compiló ni se ejecutó nada.
