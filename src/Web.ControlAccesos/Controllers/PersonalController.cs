// ============================================================
// Pantalla Personal (administración): catálogo de personal del grupo. De aquí sale el responsable de atención.
// Estar en este catálogo no da acceso al sistema (eso es un usuario). Se desactiva, no se elimina.
// Valida el formulario; las reglas de negocio viven en los procedimientos.
// ============================================================

using Application.Contracts.ControlAccesos;
using Application.DTOs.ControlAccesos;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Web.ControlAccesos.Models;
using Web.ControlAccesos.Seguridad;

namespace Web.ControlAccesos.Controllers;

[Authorize, ExigirPermiso(PersonalController.Permiso)]
public sealed class PersonalController : Controller
{
    public const string Permiso = "LIC_CAF_ADMIN_TRABAJADORES";
    private const string SedeCodigo = "VES";

    private readonly ISrv_Personal _personal;
    private readonly ISrv_Usuario _usuarios;
    private readonly ISrv_Catalogo_Sede _sedes;
    private readonly ISrv_Catalogo_Tipo_Documento _tiposDoc;
    private readonly ISrv_Catalogo_Area _areas;
    private readonly ISrv_Catalogo_Cargo _cargos;
    private readonly ISrv_Catalogo_Empresa_Grupo _empresas;
    private readonly ISrv_SedeControl _sedeControl;

    public PersonalController(ISrv_Personal personal, ISrv_Usuario usuarios, ISrv_Catalogo_Sede sedes, ISrv_Catalogo_Tipo_Documento tiposDoc,
        ISrv_Catalogo_Area areas, ISrv_Catalogo_Cargo cargos, ISrv_Catalogo_Empresa_Grupo empresas, ISrv_SedeControl sedeControl)
    {
        _sedeControl = sedeControl;
        _personal = personal; _usuarios = usuarios; _sedes = sedes; _tiposDoc = tiposDoc; _areas = areas; _cargos = cargos; _empresas = empresas;
    }

    [HttpGet]
    public IActionResult Index() => View();

    [HttpGet]
    public async Task<IActionResult> Listar(CancellationToken ct)
    {
        var r = await _personal.ListarAsync(ct: ct);
        if (!r.Success) return Json(new { success = false, message = r.Message });
        var sedes = await _sedeControl.SedesResumenAsync(ct);
        var mapa = sedes.Success ? sedes.Data!.ToDictionary(x => x.ID_Personal, x => x.Sedes) : new Dictionary<long, string>();
        var filas = r.Data!.Select(p => new
        {
            id = p.ID_Personal, apellidoPaterno = p.Apellido_Paterno, apellidoMaterno = p.Apellido_Materno, nombres = p.Nombres,
            nombreCompleto = p.Nombre_Completo, tipoDocId = p.ID_Tipo_Documento, tipoDoc = p.Tipo_Documento, doc = p.DNI,
            areaId = p.ID_Area, area = p.Area, cargoId = p.ID_Cargo, cargo = p.Cargo, empresaId = p.ID_Empresa,
            empresa = p.Empresa, sedeId = p.ID_Catalogo_Sede, correo = p.Email, anexo = p.Anexo, sedes = mapa.TryGetValue(p.ID_Personal, out var sd) ? sd : p.Sede, tieneUsuario = p.Tiene_Usuario == "Y", activo = p.Activo == "Y",
        });
        return Json(new { success = true, data = filas });
    }

