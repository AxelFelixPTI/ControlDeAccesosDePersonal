// ============================================================
// Exporta a PDF los formatos G-FSCA-009 (equipos) y G-FSCA-010 (herramientas y materiales), con el diseño de los Excel originales.
// Usa PDFsharp + MigraDoc (MIT). Es un dibujo propio, distinto de la vista HTML: si cambia un formato hay que ajustar los dos.
// En Windows usa las fuentes instaladas; en Linux (Render) hay que entregar una fuente (pendiente, ver D-039).
// ============================================================

using System.Globalization;
using Application.DTOs.ControlAccesos;
using MigraDoc.DocumentObjectModel;
using MigraDoc.DocumentObjectModel.Tables;
using MigraDoc.Rendering;
using PdfSharp.Fonts;
using Web.ControlAccesos.Models;

namespace Web.ControlAccesos.Formatos;

public static class FormatoPdf
{
    private static readonly CultureInfo Es = new("es-PE");
    private static readonly Color Azul = Color.FromRgb(0x1F, 0x38, 0x64);
    private static readonly Color Celeste = Color.FromRgb(0xEB, 0xF0, 0xFA);

    static FormatoPdf() { GlobalFontSettings.UseWindowsFontsUnderWindows = true; }

    /// <summary>Genera el PDF del formato. <paramref name="logoPng"/> es el logo del Grupo (PNG).</summary>
    public static byte[] Generar(FormatoVM m, byte[]? logoPng)
    {
        var doc = new Document();
        doc.Info.Title = m.Clase == "EQUIPO" ? "G-FSCA-009" : "G-FSCA-010";
        var normal = doc.Styles[StyleNames.Normal]!;
        normal.Font.Name = "Arial"; normal.Font.Size = 8;

        if (m.Clase == "EQUIPO") Equipos(doc, m, logoPng); else Herramientas(doc, m, logoPng);

        var r = new PdfDocumentRenderer { Document = doc };
        r.RenderDocument();
        using var ms = new MemoryStream();
        r.PdfDocument.Save(ms, false);
        return ms.ToArray();
    }

