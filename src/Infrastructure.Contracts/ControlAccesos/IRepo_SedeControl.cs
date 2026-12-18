using Application.DTOs.ControlAccesos;
using Shared.Results;

namespace Infrastructure.Contracts.ControlAccesos;

public interface IRepo_SedeControl
{
    Task<Result<List<Dto_SedeConfig>>> ListarConfigAsync(CancellationToken ct = default);
    Task<ResultSp> GuardarModoAsync(long idSede, string modo, long usuarioId, CancellationToken ct = default);
    Task<Result<List<Dto_PersonalSede>>> SedesDePersonalAsync(long idPersonal, CancellationToken ct = default);
    Task<ResultSp> AsignarSedesAsync(long idPersonal, string sedes, long usuarioId, CancellationToken ct = default);
}
