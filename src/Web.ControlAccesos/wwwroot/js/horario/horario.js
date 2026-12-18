// F5c (D-030): pantalla «Horario y feriados». Todo texto entra con textContent (CAF.el); nada de innerHTML.
// El archivo .ics lo lee el navegador (FileReader) y manda su texto; el servidor lo interpreta y devuelve una vista previa.
// Nada se guarda hasta que se marcan los feriados y se pulsa «Importar».
(function () {
    'use strict';
    var el = CAF.el;
    var sedeSel = document.getElementById('hr-sede'), filasH = document.getElementById('hr-filas'), errH = document.getElementById('hr-error');
    var anioSel = document.getElementById('fe-anio'), filasF = document.getElementById('fe-filas');
    var dias = [];

    // ── Horario ──
    function cargarSedes() {
        CAF.pedir('/Horario/Sedes').then(function (r) {
            if (!r.success || !(r.data || []).length) { filasH.textContent = ''; filasH.appendChild(el('tr', {}, [el('td', { colspan: '4', class: 'vacio', text: r.message || 'No tiene una sede asignada para configurar el horario.' })])); return; }
            r.data.forEach(function (s) { sedeSel.appendChild(el('option', { value: String(s.id), text: s.codigo + ' · ' + s.descripcion })); });
            document.getElementById('hr-sede-caja').hidden = r.data.length < 2;
            cargarDias();
        });
    }

    function cargarDias() {
        CAF.pedir('/Horario/Dias?sedeId=' + encodeURIComponent(sedeSel.value)).then(function (r) {
            if (!r.success) { CAF.aviso(r.message || 'No se pudo cargar el horario.', 'warn'); return; }
            dias = (r.data || []).map(function (d) { return { dia: d.dia, nombre: d.nombre, laborable: d.laborable, inicio: d.inicio || '', fin: d.fin || '' }; });
            pintarDias();
        });
    }

    function pintarDias() {
        filasH.textContent = ''; errH.textContent = '';
        dias.forEach(function (d) {
            var chk = el('input', { type: 'checkbox' }); chk.checked = d.laborable;
            var ini = el('input', { type: 'time', style: 'width:130px' }); ini.value = d.inicio;
            var fin = el('input', { type: 'time', style: 'width:130px' }); fin.value = d.fin;
            function estado() { ini.disabled = fin.disabled = !chk.checked; if (!chk.checked) { ini.value = ''; fin.value = ''; } else if (!ini.value) { ini.value = '08:00'; fin.value = fin.value || '17:00'; } d.laborable = chk.checked; }
            chk.addEventListener('change', estado);
            ini.addEventListener('change', function () { d.inicio = ini.value; });
            fin.addEventListener('change', function () { d.fin = fin.value; });
            d.leer = function () { return { dia: d.dia, nombre: d.nombre, laborable: chk.checked, inicio: ini.value, fin: fin.value }; };
            ini.disabled = fin.disabled = !d.laborable;
            filasH.appendChild(el('tr', {}, [el('td', { class: 'stk' }, [el('b', { text: d.nombre })]), el('td', {}, [chk]), el('td', {}, [ini]), el('td', {}, [fin])]));
        });
    }

    function guardarHorario() {
        errH.textContent = '';
        var lista = dias.map(function (d) { return d.leer(); });
        for (var i = 0; i < lista.length; i++) {
            var d = lista[i];
            if (d.laborable && (!d.inicio || !d.fin)) { errH.textContent = d.nombre + ': indique la hora de inicio y la de fin.'; return; }
            if (d.laborable && d.inicio >= d.fin) { errH.textContent = d.nombre + ': la hora de inicio debe ser anterior a la de fin.'; return; }
        }
        CAF.pedir('/Horario/Guardar', { method: 'POST', body: { sedeId: Number(sedeSel.value), dias: lista } }).then(function (r) {
            if (!r.success) { errH.textContent = r.message || 'No se pudo guardar.'; return; }
            CAF.aviso(r.message || 'Horario guardado.'); cargarDias();
        });
    }

    // ── Cierre forzado (F5d, D-032) ──
    var ciHora = document.getElementById('ci-hora'), ciError = document.getElementById('ci-error');
    function cargarCierre() {
        CAF.pedir('/Horario/CierreHora').then(function (r) { if (r.success && r.hora) ciHora.value = r.hora; });
    }
    function guardarCierre() {
        ciError.textContent = '';
        if (!ciHora.value) { ciError.textContent = 'Indique la hora de cierre.'; return; }
        CAF.pedir('/Horario/CierreHoraGuardar', { method: 'POST', body: { hora: ciHora.value } }).then(function (r) {
            if (!r.success) { ciError.textContent = r.message || 'No se pudo guardar.'; return; }
            CAF.aviso(r.message || 'Hora de cierre guardada.'); cargarCierre();
        });
    }
    document.getElementById('ci-guardar').addEventListener('click', guardarCierre);

    // ── Feriados ──
    function llenarAnios() {
        var y = new Date().getFullYear();
        for (var a = y - 1; a <= y + 5; a++) anioSel.appendChild(el('option', { value: String(a), text: String(a) }));
        anioSel.value = String(y);
    }

    function cargarFeriados() {
        CAF.pedir('/Horario/Feriados?anio=' + encodeURIComponent(anioSel.value)).then(function (r) {
            filasF.textContent = '';
            if (!r.success) { filasF.appendChild(el('tr', {}, [el('td', { colspan: '6', class: 'vacio', text: r.message || 'No se pudo cargar.' })])); return; }
            if (!(r.data || []).length) { filasF.appendChild(el('tr', {}, [el('td', { colspan: '6', class: 'vacio', text: 'No hay feriados en este año. Agréguelos a mano o importe un archivo .ics.' })])); return; }
            r.data.forEach(function (f) {
                filasF.appendChild(el('tr', { class: f.activo ? '' : 'tr-off' }, [
                    el('td', { class: 'stk' }, [el('b', { text: f.texto })]),
                    el('td', { text: f.dia }),
                    el('td', { text: f.descripcion }),
                    el('td', { text: f.origen === 'PRECARGADO' ? 'Precargado' : f.origen === 'IMPORTADO' ? 'Importado' : 'Manual' }),
                    el('td', {}, [el('span', { class: 'pill', text: f.activo ? 'Activo' : 'Desactivado' })]),
                    el('td', { class: 'acc' }, [
                        el('button', { type: 'button', class: 'btn', text: 'Editar', onclick: function () { formulario(f); } }),
                        el('button', { type: 'button', class: 'btn', text: f.activo ? 'Desactivar' : 'Activar', onclick: function () { guardarFeriado(f.fecha, f.descripcion, !f.activo, null); } })
                    ])
                ]));
            });
        });
    }

    function guardarFeriado(fecha, nombre, activo, modal) {
        return CAF.pedir('/Horario/FeriadoGuardar', { method: 'POST', body: { fecha: fecha, descripcion: nombre, activo: activo } }).then(function (r) {
            if (!r.success) { if (modal) modal.error(r.message || 'No se pudo guardar.'); else CAF.aviso(r.message || 'No se pudo guardar.', 'warn'); return; }
            if (modal) modal.cerrar();
            CAF.aviso(r.message || 'Feriado guardado.');
            if (fecha.slice(0, 4) !== anioSel.value) anioSel.value = fecha.slice(0, 4);
            cargarFeriados();
        });
    }

    function formulario(f) {
        var fecha = el('input', { type: 'date' }); fecha.value = f ? f.fecha : '';
        if (f) fecha.disabled = true;
        var nombre = el('input', { type: 'text', maxlength: '150', placeholder: 'Ej.: Día no laborable decretado' }); nombre.value = f ? f.descripcion : '';
        var aviso = el('p', { class: 'field-e' });
        var cuerpo = el('div', { class: 'stack' }, [SOL.campo('Fecha', fecha), SOL.campo('Nombre del feriado', nombre), aviso]);
        var m = CAF.modal(f ? 'Editar feriado' : 'Agregar feriado', cuerpo, [
            { texto: 'Cancelar', onclick: function () { m.cerrar(); } },
            { texto: 'Guardar', tipo: 'primary', onclick: function () {
                if (!fecha.value) { aviso.textContent = 'Indique la fecha.'; return; }
                guardarFeriado(fecha.value, nombre.value, f ? f.activo : true, { cerrar: m.cerrar, error: function (t) { aviso.textContent = t; } });
            } }
        ]);
    }

    // ── Importar .ics: vista previa con casillas ──
    function previsualizar(archivo) {
        if (archivo.size > 1500000) { CAF.aviso('El archivo es demasiado grande para ser un calendario de feriados.', 'warn'); return; }
        var lector = new FileReader();
        lector.onload = function () {
            CAF.pedir('/Horario/IcsPrevisualizar', { method: 'POST', body: { contenido: String(lector.result || '') } }).then(function (r) {
                if (!r.success) { CAF.aviso(r.message || 'No se pudo leer el archivo.', 'warn'); return; }
                vistaPrevia(r.data || [], archivo.name);
            });
        };
        lector.onerror = function () { CAF.aviso('No se pudo leer el archivo.', 'warn'); };
        lector.readAsText(archivo);
    }

    function vistaPrevia(lista, nombreArchivo) {
        var etiqueta = { NUEVO: 'Nuevo', IGUAL: 'Ya está igual', CAMBIA: 'Cambia el nombre o se activa' };
        var filas = lista.map(function (f) {
            var chk = el('input', { type: 'checkbox' });
            chk.checked = f.situacion !== 'IGUAL' && !f.observancia;
            var sit = etiqueta[f.situacion] + (f.situacion === 'CAMBIA' ? ' (hoy: ' + f.actual + ')' : '') + (f.observancia ? ' · Fecha conmemorativa, no feriado' : '');
            return { f: f, chk: chk, tr: el('tr', {}, [el('td', {}, [chk]), el('td', { class: 'stk' }, [el('b', { text: f.texto })]), el('td', { text: f.descripcion }), el('td', { class: 'small muted', text: sit })]) };
        });
        var resumen = el('p', { class: 'small muted' });
        function contar() { var n = filas.filter(function (x) { return x.chk.checked; }).length; resumen.textContent = n + ' de ' + filas.length + ' marcados para importar.'; }
        filas.forEach(function (x) { x.chk.addEventListener('change', contar); });
        function marcar(v) { filas.forEach(function (x) { x.chk.checked = v; }); contar(); }
        var aviso = el('p', { class: 'field-e' });
        var tabla = el('div', { class: 'tw', style: 'max-height:55vh;overflow:auto' }, [el('table', { class: 'tabla', 'data-sin-paginar': true, 'data-sin-orden': true, style: 'min-width:0' }, [
            el('thead', {}, [el('tr', {}, [el('th', { text: '' }), el('th', { class: 'stk', text: 'Fecha' }), el('th', { text: 'Nombre' }), el('th', { text: 'Situación' })])]),
            el('tbody', {}, filas.map(function (x) { return x.tr; }))
        ])]);
        var cuerpo = el('div', { class: 'stack' }, [
            el('p', { class: 'small muted', text: 'Archivo «' + nombreArchivo + '». Revise la lista y deje marcado solo lo que sea feriado. Las fechas conmemorativas (por ejemplo el Día de la Madre) vienen sin marcar. Nada se guarda hasta pulsar «Importar».' }),
            el('div', { class: 'row-sp' }, [el('button', { type: 'button', class: 'btn', text: 'Marcar todos', onclick: function () { marcar(true); } }), el('button', { type: 'button', class: 'btn', text: 'Desmarcar todos', onclick: function () { marcar(false); } }), resumen]),
            tabla, aviso
        ]);
        contar();
        var m = CAF.modal('Importar feriados', cuerpo, [
            { texto: 'Cancelar', onclick: function () { m.cerrar(); } },
            { texto: 'Importar marcados', tipo: 'primary', onclick: function () {
                var items = filas.filter(function (x) { return x.chk.checked; }).map(function (x) { return { fecha: x.f.fecha, descripcion: x.f.descripcion }; });
                if (!items.length) { aviso.textContent = 'Marque al menos un feriado.'; return; }
                CAF.pedir('/Horario/IcsImportar', { method: 'POST', body: { items: items } }).then(function (r) {
                    if (!r.success) { aviso.textContent = r.message || 'No se pudo importar.'; return; }
                    m.cerrar(); CAF.aviso(r.message || 'Feriados importados.', (r.errores || []).length ? 'warn' : undefined);
                    if (items.length) anioSel.value = items[0].fecha.slice(0, 4);
                    cargarFeriados();
                });
            } }
        ], 'ancho');
    }

    var archivo = document.getElementById('fe-archivo');
    document.getElementById('fe-importar').addEventListener('click', function () { archivo.value = ''; archivo.click(); });
    archivo.addEventListener('change', function () { if (archivo.files && archivo.files[0]) previsualizar(archivo.files[0]); });
    document.getElementById('fe-nuevo').addEventListener('click', function () { formulario(null); });
    document.getElementById('hr-guardar').addEventListener('click', guardarHorario);
    sedeSel.addEventListener('change', cargarDias);
    anioSel.addEventListener('change', cargarFeriados);
    llenarAnios(); cargarSedes(); cargarCierre(); cargarFeriados();
})();
