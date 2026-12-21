// F5e (D-033): equipos y herramientas por persona. Las reglas y los permisos viven en los procedimientos (D-40).
using Application.DTOs.ControlAccesos;
using Shared.Results;

namespace Application.Contracts.ControlAccesos;

public interface ISrv_ItemEquipo
{
    Task<Result<List<Dto_EquipoSugerido>>> BuscarAsync(string? texto, string clase, long solicitudPersonaId, long usuarioId, CancellationToken ct = default);
    Task<Result<List<Dto_EquipoSugerido>>> BuscarPrevioAsync(string? texto, string clase, long tipoAccesoId, long sedeId, long usuarioId, CancellationToken ct = default);
    Task<Result<List<Dto_ItemPersona>>> ListarAsync(long solicitudId, long solicitudPersonaId, long usuarioId, CancellationToken ct = default);
    Task<Result<long>> DeclararAsync(long solicitudPersonaId, Dto_ItemDeclarar d, long usuarioId, CancellationToken ct = default);
    Task<Result> ActualizarAsync(long itemId, Dto_ItemDeclarar d, long usuarioId, CancellationToken ct = default);
    Task<Result<Dto_ItemGuia?>> GuiaObtenerAsync(long solicitudPersonaId, long usuarioId, CancellationToken ct = default);
    Task<Result> GuiaGuardarAsync(long solicitudPersonaId, string? tipo, string? numero, long usuarioId, CancellationToken ct = default);
    Task<Result<List<Dto_ItemFormato>>> FormatoAsync(string clase, long solicitudId, DateTime? fecha, long usuarioId, CancellationToken ct = default);
    Task<Result<List<Dto_ItemResumen>>> ResumenAsync(string ids, long usuarioId, CancellationToken ct = default);
    Task<Result> QuitarAsync(long itemId, long usuarioId, CancellationToken ct = default);
    Task<Result> ConformidadAsync(long solicitudPersonaId, long itemId, long usuarioId, CancellationToken ct = default);
    Task<Result> CotejarAsync(long solicitudPersonaId, long itemId, bool presentado, long usuarioId, CancellationToken ct = default);
    Task<Result<List<string>>> SugerirAsync(string campo, string clase, string? marca, string? texto, CancellationToken ct = default);
    Task<Result> FirmarAsync(long solicitudPersonaId, string momento, string? firma, long usuarioId, CancellationToken ct = default);
    Task<Result<Dto_ItemPermisos>> PermisosAsync(long solicitudPersonaId, long usuarioId, CancellationToken ct = default);
    Task<Result<List<Dto_ItemFirma>>> FirmasAsync(long solicitudPersonaId, long usuarioId, CancellationToken ct = default);
    Task<Result<List<Dto_ItemUltimo>>> UltimosAsync(long solicitudPersonaId, long usuarioId, CancellationToken ct = default);
}
