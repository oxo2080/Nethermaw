Add-Type -AssemblyName System.Drawing
$d=(Resolve-Path UI).Path
$s=[Drawing.Bitmap]::new(1440,810)
$g=[Drawing.Graphics]::FromImage($s)
$g.InterpolationMode='NearestNeighbor'
$g.PixelOffsetMode='Half'
$g.TextRenderingHint='AntiAliasGridFit'
$g.Clear([Drawing.ColorTranslator]::FromHtml('#101019'))
$cache=@{}
function PaintSprite($n,$x,$y,$w,$h){
 if(!$cache[$n]){$cache[$n]=[Drawing.Image]::FromFile("$d\$n.png")}
 $im=$cache[$n];$g.DrawImage($im,[Drawing.Rectangle]::new($x,$y,$w,$h),0,0,$im.Width,$im.Height,[Drawing.GraphicsUnit]::Pixel)
}
function PaintFrame($n,$x,$y,$w,$h){
 if(!$cache[$n]){$cache[$n]=[Drawing.Image]::FromFile("$d\$n.png")}
 $a=0,12,52,64;$b=0,12,20,32;$c=0,12,($w-12),$w;$e=0,12,($h-12),$h
 foreach($i in 0..2){foreach($j in 0..2){
 $g.DrawImage($cache[$n],[Drawing.Rectangle]::new(($x+$c[$i]),($y+$e[$j]),($c[$i+1]-$c[$i]),($e[$j+1]-$e[$j])),$a[$i],$b[$j],($a[$i+1]-$a[$i]),($b[$j+1]-$b[$j]),[Drawing.GraphicsUnit]::Pixel)
 }}
}
function PaintLabel($t,$x,$y,$sz,$color='f4ead7',$family='Consolas'){
 $f=[Drawing.Font]::new($family,$sz,[Drawing.FontStyle]::Regular,[Drawing.GraphicsUnit]::Pixel)
 $brush=[Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml("#$color"))
 $sf=[Drawing.StringFormat]::new();$sf.Alignment='Center';$sf.LineAlignment='Center'
 $g.DrawString($t,$f,$brush,[Drawing.PointF]::new($x,$y),$sf);$f.Dispose();$brush.Dispose();$sf.Dispose()
}
function PaintBar($name,$x,$y,$unit,$h,$n,$fill){
 for($k=0;$k -lt $n;$k++){ $kind=if($k -lt $fill){$name}else{'Empty'};PaintSprite "Fill_$kind" ($x+$unit*$k) $y ($unit-1) $h}
}