    // ── G-FSCA-009 ───────────────────────────────────────────────────────────
    private static void Equipos(Document doc, FormatoVM m, byte[]? logo)
    {
        var s = doc.AddSection();
        s.PageSetup.PageFormat = PageFormat.A4; s.PageSetup.Orientation = Orientation.Landscape;
        s.PageSetup.LeftMargin = s.PageSetup.RightMargin = Unit.FromCentimeter(0.8); s.PageSetup.TopMargin = s.PageSetup.BottomMargin = Unit.FromCentimeter(0.8);
        double total = 29.7 - 1.6;

        Cabecera(s, total, new[] { 0.2, 0.6, 0.2 }, logo, "CONTROL DE INGRESO Y SALIDA DE EQUIPOS", "G-FSCA-009", "01/07/26", "01");

        double[] pesos = { 3.3, 8.7, 8.7, 11.4, 11, 12.1, 25.9, 18.3, 12.7, 8.7, 8.7, 12.7 };
        double suma = pesos.Sum();
        var t = NuevaTabla(s, pesos.Select(p => total * p / suma).ToArray());
        t.Format.SpaceBefore = Unit.FromCentimeter(0.15);

        var h1 = t.AddRow(); var h2 = t.AddRow();
        h1.HeadingFormat = h2.HeadingFormat = true;
        foreach (var rw in new[] { h1, h2 }) { rw.Shading.Color = Celeste; rw.Height = Unit.FromCentimeter(0.55); rw.HeightRule = RowHeightRule.AtLeast; rw.VerticalAlignment = VerticalAlignment.Center; }
        string[] cab = { "N°", "INGRESO", "", "NOMBRE DEL EQUIPO", "MARCA / MODELO", "N° SERIE", "NOMBRE DE RESPONSABLE", "EMPRESA", "FIRMA INGRESO", "SALIDA", "", "FIRMA SALIDA" };
        for (int i = 0; i < 12; i++) Texto(h1.Cells[i], cab[i], true, Azul, ParagraphAlignment.Center, 7.5);
        foreach (var i in new[] { 0, 3, 4, 5, 6, 7, 8, 11 }) h1.Cells[i].MergeDown = 1;
        h1.Cells[1].MergeRight = 1; h1.Cells[9].MergeRight = 1;
        Texto(h2.Cells[1], "FECHA", true, Azul, ParagraphAlignment.Center, 7.5); Texto(h2.Cells[2], "HORA", true, Azul, ParagraphAlignment.Center, 7.5);
        Texto(h2.Cells[9], "FECHA", true, Azul, ParagraphAlignment.Center, 7.5); Texto(h2.Cells[10], "HORA", true, Azul, ParagraphAlignment.Center, 7.5);

        int n = 0;
        foreach (var f in m.Filas)
        {
            n++;
            var rw = t.AddRow(); rw.Height = Unit.FromCentimeter(1.0); rw.HeightRule = RowHeightRule.AtLeast; rw.VerticalAlignment = VerticalAlignment.Center;
            bool noSalio = f.Estado_Salida == "NO_PRESENTADO";
            Texto(rw.Cells[0], n.ToString(), false, null, ParagraphAlignment.Center);
            Texto(rw.Cells[1], Fecha(f.Fecha_Ingreso), false, null, ParagraphAlignment.Center);
            Texto(rw.Cells[2], Hora(f.Fecha_Ingreso), false, null, ParagraphAlignment.Center);
            Texto(rw.Cells[3], f.Nombre); Texto(rw.Cells[4], f.Marca_Modelo); Texto(rw.Cells[5], f.Serie); Texto(rw.Cells[6], f.Persona); Texto(rw.Cells[7], f.Empresa);
            Firma(rw.Cells[8], f.Firma_Ingreso);
            Texto(rw.Cells[9], noSalio ? "" : Fecha(f.Fecha_Salida), false, null, ParagraphAlignment.Center);
            Texto(rw.Cells[10], noSalio ? "" : Hora(f.Fecha_Salida), false, null, ParagraphAlignment.Center);
            if (noSalio) Texto(rw.Cells[11], "No salió con el equipo", false, null, ParagraphAlignment.Center, 6.5); else Firma(rw.Cells[11], f.Firma_Salida);
        }
        var pie = s.AddParagraph(
            (m.PorSolicitud ? "Solicitud " + m.Filas.FirstOrDefault()?.Codigo_Solicitud : "Consolidado del día " + m.Fecha!.Value.ToString("dd/MM/yyyy", Es))
            + " · Generado por el sistema de Control de Accesos el " + DateTime.Now.ToString("dd/MM/yyyy HH:mm", Es) + ".");
        pie.Format.Font.Size = 6.5; pie.Format.Font.Color = Color.FromRgb(0x55, 0x55, 0x55); pie.Format.SpaceBefore = Unit.FromCentimeter(0.2);
    }

