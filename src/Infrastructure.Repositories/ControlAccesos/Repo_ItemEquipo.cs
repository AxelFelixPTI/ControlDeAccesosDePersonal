// F5e (D-033). Rutinas: ERP_CAF_EQUIPO_BUSCAR / _PREVIO, ERP_CAF_ITEM_LISTAR, _DECLARAR, _ACTUALIZAR, _QUITAR, _CONFORMIDAD, _COTEJAR, _FIRMAR.
using Application.DTOs.ControlAccesos;
using Infrastructure.Contracts.ControlAccesos;
using Infrastructure.Persistence;
using Shared.Results;

namespace Infrastructure.Repositories.ControlAccesos;

public sealed class Repo_ItemEquipo : RepoHelpers, IRepo_ItemEquipo
{
    private readonly EjecutorSp _exec;
    private const string Conn = ConexionesCaf.Modulo;

    public Repo_ItemEquipo(EjecutorSp exec) => _exec = exec;

    private static Dto_EquipoSugerido LeerSugerido(System.Data.Common.DbDataReader rd) => new()
    {
        Fuente = RdStr(rd, "Fuente"), ID_Equipo_Conocido = RdLong(rd, "ID_Equipo_Conocido"), ID_Inventario = RdLong(rd, "ID_Inventario"),
        Nombre = RdStr(rd, "Nombre"), Marca = RdStr(rd, "Marca"), Modelo = RdStr(rd, "Modelo"), Marca_Modelo = RdStr(rd, "Marca_Modelo"), Serie = RdStr(rd, "Serie"),
        Codigo_Activo = RdStr(rd, "Codigo_Activo"), Veces_Usado = RdInt(rd, "Veces_Usado"),
    };

