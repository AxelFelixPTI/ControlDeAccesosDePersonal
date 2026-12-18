using Application.DTOs.ControlAccesos;
using Shared.Results;

namespace Application.Contracts.ControlAccesos;

public interface ISrv_SedeControl
{
    Task<Result<List<Dto_SedeConfig>>> ListarConfigAsync(CancellationToken ct = default);
    Task<Result> GuardarModoAsync(long idSede, string? modo, long usuarioId, CancellationToken ct = default);
    Task<Result<List<Dto_PersonalSede>>> SedesDePersonalAsync(long idPersonal, CancellationToken ct = default);
    Task<Result> AsignarSedesAsync(long idPersonal, IEnumerable<long> sedes, long usuarioId, CancellationToken ct = default);
    // F5b: personal interno visitante
    Task<Result<List<Dto_VisitanteInterno>>> VisitanteInternoBuscarAsync(long idSede, string? texto, CancellationToken ct = default);
    Task<Result<List<Dto_VisitanteInterno>>> ResponsableBuscarAsync(long idSede, string? texto, CancellationToken ct = default);
    Task<Result<long>> VisitanteInternoRegistrarAsync(long idPersonal, long idSede, long usuarioId, CancellationToken ct = default);
    // F5c: ingreso fuera de horario (trabajadores de cualquier sede)
    Task<Result<List<Dto_VisitanteInterno>>> FueraHorarioBuscarAsync(string? texto, CancellationToken ct = default);
    Task<Result<long>> FueraHorarioRegistrarAsync(long idPersonal, long idSede, long usuarioId, CancellationToken ct = default);

    Task<Result<List<Dto_PersonalSedesResumen>>> SedesResumenAsync(CancellationToken ct = default);
}
