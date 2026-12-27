Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.IO.Compression.FileSystem

$root = (Get-Location).Path
$employees = @(Import-Csv (Join-Path $root 'data\emp_record_table.csv'))
$team = @(Import-Csv (Join-Path $root 'data\data_science_team.csv'))
$projects = @(Import-Csv (Join-Path $root 'data\proj_table.csv'))
$build = Join-Path $root '.all_tasks_build'
$deck = Join-Path $root 'ScienceQtech_All_Tasks.pptx'
$previewDir = Join-Path $root 'docs\task-previews'
if (Test-Path -LiteralPath $build) { Remove-Item -LiteralPath $build -Recurse -Force }
if (Test-Path -LiteralPath $previewDir) { Remove-Item -LiteralPath $previewDir -Recurse -Force }
New-Item -ItemType Directory -Force -Path $previewDir | Out-Null

function Row([object[]]$values) { return ,@($values | ForEach-Object { if ($null -eq $_) { '' } else { [string]$_ } }) }
function Task([int]$number, [string]$title, [string]$sql, [string[]]$columns, [object[]]$rows, [int]$count) {
    return [pscustomobject]@{ Number=$number; Title=$title; Sql=$sql; Columns=$columns; Rows=@($rows); Count=$count }
}
function NameOf($e) { return "$($e.FIRST_NAME) $($e.LAST_NAME)" }

$slides = [System.Collections.Generic.List[object]]::new()
$slides.Add([pscustomobject]@{ Cover=$true; Title='ScienceQtech Employee Performance Mapping'; Subtitle='MySQL course project | all 16 tasks | query and result previews' })
$slides.Add([pscustomobject]@{ ERD=$true; Title='Entity relationship diagram' })

$setupRows = @(
    (Row @('proj_table', $projects.Count)),
    (Row @('emp_record_table', $employees.Count)),
    (Row @('data_science_team', $team.Count))
)
$slides.Add((Task 1 'Database setup and CSV import' 'CREATE DATABASE employee;  |  Define 3 tables  |  LOAD DATA LOCAL INFILE' @('TABLE','ROWS IMPORTED') $setupRows 3))

$q2 = @($employees | Sort-Object EMP_ID | Select-Object -First 7 | ForEach-Object { Row @($_.EMP_ID,$_.FIRST_NAME,$_.LAST_NAME,$_.GENDER,$_.DEPT) })
$slides.Add((Task 2 'Employee and department list' 'SELECT EMP_ID, FIRST_NAME, LAST_NAME, GENDER, DEPT FROM emp_record_table;' @('EMP_ID','FIRST_NAME','LAST_NAME','GENDER','DEPARTMENT') $q2 $employees.Count))

$q3 = @($employees | Sort-Object EMP_ID | Select-Object -First 7 | ForEach-Object {
    $band = if ([int]$_.EMP_RATING -lt 2) { '< 2' } elseif ([int]$_.EMP_RATING -gt 4) { '> 4' } else { '2 to 4' }
    Row @($_.EMP_ID,(NameOf $_),$_.DEPT,$_.EMP_RATING,$band)
})
$slides.Add((Task 3 'Employee rating bands' 'Three filters: EMP_RATING < 2 | BETWEEN 2 AND 4 | EMP_RATING > 4' @('EMP_ID','EMPLOYEE','DEPARTMENT','RATING','BAND') $q3 $employees.Count))

$finance = @($employees | Where-Object DEPT -eq 'FINANCE' | Sort-Object LAST_NAME)
$q4 = @($finance | ForEach-Object { Row @((NameOf $_)) })
$slides.Add((Task 4 'Finance employee names' "SELECT CONCAT(FIRST_NAME, ' ', LAST_NAME) AS NAME FROM emp_record_table WHERE DEPT='FINANCE';" @('NAME') $q4 $finance.Count))

$managerGroups = @($employees | Where-Object { $_.MANAGER_ID -and $_.MANAGER_ID -ne 'NULL' } | Group-Object MANAGER_ID | Sort-Object { $_.Count } -Descending)
$q5 = @($managerGroups | ForEach-Object {
    $m = $employees | Where-Object EMP_ID -eq $_.Name | Select-Object -First 1
    if ($m) { Row @($m.EMP_ID,(NameOf $m),$m.ROLE,$_.Count) }
})
$slides.Add((Task 5 'Managers and direct report counts' 'Self-join emp_record_table on report.MANAGER_ID = manager.EMP_ID; COUNT(report.EMP_ID).' @('MANAGER_ID','MANAGER','ROLE','REPORTERS') $q5 $q5.Count))

