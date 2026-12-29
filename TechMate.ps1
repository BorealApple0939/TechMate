# Admin Check
if (-not ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "This script requires Administrator privileges. Please run as Admin." -ForegroundColor Red
    exit
}

function Get-UptimeDays {
    <#
    .SYNOPSIS
    Get-Uptime retrieves the system uptime.
    .DESCRIPTION
    This function uses Get-Uptime to retrieve the total uptime of the system in days.
    #>
    $uptime = [math]::Round((Get-Uptime | Select-Object -ExpandProperty TotalDays), 2)
    Write-Host "$uptime days since last reboot" -ForegroundColor Green

}

function Get-PhysicalDiskInfo {
    <#
    .SYNOPSIS
    Get-PhysicalDiskInfo retrieves information about physical disks on the system.
    .DESCRIPTION
    This function uses Get-PhysicalDisk to retrieve information about all physical disks on the system.
    It displays the disk name, media type, capacity, health status, and operational status.
    If a disk is not healthy, it displays a warning message.
    #>
    Write-Host "----------------------------------------"
    Get-PhysicalDisk | ForEach-Object {
        Write-Host "Disk: $($_.FriendlyName)" -ForegroundColor Green
        Write-Host "Type: $($_.MediaType)" -ForegroundColor Green
        Write-Host "Capacity: $([math]::Round($_.Size / 1GB, 2)) GB" -ForegroundColor Green
        Write-Host "Health: $($_.HealthStatus)" -ForegroundColor Green -NoNewline ; Write-Host " (Operational Status: $($_.OperationalStatus))" -ForegroundColor Green
        if ($_.HealthStatus -ne "Healthy") {
            Write-Host "Warning: Disk $($_.FriendlyName) is not healthy!" -ForegroundColor Red
        }
        Write-Host "----------------------------------------"
    }
}

Function Get-RAMUsage {
    <#
    .SYNOPSIS
    Get-RAMUsage retrieves the total and used RAM on the system.
    .DESCRIPTION
    This function uses Get-CimInstance to retrieve information about the operating system, including total visible memory, free physical memory and calculates the free RAM percentage.
    It calculates the total and used RAM in gigabytes before displaying the results.
    If the free RAM percentage is below certain thresholds, it displays a warning message.
    #>
    $osInfo = Get-CimInstance -ClassName Win32_OperatingSystem

    $totalRAM = [math]::Round($osInfo.TotalVisibleMemorySize / 1MB, 2)
    $usedRAM = [math]::Round(($osInfo.TotalVisibleMemorySize - $osInfo.FreePhysicalMemory) / 1MB, 2)
    $freeRAM = [math]::Round($osInfo.FreePhysicalMemory / 1MB, 2)
    $freeRAMPercentage = [math]::Round(($osInfo.FreePhysicalMemory / $osInfo.TotalVisibleMemorySize) * 100, 2)

    Write-Host "Total RAM: $totalRAM GB" -ForegroundColor Green
    Write-Host "Used RAM: $usedRAM GB" -ForegroundColor Green
    Write-Host "Free RAM Percentage: $freeRAMPercentage%" -ForegroundColor Green

    if ($freeRAMPercentage -lt 5 -or $freeRAM -lt 0.5) {
        Write-Host "Critical: Extremely low available RAM!" -ForegroundColor Red
    } elseif ($freeRAMPercentage -lt 10) {
        Write-Host "Warning: Low available RAM" -ForegroundColor Yellow
    } else {
        Write-Host "RAM status: Healthy" -ForegroundColor Green
    }
}

Function Get-CPUUsage {
    <#
    .SYNOPSIS
    Get-CPUUsage retrieves the average CPU load over a period of 10 seconds.
    .DESCRIPTION
    This function samples the CPU load percentage every second for 10 seconds using Get-WmiObject and calculates the average load.
    It then displays the average CPU load percentage.
    #>
    Write-Host "Calculating CPU average load over 10 seconds..." -ForegroundColor Yellow
    $cpuSamples = for ($i = 0; $i -lt 10; $i++) {
        Start-Sleep -Seconds 1
        Get-WmiObject Win32_Processor | Measure-Object -Property LoadPercentage -Average | Select-Object -ExpandProperty Average
    }
    $cpuAverage = [math]::Round(($cpuSamples | Measure-Object -Average).Average, 3)

    Write-Host "CPU average load over 10 seconds: $cpuAverage%" -ForegroundColor Green
}

