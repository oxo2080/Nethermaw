$dir=$PSScriptRoot
$tmp=Join-Path ([IO.Path]::GetTempPath()) "Nethermaw_Motion"
New-Item $tmp -ItemType Directory -Force | Out-Null
Set-Location $dir
Add-Type -AssemblyName System.Drawing
$bg=[Drawing.Image]::FromFile("$dir\..\Nethermaw_V3\Brand\Brink.png")
$logo=[Drawing.Image]::FromFile("$dir\..\Nethermaw_V3\Brand\Nethermaw.png")
$gold=[Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(225,193,140))
$paper=[Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(238,232,211))
$font=[Drawing.Font]::new('Georgia',20)
$tag=[Drawing.Font]::new('Consolas',12)
$center=[Drawing.StringFormat]::new()
$center.Alignment='Center'
$i=0
foreach($row in @('IDLE|Lupine|Moth|Feline','WALK|Human|Ursine|Mantis','RUN|Feline|Avian|Stoneheart','JUMP|Beetle|Moth|Spider')){
$a=$row.Split('|')
$b=[Drawing.Bitmap]::new(1280,720)
$g=[Drawing.Graphics]::FromImage($b)
$g.TextRenderingHint='AntiAliasGridFit'
$g.DrawImage($bg,0,0,1280,720)
$g.FillRectangle([Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(185,8,15,19)),0,0,1280,720)
$g.DrawImage($logo,25,8,285,95)
$g.DrawString("0$($i+1)   /   $($a[0])",$font,$paper,640,35,$center)
$g.DrawString("R 6    /    M O T I O N     S T U D Y",$tag,$gold,1076,43,$center)
$pen=[Drawing.Pen]::new([Drawing.Color]::FromArgb(105,201,175,127))
$g.DrawLine($pen,48,105,1232,105)
foreach($j in 0..2){
$x=220+420*$j
$g.FillEllipse([Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(116,2,4,7)),($x-113),542,226,28)
$g.DrawString($a[1+$j],$font,$paper,$x,623,$center)
$g.DrawLine($pen,($x-28),680,($x+28),680)
}
$b.Save("$tmp\board$i.png",[Drawing.Imaging.ImageFormat]::Png)
$g.Dispose();$b.Dispose()
ffmpeg -v error -y -i "$tmp\board$i.png" -f rawvideo -pix_fmt rgba "$tmp\board$i.raw"
$i++
}
$bg.Dispose();$logo.Dispose()
node movie.cjs "$tmp"