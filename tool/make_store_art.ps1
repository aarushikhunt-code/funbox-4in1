# Generates the launcher icon sources and the Play Store feature graphic.
# Usage (from project root):  powershell -ExecutionPolicy Bypass -File tool\make_store_art.ps1
Add-Type -AssemblyName System.Drawing

$root = Split-Path -Parent $PSScriptRoot
$iconDir = Join-Path $root 'assets\icon'
$storeDir = Join-Path $root 'store'
New-Item -ItemType Directory -Force $iconDir, $storeDir | Out-Null

function New-RoundRect([float]$x, [float]$y, [float]$w, [float]$h, [float]$r) {
    $p = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $r * 2
    $p.AddArc($x, $y, $d, $d, 180, 90)
    $p.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $p.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
    $p.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $p.CloseFigure()
    return $p
}

function C([string]$hex) { return [System.Drawing.ColorTranslator]::FromHtml($hex) }

function Fill-Grad($g, $path, $rect, $c1, $c2) {
    $b = New-Object System.Drawing.Drawing2D.LinearGradientBrush($rect, $c1, $c2, 45.0)
    $g.FillPath($b, $path); $b.Dispose()
}

function Draw-Fruit($g, [float]$cx, [float]$cy, [float]$r, $skin, $dark) {
    $rect = New-Object System.Drawing.RectangleF(($cx - $r), ($cy - $r), (2 * $r), (2 * $r))
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $path.AddEllipse($rect)
    $pg = New-Object System.Drawing.Drawing2D.PathGradientBrush($path)
    $pg.CenterPoint = New-Object System.Drawing.PointF(($cx - $r * 0.35), ($cy - $r * 0.4))
    $pg.CenterColor = [System.Drawing.Color]::FromArgb(255, [Math]::Min(255, $skin.R + 70), [Math]::Min(255, $skin.G + 70), [Math]::Min(255, $skin.B + 70))
    $pg.SurroundColors = @($dark)
    $g.FillPath($pg, $path); $pg.Dispose()
    # leaf
    $leaf = New-Object System.Drawing.SolidBrush (C '#43A047')
    $g.FillEllipse($leaf, ($cx + $r * 0.05), ($cy - $r * 1.25), ($r * 0.6), ($r * 0.32)); $leaf.Dispose()
    # shine
    $shine = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(110, 255, 255, 255))
    $g.FillEllipse($shine, ($cx - $r * 0.62), ($cy - $r * 0.62), ($r * 0.5), ($r * 0.3)); $shine.Dispose()
    # face
    $eye = New-Object System.Drawing.SolidBrush (C '#2B1B17')
    $g.FillEllipse($eye, ($cx - $r * 0.38), ($cy - $r * 0.08), ($r * 0.18), ($r * 0.18))
    $g.FillEllipse($eye, ($cx + $r * 0.2), ($cy - $r * 0.08), ($r * 0.18), ($r * 0.18))
    $pen = New-Object System.Drawing.Pen((C '#2B1B17'), ($r * 0.07))
    $pen.StartCap = 'Round'; $pen.EndCap = 'Round'
    $g.DrawArc($pen, ($cx - $r * 0.15), ($cy + $r * 0.05), ($r * 0.3), ($r * 0.22), 20, 140)
    $pen.Dispose(); $eye.Dispose()
}

function Draw-Block($g, [float]$x, [float]$y, [float]$s, $col) {
    $dark = [System.Drawing.Color]::FromArgb(255, [int]($col.R * 0.72), [int]($col.G * 0.72), [int]($col.B * 0.72))
    $p1 = New-RoundRect ($x + 2) ($y + 2) ($s - 4) ($s - 4) ($s * 0.18)
    $b = New-Object System.Drawing.SolidBrush $dark; $g.FillPath($b, $p1); $b.Dispose()
    $p2 = New-RoundRect ($x + 2) ($y + 2) ($s - 4) ($s * 0.86 - 4) ($s * 0.18)
    $b = New-Object System.Drawing.SolidBrush $col; $g.FillPath($b, $p2); $b.Dispose()
    $b = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(90, 255, 255, 255))
    $g.FillRectangle($b, ($x + $s * 0.15), ($y + $s * 0.12), ($s * 0.55), ($s * 0.12)); $b.Dispose()
}

