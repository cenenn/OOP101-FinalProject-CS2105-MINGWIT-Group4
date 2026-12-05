# Regenerate Android icons from the supplied, unmodified portrait mascot.
# Run from this directory with Windows PowerShell (System.Drawing).
Add-Type -AssemblyName System.Drawing
$source = [Drawing.Bitmap]::new((Join-Path $PSScriptRoot 'launcher-source.png'))
$background = $source.GetPixel(0, 0)
$left = $source.Width; $top = $source.Height; $right = 0; $bottom = 0
for ($y = 0; $y -lt $source.Height; $y++) {
  for ($x = 0; $x -lt $source.Width; $x++) {
    $pixel = $source.GetPixel($x, $y)
    if ([Math]::Abs($pixel.R - $background.R) + [Math]::Abs($pixel.G - $background.G) + [Math]::Abs($pixel.B - $background.B) -gt 20) {
      $left = [Math]::Min($left, $x); $right = [Math]::Max($right, $x)
      $top = [Math]::Min($top, $y); $bottom = [Math]::Max($bottom, $y)
    }
  }
}
# Include the original antialiased edge pixels.
$crop = [Drawing.Rectangle]::new($left - 2, $top - 2, $right - $left + 5, $bottom - $top + 5)
$res = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../android/app/src/main/res'))
function Write-Icon([string]$destination, [int]$size, [double]$fraction) {
  $bitmap = [Drawing.Bitmap]::new($size, $size)
  $graphics = [Drawing.Graphics]::FromImage($bitmap)
  $graphics.Clear($background)
  $graphics.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $graphics.PixelOffsetMode = [Drawing.Drawing2D.PixelOffsetMode]::HighQuality
  $width = $size * $fraction
  $height = $width * $crop.Height / $crop.Width
  $target = [Drawing.RectangleF]::new(($size - $width) / 2, ($size - $height) / 2, $width, $height)
  $graphics.DrawImage($source, $target, $crop, [Drawing.GraphicsUnit]::Pixel)
  [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($destination)) | Out-Null
  $bitmap.Save($destination, [Drawing.Imaging.ImageFormat]::Png)
  $graphics.Dispose(); $bitmap.Dispose()
}
$densities = @{mdpi=48; hdpi=72; xhdpi=96; xxhdpi=144; xxxhdpi=192}
foreach ($density in $densities.Keys) {
  Write-Icon (Join-Path $res "mipmap-$density/ic_launcher.png") $densities[$density] .70
  # The complete silhouette fits the 66dp adaptive-icon safe circle.
  Write-Icon (Join-Path $res "mipmap-$density/ic_launcher_foreground.png") ([int]($densities[$density] * 2.25)) .52
}
Write-Icon (Join-Path $PSScriptRoot 'launcher-1024.png') 1024 .70
Write-Output ('Source background: #{0:X2}{1:X2}{2:X2}' -f $background.R,$background.G,$background.B)
$source.Dispose()
