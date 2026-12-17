namespace Application.DTOs.ControlAccesos;

/// <summary>D-282: alias de correo personal (lista de correos con un nombre).</summary>
public sealed class Dto_Correo_Alias
{
    public long Id { get; set; }
    public string Nombre { get; set; } = string.Empty;
    public string Correos { get; set; } = string.Empty;
    public int Cantidad { get; set; }
}
