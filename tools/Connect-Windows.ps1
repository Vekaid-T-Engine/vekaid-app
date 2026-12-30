# Windows companion: normal user, no firewall changes, no Funnel, no credentials logged.
[CmdletBinding()]
param([switch]$SelfTest)
$ErrorActionPreference = 'Stop'
try {
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
$fr = (Get-Culture).TwoLetterISOLanguageName -eq 'fr'
function T($a,$b) { if($fr){$a}else{$b} }
$script:companionRoot = $PSScriptRoot
$script:invite = $null
$script:expires = [DateTime]::MinValue
$script:serviceProcess = $null
$script:controls = @{}
$script:advanced = $false
$script:guidedDeadline = [DateTime]::MinValue
$script:nextProbe = [DateTime]::MinValue
$script:palette = @{
    Background = [Drawing.Color]::FromArgb(12,14,17)
    Surface = [Drawing.Color]::FromArgb(26,29,34)
    Raised = [Drawing.Color]::FromArgb(37,41,48)
    Hover = [Drawing.Color]::FromArgb(63,68,76)
    Border = [Drawing.Color]::FromArgb(79,89,101)
    Text = [Drawing.Color]::FromArgb(240,243,247)
    Muted = [Drawing.Color]::FromArgb(182,190,201)
    Silver = [Drawing.Color]::FromArgb(212,219,229)
    DarkInk = [Drawing.Color]::FromArgb(20,25,32)
}
$form = New-Object Windows.Forms.Form
$form.Text = 'VEKAID Connect · 1.2 RC'
$form.ClientSize = New-Object Drawing.Size(700,800)
$form.MinimumSize = New-Object Drawing.Size(600,560)
$form.StartPosition = 'CenterScreen'
$form.AutoScaleMode = [Windows.Forms.AutoScaleMode]::Dpi
$form.BackColor = $script:palette.Background
$form.ForeColor = $script:palette.Text
$form.Font = New-Object Drawing.Font('Segoe UI',11)
$script:panel = New-Object Windows.Forms.FlowLayoutPanel
$script:panel.Dock = 'Fill'
$script:panel.AutoScroll = $true
$script:panel.FlowDirection = 'TopDown'
$script:panel.WrapContents = $false
$script:panel.Padding = New-Object Windows.Forms.Padding(24,22,24,18)
$script:panel.BackColor = $script:palette.Background
$form.Controls.Add($script:panel)
function Add-Text($value,$height,[switch]$Muted) {
    $label = New-Object Windows.Forms.Label
    $label.Text = $value
    $label.AutoEllipsis = $false
    $label.Size = New-Object Drawing.Size(610,$height)
    $label.ForeColor = if($Muted){$script:palette.Muted}else{$script:palette.Text}
    $label.Margin = New-Object Windows.Forms.Padding(0,0,0,8)
    $script:panel.Controls.Add($label)
    return $label
}
$script:reasons = @{
        'Python launcher missing' = (T 'Python est absent. Utilise le bouton Installer Python.' 'Python is missing. Use Download Python.')
        'Python 3 absent' = (T 'Python 3 est indisponible.' 'Python 3 is unavailable.')
        'Tailscale missing' = (T 'Tailscale est absent. Installe-le puis connecte-toi.' 'Tailscale is missing. Install it and sign in.')
        'Tailscale status failed' = (T 'Le statut Tailscale est inaccessible.' 'Tailscale status could not be read.')
        'Tailscale not running' = (T 'Ouvre Tailscale et connecte-toi au réseau privé.' 'Open Tailscale and sign in to the private network.')
        'Private DNS not available' = (T 'Le DNS privé Tailscale est indisponible.' 'Tailscale private DNS is unavailable.')
        'Companion files missing' = (T 'Archive incomplète. Extrais tous les fichiers VEKAID.' 'Incomplete archive. Extract all VEKAID files.')
        'Serve status failed' = (T 'Le statut HTTPS privé est inaccessible.' 'Private HTTPS status could not be read.')
        'Serve unavailable' = (T 'HTTPS privé non disponible. Vérifie Tailscale Serve.' 'Private HTTPS unavailable. Check Tailscale Serve.')
        'QR dependency failed' = (T 'Le composant QR ne s''est pas installé. Le lien reste utilisable.' 'QR component installation failed. The link still works.')
        'QR generation failed' = (T 'Le QR n''a pas été généré. Vérifie le lien privé.' 'QR was not generated. Check the private link.')
}
# WinForms delegates may execute outside the file's PowerShell script scope.
# They enqueue only an action ID; all helpers are dispatched by name in the script's main loop.
$script:pendingActions = New-Object System.Collections.Queue
function Invoke-CompanionAction([string]$actionID) {
    try {
        switch ($actionID) {
            'bonjour' { Invoke-InvitationPresence; break }
            'check' { Invoke-CheckPrerequisites; break }
            'python' { Start-Process 'https://www.python.org/downloads/windows/'; break }
            'tailscale' { Start-Process 'https://tailscale.com/download'; break }
            'start' { Invoke-StartLocalService; break }
            'https' { Invoke-PrivateHTTPS; break }
            'installqr' { Invoke-InstallQR; break }
            'pair' { Invoke-GenerateInvitation; break }
            'guided' { Invoke-GuidedSetup; break }
            'advanced' { $script:advanced = !$script:advanced; Update-Advanced; break }
            'copy' { Copy-Invitation; break }
            'help' { Start-Process 'https://github.com/Vekaid-T-Engine/vekaid-app/blob/fix/native-guided-learning/docs/CONNECT-WINDOWS.md'; break }
            default { throw 'Unknown companion action' }
        }
    } catch {
        if($form.IsDisposed){return}
        $script:guidedDeadline = [DateTime]::MinValue
        $script:advanced = $true
        Update-Advanced
        $reason = $_.Exception.Message
        if($script:reasons.ContainsKey($reason)){
            Set-Status ($script:reasons[$reason])
        } elseif($_.Exception -is [System.Management.Automation.CommandNotFoundException]){
            $missing = [string]$_.Exception.CommandName
            if($missing -notmatch '^[A-Za-z0-9][A-Za-z0-9_.-]{0,79}$'){$missing = 'unknown'}
            Set-Status ((T 'Commande introuvable : ' 'Missing command: ') + $missing + (' | action: ' + $actionID))
        } elseif($_.Exception -is [System.Management.Automation.PSSecurityException]){
            Set-Status (T 'Un fichier est bloqué par Windows. Vérifie sa provenance et sa stratégie.' 'Windows blocked a file. Verify its origin and policy.')
        } else {
            Set-Status (T 'Action impossible. Vérifie les prérequis, le réseau et les autorisations Windows.' 'Action failed. Check prerequisites, network and Windows permissions.')
        }
    }
}
function Add-Button($title,[string]$actionID,[switch]$Secondary,[switch]$Primary) {
    $button = New-Object Windows.Forms.Button
    $button.Text = $title
    $button.Tag = $actionID
    $button.Size = New-Object Drawing.Size(610,46)
    $button.Margin = New-Object Windows.Forms.Padding(0,0,0,8)
    $button.FlatStyle = [Windows.Forms.FlatStyle]::Flat
    $button.FlatAppearance.BorderSize = 1
    $button.FlatAppearance.BorderColor = $script:palette.Border
    $button.FlatAppearance.MouseOverBackColor = $script:palette.Hover
    $button.BackColor = $script:palette.Raised
    $button.ForeColor = $script:palette.Text
    $button.TextAlign = [Drawing.ContentAlignment]::MiddleLeft
    $button.Padding = New-Object Windows.Forms.Padding(14,0,10,0)
    if($Secondary){
        $button.Size = New-Object Drawing.Size(610,36)
        $button.BackColor = $script:palette.Surface
        $button.ForeColor = $script:palette.Muted
        $button.FlatAppearance.BorderSize = 0
    }
    if($Primary){
        $button.BackColor = $script:palette.Silver
        $button.ForeColor = $script:palette.DarkInk
        $button.FlatAppearance.MouseOverBackColor = [Drawing.Color]::White
        $button.FlatAppearance.MouseDownBackColor = [Drawing.Color]::FromArgb(183,194,209)
        $button.Font = New-Object Drawing.Font('Segoe UI',11,[Drawing.FontStyle]::Bold)
    }
    $queue = $script:pendingActions
    $pendingTask = $actionID
    $button.Add_Click({
        if($queue.Count -eq 0){$queue.Enqueue($pendingTask)}
    }.GetNewClosure())
    # Rounded hit area, retains a native Button and its accessibility/keyboard behaviour.
    $button.Add_Resize({
        param($sender,$eventArgs)
        if($sender.Width -lt 24 -or $sender.Height -lt 24){return}
        $r=12
        $w=$sender.Width; $h=$sender.Height
        $g=New-Object Drawing.Drawing2D.GraphicsPath
        try {
            $g.AddArc(0,0,$r*2,$r*2,180,90)
            $g.AddArc($w-$r*2,0,$r*2,$r*2,270,90)
            $g.AddArc($w-$r*2,$h-$r*2,$r*2,$r*2,0,90)
            $g.AddArc(0,$h-$r*2,$r*2,$r*2,90,90)
            $g.CloseFigure()
            $old=$sender.Region
            $sender.Region=New-Object Drawing.Region($g)
            if($old){$old.Dispose()}
        }finally{$g.Dispose()}
    })
    $script:panel.Controls.Add($button)
    $script:controls[$actionID] = $button
}
$brand = New-Object Windows.Forms.PictureBox
$brand.Size = New-Object Drawing.Size(56,56)
$brand.SizeMode = 'Zoom'
$brand.AccessibleName = 'VEKAID'
$brandPath = Join-Path $script:companionRoot '../assets/vekaid-mark.png'
if(!(Test-Path -LiteralPath $brandPath)){$brandPath = Join-Path $script:companionRoot '../ios-native/App/Assets.xcassets/LaunchMark.imageset/LaunchMark.png'}
if(Test-Path -LiteralPath $brandPath){
    try { $brand.Image = [Drawing.Image]::FromFile($brandPath); $script:panel.Controls.Add($brand) } catch {}
}
$heading = Add-Text 'VEKAID Connect' 43
$heading.Font = New-Object Drawing.Font('Segoe UI',24,[Drawing.FontStyle]::Bold)
$null = Add-Text (T 'Ton ordinateur, sur ton téléphone. Statistiques privées en lecture seule, sans commande distante.' 'Your computer, on your phone. Private read-only statistics, no remote control.') 45 -Muted
$script:status = Add-Text (T 'Commence par vérifier les prérequis.' 'Start by checking prerequisites.') 64
$script:status.BackColor = $script:palette.Surface
$script:status.Padding = New-Object Windows.Forms.Padding(12,9,12,6)
function Set-Status($value) {
    if($script:status.IsDisposed){return}
    $script:status.Text = $value
    $script:status.Height = [Math]::Max(64, $script:status.GetPreferredSize((New-Object Drawing.Size($script:status.Width,0))).Height + 8)
    $script:status.Refresh()
}
$script:stepLabel = Add-Text (T '1  Préparer  ·  2  Connexion privée  ·  3  Scanner' '1  Prepare  ·  2  Private network  ·  3  Scan') 29 -Muted
Add-Button (T 'Connecter mon iPhone' 'Connect my iPhone') 'guided' -Primary
function Update-Advanced {
    foreach($id in @('check','python','tailscale','start','https','installqr','pair','bonjour','help')){
        if($script:controls.ContainsKey($id)){$script:controls[$id].Visible = $script:advanced}
    }
    if($script:controls.ContainsKey('advanced')){
        $script:controls['advanced'].Text = if($script:advanced){T 'Masquer les options de dépannage' 'Hide troubleshooting options'}else{T 'Aide et options de dépannage' 'Help and troubleshooting'}
    }
}
function Copy-Invitation {
    if($script:invite -and [DateTime]::Now -lt $script:expires){
        [Windows.Forms.Clipboard]::SetText($script:invite)
        Set-Status (T 'Lien privé recopié. Colle-le dans VEKAID sur ton téléphone avant expiration.' 'Private link copied again. Paste it into VEKAID on your phone before it expires.')
    }else{Set-Status (T 'Invitation expirée. Appuie sur Connecter mon iPhone.' 'Invitation expired. Select Connect my iPhone.')}
}
function Get-Python {
    $p = Get-Command py.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if(!$p){throw 'Python launcher missing'}
    return $p.Source
}
function Get-Tailscale {
    $t = Get-Command tailscale.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if($t){return $t.Source}
    $installed = Join-Path $env:ProgramFiles 'Tailscale\tailscale.exe'
    if(Test-Path -LiteralPath $installed){return $installed}
    throw 'Tailscale missing'
}
# Wait for a bounded child process without blocking paint/close or accepting a second action.
# Never put invitation data on the command line.
function Invoke-ConnectProcess([string]$program,[string]$arguments,[string]$failure,[int]$seconds=8,[string]$stdinText='') {
    $child = New-Object System.Diagnostics.Process
    $child.StartInfo.FileName = $program
    $child.StartInfo.Arguments = $arguments
    $child.StartInfo.UseShellExecute = $false
    $child.StartInfo.CreateNoWindow = $true
    $child.StartInfo.RedirectStandardOutput = $true
    $child.StartInfo.RedirectStandardError = $true
    $child.StartInfo.RedirectStandardInput = $true
    $child.StartInfo.StandardOutputEncoding = [Text.Encoding]::UTF8
    $watch = [Diagnostics.Stopwatch]::StartNew()
    $script:panel.Enabled = $false
    try {
        if(!$child.Start()){throw $failure}
        $output = $child.StandardOutput.ReadToEndAsync()
        $errors = $child.StandardError.ReadToEndAsync()
        if($stdinText){$child.StandardInput.WriteLine($stdinText)}
        $child.StandardInput.Close()
        while(!$child.HasExited -or !$output.IsCompleted -or !$errors.IsCompleted){
            [Windows.Forms.Application]::DoEvents()
            if($form.IsDisposed -or (!$SelfTest -and !$form.Visible) -or $watch.Elapsed.TotalSeconds -gt $seconds){
                if(!$child.HasExited){$child.Kill()}
                throw $failure
            }
            Start-Sleep -Milliseconds 25
        }
        if($child.ExitCode -ne 0){throw $failure}
        return $output.Result
    } finally {
        $child.Dispose()
        if(!$script:panel.IsDisposed){$script:panel.Enabled = $true}
    }
}
function Get-PrivateAddress {
    $t = Get-Tailscale
    $raw = Invoke-ConnectProcess $t 'status --json' 'Tailscale status failed'
    $state = ($raw -join [Environment]::NewLine) | ConvertFrom-Json
    if($state.BackendState -ne 'Running' -or !$state.Self.Online){throw 'Tailscale not running'}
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
    $raw = Invoke-ConnectProcess $t 'serve status --json' 'Serve status failed'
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
function Invoke-CheckPrerequisites {
    $p = Get-Python
    $null = Invoke-ConnectProcess $p '-3 -c "import sys"' 'Python 3 absent'
    $address = Get-PrivateAddress
    Set-Status (T 'Python et Tailscale sont prêts. Choisis Connecter mon iPhone.' 'Python and Tailscale are ready. Choose Connect my iPhone.')
}
Add-Button (T '1. Vérifier Python et Tailscale' '1. Check Python and Tailscale') 'check'
Add-Button (T 'Installer Python si nécessaire (site officiel)' 'Download Python if needed (official site)') 'python' -Secondary
Add-Button (T 'Installer Tailscale si nécessaire (site officiel)' 'Download Tailscale if needed (official site)') 'tailscale' -Secondary
function Invoke-StartLocalService {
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
Add-Button (T '2. Démarrer le service local' '2. Start local service') 'start'
function Invoke-PrivateHTTPS {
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
    $null = Invoke-ConnectProcess $t 'serve --bg http://127.0.0.1:8765' 'Serve unavailable' 20
    if(!(Test-PrivateServe (Get-ServeConfig) $address)){throw 'Serve unavailable'}
    Set-Status (T 'HTTPS privé vérifié.' 'Private HTTPS verified.')
}
Add-Button (T '3. Activer HTTPS privé (Tailscale Serve)' '3. Enable private HTTPS (Tailscale Serve)') 'https'
function Test-QRComponent($program) {
    $result = Invoke-ConnectProcess $program '-3 -c "import importlib.util; print(int(importlib.util.find_spec(''qrcode'') is not None))"' 'Python 3 absent'
    return $result.Trim() -eq '1'
}
function Invoke-InstallQR {
    $p = Get-Python
    if(Test-QRComponent $p){Set-Status (T 'Composant QR déjà présent.' 'QR component already installed.');return}
    if([Windows.Forms.MessageBox]::Show((T 'Installer la bibliothèque Python qrcode depuis PyPI dans ton compte Windows ? Aucun paiement.' 'Install the Python qrcode library from PyPI into your Windows account? No payment.'),'VEKAID',[Windows.Forms.MessageBoxButtons]::YesNo) -ne [Windows.Forms.DialogResult]::Yes){return}
    Set-Status (T 'Installation du composant QR…' 'Installing QR component…')
    $null = Invoke-ConnectProcess $p '-3 -m pip install --user qrcode' 'QR dependency failed' 90
    Set-Status (T 'Composant QR installé. Tu peux générer une invitation.' 'QR component installed. You can generate an invitation.')
}
Add-Button (T 'Installer le composant QR gratuit (facultatif)' 'Install the free QR component (optional)') 'installqr' -Secondary
$script:presenceProcess = $null
function Stop-InvitationPresence {
    $process = $script:presenceProcess
    $script:presenceProcess = $null
    if($null -ne $process){
        try { if(!$process.HasExited){$process.Kill()} } catch {} finally { $process.Dispose() }
    }
}
function Invoke-InvitationPresence {
    if($script:presenceProcess){
        Stop-InvitationPresence
        Set-Status (T 'Annonce Bonjour arrêtée.' 'Bonjour announcement stopped.')
        return
    }
    if(!$script:invite -or [DateTime]::Now -ge $script:expires){
        Set-Status (T 'Génère une invitation au préalable.' 'Generate an invitation first.')
        return
    }
    $binary = Join-Path ([Environment]::GetFolderPath('ProgramFiles')) 'Bonjour\dns-sd.exe'
    if(!(Test-Path -LiteralPath $binary -PathType Leaf)){
        Set-Status (T 'Outil Bonjour indisponible. Utilise le QR.' 'Bonjour tool unavailable. Use the QR code.')
        return
    }
    $signature = Get-AuthenticodeSignature -LiteralPath $binary
    if($signature.Status -ne 'Valid' -or $signature.SignerCertificate.Subject -notmatch '(^|, )O=Apple Inc\.(,|$)'){
        Set-Status (T 'Signature Apple non vérifiée. Utilise le QR.' 'Apple signature unverified. Use the QR code.')
        return
    }
    if([DateTime]::Now -ge $script:expires){return}
    $script:presenceProcess = Start-Process -FilePath $binary -ArgumentList @('-R','VEKAID','_vekaid-pair._tcp','local.','443') -WindowStyle Hidden -PassThru
    Set-Status (T 'Annonce demandée. Clique à nouveau pour arrêter. Le QR reste nécessaire.' 'Announcement requested. Click again to stop. QR still required.')
}
function Clear-Invitation {
    Stop-InvitationPresence
    if($picture -and !$picture.IsDisposed){
        if($picture.Image){$picture.Image.Dispose();$picture.Image=$null}
        $picture.Visible = $false
    }
    try { if($script:invite -and [Windows.Forms.Clipboard]::GetText() -eq $script:invite){[Windows.Forms.Clipboard]::Clear()} } catch {}
    $script:invite=$null
    $script:expires=[DateTime]::MinValue
    if($script:controls.ContainsKey('copy')){$script:controls['copy'].Visible=$false}
    if($script:countdown){$script:countdown.Visible=$false}
}
function Invoke-GenerateInvitation {
    $address = Get-PrivateAddress
    if(!(Test-Bridge) -or !(Test-PrivateServe (Get-ServeConfig) $address)){
        Set-Status (T 'Le service local ou HTTPS privé n''est pas prêt.' 'The local service or private HTTPS is not ready.');return
    }
    Clear-Invitation
    & (Join-Path $script:companionRoot 'New-DeviceInvitation.ps1') -Address $address | Out-Null
    $script:invite = Get-Clipboard -Raw
    if($script:invite -notmatch '^https://vekaid-t-engine\.github\.io/vekaid-app/#pair=[A-Za-z0-9_-]{43}&pc='){Clear-Invitation;throw 'QR generation failed'}
    $file = Join-Path $env:LOCALAPPDATA 'VEKAID\Live\device-invite.json'
    $deadline = (Get-Content -Raw -LiteralPath $file | ConvertFrom-Json).expires
    $script:expires = [DateTimeOffset]::FromUnixTimeSeconds($deadline).LocalDateTime
    $script:nextInviteCheck = [DateTime]::Now
    $script:controls['copy'].Visible=$true
    $script:countdown.Visible=$true
    $p = Get-Python
    if(!(Test-QRComponent $p)){Set-Status (T 'Lien privé copié (5 min). Installe le composant QR facultatif pour afficher un QR.' 'Private link copied (5 min). Install the optional QR component to display a QR.');return}
    try {
        $arguments = '-3 "' + (Join-Path $script:companionRoot 'qr_matrix.py') + '"'
        $matrix = Invoke-ConnectProcess $p $arguments 'QR generation failed' 8 $script:invite
        $rows = $matrix.Trim() -split "`r?`n"
    } catch {
        Set-Status (T 'QR indisponible. Le lien privé est copié, utilise-le avant expiration.' 'QR unavailable. The private link is copied; use it before it expires.');return
    }
    if($rows.Count -lt 21 -or $rows.Count -gt 185){
        Set-Status (T 'QR indisponible. Le lien privé est copié, utilise-le avant expiration.' 'QR unavailable. The private link is copied; use it before it expires.');return
    }
    $n = $rows.Count
    if(@($rows | Where-Object { $_ -notmatch '^[01]+$' -or $_.Length -ne $n }).Count -ne 0){throw 'Invalid matrix'}
    $scale = [int][Math]::Floor(300 / $n)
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
    $picture.Visible = $true
    $script:panel.ScrollControlIntoView($picture)
    Set-Status (T 'Scanne le QR dans Live Intelligence puis touche Associer cet appareil. Invitation à usage unique, valable 5 min.' 'Scan the QR in Live Intelligence then tap Pair this device. Single-use invitation, valid 5 min.')
}
Add-Button (T 'Bonjour : annoncer le PC sur le réseau local / arrêter' 'Bonjour: advertise this PC on the local network / stop') 'bonjour' -Secondary
Add-Button (T 'Générer une nouvelle invitation' 'Generate a new invitation') 'pair'
Add-Button (T 'Recopier le lien privé' 'Copy private link again') 'copy' -Secondary
Add-Button (T 'Aide et options de dépannage' 'Help and troubleshooting') 'advanced' -Secondary
Add-Button (T 'Guide complet et résolution des erreurs' 'Complete guide and troubleshooting') 'help' -Secondary
$script:countdown = Add-Text '' 26 -Muted
$script:countdown.Visible = $false
function Complete-GuidedSetup {
    $script:guidedDeadline = [DateTime]::MinValue
    $script:stepLabel.Text = (T '2  Connexion privée · Vérification' '2  Private network · Checking')
    Invoke-PrivateHTTPS
    if(!(Test-PrivateServe (Get-ServeConfig) (Get-PrivateAddress))){
        $script:advanced=$true; Update-Advanced; return
    }
    $script:stepLabel.Text = (T '3  Scanner · Invitation privée' '3  Scan · Private invitation')
    try { Invoke-InstallQR } catch { Set-Status (T 'Composant QR indisponible. Le lien privé reste possible.' 'QR unavailable. The private link still works.') }
    Invoke-GenerateInvitation
}
function Invoke-GuidedSetup {
    if($script:guidedDeadline -gt [DateTime]::Now){return}
    $script:stepLabel.Text = (T '1  Préparer · Vérification de ton PC' '1  Prepare · Checking your PC')
    Invoke-CheckPrerequisites
    if(Test-Bridge){Complete-GuidedSetup;return}
    if(Test-LocalPort){Invoke-StartLocalService;$script:advanced=$true;Update-Advanced;return}
    Invoke-StartLocalService
    $script:guidedDeadline = [DateTime]::Now.AddSeconds(35)
    $script:nextProbe = [DateTime]::Now
    Set-Status (T 'Démarrage du service local. Garde sa fenêtre ouverte : la suite est automatique.' 'Starting the local service. Keep its window open: setup continues automatically.')
}
$picture = New-Object Windows.Forms.PictureBox
$picture.Size = New-Object Drawing.Size(320,320)
$picture.AccessibleName = (T 'QR privé à scanner avec VEKAID' 'Private QR to scan with VEKAID')
$picture.SizeMode = 'CenterImage'
$picture.Visible = $false
$script:panel.Controls.Add($picture)
$script:panel.Controls.SetChildIndex($picture, $script:panel.Controls.IndexOf($script:controls['guided'])+1)
$script:panel.Controls.SetChildIndex($script:countdown, $script:panel.Controls.IndexOf($picture)+1)
$script:panel.Controls.SetChildIndex($script:controls['copy'], $script:panel.Controls.IndexOf($script:countdown)+1)
$script:panel.Controls.SetChildIndex($script:controls['advanced'], $script:panel.Controls.IndexOf($script:controls['copy'])+1)
$script:controls['copy'].Visible=$false
$layoutPanel = $script:panel
$script:panel.Add_Resize({
    $width = [Math]::Max(250,$layoutPanel.ClientSize.Width - $layoutPanel.Padding.Horizontal - 24)
    foreach($control in $layoutPanel.Controls){
        if($control -isnot [Windows.Forms.PictureBox]){
            $control.Width = $width
            if($control -is [Windows.Forms.Label]){
                $control.Height = [Math]::Max($control.Font.Height + $control.Padding.Vertical + 6, $control.GetPreferredSize((New-Object Drawing.Size($width,0))).Height + 6)
            }
        }
    }
}.GetNewClosure())
try {
    if($SelfTest){
        # No clipboard, network, invitation, service or dependency change.
        $program = Get-Python
        $result = Invoke-ConnectProcess $program '-3 -c "print(42)"' 'Python 3 absent'
        if($result.Trim() -ne '42' -or !$script:panel.Enabled){throw 'Self-test failed'}
        if(Test-QRComponent $program){
            $arguments = '-3 "' + (Join-Path $script:companionRoot 'qr_matrix.py') + '"'
            $matrix = Invoke-ConnectProcess $program $arguments 'QR generation failed' 8 'https://vekaid-t-engine.github.io/vekaid-app/#pair=invalid-test'
            $rows = $matrix.Trim() -split "`r?`n"
            if($rows.Count -lt 21 -or $rows[0].Length -ne $rows.Count){throw 'Invalid matrix'}
            Write-Output 'QR test OK'
        }
        Set-Status 'Ready'
        if(Test-PrivateServe ([pscustomobject]@{Web=1;AllowFunnel=[pscustomobject]@{Public=$true}}) 'https://test.ts.net'){throw 'Public access'}
        Write-Output 'Process and refusal tests OK'
        return
    }
    # Read-only prerequisite check on launch; no network configuration or service start.
    $form.Show()
    Update-Advanced
    Invoke-CompanionAction 'check'
    # Never start the service or change network settings without the primary action.
    while(!$form.IsDisposed -and $form.Visible){
        [Windows.Forms.Application]::DoEvents()
        if($form.IsDisposed -or !$form.Visible){break}
        if($script:pendingActions.Count -gt 0){
            $nextAction = $script:pendingActions.Dequeue()
            Invoke-CompanionAction $nextAction
        }
        if($script:guidedDeadline -ne [DateTime]::MinValue -and [DateTime]::Now -ge $script:nextProbe){
            $script:nextProbe = [DateTime]::Now.AddSeconds(1)
            if(Test-Bridge){
                try { Complete-GuidedSetup } catch {
                    $script:guidedDeadline=[DateTime]::MinValue
                    $script:advanced=$true;Update-Advanced
                    Set-Status (T 'Connexion interrompue. Vérifie les options de dépannage puis réessaie.' 'Setup interrupted. Check troubleshooting options and retry.')
                }
            } elseif([DateTime]::Now -ge $script:guidedDeadline -or ($script:serviceProcess -and $script:serviceProcess.HasExited)){
                $script:guidedDeadline=[DateTime]::MinValue
                $script:advanced=$true;Update-Advanced
                Set-Status (T 'Le service ne répond pas. Consulte le guide de dépannage; aucune protection ne doit être désactivée.' 'The service did not respond. Open troubleshooting; do not disable protections.')
            }
        }
        if($script:invite -and [DateTime]::Now -lt $script:expires){
            if([DateTime]::Now -ge $script:nextInviteCheck){
                $script:nextInviteCheck = [DateTime]::Now.AddSeconds(1)
                if(!(Test-Path -LiteralPath (Join-Path $env:LOCALAPPDATA 'VEKAID\Live\device-invite.json'))){
                    Clear-Invitation
                    Set-Status (T 'Invitation consommée ou révoquée. Vérifie le dernier relevé sur ton iPhone.' 'Invitation used or revoked. Check the latest reading on your iPhone.')
                    continue
                }
            }
            $remaining=($script:expires-[DateTime]::Now)
            $script:countdown.Text=(T 'Invitation privée · ' 'Private invitation · ')+$remaining.ToString('mm\:ss')
        }
        if($script:invite -and [DateTime]::Now -ge $script:expires){
            Clear-Invitation
            Set-Status (T 'Invitation expirée. Génère-en une nouvelle.' 'Invitation expired. Generate a new one.')
        }
        Start-Sleep -Milliseconds 40
    }
} finally {
    Clear-Invitation
    if($brand.Image){$brand.Image.Dispose()}
    if(!$form.IsDisposed){$form.Dispose()}
}
} catch {
    if($SelfTest){throw}
    # A startup failure must stay visible; do not dump exception text or any pairing token.
    $message = 'VEKAID Connect could not open. Extract the complete archive, verify Windows PowerShell and the file policy. No protection has been changed. / Impossible d ouvrir VEKAID Connect : extrais l archive complète et vérifie PowerShell et la stratégie Windows.'
    try { [void][Windows.Forms.MessageBox]::Show($message,'VEKAID Connect') } catch { Write-Host $message }
    exit 1
}

