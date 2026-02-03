$AutoInstall = $true

$Source = "$env:USERPROFILE\Downloads"
$Destination = "$env:USERPROFILE\Documents\Trackmania2020\Maps\Downloaded"
$Filter = "*.Gbx"
$LogFile = "$env:APPDATA\AutoMoveGBX\move_gbx.log"

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

if (-not (Get-Module -ListAvailable -Name BurntToast)) {
    Write-Host "Installing BurntToast module..."
    Install-Module -Name BurntToast -Force -Scope CurrentUser -ErrorAction SilentlyContinue
}
Import-Module BurntToast -ErrorAction SilentlyContinue

function Write-LogMessage {
    param(
        [string]$Message,
        [string]$LogFile,
        [switch]$WriteHost
    )
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    "[$timestamp] $Message" | Out-File -FilePath $LogFile -Append -ErrorAction SilentlyContinue
    if ($WriteHost) {
        Write-Host $Message
    }
}

function Show-Toast {
    param(
        [string]$Title,
        [string]$Message
    )
    try {
        Import-Module BurntToast -ErrorAction SilentlyContinue
        New-BurntToastNotification -Text $Title, $Message -AppLogo "$env:SystemRoot\System32\imageres.dll" -ErrorAction SilentlyContinue
    }
    catch {
        Write-LogMessage "Failed to show toast notification: $_" $LogFile
    }
}

function Test-FileReady {
    param(
        [string]$FilePath
    )
    try {
        $fileStream = [System.IO.File]::Open($FilePath, 'Open', 'ReadWrite', 'None')
        $fileStream.Close()
        $fileStream.Dispose()
        return $true
    }
    catch {
        return $false
    }
}

$CurrentPID = $PID
$IsCompiledExe = [string]::IsNullOrEmpty($PSCommandPath)
$CurrentExecutablePath = if ($IsCompiledExe) { 
    [System.Diagnostics.Process]::GetCurrentProcess().MainModule.FileName 
} else { 
    $PSCommandPath 
}

Get-WmiObject Win32_Process | Where-Object { 
    $_.ProcessId -ne $CurrentPID -and 
    (($_.Name -eq 'powershell.exe' -and $_.CommandLine -like '*move_gbx.ps1*') -or 
     ($_.Name -eq 'move_gbx.exe'))
} | ForEach-Object {
    Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
}

if (!(Test-Path -Path $Destination)) {
    New-Item -ItemType Directory -Path $Destination | Out-Null
}

if (!(Test-Path -Path (Split-Path $LogFile))) {
    New-Item -ItemType Directory -Path (Split-Path $LogFile) | Out-Null
}

Write-LogMessage "Checking for existing .Gbx files in Downloads..." $LogFile -WriteHost
$ExistingFiles = Get-ChildItem -Path $Source -Filter $Filter -File
foreach ($file in $ExistingFiles) {
    $destPath = Join-Path $Destination $file.Name
    try {
        Move-Item -LiteralPath $file.FullName -Destination $destPath -Force -ErrorAction Stop
        Write-LogMessage "Moved existing file: $($file.Name)" $LogFile -WriteHost
    }
    catch {
        Write-LogMessage "Could not move $($file.Name): $_" $LogFile -WriteHost
    }
}

if ($AutoInstall) {
    $InstallDir = "$env:APPDATA\AutoMoveGBX"
    $InstalledPath = if ($IsCompiledExe) {
        Join-Path $InstallDir "move_gbx.exe"
    } else {
        Join-Path $InstallDir "move_gbx.ps1"
    }
    
    if (!(Test-Path -Path $InstallDir)) {
        New-Item -ItemType Directory -Path $InstallDir | Out-Null
        Write-LogMessage "Created installation directory: $InstallDir" $LogFile -WriteHost
    }
    
    if ($CurrentExecutablePath -ne $InstalledPath) {
        try {
            Copy-Item -Path $CurrentExecutablePath -Destination $InstalledPath -Force
            Write-LogMessage "Installed to: $InstalledPath" $LogFile -WriteHost
            Write-LogMessage "Launching from installed location..." $LogFile -WriteHost
            
            if ($IsCompiledExe) {
                Start-Process -FilePath $InstalledPath -WindowStyle Hidden
            } else {
                Start-Process -FilePath "powershell.exe" -ArgumentList "-ExecutionPolicy Bypass -File `"$InstalledPath`"" -WindowStyle Hidden
            }
            
            exit
        }
        catch {
            Write-LogMessage "Failed to install: $_" $LogFile -WriteHost
            exit
        }
    }
    
    $StartupDir = "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Startup"
    $ShortcutName = "AutoMoveGBX.lnk"
    $ShortcutPath = Join-Path $StartupDir $ShortcutName

    if (-not (Test-Path $ShortcutPath)) {
        try {
            $WshShell = New-Object -comObject WScript.Shell
            $Shortcut = $WshShell.CreateShortcut($ShortcutPath)
            
            if ($IsCompiledExe) {
                $Shortcut.TargetPath = $InstalledPath
                $Shortcut.Arguments = ""
            } else {
                $Shortcut.TargetPath = "powershell.exe"
                $Shortcut.Arguments = "-WindowStyle Hidden -ExecutionPolicy Bypass -File `"$InstalledPath`""
            }
            
            $Shortcut.Description = "Auto-move Trackmania GBX files"
            $Shortcut.Save()
            
            Write-LogMessage "Shortcut installed to startup: $ShortcutPath" $LogFile -WriteHost
        }
        catch {
            Write-LogMessage "Failed to create startup shortcut: $_" $LogFile -WriteHost
        }
    }
}

