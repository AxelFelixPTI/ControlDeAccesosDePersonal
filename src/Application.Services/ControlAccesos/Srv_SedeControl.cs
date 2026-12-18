// F5a. No duplica reglas: la validación vive en los procedimientos (D-40).
using Application.Contracts.ControlAccesos;
using Application.DTOs.ControlAccesos;
using Infrastructure.Contracts.ControlAccesos;
using Microsoft.Extensions.Logging;
using Shared.Results;

namespace Application.Services.ControlAccesos;

public sealed class Srv_SedeControl : ISrv_SedeControl
{
    private readonly IRepo_SedeControl _repo;
    private readonly ILogger<Srv_SedeControl> _logger;

    public Srv_SedeControl(IRepo_SedeControl repo, ILogger<Srv_SedeControl> logger) { _repo = repo; _logger = logger; }

    public async Task<Result<List<Dto_SedeConfig>>> ListarConfigAsync(CancellationToken ct = default)
    {
        try { return await _repo.ListarConfigAsync(ct).ConfigureAwait(false); }
        catch (Exception ex) { _logger.LogError(ex, "SEDE_CONFIG_LISTAR ERROR"); return Result<List<Dto_SedeConfig>>.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result> GuardarModoAsync(long idSede, string? modo, long usuarioId, CancellationToken ct = default)
    {
        try
        {
            var sp = await _repo.GuardarModoAsync(idSede, (modo ?? string.Empty).Trim(), usuarioId, ct).ConfigureAwait(false);
            return sp.Ok ? Result.Ok(sp.Mensaje) : Result.Fail(sp.Mensaje, MapeoSp.Codigo(sp.Codigo));
        }
        catch (Exception ex) { _logger.LogError(ex, "SEDE_CONFIG_GUARDAR Sede={Sede} ERROR", idSede); return Result.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result<List<Dto_PersonalSede>>> SedesDePersonalAsync(long idPersonal, CancellationToken ct = default)
    {
        try { return await _repo.SedesDePersonalAsync(idPersonal, ct).ConfigureAwait(false); }
        catch (Exception ex) { _logger.LogError(ex, "PERSONAL_SEDES_LISTAR Personal={P} ERROR", idPersonal); return Result<List<Dto_PersonalSede>>.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result> AsignarSedesAsync(long idPersonal, IEnumerable<long> sedes, long usuarioId, CancellationToken ct = default)
    {
        try
        {
            var sp = await _repo.AsignarSedesAsync(idPersonal, string.Join(",", sedes ?? Array.Empty<long>()), usuarioId, ct).ConfigureAwait(false);
            return sp.Ok ? Result.Ok(sp.Mensaje) : Result.Fail(sp.Mensaje, MapeoSp.Codigo(sp.Codigo));
        }
        catch (Exception ex) { _logger.LogError(ex, "PERSONAL_SEDES_ASIGNAR Personal={P} ERROR", idPersonal); return Result.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result<List<Dto_VisitanteInterno>>> VisitanteInternoBuscarAsync(long idSede, string? texto, CancellationToken ct = default)
    {
        try { return await _repo.VisitanteInternoBuscarAsync(idSede, (texto ?? string.Empty).Trim(), ct).ConfigureAwait(false); }
        catch (Exception ex) { _logger.LogError(ex, "VISITANTE_INTERNO_BUSCAR Sede={Sede} ERROR", idSede); return Result<List<Dto_VisitanteInterno>>.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result<List<Dto_VisitanteInterno>>> ResponsableBuscarAsync(long idSede, string? texto, CancellationToken ct = default)
    {
        try { return await _repo.ResponsableBuscarAsync(idSede, (texto ?? string.Empty).Trim(), ct).ConfigureAwait(false); }
        catch (Exception ex) { _logger.LogError(ex, "RESPONSABLE_BUSCAR Sede={Sede} ERROR", idSede); return Result<List<Dto_VisitanteInterno>>.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result<long>> VisitanteInternoRegistrarAsync(long idPersonal, long idSede, long usuarioId, CancellationToken ct = default)
    {
        try
        {
            var sp = await _repo.VisitanteInternoRegistrarAsync(idPersonal, idSede, usuarioId, ct).ConfigureAwait(false);
            return sp.Ok ? Result<long>.Ok(sp.Data, sp.Mensaje) : Result<long>.Fail(sp.Mensaje, MapeoSp.Codigo(sp.Codigo));
        }
        catch (Exception ex) { _logger.LogError(ex, "VISITANTE_INTERNO_REGISTRAR Personal={P} ERROR", idPersonal); return Result<long>.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result<List<Dto_VisitanteInterno>>> FueraHorarioBuscarAsync(string? texto, CancellationToken ct = default)
    {
        try { return await _repo.FueraHorarioBuscarAsync((texto ?? string.Empty).Trim(), ct).ConfigureAwait(false); }
        catch (Exception ex) { _logger.LogError(ex, "FUERA_HORARIO_BUSCAR ERROR"); return Result<List<Dto_VisitanteInterno>>.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result<long>> FueraHorarioRegistrarAsync(long idPersonal, long idSede, long usuarioId, CancellationToken ct = default)
    {
        try
        {
            var sp = await _repo.FueraHorarioRegistrarAsync(idPersonal, idSede, usuarioId, ct).ConfigureAwait(false);
            return sp.Ok ? Result<long>.Ok(sp.Data, sp.Mensaje) : Result<long>.Fail(sp.Mensaje, MapeoSp.Codigo(sp.Codigo));
        }
        catch (Exception ex) { _logger.LogError(ex, "FUERA_HORARIO_REGISTRAR Personal={P} ERROR", idPersonal); return Result<long>.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result<List<Dto_PersonalSedesResumen>>> SedesResumenAsync(CancellationToken ct = default)
    {
        try { return await _repo.SedesResumenAsync(ct).ConfigureAwait(false); }
        catch (Exception ex) { _logger.LogError(ex, "PERSONAL_SEDES_RESUMEN ERROR"); return Result<List<Dto_PersonalSedesResumen>>.Fail(MensajesError.Inesperado); }
    }
}
