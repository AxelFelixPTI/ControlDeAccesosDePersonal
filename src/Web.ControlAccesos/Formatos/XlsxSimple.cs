// ============================================================
// Libro de Excel (.xlsx) nativo de una sola hoja, escrito a mano con System.IO.Compression (sin paquetes NuGet).
// Encabezado con el estilo de los formatos (azul marino, letras blancas), filtros, fila fija y anchos de columna.
// Los textos van como cadenas en línea (nunca se interpretan como fórmulas); los DateTime salen como fecha real de Excel.
// ============================================================

using System.Globalization;
using System.IO.Compression;
using System.Security;
using System.Text;

namespace Web.ControlAccesos.Formatos;

public static class XlsxSimple
{
    public static byte[] Crear(string hoja, string[] encabezados, IReadOnlyList<object?[]> filas, double[] anchos)
    {
        using var ms = new MemoryStream();
        using (var zip = new ZipArchive(ms, ZipArchiveMode.Create, true))
        {
            Entrada(zip, "[Content_Types].xml", "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?><Types xmlns=\"http://schemas.openxmlformats.org/package/2006/content-types\"><Default Extension=\"rels\" ContentType=\"application/vnd.openxmlformats-package.relationships+xml\"/><Default Extension=\"xml\" ContentType=\"application/xml\"/><Override PartName=\"/xl/workbook.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml\"/><Override PartName=\"/xl/worksheets/sheet1.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml\"/><Override PartName=\"/xl/styles.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml\"/></Types>");
            Entrada(zip, "_rels/.rels", "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?><Relationships xmlns=\"http://schemas.openxmlformats.org/package/2006/relationships\"><Relationship Id=\"rId1\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument\" Target=\"xl/workbook.xml\"/></Relationships>");
            Entrada(zip, "xl/workbook.xml", "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?><workbook xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\" xmlns:r=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships\"><sheets><sheet name=\"" + Esc(Nombre(hoja)) + "\" sheetId=\"1\" r:id=\"rId1\"/></sheets></workbook>");
            Entrada(zip, "xl/_rels/workbook.xml.rels", "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?><Relationships xmlns=\"http://schemas.openxmlformats.org/package/2006/relationships\"><Relationship Id=\"rId1\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet\" Target=\"worksheets/sheet1.xml\"/><Relationship Id=\"rId2\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles\" Target=\"styles.xml\"/></Relationships>");
            // estilos: 0 normal, 1 encabezado (negrita blanca sobre azul marino, centrado), 2 fecha dd/mm/aaaa
            Entrada(zip, "xl/styles.xml", "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?><styleSheet xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\"><fonts count=\"2\"><font><sz val=\"10\"/><name val=\"Arial\"/></font><font><b/><sz val=\"10\"/><color rgb=\"FFFFFFFF\"/><name val=\"Arial\"/></font></fonts><fills count=\"3\"><fill><patternFill patternType=\"none\"/></fill><fill><patternFill patternType=\"gray125\"/></fill><fill><patternFill patternType=\"solid\"><fgColor rgb=\"FF1F3864\"/><bgColor indexed=\"64\"/></patternFill></fill></fills><borders count=\"1\"><border><left/><right/><top/><bottom/><diagonal/></border></borders><cellStyleXfs count=\"1\"><xf numFmtId=\"0\" fontId=\"0\" fillId=\"0\" borderId=\"0\"/></cellStyleXfs><cellXfs count=\"3\"><xf numFmtId=\"0\" fontId=\"0\" fillId=\"0\" borderId=\"0\" xfId=\"0\"/><xf numFmtId=\"0\" fontId=\"1\" fillId=\"2\" borderId=\"0\" xfId=\"0\" applyFont=\"1\" applyFill=\"1\" applyAlignment=\"1\"><alignment horizontal=\"center\" vertical=\"center\" wrapText=\"1\"/></xf><xf numFmtId=\"14\" fontId=\"0\" fillId=\"0\" borderId=\"0\" xfId=\"0\" applyNumberFormat=\"1\"/></cellXfs><cellStyles count=\"1\"><cellStyle name=\"Normal\" xfId=\"0\" builtinId=\"0\"/></cellStyles></styleSheet>");

            var sb = new StringBuilder();
            sb.Append("<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?><worksheet xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\">");
            sb.Append("<sheetViews><sheetView workbookViewId=\"0\"><pane ySplit=\"1\" topLeftCell=\"A2\" activePane=\"bottomLeft\" state=\"frozen\"/></sheetView></sheetViews><sheetFormatPr defaultRowHeight=\"15\"/><cols>");
            for (var i = 0; i < encabezados.Length; i++)
                sb.Append("<col min=\"").Append(i + 1).Append("\" max=\"").Append(i + 1).Append("\" width=\"").Append((i < anchos.Length ? anchos[i] : 16).ToString(CultureInfo.InvariantCulture)).Append("\" customWidth=\"1\"/>");
            sb.Append("</cols><sheetData><row r=\"1\" ht=\"24\" customHeight=\"1\">");
            for (var c = 0; c < encabezados.Length; c++) Texto(sb, Ref(c, 1), encabezados[c], 1);
            sb.Append("</row>");
            for (var r = 0; r < filas.Count; r++)
            {
                sb.Append("<row r=\"").Append(r + 2).Append("\">");
                for (var c = 0; c < encabezados.Length; c++)
                {
                    var v = c < filas[r].Length ? filas[r][c] : null;
                    if (v is DateTime d) sb.Append("<c r=\"").Append(Ref(c, r + 2)).Append("\" s=\"2\"><v>").Append((d.Date - new DateTime(1899, 12, 30)).TotalDays.ToString(CultureInfo.InvariantCulture)).Append("</v></c>");
                    else Texto(sb, Ref(c, r + 2), v?.ToString() ?? string.Empty, 0);
                }
                sb.Append("</row>");
            }
            sb.Append("</sheetData><autoFilter ref=\"A1:").Append(Ref(encabezados.Length - 1, Math.Max(1, filas.Count + 1))).Append("\"/></worksheet>");
            Entrada(zip, "xl/worksheets/sheet1.xml", sb.ToString());
        }
        return ms.ToArray();
    }

    private static void Texto(StringBuilder sb, string r, string t, int estilo)
    {
        sb.Append("<c r=\"").Append(r).Append("\" t=\"inlineStr\"");
        if (estilo != 0) sb.Append(" s=\"").Append(estilo).Append('"');
        sb.Append("><is><t xml:space=\"preserve\">").Append(Esc(t)).Append("</t></is></c>");
    }

    private static string Esc(string s)
    {
        var limpio = new string(s.Where(ch => ch >= ' ' || ch is '\t' or '\n' or '\r').ToArray());   // los caracteres de control no son válidos en XML
        return SecurityElement.Escape(limpio) ?? string.Empty;
    }

    private static string Nombre(string s) { var n = new string(s.Where(ch => !"[]:*?/\\".Contains(ch)).ToArray()); return n.Length == 0 ? "Hoja1" : n[..Math.Min(31, n.Length)]; }

    private static string Ref(int col, int fila)
    {
        var letras = string.Empty; var n = col + 1;
        while (n > 0) { var m = (n - 1) % 26; letras = (char)('A' + m) + letras; n = (n - 1) / 26; }
        return letras + fila;
    }

    private static void Entrada(ZipArchive zip, string ruta, string contenido)
    {
        var e = zip.CreateEntry(ruta, CompressionLevel.Optimal);
        using var s = e.Open(); var b = new UTF8Encoding(false).GetBytes(contenido); s.Write(b, 0, b.Length);
    }
}
