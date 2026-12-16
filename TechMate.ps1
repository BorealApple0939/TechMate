# Admin Check
if (-not ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "This script requires Administrator privileges. Please run as Admin." -ForegroundColor Red
    exit
}

function Repair-Windows {
    Write-Host "Repair Windows option selected. This will run DISM and SFC to repair Windows system files."
    Start-Process -FilePath "dism.exe" -ArgumentList "/online /cleanup-image /restorehealth" -Wait
    Start-Process -FilePath "sfc.exe" -ArgumentList "/scannow" -Wait
}

############################################################################
#==========================================================================#
############################################################################

do {
    # Interface to be used for the script
    Write-host ""
    Write-host "Welcome to the PSAssist script. Please select an option from the menu below:" -ForegroundColor Cyan
    Write-host "[1] Full system diagnostic" -ForegroundColor Cyan
    Write-host "[2] Storage check" -ForegroundColor Cyan
    Write-host "[3] Windows health and repair (Could take more than 1 hour)" -ForegroundColor Cyan
    Write-host "[4] Disk health and repair" -ForegroundColor Cyan
    Write-host "[5] Network troubleshooting" -ForegroundColor Cyan
    Write-host "[6] System performance check" -ForegroundColor Cyan
    Write-host "[7] Security and Windows Defender" -ForegroundColor Cyan
    Write-host "[8] Windows Update" -ForegroundColor Cyan
    Write-host "[9] Run all checks and repairs (Could take more than 1 hour)" -ForegroundColor Cyan
    Write-host "[0]" -ForegroundColor Red -NoNewline ; Write-Host " Exit" -ForegroundColor Cyan
    Write-host ""

    $choice = Read-host "Enter your choice to continue"
    switch ($choice) {
        "1" {
            Write-host "Full system diagnostic (45+ minutes)" -ForegroundColor Green
            Repair-Windows
        }
        "2" {
            Write-host "Storage check" -ForegroundColor Green
        }
        "3" {
            Write-host "Windows health and repair" -ForegroundColor Green
        }
        "4" {
            Write-host "Disk health and repair" -ForegroundColor Green
        }
        "5" {
            Write-host "Network troubleshooting" -ForegroundColor Green
        }
        "6" {
            Write-host "System performance check" -ForegroundColor Green
        }
        "7" {
            Write-host "Security and Windows Defender" -ForegroundColor Green
        }
        "0" {
            Write-host "Exiting the script." -ForegroundColor Red
        }
        default {
            Write-host "Invalid choice. Please select a valid option." -ForegroundColor Red
        }
    }
} while ($choice -ne "0")
