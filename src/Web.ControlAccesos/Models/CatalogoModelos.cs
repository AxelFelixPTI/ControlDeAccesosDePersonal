namespace Web.ControlAccesos.Models;

/// <summary>Lo que envía el formulario de catálogos. Los datos que no cambian (código, orden) los resuelve el servidor.</summary>
public sealed class CatalogoGuardarVM
{
    public string Tipo { get; set; } = string.Empty;          // zona | motivo | tratamiento | incidencia
    public long Id { get; set; }                               // 0 = nuevo
    public string Descripcion { get; set; } = string.Empty;
    public bool Activo { get; set; } = true;
    public string? Sede { get; set; }                          // código de sede (solo zonas); vacío = VES
    public string? TipoZona { get; set; }                      // ADMINISTRATIVA | OPERATIVA
    public bool ExigeSctr { get; set; }
    public bool ExigeEpp { get; set; }
    public string? ResultadoIngreso { get; set; }
    public string? ResultadoSalida { get; set; }
}

/// <summary>Fila ya simplificada para la pantalla (nombres claros en JSON).</summary>
public sealed class CatalogoFila
{
    public long Id { get; set; }
    public string Codigo { get; set; } = string.Empty;
    public string Descripcion { get; set; } = string.Empty;
    public bool Activo { get; set; }
    public bool EsOtro { get; set; }
    public string? TipoZona { get; set; }
    public bool ExigeSctr { get; set; }
    public bool ExigeEpp { get; set; }
    public string? ResultadoIngreso { get; set; }
    public string? ResultadoSalida { get; set; }
}

public sealed class PersonalGuardarVM
{
    public long Id { get; set; }                     // 0 = nuevo
    private string _apellidoPaterno = string.Empty;
    public string ApellidoPaterno { get => _apellidoPaterno; set => _apellidoPaterno = Mayus.De(value) ?? string.Empty; }
    private string? _apellidoMaterno;
    public string? ApellidoMaterno { get => _apellidoMaterno; set => _apellidoMaterno = Mayus.De(value); }
    private string _nombres = string.Empty;
    public string Nombres { get => _nombres; set => _nombres = Mayus.De(value) ?? string.Empty; }
    public long TipoDocId { get; set; }
    public string Doc { get; set; } = string.Empty;
    public string? Anexo { get; set; }
    public long AreaId { get; set; }
    public long? CargoId { get; set; }
    public long EmpresaId { get; set; }
    /// <summary>Sede principal del trabajador (F5a). 0 = sin indicar: se usa VES.</summary>
    public long SedePrincipalId { get; set; }
    public string? Correo { get; set; }
    public bool Activo { get; set; } = true;
}

public sealed class UsuarioGuardarVM
{
    public long Id { get; set; }                     // 0 = nuevo
    public long? PersonalId { get; set; }            // personal vinculado (nulo = externo)
    private string? _apellidoPaterno;
    public string? ApellidoPaterno { get => _apellidoPaterno; set => _apellidoPaterno = Mayus.De(value); }
    private string? _apellidoMaterno;
    public string? ApellidoMaterno { get => _apellidoMaterno; set => _apellidoMaterno = Mayus.De(value); }
    private string? _nombres;
    public string? Nombres { get => _nombres; set => _nombres = Mayus.De(value); }
    public long TipoDocId { get; set; }
    public string? Doc { get; set; }
    public string? Correo { get; set; }
    private string? _empresaExterna;
    public string? EmpresaExterna { get => _empresaExterna; set => _empresaExterna = Mayus.De(value); }
    public List<long> Roles { get; set; } = new();   // ids de licencia ROL_CAF_* concedidas sueltas
    public bool Activo { get; set; } = true;
}

/// <summary>D-305: crear o modificar un rol (Id = 0 crea) con sus licencias finas.</summary>
public sealed class RolGuardarVM
{
    public long Id { get; set; }
    public string? Nombre { get; set; }
    public string? Detalle { get; set; }
    public List<long> Licencias { get; set; } = new();
}

public sealed class IdVM
{
    public long Id { get; set; }
}

