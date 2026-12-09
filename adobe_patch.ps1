# ================================
# Self-Elevate with UAC Prompt
# ================================
function Test-Admin {
    $currentUser = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($currentUser)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

if (-not (Test-Admin)) {
    Write-Host "Requesting administrator privileges..."
    try {
        Start-Process -FilePath "powershell.exe" `
            -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`"" `
            -Verb RunAs
    } catch {
        Write-Host "[ ERROR ] UAC prompt was denied or failed."
        Read-Host "Press Enter to exit"
    }
    exit
}

# ================================
# UI Setup
# ================================
$Host.UI.RawUI.WindowTitle = "Appx Trusted Apps Policy Helper (Admin)"
$Host.UI.RawUI.BackgroundColor = "Black"
$Host.UI.RawUI.ForegroundColor = "Green"
Clear-Host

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

Log "Script started (running as Administrator)."

# ================================
# Capture Initial State (Undo)
# ================================
$InitialExists = $false
$InitialValue = $null

if (Test-Path $RegPath) {
    $prop = Get-ItemProperty -Path $RegPath -Name $ValueName -ErrorAction SilentlyContinue
    if ($null -ne $prop) {
        $InitialExists = $true
        $InitialValue = $prop.$ValueName
    }
}

# ================================
# Header Drawing (Centered + Dynamic Width)
# ================================
function Draw-Header {
    Clear-Host

    $width = $Host.UI.RawUI.WindowSize.Width
    $lines = $ascii -split "`n"

    foreach ($line in $lines) {
        if ($line.Trim().Length -eq 0) {
            Write-Host ""
            continue
        }

        if ($line.Length -lt $width) {
            $padding = [math]::Floor(($width - $line.Length) / 2)
            Write-Host (" " * $padding + $line)
        }
        else {
            Write-Host $line
        }
    }

    Write-Host ("-" * $width)

    $title = "Appx Trusted Apps Policy Helper"
    $author = "A tool by Noah Richardson"
    $copyright = "This tool is licensed under GPL."
    $status = "Status: RUNNING AS ADMINISTRATOR"

    foreach ($text in @($title, $author, "GitHub URL: ...")) {
        $pad = [math]::Floor(($width - $text.Length) / 2)
        Write-Host (" " * $pad + $text)
    }

    Write-Host ("-" * $width)

    $padStatus = [math]::Floor(($width - $status.Length) / 2)
    Write-Host (" " * $padStatus + $status)

    Write-Host ("-" * $width)
    Write-Host ""
}

# ================================
# Status Display
# ================================
function Show-Status {
    Write-Host "Current Policy Status:"

    if (-not (Test-Path $RegPath)) {
        Write-Host "  [DISABLED] Registry path does not exist."
        Log "Status: Path missing."
    }
    else {
        $val = Get-ItemProperty -Path $RegPath -Name $ValueName -ErrorAction SilentlyContinue
        if ($null -eq $val) {
            Write-Host "  [DISABLED] $ValueName is not set."
            Log "Status: Value missing."
        }
        else {
            Write-Host "  [ENABLED] $ValueName = $($val.$ValueName)"
            Log "Status: Enabled ($($val.$ValueName))."
        }
    }

    Write-Host ""
}

# ================================
# Policy Functions
# ================================
function Enable-Policy {
    if (-not (Test-Path $RegPath)) {
        New-Item -Path $RegPath -Force | Out-Null
        Log "Created registry path."
    }

    New-ItemProperty -Path $RegPath -Name $ValueName -Value $ValueData -PropertyType $ValueType -Force | Out-Null
    Write-Host "[ OK ] Policy ENABLED"
    Log "Policy enabled."
}

function Disable-Policy {
    if (Test-Path $RegPath) {
        Remove-ItemProperty -Path $RegPath -Name $ValueName -ErrorAction SilentlyContinue
        Write-Host "[ OK ] Policy DISABLED (value removed)"
        Log "Policy disabled (value removed)."
    }
    else {
        Write-Host "[ INFO ] Nothing to disable."
        Log "Disable requested but path missing."
    }
}

function Toggle-Policy {
    if (Test-Path $RegPath -and (Get-ItemProperty -Path $RegPath -Name $ValueName -ErrorAction SilentlyContinue)) {
        Disable-Policy
    }
    else {
        Enable-Policy
    }
}

function Undo-Policy {
    Write-Host "Reverting to initial state..."

    if (-not $InitialExists) {
        if (Test-Path $RegPath) {
            Remove-ItemProperty -Path $RegPath -Name $ValueName -ErrorAction SilentlyContinue
            Log "Undo: removed value."
        }
        Write-Host "[ OK ] Reverted to initial state (value did not exist)."
    }
    else {
        if (-not (Test-Path $RegPath)) {
            New-Item -Path $RegPath -Force | Out-Null
        }
        Set-ItemProperty -Path $RegPath -Name $ValueName -Value $InitialValue
        Write-Host "[ OK ] Reverted to initial state (value restored)."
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
do {
    Draw-Header
    Show-Status

    Write-Host "Menu:"
    Write-Host "  1) Enable policy"
    Write-Host "  2) Disable policy"
    Write-Host "  3) Toggle policy"
    Write-Host "  4) Undo (restore initial state)"
    Write-Host "  5) Restart as Administrator"
    Write-Host "  6) Exit"
    Write-Host ""

    $choice = Read-Host "Select an option (1-6)"

    switch ($choice) {
        "1" { Enable-Policy }
        "2" { Disable-Policy }
        "3" { Toggle-Policy }
        "4" { Undo-Policy }
        "5" { Restart-AsAdmin }
        "6" {
            Log "Script exited by user."
            break 2
        }
        default { Write-Host "[ ERROR ] Invalid selection." }
    }

    Write-Host ""
    Read-Host "Press Enter to continue"

} while ($true)

Write-Host ""
Write-Host "Log file saved to:"
Write-Host "  $LogFile"
Write-Host ""
