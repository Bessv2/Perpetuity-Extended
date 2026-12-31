<# : Perpetuity Extended Setup. Double-click to install, update or uninstall.
@echo off
rem Commands, for scripts and shortcuts:
rem   Perpetuity-Extended-Setup.cmd install    ["runner folder"]
rem   Perpetuity-Extended-Setup.cmd uninstall  ["runner folder"]
rem   Perpetuity-Extended-Setup.cmd setting    ["runner folder"]   only fixes vise.ini
rem   Perpetuity-Extended-Setup.cmd key "Page Down" ["runner folder"]   sets the menu key
rem   Perpetuity-Extended-Setup.cmd check      ["runner folder"]   only looks, changes nothing
setlocal DisableDelayedExpansion
title Perpetuity Extended Setup
set "PE_SELF=%~f0"
set "PE_1=%~1"
set "PE_2=%~2"
set "PE_3=%~3"
rem Keep Windows PowerShell from loading PowerShell 7's modules.
set "PSModulePath="
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -Command "& ([scriptblock]::Create([IO.File]::ReadAllText($env:PE_SELF)))"
exit /b %ERRORLEVEL%
#>
# Everything below is PowerShell. It only writes the mod's own files and three lines
# of vise.ini, in the runner folder you choose. It downloads nothing.
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.IO.Compression,System.IO.Compression.FileSystem
$here=[IO.Path]::GetDirectoryName($env:PE_SELF)
$oldestVise=[version]'0.9.7'
# VISE's storage limits at their maximum. It reads the first one under both headings.
$limits=@(
    @{Key='text_label_store_kib';Most=2048;Under='vise';Read=@('vise')}
    @{Key='text_label_max_overrides';Most=4096;Under='vise';Read=@('vise')}
    @{Key='max_storage_bytes';Most=1048576;Under='luau';Read='vise','luau'}
)
$main='scripts/PerpetuityExtended.luau'
$mainOff='scripts/.disabled/PerpetuityExtended.luau'
$ours='^scripts/(PerpetuityExtended\.luau|lib/perpetuityextended_\w+\.luau|PerpetuityExtendedAudio/[\w-]+\.wav|PerpetuityExtendedFonts/[\w-]+\.(ttf|txt)|PerpetuityExtendedArt/[\w-]+\.png)$'
$folders='scripts','scripts/.disabled','scripts/lib','scripts/PerpetuityExtendedAudio','scripts/PerpetuityExtendedFonts','scripts/PerpetuityExtendedArt'
$latin=[Text.Encoding]::GetEncoding(28591)
# The player's menu key. It isn't in the ZIP, so updates and mod managers leave it alone.
$keyFile='scripts/lib/user_perpetuityextended.luau'
$menuKeys='Page Down','Page Up','Home','End','Insert','F1','F2','F3','F4','F5','F6','F7','F8','F9','F10','F11'

