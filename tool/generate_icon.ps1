# Generates the QuizRush app icon with System.Drawing (Windows PowerShell 5.1).
#   assets/icon/icon.png        1024x1024, purple rounded square + white glyph
#   assets/icon/foreground.png  1024x1024, transparent, glyph only, kept inside
#                               the central ~66% so Android adaptive-icon masks
#                               never crop it (also used for the splash screen).
# Run: powershell -NoProfile -ExecutionPolicy Bypass -File tool/generate_icon.ps1
Add-Type -AssemblyName System.Drawing

$size = 1024
$purple = [System.Drawing.ColorTranslator]::FromHtml('#5B3DF5')
$outDir = Join-Path $PSScriptRoot '..\assets\icon'
New-Item -ItemType Directory -Force $outDir | Out-Null

# Rounded-rectangle outline for the background tile.
function New-RoundedRect([float]$x, [float]$y, [float]$w, [float]$h, [float]$r) {
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $r * 2
    $path.AddArc($x, $y, $d, $d, 180, 90)
    $path.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $path.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
    $path.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $path.CloseFigure()
    return $path
}

# Draws a white "Q" with a lightning bolt as its tail. The glyph stays inside
# a centred box of $box pixels.
function Draw-Glyph($g, [float]$box) {
    $g.SmoothingMode = 'AntiAlias'
    $white = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
    $cx = $size / 2
    $cy = $size / 2

    # Bold ring of the Q: a thick white circle outline.
    $ringD = $box * 0.80
    $pen = New-Object System.Drawing.Pen([System.Drawing.Color]::White, ($box * 0.17))
    $g.DrawEllipse($pen, ($cx - $ringD / 2), ($cy - $ringD / 2 - $box * 0.03), $ringD, $ringD)

    # Lightning bolt in the middle of the ring (the "Rush" part).
    $s = $box * 0.46
    $pts = @(
        (New-Object System.Drawing.PointF(($cx + 0.10 * $s), ($cy - 0.52 * $s - $box * 0.03))),
        (New-Object System.Drawing.PointF(($cx - 0.38 * $s), ($cy + 0.08 * $s - $box * 0.03))),
        (New-Object System.Drawing.PointF(($cx - 0.04 * $s), ($cy + 0.08 * $s - $box * 0.03))),
        (New-Object System.Drawing.PointF(($cx - 0.14 * $s), ($cy + 0.56 * $s - $box * 0.03))),
        (New-Object System.Drawing.PointF(($cx + 0.40 * $s), ($cy - 0.08 * $s - $box * 0.03))),
        (New-Object System.Drawing.PointF(($cx + 0.04 * $s), ($cy - 0.08 * $s - $box * 0.03)))
    )
    $g.FillPolygon($white, [System.Drawing.PointF[]]$pts)

    # Q tail: a short thick diagonal stroke at the bottom right.
    $tail = New-Object System.Drawing.Pen([System.Drawing.Color]::White, ($box * 0.17))
    $tail.StartCap = 'Flat'
    $tail.EndCap = 'Round'
    $g.DrawLine($tail, ($cx + $box * 0.20), ($cy + $box * 0.24), ($cx + $box * 0.40), ($cy + $box * 0.44))
}

# 1) Full icon: purple rounded square + glyph (glyph box = 66% of the canvas).
$bmp = New-Object System.Drawing.Bitmap($size, $size)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.Clear([System.Drawing.Color]::Transparent)
$g.SmoothingMode = 'AntiAlias'
$bg = New-RoundedRect 0 0 $size $size 230
$g.FillPath((New-Object System.Drawing.SolidBrush($purple)), $bg)
Draw-Glyph $g ($size * 0.66)
$g.Dispose()
$bmp.Save((Join-Path $outDir 'icon.png'), [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()

# 2) Foreground only: transparent background (adaptive icon + splash).
$bmp = New-Object System.Drawing.Bitmap($size, $size)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.Clear([System.Drawing.Color]::Transparent)
Draw-Glyph $g ($size * 0.66)
$g.Dispose()
$bmp.Save((Join-Path $outDir 'foreground.png'), [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()

Write-Host "Icons written to $outDir"
