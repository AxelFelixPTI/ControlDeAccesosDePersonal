// ============================================================
// PDF (A4 horizontal) del reporte de accesos con el encabezado de los formatos: logo, título azul marino y tabla de cabecera celeste.
// Usa PDFsharp + MigraDoc (ver FormatoPdf.cs y D-039).
// ============================================================

using MigraDoc.DocumentObjectModel;
using MigraDoc.DocumentObjectModel.Tables;
using MigraDoc.Rendering;
using PdfSharp.Fonts;

namespace Web.ControlAccesos.Formatos;

public static class ReportePdf
{
    private static readonly Color Azul = Color.FromRgb(0x1F, 0x38, 0x64);
    private static readonly Color Celeste = Color.FromRgb(0xEB, 0xF0, 0xFA);

    static ReportePdf() { GlobalFontSettings.UseWindowsFontsUnderWindows = true; }

    public static byte[] Generar(string titulo, string subtitulo, string[] encabezados, IReadOnlyList<string[]> filas, double[] pesos, byte[]? logoPng)
    {
        var doc = new Document(); doc.Info.Title = titulo;
        var n = doc.Styles[StyleNames.Normal]!; n.Font.Name = "Arial"; n.Font.Size = 7.5;
        var s = doc.AddSection();
        s.PageSetup.PageFormat = PageFormat.A4; s.PageSetup.Orientation = Orientation.Landscape;
        s.PageSetup.LeftMargin = s.PageSetup.RightMargin = Unit.FromCentimeter(0.8); s.PageSetup.TopMargin = Unit.FromCentimeter(0.8); s.PageSetup.BottomMargin = Unit.FromCentimeter(1.2);
        double total = 29.7 - 1.6;

        var cab = s.AddTable(); cab.Borders.Width = 0.5;
        foreach (var p in new[] { 0.2, 0.8 }) cab.AddColumn(Unit.FromCentimeter(total * p));
        var r = cab.AddRow(); r.Height = Unit.FromCentimeter(1.5); r.HeightRule = RowHeightRule.AtLeast; r.VerticalAlignment = VerticalAlignment.Center;
        if (logoPng is { Length: > 0 }) { var img = r.Cells[0].AddImage("base64:" + Convert.ToBase64String(logoPng)); img.LockAspectRatio = true; img.Width = Unit.FromCentimeter(4.2); r.Cells[0].Format.Alignment = ParagraphAlignment.Center; }
        r.Cells[1].Shading.Color = Azul;
        var pt = r.Cells[1].AddParagraph(titulo); pt.Format.Alignment = ParagraphAlignment.Center; pt.Format.Font.Size = 14; pt.Format.Font.Bold = true; pt.Format.Font.Color = Colors.White;
        var ps = s.AddParagraph(subtitulo); ps.Format.SpaceBefore = Unit.FromCentimeter(0.15); ps.Format.SpaceAfter = Unit.FromCentimeter(0.15); ps.Format.Font.Size = 8;

        var t = s.AddTable(); t.Borders.Width = 0.5;
        var suma = pesos.Sum();
        foreach (var p in pesos) t.AddColumn(Unit.FromCentimeter(total * p / suma));
        var h = t.AddRow(); h.HeadingFormat = true; h.Shading.Color = Celeste; h.VerticalAlignment = VerticalAlignment.Center; h.Height = Unit.FromCentimeter(0.55); h.HeightRule = RowHeightRule.AtLeast;
        for (var i = 0; i < encabezados.Length; i++) { var p = h.Cells[i].AddParagraph(encabezados[i]); p.Format.Font.Bold = true; p.Format.Font.Color = Azul; p.Format.Alignment = ParagraphAlignment.Center; }
        foreach (var f in filas)
        {
            var rw = t.AddRow(); rw.VerticalAlignment = VerticalAlignment.Center; rw.Height = Unit.FromCentimeter(0.5); rw.HeightRule = RowHeightRule.AtLeast;
            for (var i = 0; i < encabezados.Length; i++) rw.Cells[i].AddParagraph(i < f.Length ? f[i] : string.Empty);
        }
        if (filas.Count == 0) { var rw = t.AddRow(); rw.Cells[0].MergeRight = encabezados.Length - 1; rw.Cells[0].AddParagraph("Sin movimientos en el rango."); }

        var pie = s.Footers.Primary.AddParagraph(); pie.Format.Font.Size = 6.5; pie.Format.Alignment = ParagraphAlignment.Right;
        pie.AddText("Generado por el sistema de Control de Accesos el " + DateTime.Now.ToString("dd/MM/yyyy HH:mm") + " · Página "); pie.AddPageField(); pie.AddText(" de "); pie.AddNumPagesField();

        var rend = new PdfDocumentRenderer { Document = doc }; rend.RenderDocument();
        using var ms = new MemoryStream(); rend.PdfDocument.Save(ms, false); return ms.ToArray();
    }
}
