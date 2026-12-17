# ================================
# Self-Elevate with UAC Prompt
# ================================
function Test-Admin {
    $currentUser = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($currentUser)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

if (-not (Test-Admin)) {
    Write-Host "Requesting administrator privileges..." -ForegroundColor Yellow
    try {
        Start-Process -FilePath "powershell.exe" `
            -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`"" `
            -Verb RunAs
    } catch {
        Write-Host "[ ERROR ] UAC prompt was denied or failed." -ForegroundColor Red
        Read-Host "Press Enter to exit"
    }
    exit
}

# ================================
# UI Setup
# ================================
$ScriptVersion = "1.1.0"   # keep in step with CHANGELOG.md
$Host.UI.RawUI.WindowTitle = "Appx Trusted Apps Policy Helper v$ScriptVersion (Admin)"
$Host.UI.RawUI.BackgroundColor = "Black"
$Host.UI.RawUI.ForegroundColor = "Gray"
Clear-Host

# Colour palette (kept in one place so the look is easy to tweak)
$Theme = @{
    Accent  = "Cyan"
    Muted   = "DarkGray"
    Text    = "Gray"
    Good    = "Green"
    Bad     = "Red"
    Warn    = "Yellow"
}

# ================================
# ASCII Art Header
# ================================
$ascii = @"
 ____  ____  ____  ____  _____   _____ _ ___  _ _____ ____ 
/  _ \/  _ \/  _ \/  _ \/  __/  /    // \\  \///  __//  __\
| / \|| | \|| / \|| | //|  \    |  __\| | \  / |  \  |  \/|
| |-||| |_/|| \_/|| |_\\|  /_   | |   | | /  \ |  /_ |    /
\_/ \|\____/\____/\____/\____\  \_/   \_//__/\\\____\\_/\_\
                                                           
"@

# ================================
# Registry + Logging Setup
# ================================
$RegPath   = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Appx"
$ValueName = "AllowAllTrustedApps"
$ValueData = 1
$ValueType = "DWORD"

$Timestamp = Get-Date -Format "yyyy-MM-dd_HH-mm-ss"
$LogFile = Join-Path (Get-Location) "AppxTrustedApps_$Timestamp.log"

function Log($msg) {
    $time = Get-Date -Format "HH:mm:ss"
    "$time - $msg" | Out-File -Append -FilePath $LogFile
}

Log "Script v$ScriptVersion started (running as Administrator)."

# ================================
# Registry State Helper
# ================================
# Returns the live state of the managed registry value.
function Get-PolicyState {
    $state = [pscustomobject]@{
        PathExists = $false
        Exists     = $false
        Value      = $null
    }

    if (Test-Path $RegPath) {
        $state.PathExists = $true
        $prop = Get-ItemProperty -Path $RegPath -Name $ValueName -ErrorAction SilentlyContinue
        if ($null -ne $prop) {
            $state.Exists = $true
            $state.Value  = $prop.$ValueName
        }
    }

    return $state
}

# Short one-line description + colour for a state object.
function Format-PolicyState($state) {
    if (-not $state.PathExists) {
        return @{ Label = "DISABLED"; Detail = "registry key not present"; Color = $Theme.Bad }
    }
    if (-not $state.Exists) {
        return @{ Label = "DISABLED"; Detail = "$ValueName not set"; Color = $Theme.Bad }
    }
    return @{ Label = "ENABLED"; Detail = "$ValueName = $($state.Value)"; Color = $Theme.Good }
}

# ================================
# Capture Initial State (Undo)
# ================================
$InitialState  = Get-PolicyState
$InitialExists = $InitialState.Exists
$InitialValue  = $InitialState.Value

$initialText = Format-PolicyState $InitialState
Log "Initial state at launch: $($initialText.Label) ($($initialText.Detail))."

# ================================
# Drawing Helpers
# ================================
function Get-ConsoleWidth {
    $w = $Host.UI.RawUI.WindowSize.Width
    if (-not $w -or $w -lt 40) { $w = 80 }
    return $w
}

function Write-Centered([string]$text, [string]$color = $Theme.Text) {
    $width = Get-ConsoleWidth
    $pad = [math]::Max(0, [math]::Floor(($width - $text.Length) / 2))
    Write-Host (" " * $pad + $text) -ForegroundColor $color
}

function Write-Rule([string]$char = "-") {
    Write-Host ($char * (Get-ConsoleWidth)) -ForegroundColor $Theme.Muted
}

# ================================
# Header Drawing (Centered + Dynamic Width)
# ================================
function Draw-Header {
    Clear-Host

    $width = Get-ConsoleWidth
    $lines = $ascii -split "`r?`n"

    Write-Host ""
    foreach ($line in $lines) {
        if ($line.Trim().Length -eq 0) { continue }

        if ($line.Length -lt $width) {
            $padding = [math]::Floor(($width - $line.Length) / 2)
            Write-Host (" " * $padding + $line) -ForegroundColor $Theme.Accent
        }
        else {
            Write-Host $line -ForegroundColor $Theme.Accent
        }
    }
    Write-Host ""

    Write-Rule "="
    Write-Centered "Appx Trusted Apps Policy Helper  v$ScriptVersion" "White"
    Write-Centered "A tool by Noah Richardson  |  GPL licensed" $Theme.Muted
    Write-Centered "https://github.com/nxrzd/accpatch" $Theme.Muted
    Write-Rule "="
}

# ================================
# Status Display
# ================================
function Write-StatusLine([string]$label, $info) {
    Write-Host ("  {0,-12}" -f $label) -NoNewline -ForegroundColor $Theme.Muted
    Write-Host ("[ {0,-8} ]" -f $info.Label) -NoNewline -ForegroundColor $info.Color
    Write-Host ("  " + $info.Detail) -ForegroundColor $Theme.Text
}

function Show-Status {
    $current = Format-PolicyState (Get-PolicyState)

    Write-Host ""
    Write-Host "  Registry    " -NoNewline -ForegroundColor $Theme.Muted
    Write-Host "$RegPath\$ValueName" -ForegroundColor $Theme.Text
    Write-StatusLine "Current" $current
    Write-StatusLine "At launch" $initialText
    Write-Host "  Session     " -NoNewline -ForegroundColor $Theme.Muted
    Write-Host "Administrator" -ForegroundColor $Theme.Good
    Write-Host ""
    Write-Rule "-"

    Log "Status: $($current.Label) ($($current.Detail))."
}

# ================================
# Result Messages
# ================================
function Write-Ok($msg)    { Write-Host "  [ OK ]    $msg" -ForegroundColor $Theme.Good }
function Write-Info($msg)  { Write-Host "  [ INFO ]  $msg" -ForegroundColor $Theme.Warn }
function Write-Err($msg)   { Write-Host "  [ ERROR ] $msg" -ForegroundColor $Theme.Bad }

# ================================
# Policy Functions
# ================================
function Enable-Policy {
    if (-not (Test-Path $RegPath)) {
        New-Item -Path $RegPath -Force | Out-Null
        Log "Created registry path."
    }

    New-ItemProperty -Path $RegPath -Name $ValueName -Value $ValueData -PropertyType $ValueType -Force | Out-Null
    Write-Ok "Policy ENABLED"
    Log "Policy enabled."
}

function Disable-Policy {
    if (Test-Path $RegPath) {
        Remove-ItemProperty -Path $RegPath -Name $ValueName -ErrorAction SilentlyContinue
        Write-Ok "Policy DISABLED (value removed)"
        Log "Policy disabled (value removed)."
    }
    else {
        Write-Info "Nothing to disable."
        Log "Disable requested but path missing."
    }
}

function Toggle-Policy {
    if ((Get-PolicyState).Exists) {
        Disable-Policy
    }
    else {
        Enable-Policy
    }
}

function Undo-Policy {
    Write-Host "  Reverting to initial state..." -ForegroundColor $Theme.Text

    if (-not $InitialExists) {
        if (Test-Path $RegPath) {
            Remove-ItemProperty -Path $RegPath -Name $ValueName -ErrorAction SilentlyContinue
            Log "Undo: removed value."
        }
        Write-Ok "Reverted to initial state (value did not exist)."
    }
    else {
        if (-not (Test-Path $RegPath)) {
            New-Item -Path $RegPath -Force | Out-Null
        }
        Set-ItemProperty -Path $RegPath -Name $ValueName -Value $InitialValue
        Write-Ok "Reverted to initial state (value restored)."
        Log "Undo: restored value to $InitialValue."
    }
}

function Restart-AsAdmin {
    Log "Restart as Admin selected."
    Start-Process -FilePath "powershell.exe" `
        -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`"" `
        -Verb RunAs
    exit
}

# ================================
# Main Menu Loop
# ================================
function Write-MenuItem([string]$key, [string]$text, [string]$color = $Theme.Text) {
    Write-Host "   [" -NoNewline -ForegroundColor $Theme.Muted
    Write-Host $key -NoNewline -ForegroundColor $Theme.Accent
    Write-Host "]  " -NoNewline -ForegroundColor $Theme.Muted
    Write-Host $text -ForegroundColor $color
}

:menu do {
    Draw-Header
    Show-Status

    Write-Host ""
    Write-MenuItem "1" "Enable policy"
    Write-MenuItem "2" "Disable policy"
    Write-MenuItem "3" "Toggle policy"
    Write-MenuItem "4" "Undo (restore initial state)"
    Write-MenuItem "5" "Restart as Administrator"
    Write-Host ""
    Write-MenuItem "0" "Exit" $Theme.Muted
    Write-Host ""

    Write-Host "  Select an option (0-5) " -NoNewline -ForegroundColor $Theme.Accent
    $choice = Read-Host ">"
    Write-Host ""

    switch ($choice.Trim()) {
        "1" { Enable-Policy }
        "2" { Disable-Policy }
        "3" { Toggle-Policy }
        "4" { Undo-Policy }
        "5" { Restart-AsAdmin }
        "0" {
            Log "Script exited by user."
            break menu
        }
        default { Write-Err "Invalid selection." }
    }

    Write-Host ""
    Write-Host "  Press Enter to continue" -NoNewline -ForegroundColor $Theme.Muted
    Read-Host | Out-Null

} while ($true)

Write-Host ""
Write-Host "  Log file saved to:" -ForegroundColor $Theme.Muted
Write-Host "  $LogFile" -ForegroundColor $Theme.Text
Write-Host ""