function Get-FreeDiskSpace {
    <#
    .SYNOPSIS
    Get-FreeDiskSpace retrieves the free disk space for all volumes with a drive letter.
    .DESCRIPTION
    This function uses Get-Volume to retrieve information about all volumes on the system.
    It filters the volumes to include only those with a drive letter and displays the drive letter, free space, total size, and percentage of free space.
    If the free space is below certain thresholds, it displays a warning message.
    #>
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
    <#
    .SYNOPSIS
    Repair-Windows runs DISM and SFC to repair Windows system files.
    .DESCRIPTION
    This function uses Start-Process to run DISM with the /restorehealth option and SFC with the /scannow option.
    It waits for each process to complete before proceeding to the next.
    #>
    Write-Host "Repair Windows option selected. This will run DISM and SFC to repair Windows system files."
    Start-Process -FilePath "dism.exe" -ArgumentList "/online /cleanup-image /restorehealth" -Wait
    Start-Process -FilePath "sfc.exe" -ArgumentList "/scannow" -Wait
}

function Get-WindowsUpdateStatus {
    <#
    .SYNOPSIS
    Get-WindowsUpdateStatus retrieves the status of Windows updates.
    .DESCRIPTION
    This function uses the Microsoft.Update.Session COM object to create an update searcher and search for available updates.
    It displays the number of available updates and lists each update with its category and KB article IDs.
    #>

    # Located at :
    # https://powershellfaqs.com/check-for-windows-updates-using-powershell/
    $searcher = (New-Object -ComObject Microsoft.Update.Session).CreateUpdateSearcher()
    $result = $searcher.Search("IsInstalled=0 and IsHidden=0")

    if($result.Updates.Count -eq 0) {
        Write-Host "No updates available from Windows." -ForegroundColor Green
        return
    }

    Write-Host "Available updates: $($result.Updates.Count)" -ForegroundColor Yellow
    foreach ($update in $result.Updates) {
        $category = ($update.Categories | Select-Object -First 1).Name
        if ($update.Type -eq 2) {
            Write-Host "    [$category] Driver update" -ForegroundColor Yellow
        } else {
            Write-Host "    [$category] KB$($update.KBArticleIDs -join ', KB')" -ForegroundColor Yellow
        }
    }
}

############################################################################
#==========================================================================#
############################################################################

do {
    Clear-Host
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
            Write-host "Full system diagnostic" -ForegroundColor Cyan
            #TODO do all of the following checks
            Get-FreeDiskSpace
            #Windows health check (only check) ; SFC / DISM
            Get-PhysicalDiskInfo
            Get-RAMUsage
            Get-CPUUsage
            Get-UptimeDays
            #Network connectivity
            #Windows Update status
            #Event log analysis
            #Startup programs
            #Windows Defender status
            #Battery health
            #System information
            #Pending restart
            #Secure boot status
            Read-host "Press ENTER to continue"
        }
        "2" {
            Write-host "Storage check" -ForegroundColor Cyan
            Get-FreeDiskSpace
            #TODO: Add menu for storage check options (e.g., check disk, defragmentation, etc.)
            Read-host "Press ENTER to continue"
        }
        "3" {
            Write-host "Windows health and repair (Could take more than 1 hour)" -ForegroundColor Cyan
            Repair-Windows
            Read-host "Press ENTER to continue"
        }
        "4" {
            Write-host "Disk health and repair" -ForegroundColor Cyan
            #TODO
            Read-host "Press ENTER to continue"
        }
        "5" {
            Write-host "Network troubleshooting" -ForegroundColor Cyan
            #TODO
            Read-host "Press ENTER to continue"
        }
        "6" {
            Write-host "System performance check" -ForegroundColor Cyan
            #TODO
            Read-host "Press ENTER to continue"
        }
        "7" {
            Write-host "Security and Windows Defender" -ForegroundColor Cyan
            #TODO
            Read-host "Press ENTER to continue"
        }
        "9"{
            Write-host "Running all checks and repairs (Could take more than 1 hour)" -ForegroundColor Cyan
            Write-host "Storage check" -ForegroundColor Cyan
            Write-host "Windows health and repair" -ForegroundColor Cyan
            Write-host "Disk health and repair" -ForegroundColor Cyan
            Write-host "Network troubleshooting" -ForegroundColor Cyan
            Write-host "System performance check" -ForegroundColor Cyan
            Write-host "Security and Windows Defender" -ForegroundColor Cyan
            Read-host "Press ENTER to continue"
        }
        "0" {
            Write-host "Exiting the script." -ForegroundColor Red
        }
        default {
            Write-host "Invalid choice. Please select a valid option." -ForegroundColor Red
            Start-Sleep -Seconds 2
            Read-host "Press ENTER to continue"
        }
    }
} while ($choice -ne "0")
