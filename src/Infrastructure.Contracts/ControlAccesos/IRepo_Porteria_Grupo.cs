using Application.DTOs.ControlAccesos;
using Shared.Results;

namespace Infrastructure.Contracts.ControlAccesos;

/// <summary>Verificación y salida de varias personas con un solo checklist (D-225/D-235).</summary>
public interface IRepo_Porteria_Grupo
{
    Task<ResultSp> VerificarGrupoAsync(Dto_Porteria_Grupo dto, long usuarioId, CancellationToken ct = default);
    Task<ResultSp> SalidaGrupoAsync(Dto_Porteria_Grupo dto, long usuarioId, CancellationToken ct = default);
}
