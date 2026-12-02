# Run locally as your normal Windows user. No credentials printed.
[CmdletBinding()]
param([string]$Address,[switch]$RevokeAll)
$ErrorActionPreference='Stop'
$dir=Join-Path $env:LOCALAPPDATA 'VEKAID\Live'
[IO.Directory]::CreateDirectory($dir)|Out-Null
if($RevokeAll){
    Remove-Item (Join-Path $dir 'device-invite.json'),(Join-Path $dir 'device-credentials.json') -Force -ErrorAction SilentlyContinue
    Write-Output 'Device invitations and remembered credentials revoked. Master token unchanged.'
    return
}
$uri=$null
if(![Uri]::TryCreate($Address,[UriKind]::Absolute,[ref]$uri) -or $uri.Scheme -ne 'https' -or !$uri.Host.EndsWith('.ts.net') -or !$uri.IsDefaultPort -or $uri.UserInfo -or $uri.Query -or $uri.Fragment -or $uri.AbsolutePath -ne '/'){throw 'Use the private Tailscale HTTPS base address.'}
$bytes=New-Object byte[] 32
$rng=[Security.Cryptography.RandomNumberGenerator]::Create()
try{$rng.GetBytes($bytes)}finally{$rng.Dispose()}
$code=[Convert]::ToBase64String($bytes).TrimEnd('=').Replace('+','-').Replace('/','_')
$sha=[Security.Cryptography.SHA256]::Create()
try{$digest=([BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::ASCII.GetBytes($code)))).Replace('-','').ToLowerInvariant()}finally{$sha.Dispose()}
$doc=@{digest=$digest;expires=[DateTimeOffset]::UtcNow.ToUnixTimeSeconds()+300}|ConvertTo-Json -Compress
$target=Join-Path $dir 'device-invite.json'
$tmp=Join-Path $dir ([Guid]::NewGuid().ToString()+'.tmp')
try{
    [IO.File]::WriteAllText($tmp,$doc)
    if([IO.File]::Exists($target)){[IO.File]::Replace($tmp,$target,($tmp+'.bak'));Remove-Item ($tmp+'.bak') -ErrorAction SilentlyContinue}else{[IO.File]::Move($tmp,$target)}
}finally{Remove-Item $tmp -ErrorAction SilentlyContinue}
$link='https://vekaid-t-engine.github.io/vekaid-app/#pair='+$code+'&pc='+[Uri]::EscapeDataString($uri.GetLeftPart([UriPartial]::Authority))
Set-Clipboard -Value $link
Write-Output 'Private single-use link copied. Expires in five minutes. Transfer only to your own device, then open Live Intelligence and choose Pair this device.'
