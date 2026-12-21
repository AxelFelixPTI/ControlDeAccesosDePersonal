// F5e (D-033). No duplica reglas: validación y permisos viven en los procedimientos (D-40).
using Application.Contracts.ControlAccesos;
using Application.DTOs.ControlAccesos;
using Infrastructure.Contracts.ControlAccesos;
using Microsoft.Extensions.Logging;
using Shared.Results;

namespace Application.Services.ControlAccesos;

public sealed class Srv_ItemEquipo : ISrv_ItemEquipo
{
    private readonly IRepo_ItemEquipo _repo;
    private readonly ILogger<Srv_ItemEquipo> _logger;

    public Srv_ItemEquipo(IRepo_ItemEquipo repo, ILogger<Srv_ItemEquipo> logger) { _repo = repo; _logger = logger; }

    private static Result Convertir(ResultSp sp) => sp.Ok ? Result.Ok(sp.Mensaje) : Result.Fail(sp.Mensaje, MapeoSp.Codigo(sp.Codigo));

    private async Task<Result> Ejecutar(string nombre, Func<Task<ResultSp>> f)
    {
        try { return Convertir(await f().ConfigureAwait(false)); }
        catch (Exception ex) { _logger.LogError(ex, "ITEM_EQUIPO {Op} ERROR", nombre); return Result.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result<List<Dto_EquipoSugerido>>> BuscarAsync(string? texto, string clase, long solicitudPersonaId, long usuarioId, CancellationToken ct = default)
    {
        try { return await _repo.BuscarAsync(texto, clase, solicitudPersonaId, usuarioId, ct).ConfigureAwait(false); }
        catch (Exception ex) { _logger.LogError(ex, "EQUIPO_BUSCAR ERROR"); return Result<List<Dto_EquipoSugerido>>.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result<List<Dto_EquipoSugerido>>> BuscarPrevioAsync(string? texto, string clase, long tipoAccesoId, long sedeId, long usuarioId, CancellationToken ct = default)
    {
        try { return await _repo.BuscarPrevioAsync(texto, clase, tipoAccesoId, sedeId, usuarioId, ct).ConfigureAwait(false); }
        catch (Exception ex) { _logger.LogError(ex, "EQUIPO_BUSCAR_PREVIO ERROR"); return Result<List<Dto_EquipoSugerido>>.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result<List<Dto_ItemPersona>>> ListarAsync(long solicitudId, long solicitudPersonaId, long usuarioId, CancellationToken ct = default)
    {
        try { return await _repo.ListarAsync(solicitudId, solicitudPersonaId, usuarioId, ct).ConfigureAwait(false); }
        catch (Exception ex) { _logger.LogError(ex, "ITEM_LISTAR Solicitud={Id} ERROR", solicitudId); return Result<List<Dto_ItemPersona>>.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result<long>> DeclararAsync(long solicitudPersonaId, Dto_ItemDeclarar d, long usuarioId, CancellationToken ct = default)
    {
        try
        {
            var sp = await _repo.DeclararAsync(solicitudPersonaId, d, usuarioId, ct).ConfigureAwait(false);
            return sp.Ok ? Result<long>.Ok(sp.Data, sp.Mensaje) : Result<long>.Fail(sp.Mensaje, MapeoSp.Codigo(sp.Codigo));
        }
        catch (Exception ex) { _logger.LogError(ex, "ITEM_DECLARAR Persona={Id} ERROR", solicitudPersonaId); return Result<long>.Fail(MensajesError.Inesperado); }
    }

    public Task<Result> ActualizarAsync(long itemId, Dto_ItemDeclarar d, long usuarioId, CancellationToken ct = default) => Ejecutar("ACTUALIZAR", () => _repo.ActualizarAsync(itemId, d, usuarioId, ct));
    public Task<Result> QuitarAsync(long itemId, long usuarioId, CancellationToken ct = default) => Ejecutar("QUITAR", () => _repo.QuitarAsync(itemId, usuarioId, ct));
    public Task<Result> ConformidadAsync(long solicitudPersonaId, long itemId, long usuarioId, CancellationToken ct = default) => Ejecutar("CONFORMIDAD", () => _repo.ConformidadAsync(solicitudPersonaId, itemId, usuarioId, ct));
    public Task<Result> CotejarAsync(long solicitudPersonaId, long itemId, bool presentado, long usuarioId, CancellationToken ct = default) => Ejecutar("COTEJAR", () => _repo.CotejarAsync(solicitudPersonaId, itemId, presentado, usuarioId, ct));
    public Task<Result> FirmarAsync(long solicitudPersonaId, string momento, string? firma, long usuarioId, CancellationToken ct = default) => Ejecutar("FIRMAR", () => _repo.FirmarAsync(solicitudPersonaId, momento, firma, usuarioId, ct));

    public async Task<Result<Dto_ItemPermisos>> PermisosAsync(long solicitudPersonaId, long usuarioId, CancellationToken ct = default)
    {
        try { return await _repo.PermisosAsync(solicitudPersonaId, usuarioId, ct).ConfigureAwait(false); }
        catch (Exception ex) { _logger.LogError(ex, "ITEM_PERMISOS ERROR"); return Result<Dto_ItemPermisos>.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result<List<Dto_ItemFirma>>> FirmasAsync(long solicitudPersonaId, long usuarioId, CancellationToken ct = default)
    {
        try { return await _repo.FirmasAsync(solicitudPersonaId, usuarioId, ct).ConfigureAwait(false); }
        catch (Exception ex) { _logger.LogError(ex, "ITEM_FIRMAS ERROR"); return Result<List<Dto_ItemFirma>>.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result<List<Dto_ItemUltimo>>> UltimosAsync(long solicitudPersonaId, long usuarioId, CancellationToken ct = default)
    {
        try { return await _repo.UltimosAsync(solicitudPersonaId, usuarioId, ct).ConfigureAwait(false); }
        catch (Exception ex) { _logger.LogError(ex, "ITEM_ULTIMOS ERROR"); return Result<List<Dto_ItemUltimo>>.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result<List<string>>> SugerirAsync(string campo, string clase, string? marca, string? texto, CancellationToken ct = default)
    {
        try { return await _repo.SugerirAsync(campo, clase, marca, texto, ct).ConfigureAwait(false); }
        catch (Exception ex) { _logger.LogError(ex, "ITEM_SUGERIR ERROR"); return Result<List<string>>.Fail(MensajesError.Inesperado); }
    }

    public Task<Result> GuiaGuardarAsync(long solicitudPersonaId, string? tipo, string? numero, long usuarioId, CancellationToken ct = default) => Ejecutar("GUIA_GUARDAR", () => _repo.GuiaGuardarAsync(solicitudPersonaId, tipo, numero, usuarioId, ct));

    public async Task<Result<Dto_ItemGuia?>> GuiaObtenerAsync(long solicitudPersonaId, long usuarioId, CancellationToken ct = default)
    {
        try { return await _repo.GuiaObtenerAsync(solicitudPersonaId, usuarioId, ct).ConfigureAwait(false); }
        catch (Exception ex) { _logger.LogError(ex, "ITEM_GUIA_OBTENER ERROR"); return Result<Dto_ItemGuia?>.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result<List<Dto_ItemFormato>>> FormatoAsync(string clase, long solicitudId, DateTime? fecha, long usuarioId, CancellationToken ct = default)
    {
        try { return await _repo.FormatoAsync(clase, solicitudId, fecha, usuarioId, ct).ConfigureAwait(false); }
        catch (Exception ex) { _logger.LogError(ex, "ITEM_FORMATO ERROR"); return Result<List<Dto_ItemFormato>>.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result<List<Dto_ItemResumen>>> ResumenAsync(string ids, long usuarioId, CancellationToken ct = default)
    {
        try { return await _repo.ResumenAsync(ids, usuarioId, ct).ConfigureAwait(false); }
        catch (Exception ex) { _logger.LogError(ex, "ITEM_RESUMEN ERROR"); return Result<List<Dto_ItemResumen>>.Fail(MensajesError.Inesperado); }
    }
}
