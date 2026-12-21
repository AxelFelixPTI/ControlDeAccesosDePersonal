// Verificación y salida de varias personas con un solo checklist. Los nombres de las rutinas
// (ERP_CAF_PROVEEDOR_*_GRUPO) se renombrarán al regenerar la línea base de la base de datos.
// El orden de los parámetros de bind es el de las rutinas (los INOUT no se enlazan).

using Application.DTOs.ControlAccesos;
using Infrastructure.Contracts.ControlAccesos;
using Infrastructure.Persistence;
using Shared.Results;

namespace Infrastructure.Repositories.ControlAccesos;

public sealed class Repo_Porteria_Grupo : RepoHelpers, IRepo_Porteria_Grupo
{
    private readonly EjecutorSp _exec;
    private const string Conn = ConexionesCaf.Modulo;

    public Repo_Porteria_Grupo(EjecutorSp exec) => _exec = exec;

    public Task<ResultSp> VerificarGrupoAsync(Dto_Porteria_Grupo dto, long usuarioId, CancellationToken ct = default)
        => GrupoAsync("ERP_CAF_PORTERIA_VERIFICAR_GRUPO", dto, usuarioId, ct);

    public async Task<ResultSp> SalidaGrupoAsync(Dto_Porteria_Grupo dto, long usuarioId, CancellationToken ct = default)
    {
        var r = await GrupoAsync("ERP_CAF_PORTERIA_SALIDA_GRUPO", dto, usuarioId, ct).ConfigureAwait(false);
        if (r.Ok && dto.Definitiva)
        {   // salida ya registrada; la marca definitiva se aplica persona por persona
            foreach (var id in dto.IDs_Persona)
                await _exec.EjecutarEscrituraAsync(Conn, "ERP_CAF_PORTERIA_SALIDA_DEFINITIVA",
                    p => { AddLongReq(p, "HV_ID_Solicitud_Persona", id); AddLongReq(p, "HV_UsuarioID", usuarioId); }, ct: ct).ConfigureAwait(false);
        }
        return r;
    }

    private Task<ResultSp> GrupoAsync(string procedimiento, Dto_Porteria_Grupo dto, long usuarioId, CancellationToken ct)
        => _exec.EjecutarEscrituraAsync(
            clave: Conn,
            procedimiento: procedimiento,
            bind: p =>
            {
                AddLongReq(p, "HV_ID_Solicitud", dto.ID_Solicitud);
                AddStrReq(p, "HV_IDs_Persona", string.Join(",", dto.IDs_Persona));
                AddStr(p, "HV_Items", string.Join(",", dto.Items.Select(i => i.ID_Catalogo_Item_Checklist + ":" + (i.Cumple ? "Y" : "N"))));
                AddStr(p, "HV_Observacion", dto.Observacion);
                AddStr(p, "HV_Desv_Descripcion", dto.Desviacion?.Descripcion);
                AddLong(p, "HV_ID_Coordinador", dto.Desviacion?.ID_Coordinador);
                AddLong(p, "HV_ID_Tratamiento", dto.Desviacion?.ID_Tratamiento);
                AddStr(p, "HV_Tratamiento_Detalle", dto.Desviacion?.Tratamiento_Detalle);
                AddStr(p, "HV_Resultado_Elegido", dto.Desviacion?.Resultado_Elegido);
                if (procedimiento == "ERP_CAF_PORTERIA_VERIFICAR_GRUPO")
                {   // verificación en grupo: quién trae equipos / herramientas (subconjunto de la selección)
                    AddStr(p, "HV_IDs_Con_Equipos", dto.IDs_Con_Equipos.Count == 0 ? null : string.Join(",", dto.IDs_Con_Equipos));
                    AddStr(p, "HV_IDs_Con_Herramientas", dto.IDs_Con_Herramientas.Count == 0 ? null : string.Join(",", dto.IDs_Con_Herramientas));
                }
                AddLongReq(p, "HV_UsuarioID", usuarioId);
            },
            ct: ct);
}
