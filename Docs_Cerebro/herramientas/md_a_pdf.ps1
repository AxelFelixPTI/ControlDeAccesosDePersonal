<#
 md_a_pdf.ps1 - Convierte un .md a PDF (Markdown -> HTML con md_a_html.mjs -> Chrome sin ventana).
 Uso:  .\Docs_Cerebro\herramientas\md_a_pdf.ps1 -Entrada Docs_Documentacion\RECORRIDO_PROCESO_ACCESO_PERSONAS.md
 Requiere Node y Chrome (o Edge). Salida: mismo nombre con extension .pdf, junto al .md.
#>
param([Parameter(Mandatory = $true)][string]$Entrada)
$ErrorActionPreference = 'Stop'
$md  = (Resolve-Path $Entrada).Path
$pdf = [IO.Path]::ChangeExtension($md, '.pdf')
$tmp = Join-Path $env:TEMP ('md_a_pdf_' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tmp | Out-Null
$html = Join-Path $tmp 'doc.html'
node (Join-Path $PSScriptRoot 'md_a_html.mjs') $md $html
$chrome = 'C:\Program Files\Google\Chrome\Application\chrome.exe'
if (-not (Test-Path $chrome)) { $chrome = 'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe' }
$url = 'file:///' + ($html -replace '\\', '/')
$ErrorActionPreference = 'Continue'   # Chrome escribe avisos en stderr que no son errores
& $chrome --headless=new --disable-gpu --no-pdf-header-footer "--user-data-dir=$tmp\perfil" "--print-to-pdf=$tmp\salida.pdf" $url 2>&1 | Out-Null
$ErrorActionPreference = 'Stop'
Start-Sleep 2
if (-not (Test-Path "$tmp\salida.pdf")) { throw 'Chrome no genero el PDF' }
Copy-Item "$tmp\salida.pdf" $pdf -Force
Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
"PDF: $pdf"
