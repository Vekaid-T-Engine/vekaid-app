# Windows companion: normal user, no firewall changes, no Funnel, no credentials logged.
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
try {
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
$fr = (Get-Culture).TwoLetterISOLanguageName -eq 'fr'
function T($a,$b) { if($fr){$a}else{$b} }
$script:companionRoot = $PSScriptRoot
$script:invite = $null
$script:expires = [DateTime]::MinValue
$script:serviceProcess = $null
$form = New-Object Windows.Forms.Form
$form.Text = 'VEKAID Connect'
$form.ClientSize = New-Object Drawing.Size(690,690)
$form.MinimumSize = New-Object Drawing.Size(660,740)
$form.StartPosition = 'CenterScreen'
$form.AutoScroll = $true
$form.Font = New-Object Drawing.Font('Segoe UI',11)
$panel = New-Object Windows.Forms.FlowLayoutPanel
$panel.Dock = 'Fill'
$panel.AutoScroll = $true
$panel.FlowDirection = 'TopDown'
$panel.WrapContents = $false
$panel.Padding = New-Object Windows.Forms.Padding(18)
$form.Controls.Add($panel)
function Add-Text($value,$height) {
    $label = New-Object Windows.Forms.Label
    $label.Text = $value
    $label.Size = New-Object Drawing.Size(610,$height)
    $panel.Controls.Add($label)
    return $label
}
function Add-Button($title,$action) {
    $button = New-Object Windows.Forms.Button
    $button.Text = $title
    $button.Size = New-Object Drawing.Size(610,38)
    $failureText = T 'Action impossible. Vérifie les prérequis, le réseau et les autorisations Windows.' 'Action failed. Check prerequisites, network and Windows permissions.'
    $statusLabel = $status
    # Display only an allowlisted diagnosis, never an exception containing a secret or invitation.
    $reasons = @{
        'Python launcher missing' = (T 'Python est absent. Utilise le bouton Installer Python.' 'Python is missing. Use Download Python.')
        'Python 3 absent' = (T 'Python 3 est indisponible.' 'Python 3 is unavailable.')
        'Tailscale missing' = (T 'Tailscale est absent. Installe-le puis connecte-toi.' 'Tailscale is missing. Install it and sign in.')
        'Tailscale not running' = (T 'Ouvre Tailscale et connecte-toi au réseau privé.' 'Open Tailscale and sign in to the private network.')
        'Private DNS not available' = (T 'Le DNS privé Tailscale est indisponible.' 'Tailscale private DNS is unavailable.')
        'Companion files missing' = (T 'Archive incomplète. Extrais tous les fichiers VEKAID.' 'Incomplete archive. Extract all VEKAID files.')
        'Serve unavailable' = (T 'HTTPS privé non disponible. Vérifie Tailscale Serve.' 'Private HTTPS unavailable. Check Tailscale Serve.')
        'QR dependency failed' = (T 'Le composant QR ne s''est pas installé. Le lien reste utilisable.' 'QR component installation failed. The link still works.')
        'QR generation failed' = (T 'Le QR n''a pas été généré. Vérifie le lien privé.' 'QR was not generated. Check the private link.')
    }
    $button.Add_Click({
        try { & $action } catch {
            $reason = $_.Exception.Message
            $statusLabel.Text = if($reasons.ContainsKey($reason)) { $reasons[$reason] } else { $failureText }
        }
    }.GetNewClosure())
    $panel.Controls.Add($button)
}
$null = Add-Text (T 'Connecte ton iPhone à ce PC. Lecture seule, aucune commande distante ni ouverture publique.' 'Connect your iPhone to this PC. Read only, no remote commands or public access.') 50
$status = Add-Text (T 'Commence par vérifier les prérequis.' 'Start by checking prerequisites.') 65
function Set-Status($value) { $status.Text = $value }
function Get-Python {
    $p = Get-Command py.exe -CommandType Application -ErrorAction SilentlyContinue
    if(!$p){throw 'Python launcher missing'}
    return $p.Source
}
function Get-Tailscale {
    $t = Get-Command tailscale.exe -CommandType Application -ErrorAction SilentlyContinue
    if($t){return $t.Source}
    $installed = Join-Path $env:ProgramFiles 'Tailscale\tailscale.exe'
    if(Test-Path -LiteralPath $installed){return $installed}
    throw 'Tailscale missing'
}
function Get-PrivateAddress {
    $t = Get-Tailscale
    $raw = & $t status --json 2>$null
    if($LASTEXITCODE -ne 0){throw 'Tailscale status failed'}
    $state = ($raw -join [Environment]::NewLine) | ConvertFrom-Json
    if($state.BackendState -ne 'Running'){throw 'Tailscale not running'}
    $dns = ([string]$state.Self.DNSName).TrimEnd('.')
    if($dns -notmatch '^[a-zA-Z0-9][a-zA-Z0-9.-]*\.ts\.net$'){throw 'Private DNS not available'}
    return ('https://' + $dns)
}
function Test-LocalPort {
    $client = New-Object Net.Sockets.TcpClient
    try { return $client.ConnectAsync('127.0.0.1',8765).Wait(500) -and $client.Connected } catch { return $false } finally { $client.Dispose() }
}
function Test-Bridge {
    # Probe the expected pairing protocol without sending any secret or following redirects.
    if(!(Test-LocalPort)){return $false}
    $response = $null
    try {
        $request = [Net.HttpWebRequest]::Create('http://127.0.0.1:8765/v1/pair')
        $request.Proxy = $null
        $request.AllowAutoRedirect = $false
        $request.Timeout = 2000
        $request.Method = 'OPTIONS'
        $request.Headers.Add('Origin','https://vekaid-t-engine.github.io')
        $request.Headers.Add('Access-Control-Request-Method','POST')
        $request.Headers.Add('Access-Control-Request-Headers','content-type')
        $response = $request.GetResponse()
        return [int]$response.StatusCode -eq 204 -and
            $response.Headers['Access-Control-Allow-Origin'] -eq 'https://vekaid-t-engine.github.io' -and
            $response.Headers['Cache-Control'] -eq 'no-store'
    } catch { return $false } finally { if($response){$response.Close()} }
}
function Get-ServeConfig {
    $t = Get-Tailscale
    $raw = & $t serve status --json 2>$null
    if($LASTEXITCODE -ne 0){throw 'Serve status failed'}
    if([string]::IsNullOrWhiteSpace(($raw -join ''))){return $null}
    return ($raw -join [Environment]::NewLine) | ConvertFrom-Json
}
function Test-PrivateServe($config,$address) {
    if(!$config -or !$config.Web){return $false}
    if($config.AllowFunnel -and @($config.AllowFunnel.PSObject.Properties | Where-Object {$_.Value -eq $true}).Count -gt 0){return $false}
    $hostPort = ([Uri]$address).Host + ':443'
    $entry = $config.Web.PSObject.Properties[$hostPort]
    if(!$entry -or !$entry.Value.Handlers){return $false}
    $route = $entry.Value.Handlers.PSObject.Properties['/']
    return $route -and $route.Value.Proxy -in @('http://127.0.0.1:8765','http://127.0.0.1:8765/')
}
Add-Button (T '1. Vérifier Python et Tailscale' '1. Check Python and Tailscale') {
    $p = Get-Python
    & $p -3 -c 'import sys' 2>$null
    if($LASTEXITCODE -ne 0){throw 'Python 3 absent'}
    $address = Get-PrivateAddress
    Set-Status ((T 'Prérequis présents. Réseau privé : ' 'Prerequisites ready. Private network: ') + $address)
}
Add-Button (T 'Installer Python si nécessaire (site officiel)' 'Download Python if needed (official site)') { Start-Process 'https://www.python.org/downloads/windows/' }
Add-Button (T 'Installer Tailscale si nécessaire (site officiel)' 'Download Tailscale if needed (official site)') { Start-Process 'https://tailscale.com/download' }
Add-Button (T '2. Démarrer le service local' '2. Start local service') {
    if(Test-LocalPort){
        if(Test-Bridge){Set-Status (T 'Service VEKAID déjà joignable. Aucun doublon.' 'VEKAID service already reachable. No duplicate started.')}
        else{Set-Status (T 'Port 8765 occupé par un service non reconnu. Aucun service lancé.' 'Port 8765 occupied by an unrecognized service. Nothing started.')}
        return
    }
    if($script:serviceProcess -and !$script:serviceProcess.HasExited){Set-Status (T 'Service en démarrage. Attends quelques secondes.' 'Service starting. Wait a few seconds.');return}
    $null = Get-Python
    $scriptPath = Join-Path $script:companionRoot 'Start-LiveSession.ps1'
    if(!(Test-Path -LiteralPath $scriptPath -PathType Leaf)){throw 'Companion files missing'}
    $script:serviceProcess = Start-Process (Join-Path $PSHOME 'powershell.exe') -ArgumentList ('-NoProfile -File "' + $scriptPath + '"') -PassThru
    Set-Status (T 'Service lancé dans une fenêtre séparée. Garde-la ouverte pendant l''utilisation. Ferme-la pour arrêter le service.' 'Service launched in a separate window. Keep it open while using VEKAID. Close it to stop the service.')
}
Add-Button (T '3. Activer HTTPS privé (Tailscale Serve)' '3. Enable private HTTPS (Tailscale Serve)') {
    if(!(Test-Bridge)){Set-Status (T 'Démarre d''abord le service local.' 'Start the local service first.');return}
    $address = Get-PrivateAddress
    $config = Get-ServeConfig
    if(Test-PrivateServe $config $address){Set-Status (T 'HTTPS privé déjà configuré.' 'Private HTTPS already set up.');return}
    if($config -and @($config.PSObject.Properties | Where-Object {$null -ne $_.Value -and @($_.Value.PSObject.Properties).Count -gt 0}).Count -gt 0){
        Set-Status (T 'Configuration Tailscale existante. VEKAID ne la modifie pas : fais vérifier Serve par ton administrateur.' 'Existing Tailscale configuration. VEKAID will not change it: ask your administrator to check Serve.');return
    }
    $t = Get-Tailscale
    $confirm = [Windows.Forms.MessageBox]::Show((T 'Autoriser HTTPS uniquement dans ton réseau Tailscale privé ? Aucun Funnel public.' 'Allow HTTPS only inside your private Tailscale network? No public Funnel.'),'VEKAID',[Windows.Forms.MessageBoxButtons]::YesNo)
    if($confirm -ne [Windows.Forms.DialogResult]::Yes){return}
    & $t serve --bg http://127.0.0.1:8765 | Out-Null
    if($LASTEXITCODE -ne 0 -or !(Test-PrivateServe (Get-ServeConfig) $address)){throw 'Serve unavailable'}
    Set-Status (T 'HTTPS privé vérifié.' 'Private HTTPS verified.')
}
Add-Button (T 'Installer le composant QR gratuit (facultatif)' 'Install the free QR component (optional)') {
    $p = Get-Python
    & $p -3 -c 'import qrcode' 2>$null
    if($LASTEXITCODE -eq 0){Set-Status (T 'Composant QR déjà présent.' 'QR component already installed.');return}
    if([Windows.Forms.MessageBox]::Show((T 'Installer la bibliothèque Python qrcode depuis PyPI dans ton compte Windows ? Aucun paiement.' 'Install the Python qrcode library from PyPI into your Windows account? No payment.'),'VEKAID',[Windows.Forms.MessageBoxButtons]::YesNo) -ne [Windows.Forms.DialogResult]::Yes){return}
    $proc = Start-Process $p -ArgumentList '-3 -m pip install --user qrcode' -Wait -PassThru
    if($proc.ExitCode -ne 0){throw 'QR dependency failed'}
    Set-Status (T 'Composant QR installé. Tu peux générer une invitation.' 'QR component installed. You can generate an invitation.')
}
function Clear-Invitation {
    if($picture.Image){$picture.Image.Dispose();$picture.Image=$null}
    try { if($script:invite -and [Windows.Forms.Clipboard]::GetText() -eq $script:invite){[Windows.Forms.Clipboard]::Clear()} } catch {}
    $script:invite=$null
    $script:expires=[DateTime]::MinValue
}
Add-Button (T '4. Générer mon QR / lien privé' '4. Generate my private QR / link') {
    $address = Get-PrivateAddress
    if(!(Test-Bridge) -or !(Test-PrivateServe (Get-ServeConfig) $address)){
        Set-Status (T 'Le service local ou HTTPS privé n''est pas prêt.' 'The local service or private HTTPS is not ready.');return
    }
    Clear-Invitation
    & (Join-Path $script:companionRoot 'New-DeviceInvitation.ps1') -Address $address | Out-Null
    $script:invite = Get-Clipboard -Raw
    $script:expires = [DateTime]::Now.AddMinutes(5)
    $p = Get-Python
    & $p -3 -c 'import qrcode' 2>$null
    if($LASTEXITCODE -ne 0){Set-Status (T 'Lien privé copié (5 min). Installe le composant QR facultatif pour afficher un QR.' 'Private link copied (5 min). Install the optional QR component to display a QR.');return}
    $rows = @($script:invite | & $p -3 (Join-Path $script:companionRoot 'qr_matrix.py'))
    if($LASTEXITCODE -ne 0 -or $rows.Count -lt 21 -or $rows.Count -gt 185){throw 'QR generation failed'}
    $n = $rows.Count
    if(@($rows | Where-Object { $_ -notmatch '^[01]+$' -or $_.Length -ne $n }).Count -ne 0){throw 'Invalid matrix'}
    $scale = [int][Math]::Floor(252 / $n)
    $bitmap = New-Object Drawing.Bitmap(($n*$scale),($n*$scale))
    $graphics = [Drawing.Graphics]::FromImage($bitmap)
    try {
        $graphics.Clear([Drawing.Color]::White)
        for($y=0;$y -lt $n;$y++){
            for($x=0;$x -lt $n;$x++){
                if($rows[$y][$x] -eq '1'){$graphics.FillRectangle([Drawing.Brushes]::Black,$x*$scale,$y*$scale,$scale,$scale)}
            }
        }
    } finally { $graphics.Dispose() }
    $picture.Image = $bitmap
    Set-Status (T 'Scanne le QR dans Live Intelligence puis touche Associer cet appareil. Invitation à usage unique, valable 5 min.' 'Scan the QR in Live Intelligence then tap Pair this device. Single-use invitation, valid 5 min.')
}
$picture = New-Object Windows.Forms.PictureBox
$picture.Size = New-Object Drawing.Size(268,268)
$picture.SizeMode = 'CenterImage'
$panel.Controls.Add($picture)
$timer = New-Object Windows.Forms.Timer
$timer.Interval = 1000
$timer.Add_Tick({
    if($script:invite -and [DateTime]::Now -ge $script:expires){
        Clear-Invitation
        Set-Status (T 'Invitation expirée. Génère-en une nouvelle.' 'Invitation expired. Generate a new one.')
    }
})
$form.Add_FormClosed({ $timer.Stop(); Clear-Invitation })
$timer.Start()
[void]$form.ShowDialog()
$timer.Dispose()
} catch {
    # A startup failure must stay visible; do not dump exception text or any pairing token.
    $message = 'VEKAID Connect could not open. Extract the complete archive, verify Windows PowerShell and the file policy. No protection has been changed. / Impossible d ouvrir VEKAID Connect : extrais l archive complète et vérifie PowerShell et la stratégie Windows.'
    try { [void][Windows.Forms.MessageBox]::Show($message,'VEKAID Connect') } catch { Write-Host $message }
    exit 1
}

