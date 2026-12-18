// ============================================================
// F5c (D-030): pantalla «Horario y feriados» del Coordinador. Horario regular por sede y día de la semana, y calendario de
// feriados (precargados, importados de un archivo .ics o escritos a mano). Protegida por LIC_CAF_HORARIO_CONFIG; las reglas
// y el permiso por sede los valida cada procedimiento (ERP_CAF_HORARIO_* y ERP_CAF_FERIADO_*).
// ============================================================

using System.Globalization;
using Application.Contracts.ControlAccesos;
using Application.DTOs.ControlAccesos;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Web.ControlAccesos.Models;
using Web.ControlAccesos.Seguridad;

namespace Web.ControlAccesos.Controllers;

[Authorize, ExigirPermiso(HorarioController.Permiso)]
public sealed class HorarioController : Controller
{
    public const string Permiso = "LIC_CAF_HORARIO_CONFIG";
    private readonly ISrv_Horario _srv;
    public HorarioController(ISrv_Horario srv) => _srv = srv;

    private static bool Fecha(string? t, out DateTime f)
        => DateTime.TryParseExact((t ?? string.Empty).Trim(), "yyyy-MM-dd", CultureInfo.InvariantCulture, DateTimeStyles.None, out f);

    [HttpGet]
    public IActionResult Index() => View();

    [HttpGet]
    public async Task<IActionResult> Sedes(CancellationToken ct)
    {
        var r = await _srv.SedesAsync(User.UsuarioId(), ct);
        if (!r.Success) return Json(new { success = false, message = r.Message });
        return Json(new { success = true, data = r.Data!.Select(s => new { id = s.ID_Catalogo_Sede, codigo = s.Codigo, descripcion = s.Descripcion }) });
    }

    [HttpGet]
    public async Task<IActionResult> Dias(long sedeId, CancellationToken ct)
    {
        var r = await _srv.DiasAsync(User.UsuarioId(), sedeId, ct);
        if (!r.Success) return Json(new { success = false, message = r.Message });
        return Json(new { success = true, data = r.Data!.Select(d => new { dia = d.Dia_Semana, nombre = d.Dia_Nombre, laborable = d.Es_Laborable, inicio = d.Hora_Inicio, fin = d.Hora_Fin }) });
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Guardar([FromBody] HorarioGuardarVM m, CancellationToken ct)
    {
        var dias = m.Dias.Select(d => new Dto_HorarioDia { Dia_Semana = d.Dia, Dia_Nombre = d.Nombre ?? string.Empty, Es_Laborable = d.Laborable, Hora_Inicio = d.Inicio ?? string.Empty, Hora_Fin = d.Fin ?? string.Empty });
        var r = await _srv.GuardarDiasAsync(User.UsuarioId(), m.SedeId, dias, ct);
        return Json(new { success = r.Success, message = r.Message });
    }

    [HttpGet]
    public async Task<IActionResult> CierreHora(CancellationToken ct)
    {
        var r = await _srv.CierreHoraAsync(User.UsuarioId(), ct);
        return Json(new { success = r.Success, message = r.Message, hora = r.Data ?? string.Empty });
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> CierreHoraGuardar([FromBody] CierreHoraVM m, CancellationToken ct)
    {
        var r = await _srv.GuardarCierreHoraAsync(User.UsuarioId(), m.Hora, ct);
        return Json(new { success = r.Success, message = r.Message });
    }

    [HttpGet]
    public async Task<IActionResult> Feriados(int anio, CancellationToken ct)
    {
        var r = await _srv.FeriadosAsync(User.UsuarioId(), anio, ct);
        if (!r.Success) return Json(new { success = false, message = r.Message });
        return Json(new { success = true, data = r.Data!.Select(f => new { fecha = f.Fecha.ToString("yyyy-MM-dd"), texto = f.Fecha.ToString("dd/MM/yyyy"), dia = f.Dia_Nombre, descripcion = f.Descripcion, origen = f.Origen, activo = f.Activo }) });
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> FeriadoGuardar([FromBody] FeriadoGuardarVM m, CancellationToken ct)
    {
        if (!Fecha(m.Fecha, out var f)) return Json(new { success = false, message = "Indique la fecha del feriado." });
        var r = await _srv.GuardarFeriadoAsync(User.UsuarioId(), f, m.Descripcion, m.Activo, ct);
        return Json(new { success = r.Success, message = r.Message });
    }

    /// <summary>El navegador lee el archivo y manda su texto; aquí solo se interpreta. No guarda nada.</summary>
    [HttpPost, ValidateAntiForgeryToken, RequestSizeLimit(4_000_000)]
    public async Task<IActionResult> IcsPrevisualizar([FromBody] IcsPrevisualizarVM m, CancellationToken ct)
    {
        var r = await _srv.IcsPrevisualizarAsync(User.UsuarioId(), m.Contenido, ct);
        if (!r.Success) return Json(new { success = false, message = r.Message });
        return Json(new
        {
            success = true,
            data = r.Data!.Select(f => new { fecha = f.Fecha.ToString("yyyy-MM-dd"), texto = f.Fecha.ToString("dd/MM/yyyy"), descripcion = f.Descripcion, observancia = f.Observancia, situacion = f.Situacion, actual = f.Actual })
        });
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> IcsImportar([FromBody] IcsImportarVM m, CancellationToken ct)
    {
        var items = new List<(DateTime, string?)>();
        foreach (var i in m.Items) if (Fecha(i.Fecha, out var f)) items.Add((f, i.Descripcion));
        var r = await _srv.ImportarAsync(User.UsuarioId(), items, ct);
        if (!r.Success) return Json(new { success = false, message = r.Message });
        return Json(new { success = true, message = r.Message, importados = r.Data!.Importados, errores = r.Data.Errores });
    }
}
