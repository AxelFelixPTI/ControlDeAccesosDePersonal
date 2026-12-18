// F5a. Rutinas: ERP_CAF_SEDE_CONFIG_LISTAR/GUARDAR y ERP_CAF_PERSONAL_SEDES_LISTAR/ASIGNAR.
using Application.DTOs.ControlAccesos;
using Infrastructure.Contracts.ControlAccesos;
using Infrastructure.Persistence;
using Shared.Results;

namespace Infrastructure.Repositories.ControlAccesos;

public sealed class Repo_SedeControl : RepoHelpers, IRepo_SedeControl
{
    private readonly EjecutorSp _exec;
    private const string Conn = ConexionesCaf.Modulo;

    public Repo_SedeControl(EjecutorSp exec) => _exec = exec;

    public async Task<Result<List<Dto_SedeConfig>>> ListarConfigAsync(CancellationToken ct = default)
    {
        try
        {
            var lista = await _exec.EjecutarLecturaAsync(Conn, "ERP_CAF_SEDE_CONFIG_LISTAR", _ => { },
                rd => new Dto_SedeConfig
                {
                    ID_Catalogo_Sede = RdLong(rd, "ID_Catalogo_Sede"), Codigo = RdStr(rd, "Codigo"), Descripcion = RdStr(rd, "Descripcion"),
                    Modo_Control_Personal = RdStr(rd, "Modo_Control_Personal"), Modo_Texto = RdStr(rd, "Modo_Texto"),
                }, ct);
            return Result<List<Dto_SedeConfig>>.Ok(lista);
        }
        catch (Exception) { return Result<List<Dto_SedeConfig>>.Fail(MensajesError.Inesperado); }
    }

    public Task<ResultSp> GuardarModoAsync(long idSede, string modo, long usuarioId, CancellationToken ct = default)
        => _exec.EjecutarEscrituraAsync(Conn, "ERP_CAF_SEDE_CONFIG_GUARDAR",
            p => { AddLongReq(p, "HV_ID_Catalogo_Sede", idSede); AddStrReq(p, "HV_Modo", modo); AddLongReq(p, "HV_UsuarioID", usuarioId); }, ct);

    public async Task<Result<List<Dto_PersonalSede>>> SedesDePersonalAsync(long idPersonal, CancellationToken ct = default)
    {
        try
        {
            var lista = await _exec.EjecutarLecturaAsync(Conn, "ERP_CAF_PERSONAL_SEDES_LISTAR", p => AddLongReq(p, "HV_ID_Personal", idPersonal),
                rd => new Dto_PersonalSede
                {
                    ID_Catalogo_Sede = RdLong(rd, "ID_Catalogo_Sede"), Codigo = RdStr(rd, "Codigo"), Descripcion = RdStr(rd, "Descripcion"),
                    Es_Principal = RdStr(rd, "Es_Principal") == "Y",
                }, ct);
            return Result<List<Dto_PersonalSede>>.Ok(lista);
        }
        catch (Exception) { return Result<List<Dto_PersonalSede>>.Fail(MensajesError.Inesperado); }
    }

    public Task<ResultSp> AsignarSedesAsync(long idPersonal, string sedes, long usuarioId, CancellationToken ct = default)
        => _exec.EjecutarEscrituraAsync(Conn, "ERP_CAF_PERSONAL_SEDES_ASIGNAR",
            p => { AddLongReq(p, "HV_ID_Personal", idPersonal); AddStr(p, "HV_Sedes", sedes); AddLongReq(p, "HV_UsuarioID", usuarioId); }, ct);

