using Application.DTOs.ControlAccesos;
using Shared.Results;

namespace Infrastructure.Contracts.ControlAccesos;

public interface IRepo_Horario
{
    Task<Result<List<Dto_HorarioSede>>> SedesAsync(long usuarioId, CancellationToken ct = default);
    Task<Result<List<Dto_HorarioDia>>> DiasAsync(long usuarioId, long idSede, CancellationToken ct = default);
    Task<ResultSp> GuardarDiaAsync(long usuarioId, long idSede, int dia, string laborable, string? inicio, string? fin, CancellationToken ct = default);
    Task<Result<List<Dto_Feriado>>> FeriadosAsync(long usuarioId, int anio, CancellationToken ct = default);
    Task<Result<string>> CierreHoraAsync(long usuarioId, CancellationToken ct = default);
    Task<ResultSp> GuardarCierreHoraAsync(long usuarioId, string? hora, CancellationToken ct = default);
    Task<ResultSp> GuardarFeriadoAsync(long usuarioId, DateTime fecha, string? descripcion, string? activo, CancellationToken ct = default);
    Task<ResultSp> ImportarFeriadoAsync(long usuarioId, DateTime fecha, string? descripcion, CancellationToken ct = default);
    Task<Result<Dto_HorarioConsulta>> ConsultarAsync(long idSede, DateTime fechaHora, CancellationToken ct = default);
}
