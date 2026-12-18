using Application.DTOs.ControlAccesos;
using Shared.Results;

namespace Infrastructure.Contracts.ControlAccesos;

public interface IRepo_SedeControl
{
    Task<Result<List<Dto_SedeConfig>>> ListarConfigAsync(CancellationToken ct = default);
    Task<ResultSp> GuardarModoAsync(long idSede, string modo, long usuarioId, CancellationToken ct = default);
    Task<Result<List<Dto_PersonalSede>>> SedesDePersonalAsync(long idPersonal, CancellationToken ct = default);
    Task<ResultSp> AsignarSedesAsync(long idPersonal, string sedes, long usuarioId, CancellationToken ct = default);
    // F5b: personal interno visitante
    Task<Result<List<Dto_VisitanteInterno>>> VisitanteInternoBuscarAsync(long idSede, string texto, CancellationToken ct = default);
    /// <summary>Personal activo de la sede (principal o adicional) para elegir al responsable de atención.</summary>
    Task<Result<List<Dto_VisitanteInterno>>> ResponsableBuscarAsync(long idSede, string texto, CancellationToken ct = default);
    Task<ResultSp<long>> VisitanteInternoRegistrarAsync(long idPersonal, long idSede, long usuarioId, CancellationToken ct = default);
    Task<Result<List<Dto_VisitanteInterno>>> FueraHorarioBuscarAsync(string texto, CancellationToken ct = default);
    Task<ResultSp<long>> FueraHorarioRegistrarAsync(long idPersonal, long idSede, long usuarioId, CancellationToken ct = default);

    Task<Result<List<Dto_PersonalSedesResumen>>> SedesResumenAsync(CancellationToken ct = default);
}
