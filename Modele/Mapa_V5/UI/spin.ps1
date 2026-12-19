Add-Type -AssemblyName System.Drawing
$ui=$PSScriptRoot
$frames=Join-Path $env:TEMP ('Brink'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $frames|Out-Null
$bg=[Drawing.Image]::FromFile("$ui\..\Pass.png")
$portraits=0..3|ForEach-Object {[Drawing.Image]::FromFile("$ui\R1$($_)0.png")}
$names='Striped','Dun','Albino','Shadowpelt'
$colors='#EBD9BA','#8ADDC8','#CCAAFF','#FFCC77'
$gold='#DFC08C'
$white='#F4E9D1'
function Paint-Text($str,$x,$y,$size,$color,$font='Georgia'){
 $f=[Drawing.Font]::new($font,[single]$size,[Drawing.FontStyle]::Regular,[Drawing.GraphicsUnit]::Pixel)
 $brush=[Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml($color))
 $w=$g.MeasureString($str,$f).Width
 $g.DrawString($str,$f,$brush,[single]($x-$w/2),[single]$y)
 $brush.Dispose();$f.Dispose()
}
$dark=[Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(176,4,10,19))
$panel=[Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(217,9,15,22))
$border=[Drawing.Pen]::new([Drawing.Color]::FromArgb(150,225,192,132),1)
for($i=-1;$i -lt 108;$i++){
 $bmp=[Drawing.Bitmap]::new(1280,720)
 $g=[Drawing.Graphics]::FromImage($bmp)
 $g.SmoothingMode='AntiAlias';$g.TextRenderingHint='AntiAliasGridFit'
 $g.DrawImage($bg,0,-40,1280,800)
 $g.FillRectangle($dark,0,0,1280,720)
 $t=[Math]::Max(0,[Math]::Min(1,($i-11)/69.6))
 $q=1-[Math]::Pow(1-$t,3)
 $idx=(1+[int][Math]::Floor(22*$q))%4
 $tone=$colors[$idx]
 $pen=[Drawing.Pen]::new([Drawing.ColorTranslator]::FromHtml($tone),1.4)
 if($i -lt 0){
  $g.FillRectangle($panel,62,70,570,572)
  Paint-Text '◇' 347 121 72 $gold
  Paint-Text 'NETHERMAW' 347 218 67 $white
  Paint-Text 'T H E    B R I N K' 347 311 15 $gold 'Segoe UI'
  $j=0
  foreach($label in 'P L A Y','R E D E E M    C O D E','S E T T I N G S'){
   $g.DrawRectangle($border,184,(382+60*$j),326,48)
   Paint-Text $label 347 (396+60*$j) 14 $white 'Segoe UI'
   $j++
  }
  $bmp.Save("$ui\Menu_Concept.png")
 }else{
  Paint-Text 'N E T H E R M A W     /     T H E   B R I N K' 640 25 15 $gold 'Segoe UI'
  $g.TranslateTransform(640,336)
  $g.RotateTransform([single](1080*$q))
  foreach($rad in 183,210,229){$g.DrawEllipse($pen,(-$rad),(-$rad),(2*$rad),(2*$rad))}
  for($j=0;$j -lt 96;$j++){
   $g.DrawLine($pen,0,214,0,$(if($j%4){220}else{228}))
   if(!($j%12)){$g.DrawLine($pen,-9,228,0,249);$g.DrawLine($pen,9,228,0,249);$g.DrawLine($pen,0,183,0,214)}
   $g.RotateTransform(3.75)
  }
  $g.ResetTransform()
  $g.DrawImage($portraits[$idx],430,40,420,560)
  foreach($x in 44,921){
   $g.FillRectangle($panel,$x,132,315,443)
   $g.DrawRectangle($border,$x,132,315,443)
  }
  Paint-Text '01    /    O R I G I N' 201 161 14 $gold 'Segoe UI'
  Paint-Text 'Choose a race' 201 192 32 $white
  $j=0
  foreach($label in 'Human','Beastkin','Deepborn'){
   $g.DrawRectangle($(if($j -eq 1){$pen}else{$border}),72,(256+56*$j),258,45)
   Paint-Text $label 201 (266+56*$j) 19 $(if($j -eq 1){$tone}else{$white})
   $j++
  }
  Paint-Text '02    /    A P P E A R A N C E' 201 457 14 $gold 'Segoe UI'
  Paint-Text 'Hair     ·     Messy' 201 494 21 $white
  Paint-Text '03    /    V A R I A N T' 1078 161 14 $gold 'Segoe UI'
  Paint-Text 'Variant spin' 1078 192 32 $white
  for($j=0;$j -lt 4;$j++){
   Paint-Text $names[$j] 1030 (268+43*$j) 21 $(if($j -eq $idx){$tone}else{$white})
   Paint-Text ((40-10*$j).ToString()+'%') 1171 (271+43*$j) 16 $colors[$j] 'Segoe UI'
  }
  $g.DrawRectangle($pen,950,476,258,54)
  Paint-Text $(if($t -eq 1){'L E G E N D A R Y'}elseif($t -eq 0){'R E R O L L'}else{'R O L L I N G . . .'}) 1079 493 14 $tone 'Segoe UI'
  Paint-Text 'B E A S T K I N     /     L U P I N E' 640 604 14 $gold 'Segoe UI'
  Paint-Text $names[$idx] 640 631 44 $tone
  $bmp.Save((Join-Path $frames ($i.ToString('D3')+'.png')))
  if($i -eq 97){$bmp.Save("$ui\Creator_Concept.png")}
 }
 $pen.Dispose();$g.Dispose();$bmp.Dispose()
}
& ffmpeg -loglevel error -y -framerate 24 -i "$frames\%03d.png" -c:v libx264 -pix_fmt yuv420p -crf 17 -movflags +faststart "$ui\Spin.mp4"
if($LASTEXITCODE -eq 0){Get-ChildItem -LiteralPath $frames -Filter '*.png'|Remove-Item;Remove-Item -LiteralPath $frames}
