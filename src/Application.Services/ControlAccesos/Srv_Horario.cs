// F5c (D-030). No duplica reglas: la validación vive en los procedimientos (D-40). Aquí solo se interpreta el archivo .ics.
using Application.Contracts.ControlAccesos;
using Application.DTOs.ControlAccesos;
using Infrastructure.Contracts.ControlAccesos;
using Microsoft.Extensions.Logging;
using Shared.Results;

namespace Application.Services.ControlAccesos;

public sealed class Srv_Horario : ISrv_Horario
{
    private readonly IRepo_Horario _repo;
    private readonly ILogger<Srv_Horario> _logger;

    public Srv_Horario(IRepo_Horario repo, ILogger<Srv_Horario> logger) { _repo = repo; _logger = logger; }

    public async Task<Result<List<Dto_HorarioSede>>> SedesAsync(long usuarioId, CancellationToken ct = default)
    {
        try { return await _repo.SedesAsync(usuarioId, ct).ConfigureAwait(false); }
        catch (Exception ex) { _logger.LogError(ex, "HORARIO_SEDES ERROR"); return Result<List<Dto_HorarioSede>>.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result<List<Dto_HorarioDia>>> DiasAsync(long usuarioId, long idSede, CancellationToken ct = default)
    {
        try { return await _repo.DiasAsync(usuarioId, idSede, ct).ConfigureAwait(false); }
        catch (Exception ex) { _logger.LogError(ex, "HORARIO_LISTAR Sede={Sede} ERROR", idSede); return Result<List<Dto_HorarioDia>>.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result> GuardarDiasAsync(long usuarioId, long idSede, IEnumerable<Dto_HorarioDia> dias, CancellationToken ct = default)
    {
        try
        {
            foreach (var d in (dias ?? Array.Empty<Dto_HorarioDia>()).OrderBy(x => x.Dia_Semana))
            {
                var sp = await _repo.GuardarDiaAsync(usuarioId, idSede, d.Dia_Semana, d.Es_Laborable ? "Y" : "N",
                    d.Es_Laborable ? d.Hora_Inicio?.Trim() : null, d.Es_Laborable ? d.Hora_Fin?.Trim() : null, ct).ConfigureAwait(false);
                if (!sp.Ok) return Result.Fail($"{d.Dia_Nombre}: {sp.Mensaje}", MapeoSp.Codigo(sp.Codigo));
            }
            return Result.Ok("Horario guardado.");
        }
        catch (Exception ex) { _logger.LogError(ex, "HORARIO_GUARDAR Sede={Sede} ERROR", idSede); return Result.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result<List<Dto_Feriado>>> FeriadosAsync(long usuarioId, int anio, CancellationToken ct = default)
    {
        try { return await _repo.FeriadosAsync(usuarioId, anio, ct).ConfigureAwait(false); }
        catch (Exception ex) { _logger.LogError(ex, "FERIADO_LISTAR Anio={Anio} ERROR", anio); return Result<List<Dto_Feriado>>.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result<string>> CierreHoraAsync(long usuarioId, CancellationToken ct = default)
    {
        try { return await _repo.CierreHoraAsync(usuarioId, ct).ConfigureAwait(false); }
        catch (Exception ex) { _logger.LogError(ex, "CIERRE_HORA_VER ERROR"); return Result<string>.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result> GuardarCierreHoraAsync(long usuarioId, string? hora, CancellationToken ct = default)
    {
        try
        {
            var sp = await _repo.GuardarCierreHoraAsync(usuarioId, hora, ct).ConfigureAwait(false);
            return sp.Ok ? Result.Ok(sp.Mensaje) : Result.Fail(sp.Mensaje, MapeoSp.Codigo(sp.Codigo));
        }
        catch (Exception ex) { _logger.LogError(ex, "CIERRE_HORA_GUARDAR ERROR"); return Result.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result> GuardarFeriadoAsync(long usuarioId, DateTime fecha, string? descripcion, bool activo, CancellationToken ct = default)
    {
        try
        {
            var sp = await _repo.GuardarFeriadoAsync(usuarioId, fecha, descripcion, activo ? "Y" : "N", ct).ConfigureAwait(false);
            return sp.Ok ? Result.Ok(sp.Mensaje) : Result.Fail(sp.Mensaje, MapeoSp.Codigo(sp.Codigo));
        }
        catch (Exception ex) { _logger.LogError(ex, "FERIADO_GUARDAR ERROR"); return Result.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result<List<Dto_FeriadoIcs>>> IcsPrevisualizarAsync(long usuarioId, string? contenido, CancellationToken ct = default)
    {
        try
        {
            if (string.IsNullOrWhiteSpace(contenido)) return Result<List<Dto_FeriadoIcs>>.Fail("Elija un archivo .ics.", ResultCodes.Validation);
            if (contenido.Length > LectorIcs.MaxCaracteres) return Result<List<Dto_FeriadoIcs>>.Fail("El archivo es demasiado grande para ser un calendario de feriados.", ResultCodes.Validation);
            if (!contenido.Contains("BEGIN:VCALENDAR", StringComparison.OrdinalIgnoreCase)) return Result<List<Dto_FeriadoIcs>>.Fail("El archivo no parece un calendario .ics.", ResultCodes.Validation);
            var lista = LectorIcs.Leer(contenido);
            if (lista.Count == 0) return Result<List<Dto_FeriadoIcs>>.Fail("El archivo no trae ninguna fecha que se pueda importar.", ResultCodes.Validation);

            // Situación frente a lo guardado: se consultan los años que trae el archivo
            var guardados = new Dictionary<DateTime, Dto_Feriado>();
            foreach (var anio in lista.Select(f => f.Fecha.Year).Distinct())
            {
                var r = await _repo.FeriadosAsync(usuarioId, anio, ct).ConfigureAwait(false);
                if (!r.Success) return Result<List<Dto_FeriadoIcs>>.Fail(r.Message ?? MensajesError.Inesperado);
                foreach (var g in r.Data!) guardados[g.Fecha.Date] = g;
            }
            foreach (var f in lista)
            {
                if (!guardados.TryGetValue(f.Fecha.Date, out var g)) { f.Situacion = "NUEVO"; continue; }
                f.Actual = g.Descripcion + (g.Activo ? string.Empty : " (desactivado)");
                f.Situacion = g.Activo && string.Equals(g.Descripcion.Trim(), f.Descripcion.Trim(), StringComparison.OrdinalIgnoreCase) ? "IGUAL" : "CAMBIA";
            }
            return Result<List<Dto_FeriadoIcs>>.Ok(lista);
        }
        catch (Exception ex) { _logger.LogError(ex, "FERIADO_ICS_PREVISUALIZAR ERROR"); return Result<List<Dto_FeriadoIcs>>.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result<Dto_ImportarResumen>> ImportarAsync(long usuarioId, IEnumerable<(DateTime Fecha, string? Descripcion)> items, CancellationToken ct = default)
    {
        try
        {
            var res = new Dto_ImportarResumen();
            var lista = (items ?? Array.Empty<(DateTime, string?)>()).Take(2000).ToList();
            if (lista.Count == 0) return Result<Dto_ImportarResumen>.Fail("Marque al menos un feriado para importar.", ResultCodes.Validation);
            foreach (var (fecha, desc) in lista)
            {
                var sp = await _repo.ImportarFeriadoAsync(usuarioId, fecha, desc, ct).ConfigureAwait(false);
                if (sp.Ok) res.Importados++;
                else if (sp.Codigo == 101) return Result<Dto_ImportarResumen>.Fail(sp.Mensaje, MapeoSp.Codigo(sp.Codigo));
                else res.Errores.Add($"{fecha:dd/MM/yyyy}: {sp.Mensaje}");
            }
            return Result<Dto_ImportarResumen>.Ok(res, res.Errores.Count == 0 ? $"Se importaron {res.Importados} feriados." : $"Se importaron {res.Importados} y {res.Errores.Count} no se pudieron importar.");
        }
        catch (Exception ex) { _logger.LogError(ex, "FERIADO_IMPORTAR ERROR"); return Result<Dto_ImportarResumen>.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result<Dto_HorarioConsulta>> ConsultarAsync(long idSede, DateTime fechaHora, CancellationToken ct = default)
    {
        try { return await _repo.ConsultarAsync(idSede, fechaHora, ct).ConfigureAwait(false); }
        catch (Exception ex) { _logger.LogError(ex, "HORARIO_CONSULTAR Sede={Sede} ERROR", idSede); return Result<Dto_HorarioConsulta>.Fail(MensajesError.Inesperado); }
    }
}