/// <summary>Datos de la solicitud que envía el asistente (crear) o el formulario «Editar datos». Fecha y hora vienen separadas.</summary>
public sealed class SolicitudGuardarVM
{
    public string? Fecha { get; set; }                 // yyyy-MM-dd
    public string? Hora { get; set; }                  // HH:mm
    private string? _empresa;
    public string? Empresa { get => _empresa; set => _empresa = Mayus.De(value); }
    public long ResponsableId { get; set; }
    /// <summary>F5b: responsable escrito a mano (personal aún no registrado); excluye a ResponsableId.</summary>
    public string? ResponsableManual { get; set; }
    public long? MotivoId { get; set; }
    public string? MotivoDetalle { get; set; }
    public string? Observaciones { get; set; }
    public List<long> ZonasIds { get; set; } = new();
    public List<long> PersonasIds { get; set; } = new();   // solo al crear
    public string? Copias { get; set; }
    public long? OrigenId { get; set; }                    // solo al crear («Reutilizar»)
    public long SedeId { get; set; }                       // solo al crear (Entrega H)
    public long TipoId { get; set; }                       // solo al crear (Entrega H)
    public bool Cochera { get; set; }
    private string? _placa;
    public string? Placa { get => _placa; set => _placa = Mayus.De(value); }
    private string? _areaDetalle;
    public string? AreaDetalle { get => _areaDetalle; set => _areaDetalle = Mayus.De(value); }
    private string? _contactoNombre;
    public string? ContactoNombre { get => _contactoNombre; set => _contactoNombre = Mayus.De(value); }
    public string? ContactoTelefonos { get; set; }
    public string? ContactoCorreos { get; set; }
    public List<SubtipoPersonaVM> Subtipos { get; set; } = new();         // D-234: rol de cada persona, solo al crear
    public List<string>? Dias { get; set; }                // contratista por franja (D-227): «AAAA-MM-DD», solo al crear
    public string? HoraDesde { get; set; }                 // contratista: horario opcional «HH:mm»
    public string? HoraHasta { get; set; }
}


public sealed class PersonaExternaVM
{
    public long Id { get; set; }                       // 0 = nueva; >0 = corregir datos de una ya registrada
    public long TipoDocId { get; set; }
    public string Doc { get; set; } = string.Empty;
    private string _apellidoPaterno = string.Empty;
    public string ApellidoPaterno { get => _apellidoPaterno; set => _apellidoPaterno = Mayus.De(value) ?? string.Empty; }
    private string? _apellidoMaterno;
    public string? ApellidoMaterno { get => _apellidoMaterno; set => _apellidoMaterno = Mayus.De(value); }
    private string _nombres = string.Empty;
    public string Nombres { get => _nombres; set => _nombres = Mayus.De(value) ?? string.Empty; }
}

/// <summary>Rol (subtipo) elegido para una persona externa de la solicitud (D-234).</summary>
public sealed class SubtipoPersonaVM
{
    public long PersonaId { get; set; }
    public long SubtipoId { get; set; }
}

public sealed class SolicitudPersonaVM
{
    public long? SubtipoId { get; set; }               // D-234: rol de la persona que se agrega
    public long SolicitudId { get; set; }
    public long SolicitudPersonaId { get; set; }
    public long PersonaId { get; set; }
}

public sealed class SolicitudCancelarVM
{
    public long SolicitudId { get; set; }
    public string? Motivo { get; set; }
}

/// <summary>Formulario de un ítem del checklist de portería (pantalla «Checklist de portería»).</summary>
public sealed class ChecklistItemGuardarVM
{
    public long Id { get; set; }                               // 0 = nuevo
    public string Descripcion { get; set; } = string.Empty;
    public string? Ayuda { get; set; }
    public string Etapa { get; set; } = "INGRESO";             // INGRESO | SALIDA
    public string Condicion { get; set; } = "SIEMPRE";
    public bool EsCritico { get; set; }
    public int? Orden { get; set; }                            // nulo = al final de su etapa
    public bool Activo { get; set; } = true;
    public List<TipoAsignadoVM> Tipos { get; set; } = new();   // tipos de ingreso a los que se ofrece (con subtipo opcional)
}

/// <summary>Un tipo de ingreso al que se asigna un ítem; Subtipo nulo = a todas las personas del tipo.</summary>
public sealed class TipoAsignadoVM
{
    public long Tipo { get; set; }
    public long? Subtipo { get; set; }
}

/// <summary>Formulario de un tipo de ingreso (pantalla «Tipos de ingreso»).</summary>
public sealed class TipoIngresoGuardarVM
{
    public long Id { get; set; }                               // 0 = nuevo
    public string Descripcion { get; set; } = string.Empty;
    public bool RequiereAprobacion { get; set; } = true;
    public bool Disponible { get; set; }
    public int? Orden { get; set; }                            // nulo = al final
    public bool Activo { get; set; } = true;
}

/// <summary>Alta o edición de un subtipo (rol de persona) de un tipo de ingreso (D-234). Id = 0 crea; el código se genera del nombre.</summary>
public sealed class SubtipoGuardarVM
{
    public long Id { get; set; }
    public long TipoId { get; set; }                   // solo al crear
    public string? Descripcion { get; set; }
    public int? Orden { get; set; }
    public long? CopiarDeId { get; set; }              // solo al crear: subtipo del que se copia el checklist
}

public sealed class SubtipoEstadoVM
{
    public long Id { get; set; }
    public bool Activo { get; set; }
}
