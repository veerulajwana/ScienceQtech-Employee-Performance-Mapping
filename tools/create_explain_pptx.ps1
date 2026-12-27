Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.IO.Compression.FileSystem

$outputPng = Join-Path (Get-Location) 'docs\explain-plan-illustrative.png'
$outputPptx = Join-Path (Get-Location) 'ScienceQtech_EXPLAIN_Indexing.pptx'
$buildDir = Join-Path (Get-Location) '.pptx_build'
if (Test-Path -LiteralPath $buildDir) { Remove-Item -LiteralPath $buildDir -Recurse -Force }
New-Item -ItemType Directory -Force -Path $buildDir | Out-Null

$width = 1920
$height = 1080
$bmp = New-Object System.Drawing.Bitmap($width, $height)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::ClearTypeGridFit
$g.Clear([System.Drawing.Color]::FromArgb(12, 22, 38))

function New-Font([float]$size, [System.Drawing.FontStyle]$style = [System.Drawing.FontStyle]::Regular) {
    return New-Object System.Drawing.Font('Segoe UI', $size, $style, [System.Drawing.GraphicsUnit]::Pixel)
}
function Draw-Text([string]$text, [float]$x, [float]$y, [float]$size, [System.Drawing.Color]$color, [System.Drawing.FontStyle]$style = [System.Drawing.FontStyle]::Regular) {
    $font = New-Font $size $style
    $brush = New-Object System.Drawing.SolidBrush($color)
    $script:g.DrawString($text, $font, $brush, $x, $y)
    $brush.Dispose(); $font.Dispose()
}
function Draw-Box([int]$x, [int]$y, [int]$w, [int]$h, [System.Drawing.Color]$fill, [int]$radius = 18) {
    $brush = New-Object System.Drawing.SolidBrush($fill)
    $script:g.FillRoundedRectangle($brush, $x, $y, $w, $h, $radius)
    $brush.Dispose()
}

# Add rounded-rectangle support to Graphics through direct path drawing.
function Fill-Card([int]$x, [int]$y, [int]$w, [int]$h, [System.Drawing.Color]$color, [int]$radius = 22) {
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $radius * 2
    $path.AddArc($x, $y, $d, $d, 180, 90)
    $path.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $path.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
    $path.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $path.CloseFigure()
    $brush = New-Object System.Drawing.SolidBrush($color)
    $script:g.FillPath($brush, $path)
    $brush.Dispose(); $path.Dispose()
}

Draw-Text 'SCIENCEQTECH  |  EMPLOYEE PERFORMANCE MAPPING' 80 48 23 ([System.Drawing.Color]::FromArgb(120, 193, 255)) ([System.Drawing.FontStyle]::Bold)
Draw-Text 'EXPLAIN the Eric lookup' 78 96 62 ([System.Drawing.Color]::White) ([System.Drawing.FontStyle]::Bold)
Draw-Text 'Indexing demonstration  |  MySQL 8.0' 82 173 28 ([System.Drawing.Color]::FromArgb(177, 193, 214))

Fill-Card 80 238 1760 132 ([System.Drawing.Color]::FromArgb(22, 37, 57)) 16
Draw-Text 'QUERY' 108 257 18 ([System.Drawing.Color]::FromArgb(120, 193, 255)) ([System.Drawing.FontStyle]::Bold)
Draw-Text "SELECT EMP_ID, FIRST_NAME, LAST_NAME, ROLE, DEPT`nFROM emp_record_table`nWHERE FIRST_NAME = 'Eric';" 108 281 21 ([System.Drawing.Color]::FromArgb(239, 244, 250))

Fill-Card 80 380 1110 535 ([System.Drawing.Color]::FromArgb(24, 36, 51)) 18
Draw-Text 'EXPLAIN RESULT GRID' 110 402 25 ([System.Drawing.Color]::White) ([System.Drawing.FontStyle]::Bold)
Draw-Text 'Illustrative layout - replace with a capture from your MySQL instance' 110 440 19 ([System.Drawing.Color]::FromArgb(255, 191, 112))

$gridX = 108; $gridY = 492
$cols = @(@('id',62),@('select_type',135),@('table',180),@('type',100),@('possible_keys',175),@('key',105),@('rows',88),@('Extra',220))
$headers = @('id','select_type','table','type','possible_keys','key','rows','Extra')
$vals = @('1','SIMPLE','emp_record_table','ALL','NULL','NULL','19','Using where')
$x = $gridX
for ($i=0; $i -lt $cols.Count; $i++) {
    $w = $cols[$i][1]
    $g.FillRectangle((New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(47, 65, 84))), $x, $gridY, $w, 48)
    Draw-Text $headers[$i] ($x + 8) ($gridY + 13) 16 ([System.Drawing.Color]::White) ([System.Drawing.FontStyle]::Bold)
    $x += $w
}
$x = $gridX
for ($i=0; $i -lt $cols.Count; $i++) {
    $w = $cols[$i][1]
    $g.FillRectangle((New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(242, 246, 250))), $x, ($gridY + 48), $w, 55)
    $g.DrawRectangle((New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(211, 220, 230), 1)), $x, ($gridY + 48), $w, 55)
    Draw-Text $vals[$i] ($x + 8) ($gridY + 65) 16 ([System.Drawing.Color]::FromArgb(34, 45, 57))
    $x += $w
}
Draw-Text 'Small-table baseline: a scan may be cheaper than an index lookup.' 110 616 20 ([System.Drawing.Color]::FromArgb(212, 224, 237))
Draw-Text 'Estimated rows are optimizer-dependent; confirm them on the loaded database.' 110 653 18 ([System.Drawing.Color]::FromArgb(177, 193, 214))

