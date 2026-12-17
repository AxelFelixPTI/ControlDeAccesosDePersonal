// D-305: roles de CAF = conjuntos de licencias finas (LIC_CAF_*) de GOVERNANCE. Crear un rol a partir de otros es solo ayuda de pantalla.
namespace Application.DTOs.ControlAccesos;

public sealed class Dto_Rol
{
    public long ID_Rol { get; set; }
    public string Codigo { get; set; } = string.Empty;
    /// <summary>Se guarda como «Nombre: detalle».</summary>
    public string Descripcion { get; set; } = string.Empty;
    public string Es_Sistema { get; set; } = "N";
    public long NLicencias { get; set; }
    public long NUsuarios { get; set; }
}

public sealed class Dto_Rol_Licencia
{
    public long ID_Licencia { get; set; }
    public string Codigo { get; set; } = string.Empty;
    public string Descripcion { get; set; } = string.Empty;
    public string Modulo { get; set; } = string.Empty;
    public long Orden { get; set; }
    public bool Incluida { get; set; }
}

public sealed class Dto_Rol_Guardar
{
    public long ID_Rol { get; set; }          // 0 = crear
    public string Nombre { get; set; } = string.Empty;
    public string? Detalle { get; set; }
    public List<long> Licencias { get; set; } = new();
}