function Join-Rel($root,$rel) { [IO.Path]::Combine($root,$rel.Replace('/','\')) }
function Test-File($root,$rel) { [IO.File]::Exists((Join-Rel $root $rel)) }

# The mod's files that are in a runner folder now, switched off or not.
function Get-ModFiles($root) {
    foreach ($folder in $folders) {
        $path=Join-Rel $root $folder
        if ([IO.Directory]::Exists($path)) {
            foreach ($file in [IO.Directory]::GetFiles($path)) {
                $rel="$folder/"+[IO.Path]::GetFileName($file)
                if ($rel -eq $mainOff -or $rel -match $ours) { $rel }
            }
        }
    }
}
# Where mods load from. Tequila's native PC renderer uses the VISE in "native" if there
# is one, and otherwise shares the main folder with Classic.
function Get-Roots($runner) {
    $roots=@($runner,(Join-Rel $runner 'native') | Where-Object { (Test-File $_ 'vise_core.dll') -or @(Get-ModFiles $_).Count })
    if ($roots.Count) { $roots } else { $runner }
}
# The runner folder as Tequila's launcher knows it, and the renderer chosen on its Play tab.
function Get-Tequila {
    try {
        $config=[IO.File]::ReadAllText("$env:APPDATA\app.tequila.launcher\launcher-config.json") | ConvertFrom-Json
        @{Runner=[IO.Path]::GetFullPath([IO.Path]::GetDirectoryName($config.paths.larpExe)).TrimEnd('\');Native=$config.launch.engine -eq 'native'}
    } catch { }
}
function Get-Renderer($runner) {
    if (-not (Test-File $runner 'tequila.exe')) { return }
    $program=Test-File $runner 'native/tequila-native.exe'
    $native=Join-Rel $runner 'native'; $ownVise=Test-File $native 'vise_core.dll'; $vise=Test-File $runner 'vise_core.dll'
    $chosen=Get-Tequila
    if (-not $chosen -or $chosen.Runner -ne $runner.TrimEnd('\')) {
        "Tequila, $(if ($program) { 'with' } else { 'without' }) the native PC renderer. Its launcher isn't set to this folder, so setup can't tell which one you play."
        return
    }
    if (-not $chosen.Native) {
        'Tequila. The native PC renderer is off, so you play Classic.'
        if ($ownVise -and -not $vise) { "VISE is only in the native folder, so the mod won't run in Classic. Turn on the native PC renderer in Tequila, or install VISE in the main folder." }
        return
    }
    "Tequila. The native PC renderer is on, and it loads mods from the $(if ($ownVise) { 'native' } else { 'main' }) folder."
    if (-not $program) { 'But native\tequila-native.exe is missing, so Tequila starts Classic. Update or repair Tequila.' }
    elseif (-not (Test-File $native 'render.pack')) { 'Tequila prepares the game the first time you start it this way, which can take a while.' }
}

# A write-protected file can be moved, but not deleted.
function Remove-Old($path) {
    if (-not [IO.File]::Exists("$path.pe-old")) { return }
    [IO.File]::SetAttributes("$path.pe-old",'Normal')
    [IO.File]::Delete("$path.pe-old")
}

# Changes all files or none. A path maps to its new bytes, or to $null to remove it.
function Invoke-Plan($plan) {
    $moved=[Collections.Generic.List[string]]::new(); $added=[Collections.Generic.List[string]]::new()
    try {
        foreach ($path in $plan.Keys) { if ($null -ne $plan[$path]) {
            [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($path)) | Out-Null
            [IO.File]::WriteAllBytes("$path.pe-new",$plan[$path])
        } }
        foreach ($path in $plan.Keys) {
            if ([IO.File]::Exists($path)) {
                Remove-Old $path
                [IO.File]::Move($path,"$path.pe-old"); $moved.Add($path)
            }
            if ($null -ne $plan[$path]) { [IO.File]::Move("$path.pe-new",$path); $added.Add($path) }
        }
    } catch {
        $why=$_.Exception.GetBaseException().Message
        foreach ($path in $added) { [IO.File]::Delete($path) }
        foreach ($path in $moved) { [IO.File]::Move("$path.pe-old",$path) }
        foreach ($path in $plan.Keys) { if ($null -ne $plan[$path] -and [IO.File]::Exists("$path.pe-new")) { [IO.File]::Delete("$path.pe-new") } }
        throw "Nothing was changed. $why"
    }
    # Everything is in place by now. A copy that won't go away does no harm.
    foreach ($path in $moved) { try { Remove-Old $path } catch { } }
}

# vise.ini with every storage limit at its maximum, or $null if they all are. Lines above
# the first heading count as [vise], and the last value counts. All other bytes stay.
function Get-NewIni($path) {
    $text=if ([IO.File]::Exists($path)) { $latin.GetString([IO.File]::ReadAllBytes($path)) } else { '' }
    if ($text.Contains([string][char]0)) { throw "$path isn't plain text, so it was left alone. Save it as UTF-8 and try again." }
    $newline=if ($text.Contains("`n") -and -not $text.Contains("`r`n")) { "`n" } else { "`r`n" }
    $old=$text
    foreach ($limit in $limits) {
        $setting="$($limit.Key) = $($limit.Most)"
        $lines=@([regex]::Matches($text,'[^\n]*\n|[^\n]+$') | ForEach-Object Value)
        $section='vise'; $current=0; $last=-1; $header=-1
        for ($i=0; $i -lt $lines.Count; $i++) {
            $line=($lines[$i] -replace '^\u00EF\u00BB\u00BF','' -replace '[#;][\s\S]*$','').Trim()
            if ($line.StartsWith('[')) {
                $section=if ($line -match '^\[(.*)\]$') { $Matches[1].Trim() }
                if ($section -eq $limit.Under) { $header=$i }
            } elseif ($section -in $limit.Read -and $line -match "^$($limit.Key)\s*=\s*(.*)$") {
                $last=$i
                $number=[uint64]0
                if ([uint64]::TryParse($Matches[1],[ref]$number)) { $current=$number }
            }
        }
        if ($current -ge $limit.Most) { continue }
        if ($last -ge 0) { $lines[$last]=$lines[$last] -replace '^([^=]*=[ \t]*)[^#;\r\n]*?([ \t]*(?:[#;][^\r\n]*)?\r?\n?)$',"`${1}$($limit.Most)`${2}" }
        elseif ($header -ge 0) { $lines[$header]=$lines[$header].TrimEnd("`r","`n")+$newline+$setting+$newline }
        else {
            if ($text) { $lines[-1]=$lines[-1].TrimEnd("`r","`n")+$newline+$newline }
            $lines+="[$($limit.Under)]$newline$setting$newline"
        }
        $text=-join $lines
    }
    if ($text -ceq $old) { return $null }
    ,$latin.GetBytes($text)
}
# Adds the change to a plan, with a one-time copy of the player's own vise.ini.
function Add-Setting($plan,$root) {
    $ini=Join-Rel $root 'vise.ini'; $new=Get-NewIni $ini
    if ($null -eq $new) { return $false }
    $copy="$ini.before-perpetuity-extended"
    if ([IO.File]::Exists($ini) -and -not [IO.File]::Exists($copy)) { $plan[$copy]=[IO.File]::ReadAllBytes($ini) }
    $plan[$ini]=$new
    $true
}

# The newest mod ZIP next to this file. A finished version comes after its candidates.
function Get-Package {
    $zip=[IO.Directory]::GetFiles($here,'Perpetuity-Extended-*.zip') | ForEach-Object {
        if ([IO.Path]::GetFileName($_) -match '^Perpetuity-Extended-(\d+\.\d+\.\d+)(?:-RC(\d+))?(?: \(\d+\))?\.zip$') {
            [pscustomobject]@{Path=$_;Version=[version]$Matches[1];Candidate=if ($Matches[2]) {[int]$Matches[2]} else {[int]::MaxValue}}
        }
    } | Sort-Object Version,Candidate | Select-Object -Last 1
    if (-not $zip) { throw "The mod's ZIP isn't here. Put Perpetuity-Extended-<version>.zip in the same folder as this file.`n  $here" }
    $files=[ordered]@{}
    $archive=[IO.Compression.ZipFile]::OpenRead($zip.Path)
    try {
        foreach ($entry in $archive.Entries) {
            $name=$entry.FullName
            if ($name.EndsWith('/') -or $name -match '^(Licenses/)?[^/\\]+\.(txt|md)$' -or $name -eq 'Licenses/LICENSE') { continue }
            if ($name -notmatch $ours) { throw "$([IO.Path]::GetFileName($zip.Path)) holds a file that isn't part of the mod, so nothing was installed.`n  $name" }
            $memory=[IO.MemoryStream]::new(); $stream=$entry.Open()
            try { $stream.CopyTo($memory) } finally { $stream.Dispose() }
            if ($memory.Length -ne $entry.Length) { throw "$([IO.Path]::GetFileName($zip.Path)) is damaged. Download it again." }
            $files[$name]=$memory.ToArray()
        }
    } finally { $archive.Dispose() }
    if (-not $files.Contains($main) -or $latin.GetString($files[$main]) -notmatch '^-- Perpetuity Extended ([^|\r\n]+?) \|') { throw "$([IO.Path]::GetFileName($zip.Path)) doesn't hold Perpetuity Extended." }
    @{Version=$Matches[1];Files=$files}
}

# A mod manager that installed the mod keeps its own list, so it has to remove it too.
function Get-Owner($runner) {
    $hub=Join-Rel $runner 'vise_hub_installed.json'
    if ([IO.File]::Exists($hub) -and [IO.File]::ReadAllText($hub).Contains($main)) { return 'VISE Manager' }
    $library=Join-Rel $runner 'ModLibrary/state.json'
    if ([IO.File]::Exists($library)) {
        $text=[IO.File]::ReadAllText($library)
        if ($text.Contains($main)) {
            try { $packages=@(($text | ConvertFrom-Json).packages.PSObject.Properties | ForEach-Object Value) } catch { return "Tequila's mod manager" }
            foreach ($package in $packages) {
                if (-not $package.manual -and $package.files -and @($package.files.PSObject.Properties.Name) -contains $main) { return "Tequila's mod manager" }
            }
        }
    }
}
function Assert-Free($runner) {
    $inside=$runner.TrimEnd('\')+'\'
    # Read each path once. A program can close in between, and then it has none.
    $open=@(Get-Process | Where-Object { $path=$_.Path; $path -and $path.StartsWith($inside,'OrdinalIgnoreCase') } | ForEach-Object ProcessName | Sort-Object -Unique)
    if ($open.Count) { throw "Close the game and its launcher first. Still open: $($open -join ', ')" }
}
function Assert-NotManaged($runner) {
    $owner=Get-Owner $runner
    if ($owner) { throw "$owner installed this mod, so update or remove it there." }
}
function Get-ViseVersion($root) {
    $bundle=Join-Rel $root 'vise-bundle.json'
    if ([IO.File]::Exists($bundle) -and [IO.File]::ReadAllText($bundle) -match '"version"\s*:\s*"(\d+\.\d+\.\d+)') { [version]$Matches[1] }
}
function Assert-Vise($runner) {
    $roots=@($runner,(Join-Rel $runner 'native') | Where-Object { Test-File $_ 'vise_core.dll' })
    if (-not $roots.Count) { throw "VISE isn't installed in this folder. Get it from https://github.com/letilav0/VISE/releases and then run this again.`n  $runner" }
    foreach ($root in $roots) {
        $version=Get-ViseVersion $root
        if ($version -and $version -lt $oldestVise) { throw "This folder has VISE $version. The mod needs $oldestVise or newer. Update VISE first.`n  $root" }
    }
}

$raisedText="Set VISE's storage limits in vise.ini to the maximum. Your first vise.ini is saved as vise.ini.before-perpetuity-extended."
function Install-Mod($runner) {
    Assert-Vise $runner; Assert-NotManaged $runner; Assert-Free $runner
    $package=Get-Package; $plan=[ordered]@{}; $off=$false; $raised=$false
    foreach ($root in Get-Roots $runner) {
        $isOff=(Test-File $root $mainOff) -and -not (Test-File $root $main)
        if ($isOff) { $off=$true }
        foreach ($rel in Get-ModFiles $root) { $plan[(Join-Rel $root $rel)]=$null }
        foreach ($rel in $package.Files.Keys) {
            $plan[(Join-Rel $root $(if ($isOff -and $rel -eq $main) { $mainOff } else { $rel }))]=$package.Files[$rel]
        }
        if (Add-Setting $plan $root) { $raised=$true }
    }
    Invoke-Plan $plan
    "Installed Perpetuity Extended $($package.Version)."
    if ($raised) { $raisedText }
    if ($off) { 'The mod was switched off and still is. Switch it on in your mod manager, or move scripts\.disabled\PerpetuityExtended.luau into scripts.' }
    foreach ($root in Get-Roots $runner) { if (Test-File $root 'scripts/InPerpetuity.luau') {
        'The original Perpetuity is on too, and only one can run. To play Extended, move scripts\InPerpetuity.luau into scripts\.disabled.'; break
    } }
    if (-not $off) {
        $key=Get-MenuKey $runner
        "Start Story Mode, load a save and press $(if ($key) { $key } else { $menuKeys[0] }). To use another key, run this again and choose 4."
    }
}
function Uninstall-Mod($runner) {
    Assert-NotManaged $runner; Assert-Free $runner
    $plan=[ordered]@{}; $roots=@(Get-Roots $runner)
    foreach ($root in $roots) { foreach ($rel in Get-ModFiles $root) { $plan[(Join-Rel $root $rel)]=$null } }
    if (-not $plan.Count) { "Perpetuity Extended isn't installed in this folder."; return }
    foreach ($root in $roots) { if (Test-File $root $keyFile) { $plan[(Join-Rel $root $keyFile)]=$null } }
    Invoke-Plan $plan
    foreach ($root in $roots) { foreach ($folder in 'scripts/PerpetuityExtendedAudio','scripts/PerpetuityExtendedFonts','scripts/PerpetuityExtendedArt') {
        $path=Join-Rel $root $folder
        if ([IO.Directory]::Exists($path) -and -not [IO.Directory]::GetFileSystemEntries($path).Count) { [IO.Directory]::Delete($path) }
    } }
    'Removed Perpetuity Extended.'
    'Your campaigns are still in scripts\.data\PerpetuityExtended.json. Delete that file if you want them gone too.'
    'The storage limits in vise.ini stay, because other mods may use them.'
}
function Set-Limit($runner) {
    Assert-Vise $runner; Assert-Free $runner
    $plan=[ordered]@{}; $raised=$false
    foreach ($root in Get-Roots $runner) { if (Add-Setting $plan $root) { $raised=$true } }
    if (-not $raised) { "VISE's storage limits in vise.ini are already at the maximum."; return }
    Invoke-Plan $plan
    $raisedText
}

# Looks at everything and changes nothing.
function Show-State($runner) {
    foreach ($root in Get-Roots $runner) {
        "`n$(if ($root -eq $runner) { 'Main folder' } else { 'Native folder' })"
        $version=Get-ViseVersion $root
        "  VISE$(if (-not (Test-File $root 'vise_core.dll')) { ': not installed' } elseif ($version) { " $version$(if ($version -lt $oldestVise) { ", too old. The mod needs $oldestVise or newer" })" } else { ': installed' })"
        $on=Test-File $root $main; $file=if ($on) { $main } elseif (Test-File $root $mainOff) { $mainOff }
        "  The mod: $(if (-not $file) { 'not installed' } else {
            if ($latin.GetString([IO.File]::ReadAllBytes((Join-Rel $root $file))) -match '^-- Perpetuity Extended ([^|\r\n]+?) \|') { $Matches[1] } else { 'installed' }
            if (-not $on) { '(switched off)' }
        })"
        "  VISE's storage limits: $(if ($null -eq (Get-NewIni (Join-Rel $root 'vise.ini'))) { 'at the maximum' } else { 'too low. Run this again and choose 3' })"
        if (Test-File $root 'scripts/InPerpetuity.luau') { '  The original Perpetuity is on too. Only one can run.' }
    }
}

function Get-MenuKey($runner) {
    foreach ($root in Get-Roots $runner) {
        if ((Test-File $root $keyFile) -and [IO.File]::ReadAllText((Join-Rel $root $keyFile)) -match 'menuKey="([^"]+)"' -and $menuKeys -contains $Matches[1]) { return $Matches[1] }
    }
}
function Resolve-Key($text) {
    $want=$text -replace '[\s"]',''
    foreach ($key in $menuKeys) { if ($key.Replace(' ','') -eq $want) { return $key } }
    throw "Nothing was changed. The menu can't use that key. Choose one of these:`n  $($menuKeys -join ', ')"
}
# The time lets the mod see that this choice is newer than one made in its Options.
function Set-MenuKey($runner) {
    Assert-Vise $runner
    $plan=[ordered]@{}
    foreach ($root in Get-Roots $runner) {
        $plan[(Join-Rel $root $keyFile)]=$latin.GetBytes("-- The key that opens Perpetuity Extended. Written by its setup file.`r`nreturn {menuKey=`"$menuKey`",set=`"$([DateTime]::UtcNow.Ticks)`"}`r`n")
    }
    Invoke-Plan $plan
    "$menuKey opens the menu in every campaign from the next time you start the game."
    'You can still change it for one campaign in Options > Controls.'
}

function Resolve-Runner($path) {
    $path=$path.Trim().Trim('"')
    if ([IO.File]::Exists($path)) { $path=[IO.Path]::GetDirectoryName($path) }
    if (-not $path -or -not [IO.Directory]::Exists($path)) { throw "That folder doesn't exist.`n  $path" }
    Get-Main $path
}
# Tequila's "native" folder belongs to the runner above it.
function Get-Main($path) {
    $full=[IO.Path]::GetFullPath($path).TrimEnd('\')
    $above=[IO.Path]::GetDirectoryName($full)
    if ($above -and [IO.Path]::GetFileName($full) -eq 'native' -and (Test-File $above 'tequila.exe')) { $above } else { [IO.Path]::GetFullPath($path) }
}
# Runners with VISE: around this file, then the ones the launchers and VISE Manager know.
function Find-Runners {
    $places=@($here,[IO.Path]::GetDirectoryName($here))
    foreach ($folder in 'app.tequila.launcher','app.skuza.vodka') {
        try { $places+=[IO.Path]::GetDirectoryName(([IO.File]::ReadAllText("$env:APPDATA\$folder\launcher-config.json") | ConvertFrom-Json).paths.larpExe) } catch {}
    }
    try { $places+=@(([IO.File]::ReadAllText("$env:LOCALAPPDATA\VISE\manager-settings.json") | ConvertFrom-Json).custom_runners) } catch {}
    $seen=@{}
    foreach ($place in $places) {
        if (-not $place) { continue }
        $place=Get-Main $place
        if ((Test-File $place 'vise_core.dll') -or (Test-File $place 'native/vise_core.dll')) {
            $full=$place.TrimEnd('\')
            if (-not $seen[$full]) { $seen[$full]=$true; $full }
        }
    }
}
function Select-Runner($ask) {
    $found=@(Find-Runners)
    if ($found.Count -eq 1) { return $found[0] }
    if (-not $ask) {
        if ($found.Count) { throw "More than one runner has VISE. Add the one you want after the command.`n  $($found -join "`n  ")" }
        throw 'No runner with VISE was found. Add its folder after the command, in quotes.'
    }
    if ($found.Count) {
        Write-Host 'Which runner?'
        for ($i=0; $i -lt $found.Count; $i++) { Write-Host "  $($i+1)  $($found[$i])" }
        $answer=(Read-Host 'Number, or drag another runner folder here').Trim()
        if ($answer -match '^\d+$' -and [int]$answer -ge 1 -and [int]$answer -le $found.Count) { return $found[[int]$answer-1] }
    } else { $answer=Read-Host 'Drag your runner folder here (the one with VISE in it) and press Enter' }
    Resolve-Runner $answer
}

$actions=@{install='Install-Mod';uninstall='Uninstall-Mod';setting='Set-Limit';key='Set-MenuKey';check='Show-State'}
$ask=-not $actions.ContainsKey("$env:PE_1")
$failed=0
try {
    $action=$env:PE_1; $runner=$env:PE_2
    if ($action -eq 'key') { $menuKey=Resolve-Key $env:PE_2; $runner=$env:PE_3 }
    if ($ask) {
        # Double-clicked, or a runner folder was dropped on this file.
        if ($env:PE_1) { $runner=Resolve-Runner $env:PE_1 }
        Write-Host "PERPETUITY EXTENDED SETUP`n`n  1  Install or update`n  2  Uninstall`n  3  Only fix the VISE settings (after installing with a mod manager)`n  4  Choose the key that opens the menu`n  5  Check what's installed (changes nothing)`n"
        $action=@{'1'='install';'2'='uninstall';'3'='setting';'4'='key';'5'='check'}[(Read-Host 'Type a number from 1 to 5 and press Enter').Trim()]
        if (-not $action) { throw 'Nothing was changed. Type a number from 1 to 5 next time.' }
        if ($action -eq 'key') {
            Write-Host "`nKeys: $($menuKeys -join ', ')`nMany mods use F3 and F4."
            $menuKey=Resolve-Key (Read-Host 'Type a key and press Enter')
        }
    }
    $runner=if ($runner) { Resolve-Runner $runner } else { Select-Runner $ask }
    Write-Host "`nRunner: $runner"
    Get-Renderer $runner | ForEach-Object { Write-Host $_ }
    & $actions[$action] $runner | ForEach-Object { Write-Host $_ }
    if ($ask -and $action -eq 'install') {
        # Anything but a yes runs option 3, which is safe to repeat.
        Write-Host "`nDid you update the vise.ini?"
        if ((Read-Host 'Type y or n and press Enter').Trim() -in 'y','yes') { Write-Host "`nAll set. You can close this window." }
        else {
            Write-Host "`nUpdating vise.ini"
            Set-Limit $runner | ForEach-Object { Write-Host $_ }
        }
    }
} catch { Write-Host "`n$($_.Exception.Message)" -ForegroundColor Yellow; $failed=1 }
if ($ask) { Read-Host "`nPress Enter to close" | Out-Null }
exit $failed
