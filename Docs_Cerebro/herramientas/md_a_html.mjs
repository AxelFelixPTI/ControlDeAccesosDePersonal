// Conversor mínimo Markdown -> HTML (títulos, tablas, listas, citas, código, negrita/cursiva/tachado/código)
import fs from 'node:fs';
const [,, entrada, salida] = process.argv;
const esc = s => s.replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;');
const inl = s => esc(s).replace(/`([^`]+)`/g,'<code>$1</code>').replace(/\*\*([^*]+)\*\*/g,'<strong>$1</strong>').replace(/~~([^~]+)~~/g,'<del>$1</del>').replace(/(^|[\s(])\*([^*\s][^*]*)\*/g,'$1<em>$2</em>');
const L = fs.readFileSync(entrada,'utf8').replace(/\r/g,'').split('\n');
let h = [], i = 0;
while (i < L.length) {
  const l = L[i];
  if (/^```/.test(l)) { let b=[]; i++; while(i<L.length && !/^```/.test(L[i])) b.push(esc(L[i++])); i++; h.push('<pre>'+b.join('\n')+'</pre>'); continue; }
  let m;
  if ((m = l.match(/^(#{1,4}) (.*)/))) { h.push(`<h${m[1].length}>${inl(m[2])}</h${m[1].length}>`); i++; continue; }
  if (/^---+$/.test(l)) { h.push('<hr>'); i++; continue; }
  if (/^>/.test(l)) { let b=[]; while(i<L.length && /^>/.test(L[i])) b.push(L[i++].replace(/^> ?/,'')); h.push('<blockquote>'+b.filter(x=>x).map(x=>'<p>'+inl(x)+'</p>').join('')+'</blockquote>'); continue; }
  if (/^\|/.test(l) && /^\|[-| :]+\|$/.test(L[i+1]||'')) {
    const cells = r => r.replace(/^\||\|$/g,'').split('|').map(c=>c.trim());
    let t = '<table><thead><tr>'+cells(l).map(c=>'<th>'+inl(c)+'</th>').join('')+'</tr></thead><tbody>'; i+=2;
    while(i<L.length && /^\|/.test(L[i])) t += '<tr>'+cells(L[i++]).map(c=>'<td>'+inl(c)+'</td>').join('')+'</tr>';
    h.push(t+'</tbody></table>'); continue; }
  if (/^(- |\d+\. )/.test(l)) { const ord=/^\d/.test(l); let b=[]; while(i<L.length && /^(- |\d+\. )/.test(L[i])) b.push('<li>'+inl(L[i++].replace(/^(- |\d+\. )/,''))+'</li>'); h.push((ord?'<ol>':'<ul>')+b.join('')+(ord?'</ol>':'</ul>')); continue; }
  if (l.trim()==='') { i++; continue; }
  h.push('<p>'+inl(l)+'</p>'); i++;
}
const css = `@page{size:A4;margin:16mm 14mm}body{font:10.5pt/1.45 "Segoe UI",Arial,sans-serif;color:#1d2433}h1{font-size:20pt;color:#0f4c3a;margin:0 0 4px}h2{font-size:14pt;color:#0f4c3a;border-bottom:2px solid #d9e6e0;padding-bottom:3px;margin-top:22px;page-break-after:avoid}h3{font-size:12pt;margin:16px 0 4px;page-break-after:avoid;color:#14604a}table{border-collapse:collapse;width:100%;margin:8px 0;font-size:9.5pt;page-break-inside:auto}tr{page-break-inside:avoid}th{background:#e8f1ed;text-align:left}th,td{border:1px solid #cdd8d3;padding:4px 7px;vertical-align:top}blockquote{margin:10px 0;padding:6px 12px;background:#f3f7f5;border-left:4px solid #0f4c3a}blockquote p{margin:4px 0}pre{background:#f4f4f4;padding:8px;font-size:7.6pt;line-height:1.25;overflow:hidden;white-space:pre}code{background:#f1f1f1;padding:0 3px;font-size:9pt}hr{border:0;border-top:1px solid #d9e6e0;margin:14px 0}del{color:#777}li{margin:2px 0}`;
fs.writeFileSync(salida, `<!doctype html><html lang="es"><head><meta charset="utf-8"><title>Recorrido de una persona que ingresa a Trianon</title><style>${css}</style></head><body>${h.join('\n')}</body></html>`);
