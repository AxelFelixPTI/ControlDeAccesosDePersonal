// F5e (D-033): equipos (G-FSCA-009) y herramientas o materiales (G-FSCA-010) que trae cada persona.
namespace Application.DTOs.ControlAccesos;

public sealed class Dto_ItemPersona
{
    public long ID_Persona_Item { get; set; }
    public long ID_Solicitud_Persona { get; set; }
    public string Persona { get; set; } = string.Empty;
    /// <summary>EQUIPO o HERRAMIENTA.</summary>
    public string Clase { get; set; } = string.Empty;
    public string Nombre { get; set; } = string.Empty;
    public string Marca { get; set; } = string.Empty;
    public string Modelo { get; set; } = string.Empty;
    /// <summary>Marca y modelo unidos (es lo que se muestra y se imprime).</summary>
    public string Marca_Modelo { get; set; } = string.Empty;
    public string Serie { get; set; } = string.Empty;
    public int Cantidad { get; set; }
    public string Observacion { get; set; } = string.Empty;
    /// <summary>GRUPO, PERSONAL, EMPRESA o vacío.</summary>
    public string Propietario { get; set; } = string.Empty;
    /// <summary>SOLICITUD o PORTERIA.</summary>
    public string Origen_Declaracion { get; set; } = string.Empty;
    /// <summary>PENDIENTE o CONFORME.</summary>
    public string Estado_Ingreso { get; set; } = string.Empty;
    /// <summary>PENDIENTE, PRESENTADO o NO_PRESENTADO.</summary>
    public string Estado_Salida { get; set; } = string.Empty;
    public bool Puede_Editar { get; set; }
}

public sealed class Dto_EquipoSugerido
{
    /// <summary>CONOCIDO (catálogo propio) o INVENTARIO (inventario del Grupo).</summary>
    public string Fuente { get; set; } = string.Empty;
    public long ID_Equipo_Conocido { get; set; }
    public long ID_Inventario { get; set; }
    public string Nombre { get; set; } = string.Empty;
    public string Marca { get; set; } = string.Empty;
    public string Modelo { get; set; } = string.Empty;
    /// <summary>Marca y modelo unidos (es lo que se muestra y se imprime).</summary>
    public string Marca_Modelo { get; set; } = string.Empty;
    public string Serie { get; set; } = string.Empty;
    public string Codigo_Activo { get; set; } = string.Empty;
    public int Veces_Usado { get; set; }
}

/// <summary>Datos de un ítem a declarar. Las reglas viven en el procedimiento (D-40).</summary>
public sealed class Dto_ItemDeclarar
{
    public string Clase { get; set; } = string.Empty;
    public string? Nombre { get; set; }
    public string? Marca { get; set; }
    public string? Modelo { get; set; }
    public string? Serie { get; set; }
    public int Cantidad { get; set; } = 1;
    public string? Observacion { get; set; }
    public string? Propietario { get; set; }
    /// <summary>Identificador del equipo en el inventario del Grupo (0 = no viene del inventario).</summary>
    public long ID_Inventario { get; set; }
}

public sealed class Dto_ItemPermisos
{
    /// <summary>VIGILANCIA, SOLICITANTE, EDITOR, LECTURA o NINGUNO.</summary>
    public string Rol { get; set; } = string.Empty;
    public bool Puede_Editar { get; set; }
    public string Motivo { get; set; } = string.Empty;
    public bool Firma_Requerida { get; set; } = true;
}

public sealed class Dto_ItemFirma
{
    public string Momento { get; set; } = string.Empty;
    public DateTime Fecha_Firma { get; set; }
    /// <summary>PNG en base64 («data:image/png;base64,…»).</summary>
    public string Firma { get; set; } = string.Empty;
}

/// <summary>Equipo o herramienta de la última visita anterior de la misma persona (para repetirlo en la visita nueva).</summary>
public sealed class Dto_ItemUltimo
{
    public string Clase { get; set; } = string.Empty;
    public string Nombre { get; set; } = string.Empty;
    public string Marca { get; set; } = string.Empty;
    public string Modelo { get; set; } = string.Empty;
    /// <summary>Marca y modelo unidos (es lo que se muestra y se imprime).</summary>
    public string Marca_Modelo { get; set; } = string.Empty;
    public string Serie { get; set; } = string.Empty;
    public int Cantidad { get; set; }
    public string Observacion { get; set; } = string.Empty;
    public string Propietario { get; set; } = string.Empty;
    public DateTime Fecha_Visita { get; set; }
}

/// <summary>Guía que respalda las herramientas y materiales de una persona: REMISION (con número) o MANUAL (puede ir sin número).</summary>
public sealed class Dto_ItemGuia
{
    public string Guia_Tipo { get; set; } = string.Empty;
    public string Guia_Numero { get; set; } = string.Empty;
    public bool Puede_Editar { get; set; }
}

/// <summary>Cuántos equipos y herramientas tiene una solicitud (decide qué botones de formato se ofrecen).</summary>
public sealed class Dto_ItemResumen
{
    public long ID_Solicitud { get; set; }
    public long Equipos { get; set; }
    public long Herramientas { get; set; }
}

/// <summary>Una fila para imprimir los formatos G-FSCA-009 (equipos) y G-FSCA-010 (herramientas y materiales).</summary>
public sealed class Dto_ItemFormato
{
    public long ID_Persona_Item { get; set; }
    public long ID_Solicitud { get; set; }
    public string Codigo_Solicitud { get; set; } = string.Empty;
    public string Persona { get; set; } = string.Empty;
    public string Documento { get; set; } = string.Empty;
    public string Empresa { get; set; } = string.Empty;
    public string Motivo { get; set; } = string.Empty;
    public string Nombre { get; set; } = string.Empty;
    public string Marca_Modelo { get; set; } = string.Empty;
    public string Serie { get; set; } = string.Empty;
    public int Cantidad { get; set; }
    public string Observacion { get; set; } = string.Empty;
    public string Propietario { get; set; } = string.Empty;
    public DateTime? Fecha_Ingreso { get; set; }
    public DateTime? Fecha_Salida { get; set; }
    public string Estado_Salida { get; set; } = string.Empty;
    public string Firma_Ingreso { get; set; } = string.Empty;
    public string Firma_Salida { get; set; } = string.Empty;
    public string Guia_Tipo { get; set; } = string.Empty;
    public string Guia_Numero { get; set; } = string.Empty;
}
