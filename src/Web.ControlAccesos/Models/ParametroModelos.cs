namespace Web.ControlAccesos.Models;

/// <summary>D-238: guardar un parámetro del sistema.</summary>
public sealed class ParametroGuardarVM
{
    public string Clave { get; set; } = string.Empty;
    public string? Valor { get; set; }
}

/// <summary>Acción de Vigilancia sobre varias personas de una misma solicitud (verificación o salida en grupo).</summary>
public sealed class GrupoPorteriaVM
{
    public long SolicitudId { get; set; }
    public List<long> PersonasIds { get; set; } = new();
    public string? Motivo { get; set; }
    public List<ItemRespuestaVM> Items { get; set; } = new();
    public string? Observacion { get; set; }
    public DesviacionVM? Desviacion { get; set; }
    /// <summary>Solo en la verificación en grupo: personas de la selección que traen equipos o herramientas.</summary>
    public List<long> ConEquiposIds { get; set; } = new();
    public List<long> ConHerramientasIds { get; set; } = new();
}

/// <summary>F5a: cambiar el modo de control del personal interno de una sede.</summary>
public sealed class SedeModoGuardarVM
{
    public long SedeId { get; set; }
    public string? Modo { get; set; }
}

/// <summary>F5a: sedes adicionales de un trabajador (la principal no se envía).</summary>
public sealed class PersonalSedesVM
{
    public long PersonalId { get; set; }
    public List<long> Sedes { get; set; } = new();
}

/// <summary>F5b: elegir a un trabajador como personal interno visitante (nombre y documento solo se devuelven para pintarlo).</summary>
public sealed class VisitanteInternoVM
{
    public long PersonalId { get; set; }
    public long SedeId { get; set; }
    public string? Nombre { get; set; }
    public string? Doc { get; set; }
}
