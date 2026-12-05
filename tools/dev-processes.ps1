function Get-ProcessIdentity($process) {
    @{ id=$process.Id; started=$process.StartTime.ToUniversalTime().Ticks.ToString() }
}
function Test-OwnedProcess($identity) {
    if (!$identity) { return $false }
    $process = Get-Process -Id $identity.id -ErrorAction SilentlyContinue
    return $process -and $process.StartTime.ToUniversalTime().Ticks.ToString() -eq $identity.started
}
function Stop-OwnedTree($identity) {
    if (!(Test-OwnedProcess $identity)) { return }
    $children = @(Get-CimInstance Win32_Process -Filter "ParentProcessId = $($identity.id)" -ErrorAction SilentlyContinue)
    foreach ($child in $children) {
        $process = Get-Process -Id $child.ProcessId -ErrorAction SilentlyContinue
        if ($process -and $process.StartTime.ToUniversalTime().Ticks -ge [long]$identity.started) { Stop-OwnedTree (Get-ProcessIdentity $process) }
    }
    if (Test-OwnedProcess $identity) { Stop-Process -Id $identity.id -Force -ErrorAction SilentlyContinue }
}