    // ── G-FSCA-010 (una hoja por persona) ──────────────────────────────────────
    private static void Herramientas(Document doc, FormatoVM m, byte[]? logo)
    {
        bool primera = true;
        foreach (var g in m.Filas.GroupBy(x => new { x.ID_Solicitud, x.Persona }))
        {
            var p = g.First();
            var s = doc.AddSection();
            s.PageSetup.PageFormat = PageFormat.A4; s.PageSetup.Orientation = Orientation.Portrait;
            s.PageSetup.LeftMargin = s.PageSetup.RightMargin = Unit.FromCentimeter(0.8); s.PageSetup.TopMargin = s.PageSetup.BottomMargin = Unit.FromCentimeter(0.8);
            primera = false;
            double total = 21.0 - 1.6;

            Cabecera(s, total, new[] { 21.7 / 93.1, 50.4 / 93.1, 21.0 / 93.1 }, logo, "GUÍA MANUAL DE INGRESO Y SALIDA", "G-FSCA-010", "07/08/26", "02");

            var fIng = g.Min(x => x.Fecha_Ingreso);
            bool hayIng = g.Any(x => x.Fecha_Ingreso.HasValue), haySal = g.Any(x => x.Fecha_Salida.HasValue);
            var ficha = NuevaTabla(s, new[] { total * 0.3, total * 0.7 });
            ficha.Format.SpaceBefore = Unit.FromCentimeter(0.15);
            void Fila(string et, string val)
            {
                var rw = ficha.AddRow(); rw.Height = Unit.FromCentimeter(0.65); rw.HeightRule = RowHeightRule.AtLeast; rw.VerticalAlignment = VerticalAlignment.Center;
                rw.Cells[0].Shading.Color = Celeste; Texto(rw.Cells[0], et, true, Azul); Texto(rw.Cells[1], val);
            }
            Fila("FECHA:", (fIng ?? DateTime.Today).ToString("dd/MM/yyyy", Es));
            Fila("EMPRESA:", p.Empresa);
            Fila("TIPO DE MOVIMIENTO:", $"INGRESO [ {(hayIng || !haySal ? "X" : " ")} ]      SALIDA [ {(haySal ? "X" : " ")} ]");
            Fila("MOTIVO:", p.Motivo);
            if (!string.IsNullOrEmpty(p.Guia_Tipo)) Fila(p.Guia_Tipo == "MANUAL" ? "GUÍA MANUAL:" : "GUÍA ELECTRÓNICA (REMISIÓN):", string.IsNullOrEmpty(p.Guia_Numero) ? "sin número" : p.Guia_Numero);

            double[] w = { 0.05, 0.36, 0.08, 0.21, 0.30 };
            var t = NuevaTabla(s, w.Select(x => total * x).ToArray());
            t.Format.SpaceBefore = Unit.FromCentimeter(0.25);
            var h = t.AddRow(); h.Shading.Color = Celeste; h.Height = Unit.FromCentimeter(0.55); h.HeightRule = RowHeightRule.AtLeast; h.VerticalAlignment = VerticalAlignment.Center;
            string[] cab = { "N°", "DESCRIPCIÓN", "CANT", "N° SERIE", "OBSERVACIÓN" };
            for (int i = 0; i < 5; i++) Texto(h.Cells[i], cab[i], true, Azul, ParagraphAlignment.Center, 7.5);
            int n = 0;
            foreach (var f in g)
            {
                n++;
                var rw = t.AddRow(); rw.Height = Unit.FromCentimeter(0.8); rw.HeightRule = RowHeightRule.AtLeast; rw.VerticalAlignment = VerticalAlignment.Center;
                Texto(rw.Cells[0], n.ToString(), false, null, ParagraphAlignment.Center);
                Texto(rw.Cells[1], f.Nombre + (string.IsNullOrEmpty(f.Marca_Modelo) ? "" : " · " + f.Marca_Modelo));
                Texto(rw.Cells[2], f.Cantidad.ToString(), false, null, ParagraphAlignment.Center);
                Texto(rw.Cells[3], f.Serie); Texto(rw.Cells[4], f.Observacion);
            }

            var sol = NuevaTabla(s, new[] { total * 0.62, total * 0.38 });
            sol.Format.SpaceBefore = Unit.FromCentimeter(0.25);
            var banda = sol.AddRow(); banda.Shading.Color = Azul; banda.Height = Unit.FromCentimeter(0.5); banda.HeightRule = RowHeightRule.AtLeast;
            banda.Cells[0].MergeRight = 1; Texto(banda.Cells[0], "SOLICITANTE", true, Colors.White, ParagraphAlignment.Left, 8);
            var r1 = sol.AddRow(); var r2 = sol.AddRow(); var r3 = sol.AddRow();
            foreach (var rw in new[] { r1, r2, r3 }) { rw.Height = Unit.FromCentimeter(0.75); rw.HeightRule = RowHeightRule.AtLeast; rw.VerticalAlignment = VerticalAlignment.Center; }
            Texto(r1.Cells[0], "Nombres y Apellidos: " + p.Persona); Texto(r2.Cells[0], "DNI / CE: " + p.Documento); Texto(r3.Cells[0], "Cargo:");
            r1.Cells[1].MergeDown = 2; r1.Cells[1].VerticalAlignment = VerticalAlignment.Top;
            Texto(r1.Cells[1], "Firma", true, Azul, ParagraphAlignment.Center, 7.5);
            Firma(r1.Cells[1], p.Firma_Ingreso, 4.5);

            var com = NuevaTabla(s, new[] { total });
            com.Format.SpaceBefore = Unit.FromCentimeter(0.25);
            var rc = com.AddRow(); rc.Height = Unit.FromCentimeter(2.2); rc.HeightRule = RowHeightRule.AtLeast;
            Texto(rc.Cells[0], "Comentarios:", true, Azul);

            var pie = s.AddParagraph("Solicitud " + p.Codigo_Solicitud + " · Generado por el sistema de Control de Accesos el " + DateTime.Now.ToString("dd/MM/yyyy HH:mm", Es) + ".");
            pie.Format.Font.Size = 6.5; pie.Format.Font.Color = Color.FromRgb(0x55, 0x55, 0x55); pie.Format.SpaceBefore = Unit.FromCentimeter(0.2);
        }
        _ = primera;
    }

