param(
    [Parameter(Mandatory=$true, Position=0, ValueFromRemainingArguments=$true)]
    [string[]]$Targets,

    [int]$TimeoutSec = 10
)

function Normalize-Url([string]$t) {
    $t = $t.Trim()
    if ($t -match "^https?://") { return $t }
    return "https://$t"
}

function New-Result([string]$Input, [string]$Url, [bool]$Ok, [string]$Category, [int]$HttpStatus, [string]$FinalUrl, [int]$Ms, [string]$Detail) {
    [pscustomobject]@{
        Target    = $Input
        Url       = $Url
        Ok        = $Ok
        Category  = $Category
        HttpStatus= $HttpStatus
        FinalUrl  = $FinalUrl
        Ms        = $Ms
        Detail    = $Detail
    }
}

$results = foreach ($t in $Targets) {
    $url = Normalize-Url $t
    $sw = [System.Diagnostics.Stopwatch]::StartNew()

    try {
        $resp = Invoke-WebRequest -Uri $url -Method Head -TimeoutSec $TimeoutSec -MaximumRedirection 5 -ErrorAction Stop
        $sw.Stop()

        $code = [int]$resp.StatusCode
        $final = if ($resp.BaseResponse -and $resp.BaseResponse.ResponseUri) { $resp.BaseResponse.ResponseUri.AbsoluteUri } else { $url }

        if ($code -ge 200 -and $code -lt 400) {
            New-Result $t $url $true "HTTP_OK" $code $final $sw.ElapsedMilliseconds "Reachable"
            continue
        }
        elseif ($code -ge 400 -and $code -lt 500) {
            New-Result $t $url $false "HTTP_4XX" $code $final $sw.ElapsedMilliseconds "Reachable but request denied or not found"
            continue
        }
        elseif ($code -ge 500 -and $code -lt 600) {
            New-Result $t $url $false "HTTP_5XX" $code $final $sw.ElapsedMilliseconds "Reachable but server error"
            continue
        }
        else {
            New-Result $t $url $false "HTTP_OTHER" $code $final $sw.ElapsedMilliseconds "Reachable but unexpected HTTP status"
            continue
        }
    }
    catch {
        $sw.Stop()
        $ex = $_.Exception

        # HEAD sometimes blocked. Try GET once.
        try {
            $sw2 = [System.Diagnostics.Stopwatch]::StartNew()
            $resp2 = Invoke-WebRequest -Uri $url -Method Get -TimeoutSec $TimeoutSec -MaximumRedirection 5 -ErrorAction Stop
            $sw2.Stop()

            $code2 = [int]$resp2.StatusCode
            $final2 = if ($resp2.BaseResponse -and $resp2.BaseResponse.ResponseUri) { $resp2.BaseResponse.ResponseUri.AbsoluteUri } else { $url }

            if ($code2 -ge 200 -and $code2 -lt 400) {
                New-Result $t $url $true "HTTP_OK" $code2 $final2 $sw2.ElapsedMilliseconds "Reachable (GET fallback; HEAD may be blocked)"
            } else {
                New-Result $t $url $false "HTTP_FAIL" $code2 $final2 $sw2.ElapsedMilliseconds ("HTTP status on GET fallback: {0}" -f $code2)
            }
            continue
        }
        catch {
            $ex2 = $_.Exception

            if ($ex2 -is [System.Net.WebException]) {
                switch ($ex2.Status) {
                    'NameResolutionFailure' { New-Result $t $url $false "DNS_FAIL" 0 "" $sw.ElapsedMilliseconds "DNS lookup failed"; continue }
                    'ConnectFailure'        { New-Result $t $url $false "TCP_FAIL" 0 "" $sw.ElapsedMilliseconds "TCP connect failed"; continue }
                    'Timeout'               { New-Result $t $url $false "TIMEOUT" 0 "" $sw.ElapsedMilliseconds "Timed out"; continue }
                    'TrustFailure'          { New-Result $t $url $false "TLS_FAIL" 0 "" $sw.ElapsedMilliseconds "TLS certificate validation failed"; continue }
                    'SecureChannelFailure'  { New-Result $t $url $false "TLS_FAIL" 0 "" $sw.ElapsedMilliseconds "TLS handshake failed"; continue }
                    default                 { New-Result $t $url $false "WEB_FAIL" 0 "" $sw.ElapsedMilliseconds ("Web request failed: {0}" -f $ex2.Status); continue }
                }
            }

            New-Result $t $url $false "ERROR" 0 "" $sw.ElapsedMilliseconds $ex2.Message
            continue
        }
    }
}

# Pretty output: table by default, but keep objects for piping.
$results | Sort-Object Ok -Descending, Category, Target | Format-Table -AutoSize

# Also emit objects if user pipes output (PowerShell will output both; suppress the table with -NoFormat if you want later).
$results
