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
    // Propietario = de quién es el equipo: de la persona que lo trae, de la empresa a la que pertenece o del Grupo Trianon (equipo del inventario).
    var PROPIETARIOS = [['PERSONAL', 'De la persona'], ['EMPRESA', 'De su empresa'], ['GRUPO', 'Del Grupo Trianon']];

    function textoPropietario(v) { var f = PROPIETARIOS.filter(function (p) { return p[0] === v; })[0]; return f && v ? f[1] : ''; }

    function fila(it, clase, almacen, recargar) {
        var datos = [it.marcaModelo, it.serie ? 'Serie ' + it.serie : '', clase === 'HERRAMIENTA' ? 'Cantidad ' + it.cantidad : '', textoPropietario(it.propietario), it.observacion].filter(Boolean).join(' · ');
        var estado = it.estadoIngreso === 'CONFORME' ? el('span', { class: 'chip c-ok', text: it.estadoSalida === 'PRESENTADO' ? 'Presentado' : it.estadoSalida === 'NO_PRESENTADO' ? 'No lo presentó' : it.estadoSalida === 'OMITIDO' ? 'Salió sin cotejar' : 'Conforme' }) : null;
        if (estado && it.estadoSalida === 'NO_PRESENTADO') estado.className = 'chip c-err';
        if (estado && it.estadoSalida === 'OMITIDO') estado.className = 'chip c-obs';
        var acc = almacen.extra ? almacen.extra(it, recargar) : [];
        if (almacen.editable && it.puedeEditar !== false) acc.push(CAF.btn({ icono: 'rechazar', texto: 'Quitar', clase: 'btn-sm btn-danger-o', onclick: function () {
            almacen.quitar(it).then(function (r) { if (!r.success) { CAF.aviso(SOL.errores(r), 'warn'); return; } recargar(); });
        } }));
        return el('li', {}, [el('div', { class: 'plist-m' }, [el('div', { class: 'pn', text: it.nombre }), el('div', { class: 'field-h', text: datos })]), estado, el('div', { class: 'plist-r' }, acc)]);
    }

    // «Traer los de su última visita»: si la persona declaró algo en una visita anterior, se ofrece repetirlo (se declara uno a uno con las mismas reglas).
    // almacen.ultimos(): Promise<[item]> (opcional). alTerminar: vuelve a pintar las listas.
    function bloqueUltimos(almacen, alTerminar) {
        var caja = el('div', {});
        if (!almacen.editable || !almacen.ultimos) return caja;
        almacen.ultimos().then(function (l) {
            if (!l.length) return;
            var resumen = l.map(function (i) { return i.nombre + (i.serie ? ' (' + i.serie + ')' : '') + (i.clase === 'HERRAMIENTA' ? ' ×' + i.cantidad : ''); }).join(', ');
            var msg = el('p', { class: 'field-e' });
            var b = CAF.btn({ icono: 'reutilizar', texto: 'Traer estos ' + l.length, modo: 'texto', clase: 'btn-sm btn-primary', onclick: function () {
                b.disabled = true; msg.textContent = '';
                var fallos = [], seq = Promise.resolve();
                l.forEach(function (i) {
                    seq = seq.then(function () {
                        return almacen.agregar({ clase: i.clase, nombre: i.nombre, marca: i.marca, modelo: i.modelo, marcaModelo: i.marcaModelo, serie: i.serie, cantidad: i.cantidad, observacion: i.observacion, propietario: i.propietario, inventarioId: 0 })
                            .then(function (r) { if (!r.success) fallos.push(i.nombre + ': ' + SOL.errores(r)); });
                    });
                });
                seq.then(function () { if (fallos.length) { msg.textContent = 'No se pudo traer: ' + fallos.join('; '); b.disabled = false; } if (!fallos.length || fallos.length < l.length) alTerminar(); });
            } });
            caja.appendChild(el('div', { class: 'aviso a-info' }, [el('div', { text: 'En su visita del ' + l[0].fecha + ' trajo: ' + resumen + '.' }), msg, el('div', { class: 'row-end' }, [b])]));
        });
        return caja;
    }

    // Avisos al escribir la serie (no bloquean): muy corta, o IMEI de 15 dígitos con dígito de control incorrecto.
    function avisoSerie(valor) {
        var v = (valor || '').trim().toUpperCase();
        if (!v) return '';
        if (/^\d{15}$/.test(v)) {
            var suma = 0;
            for (var i = 0; i < 15; i++) { var n = Number(v.charAt(14 - i)); if (i % 2 === 1) { n *= 2; if (n > 9) n -= 9; } suma += n; }
            return suma % 10 === 0 ? '' : 'El IMEI no es válido (dígito de control): revíselo marcando *#06# en el celular.';
        }
        if (v.length < 4 || v === 'S/N' || v === 'SN' || /^[-?.\s]+$/.test(v)) return 'La serie parece incompleta o genérica: verifique la etiqueta del equipo.';
        return '';
    }

    // ── Lectura de código de barras o QR con la cámara ───────────────────────────
    // Usa el detector del propio navegador (BarcodeDetector: Chrome en Android y otros); no descarga nada. Si el navegador no lo trae, o no hay cámara
    // o la página no es segura (https), el botón no aparece y queda el teclado o un lector USB, que escribe en el campo Buscar como un teclado.
    function puedeEscanear() { return !!(window.BarcodeDetector && navigator.mediaDevices && navigator.mediaDevices.getUserMedia && window.isSecureContext); }
    function escanear(alLeer) {
        var video = el('video', { autoplay: '', playsinline: '', muted: '' }); video.muted = true; video.style.cssText = 'width:100%;max-height:60vh;background:#000;border-radius:8px';
        var msg = el('p', { class: 'field-h', text: 'Apunte al código de barras o QR de la etiqueta. Si no enfoca, acérquelo o aléjelo, use la linterna o escriba la serie a mano.' });
        var torch = null, stream = null, vivo = true, modalRef = null;
        function parar() { vivo = false; if (stream) stream.getTracks().forEach(function (t) { t.stop(); }); }
        var botones = [{ texto: 'Cerrar', onclick: function (c) { parar(); c(); } }];
        var extra = el('div', { class: 'row-end' });
        modalRef = CAF.modal('Leer código con la cámara', el('div', { class: 'stack' }, [video, msg, extra]), botones, 'normal');
        navigator.mediaDevices.getUserMedia({ video: { facingMode: { ideal: 'environment' }, width: { ideal: 1280 } }, audio: false }).then(function (st) {
            stream = st; video.srcObject = st; video.play();
            var tr = st.getVideoTracks()[0], caps = tr.getCapabilities ? tr.getCapabilities() : {};
            if (caps.torch) {
                var enc = false;
                extra.appendChild(CAF.btn({ icono: 'ver', texto: 'Linterna', modo: 'texto', clase: 'btn-sm', onclick: function () { enc = !enc; tr.applyConstraints({ advanced: [{ torch: enc }] }).catch(function () { /* sin linterna */ }); } }));
            }
            var det = new BarcodeDetector({ formats: ['code_128', 'code_39', 'code_93', 'codabar', 'ean_13', 'ean_8', 'itf', 'upc_a', 'upc_e', 'qr_code', 'data_matrix', 'pdf417'] });
            (function ciclo() {
                if (!vivo) return;
                if (!video.isConnected) { parar(); return; }   // se cerró la ventana con la ×
                det.detect(video).then(function (r) {
                    if (r && r.length) {
                        var valor = (r[0].rawValue || '').trim();
                        if (valor) { parar(); if (modalRef.cerrar) modalRef.cerrar(); alLeer(valor); return; }
                    }
                    setTimeout(ciclo, 250);
                }).catch(function () { setTimeout(ciclo, 500); });
            })();
        }).catch(function () { msg.textContent = 'No se pudo abrir la cámara (permiso denegado o sin cámara). Escriba la serie a mano.'; });
    }

    // Formulario para declarar un ítem (con búsqueda de lo ya conocido).
    function formulario(clase, almacen, alGuardar) {
        var esEq = clase === 'EQUIPO';
        var busca = SOL.mayus(el('input', { type: 'text', maxlength: '60', autocomplete: 'off', placeholder: 'Serie, código de activo (LP-00…) o nombre — mínimo 3 letras' }));
        var dlN = el('datalist', { id: 'dl-n-' + clase }), dlMa = el('datalist', { id: 'dl-ma-' + clase }), dlMo = el('datalist', { id: 'dl-mo-' + clase });
        var sugs = el('ul', { class: 'plist' });
        var nombre = SOL.mayus(el('input', { type: 'text', maxlength: '120', autocomplete: 'off', placeholder: FORMATOS[clase].ejemplo, list: 'dl-n-' + clase }));
        var marca = SOL.mayus(el('input', { type: 'text', maxlength: '100', autocomplete: 'off', list: 'dl-ma-' + clase }));
        var modelo = SOL.mayus(el('input', { type: 'text', maxlength: '150', autocomplete: 'off', list: 'dl-mo-' + clase }));
        var serie = SOL.mayus(el('input', { type: 'text', maxlength: '80', autocomplete: 'off' }));
        var cant = el('input', { type: 'number', min: '1', max: '9999', value: '1' });
        var obs = el('input', { type: 'text', maxlength: '200', autocomplete: 'off' });
        var prop = el('select'); PROPIETARIOS.forEach(function (p) { prop.appendChild(el('option', { value: p[0], text: p[1] })); });
        var error = el('p', { class: 'field-e' }), invId = 0, tempo = null;
        var avSerie = el('span', { class: 'field-h' }); avSerie.style.color = 'var(--warn,#a15c00)';
        serie.addEventListener('input', function () { avSerie.textContent = avisoSerie(serie.value); });

        // Sugerencias no restrictivas: se ofrecen mientras escribe, pero se puede escribir cualquier otro valor.
        function sugerir(campo, caja, texto) {
            if (!almacen.sugerir) return;
            almacen.sugerir(campo, clase, marca.value, texto).then(function (l) { caja.textContent = ''; (l || []).forEach(function (v) { caja.appendChild(el('option', { value: v })); }); });
        }
        function cuando(campoEl, campo, caja) { var t = null; var f = function () { clearTimeout(t); t = setTimeout(function () { sugerir(campo, caja, campoEl.value); }, 200); }; campoEl.addEventListener('input', f); campoEl.addEventListener('focus', f); }
        cuando(nombre, 'NOMBRE', dlN); cuando(marca, 'MARCA', dlMa); cuando(modelo, 'MODELO', dlMo);
        function limpiarSugs() { sugs.textContent = ''; }
        function usar(s) {
            nombre.value = s.nombre || ''; marca.value = s.marca || ''; modelo.value = s.modelo || '';
            if (!s.marca && !s.modelo && s.marcaModelo) {   // registro anterior a la separación: la primera palabra se propone como marca y el resto como modelo (se puede corregir)
                var partes = String(s.marcaModelo).trim().split(/\s+/); marca.value = partes.shift() || ''; modelo.value = partes.join(' ');
            } serie.value = s.serie || ''; avSerie.textContent = avisoSerie(serie.value); invId = s.inventarioId || 0;
            if (s.fuente === 'INVENTARIO') prop.value = 'GRUPO';
            limpiarSugs(); busca.value = '';
        }
        function buscarAhora() {
            clearTimeout(tempo);
            if (busca.value.trim().length < 3) { limpiarSugs(); if (busca.value.trim()) sugs.appendChild(el('li', {}, [el('span', { class: 'vacio', text: 'Escriba al menos 3 caracteres para buscar.' })])); return; }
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
            }, 0);
        }
        busca.addEventListener('input', function () { clearTimeout(tempo); if (busca.value.trim().length < 3) { limpiarSugs(); return; } tempo = setTimeout(buscarAhora, 300); });
        busca.addEventListener('keydown', function (e) { if (e.key === 'Enter') { e.preventDefault(); buscarAhora(); } });
        var buscaFila = el('div', {}); buscaFila.style.cssText = 'display:flex;gap:6px;align-items:center'; busca.style.flex = '1';
        buscaFila.appendChild(busca);
        buscaFila.appendChild(CAF.btn({ icono: 'buscar', texto: 'Buscar', modo: 'icono', onclick: buscarAhora }));
        if (puedeEscanear()) buscaFila.appendChild(CAF.btn({ icono: 'camara', texto: 'Leer código con la cámara', modo: 'icono', onclick: function () { escanear(function (v) { busca.value = v.toUpperCase(); buscarAhora(); }); } }));
        var serieFila = el('div', { class: 'row-i' }, [serie]); serieFila.style.cssText = 'display:flex;gap:6px;align-items:center'; serie.style.flex = '1';
        // La cámara solo se ofrece donde se puede usar (teléfono o tableta con navegador compatible); en PC queda el teclado o un lector USB.
        if (puedeEscanear()) serieFila.appendChild(CAF.btn({ icono: 'camara', texto: 'Leer serie con la cámara', modo: 'icono', onclick: function () { escanear(function (v) { serie.value = v.toUpperCase(); serie.dispatchEvent(new Event('input')); }); } }));
        var campoSerie = SOL.campo(esEq ? 'Número de serie' : 'Serie (opcional)', serieFila); campoSerie.appendChild(avSerie);
        var nodo = el('div', { class: 'stack' }, ([
            // Las herramientas y materiales no tienen código ni serie confiable: no llevan buscador, solo sugerencias al escribir la descripción.
            !esEq ? null : SOL.campo('Buscar', buscaFila, 'Por número de serie o por código de activo del Grupo (LP-00…). Si ya se declaró antes o está en el inventario, se completa solo. Un lector de barras USB escribe aquí.'),
            esEq ? sugs : null, dlN, dlMa, dlMo,
            SOL.fila(esEq ? [SOL.w('f-l', SOL.campo(FORMATOS[clase].nombre, nombre)), SOL.w('f-m', SOL.campo('Marca', marca)), SOL.w('f-m', SOL.campo('Modelo', modelo))] : [SOL.w('f-l', SOL.campo(FORMATOS[clase].nombre, nombre))]),   // la guía manual (G-FSCA-010) solo pide descripción, cantidad, serie y observación
            SOL.fila([SOL.w('f-l', campoSerie), esEq ? null : SOL.w('f-xs', SOL.campo('Cantidad', cant)), SOL.w('f-m', SOL.campo('Propietario del equipo', prop, 'De quién es: de la persona, de su empresa o del Grupo.'))]),
            SOL.campo('Observación (opcional)', obs), error]).filter(Boolean));
        function leer() {
            return { nombre: nombre.value, marca: marca.value, modelo: modelo.value, marcaModelo: (marca.value + ' ' + modelo.value).trim(), serie: serie.value, cantidad: esEq ? 1 : Number(cant.value) || 0, observacion: obs.value, propietario: prop.value, inventarioId: invId, clase: clase };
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

    // Guía electrónica (de remisión, física o digital) que cubre parte de las herramientas y materiales. Se añade con su código; sin ella se asume la guía
    // manual (G-FSCA-010), que es la lista de abajo. Las dos conviven. Se guarda como REMISION + código (varios códigos separados por coma). almacen.guia: {obtener, guardar}.
    function bloqueGuia(almacen) {
        var estado = el('div', {}), acciones = el('span', {});
        estado.style.cssText = 'display:flex;gap:6px;flex-wrap:wrap;align-items:center';
        acciones.style.cssText = 'display:inline-flex;gap:8px;flex-wrap:wrap';
        var codigos = [], editable = false;
        function texto() { return codigos.join(', '); }
        function pintar() {
            estado.textContent = ''; estado.hidden = !codigos.length;
            if (codigos.length) {
                estado.appendChild(el('span', { class: 'field-h', text: codigos.length > 1 ? 'Guías electrónicas:' : 'Guía electrónica:' }));
                codigos.forEach(function (c) { estado.appendChild(el('span', { class: 'chip c-line', text: c })); });
                estado.appendChild(el('span', { class: 'field-h', text: '· lo demás va en la guía manual (la lista de arriba)' }));
            }
            acciones.textContent = '';
            if (editable) acciones.appendChild(CAF.btn({ icono: 'agregar', texto: codigos.length ? 'Editar guías (' + codigos.length + ')' : 'Añadir guía', modo: 'texto', clase: 'btn-sm btn-azul', onclick: dialogo }));
        }
        function guardar(lista, fin) {
            var v = lista.join(', ');
            return almacen.guia.guardar(v ? 'REMISION' : '', v).then(function (r) {
                if (!r.success) { fin(SOL.errores(r)); return; }
                codigos = lista; CAF.aviso('Guías actualizadas.'); pintar(); fin('');
            });
        }
        // Submodal chico: se arma la lista completa (añadir y quitar) y recién al «Guardar guía» se registra. Se puede volver a editar antes del ingreso.
        function dialogo() {
            var lista = codigos.slice();
            var num = SOL.mayus(el('input', { type: 'text', maxlength: '60', autocomplete: 'off', placeholder: 'Ej. T001-000123' })), err = el('p', { class: 'err', hidden: true });
            var tabla = el('div', { class: 'stack' });
            function pintarLista() {
                tabla.textContent = '';
                if (!lista.length) { tabla.appendChild(el('p', { class: 'vacio', text: 'Aún no hay guías en la lista.' })); return; }
                var ul = el('ul', { class: 'plist' });
                lista.forEach(function (c, i) {
                    ul.appendChild(el('li', {}, [el('span', { text: (i + 1) + '. ' + c }), CAF.btn({ texto: 'Quitar', modo: 'texto', clase: 'btn-sm btn-danger-o', onclick: function () { lista.splice(i, 1); pintarLista(); } })]));
                });
                tabla.appendChild(ul);
            }
            function agregar() {
                var v = num.value.trim().replace(/[\s,]+/g, '-'); err.hidden = true;
                if (!v) return;
                if (lista.indexOf(v) >= 0) { err.textContent = 'Esa guía ya estaba en la lista.'; err.hidden = false; num.value = ''; return; }
                lista.push(v); num.value = ''; pintarLista(); num.focus();
            }
            num.addEventListener('keydown', function (ev) { if (ev.key === 'Enter') { ev.preventDefault(); agregar(); } });
            var fila = el('div', { class: 'row-i' }, [num, CAF.btn({ icono: 'agregar', texto: 'Agregar', modo: 'texto', clase: 'btn-sm btn-info', onclick: agregar })]);
            var cuerpo = el('div', { class: 'stack' }, [el('p', { class: 'field-h', text: 'Códigos de las guías de remisión electrónicas (físicas o digitales) que cubren parte de las herramientas o materiales. Lo no cubierto va en la guía manual.' }), SOL.campo('Código de la guía', fila), err, tabla]);
            pintarLista();
            CAF.modal('Guías electrónicas', cuerpo, [
                { texto: 'Cancelar', onclick: function (c) { c(); } },
                { texto: 'Guardar guía', tipo: 'primary', onclick: function (c) {
                    if (num.value.trim()) agregar();
                    guardar(lista, function (m) { if (m) { err.textContent = m; err.hidden = false; } else c(); });
                } }], 'chico');
        }
        almacen.guia.obtener().then(function (g) {
            codigos = g.tipo === 'REMISION' && g.numero ? g.numero.split(',').map(function (x) { return x.trim(); }).filter(Boolean) : [];
            editable = !!(almacen.editable && g.puedeEditar !== false); pintar();
        });
        return { estado: estado, acciones: acciones };
    }

    function seccion(clase, almacen, alCambiar) {
        var ul = el('ul', { class: 'plist' }), caja = el('section', { class: 'card' }), fm = FORMATOS[clase];
        function recargar() {
            almacen.listar().then(function (todos) {
                var l = todos.filter(function (i) { return i.clase === clase; });
                caja.textContent = '';
                var tit = el('div', {}, [el('h4', { text: fm.titulo + ' (' + l.length + ')' })]); tit.style.cssText = 'display:flex;align-items:center;gap:12px;flex-wrap:wrap';
                var bb = almacen.botonBloque ? almacen.botonBloque(clase, todos) : null;   // vigilancia: conformidad/cotejo de toda la lista, junto al título
                if (bb) tit.appendChild(bb);
                var cab = [tit];
                cab.push(el('span', { class: 'field-h', text: 'Formato ' + fm.formato }));
                caja.appendChild(el('div', { class: 'row-sp' }, cab));
                ul.textContent = '';
                if (!l.length) ul.appendChild(el('li', {}, [el('span', { class: 'vacio', text: fm.vacio })]));
                l.forEach(function (it) { ul.appendChild(fila(it, clase, almacen, recargar)); });
                caja.appendChild(ul);
                var gu = clase === 'HERRAMIENTA' && almacen.guia ? bloqueGuia(almacen) : null;
                if (gu) caja.appendChild(gu.estado);
                if (almacen.editable || gu) caja.appendChild(el('div', { class: 'row-end' }, [gu ? gu.acciones : null, almacen.editable ? CAF.btn({ icono: 'agregar', texto: 'Agregar ' + (clase === 'EQUIPO' ? 'equipo' : 'herramienta o material'), modo: 'texto', clase: 'btn-sm btn-info', onclick: function () { agregarModal(clase, almacen, recargar); } }) : null].filter(Boolean)));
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
            if (almacen.formato) cuerpo.appendChild(el('div', { class: 'row-end' }, [
                el('a', { class: 'btn btn-sm', href: almacen.formato('EQUIPO'), target: '_blank', rel: 'noopener', text: 'Imprimir formato de equipos (G-FSCA-009)' }),
                el('a', { class: 'btn btn-sm', href: almacen.formato('HERRAMIENTA'), target: '_blank', rel: 'noopener', text: 'Imprimir formato de herramientas (G-FSCA-010)' })]));
            var zonaUlt = el('div', {}); cuerpo.appendChild(zonaUlt);
            function ultimos() { zonaUlt.textContent = ''; zonaUlt.appendChild(bloqueUltimos(almacen, function () { ultimos(); lista.textContent = ''; lista.appendChild(seccion('EQUIPO', almacen)); lista.appendChild(seccion('HERRAMIENTA', almacen)); })); }
            var lista = el('div', { class: 'stack' }); cuerpo.appendChild(lista);
            lista.appendChild(seccion('EQUIPO', almacen)); lista.appendChild(seccion('HERRAMIENTA', almacen));
            ultimos();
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
        var firmado = false, firmaObligatoria = true, ultimo = [];
        if (urls.permisos) CAF.pedir(urls.permisos + '?personaId=' + o.personaId).then(function (r) { if (r.success && r.firmaRequerida === false) { firmaObligatoria = false; pintar(); } });
        function listar() { return CAF.pedir(urls.listar + '?solicitudId=' + o.solicitudId + '&personaId=' + o.personaId).then(function (r) { return r.success ? r.data : []; }); }
        var almacen = {
            editable: ingreso,
            listar: function () { return listar().then(function (l) { return l; }); },
            agregar: function (it) { it.personaId = o.personaId; return CAF.pedir(urls.declarar, { method: 'POST', body: it }).then(function (r) { if (r.success) pintar(); return r; }); },
            quitar: function (it) { return CAF.pedir(urls.quitar, { method: 'POST', body: { itemId: it.id } }); },
            ultimos: function () { return urls.ultimos ? CAF.pedir(urls.ultimos + '?personaId=' + o.personaId).then(function (r) { return r.success ? r.data : []; }) : Promise.resolve([]); },
            guia: urls.guia ? { obtener: function () { return CAF.pedir(urls.guia + '?personaId=' + o.personaId).then(function (r) { return r.success ? r : { tipo: '', numero: '', puedeEditar: false }; }); },
                guardar: function (tipo, numero) { return CAF.pedir(urls.guiaGuardar, { method: 'POST', body: { personaId: o.personaId, guiaTipo: tipo, guiaNumero: numero } }); } } : null,
            sugerir: urls.sugerir ? function (campo, clase, marca, texto) { return CAF.pedir(urls.sugerir + '?campo=' + campo + '&clase=' + clase + '&marca=' + encodeURIComponent(marca || '') + '&texto=' + encodeURIComponent(texto || '')).then(function (r) { return r.success ? r.data : []; }); } : null,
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
        function enBloque(lista) {
            var seq = Promise.resolve(), fallo = null;
            lista.forEach(function (i) { seq = seq.then(function () { if (fallo) return; return CAF.pedir(ingreso ? urls.conformidad : urls.cotejar, { method: 'POST', body: { personaId: o.personaId, itemId: i.id, presentado: true } }).then(function (r) { if (!r.success) fallo = SOL.errores(r); }); }); });
            seq.then(function () { if (fallo) CAF.aviso(fallo, 'warn'); pintar(); });
        }
        almacen.botonBloque = function (clase, todos) {
            var l = todos.filter(function (i) { return i.clase === clase && (ingreso ? i.estadoIngreso === 'PENDIENTE' : (i.estadoIngreso === 'CONFORME' && i.estadoSalida === 'PENDIENTE')); });
            if (!l.length) return null;
            return CAF.btn({ icono: 'aprobar', texto: (ingreso ? 'Todos conformes' : 'Presenta todos') + ' (' + l.length + ')', modo: 'texto', clase: 'btn-primary', onclick: function () { enBloque(l); } });
        };
        function pintar() {
            listar().then(function (todos) {
                ultimo = todos; firmado = false;   // si algo cambia, la firma se pide de nuevo
                zona.textContent = ''; pie.textContent = '';
                if (ingreso) zona.appendChild(bloqueUltimos(almacen, pintar));
                var activos = todos.filter(function (i) { return ingreso ? true : i.estadoIngreso === 'CONFORME'; });
                if (o.alListar) o.alListar(todos);
                zona.appendChild(seccion('EQUIPO', almacen)); zona.appendChild(seccion('HERRAMIENTA', almacen));
                if (urls.formato && todos.length) {   // formatos de esta solicitud, con lo registrado hasta ahora
                    var enl = function (clase, texto) { return el('a', { class: 'btn btn-sm', href: urls.formato + '?clase=' + clase + '&solicitudId=' + o.solicitudId, target: '_blank', rel: 'noopener', text: texto }); };
                    var fl = []; if (todos.some(function (i) { return i.clase === 'EQUIPO'; })) fl.push(enl('EQUIPO', 'Imprimir formato de equipos (G-FSCA-009)'));
                    if (todos.some(function (i) { return i.clase === 'HERRAMIENTA'; })) fl.push(enl('HERRAMIENTA', 'Imprimir guía de herramientas (G-FSCA-010)'));
                    if (fl.length) zona.appendChild(el('div', { class: 'row-end' }, fl));
                }
                if (!todos.length) return;
                var pend = ingreso ? todos.filter(function (i) { return i.estadoIngreso === 'PENDIENTE'; }) : todos.filter(function (i) { return i.estadoIngreso === 'CONFORME' && i.estadoSalida === 'PENDIENTE'; });
                // Conformidad (ingreso) o cotejo (salida) en bloque: por lista (equipos / herramientas) y, si hay de las dos, todo de una vez.
                var botonesBloque = [];
                if (pend.some(function (i) { return i.clase === 'EQUIPO'; }) && pend.some(function (i) { return i.clase === 'HERRAMIENTA'; })) botonesBloque.push(0);
                if (botonesBloque.length) botonesBloque = [CAF.btn({ icono: 'aprobar', texto: ingreso ? 'Todo conforme (' + pend.length + ')' : 'Todo lo presenta (' + pend.length + ')', modo: 'texto', clase: 'btn-sm btn-primary', onclick: function () { enBloque(pend); } })];
                if (botonesBloque.length) pie.appendChild(el('div', { class: 'row-end' }, botonesBloque));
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
                var tarjetaFirma = el('div', { class: 'sub-card stack' }, [el('h4', { text: 'Firma de la persona (' + (ingreso ? 'ingreso' : 'salida') + ')' + (firmaObligatoria ? '' : ' · opcional') }),
                    el('p', { class: 'field-h', text: 'Firme después de la conformidad' + (ingreso ? '' : ' y del cotejo') + '. Si cambia algo, la firma se pide de nuevo.' }), pad.nodo, msg,
                    el('div', { class: 'row-end' }, [CAF.btn({ icono: 'rechazar', texto: 'Borrar', modo: 'texto', clase: 'btn-sm', onclick: function () { pad.borrar(); } }), guardar])]);
                if (firmaObligatoria) pie.appendChild(tarjetaFirma);
                else {   // firma opcional: queda recogida hasta que se necesite
                    tarjetaFirma.hidden = true;
                    var abrir = CAF.btn({ icono: 'editar', texto: 'Pedir firma de la persona (opcional)', modo: 'texto', clase: 'btn-sm', onclick: function () { tarjetaFirma.hidden = !tarjetaFirma.hidden; } });
                    pie.appendChild(el('div', { class: 'row-end' }, [abrir])); pie.appendChild(tarjetaFirma);
                }
            });
        }
        raiz.appendChild(zona); raiz.appendChild(pie);
        pintar();
        // Qué falta resolver de esta persona (lo usa la verificación en grupo y la advertencia de salida): sale de lo último listado.
        function estado() {
            var base = ingreso ? ultimo : ultimo.filter(function (i) { return i.estadoIngreso === 'CONFORME'; });
            var pend = ingreso ? ultimo.filter(function (i) { return i.estadoIngreso === 'PENDIENTE'; }) : base.filter(function (i) { return i.estadoSalida === 'PENDIENTE'; });
            var cotejados = base.some(function (i) { return i.estadoSalida !== 'OMITIDO'; });
            return {
                total: ultimo.length, pendientes: pend.length,
                nombres: pend.map(function (i) { return i.nombre + (i.serie ? ' (' + i.serie + ')' : ''); }),
                necesitaFirma: base.length > 0 && firmaObligatoria && !firmado && (ingreso || cotejados),
                noPresentados: !ingreso && base.some(function (i) { return i.estadoSalida === 'NO_PRESENTADO'; })
            };
        }
        return { nodo: raiz, repintar: pintar, estado: estado };
    }

    return { abrir: abrir, seccion: seccion, vigilancia: vigilancia, firmaPad: firmaPad };
})();
