param(
    [Parameter(Mandatory)]
    [string] $AppDirectory,

    [ValidateSet('x64', 'arm64')]
    [string] $Architecture = 'x64'
)

$ErrorActionPreference = 'Stop'
$repo = Join-Path $PSScriptRoot '..\..'
$hostDirectory = Join-Path $repo 'experiments\linux-playback-host'
$manifest = Get-Content -Raw (Join-Path $hostDirectory 'package.json') | ConvertFrom-Json
$version = ($manifest.devDependencies.electron -split '#', 2)[1]
if ($version -ne 'v44.9.3+wvcus') {
    throw "Update the Windows helper checksums for $version."
}
$checksums = @{
    x64 = '1ab1e5aa4566f218873d272af1a57c6162ad83911a69bbd4b0e341c37c6c40fc'
    arm64 = 'e6f47d0e96ba85d785d79a54f6f88adc938c1fa3579752dfaf99bce9dc34cca8'
}
$asset = "electron-$version-win32-$Architecture.zip"
$archive = Join-Path ([System.IO.Path]::GetTempPath()) (New-Guid).ToString()
$archive += '.zip'
$destination = Join-Path $AppDirectory 'spotifast-free-helper'
if (Test-Path -LiteralPath $destination) {
    throw "The helper destination already exists: $destination"
}

try {
    Invoke-WebRequest -Uri "https://github.com/castlabs/electron-releases/releases/download/$version/$asset" -OutFile $archive
    if ((Get-FileHash -LiteralPath $archive).Hash -ne $checksums[$Architecture]) {
        throw "Checksum mismatch for $asset."
    }
    Expand-Archive -LiteralPath $archive -DestinationPath $destination
} finally {
    if (Test-Path -LiteralPath $archive) {
        Remove-Item -LiteralPath $archive
    }
}

$app = Join-Path $destination 'resources\app'
New-Item -ItemType Directory -Path $app | Out-Null
Remove-Item -LiteralPath (Join-Path $destination 'resources\default_app.asar')
$appFiles = 'main.js', 'bridge.js', 'package.json' | ForEach-Object { Join-Path $hostDirectory $_ }
$appFiles += Join-Path $repo 'experiments\macos-playback-host\Diagnostics.js'
Copy-Item -LiteralPath $appFiles -Destination $app
Copy-Item -LiteralPath (Join-Path $repo 'LICENSE') -Destination (Join-Path $destination 'LICENSE.spotifast')
