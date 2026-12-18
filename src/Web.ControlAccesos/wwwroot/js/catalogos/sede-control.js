// Sección «Control del personal interno por sede» de Catálogos (F5a, D-006): modo 1 solo casos especiales, 2 registro de todos, 3 apagado.
(function () {
    'use strict';
    var raiz = document.getElementById('caf-catalogos');
    var cuerpo = document.getElementById('sc-filas');
    if (!raiz || !cuerpo) return;
    var urlListar = raiz.getAttribute('data-url-sc-listar'), urlGuardar = raiz.getAttribute('data-url-sc-guardar');
    var el = CAF.el;
    var MODOS = [['1', '1 · Solo casos especiales'], ['2', '2 · Registro de todos'], ['3', '3 · Apagado']];

    function cargar() {
        return CAF.pedir(urlListar).then(function (r) {
            if (!r.success) { CAF.aviso(r.message || 'No se pudo cargar.', 'warn'); return; }
            cuerpo.textContent = '';
            (r.data || []).forEach(function (s) {
                cuerpo.appendChild(el('tr', {}, [
                    el('td', { class: 'stk' }, [el('b', { text: s.codigo }), el('div', { class: 'small muted', text: s.descripcion })]),
                    el('td', { text: s.modo + ' · ' + s.modoTexto }),
                    el('td', {}, [el('button', { type: 'button', class: 'btn btn-sm', text: 'Editar', onclick: function () { editar(s); } })])
                ]));
            });
            if (!cuerpo.children.length) cuerpo.appendChild(el('tr', {}, [el('td', { colspan: '3', class: 'vacio', text: 'No hay sedes.' })]));
        });
    }

    function editar(s) {
        var sel = el('select', {}, MODOS.map(function (m) { return el('option', { value: m[0], text: m[1] }); }));
        sel.value = s.modo;
        var err = el('span', { class: 'field-e' }), env = false;
        CAF.modal('Control del personal interno · ' + s.codigo, el('div', { class: 'stack' }, [
            el('label', { class: 'field' }, [el('span', { class: 'field-l', text: 'Modo' }), sel, err])
        ]), [
            { texto: 'Cancelar', onclick: function (c) { c(); } },
            { texto: 'Guardar', tipo: 'primary', onclick: function (c) {
                if (env) return; env = true; err.textContent = '';
                CAF.pedir(urlGuardar, { method: 'POST', body: { sedeId: s.id, modo: sel.value } }).then(function (r) {
                    env = false;
                    if (!r.success) { err.textContent = r.message || 'No se pudo guardar.'; return; }
                    CAF.aviso(r.message || 'Guardado.'); c(); cargar();
                });
            } }
        ]);
    }
    cargar();
})();