Fill-Card 1220 380 620 535 ([System.Drawing.Color]::FromArgb(22, 37, 57)) 18
Draw-Text 'INDEX STEP' 1250 410 25 ([System.Drawing.Color]::FromArgb(120, 193, 255)) ([System.Drawing.FontStyle]::Bold)
Draw-Text "CREATE INDEX idx_emp_first_name`nON emp_record_table (FIRST_NAME);" 1250 463 21 ([System.Drawing.Color]::White)
Draw-Text 'Then run the same EXPLAIN again.' 1250 548 21 ([System.Drawing.Color]::FromArgb(213, 226, 240))
Draw-Text 'Compare:' 1250 610 20 ([System.Drawing.Color]::FromArgb(120, 193, 255)) ([System.Drawing.FontStyle]::Bold)
Draw-Text '- possible_keys' 1250 650 20 ([System.Drawing.Color]::FromArgb(239, 244, 250))
Draw-Text '- key actually selected' 1250 684 20 ([System.Drawing.Color]::FromArgb(239, 244, 250))
Draw-Text '- access type and estimated rows' 1250 718 20 ([System.Drawing.Color]::FromArgb(239, 244, 250))
Draw-Text 'A small 19-row table can still use a full scan after indexing.' 1250 766 19 ([System.Drawing.Color]::FromArgb(255, 191, 112))

Draw-Text "EXPLAIN SELECT EMP_ID, FIRST_NAME, LAST_NAME, ROLE, DEPT FROM emp_record_table WHERE FIRST_NAME = 'Eric';" 82 951 18 ([System.Drawing.Color]::FromArgb(160, 178, 199))
Draw-Text 'Plan values above are illustrative, not a database capture.' 82 1000 20 ([System.Drawing.Color]::FromArgb(255, 191, 112)) ([System.Drawing.FontStyle]::Bold)