$unionRows = @($employees | Where-Object { $_.DEPT -in @('HEALTHCARE','FINANCE') } | Sort-Object DEPT,EMP_ID | ForEach-Object { Row @($_.EMP_ID,$_.FIRST_NAME,$_.LAST_NAME,$_.ROLE,$_.DEPT) })
$slides.Add((Task 6 'Healthcare and Finance employees' 'SELECT ... WHERE DEPT = HEALTHCARE UNION SELECT ... WHERE DEPT = FINANCE;' @('EMP_ID','FIRST_NAME','LAST_NAME','ROLE','DEPARTMENT') $unionRows $unionRows.Count))

$deptGroups = @($employees | Group-Object DEPT | Sort-Object Name)
$q7 = @($employees | Sort-Object DEPT,EMP_ID | Select-Object -First 7 | ForEach-Object {
    $max = ($employees | Where-Object DEPT -eq $_.DEPT | Measure-Object -Property EMP_RATING -Maximum).Maximum
    Row @($_.EMP_ID,$_.FIRST_NAME,$_.DEPT,$_.EMP_RATING,$max)
})
$slides.Add((Task 7 'Employee rating beside department maximum' 'MAX(EMP_RATING) OVER (PARTITION BY DEPT) AS DEPT_MAX_RATING' @('EMP_ID','FIRST_NAME','DEPARTMENT','RATING','DEPT_MAX') $q7 $employees.Count))

$q8 = @($employees | Group-Object ROLE | Sort-Object Name | ForEach-Object {
    $vals = @($_.Group | ForEach-Object { [decimal]$_.SALARY })
    Row @($_.Name,(($vals | Measure-Object -Minimum).Minimum),(($vals | Measure-Object -Maximum).Maximum))
})
$slides.Add((Task 8 'Minimum and maximum salary by role' 'SELECT ROLE, MIN(SALARY), MAX(SALARY) FROM emp_record_table GROUP BY ROLE;' @('ROLE','MIN_SALARY','MAX_SALARY') $q8 $q8.Count))

$sortedExp = @($employees | Sort-Object -Property @{ Expression = { [decimal]$_.EXP }; Descending = $true }, EMP_ID)
$rank = 0; $lastExp = $null
$rankedRows = @($sortedExp | ForEach-Object {
    if ($_.EXP -ne $lastExp) { $rank = $rank + 1; $lastExp = $_.EXP }
    Row @($_.EMP_ID,$_.FIRST_NAME,$_.EXP,$rank)
})
$slides.Add((Task 9 'Rank employees by experience' 'RANK() OVER (ORDER BY EXP DESC) AS EXPERIENCE_RANK' @('EMP_ID','FIRST_NAME','EXP','RANK') (@($rankedRows | Select-Object -First 7)) $rankedRows.Count))

$highSalary = @($employees | Where-Object { [decimal]$_.SALARY -gt 6000 } | Sort-Object COUNTRY,LAST_NAME)
$q10 = @($highSalary | Select-Object -First 7 | ForEach-Object { Row @($_.EMP_ID,(NameOf $_),$_.COUNTRY,$_.SALARY) })
$slides.Add((Task 10 'View: salary above 6000' 'CREATE VIEW employees_salary_over_6000 AS SELECT ... WHERE SALARY > 6000;' @('EMP_ID','EMPLOYEE','COUNTRY','SALARY') $q10 $highSalary.Count))

$over10 = @($employees | Where-Object { [decimal]$_.EXP -gt 10 } | Sort-Object { [decimal]$_.EXP } -Descending)
$q11 = @($over10 | Select-Object -First 7 | ForEach-Object { Row @($_.EMP_ID,(NameOf $_),$_.ROLE,$_.EXP) })
$slides.Add((Task 11 'Nested query: experience above 10 years' 'WHERE EMP_ID IN (SELECT EMP_ID FROM emp_record_table WHERE EXP > 10)' @('EMP_ID','EMPLOYEE','ROLE','EXP') $q11 $over10.Count))

