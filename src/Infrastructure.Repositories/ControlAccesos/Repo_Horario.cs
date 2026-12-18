// F5c (D-030). Rutinas: ERP_CAF_HORARIO_SEDES/LISTAR/GUARDAR/CONSULTAR y ERP_CAF_FERIADO_LISTAR/GUARDAR/IMPORTAR.
using Application.DTOs.ControlAccesos;
using Infrastructure.Contracts.ControlAccesos;
using Infrastructure.Persistence;
using Shared.Results;

namespace Infrastructure.Repositories.ControlAccesos;

public sealed class Repo_Horario : RepoHelpers, IRepo_Horario
{
    private readonly EjecutorSp _exec;
    private const string Conn = ConexionesCaf.Modulo;

    public Repo_Horario(EjecutorSp exec) => _exec = exec;

    public async Task<Result<List<Dto_HorarioSede>>> SedesAsync(long usuarioId, CancellationToken ct = default)
    {
        try
        {
            var lista = await _exec.EjecutarLecturaAsync(Conn, "ERP_CAF_HORARIO_SEDES", p => AddLongReq(p, "HV_UsuarioID", usuarioId),
                rd => new Dto_HorarioSede { ID_Catalogo_Sede = RdLong(rd, "ID_Catalogo_Sede"), Codigo = RdStr(rd, "Codigo"), Descripcion = RdStr(rd, "Descripcion") }, ct);
            return Result<List<Dto_HorarioSede>>.Ok(lista);
        }
        catch (Exception) { return Result<List<Dto_HorarioSede>>.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result<List<Dto_HorarioDia>>> DiasAsync(long usuarioId, long idSede, CancellationToken ct = default)
    {
        try
        {
            var lista = await _exec.EjecutarLecturaAsync(Conn, "ERP_CAF_HORARIO_LISTAR", p => { AddLongReq(p, "HV_UsuarioID", usuarioId); AddLongReq(p, "HV_ID_Catalogo_Sede", idSede); },
                rd => new Dto_HorarioDia
                {
                    Dia_Semana = RdInt(rd, "Dia_Semana"), Dia_Nombre = RdStr(rd, "Dia_Nombre"), Es_Laborable = RdBool(rd, "Es_Laborable"),
                    Hora_Inicio = RdStr(rd, "Hora_Inicio"), Hora_Fin = RdStr(rd, "Hora_Fin"),
                }, ct);
            return Result<List<Dto_HorarioDia>>.Ok(lista);
        }
        catch (Exception) { return Result<List<Dto_HorarioDia>>.Fail(MensajesError.Inesperado); }
    }

    public Task<ResultSp> GuardarDiaAsync(long usuarioId, long idSede, int dia, string laborable, string? inicio, string? fin, CancellationToken ct = default)
        => _exec.EjecutarEscrituraAsync(Conn, "ERP_CAF_HORARIO_GUARDAR",
            p => { AddLongReq(p, "HV_UsuarioID", usuarioId); AddLongReq(p, "HV_ID_Catalogo_Sede", idSede); AddInt(p, "HV_Dia_Semana", dia);
                   AddStr(p, "HV_Es_Laborable", laborable); AddStr(p, "HV_Hora_Inicio", inicio); AddStr(p, "HV_Hora_Fin", fin); }, ct);

    public async Task<Result<List<Dto_Feriado>>> FeriadosAsync(long usuarioId, int anio, CancellationToken ct = default)
    {
        try
        {
            var lista = await _exec.EjecutarLecturaAsync(Conn, "ERP_CAF_FERIADO_LISTAR", p => { AddLongReq(p, "HV_UsuarioID", usuarioId); AddInt(p, "HV_Anio", anio); },
                rd => new Dto_Feriado
                {
                    Fecha = RdDt(rd, "Fecha"), Dia_Nombre = RdStr(rd, "Dia_Nombre"), Descripcion = RdStr(rd, "Descripcion"),
                    Origen = RdStr(rd, "Origen"), Activo = RdBool(rd, "Activo"),
                }, ct);
            return Result<List<Dto_Feriado>>.Ok(lista);
        }
        catch (Exception) { return Result<List<Dto_Feriado>>.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result<string>> CierreHoraAsync(long usuarioId, CancellationToken ct = default)
    {
        try
        {
            var l = await _exec.EjecutarLecturaAsync(Conn, "ERP_CAF_CIERRE_HORA_VER", p => AddLongReq(p, "HV_UsuarioID", usuarioId), rd => RdStr(rd, "Hora"), ct).ConfigureAwait(false);
            return Result<string>.Ok(l.FirstOrDefault() ?? string.Empty);
        }
        catch (Exception) { return Result<string>.Fail(MensajesError.Inesperado); }
    }

    public Task<ResultSp> GuardarCierreHoraAsync(long usuarioId, string? hora, CancellationToken ct = default)
        => _exec.EjecutarEscrituraAsync(Conn, "ERP_CAF_CIERRE_HORA_GUARDAR", p => { AddLongReq(p, "HV_UsuarioID", usuarioId); AddStr(p, "HV_Hora", hora); }, ct);

    public Task<ResultSp> GuardarFeriadoAsync(long usuarioId, DateTime fecha, string? descripcion, string? activo, CancellationToken ct = default)
        => _exec.EjecutarEscrituraAsync(Conn, "ERP_CAF_FERIADO_GUARDAR",
            p => { AddLongReq(p, "HV_UsuarioID", usuarioId); AddDate(p, "HV_Fecha", fecha); AddStr(p, "HV_Descripcion", descripcion); AddStr(p, "HV_Activo", activo); }, ct);

    public Task<ResultSp> ImportarFeriadoAsync(long usuarioId, DateTime fecha, string? descripcion, CancellationToken ct = default)
        => _exec.EjecutarEscrituraAsync(Conn, "ERP_CAF_FERIADO_IMPORTAR",
            p => { AddLongReq(p, "HV_UsuarioID", usuarioId); AddDate(p, "HV_Fecha", fecha); AddStr(p, "HV_Descripcion", descripcion); }, ct);

    public async Task<Result<Dto_HorarioConsulta>> ConsultarAsync(long idSede, DateTime fechaHora, CancellationToken ct = default)
    {
        try
        {
            var lista = await _exec.EjecutarLecturaAsync(Conn, "ERP_CAF_HORARIO_CONSULTAR", p => { AddLongReq(p, "HV_ID_Catalogo_Sede", idSede); AddTimestamp(p, "HV_Fecha_Hora", fechaHora); },
                rd => new Dto_HorarioConsulta { Texto = RdStr(rd, "Texto"), Fuera_Horario = RdBool(rd, "Fuera_Horario") }, ct);
            return Result<Dto_HorarioConsulta>.Ok(lista.FirstOrDefault() ?? new Dto_HorarioConsulta());
        }
        catch (Exception) { return Result<Dto_HorarioConsulta>.Fail(MensajesError.Inesperado); }
    }
}