    public async Task<Result<List<Dto_EquipoSugerido>>> BuscarAsync(string? texto, string clase, long solicitudPersonaId, long usuarioId, CancellationToken ct = default)
    {
        try
        {
            var l = await _exec.EjecutarLecturaAsync(Conn, "ERP_CAF_EQUIPO_BUSCAR",
                p => { AddStr(p, "HV_Texto", texto); AddStrReq(p, "HV_Clase", clase); AddLongReq(p, "HV_ID_Solicitud_Persona", solicitudPersonaId); AddLongReq(p, "HV_UsuarioID", usuarioId); },
                LeerSugerido, ct).ConfigureAwait(false);
            return Result<List<Dto_EquipoSugerido>>.Ok(l);
        }
        catch (Exception) { return Result<List<Dto_EquipoSugerido>>.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result<List<Dto_EquipoSugerido>>> BuscarPrevioAsync(string? texto, string clase, long tipoAccesoId, long sedeId, long usuarioId, CancellationToken ct = default)
    {
        try
        {
            var l = await _exec.EjecutarLecturaAsync(Conn, "ERP_CAF_EQUIPO_BUSCAR_PREVIO",
                p => { AddStr(p, "HV_Texto", texto); AddStrReq(p, "HV_Clase", clase); AddLongReq(p, "HV_ID_Catalogo_Tipo_Acceso", tipoAccesoId); AddLongReq(p, "HV_ID_Catalogo_Sede", sedeId); AddLongReq(p, "HV_UsuarioID", usuarioId); },
                LeerSugerido, ct).ConfigureAwait(false);
            return Result<List<Dto_EquipoSugerido>>.Ok(l);
        }
        catch (Exception) { return Result<List<Dto_EquipoSugerido>>.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result<List<Dto_ItemPersona>>> ListarAsync(long solicitudId, long solicitudPersonaId, long usuarioId, CancellationToken ct = default)
    {
        try
        {
            var l = await _exec.EjecutarLecturaAsync(Conn, "ERP_CAF_ITEM_LISTAR",
                p => { AddLongReq(p, "HV_ID_Solicitud", solicitudId); AddLongReq(p, "HV_ID_Solicitud_Persona", solicitudPersonaId); AddLongReq(p, "HV_UsuarioID", usuarioId); },
                rd => new Dto_ItemPersona
                {
                    ID_Persona_Item = RdLong(rd, "ID_Persona_Item"), ID_Solicitud_Persona = RdLong(rd, "ID_Solicitud_Persona"), Persona = RdStr(rd, "Persona"),
                    Clase = RdStr(rd, "Clase"), Nombre = RdStr(rd, "Nombre"), Marca = RdStr(rd, "Marca"), Modelo = RdStr(rd, "Modelo"), Marca_Modelo = RdStr(rd, "Marca_Modelo"), Serie = RdStr(rd, "Serie"),
                    Cantidad = RdInt(rd, "Cantidad"), Observacion = RdStr(rd, "Observacion"), Propietario = RdStr(rd, "Propietario"),
                    Origen_Declaracion = RdStr(rd, "Origen_Declaracion"), Estado_Ingreso = RdStr(rd, "Estado_Ingreso"), Estado_Salida = RdStr(rd, "Estado_Salida"),
                    Puede_Editar = RdBool(rd, "Puede_Editar"),
                }, ct).ConfigureAwait(false);
            return Result<List<Dto_ItemPersona>>.Ok(l);
        }
        catch (Exception) { return Result<List<Dto_ItemPersona>>.Fail(MensajesError.Inesperado); }
    }

    public Task<ResultSp<long>> DeclararAsync(long solicitudPersonaId, Dto_ItemDeclarar d, long usuarioId, CancellationToken ct = default)
        => _exec.EjecutarEscrituraConIdAsync(Conn, "ERP_CAF_ITEM_DECLARAR", "HV_ID_Persona_Item_Result",
            p =>
            {
                AddLongReq(p, "HV_ID_Solicitud_Persona", solicitudPersonaId); AddStr(p, "HV_Clase", d.Clase); AddStr(p, "HV_Nombre", d.Nombre);
                AddStr(p, "HV_Marca", d.Marca); AddStr(p, "HV_Modelo", d.Modelo); AddStr(p, "HV_Serie", d.Serie); AddInt(p, "HV_Cantidad", d.Cantidad);
                AddStr(p, "HV_Observacion", d.Observacion); AddStr(p, "HV_Propietario", d.Propietario); AddLong(p, "HV_ID_Inventario", d.ID_Inventario);
                AddLongReq(p, "HV_UsuarioID", usuarioId);
            }, ct);

    public Task<ResultSp> ActualizarAsync(long itemId, Dto_ItemDeclarar d, long usuarioId, CancellationToken ct = default)
        => _exec.EjecutarEscrituraAsync(Conn, "ERP_CAF_ITEM_ACTUALIZAR",
            p =>
            {
                AddLongReq(p, "HV_ID_Persona_Item", itemId); AddStr(p, "HV_Nombre", d.Nombre); AddStr(p, "HV_Marca", d.Marca); AddStr(p, "HV_Modelo", d.Modelo);
                AddStr(p, "HV_Serie", d.Serie); AddInt(p, "HV_Cantidad", d.Cantidad); AddStr(p, "HV_Observacion", d.Observacion);
                AddStr(p, "HV_Propietario", d.Propietario); AddLongReq(p, "HV_UsuarioID", usuarioId);
            }, ct);

    public Task<ResultSp> QuitarAsync(long itemId, long usuarioId, CancellationToken ct = default)
        => _exec.EjecutarEscrituraAsync(Conn, "ERP_CAF_ITEM_QUITAR", p => { AddLongReq(p, "HV_ID_Persona_Item", itemId); AddLongReq(p, "HV_UsuarioID", usuarioId); }, ct);

    public Task<ResultSp> ConformidadAsync(long solicitudPersonaId, long itemId, long usuarioId, CancellationToken ct = default)
        => _exec.EjecutarEscrituraAsync(Conn, "ERP_CAF_ITEM_CONFORMIDAD",
            p => { AddLongReq(p, "HV_ID_Solicitud_Persona", solicitudPersonaId); AddLongReq(p, "HV_ID_Persona_Item", itemId); AddLongReq(p, "HV_UsuarioID", usuarioId); }, ct);

    public Task<ResultSp> CotejarAsync(long solicitudPersonaId, long itemId, bool presentado, long usuarioId, CancellationToken ct = default)
        => _exec.EjecutarEscrituraAsync(Conn, "ERP_CAF_ITEM_COTEJAR",
            p => { AddLongReq(p, "HV_ID_Solicitud_Persona", solicitudPersonaId); AddLongReq(p, "HV_ID_Persona_Item", itemId); AddChar1(p, "HV_Presentado", presentado ? "Y" : "N"); AddLongReq(p, "HV_UsuarioID", usuarioId); }, ct);

    public Task<ResultSp> FirmarAsync(long solicitudPersonaId, string momento, string? firma, long usuarioId, CancellationToken ct = default)
        => _exec.EjecutarEscrituraAsync(Conn, "ERP_CAF_ITEM_FIRMAR",
            p => { AddLongReq(p, "HV_ID_Solicitud_Persona", solicitudPersonaId); AddStr(p, "HV_Momento", momento); AddStr(p, "HV_Firma", firma); AddLongReq(p, "HV_UsuarioID", usuarioId); }, ct);

    public async Task<Result<Dto_ItemPermisos>> PermisosAsync(long solicitudPersonaId, long usuarioId, CancellationToken ct = default)
    {
        try
        {
            var l = await _exec.EjecutarLecturaAsync(Conn, "ERP_CAF_ITEM_PERMISOS",
                p => { AddLongReq(p, "HV_ID_Solicitud_Persona", solicitudPersonaId); AddLongReq(p, "HV_UsuarioID", usuarioId); },
                rd => new Dto_ItemPermisos { Rol = RdStr(rd, "Rol"), Puede_Editar = RdBool(rd, "Puede_Editar"), Motivo = RdStr(rd, "Motivo"), Firma_Requerida = RdBool(rd, "Firma_Requerida") }, ct).ConfigureAwait(false);
            return Result<Dto_ItemPermisos>.Ok(l.FirstOrDefault() ?? new Dto_ItemPermisos { Rol = "NINGUNO", Motivo = "Sin acceso." });
        }
        catch (Exception) { return Result<Dto_ItemPermisos>.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result<List<Dto_ItemFirma>>> FirmasAsync(long solicitudPersonaId, long usuarioId, CancellationToken ct = default)
    {
        try
        {
            var l = await _exec.EjecutarLecturaAsync(Conn, "ERP_CAF_ITEM_FIRMAS",
                p => { AddLongReq(p, "HV_ID_Solicitud_Persona", solicitudPersonaId); AddLongReq(p, "HV_UsuarioID", usuarioId); },
                rd => new Dto_ItemFirma { Momento = RdStr(rd, "Momento"), Fecha_Firma = RdDt(rd, "Fecha_Firma"), Firma = RdStr(rd, "Firma") }, ct).ConfigureAwait(false);
            return Result<List<Dto_ItemFirma>>.Ok(l);
        }
        catch (Exception) { return Result<List<Dto_ItemFirma>>.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result<List<Dto_ItemUltimo>>> UltimosAsync(long solicitudPersonaId, long usuarioId, CancellationToken ct = default)
    {
        try
        {
            var l = await _exec.EjecutarLecturaAsync(Conn, "ERP_CAF_ITEM_ULTIMOS",
                p => { AddLongReq(p, "HV_ID_Solicitud_Persona", solicitudPersonaId); AddLongReq(p, "HV_UsuarioID", usuarioId); },
                rd => new Dto_ItemUltimo
                {
                    Clase = RdStr(rd, "Clase"), Nombre = RdStr(rd, "Nombre"), Marca = RdStr(rd, "Marca"), Modelo = RdStr(rd, "Modelo"), Marca_Modelo = RdStr(rd, "Marca_Modelo"), Serie = RdStr(rd, "Serie"),
                    Cantidad = RdInt(rd, "Cantidad"), Observacion = RdStr(rd, "Observacion"), Propietario = RdStr(rd, "Propietario"), Fecha_Visita = RdDt(rd, "Fecha_Visita"),
                }, ct).ConfigureAwait(false);
            return Result<List<Dto_ItemUltimo>>.Ok(l);
        }
        catch (Exception) { return Result<List<Dto_ItemUltimo>>.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result<List<string>>> SugerirAsync(string campo, string clase, string? marca, string? texto, CancellationToken ct = default)
    {
        try
        {
            var l = await _exec.EjecutarLecturaAsync(Conn, "ERP_CAF_ITEM_SUGERIR",
                p => { AddStrReq(p, "HV_Campo", campo); AddStrReq(p, "HV_Clase", clase); AddStr(p, "HV_Marca", marca); AddStr(p, "HV_Texto", texto); },
                rd => RdStr(rd, "Valor"), ct).ConfigureAwait(false);
            return Result<List<string>>.Ok(l);
        }
        catch (Exception) { return Result<List<string>>.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result<Dto_ItemGuia?>> GuiaObtenerAsync(long solicitudPersonaId, long usuarioId, CancellationToken ct = default)
    {
        try
        {
            var l = await _exec.EjecutarLecturaAsync(Conn, "ERP_CAF_ITEM_GUIA_OBTENER",
                p => { AddLongReq(p, "HV_ID_Solicitud_Persona", solicitudPersonaId); AddLongReq(p, "HV_UsuarioID", usuarioId); },
                rd => new Dto_ItemGuia { Guia_Tipo = RdStr(rd, "Guia_Tipo"), Guia_Numero = RdStr(rd, "Guia_Numero"), Puede_Editar = RdStr(rd, "Puede_Editar") == "Y" }, ct).ConfigureAwait(false);
            return Result<Dto_ItemGuia?>.Ok(l.Count > 0 ? l[0] : null);
        }
        catch (Exception) { return Result<Dto_ItemGuia?>.Fail(MensajesError.Inesperado); }
    }

    public Task<ResultSp> GuiaGuardarAsync(long solicitudPersonaId, string? tipo, string? numero, long usuarioId, CancellationToken ct = default)
        => _exec.EjecutarEscrituraAsync(Conn, "ERP_CAF_ITEM_GUIA_GUARDAR",
            p => { AddLongReq(p, "HV_ID_Solicitud_Persona", solicitudPersonaId); AddStr(p, "HV_Tipo", tipo); AddStr(p, "HV_Numero", numero); AddLongReq(p, "HV_UsuarioID", usuarioId); }, ct);

    public async Task<Result<List<Dto_ItemFormato>>> FormatoAsync(string clase, long solicitudId, DateTime? fecha, long usuarioId, CancellationToken ct = default)
    {
        try
        {
            var l = await _exec.EjecutarLecturaAsync(Conn, "ERP_CAF_ITEM_FORMATO",
                p => { AddStrReq(p, "HV_Clase", clase); AddLongReq(p, "HV_ID_Solicitud", solicitudId); AddDate(p, "HV_Fecha", fecha); AddLongReq(p, "HV_UsuarioID", usuarioId); },
                rd => new Dto_ItemFormato
                {
                    ID_Persona_Item = RdLong(rd, "ID_Persona_Item"), ID_Solicitud = RdLong(rd, "ID_Solicitud"), Codigo_Solicitud = RdStr(rd, "Codigo_Solicitud"),
                    Persona = RdStr(rd, "Persona"), Documento = RdStr(rd, "Documento"), Empresa = RdStr(rd, "Empresa"), Motivo = RdStr(rd, "Motivo"),
                    Nombre = RdStr(rd, "Nombre"), Marca_Modelo = RdStr(rd, "Marca_Modelo"), Serie = RdStr(rd, "Serie"), Cantidad = RdInt(rd, "Cantidad"),
                    Observacion = RdStr(rd, "Observacion"), Propietario = RdStr(rd, "Propietario"), Fecha_Ingreso = RdDtN(rd, "Fecha_Ingreso"), Fecha_Salida = RdDtN(rd, "Fecha_Salida"),
                    Estado_Salida = RdStr(rd, "Estado_Salida"), Firma_Ingreso = RdStr(rd, "Firma_Ingreso"), Firma_Salida = RdStr(rd, "Firma_Salida"),
                    Guia_Tipo = RdStr(rd, "Guia_Tipo"), Guia_Numero = RdStr(rd, "Guia_Numero"),
                }, ct).ConfigureAwait(false);
            return Result<List<Dto_ItemFormato>>.Ok(l);
        }
        catch (Exception) { return Result<List<Dto_ItemFormato>>.Fail(MensajesError.Inesperado); }
    }

    public async Task<Result<List<Dto_ItemResumen>>> ResumenAsync(string ids, long usuarioId, CancellationToken ct = default)
    {
        try
        {
            var l = await _exec.EjecutarLecturaAsync(Conn, "ERP_CAF_ITEM_RESUMEN",
                p => { AddStrReq(p, "HV_IDs", ids); AddLongReq(p, "HV_UsuarioID", usuarioId); },
                rd => new Dto_ItemResumen { ID_Solicitud = RdLong(rd, "ID_Solicitud"), Equipos = RdLong(rd, "Equipos"), Herramientas = RdLong(rd, "Herramientas") }, ct).ConfigureAwait(false);
            return Result<List<Dto_ItemResumen>>.Ok(l);
        }
        catch (Exception) { return Result<List<Dto_ItemResumen>>.Fail(MensajesError.Inesperado); }
    }
}
