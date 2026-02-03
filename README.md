# GBX Auto-Mover

Automatically moves Trackmania `.Gbx` map files from your Downloads folder to your Trackmania 2020 Maps directory. Runs silently in the background with a system tray icon.

## Features

- Monitors Downloads folder for `.Gbx` files
- Automatically moves files to Trackmania Maps/Downloaded folder
- Self-installs to AppData on first run
- Creates startup shortcut for automatic launch
- System tray icon with exit option
- Toast notifications for moved files
- Handles duplicate instances

## Build Instructions

### Prerequisites

- PowerShell 5.1 or later
- Internet connection (for module installation)

### Building the Executable

Run the compile script:

```powershell
.\compile.ps1
```

This will:

1. Install the `ps2exe` module if not present
2. Compile `move_gbx.ps1` into `move_gbx.exe`
3. Output the executable in the current directory

### Custom Build Parameters

Change source script or output name:

```powershell
.\compile.ps1 -SourceScript "your_script.ps1" -OutputExe "your_output.exe"
```

## Usage

### Running the Executable

Double-click `move_gbx.exe` or run:

```powershell
.\move_gbx.exe
```

On first run, the executable will:

1. Move any existing `.Gbx` files from Downloads
2. Copy itself to `%APPDATA%\AutoMoveGBX\`
3. Create a startup shortcut
4. Restart from the installed location

### Running the Script Directly

```powershell
.\move_gbx.ps1
```

The script will install the `BurntToast` module for notifications if not present.

### System Tray

The application runs minimized with a system tray icon. Right-click the icon and select "Exit" to stop the service.

## Configuration

Default paths are defined at the top of `move_gbx.ps1`:

- **Source**: `%USERPROFILE%\Downloads`
- **Destination**: `%USERPROFILE%\Documents\Trackmania2020\Maps\Downloaded`
- **Log File**: `%APPDATA%\AutoMoveGBX\move_gbx.log`

Edit these variables before compiling if you need different paths.

## Uninstallation

1. Exit the application via system tray icon
2. Delete `%APPDATA%\AutoMoveGBX\`
3. Delete startup shortcut from `%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup\AutoMoveGBX.lnk`

## Requirements

- Windows 10 or later
- PowerShell 5.1+
- Trackmania 2020

## Logging

Activity is logged to `%APPDATA%\AutoMoveGBX\move_gbx.log` for troubleshooting.
