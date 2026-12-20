param(
    [ValidatePattern('^v[0-9]+\.[0-9]+\.[0-9]+(?:-[0-9A-Za-z.-]+)?$')]
    [string]$ReleaseTag
)

$ErrorActionPreference = 'Stop'
$buildDir = Join-Path $PSScriptRoot '../../build/windows'
$releaseDir = Join-Path $buildDir 'x64/runner/Release'
foreach ($file in 'pve_manager.exe', 'flutter_windows.dll', 'data/app.so', 'data/flutter_assets/AssetManifest.bin') {
    if (-not (Test-Path -LiteralPath (Join-Path $releaseDir $file) -PathType Leaf)) {
        throw "Missing $file. Run flutter build windows --release first."
    }
}

$info = (Get-Item -LiteralPath (Join-Path $releaseDir 'pve_manager.exe')).VersionInfo
$version = '{0}.{1}.{2}' -f $info.FileMajorPart, $info.FileMinorPart, $info.FileBuildPart
if ($ReleaseTag) {
    if ($ReleaseTag.Split('-')[0] -ne "v$version") {
        throw "Release tag $ReleaseTag does not match the Windows executable version $version."
    }
    $version = $ReleaseTag.Substring(1)
}

# Ship the redistributable CRT next to the app for machines without Visual Studio.
$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio/Installer/vswhere.exe'
$vs = & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (-not $vs) { throw 'Visual Studio C++ tools were not found.' }
$runtime = Get-ChildItem -Path "$vs/VC/Redist/MSVC/*/x64/Microsoft.VC*.CRT" -Directory |
    Sort-Object FullName -Descending | Select-Object -First 1
if (-not $runtime) { throw 'The Visual C++ x64 redistributable DLLs were not found.' }

# Use the same portable Inno Setup compiler locally and on GitHub runners.
$tools = Join-Path $buildDir 'inno-6.7.4'
$compiler = Join-Path $tools 'ISCC.exe'
if (-not (Test-Path -LiteralPath $compiler)) {
    $setup = Join-Path $buildDir 'innosetup-6.7.4.exe'
    $url = 'https://github.com/jrsoftware/issrc/releases/download/is-6_7_4/innosetup-6.7.4.exe'
    Invoke-WebRequest -Uri $url -OutFile $setup -MaximumRetryCount 3
    $expectedHash = 'a549929319f9120716677c685535ca4671e4b937b5fdc87e2585f32d8eb30e8c'
    if ((Get-FileHash -LiteralPath $setup -Algorithm SHA256).Hash -ne $expectedHash) {
        throw 'Inno Setup download failed SHA-256 verification.'
    }
    $arguments = @('/PORTABLE=1', '/CURRENTUSER', '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', "/DIR=`"$tools`"")
    $process = Start-Process -FilePath $setup -ArgumentList $arguments -WindowStyle Hidden -Wait -PassThru
    if ($process.ExitCode -ne 0) { throw "Inno Setup installation failed ($($process.ExitCode))." }
}

& $compiler /Qp "/DAppVersion=$version" "/DRuntimeDir=$($runtime.FullName)" (Join-Path $PSScriptRoot 'pve-manager.iss')
if ($LASTEXITCODE -ne 0) { throw "Installer compilation failed ($LASTEXITCODE)." }
