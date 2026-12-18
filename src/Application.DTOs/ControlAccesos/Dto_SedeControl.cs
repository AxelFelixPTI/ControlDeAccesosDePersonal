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