    // ── F5b: personal interno visitante ───────────────────────────────────────
    public async Task<Result<List<Dto_VisitanteInterno>>> VisitanteInternoBuscarAsync(long idSede, string texto, CancellationToken ct = default)
    {
        try
        {
            var lista = await _exec.EjecutarLecturaAsync(Conn, "ERP_CAF_VISITANTE_INTERNO_BUSCAR",
                p => { AddLongReq(p, "HV_ID_Catalogo_Sede", idSede); AddStr(p, "HV_Texto", texto); },
                rd => new Dto_VisitanteInterno
                {
                    ID_Personal = RdLong(rd, "ID_Personal"), Documento = RdStr(rd, "Documento"), Nombre_Completo = RdStr(rd, "Nombre_Completo"),
                    Area = RdStr(rd, "Area"), Cargo = RdStr(rd, "Cargo"), Empresa = RdStr(rd, "Empresa"), Sedes = RdStr(rd, "Sedes"),
                }, ct);
            return Result<List<Dto_VisitanteInterno>>.Ok(lista);
        }
        catch (Exception) { return Result<List<Dto_VisitanteInterno>>.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result<List<Dto_VisitanteInterno>>> ResponsableBuscarAsync(long idSede, string texto, CancellationToken ct = default)
    {
        try
        {
            var lista = await _exec.EjecutarLecturaAsync(Conn, "ERP_CAF_RESPONSABLE_BUSCAR",
                p => { AddLongReq(p, "HV_ID_Catalogo_Sede", idSede); AddStr(p, "HV_Texto", texto); },
                rd => new Dto_VisitanteInterno
                {
                    ID_Personal = RdLong(rd, "ID_Personal"), Documento = RdStr(rd, "Documento"), Nombre_Completo = RdStr(rd, "Nombre_Completo"),
                    Area = RdStr(rd, "Area"), Cargo = RdStr(rd, "Cargo"), Empresa = RdStr(rd, "Empresa"), Sedes = RdStr(rd, "Sedes"),
                }, ct);
            return Result<List<Dto_VisitanteInterno>>.Ok(lista);
        }
        catch (Exception) { return Result<List<Dto_VisitanteInterno>>.Fail(MensajesError.Inesperado); }
    }

    public Task<ResultSp<long>> VisitanteInternoRegistrarAsync(long idPersonal, long idSede, long usuarioId, CancellationToken ct = default)
        => _exec.EjecutarEscrituraConIdAsync(Conn, "ERP_CAF_VISITANTE_INTERNO_REGISTRAR", "HV_ID_Persona_Externa",
            p => { AddLongReq(p, "HV_ID_Personal", idPersonal); AddLongReq(p, "HV_ID_Catalogo_Sede", idSede); AddLongReq(p, "HV_UsuarioID", usuarioId); }, ct);

    // ── F5c: ingreso fuera de horario ─────────────────────────────────────────
    public async Task<Result<List<Dto_VisitanteInterno>>> FueraHorarioBuscarAsync(string texto, CancellationToken ct = default)
    {
        try
        {
            var lista = await _exec.EjecutarLecturaAsync(Conn, "ERP_CAF_FUERA_HORARIO_BUSCAR",
                p => { AddStr(p, "HV_Texto", texto); },
                rd => new Dto_VisitanteInterno
                {
                    ID_Personal = RdLong(rd, "ID_Personal"), Documento = RdStr(rd, "Documento"), Nombre_Completo = RdStr(rd, "Nombre_Completo"),
                    Area = RdStr(rd, "Area"), Cargo = RdStr(rd, "Cargo"), Empresa = RdStr(rd, "Empresa"), Sedes = RdStr(rd, "Sedes"),
                }, ct);
            return Result<List<Dto_VisitanteInterno>>.Ok(lista);
        }
        catch (Exception) { return Result<List<Dto_VisitanteInterno>>.Fail(MensajesError.Inesperado); }
    }

    public Task<ResultSp<long>> FueraHorarioRegistrarAsync(long idPersonal, long idSede, long usuarioId, CancellationToken ct = default)
        => _exec.EjecutarEscrituraConIdAsync(Conn, "ERP_CAF_FUERA_HORARIO_REGISTRAR", "HV_ID_Persona_Externa",
            p => { AddLongReq(p, "HV_ID_Personal", idPersonal); AddLongReq(p, "HV_ID_Catalogo_Sede", idSede); AddLongReq(p, "HV_UsuarioID", usuarioId); }, ct);

    public async Task<Result<List<Dto_PersonalSedesResumen>>> SedesResumenAsync(CancellationToken ct = default)
    {
        try
        {
            var lista = await _exec.EjecutarLecturaAsync(Conn, "ERP_CAF_PERSONAL_SEDES_RESUMEN", _ => { },
                rd => new Dto_PersonalSedesResumen { ID_Personal = RdLong(rd, "ID_Personal"), Sedes = RdStr(rd, "Sedes") }, ct);
            return Result<List<Dto_PersonalSedesResumen>>.Ok(lista);
        }
        catch (Exception) { return Result<List<Dto_PersonalSedesResumen>>.Fail(MensajesError.Inesperado); }
    }
}
