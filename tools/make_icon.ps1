# Draws the Daily logo mark (calendar card + check) as PNGs for the launcher icon.
# Usage: powershell -ExecutionPolicy Bypass -File tools\make_icon.ps1
Add-Type -AssemblyName System.Drawing

function New-RoundRect([single]$x, [single]$y, [single]$w, [single]$h, [single]$r) {
  $p = New-Object System.Drawing.Drawing2D.GraphicsPath
  $d = $r * 2
  $p.AddArc($x, $y, $d, $d, 180, 90)
  $p.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
  $p.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
  $p.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
  $p.CloseFigure()
  return $p
}

function C([string]$hex) { [System.Drawing.ColorTranslator]::FromHtml($hex) }

# Draws the mark inside a box of size $s at offset ($ox,$oy).
function Draw-Mark($g, [single]$ox, [single]$oy, [single]$s) {
  $cocoa = C '#514740'; $terra = C '#D99C79'; $terraDark = C '#C98260'
  $cream = C '#FBF5EE'; $sand = C '#EFDCCB'

  # Back card (sand), offset down-right and slightly rotated.
  $state = $g.Save()
  $g.TranslateTransform($ox + $s * 0.56, $oy + $s * 0.58)
  $g.RotateTransform(8)
  $back = New-RoundRect (-$s * 0.36) (-$s * 0.34) ($s * 0.72) ($s * 0.68) ($s * 0.12)
  $g.FillPath((New-Object System.Drawing.SolidBrush $sand), $back)
  $g.Restore($state)

  # Front card.
  $fx = $ox + $s * 0.10; $fy = $oy + $s * 0.18; $fw = $s * 0.70; $fh = $s * 0.66; $fr = $s * 0.12
  $front = New-RoundRect $fx $fy $fw $fh $fr
  $shadow = New-RoundRect ($fx + $s * 0.012) ($fy + $s * 0.02) $fw $fh $fr
  $g.FillPath((New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(40, 81, 71, 64))), $shadow)
  $g.FillPath((New-Object System.Drawing.SolidBrush $cream), $front)

  # Terracotta header band, clipped to the card's rounded top.
  $state = $g.Save()
  $g.SetClip($front)
  $g.FillRectangle((New-Object System.Drawing.SolidBrush $terra), $fx, $fy, $fw, $fh * 0.26)
  $g.Restore($state)

  # Binder rings.
  $ringW = $s * 0.07; $ringH = $s * 0.15
  foreach ($rx in @(($fx + $fw * 0.28), ($fx + $fw * 0.72))) {
    $ring = New-RoundRect ($rx - $ringW / 2) ($fy - $s * 0.07) $ringW $ringH ($ringW / 2)
    $g.FillPath((New-Object System.Drawing.SolidBrush $terraDark), $ring)
  }

  # Check mark.
  $pen = New-Object System.Drawing.Pen $cocoa, ($s * 0.085)
  $pen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
  $pen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
  $pen.LineJoin = [System.Drawing.Drawing2D.LineJoin]::Round
  $pts = @(
    (New-Object System.Drawing.PointF ($fx + $fw * 0.26), ($fy + $fh * 0.60)),
    (New-Object System.Drawing.PointF ($fx + $fw * 0.44), ($fy + $fh * 0.76)),
    (New-Object System.Drawing.PointF ($fx + $fw * 0.76), ($fy + $fh * 0.44))
  )
  $g.DrawLines($pen, $pts)
}

function Save-Icon([string]$path, [int]$size, [single]$markScale, [bool]$withBg) {
  $bmp = New-Object System.Drawing.Bitmap $size, $size, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
  $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
  $g.Clear([System.Drawing.Color]::Transparent)
  if ($withBg) {
    $bg = New-RoundRect 0 0 $size $size ($size * 0.22)
    $g.FillPath((New-Object System.Drawing.SolidBrush (C '#F8F4EF')), $bg)
  }
  $s = $size * $markScale
  Draw-Mark $g (($size - $s) / 2) (($size - $s) / 2) $s
  $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
  $g.Dispose(); $bmp.Dispose()
  Write-Host "wrote $path"
}

$out = Join-Path $PSScriptRoot '..\assets\icon'
New-Item -ItemType Directory -Force $out | Out-Null
Save-Icon (Join-Path $out 'icon.png') 1024 0.80 $true             # legacy / Play-style icon
Save-Icon (Join-Path $out 'icon_foreground.png') 1024 0.58 $false # adaptive foreground (safe zone)
