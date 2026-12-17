// Mis solicitudes: contadores por estado, filtros y tabla con las acciones que cada solicitud permite.
(function () {
    'use strict';
    var raiz = document.getElementById('caf-mis');
    if (!raiz) return;
    var el = CAF.el;
    var url = { mis: raiz.dataset.urlMis, nueva: raiz.dataset.urlNueva, detalle: raiz.dataset.urlDetalle, cancelar: raiz.dataset.urlCancelar, reenviar: raiz.dataset.urlReenviar, sugerir: raiz.dataset.urlSugerir };
    var filas = [], estado = '', soloHoy = false;
    var cuerpo = document.getElementById('m-filas'), kpis = document.getElementById('m-kpis');
    var selEstado = document.getElementById('m-estado');
    var texto = document.getElementById('m-texto'), desde = document.getElementById('m-desde'), hasta = document.getElementById('m-hasta');
    var btnHoy = document.getElementById('m-hoy'), btnLimpiar = document.getElementById('m-limpiar');
    var GRUPOS = [['', 'Todas'], ['PENDIENTE', 'Pendientes'], ['OBSERVADA', 'Observadas'], ['APROBADA', 'Aprobadas'], ['VENCIDA', 'Vencidas'], ['CANCELADA', 'Canceladas']];

    function verUrl(id) { return url.detalle.replace('__ID__', id); }
    function enGrupo(s, g) { return !g || s.estado === g || (g === 'APROBADA' && s.estado === 'APROBADA_PARCIAL'); }   // «Aprobadas» incluye las parciales; «Aprobada parcial» solo ellas

    var ftipos = SOL.filtroTipos('mis', document.getElementById('m-texto').closest('section'), function () { pintar(); });
    // «Hoy»: la visita es hoy (o hoy cae en alguno de sus días, si es por franja)
    function esHoy(s) { var h = SOL.hoy(); return s.fecha === h || String(s.diasFechas || '').split(',').indexOf(h) >= 0; }
    function visibles() { return filas.filter(function (s) { return ftipos.pasa(s.tipo) && (!soloHoy || esHoy(s)); }); }

    function pintarKpis() {
        kpis.textContent = '';
        if (selEstado.value !== estado) selEstado.value = estado;   // el filtro y los contadores se mantienen iguales
        btnHoy.classList.toggle('on', soloHoy); btnHoy.setAttribute('aria-pressed', soloHoy ? 'true' : 'false');
        GRUPOS.forEach(function (g) {
            var n = visibles().filter(function (s) { return enGrupo(s, g[0]); }).length;
            kpis.appendChild(el('button', { type: 'button', class: 'kpi' + (estado === g[0] ? ' on' : ''), onclick: function () { estado = g[0]; pintar(); } },
                [el('b', { text: String(n) }), g[1]]));
        });
    }

    function personas(s) {
        var partes = [];
        if (s.autorizadas) partes.push(s.autorizadas + ' autorizada' + (s.autorizadas > 1 ? 's' : ''));
        if (s.pendientes) partes.push(s.pendientes + ' pendiente' + (s.pendientes > 1 ? 's' : ''));
        if (s.observadas) partes.push(s.observadas + ' observada' + (s.observadas > 1 ? 's' : ''));
        if (s.rechazadas) partes.push(s.rechazadas + ' rechazada' + (s.rechazadas > 1 ? 's' : ''));
        return el('div', {}, [el('div', { text: String(s.total) }), partes.length ? el('div', { class: 'field-h', text: partes.join(' · ') }) : null]);
    }

    function cancelar(s) {
        var motivo = el('textarea', { rows: '2', maxlength: '300', placeholder: 'Motivo (opcional)' });
        var cuerpoM = el('div', { class: 'stack' }, [
            el('p', { text: '¿Cancelar la solicitud ' + s.codigo + '? Sus invitados ya no podrán ingresar con ella.' }),
            s.autorizadas ? el('div', { class: 'aviso a-warn', text: 'Tiene ' + s.autorizadas + ' persona(s) ya autorizada(s): se les quitará la autorización.' }) : null,
            motivo, el('p', { class: 'field-e' })
        ]);
        var err = cuerpoM.lastChild;
        CAF.modal('Cancelar solicitud', cuerpoM, [
            { texto: 'Volver', onclick: function (c) { c(); } },
            {
                texto: 'Cancelar solicitud', tipo: 'primary', onclick: function (c) {
                    CAF.pedir(url.cancelar, { method: 'POST', body: { solicitudId: s.id, motivo: motivo.value } }).then(function (r) {
                        if (!r.success) { err.textContent = SOL.errores(r); return; }
                        c(); CAF.aviso('Solicitud cancelada.'); cargar();
                    });
                }
            }
        ]);
    }

    function pintar() {
        pintarKpis();
        var vistas = visibles().filter(function (s) { return enGrupo(s, estado); });
        cuerpo.textContent = '';
        if (!vistas.length) { cuerpo.appendChild(el('tr', {}, [el('td', { colspan: '7', class: 'vacio', text: filas.length ? 'No hay solicitudes con ese filtro.' : 'Todavía no ha creado solicitudes.' })])); return; }
        vistas.forEach(function (s) {
            var acc = [CAF.btn({ href: verUrl(s.id), icono: 'ver', texto: 'Ver', titulo: 'Ver detalle', modo: 'icono', clase: 'btn-sm' })];
            if (s.puedeReutilizar) acc.push(CAF.btn({ href: url.nueva + '?reutilizar=' + s.id, icono: 'reutilizar', texto: 'Reutilizar', titulo: 'Reutilizar con una fecha nueva', modo: 'icono', clase: 'btn-sm' }));
            acc.push(CAF.btn({ icono: 'reenviar', texto: 'Reenviar correo', titulo: 'Reenviar correo con el estado actual', modo: 'icono', clase: 'btn-sm', onclick: function () { SOL.reenviarCorreo({ solicitudId: s.id, urlReenviar: url.reenviar, urlSugerir: url.sugerir }, cargar); } }));
            if (s.puedeCancelar) acc.push(CAF.btn({ icono: 'cancelar', texto: 'Cancelar', titulo: 'Cancelar solicitud', modo: 'icono', clase: 'btn-sm btn-danger-o', onclick: function () { cancelar(s); } }));
                        // Color de fondo: pendiente = amarillo (igual que en la bandeja del coordinador); hoy con observada o aprobada parcial = naranja (hay que actuar hoy)
            var hoyS = esHoy(s), clase = s.estado === 'CANCELADA' || s.estado === 'VENCIDA' ? 'off' : s.estado === 'PENDIENTE' ? 'hoy' : (hoyS && (s.estado === 'OBSERVADA' || s.estado === 'APROBADA_PARCIAL')) ? 'hoy-accion' : '';
            cuerpo.appendChild(el('tr', { class: clase, 'data-id': String(s.id) }, [
                el('td', {}, [el('a', { class: 'link', href: verUrl(s.id), text: s.codigo }), el('div', {}, [SOL.chipTipo(s.tipoCodigo, s.tipo)]), s.codigoOrigen ? el('div', { class: 'field-h', text: 'de ' + s.codigoOrigen }) : null]),
                SOL.celdaHorario(s, function () { window.location.href = verUrl(s.id); }, hoyS ? el('span', { class: 'chip chip-hoy', text: 'Hoy' }) : null),
                el('td', {}, [el('div', { text: s.empresa || '' })]),
                el('td', {}, [SOL.personasLista(s.personasResumen)]),
                el('td', {}, [personas(s)]),
                el('td', { 'data-orden': s.estado }, [SOL.estadoNodo(s)]),
                el('td', {}, [el('div', { class: 'acc' }, acc)])
            ]));
        });
    }

    function cargar() {
        var q = '?texto=' + encodeURIComponent(texto.value.trim()) + '&desde=' + desde.value + '&hasta=' + hasta.value;
        return CAF.pedir(url.mis + q).then(function (r) {
            if (!r.success) { CAF.aviso(r.message || 'No se pudo cargar.', 'warn'); return; }
            filas = r.data; ftipos.registrar(filas.map(function (s) { return s.tipo; })); pintar();
        });
    }

    var t = null;
    texto.addEventListener('input', function () { clearTimeout(t); t = setTimeout(cargar, 300); });
    selEstado.addEventListener('change', function () { estado = selEstado.value; pintar(); });
    desde.addEventListener('change', cargar); hasta.addEventListener('change', cargar);
    btnHoy.addEventListener('click', function () { soloHoy = !soloHoy; pintar(); });
    btnLimpiar.addEventListener('click', function () {
        texto.value = ''; desde.value = ''; hasta.value = ''; estado = ''; soloHoy = false; ftipos.restablecer(); cargar();
    });
    cargar();
})();
