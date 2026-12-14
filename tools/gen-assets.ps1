# Generates all image assets for the "Satisfy" watch face (Amazfit Active Edge, 360x360).
# Variant: physical. Outputs to  assets-src\gen , a comparison preview to tools\preview-physical.png
Add-Type -AssemblyName System.Drawing

$ErrorActionPreference = 'Stop'
$Root     = 'D:\watch-face'
$Fonts    = "$Root\assets-src\fonts"
$Out      = "$Root\assets-src\gen"
$Assets   = "$Root\satisfy-face\assets\360x360-amazfit-active-edge"
$Tools    = "$Root\tools"

New-Item -ItemType Directory -Force $Out | Out-Null
New-Item -ItemType Directory -Force $Assets | Out-Null

$LCD  = [System.Drawing.Color]::FromArgb(255, 0xC9, 0xCA, 0xC6)   # LCD gray
$INKC = [System.Drawing.Color]::FromArgb(255, 0x14, 0x14, 0x14)   # nearly black ink

# Private fonts
$FCol = New-Object System.Drawing.Text.PrivateFontCollection
$FCol.AddFontFile("$Fonts\ArchivoBlack-Regular.ttf")
$FCol.AddFontFile("$Fonts\PressStart2P-Regular.ttf")
$FamArchivo = $FCol.Families[0]
$FamPS2P    = $FCol.Families[1]
$FamC       = New-Object System.Drawing.FontFamily('Consolas')

function New-Canvas([int]$w, [int]$h, [System.Drawing.Color]$fill) {
    $bmp = New-Object System.Drawing.Bitmap($w, $h)
    $g   = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'None'
    if ($fill.A -gt 0) {
        $g.Clear($fill)
    } else {
        $g.Clear([System.Drawing.Color]::Transparent)
    }
    return @{ bmp = $bmp; g = $g }
}

function Save-Png($canvas, $path) {
    $canvas.bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $canvas.g.Dispose(); $canvas.bmp.Dispose()
}

