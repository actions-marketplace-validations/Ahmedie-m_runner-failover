$ErrorActionPreference = 'Stop'
if (-not $IsWindows) { . (Join-Path $PSScriptRoot '../adapt/windows-caveats.ps1') }
$fails = 0
function Check($name, $expected, $actual) {
  if ("$expected" -eq "$actual") { "ok   $name" } else { "FAIL ${name}: expected [$expected], got [$actual]"; $script:fails++ }
}
$tmp = Join-Path ([System.IO.Path]::GetTempPath()) ([guid]::NewGuid())
New-Item -ItemType Directory $tmp | Out-Null
Set-Content (Join-Path $tmp 'f.txt') 'hello'
Check 'ls lists files as objects' 'f.txt' ((ls $tmp).Name)
Check 'cat reads a file' 'hello' (cat (Join-Path $tmp 'f.txt'))
Check 'sort sorts objects' '1 2 3' ((3, 1, 2 | sort) -join ' ')
Check 'USERPROFILE is set' 'True' ([bool]$env:USERPROFILE)
Check 'TEMP is set' 'True' ([bool]$env:TEMP)
rm -Recurse $tmp
"$fails failure(s) on $([System.Runtime.InteropServices.RuntimeInformation]::OSDescription)"
exit $fails
