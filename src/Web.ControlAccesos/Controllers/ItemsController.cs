// ============================================================
// F5e (D-033): equipos (G-FSCA-009) y herramientas o materiales (G-FSCA-010) que trae cada persona.
// El permiso y las reglas por rol (solicitante, Vigilancia, Coordinación solo lectura) los valida cada procedimiento ERP_CAF_ITEM_* y ERP_CAF_EQUIPO_BUSCAR*.
// ============================================================

using Application.Contracts.ControlAccesos;
using Application.DTOs.ControlAccesos;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Web.ControlAccesos.Models;
using Web.ControlAccesos.Seguridad;

namespace Web.ControlAccesos.Controllers;

[Authorize]
public sealed class ItemsController : Controller
{
    private readonly ISrv_ItemEquipo _srv;
    private readonly IWebHostEnvironment _env;
    private readonly ILogger<ItemsController> _log;
    public ItemsController(ISrv_ItemEquipo srv, IWebHostEnvironment env, ILogger<ItemsController> log) { _srv = srv; _env = env; _log = log; }

    private static object Sug(Dto_EquipoSugerido s) => new
    {
        fuente = s.Fuente, conocidoId = s.ID_Equipo_Conocido, inventarioId = s.ID_Inventario, nombre = s.Nombre,
        marca = s.Marca, modelo = s.Modelo, marcaModelo = s.Marca_Modelo, serie = s.Serie, codigoActivo = s.Codigo_Activo, usos = s.Veces_Usado
    };

    private static Dto_ItemDeclarar Dto(ItemVM m) => new()
    {
        Clase = m.Clase ?? string.Empty, Nombre = m.Nombre, Marca = m.Marca, Modelo = m.Modelo, Serie = m.Serie, Cantidad = m.Cantidad,
        Observacion = m.Observacion, Propietario = m.Propietario, ID_Inventario = m.InventarioId
    };

    /// <summary>Sugerencias no restrictivas para escribir el nombre, la marca o el modelo (campo: NOMBRE, MARCA o MODELO).</summary>
    [HttpGet]
    public async Task<IActionResult> Sugerir(string campo, string clase, string? marca, string? texto, CancellationToken ct)
    {
        var r = await _srv.SugerirAsync(campo ?? string.Empty, clase ?? string.Empty, marca, texto, ct);
        return Json(new { success = r.Success, message = r.Message, data = r.Success ? r.Data : new List<string>() });
    }

    /// <summary>Sugerencias: con una persona ya guardada (personaId) o, mientras se arma la solicitud, por tipo de ingreso y sede.</summary>
    [HttpGet]
    public async Task<IActionResult> Buscar(string? texto, string clase, long personaId, long tipoId, long sedeId, CancellationToken ct)
    {
        var r = personaId > 0
            ? await _srv.BuscarAsync(texto, clase, personaId, User.UsuarioId(), ct)
            : await _srv.BuscarPrevioAsync(texto, clase, tipoId, sedeId, User.UsuarioId(), ct);
        if (!r.Success) return Json(new { success = false, message = r.Message });
        return Json(new { success = true, data = r.Data!.Select(Sug) });
    }