function Draw-Text($g, [string]$text, [ System.Drawing.FontFamily]$fam, [int]$size, [int]$x, [int]$y, [System.Drawing.Color]$col, [switch]$pixel) {
    $f = New-Object System.Drawing.Font($fam, $size, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
    $g.TextRenderingHint = if ($pixel) { [System.Drawing.Text.TextRenderingHint]::SingleBitPerPixelGridFit } else { [System.Drawing.Text.TextRenderingHint]::AntiAlias }
    $b = New-Object System.Drawing.SolidBrush($col)
    $g.DrawString($text, $f, $b, [single]$x, [single]$y)
    $b.Dispose(); $f.Dispose()
}

function Draw-TextMeasure($g, [string]$text, [System.Drawing.FontFamily]$fam, [int]$size, [switch]$pixel) {
    $f = New-Object System.Drawing.Font($fam, $size, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
    $g.TextRenderingHint = if ($pixel) { [System.Drawing.Text.TextRenderingHint]::SingleBitPerPixelGridFit } else { [System.Drawing.Text.TextRenderingHint]::AntiAlias }
    $sz = $g.MeasureString($text, $f).Width
    $f.Dispose()
    return [int][math]::Ceiling($sz)
}

# Render a glyph into a fixed-size cell PNG (transparent bg), centered.
function New-GlyphCell([string]$ch, [System.Drawing.FontFamily]$fam, [int]$fsize, [int]$cellW, [int]$cellH, [int]$offX, [int]$offY, [switch]$pixel) {
    $c = New-Canvas $cellW $cellH ([System.Drawing.Color]::FromArgb(0,0,0,0))
    Draw-Text $c.g $ch $fam $fsize $offX $offY $INKC -pixel:$pixel.IsPresent
    return $c
}

# ================= 1. BACKGROUND (bg.png, 360x360) =================
$bg = New-Canvas 360 360 $LCD
$inkBrush = New-Object System.Drawing.SolidBrush($INKC)

# Corner markers intentionally omitted for the clean circular layout.

# --- dash arc (battery dial): c=(180,234), r=197, -35..+35 degrees about 12 o'clock ---
$arcCX = 180; $arcCY = 234; $arcR = 197
$spanDeg = 70
$dashLen = 26; $gap = 9
$theta0 = -35
$pen2 = New-Object System.Drawing.Pen($INKC, 7)
$pen2.StartCap = 'Flat'; $pen2.EndCap = 'Flat'
$sPos = 0.0
$arcLength = $arcR * [math]::PI * ($spanDeg / 180.0)
while ($sPos -lt $arcLength - 0.5) {
    $seg = [math]::Min($dashLen, $arcLength - $sPos)
    $a0 = $theta0 + ($sPos / $arcR) * (180.0 / [math]::PI)
    $a1 = $theta0 + (($sPos + $seg) / $arcR) * (180.0 / [math]::PI)
    # GDI+ uses 0deg at 3 o'clock and positive clockwise; 270deg is 12 o'clock.
    if (-not ($a0 -gt 26 -and $a1 -lt 36)) {
        $bg.g.DrawArc($pen2, $arcCX - $arcR, $arcCY - $arcR, 2*$arcR, 2*$arcR, [single](270 + $a0), [single]($a1 - $a0))
    }
    $sPos += $dashLen + $gap
}
$pen2.Dispose()

# Draw a double-line pointer; 0deg points up and positive angles move clockwise.
function Draw-NeedleAt($g, [double]$deg, [double]$rInner, [double]$rOuter, [double]$cx, [double]$cy) {
    $rad = [math]::PI * $deg / 180.0
    $sin = [math]::Sin($rad); $cos = [math]::Cos($rad)
    for ($d = $rInner; $d -le $rOuter; $d += 1) {
        $px = $cx + $d * $sin; $py = $cy - $d * $cos
        $g.FillRectangle($inkBrush, [int]($px-1), [int]($py-1), 2, 2)
    }
    for ($d = $rInner + 6; $d -le $rOuter - 2; $d += 1) {
        $px = $cx + $d * $sin + 4 * $cos; $py = $cy - $d * $cos + 4 * $sin
        $g.FillRectangle($inkBrush, [int]($px-1), [int]($py-1), 2, 2)
    }
}

# Brand label intentionally omitted.

# --- data row labels ---
$Rows = @(
    @{ label='RUN';        unit='KM';  y=185 },
    @{ label='HEART RATE'; unit='BPM'; y=208 },
    @{ label='RECOVERY';   unit='%';   y=231 },
    @{ label='KCAL';       unit='';    y=254 }
)
foreach ($row in $Rows) {
    Draw-Text $bg.g $row.label $FamPS2P 16 47 ($row.y - 1) $INKC -pixel
    if ($row.unit -ne '') {
        $uw = Draw-TextMeasure $bg.g $row.unit $FamPS2P 16 -pixel
        Draw-Text $bg.g $row.unit $FamPS2P 16 (328 - $uw) ($row.y - 1) $INKC -pixel
    }
}

# --- dome: one continuous halftone texture, including behind icon and temperature ---
$dotCX = 180; $dotCY = 72; $dotR = 264
$dotTop = 280; $pitch = 6; $dot = 3
$readoutX0 = 114; $readoutX1 = 220; $readoutY0 = 278; $readoutY1 = 312
$dotBrush = New-Object System.Drawing.SolidBrush($INKC)
for ($y = $dotTop; $y -lt 358; $y += $pitch) {
    $dy = $y - $dotCY
    $inside = $dotR*$dotR - $dy*$dy
    if ($inside -le 0) { continue }
    $dxMax = [math]::Sqrt($inside)
    $x0 = [int][math]::Ceiling($dotCX - $dxMax); $x1 = [int]($dotCX + $dxMax)
    for ($x = $x0; $x -le $x1; $x += $pitch) {
        $dotSize = if ($x -ge $readoutX0 -and $x -le $readoutX1 -and $y -ge $readoutY0 -and $y -le $readoutY1) { 1 } else { $dot }
        $bg.g.FillRectangle($dotBrush, $x, $y, $dotSize, $dotSize)
    }
}
$dotBrush.Dispose()

# --- eight-ray sun icon in pill ---
$g = $bg.g
$gx = 129; $gy = 295
$gp = New-Object System.Drawing.Pen($INKC, 2.6)
$g.DrawEllipse($gp, $gx - 7, $gy - 7, 14, 14)
$gp.Dispose()
foreach ($a in @(0,45,90,135,180,225,270,315)) {
    $rad = [math]::PI * $a / 180.0
    $g.FillRectangle($inkBrush, [int]($gx + 10 * [math]::Cos($rad)) - 2, [int]($gy + 10 * [math]::Sin($rad)) - 2, 4, 4)
}

# --- elevation profile: narrower and higher to avoid circular-screen clipping ---
$pts = @(@(96,330), @(140,323), @(180,318), @(220,323), @(264,330))
$curvePen = New-Object System.Drawing.Pen($INKC, 5)
for ($i = 0; $i -lt $pts.Count - 1; $i++) {
    $g.DrawLine($curvePen, $pts[$i][0], $pts[$i][1], $pts[$i+1][0], $pts[$i+1][1])
}
$curvePen.Dispose()
$g.FillRectangle($inkBrush, 176, 312, 8, 6)

# --- date row separators (weekday / day / month) ---
$g.FillRectangle($inkBrush, 100, 100, 4, 4)
$g.FillRectangle($inkBrush, 149, 100, 4, 4)

# The reference battery counter is three digits only; no percent sign.

Save-Png $bg "$Out\bg.png"
Copy-Item "$Out\bg.png" "$Assets\bg.png" -Force

# ================= 2. CLOCK DIGITS (IMG_TIME) =================
# Archivo Black, cell 40x50, glyph centered via typographic measure
$clockCellW = 40; $clockCellH = 50
$typoFmt = New-Object System.Drawing.StringFormat
$typoFmt.FormatFlags = [System.Drawing.StringFormatFlags]::NoClip
$typoFmt.Alignment = [System.Drawing.StringAlignment]::Near
foreach ($i in 0..9) {
    $c = New-Canvas $clockCellW $clockCellH ([System.Drawing.Color]::FromArgb(0,0,0,0))
    $f = New-Object System.Drawing.Font($FamArchivo, 52, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
    $c.g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAlias
    $ms = $c.g.MeasureString("$i", $f, [System.Drawing.SizeF]::new(200,200), $typoFmt)
    $ox = [int](($clockCellW - $ms.Width) / 2)
    $oy = [int](($clockCellH - $ms.Height) / 2)
    $b = New-Object System.Drawing.SolidBrush($INKC)
    $c.g.DrawString("$i", $f, $b, [single]$ox, [single]$oy, $typoFmt)
    $b.Dispose(); $f.Dispose()
    Save-Png $c "$Assets\clockd$i.png"
}
# colon: 18x50, two square dots
$cc = New-Canvas 18 50 ([System.Drawing.Color]::FromArgb(0,0,0,0))
$cc.g.FillRectangle((New-Object System.Drawing.SolidBrush($INKC)), 5, 14, 8, 8)
$cc.g.FillRectangle((New-Object System.Drawing.SolidBrush($INKC)), 5, 30, 8, 8)
Save-Png $cc "$Assets\clockcolon.png"

# ================= 3. DATA DIGITS (TEXT_IMG font_array) =================
# PS2P at size 16, cell 16x17
foreach ($i in 0..9) {
    $c = New-Canvas 16 17 ([System.Drawing.Color]::FromArgb(0,0,0,0))
    Draw-Text $c.g "$i" $FamPS2P 16 0 0 $INKC -pixel
    Save-Png $c "$Assets\digit$i.png"
}
$dd = New-Canvas 16 17 ([System.Drawing.Color]::FromArgb(0,0,0,0))
Draw-Text $dd.g '.' $FamPS2P 16 4 0 $INKC -pixel
Save-Png $dd "$Assets\digitdot.png"

# ================= 4. WEEKDAY IMAGES (7 strips, 3 letters, 48x17) =================
$WeekNames = @('SUN', 'MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT')
for ($idx = 0; $idx -lt $WeekNames.Count; $idx++) {
    $c = New-Canvas 48 17 ([System.Drawing.Color]::FromArgb(0,0,0,0))
    Draw-Text $c.g $WeekNames[$idx] $FamPS2P 16 0 0 $INKC -pixel
    Save-Png $c "$Assets\week$idx.png"
}

# ================= 5. BATTERY NEEDLE (fullscreen pivot image for IMG_POINTER) =================
$nd = New-Canvas 360 360 ([System.Drawing.Color]::FromArgb(0,0,0,0))
Draw-NeedleAt $nd.g 0 189 214 180 234
Save-Png $nd "$Assets\needle.png"

# ================= 6. APP ICON (80x80) =================
$ic = New-Canvas 80 80 $LCD
$ibi = 6; $ibl = 10; $ibs = 3
$ic.g.FillRectangle((New-Object System.Drawing.SolidBrush($INKC)), $ibi, $ibi, $ibl, $ibs)
$ic.g.FillRectangle((New-Object System.Drawing.SolidBrush($INKC)), $ibi, $ibi, $ibs, $ibl)
$ic.g.FillRectangle((New-Object System.Drawing.SolidBrush($INKC)), 80-$ibi-$ibl, $ibi, $ibl, $ibs)
$ic.g.FillRectangle((New-Object System.Drawing.SolidBrush($INKC)), $ibi, 80-$ibi-$ibl, $ibl, $ibs)
Draw-Text $ic.g '12:14' $FamPS2P 10 10 33 $INKC -pixel
Save-Png $ic "$Root\satisfy-face\assets\360x360-amazfit-active-edge\icon.png"

# ================= 7. PREVIEW COMPOSITE (what the runtime will show) =================
$pvBmp = New-Object System.Drawing.Bitmap(360, 360)
$pvG = [System.Drawing.Graphics]::FromImage($pvBmp)
$pvG.SmoothingMode = 'None'
$pvG.DrawImage([System.Drawing.Image]::FromFile("$Out\bg.png"), 0, 0)

# Example battery level: 78%, mapped to -35..+35 degrees.
Draw-NeedleAt $pvG 19.6 189 214 180 234

# clock 21:05 (digit cells 40x50 at x=38, y=112; colon 18 after 2 digits)
$px = 38
foreach ($ch in @('2','1')) { $pvG.DrawImage([System.Drawing.Image]::FromFile("$Assets\clockd$ch.png"), $px, 112); $px += 40 }
$pvG.DrawImage([System.Drawing.Image]::FromFile("$Assets\clockcolon.png"), $px, 112)
$px += 18
foreach ($ch in @('0','5')) { $pvG.DrawImage([System.Drawing.Image]::FromFile("$Assets\clockd$ch.png"), $px, 112); $px += 40 }

# battery counter 078 (digits right edge 206, y=52)
$bw = Draw-TextMeasure $pvG '078' $FamPS2P 22 -pixel
Draw-Text $pvG '078' $FamPS2P 22 (206 - $bw) 52 $INKC -pixel

# weekday SUN + dots in bg + DD/MM digits
$pvG.DrawImage([System.Drawing.Image]::FromFile("$Assets\week0.png"), 47, 88)
Draw-Text $pvG '30' $FamPS2P 16 111 88 $INKC -pixel
Draw-Text $pvG '06' $FamPS2P 16 159 88 $INKC -pixel

# row values (digits right edge = unit left edge - 4)
foreach ($v in @(
    @{ txt='15.5'; unitW=32; y=185 },
    @{ txt='96';   unitW=48; y=208 },
    @{ txt='88';   unitW=16; y=231 },
    @{ txt='616';  unitW=0;  y=254 })) {
    $vw = Draw-TextMeasure $pvG $v.txt $FamPS2P 16 -pixel
    Draw-Text $pvG $v.txt $FamPS2P 16 (328 - $v.unitW - 4 - $vw) ($v.y - 1) $INKC -pixel
}
# pill value 21.4 (icon baked in bg, digits at x=152)
Draw-Text $pvG '21.4' $FamPS2P 14 152 288 $INKC -pixel

$pvBmp.Save("$Tools\preview-physical.png", [System.Drawing.Imaging.ImageFormat]::Png)

# Circular-safe-area preview: everything outside the Active Edge display is dark.
$roundBmp = New-Object System.Drawing.Bitmap(360, 360)
$roundG = [System.Drawing.Graphics]::FromImage($roundBmp)
$roundG.SmoothingMode = 'None'
$roundG.Clear([System.Drawing.Color]::FromArgb(255, 32, 32, 32))
$roundPath = New-Object System.Drawing.Drawing2D.GraphicsPath
$roundPath.AddEllipse(0, 0, 359, 359)
$roundG.SetClip($roundPath)
$roundG.DrawImage($pvBmp, 0, 0)
$roundBmp.Save("$Tools\preview-physical-round.png", [System.Drawing.Imaging.ImageFormat]::Png)
$roundPath.Dispose(); $roundG.Dispose(); $roundBmp.Dispose()

$pvG.Dispose(); $pvBmp.Dispose()
$inkBrush.Dispose()
Write-Output 'gen-assets: done'
