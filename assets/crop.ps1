Add-Type -AssemblyName System.Drawing
$src = 'C:\Users\aranx\CascadeProjects\velocimetro\assets\aranximetro.png'
$dst = 'C:\Users\aranx\CascadeProjects\velocimetro\assets\aranximetro.png'
$img = [System.Drawing.Image]::FromFile($src)
$w = $img.Width
$h = $img.Height
$pad = [int]($w * 0.08)
$nw = $w - 2 * $pad
$nh = $h - 2 * $pad
$bmp = New-Object System.Drawing.Bitmap($w, $h)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$g.DrawImage($img, [System.Drawing.Rectangle]::new(0, 0, $w, $h), [System.Drawing.Rectangle]::new($pad, $pad, $nw, $nh), [System.Drawing.GraphicsUnit]::Pixel)
$g.Dispose()
$bmp.Save($dst, [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()
$img.Dispose()