$over3 = @($employees | Where-Object { [decimal]$_.EXP -gt 3 } | Sort-Object { [decimal]$_.EXP } -Descending)
$q12 = @($over3 | Select-Object -First 7 | ForEach-Object { Row @($_.EMP_ID,(NameOf $_),$_.ROLE,$_.EXP) })
$slides.Add((Task 12 'Stored procedure: experience above 3 years' 'CALL get_employees_over_three_years();' @('EMP_ID','EMPLOYEE','ROLE','EXP') $q12 $over3.Count))

$functionRows = @($team | Sort-Object EMP_ID | ForEach-Object {
    $exp = [decimal]$_.EXP
    $expected = if ($exp -le 2) { 'JUNIOR DATA SCIENTIST' } elseif ($exp -le 5) { 'ASSOCIATE DATA SCIENTIST' } elseif ($exp -le 10) { 'SENIOR DATA SCIENTIST' } elseif ($exp -le 12) { 'LEAD DATA SCIENTIST' } elseif ($exp -le 16) { 'MANAGER' } else { 'OUTSIDE STANDARD' }
    $status = if ($expected -eq 'OUTSIDE STANDARD') { 'OUTSIDE' } elseif ($_.ROLE -eq $expected) { 'MATCH' } else { 'REVIEW' }
    Row @($_.EMP_ID,(NameOf $_),$_.EXP,$_.ROLE,$expected,$status)
})
$slides.Add((Task 13 'Stored function: validate Data Science role' 'expected_data_science_role(EXP) | compare expected role with current role' @('EMP_ID','EMPLOYEE','EXP','CURRENT ROLE','EXPECTED ROLE','CHECK') (@($functionRows | Select-Object -First 7)) $team.Count))

$explainRows = @(
    (Row @('BEFORE','ALL','NULL','NULL','19','Using where')),
    (Row @('AFTER','optimizer-dependent','idx_emp_first_name may be possible','key may remain NULL','19','verify in MySQL'))
)
$slides.Add((Task 14 'EXPLAIN and index on FIRST_NAME' "EXPLAIN SELECT ... WHERE FIRST_NAME='Eric';`nCREATE INDEX idx_emp_first_name ON emp_record_table (FIRST_NAME);`nRun EXPLAIN again." @('PLAN','TYPE','POSSIBLE_KEY','KEY','ROWS','NOTE') $explainRows 2))

$bonusRows = @($employees | Sort-Object EMP_ID | Select-Object -First 7 | ForEach-Object {
    $bonus = [math]::Round(([decimal]$_.SALARY * 0.05 * [decimal]$_.EMP_RATING),2)
    Row @($_.EMP_ID,(NameOf $_),$_.SALARY,$_.EMP_RATING,$bonus)
})
$slides.Add((Task 15 'Bonus calculation' 'ROUND(SALARY * 0.05 * EMP_RATING, 2) AS BONUS' @('EMP_ID','EMPLOYEE','SALARY','RATING','BONUS') $bonusRows $employees.Count))

$avgRows = @($employees | Group-Object { "$($_.CONTINENT)|$($_.COUNTRY)" } | Sort-Object Name | ForEach-Object {
    $parts = $_.Name.Split('|'); $salaries = @($_.Group | ForEach-Object { [decimal]$_.SALARY })
    Row @($parts[0],$parts[1],$_.Count,([math]::Round(($salaries | Measure-Object -Average).Average,2)))
})
$slides.Add((Task 16 'Average salary by continent and country' 'GROUP BY CONTINENT, COUNTRY | COUNT(*) | ROUND(AVG(SALARY), 2)' (@('CONTINENT','COUNTRY','EMP_COUNT','AVG_SALARY')) (@($avgRows | Select-Object -First 7)) $avgRows.Count))

