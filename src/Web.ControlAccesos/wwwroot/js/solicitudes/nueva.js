// Asistente «Nueva solicitud» en 3 pasos: datos de la visita, personas y revisión. También sirve para «Reutilizar»
// (parte de los datos y las personas de otra solicitud; la fecha se elige de nuevo).
(function () {
    'use strict';
    var raiz = document.getElementById('caf-nueva');
    if (!raiz) return;
    var el = CAF.el;
    var d = raiz.dataset;
    var origen = Number(d.reutilizar) || 0;
    var op = null, formDatos = null, formPer = null, paso = 1, enviando = false;
    var personas = [];            // [{id, nombre, doc}]
    var adj = null;               // selector de documentos adjuntos (Entrega J): vive en memoria y sobrevive al cambio de paso
    var cuerpo = document.getElementById('w-cuerpo'), pasos = document.getElementById('w-pasos'), ayuda = document.getElementById('w-ayuda');
    var atras = document.getElementById('w-atras'), sigue = document.getElementById('w-sigue');
    CAF.rotular(atras, 'atras', 'Atrás');
    var TITULOS = ['Datos principales', 'Personas', 'Revisión y envío'];
    var AYUDAS = ['Elija el tipo de ingreso y la sede; indique cuándo, quién atiende y a qué zonas irán.', 'Agregue a cada persona que ingresará. Si ya la registró antes, se completa sola con su documento.', 'Revise y envíe. Coordinación decidirá persona por persona.'];

    // Roles (subtipos) activos del tipo de ingreso elegido (D-234); vacío si el tipo no tiene.
    function subtiposDelTipo() { var v = formDatos ? formDatos.leer() : null; return v ? (op.subtipos || []).filter(function (x) { return x.tipoId === v.tipoId; }) : []; }
    function pintarPasos() {
        pasos.textContent = '';
        TITULOS.forEach(function (t, i) {
            var n = i + 1;
            pasos.appendChild(el('li', { class: n === paso ? 'on' : (n < paso ? 'done' : '') }, [el('button', { type: 'button', onclick: function () { if (n < paso) { paso = n; mostrar(); } } },
                [el('span', { class: 'sn', text: n < paso ? '✓' : String(n) }), t])]));
        });
        ayuda.textContent = AYUDAS[paso - 1];
        atras.hidden = paso === 1;
        if (paso === 3) CAF.rotular(sigue, 'reenviar', 'Enviar solicitud'); else CAF.rotular(sigue, 'continuar', 'Continuar');
    }

    // F5b: en «Personal interno visitante» las personas se buscan entre los trabajadores de otras sedes
    function nuevoFormPersona() {
        var v = formDatos.leer();
        return v && v.tipoCodigo === 'INGRESO_FUERA_HORARIO' ? SOL.formPersonaInterna(v.sedeId, d.urlFhBuscar, d.urlFhRegistrar, true) : v && v.tipoCodigo === 'INTERNO_VISITANTE' ? SOL.formPersonaInterna(v.sedeId, d.urlViBuscar, d.urlViRegistrar) : SOL.formPersona(op, d.urlBuscar, d.urlPersona);
    }

    function paso2() {
        var lista = el('ul', { class: 'plist' }), titulo = el('h3');
        function pintarLista() {
            titulo.textContent = 'Personas de la visita (' + personas.length + ')';
            lista.textContent = '';
            if (!personas.length) { lista.appendChild(el('li', {}, [el('span', { class: 'vacio', text: 'Aún no agregó personas.' })])); return; }
            personas.forEach(function (p, i) {
                lista.appendChild(el('li', {}, [
                    el('div', { class: 'plist-m' }, [el('div', { class: 'pn', text: p.nombre }), el('div', { class: 'field-h', text: p.detalle || (p.doc + (p.subtipoTexto ? ' · ' + p.subtipoTexto : '')) }), p.detalle && p.subtipoTexto ? el('div', { class: 'field-h', text: 'Rol: ' + p.subtipoTexto }) : null]),
                    CAF.btn({ icono: 'adjunto', texto: 'Equipos y herramientas' + (p.items && p.items.length ? ' (' + p.items.length + ')' : ''), clase: 'btn-sm', onclick: function () { abrirItems(p, pintarLista); } }),
                    CAF.btn({ icono: 'persona-menos', texto: 'Quitar', clase: 'btn-sm btn-danger-o', onclick: function () { personas.splice(i, 1); pintarLista(); } })
                ]));
            });
        }
        var error = el('p', { class: 'field-e' });
        // D-234: «Rol de la persona»: un solo rol por persona, solo si el tipo de ingreso tiene subtipos; viene marcado el predeterminado
        var subs = subtiposDelTipo(), rolSel = null;
        if (subs.length) {
            rolSel = el('select');
            subs.forEach(function (x) { rolSel.appendChild(el('option', { value: String(x.id), text: x.texto })); });
            rolSel.value = String((subs.filter(function (x) { return x.predeterminado; })[0] || subs[0]).id);
        }
        function rolActual() { return rolSel ? subs.filter(function (x) { return String(x.id) === rolSel.value; })[0] : null; }
        formPer = nuevoFormPersona();
        var agregar = CAF.btn({ icono: 'persona-mas', texto: 'Agregar persona', modo: 'texto', clase: 'btn-primary' });
        agregar.addEventListener('click', function () {
            error.textContent = '';
            formPer.guardar().then(function (r) {
                if (!r.success) { error.textContent = SOL.errores(r); return; }
                if (personas.some(function (p) { return p.id === r.data.id; })) { error.textContent = 'Esa persona ya está en la lista.'; return; }
                var rol = rolActual();
                personas.push({ id: r.data.id, nombre: r.data.nombreCompleto, doc: r.data.doc, detalle: r.data.detalle || '', subtipoId: rol ? rol.id : null, subtipoTexto: rol ? rol.texto : '' });
                formPer = nuevoFormPersona();   // formulario limpio para la siguiente
                caja.textContent = ''; caja.appendChild(formPer.nodo);
                pintarLista();
            });
        });
        var caja = el('div'); caja.appendChild(formPer.nodo);
        pintarLista();
        if (!adj) adj = ADJ.selector(d.urlAdj);
        var guia = el('div', { class: 'aviso a-info', text: 'Todas las personas necesitan documento y nombres. Si ya la registró antes, se completa sola con su documento.' });
        return el('div', { class: 'stack' }, [guia, el('h4', { text: 'Agregar persona' }), caja, SOL.fila([rolSel ? SOL.w('f-m', SOL.campo('Rol de la persona', rolSel)) : null]), error, el('div', { class: 'row-end' }, [agregar]), el('hr'), titulo, lista, el('hr'), adj.nodo]);
    }

    // F5e: equipos y herramientas de una persona; mientras se arma la solicitud quedan en memoria y se guardan al enviarla.
    function abrirItems(p, alCerrar) {
        p.items = p.items || [];
        var v = formDatos.leer();
        ITM.abrir('Equipos y herramientas de ' + p.nombre, {
            editable: true,
            listar: function () { return Promise.resolve(p.items.slice()); },
            agregar: function (it) {
                if (p.items.some(function (x) { return x.clase === it.clase && it.serie && x.serie === it.serie.toUpperCase(); })) return Promise.resolve({ success: false, message: 'Esa serie ya está en la lista.' });
                if (!it.nombre.trim()) return Promise.resolve({ success: false, message: 'Indique el nombre.' });
                it.nombre = it.nombre.trim().toUpperCase(); it.serie = (it.serie || '').trim().toUpperCase(); it.id = 'n' + Date.now();
                p.items.push(it); return Promise.resolve({ success: true });
            },
            quitar: function (it) { p.items = p.items.filter(function (x) { return x !== it && x.id !== it.id; }); return Promise.resolve({ success: true }); },
            guia: {
                obtener: function () { return Promise.resolve({ tipo: (p.guia && p.guia.tipo) || '', numero: (p.guia && p.guia.numero) || '', puedeEditar: true }); },
                guardar: function (tipo, numero) {
                    if (tipo === 'REMISION' && !(numero || '').trim()) return Promise.resolve({ success: false, message: 'Indique el número de la guía de remisión (una guía manual puede ir sin número).' });
                    p.guia = tipo ? { tipo: tipo, numero: (numero || '').trim().toUpperCase() } : null; return Promise.resolve({ success: true });
                }
            },
            sugerir: function (campo, clase, marca, texto) { return CAF.pedir(d.urlItemsSugerir + '?campo=' + campo + '&clase=' + clase + '&marca=' + encodeURIComponent(marca || '') + '&texto=' + encodeURIComponent(texto || '')).then(function (r) { return r.success ? r.data : []; }); },
            buscar: function (texto, clase) {
                return CAF.pedir(d.urlItemsBuscar + '?texto=' + encodeURIComponent(texto) + '&clase=' + clase + '&tipoId=' + v.tipoId + '&sedeId=' + v.sedeId).then(function (r) { return r.success ? r.data : []; });
            }
        }, alCerrar);
    }

    // Tras crear la solicitud: declara en el servidor los equipos y herramientas de cada persona. Devuelve los avisos de lo que no se pudo guardar.
    function guardarItems(solicitudId) {
        var conItems = personas.filter(function (p) { return p.items && p.items.length; });
        if (!conItems.length) return Promise.resolve([]);
        return CAF.pedir(d.urlDatos + '?id=' + solicitudId).then(function (r) {
            var fallos = [];
            if (!r.success) return ['No se pudo leer la solicitud para guardar los equipos.'];
            var seq = Promise.resolve();
            conItems.forEach(function (p) {
                var sp = (r.data.personas || []).filter(function (x) { return x.personaId === p.id; })[0];
                if (!sp) return;
                p.items.forEach(function (it) {
                    seq = seq.then(function () {
                        return CAF.pedir(d.urlItemsDeclarar, { method: 'POST', body: { personaId: sp.id, clase: it.clase, nombre: it.nombre, marca: it.marca, modelo: it.modelo, serie: it.serie, cantidad: it.cantidad, observacion: it.observacion, propietario: it.propietario, inventarioId: it.inventarioId || 0 } })
                            .then(function (x) { if (!x.success) fallos.push(p.nombre + ' · ' + it.nombre + ': ' + SOL.errores(x)); });
                    });
                });
            });
            conItems.forEach(function (p) {
                var sp = (r.data.personas || []).filter(function (x) { return x.personaId === p.id; })[0];
                if (!sp || !p.guia) return;
                seq = seq.then(function () { return CAF.pedir(d.urlItemsGuiaGuardar, { method: 'POST', body: { personaId: sp.id, guiaTipo: p.guia.tipo, guiaNumero: p.guia.numero } })
                    .then(function (x) { if (!x.success) fallos.push(p.nombre + ' · guía: ' + SOL.errores(x)); }); });
            });
            return seq.then(function () { return fallos; });
        });
    }

    function paso3() {
        var v = formDatos.leer();
        var sede = op.sedes.filter(function (s) { return s.id === v.sedeId; })[0] || { texto: '', zonas: [] };
        var zonas = sede.zonas.filter(function (z) { return v.zonasIds.indexOf(z.id) >= 0; }).map(function (z) { return z.texto; }).join(', ');
        var motivo = (op.motivos.filter(function (m) { return m.id === v.motivoId; })[0] || {}).texto || '';
        var c = v.tipoCodigo === 'CONTRATISTA';
        var dl = el('dl', { class: 'dl' });
        var filas = [['Tipo de ingreso', v.tipoTexto], ['Sede', sede.texto], (c && v.dias && v.dias.length) ? ['Días de trabajo (' + v.dias.length + ')', v.dias.map(function (f) { return SOL.fechaLarga(f); }).join(', ') + ' · ' + SOL.textoHoras(v.horaDesde, v.horaHasta)] : [c ? 'Servicio' : 'Visita', SOL.fechaLarga(v.fecha) + ' · ' + v.hora + ''], [c ? 'Empresa contratista' : 'Empresa', v.empresa]];
        if (c) filas.push(['Actividad(es)', v.motivoDetalle], ['Área de trabajo', zonas + (v.areaDetalle ? ' — ' + v.areaDetalle : '')],
            ['Contacto', v.contactoNombre + ' · ' + v.contactoTelefonos], ['Correos de contacto', v.contactoCorreos || '—']);
        else filas.push(['Motivo', motivo + (v.motivoDetalle ? ' — ' + v.motivoDetalle : '')], ['Zonas', zonas]);
        if ((v.responsable || !c) && v.tipoCodigo !== 'INGRESO_FUERA_HORARIO') filas.push([c ? 'Responsable designado del área usuaria' : 'Responsable de atención', v.responsableManual ? v.responsable + ' (escrito a mano, sin verificar)' : (v.responsableDetalle ? [v.responsable, v.responsableDetalle] : v.responsable)]);
        if (v.cochera) filas.push(['Cochera', 'Sí · placa ' + v.placa]);
        filas.push(['Detalles adicionales', v.observaciones || '—'], ['Correos en copia', v.copias || '—']);
        filas.filter(Boolean)
            .forEach(function (x) { dl.appendChild(el('dt', { text: x[0] })); dl.appendChild(Array.isArray(x[1]) ? el('dd', {}, x[1].map(function (t) { return el('div', { text: t }); })) : el('dd', { text: x[1] })); });
        var lista = el('ul', { class: 'plist' }, personas.map(function (q) {
            return el('li', {}, [el('div', { class: 'plist-m' }, [el('div', { class: 'pn', text: q.nombre }), el('div', { class: 'field-h', text: q.detalle || (q.doc + (q.subtipoTexto ? ' · ' + q.subtipoTexto : '')) }), q.detalle && q.subtipoTexto ? el('div', { class: 'field-h', text: 'Rol: ' + q.subtipoTexto }) : null])]);
        }));
        var docs = adj ? adj.archivos() : [];
        var tipo = el('div', { class: 'aviso a-info' }, ['Tipo de ingreso: ', SOL.chipTipo(v.tipoCodigo, v.tipoTexto), ' Coordinación revisará la solicitud y decidirá persona por persona.']);
        return el('div', { class: 'stack' }, [dl, el('h3', { text: 'Personas (' + personas.length + ')' }), lista,
            el('h3', { text: 'Documentos adjuntos (' + docs.length + ')' }),
            docs.length ? el('ul', { class: 'plist' }, docs.map(function (f) { return el('li', {}, [el('div', { class: 'plist-m' }, [el('div', { class: 'pn', text: f.name }), el('div', { class: 'field-h', text: (f.size >= 1048576 ? (f.size / 1048576).toFixed(1) + ' MB' : Math.max(1, Math.round(f.size / 1024)) + ' KB') })])]); })) : el('p', { class: 'field-h', text: 'Sin documentos adjuntos.' }),
            tipo, el('p', { class: 'field-e', id: 'w-error' })]);
    }

    function mostrar() {
        pintarPasos();
        cuerpo.textContent = '';
        if (paso === 1) cuerpo.appendChild(formDatos.nodo);
        else if (paso === 2) cuerpo.appendChild(paso2());
        else cuerpo.appendChild(paso3());
        window.scrollTo(0, 0);
    }

    function mostrarIr(destino) {
        CAF.rotular(sigue, 'ver', 'Ir a la solicitud'); atras.hidden = true; sigue.disabled = false; enviando = false;
        var nuevo = sigue.cloneNode(true); sigue.parentNode.replaceChild(nuevo, sigue); sigue = nuevo;
        sigue.addEventListener('click', function () { location.href = destino; });
    }

    atras.addEventListener('click', function () { if (paso > 1) { paso--; mostrar(); } });
    sigue.addEventListener('click', function () {
        if (enviando) return;
        if (paso === 1) {
            var e = formDatos.validar();
            if (e) { CAF.aviso(e, 'warn'); return; }
            paso = 2; mostrar(); return;
        }
        if (paso === 2) {
            if (!personas.length) { CAF.aviso('Agregue al menos una persona.', 'warn'); return; }
            paso = 3; mostrar(); return;
        }
        var v = formDatos.leer(), err = document.getElementById('w-error');
        enviando = true; sigue.disabled = true;
        CAF.pedir(d.urlCrear, { method: 'POST', body: Object.assign({}, v, { personasIds: personas.map(function (p) { return p.id; }), origenId: origen || null,
            subtipos: personas.filter(function (p) { return p.subtipoId; }).map(function (p) { return { personaId: p.id, subtipoId: p.subtipoId }; }) }) }).then(function (r) {
            enviando = false; sigue.disabled = false;
            if (!r.success) { err.textContent = SOL.errores(r); return; }
            var destino = d.urlDetalle.replace('__ID__', r.data.id) + '?nueva=1';
            guardarItems(r.data.id).then(function (fallosItems) {
            if (fallosItems.length) { err.textContent = 'La solicitud ' + r.data.codigo + ' se creó, pero algunos equipos no se guardaron: ' + fallosItems.join('; ') + ' Agréguelos desde el detalle de la solicitud.'; }
            if (!adj || !adj.archivos().length) { if (fallosItems.length) { mostrarIr(destino); return; } location.href = destino; return; }
            // La solicitud ya existe: se suben los documentos. Si alguno falla no se pierde la solicitud; se avisa y se puede adjuntar desde su detalle.
            enviando = true; sigue.disabled = true; CAF.rotular(sigue, 'adjunto', 'Subiendo documentos...');
            adj.subirTodos(r.data.id).then(function (fallos) {
                enviando = false; sigue.disabled = false;
                if (!fallos.length && !fallosItems.length) { location.href = destino; return; }
                if (fallos.length) err.textContent = 'La solicitud ' + r.data.codigo + ' se creó, pero no se pudo adjuntar: ' + fallos.map(function (f) { return f.nombre + ' (' + f.mensaje + ')'; }).join('; ') + ' Puede adjuntarlo desde el detalle de la solicitud.';
                mostrarIr(destino);
            });
            });
        });
    });

    SOL.cargarOpciones(d.urlOpciones).then(function (o) {
        if (!o) { cuerpo.textContent = ''; cuerpo.appendChild(el('p', { class: 'vacio', text: 'No se pudo preparar el formulario.' })); return; }
        op = o;
        if (!origen) { formDatos = SOL.formDatos(op, d.urlResponsables, {}, 'crear'); mostrar(); return; }
        CAF.pedir(d.urlDatos + '?id=' + origen).then(function (r) {
            var s = r.success ? r.data : {};
            formDatos = SOL.formDatos(op, d.urlResponsables, {
                empresa: s.empresa, responsableId: s.responsableId, responsable: s.responsable, responsableManual: s.responsableManual, motivoId: s.motivoId, motivoDetalle: s.motivoDetalle,
                observaciones: s.observaciones, zonasIds: s.zonasIds, copias: s.copias,
                tipoId: s.tipoId, sedeId: s.sedeId, cochera: s.cochera, placa: s.placa, areaDetalle: s.areaDetalle,
                contactoNombre: s.contactoNombre, contactoTelefonos: s.contactoTelefonos, contactoCorreos: s.contactoCorreos,
            }, 'crear');
            personas = (s.personas || []).filter(function (p) { return p.aprobacion !== 'RETIRADA'; }).map(function (p) {
                return { id: p.personaId, nombre: p.nombre, doc: (p.tipoDoc ? p.tipoDoc + ' ' : '') + p.doc };
            });
            if (r.success) CAF.aviso('Copiamos los datos de ' + s.codigo + '. Elija la nueva fecha y hora.');
            mostrar();
        });
    });
})();