    // ── piezas comunes ─────────────────────────────────────────────────────────
    private static void Cabecera(Section s, double total, double[] prop, byte[]? logo, string titulo, string codigo, string fecha, string version)
    {
        var t = NuevaTabla(s, prop.Select(x => total * x).ToArray());
        var r = t.AddRow(); r.Height = Unit.FromCentimeter(1.7); r.HeightRule = RowHeightRule.AtLeast; r.VerticalAlignment = VerticalAlignment.Center;
        if (logo is { Length: > 0 })
        {
            var img = r.Cells[0].AddImage("base64:" + Convert.ToBase64String(logo));
            img.LockAspectRatio = true; img.Width = Unit.FromCentimeter(Math.Min(4.6, total * prop[0] - 0.4));
            r.Cells[0].Format.Alignment = ParagraphAlignment.Center;
        }
        else Texto(r.Cells[0], "GRUPO TRIANON", true, Azul, ParagraphAlignment.Center, 12);
        r.Cells[1].Shading.Color = Azul;
        Texto(r.Cells[1], titulo, true, Colors.White, ParagraphAlignment.Center, 14);
        var c = r.Cells[2]; Texto(c, "Código: " + codigo, false, null, ParagraphAlignment.Left, 7.5);
        c.AddParagraph("Fecha: " + fecha).Format.Font.Size = 7.5; c.AddParagraph("Versión: " + version).Format.Font.Size = 7.5;
    }

    private static Table NuevaTabla(Section s, double[] anchosCm)
    {
        var t = s.AddTable();
        t.Borders.Width = 0.5; t.Borders.Color = Colors.Black;
        t.Rows.LeftIndent = 0;
        foreach (var w in anchosCm) t.AddColumn(Unit.FromCentimeter(w));
        return t;
    }

    private static void Texto(Cell c, string? texto, bool negrita = false, Color? color = null, ParagraphAlignment al = ParagraphAlignment.Left, double tam = 8)
    {
        var p = c.AddParagraph(texto ?? string.Empty);
        p.Format.Alignment = al; p.Format.Font.Size = tam; p.Format.Font.Bold = negrita;
        if (color.HasValue) p.Format.Font.Color = color.Value;
    }

    private static void Firma(Cell c, string? dataUri, double anchoCm = 2.1)
    {
        c.Format.Alignment = ParagraphAlignment.Center;
        if (string.IsNullOrEmpty(dataUri)) return;
        var i = dataUri.IndexOf("base64,", StringComparison.Ordinal);
        if (i < 0) return;
        try
        {
            var b64 = dataUri[(i + 7)..];
            var b = Convert.FromBase64String(b64);
            bool png = b.Length > 8 && b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47;
            bool jpg = b.Length > 3 && b[0] == 0xFF && b[1] == 0xD8;
            if (!png && !jpg) return; // formato no soportado o dato dañado: se deja el recuadro vacío
            var img = c.AddImage("base64:" + b64); img.LockAspectRatio = true; img.Width = Unit.FromCentimeter(anchoCm);
        }
        catch (Exception) { /* una firma ilegible no debe impedir el formato */ }
    }

    private static string Fecha(DateTime? d) => d.HasValue ? d.Value.ToString("dd/MM/yyyy", Es) : "";
    private static string Hora(DateTime? d) => d.HasValue ? d.Value.ToString("HH:mm", Es) : "";
}
