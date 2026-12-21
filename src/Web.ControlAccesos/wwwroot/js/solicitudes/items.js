// F5e (D-033): equipos (formato G-FSCA-009) y herramientas o materiales (formato G-FSCA-010) que trae cada persona.
// Componente compartido por el asistente «Nueva solicitud» (borrador en memoria) y el detalle de la solicitud (guarda en el servidor).
// Se usa con un «almacén»: { listar(): Promise<[item]>, agregar(item): Promise<{success,message}>, quitar(item): Promise<…>,
// buscar(texto, clase): Promise<[sugerido]>, editable: bool }. Un item: {id, nombre, marcaModelo, serie, cantidad, observacion, propietario, inventarioId, estadoIngreso, estadoSalida}.
var ITM = (function () {
    'use strict';
    var el = CAF.el;
    var FORMATOS = {
        EQUIPO: { titulo: 'Equipos', formato: 'G-FSCA-009', vacio: 'No declaró equipos (laptop, celular, instrumentos…).', nombre: 'Equipo', ejemplo: 'LAPTOP, CELULAR, TABLET…' },
        HERRAMIENTA: { titulo: 'Herramientas y materiales', formato: 'G-FSCA-010', vacio: 'No declaró herramientas ni materiales.', nombre: 'Herramienta o material', ejemplo: 'TALADRO, CABLE UTP, CAJA DE PERNOS…' }
    };
    var PROPIETARIOS = [['', 'No indica'], ['PERSONAL', 'Personal'], ['EMPRESA', 'Empresa'], ['GRUPO', 'Grupo Trianon']];

    function textoPropietario(v) { var f = PROPIETARIOS.filter(function (p) { return p[0] === v; })[0]; return f && v ? f[1] : ''; }

    function fila(it, clase, almacen, recargar) {
        var datos = [it.marcaModelo, it.serie ? 'Serie ' + it.serie : '', clase === 'HERRAMIENTA' ? 'Cantidad ' + it.cantidad : '', textoPropietario(it.propietario), it.observacion].filter(Boolean).join(' · ');
        var estado = it.estadoIngreso === 'CONFORME' ? el('span', { class: 'chip c-ok', text: it.estadoSalida === 'PRESENTADO' ? 'Presentado' : it.estadoSalida === 'NO_PRESENTADO' ? 'No lo presentó' : 'Conforme' }) : null;
        if (estado && it.estadoSalida === 'NO_PRESENTADO') estado.className = 'chip c-err';
        var acc = almacen.extra ? almacen.extra(it, recargar) : [];
        if (almacen.editable && it.puedeEditar !== false) acc.push(CAF.btn({ icono: 'rechazar', texto: 'Quitar', clase: 'btn-sm btn-danger-o', onclick: function () {
            almacen.quitar(it).then(function (r) { if (!r.success) { CAF.aviso(SOL.errores(r), 'warn'); return; } recargar(); });
        } }));
        return el('li', {}, [el('div', { class: 'plist-m' }, [el('div', { class: 'pn', text: it.nombre }), el('div', { class: 'field-h', text: datos })]), estado, el('div', { class: 'plist-r' }, acc)]);
    }

    // Formulario para declarar un ítem (con búsqueda de lo ya conocido).
    function formulario(clase, almacen, alGuardar) {
        var esEq = clase === 'EQUIPO';
        var busca = SOL.mayus(el('input', { type: 'text', maxlength: '60', autocomplete: 'off', placeholder: 'Buscar por serie, código de activo o nombre (mínimo 3 letras)' }));
        var sugs = el('ul', { class: 'plist' });
        var nombre = SOL.mayus(el('input', { type: 'text', maxlength: '120', autocomplete: 'off', placeholder: FORMATOS[clase].ejemplo }));
        var marca = SOL.mayus(el('input', { type: 'text', maxlength: '120', autocomplete: 'off' }));
        var serie = SOL.mayus(el('input', { type: 'text', maxlength: '80', autocomplete: 'off' }));
        var cant = el('input', { type: 'number', min: '1', max: '9999', value: '1' });
        var obs = el('input', { type: 'text', maxlength: '200', autocomplete: 'off' });
        var prop = el('select'); PROPIETARIOS.forEach(function (p) { prop.appendChild(el('option', { value: p[0], text: p[1] })); });
        var error = el('p', { class: 'field-e' }), invId = 0, tempo = null;

        function limpiarSugs() { sugs.textContent = ''; }
        function usar(s) {
            nombre.value = s.nombre || ''; marca.value = s.marcaModelo || ''; serie.value = s.serie || ''; invId = s.inventarioId || 0;
            if (s.fuente === 'INVENTARIO') prop.value = 'GRUPO';
            limpiarSugs(); busca.value = '';
        }
        busca.addEventListener('input', function () {
            clearTimeout(tempo);
            if (busca.value.trim().length < 3) { limpiarSugs(); return; }
            tempo = setTimeout(function () {
                almacen.buscar(busca.value.trim(), clase).then(function (l) {
                    limpiarSugs();
                    if (!l.length) { sugs.appendChild(el('li', {}, [el('span', { class: 'vacio', text: 'Sin coincidencias: complete los datos a mano.' })])); return; }
                    l.forEach(function (s) {
                        sugs.appendChild(el('li', {}, [
                            el('div', { class: 'plist-m' }, [el('div', { class: 'pn', text: s.nombre + (s.marcaModelo ? ' · ' + s.marcaModelo : '') }),
                                el('div', { class: 'field-h', text: [s.serie ? 'Serie ' + s.serie : '', s.codigoActivo ? 'Activo ' + s.codigoActivo : '', s.fuente === 'INVENTARIO' ? 'Inventario del Grupo' : 'Ya declarado antes'].filter(Boolean).join(' · ') })]),
                            CAF.btn({ icono: 'aprobar', texto: 'Usar', clase: 'btn-sm', onclick: function () { usar(s); } })]));
                    });
                });
            }, 300);
        });
        var nodo = el('div', { class: 'stack' }, [
            SOL.campo('Buscar', busca, 'Si el equipo ya se declaró antes o está en el inventario del Grupo, se completa solo.'), sugs,
            SOL.fila([SOL.w('f-l', SOL.campo(FORMATOS[clase].nombre, nombre)), SOL.w('f-l', SOL.campo(esEq ? 'Marca y modelo' : 'Marca o descripción (opcional)', marca))]),
            SOL.fila([SOL.w('f-l', SOL.campo(esEq ? 'Número de serie' : 'Serie (opcional)', serie)), esEq ? null : SOL.w('f-xs', SOL.campo('Cantidad', cant)), SOL.w('f-m', SOL.campo('Propietario', prop))]),
            SOL.campo('Observación (opcional)', obs), error]);
        function leer() {
            return { nombre: nombre.value, marcaModelo: marca.value, serie: serie.value, cantidad: esEq ? 1 : Number(cant.value) || 0, observacion: obs.value, propietario: prop.value, inventarioId: invId, clase: clase };
        }
        return { nodo: nodo, leer: leer, error: error };
    }

    function agregarModal(clase, almacen, recargar) {
        var f = formulario(clase, almacen);
        CAF.modal('Agregar ' + (clase === 'EQUIPO' ? 'equipo' : 'herramienta o material'), f.nodo, [
            { texto: 'Cancelar', onclick: function (c) { c(); } },
            { texto: 'Agregar', tipo: 'primary', onclick: function (c) {
                f.error.textContent = '';
                almacen.agregar(f.leer()).then(function (r) { if (!r.success) { f.error.textContent = SOL.errores(r); return; } c(); recargar(); });
            } }], 'ancho');
    }

    function seccion(clase, almacen, alCambiar) {
        var ul = el('ul', { class: 'plist' }), caja = el('section', { class: 'card' }), fm = FORMATOS[clase];
        function recargar() {
            almacen.listar().then(function (todos) {
                var l = todos.filter(function (i) { return i.clase === clase; });
                caja.textContent = '';
                var cab = [el('h4', { text: fm.titulo + ' (' + l.length + ')' }), el('span', { class: 'field-h', text: 'Formato ' + fm.formato })];
                caja.appendChild(el('div', { class: 'row-sp' }, cab));
                ul.textContent = '';
                if (!l.length) ul.appendChild(el('li', {}, [el('span', { class: 'vacio', text: fm.vacio })]));
                l.forEach(function (it) { ul.appendChild(fila(it, clase, almacen, recargar)); });
                caja.appendChild(ul);
                if (almacen.editable) caja.appendChild(el('div', { class: 'row-end' }, [CAF.btn({ icono: 'agregar', texto: 'Agregar ' + (clase === 'EQUIPO' ? 'equipo' : 'herramienta o material'), modo: 'texto', clase: 'btn-sm', onclick: function () { agregarModal(clase, almacen, recargar); } })]));
                if (alCambiar) alCambiar(todos);
            });
        }
        recargar();
        return caja;
    }

    // Ventana con las dos listas de una persona.
    // almacen.permisos (opcional): Promise<{puedeEditar, motivo}> que decide si se puede editar; almacen.firmas (opcional): Promise<[{momento, fecha, imagen}]>.
    function abrir(titulo, almacen, alCerrar) {
        var cuerpo = el('div', { class: 'stack' }, [el('p', { class: 'vacio', text: 'Cargando...' })]);
        CAF.modal(titulo, cuerpo, [{ texto: 'Cerrar', tipo: 'primary', onclick: function (c) { c(); if (alCerrar) alCerrar(); } }], 'ancho');
        (almacen.permisos ? almacen.permisos() : Promise.resolve({ puedeEditar: almacen.editable })).then(function (pm) {
            almacen.editable = !!pm.puedeEditar;
            cuerpo.textContent = '';
            cuerpo.appendChild(almacen.editable ? el('div', { class: 'aviso a-info', text: 'Declare lo que trae esta persona. Vigilancia lo verificará al ingreso y a la salida.' })
                                                : el('div', { class: 'aviso a-info', text: 'Solo puede ver estos ítems.' + (pm.motivo && pm.motivo !== 'Solo puede ver los ítems.' ? ' ' + pm.motivo : '') }));
            cuerpo.appendChild(seccion('EQUIPO', almacen)); cuerpo.appendChild(seccion('HERRAMIENTA', almacen));
            if (almacen.firmas) almacen.firmas().then(function (fs) {
                if (!fs.length) return;
                cuerpo.appendChild(el('section', { class: 'card' }, [el('h4', { text: 'Firmas de la persona' })].concat(fs.map(function (f) {
                    var im = el('img', { src: f.imagen, alt: 'Firma de ' + f.momento.toLowerCase() }); im.style.cssText = 'max-width:100%;height:90px;background:#fff;border:1px solid var(--line,#ccc);border-radius:6px';
                    return el('div', { class: 'stack' }, [el('span', { class: 'field-h', text: (f.momento === 'INGRESO' ? 'Ingreso' : 'Salida') + ' · ' + f.fecha }), im]);
                }))));
            });
        });
    }

    // ── Firma con el dedo o el mouse ────────────────────────────────────────────
    // Devuelve {nodo, hayTrazo(), imagen(), borrar()}; la imagen es un PNG en base64 («data:image/png;base64,…»).
    function firmaPad() {
        var cv = el('canvas', { class: 'firma-cv', width: '600', height: '200' });
        cv.style.cssText = 'width:100%;height:150px;border:1px dashed var(--line,#9aa);border-radius:8px;background:#fff;touch-action:none;display:block';
        var g = cv.getContext('2d'), dibuja = false, trazo = false;
        g.lineWidth = 3; g.lineCap = 'round'; g.lineJoin = 'round'; g.strokeStyle = '#111';
        function pos(e) { var r = cv.getBoundingClientRect(); return [(e.clientX - r.left) * cv.width / r.width, (e.clientY - r.top) * cv.height / r.height]; }
        cv.addEventListener('pointerdown', function (e) { dibuja = true; var q = pos(e); g.beginPath(); g.moveTo(q[0], q[1]); try { cv.setPointerCapture(e.pointerId); } catch (x) { /* sin captura */ } e.preventDefault(); });
        cv.addEventListener('pointermove', function (e) { if (!dibuja) return; var q = pos(e); g.lineTo(q[0], q[1]); g.stroke(); trazo = true; e.preventDefault(); });
        function fin() { dibuja = false; }
        cv.addEventListener('pointerup', fin); cv.addEventListener('pointercancel', fin);
        return {
            nodo: cv,
            hayTrazo: function () { return trazo; },
            imagen: function () { return cv.toDataURL('image/png'); },
            borrar: function () { g.clearRect(0, 0, cv.width, cv.height); trazo = false; }
        };
    }

    // ── Vigilancia: ítems de una persona con conformidad (ingreso), cotejo (salida) y firma ──
    // o: {personaId, solicitudId, etapa: 'INGRESO'|'SALIDA', urls: {listar, declarar, quitar, conformidad, cotejar, firmar, buscar}, alListar(items)}
    function vigilancia(o) {
        var ingreso = o.etapa === 'INGRESO', urls = o.urls, raiz = el('div', { class: 'stack' }), zona = el('div', { class: 'stack' }), pie = el('div', { class: 'stack' });
        var firmado = false, firmaObligatoria = true;
        if (urls.permisos) CAF.pedir(urls.permisos + '?personaId=' + o.personaId).then(function (r) { if (r.success && r.firmaRequerida === false) { firmaObligatoria = false; pintar(); } });
        function listar() { return CAF.pedir(urls.listar + '?solicitudId=' + o.solicitudId + '&personaId=' + o.personaId).then(function (r) { return r.success ? r.data : []; }); }
        var almacen = {
            editable: ingreso,
            listar: function () { return listar().then(function (l) { return l; }); },
            agregar: function (it) { it.personaId = o.personaId; return CAF.pedir(urls.declarar, { method: 'POST', body: it }).then(function (r) { if (r.success) pintar(); return r; }); },
            quitar: function (it) { return CAF.pedir(urls.quitar, { method: 'POST', body: { itemId: it.id } }); },
            buscar: function (texto, clase) { return CAF.pedir(urls.buscar + '?texto=' + encodeURIComponent(texto) + '&clase=' + clase + '&personaId=' + o.personaId).then(function (r) { return r.success ? r.data : []; }); },
            extra: function (it, recargar) {
                function mover(url, body) { return CAF.pedir(url, { method: 'POST', body: body }).then(function (r) { if (!r.success) { CAF.aviso(SOL.errores(r), 'warn'); return; } pintar(); }); }
                if (ingreso && it.estadoIngreso === 'PENDIENTE') return [CAF.btn({ icono: 'aprobar', texto: 'Conforme', clase: 'btn-sm btn-primary', onclick: function () { mover(urls.conformidad, { personaId: o.personaId, itemId: it.id }); } })];
                if (!ingreso && it.estadoIngreso === 'CONFORME' && it.estadoSalida === 'PENDIENTE') return [
                    CAF.btn({ icono: 'aprobar', texto: 'Lo presenta', clase: 'btn-sm btn-primary', onclick: function () { mover(urls.cotejar, { personaId: o.personaId, itemId: it.id, presentado: true }); } }),
                    CAF.btn({ icono: 'rechazar', texto: 'No lo presenta', clase: 'btn-sm btn-danger-o', onclick: function () { mover(urls.cotejar, { personaId: o.personaId, itemId: it.id, presentado: false }); } })];
                return [];
            }
        };
        function pintar() {
            listar().then(function (todos) {
                zona.textContent = ''; pie.textContent = '';
                var activos = todos.filter(function (i) { return ingreso ? true : i.estadoIngreso === 'CONFORME'; });
                if (o.alListar) o.alListar(todos);
                zona.appendChild(seccion('EQUIPO', almacen)); zona.appendChild(seccion('HERRAMIENTA', almacen));
                if (!todos.length) return;
                var pend = ingreso ? todos.filter(function (i) { return i.estadoIngreso === 'PENDIENTE'; }) : todos.filter(function (i) { return i.estadoIngreso === 'CONFORME' && i.estadoSalida === 'PENDIENTE'; });
                if (pend.length) pie.appendChild(el('div', { class: 'row-end' }, [CAF.btn({ icono: 'aprobar', texto: ingreso ? 'Todo conforme (' + pend.length + ')' : 'Todo lo presenta (' + pend.length + ')', modo: 'texto', clase: 'btn-sm',
                    onclick: function () { CAF.pedir(ingreso ? urls.conformidad : urls.cotejar, { method: 'POST', body: { personaId: o.personaId, itemId: 0, presentado: true } }).then(function (r) { if (!r.success) { CAF.aviso(SOL.errores(r), 'warn'); return; } pintar(); }); } })]));
                // Firma de la persona
                var pad = firmaPad(), msg = el('p', { class: 'field-e' });
                var guardar = CAF.btn({ icono: 'aprobar', texto: 'Guardar firma', modo: 'texto', clase: 'btn-sm btn-primary', onclick: function () {
                    msg.textContent = '';
                    if (!pad.hayTrazo()) { msg.textContent = 'La persona debe firmar en el recuadro.'; return; }
                    CAF.pedir(urls.firmar, { method: 'POST', body: { personaId: o.personaId, momento: o.etapa, firma: pad.imagen() } }).then(function (r) {
                        if (!r.success) { msg.textContent = SOL.errores(r); return; }
                        firmado = true; msg.textContent = ''; CAF.aviso('Firma guardada.');
                    });
                } });
                pie.appendChild(el('div', { class: 'sub-card stack' }, [el('h4', { text: 'Firma de la persona (' + (ingreso ? 'ingreso' : 'salida') + ')' + (firmaObligatoria ? '' : ' · opcional') }),
                    el('p', { class: 'field-h', text: 'Firme después de la conformidad' + (ingreso ? '' : ' y del cotejo') + '. Si cambia algo, la firma se pide de nuevo.' }), pad.nodo, msg,
                    el('div', { class: 'row-end' }, [CAF.btn({ icono: 'rechazar', texto: 'Borrar', modo: 'texto', clase: 'btn-sm', onclick: function () { pad.borrar(); } }), guardar])]));
            });
        }
        raiz.appendChild(zona); raiz.appendChild(pie);
        pintar();
        return { nodo: raiz, repintar: pintar };
    }

    return { abrir: abrir, seccion: seccion, vigilancia: vigilancia, firmaPad: firmaPad };
})();