    [HttpGet]
    public async Task<IActionResult> Opciones(CancellationToken ct)
    {
        var td = await _tiposDoc.ObtenerDropdownAsync(ct);
        var ar = await _areas.ObtenerDropdownAsync(ct);
        var ca = await _cargos.ObtenerDropdownAsync(ct);
        var em = await _empresas.ObtenerDropdownAsync(ct);
        var se = await _sedes.ObtenerDropdownAsync(ct);
        var falla = new[] { td.Success ? null : td.Message, ar.Success ? null : ar.Message, ca.Success ? null : ca.Message, em.Success ? null : em.Message, se.Success ? null : se.Message }.FirstOrDefault(x => x is not null);
        if (falla is not null) return Json(new { success = false, message = falla });
        return Json(new
        {
            success = true,
            data = new
            {
                tiposDoc = td.Data!.Select(x => new { id = x.ID_Catalogo, texto = x.Descripcion }),
                areas = ar.Data!.Select(x => new { id = x.ID_Catalogo, texto = x.Descripcion }),
                cargos = ca.Data!.Select(x => new { id = x.ID_Catalogo, texto = x.Descripcion }),
                empresas = em.Data!.Select(x => new { id = x.ID_Catalogo, texto = x.Descripcion }),
                sedes = se.Data!.Select(x => new { id = x.ID_Catalogo, texto = x.Descripcion }),
            }
        });
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Guardar([FromBody] PersonalGuardarVM m, CancellationToken ct)
    {
        var sedes = await _sedes.ListarAsync(false, ct);
        long? sede = m.SedePrincipalId > 0 ? m.SedePrincipalId : (sedes.Success ? sedes.Data!.FirstOrDefault(x => x.Codigo == SedeCodigo)?.ID_Catalogo : null);
        if (sede is null) return Falla("No se encontró la sede " + SedeCodigo + ".");

        var dto = new Dto_Personal
        {
            ID_Tipo_Documento = m.TipoDocId, DNI = (m.Doc ?? string.Empty).Trim(),
            Apellido_Paterno = (m.ApellidoPaterno ?? string.Empty).Trim(), Apellido_Materno = Vacio(m.ApellidoMaterno),
            Nombres = (m.Nombres ?? string.Empty).Trim(), ID_Area = m.AreaId, ID_Cargo = m.CargoId is > 0 ? m.CargoId : null,
            ID_Empresa = m.EmpresaId, ID_Catalogo_Sede = sede.Value, Email = Vacio(m.Correo), Anexo = Vacio(m.Anexo),
            Activo = m.Activo ? "Y" : "N",
        };

        var usuario = User.UsuarioId();
        if (m.Id == 0)
        {
            var c = await _personal.CrearAsync(dto, usuario, ct);
            return Json(new { success = c.Success, message = c.Message, errors = Errores(c) });
        }

        // Regla de la pantalla: no se desactiva a una persona del personal que tiene una cuenta de usuario activa.
        var vinculado = await UsuarioDeAsync(m.Id, ct);
        if (!m.Activo && vinculado is { Activo: true })
            return Falla("Tiene una cuenta de usuario activa: desactive primero el usuario.");

        var a = await _personal.ActualizarAsync(m.Id, dto, usuario, ct);
        if (!a.Success) return Json(new { success = false, message = a.Message, errors = Errores(a) });

        // El usuario guarda una copia de nombre, documento y correo: se mantiene al día con el personal.
        if (vinculado is not null)
        {
            var u = await _usuarios.ActualizarAsync(new Dto_Usuario_Actualizar
            {
                ID_Usuario = vinculado.ID_Usuario, Correo = dto.Email ?? vinculado.Correo, ID_Tipo_Documento = dto.ID_Tipo_Documento,
                Numero_Documento = dto.DNI, Apellido_Paterno = dto.Apellido_Paterno, Apellido_Materno = dto.Apellido_Materno,
                Nombres = dto.Nombres, ID_Personal = m.Id, Empresa_Externa = null, Activo = vinculado.Activo,
            }, usuario, ct);
            if (!u.Success)
                return Json(new { success = true, message = "Personal guardado, pero no se pudo actualizar su cuenta de usuario: " + u.Message });
        }
        return Json(new { success = true, message = a.Message });
    }

    /// <summary>F5a: sedes de un trabajador (principal + adicionales) y todas las sedes disponibles.</summary>
    [HttpGet]
    public async Task<IActionResult> Sedes(long id, CancellationToken ct)
    {
        var r = await _sedeControl.SedesDePersonalAsync(id, ct);
        var todas = await _sedes.ListarAsync(false, ct);
        if (!r.Success || !todas.Success) return Falla(r.Success ? todas.Message : r.Message);
        return Json(new
        {
            success = true,
            data = new
            {
                disponibles = todas.Data!.Where(x => x.Activo == "Y").Select(x => new { id = x.ID_Catalogo, codigo = x.Codigo, texto = x.Descripcion }),
                principalId = r.Data!.FirstOrDefault(x => x.Es_Principal)?.ID_Catalogo_Sede,
                adicionales = r.Data!.Where(x => !x.Es_Principal).Select(x => x.ID_Catalogo_Sede),
            }
        });
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> SedesGuardar([FromBody] PersonalSedesVM m, CancellationToken ct)
    {
        var r = await _sedeControl.AsignarSedesAsync(m.PersonalId, m.Sedes ?? new List<long>(), User.UsuarioId(), ct);
        return Json(new { success = r.Success, message = r.Message });
    }

    // ── apoyo ──────────────────────────────────────────────────────────────────────────────────
    private IActionResult Falla(string mensaje) => Json(new { success = false, message = mensaje });
    private static string? Vacio(string? s) => string.IsNullOrWhiteSpace(s) ? null : s.Trim();
    private static object Errores(Shared.Results.Result r) => r.Errors.Select(e => new { field = e.Field, message = e.Message });

    private async Task<Dto_Usuario_Lista?> UsuarioDeAsync(long idPersonal, CancellationToken ct)
    {
        var l = await _usuarios.ListarAsync(null, null, false, ct);
        return l.Success ? l.Data!.FirstOrDefault(x => x.ID_Personal == idPersonal) : null;
    }
}
