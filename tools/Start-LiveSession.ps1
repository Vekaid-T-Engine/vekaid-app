# Opt-in current-user supervisor. No installation, admin escalation, or firewall changes.
[CmdletBinding()]
param([string]$Collector,
      [string]$DataDir=(Join-Path $env:LOCALAPPDATA 'VEKAID\Live'),
      [switch]$CodexQuota)
$ErrorActionPreference='Stop'
[IO.Directory]::CreateDirectory($DataDir)|Out-Null
$log=Join-Path $DataDir 'supervisor.log'
try {
$scriptDir=$PSScriptRoot
if([string]::IsNullOrWhiteSpace($scriptDir)){$scriptDir=Split-Path -Parent $PSCommandPath}
if([string]::IsNullOrWhiteSpace($Collector)){$Collector=Join-Path $scriptDir 'Export-LiveSnapshot.ps1'}
$collectorPath=(Resolve-Path -LiteralPath $Collector).Path
$bridgePath=Join-Path $scriptDir 'live_bridge.py'
$python=Get-Command py.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
$prefix=@('-3')
if(!$python){$python=Get-Command uv.exe -CommandType Application -ErrorAction Stop | Select-Object -First 1;$prefix=@('run','--no-project','--python','3.11','python')}
if($python.Name -eq 'py.exe'){ & $python.Source -3 -c 'import sys' 2>$null; if($LASTEXITCODE -ne 0){$python=Get-Command uv.exe -CommandType Application -ErrorAction Stop | Select-Object -First 1;$prefix=@('run','--no-project','--python','3.11','python')}}
$python=$python.Source
[IO.Directory]::CreateDirectory($DataDir)|Out-Null
$snapshot=Join-Path $DataDir 'snapshot.json'
$tokenPath=Join-Path $DataDir 'pairing-token.dpapi'
if(!(Test-Path -LiteralPath $tokenPath)){
  $bytes=New-Object byte[] 32
  $rng=[Security.Cryptography.RandomNumberGenerator]::Create()
  try{$rng.GetBytes($bytes)}finally{$rng.Dispose()}
  $token=[Convert]::ToBase64String($bytes).TrimEnd('=').Replace('+','-').Replace('/','_')
  $secure=ConvertTo-SecureString $token -AsPlainText -Force
  $secure|ConvertFrom-SecureString|Set-Content -LiteralPath $tokenPath -Encoding ASCII -NoNewline
}
$encrypted=(Get-Content -LiteralPath $tokenPath -Raw).Trim()
$secure=ConvertTo-SecureString -String $encrypted -ErrorAction Stop
$ptr=[Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
try{$env:VEKAID_BRIDGE_TOKEN=[Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr)}
finally{[Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr)}
$collectorJob=$null
$bridgeJob=$null
try{
  $collectorJob=Start-Job -ScriptBlock {
    param($script,$file,$quota)
    Remove-Item Env:VEKAID_BRIDGE_TOKEN -ErrorAction SilentlyContinue
    & $script -Watch -IntervalSeconds 15 -Output $file
  } -ArgumentList $collectorPath,$snapshot,[bool]$CodexQuota
  $bridgeJob=Start-Job -ScriptBlock {
    param($exe,$script,$file,$useUv)
    if($useUv){& $exe run --no-project --python 3.11 python $script --snapshot $file}else{& $exe -3 $script --snapshot $file}
    if($LASTEXITCODE -ne 0){throw 'Python bridge exited unsuccessfully'}
  } -ArgumentList $python,$bridgePath,$snapshot,($prefix[0] -eq 'run')
  Remove-Item Env:VEKAID_BRIDGE_TOKEN -ErrorAction SilentlyContinue
  while($true){
    foreach($job in @($collectorJob,$bridgeJob)){
      Receive-Job -Job $job -ErrorAction Stop|Out-Null
      if($job.State -notin @('Running','NotStarted')){throw ('Live service stopped: '+$job.Name+' '+$job.State)}
    }
    Start-Sleep -Seconds 5
  }
}finally{
  Remove-Item Env:VEKAID_BRIDGE_TOKEN -ErrorAction SilentlyContinue
  foreach($job in @($collectorJob,$bridgeJob)){
    if($null -ne $job){Stop-Job $job -ErrorAction SilentlyContinue;Remove-Job $job -Force -ErrorAction SilentlyContinue}
  }
}

} catch {
  [IO.File]::WriteAllText($log,([DateTimeOffset]::Now.ToString('o')+' '+$_.Exception.Message))
  throw
}
