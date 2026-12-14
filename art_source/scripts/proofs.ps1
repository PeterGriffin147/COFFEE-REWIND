# Windows contact sheets from unmodified Godot and Blender PNGs.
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
