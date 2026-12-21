// Pantalla del coordinador: bandeja con pestañas y filtros, y ventana «Revisar» para decidir persona por persona.
(function () {
    'use strict';
    var raiz = document.getElementById('caf-coord');
    if (!raiz) return;
    var el = CAF.el, d = raiz.dataset;
    var pestana = 'POR_DECIDIR', pagina = 1, TAM = 25, total = 0, primera = true, porDecidir = 0, fueraTiempo = 0, filas = [], op = null;
    var cuerpo = document.getElementById('c-filas'), tabs = document.getElementById('c-tabs');
    var f = { empresa: document.getElementById('c-empresa'), solicitante: document.getElementById('c-solicitante'), persona: document.getElementById('c-persona'),
              fecha: document.getElementById('c-fecha'), estado: document.getElementById('c-estado') };

    // ── Bandeja ──────────────────────────────────────────────────────────────────────────────
    function pintarTabs() {
        tabs.textContent = '';
        [['POR_DECIDIR', 'Por decidir (' + porDecidir + ')'], ['FUERA_DE_TIEMPO', 'Fuera de tiempo (' + fueraTiempo + ')'], ['TODAS', 'Todas']].forEach(function (t) {
            tabs.appendChild(el('button', { type: 'button', class: 'pill' + (pestana === t[0] ? ' on' : '') + (t[0] === 'FUERA_DE_TIEMPO' && fueraTiempo > 0 ? ' pill-alerta' : ''), text: t[1], onclick: function () { pestana = t[0]; pagina = 1; cargar(); } }));
        });
    }

    var ftipos = SOL.filtroTipos('coord', document.getElementById('c-empresa').closest('section'), function () { pintar(); });

    // D-296: pie de paginación (el servidor devuelve solo la página pedida y el total)
    var pie = document.getElementById('c-pie');
    function pintarPie() {
        pie.textContent = '';
        if (total <= TAM) { if (total) pie.appendChild(el('span', { class: 'field-h', text: total + ' solicitud' + (total === 1 ? '' : 'es') })); return; }
        var ultima = Math.ceil(total / TAM), desde = (pagina - 1) * TAM + 1, hasta = Math.min(pagina * TAM, total);
        pie.appendChild(el('span', { class: 'field-h', text: 'Mostrando ' + desde + '–' + hasta + ' de ' + total }));
        var ant = el('button', { type: 'button', class: 'btn btn-sm', text: 'Anterior', onclick: function () { pagina--; cargar(); } }); ant.disabled = pagina <= 1; pie.appendChild(ant);
        pie.appendChild(el('span', { class: 'field-h', text: 'Página ' + pagina + ' de ' + ultima }));
        var sig = el('button', { type: 'button', class: 'btn btn-sm', text: 'Siguiente', onclick: function () { pagina++; cargar(); } }); sig.disabled = pagina >= ultima; pie.appendChild(sig);
    }

    function pintar() {
        pintarPie();
        pintarTabs();
        cuerpo.textContent = '';
        var vistas = filas.filter(function (s) { return ftipos.pasa(s.tipo); });
        if (!vistas.length) {
            cuerpo.appendChild(el('tr', {}, [el('td', { colspan: '7', class: 'vacio', text: pestana === 'POR_DECIDIR' ? 'No tiene solicitudes por decidir.' : pestana === 'FUERA_DE_TIEMPO' ? 'No hay solicitudes fuera de tiempo.' : 'No hay solicitudes con ese filtro.' })]));
            return;
        }
        vistas.forEach(function (s) {
            var detalle = [];
            if (s.autorizadas) detalle.push(s.autorizadas + ' autorizada(s)');
            if (s.pendientes) detalle.push(s.pendientes + ' pendiente(s)');
            if (s.observadas) detalle.push(s.observadas + ' observada(s)');
            if (s.rechazadas) detalle.push(s.rechazadas + ' rechazada(s)');
            cuerpo.appendChild(el('tr', { class: s.esHoy ? 'hoy' : (s.estado === 'CANCELADA' || s.estado === 'VENCIDA' ? 'off' : '') }, [
                el('td', {}, [el('button', { type: 'button', class: 'link', text: s.codigo, onclick: function () { revisar(s.id); } }), el('div', {}, [SOL.chipTipo(s.tipoCodigo, s.tipo)])]),
                SOL.celdaHorario(s, function () { revisar(s.id); }, s.esHoy ? el('span', { class: 'chip chip-hoy', text: 'Hoy' }) : null),
                el('td', {}, [el('div', { text: s.empresa || '' })]),
                el('td', { text: s.solicitante || '' }),
                el('td', {}, [SOL.personasLista(s.personas), el('div', { class: 'field-h', text: s.total + ' persona(s)' }), el('div', { class: 'field-h', text: detalle.join(' · ') }),
                              s.porDecidirMis ? el('div', { class: 'field-h', text: s.porDecidirMis + ' por decidir por usted' }) : null]),
                el('td', { 'data-orden': s.estado }, [SOL.estadoNodo(s)]),
                el('td', {}, [el('div', { class: 'acc' }, [CAF.btn({ icono: 'ver', texto: s.porDecidirMis ? 'Revisar' : 'Ver', titulo: s.porDecidirMis ? 'Revisar y decidir' : 'Ver detalle', modo: 'icono', clase: 'btn-sm' + (s.porDecidirMis ? ' btn-primary' : ''), onclick: function () { revisar(s.id); } }),
                    CAF.btn({ icono: 'reenviar', texto: 'Reenviar correo', titulo: 'Reenviar correo con el estado actual', modo: 'icono', clase: 'btn-sm', onclick: function () { SOL.reenviarCorreo({ solicitudId: s.id, urlReenviar: d.urlReenviar, urlSugerir: d.urlSugerir }, cargar); } }),
                    // D-259: solo las vencidas que aún están dentro de su día de visita; la regla definitiva la valida la base
                    (s.estado === 'VENCIDA' && !s.diasAtraso) ? CAF.btn({ icono: 'refrescar', texto: 'Reabrir', titulo: 'Reabrir la solicitud vencida', modo: 'icono', clase: 'btn-sm', onclick: function () { reabrir(s); } }) : null])])
            ]));
        });
    }

    // D-259: reabrir una solicitud vencida (vuelve a Pendiente u Observada). El motivo es obligatorio y queda en el historial.
    function reabrir(s) {
        var area = el('textarea', { rows: '3', maxlength: '250', placeholder: 'Por qué se reabre (por ejemplo: la visita se confirmó por teléfono)' });
        var err = el('p', { class: 'field-e' });
        CAF.modal('Reabrir ' + s.codigo, el('div', { class: 'stack' }, [
            el('div', { class: 'aviso a-info', text: 'La solicitud vuelve al estado en que estaba antes de vencer y se podrá decidir de nuevo. Queda constancia en el historial.' }),
            el('label', { class: 'field' }, [el('span', { class: 'field-l', text: 'Motivo (obligatorio)' }), area]), err]), [
            { texto: 'Cancelar', onclick: function (c) { c(); } },
            {
                texto: 'Reabrir', tipo: 'primary', icono: 'refrescar', onclick: function (c) {
                    err.textContent = '';
                    if (!area.value.trim()) { err.textContent = 'Escriba el motivo.'; return; }
                    CAF.pedir(d.urlReabrir, { method: 'POST', body: { solicitudId: s.id, motivo: area.value.trim() } }).then(function (x) {
                        if (!x.success) { err.textContent = x.message || 'No se pudo reabrir.'; return; }
                        c(); CAF.aviso(x.message || 'Solicitud reabierta.'); cargar();
                    });
                }
            }
        ]);
    }

    function cargar() {
        var q = '?pestana=' + pestana + '&empresa=' + encodeURIComponent(f.empresa.value) + '&solicitante=' + encodeURIComponent(f.solicitante.value)
              + '&persona=' + encodeURIComponent(f.persona.value) + '&fecha=' + f.fecha.value + '&estado=' + f.estado.value
              + '&pagina=' + pagina + '&tamano=' + TAM;   // D-296: pagina el servidor
        return CAF.pedir(d.urlLista + q).then(function (r) {
            if (!r.success) { CAF.aviso(r.message || 'No se pudo cargar.', 'warn'); return; }
            porDecidir = r.porDecidir; fueraTiempo = r.fueraDeTiempo || 0; filas = r.data; total = r.total || 0;
            if (!filas.length && total > 0 && pagina > 1) { pagina = Math.ceil(total / TAM); return cargar(); }   // la página ya no existe (p. ej. se decidieron todas las de la última)
            ftipos.registrar(filas.map(function (s) { return s.tipo; }));
            if (primera) { primera = false; if (porDecidir === 0 && pestana === 'POR_DECIDIR') { pestana = 'TODAS'; return cargar(); } }
            pintar();
        });
    }

    var t = null;
    ['empresa', 'solicitante', 'persona'].forEach(function (k) { f[k].addEventListener('input', function () { clearTimeout(t); t = setTimeout(function () { pagina = 1; cargar(); }, 300); }); });
    f.fecha.addEventListener('change', function () { pagina = 1; cargar(); });
    // «Por decidir» solo trae lo que el coordinador puede decidir ahora; si elige un estado, lo que busca está en «Todas»: se pasa solo y, al quitar el estado, se vuelve a donde estaba.
    var pestanaPrevia = null;
    f.estado.addEventListener('change', function () {
        pagina = 1;
        if (f.estado.value && pestana === 'POR_DECIDIR') { pestanaPrevia = pestana; pestana = 'TODAS'; }
        else if (!f.estado.value && pestanaPrevia) { pestana = pestanaPrevia; pestanaPrevia = null; }
        cargar();
    });
    document.getElementById('c-limpiar').addEventListener('click', function () {
        ['empresa', 'solicitante', 'persona', 'fecha', 'estado'].forEach(function (k) { f[k].value = ''; });
        if (pestanaPrevia) { pestana = pestanaPrevia; pestanaPrevia = null; }
        ftipos.restablecer(); pagina = 1; cargar();
    });

    // ── Revisar ──────────────────────────────────────────────────────────────────────────────
    function opciones() { return op ? Promise.resolve(op) : SOL.cargarOpciones(d.urlOpciones).then(function (o) { op = o; return o; }); }

    function revisar(id) {
        var cont = el('div', { class: 'stack' }, [el('p', { class: 'vacio', text: 'Cargando...' })]);
        var m = CAF.modal('Solicitud', cont, [{ texto: 'Cerrar', onclick: function (c) { c(); cargar(); } }], 'ancho');
        var tab = 'personas', s = null;

        function refrescar(mensaje) {
            return CAF.pedir(d.urlRevisar + '?id=' + id).then(function (r) {
                if (!r.success) { cont.textContent = ''; cont.appendChild(el('p', { class: 'vacio', text: r.message || 'No se pudo cargar la solicitud.' })); return; }
                s = r.data; pintar(); if (mensaje) CAF.aviso(mensaje);
            });
        }

        function pintar() {
            cont.textContent = '';
            cont.appendChild(el('div', { class: 'det-h' }, [el('h3', { text: s.codigo }), SOL.chipTipo(s.tipoCodigo, s.tipo), SOL.chipEstado(s.estado), s.codigoOrigen ? el('span', { class: 'field-h', text: 'basada en ' + s.codigoOrigen }) : null]));
            var notaC = SOL.notaCorreo(s.correoEstado); if (notaC) cont.appendChild(notaC);   // D-254
            var avisoP = SOL.avisoPlazo(s); if (avisoP) cont.appendChild(avisoP);   // D-251
            if (s.estado === 'CANCELADA') cont.appendChild(el('div', { class: 'aviso a-info', text: 'Solicitud cancelada' + (s.motivoCancelacion ? ': ' + s.motivoCancelacion : '.') }));
            var dl = el('dl', { class: 'dl' });
            var c = s.tipoCodigo === 'CONTRATISTA';
            var filas = [['Tipo de ingreso', s.tipo || '—'], (c && s.dias && s.dias.length) ? ['Días de trabajo (' + s.dias.length + ')', s.dias.map(function (x) { return SOL.fechaLarga(x.fecha) + (x.origen === 'EXTENSION' ? ' (ampliado)' : ''); }).join(', ') + ' · ' + SOL.textoHoras(s.dias[0].desde, s.dias[0].hasta) + ' · ' + s.sede] : [c ? 'Servicio' : 'Visita', SOL.fechaLarga(s.fecha) + ' · ' + s.hora + ' · ' + s.sede], [c ? 'Empresa contratista' : 'Empresa', s.empresa || '—']];
            if (c) filas.push(['Actividad(es)', s.motivoDetalle || '—'], ['Área de trabajo', (s.zonas || '—') + (s.areaDetalle ? ' — ' + s.areaDetalle : '')],
                ['Contacto', (s.contactoNombre || '—') + ' · ' + (s.contactoTelefonos || '—')], ['Correos de contacto', s.contactoCorreos || '—']);
            else filas.push(['Motivo', (s.motivo || '—') + (s.motivoDetalle ? ' — ' + s.motivoDetalle : '')], ['Zonas', s.zonas || '—']);
            if (s.tipoCodigo !== 'INGRESO_FUERA_HORARIO') filas.push(['Responsable de atención', s.responsableFicha ? [s.responsable, s.responsableFicha] : (s.responsable || '—') + (s.responsableArea ? ' (' + s.responsableArea + ')' : '')]);
            if (s.cochera) filas.push(['Cochera', 'Sí · placa ' + (s.placa || '—')]);
            filas.push(['Solicitante', (s.solicitante || '—') + (s.solicitanteCorreo ? ' · ' + s.solicitanteCorreo : '')], ['Observaciones', s.observaciones || '—']);
            filas
                .forEach(function (x) { dl.appendChild(el('dt', { text: x[0] })); dl.appendChild(Array.isArray(x[1]) ? el('dd', {}, x[1].map(function (t) { return el('div', { text: t }); })) : el('dd', { text: x[1] })); });
            cont.appendChild(dl);
            cont.appendChild(ADJ.panel({ solicitudId: id, urlListar: d.urlAdj, puedeAdjuntar: false }).nodo);
            cont.appendChild(SOL.panelCorreos({ solicitudId: id, urlListar: d.urlCorreos, urlReenviar: d.urlReenviar, urlSugerir: d.urlSugerir }).nodo);   // D-252
            if (s.exigeSctr || s.exigeEpp) cont.appendChild(el('div', { class: 'aviso a-warn', text: 'Las zonas exigen ' + [s.exigeSctr ? 'SCTR' : '', s.exigeEpp ? 'EPP' : ''].filter(Boolean).join(' y ') + ': Vigilancia lo verifica al ingreso.' }));
            cont.appendChild(el('div', { class: 'pills' }, [['personas', 'Personas (' + s.personas.filter(function (p) { return p.aprobacion !== 'RETIRADA'; }).length + ')'], ['historial', 'Historial']].map(function (x) {
                return el('button', { type: 'button', class: 'pill' + (tab === x[0] ? ' on' : ''), text: x[1], onclick: function () { tab = x[0]; pintar(); } });
            })));
            cont.appendChild(tab === 'personas' ? vistaPersonas() : vistaHistorial());
        }

        function vistaHistorial() {
            if (!s.historial.length) return el('p', { class: 'vacio', text: 'Sin movimientos.' });
            return el('ul', { class: 'hist' }, s.historial.map(function (h) {
                return el('li', {}, [el('span', { class: 'hist-t', text: h.fecha }), el('span', { text: h.texto + (h.detalle ? ': ' + h.detalle : '') + (h.usuario ? ' — ' + h.usuario : '') })]);
            }));
        }

        function nota(p) {
            if (p.aprobacion === 'APROBADA') return SOL.textoIngreso(p.estado) || ('Autorizada' + (p.aprobadoPor ? ' por ' + p.aprobadoPor : ''));
            if (p.aprobacion === 'OBSERVADA') return 'Observada: ' + (p.mensaje || '');
            if (p.aprobacion === 'RECHAZADA') return 'Rechazada: ' + (p.mensaje || '');
            if (p.aprobacion === 'PENDIENTE' && !p.puedeDecidir) return 'Pendiente de otra aprobación.';
            return '';
        }

        function vistaPersonas() {
            var caja = el('div', { class: 'stack' }), sel = {};
            var decidibles = s.personas.filter(function (p) { return p.puedeDecidir; });
            var error = el('p', { class: 'field-e' });
            var texto = el('textarea', { rows: '2', maxlength: '300', placeholder: 'Qué debe corregir (para observar) o motivo (para rechazar)' });
            var acciones = el('div', { class: 'acc' }), pregunta = el('div'), marcarTodas = null;

            var ul = el('ul', { class: 'plist' });
            s.personas.forEach(function (p) {
                var chk = null;
                var verItems = (p.aprobacion !== 'RETIRADA') ? CAF.btn({ icono: 'adjunto', texto: 'Equipos y herramientas', clase: 'btn-sm', onclick: function () { abrirItems(p); } }) : null;
                var quitable = (verItems || p.puedeQuitar || p.puedeCorregirDatos) ? el('div', { class: 'plist-r' }, [
                    verItems,
                    p.puedeCorregirDatos ? CAF.btn({ icono: 'persona-editar', texto: 'Corregir datos', titulo: 'Corregir datos (emergencia)', emergencia: true, clase: 'btn-sm', onclick: function () { corregir(p); } }) : null,
                    p.puedeQuitar ? CAF.btn({ icono: 'persona-menos', texto: p.esUnica ? 'Quitar y rechazar' : 'Quitar', titulo: p.esUnica ? 'Quitar y rechazar la solicitud (emergencia)' : 'Quitar (emergencia)', emergencia: true, clase: 'btn-sm btn-danger-o', onclick: function () { quitar(p); } }) : null
                ]) : null;
                var yaIngreso = s.puedeCorregir && p.aprobacion === 'APROBADA' && p.estado === 'DENTRO';
                if (p.puedeDecidir) {
                    chk = el('input', { type: 'checkbox', 'aria-label': 'Elegir a ' + p.nombre });
                    chk.addEventListener('change', function () { sel[p.id] = chk.checked; p._chk = chk; });
                    p._chk = chk;
                }
                ul.appendChild(el('li', { class: p.aprobacion === 'RETIRADA' ? 'ret' : '' }, [
                    chk ? el('label', { class: 'chk' }, [chk]) : null,
                    el('div', { class: 'plist-m' }, [
                        el('div', { class: 'plist-n' }, [el('span', { class: 'pn', text: p.nombre }), SOL.chipPersona(p), p.subtipo ? el('span', { class: 'chip c-line', text: p.subtipo }) : null, p.origen === 'AGREGADA_COORDINADOR' ? el('span', { class: 'chip c-line', text: 'Agregada por coordinación' }) : null]),
                        el('div', { class: 'field-h', text: p.detalleInterno ? 'Documento ' + p.doc + ' · ' + p.detalleInterno : (p.tipoDoc ? p.tipoDoc + ' ' : '') + p.doc }),
                        nota(p) ? el('div', { class: 'field-h', text: nota(p) }) : null,
                        yaIngreso ? el('div', { class: 'field-h', text: 'Ya ingresó: no se quita. Vigilancia registra su salida con una observación.' }) : null
                    ]),
                    quitable
                ]));
            });
            caja.appendChild(ul);

            function marcadas() { return decidibles.filter(function (p) { return p._chk && p._chk.checked; }); }

            function ejecutar(decision, ids, mensaje, resto, mensajeResto) {
                error.textContent = '';
                CAF.pedir(d.urlDecidir, { method: 'POST', body: { solicitudId: id, decision: decision, mensaje: mensaje, personasIds: ids, decisionResto: resto || null, mensajeResto: mensajeResto || null } }).then(function (r) {
                    if (!r.success) { error.textContent = SOL.errores(r); if (r.parcial) refrescar(); return; }
                    cargar(); refrescar(r.message);
                });
            }

            function decidir(decision, todas) {
                error.textContent = ''; pregunta.textContent = '';
                var elegidas = todas ? decidibles : marcadas();
                if (!elegidas.length) { error.textContent = 'Marque al menos una persona.'; return; }
                if (decision !== 'APROBADA' && !texto.value.trim()) { error.textContent = decision === 'OBSERVADA' ? 'Escriba qué debe corregir el solicitante.' : 'Escriba el motivo del rechazo.'; return; }
                var ids = elegidas.map(function (p) { return p.id; });
                var quedan = decidibles.length - elegidas.length;
                if (quedan <= 0) { ejecutar(decision, ids, texto.value, null, null); return; }
                // Quedan personas sin marcar: se pregunta qué hacer con ellas.
                var textoResto = el('textarea', { rows: '2', maxlength: '300', placeholder: 'Mensaje para las demás (solo si las observa o rechaza)' });
                pregunta.appendChild(el('div', { class: 'ask' }, [
                    el('p', { text: 'Quedan ' + quedan + ' persona(s) sin marcar. ¿Qué desea hacer con ellas?' }),
                    textoResto,
                    el('div', { class: 'acc' }, [
                        el('button', { type: 'button', class: 'btn btn-sm', text: 'Dejarlas pendientes', onclick: function () { ejecutar(decision, ids, texto.value, null, null); } }),
                        el('button', { type: 'button', class: 'btn btn-sm', text: 'Observarlas', onclick: function () { if (!textoResto.value.trim()) { error.textContent = 'Escriba el mensaje para las demás.'; return; } ejecutar(decision, ids, texto.value, 'OBSERVADA', textoResto.value); } }),
                        el('button', { type: 'button', class: 'btn btn-sm btn-danger-o', text: 'Rechazarlas', onclick: function () { if (!textoResto.value.trim()) { error.textContent = 'Escriba el mensaje para las demás.'; return; } ejecutar(decision, ids, texto.value, 'RECHAZADA', textoResto.value); } }),
                        el('button', { type: 'button', class: 'btn btn-sm', text: 'Volver', onclick: function () { pregunta.textContent = ''; } })
                    ])
                ]));
            }

            if (decidibles.length) {
                marcarTodas = el('input', { type: 'checkbox' });
                marcarTodas.addEventListener('change', function () { decidibles.forEach(function (p) { p._chk.checked = marcarTodas.checked; }); });
                caja.appendChild(el('label', { class: 'chk-all' }, [marcarTodas, 'Marcar todas las que puedo decidir (' + decidibles.length + ')']));
                acciones.appendChild(CAF.btn({ icono: 'aprobar', texto: 'Aprobar todas', modo: 'texto', clase: 'btn-primary', onclick: function () { decidir('APROBADA', true); } }));
                acciones.appendChild(CAF.btn({ icono: 'aprobar', texto: 'Aprobar seleccionadas', modo: 'texto', onclick: function () { decidir('APROBADA', false); } }));
                acciones.appendChild(CAF.btn({ icono: 'observar', texto: 'Observar seleccionadas', modo: 'texto', onclick: function () { decidir('OBSERVADA', false); } }));
                acciones.appendChild(CAF.btn({ icono: 'rechazar', texto: 'Rechazar seleccionadas', modo: 'texto', clase: 'btn-danger-o', onclick: function () { decidir('RECHAZADA', false); } }));
                caja.appendChild(el('div', { class: 'decide' }, [texto, acciones, pregunta]));
            } else if (s.puedeDecidir) {
                caja.appendChild(el('p', { class: 'field-h', text: 'No hay personas pendientes para usted en esta solicitud.' }));
            } else {
                caja.appendChild(el('p', { class: 'field-h', text: 'Solo lectura: su rol no decide pasos de esta solicitud.' }));
            }
            caja.appendChild(error);
            if (s.puedeCorregir) {
                caja.appendChild(el('div', { class: 'aviso a-warn' }, [
                    el('span', { text: 'Corrección de emergencia: solo si la visita cambia el mismo día. Agregue a quien llegó sin estar en la solicitud, corrija un dato mal escrito (menos el número de documento) o quite a quien ya no viene. Vigilancia lo ve al instante y el solicitante y Vigilancia reciben un correo con su sustento.' }),
                    CAF.btn({ icono: 'persona-mas', texto: 'Agregar persona', titulo: 'Agregar persona (emergencia)', emergencia: true, clase: 'btn-sm', onclick: agregar }),
                    (s.tipoCodigo === 'CONTRATISTA' && s.dias && s.dias.length) ? CAF.btn({ icono: 'calendario-mas', texto: 'Ampliar días', titulo: 'Ampliar días (emergencia)', emergencia: true, clase: 'btn-sm', onclick: ampliarDias }) : null
                ]));
            }
            return caja;
        }

        function campoSustento(ayuda) {
            var area = el('textarea', { rows: '3', maxlength: '300', placeholder: ayuda });
            return { area: area, nodo: el('label', { class: 'field' }, [el('span', { class: 'field-l', text: 'Sustento (obligatorio)' }), area]) };
        }

        // D-227: el Coordinador agrega días al contratista por franja. Solo suma: no quita días ni toca lo ya registrado.
        function ampliarDias() {
            var sel = SOL.selectorDias([], s.dias[0].desde || '', s.dias[0].hasta || ''), err = el('p', { class: 'field-e' });
            var sus = campoSustento('Por qué se amplía el plazo (por ejemplo: el trabajo se retrasó, el cliente pidió más días).');
            CAF.modal('Ampliar días (emergencia)', el('div', { class: 'stack' }, [
                el('div', { class: 'aviso a-info', text: 'Se suman a los días ya autorizados (' + s.dias.map(function (x) { return SOL.nombreDia(x.fecha); }).join(', ') + '). No se quita ningún día, la solicitud sigue aprobada y lo ya registrado no cambia. Avisamos por correo al solicitante y a Vigilancia.' }),
                sel.nodo, sus.nodo, err]), [
                { texto: 'Cancelar', onclick: function (c) { c(); } },
                {
                    texto: 'Ampliar', tipo: 'primary', onclick: function (c) {
                        err.textContent = '';
                        if (!sel.dias().length) { err.textContent = 'Elija al menos un día para agregar.'; return; }
                        if (!sus.area.value.trim()) { err.textContent = 'Escriba el sustento de la corrección de emergencia.'; return; }
                        CAF.pedir(d.urlExtenderDias, { method: 'POST', body: { solicitudId: id, dias: sel.dias(), horaDesde: sel.horaDesde(), horaHasta: sel.horaHasta(), sustento: sus.area.value } }).then(function (x) {
                            if (!x.success) { err.textContent = SOL.errores(x); return; }
                            c(); cargar(); refrescar(x.message || 'Días agregados.');
                        });
                    }
                }
            ], 'ancho');
        }

        function agregar() {
            opciones().then(function (o) {
                if (!o) return;
                var fp = SOL.formPersona(o, d.urlBuscar, d.urlPersona), err = el('p', { class: 'field-e' });
                var sus = campoSustento('Por qué se agrega a esta persona ahora (por ejemplo: llegó a portería, lo pidió el responsable de atención).');
                var rol = null;
                // D-234: la persona agregada por emergencia también lleva su rol (subtipo), si el tipo de ingreso los tiene
                var subs = (o.subtipos || []).filter(function (x) { return s && x.tipoId === s.tipoId; });
                function rolActual() { return rol ? subs.filter(function (x) { return String(x.id) === rol.value; })[0] : null; }
                if (subs.length) {
                    rol = el('select');
                    subs.forEach(function (x) { rol.appendChild(el('option', { value: String(x.id), text: x.texto })); });
                    rol.value = String((subs.filter(function (x) { return x.predeterminado; })[0] || subs[0]).id);
                }
                CAF.modal('Agregar persona (emergencia)', el('div', { class: 'stack' }, [
                    el('div', { class: 'aviso a-warn', text: 'Corrección de emergencia: la persona queda autorizada de inmediato. Vigilancia la verá al instante y el solicitante y Vigilancia recibirán un correo con el sustento.' }),
                    fp.nodo,
                    rol ? el('label', { class: 'field' }, [el('span', { class: 'field-l', text: 'Rol de la persona' }), rol]) : null,
                    sus.nodo, err]), [
                    { texto: 'Cancelar', onclick: function (c) { c(); } },
                    {
                        texto: 'Agregar', tipo: 'primary', onclick: function (c) {
                            err.textContent = '';
                            if (!sus.area.value.trim()) { err.textContent = 'Escriba el sustento de la corrección de emergencia.'; return; }
                            fp.guardar().then(function (r) {
                                if (!r.success) { err.textContent = SOL.errores(r); return; }
                                var cuerpo = { solicitudId: id, personaId: r.data.id, sustento: sus.area.value };
                                if (rol) cuerpo.subtipoId = Number(rol.value);
                                CAF.pedir(d.urlAgregar, { method: 'POST', body: cuerpo }).then(function (x) {
                                    if (!x.success) { err.textContent = SOL.errores(x); return; }
                                    c(); cargar(); refrescar(x.message || 'Persona agregada y aprobada.');
                                });
                            });
                        }
                    }
                ], 'ancho');
            });
        }

        // F5e: equipos y herramientas de la persona. Quien solo aprueba los ve; quien tiene LIC_CAF_ITEMS_EDITAR (activos y SST) también los modifica.
        function abrirItems(p) {
            ITM.abrir('Equipos y herramientas de ' + p.nombre, {
                editable: false,
                permisos: function () { return CAF.pedir(d.urlItemsPermisos + '?personaId=' + p.id).then(function (r) { return r.success ? r : { puedeEditar: false, motivo: r.message }; }); },
                listar: function () { return CAF.pedir(d.urlItemsListar + '?solicitudId=' + s.id + '&personaId=' + p.id).then(function (r) { return r.success ? r.data : []; }); },
                agregar: function (it) { it.personaId = p.id; return CAF.pedir(d.urlItemsDeclarar, { method: 'POST', body: it }); },
                ultimos: function () { return CAF.pedir(d.urlItemsUltimos + '?personaId=' + p.id).then(function (r) { return r.success ? r.data : []; }); },
                quitar: function (it) { return CAF.pedir(d.urlItemsQuitar, { method: 'POST', body: { itemId: it.id } }); },
                          guia: { obtener: function () { return CAF.pedir(d.urlItemsGuia + '?personaId=' + p.id).then(function (r) { return r.success ? r : { tipo: '', numero: '', puedeEditar: false }; }); },
                guardar: function (tipo, numero) { return CAF.pedir(d.urlItemsGuiaGuardar, { method: 'POST', body: { personaId: p.id, guiaTipo: tipo, guiaNumero: numero } }); } },
            formato: function (clase) { return d.urlItemsFormato + '?clase=' + clase + '&solicitudId=' + s.id; },
            sugerir: function (campo, clase, marca, texto) { return CAF.pedir(d.urlItemsSugerir + '?campo=' + campo + '&clase=' + clase + '&marca=' + encodeURIComponent(marca || '') + '&texto=' + encodeURIComponent(texto || '')).then(function (r) { return r.success ? r.data : []; }); },
            buscar: function (texto, clase) { return CAF.pedir(d.urlItemsBuscar + '?texto=' + encodeURIComponent(texto) + '&clase=' + clase + '&personaId=' + p.id).then(function (r) { return r.success ? r.data : []; }); },
                firmas: function () { return CAF.pedir(d.urlItemsFirmas + '?personaId=' + p.id).then(function (r) { return r.success ? r.data : []; }); }
            });
        }

        function quitar(p) {
            var err = el('p', { class: 'field-e' }), unica = !!p.esUnica;
            var sus = campoSustento(unica ? 'Por qué se rechaza la solicitud (por ejemplo: el conductor ya no viene y no hay reemplazo).' : 'Por qué se quita a esta persona (por ejemplo: ya no viene, la reemplazó otra persona).');
            CAF.modal(unica ? 'Quitar y rechazar la solicitud (emergencia)' : 'Quitar persona (emergencia)', el('div', { class: 'stack' }, [
                el('p', { text: '¿Quitar a ' + p.nombre + ' de esta solicitud? Ya no podrá ingresar.' }),
                unica ? el('div', { class: 'aviso a-warn', text: 'Es la única persona de la solicitud. Si la quita, la solicitud quedará RECHAZADA y nadie podrá ingresar con ella. Si lo que quiere es otra cosa, el solicitante puede cancelarla desde sus solicitudes.' }) : null,
                el('div', { class: 'aviso a-warn', text: 'Corrección de emergencia: Vigilancia lo verá al instante y el solicitante y Vigilancia recibirán un correo con el sustento.' }),
                sus.nodo, err]), [
                { texto: 'Volver', onclick: function (c) { c(); } },
                {
                    texto: unica ? 'Quitar y rechazar la solicitud' : 'Quitar', tipo: 'primary', onclick: function (c) {
                        err.textContent = '';
                        if (!sus.area.value.trim()) { err.textContent = 'Escriba el sustento de la corrección de emergencia.'; return; }
                        CAF.pedir(d.urlQuitar, { method: 'POST', body: { solicitudPersonaId: p.id, sustento: sus.area.value, confirmarRechazo: unica } }).then(function (x) {
                            if (!x.success) { err.textContent = SOL.errores(x); return; }
                            c(); cargar(); refrescar(x.message || 'Persona retirada.');
                        });
                    }
                }
            ]);
        }

        // D-215: corrige tipo de documento, apellidos y nombres. El número de documento se muestra fijo: si es otra persona, se quita y se agrega la otra.
        function corregir(p) {
            opciones().then(function (o) {
                if (!o) return;
                var err = el('p', { class: 'field-e' });
                var tipo = el('select'); o.tiposDoc.forEach(function (t) { tipo.appendChild(el('option', { value: String(t.id), text: t.texto })); });
                tipo.value = String(p.tipoDocId || '');
                function ent(v, max) { var i = el('input', { type: 'text', maxlength: String(max), autocomplete: 'off' }); i.value = v || ''; return i; }
                var doc = ent(p.doc, 20); doc.disabled = true; doc.setAttribute('aria-readonly', 'true');
                var ap = ent(p.apellidoPaterno, 100), am = ent(p.apellidoMaterno, 100), nom = ent(p.nombres, 200);
                var sus = campoSustento('Qué dato estaba mal (por ejemplo: el apellido se digitó con un error).');
                CAF.modal('Corregir datos (emergencia)', el('div', { class: 'stack' }, [
                    el('div', { class: 'aviso a-warn', text: 'Corrección de emergencia: se corrige a la misma persona y su autorización se mantiene. El cambio se ve en toda solicitud donde figure. Vigilancia lo verá al instante y el solicitante y Vigilancia recibirán un correo con el antes y el después.' }),
                    SOL.fila([SOL.w('f-s', SOL.campo('Tipo de documento', tipo)), SOL.w('f-s', SOL.campo('Número de documento', doc, 'No se puede cambiar. Si es otra persona, quite a esta y agregue a la otra.'))]),
                    SOL.fila([SOL.w('f-l', SOL.campo('Apellido paterno *', ap)), SOL.w('f-l', SOL.campo('Apellido materno', am)), SOL.w('f-l', SOL.campo('Nombres *', nom))]),
                    sus.nodo, err]), [
                    { texto: 'Cancelar', onclick: function (c) { c(); } },
                    {
                        texto: 'Guardar corrección', tipo: 'primary', onclick: function (c) {
                            err.textContent = '';
                            if (!ap.value.trim() || !nom.value.trim()) { err.textContent = 'Complete el apellido paterno y los nombres.'; return; }
                            if (!sus.area.value.trim()) { err.textContent = 'Escriba el sustento de la corrección de emergencia.'; return; }
                            CAF.pedir(d.urlCorregir, { method: 'POST', body: { solicitudPersonaId: p.id, tipoDocumentoId: Number(tipo.value) || 0, apellidoPaterno: ap.value, apellidoMaterno: am.value, nombres: nom.value, sustento: sus.area.value } }).then(function (x) {
                                if (!x.success) { err.textContent = SOL.errores(x); return; }
                                c(); cargar(); refrescar(x.message || 'Datos corregidos.');
                            });
                        }
                    }
                ], 'ancho');
            });
        }

        refrescar();
    }

    cargar();
    // Acceso directo desde un enlace con ?solicitud=: abre «Revisar» de esa solicitud (la misma ventana de siempre, con sus reglas).
    var directa = new URLSearchParams(location.search).get('solicitud');
    if (directa && /^\d+$/.test(directa)) { history.replaceState(null, '', location.pathname); revisar(Number(directa)); }
})();
