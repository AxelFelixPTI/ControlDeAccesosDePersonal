// F5c (D-030): horario regular por sede y día, y feriados.
namespace Application.DTOs.ControlAccesos;

public sealed class Dto_HorarioSede
{
    public long ID_Catalogo_Sede { get; set; }
    public string Codigo { get; set; } = string.Empty;
    public string Descripcion { get; set; } = string.Empty;
}

public sealed class Dto_HorarioDia
{
    /// <summary>1 = lunes … 7 = domingo.</summary>
    public int Dia_Semana { get; set; }
    public string Dia_Nombre { get; set; } = string.Empty;
    public bool Es_Laborable { get; set; }
    /// <summary>«HH:MM» o vacío si el día no es laborable.</summary>
    public string Hora_Inicio { get; set; } = string.Empty;
    public string Hora_Fin { get; set; } = string.Empty;
}

public sealed class Dto_Feriado
{
    public DateTime Fecha { get; set; }
    public string Dia_Nombre { get; set; } = string.Empty;
    public string Descripcion { get; set; } = string.Empty;
    /// <summary>PRECARGADO, IMPORTADO o MANUAL.</summary>
    public string Origen { get; set; } = string.Empty;
    public bool Activo { get; set; }
}

public sealed class Dto_HorarioConsulta
{
    public string Texto { get; set; } = string.Empty;
    public bool Fuera_Horario { get; set; }
}

/// <summary>Un feriado leído de un archivo .ics, con su situación frente a lo ya guardado (para la vista previa).</summary>
public sealed class Dto_FeriadoIcs
{
    public DateTime Fecha { get; set; }
    public string Descripcion { get; set; } = string.Empty;
    /// <summary>El archivo lo marca como observancia (fecha conmemorativa, no feriado): se ofrece sin marcar.</summary>
    public bool Observancia { get; set; }
    /// <summary>NUEVO, IGUAL (ya existe con el mismo nombre y activo) o CAMBIA (existe con otro nombre o desactivado).</summary>
    public string Situacion { get; set; } = "NUEVO";
    public string Actual { get; set; } = string.Empty;
}

public sealed class Dto_ImportarResumen
{
    public int Importados { get; set; }
    public List<string> Errores { get; set; } = new();
}
