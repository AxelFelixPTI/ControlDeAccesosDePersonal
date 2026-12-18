// F5a (D-006, D-020): modo de control del personal interno por sede (1 solo casos especiales, 2 registro de todos, 3 apagado).
// Usa el mismo permiso que Catálogos; la validación del modo vive en ERP_CAF_SEDE_CONFIG_GUARDAR.
using Application.Contracts.ControlAccesos;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Web.ControlAccesos.Models;
using Web.ControlAccesos.Seguridad;

namespace Web.ControlAccesos.Controllers;

[Authorize, ExigirPermiso(CatalogosController.Permiso)]
public sealed class SedeControlController : Controller
{
    private readonly ISrv_SedeControl _srv;
    public SedeControlController(ISrv_SedeControl srv) => _srv = srv;

    [HttpGet]
    public async Task<IActionResult> Listar(CancellationToken ct)
    {
        var r = await _srv.ListarConfigAsync(ct);
        if (!r.Success) return Json(new { success = false, message = r.Message });
        return Json(new { success = true, data = r.Data!.Select(s => new { id = s.ID_Catalogo_Sede, codigo = s.Codigo, descripcion = s.Descripcion, modo = s.Modo_Control_Personal, modoTexto = s.Modo_Texto }) });
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Guardar([FromBody] SedeModoGuardarVM m, CancellationToken ct)
    {
        var r = await _srv.GuardarModoAsync(m.SedeId, m.Modo, User.UsuarioId(), ct);
        return Json(new { success = r.Success, message = r.Message });
    }
}
