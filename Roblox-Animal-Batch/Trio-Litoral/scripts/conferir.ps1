
param([string]$Root=(Split-Path -Parent $PSScriptRoot))
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
$rows=@(
    [pscustomobject]@{id='a001';name='Vaca';en='Cow';take='v03';idle='Acena com a cabeça, mexe as orelhas e balança a cauda.'},
    [pscustomobject]@{id='a002';name='Tubarão';en='Shark';take='v02';idle='Inclina as nadadeiras e faz uma curva com a cauda.'},
    [pscustomobject]@{id='a003';name='Dragão bebê roxo';en='BabyDragon';take='v02';idle='Se encolhe, bate as asas e levanta por um instante.'}
)
$expected='pet.blend','StudHeight.png','StudNormal.png','icon.png','front.png','side.png','back.png','three-quarter.png','peak.png','audit.json'
$scripts='build_trio.py','petkit.py','studs.py','verificar_blend.py','conferir.ps1'
$missing=[Collections.Generic.List[string]]::new()
foreach($r in $rows){foreach($f in $expected){$d=Join-Path $Root "$($r.id)\$($r.take)\$f";if(!(Test-Path -LiteralPath $d -PathType Leaf) -or (Get-Item -LiteralPath $d).Length -eq 0){$missing.Add("$($r.id)/$($r.take)/$f")}}}
foreach($f in $scripts){if(!(Test-Path -LiteralPath (Join-Path $Root "scripts\$f") -PathType Leaf)){$missing.Add("scripts/$f")}}
if($missing.Count){$missing | Set-Content -LiteralPath (Join-Path $Root 'arquivos-faltando.txt') -Encoding utf8;throw ($missing -join ', ')}
function Color($h){[Drawing.ColorTranslator]::FromHtml($h)}
function Brush($h){[Drawing.SolidBrush]::new((Color $h))}
function Font($name,$n,$style='Regular'){[Drawing.Font]::new($name,$n,[Drawing.FontStyle]::$style,[Drawing.GraphicsUnit]::Pixel)}
function Box($g,$file,$x,$y,$w,$h){
    $img=[Drawing.Image]::FromFile($file)
    try{$g.DrawImage($img,[Drawing.Rectangle]::new($x,$y,$w,$h))}finally{$img.Dispose()}
}
$report=@()
$csv=Import-Csv -LiteralPath (Join-Path $Root 'roster.csv')
if($csv.Count -ne 3 -or (@($csv.id | Sort-Object -Unique)).Count -ne 3 -or (Compare-Object $csv.id $rows.id)){throw 'Roster IDs differ from deliverables'}
$bmp=[Drawing.Bitmap]::new(1200,636)
$small=[Drawing.Bitmap]::new(360,120)
$g=[Drawing.Graphics]::FromImage($bmp);$sg=[Drawing.Graphics]::FromImage($small)
$paper=Brush '#F3EEDE';$muted=Brush '#9BB8C5';$tag=Brush '#FFD783';$card=Brush '#20374B'
$H=Font 'Segoe UI' 38 'Bold';$S=Font 'Segoe UI' 15;$N=Font 'Segoe UI' 24 'Bold';$T=Font 'Consolas' 14
$g.TextRenderingHint='AntiAliasGridFit';$g.InterpolationMode='HighQualityBicubic'
$g.Clear((Color '#112435'));$sg.Clear((Color '#20374B'))
$g.DrawString('TRIO DO LITORAL', $H,$paper,35,21)
$g.DrawString('ROBLOX  /  MODELOS NO BLENDER  /  SEM EFEITOS', $T,$muted,39,75)
for($j=0;$j -lt 3;$j++){
    $r=$rows[$j];$x=36+$j*380
    $p=Join-Path $Root "$($r.id)\$($r.take)"
    $icon=Join-Path $p 'icon.png';$img=[Drawing.Bitmap]::new($icon)
    try{if($img.Width -ne 96 -or $img.Height -ne 96 -or $img.GetPixel(0,0).A -ne 0){throw "Invalid transparent icon: $($r.id)"}}finally{$img.Dispose()}
    $a=Get-Content -Raw -LiteralPath (Join-Path $p 'audit.json') | ConvertFrom-Json
    $b=Get-Content -Raw -LiteralPath (Join-Path $p 'reopen.json') | ConvertFrom-Json
    if(!$a.passed -or $a.triangles -ne $b.triangles -or $b.loop_delta -gt .0001 -or $b.frame_end -ne 144 -or !$b.packed_studs){throw "Invalid Blender check: $($r.id)"}
    $report+=[pscustomobject]@{id=$r.id;species=$r.en;folder="$($r.id)/$($r.take)";triangles=$a.triangles;missing_files=@();seam_delta=$b.loop_delta;icon_px=96;idle=$r.idle}
    $g.FillRectangle($card,$x,116,368,468)
    Box $g (Join-Path $p 'three-quarter.png') ($x+9) 124 350 350
    Box $g $icon ($x+253) 480 96 96
    $g.DrawString($r.id.ToUpper(),$T,$tag,$x+17,488)
    $g.DrawString($r.name,$N,$paper,$x+15,516)
    $g.DrawString("$($a.triangles) tris   6 s",$T,$muted,$x+17,551)
    Box $sg $icon (12+120*$j) 12 96 96
    $record=$csv | Where-Object id -eq $r.id
    $record.status='verified'
    $record.output_folder="$($r.id)/$($r.take)"
}
$g.DrawString('Vistas 3/4 e ícones no tamanho real de 96 px.', $S,$muted,39,599)
$bmp.Save((Join-Path $Root 'Folha_de_contato.png'),[Drawing.Imaging.ImageFormat]::Png)
$small.Save((Join-Path $Root 'Comparacao_96px_sem_rotulos.png'),[Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose();$small.Dispose();$g.Dispose();$sg.Dispose()
$csv | Export-Csv -NoTypeInformation -LiteralPath (Join-Path $Root 'roster.csv') -Encoding utf8
[pscustomobject]@{expected=3;verified=$report.Count;missing_files=@();assets=$report} | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $Root 'verificacao.json') -Encoding utf8
$report | Format-Table id,folder,triangles,seam_delta