$TrayIcon = New-Object System.Windows.Forms.NotifyIcon
$TrayIcon.Icon = [System.Drawing.SystemIcons]::Application
$TrayIcon.Text = "GBX Auto-Mover (Running)"
$TrayIcon.Visible = $true

$ContextMenu = New-Object System.Windows.Forms.ContextMenuStrip
$ExitMenuItem = New-Object System.Windows.Forms.ToolStripMenuItem
$ExitMenuItem.Text = "Exit"
$ExitMenuItem.Add_Click({
    $TrayIcon.Visible = $false
    $TrayIcon.Dispose()
    Stop-Process -Id $PID
})
$ContextMenu.Items.Add($ExitMenuItem)
$TrayIcon.ContextMenuStrip = $ContextMenu

Write-LogMessage "GBX Auto-Mover started and monitoring Downloads folder" $LogFile -WriteHost

$Watcher = New-Object System.IO.FileSystemWatcher
$Watcher.Path = $Source
$Watcher.Filter = $Filter
$Watcher.IncludeSubdirectories = $false
$Watcher.EnableRaisingEvents = $true

$Action = {
    $path = $Event.SourceEventArgs.FullPath
    $fileName = $Event.SourceEventArgs.Name
    $destPath = Join-Path $Event.MessageData.Destination $fileName
    $logFile = $Event.MessageData.LogFile
    
    Start-Sleep -Seconds 2
    
    if (-not (Test-Path -LiteralPath $path)) {
        Write-LogMessage "Ignored temp file: $fileName" $logFile
        return
    }
    
    $maxWaitTime = 30
    $elapsed = 0
    
    while ($elapsed -lt $maxWaitTime) {
        if (-not (Test-Path -LiteralPath $path)) {
            Write-LogMessage "Ignored temp file: $fileName" $logFile
            return
        }
        
        if (Test-FileReady $path) {
            $size1 = (Get-Item -LiteralPath $path -ErrorAction SilentlyContinue).Length
            Start-Sleep -Milliseconds 500
            $size2 = (Get-Item -LiteralPath $path -ErrorAction SilentlyContinue).Length
            
            if ($size1 -eq $size2 -and $size1 -gt 0) {
                break
            }
        }
        
        Start-Sleep -Milliseconds 500
        $elapsed += 0.5
    }
    
    if (-not (Test-Path -LiteralPath $path)) {
        Write-LogMessage "Ignored temp file: $fileName" $logFile
        return
    }
    
    try {
        Move-Item -LiteralPath $path -Destination $destPath -Force -ErrorAction Stop
        Write-LogMessage "Moved: $fileName" $logFile
        Show-Toast "GBX File Moved" "$fileName moved to Trackmania Maps"
    }
    catch {
        if (-not (Test-Path -LiteralPath $path)) {
            Write-LogMessage "Ignored temp file: $fileName" $logFile
        }
        else {
            Write-LogMessage "Could not move $fileName. Error: $_" $logFile
            Show-Toast "GBX Move Failed" "Could not move $fileName"
        }
    }
}

$MessageData = @{
    Destination = $Destination
    LogFile = $LogFile
}

Register-ObjectEvent $Watcher "Created" -Action $Action -MessageData $MessageData

while ($true) { 
    [System.Windows.Forms.Application]::DoEvents()
    Start-Sleep -Milliseconds 100
}