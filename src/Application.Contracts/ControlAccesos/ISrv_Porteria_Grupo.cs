using Application.DTOs.ControlAccesos;
using Shared.Results;

namespace Application.Contracts.ControlAccesos;

/// <summary>Verificación y salida de varias personas con un solo checklist.</summary>
public interface ISrv_Porteria_Grupo
{
    Task<Result> VerificarGrupoAsync(Dto_Porteria_Grupo dto, long usuarioId, CancellationToken ct = default);
    Task<Result> SalidaGrupoAsync(Dto_Porteria_Grupo dto, long usuarioId, CancellationToken ct = default);
}