function Draw-Slab($g, [float]$x, [float]$y, [float]$w, [float]$h, [float]$hue) {
    $front = [System.Drawing.Color]::FromArgb(255, 70, 200, 150)
    $cols = @((C '#43E97B'), (C '#38D9A9'), (C '#4FC3F7'), (C '#7C9CFF'))
    $col = $cols[[int]$hue % 4]
    $top = [System.Drawing.Color]::FromArgb(255, [Math]::Min(255, $col.R + 40), [Math]::Min(255, $col.G + 40), [Math]::Min(255, $col.B + 40))
    $side = [System.Drawing.Color]::FromArgb(255, [int]($col.R * 0.6), [int]($col.G * 0.6), [int]($col.B * 0.6))
    $dx = $h * 0.35; $dy = $h * 0.45
    $b = New-Object System.Drawing.SolidBrush $top
    $g.FillPolygon($b, [System.Drawing.PointF[]]@((New-Object System.Drawing.PointF($x, $y)), (New-Object System.Drawing.PointF(($x + $w), $y)), (New-Object System.Drawing.PointF(($x + $w + $dx), ($y - $dy))), (New-Object System.Drawing.PointF(($x + $dx), ($y - $dy))))); $b.Dispose()
    $b = New-Object System.Drawing.SolidBrush $side
    $g.FillPolygon($b, [System.Drawing.PointF[]]@((New-Object System.Drawing.PointF(($x + $w), $y)), (New-Object System.Drawing.PointF(($x + $w + $dx), ($y - $dy))), (New-Object System.Drawing.PointF(($x + $w + $dx), ($y + $h - $dy))), (New-Object System.Drawing.PointF(($x + $w), ($y + $h))))); $b.Dispose()
    $b = New-Object System.Drawing.SolidBrush $col
    $g.FillRectangle($b, $x, $y, $w, $h); $b.Dispose()
}

# Draws the 2x2 game tiles inside the square (ox, oy, size).
function Draw-Tiles($g, [float]$ox, [float]$oy, [float]$size) {
    $gap = $size * 0.06
    $t = ($size - $gap) / 2
    $tiles = @(
        @{ x = $ox; y = $oy; c1 = '#FF5F6D'; c2 = '#B0306A' },
        @{ x = $ox + $t + $gap; y = $oy; c1 = '#FFB347'; c2 = '#E0692E' },
        @{ x = $ox; y = $oy + $t + $gap; c1 = '#4FACFE'; c2 = '#3A47D5' },
        @{ x = $ox + $t + $gap; y = $oy + $t + $gap; c1 = '#43E97B'; c2 = '#13A08A' }
    )
    foreach ($tile in $tiles) {
        $p = New-RoundRect $tile.x $tile.y $t $t ($t * 0.24)
        $rect = New-Object System.Drawing.RectangleF($tile.x, $tile.y, $t, $t)
        Fill-Grad $g $p $rect (C $tile.c1) (C $tile.c2)
    }
    # 1: sliced watermelon + blade
    $x = $ox; $y = $oy
    $cx = $x + $t * 0.5; $cy = $y + $t * 0.55; $r = $t * 0.3
    $b = New-Object System.Drawing.SolidBrush (C '#1B5E20'); $g.FillPie($b, ($cx - $r), ($cy - $r), (2 * $r), (2 * $r), 0, 180); $b.Dispose()
    $b = New-Object System.Drawing.SolidBrush (C '#FF4D5E'); $g.FillPie($b, ($cx - $r * 0.82), ($cy - $r * 0.82), (1.64 * $r), (1.64 * $r), 0, 180); $b.Dispose()
    $b = New-Object System.Drawing.SolidBrush (C '#2B1A12')
    foreach ($i in 1..5) { $a = [Math]::PI * $i / 6; $g.FillEllipse($b, ($cx + [Math]::Cos($a) * $r * 0.5 - $r * 0.05), ($cy + [Math]::Sin($a) * $r * 0.5 - $r * 0.07), ($r * 0.1), ($r * 0.14)) }
    $b.Dispose()
    $pen = New-Object System.Drawing.Pen([System.Drawing.Color]::White, ($t * 0.05)); $pen.StartCap = 'Round'; $pen.EndCap = 'Round'
    $g.DrawLine($pen, ($x + $t * 0.15), ($y + $t * 0.42), ($x + $t * 0.85), ($y + $t * 0.2)); $pen.Dispose()
    # 2: merge fruit
    Draw-Fruit $g ($ox + $t + $gap + $t * 0.5) ($oy + $t * 0.56) ($t * 0.3) (C '#FF9F1C') (C '#C75C00')
    # 3: blocks
    $bs = $t * 0.24; $bx = $ox + ($t - $bs * 3) / 2; $by = $oy + $t + $gap + ($t - $bs * 3) / 2
    $pattern = @('XX.', 'XXX', '.XX'); $cols = @('#FFD43B', '#FF6B6B', '#69DB7C', '#9775FA'); $k = 0
    for ($r2 = 0; $r2 -lt 3; $r2++) { for ($c2 = 0; $c2 -lt 3; $c2++) { if ($pattern[$r2][$c2] -eq 'X') { Draw-Block $g ($bx + $c2 * $bs) ($by + $r2 * $bs) $bs (C $cols[$k % 4]); $k++ } } }
    # 4: stack
    $sx = $ox + $t + $gap; $sy = $oy + $t + $gap; $h = $t * 0.12
    $offs = @(0, 0.03, -0.02, 0.03, 0)
    for ($i = 0; $i -lt 5; $i++) {
        $w = $t * (0.56 - $i * 0.04)
        Draw-Slab $g ($sx + ($t - $w) / 2 + $offs[$i] * $t - $t * 0.04) ($sy + $t * 0.84 - ($i + 1) * $h) $w $h $i
    }
}