    [HttpGet]
    public async Task<IActionResult> Listar(long solicitudId, long personaId, CancellationToken ct)
    {
        var r = await _srv.ListarAsync(solicitudId, personaId, User.UsuarioId(), ct);
        if (!r.Success) return Json(new { success = false, message = r.Message });
        return Json(new
        {
            success = true,
            data = r.Data!.Select(i => new
            {
                id = i.ID_Persona_Item, personaId = i.ID_Solicitud_Persona, persona = i.Persona, clase = i.Clase, nombre = i.Nombre,
                marca = i.Marca, modelo = i.Modelo, marcaModelo = i.Marca_Modelo, serie = i.Serie, cantidad = i.Cantidad, observacion = i.Observacion, propietario = i.Propietario,
                origen = i.Origen_Declaracion, estadoIngreso = i.Estado_Ingreso, estadoSalida = i.Estado_Salida, puedeEditar = i.Puede_Editar
            })
        });
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Declarar([FromBody] ItemVM m, CancellationToken ct)
    {
        var r = await _srv.DeclararAsync(m.PersonaId, Dto(m), User.UsuarioId(), ct);
        return Json(new { success = r.Success, message = r.Message, id = r.Data });
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Actualizar([FromBody] ItemVM m, CancellationToken ct)
    {
        var r = await _srv.ActualizarAsync(m.ItemId, Dto(m), User.UsuarioId(), ct);
        return Json(new { success = r.Success, message = r.Message });
    }

    /// <summary>
    /// Formato impreso a pedido: G-FSCA-009 (equipos) o G-FSCA-010 (herramientas y materiales), ya con los datos. Con solicitudId = lo de esa solicitud;
    /// sin solicitudId pero con fecha = consolidado de todo lo que ingresó o salió ese día. Se imprime o se guarda como PDF desde el navegador.
    /// </summary>
    [HttpGet]
    public async Task<IActionResult> Formato(string clase, long solicitudId, string? fecha, CancellationToken ct)
    {
        clase = (clase ?? string.Empty).ToUpperInvariant();
        DateTime? f = null;
        if (solicitudId <= 0)
        {
            if (!DateTime.TryParseExact(fecha, "yyyy-MM-dd", System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out var d)) return BadRequest("Indique la fecha (aaaa-mm-dd).");
            f = d.Date;
        }
        var r = await _srv.FormatoAsync(clase, solicitudId, f, User.UsuarioId(), ct);
        if (!r.Success) return BadRequest(r.Message);
        return View("Formato", new FormatoVM { Clase = clase, Fecha = f, PorSolicitud = solicitudId > 0, Filas = r.Data ?? new List<Dto_ItemFormato>() });
    }

    /// <summary>Cuántos equipos y herramientas tiene cada solicitud de la lista (ids separados por comas): la pantalla solo ofrece los formatos que tienen contenido.</summary>
    [HttpGet]
    public async Task<IActionResult> Resumen(string? ids, CancellationToken ct)
    {
        var limpio = string.Join(',', (ids ?? string.Empty).Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries).Where(x => long.TryParse(x, out _)).Take(300));
        if (limpio.Length == 0) return Json(new { success = true, data = Array.Empty<object>() });
        var r = await _srv.ResumenAsync(limpio, User.UsuarioId(), ct);
        if (!r.Success) return Json(new { success = false, message = r.Message });
        return Json(new { success = true, data = (r.Data ?? new List<Dto_ItemResumen>()).Select(x => new { solicitudId = x.ID_Solicitud, equipos = x.Equipos, herramientas = x.Herramientas }) });
    }

    /// <summary>Descarga el mismo formato como PDF (PDFsharp + MigraDoc), con el diseño de los Excel originales.</summary>
    [HttpGet]
    public async Task<IActionResult> FormatoPdf(string clase, long solicitudId, string? fecha, CancellationToken ct)
    {
        clase = (clase ?? string.Empty).ToUpperInvariant();
        DateTime? f = null;
        if (solicitudId <= 0)
        {
            if (!DateTime.TryParseExact(fecha, "yyyy-MM-dd", System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out var d)) return BadRequest("Indique la fecha (aaaa-mm-dd).");
            f = d.Date;
        }
        var r = await _srv.FormatoAsync(clase, solicitudId, f, User.UsuarioId(), ct);
        if (!r.Success) return BadRequest(r.Message);
        var vm = new FormatoVM { Clase = clase, Fecha = f, PorSolicitud = solicitudId > 0, Filas = r.Data ?? new List<Dto_ItemFormato>() };
        if (vm.Filas.Count == 0) return BadRequest("No hay datos para el formato.");
        try
        {
            byte[]? logo = null;
            var fi = _env.WebRootFileProvider.GetFileInfo("img/logo-grupo-trianon.png");
            if (fi.Exists) { using var st = fi.CreateReadStream(); using var ms = new MemoryStream(); await st.CopyToAsync(ms, ct); logo = ms.ToArray(); }
            var bytes = Formatos.FormatoPdf.Generar(vm, logo);
            var nombre = (clase == "EQUIPO" ? "G-FSCA-009" : "G-FSCA-010") + (vm.PorSolicitud ? "_" + vm.Filas[0].Codigo_Solicitud : "_" + f!.Value.ToString("yyyy-MM-dd")) + ".pdf";
            return File(bytes, "application/pdf", nombre);
        }
        catch (Exception ex) { _log.LogError(ex, "FORMATO_PDF ERROR"); return StatusCode(500, "No se pudo generar el PDF en este equipo."); }
    }

    /// <summary>Guía de remisión o guía manual de las herramientas de una persona.</summary>
    [HttpGet]
    public async Task<IActionResult> Guia(long personaId, CancellationToken ct)
    {
        var r = await _srv.GuiaObtenerAsync(personaId, User.UsuarioId(), ct);
        var g = r.Success ? r.Data : null;
        return Json(new { success = r.Success, message = r.Message, tipo = g?.Guia_Tipo ?? string.Empty, numero = g?.Guia_Numero ?? string.Empty, puedeEditar = g?.Puede_Editar ?? false });
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> GuiaGuardar([FromBody] ItemVM m, CancellationToken ct)
    {
        var r = await _srv.GuiaGuardarAsync(m.PersonaId, m.GuiaTipo, m.GuiaNumero, User.UsuarioId(), ct);
        return Json(new { success = r.Success, message = r.Message });
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Quitar([FromBody] ItemVM m, CancellationToken ct)
    {
        var r = await _srv.QuitarAsync(m.ItemId, User.UsuarioId(), ct);
        return Json(new { success = r.Success, message = r.Message });
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Conformidad([FromBody] ItemMovimientoVM m, CancellationToken ct)
    {
        var r = await _srv.ConformidadAsync(m.PersonaId, m.ItemId, User.UsuarioId(), ct);
        return Json(new { success = r.Success, message = r.Message });
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Cotejar([FromBody] ItemMovimientoVM m, CancellationToken ct)
    {
        var r = await _srv.CotejarAsync(m.PersonaId, m.ItemId, m.Presentado, User.UsuarioId(), ct);
        return Json(new { success = r.Success, message = r.Message });
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Firmar([FromBody] ItemMovimientoVM m, CancellationToken ct)
    {
        var r = await _srv.FirmarAsync(m.PersonaId, m.Momento ?? string.Empty, m.Firma, User.UsuarioId(), ct);
        return Json(new { success = r.Success, message = r.Message });
    }

    /// <summary>Qué puede hacer el usuario con los ítems de la persona (editar o solo ver) y si la firma es obligatoria.</summary>
    [HttpGet]
    public async Task<IActionResult> Permisos(long personaId, CancellationToken ct)
    {
        var r = await _srv.PermisosAsync(personaId, User.UsuarioId(), ct);
        if (!r.Success) return Json(new { success = false, message = r.Message });
        return Json(new { success = true, rol = r.Data!.Rol, puedeEditar = r.Data.Puede_Editar, motivo = r.Data.Motivo, firmaRequerida = r.Data.Firma_Requerida });
    }

    /// <summary>Firmas registradas de la persona (imagen incluida) para quien puede verlas.</summary>
    [HttpGet]
    public async Task<IActionResult> Firmas(long personaId, CancellationToken ct)
    {
        var r = await _srv.FirmasAsync(personaId, User.UsuarioId(), ct);
        if (!r.Success) return Json(new { success = false, message = r.Message });
        return Json(new { success = true, data = r.Data!.Select(f => new { momento = f.Momento, fecha = f.Fecha_Firma.ToString("dd/MM/yyyy HH:mm"), imagen = f.Firma }) });
    }

    /// <summary>Lo que la persona declaró en su última visita anterior, para repetirlo.</summary>
    [HttpGet]
    public async Task<IActionResult> Ultimos(long personaId, CancellationToken ct)
    {
        var r = await _srv.UltimosAsync(personaId, User.UsuarioId(), ct);
        if (!r.Success) return Json(new { success = false, message = r.Message });
        return Json(new
        {
            success = true,
            data = r.Data!.Select(i => new { clase = i.Clase, nombre = i.Nombre, marca = i.Marca, modelo = i.Modelo, marcaModelo = i.Marca_Modelo, serie = i.Serie, cantidad = i.Cantidad, observacion = i.Observacion, propietario = i.Propietario, fecha = i.Fecha_Visita.ToString("dd/MM/yyyy") })
        });
    }
}
