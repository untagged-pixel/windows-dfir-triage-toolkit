param(
    [Parameter(Mandatory=$true, Position=0)]
    [string]$Url,

    [int]$TimeoutSec = 10
)

# Normalize input so user can type example.com instead of https://example.com
if ($Url -notmatch "^https?://") {
    $Url = "https://$Url"
}

function New-Result([bool]$Ok, [string]$Category, [string]$Detail, [int]$HttpStatus = 0, [string]$FinalUrl = "") {
    [pscustomobject]@{
        Ok        = $Ok
        Category  = $Category
        HttpStatus= $HttpStatus
        FinalUrl  = $FinalUrl
        Detail    = $Detail
    }
}

try {
    $resp = Invoke-WebRequest -Uri $Url -Method Head -TimeoutSec $TimeoutSec -MaximumRedirection 5 -ErrorAction Stop
    $code = [int]$resp.StatusCode
    $final = if ($resp.BaseResponse -and $resp.BaseResponse.ResponseUri) { $resp.BaseResponse.ResponseUri.AbsoluteUri } else { $Url }

    if ($code -ge 200 -and $code -lt 400) {
        New-Result $true "HTTP_OK" "Reachable" $code $final
        exit
    }
    elseif ($code -ge 400 -and $code -lt 500) {
        New-Result $false "HTTP_4XX" "Reachable but request denied or not found" $code $final
        exit
    }
    elseif ($code -ge 500 -and $code -lt 600) {
        New-Result $false "HTTP_5XX" "Reachable but server error" $code $final
        exit
    }
}
catch {
    $ex = $_.Exception

    if ($ex -is [System.Net.WebException]) {

        if ($ex.Status -eq "NameResolutionFailure") {
            New-Result $false "DNS_FAIL" "DNS lookup failed"
            exit
        }

        if ($ex.Status -eq "ConnectFailure") {
            New-Result $false "TCP_FAIL" "Cannot open TCP connection"
            exit
        }

        if ($ex.Status -eq "Timeout") {
            New-Result $false "TIMEOUT" "Connection timed out"
            exit
        }

        if ($ex.Status -eq "TrustFailure" -or $ex.Status -eq "SecureChannelFailure") {
            New-Result $false "TLS_FAIL" "TLS handshake or certificate failure"
            exit
        }
    }

    New-Result $false "ERROR" $_.Exception.Message
}
