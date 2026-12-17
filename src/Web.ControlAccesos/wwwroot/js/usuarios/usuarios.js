// Pantalla Usuarios y roles: lista con búsqueda y filtro por rol; crear y editar en una ventana emergente.
(function () {
    'use strict';
    var raiz = document.getElementById('caf-usuarios');
    if (!raiz) return;
    var el = CAF.el;
    var url = { listar: raiz.dataset.urlListar, opciones: raiz.dataset.urlOpciones, guardar: raiz.dataset.urlGuardar, enlace: raiz.dataset.urlEnlace,
        asignaciones: raiz.dataset.urlAsignaciones, roles: raiz.dataset.urlRoles, rolGuardar: raiz.dataset.urlRolGuardar, rolEliminar: raiz.dataset.urlRolEliminar };
    var filas = [], op = { tiposDoc: [], roles: [], personal: [], licencias: [] }, seleccionado = null;
    var cuerpo = document.getElementById('u-filas'), buscar = document.getElementById('u-buscar'), selRol = document.getElementById('u-rol');

    function norm(s) { return String(s || '').normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase(); }
    function nombreRol(codigo) { var r = op.roles.filter(function (x) { return x.codigo === codigo; })[0]; return r ? r.nombre : codigo; }

    function pintar() {
        var q = norm(buscar.value), rol = selRol.value;
        var vistas = filas.filter(function (u) {
            return (!rol || u.roles.indexOf(rol) >= 0) && (!q || norm(u.nombreCompleto + ' ' + u.correo + ' ' + u.doc).indexOf(q) >= 0);
        });
        cuerpo.textContent = '';
        if (!vistas.length) { cuerpo.appendChild(el('tr', {}, [el('td', { colspan: '5', class: 'vacio', text: filas.length ? 'Ningún usuario coincide con la búsqueda.' : 'Todavía no hay usuarios.' })])); return; }
        vistas.forEach(function (u) {
            var estado = [el('span', { class: 'chip ' + (u.activo ? 'c-ok' : 'c-can'), text: u.activo ? 'Activo' : 'Inactivo' })];
            if (u.activo && !u.tienePassword) estado.push(el('span', { class: 'chip c-obs', text: 'Sin contraseña' }));
            if (u.bloqueado) estado.push(el('span', { class: 'chip c-rec', text: 'Bloqueado' }));
            var empresa = u.personalId
                ? el('td', { text: u.area || '' })
                : el('td', {}, [el('span', { text: u.empresaExterna || '' }), el('div', { class: 'small muted', text: 'externo' })]);
            cuerpo.appendChild(el('tr', { class: u.activo ? '' : 'off' }, [
                el('td', { class: 'stk' }, [el('b', { text: u.nombreCompleto }), el('div', { class: 'small muted', text: u.correo })]),
                empresa,
                el('td', {}, [el('div', { class: 'chips' }, u.roles.map(function (r) { return el('span', { class: 'chip c-line', text: nombreRol(r) }); }))]),
                el('td', {}, [el('div', { class: 'chips' }, estado)]),
                el('td', {}, [el('button', { type: 'button', class: 'btn btn-sm', text: 'Editar', onclick: function () { abrir(u); } })])
            ]));
        });
    }

    function cargar() {
        return CAF.pedir(url.listar).then(function (r) {
            if (!r.success) { CAF.aviso(r.message || 'No se pudo cargar.', 'warn'); return; }
            filas = r.data; pintar();
        });
    }

    // D-305: antes de abrir se consulta qué roles tiene hoy el usuario en la sede
    function abrir(u) {
        seleccionado = null;
        if (!u) { formulario(null, { roles: [] }); return; }
        CAF.pedir(url.asignaciones + '?id=' + u.id).then(function (r) {
            if (!r.success) { CAF.aviso(r.message || 'No se pudieron cargar los roles del usuario.', 'warn'); return; }
            formulario(u, r.data);
        });
    }

    // Lista con buscador: al abrir no muestra nada (salvo lo ya marcado); al escribir filtra por nombre o descripción sin tildes ni mayúsculas;
    // «Mostrar todos» despliega la lista completa. Lo marcado siempre queda visible.
    function buscable(caja, placeholder, etiqueta) {
        var buscar = el('input', { type: 'search', class: 'roles-buscar', placeholder: placeholder, 'aria-label': etiqueta });
        var todos = el('input', { type: 'checkbox' });
        var filtro = el('div', { class: 'roles-filtro' }, [buscar, el('label', { class: 'chk roles-todos' }, [todos, el('span', { text: 'Mostrar todos' })])]);
        var sinRes = el('p', { class: 'small muted', text: 'Ningún resultado.' }); sinRes.hidden = true;
        var vacio = el('p', { class: 'small muted', text: 'Escriba para buscar o marque «Mostrar todos».' });
        var filas = [];
        caja.appendChild(filtro); caja.appendChild(vacio); caja.appendChild(sinRes);
        function filtrar() {
            var q = norm(buscar.value).trim(), hay = false, marcadas = false;
            filas.forEach(function (f) {
                var ver = todos.checked || f.chk.checked || (!!q && f.texto.indexOf(q) >= 0);
                f.fila.hidden = !ver; if (ver) hay = true; if (f.chk.checked) marcadas = true;
            });
            vacio.hidden = !!q || todos.checked || marcadas;
            sinRes.hidden = hay || (!q && !todos.checked);
        }
        buscar.addEventListener('input', filtrar); todos.addEventListener('change', filtrar);
        return {
            agregar: function (fila, texto, chk) { filas.push({ fila: fila, texto: norm(texto), chk: chk }); caja.appendChild(fila); chk.addEventListener('change', filtrar); },
            filtrar: filtrar
        };
    }
    function campo(etiqueta, control, ayuda) {
        var h = [el('span', { class: 'field-l', text: etiqueta }), control];
        if (ayuda) h.push(el('span', { class: 'field-h', text: ayuda }));
        return el('label', { class: 'field' }, h);
    }
    function texto(valor, max, ph) { var i = el('input', { type: 'text', maxlength: String(max), autocomplete: 'off', placeholder: ph || '' }); i.value = valor || ''; return i; }

    function formulario(u, asig) {
        var esNuevo = !u;
        var trabajadores = op.personal.filter(function (t) { return (t.activo && !t.tieneUsuario) || (u && u.personalId === t.id); });
        var selTrab = el('select', {}, [el('option', { value: '', text: 'Sin vínculo (usuario externo)' })].concat(trabajadores.map(function (t) { return el('option', { value: String(t.id), text: t.texto }); })));
        selTrab.value = u && u.personalId ? String(u.personalId) : '';
        var externo = el('div', { class: 'stack' });
        var vinculado = el('div', { class: 'aviso a-info', text: 'Nombre, documento y correo vienen del catálogo de Personal. Se editan allí.' });
        var apPat = texto(u && u.apellidoPaterno, 100), apMat = texto(u && u.apellidoMaterno, 100), nombres = texto(u && u.nombres, 100);
        var tipoDoc = el('select', {}, op.tiposDoc.map(function (t) { return el('option', { value: String(t.id), text: t.texto }); }));
        tipoDoc.value = u ? String(u.tipoDocId) : (op.tiposDoc[0] ? String(op.tiposDoc[0].id) : '');
        var doc = texto(u && u.doc, 20), correo = texto(u && u.correo, 200, 'nombre@empresa.com'), empresa = texto(u && u.empresaExterna, 200, 'Seguridad Andina S.A.C.');
        externo.appendChild(el('div', { class: 'grid g3' }, [campo('Apellido paterno *', apPat), campo('Apellido materno', apMat), campo('Nombres *', nombres)]));
        externo.appendChild(el('div', { class: 'grid g2' }, [campo('Tipo de documento', tipoDoc), campo('Número *', doc)]));
        externo.appendChild(campo('Correo *', correo));
        externo.appendChild(campo('Empresa externa *', empresa));
        function alternar() { var v = !!selTrab.value; externo.hidden = v; vinculado.hidden = !v; }
        selTrab.addEventListener('change', alternar); alternar();

        var checks = {};
        var roles = el('fieldset', { class: 'roles' }, [el('legend', { text: 'Roles en la sede VES' })]);
        // Buscador de roles: filtra por nombre o descripción sin distinguir mayúsculas ni tildes; los marcados siguen visibles
        var lb = buscable(roles, 'Buscar rol (ej. sol, vigilancia)…', 'Buscar rol');
        op.roles.forEach(function (r) {
            var c = el('input', { type: 'checkbox' }); c.checked = asig.roles.indexOf(r.id) >= 0; checks[r.id] = c;
            var fila = el('label', { class: 'chk' }, [c, el('span', {}, [el('b', { text: r.nombre }), el('span', { class: 'small muted', text: ' · ' + (r.descripcion || (r.licenciaIds.length + ' licencias')) })])]);
            lb.agregar(fila, r.nombre, c);
        });
        lb.filtrar();
        var activo = el('input', { type: 'checkbox' }); activo.checked = u ? u.activo : true;
        var error = el('p', { class: 'field-e' });

        var enCurso = false;
        function guardarCambios(cerrar) {
            if (enCurso) return;
            error.textContent = '';
            var ids = Object.keys(checks).filter(function (k) { return checks[k].checked; }).map(Number);
            enCurso = true;
            CAF.pedir(url.guardar, {
                method: 'POST', body: {
                    id: u ? u.id : 0, personalId: selTrab.value ? Number(selTrab.value) : null, apellidoPaterno: apPat.value, apellidoMaterno: apMat.value,
                    nombres: nombres.value, tipoDocId: Number(tipoDoc.value) || 0, doc: doc.value, correo: correo.value, empresaExterna: empresa.value,
                    roles: ids, activo: activo.checked
                }
            }).then(function (r) {
                enCurso = false;
                if (!r.success) {
                    var det = (r.errors || []).map(function (e) { return e.message; }).filter(Boolean);
                    error.textContent = det.length ? det.join(' ') : (r.message || 'No se pudo guardar.');
                    if (r.id) { cargar().then(function () { op.cambiado = true; }); }
                    return;
                }
                CAF.aviso(r.message);
                cerrar();
                recargarTodo().then(function () { if (r.enlace) mostrarEnlace(r.enlace, true); else if (r.enlaceError) CAF.aviso('Usuario creado, pero no se pudo generar el enlace: ' + r.enlaceError, 'warn'); });
            });
        }

        var partes = [
            campo('Personal vinculado', selTrab, 'Los vigilantes de empresa contratista no se vinculan.'),
            vinculado, externo, roles,
            el('label', { class: 'chk' }, [activo, 'Usuario activo']),
            esNuevo ? el('p', { class: 'small muted', text: 'Al crearlo se genera un enlace para que el usuario defina su contraseña. Usted se lo entrega.' }) : null,
            error
        ];
        if (!esNuevo && u.activo) {
            partes.splice(partes.length - 1, 0, el('button', { type: 'button', class: 'btn btn-sm', text: 'Generar enlace de contraseña', onclick: function () {
                CAF.pedir(url.enlace, { method: 'POST', body: { id: u.id } }).then(function (r) {
                    if (r.success) mostrarEnlace(r.enlace, false); else CAF.aviso(r.message || 'No se pudo generar el enlace.', 'warn');
                });
            } }));
        }
        CAF.modal(esNuevo ? 'Nuevo usuario' : 'Editar usuario', el('div', { class: 'stack' }, partes), [
            { texto: 'Cancelar', onclick: function (cerrar) { cerrar(); } },
            { texto: esNuevo ? 'Crear usuario' : 'Guardar cambios', tipo: 'primary', onclick: guardarCambios }
        ], 'ancho');
    }

    function mostrarEnlace(enlace, nuevo) {
        var caja = el('input', { type: 'text', readonly: true }); caja.value = enlace;
        var cuerpoM = el('div', { class: 'stack' }, [
            el('p', { text: nuevo ? 'Entregue este enlace al usuario para que defina su contraseña.' : 'Entregue este enlace al usuario. Reemplaza al anterior.' }),
            caja,
            el('p', { class: 'small muted', text: 'Sirve una sola vez y vence en 3 días. Por seguridad no se vuelve a mostrar: si se pierde, genere otro.' })
        ]);
        CAF.modal('Enlace para definir contraseña', cuerpoM, [
            { texto: 'Cerrar', onclick: function (cerrar) { cerrar(); } },
            {
                texto: 'Copiar enlace', tipo: 'primary', onclick: function () {
                    caja.select();
                    var ok = function () { CAF.aviso('Enlace copiado.'); };
                    if (navigator.clipboard && navigator.clipboard.writeText) navigator.clipboard.writeText(enlace).then(ok, function () { document.execCommand('copy'); ok(); });
                    else { document.execCommand('copy'); ok(); }
                }
            }
        ]);
    }

    function recargarOpciones() {
        return CAF.pedir(url.opciones).then(function (r) {
            if (!r.success) { CAF.aviso(r.message || 'No se pudieron cargar las listas.', 'warn'); return; }
            op = r.data;
        });
    }
    function recargarTodo() { return recargarOpciones().then(cargar); }

    // ── D-305: administración de roles (conjuntos de licencias) ─────────
    function nombresLicencias(ids) {
        var m = {}; op.licencias.forEach(function (l) { m[l.id] = l.nombre; });
        return ids.map(function (i) { return m[i]; }).filter(Boolean).join(', ');
    }

    function listaRoles() {
        var mR = null, cerrarR = function () { if (mR) mR.cerrar(); };
        var cuerpoR = el('div', { class: 'stack' }, [
            el('p', { class: 'small muted', text: 'Un rol es un conjunto de licencias. Al asignárselo a un usuario recibe todas; si cambia el rol, cambian quienes lo tienen. Para armar uno parecido a otros, use «Nuevo rol» y precargue sus licencias.' }),
            el('div', {}, [el('button', { type: 'button', class: 'btn btn-primary btn-sm', text: '+ Nuevo rol', onclick: function () { cerrarR(); editarRol(null); } })])
        ]);
        if (!op.roles.length) cuerpoR.appendChild(el('p', { class: 'vacio', text: 'Todavía no hay roles.' }));
        op.roles.forEach(function (x) {
            cuerpoR.appendChild(el('div', { class: 'card-sub' }, [
                el('div', {}, [el('b', { text: x.nombre }), el('span', { class: 'small muted', text: '  ·  ' + x.nUsuarios + (x.nUsuarios === 1 ? ' usuario' : ' usuarios') + '  ·  ' + x.licenciaIds.length + ' licencias' })]),
                el('div', { class: 'small muted', text: nombresLicencias(x.licenciaIds) || 'Sin licencias' }),
                el('div', {}, [
                    el('button', { type: 'button', class: 'btn btn-sm', text: 'Editar', onclick: function () { cerrarR(); editarRol(x); } }), ' ',
                    x.sistema ? null : el('button', { type: 'button', class: 'btn btn-sm', text: 'Eliminar', onclick: function () {
                        CAF.confirmar('¿Eliminar el rol «' + x.nombre + '»?', function () {
                            CAF.pedir(url.rolEliminar, { method: 'POST', body: { id: x.id } }).then(function (z) {
                                CAF.aviso(z.message || (z.success ? 'Rol eliminado.' : 'No se pudo eliminar.'), z.success ? undefined : 'warn');
                                if (z.success) { cerrarR(); recargarOpciones().then(listaRoles); }
                            });
                        }, 'Eliminar');
                    } })
                ])
            ]));
        });
        mR = CAF.modal('Roles', cuerpoR, [{ texto: 'Cerrar', onclick: function (cerrar) { cerrar(); } }], 'ancho');
    }

    function editarRol(x) {
        var nombre = texto(x && x.nombre, 100, 'Rol Solicitante'), desc = texto(x && x.descripcion, 300, 'Qué agrupa este rol');
        var cks = [], err = el('p', { class: 'field-e' });
        var incluidas = x ? x.licenciaIds : [];
        var caja = el('fieldset', { class: 'roles' }, [el('legend', { text: 'Licencias que incluye *' })]);
        var lbL = buscable(caja, 'Buscar licencia (ej. crear, calendario)…', 'Buscar licencia');
        op.licencias.forEach(function (l) {
            var c = el('input', { type: 'checkbox' }); c.checked = incluidas.indexOf(l.id) >= 0;
            var fila = el('label', { class: 'chk' }, [c, el('span', {}, [el('b', { text: l.nombre }), el('span', { class: 'small muted', text: ' · ' + l.descripcion })])]);
            cks.push({ id: l.id, c: c, fila: fila }); lbL.agregar(fila, l.nombre + ' ' + l.descripcion, c);
        });
        lbL.filtrar();
        // Ayuda: al marcar un rol se marcan sus licencias (suma; no desmarca nada). El rol guardado lleva las licencias sueltas, no «contiene» a otros roles.
        var copiar = el('fieldset', { class: 'roles' }, [el('legend', { text: 'Precargar con las licencias de otros roles (opcional)' })]);
        var lbP = buscable(copiar, 'Buscar rol para copiar sus licencias…', 'Buscar rol para precargar');
        op.roles.filter(function (r) { return !x || r.id !== x.id; }).forEach(function (r) {
            var c = el('input', { type: 'checkbox' });
            c.addEventListener('change', function () {
                if (!c.checked) return;
                cks.forEach(function (k) { if (r.licenciaIds.indexOf(k.id) >= 0) k.c.checked = true; });
                lbL.filtrar(); c.checked = false; CAF.aviso('Licencias de «' + r.nombre + '» marcadas. Ajuste lo que necesite.');
            });
            lbP.agregar(el('label', { class: 'chk' }, [c, el('span', {}, [el('b', { text: r.nombre }), el('span', { class: 'small muted', text: ' · ' + r.licenciaIds.length + ' licencias' })])]), r.nombre, c);
        });
        lbP.filtrar();
        var enCursoR = false;
        CAF.modal(x ? 'Editar rol' : 'Nuevo rol', el('div', { class: 'stack' }, [campo('Nombre *', nombre), campo('Descripción', desc), copiar, caja, err]), [
            { texto: 'Cancelar', onclick: function (cerrar) { cerrar(); listaRoles(); } },
            { texto: 'Guardar rol', tipo: 'primary', onclick: function (cerrar) {
                if (enCursoR) return; err.textContent = '';
                var ids = cks.filter(function (k) { return k.c.checked; }).map(function (k) { return k.id; });
                if (!nombre.value.trim()) { err.textContent = 'Escriba el nombre del rol.'; return; }
                if (!ids.length) { err.textContent = 'Marque al menos una licencia.'; return; }
                enCursoR = true;
                CAF.pedir(url.rolGuardar, { method: 'POST', body: { id: x ? x.id : 0, nombre: nombre.value, detalle: desc.value, licencias: ids } }).then(function (z) {
                    enCursoR = false;
                    if (!z.success) { err.textContent = z.message || 'No se pudo guardar el rol.'; return; }
                    CAF.aviso(z.message || 'Rol guardado.'); cerrar(); recargarOpciones().then(function () { cargar(); listaRoles(); });
                });
            } }
        ], 'ancho');
    }

    document.getElementById('u-roles').addEventListener('click', listaRoles);
    document.getElementById('u-nuevo').addEventListener('click', function () { abrir(null); });
    buscar.addEventListener('input', pintar);
    selRol.addEventListener('change', pintar);
    recargarOpciones().then(function () {
        op.roles.forEach(function (r) { selRol.appendChild(CAF.el('option', { value: r.codigo, text: r.nombre })); });
        return cargar();
    });
})();
