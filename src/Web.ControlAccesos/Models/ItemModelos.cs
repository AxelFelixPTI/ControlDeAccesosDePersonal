namespace Web.ControlAccesos.Models;

/// <summary>F5e: datos de un equipo, herramienta o material que trae una persona.</summary>
public sealed class ItemVM
{
    public long PersonaId { get; set; }          // ID_Solicitud_Persona (al declarar)
    public long ItemId { get; set; }             // al actualizar o quitar
    public string? Clase { get; set; }
    public string? Nombre { get; set; }
    public string? GuiaTipo { get; set; }
    public string? GuiaNumero { get; set; }
    public string? Marca { get; set; }
    public string? Modelo { get; set; }
    public string? Serie { get; set; }
    public int Cantidad { get; set; } = 1;
    public string? Observacion { get; set; }
    public string? Propietario { get; set; }
    public long InventarioId { get; set; }
}

public sealed class ItemMovimientoVM
{
    public long PersonaId { get; set; }
    public long ItemId { get; set; }             // 0 = todos los que correspondan
    public bool Presentado { get; set; }
    public string? Momento { get; set; }
    public string? Firma { get; set; }
}

/// <summary>Datos de la vista imprimible de los formatos G-FSCA-009 y G-FSCA-010.</summary>
public sealed class FormatoVM
{
    public string Clase { get; set; } = "EQUIPO";
    public DateTime? Fecha { get; set; }
    public bool PorSolicitud { get; set; }
    public List<Application.DTOs.ControlAccesos.Dto_ItemFormato> Filas { get; set; } = new();
}
