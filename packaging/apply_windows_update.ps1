$ErrorActionPreference = "Stop"
$Installer = $env:LDM_UPDATE_INSTALLER
$Target = $env:LDM_UPDATE_TARGET

try {
    foreach ($ProcessId in @($env:LDM_UPDATE_PID, $env:LDM_UPDATE_BOOTLOADER_PID)) {
        if ([int]$ProcessId -gt 0) {
            $App = Get-Process -Id ([int]$ProcessId) -ErrorAction SilentlyContinue
            if ($App -and -not $App.WaitForExit(120000)) {
                throw "LightDockerManager did not close. Close it and try the update again."
            }
        }
    }

    $MsiExec = Join-Path $env:SystemRoot "System32\msiexec.exe"
    $Arguments = "/i `"$Installer`" /passive /norestart INSTALLFOLDER=`"$(Split-Path -Parent $Target)`""
    $Setup = Start-Process -FilePath $MsiExec -ArgumentList $Arguments -Wait -PassThru
    if ($Setup.ExitCode -eq 3010) {
        throw "The update was installed. Restart Windows to finish the update."
    }
    if ($Setup.ExitCode -ne 0) {
        throw "Windows Installer returned error $($Setup.ExitCode). Open LightDockerManager to try again."
    }
    Start-Process -FilePath $Target -WorkingDirectory (Split-Path -Parent $Target)
} catch {
    $Shell = New-Object -ComObject WScript.Shell
    $null = $Shell.Popup($_.Exception.Message, 0, "LightDockerManager Update", 48)
} finally {
    Remove-Item -LiteralPath $Installer -Force -ErrorAction SilentlyContinue
}