function New-Canvas([int]$w, [int]$h) {
    $bmp = New-Object System.Drawing.Bitmap($w, $h, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'; $g.InterpolationMode = 'HighQualityBicubic'; $g.TextRenderingHint = 'AntiAliasGridFit'
    return @($bmp, $g)
}

# --- Full icon (legacy + Play Store 512 icon source)
$bmp, $g = New-Canvas 1024 1024
$rect = New-Object System.Drawing.RectangleF(0, 0, 1024, 1024)
$bg = New-Object System.Drawing.Drawing2D.LinearGradientBrush($rect, (C '#2B1055'), (C '#0F0C29'), 45.0)
$g.FillRectangle($bg, $rect); $bg.Dispose()
Draw-Tiles $g 150 150 724
$bmp.Save((Join-Path $iconDir 'icon.png'), [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()

# --- Adaptive icon foreground (transparent, art inside the 66% safe zone)
$bmp, $g = New-Canvas 1024 1024
Draw-Tiles $g 262 262 500
$bmp.Save((Join-Path $iconDir 'foreground.png'), [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()

# --- Play Store hi-res icon 512x512
$src = [System.Drawing.Image]::FromFile((Join-Path $iconDir 'icon.png'))
$bmp, $g = New-Canvas 512 512
$g.DrawImage($src, 0, 0, 512, 512)
$bmp.Save((Join-Path $storeDir 'play_icon_512.png'), [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose(); $src.Dispose()

# --- Feature graphic 1024x500
$bmp, $g = New-Canvas 1024 500
$rect = New-Object System.Drawing.RectangleF(0, 0, 1024, 500)
$bg = New-Object System.Drawing.Drawing2D.LinearGradientBrush($rect, (C '#2B1055'), (C '#0F0C29'), 20.0)
$g.FillRectangle($bg, $rect); $bg.Dispose()
Draw-Tiles $g 600 60 380
$font = New-Object System.Drawing.Font('Segoe UI Black', 92, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
$titleRect = New-Object System.Drawing.RectangleF(50, 120, 560, 130)
$tb = New-Object System.Drawing.Drawing2D.LinearGradientBrush($titleRect, (C '#FFD54F'), (C '#FF6E7F'), 0.0)
$g.DrawString('FUN BOX', $font, $tb, 50, 130); $tb.Dispose(); $font.Dispose()
$font2 = New-Object System.Drawing.Font('Segoe UI', 40, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
$wb = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(220, 255, 255, 255))
$g.DrawString('4 games in 1', $font2, $wb, 58, 255)
$font3 = New-Object System.Drawing.Font('Segoe UI', 24, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
$g.DrawString((('Slice', 'Merge', 'Blocks', 'Stack') -join ('  ' + [char]0x2022 + '  ')), $font3, $wb, 60, 325)
$wb.Dispose(); $font2.Dispose(); $font3.Dispose()
$bmp.Save((Join-Path $storeDir 'feature_graphic_1024x500.png'), [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()

Write-Output "Wrote assets\icon\icon.png, assets\icon\foreground.png, store\play_icon_512.png, store\feature_graphic_1024x500.png"
