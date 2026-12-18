// F5c (D-030): horario regular por sede y día, y feriados (con importación desde .ics).
using Application.DTOs.ControlAccesos;
using Shared.Results;

namespace Application.Contracts.ControlAccesos;

public interface ISrv_Horario
{
    Task<Result<List<Dto_HorarioSede>>> SedesAsync(long usuarioId, CancellationToken ct = default);
    Task<Result<List<Dto_HorarioDia>>> DiasAsync(long usuarioId, long idSede, CancellationToken ct = default);
    /// <summary>Guarda los días uno por uno, en orden; si uno falla se detiene y dice cuál (los anteriores quedan guardados).</summary>
    Task<Result> GuardarDiasAsync(long usuarioId, long idSede, IEnumerable<Dto_HorarioDia> dias, CancellationToken ct = default);
    Task<Result<List<Dto_Feriado>>> FeriadosAsync(long usuarioId, int anio, CancellationToken ct = default);
    Task<Result<string>> CierreHoraAsync(long usuarioId, CancellationToken ct = default);
    Task<Result> GuardarCierreHoraAsync(long usuarioId, string? hora, CancellationToken ct = default);
    Task<Result> GuardarFeriadoAsync(long usuarioId, DateTime fecha, string? descripcion, bool activo, CancellationToken ct = default);
    /// <summary>Lee el archivo y dice qué es nuevo, igual o distinto de lo guardado. No guarda nada.</summary>
    Task<Result<List<Dto_FeriadoIcs>>> IcsPrevisualizarAsync(long usuarioId, string? contenido, CancellationToken ct = default);
    Task<Result<Dto_ImportarResumen>> ImportarAsync(long usuarioId, IEnumerable<(DateTime Fecha, string? Descripcion)> items, CancellationToken ct = default);
    Task<Result<Dto_HorarioConsulta>> ConsultarAsync(long idSede, DateTime fechaHora, CancellationToken ct = default);
}
