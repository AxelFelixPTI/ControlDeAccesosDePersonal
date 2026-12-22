// Control de accesos (Vigilancia): personas autorizadas hoy por solicitud, ingreso y salida con checklist,
// respaldo de equipos/herramientas, desviación cuando un ítem no se cumple, registro tardío y detalle por persona.
// Las reglas viven en los procedimientos; aquí solo se muestran y se envía lo que Vigilancia marcó.
(function () {
    'use strict';
    var raiz = document.getElementById('caf-vig');
    if (!raiz) return;
    var el = CAF.el, d = raiz.dataset, puede = d.puedeRegistrar === 'Y', puedeInc = d.puedeIncidencia === 'Y', incPostSalida = d.incidenciaPostSalida === 'Y';   // D-257: parámetro INCIDENCIA_POST_SALIDA
    var todas = [], brutas = [], grupo = 'TODOS', texto = '', temporizador = null, secuencia = 0, modo = 'HOY', hayLimite = false;
    var modos = document.getElementById('v-modos'), desde = document.getElementById('v-desde'), hasta = document.getElementById('v-hasta');
    var cajaTexto = document.getElementById('v-texto'), pills = document.getElementById('v-pills');
    var panelNoAut = document.getElementById('v-noaut'), bloques = document.getElementById('v-bloques');
    var opDesv = {};

    var GRUPOS = [['TODOS', 'Todos'], ['POR_INGRESAR', 'Por ingresar'], ['DENTRO', 'Dentro'], ['SALIERON', 'Salieron'], ['DENEGADOS_NO_VINIERON', 'Denegados o no vinieron']];
    var ESTADO = {
        ESPERADA: ['Por ingresar', 'c-st-esp'], DENTRO: ['Dentro', 'c-st-dentro'], SALIO: ['Salió', 'c-st-salio'],
        DENEGADA: ['Ingreso denegado', 'c-rec'], NO_SE_PRESENTO: ['No se presentó', 'c-can']
    };
    var RESULTADO = {
        INGRESA: 'Ingresa', INGRESA_RESTRINGIDO: 'Ingresa restringido a la zona administrativa', NO_INGRESA: 'No ingresa',
        SALE: 'Sale', SALE_RETIENE_ELEMENTO: 'Sale y se retiene el elemento'
    };

    function chip(texto, clase) { return el('span', { class: 'chip ' + clase, text: texto }); }
    function iniciales(n) { var w = String(n || '').trim().split(/\s+/); return ((w[0] || '').charAt(0) + (w.length > 1 ? w[1].charAt(0) : '')).toUpperCase(); }
    function docTexto(p) { return (p.tipoDoc ? p.tipoDoc + ' ' : '') + (p.doc || ''); }

    // ── Lista ────────────────────────────────────────────────────────────────────────────────
    // Filtro por tipo de solicitud (solo en pantalla): `brutas` es lo que llegó, `todas` lo que pasa el filtro.
    var ftipos = SOL.filtroTipos('vigilancia', cajaTexto.closest('section') || cajaTexto.parentNode, function () { aplicarTipos(); });
    // Filtro rápido «con equipos / con herramientas»: lo dice el servidor por solicitud (Items/Resumen), así que se pide antes de filtrar.
    var fItems = '';
    function itemsPasa(p) {
        if (!fItems) return true;
        var r = resumenItems[p.solicitudId];
        return !!r && (fItems === 'EQ' ? r.equipos > 0 : r.herramientas > 0);
    }
    function aplicarTipos() {
        var ids = []; brutas.forEach(function (p) { if (ids.indexOf(p.solicitudId) < 0) ids.push(p.solicitudId); });
        var mi = secuencia;
        (fItems ? resumenDe(ids) : Promise.resolve()).then(function () {
            if (mi !== secuencia) return;
            todas = brutas.filter(function (p) { return ftipos.pasa(p.tipo) && itemsPasa(p); });
            pintarChips(); pintar();
        });
    }
    function pintarChips() {
        var host = document.getElementById('v-chips'); if (!host) return;
        host.textContent = '';
        [['', 'Todas'], ['EQ', 'Con equipos'], ['HE', 'Con herramientas o guía']].forEach(function (c) {
            host.appendChild(el('button', { type: 'button', class: 'chip-f' + (fItems === c[0] ? ' on' : ''), text: c[1], onclick: function () { fItems = c[0]; aplicarTipos(); } }));
        });
    }

    function pintarModos() {
        modos.textContent = '';
        [['HOY', 'Hoy'], ['APROBADAS', 'Todas las solicitudes (aprobadas)']].forEach(function (m) {
            modos.appendChild(el('button', { type: 'button', class: m[0] === modo ? 'on' : '', text: m[1], onclick: function () { cambiarModo(m[0]); } }));
        });
        if (d.urlItemsFormato) modos.appendChild(el('button', { type: 'button', class: 'btn btn-sm btn-info seg-der', text: 'Formatos del día (reportes)', title: 'Consolidado de equipos y herramientas de un día', onclick: formatosDia }));
        var apr = modo === 'APROBADAS';
        document.getElementById('v-desde-c').hidden = !apr; document.getElementById('v-hasta-c').hidden = !apr;
        document.getElementById('v-aviso-apr').hidden = !apr;
    }

    // Formatos del día (G-FSCA-009 equipos y G-FSCA-010 herramientas): consolidado de TODO lo que ingresó o salió ese día,
    // sin importar la búsqueda ni los filtros de la lista. Abren la vista imprimible en otra pestaña.
    function formatosDia() {
        var f = el('input', { type: 'date', 'aria-label': 'Día de los formatos' }); f.value = SOL.hoy();
        function abrir(clase) { if (f.value) window.open(d.urlItemsFormato + '?clase=' + clase + '&solicitudId=0&fecha=' + f.value, '_blank', 'noopener'); }
        var cuerpo = el('div', { class: 'stack' }, [
            el('p', { class: 'field-h', text: 'Reúne todo lo que ingresó o salió en el día elegido, sin importar la búsqueda ni los filtros de la lista. Se imprime o se exporta a PDF desde la ventana que se abre.' }),
            el('label', { class: 'field' }, [el('span', { class: 'field-l', text: 'Día' }), f]),
            el('div', { class: 'row-end' }, [
                CAF.btn({ texto: 'Equipos del día (G-FSCA-009)', modo: 'texto', clase: 'btn-azul', onclick: function () { abrir('EQUIPO'); } }),
                CAF.btn({ texto: 'Herramientas del día (G-FSCA-010)', modo: 'texto', clase: 'btn-azul', onclick: function () { abrir('HERRAMIENTA'); } })
            ])
        ]);
        CAF.modal('Formatos del día', cuerpo, [{ texto: 'Cerrar', onclick: function (c) { c(); } }], 'chico');
    }

    function cambiarModo(m) {
        if (m === modo) return;
        modo = m; grupo = 'TODOS'; todas = []; brutas = []; panelNoAut.hidden = true;
        if (modo === 'APROBADAS' && !desde.value) desde.value = SOL.hoy();
        pintarModos(); cargar();
    }

    function cargar(silencioso) {
        var mi = ++secuencia;
        var apr = modo === 'APROBADAS';
        var url = apr ? d.urlAprobadas + '?texto=' + encodeURIComponent(texto) + '&desde=' + desde.value + '&hasta=' + hasta.value : d.urlLista + '?texto=' + encodeURIComponent(texto);
        return CAF.pedir(url).then(function (r) {
            if (mi !== secuencia) return;
            if (!r.success) { if (!silencioso) CAF.aviso(r.message || 'No se pudo cargar.', 'warn'); return; }
            brutas = r.data; hayLimite = !!r.limite; resumenItems = {}; resumenProm = {};
            ftipos.registrar(brutas.map(function (p) { return p.tipo; }));
            aplicarTipos();
            if (!apr && !brutas.length && texto.trim().length >= 3) buscarNoAutorizada(mi); else panelNoAut.hidden = true;
        });
    }

    function buscarNoAutorizada(mi) {
        CAF.pedir(d.urlNoaut + '?texto=' + encodeURIComponent(texto)).then(function (r) {
            if (mi !== secuencia) return;
            panelNoAut.textContent = '';
            if (!r.success) { panelNoAut.hidden = true; return; }
            var caja = el('div', { class: 'noaut', role: 'alert' }, [el('strong', { text: 'No autorizado para hoy' })]);
            if (!r.data.length) {
                caja.appendChild(el('p', { text: 'No hay ninguna solicitud con esa persona o empresa. No debe ingresar.' }));
            } else {
                var ul = el('ul');
                r.data.forEach(function (n) {
                    ul.appendChild(el('li', { text: n.nombre + (n.doc ? ' (' + n.doc + ')' : '') + (n.empresa ? ' · ' + n.empresa : '') + ' · ' + n.codigo + ': ' + (n.motivo || n.motivoCodigo) }));
                });
                caja.appendChild(ul);
            }
            panelNoAut.appendChild(caja);
            panelNoAut.hidden = false;
        });
    }

    function grupoDe(p) { return p.grupo; }
    function cuenta(g) { return g === 'TODOS' ? todas.length : todas.filter(function (p) { return grupoDe(p) === g; }).length; }

    function pintar() {
        pills.textContent = '';
        var soloLectura = modo === 'APROBADAS';
        pills.hidden = soloLectura;
        if (!soloLectura) GRUPOS.forEach(function (g) {
            pills.appendChild(el('button', { type: 'button', class: 'tile t-' + g[0] + (grupo === g[0] ? ' on' : ''), onclick: function () { grupo = g[0]; pintar(); } }, [el('b', { text: String(cuenta(g[0])) }), el('span', { text: g[1] })]));
        });
        bloques.textContent = '';
        var visibles = soloLectura ? todas : todas.filter(function (p) { return grupo === 'TODOS' || grupoDe(p) === grupo; });
        if (!visibles.length) {
            bloques.appendChild(el('section', { class: 'card' }, [el('p', { class: 'vacio', text: todas.length ? 'No hay personas en este grupo.' : (texto ? 'Nadie coincide con la búsqueda.' : (soloLectura ? 'No hay personas aprobadas en esas fechas.' : 'No hay personas autorizadas para hoy.')) })]));
            return;
        }
        var orden = [], por = {};
        visibles.forEach(function (p) { if (!por[p.solicitudId]) { por[p.solicitudId] = []; orden.push(p.solicitudId); } por[p.solicitudId].push(p); });
        resumenDe(orden);   // una sola consulta para todas las solicitudes visibles
        orden.forEach(function (sid) {
            var l = por[sid], s = l[0];
            var exige = [s.exigeSctr ? 'SCTR' : null, s.exigeEpp ? 'EPP' : null].filter(Boolean).join(' y ');
            var cab = el('div', { class: 'blk-h' }, [
                el('div', { class: 'blk-i' }, [
                    el('div', { class: 'blk-t' }, [el('strong', { text: s.empresa || '(sin empresa)' }), SOL.chipTipo(s.tipoCodigo, s.tipo)]),
                    // Fila 2: código, hora (o fecha) de la visita y quién la recibe. Fila 3: zonas. Mismo orden en todas las solicitudes.
                    el('div', { class: 'blk-f2' }, [el('span', { class: 'field-h', text: s.codigo }),
                        el('span', { class: 'blk-hora', text: soloLectura ? 'Visita ' + SOL.fechaLarga(s.fecha) + ' ' + s.hora : 'Hora prevista ' + s.hora }),
                        s.atiende ? el('span', { class: 'atiende' }, [el('span', { class: 'atiende-l', text: 'Lo recibe' }), el('strong', { text: s.atiende }), s.atiendeFicha ? el('span', { class: 'field-h', text: s.atiendeFicha }) : null]) : null]),
                    el('div', { class: 'blk-zonas' }, [el('span', { class: 'blk-zonas-l', text: 'Zonas' }), el('strong', { text: s.zonas || 'No indicadas' })])
                ]),
                el('div', { class: 'vrow-e vrow-der' }, [exige ? chip('Exige ' + exige, 'c-obs') : null, botonesDer(s)])
            ]);
            var blk = el('section', { class: 'card blk' }, [cab]);
            l.forEach(function (p) { blk.appendChild(fila(p, soloLectura)); });
            bloques.appendChild(blk);
        });
        if (soloLectura && hayLimite) bloques.appendChild(el('div', { class: 'aviso a-warn', text: 'Se muestran las primeras 500 personas. Acote con la búsqueda o con las fechas.' }));
    }

    // Formatos impresos de la solicitud (G-FSCA-009 equipos y G-FSCA-010 herramientas): solo se ofrecen los que tienen contenido.
    // Qué hay lo dice el servidor (Items/Resumen, por solicitud), porque las marcas «Trae equipos/herramientas» solo se fijan al ingresar.
    var resumenItems = {}, resumenProm = {};
    function resumenDe(ids) {
        var faltan = ids.filter(function (i) { return !resumenProm[i]; });
        if (faltan.length && d.urlItemsResumen) {
            var pr = CAF.pedir(d.urlItemsResumen + '?ids=' + faltan.join(',')).then(function (r) {
                faltan.forEach(function (i) { resumenItems[i] = { equipos: 0, herramientas: 0 }; });
                if (r.success) (r.data || []).forEach(function (x) { resumenItems[x.solicitudId] = { equipos: x.equipos, herramientas: x.herramientas }; });
            });
            faltan.forEach(function (i) { resumenProm[i] = pr; });
        }
        return Promise.all(ids.map(function (i) { return resumenProm[i]; }).filter(Boolean));
    }
    function llenarFormatos(host, solicitudId) {
        host.textContent = '';
        var r = resumenItems[solicitudId];
        if (!r || !d.urlItemsFormato) return;
        function enl(clase, texto) { return el('a', { class: 'btn btn-sm', href: d.urlItemsFormato + '?clase=' + clase + '&solicitudId=' + solicitudId, target: '_blank', rel: 'noopener', text: texto }); }
        if (r.equipos) host.appendChild(enl('EQUIPO', 'Formato de equipos (G-FSCA-009)'));
        if (r.herramientas) host.appendChild(enl('HERRAMIENTA', 'Guía de herramientas (G-FSCA-010)'));
    }
    function hostFormatos(solicitudId) {
        var h = el('span', {}); h.style.display = 'contents';
        resumenDe([solicitudId]).then(function () { llenarFormatos(h, solicitudId); });
        return h;
    }
    // Botones de la derecha de la cabecera de una solicitud: formatos (si hay), Documentos y Verificación en grupo, pegados al borde derecho.
    function botonesDer(s) {
        var w = el('div', {}, [hostFormatos(s.solicitudId), CAF.btn({ icono: 'adjunto', texto: 'Documentos', clase: 'btn-sm', onclick: function () { documentos(s); } }), botonGrupo(s)].filter(Boolean));
        w.style.cssText = 'display:flex;flex-wrap:wrap;gap:6px;margin-left:auto;justify-content:flex-end';
        return w;
    }

    // Documentos adjuntos de la solicitud (Entrega J): disponibles desde la primera persona aprobada.
    function documentos(s) {
        CAF.modal('Documentos · ' + s.codigo, ADJ.panel({ solicitudId: s.solicitudId, urlListar: d.urlAdj, puedeAdjuntar: false, titulo: 'Documentos de la solicitud' }).nodo, [{ texto: 'Cerrar', onclick: function (c) { c(); } }], 'ancho');
    }

    function fila(p, soloLectura) {
        var e = ESTADO[p.estado] || [p.estado, 'c-pend'];
        if (p.estado === 'ESPERADA' && p.salioHoy) e = ['Salió · puede reingresar', 'c-st-reing'];   // franja de días: salida normal de hoy
        var tiempos = [];
        if (p.ingreso) tiempos.push('Ingresó ' + p.ingreso);
        if (p.salida) tiempos.push('Salió ' + p.salida);
        var botones = [], extra = null, selector = null;
        if (puede && !soloLectura && p.estado === 'ESPERADA') botones.push(CAF.btn({ icono: 'ingreso', texto: 'Validar ingreso', modo: 'texto', clase: 'btn-sm btn-primary', onclick: function () { movimiento(p, 'INGRESO'); } }));
        if (puede && !soloLectura && p.estado === 'DENTRO') botones.push(CAF.btn({ icono: 'salida', texto: p.estadoOp === 'CIERRE_FORZADO' ? 'Registrar salida (tardía)' : 'Registrar salida', modo: 'texto', clase: 'btn-sm ' + (p.estadoOp === 'CIERRE_FORZADO' ? 'btn-warn' : 'btn-azul'), onclick: function () { movimiento(p, 'SALIDA'); } }));
        if (puedeInc && !soloLectura && (p.estado === 'DENTRO' || (p.estado === 'SALIO' && incPostSalida))) botones.push(CAF.btn({ icono: 'incidencia', texto: 'Registrar incidencia', modo: 'texto', clase: 'btn-sm btn-danger', onclick: function () {
            // El Coordinador registra en la pantalla única de Incidencias, con la persona ya elegida (queda confirmada directamente).
            if (d.esCoordinador === 'Y') { window.location.href = d.urlIncidencias + '?persona=' + encodeURIComponent(p.id) + '&nombre=' + encodeURIComponent(p.nombre); return; }
            INC.registrar({ opciones: d.urlIncOpciones, personas: d.urlIncPersonas, registrar: d.urlIncRegistrar }, false, { id: p.id, nombre: p.nombre }, function () { cargar(); });
        } }));
        if (p.estado !== 'ESPERADA') botones.push(CAF.btn({ icono: 'ver', texto: 'Detalle', titulo: 'Ver detalle', clase: 'btn-sm', onclick: function () { detalle(p); } }));
        return el('div', { class: 'vrow' }, [
            el('div', { class: 'vrow-n con-sel' }, [selector, el('span', { class: 'av av-' + (p.estado === 'ESPERADA' && p.salioHoy ? 'REING' : p.estado) , text: iniciales(p.nombre), 'aria-hidden': 'true' }), el('div', { class: 'vrow-t' }, [el('strong', { text: p.nombre }), el('span', { class: 'field-h', text: docTexto(p) + (p.detalle ? ' · ' + p.detalle : '') + (p.subtipo ? ' · ' + p.subtipo : '') })])]),
            el('div', { class: 'vrow-e' }, [chip(e[0], e[1]), p.franja && p.franja !== 'NA' ? chip(p.franja === 'FUERA' ? 'Fuera de franja' : 'Franja de días', p.franja === 'FUERA' ? 'c-obs' : 'c-fr') : null,
                extra,
                p.restringido ? chip('Restringido a zona administrativa', 'c-obs') : null,
                p.traeEquipos ? chip('Equipos', 'c-eq') : null, p.traeHerramientas ? chip('Herramientas', 'c-he') : null,
                tiempos.length ? el('span', { class: 'field-h', text: tiempos.join(' · ') }) : null]),
            el('div', { class: 'vrow-e' }, botones)
        ]);
    }

    // ── Verificación en grupo (2A): un solo botón por solicitud con 2 o más personas; modal por pasos ──────────
    // Paso 1: qué acción (con cuántas personas pueden hacerla). Paso 2: a quiénes. Paso 3: el checklist o la confirmación de siempre.
    function personasDe(s) { return todas.filter(function (x) { return x.solicitudId === s.solicitudId; }); }
    function botonGrupo(s) {
        if (modo === 'APROBADAS' || !puede || personasDe(s).length < 2) return null;
        var hay = accionesGrupo(s, personasDe(s)).some(function (a) { return a.elegibles.length; });
        var b = CAF.btn({ icono: 'personas', texto: 'Verificación en grupo', modo: 'texto', clase: 'btn-sm btn-primary' });
        // Sin ninguna acción posible el botón queda bloqueado (no abre un modal vacío); se habilita solo cuando alguien pueda avanzar.
        if (hay) b.addEventListener('click', function () { grupoModal(s); });
        else { b.disabled = true; b.classList.add('is-off'); b.title = 'Por ahora ninguna persona de esta solicitud tiene una acción disponible'; }
        return b;
    }
    // Acciones posibles: validar ingreso (checklist + registro en un paso) y registrar salida.
    function accionesGrupo(s, l) {
        var a = [];
        {
            a.push({ id: 'INGRESO', titulo: 'Validar ingreso', ayuda: 'Un solo checklist; los equipos, herramientas y guías de cada persona se registran en el mismo modal.', ok: puede,
                elegibles: l.filter(function (x) { return x.estado === 'ESPERADA'; }), abre: function (ps) { checklistGrupo('INGRESO', s, ps, false); } });
            a.push({ id: 'SALIDA', titulo: 'Registrar salida', ayuda: 'Checklist de salida para todos los elegidos.', ok: puede, elegibles: l.filter(function (x) { return x.estado === 'DENTRO'; }),
                abre: function (ps) { checklistGrupo('SALIDA', s, ps, false); } });
        }
        return a.filter(function (x) { return x.ok; });
    }
    // opc.accion + opc.saltar: abre directo en el paso 2 con esa acción y todos sus elegibles marcados (acceso directo del calendario).
    function grupoModal(s, opc) {
        opc = opc || {};
        var l = personasDe(s), acciones = accionesGrupo(s, l), elegida = null, marcados = {};
        var cuerpo = el('div', { class: 'stack' });
        var mod = CAF.modal('Verificación en grupo · ' + s.codigo, cuerpo, [{ texto: 'Cancelar', onclick: function (c) { c(); } }], 'ancho');
        // F5e: cuántas personas de cada acción tienen ítems (equipos o herramientas) pendientes de conformidad o cotejo
        var pend = { INGRESO: {}, SALIDA: {} }, enPaso1 = false;
        CAF.pedir(d.urlItemsListar + '?solicitudId=' + s.solicitudId + '&personaId=0').then(function (r) {
            (r.success ? r.data : []).forEach(function (i) {
                if (i.estadoIngreso === 'PENDIENTE') pend.INGRESO[i.personaId] = (pend.INGRESO[i.personaId] || 0) + 1;
                if (i.estadoIngreso === 'CONFORME' && i.estadoSalida === 'PENDIENTE') pend.SALIDA[i.personaId] = (pend.SALIDA[i.personaId] || 0) + 1;
            });
            if (enPaso1) paso1();
        });
        function paso1() {
            enPaso1 = true;
            cuerpo.textContent = '';
            cuerpo.appendChild(el('p', { class: 'field-h', text: (s.empresa || '') + ' · ' + s.codigo + ' · ' + l.length + ' personas' }));
            cuerpo.appendChild(el('h4', { text: 'Paso 1 de 3 · ¿Qué desea hacer?' }));
            var hay = false;
            acciones.forEach(function (a) {
                var n = a.elegibles.length, off = !n; if (n) hay = true;
                var b = el('button', { type: 'button', class: 'btn vgrp-op' + (off ? ' is-off' : ''), onclick: function () { elegir(a); } }, [
                    el('strong', { text: a.titulo }), el('span', { class: 'field-h', text: ' · ' + n + (n === 1 ? ' persona puede' : ' personas pueden') + (function () { var k = a.elegibles.filter(function (x) { return (pend[a.id] || {})[x.id] > 0; }).length; return k ? ' · ' + k + (k === 1 ? ' con ítems pendientes' : ' con ítems pendientes') : ''; })() }),
                    el('span', { class: 'field-h', text: ' — ' + (off && a.nota ? a.nota : a.ayuda) })]);
                if (off) { b.disabled = true; }
                cuerpo.appendChild(b);
            });
            if (!acciones.length) cuerpo.appendChild(el('p', { class: 'vacio', text: 'Su perfil no permite registrar acciones en esta solicitud.' }));
            else if (!hay) cuerpo.appendChild(el('p', { class: 'vacio', text: 'Por ahora ninguna persona de esta solicitud tiene una acción disponible.' }));
        }
        function elegir(a) { enPaso1 = false; elegida = a; marcados = {}; a.elegibles.forEach(function (x) { marcados[x.id] = true; }); paso2(); }
        function paso2() {
            cuerpo.textContent = '';
            var a = elegida;
            cuerpo.appendChild(el('h4', { text: 'Paso 2 de 3 · ¿A quiénes? (' + a.titulo + ')' }));
            function marcar(f) { marcados = {}; a.elegibles.forEach(function (x) { if (f(x)) marcados[x.id] = true; }); paso2(); }
            var atajos = [el('span', { class: 'field-h', text: 'Atajos:' })];
            atajos.push(el('button', { type: 'button', class: 'btn btn-sm', text: 'Todos', onclick: function () { marcar(function () { return true; }); } }));
            atajos.push(el('button', { type: 'button', class: 'btn btn-sm', text: 'Ninguno', onclick: function () { marcar(function () { return false; }); } }));
            cuerpo.appendChild(el('div', { class: 'vrow-e' }, atajos));
            var ul = el('div', { class: 'stack' });
            l.forEach(function (x) {
                var puedeX = a.elegibles.indexOf(x) >= 0;
                var cb = el('input', { type: 'checkbox', 'aria-label': 'Elegir a ' + x.nombre });
                cb.checked = !!marcados[x.id]; cb.disabled = !puedeX;
                cb.addEventListener('change', function () { if (cb.checked) marcados[x.id] = true; else delete marcados[x.id]; sinc(); });
                var rol = x.subtipo || '';
                ul.appendChild(el('label', { class: 'chk' + (puedeX ? '' : ' is-off') }, [cb, el('span', {}, [el('strong', { text: x.nombre }),
                    el('span', { class: 'field-h', text: ' ' + docTexto(x) + (rol ? ' · ' + rol : '') + ' · ' + (ESTADO[x.estado] || [x.estado])[0] + (puedeX ? '' : ' · no disponible para esta acción') })])]));
            });
            cuerpo.appendChild(ul);
            var sig = CAF.btn({ icono: 'continuar', texto: 'Siguiente', modo: 'texto', clase: 'btn-primary' });
            function sinc() { var n = Object.keys(marcados).length; sig.disabled = !n; CAF.rotular(sig, 'continuar', 'Siguiente (' + n + ')'); }
            sig.addEventListener('click', function () {
                var ps = a.elegibles.filter(function (x) { return marcados[x.id]; });
                if (!ps.length) return;
                mod.cerrar(); a.abre(ps);   // paso 3: el checklist o la confirmación de siempre
            });
            sinc();
            cuerpo.appendChild(el('div', { class: 'vrow-e' }, [CAF.btn({ icono: 'atras', texto: 'Atrás', modo: 'texto', onclick: function () { opc.saltar = false; paso1(); } }), sig]));
        }
        var inicial = opc.accion ? acciones.filter(function (x) { return x.id === opc.accion && x.elegibles.length; })[0] : null;
        if (opc.saltar && inicial) elegir(inicial); else paso1();
    }

    desde.addEventListener('change', cargar); hasta.addEventListener('change', cargar);
    cajaTexto.addEventListener('input', function () { clearTimeout(temporizador); temporizador = setTimeout(function () { texto = cajaTexto.value.trim(); cargar(); }, 300); });

    // ── Detalle de la persona ────────────────────────────────────────────────────────────────
    function detalle(p) {
        var cuerpo = el('div', { class: 'stack' }, [el('p', { class: 'vacio', text: 'Cargando...' })]);
        CAF.modal(p.nombre, cuerpo, [{ texto: 'Cerrar', onclick: function (c) { c(); } }], 'ancho');
        CAF.pedir(d.urlDetalle + '?id=' + p.id).then(function (r) {
            cuerpo.textContent = '';
            if (!r.success) { cuerpo.appendChild(el('p', { class: 'err', text: r.message || 'No se pudo cargar.' })); return; }
            cuerpo.appendChild(el('p', { class: 'field-h', text: docTexto(p) + ' · ' + (p.empresa || '') + ' · ' + p.codigo }));
            var fmw = el('div', { class: 'row-end' }, [hostFormatos(p.solicitudId)]); cuerpo.appendChild(fmw);
            if (!r.data.length) { cuerpo.appendChild(el('p', { class: 'vacio', text: 'Todavía no tiene movimientos registrados.' })); return; }
            r.data.forEach(function (m) {
                var cab = el('div', { class: 'regbox-h' }, [
                    el('strong', { text: (m.tipo === 'INGRESO' ? 'Ingreso' : 'Salida') + ' · ' + m.hora }),
                    chip(RESULTADO[m.resultado] || m.resultado || '', m.resultado === 'NO_INGRESA' ? 'c-rec' : (m.resultado === 'INGRESA' || m.resultado === 'SALE' ? 'c-ok' : 'c-obs')),
                    m.tardio ? chip('Registro tardío', 'c-obs') : null, m.desviacion ? chip('Desviación ' + m.desviacion, 'c-obs') : null,
                    m.vigilante ? el('span', { class: 'field-h', text: 'Vigilante: ' + m.vigilante }) : null]);
                var ul = el('ul', { class: 'checks' });
                m.items.forEach(function (i) { ul.appendChild(el('li', { class: i.cumple ? 'ok' : 'no', text: (i.cumple ? '✓ ' : '✗ ') + i.texto })); });
                cuerpo.appendChild(el('div', { class: 'regbox' }, [cab, ul, m.observacion ? el('p', { class: 'field-h', text: 'Observación: ' + m.observacion }) : null]));
            });
        });
    }

    // ── Ingreso / salida ─────────────────────────────────────────────────────────────────────
    function nombres(personas) {
        var ul = el('ul', { class: 'vlista' });
        personas.forEach(function (x) { ul.appendChild(el('li', { text: x.nombre + (x.subtipo ? ' · ' + x.subtipo : '') })); });
        return ul;
    }
    function ids(personas) { return personas.map(function (x) { return x.id; }); }
    function urlsItems() { return { listar: d.urlItemsListar, declarar: d.urlItemsDeclarar, quitar: d.urlItemsQuitar, conformidad: d.urlItemsConformidad, cotejar: d.urlItemsCotejar, firmar: d.urlItemsFirmar, buscar: d.urlItemsBuscar, sugerir: d.urlItemsSugerir, guia: d.urlItemsGuia, guiaGuardar: d.urlItemsGuiaGuardar, permisos: d.urlItemsPermisos, ultimos: d.urlItemsUltimos, formato: d.urlItemsFormato }; }
    function listo() { }   // (2A) la selección ahora vive dentro del modal «Verificación en grupo»

    // D-275: en la verificación/ingreso en grupo, Vigilancia marca por persona quién trae equipos o herramientas (lo descubre en la puerta).
    // Cada marcada necesita su respaldo antes de registrar; un mismo respaldo puede cubrir a varias.
    function cajaRespaldoGrupo(ctx, cat, pendientes, repintar) {
        var eq = cat === 'eq', categoria = eq ? 'EQUIPOS' : 'HERRAMIENTAS_MATERIALES';
        var caja = el('div', { class: 'regbox' });
        caja.appendChild(el('div', { class: 'regbox-h' }, [el('strong', { text: (eq ? 'Respaldo de equipos (formato G-FSCA-009)' : 'Respaldo de herramientas o materiales') + ' · ' + pendientes.map(function (x) { return x.nombre; }).join('; ') }), chip('Falta registrar', 'c-obs')]));
        var tipo = el('select');
        if (eq) tipo.appendChild(el('option', { value: 'G_FSCA_009', text: 'Formato G-FSCA-009' }));
        else { tipo.appendChild(el('option', { value: 'GUIA_REMISION', text: 'Guía de remisión' })); tipo.appendChild(el('option', { value: 'GUIA_MANUAL_G_FSCA_010', text: 'Guía manual G-FSCA-010' })); }
        var num = el('input', { type: 'text', maxlength: '50', autocomplete: 'off', placeholder: 'Serie y número de la guía' });
        var campoNum = SOL.campo('Número de la guía de remisión *', num);
        var obs = el('input', { type: 'text', maxlength: '500', autocomplete: 'off', placeholder: 'Observación (opcional)' });
        var err = el('p', { class: 'err', hidden: true });
        function sinc() { campoNum.hidden = tipo.value !== 'GUIA_REMISION'; }
        tipo.addEventListener('change', sinc); sinc();
        var btn = el('button', { type: 'button', class: 'btn btn-sm btn-primary', text: 'Registrar respaldo' });
        btn.addEventListener('click', function () {
            btn.disabled = true; err.hidden = true;
            CAF.pedir(d.urlRespaldo, { method: 'POST', body: { categoria: categoria, tipo: tipo.value, numero: tipo.value === 'GUIA_REMISION' ? num.value : null, personasIds: ids(pendientes), observacion: obs.value } }).then(function (r) {
                btn.disabled = false;
                if (!r.success) { err.textContent = SOL.errores(r); err.hidden = false; return; }
                pendientes.forEach(function (x) { ctx.respOk[cat][x.id] = true; });
                CAF.aviso('Respaldo registrado.');
                repintar();
            });
        });
        [SOL.campo('Tipo de respaldo', tipo), campoNum, SOL.campo('Observación', obs), err, el('div', {}, [btn])].forEach(function (x) { caja.appendChild(x); });
        return caja;
    }

    // Tabla «¿quién trae qué?» + cajas de respaldo; cambiar una marca vuelve a pedir los ítems (los hay condicionados a equipos o herramientas).
    function quienesTrae(ctx, personas, marcas, alCambiar) {
        var raiz = el('div', { class: 'stack' }), zonaResp = el('div', { class: 'stack' });
        raiz.appendChild(el('p', { class: 'field-h', text: 'Marque a quien trae equipos o herramientas: a cada uno se le registrará lo suyo y se le pedirá su respaldo.' }));
        personas.forEach(function (x) {
            function casilla(clave, texto) {
                var cb = el('input', { type: 'checkbox' }); cb.checked = marcas[x.id][clave];
                var lb = el('label', { class: 'chk' + (cb.checked ? ' on' : '') }, [cb, el('span', { text: texto })]);
                cb.addEventListener('change', function () { marcas[x.id][clave] = cb.checked; lb.classList.toggle('on', cb.checked); pintarResp(); alCambiar(); });
                return lb;
            }
            raiz.appendChild(el('div', { class: 'fila' }, [el('span', { class: 'f-l', text: x.nombre + (x.subtipo ? ' · ' + x.subtipo : '') }), casilla('eq', 'Equipos'), casilla('he', 'Herramientas')]));
        });
        raiz.appendChild(zonaResp);
        function pintarResp() {
            zonaResp.textContent = '';
            ['eq', 'he'].forEach(function (cat) {
                var marcadas = personas.filter(function (x) { return marcas[x.id][cat]; });
                var pend = marcadas.filter(function (x) { return !ctx.respOk[cat][x.id] && !(ctx.itemsDe && ctx.itemsDe[x.id] && ctx.itemsDe[x.id][cat]); });
                if (pend.length) zonaResp.appendChild(cajaRespaldoGrupo(ctx, cat, pend, pintarResp));
                else if (marcadas.length) zonaResp.appendChild(el('div', { class: 'regbox-h' }, [el('strong', { text: (cat === 'eq' ? 'Respaldo de equipos' : 'Respaldo de herramientas o materiales') }), chip('Registrado', 'c-ok')]));
            });
        }
        pintarResp();
        return raiz;
    }

    // Ítems de la selección: la unión de los de cada rol (la placa y la documentación de la carga solo aplican a transportistas).
    function itemsUnion(etapa, personas, marcas) {
        var reps = [], vistos = {};
        personas.forEach(function (x) { var k = 'A'; if (!vistos[k]) { vistos[k] = true; reps.push({ k: k, p: x }); } });
        var eq = etapa === 'SALIDA' ? personas.some(function (x) { return x.traeEquipos; }) : !!marcas && personas.some(function (x) { return marcas[x.id] && marcas[x.id].eq; });   // D-275: en el ingreso lo marca Vigilancia por persona
        var he = etapa === 'SALIDA' ? personas.some(function (x) { return x.traeHerramientas; }) : !!marcas && personas.some(function (x) { return marcas[x.id] && marcas[x.id].he; });
        return Promise.all(reps.map(function (r) {
            return CAF.pedir(d.urlChecklist + '?id=' + r.p.id + '&etapa=' + etapa + '&equipos=' + eq + '&herramientas=' + he).then(function (res) { return { k: r.k, res: res }; });
        })).then(function (lista) {
            var mapa = {}, orden = [], error = null;
            lista.forEach(function (x) {
                if (!x.res.success) { error = x.res.message || 'No se pudo cargar el checklist.'; return; }
                x.res.data.forEach(function (i) { if (!mapa[i.id]) { mapa[i.id] = { id: i.id, texto: i.texto, ayuda: i.ayuda, critico: i.critico, roles: {} }; orden.push(i.id); } mapa[i.id].roles[x.k] = true; });
            });
            return { error: error, items: orden.map(function (id) { return mapa[id]; }), mixto: reps.length > 1 };
        });
    }

    // Tipo de salida de un contratista con franja de días: normal (puede reingresar hoy) o definitiva (no vuelve hoy).
    function campoTipoSalida() {
        var sel = el('select', {}, [el('option', { value: 'N', text: 'Salida (puede reingresar hoy)' }), el('option', { value: 'Y', text: 'Salida definitiva (no vuelve a ingresar hoy)' })]);
        return { campo: SOL.campo('Tipo de salida', sel), definitiva: function () { return sel.value === 'Y'; } };
    }

    // Verificar datos o registrar salida de varias personas con UN solo checklist; las respuestas se guardan por persona.
    function checklistGrupo(etapa, s, personas, verif, anticipada) {
        var ingreso = etapa === 'INGRESO', enviando = false, ctx = null;
        var cuerpo = el('div', { class: 'stack' }, [el('p', { class: 'vacio', text: 'Cargando...' })]);
        CAF.modal((ingreso ? (verif ? 'Verificar datos · ' : 'Validar ingreso · ') : (anticipada ? 'Salida anticipada · ' : 'Registrar salida · ')) + personas.length + ' persona(s)', cuerpo, [
            { texto: 'Cancelar', onclick: function (c) { c(); } },
            { texto: ingreso ? (verif ? 'Registrar verificación' : 'Registrar ingreso') : (anticipada ? 'Registrar salida anticipada' : 'Registrar salida'), tipo: 'primary', onclick: function (c) { if (ctx && !enviando) enviarGrupo(ctx, c, function (v) { enviando = v; }); } }
        ], 'ancho');
        var marcas = {};   // D-275: id → {eq, he}; solo se editan en el ingreso
        personas.forEach(function (x) { marcas[x.id] = { eq: !!x.traeEquipos, he: !!x.traeHerramientas }; });
        itemsUnion(etapa, personas, marcas).then(function (u) {
            cuerpo.textContent = '';
            if (u.error) { cuerpo.appendChild(el('p', { class: 'err', text: u.error })); return; }
            ctx = { etapa: etapa, s: s, personas: personas, anticipada: !!anticipada, items: u.items, resp: {}, marcas: marcas, respOk: { eq: {}, he: {} }, error: el('p', { class: 'err', hidden: true, role: 'alert' }), desv: null };
            cuerpo.appendChild(el('p', { class: 'field-h', text: (s.empresa || '') + ' · ' + s.codigo }));
            ctx.itemsDe = {}; ctx.zonasItems = {};
            var quienesHost = el('div');
            function pintarQuienes() { quienesHost.textContent = ''; quienesHost.appendChild(nombres(personas)); }
            pintarQuienes(); cuerpo.appendChild(quienesHost);
            cuerpo.appendChild(el('div', { class: 'aviso a-info', text: 'Un solo checklist para todos los marcados.' + (u.mixto ? ' Los ítems que dicen «Solo conductores» se exigen únicamente a ellos.' : '') +
                (ingreso ? ' Si alguien no cumple, ciérrelo y verifíquelo aparte para que la desviación sea solo suya. Los equipos y herramientas de cada persona (y la guía de remisión, si trae una física) se registran en su apartado, más abajo.' : '') }));
            // F5e: equipos y herramientas de cada persona (conformidad al ingreso, cotejo y firma a la salida). Quien quede pendiente se deja aparte al registrar.
            cuerpo.appendChild(el('h4', { text: 'Equipos y herramientas de cada persona' }));
            cuerpo.appendChild(el('p', { class: 'field-h', text: ingreso ? 'Dé la conformidad y, si la firma está habilitada, tome la firma de cada persona que trae equipos o herramientas. Quien quede pendiente no se registra ahora: se atiende aparte.' : 'Marque a la salida si cada persona presenta sus equipos y herramientas y, si la firma está habilitada, tome su firma. Quien quede pendiente no se registra ahora: se atiende aparte (allí puede forzar la salida).' }));
            personas.forEach(function (x) {
                var sum = el('summary', { text: x.nombre + ' · cargando…' }), det = el('details', { class: 'sub-card' }, [sum]), abierto = false;
                var z = ITM.vigilancia({ personaId: x.id, solicitudId: s.solicitudId, etapa: etapa, urls: urlsItems(), alListar: function (todos) {
                    var eq = todos.filter(function (i) { return i.clase === 'EQUIPO'; }).length, he = todos.filter(function (i) { return i.clase === 'HERRAMIENTA'; }).length;
                    var antes = JSON.stringify(ctx.itemsDe[x.id] || {}); ctx.itemsDe[x.id] = { eq: eq, he: he };   // las marcas salen de lo declarado
                    sum.textContent = x.nombre + ' · ' + (todos.length ? todos.length + ' ítem(s)' : 'sin ítems declarados');
                    if (todos.length && !abierto) { abierto = true; det.open = true; }
                    if (ingreso) {
                        var cambio = false;
                        if (eq && !marcas[x.id].eq) { marcas[x.id].eq = true; cambio = true; }
                        if (he && !marcas[x.id].he) { marcas[x.id].he = true; cambio = true; }
                        if (cambio || antes !== JSON.stringify(ctx.itemsDe[x.id])) { pintarQuienes(); if (cambio && ctx.recargar) ctx.recargar(); }
                    }
                } });
                ctx.zonasItems[x.id] = z; det.appendChild(z.nodo); cuerpo.appendChild(det);
            });
            var zonaCheck = el('div', { class: 'stack' }), zonaDesv = el('div');
            cuerpo.appendChild(el('h4', { text: 'Checklist de ' + (ingreso ? 'ingreso' : 'salida') }));
            cuerpo.appendChild(zonaCheck); cuerpo.appendChild(zonaDesv);
            ctx.obs = el('textarea', { rows: '2', maxlength: '1000', placeholder: 'Observación (opcional)' });
            if (anticipada) {
                cuerpo.appendChild(el('div', { class: 'aviso a-warn', text: 'Esto se registrará con observación para el Coordinador: Almacén aún no terminó la atención, así que no es la salida normal.' }));
                ctx.motivo = el('textarea', { rows: '2', maxlength: '300', placeholder: 'Motivo de la salida anticipada (obligatorio)', 'aria-required': 'true' });
                cuerpo.appendChild(SOL.campo('Motivo de la salida anticipada', ctx.motivo));
            }
            if (!ingreso && personas.some(function (x) { return x.franja && x.franja !== 'NA'; })) { ctx.tipoSalida = campoTipoSalida(); cuerpo.appendChild(ctx.tipoSalida.campo); }
            cuerpo.appendChild(SOL.campo('Observación', ctx.obs)); cuerpo.appendChild(ctx.error);
            u.items.forEach(function (i) { ctx.resp[i.id] = false; });
            function pintar2() {
                zonaCheck.textContent = '';
                if (!ctx.items.length) { zonaCheck.appendChild(el('p', { class: 'vacio', text: ctx.etapa === 'SALIDA' ? 'Para esta salida no hay ítems de checklist: puede registrarla directamente.' : 'No hay ítems configurados.' })); return; }
                var todosCb = el('input', { type: 'checkbox' });
                todosCb.addEventListener('change', function () { ctx.items.forEach(function (i) { ctx.resp[i.id] = todosCb.checked; }); pintar2(); sinc(); });
                zonaCheck.appendChild(el('label', { class: 'chk-all' }, [todosCb, el('span', { text: 'Marcar todo como cumplido' })]));
                var todosSi = true;
                ctx.items.forEach(function (i) {
                    var cb = el('input', { type: 'checkbox' });
                    cb.checked = ctx.resp[i.id] === true; if (!cb.checked) todosSi = false;
                    cb.addEventListener('change', function () { ctx.resp[i.id] = cb.checked; pintar2(); sinc(); });
                    var solo = u.mixto && !(i.roles.T && i.roles.A) ? chip(i.roles.T ? 'Solo conductores' : 'Solo ayudantes', 'c-line') : null;
                    zonaCheck.appendChild(el('label', { class: 'chk' + (cb.checked ? ' on' : '') }, [cb, el('span', {}, [el('span', { text: i.texto }), i.critico ? chip('Crítico', 'c-rec') : null, solo, i.ayuda ? el('span', { class: 'field-h', text: ' ' + i.ayuda }) : null])]));
                });
                todosCb.checked = todosSi;
            }
            function sinc() {
                var fallan = ctx.items.filter(function (i) { return ctx.resp[i.id] !== true; });
                ctx.fallan = fallan;
                if (!fallan.length) { zonaDesv.textContent = ''; ctx.desv = null; return; }
                if (ctx.desv) { ctx.desv.actualizar(fallan); return; }
                zonaDesv.textContent = ''; zonaDesv.appendChild(el('p', { class: 'vacio', text: 'Cargando...' }));
                cargarOpDesv(etapa).then(function (op) {
                    zonaDesv.textContent = '';
                    if (!op) { zonaDesv.appendChild(el('p', { class: 'err', text: 'No se pudieron cargar las opciones de desviación.' })); return; }
                    ctx.desv = bloqueDesviacion(etapa, op, zonaDesv); ctx.desv.actualizar(ctx.fallan || fallan);
                });
            }
            // D-275: al cambiar quién trae equipos o herramientas se piden de nuevo los ítems, conservando lo ya respondido
            ctx.recargar = function () {
                itemsUnion(etapa, personas, marcas).then(function (u2) {
                    if (u2.error) { ctx.error.textContent = u2.error; ctx.error.hidden = false; return; }
                    var previo = ctx.resp; ctx.resp = {};
                    u2.items.forEach(function (i) { ctx.resp[i.id] = previo[i.id] === true; });
                    ctx.items = u2.items; u = u2; pintar2(); sinc();
                });
            };
            pintar2(); sinc();
        });
    }
    function enviarGrupo(ctx, cerrar, marcar) {
        var ingreso = ctx.etapa === 'INGRESO';
        ctx.error.hidden = true;
        function falla(t) { ctx.error.textContent = t; ctx.error.hidden = false; }
        if (ctx.anticipada && (ctx.motivo.value || '').trim().length < 5) { falla('Escriba el motivo de la salida anticipada (mínimo 5 caracteres).'); ctx.motivo.focus(); return; }   // D-245: el motivo es obligatorio
        if (!ctx.items.length && ingreso) { falla('No hay ítems de checklist para responder.'); return; }   // la salida puede no tener ítems (p. ej. un ayudante de descarga)
        if (ctx.fallan && ctx.fallan.length && !ctx.desv) { falla('Espere a que se carguen las opciones de la desviación.'); return; }
        // F5e: quien tiene ítems sin resolver (conformidad, cotejo o firma) no se registra ahora: queda aparte para atenderlo individualmente
        var listos = [], aparte = [];
        ctx.personas.forEach(function (x) {
            var z = ctx.zonasItems && ctx.zonasItems[x.id], es = z ? z.estado() : null, falta = '';
            if (es && es.pendientes > 0) falta = ingreso ? 'falta dar conformidad a ' + es.nombres.join(', ') : 'falta cotejar ' + es.nombres.join(', ');
            else if (es && es.necesitaFirma) falta = 'falta su firma';
            else if (es && es.noPresentados) falta = 'tiene ítems que no presenta (requiere desviación propia)';
            if (falta) aparte.push({ p: x, falta: falta }); else listos.push(x);
        });
        if (!listos.length) { falla('Nadie está listo para registrar: ' + aparte.map(function (a) { return a.p.nombre + ' (' + a.falta + ')'; }).join('; ') + '.'); return; }
        if (aparte.length && !ctx.confirmoAparte) {
            CAF.modal('Algunas personas quedan aparte', el('div', { class: 'stack' }, [
                el('p', { text: 'Se registrará a ' + listos.length + ' persona(s). Estas quedan sin registrar para atenderlas individualmente:' }),
                el('ul', { class: 'vlista' }, aparte.map(function (a) { return el('li', { text: a.p.nombre + ' — ' + a.falta }); }))]),
                [{ texto: 'Volver', onclick: function (c) { c(); } },
                 { texto: 'Registrar a las demás', tipo: 'primary', onclick: function (c) { c(); ctx.confirmoAparte = true; enviarGrupo(ctx, cerrar, marcar); } }], 'chico');
            return;
        }
        ctx.confirmoAparte = false;
        var cuerpo = {
            solicitudId: ctx.s.solicitudId, personasIds: ids(listos),
            items: ctx.items.map(function (i) { return { id: i.id, cumple: ctx.resp[i.id] === true }; }),
            observacion: ctx.obs.value, desviacion: ctx.fallan && ctx.fallan.length && ctx.desv ? ctx.desv.valores() : null
        };
        if (ctx.anticipada) cuerpo.motivo = (ctx.motivo.value || '').trim();
        if (!ingreso && ctx.tipoSalida && ctx.tipoSalida.definitiva()) cuerpo.definitiva = true;
        if (ingreso && ctx.marcas) {   // D-275
            cuerpo.conEquiposIds = listos.filter(function (x) { return ctx.marcas[x.id].eq; }).map(function (x) { return x.id; });
            cuerpo.conHerramientasIds = listos.filter(function (x) { return ctx.marcas[x.id].he; }).map(function (x) { return x.id; });
        }
        marcar(true);
        CAF.pedir(ingreso ? d.urlVerificarGrupo : d.urlSalidaGrupo, { method: 'POST', body: cuerpo }).then(function (r) {
            marcar(false);
            if (!r.success) { falla(r.message || 'No se pudo registrar.'); return; }
            listo(listos); cerrar();
            CAF.aviso((r.message || 'Registrado.') + (aparte.length ? ' Quedaron aparte: ' + aparte.map(function (a) { return a.p.nombre; }).join(', ') + '.' : ''), aparte.length ? 'warn' : undefined);
            cargar();
        });
    }

    function movimiento(p, etapa, verificacion) {
        var cuerpo = el('div', { class: 'stack' }, [el('p', { class: 'vacio', text: 'Cargando...' })]);
        var enviando = false, ctx = null;
        var m = CAF.modal((etapa === 'INGRESO' ? (verificacion ? 'Verificar datos · ' : 'Validar ingreso · ') : 'Registrar salida · ') + p.nombre, cuerpo, [
            { texto: 'Cancelar', onclick: function (c) { c(); } },
            { texto: etapa === 'INGRESO' ? (verificacion ? 'Registrar verificación' : 'Registrar ingreso') : 'Registrar salida', tipo: 'primary', onclick: function (c) { if (ctx && !enviando) enviar(ctx, c, function (v) { enviando = v; }); } }
        ], 'ancho');
        CAF.pedir(d.urlFicha + '?id=' + p.id).then(function (r) {
            cuerpo.textContent = '';
            if (!r.success) { cuerpo.appendChild(el('p', { class: 'err', text: r.message || 'No se pudo cargar.' })); return; }
            ctx = armar(p, etapa, r.data, cuerpo);
        });
    }

    function armar(p, etapa, f, cuerpo) {
        var ingreso = etapa === 'INGRESO';
        var ctx = { p: p, f: f, etapa: etapa, items: [], resp: {}, equipos: f.traeEquipos, herramientas: f.traeHerramientas,
                    respEq: f.respaldoEquipos, respHe: f.respaldoHerramientas, error: el('p', { class: 'err', hidden: true, role: 'alert' }) };
        ctx.resp = {};

        var puedeNormal = ingreso ? f.puedeIngreso : f.puedeSalida;
        var motivo = ingreso ? f.motivoNoIngreso : f.motivoNoSalida;
        var puedeTardio = ingreso ? f.puedeIngresoTardio : f.puedeSalida;

        cuerpo.appendChild(el('p', { class: 'field-h', text: docTexto(p) + ' · ' + (f.empresa || '') + ' · ' + f.codigo + (f.zonas ? ' · Zonas: ' + f.zonas : '') }));
        if (f.exigeSctr || f.exigeEpp) cuerpo.appendChild(el('div', { class: 'aviso a-info', text: 'Esta visita exige ' + [f.exigeSctr ? 'SCTR' : null, f.exigeEpp ? 'EPP' : null].filter(Boolean).join(' y ') + '.' }));
        if (ingreso && f.restringido) cuerpo.appendChild(el('div', { class: 'aviso a-warn', text: 'Acceso restringido a la zona administrativa.' }));

        // Tardío
        var tardio = el('input', { type: 'checkbox' });
        var hora = el('input', { type: 'time' });
        ctx.tardio = tardio; ctx.hora = hora;
        tardio.addEventListener('change', function () { if (ctx.items && ctx.items.length >= 0) sincDesv(); });
        var bloqueTardio = el('div', { class: 'sub-card', hidden: true }, [
            SOL.campo('Hora real del ' + (ingreso ? 'ingreso' : 'salida') + ' *', hora, 'Hora de hoy en que ocurrió. Debe explicar el motivo en la observación.')]);
        var modoTardio = false;

        if (!puedeNormal && !puedeTardio) {
            cuerpo.appendChild(el('div', { class: 'aviso a-warn', text: motivo || 'No se puede registrar este movimiento ahora.' }));
            ctx.bloqueado = true;
            return ctx;
        }
        if (ingreso && f.fueraFranja) cuerpo.appendChild(el('div', { class: 'aviso a-warn', text: 'Este contratista llega fuera de la franja autorizada (otro día u otro horario). Puede ingresar solo si registra una desviación con el Coordinador que lo autoriza.' }));
        if (!puedeNormal && puedeTardio) {
            cuerpo.appendChild(el('div', { class: 'aviso a-warn', text: (motivo || 'Fuera del horario normal.') + ' Solo puede registrarlo como registro tardío.' }));
            tardio.checked = true; tardio.disabled = true; modoTardio = true;
        }
        if (puedeNormal && puedeTardio) {
            cuerpo.appendChild(el('label', { class: 'chk' }, [tardio, el('span', { text: 'Es un registro tardío (indicar la hora real)' })]));
        }
        cuerpo.appendChild(bloqueTardio);
        function sincTardio() { bloqueTardio.hidden = !tardio.checked; }
        tardio.addEventListener('change', sincTardio); sincTardio();

        // F5e: lo que la persona declaró (equipos G-FSCA-009 y herramientas G-FSCA-010): conformidad al ingreso, cotejo a la salida y firma.
        ctx.itemsEq = 0; ctx.itemsHe = 0;
        var zonaItems = ITM.vigilancia({
            personaId: p.id, solicitudId: p.solicitudId, etapa: etapa,
            urls: urlsItems(),
            alListar: function (todos) {
                ctx.itemsEq = todos.filter(function (i) { return i.clase === 'EQUIPO'; }).length;
                ctx.itemsHe = todos.filter(function (i) { return i.clase === 'HERRAMIENTA'; }).length;
                // Ya no se pregunta «trae equipos / herramientas»: lo decide la lista declarada.
                if (ingreso && typeof tEq !== 'undefined') {
                    if (!!ctx.itemsEq !== tEq.checked) { tEq.checked = !!ctx.itemsEq; tEq.dispatchEvent(new Event('change')); }
                    if (!!ctx.itemsHe !== tHe.checked) { tHe.checked = !!ctx.itemsHe; tHe.dispatchEvent(new Event('change')); }
                }
                if (typeof pintarResp === 'function') pintarResp();
            }
        });
        ctx.zonaItems = zonaItems;
        cuerpo.appendChild(el('h4', { text: 'Equipos y herramientas' }));
        cuerpo.appendChild(zonaItems.nodo);

        // Equipos y herramientas (solo ingreso)
        var zonaResp = el('div', { class: 'stack' });
        if (ingreso) {
            var tEq = el('input', { type: 'checkbox' }), tHe = el('input', { type: 'checkbox' });
            tEq.checked = ctx.equipos; tHe.checked = ctx.herramientas;
            // Los marcadores siguen existiendo (la base y el checklist condicional los usan) pero no se muestran.
            tEq.addEventListener('change', function () { ctx.equipos = tEq.checked; pintarResp(); recargarChecklist(); });
            tHe.addEventListener('change', function () { ctx.herramientas = tHe.checked; pintarResp(); recargarChecklist(); });
            cuerpo.appendChild(zonaResp);
        }

        function pintarResp() {
            zonaResp.textContent = '';
            // F5e: si la persona declaró sus ítems, la lista reemplaza al respaldo en papel
            if (ctx.equipos && !ctx.itemsEq) zonaResp.appendChild(cajaRespaldo(ctx, 'EQUIPOS'));
            if (ctx.herramientas && !ctx.itemsHe) zonaResp.appendChild(cajaRespaldo(ctx, 'HERRAMIENTAS_MATERIALES'));
        }
        pintarResp();

        // Checklist
        var zonaCheck = el('div', { class: 'stack' });
        cuerpo.appendChild(el('h4', { text: 'Checklist de ' + (ingreso ? 'ingreso' : 'salida') }));
        cuerpo.appendChild(zonaCheck);
        var zonaDesv = el('div');
        cuerpo.appendChild(zonaDesv);
        ctx.zonaDesv = zonaDesv;

        // Observación
        var obs = el('textarea', { rows: '2', maxlength: '1000', placeholder: 'Observación (obligatoria si es registro tardío)' });
        ctx.obs = obs;
        if (etapa === 'SALIDA' && p.franja && p.franja !== 'NA') { ctx.tipoSalida = campoTipoSalida(); cuerpo.appendChild(ctx.tipoSalida.campo); }
        cuerpo.appendChild(SOL.campo('Observación', obs));
        cuerpo.appendChild(ctx.error);

        function pintarChecklist() {
            zonaCheck.textContent = '';
            if (!ctx.items.length) { zonaCheck.appendChild(el('p', { class: 'vacio', text: ctx.etapa === 'SALIDA' ? 'Para esta salida no hay ítems de checklist: puede registrarla directamente.' : 'No hay ítems configurados.' })); return; }
            var todos = el('input', { type: 'checkbox' });
            todos.addEventListener('change', function () { ctx.items.forEach(function (i) { ctx.resp[i.id] = todos.checked; }); pintarChecklist(); sincDesv(); });
            zonaCheck.appendChild(el('label', { class: 'chk-all' }, [todos, el('span', { text: 'Marcar todo como cumplido' })]));
            var algunoNo = false, todosSi = true;
            ctx.items.forEach(function (i) {
                var cb = el('input', { type: 'checkbox' });
                cb.checked = ctx.resp[i.id] === true;
                if (!cb.checked) todosSi = false;
                cb.addEventListener('change', function () { ctx.resp[i.id] = cb.checked; pintarChecklist(); sincDesv(); });
                zonaCheck.appendChild(el('label', { class: 'chk' + (cb.checked ? ' on' : '') }, [cb, el('span', {}, [
                    el('span', { text: i.texto }), i.critico ? chip('Crítico', 'c-rec') : null, i.ayuda ? el('span', { class: 'field-h', text: ' ' + i.ayuda }) : null])]));
            });
            todos.checked = todosSi;
        }
        ctx.pintarChecklist = pintarChecklist;

        function recargarChecklist() {
            var q = '?id=' + p.id + '&etapa=' + etapa + '&equipos=' + (ctx.equipos ? 'true' : 'false') + '&herramientas=' + (ctx.herramientas ? 'true' : 'false');
            CAF.pedir(d.urlChecklist + q).then(function (r) {
                if (!r.success) { zonaCheck.textContent = ''; zonaCheck.appendChild(el('p', { class: 'err', text: r.message || 'No se pudo cargar el checklist.' })); return; }
                ctx.items = r.data;
                var nuevo = {};
                ctx.items.forEach(function (i) { nuevo[i.id] = ctx.resp[i.id] === true; });
                ctx.resp = nuevo;
                pintarChecklist(); sincDesv();
            });
        }
        recargarChecklist();

        // Desviación: aparece cuando algún ítem no se cumple
        function sincDesv() {
            var fallan = ctx.items.filter(function (i) { return ctx.resp[i.id] !== true; });
            // D-227: el contratista que llega fuera de sus días u horario ingresa solo con desviación (aunque cumpla todo el checklist)
            if (ingreso && f.fueraFranja && !tardio.checked) fallan = fallan.concat([{ id: 0, texto: 'Ingreso fuera de la franja autorizada (día u horario)', critico: false }]);
            ctx.fallan = fallan;
            if (!fallan.length) { zonaDesv.textContent = ''; ctx.desv = null; return; }
            if (ctx.desv) { ctx.desv.actualizar(fallan); return; }
            zonaDesv.textContent = '';
            zonaDesv.appendChild(el('p', { class: 'vacio', text: 'Cargando...' }));
            cargarOpDesv(etapa).then(function (op) {
                zonaDesv.textContent = '';
                if (!op) { zonaDesv.appendChild(el('p', { class: 'err', text: 'No se pudieron cargar las opciones de desviación.' })); return; }
                ctx.desv = bloqueDesviacion(etapa, op, zonaDesv);
                ctx.desv.actualizar(ctx.fallan || fallan);
            });
        }
        return ctx;
    }

    // Respaldo de equipos / herramientas
    function cajaRespaldo(ctx, categoria) {
        var eq = categoria === 'EQUIPOS';
        var ya = eq ? ctx.respEq : ctx.respHe;
        var caja = el('div', { class: 'regbox' });
        var titulo = eq ? 'Respaldo de equipos (formato G-FSCA-009)' : 'Respaldo de herramientas o materiales';
        caja.appendChild(el('div', { class: 'regbox-h' }, [el('strong', { text: titulo }), ya ? chip('Registrado', 'c-ok') : chip('Falta registrar', 'c-obs')]));
        if (ya) return caja;
        var tipo = el('select');
        if (eq) tipo.appendChild(el('option', { value: 'G_FSCA_009', text: 'Formato G-FSCA-009' }));
        else { tipo.appendChild(el('option', { value: 'GUIA_REMISION', text: 'Guía de remisión' })); tipo.appendChild(el('option', { value: 'GUIA_MANUAL_G_FSCA_010', text: 'Guía manual G-FSCA-010' })); }
        var num = el('input', { type: 'text', maxlength: '50', autocomplete: 'off', placeholder: 'Serie y número de la guía' });
        var campoNum = SOL.campo('Número de la guía de remisión *', num);
        var obs = el('input', { type: 'text', maxlength: '500', autocomplete: 'off', placeholder: 'Observación (opcional)' });
        var err = el('p', { class: 'err', hidden: true });
        function sinc() { campoNum.hidden = tipo.value !== 'GUIA_REMISION'; }
        tipo.addEventListener('change', sinc); sinc();
        var btn = el('button', { type: 'button', class: 'btn btn-sm btn-primary', text: 'Registrar respaldo' });
        btn.addEventListener('click', function () {
            btn.disabled = true; err.hidden = true;
            CAF.pedir(d.urlRespaldo, { method: 'POST', body: { categoria: categoria, tipo: tipo.value, numero: tipo.value === 'GUIA_REMISION' ? num.value : null, personasIds: [ctx.p.id], observacion: obs.value } }).then(function (r) {
                btn.disabled = false;
                if (!r.success) { err.textContent = SOL.errores(r); err.hidden = false; return; }
                if (eq) ctx.respEq = true; else ctx.respHe = true;
                CAF.aviso('Respaldo registrado.');
                var nuevo = cajaRespaldo(ctx, categoria);
                caja.parentNode.replaceChild(nuevo, caja);
            });
        });
        [SOL.campo('Tipo de respaldo', tipo), campoNum, SOL.campo('Observación', obs), err, el('div', {}, [btn])].forEach(function (x) { caja.appendChild(x); });
        return caja;
    }

    function cargarOpDesv(etapa) {
        if (opDesv[etapa]) return Promise.resolve(opDesv[etapa]);
        return CAF.pedir(d.urlOpdesv + '?etapa=' + etapa).then(function (r) { if (!r.success) { CAF.aviso(r.message || 'No se pudieron cargar las opciones.', 'warn'); return null; } opDesv[etapa] = r.data; return r.data; });
    }

    // Bloque «Desviación»: qué falló, coordinador consultado, tratamiento (y efecto si es «Otro»).
    function bloqueDesviacion(etapa, op, cont) {
        var ingreso = etapa === 'INGRESO';
        var desc = el('textarea', { rows: '2', maxlength: '2000', placeholder: 'Qué no se cumplió y qué ocurrió' });
        var coord = el('select'); coord.appendChild(el('option', { value: '', text: 'Elija al Coordinador consultado' }));
        op.coordinadores.forEach(function (c) { coord.appendChild(el('option', { value: String(c.id), text: c.texto })); });
        var trat = el('select');
        var detalle = el('input', { type: 'text', maxlength: '500', autocomplete: 'off', placeholder: 'En qué consiste el tratamiento' });
        var efecto = el('select');
        var efectos = ingreso ? ['INGRESA', 'INGRESA_RESTRINGIDO', 'NO_INGRESA'] : ['SALE', 'SALE_RETIENE_ELEMENTO'];
        var campoDetalle = SOL.campo('Detalle del tratamiento «Otro» *', detalle);
        var campoEfecto = SOL.campo('Efecto *', efecto);
        var resultado = el('p', { class: 'field-h' });
        var nota = el('p', { class: 'field-h', hidden: true });
        var caja = el('div', { class: 'desv' }, [el('h4', { text: 'Desviación: hay ítems sin cumplir' }), nota,
            SOL.campo('Descripción *', desc), SOL.campo('Coordinador consultado *', coord), SOL.campo('Tratamiento *', trat), campoDetalle, campoEfecto, resultado]);
        cont.appendChild(caja);
        var critico = false;

        function tratamientoActual() { return op.tratamientos.filter(function (t) { return String(t.id) === trat.value; })[0]; }
        function llenarTrat() {
            var previo = trat.value;
            trat.textContent = '';
            trat.appendChild(el('option', { value: '', text: 'Elija el tratamiento' }));
            op.tratamientos.forEach(function (t) {
                // Con un ítem crítico (identidad) solo cabe denegar el ingreso.
                if (critico && !t.esOtro && t.resultado !== 'NO_INGRESA') return;
                trat.appendChild(el('option', { value: String(t.id), text: t.texto }));
            });
            trat.value = previo;
            if (trat.value !== previo) trat.value = '';
            efecto.textContent = '';
            (critico ? ['NO_INGRESA'] : efectos).forEach(function (x) { efecto.appendChild(el('option', { value: x, text: RESULTADO[x] })); });
        }
        function sinc() {
            var t = tratamientoActual();
            var otro = !!(t && t.esOtro);
            campoDetalle.hidden = !otro; campoEfecto.hidden = !otro;
            resultado.textContent = t ? 'Resultado: ' + (otro ? RESULTADO[efecto.value] : (RESULTADO[t.resultado] || t.resultado || '')) : '';
        }
        trat.addEventListener('change', sinc); efecto.addEventListener('change', sinc);
        llenarTrat(); sinc();

        return {
            actualizar: function (fallan) {
                var c = fallan.some(function (i) { return i.critico; });
                nota.hidden = !c;
                nota.textContent = c ? 'Un ítem crítico (identidad) no se cumple: solo corresponde denegar el ingreso.' : '';
                if (c !== critico) { critico = c; llenarTrat(); }
                sinc();
            },
            valores: function () {
                var t = tratamientoActual();
                return { descripcion: desc.value, coordinadorId: coord.value ? Number(coord.value) : null, tratamientoId: trat.value ? Number(trat.value) : null,
                         tratamientoDetalle: t && t.esOtro ? detalle.value : null, resultadoElegido: t && t.esOtro ? efecto.value : null };
            }
        };
    }

    // F5e: advertencia de salida con ítems sin cotejar. No impide: si Vigilancia continúa, la persona sale y queda en el historial.
    function advertenciaSalida(es, seguir) {
        CAF.modal('Advertencia · ítems sin cotejar', el('div', { class: 'stack' }, [
            el('div', { class: 'aviso a-warn', text: 'Quedan ' + es.pendientes + ' ítem(s) sin cotejar: ' + es.nombres.join(', ') + '.' }),
            el('p', { text: 'Si continúa, la persona sale sin que se verifiquen estos ítems y queda registrado en el historial de la solicitud. Si prefiere verificarlos, cancele y márquelos «Lo presenta» o «No lo presenta».' })]),
            [{ texto: 'Cancelar', onclick: function (c) { c(); } }, { texto: 'Continuar y dar la salida', tipo: 'danger', onclick: function (c) { c(); seguir(); } }], 'chico');
    }
    function enviar(ctx, cerrar, marcar, forzar) {
        if (ctx.bloqueado) { cerrar(); return; }
        var ingreso = ctx.etapa === 'INGRESO';
        ctx.error.hidden = true;
        function falla(t) { ctx.error.textContent = t; ctx.error.hidden = false; }
        if (!ctx.items.length && ingreso) { falla('No hay ítems de checklist para responder.'); return; }   // la salida puede no tener ítems (p. ej. un ayudante de descarga)
        if (!ingreso && !forzar && ctx.zonaItems) {
            var es = ctx.zonaItems.estado();
            if (es.pendientes > 0) { advertenciaSalida(es, function () { enviar(ctx, cerrar, marcar, true); }); return; }
        }
        var tardio = ctx.tardio.checked;
        if (tardio && !ctx.hora.value) { falla('Indique la hora real.'); return; }
        if (tardio && !ctx.obs.value.trim()) { falla('Explique por qué el registro es tardío.'); return; }
        if (ctx.fallan && ctx.fallan.length && !ctx.desv) { falla('Espere a que se carguen las opciones de la desviación.'); return; }
        var cuerpo = {
            personaId: ctx.p.id, traeEquipos: ingreso ? ctx.equipos : false, traeHerramientas: ingreso ? ctx.herramientas : false,
            items: ctx.items.map(function (i) { return { id: i.id, cumple: ctx.resp[i.id] === true }; }),
            observacion: ctx.obs.value, horaReal: tardio ? ctx.hora.value : null,
            desviacion: ctx.fallan && ctx.fallan.length && ctx.desv ? ctx.desv.valores() : null
        };
        if (forzar) cuerpo.forzar = true;
        if (!ingreso && ctx.tipoSalida && ctx.tipoSalida.definitiva()) cuerpo.definitiva = true;
        marcar(true);
        CAF.pedir(ingreso ? d.urlIngreso : d.urlSalida, { method: 'POST', body: cuerpo }).then(function (r) {
            marcar(false);
            if (!r.success) { falla(SOL.errores(r)); return; }
            cerrar();
            CAF.aviso(r.message || 'Registrado.');
            cargar();
        });
    }

    pintarModos();
    cargar();
    // Refresco automático cada 10 s (sin ventanas abiertas y sin pisar lo que se está escribiendo en el buscador).
    CAF.autoRefrescar(function () { if (document.activeElement !== cajaTexto) cargar(true); }, 10);
})();
