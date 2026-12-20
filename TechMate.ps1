# Admin Check
if (-not ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "This script requires Administrator privileges. Please run as Admin." -ForegroundColor Red
    exit
}

Function Get-RAMUsage {
    $osInfo = Get-CimInstance -ClassName Win32_OperatingSystem
    $totalRAM = [math]::Round($osInfo.TotalVisibleMemorySize / 1MB, 2)
    $usedRAM = [math]::Round(($osInfo.TotalVisibleMemorySize - $osInfo.FreePhysicalMemory) / 1MB, 2)
    Remove-Variable osInfo

    Write-Host "Total RAM: $totalRAM GB" -ForegroundColor Green
    Write-Host "Used RAM: $usedRAM GB" -ForegroundColor Green
}

Function Get-CPUUsage {
    Write-Host "Calculating CPU average load over 10 seconds..." -ForegroundColor Yellow
    $cpuSamples = for ($i = 0; $i -lt 10; $i++) {
        Start-Sleep -Seconds 1
        Get-WmiObject Win32_Processor | Measure-Object -Property LoadPercentage -Average | Select-Object -ExpandProperty Average
    }
    $cpuAverage = [math]::Round(($cpuSamples | Measure-Object -Average).Average, 3)

    Write-Host "CPU average load over 10 seconds: $cpuAverage%" -ForegroundColor Green
    Clear-Variable -Name cpuSamples
}

function Get-FreeDiskSpace {
    Write-Host "----------------------------------------" -ForegroundColor Green
    Get-Volume
        | Where-Object {$null -ne $_.DriveLetter}
        | Foreach-Object {
            Write-Host "Drive Letter: $($_.DriveLetter), " -NoNewline -ForegroundColor Green
            Write-Host "Free Space: $([math]::Round($_.SizeRemaining / 1GB, 2)) GB, " -NoNewline -ForegroundColor Green
            Write-Host "Total Size: $([math]::Round($_.Size / 1GB, 2)) GB, " -NoNewline -ForegroundColor Green
            Write-Host "Percentage Free: $([math]::Round(($_.SizeRemaining / $_.Size) * 100, 2))%" -ForegroundColor Green
            if ($_.SizeRemaining -lt 5GB) {
                Write-Host "Warning: Critical low disk space on drive $($_.DriveLetter)" -ForegroundColor Red
            } elseif ($_.SizeRemaining -lt 15GB) {
                Write-Host "Warning: Low disk space on drive $($_.DriveLetter)" -ForegroundColor Yellow
            }
            Write-Host "----------------------------------------" -ForegroundColor Green
    }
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
