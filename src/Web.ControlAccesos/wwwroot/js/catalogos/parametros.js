// Sección «Parámetros» de la pantalla Catálogos (D-238): valores del sistema que se pueden ajustar sin tocar la base de datos.
// El formato de cada valor lo valida el procedimiento ERP_CAF_PARAMETRO_GUARDAR; aquí solo se muestran y se editan.
(function () {
    'use strict';
    var raiz = document.getElementById('caf-catalogos');
    var cuerpoTabla = document.getElementById('pa-filas');
    if (!raiz || !cuerpoTabla) return;
    var urlListar = raiz.getAttribute('data-url-pa-listar'), urlGuardar = raiz.getAttribute('data-url-pa-guardar'), urlImpacto = raiz.getAttribute('data-url-pa-impacto');
    var el = CAF.el, lista = [];
    // Nombre para mostrar y ayuda de cada clave conocida (las desconocidas se muestran con su clave y su descripción)
    var NOMBRE = {
        INCIDENCIA_POST_SALIDA: ['Permitir incidencias a quien ya salió', 'Si Vigilancia puede registrar incidencias a personas que ya salieron del establecimiento. Por defecto No: el botón «Registrar incidencia» solo aparece mientras la persona está dentro. El Coordinador no se ve afectado.'],
        PLACA_OBLIGATORIA: ['Placa obligatoria', 'Si se exige la placa del vehículo de cada conductor al registrar la solicitud (Sí por ahora; se puede desactivar).'],
        ITEMS_FIRMA_REQUERIDA: ['Firma de la persona con equipos o herramientas', 'Si Vigilancia debe tomar la firma de la persona al ingreso y a la salida cuando trae equipos o herramientas declarados. Con Sí (por defecto) no se registra el ingreso ni la salida sin la firma; con No la firma es opcional y el sistema no la exige.'],
        SOLICITUD_HORA_CORTE_VENCIMIENTO: ['Hora en que vence una solicitud sin decidir', 'Una solicitud que sigue pendiente u observada pasa a «Vencida» cuando termina el último día de la visita, a esta hora (HH:MM). Con 00:00 vence al empezar el día siguiente; con 06:00, a las 6 de la mañana del día siguiente.'],
        SOLICITUD_HORAS_ANTICIPACION_APROBAR: ['Horas de anticipación para aprobar', 'Horas mínimas, antes de la hora de la visita, en que todavía se puede aprobar una solicitud. Pasado ese límite la solicitud vence. Con 0 está APAGADO: se puede aprobar hasta el final del día de la visita (la regla actual).']
    };

    function nombreDe(p) {
        return NOMBRE[p.clave] || [p.clave, p.descripcion || ''];
    }

    function cargar() {
        return CAF.pedir(urlListar).then(function (r) {
            if (!r.success) { CAF.aviso(r.message || 'No se pudo cargar.', 'warn'); return; }
            lista = r.data || []; pintar();
        });
    }

    function pintar() {
        cuerpoTabla.textContent = '';
        if (!lista.length) { cuerpoTabla.appendChild(el('tr', {}, [el('td', { colspan: '3', class: 'vacio', text: 'No hay parámetros.' })])); return; }
        lista.forEach(function (p) {
            var n = nombreDe(p);
            cuerpoTabla.appendChild(el('tr', {}, [
                el('td', { class: 'stk' }, [el('b', { text: n[0] }), el('div', { class: 'small muted', text: n[1] || p.descripcion || '' })]),
                el('td', { text: mostrar(p) }),
                el('td', {}, [el('button', { type: 'button', class: 'btn btn-sm', text: 'Editar', onclick: function () { editar(p, n); } })])
            ]));
        });
    }

    // D-239: valores con formato propio se muestran en palabras
    function mostrar(p) {
        if (p.valor === 'SIN_LIMITE') return 'Sin límite';
        if (p.clave === 'PLACA_OBLIGATORIA') return p.valor === 'N' ? 'No' : 'Sí';
        if (p.clave === 'INCIDENCIA_POST_SALIDA') return p.valor === 'Y' ? 'Sí' : 'No';
        if (p.clave === 'ITEMS_FIRMA_REQUERIDA') return p.valor === 'N' ? 'No, es opcional' : 'Sí, se exige';
        if (p.clave === 'SOLICITUD_HORAS_ANTICIPACION_APROBAR') return p.valor === '0' ? 'Apagado (0)' : p.valor + ' h antes de la visita';
        return p.valor === '' ? '—' : p.valor;
    }

    function editar(p, n) {
        var inp, leer, ctl;
        if (p.clave === 'PLACA_OBLIGATORIA') {
            inp = el('select', {}, [el('option', { value: 'Y', text: 'Sí, se exige' }), el('option', { value: 'N', text: 'No, es opcional' })]);
            inp.value = p.valor === 'N' ? 'N' : 'Y'; leer = function () { return inp.value; }; ctl = inp;
        } else if (p.clave === 'ITEMS_FIRMA_REQUERIDA') {
            inp = el('select', {}, [el('option', { value: 'Y', text: 'Sí, se exige la firma' }), el('option', { value: 'N', text: 'No, la firma es opcional' })]);
            inp.value = p.valor === 'N' ? 'N' : 'Y'; leer = function () { return inp.value; }; ctl = inp;
        } else if (p.clave === 'INCIDENCIA_POST_SALIDA') {
            inp = el('select', {}, [el('option', { value: 'N', text: 'No, solo mientras la persona está dentro' }), el('option', { value: 'Y', text: 'Sí, también a quien ya salió' })]);
            inp.value = p.valor === 'Y' ? 'Y' : 'N'; leer = function () { return inp.value; }; ctl = inp;
        } else if (p.clave === 'SOLICITUD_HORAS_ANTICIPACION_APROBAR') {
            // 0 = apagado; de 1 a 999 horas antes de la hora de la visita
            inp = el('input', { type: 'number', min: '0', max: '999', step: '1', value: /^\d+$/.test(p.valor) ? p.valor : '0' });
            leer = function () { return inp.value; }; ctl = el('div', { class: 'stack' }, [inp, el('span', { class: 'field-h', text: '0 = apagado (no hay tiempo mínimo de anticipación).' })]);
        } else if (p.clave === 'SOLICITUD_HORA_CORTE_VENCIMIENTO') {
            inp = el('input', { type: 'time', value: p.valor }); leer = function () { return inp.value; }; ctl = inp;
        } else { inp = el('input', { type: 'text', maxlength: '200', value: p.valor }); leer = function () { return inp.value; }; ctl = inp; }
        var err = el('span', { class: 'field-e' });
        var env = false;
        CAF.modal('Parámetro · ' + n[0], el('div', { class: 'stack' }, [
            n[1] ? el('p', { class: 'field-h', text: n[1] }) : null,
            el('label', { class: 'field' }, [el('span', { class: 'field-l', text: 'Valor' }), ctl, err])
        ]), [
            { texto: 'Cancelar', onclick: function (c) { c(); } },
            { texto: 'Guardar', tipo: 'primary', onclick: function (c) {
                if (env) return; env = true; err.textContent = '';
                function guardar() {
                    CAF.pedir(urlGuardar, { method: 'POST', body: { clave: p.clave, valor: leer() } }).then(function (r) {
                        env = false;
                        if (!r.success) { err.textContent = r.message || 'No se pudo guardar.'; return; }
                        CAF.aviso(r.message || 'Guardado.'); c(); cargar();
                    });
                }
                // D-259: antes de cambiar algo que puede vencer solicitudes pendientes, se avisa cuántas serían y se pide confirmar
                if (!urlImpacto || (p.clave !== 'SOLICITUD_HORAS_ANTICIPACION_APROBAR' && p.clave !== 'SOLICITUD_HORA_CORTE_VENCIMIENTO')) { guardar(); return; }
                CAF.pedir(urlImpacto + '?clave=' + encodeURIComponent(p.clave) + '&valor=' + encodeURIComponent(leer())).then(function (r) {
                    if (!r.success || !r.total) { guardar(); return; }   // si no se pudo calcular, el valor igual se valida al guardar
                    var items = (r.solicitudes || []).map(function (s) { return el('li', { text: s.codigo + ' · ' + s.fecha + (s.empresa ? ' · ' + s.empresa : '') }); });
                    if (r.total > items.length) items.push(el('li', { class: 'muted', text: 'y ' + (r.total - items.length) + ' más…' }));
                    CAF.modal('Confirmar el cambio', el('div', { class: 'stack' }, [
                        el('div', { class: 'aviso a-warn', text: 'Al guardar este valor, ' + r.total + (r.total === 1 ? ' solicitud pendiente u observada pasará' : ' solicitudes pendientes u observadas pasarán') + ' a «Vencida» de inmediato y ya no se podrán aprobar.' }),
                        el('ul', { class: 'clist' }, items),
                        el('p', { class: 'field-h', text: 'Si se arrepiente, el Coordinador puede reabrir las del día desde la bandeja de Solicitudes (pestaña «Fuera de tiempo»).' })]), [
                        { texto: 'Cancelar', onclick: function (c2) { c2(); env = false; } },
                        { texto: 'Guardar de todos modos', tipo: 'danger', onclick: function (c2) { c2(); guardar(); } }
                    ]);
                });
            } }
        ]);
    }
    cargar();
})();