$bmp.Save($outputPng, [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()

# Minimal Open XML PowerPoint: a single 16:9 slide containing the plan visual.
$entries = @{
'[Content_Types].xml' = @'
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Default Extension="png" ContentType="image/png"/><Override PartName="/ppt/presentation.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.presentation.main+xml"/><Override PartName="/ppt/slides/slide1.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slide+xml"/><Override PartName="/ppt/slideLayouts/slideLayout1.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slideLayout+xml"/><Override PartName="/ppt/slideMasters/slideMaster1.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slideMaster+xml"/><Override PartName="/ppt/theme/theme1.xml" ContentType="application/vnd.openxmlformats-officedocument.theme+xml"/></Types>
'@
'_rels/.rels' = @'
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="ppt/presentation.xml"/></Relationships>
'@
'ppt/presentation.xml' = @'
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<p:presentation xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main"><p:sldMasterIdLst><p:sldMasterId id="2147483648" r:id="rId1"/></p:sldMasterIdLst><p:sldIdLst><p:sldId id="256" r:id="rId2"/></p:sldIdLst><p:sldSz cx="12192000" cy="6858000" type="screen16x9"/><p:notesSz cx="6858000" cy="9144000"/></p:presentation>
'@
'ppt/_rels/presentation.xml.rels' = @'
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideMaster" Target="slideMasters/slideMaster1.xml"/><Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slide" Target="slides/slide1.xml"/></Relationships>
'@
'ppt/slides/slide1.xml' = @'
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<p:sld xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main"><p:cSld><p:spTree><p:nvGrpSpPr><p:cNvPr id="1" name=""/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr><p:grpSpPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="0" cy="0"/><a:chOff x="0" y="0"/><a:chExt cx="0" cy="0"/></a:xfrm></p:grpSpPr><p:pic><p:nvPicPr><p:cNvPr id="2" name="EXPLAIN visual"/><p:cNvPicPr><a:picLocks noChangeAspect="1"/></p:cNvPicPr><p:nvPr/></p:nvPicPr><p:blipFill><a:blip r:embed="rId2"/><a:stretch><a:fillRect/></a:stretch></p:blipFill><p:spPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="12192000" cy="6858000"/></a:xfrm><a:prstGeom prst="rect"><a:avLst/></a:prstGeom></p:spPr></p:pic></p:spTree></p:cSld><p:clrMapOvr><a:masterClrMapping/></p:clrMapOvr></p:sld>
'@
'ppt/slides/_rels/slide1.xml.rels' = @'
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideLayout" Target="../slideLayouts/slideLayout1.xml"/><Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="../media/explain-plan.png"/></Relationships>
'@
'ppt/slideLayouts/slideLayout1.xml' = @'
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<p:sldLayout xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main" type="blank" preserve="1"><p:cSld name="Blank"><p:spTree><p:nvGrpSpPr><p:cNvPr id="1" name=""/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr><p:grpSpPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="0" cy="0"/><a:chOff x="0" y="0"/><a:chExt cx="0" cy="0"/></a:xfrm></p:grpSpPr></p:spTree></p:cSld><p:clrMapOvr><a:masterClrMapping/></p:clrMapOvr></p:sldLayout>
'@
'ppt/slideLayouts/_rels/slideLayout1.xml.rels' = @'
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideMaster" Target="../slideMasters/slideMaster1.xml"/></Relationships>
'@
'ppt/slideMasters/slideMaster1.xml' = @'
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<p:sldMaster xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main"><p:cSld><p:spTree><p:nvGrpSpPr><p:cNvPr id="1" name=""/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr><p:grpSpPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="0" cy="0"/><a:chOff x="0" y="0"/><a:chExt cx="0" cy="0"/></a:xfrm></p:grpSpPr></p:spTree></p:cSld><p:clrMap accent1="accent1" accent2="accent2" accent3="accent3" accent4="accent4" accent5="accent5" accent6="accent6" bg1="lt1" bg2="lt2" tx1="dk1" tx2="dk2" hlink="hlink" folHlink="folHlink"/><p:sldLayoutIdLst><p:sldLayoutId id="1" r:id="rId1"/></p:sldLayoutIdLst><p:txStyles><p:titleStyle/><p:bodyStyle/><p:otherStyle/></p:txStyles></p:sldMaster>
'@
'ppt/slideMasters/_rels/slideMaster1.xml.rels' = @'
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideLayout" Target="../slideLayouts/slideLayout1.xml"/><Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/theme" Target="../theme/theme1.xml"/></Relationships>
'@
'ppt/theme/theme1.xml' = @'
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<a:theme xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" name="ScienceQtech"><a:themeElements><a:clrScheme name="Default"><a:dk1><a:srgbClr val="000000"/></a:dk1><a:lt1><a:srgbClr val="FFFFFF"/></a:lt1><a:dk2><a:srgbClr val="0C1626"/></a:dk2><a:lt2><a:srgbClr val="F2F6FA"/></a:lt2><a:accent1><a:srgbClr val="78C1FF"/></a:accent1><a:accent2><a:srgbClr val="FFBF70"/></a:accent2><a:accent3><a:srgbClr val="4D6F91"/></a:accent3><a:accent4><a:srgbClr val="6EB7A1"/></a:accent4><a:accent5><a:srgbClr val="B7C1D6"/></a:accent5><a:accent6><a:srgbClr val="FFFFFF"/></a:accent6><a:hlink><a:srgbClr val="78C1FF"/></a:hlink><a:folHlink><a:srgbClr val="B7C1D6"/></a:folHlink></a:clrScheme><a:fontScheme name="Default"><a:majorFont><a:latin typeface="Segoe UI"/></a:majorFont><a:minorFont><a:latin typeface="Segoe UI"/></a:minorFont></a:fontScheme><a:fmtScheme name="Default"><a:fillStyleLst><a:solidFill><a:schemeClr val="phClr"/></a:solidFill></a:fillStyleLst><a:lnStyleLst><a:ln w="6350"><a:solidFill><a:schemeClr val="phClr"/></a:solidFill></a:ln></a:lnStyleLst><a:effectStyleLst><a:effectStyle><a:effectLst/></a:effectStyle></a:effectStyleLst><a:bgFillStyleLst><a:solidFill><a:schemeClr val="phClr"/></a:solidFill></a:bgFillStyleLst></a:fmtScheme></a:themeElements></a:theme>
'@
}

foreach ($entry in $entries.GetEnumerator()) {
    $path = Join-Path $buildDir $entry.Key
    $parent = Split-Path -Parent $path
    if ($parent -and !(Test-Path -LiteralPath $parent)) { New-Item -ItemType Directory -Force -Path $parent | Out-Null }
    [System.IO.File]::WriteAllText($path, $entry.Value, [System.Text.UTF8Encoding]::new($false))
}
$mediaDir = Join-Path $buildDir 'ppt\media'
New-Item -ItemType Directory -Force -Path $mediaDir | Out-Null
Copy-Item -LiteralPath $outputPng -Destination (Join-Path $mediaDir 'explain-plan.png')
if (Test-Path -LiteralPath $outputPptx) { Remove-Item -LiteralPath $outputPptx -Force }
[System.IO.Compression.ZipFile]::CreateFromDirectory($buildDir, $outputPptx)
Remove-Item -LiteralPath $buildDir -Recurse -Force
Write-Output "Created $outputPptx"
