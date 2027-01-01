# Runs the real setup file against made-up runner folders. It never touches a real
# runner: APPDATA and LOCALAPPDATA point at an empty folder while the tests run.
#   powershell -NoProfile -ExecutionPolicy RemoteSigned -File setup\test-setup.ps1 [-Package <built ZIP>] [-Only <part of a test's name>] [-Part 0 -Of 4]
param([string]$Package,[string]$Only,[int]$Part=0,[int]$Of=1)
$ErrorActionPreference='Stop'
# Some shells would put a byte order mark in front of the first typed answer.
try { [Console]::InputEncoding=[Text.UTF8Encoding]::new($false) } catch {}
Add-Type -AssemblyName System.IO.Compression,System.IO.Compression.FileSystem
$setup=Join-Path $PSScriptRoot 'Perpetuity-Extended-Setup.cmd'
$temp=Join-Path ([IO.Path]::GetTempPath()) ('pe-setup-'+[guid]::NewGuid().ToString('N').Substring(0,8))
$latin=[Text.Encoding]::GetEncoding(28591)
$script:passed=0; $script:failed=0; $script:count=0; $script:seen=0

function Put($path,$text) {
    [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($path)) | Out-Null
    [IO.File]::WriteAllBytes($path,$latin.GetBytes($text))
}
function Text($path) { if ([IO.File]::Exists($path)) { $latin.GetString([IO.File]::ReadAllBytes($path)) } else { $null } }
function Has($path) { [IO.File]::Exists($path) }
function Check($ok,$what) { if (-not $ok) { throw $what } }
function Tree($folder) {
    (([IO.Directory]::GetFiles($folder,'*','AllDirectories') | Sort-Object | ForEach-Object { $_.Substring($folder.Length)+'='+(Get-FileHash -LiteralPath $_).Hash }) -join "`n")
}
$libs='content','crew','guide','people'
# The most VISE allows, as setup writes it.
$labels="text_label_max_overrides = 4096`r`ntext_label_store_kib = 2048`r`n"
$storage="max_storage_bytes = 1048576`r`n"
$maxed="[vise]`r`n$labels`r`n[luau]`r`n$storage"
function Zip($path,$version,$extra=@{},$tag='') {
    $files=[ordered]@{'README.txt'='read me';'Player guide.md'='guide';'Licenses/LICENSE'='MIT'}
    $files['scripts/PerpetuityExtended.luau']="-- Perpetuity Extended $version | test $tag"
    foreach ($lib in $libs) { $files["scripts/lib/perpetuityextended_$lib.luau"]="$lib $version" }
    $files['scripts/PerpetuityExtendedAudio/menu.wav']="wav $version"
    $files['scripts/PerpetuityExtendedFonts/Inter-Regular.ttf']="ttf $version"
    $files['scripts/PerpetuityExtendedFonts/OFL.txt']='font license'
    $files['scripts/PerpetuityExtendedArt/logo.png']="png $version"
    foreach ($key in $extra.Keys) { $files[$key]=$extra[$key] }
    $archive=[IO.Compression.ZipFile]::Open($path,'Create')
    try { foreach ($name in $files.Keys) {
        $stream=$archive.CreateEntry($name).Open(); $bytes=$latin.GetBytes($files[$name]); $stream.Write($bytes,0,$bytes.Length); $stream.Dispose()
    } } finally { $archive.Dispose() }
}
# A fresh world per test: a downloads folder with the setup file, a home for launcher settings, and runners.
function World([switch]$NoZip) {
    $script:count++
    $w=@{dir=Join-Path $temp "$script:count"}
    $w.downloads=Join-Path $w.dir 'Downloads'; $w.home=Join-Path $w.dir 'home'
    [IO.Directory]::CreateDirectory($w.downloads) | Out-Null; [IO.Directory]::CreateDirectory($w.home) | Out-Null
    $w.cmd=Join-Path $w.downloads 'Perpetuity-Extended-Setup.cmd'
    [IO.File]::Copy($setup,$w.cmd)
    if (-not $NoZip) { Zip (Join-Path $w.downloads 'Perpetuity-Extended-1.1.0.zip') '1.1.0' }
    $w
}
function Runner($w,$name='runner',$version='1.2.1',$ini="[vise]`r`nlog = 1`r`n",[switch]$NoVise,[switch]$Native) {
    $r=Join-Path $w.dir $name
    Put "$r\tequila.exe" 'not a program'
    foreach ($base in @($r)+@(if ($Native) {"$r\native"})) {
        Put "$base\scripts\lib\ui_kit.luau" 'VISE library'
        Put "$base\scripts\other_mod.luau" 'someone else'
        if (-not $NoVise) {
            Put "$base\vise_core.dll" 'core'; Put "$base\plugins\vise-luau.asi" 'luau'
            Put "$base\vise-bundle.json" "{`"schema`":`"vise.bundle_manifest.v1`",`"version`":`"$version`"}"
        }
        if ($null -ne $ini) { Put "$base\vise.ini" $ini }
    }
    $r
}
function Launcher($w,$folder,$runner) {
    Put (Join-Path $w.home "$folder\launcher-config.json") (@{paths=@{larpExe="$runner\tequila.exe"}} | ConvertTo-Json)
}
function Setup($w,$arguments,$answers) {
    # Started directly, because PowerShell 5.1 changes the quotes around odd folder names.
    $start=[Diagnostics.ProcessStartInfo]::new("$env:SystemRoot\System32\cmd.exe",'/d /s /c ""'+$w.cmd+'" '+$arguments+' 2>&1"')
    $start.UseShellExecute=$false; $start.RedirectStandardInput=$true; $start.RedirectStandardOutput=$true; $start.CreateNoWindow=$true
    $start.EnvironmentVariables['APPDATA']=$w.home; $start.EnvironmentVariables['LOCALAPPDATA']=$w.home
    # A double-click doesn't inherit the policy these tests were started with.
    $start.EnvironmentVariables.Remove('PSExecutionPolicyPreference')
    $process=[Diagnostics.Process]::Start($start)
    foreach ($answer in $answers) { $process.StandardInput.WriteLine($answer) }
    $process.StandardInput.Close()
    $script:out=$process.StandardOutput.ReadToEnd() -replace "`r",''
    $process.WaitForExit(); $script:code=$process.ExitCode
}
function Test($name,$body) {
    if ($Only -and -not $name.Contains($Only)) { return }
    if ($script:seen++ % $Of -ne $Part) { return }
    try { & $body; $script:passed++; Write-Output "PASS $name" }
    catch { $script:failed++; Write-Output "FAIL $name :: $($_.Exception.Message)"; if ($script:out) { Write-Output (($script:out -split "`n" | Select-Object -First 12 | ForEach-Object { "       $_" }) -join "`n") } }
    $script:out=$null
}
function Installed($root) {
    (Has "$root\scripts\PerpetuityExtended.luau") -and @($libs | Where-Object { -not (Has "$root\scripts\lib\perpetuityextended_$_.luau") }).Count -eq 0 -and
        (Has "$root\scripts\PerpetuityExtendedAudio\menu.wav") -and (Has "$root\scripts\PerpetuityExtendedFonts\Inter-Regular.ttf") -and (Has "$root\scripts\PerpetuityExtendedArt\logo.png")
}
function Leftovers($root) { @([IO.Directory]::GetFileSystemEntries($root,'*','AllDirectories') | Where-Object { $_ -match 'perpetuityextended|\.pe-' -and $_ -notmatch '\\\.data\\' }) }

Test 'install puts the mod in place and raises the storage limits' {
    $w=World; $r=Runner $w
    Setup $w "install `"$r`""
    Check ($code -eq 0) "exit code $code"
    Check (Installed $r) 'files are missing'
    Check ((Text "$r\scripts\PerpetuityExtended.luau") -match '1\.1\.0') 'wrong version'
    Check (-not (Has "$r\README.txt") -and -not (Has "$r\scripts\README.txt")) 'documents were copied into the runner'
    Check ((Text "$r\vise.ini") -eq "[vise]`r`n${labels}log = 1`r`n`r`n[luau]`r`n$storage") 'vise.ini is wrong'
    Check ((Text "$r\vise.ini.before-perpetuity-extended") -eq "[vise]`r`nlog = 1`r`n") 'no copy of the old vise.ini'
    Check ((Text "$r\scripts\other_mod.luau") -eq 'someone else') 'touched another mod'
    Check (@([IO.Directory]::GetFiles($r,'*.pe-*','AllDirectories')).Count -eq 0) 'left working files behind'
}
Test 'install also fills the native folder that Tequila uses' {
    $w=World; $r=Runner $w -Native
    Setup $w "install `"$r`""
    Check ($code -eq 0 -and (Installed $r) -and (Installed "$r\native")) 'one of the two copies is missing'
    Check ((Text "$r\native\vise.ini") -match 'max_storage_bytes = 1048576' -and (Text "$r\native\vise.ini") -match 'text_label_store_kib = 2048') 'the native vise.ini was not changed'
}
# Tequila as its launcher leaves it: the native program, and which renderer is chosen.
function Tequila($w,$r,$engine,[switch]$Prepared,[switch]$NoProgram) {
    if (-not $NoProgram) { Put "$r\native\tequila-native.exe" 'not a program' }
    if ($Prepared) { Put "$r\native\render.pack" 'shaders' }
    $launch=@{console='series-x'}; if ($engine) { $launch.engine=$engine }
    Put (Join-Path $w.home 'app.tequila.launcher\launcher-config.json') (@{paths=@{larpExe="$r\tequila.exe"};launch=$launch} | ConvertTo-Json)
}
Test 'native mode is recognized and uses the main folder without a VISE of its own' {
    $w=World; $r=Runner $w; Tequila $w $r 'native' -Prepared
    Setup $w 'install'
    Check ($code -eq 0 -and (Installed $r)) "exit code $code"
    Check ($out -match 'native PC renderer is on' -and $out -match 'loads mods from the main folder') 'did not say so'
    Check (@(Leftovers "$r\native").Count -eq 0 -and -not (Has "$r\native\vise.ini")) 'made a second copy the game never reads'
}
Test 'native mode uses its own folder when VISE is there' {
    $w=World; $r=Runner $w -Native; Tequila $w $r 'native' -Prepared
    Setup $w 'install'
    Check ($code -eq 0 -and (Installed $r) -and (Installed "$r\native")) "exit code $code"
    Check ($out -match 'loads mods from the native folder') 'named the wrong folder'
}
Test 'VISE only in the native folder is enough' {
    $w=World; $r=Runner $w -Native; Tequila $w $r 'native' -Prepared
    [IO.File]::Delete("$r\vise_core.dll")
    Setup $w 'install'
    Check ($code -eq 0 -and (Installed "$r\native") -and (Text "$r\native\vise.ini") -match '1048576') "exit code $code"
    Check (@(Leftovers "$r\scripts").Count -eq 0) 'installed where there is no VISE'
    Setup $w 'key F8'
    Setup $w 'install'
    Check ($out -match 'press F8') 'did not read the key from the native folder'
    Tequila $w $r 'classic'
    Setup $w 'install'
    Check ($out -match "won't run in Classic") 'did not warn about Classic'
}
Test 'an old VISE in the native folder is refused' {
    $w=World; $r=Runner $w -Native; $before=Tree $r
    Put "$r\native\vise-bundle.json" '{"version":"0.9.6"}'; $before=Tree $r
    Setup $w "install `"$r`""
    Check ($code -eq 1 -and $out -match '0\.9\.6' -and (Tree $r) -eq $before) "exit code $code"
}
Test 'Classic, unknown and unfinished native setups are described as they are' {
    foreach ($case in @('classic','native PC renderer is off'),@($null,'native PC renderer is off')) {
        $w=World; $r=Runner $w; Tequila $w $r $case[0]
        Setup $w 'check'
        Check ($code -eq 0 -and $out -match $case[1]) "$($case[0]) was not described"
    }
    $w=World; $r=Runner $w; Tequila $w $r 'native'
    Setup $w 'check'
    Check ($out -match 'renderer is on' -and $out -match 'prepares') 'did not mention the first start'
    $w=World; $r=Runner $w; Tequila $w $r 'native' -NoProgram
    Setup $w 'check'
    Check ($out -match 'tequila-native\.exe is missing') 'did not notice the missing program'
    # The launcher's choice is about its own runner, not about another copy.
    $w=World; $r=Runner $w; $other=Runner $w 'other'; Tequila $w $r 'native'
    Setup $w "check `"$other`""
    Check ($code -eq 0 -and $out -notmatch 'renderer is on') 'used the choice of another runner'
}
Test 'the native folder or program leads to its runner' {
    foreach ($place in 'native','native\tequila-native.exe') {
        $w=World; $r=Runner $w; Tequila $w $r 'native' -Prepared
        Setup $w "install `"$r\$place`""
        Check ($code -eq 0 -and (Installed $r) -and @(Leftovers "$r\native").Count -eq 0) "$place exit code $code"
    }
}
Test 'check reports the state and changes nothing' {
    $w=World; $r=Runner $w; Tequila $w $r 'native' -Prepared; $before=Tree $r
    Setup $w '' @('5','')
    Check ($code -eq 0 -and $out -match 'VISE 1\.2\.1' -and $out -match 'mod: not installed' -and $out -match 'limits: too low') 'wrong before installing'
    Check ((Tree $r) -eq $before) 'changed something'
    Setup $w 'install'; $before=Tree $r
    Setup $w 'check'
    Check ($out -match 'mod: 1\.1\.0' -and $out -match 'limits: at the maximum' -and (Tree $r) -eq $before) 'wrong after installing'
}
# Programs close all the time. One that does while setup looks at it has no path any more.
Test 'a program that closes during the check does not stop setup' {
    $source=[regex]::Match((Text $setup),'(?ms)^function Assert-Free.*?^\}').Value
    Check $source 'Assert-Free was not found'
    . ([scriptblock]::Create($source))
    $script:reads=0
    function Get-Process {
        $closing=[pscustomobject]@{ProcessName='closing'}
        $closing | Add-Member ScriptProperty Path { $script:reads++; if ($script:reads -eq 1) { 'C:\elsewhere\closing.exe' } }
        $closing
        if ($script:playing) { [pscustomobject]@{ProcessName='tequila';Path='C:\Runner\tequila.exe'} }
    }
    $script:playing=$false
    Assert-Free 'C:\runner'
    $script:reads=0; $script:playing=$true; $said=''
    try { Assert-Free 'C:\runner' } catch { $said=$_.Exception.Message }
    Check ($said -match 'Still open: tequila$') "said: $said"
}
Test 'only the storage lines of vise.ini change' {
    $bom="$([char]0xEF)$([char]0xBB)$([char]0xBF)"; $cafe="name = caf$([char]0xC3)$([char]0xA9)"; $unix=$labels.Replace("`r",'')
    $cases=@(
        @("; mine`n[luau]`nmax_scripts = 80`n","; mine`n[luau]`nmax_storage_bytes = 1048576`nmax_scripts = 80`n`n[vise]`n$unix"),
        @("[VISE]`r`n$labels[LUAU]`r`nMax_Storage_Bytes=65536 ; small`r`nx=1`r`n","[VISE]`r`n$labels[LUAU]`r`nMax_Storage_Bytes=1048576 ; small`r`nx=1`r`n"),
        @("[vise]`r`n$labels[luau]`r`n;max_storage_bytes = 1048576`r`n[tracer]`r`nmax_storage_bytes = 5`r`n","[vise]`r`n$labels[luau]`r`n$storage;max_storage_bytes = 1048576`r`n[tracer]`r`nmax_storage_bytes = 5`r`n"),
        @("[luau]`r`n$storage[vise]`r`n${labels}max_storage_bytes = 4096","[luau]`r`n$storage[vise]`r`n${labels}max_storage_bytes = 1048576"),
        # A real one: storage under [vise], no label limits, no line break at the end.
        @("[vise]`ntick_hz = 60`nmax_storage_bytes = 1048576","[vise]`n${unix}tick_hz = 60`nmax_storage_bytes = 1048576"),
        # VISE reads the label limits under [vise] only.
        @("[vise]`r`nText_Label_Max_Overrides = 1024 # mine`r`ntext_label_store_kib=nonsense`r`n[luau]`r`n$labels$storage","[vise]`r`nText_Label_Max_Overrides = 4096 # mine`r`ntext_label_store_kib=2048`r`n[luau]`r`n$labels$storage"),
        # Lines above the first heading count too.
        @("$labels$storage","$labels$storage"),
        @($cafe,"$cafe`r`n`r`n$maxed"),
        @("$bom[vise]","$bom$maxed"),
        @($null,$maxed)
    )
    $i=0
    foreach ($case in $cases) {
        $i++; $w=World; $r=Runner $w -ini $case[0]
        Setup $w "setting `"$r`""
        Check ($code -eq 0) "case $i exit code $code"
        Check ((Text "$r\vise.ini") -ceq $case[1]) "case $i gave $((Text "$r\vise.ini") -replace "`r",'\r' -replace "`n",'\n')"
    }
}
Test 'a high enough limit is left alone' {
    $ini=$maxed; $w=World; $r=Runner $w -ini $ini
    Setup $w "setting `"$r`""
    Check ($code -eq 0 -and (Text "$r\vise.ini") -ceq $ini -and -not (Has "$r\vise.ini.before-perpetuity-extended")) 'changed it anyway'
}
Test 'setting changes nothing but vise.ini' {
    $w=World -NoZip; $r=Runner $w
    Setup $w "setting `"$r`""
    Check ($code -eq 0 -and @(Leftovers "$r\scripts").Count -eq 0) 'installed files too'
}
Test 'an update replaces files, drops old ones and keeps campaigns' {
    $w=World; $r=Runner $w
    Setup $w "install `"$r`""
    Put "$r\scripts\lib\perpetuityextended_retired.luau" 'from an older version'
    Put "$r\scripts\.data\PerpetuityExtended.json" '{"campaigns":1}'
    Put "$r\vise.ini" "$(Text "$r\vise.ini")mine = 1`r`n"
    Zip (Join-Path $w.downloads 'Perpetuity-Extended-1.2.0-RC99.zip') '1.2.0 RC99'
    Setup $w "install `"$r`""
    Check ($code -eq 0 -and (Installed $r)) "exit code $code"
    Check ((Text "$r\scripts\PerpetuityExtended.luau") -match 'RC99' -and (Text "$r\scripts\lib\perpetuityextended_crew.luau") -match 'RC99') 'did not take the newest ZIP'
    Check (-not (Has "$r\scripts\lib\perpetuityextended_retired.luau")) 'an old file stayed'
    Check ((Text "$r\scripts\.data\PerpetuityExtended.json") -eq '{"campaigns":1}') 'campaigns changed'
    Check ((Text "$r\vise.ini.before-perpetuity-extended") -eq "[vise]`r`nlog = 1`r`n") 'overwrote the first copy of vise.ini'
}
Test 'a finished version beats a release candidate' {
    $w=World; $r=Runner $w
    Zip (Join-Path $w.downloads 'Perpetuity-Extended-1.2.0-RC99.zip') '1.2.0 RC99'
    Zip (Join-Path $w.downloads 'Perpetuity-Extended-1.2.0 (1).zip') '1.2.0'
    Setup $w "install `"$r`""
    Check ((Text "$r\scripts\PerpetuityExtended.luau") -match 'Extended 1\.2\.0 \|') 'took the candidate'
}
Test 'an update leaves a switched-off mod switched off' {
    $w=World; $r=Runner $w
    Put "$r\scripts\.disabled\PerpetuityExtended.luau" 'old'
    Setup $w "install `"$r`""
    Check ($code -eq 0 -and -not (Has "$r\scripts\PerpetuityExtended.luau")) 'switched it on'
    Check ((Text "$r\scripts\.disabled\PerpetuityExtended.luau") -match '1\.1\.0') 'did not update it'
    Check ($out -match 'switched off') 'did not say so'
}
Test 'the menu key can be set before launch' {
    $w=World; $r=Runner $w -Native
    Setup $w "install `"$r`""
    Check ($out -match 'press Page Down') 'the default key is not named'
    Setup $w "key pagedown `"$r`""
    Check ($code -eq 0 -and (Text "$r\scripts\lib\user_perpetuityextended.luau") -match '(?m)^return \{menuKey="Page Down",set="\d+"\}') 'the key file is wrong'
    Setup $w "key F8 `"$r`""
    foreach ($root in $r,"$r\native") { Check ((Text "$root\scripts\lib\user_perpetuityextended.luau") -match 'menuKey="F8"') 'one copy has the old key' }
    Setup $w "install `"$r`""
    Check ($out -match 'press F8' -and (Text "$r\scripts\lib\user_perpetuityextended.luau") -match 'menuKey="F8"') 'an update lost the key'
    $before=Text "$r\scripts\lib\user_perpetuityextended.luau"
    Setup $w "key W `"$r`""
    Check ($code -eq 1 -and $out -match 'Page Down, Page Up' -and (Text "$r\scripts\lib\user_perpetuityextended.luau") -eq $before) 'a bad key was accepted'
    Setup $w "uninstall `"$r`""
    Check (@(Leftovers $r).Count -eq 0) 'uninstall left the key file'
}
Test 'double-clicking can set the menu key' {
    $w=World; $r=Runner $w; Launcher $w 'app.tequila.launcher' $r
    Setup $w '' @('4','Page Up','')
    Check ($code -eq 0 -and (Text "$r\scripts\lib\user_perpetuityextended.luau") -match 'menuKey="Page Up"') "the key was not set"
}
Test 'uninstall removes the mod and nothing else' {
    $w=World; $r=Runner $w -Native -ini $maxed
    $before=Tree $r
    Setup $w "install `"$r`""
    Check (Installed $r) 'was not installed'
    Setup $w "uninstall `"$r`""
    Check ($code -eq 0) "exit code $code"
    Check ((Tree $r) -eq $before) 'the runner is not as it was'
    Check (@(Leftovers $r).Count -eq 0) "left $((Leftovers $r) -join ', ')"
}
Test 'uninstall keeps campaigns, the limits and files it does not know' {
    $w=World; $r=Runner $w
    Setup $w "install `"$r`""
    Put "$r\scripts\.data\PerpetuityExtended.json" 'campaign'
    Put "$r\scripts\PerpetuityExtendedAudio\my-notes.docx" 'mine'
    Setup $w "uninstall `"$r`""
    Check ($code -eq 0 -and (Text "$r\scripts\.data\PerpetuityExtended.json") -eq 'campaign') 'campaigns are gone'
    Check ((Text "$r\scripts\PerpetuityExtendedAudio\my-notes.docx") -eq 'mine' -and -not (Has "$r\scripts\PerpetuityExtendedAudio\menu.wav")) 'wrong files removed'
    Check ((Text "$r\vise.ini") -match '1048576' -and $out -match 'PerpetuityExtended\.json') 'did not explain what stays'
}
Test 'uninstall works on a switched-off mod, without the ZIP and without VISE' {
    $w=World; $r=Runner $w
    Setup $w "install `"$r`""
    [IO.Directory]::CreateDirectory("$r\scripts\.disabled") | Out-Null
    [IO.File]::Move("$r\scripts\PerpetuityExtended.luau","$r\scripts\.disabled\PerpetuityExtended.luau")
    [IO.File]::Delete("$r\vise_core.dll"); [IO.Directory]::GetFiles($w.downloads,'*.zip') | ForEach-Object { [IO.File]::Delete($_) }
    Setup $w "uninstall `"$r`""
    Check ($code -eq 0 -and -not (Has "$r\scripts\.disabled\PerpetuityExtended.luau") -and -not (Has "$r\scripts\lib\perpetuityextended_crew.luau")) "exit code $code"
}
Test 'uninstall says when there is nothing to remove' {
    $w=World; $r=Runner $w; $before=Tree $r
    Setup $w "uninstall `"$r`""
    Check ($code -eq 0 -and $out -match "isn't installed" -and (Tree $r) -eq $before) "exit code $code"
}
Test 'a folder without VISE is refused' {
    $w=World; $r=Runner $w -NoVise; $before=Tree $r
    Setup $w "install `"$r`""
    Check ($code -eq 1 -and $out -match 'letilav0/VISE' -and (Tree $r) -eq $before) "exit code $code"
}
Test 'a VISE that is too old is refused' {
    $w=World; $r=Runner $w -version '0.9.6'; $before=Tree $r
    Setup $w "install `"$r`""
    Check ($code -eq 1 -and $out -match '0\.9\.7' -and (Tree $r) -eq $before) "exit code $code"
}
Test 'nothing changes while the game or launcher is open' {
    $w=World; $r=Runner $w
    [IO.File]::Copy("$env:SystemRoot\System32\PING.EXE","$r\tequila.exe",$true)
    $game=Start-Process "$r\tequila.exe" '-n 60 127.0.0.1' -WindowStyle Hidden -PassThru
    try {
        $before=Tree $r
        Setup $w "install `"$r`""
        Check ($code -eq 1 -and $out -match 'tequila' -and (Tree $r) -eq $before) "exit code $code"
    } finally { Stop-Process -Id $game.Id -Force; $game.WaitForExit() }
}
Test 'a mod that Tequila manages is left to Tequila' {
    foreach ($action in 'install','uninstall') {
        $w=World; $r=Runner $w
        Put "$r\ModLibrary\state.json" '{"packages":{"perpetuityextended.luau":{"id":"perpetuityextended.luau","manual":false,"enabled":true,"files":{"scripts/PerpetuityExtended.luau":"ab","native/scripts/PerpetuityExtended.luau":"ab"}}}}'
        Put "$r\scripts\PerpetuityExtended.luau" 'from Tequila'; $before=Tree $r
        Setup $w "$action `"$r`""
        Check ($code -eq 1 -and $out -match 'Tequila' -and (Tree $r) -eq $before) "$action exit code $code"
    }
}
Test 'a copy Tequila only noticed can still be updated' {
    $w=World; $r=Runner $w
    Put "$r\ModLibrary\state.json" '{"packages":{"perpetuityextended.luau":{"manual":true,"files":{"scripts/PerpetuityExtended.luau":""}},"other":{"manual":false,"files":{"scripts/other_mod.luau":"cd"}}}}'
    Setup $w "install `"$r`""
    Check ($code -eq 0 -and (Installed $r)) "exit code $code"
}
Test 'a mod from the VISE Hub is left to VISE Manager' {
    $w=World; $r=Runner $w
    Put "$r\vise_hub_installed.json" '{"perpetuity-extended":{"slug":"perpetuity-extended","files":["scripts/PerpetuityExtended.luau"]}}'
    $before=Tree $r
    Setup $w "install `"$r`""
    Check ($code -eq 1 -and $out -match 'VISE Manager' -and (Tree $r) -eq $before) "exit code $code"
}
Test 'the setting can be fixed when a manager owns the mod' {
    $w=World; $r=Runner $w
    Put "$r\vise_hub_installed.json" '{"x":{"files":["scripts/PerpetuityExtended.luau"]}}'
    Setup $w "setting `"$r`""
    Check ($code -eq 0 -and (Text "$r\vise.ini") -match '1048576') "exit code $code"
}
Test 'the runner is found through Tequila' {
    $w=World; $r=Runner $w; Launcher $w 'app.tequila.launcher' $r
    Setup $w 'install'
    Check ($code -eq 0 -and (Installed $r)) "exit code $code"
}
Test 'a launcher whose runner has no VISE is passed over' {
    $w=World; $r=Runner $w; $bare=Runner $w 'bare' -NoVise
    Launcher $w 'app.skuza.vodka' $bare; Launcher $w 'app.tequila.launcher' $r
    Setup $w 'install'
    Check ($code -eq 0 -and (Installed $r) -and @(Leftovers $bare).Count -eq 0) "exit code $code"
}
Test 'two runners are never guessed between' {
    $w=World; $a=Runner $w 'one'; $b=Runner $w 'two'
    Launcher $w 'app.skuza.vodka' $a; Launcher $w 'app.tequila.launcher' $b
    Setup $w 'install'
    Check ($code -eq 1 -and $out.Contains($a) -and $out.Contains($b)) "exit code $code"
    Check (@(Leftovers $a).Count -eq 0 -and @(Leftovers $b).Count -eq 0) 'installed anyway'
}
Test 'double-clicking asks what to do and where' {
    $w=World; $a=Runner $w 'one'; $b=Runner $w 'two'
    Launcher $w 'app.skuza.vodka' $a; Launcher $w 'app.tequila.launcher' $b
    Setup $w '' @('1','2','')
    $picked=if (Installed $a) {$a} elseif (Installed $b) {$b}
    Check ($code -eq 0 -and $picked -and -not ((Installed $a) -and (Installed $b))) "exit code $code"
    Setup $w "`"$picked`"" @('2','')
    Check ($code -eq 0 -and @(Leftovers "$picked\scripts").Count -eq 0) 'dropping the folder on the file did not uninstall'
}
Test 'after installing by double-click it asks about vise.ini' {
    foreach ($case in @(@('y','You can close this window','already at the maximum'),@('YES','You can close this window','already at the maximum'),@('n','already at the maximum','You can close this window'),@('','already at the maximum','You can close this window'))) {
        $w=World; $r=Runner $w
        Setup $w "`"$r`"" @('1',$case[0],'')
        Check ($code -eq 0 -and (Installed $r) -and (Text "$r\vise.ini") -match '1048576') "'$($case[0])' exit code $code"
        Check ($out -match 'Did you update the vise\.ini\?') "'$($case[0])' was not asked"
        Check ($out -match $case[1] -and $out -notmatch $case[2]) "'$($case[0])' got the wrong answer"
    }
}
Test 'the vise.ini question belongs to a double-clicked install only' {
    $w=World; $r=Runner $w
    Setup $w "install `"$r`""
    Check ($code -eq 0 -and $out -notmatch 'Did you update') 'a script was asked'
    foreach ($choice in '3','5','2') {
        Setup $w "`"$r`"" @($choice,'')
        Check ($code -eq 0 -and $out -notmatch 'Did you update') "choice $choice asked too"
    }
    $w=World -NoZip; $r=Runner $w
    Setup $w "`"$r`"" @('1','')
    Check ($code -eq 1 -and $out -notmatch 'Did you update') 'asked after a failed install'
}
Test 'odd folder names work' {
    $w=World; $r=Runner $w "Bob's GTA & (VI) [x64] 100% !"
    Setup $w "install `"$r`""
    Check ($code -eq 0 -and (Installed $r)) "exit code $code"
}
Test 'a missing ZIP is explained' {
    $w=World -NoZip; $r=Runner $w; $before=Tree $r
    Setup $w "install `"$r`""
    Check ($code -eq 1 -and $out -match 'Perpetuity-Extended-.*\.zip' -and (Tree $r) -eq $before) "exit code $code"
}
Test 'a ZIP with files that are not the mod is refused' {
    foreach ($bad in 'scripts/other_mod.luau','scripts/../../evil.luau','scripts/PerpetuityExtendedAudio/run.cmd','scripts/PerpetuityExtendedArt/run.png.cmd','plugins/extra.asi') {
        $w=World -NoZip; $r=Runner $w; $before=Tree $r
        Zip (Join-Path $w.downloads 'Perpetuity-Extended-1.1.0.zip') '1.1.0' @{$bad='bad'}
        Setup $w "install `"$r`""
        Check ($code -eq 1 -and (Tree $r) -eq $before) "$bad exit code $code"
    }
}
Test 'a file in use puts everything back' {
    $w=World; $r=Runner $w
    Setup $w "install `"$r`""
    Zip (Join-Path $w.downloads 'Perpetuity-Extended-1.2.0-RC99.zip') '1.2.0 RC99'
    $before=Tree $r
    $held=[IO.File]::Open("$r\scripts\PerpetuityExtendedFonts\Inter-Regular.ttf",'Open','Read','Read')
    try { Setup $w "install `"$r`"" } finally { $held.Dispose() }
    Check ($code -eq 1 -and (Tree $r) -eq $before) "exit code $code, or files were left half changed"
}
Test 'write-protected files are updated, and an old copy never blocks the next update' {
    $w=World; $r=Runner $w
    Setup $w "install `"$r`""
    foreach ($round in 97,98) {
        Get-ChildItem "$r\scripts" -Recurse -File -Filter '*erpetuity*' | ForEach-Object { $_.IsReadOnly=$true }
        Remove-Item (Join-Path $w.downloads '*.zip'); Zip (Join-Path $w.downloads "Perpetuity-Extended-1.2.0-RC$round.zip") "1.2.0 RC$round"
        Setup $w "install `"$r`""
        Check ($code -eq 0 -and (Text "$r\scripts\PerpetuityExtended.luau") -match "RC$round") "round $round, exit code $code"
        Check (@(Get-ChildItem $r -Recurse -Filter '*.pe-old').Count -eq 0) 'an old copy was left behind'
    }
}
Test 'the original is pointed out when it is switched on' {
    $w=World; $r=Runner $w; Put "$r\scripts\InPerpetuity.luau" 'original'
    Setup $w "install `"$r`""
    Check ($code -eq 0 -and $out -match 'InPerpetuity\.luau' -and (Text "$r\scripts\InPerpetuity.luau") -eq 'original') "exit code $code"
}
Test 'an unknown command changes nothing' {
    $w=World; $r=Runner $w; Launcher $w 'app.tequila.launcher' $r; $before=Tree $r
    Setup $w 'instal'
    Check ($code -eq 1 -and (Tree $r) -eq $before) "exit code $code"
}
if ($Package) {
    # Rules read from the managers' own code. VISE Manager refuses a ZIP with a program in it.
    # Tequila and Mangrove skip programs, and Tequila copies loose text files into scripts.
    Test 'the real ZIP suits VISE Manager, Tequila and Mangrove' {
        $archive=[IO.Compression.ZipFile]::OpenRead($Package)
        try { $names=@($archive.Entries | ForEach-Object FullName) } finally { $archive.Dispose() }
        Check (@($names | Where-Object { $_ -match '\.(exe|bat|cmd|ps1|psm1|vbs|vbe|js|jse|wsf|wsh|msi|msp|scr|com|jar|hta|pif|reg|lnk)$' }).Count -eq 0) 'has a program in it'
        Check (@($names | Where-Object { $_ -match '\\|~|\.disabled|^/|\.\.' }).Count -eq 0) 'has a path a manager refuses'
        $loose=@($names | Where-Object { $_ -notmatch '/' -and $_ -notmatch '^(readme|license|changelog)[^/]*\.txt$|\.md$' })
        Check ($loose.Count -eq 0) "Tequila would install $($loose -join ', ')"
        $elsewhere=@($names | Where-Object { $_ -match '/' -and $_ -notmatch '^(scripts|Licenses)/' })
        Check ($elsewhere.Count -eq 0) "unknown folder $($elsewhere -join ', ')"
        Check (@($names | Where-Object { $_ -match '^scripts/[^/]+$' }).Count -eq 1) 'has more than one script to switch on and off'
    }
    Test 'the real ZIP installs and uninstalls cleanly' {
        $w=World -NoZip; $r=Runner $w -Native -ini $maxed; $before=Tree $r
        [IO.File]::Copy($Package,(Join-Path $w.downloads ([IO.Path]::GetFileName($Package))))
        Setup $w "install `"$r`""
        Check ($code -eq 0) "exit code $code"
        $archive=[IO.Compression.ZipFile]::OpenRead($Package)
        try { foreach ($entry in $archive.Entries | Where-Object { $_.FullName -like 'scripts/*' }) { foreach ($base in $r,"$r\native") {
            $file=Join-Path $base $entry.FullName.Replace('/','\')
            Check ((Has $file) -and (Get-Item -LiteralPath $file).Length -eq $entry.Length) "$($entry.FullName) is missing or cut short"
        } } } finally { $archive.Dispose() }
        Setup $w "uninstall `"$r`""
        Check ($code -eq 0 -and (Tree $r) -eq $before) 'the runner is not as it was'
    }
}
if ([IO.Directory]::Exists($temp)) { [IO.Directory]::Delete($temp,$true) }
Write-Output "passed=$passed failed=$failed"
if ($failed) { exit 1 }
