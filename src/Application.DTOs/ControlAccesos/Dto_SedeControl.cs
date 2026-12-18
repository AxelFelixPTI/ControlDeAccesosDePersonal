// F5a: modo de control del personal interno por sede y sedes de un trabajador.
namespace Application.DTOs.ControlAccesos;

public sealed class Dto_SedeConfig
{
    public long ID_Catalogo_Sede { get; set; }
    public string Codigo { get; set; } = string.Empty;
    public string Descripcion { get; set; } = string.Empty;
    /// <summary>'1' solo casos especiales, '2' registro de todos, '3' apagado.</summary>
    public string Modo_Control_Personal { get; set; } = "1";
    public string Modo_Texto { get; set; } = string.Empty;
}

public sealed class Dto_PersonalSede
{
    public long ID_Catalogo_Sede { get; set; }
    public string Codigo { get; set; } = string.Empty;
    public string Descripcion { get; set; } = string.Empty;
    public bool Es_Principal { get; set; }
}

/// <summary>F5b: trabajador encontrado como posible personal interno visitante; Sedes = sus sedes (p. ej. «MAG» o «MAG + VES»).</summary>
public sealed class Dto_VisitanteInterno
{
    public long ID_Personal { get; set; }
    public string Documento { get; set; } = string.Empty;
    public string Nombre_Completo { get; set; } = string.Empty;
    public string Area { get; set; } = string.Empty;
    public string Cargo { get; set; } = string.Empty;
    public string Empresa { get; set; } = string.Empty;
    public string Sedes { get; set; } = string.Empty;
}

/// <summary>Sedes de un trabajador en una línea («MAG» o «MAG + VES», la principal primero).</summary>
public sealed class Dto_PersonalSedesResumen
{
    public long ID_Personal { get; set; }
    public string Sedes { get; set; } = string.Empty;
}