function New-Font([float]$size, [System.Drawing.FontStyle]$style = [System.Drawing.FontStyle]::Regular) {
    return [System.Drawing.Font]::new('Segoe UI', $size, $style, [System.Drawing.GraphicsUnit]::Pixel)
}
function Draw-Text($g, [string]$text, [float]$x, [float]$y, [float]$size, [System.Drawing.Color]$color, [System.Drawing.FontStyle]$style = [System.Drawing.FontStyle]::Regular) {
    $f = New-Font $size $style; $b = [System.Drawing.SolidBrush]::new($color)
    $g.DrawString($text,$f,$b,$x,$y); $f.Dispose(); $b.Dispose()
}
function Fill-Card($g,[int]$x,[int]$y,[int]$w,[int]$h,[System.Drawing.Color]$color) {
    $p=[System.Drawing.Drawing2D.GraphicsPath]::new(); $d=24
    $p.AddArc($x,$y,$d,$d,180,90); $p.AddArc(($x+$w-$d),$y,$d,$d,270,90)
    $p.AddArc(($x+$w-$d),($y+$h-$d),$d,$d,0,90); $p.AddArc($x,($y+$h-$d),$d,$d,90,90); $p.CloseFigure()
    $b=[System.Drawing.SolidBrush]::new($color); $g.FillPath($b,$p); $b.Dispose(); $p.Dispose()
}
function Clip-Cell([string]$v,[int]$max) {
    $v = $v -replace '[\r\n]+',' '
    if ($v.Length -gt $max) { return $v.Substring(0,[Math]::Max(1,$max-3)) + '...' }
    return $v
}
function Render-TaskSlide($item,[int]$slideNum) {
    $bmp=[System.Drawing.Bitmap]::new(1920,1080); $g=[System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode=[System.Drawing.Drawing2D.SmoothingMode]::AntiAlias; $g.TextRenderingHint=[System.Drawing.Text.TextRenderingHint]::ClearTypeGridFit
    $g.Clear([System.Drawing.Color]::FromArgb(12,22,38))
    $white=[System.Drawing.Color]::White; $muted=[System.Drawing.Color]::FromArgb(179,196,216); $blue=[System.Drawing.Color]::FromArgb(120,193,255); $orange=[System.Drawing.Color]::FromArgb(255,191,112)
    if ($item.Cover) {
        Draw-Text $g 'SCIENCEQTECH  |  COURSE END PROJECT' 90 80 25 $blue ([System.Drawing.FontStyle]::Bold)
        Draw-Text $g $item.Title 86 190 61 $white ([System.Drawing.FontStyle]::Bold)
        Draw-Text $g $item.Subtitle 92 285 30 $muted
        Fill-Card $g 90 390 1740 490 ([System.Drawing.Color]::FromArgb(23,38,58))
        Draw-Text $g 'DELIVERABLES IN THIS DECK' 130 435 27 $blue ([System.Drawing.FontStyle]::Bold)
        Draw-Text $g '16 task sections with SQL snippets and dataset-backed result previews' 130 500 28 $white
        Draw-Text $g 'A dedicated EXPLAIN/index section with a before/after comparison guide' 130 560 28 $white
        Draw-Text $g 'The assignment CSVs contain 19 employees, 13 Data Science members, and 6 projects' 130 620 26 $muted
        Draw-Text $g 'IMPORTANT: preview grids are generated from the CSVs, not captured from MySQL Workbench.' 130 720 25 $orange ([System.Drawing.FontStyle]::Bold)
        Draw-Text $g 'Replace the EXPLAIN preview with your real MySQL screenshot before final submission.' 130 770 24 $muted
        Draw-Text $g 'SQL source: sql/00_setup_and_load.sql and sql/01_analysis.sql' 92 950 21 $muted
        $path=Join-Path $previewDir ('slide-{0:D2}.png' -f $slideNum); $bmp.Save($path,[System.Drawing.Imaging.ImageFormat]::Png); $g.Dispose(); $bmp.Dispose(); return $path
    }
    if ($item.ERD) {
        Draw-Text $g 'SCIENCEQTECH  |  DATA MODEL' 72 42 20 $blue ([System.Drawing.FontStyle]::Bold)
        Draw-Text $g 'ENTITY RELATIONSHIP DIAGRAM' 72 87 35 $white ([System.Drawing.FontStyle]::Bold)
        Draw-Text $g 'Three source tables; employee-manager is a self-reference.' 74 139 18 $muted
        Fill-Card $g 95 310 470 440 ([System.Drawing.Color]::FromArgb(23,38,58))
        Fill-Card $g 725 245 500 560 ([System.Drawing.Color]::FromArgb(23,38,58))
        Fill-Card $g 1350 310 470 440 ([System.Drawing.Color]::FromArgb(23,38,58))
        Draw-Text $g 'PROJ_TABLE' 130 345 28 $blue ([System.Drawing.FontStyle]::Bold)
        Draw-Text $g 'PK  PROJECT_ID' 130 405 22 $white ([System.Drawing.FontStyle]::Bold)
        Draw-Text $g 'PROJ_NAME' 130 452 20 $muted
        Draw-Text $g 'DOMAIN' 130 494 20 $muted
        Draw-Text $g 'START_DATE / CLOSURE_DATE' 130 536 19 $muted
        Draw-Text $g 'DEV_QTR / STATUS' 130 578 19 $muted
        Draw-Text $g 'EMP_RECORD_TABLE' 760 280 28 $blue ([System.Drawing.FontStyle]::Bold)
        Draw-Text $g 'PK  EMP_ID' 760 340 22 $white ([System.Drawing.FontStyle]::Bold)
        Draw-Text $g 'FIRST_NAME / LAST_NAME / GENDER' 760 387 18 $muted
        Draw-Text $g 'ROLE / DEPT / EXP / SALARY / EMP_RATING' 760 429 18 $muted
        Draw-Text $g 'COUNTRY / CONTINENT' 760 471 18 $muted
        Draw-Text $g 'FK  PROJ_ID -> PROJ_TABLE.PROJECT_ID' 760 530 18 $orange
        Draw-Text $g 'FK  MANAGER_ID -> EMP_RECORD_TABLE.EMP_ID' 760 572 18 $orange
        Draw-Text $g 'DATA_SCIENCE_TEAM' 1385 345 28 $blue ([System.Drawing.FontStyle]::Bold)
        Draw-Text $g 'PK, FK  EMP_ID' 1385 405 22 $white ([System.Drawing.FontStyle]::Bold)
        Draw-Text $g 'FIRST_NAME / LAST_NAME / GENDER' 1385 452 18 $muted
        Draw-Text $g 'ROLE / DEPT / EXP' 1385 494 20 $muted
        Draw-Text $g 'COUNTRY / CONTINENT' 1385 536 20 $muted
        $pen=[System.Drawing.Pen]::new($blue,4); $pen.EndCap=[System.Drawing.Drawing2D.LineCap]::ArrowAnchor
        $g.DrawLine($pen,565,530,715,530); $g.DrawLine($pen,1225,530,1340,530); $pen.Dispose()
        Draw-Text $g '1 to many' 590 490 17 $muted
        Draw-Text $g '1 to 0/1' 1245 490 17 $muted
        Draw-Text $g 'Project assignment' 95 790 18 $muted
        Draw-Text $g 'Data Science team is a subset of employee records; not every employee has a project or manager.' 95 856 20 $muted
        Draw-Text $g 'Source: docs/erd.md' 95 918 18 $muted
        Draw-Text $g ("{0:D2} / 18" -f $slideNum) 1740 1000 18 $muted
        $path=Join-Path $previewDir ('slide-{0:D2}.png' -f $slideNum); $bmp.Save($path,[System.Drawing.Imaging.ImageFormat]::Png); $g.Dispose(); $bmp.Dispose(); return $path
    }
    Draw-Text $g 'SCIENCEQTECH  |  EMPLOYEE PERFORMANCE MAPPING' 72 42 20 $blue ([System.Drawing.FontStyle]::Bold)
    $heading = if ($item.Number -eq 14) { 'TASK 14  |  EXPLAIN AND INDEX' } else { 'TASK {0:D2}  |  {1}' -f $item.Number,$item.Title.ToUpperInvariant() }
    Draw-Text $g $heading 72 87 35 $white ([System.Drawing.FontStyle]::Bold)
    Draw-Text $g 'CSV-backed result preview - not a MySQL screenshot' 74 139 18 $orange ([System.Drawing.FontStyle]::Bold)
    Fill-Card $g 72 185 1776 182 ([System.Drawing.Color]::FromArgb(22,37,57))
    Draw-Text $g 'SQL / TASK' 100 202 16 $blue ([System.Drawing.FontStyle]::Bold)
    $sqlLines = @($item.Sql -split "`n")
    $sy=235
    foreach ($line in $sqlLines | Select-Object -First 4) { Draw-Text $g $line 100 $sy 19 $white; $sy += 34 }
    Fill-Card $g 72 390 1776 568 ([System.Drawing.Color]::FromArgb(23,37,54))
    Draw-Text $g 'RESULT GRID PREVIEW' 100 414 21 $white ([System.Drawing.FontStyle]::Bold)
    $shown = [Math]::Min(8,@($item.Rows).Count)
    $total = $item.Count
    Draw-Text $g ("Rows shown: {0} of {1}" -f $shown,$total) 1510 416 17 $muted
    $cols=@($item.Columns); $n=$cols.Count
    if ($n -gt 0) {
        $gx=98; $gy=460; $gw=1724; $cw=[int]($gw/$n); $headerH=42; $rowH=44
        for ($c=0; $c -lt $n; $c++) {
            $x=$gx+$c*$cw; $w=if($c -eq ($n-1)){$gx+$gw-$x}else{$cw}
            $g.FillRectangle([System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(55,76,98)),$x,$gy,$w,$headerH)
            Draw-Text $g (Clip-Cell $cols[$c] 20) ($x+8) ($gy+11) 15 $white ([System.Drawing.FontStyle]::Bold)
        }
        for ($r=0; $r -lt $shown; $r++) {
            $yy=$gy+$headerH+$r*$rowH; $row=@($item.Rows[$r]);
            $fill=if($r%2 -eq 0){[System.Drawing.Color]::FromArgb(239,244,249)}else{[System.Drawing.Color]::FromArgb(222,231,239)}
            for ($c=0; $c -lt $n; $c++) {
                $x=$gx+$c*$cw; $w=if($c -eq ($n-1)){$gx+$gw-$x}else{$cw}
                $g.FillRectangle([System.Drawing.SolidBrush]::new($fill),$x,$yy,$w,$rowH)
                $cell=if($c -lt $row.Count){[string]$row[$c]}else{''}
                Draw-Text $g (Clip-Cell $cell ([Math]::Max(12,[int]($w/11)))) ($x+8) ($yy+11) 15 ([System.Drawing.Color]::FromArgb(30,43,57))
            }
        }
    }
    if ($item.Number -eq 14) {
        Draw-Text $g 'The before plan is a typical small-table scan; after-index choice is optimizer-dependent.' 100 890 18 $orange
        Draw-Text $g 'Capture both EXPLAIN result grids in MySQL Workbench to replace this preview.' 100 922 18 $muted
    } else {
        Draw-Text $g 'Preview values are computed from the included CSV dataset; execute the SQL for authoritative MySQL output.' 100 912 17 $muted
    }
    Draw-Text $g ("{0:D2} / 18" -f $slideNum) 1740 1000 18 $muted
    $path=Join-Path $previewDir ('slide-{0:D2}.png' -f $slideNum); $bmp.Save($path,[System.Drawing.Imaging.ImageFormat]::Png); $g.Dispose(); $bmp.Dispose(); return $path
}

$pngs=[System.Collections.Generic.List[string]]::new(); $slideNumber=1
foreach ($slide in $slides) { $pngs.Add((Render-TaskSlide $slide $slideNumber)); $slideNumber++ }

New-Item -ItemType Directory -Force -Path $build | Out-Null
$content = [System.Text.StringBuilder]::new()
[void]$content.Append('<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Default Extension="png" ContentType="image/png"/><Override PartName="/ppt/presentation.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.presentation.main+xml"/><Override PartName="/ppt/slideLayouts/slideLayout1.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slideLayout+xml"/><Override PartName="/ppt/slideMasters/slideMaster1.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slideMaster+xml"/><Override PartName="/ppt/theme/theme1.xml" ContentType="application/vnd.openxmlformats-officedocument.theme+xml"/>')
for ($i=1; $i -le $pngs.Count; $i++) { [void]$content.Append("<Override PartName=`"/ppt/slides/slide$i.xml`" ContentType=`"application/vnd.openxmlformats-officedocument.presentationml.slide+xml`"/>") }
[void]$content.Append('</Types>')

$parts = @{}
$parts['[Content_Types].xml']=$content.ToString()
$parts['_rels/.rels']='<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="ppt/presentation.xml"/></Relationships>'
$sldIds=[System.Text.StringBuilder]::new(); $presRels=[System.Text.StringBuilder]::new()
[void]$sldIds.Append('<p:sldMasterIdLst><p:sldMasterId id="2147483648" r:id="rId1"/></p:sldMasterIdLst><p:sldIdLst>')
[void]$presRels.Append('<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideMaster" Target="slideMasters/slideMaster1.xml"/>')
for ($i=1; $i -le $pngs.Count; $i++) {
    $slideIdXml = '<p:sldId id="{0}" r:id="rId{1}"/>' -f ([int](255+$i)),($i+1)
    $slideRelXml = '<Relationship Id="rId{0}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slide" Target="slides/slide{1}.xml"/>' -f ($i+1),$i
    [void]$sldIds.Append($slideIdXml); [void]$presRels.Append($slideRelXml)
}
[void]$sldIds.Append('</p:sldIdLst>')
$parts['ppt/presentation.xml']="<?xml version=`"1.0`" encoding=`"UTF-8`" standalone=`"yes`"?><p:presentation xmlns:a=`"http://schemas.openxmlformats.org/drawingml/2006/main`" xmlns:r=`"http://schemas.openxmlformats.org/officeDocument/2006/relationships`" xmlns:p=`"http://schemas.openxmlformats.org/presentationml/2006/main`">$($sldIds.ToString())<p:sldSz cx=`"12192000`" cy=`"6858000`" type=`"screen16x9`"/><p:notesSz cx=`"6858000`" cy=`"9144000`"/></p:presentation>"
$parts['ppt/_rels/presentation.xml.rels']="<?xml version=`"1.0`" encoding=`"UTF-8`" standalone=`"yes`"?><Relationships xmlns=`"http://schemas.openxmlformats.org/package/2006/relationships`">$($presRels.ToString())</Relationships>"
$parts['ppt/slideLayouts/slideLayout1.xml']='<?xml version="1.0" encoding="UTF-8" standalone="yes"?><p:sldLayout xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main" type="blank" preserve="1"><p:cSld name="Blank"><p:spTree><p:nvGrpSpPr><p:cNvPr id="1" name=""/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr><p:grpSpPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="0" cy="0"/><a:chOff x="0" y="0"/><a:chExt cx="0" cy="0"/></a:xfrm></p:grpSpPr></p:spTree></p:cSld><p:clrMapOvr><a:masterClrMapping/></p:clrMapOvr></p:sldLayout>'
$parts['ppt/slideLayouts/_rels/slideLayout1.xml.rels']='<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideMaster" Target="../slideMasters/slideMaster1.xml"/></Relationships>'
$parts['ppt/slideMasters/slideMaster1.xml']='<?xml version="1.0" encoding="UTF-8" standalone="yes"?><p:sldMaster xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main"><p:cSld><p:spTree><p:nvGrpSpPr><p:cNvPr id="1" name=""/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr><p:grpSpPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="0" cy="0"/><a:chOff x="0" y="0"/><a:chExt cx="0" cy="0"/></a:xfrm></p:grpSpPr></p:spTree></p:cSld><p:clrMap accent1="accent1" accent2="accent2" accent3="accent3" accent4="accent4" accent5="accent5" accent6="accent6" bg1="lt1" bg2="lt2" tx1="dk1" tx2="dk2" hlink="hlink" folHlink="folHlink"/><p:sldLayoutIdLst><p:sldLayoutId id="1" r:id="rId1"/></p:sldLayoutIdLst><p:txStyles><p:titleStyle/><p:bodyStyle/><p:otherStyle/></p:txStyles></p:sldMaster>'
$parts['ppt/slideMasters/_rels/slideMaster1.xml.rels']='<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideLayout" Target="../slideLayouts/slideLayout1.xml"/><Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/theme" Target="../theme/theme1.xml"/></Relationships>'
$parts['ppt/theme/theme1.xml']='<?xml version="1.0" encoding="UTF-8" standalone="yes"?><a:theme xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" name="ScienceQtech"><a:themeElements><a:clrScheme name="Default"><a:dk1><a:srgbClr val="000000"/></a:dk1><a:lt1><a:srgbClr val="FFFFFF"/></a:lt1><a:dk2><a:srgbClr val="0C1626"/></a:dk2><a:lt2><a:srgbClr val="F2F6FA"/></a:lt2><a:accent1><a:srgbClr val="78C1FF"/></a:accent1><a:accent2><a:srgbClr val="FFBF70"/></a:accent2><a:accent3><a:srgbClr val="4D6F91"/></a:accent3><a:accent4><a:srgbClr val="6EB7A1"/></a:accent4><a:accent5><a:srgbClr val="B7C1D6"/></a:accent5><a:accent6><a:srgbClr val="FFFFFF"/></a:accent6><a:hlink><a:srgbClr val="78C1FF"/></a:hlink><a:folHlink><a:srgbClr val="B7C1D6"/></a:folHlink></a:clrScheme><a:fontScheme name="Default"><a:majorFont><a:latin typeface="Segoe UI"/></a:majorFont><a:minorFont><a:latin typeface="Segoe UI"/></a:minorFont></a:fontScheme><a:fmtScheme name="Default"><a:fillStyleLst><a:solidFill><a:schemeClr val="phClr"/></a:solidFill></a:fillStyleLst><a:lnStyleLst><a:ln w="6350"><a:solidFill><a:schemeClr val="phClr"/></a:solidFill></a:ln></a:lnStyleLst><a:effectStyleLst><a:effectStyle><a:effectLst/></a:effectStyle></a:effectStyleLst><a:bgFillStyleLst><a:solidFill><a:schemeClr val="phClr"/></a:solidFill></a:bgFillStyleLst></a:fmtScheme></a:themeElements></a:theme>'

for ($i=1; $i -le $pngs.Count; $i++) {
    $mediaDir=Join-Path $build 'ppt\media'; $slideDir=Join-Path $build 'ppt\slides'; New-Item -ItemType Directory -Force -Path $mediaDir,$slideDir,(Join-Path $slideDir '_rels') | Out-Null
    Copy-Item -LiteralPath $pngs[$i-1] -Destination (Join-Path $mediaDir ("slide-$i.png"))
    $parts["ppt/slides/slide$i.xml"]='<?xml version="1.0" encoding="UTF-8" standalone="yes"?><p:sld xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main"><p:cSld><p:spTree><p:nvGrpSpPr><p:cNvPr id="1" name=""/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr><p:grpSpPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="0" cy="0"/><a:chOff x="0" y="0"/><a:chExt cx="0" cy="0"/></a:xfrm></p:grpSpPr><p:pic><p:nvPicPr><p:cNvPr id="2" name="Task preview"/><p:cNvPicPr><a:picLocks noChangeAspect="1"/></p:cNvPicPr><p:nvPr/></p:nvPicPr><p:blipFill><a:blip r:embed="rId2"/><a:stretch><a:fillRect/></a:stretch></p:blipFill><p:spPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="12192000" cy="6858000"/></a:xfrm><a:prstGeom prst="rect"><a:avLst/></a:prstGeom></p:spPr></p:pic></p:spTree></p:cSld><p:clrMapOvr><a:masterClrMapping/></p:clrMapOvr></p:sld>'
    $parts["ppt/slides/_rels/slide$i.xml.rels"]="<?xml version=`"1.0`" encoding=`"UTF-8`" standalone=`"yes`"?><Relationships xmlns=`"http://schemas.openxmlformats.org/package/2006/relationships`"><Relationship Id=`"rId1`" Type=`"http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideLayout`" Target=`"../slideLayouts/slideLayout1.xml`"/><Relationship Id=`"rId2`" Type=`"http://schemas.openxmlformats.org/officeDocument/2006/relationships/image`" Target=`"../media/slide-$i.png`"/></Relationships>"
}
foreach($kv in $parts.GetEnumerator()) { $path=Join-Path $build $kv.Key; $parent=Split-Path -Parent $path; if(!(Test-Path -LiteralPath $parent)){New-Item -ItemType Directory -Force -Path $parent|Out-Null}; [System.IO.File]::WriteAllText($path,[string]$kv.Value,[System.Text.UTF8Encoding]::new($false)) }
if(Test-Path -LiteralPath $deck){Remove-Item -LiteralPath $deck -Force}
[System.IO.Compression.ZipFile]::CreateFromDirectory($build,$deck)
Remove-Item -LiteralPath $build -Recurse -Force
Write-Output "Created $deck with $($pngs.Count) slides."
