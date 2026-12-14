# Windows contact sheets from unmodified Godot and Blender PNGs.
param([switch]$Cafe)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$directory = Join-Path $PSScriptRoot '../renders'
function New-ProofCanvas([int]$width, [int]$height) {
    $script:sheet = [Drawing.Bitmap]::new($width, $height)
    $script:pen = [Drawing.Graphics]::FromImage($sheet)
    $pen.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $pen.TextRenderingHint = [Drawing.Text.TextRenderingHint]::AntiAliasGridFit
    $pen.Clear([Drawing.ColorTranslator]::FromHtml('#FCF1DE'))
}
function Add-ProofCaption([string]$copy, [int]$x, [int]$y, [int]$size, [string]$color, [string]$family = 'Segoe UI Semibold') {
    $brush = [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml($color))
    $font = [Drawing.Font]::new($family,$size,[Drawing.FontStyle]::Regular,[Drawing.GraphicsUnit]::Pixel)
    $pen.DrawString($copy,$font,$brush,$x,$y)
    $font.Dispose()
    $brush.Dispose()
}
function Add-ProofFrame([string]$name, [int]$x, [int]$y, [int]$width, [int]$height) {
    $im = [Drawing.Image]::FromFile((Join-Path $directory "$name.png"))
    $pen.DrawImage($im,$x,$y,$width,$height)
    $im.Dispose()
}
function Save-ProofSheet([string]$name) {
    $pen.Dispose()
    $sheet.Save((Join-Path $directory "$name.png"),[Drawing.Imaging.ImageFormat]::Png)
    $sheet.Dispose()
}
$ink = '#412121'
$teal = '#1F625D'
$red = '#A44429'
if ($Cafe) {
    New-ProofCanvas 1672 1772
    Add-ProofCaption 'Coffee Rewind' 38 25 50 $ink 'Georgia'
    Add-ProofCaption 'POST-JAM    /    CAFE COLLECTION' 1240 51 21 $teal
    $objects = 'morning_tea','butter_croissant','milk_break','glazed_ring','honey_and_spoon','biscuit_pair'
    $labels = 'Painted stoneware & brass','Butter croissant','Chocolate & milk','Dark chocolate glaze','Clover honey','Jam biscuit & chocolate chips'
    for ($i=0; $i -lt $objects.Count; $i++) {
        $x = 40 + 808 * ($i % 2)
        $y = 111 + 535 * [math]::Floor($i / 2)
        Add-ProofFrame "cafe/after_$($objects[$i])" $x $y 784 441
        Add-ProofCaption ("0$($i+1)     " + $labels[$i]) $x ($y+457) 26 $red
    }
    Save-ProofSheet 'cafe/tableware'
    New-ProofCanvas 1672 1600
    Add-ProofCaption 'Coffee Rewind' 38 20 50 $ink 'Georgia'
    Add-ProofCaption 'GODOT    /    COMPATIBILITY' 1342 44 20 $teal
    Add-ProofCaption 'Game Jam' 38 91 25 $red
    Add-ProofCaption 'Post-Jam Edition' 844 91 25 $teal
    $old = '../../docs/ui_menu','before_spawn','before_float_foam'
    $new = 'cafe/menu','cafe/after_spawn','cafe/after_float_foam'
    for ($i=0; $i -lt $old.Count; $i++) {
        Add-ProofFrame $old[$i] 40 (146 + 468*$i) 784 441
        Add-ProofFrame $new[$i] 848 (146 + 468*$i) 784 441
    }
    Save-ProofSheet 'cafe/comparison'
    return
}
New-ProofCanvas 1680 2148
Add-ProofCaption 'Coffee Rewind' 40 22 55 $ink 'Georgia'
Add-ProofCaption 'GODOT   /   COMPATIBILITY                                     01     PLAYER & PLATFORMS' 818 48 20 $teal
Add-ProofCaption 'Game Jam    /    v1.0.0' 44 101 28 $red
Add-ProofCaption 'Post-Jam    /    v1.1.0     (preview)' 848 101 28 $teal
$keys = @('spawn','face','coffee','foam')
$names = @('01    Tipped cup at spawn','02    Macchiato','03    Espresso     /     D4','04    Milk foam     /     C1')
foreach ($row in 0..3) {
    $y = 156 + 496 * $row
    Add-ProofFrame "before_$($keys[$row])" 48 $y 784 441
    Add-ProofFrame "after_$($keys[$row])" 848 $y 784 441
    Add-ProofCaption $names[$row] 44 ($y+450) 20 $ink
}
Save-ProofSheet 'compare'
New-ProofCanvas 1760 1776
Add-ProofCaption 'Coffee Rewind' 42 23 54 $ink 'Georgia'
Add-ProofCaption 'POST-JAM   /   MATERIAL STUDIES                                      BLENDER   /   CYCLES' 862 47 21 $teal
$keys = @('macchiato','espresso','crema','demitasse')
$names = @('01    Macchiato     /     Chestnut jelly','02    Espresso     /     Dark roast','03    Crema     /     Frothed milk','04    Demitasse     /     Painted stoneware')
foreach ($row in 0..3) {
    $y = 116 + 407 * $row
    Add-ProofCaption $names[$row] 44 $y 23 $red
    foreach ($col in 0..3) {
        Add-ProofFrame "$($keys[$row])_$($col+1)" (48 + $col * 421) ($y+39) 410 336
    }
}
Save-ProofSheet 'turntables'
