// Detalle de una solicitud propia: datos, personas con sus acciones, historial. Los botones se muestran u ocultan
// según las banderas «puede...» que calcula la base de datos; cuando no se puede, se explica por qué.
(function () {
    'use strict';
    var raiz = document.getElementById('caf-det');
    if (!raiz) return;
    var el = CAF.el, d = raiz.dataset, id = Number(d.id);
    var s = null, op = null;
    var cab = document.getElementById('d-cab'), caja = document.getElementById('d-personas'), hist = document.getElementById('d-historial');

    function opciones() { return op ? Promise.resolve(op) : SOL.cargarOpciones(d.urlOpciones).then(function (o) { op = o; return o; }); }
    function refrescar(msg) { return cargar().then(function () { if (msg) CAF.aviso(msg); }); }

    // Ejecuta una acción POST y vuelve a cargar; en error deja el texto dentro del modal.
    function accion(url, body, errorNodo, cerrar, ok) {
        return CAF.pedir(url, { method: 'POST', body: body }).then(function (r) {
            if (!r.success) { if (errorNodo) errorNodo.textContent = SOL.errores(r); else CAF.aviso(SOL.errores(r), 'warn'); return; }
            if (cerrar) cerrar();
            refrescar(typeof ok === 'function' ? ok(r) : ok);
        });
    }

    // ── Cabecera ─────────────────────────────────────────────────────────────────────────────
    function pintarCab() {
        cab.textContent = '';
        var acc = [];
        if (s.puedeEditar) acc.push(CAF.btn({ icono: 'editar', texto: 'Editar datos', clase: 'btn-sm', onclick: editarDatos }));
        else if (s.motivoNoEditar) acc.push(el('span', { class: 'field-h', text: s.motivoNoEditar }));
        var franjaVigente = s.dias && s.dias.length && s.esPropia !== false && (s.estado === 'APROBADA' || s.estado === 'APROBADA_PARCIAL');
        if (franjaVigente) acc.push(CAF.btn({ href: d.urlNueva + '?reutilizar=' + s.id, icono: 'calendario-mas', texto: 'Ampliar plazo', titulo: 'Ampliar plazo (solicitud nueva)', clase: 'btn-sm' }));
        else if (s.puedeReutilizar) acc.push(CAF.btn({ href: d.urlNueva + '?reutilizar=' + s.id, icono: 'reutilizar', texto: 'Reutilizar', titulo: 'Reutilizar con una fecha nueva', clase: 'btn-sm' }));
        acc.push(CAF.btn({ icono: 'reenviar', texto: 'Reenviar correo', titulo: 'Reenviar correo con el estado actual', clase: 'btn-sm', onclick: function () { SOL.reenviarCorreo({ solicitudId: id, urlReenviar: d.urlReenviar, urlSugerir: d.urlSugerir }, cargar); } }));
        if (s.puedeCancelar) acc.push(CAF.btn({ icono: 'cancelar', texto: 'Cancelar solicitud', clase: 'btn-sm btn-danger-o', onclick: cancelar }));
        else if (s.estado !== 'CANCELADA' && s.motivoNoCancelar) acc.push(el('span', { class: 'field-h', text: s.motivoNoCancelar }));
        cab.appendChild(el('div', { class: 'det-h' }, [el('h2', { text: s.codigo }), SOL.chipTipo(s.tipoCodigo, s.tipo), SOL.chipEstado(s.estado),
            s.codigoOrigen ? el('span', { class: 'field-h', text: 'basada en ' + s.codigoOrigen }) : null, el('div', { class: 'acc acc-r' }, acc)]));
        var notaC = SOL.notaCorreo(s.correoEstado); if (notaC) cab.appendChild(notaC);   // D-254
        var avisoP = SOL.avisoPlazo(s); if (avisoP) cab.appendChild(avisoP);   // D-251
        if (s.estado === 'CANCELADA' && s.motivoCancelacion) cab.appendChild(el('div', { class: 'aviso a-info', text: 'Motivo de la cancelación: ' + s.motivoCancelacion }));
        if (s.observacionCoordinador && s.observadas) cab.appendChild(el('div', { class: 'aviso a-warn', text: 'Coordinación: ' + s.observacionCoordinador }));
        var dl = el('dl', { class: 'dl' });
        var c = s.tipoCodigo === 'CONTRATISTA';
        var filas = [['Tipo de ingreso', s.tipo || '—'], (c && s.dias && s.dias.length) ? ['Días de trabajo (' + s.dias.length + ')', s.dias.map(function (x) { return SOL.fechaLarga(x.fecha) + (x.origen === 'EXTENSION' ? ' (ampliado)' : ''); }).join(', ') + ' · ' + SOL.textoHoras(s.dias[0].desde, s.dias[0].hasta) + ' · ' + s.sede] : [c ? 'Servicio' : 'Visita', SOL.fechaLarga(s.fecha) + ' · ' + s.hora + ' · ' + s.sede],
            [c ? 'Empresa contratista' : 'Empresa', s.empresa || '—']];
        if (c) {
            filas.push(['Actividad(es)', s.motivoDetalle || '—'], ['Área de trabajo', (s.zonas || '—') + (s.areaDetalle ? ' — ' + s.areaDetalle : '')],
                ['Contacto', (s.contactoNombre || '—') + ' · ' + (s.contactoTelefonos || '—')], ['Correos de contacto', s.contactoCorreos || '—']);
        } else {
            filas.push(['Motivo', (s.motivo || '—') + (s.motivoDetalle ? ' — ' + s.motivoDetalle : '')], ['Zonas', s.zonas || '—']);
        }
        if (s.tipoCodigo !== 'INGRESO_FUERA_HORARIO') filas.push([s.tipoCodigo === 'CONTRATISTA' ? 'Responsable designado del área usuaria' : 'Responsable de atención', s.responsableFicha ? [s.responsable, s.responsableFicha] : (s.responsable || '—') + (s.responsableArea ? ' (' + s.responsableArea + ')' : '')]);
        if (s.cochera) filas.push(['Cochera', 'Sí · placa ' + (s.placa || '—')]);
        filas.push(['Detalles adicionales', s.observaciones || '—'], ['Correos en copia', s.copias || '—']);
        filas
            .forEach(function (x) { dl.appendChild(el('dt', { text: x[0] })); dl.appendChild(Array.isArray(x[1]) ? el('dd', {}, x[1].map(function (t) { return el('div', { text: t }); })) : el('dd', { text: x[1] })); });
        cab.appendChild(dl);
        if (s.exigeSctr || s.exigeEpp) cab.appendChild(el('div', { class: 'aviso a-warn', text: 'Vigilancia verificará ' + [s.exigeSctr ? 'el SCTR' : '', s.exigeEpp ? 'el uso de EPP' : ''].filter(Boolean).join(' y ') + ' al ingreso.' }));
    }

    function editarDatos() {
        opciones().then(function (o) {
            if (!o) return;
            return o;
        }).then(function (o) {
            if (!o) return;
            var f = SOL.formDatos(o, d.urlResponsables, s, 'editar'), error = el('p', { class: 'field-e' });
            var cuerpoM = el('div', { class: 'stack' }, [
                s.autorizadas ? el('div', { class: 'aviso a-warn', text: 'Si cambia la fecha, la hora, la empresa, el motivo o las zonas, las personas ya autorizadas vuelven a quedar pendientes de aprobación.' }) : null,
                f.nodo, error]);
            CAF.modal('Editar datos de la visita', cuerpoM, [
                { texto: 'Cancelar', onclick: function (c) { c(); } },
                {
                    texto: 'Guardar cambios', tipo: 'primary', onclick: function (c) {
                        var e = f.validar(); if (e) { error.textContent = e; return; }
                        accion(d.urlEditar + '?id=' + id, f.leer(), error, c, function (r) { return r.data && r.data.reenviadas ? 'Datos guardados. Las personas se enviaron de nuevo a aprobación.' : 'Datos guardados.'; });
                    }
                }
            ], 'ancho');
        });
    }

    function cancelar() {
        var motivo = el('textarea', { rows: '2', maxlength: '300', placeholder: 'Motivo (opcional)' }), error = el('p', { class: 'field-e' });
        CAF.modal('Cancelar solicitud', el('div', { class: 'stack' }, [
            el('p', { text: '¿Cancelar la solicitud ' + s.codigo + '? Sus invitados ya no podrán ingresar con ella.' }),
            s.autorizadas ? el('div', { class: 'aviso a-warn', text: 'Tiene ' + s.autorizadas + ' persona(s) ya autorizada(s): se les quitará la autorización.' }) : null, motivo, error]), [
            { texto: 'Volver', onclick: function (c) { c(); } },
            { texto: 'Cancelar solicitud', tipo: 'primary', onclick: function (c) { accion(d.urlCancelar, { solicitudId: id, motivo: motivo.value }, error, c, 'Solicitud cancelada.'); } }
        ]);
    }

    // ── Personas ─────────────────────────────────────────────────────────────────────────────
    function nota(p) {
        if (p.aprobacion === 'APROBADA') return SOL.textoIngreso(p.estado) || ('Autorizada' + (p.aprobadoPor ? ' por ' + p.aprobadoPor : ''));
        if (p.aprobacion === 'OBSERVADA') return 'Coordinación pidió corregir: ' + (p.mensaje || '');
        if (p.aprobacion === 'RECHAZADA') return 'Motivo del rechazo: ' + (p.mensaje || '');
        if (p.aprobacion === 'PENDIENTE') return 'Esperando la decisión de Coordinación.';
        return '';
    }

    function agregar() {
        opciones().then(function (o) {
            if (!o) return;
            var f = s.tipoCodigo === 'INGRESO_FUERA_HORARIO' ? SOL.formPersonaInterna(s.sedeId, d.urlFhBuscar, d.urlFhRegistrar, true) : s.tipoCodigo === 'INTERNO_VISITANTE' ? SOL.formPersonaInterna(s.sedeId, d.urlViBuscar, d.urlViRegistrar) : SOL.formPersona(o, d.urlBuscar, d.urlPersona), error = el('p', { class: 'field-e' });
            CAF.modal('Agregar persona', el('div', { class: 'stack' }, [
                el('p', { class: 'field-h', text: 'La persona nueva quedará pendiente de aprobación.' }), f.nodo, error]), [
                { texto: 'Cancelar', onclick: function (c) { c(); } },
                {
                    texto: 'Agregar', tipo: 'primary', onclick: function (c) {
                        f.guardar().then(function (r) {
                            if (!r.success) { error.textContent = SOL.errores(r); return; }
                            accion(d.urlAgregar, { solicitudId: id, personaId: r.data.id }, error, c, 'Persona agregada.');
                        });
                    }
                }
            ], 'ancho');
        });
    }

    function corregir(p) {
        opciones().then(function (o) {
            if (!o) return;
            var f = SOL.formPersona(o, d.urlBuscar, d.urlPersona, { id: p.personaId, tipoDocId: p.tipoDocId, doc: p.doc, apellidoPaterno: p.apellidoPaterno, apellidoMaterno: p.apellidoMaterno, nombres: p.nombres });
            var error = el('p', { class: 'field-e' });
            CAF.modal(p.aprobacion === 'OBSERVADA' ? 'Corregir y reenviar' : 'Editar persona', el('div', { class: 'stack' }, [
                p.aprobacion === 'OBSERVADA' ? el('div', { class: 'aviso a-warn', text: 'Coordinación pidió: ' + (p.mensaje || '') }) : null, f.nodo, error]), [
                { texto: 'Cancelar', onclick: function (c) { c(); } },
                {
                    texto: p.aprobacion === 'OBSERVADA' ? 'Corregir y reenviar' : 'Guardar', tipo: 'primary', onclick: function (c) {
                        f.guardar().then(function (r) {
                            if (!r.success) { error.textContent = SOL.errores(r); return; }
                            accion(d.urlCorregir, { solicitudPersonaId: p.id, personaId: r.data.id }, error, c, function (x) { return x.message || 'Persona corregida.'; });
                        });
                    }
                }
            ], 'ancho');
        });
    }

    function retirar(p) {
        var error = el('p', { class: 'field-e' });
        CAF.modal('Retirar persona', el('div', { class: 'stack' }, [el('p', { text: '¿Retirar a ' + p.nombre + ' de esta solicitud? Podrá volver a agregarla mientras la solicitud siga abierta.' }), error]), [
            { texto: 'Volver', onclick: function (c) { c(); } },
            { texto: 'Retirar', tipo: 'primary', onclick: function (c) { accion(d.urlRetirar, { solicitudPersonaId: p.id }, error, c, 'Persona retirada.'); } }
        ]);
    }

    // F5e: equipos y herramientas de la persona, guardados en el servidor. El procedimiento decide quién puede editar (solicitante, Vigilancia) y quién solo lee.
    function abrirItems(p) {
        ITM.abrir('Equipos y herramientas de ' + p.nombre, {
            editable: true,
            permisos: function () { return CAF.pedir(d.urlItemsPermisos + '?personaId=' + p.id).then(function (r) { return r.success ? r : { puedeEditar: false, motivo: r.message }; }); },
            listar: function () { return CAF.pedir(d.urlItemsListar + '?solicitudId=' + id + '&personaId=' + p.id).then(function (r) { return r.success ? r.data : []; }); },
            agregar: function (it) { it.personaId = p.id; return CAF.pedir(d.urlItemsDeclarar, { method: 'POST', body: it }); },
            ultimos: function () { return CAF.pedir(d.urlItemsUltimos + '?personaId=' + p.id).then(function (r) { return r.success ? r.data : []; }); },
            quitar: function (it) { return CAF.pedir(d.urlItemsQuitar, { method: 'POST', body: { itemId: it.id } }); },
                guia: { obtener: function () { return CAF.pedir(d.urlItemsGuia + '?personaId=' + p.id).then(function (r) { return r.success ? r : { tipo: '', numero: '', puedeEditar: false }; }); },
                guardar: function (tipo, numero) { return CAF.pedir(d.urlItemsGuiaGuardar, { method: 'POST', body: { personaId: p.id, guiaTipo: tipo, guiaNumero: numero } }); } },
            formato: function (clase) { return d.urlItemsFormato + '?clase=' + clase + '&solicitudId=' + s.id; },
            sugerir: function (campo, clase, marca, texto) { return CAF.pedir(d.urlItemsSugerir + '?campo=' + campo + '&clase=' + clase + '&marca=' + encodeURIComponent(marca || '') + '&texto=' + encodeURIComponent(texto || '')).then(function (r) { return r.success ? r.data : []; }); },
            buscar: function (texto, clase) { return CAF.pedir(d.urlItemsBuscar + '?texto=' + encodeURIComponent(texto) + '&clase=' + clase + '&personaId=' + p.id).then(function (r) { return r.success ? r.data : []; }); }
        });
    }

    function pintarPersonas() {
        caja.textContent = '';
        var tit = [el('h3', { text: 'Personas (' + s.total + ')' })];
        if (s.puedeModificar) tit.push(CAF.btn({ icono: 'persona-mas', texto: 'Agregar persona', clase: 'btn-sm', onclick: agregar }));
        caja.appendChild(el('div', { class: 'row-sp' }, tit));
        if (!s.puedeModificar && s.motivoNoModificar) caja.appendChild(el('p', { class: 'field-h', text: s.motivoNoModificar }));
        var ul = el('ul', { class: 'plist' });
        s.personas.forEach(function (p) {
            var acc = [];
            if (p.puedeCorregir) acc.push(CAF.btn({ icono: 'persona-editar', texto: p.aprobacion === 'OBSERVADA' ? 'Corregir y reenviar' : 'Editar', clase: 'btn-sm', onclick: function () { corregir(p); } }));
            if (p.aprobacion !== 'RETIRADA' && p.aprobacion !== 'RECHAZADA') acc.push(CAF.btn({ icono: 'adjunto', texto: 'Equipos y herramientas', clase: 'btn-sm', onclick: function () { abrirItems(p); } }));
            if (p.puedeRetirar) acc.push(CAF.btn({ icono: 'persona-menos', texto: 'Retirar', clase: 'btn-sm btn-danger-o', onclick: function () { retirar(p); } }));
            if (p.puedeReactivar) acc.push(CAF.btn({ icono: 'persona-mas', texto: 'Volver a agregar', clase: 'btn-sm', onclick: function () { accion(d.urlAgregar, { solicitudId: id, personaId: p.personaId }, null, null, 'Persona agregada de nuevo.'); } }));
            ul.appendChild(el('li', { class: p.aprobacion === 'RETIRADA' ? 'ret' : '' }, [
                el('div', { class: 'plist-m' }, [
                    el('div', { class: 'plist-n' }, [el('span', { class: 'pn', text: p.nombre }), SOL.chipPersona(p), p.subtipo ? el('span', { class: 'chip c-line', text: p.subtipo }) : null]),
                    el('div', { class: 'field-h', text: p.detalleInterno ? 'Documento ' + p.doc + ' · ' + p.detalleInterno : (p.tipoDoc ? p.tipoDoc + ' ' : '') + p.doc }),
                    nota(p) ? el('div', { class: 'field-h', text: nota(p) }) : null
                ]),
                el('div', { class: 'plist-r' }, acc)
            ]));
        });
        caja.appendChild(ul);
    }

    function pintarHistorial() {
        hist.textContent = '';
        hist.appendChild(el('h3', { text: 'Historial' }));
        if (!s.historial.length) { hist.appendChild(el('p', { class: 'vacio', text: 'Sin movimientos.' })); return; }
        hist.appendChild(el('ul', { class: 'hist' }, s.historial.map(function (h) {
            return el('li', {}, [el('span', { class: 'hist-t', text: h.fecha }), el('span', { text: h.texto + (h.detalle ? ': ' + h.detalle : '') + (h.usuario ? ' — ' + h.usuario : '') })]);
        })));
    }

    // D-265: bloque «Documentos de ingreso» (Vigilancia y quien tiene la licencia «Consultar documentos de ingreso»; D-272: ya no depende del historial de Almacén): documentos del día que Vigilancia asoció a personas de esta solicitud.
    function pintarDocIngreso() {
        var c = document.getElementById('d-docing');
        if (!c) { c = el('section', { class: 'card', id: 'd-docing' }); var ref = document.getElementById('d-historial'); if (ref && ref.parentNode) ref.parentNode.insertBefore(c, ref.nextSibling); else return; }
        c.textContent = '';
        if (d.puedeDocIngreso !== 'Y' || !d.urlDocIngreso || !s) return;
        CAF.pedir(d.urlDocIngreso + '?id=' + id).then(function (r) {
            if (!r.success || !(r.data || []).length) { c.hidden = true; return; }
            c.hidden = false;
            c.appendChild(el('h3', { text: 'Documentos de ingreso' }));
            var fichas = r.data.map(function (y) { return { nombre: y.nombre, urlVer: d.urlDocIngresoDescargar + '?enLinea=true&id=' + y.id, urlDescargar: d.urlDocIngresoDescargar + '?id=' + y.id }; });
            c.appendChild(el('ul', { class: 'hist' }, r.data.map(function (x, n) {
                return el('li', {}, [el('span', { class: 'hist-t', text: x.fecha }), el('span', { class: 'stack' }, [
                    el('span', {}, [el('b', { text: x.nombre }), ' · ' + legible(x.tipo) + (x.por ? ' — ' + x.por : '')]),
                    el('span', { class: 'ah-n', text: 'Personas: ' + x.personas.join('; ') }),
                    el('span', { class: 'acc' }, [CAF.btn({ icono: 'ver', texto: 'Ver', clase: 'btn-sm', onclick: function () { CAF.visor(fichas, n); } }),
                        CAF.btn({ href: d.urlDocIngresoDescargar + '?id=' + x.id, icono: 'descargar', texto: 'Descargar', clase: 'btn-sm' })])])]);
            })));
        });
    }

    // Documentos adjuntos (Entrega J): el dueño puede adjuntar y retirar mientras puede editar los datos.
    function pintarAdjuntos() {
        var c = document.getElementById('d-adj');
        c.textContent = '';
        c.appendChild(ADJ.panel({ solicitudId: id, urlListar: d.urlAdj, puedeAdjuntar: !!s.puedeEditar && s.esPropia !== false }).nodo);
    }

    // D-252: resultado de los correos y reenvío manual (lo ve quien ve la solicitud)
    function pintarCorreos() {
        var c = document.getElementById('d-correos');
        c.textContent = '';
        c.appendChild(SOL.panelCorreos({ solicitudId: id, urlListar: d.urlCorreos, urlReenviar: d.urlReenviar, urlSugerir: d.urlSugerir, alReenviar: cargar }).nodo);
    }

    function cargar() {
        return CAF.pedir(d.urlDatos + '?id=' + id).then(function (r) {
            if (!r.success) { cab.textContent = ''; cab.appendChild(el('p', { class: 'vacio', text: r.message || 'No se pudo cargar la solicitud.' })); caja.textContent = ''; hist.textContent = ''; return; }
            s = r.data;
            if (d.soloLectura === 'Y') {   // D-246: consulta de Almacén; aunque la BD ya no devuelve botones, se fuerza aquí también
                s.puedeEditar = s.puedeModificar = s.puedeCancelar = s.puedeReutilizar = false; s.motivoNoEditar = s.motivoNoModificar = s.motivoNoCancelar = '';
                (s.personas || []).forEach(function (p) { p.puedeCorregir = p.puedeRetirar = p.puedeReactivar = false; });
            }
            pintarCab(); pintarAdjuntos(); pintarPersonas(); pintarHistorial(); pintarDocIngreso(); pintarCorreos();
        });
    }

    cargar().then(function () {
        if (s && /[?&]nueva=1/.test(location.search)) {
            document.getElementById('d-aviso').appendChild(el('div', { class: 'aviso a-ok', text: 'Solicitud ' + s.codigo + ' enviada. Coordinación la revisará y le avisaremos por correo.' }));
            history.replaceState(null, '', location.pathname);
        }
    });
})();
