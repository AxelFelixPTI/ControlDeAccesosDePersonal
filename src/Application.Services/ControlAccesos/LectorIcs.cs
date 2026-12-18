// F5c (D-030): lectura de un archivo de calendario .ics (por ejemplo «Feriados en Perú» exportado de Google Calendar).
// Solo interpreta el archivo: qué fechas ofrece y con qué nombre. Las reglas (rango de fechas, duplicados, permisos) viven en
// ERP_CAF_FERIADO_IMPORTAR. Se lee solo VEVENT con DTSTART, DTEND, SUMMARY, DESCRIPTION y STATUS; lo demás se ignora.
using System.Globalization;
using System.Text;
using Application.DTOs.ControlAccesos;

namespace Application.Services.ControlAccesos;

public static class LectorIcs
{
    public const int MaxCaracteres = 2_000_000;
    private const int MaxEventos = 5000;
    private const int MaxDiasPorEvento = 31;

    /// <summary>Fechas del archivo, ordenadas, una por día (si se repite una fecha, gana la que no es observancia).</summary>
    public static List<Dto_FeriadoIcs> Leer(string contenido)
    {
        var porFecha = new Dictionary<DateTime, Dto_FeriadoIcs>();
        foreach (var ev in Eventos(Desdoblar(contenido)))
        {
            if (ev.Cancelado || ev.Inicio is null || string.IsNullOrWhiteSpace(ev.Resumen)) continue;
            var ini = ev.Inicio.Value;
            var fin = ini.AddDays(1);                                  // un día salvo que el archivo diga más
            if (ev.FinSoloFecha && ev.Fin is not null && ev.Fin.Value > ini && (ev.Fin.Value - ini).TotalDays <= MaxDiasPorEvento) fin = ev.Fin.Value;   // DTEND de un evento de día completo es exclusivo
            for (var d = ini; d < fin; d = d.AddDays(1))
            {
                if (d.Year < 2000 || d.Year > 2100) continue;
                var nuevo = new Dto_FeriadoIcs { Fecha = d, Descripcion = Recortar(ev.Resumen.Trim(), 150), Observancia = ev.Observancia };
                if (!porFecha.TryGetValue(d, out var previo) || (previo.Observancia && !nuevo.Observancia)) porFecha[d] = nuevo;
            }
        }
        return porFecha.Values.OrderBy(f => f.Fecha).ToList();
    }

    private sealed class Evento
    {
        public DateTime? Inicio, Fin; public bool FinSoloFecha, Cancelado, Observancia; public string Resumen = string.Empty;
    }

    /// <summary>RFC 5545: una línea que empieza con espacio o tabulación continúa la anterior.</summary>
    private static List<string> Desdoblar(string contenido)
    {
        var lineas = new List<string>();
        foreach (var l in (contenido ?? string.Empty).Replace("\r\n", "\n").Replace('\r', '\n').Split('\n'))
        {
            if (l.Length > 0 && (l[0] == ' ' || l[0] == '\t') && lineas.Count > 0) lineas[^1] += l.Substring(1);
            else lineas.Add(l);
        }
        return lineas;
    }

    private static IEnumerable<Evento> Eventos(List<string> lineas)
    {
        Evento? ev = null; int n = 0;
        foreach (var l in lineas)
        {
            if (l.Equals("BEGIN:VEVENT", StringComparison.OrdinalIgnoreCase)) { ev = new Evento(); continue; }
            if (l.Equals("END:VEVENT", StringComparison.OrdinalIgnoreCase)) { if (ev is not null) { yield return ev; if (++n >= MaxEventos) yield break; } ev = null; continue; }
            if (ev is null) continue;
            var dos = l.IndexOf(':'); if (dos <= 0) continue;
            var cab = l.Substring(0, dos); var valor = l.Substring(dos + 1);
            var punto = cab.IndexOf(';'); var nombre = (punto < 0 ? cab : cab.Substring(0, punto)).ToUpperInvariant();
            switch (nombre)
            {
                case "DTSTART": ev.Inicio = Fecha(valor); break;
                case "DTEND": ev.Fin = Fecha(valor); ev.FinSoloFecha = valor.Trim().Length == 8; break;
                case "SUMMARY": ev.Resumen = Desescapar(valor); break;
                case "DESCRIPTION":
                    var d = Desescapar(valor);
                    ev.Observancia = d.Contains("observancia", StringComparison.OrdinalIgnoreCase) || d.Contains("observance", StringComparison.OrdinalIgnoreCase);
                    break;
                case "STATUS": ev.Cancelado = valor.Trim().Equals("CANCELLED", StringComparison.OrdinalIgnoreCase); break;
            }
        }
    }

    /// <summary>«20260101» o «20260101T000000Z»: se toma el día que figura en el archivo.</summary>
    private static DateTime? Fecha(string valor)
    {
        var v = (valor ?? string.Empty).Trim();
        if (v.Length < 8) return null;
        return DateTime.TryParseExact(v.Substring(0, 8), "yyyyMMdd", CultureInfo.InvariantCulture, DateTimeStyles.None, out var f) ? f : null;
    }

    private static string Desescapar(string t)
    {
        var sb = new StringBuilder(t.Length);
        for (var i = 0; i < t.Length; i++)
        {
            if (t[i] == '\\' && i + 1 < t.Length)
            {
                var c = t[++i];
                sb.Append(c is 'n' or 'N' ? '\n' : c);
            }
            else sb.Append(t[i]);
        }
        return sb.ToString();
    }

    private static string Recortar(string t, int max) => t.Length <= max ? t : t.Substring(0, max);
}
