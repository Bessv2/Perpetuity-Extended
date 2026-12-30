# Package Perpetuity Extended as one ZIP. It is scripts only and needs just VISE,
# which players install themselves, so nothing is compiled.
# Keep the repository in a short path. Windows PowerShell can't read past 260 characters.
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
try {
    node source/build.cjs --release
    if ($LASTEXITCODE) { throw 'Luau packaging failed' }
    $header=Get-Content source\release\Extended\scripts\PerpetuityExtended.luau -TotalCount 1
    if ($header -notmatch '^-- Perpetuity Extended ([^|]+?) \|') { throw 'Version missing from the packaged script' }
    $zip=Join-Path $PSScriptRoot ('build\Perpetuity-Extended-'+$Matches[1].Replace(' ','-')+'.zip')
    New-Item -ItemType Directory -Force build | Out-Null
    if (Test-Path $zip) { Remove-Item -LiteralPath $zip }
    # The names matter to mod managers. See BUILD.md.
    $files=[ordered]@{'INSTALL.txt'='README.txt';'GUIDE.md'='Player guide.md';
        'docs/ADDONS.md'='Add-on guide.md';'LICENSE'='Licenses/LICENSE';'NOTICE.md'='Licenses/NOTICE.md';'NOTICES.txt'='Licenses/NOTICES.txt'}
    $root=(Resolve-Path source\release\Extended).Path
    Get-ChildItem "$root\scripts" -Recurse -File | ForEach-Object { $files[$_.FullName]=$_.FullName.Substring($root.Length+1).Replace('\','/') }
    Add-Type -AssemblyName System.IO.Compression,System.IO.Compression.FileSystem
    $archive=[IO.Compression.ZipFile]::Open($zip,'Create')
    try { foreach ($file in $files.Keys) {
        [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive,(Resolve-Path -LiteralPath $file).Path,$files[$file]) | Out-Null
    } } finally { $archive.Dispose() }
    Copy-Item setup\Perpetuity-Extended-Setup.cmd build -Force
    & .\setup\test-setup.ps1 -Package $zip
    if ($LASTEXITCODE) { throw 'The setup tests failed' }
    Write-Output "$zip / $($files.Count) files / SHA-256 $((Get-FileHash -LiteralPath $zip).Hash.ToLowerInvariant())"
} finally { Pop-Location }
