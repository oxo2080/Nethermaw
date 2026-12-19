Add-Type -AssemblyName System.Drawing
$d=(Resolve-Path Modele/Nethermaw_V2/UI).Path
$s=[Drawing.Bitmap]::new(1360,820)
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
PaintLabel 'N E T H E R M A W' 680 60 43 'ead7b3' 'Georgia'
PaintLabel 'I N T E R F E J S    /    0 1' 680 110 16 'a69279'
PaintFrame Panel 42 160 382 610
PaintLabel 'M E N U' 233 207 22 'ceb894'
$i=0
foreach($n in 'Selected','Hover','Default','Pressed','Disabled','Danger'){
 $y=247+80*$i
 PaintFrame $n 74 $y 318 54
 $txt=@('P L A Y','R E D E E M   C O D E','S E T T I N G S','B A C K','C U S T O M I Z E','D E L E T E')[$i]
 $color=@('99f4da','ffe9c3','eee3cd','c4b391','87818b','ff9c92')[$i]
 PaintLabel $txt 233 ($y+27) 18 $color
 $i++
}
PaintFrame Panel 456 160 862 610
PaintLabel 'H U D' 887 207 22 'ceb894'
PaintSprite Icon_HP 564 251 32 32
PaintBar HP 608 258 26 18 20 15
PaintLabel '75 / 100' 1180 267 18
PaintSprite Icon_Stamina 568 297 24 24
PaintBar Stamina 608 302 26 12 20 12
PaintSprite Icon_Rhythm 568 335 24 24
PaintBar Rhythm 608 341 174 10 3 2
PaintLabel 'I N   C O M B A T' 882 395 17 'f17b79'
PaintSprite Icon_Hunger 524 489 32 32
PaintLabel 'HUNGER' 610 505 16
PaintBar Hunger 670 499 15 12 10 7
PaintSprite Icon_Thirst 524 538 32 32
PaintLabel 'THIRST' 610 554 16
PaintBar Thirst 670 548 15 12 10 4
$i=0
foreach($n in 'Back','Check','Lock','Close','Next'){
 $x=920+65*$i
 PaintFrame Default $x 507 53 53
 PaintSprite "Icon_$n" ($x+11) 518 32 32
 $i++
}
PaintLabel '+3 SKILL POINTS' 882 643 17 '83dece'
PaintFrame Input 510 666 756 62
PaintLabel 'LV  8' 569 697 20 'e8d2a9'
PaintBar XP 625 690 25 14 20 13
PaintLabel '130 / 200 XP' 1192 697 15 '95e8d4'
$s.Save("$d\Interface.png",[Drawing.Imaging.ImageFormat]::Png)
$cache.Values|ForEach-Object {$_.Dispose()};$g.Dispose();$s.Dispose()