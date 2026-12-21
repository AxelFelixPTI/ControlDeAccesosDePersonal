namespace Application.DTOs.ControlAccesos;

/// <summary>
/// Verificar datos o registrar la salida de varias personas de una misma solicitud con UN solo checklist.
/// Las respuestas son la unión de los ítems de la selección; cada persona guarda solo los que le aplican.
/// (Mudanza: antes Dto_Proveedor_Grupo; aplica a cualquier tipo de acceso.)
/// </summary>
public sealed class Dto_Porteria_Grupo
{
    public long ID_Solicitud { get; set; }
    public List<long> IDs_Persona { get; set; } = new();
    public List<Dto_Porteria_Respuesta> Items { get; set; } = new();
    public string? Observacion { get; set; }
    /// <summary>Solo si algún ítem no cumple.</summary>
    public Dto_Porteria_Desviacion_Entrada? Desviacion { get; set; }
    /// <summary>Solo en la salida: motivo de una salida anticipada (se evaluará en la reorientación).</summary>
    /// <summary>Solo en la verificación: personas de la selección que traen equipos / herramientas (cada una necesita su respaldo).</summary>
    public List<long> IDs_Con_Equipos { get; set; } = new();
    public List<long> IDs_Con_Herramientas { get; set; } = new();
    /// <summary>Solo en la salida: salida definitiva de todas las personas de la selección.</summary>
    public bool Definitiva { get; set; }
}
