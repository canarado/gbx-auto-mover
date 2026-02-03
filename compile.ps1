# Compiles move_gbx.ps1 into move_gbx.exe
param(
    [string]$SourceScript = "move_gbx.ps1",
    [string]$OutputExe = "move_gbx.exe"
)

if (-not (Get-Module -ListAvailable -Name ps2exe)) {
    Write-Host "ps2exe module not found. Installing..."
    try {
        Install-Module -Name ps2exe -Force -Scope CurrentUser -ErrorAction Stop
        Write-Host "ps2exe module installed successfully."
    }
    catch {
        Write-Error "Failed to install ps2exe module: $_"
        exit 1
    }
}

Import-Module ps2exe -ErrorAction Stop

Invoke-ps2exe -InputFile $SourceScript -OutputFile $OutputExe -NoConsole
Write-Host "Compiled $SourceScript to $OutputExe successfully."