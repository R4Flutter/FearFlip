# Packs the Windows export into an MSIX for the Microsoft Store (the Store signs it: no certificate to buy).
#
# 1. Partner Center > Apps and games > New product > reserve the name "FearFlip".
# 2. That product's Product management > Product identity gives the three values below.
# 3. powershell -ExecutionPolicy Bypass -File store\build_msix.ps1 -Export `
#        -Name "12345Publisher.FearFlip" -Publisher "CN=XXXXXXXX-XXXX-..." -PublisherDisplayName "Your publisher name"
# 4. Upload build\msix\FearFlip_<version>_x64.msix as the submission's package.
#
# -Export re-exports the game first (Godot "Windows Desktop" preset, release). Without it the last export in
# build\windows is packed.
param(
	[string]$Name = "FearFlip.Local",
	[string]$Publisher = "CN=FearFlipLocal",
	[string]$PublisherDisplayName = "FearFlip",
	[string]$Version = "1.0.0.0",
	[switch]$Export,
	[string]$Godot = "C:\Users\rajna\OneDrive\Desktop\Godot_v4.7.2-stable_win64.exe"
)
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$game = Join-Path $root "build\windows"
$out = Join-Path $root "build\msix"
$stage = Join-Path $out "stage"

if ($Export) {
	New-Item -ItemType Directory -Force $game | Out-Null
	$p = Start-Process -FilePath $Godot -ArgumentList "--headless", "--path", "`"$root\godot`"", "--export-release",
		"`"Windows Desktop`"", "`"$game\FearFlip.exe`"" -NoNewWindow -PassThru -Wait
	if ($p.ExitCode -ne 0) { throw "Godot export failed ($($p.ExitCode))" }
}
if (-not (Test-Path "$game\FearFlip.exe")) { throw "No export in ${game}: run with -Export" }
if ($Version -notmatch '^\d+\.\d+\.\d+\.0$') { throw "Store versions end in .0 (got $Version)" }

if (Test-Path $stage) { Remove-Item -Recurse -Force $stage }
New-Item -ItemType Directory -Force "$stage\Assets" | Out-Null
Copy-Item "$game\*" $stage -Recurse -Exclude "*.console.exe"

# Tile and Store logos from the game's icon, each at its declared size, on the game's near-black.
Add-Type -AssemblyName System.Drawing
$icon = [System.Drawing.Image]::FromFile("$root\godot\icon.png")
function Save-Logo([string]$file, [int]$w, [int]$h) {
	$bmp = New-Object System.Drawing.Bitmap $w, $h
	$g = [System.Drawing.Graphics]::FromImage($bmp)
	$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
	$g.Clear([System.Drawing.Color]::FromArgb(255, 1, 2, 3))
	$side = [Math]::Min($w, $h)
	$g.DrawImage($icon, [int](($w - $side) / 2), [int](($h - $side) / 2), $side, $side)
	$g.Dispose()
	$bmp.Save("$stage\Assets\$file", [System.Drawing.Imaging.ImageFormat]::Png)
	$bmp.Dispose()
}
Save-Logo "StoreLogo.png" 50 50
Save-Logo "Square44x44Logo.png" 44 44
Save-Logo "Square150x150Logo.png" 150 150
Save-Logo "Wide310x150Logo.png" 310 150
$icon.Dispose()

@"
<?xml version="1.0" encoding="utf-8"?>
<Package xmlns="http://schemas.microsoft.com/appx/manifest/foundation/windows10"
	xmlns:uap="http://schemas.microsoft.com/appx/manifest/uap/windows10"
	xmlns:rescap="http://schemas.microsoft.com/appx/manifest/foundation/windows10/restrictedcapabilities"
	IgnorableNamespaces="uap rescap">
	<Identity Name="$Name" Publisher="$Publisher" Version="$Version" ProcessorArchitecture="x64" />
	<Properties>
		<DisplayName>FearFlip</DisplayName>
		<PublisherDisplayName>$PublisherDisplayName</PublisherDisplayName>
		<Logo>Assets\StoreLogo.png</Logo>
	</Properties>
	<Dependencies>
		<TargetDeviceFamily Name="Windows.Desktop" MinVersion="10.0.17763.0" MaxVersionTested="10.0.22621.0" />
	</Dependencies>
	<Resources>
		<Resource Language="en-us" />
	</Resources>
	<Applications>
		<Application Id="FearFlip" Executable="FearFlip.exe" EntryPoint="Windows.FullTrustApplication">
			<uap:VisualElements DisplayName="FearFlip" Description="A first-person horror maze: find the keys, escape the Devil."
				BackgroundColor="transparent" Square150x150Logo="Assets\Square150x150Logo.png"
				Square44x44Logo="Assets\Square44x44Logo.png">
				<uap:DefaultTile Wide310x150Logo="Assets\Wide310x150Logo.png" />
			</uap:VisualElements>
		</Application>
	</Applications>
	<Capabilities>
		<rescap:Capability Name="runFullTrust" />
	</Capabilities>
</Package>
"@ | Set-Content -Encoding UTF8 "$stage\AppxManifest.xml"

$makeappx = Get-ChildItem "${env:ProgramFiles(x86)}\Windows Kits\10\bin\*\x64\makeappx.exe" | Sort-Object FullName | Select-Object -Last 1
if ($null -eq $makeappx) { throw "makeappx.exe not found: install the Windows 10/11 SDK" }
$msix = Join-Path $out ("FearFlip_{0}_x64.msix" -f $Version)
& $makeappx.FullName pack /d $stage /p $msix /o
if ($LASTEXITCODE -ne 0) { throw "makeappx failed ($LASTEXITCODE)" }
Write-Host "Packed $msix ($([Math]::Round((Get-Item $msix).Length / 1MB)) MB)"
