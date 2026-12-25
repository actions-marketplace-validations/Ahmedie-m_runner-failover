# PowerShell 7 leaves these aliases out on Linux and macOS, so a Windows script's `ls` would call the native tool.
$aliases = @{
  ls = 'Get-ChildItem'; dir = 'Get-ChildItem'; cp = 'Copy-Item'; mv = 'Move-Item'; rm = 'Remove-Item'
  cat = 'Get-Content'; ps = 'Get-Process'; kill = 'Stop-Process'; sort = 'Sort-Object'; diff = 'Compare-Object'
  tee = 'Tee-Object'; sleep = 'Start-Sleep'; write = 'Write-Output'; man = 'help'
}
foreach ($name in $aliases.Keys) {
  if (-not (Get-Alias $name -ErrorAction SilentlyContinue)) { Set-Alias -Name $name -Value $aliases[$name] -Scope Global }
}

if (-not $env:USERPROFILE) { $env:USERPROFILE = $HOME }
if (-not $env:TEMP) { $env:TEMP = [System.IO.Path]::GetTempPath() }
if (-not $env:TMP) { $env:TMP = $env:TEMP }
if (-not $env:USERNAME) { $env:USERNAME = [Environment]::UserName }
if (-not $env:COMPUTERNAME) { $env:COMPUTERNAME = [Environment]::MachineName }
