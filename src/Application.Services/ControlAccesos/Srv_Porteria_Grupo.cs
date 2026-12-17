// Validación mínima de formulario. Las reglas (permiso, estado, checklist, desviación) viven en las rutinas
// (códigos 101/400/404/409): el servicio no las duplica, solo traduce su respuesta (D-40).

using Application.Contracts.ControlAccesos;
using Application.DTOs.ControlAccesos;
using Infrastructure.Contracts.ControlAccesos;
using Microsoft.Extensions.Logging;
using Shared.Results;

namespace Application.Services.ControlAccesos;

public sealed class Srv_Porteria_Grupo : ISrv_Porteria_Grupo
{
    private readonly IRepo_Porteria_Grupo _repo;
    private readonly ILogger<Srv_Porteria_Grupo> _logger;

    public Srv_Porteria_Grupo(IRepo_Porteria_Grupo repo, ILogger<Srv_Porteria_Grupo> logger) { _repo = repo; _logger = logger; }

    public async Task<Result> VerificarGrupoAsync(Dto_Porteria_Grupo dto, long usuarioId, CancellationToken ct = default)
    {
        var err = Validar(dto);
        if (err is not null) return err;
        try
        {
            var sp = await _repo.VerificarGrupoAsync(dto, usuarioId, ct).ConfigureAwait(false);
            return sp.Ok ? Result.Ok(sp.Mensaje) : Result.Fail(sp.Mensaje, MapeoSp.Codigo(sp.Codigo));
        }
        catch (Exception ex) { _logger.LogError(ex, "VERIFICAR GRUPO ID={ID} ERROR", dto.ID_Solicitud); return Result.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result> SalidaGrupoAsync(Dto_Porteria_Grupo dto, long usuarioId, CancellationToken ct = default)
    {
        var err = Validar(dto);
        if (err is not null) return err;
        try
        {
            var sp = await _repo.SalidaGrupoAsync(dto, usuarioId, ct).ConfigureAwait(false);
            return sp.Ok ? Result.Ok(sp.Mensaje) : Result.Fail(sp.Mensaje, MapeoSp.Codigo(sp.Codigo));
        }
        catch (Exception ex) { _logger.LogError(ex, "SALIDA GRUPO ID={ID} ERROR", dto.ID_Solicitud); return Result.Fail(MensajesError.Inesperado); }
    }

    private static Result? Validar(Dto_Porteria_Grupo? dto)
    {
        if (dto is null || dto.ID_Solicitud <= 0) return Result.Fail("Faltan los datos de la solicitud.", MapeoSp.Codigo(400));
        if (dto.IDs_Persona is null || dto.IDs_Persona.Count == 0) return Result.Fail("Seleccione al menos una persona.", MapeoSp.Codigo(400));
        return null;
    }
}
