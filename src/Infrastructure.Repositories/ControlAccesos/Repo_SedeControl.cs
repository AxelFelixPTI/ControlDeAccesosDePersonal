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
}
