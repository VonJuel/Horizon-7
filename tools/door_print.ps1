# Build the Cyrillic ink mask for the 24 room signs. Runtime needs only the PNG.
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
$root=Split-Path -Parent $PSScriptRoot
$source=Get-Content -LiteralPath (Join-Path $root 'station.gd') -Raw -Encoding UTF8
$block=($source -split 'const ROOMS = ')[1].Split('var g',[StringSplitOptions]::None)[0]
$rooms=[regex]::Matches($block, '"([^"]+)"')
if ($rooms.Count -ne 24){throw "Expected 24 room names"}
$img=[Drawing.Bitmap]::new(384*4,128*6)
$context=[Drawing.Graphics]::FromImage($img)
$context.Clear([Drawing.Color]::Black)
$context.SmoothingMode=[Drawing.Drawing2D.SmoothingMode]::AntiAlias
$family=[Drawing.FontFamily]::new('Impact')
function Write-Stencil([string]$word,[single]$cx,[single]$cy,[single]$width,[single]$height){
    $p=[Drawing.Drawing2D.GraphicsPath]::new()
    $p.AddString($word,$family,0,100,[Drawing.PointF]::Empty,[Drawing.StringFormat]::GenericTypographic)
    $b=$p.GetBounds()
    $sx=[Math]::Min($height/$b.Height*1.17,$width/$b.Width)
    $sy=[Math]::Min($height/$b.Height,$sx*1.82)
    $m=[Drawing.Drawing2D.Matrix]::new($sx,0,0,$sy,($cx-($b.X+$b.Width/2)*$sx),($cy-($b.Y+$b.Height/2)*$sy))
    $p.Transform($m)
    $context.FillPath([Drawing.Brushes]::White,$p)
    $m.Dispose()
    $p.Dispose()
}
for ($i=0; $i -lt 24; $i++){
    $level=[int][Math]::Floor($i/6)
    $x=$level*384
    $y=($i%6)*128
    $name=$rooms[$i].Groups[1].Value.ToUpperInvariant()
    $code='{0}{1:00}' -f 'ABCD'[$level],($i%6+1)
    if($name.Contains(' ') -and $name.Length -gt 10){
        $words=$name.Split(' ')
        Write-Stencil $words[0] ($x+128) ($y+40) 216 39
        Write-Stencil $words[1] ($x+128) ($y+87) 216 39
    }else{
        Write-Stencil $name ($x+128) ($y+64) 216 53
    }
    Write-Stencil $code ($x+320) ($y+64) 101 64
}
$img.Save((Join-Path $root 'assets/industrial/door_ink.png'),[Drawing.Imaging.ImageFormat]::Png)
$context.Dispose()
$img.Dispose()
$img=[Drawing.Bitmap]::new(384,256)
$context=[Drawing.Graphics]::FromImage($img)
$context.Clear([Drawing.Color]::Black)
$context.SmoothingMode=[Drawing.Drawing2D.SmoothingMode]::AntiAlias
Write-Stencil 'УПАКОВКА' 128 64 216 53
Write-Stencil '01' 320 64 101 64
Write-Stencil 'ОТПРАВКА' 128 192 216 53
Write-Stencil '02' 320 192 101 64
$img.Save((Join-Path $root 'assets/industrial/parcel_ink.png'),[Drawing.Imaging.ImageFormat]::Png)
$context.Dispose()
$family.Dispose()
$img.Dispose()
