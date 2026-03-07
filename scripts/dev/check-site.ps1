param(
    [Parameter(Mandatory=$true, Position=0)]
    [string]$Url
)

try {
    # Quick reachability test (DNS + TCP + TLS + HTTP). Treat 2xx/3xx as reachable.
    $response = Invoke-WebRequest -Uri $Url -Method Head -TimeoutSec 10 -MaximumRedirection 5 -ErrorAction Stop

    if ($response.StatusCode -ge 200 -and $response.StatusCode -lt 400) {
        $true
    } else {
        $false
    }
}
catch {
    # Some sites reject HEAD; you can switch to GET if needed.
    $false
}
