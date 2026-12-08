param([string]$Configuration = 'Release')
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$build = Join-Path $root 'build'
$stage = Join-Path $build 'StageTracks_release_stage'
$downloads = Join-Path $root 'release-artifacts'
$site = if (Test-Path -LiteralPath (Join-Path $root 'Pagina oficial/site/package.json')) {
    Join-Path $root 'Pagina oficial/site'
} else {
    $root
}
$publicDownloads = Join-Path $site 'public/downloads'
$reaperSource = Join-Path $root 'Reaper-Control-Studio-Reaper-files'
$studioHtml = Join-Path $root 'web/studio.html'
$reaperHtml = Join-Path $reaperSource 'Reaper Control Studio.html'
$controlStudioHtml = Join-Path $PSScriptRoot 'ControlStudio/REAPER_CONTROL_STUDIO_3.html'
$artifacts = Join-Path $build 'StageTracks_artefacts/Release'
& (Join-Path $root 'tools/generate_app_icon.ps1')
Copy-Item -LiteralPath (Join-Path $root 'assets/app-icon.ico') -Destination (Join-Path $PSScriptRoot 'ControlStudio/reaper.ico') -Force
Copy-Item -LiteralPath (Join-Path $root 'assets/app-icon.ico') -Destination (Join-Path $root 'assets/reaper.ico') -Force
Copy-Item -LiteralPath (Join-Path $root 'assets/app-icon.ico') -Destination (Join-Path $root 'assets/reaper.icos') -Force
Copy-Item -LiteralPath (Join-Path $root 'assets/app-icon.png') -Destination (Join-Path $root 'assets/reaper.png') -Force
Copy-Item -LiteralPath $studioHtml -Destination $reaperHtml -Force
Copy-Item -LiteralPath $studioHtml -Destination $controlStudioHtml -Force
cmake -S $root -B $build
if ($LASTEXITCODE -ne 0) { throw 'No se pudo actualizar la configuración/iconos de CMake.' }
cmake --build $build --config $Configuration --target StageTracks
if ($LASTEXITCODE -ne 0) { throw 'Falló la compilación de StageCue.' }
$studioProject = Join-Path $PSScriptRoot 'ControlStudio/REAPERControlStudio.csproj'
$studioPublish = Join-Path $build 'ControlStudio_publish'
New-Item -ItemType Directory -Force -Path $studioPublish | Out-Null
dotnet publish $studioProject --configuration $Configuration --output $studioPublish
if ($LASTEXITCODE -ne 0) { throw 'Falló la compilación de Reaper Control Studio.' }
if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
New-Item -ItemType Directory -Force -Path $stage, $downloads, $publicDownloads | Out-Null
foreach ($legacyArtifact in @('StageTracks-Setup-windows-x64.exe', 'StageTracks-portable-windows-x64.zip')) {
    $legacyPath = Join-Path $downloads $legacyArtifact
    if (Test-Path -LiteralPath $legacyPath) { Remove-Item -LiteralPath $legacyPath -Force }
}
Copy-Item -LiteralPath (Join-Path $artifacts 'StageCue.exe') -Destination $stage
Copy-Item -LiteralPath (Join-Path $artifacts 'app-icon.png') -Destination $stage
Copy-Item -LiteralPath (Join-Path $root 'assets/app-icon.ico') -Destination $stage
Copy-Item -LiteralPath (Join-Path $artifacts 'Pads') -Destination $stage -Recurse
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'community-config.json') -Destination $stage
@('StageCue para Windows x64','','Portable: ejecuta StageCue.exe desde esta carpeta. Conserva juntos Pads y app-icon.png.','Instalador: crea accesos directos en el escritorio y menú Inicio.','Los proyectos y ajustes del usuario se conservan en %APPDATA%\StageTracks.','Requisito: Windows 10/11 x64 con Microsoft Edge WebView2 Runtime.') | Set-Content -Encoding UTF8 (Join-Path $stage 'LEEME.txt')
$portable = Join-Path $downloads 'StageCue-portable-windows-x64.zip'
Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $portable -Force
$targetName = Join-Path $downloads 'StageCue-Setup-windows-x64.exe'
$studioExe = Join-Path $downloads 'Reaper Control Studio.exe'
$studioBuilt = Join-Path $studioPublish 'Reaper Control Studio.exe'
if (-not (Test-Path -LiteralPath $studioBuilt)) { throw 'No se encontró el ejecutable compilado de Reaper Control Studio.' }
Copy-Item -LiteralPath $studioBuilt -Destination $studioExe -Force
$iscc = (Get-Command 'ISCC.exe' -ErrorAction SilentlyContinue).Source
if (-not $iscc) {
    foreach ($candidate in @(
        (Join-Path ${env:ProgramFiles(x86)} 'Inno Setup 6/ISCC.exe'),
        (Join-Path $env:ProgramFiles 'Inno Setup 6/ISCC.exe')
    )) { if (Test-Path -LiteralPath $candidate) { $iscc = $candidate; break } }
}
if (-not $iscc) { throw 'No se encontró ISCC.exe. Instala Inno Setup 6.7.4 para generar el instalador guiado.' }
$installerScript = Join-Path $PSScriptRoot 'StageCueSetup.iss'
$installerOutput = & $iscc '/Qp' $installerScript 2>&1
if ($LASTEXITCODE -ne 0 -or -not (Test-Path $targetName)) {
    throw "No se pudo compilar el instalador guiado de StageCue. $(($installerOutput | Out-String).Trim())"
}
$releaseJson = [ordered]@{version='0.5.38';portable='https://github.com/Edu-space-IDC/StageTrack/releases/download/v0.5.38/StageCue-portable-windows-x64.zip';installer='https://github.com/Edu-space-IDC/StageTrack/releases/download/v0.5.38/StageCue-Setup-windows-x64.exe';installerUrl='https://github.com/Edu-space-IDC/StageTrack/releases/download/v0.5.38/StageCue-Setup-windows-x64.exe';reaperStudioExe='https://github.com/Edu-space-IDC/StageTrack/releases/download/v0.5.38/Reaper.Control.Studio.exe';updated=(Get-Date).ToUniversalTime().ToString('o')} | ConvertTo-Json
[System.IO.File]::WriteAllText((Join-Path $publicDownloads 'release.json'), $releaseJson, [System.Text.UTF8Encoding]::new($false))
$publicAssets = Join-Path $site 'public/assets'
Copy-Item -LiteralPath (Join-Path $root 'assets/app-icon.png') -Destination (Join-Path $publicAssets 'app-icon.png') -Force
Copy-Item -LiteralPath (Join-Path $root 'assets/app-icon.png') -Destination (Join-Path $reaperSource 'app-icon.png') -Force
Push-Location $site
try {
    npm run build
    if ($LASTEXITCODE -ne 0) { throw 'No se pudo compilar el sitio oficial.' }
} finally { Pop-Location }
$reaperZip = Join-Path $publicDownloads 'Reaper-Control-Studio-Reaper-files.zip'
Compress-Archive -Path (Join-Path $reaperSource '*') -DestinationPath $reaperZip -Force
Write-Host "Paquetes listos: $downloads"
