# Turns raw device screenshots (store/screenshots/raw/*.png) into framed
# 1080x1920 Play Store screenshots with a caption (store/screenshots/*.png).
# Usage (from project root): powershell -ExecutionPolicy Bypass -File tool\make_store_screens.ps1
Add-Type -AssemblyName System.Drawing

$root = Split-Path -Parent $PSScriptRoot
$rawDir = Join-Path $root 'store\screenshots\raw'
$outDir = Join-Path $root 'store\screenshots'

# file, title, subtitle, colour top, colour bottom
$shots = @(
    @('01_home.png', 'FUN BOX', '4 casual games in 1 app', '#2B1055', '#0F0C29'),
    @('02_slice.png', 'Fruit Slash', 'Swipe to slice, dodge the bombs!', '#FF5F6D', '#7A1F4A'),
    @('03_merge.png', 'Fruit Merge', 'Match fruits, grow a watermelon', '#FFB347', '#B4461C'),
    @('04_blocks.png', 'Block Fit', 'Fill lines, clear the board', '#4FACFE', '#2A2F9E'),
    @('05_stack.png', 'Stack Up', 'Tap in time, build up high', '#43E97B', '#0E6E60'),
    @('06_howto.png', 'Easy to Learn', 'Every game has a quick guide', '#7C4DFF', '#2B1055'),
    @('07_settings.png', 'Offline. No Ads.', 'No data collected, ever', '#3A3A6A', '#15152E')
)

function C([string]$hex) { [System.Drawing.ColorTranslator]::FromHtml($hex) }

function RoundRect([float]$x, [float]$y, [float]$w, [float]$h, [float]$r) {
    $p = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $r * 2
    $p.AddArc($x, $y, $d, $d, 180, 90)
    $p.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $p.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
    $p.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $p.CloseFigure()
    $p
}

$W = 1080; $H = 1920
$count = 0
foreach ($s in $shots) {
    $src = Join-Path $rawDir $s[0]
    if (-not (Test-Path $src)) { Write-Output "skip (missing): $($s[0])"; continue }
    $img = [System.Drawing.Image]::FromFile($src)

    $bmp = New-Object System.Drawing.Bitmap($W, $H)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'; $g.InterpolationMode = 'HighQualityBicubic'; $g.TextRenderingHint = 'AntiAliasGridFit'

    $rect = New-Object System.Drawing.RectangleF(0, 0, $W, $H)
    $bg = New-Object System.Drawing.Drawing2D.LinearGradientBrush($rect, (C $s[3]), (C $s[4]), 90.0)
    $g.FillRectangle($bg, $rect); $bg.Dispose()

    # Caption.
    $sf = New-Object System.Drawing.StringFormat; $sf.Alignment = 'Center'
    $f1 = New-Object System.Drawing.Font('Segoe UI Black', 92, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
    $f2 = New-Object System.Drawing.Font('Segoe UI Semibold', 46, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
    $white = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::White)
    $soft = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(225, 255, 255, 255))
    $g.DrawString($s[1], $f1, $white, (New-Object System.Drawing.RectangleF(0, 70, $W, 130)), $sf)
    $g.DrawString($s[2], $f2, $soft, (New-Object System.Drawing.RectangleF(0, 200, $W, 70)), $sf)

    # Phone frame with the screenshot.
    $top = 320; $ph = $H - $top - 50
    $pw = [int]($ph * $img.Width / $img.Height)
    $px = ($W - $pw) / 2
    $shadow = RoundRect ($px - 4) ($top + 18) ($pw + 8) ($ph) 56
    $sb = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(90, 0, 0, 0)); $g.FillPath($sb, $shadow); $sb.Dispose()
    $frame = RoundRect ($px - 14) ($top - 14) ($pw + 28) ($ph + 28) 60
    $fb = New-Object System.Drawing.SolidBrush (C '#0B0A17'); $g.FillPath($fb, $frame); $fb.Dispose()
    $clip = RoundRect $px $top $pw $ph 46
    $g.SetClip($clip)
    $g.DrawImage($img, $px, $top, $pw, $ph)
    $g.ResetClip()

    $bmp.Save((Join-Path $outDir $s[0]), [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $bmp.Dispose(); $img.Dispose(); $f1.Dispose(); $f2.Dispose()
    $count++
}
Write-Output "Wrote $count store screenshots to store\screenshots"