function PaintBackdrop {
 $g.InterpolationMode='HighQualityBicubic'
 PaintSprite '..\Brand\Brink' 0 0 1440 810
 $g.InterpolationMode='NearestNeighbor'
}
function SaveBoard($name){$s.Save("$d\..\$name.png",[Drawing.Imaging.ImageFormat]::Png)}
PaintBackdrop
$g.InterpolationMode='HighQualityBicubic'
PaintSprite '..\Brand\Nethermaw' 56 160 542 179
$g.InterpolationMode='NearestNeighbor'
PaintLabel 'The deeper you go, the worse it gets.' 327 367 19 'decaa9' 'Georgia'
$i=0
foreach($name in 'P L A Y','R E D E E M   C O D E','S E T T I N G S'){
 $y=429+68*$i
 $state=if(!$i){'Selected'}else{'Default'}
 PaintFrame $state 149 $y 356 54
 PaintLabel $name 327 ($y+27) 18
 $i++
}
PaintSprite Sigil 311 662 32 32
SaveBoard Menu
PaintBackdrop
function Strip($kind,$x,$y,$count,$n,$w,$h){
 for($i=0;$i -lt $count;$i++){
  $im=if($i -lt $n){$kind}else{'Empty'}
  PaintSprite "Fill_$im" ($x+$i*$w) $y $w $h
 }
}
PaintFrame Panel 498 22 444 99
PaintSprite Icon_HP 516 33 32 32
Strip HP 556 41 20 15 16 16
PaintLabel '75' 900 48 18
PaintSprite Icon_Stamina 524 69 16 16
Strip Stamina 556 73 20 12 16 8
PaintSprite Icon_Rhythm 524 89 16 16
Strip Rhythm 556 93 3 2 106 8
PaintFrame Panel 26 680 226 103
PaintSprite Icon_Hunger 42 699 32 32
Strip Hunger 84 711 10 6 14 8
PaintSprite Icon_Thirst 42 735 32 32
Strip Thirst 84 747 10 8 14 8
$i=0
foreach($icon in 'Sword','Whistle','Flask','Leaf','Camp','Bag'){
 $x=536+$i*62
 $n=if($i -eq 0){'Selected'}else{'Default'}
 PaintFrame $n $x 668 56 62
 PaintSprite "Icon_$icon" ($x+12) 678 32 32
 PaintLabel ($i+1) ($x+28) 718 13
 $i++
}
PaintFrame Panel 444 740 552 50
PaintLabel 'LV  8' 498 765 18 'eed3a7'
Strip XP 544 761 20 13 16 8
PaintLabel '130 / 200 XP' 925 765 15 '8ce9d3'
SaveBoard Hud
PaintBackdrop
$g.FillRectangle([Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(160,6,6,12)),0,0,1440,810)
PaintFrame Panel 282 165 876 480
PaintLabel 'Choose your character' 720 232 38 'f1debb' 'Georgia'
$i=0
foreach($state in 'Selected','Default','Default'){
 $x=329+$i*270
 PaintFrame $state $x 296 242 222
 PaintLabel ("S L O T   "+($i+1)) ($x+121) 331 16 'e5c597'
 if(!$i){
 PaintSprite Sigil ($x+89) 354 64 64
 PaintLabel 'LV  8' ($x+121) 444 19
 PaintLabel 'Layer 2' ($x+121) 476 16 'b9daca'
 }else{
 $ico=if($i -eq 1){'Next'}else{'Lock'}
 PaintSprite "Icon_$ico" ($x+105) 384 32 32
 $txt=if($i -eq 1){'New character'}else{'Unlock'}
 PaintLabel $txt ($x+121) 453 18
 }
 $i++
}
$i=0
foreach($label in 'Back','Customize','Delete','Load'){
 $x=329+200*$i
 PaintFrame (@('Default','Default','Danger','Selected')[$i]) $x 552 182 48
 PaintLabel $label ($x+91) 576 18
 $i++
}
SaveBoard Slots
PaintBackdrop
PaintFrame Panel 80 94 565 622
PaintLabel 'Create your character' 362 157 36 'f1debb' 'Georgia'
PaintLabel 'O U T F I T' 362 218 18 '8ee3cf'
$i=0
foreach($name in 'Guild Recruit','Gatherer',"Smith's Apprentice","Alchemist's Apprentice"){
 $y=265+75*$i
 $state=if($i -eq 1){'Selected'}else{'Default'}
 PaintFrame $state 149 $y 424 58
 PaintLabel $name 361 ($y+29) 20
 $i++
}
PaintFrame Default 149 614 198 52
PaintFrame Hover 375 614 198 52
PaintLabel 'Back' 248 640 19
PaintLabel 'Next' 474 640 19
PaintFrame Panel 813 201 408 410
PaintLabel 'Gatherer' 1017 262 30 'f1debb' 'Georgia'
$im=[Drawing.Image]::FromFile("$d\..\Clothes\Stages.png")
$g.DrawImage($im,[Drawing.Rectangle]::new(889,302,256,256),16,304,256,256,[Drawing.GraphicsUnit]::Pixel)
$im.Dispose()
SaveBoard Outfit
$cache.Values|ForEach-Object {$_.Dispose()};$g.Dispose();$s.Dispose()
