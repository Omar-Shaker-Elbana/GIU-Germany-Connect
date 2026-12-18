# =============================================================================
# GIU Germany Connect - General component + Component 2 acceptance tests
# -----------------------------------------------------------------------------
# NON-INVASIVE: this script never edits application source code. It builds the
# web project, deploys disposable localhost databases, starts a disposable app
# instance and exercises the General component (System Admin + Account) and
# Component 2 (Cooperation Agreements + Professor Visits) over HTTP and SQL.
#
# The assertions describe CORRECT behaviour, not the current behaviour. Checks
# that fail are implementation problems and are reported as defects.
#
# Usage:
#   powershell -ExecutionPolicy Bypass -File .\general-component2-test.ps1
#   powershell -ExecutionPolicy Bypass -File .\general-component2-test.ps1 -KeepDb
#
# Requirements: dotnet SDK, sqlcmd, curl.exe, SQL Server on localhost.
# The configured development database is never used.
# =============================================================================

[CmdletBinding()]
param(
    [switch]$KeepDb
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

# ---- paths / constants ------------------------------------------------------
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
if (-not $root) { $root = (Get-Location).Path }
$root = (Resolve-Path (Join-Path $root '..\..')).Path

$webProj = Join-Path $root 'GIU_Germany_Connect_Web\GIU_Germany_Connect_Web.csproj'
$webDir  = Join-Path $root 'GIU_Germany_Connect_Web'
$webDll  = Join-Path $webDir 'bin\Debug\net10.0\GIU_Germany_Connect_Web.dll'
$sqlDir  = Join-Path $root 'Correct_SQL'

$preferredTemp = 'C:\Users\omars\AppData\Local\Temp\opencode'
if (-not (Test-Path $preferredTemp)) { $preferredTemp = $env:TEMP }
$tmp = Join-Path $preferredTemp 'giu-gen-c2-run'
if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue }
New-Item -ItemType Directory -Force -Path $tmp | Out-Null

$script:sqlServer = 'localhost'
$script:base = 'http://127.0.0.1:5098'
$httpDb = 'GIU_GenC2_Http'
$execDb = 'GIU_GenC2_Exec'
$runTag = Get-Date -Format 'HHmmss'
$today = (Get-Date).Date
$todayStr = $today.ToString('yyyy-MM-dd')
$script:app = $null
$script:appOut = Join-Path $tmp 'app.out.log'
$script:appErr = Join-Path $tmp 'app.err.log'

# ---- result tracking --------------------------------------------------------
$script:pass = 0
$script:fail = 0
$script:notes = 0
$script:results = New-Object System.Collections.Generic.List[object]

function Shorten([string]$Text, [int]$Max = 320) {
    if ([string]::IsNullOrEmpty($Text)) { return '' }
    $t = ($Text -replace '\s+', ' ').Trim()
    if ($t.Length -gt $Max) { return $t.Substring(0, $Max) + '...' }
    return $t
}

function Write-Result {
    param([string]$Id, [string]$Name, [string]$Status, [string]$Detail)
    $tag = switch ($Status) {
        'PASS' { '[PASS]  ' }
        'FAIL' { '[FAIL]  ' }
        'NOTE' { '[NOTE]  ' }
        default { '[????]  ' }
    }
    $line = "{0}{1} {2}" -f $tag, $Id, $Name
    if ($Detail) { $line += "  :: " + (Shorten $Detail) }
    Write-Host $line
    $script:results.Add([pscustomobject]@{ Id = $Id; Name = $Name; Status = $Status; Detail = $Detail })
}

function Check {
    param([string]$Id, [string]$Name, [bool]$Condition, [string]$Detail = '')
    if ($Condition) {
        $script:pass++
        Write-Result $Id $Name 'PASS' ''
    } else {
        $script:fail++
        Write-Result $Id $Name 'FAIL' $Detail
    }
}

function Check-Equal {
    param([string]$Id, [string]$Name, $Expected, $Actual)
    $exp = [string]$Expected
    $act = [string]$Actual
    Check $Id $Name ($exp -ceq $act) ("expected '{0}', actual '{1}'" -f $exp, $act)
}

function Check-Contains {
    param([string]$Id, [string]$Name, [string]$Text, [string]$Needle)
    $ok = $false
    if ($null -ne $Text) { $ok = $Text.IndexOf($Needle, [System.StringComparison]::OrdinalIgnoreCase) -ge 0 }
    Check $Id $Name $ok ("missing text '{0}'" -f $Needle)
}

function Check-NotContains {
    param([string]$Id, [string]$Name, [string]$Text, [string]$Needle)
    $ok = $true
    if ($null -ne $Text) { $ok = $Text.IndexOf($Needle, [System.StringComparison]::OrdinalIgnoreCase) -lt 0 }
    Check $Id $Name $ok ("unexpected text '{0}'" -f $Needle)
}

function Check-Status {
    param([string]$Id, [string]$Name, $Response, [int]$Expected)
    $actual = 0
    if ($null -ne $Response) { $actual = [int]$Response.Status }
    Check $Id $Name ($actual -eq $Expected) ("expected HTTP {0}, actual HTTP {1}" -f $Expected, $actual)
}

function Check-Location {
    param([string]$Id, [string]$Name, $Response, [string]$Needle)
    $loc = ''
    if ($null -ne $Response) { $loc = [string]$Response.Location }
    Check $Id $Name ($loc.IndexOf($Needle, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) ("expected Location containing '{0}', actual '{1}'" -f $Needle, $loc)
}

function Count-Text {
    param([string]$Text, [string]$Needle)
    if ([string]::IsNullOrEmpty($Text) -or [string]::IsNullOrEmpty($Needle)) { return 0 }
    return ([regex]::Matches($Text, [regex]::Escape($Needle))).Count
}

function Note-Result {
    param([string]$Id, [string]$Name, [string]$Detail = '')
    $script:notes++
    Write-Result $Id $Name 'NOTE' $Detail
}

# ---- SQL helpers ------------------------------------------------------------
function Invoke-SqlRaw {
    param([string]$Database, [string]$Query)
    $out = & sqlcmd -S $script:sqlServer -E -C -l 60 -d $Database -h -1 -W -b -Q ("SET NOCOUNT ON;`r`n" + $Query) 2>&1
    if ($LASTEXITCODE -ne 0) {
        throw ("sqlcmd failed ({0}) on {1}: {2}" -f $LASTEXITCODE, $Database, (($out | Out-String).Trim()))
    }
    return @($out | ForEach-Object { $_.ToString() })
}

function Sql-Scalar {
    param([string]$Database, [string]$Query)
    $lines = @(Invoke-SqlRaw $Database $Query | Where-Object {
        $_.Trim() -ne '' -and
        $_ -notmatch '^Changed database context' -and
        $_ -notmatch '^\(\d+ rows? affected\)$'
    })
    if ($lines.Count -eq 0) { return '' }
    return $lines[$lines.Count - 1].Trim()
}

function Sql-Exec {
    param([string]$Database, [string]$Query)
    Invoke-SqlRaw $Database $Query | Out-Null
}

function Drop-Database {
    param([string]$Database)
    & sqlcmd -S $script:sqlServer -E -C -l 60 -b -Q "IF DB_ID(N'$Database') IS NOT NULL BEGIN ALTER DATABASE [$Database] SET SINGLE_USER WITH ROLLBACK IMMEDIATE; DROP DATABASE [$Database]; END" 2>&1 | Out-Null
}

function Deploy-Database {
    param([string]$Database, [bool]$WithExecutions)

    Write-Host ("`n--- Deploying disposable database {0} ---" -f $Database)
    Drop-Database $Database

    $dir = Join-Path $tmp ("db-" + $Database)
    New-Item -ItemType Directory -Force -Path $dir | Out-Null

    $files = @('Tables.sql', 'Procedures.sql', 'Insertions.sql')
    if ($WithExecutions) { $files += 'Executions.sql' }

    foreach ($f in $files) {
        $text = Get-Content (Join-Path $sqlDir $f) -Raw
        $text = $text -replace 'GIU_Germany_Connect', $Database
        Set-Content -Path (Join-Path $dir $f) -Value $text -Encoding UTF8
    }

    foreach ($f in @('Tables.sql', 'Procedures.sql', 'Insertions.sql')) {
        $log = Join-Path $dir ($f + '.log')
        & sqlcmd -S $script:sqlServer -E -C -l 60 -b -i (Join-Path $dir $f) 2>&1 | Set-Content -Path $log -Encoding UTF8
        if ($LASTEXITCODE -ne 0) {
            throw ("Deployment failed for {0} ({1}): {2}" -f $Database, $f, (Shorten (Get-Content $log -Raw) 800))
        }
    }

    # Correct_SQL enforces application windows (app_open_date..app_close_date) on top of status.
    # The seed uses fixed calendar dates, so move every seeded 'Open' opportunity's window around
    # today; otherwise results depend on the day the tests run.
    & sqlcmd -S $script:sqlServer -E -C -l 60 -b -d $Database -Q "UPDATE dbo.Opportunity SET app_open_date = DATEADD(DAY,-30,CAST(GETDATE() AS DATE)), app_close_date = DATEADD(DAY,60,CAST(GETDATE() AS DATE)) WHERE status = 'Open';" 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) { throw ("Could not normalise seeded opportunity dates on {0}" -f $Database) }

    if ($WithExecutions) {
        $log = Join-Path $dir 'Executions.sql.log'
        & sqlcmd -S $script:sqlServer -E -C -l 60 -b -i (Join-Path $dir 'Executions.sql') 2>&1 | Set-Content -Path $log -Encoding UTF8
        if ($LASTEXITCODE -ne 0) {
            throw ("Executions.sql failed on {0}: {1}" -f $Database, (Shorten (Get-Content $log -Raw) 800))
        }
        Write-Host "Executions.sql completed with exit code 0."
        # Executions.sql creates opportunities with fixed 2027 windows; move those around today as well
        # so the post-Executions assertions do not depend on the day the tests run.
        & sqlcmd -S $script:sqlServer -E -C -l 60 -b -d $Database -Q "UPDATE dbo.Opportunity SET app_open_date = DATEADD(DAY,-30,CAST(GETDATE() AS DATE)), app_close_date = DATEADD(DAY,60,CAST(GETDATE() AS DATE)) WHERE status = 'Open';" 2>&1 | Out-Null
        if ($LASTEXITCODE -ne 0) { throw ("Could not normalise opportunity dates after Executions.sql on {0}" -f $Database) }
    }
}

# ---- HTTP helpers -----------------------------------------------------------
function New-Jar {
    param([string]$Name)
    $p = Join-Path $tmp ("cookies-" + $Name + ".txt")
    Remove-Item $p -Force -ErrorAction SilentlyContinue
    return $p
}

function Invoke-Curl {
    param([string[]]$CurlArgs)
    $bodyFile = Join-Path $tmp ('body-' + [guid]::NewGuid().ToString('N') + '.html')
    $hdrFile  = Join-Path $tmp ('hdr-'  + [guid]::NewGuid().ToString('N') + '.txt')
    $all = @('-sS', '-o', $bodyFile, '-D', $hdrFile, '-w', '%{http_code}') + $CurlArgs
    $raw = @(& curl.exe @all 2>&1)
    $text = ($raw | Out-String).Trim()
    $status = 0
    $m = [regex]::Match($text, '(\d{3})\s*$')
    if ($m.Success) { [void][int]::TryParse($m.Groups[1].Value, [ref]$status) }

    $body = ''
    if (Test-Path $bodyFile) { $body = Get-Content $bodyFile -Raw -Encoding UTF8 -ErrorAction SilentlyContinue }
    $location = ''
    if (Test-Path $hdrFile) {
        $h = Get-Content $hdrFile -Raw -Encoding UTF8 -ErrorAction SilentlyContinue
        $lm = [regex]::Matches($h, '(?im)^Location:\s*(.+?)\r?$')
        if ($lm.Count -gt 0) { $location = $lm[$lm.Count - 1].Groups[1].Value.Trim() }
    }
    Remove-Item $bodyFile, $hdrFile -Force -ErrorAction SilentlyContinue
    return [pscustomobject]@{ Status = $status; Body = $body; Location = $location }
}

function Http-Request {
    param(
        [string]$Method = 'GET',
        [string]$Path,
        [hashtable]$Form = @{},
        [string]$Jar = ''
    )
    $curlArgs = @()
    if ($Jar) { $curlArgs += @('-b', $Jar, '-c', $Jar) }
    $curlArgs += @('-H', 'Accept: text/html')
    if ($Method -eq 'POST') {
        $curlArgs += @('-X', 'POST')
        foreach ($k in $Form.Keys) { $curlArgs += @('--data-urlencode', ('{0}={1}' -f $k, [string]$Form[$k])) }
    }
    $curlArgs += ($script:base + $Path)
    $r = Invoke-Curl $curlArgs
    $r | Add-Member -NotePropertyName Path -NotePropertyValue $Path -Force
    return $r
}

function Http-Multipart {
    param(
        [string]$Path,
        [string]$Jar,
        [hashtable]$Fields = @{},
        [string]$FileField = '',
        [string]$FilePath = ''
    )
    $curlArgs = @()
    if ($Jar) { $curlArgs += @('-b', $Jar, '-c', $Jar) }
    $curlArgs += @('-H', 'Accept: text/html', '-X', 'POST')
    foreach ($k in $Fields.Keys) { $curlArgs += @('-F', ('{0}={1}' -f $k, [string]$Fields[$k])) }
    if ($FileField) { $curlArgs += @('-F', ('{0}=@{1};type=image/png' -f $FileField, $FilePath)) }
    $curlArgs += ($script:base + $Path)
    $r = Invoke-Curl $curlArgs
    $r | Add-Member -NotePropertyName Path -NotePropertyValue $Path -Force
    return $r
}

function Get-Token {
    param([string]$Html)
    if ([string]::IsNullOrEmpty($Html)) { return $null }
    $m = [regex]::Match($Html, '<input[^>]*name="__RequestVerificationToken"[^>]*>', 'IgnoreCase')
    if ($m.Success) {
        $v = [regex]::Match($m.Value, 'value="([^"]*)"', 'IgnoreCase')
        if ($v.Success) { return [System.Net.WebUtility]::HtmlDecode($v.Groups[1].Value) }
    }
    $m2 = [regex]::Match($Html, 'name="__RequestVerificationToken"[^>]*value="([^"]*)"', 'IgnoreCase')
    if ($m2.Success) { return [System.Net.WebUtility]::HtmlDecode($m2.Groups[1].Value) }
    return $null
}

function Submit-Page {
    param(
        [string]$GetPath,
        [string]$PostPath,
        [hashtable]$Form,
        [string]$Jar
    )
    $g = Http-Request -Path $GetPath -Jar $Jar
    $token = Get-Token $g.Body
    if ($token) { $Form['__RequestVerificationToken'] = $token }
    return Http-Request -Method POST -Path $PostPath -Form $Form -Jar $Jar
}

function Submit-Multipart {
    param(
        [string]$GetPath,
        [string]$PostPath,
        [hashtable]$Fields,
        [string]$Jar,
        [string]$FileField = '',
        [string]$FilePath = ''
    )
    $g = Http-Request -Path $GetPath -Jar $Jar
    $token = Get-Token $g.Body
    if ($token) { $Fields['__RequestVerificationToken'] = $token }
    return Http-Multipart -Path $PostPath -Jar $Jar -Fields $Fields -FileField $FileField -FilePath $FilePath
}

function Login-As {
    param([string]$Email, [string]$Password, [string]$Jar)
    return Submit-Page '/Account/Login' '/Account/Login' @{ email = $Email; password = $Password } $Jar
}

function Check-LoginOk {
    param([string]$Id, [string]$Name, $Response)
    $ok = ($Response.Status -eq 302 -and ($Response.Location -eq '/' -or $Response.Location -like '/Home*' -or $Response.Location -like '/StudentProfile*'))
    Check $Id $Name $ok ("expected 302 to home or the student start page, actual HTTP {0} Location '{1}'" -f $Response.Status, $Response.Location)
}

# ---- small shared helpers ---------------------------------------------------
function Remove-PersonByEmail {
    param([string]$Email)
    $e = $Email -replace "'", "''"
    $sql = @"
DECLARE @pid int;
SELECT @pid = person_id FROM dbo.Person WHERE email = '$e';
IF @pid IS NOT NULL
BEGIN
    DELETE FROM dbo.System_Admin WHERE person_id = @pid;
    DELETE FROM dbo.GIU_Academic WHERE person_id = @pid;
    DELETE FROM dbo.Partner_Professor WHERE person_id = @pid;
    DELETE FROM dbo.Company_Rep WHERE person_id = @pid;
    DELETE FROM dbo.Student WHERE person_id = @pid;
    DELETE FROM dbo.Person WHERE person_id = @pid;
END
"@
    Sql-Exec $httpDb $sql
}

function New-PngFile {
    param([string]$Path, [int]$Length = 64)
    $bytes = New-Object byte[] $Length
    foreach ($i in 0..7) { $bytes[$i] = 0 }
    $bytes[0] = 137; $bytes[1] = 80; $bytes[2] = 78; $bytes[3] = 71
    $bytes[4] = 13; $bytes[5] = 10; $bytes[6] = 26; $bytes[7] = 10
    for ($i = 8; $i -lt $Length; $i++) { $bytes[$i] = 65 }
    [System.IO.File]::WriteAllBytes($Path, $bytes)
}

function Start-TestApp {
    if (-not (Test-Path $webDll)) { throw ("Web DLL not found: {0}" -f $webDll) }

    $conn = "Server=$($script:sqlServer);Database=$httpDb;Trusted_Connection=True;TrustServerCertificate=True;Connect Timeout=60;"
    $names = @('ASPNETCORE_URLS', 'ASPNETCORE_ENVIRONMENT', 'ConnectionStrings__DefaultConnection')
    $old = @{}
    foreach ($n in $names) { $old[$n] = [Environment]::GetEnvironmentVariable($n, 'Process') }

    $env:ASPNETCORE_URLS = $script:base
    $env:ASPNETCORE_ENVIRONMENT = 'Development'
    $env:ConnectionStrings__DefaultConnection = $conn
    try {
        $proc = Start-Process -FilePath 'dotnet' -ArgumentList $webDll -WorkingDirectory $webDir -PassThru -RedirectStandardOutput $script:appOut -RedirectStandardError $script:appErr
    } finally {
        foreach ($n in $names) {
            if ($null -eq $old[$n]) { [Environment]::SetEnvironmentVariable($n, $null, 'Process') }
            else { [Environment]::SetEnvironmentVariable($n, $old[$n], 'Process') }
        }
    }

    for ($i = 0; $i -lt 80; $i++) {
        Start-Sleep -Milliseconds 400
        if ($proc.HasExited) {
            $err = ''
            if (Test-Path $script:appErr) { $err = Get-Content $script:appErr -Raw }
            if (Test-Path $script:appOut) { $err += "`n" + (Get-Content $script:appOut -Raw) }
            throw ("App exited early with code {0}. Log: {1}" -f $proc.ExitCode, (Shorten $err 1200))
        }
        try {
            $r = Http-Request -Path '/'
            if ($r.Status -eq 200) { return $proc }
        } catch { }
    }
    throw 'App did not become ready on http://127.0.0.1:5098 within 32 seconds.'
}

# =============================================================================
# 1. Build and deploy disposable databases
# =============================================================================
try {
Write-Host ''
Write-Host '=== 1. Building web project ==='
$buildText = (& dotnet build $webProj -v q -nologo 2>&1 | Out-String)
$buildExit = $LASTEXITCODE
Set-Content -Path (Join-Path $tmp 'build-web.log') -Value $buildText -Encoding UTF8
Check 'BUILD-001' 'Web project builds successfully' ($buildExit -eq 0) ("dotnet build exit {0}. {1}" -f $buildExit, (Shorten $buildText 500))
if ($buildExit -ne 0) { throw 'Web project did not build; cannot run acceptance tests.' }

Write-Host ''
Write-Host '=== 2. Deploying disposable databases ==='
Deploy-Database $httpDb $false
$tableCount = Sql-Scalar $httpDb "SELECT COUNT(*) FROM sys.tables WHERE is_ms_shipped = 0;"
Check-Equal 'DB-001' 'HTTP database deployed from Correct_SQL (Tables + Procedures + Insertions)' '67' $tableCount

$execDeployed = $true
$execError = ''
try { Deploy-Database $execDb $true } catch { $execDeployed = $false; $execError = $_.Exception.Message }
Check 'DB-002' 'Executions database deployed and Executions.sql ran without error' $execDeployed $execError

# ---- controlled fixtures (dates relative to today, isolated DB) -------------
Write-Host ''
Write-Host '=== 3. Creating controlled Component 2 fixtures ==='
$expTitle  = "C2 Expiring Duplicate $runTag"
$termTitle = "C2 Terminated Fixture $runTag"
$ownTitle  = "C2 Ownership Fixture $runTag"

$fixtureSql = @"
DECLARE @id int;
INSERT INTO dbo.Cooperation_Agreement (title, scope, start_date, end_date, status, partner_uni_id, coordinator_id)
VALUES ('$expTitle', 'Expiring duplicate fixture', DATEADD(day, -30, CAST(GETDATE() AS DATE)), DATEADD(day, 10, CAST(GETDATE() AS DATE)), 'Active', 2, 9);
SET @id = SCOPE_IDENTITY();
INSERT INTO dbo.Mobility_Agreement (agreement_id, exchange_terms, seat_quota) VALUES (@id, 'Fixture terms', 3);

INSERT INTO dbo.Cooperation_Agreement (title, scope, start_date, end_date, status, partner_uni_id, coordinator_id)
VALUES ('$expTitle', 'Expiring duplicate fixture (expired twin)', DATEADD(day, -100, CAST(GETDATE() AS DATE)), DATEADD(day, 10, CAST(GETDATE() AS DATE)), 'Expired', 2, 9);
SET @id = SCOPE_IDENTITY();
INSERT INTO dbo.Mobility_Agreement (agreement_id, exchange_terms, seat_quota) VALUES (@id, 'Fixture terms', 3);

INSERT INTO dbo.Cooperation_Agreement (title, scope, start_date, end_date, status, partner_uni_id, coordinator_id)
VALUES ('$termTitle', 'Terminated fixture', DATEADD(day, -20, CAST(GETDATE() AS DATE)), DATEADD(day, 10, CAST(GETDATE() AS DATE)), 'Terminated', 2, 9);
SET @id = SCOPE_IDENTITY();
INSERT INTO dbo.Mobility_Agreement (agreement_id, exchange_terms, seat_quota) VALUES (@id, 'Fixture terms', 3);

INSERT INTO dbo.Cooperation_Agreement (title, scope, start_date, end_date, status, partner_uni_id, coordinator_id)
VALUES ('$ownTitle', 'Ownership fixture', DATEADD(day, -30, CAST(GETDATE() AS DATE)), DATEADD(day, 365, CAST(GETDATE() AS DATE)), 'Active', 2, 9);
SET @id = SCOPE_IDENTITY();
INSERT INTO dbo.Mobility_Agreement (agreement_id, exchange_terms, seat_quota) VALUES (@id, 'Fixture terms', 3);
"@
Sql-Exec $httpDb $fixtureSql

$expActiveId  = Sql-Scalar $httpDb "SELECT agreement_id FROM dbo.Cooperation_Agreement WHERE title = '$expTitle' AND status = 'Active';"
$expExpiredId = Sql-Scalar $httpDb "SELECT agreement_id FROM dbo.Cooperation_Agreement WHERE title = '$expTitle' AND status = 'Expired';"
$termId       = Sql-Scalar $httpDb "SELECT agreement_id FROM dbo.Cooperation_Agreement WHERE title = '$termTitle';"
$ownId        = Sql-Scalar $httpDb "SELECT agreement_id FROM dbo.Cooperation_Agreement WHERE title = '$ownTitle';"
Check 'FIX-001' 'Controlled agreement fixtures were inserted' (($expActiveId -match '^\d+$') -and ($expExpiredId -match '^\d+$') -and ($termId -match '^\d+$') -and ($ownId -match '^\d+$')) ("ids: $expActiveId / $expExpiredId / $termId / $ownId")

# =============================================================================
# 4. Start disposable app instance
# =============================================================================
Write-Host ''
Write-Host '=== 4. Starting disposable app instance ==='
$script:app = Start-TestApp
Check 'APP-001' 'Disposable app instance started and homepage responds 200' ($null -ne $script:app) 'app process started'

# =============================================================================
# 5. General component - accounts, admin registration, person management
# =============================================================================
Write-Host ''
Write-Host '=== 5. General component ==='

$seedPass = 'DemoGIU26!'
$adminEmail = "genc2.admin.$runTag@giu.example"
$adminPass = 'GenC2Admin!23'
$studentEmail = "genc2.student.$runTag@giu.example"
$studentPass = 'GenC2Student!23'
$studentNo = "G-$runTag"
$giuEmail = "genc2.giu.$runTag@giu.example"
$ppEmail = "genc2.pp.$runTag@giu.example"
$crEmail = "genc2.cr.$runTag@giu.example"
$nonLatinName = "Test $([char]0x5F20)$([char]0x4E09) $runTag"

$adminJar    = New-Jar 'admin'
$studentJar  = New-Jar 'student'
$coordJar    = New-Jar 'coord9'
$coord10Jar  = New-Jar 'coord10'
$partnerJar  = New-Jar 'partner13'
$partner14Jar= New-Jar 'partner14'
$companyJar  = New-Jar 'company17'
$anonJar     = New-Jar 'anonymous'

# ---- a) System admin self-registration -------------------------------------
$r = Http-Request -Path '/Account/RegisterAdmin' -Jar $anonJar
Check-Status 'GEN-A01' 'First-time setup allows GET /Account/RegisterAdmin' $r 200
Check-Contains 'GEN-A02' 'Registration page renders the admin form' $r.Body 'Register System Admin'

$r = Submit-Page '/Account/RegisterAdmin' '/Account/RegisterAdmin' @{ fullName = ''; email = ''; phone = ''; password = '' } $anonJar
Check-Status 'GEN-A03' 'Empty admin registration is rejected with the form' $r 200
Check 'GEN-A04' 'Empty admin registration explains the required fields' (($r.Body -match 'required') -and (($r.Body -match 'Full name') -or ($r.Body -match 'fullName') -or ($r.Body -match 'Email') -or ($r.Body -match 'email'))) 'expected a clear required-field message naming the missing field(s)'

$r = Submit-Page '/Account/RegisterAdmin' '/Account/RegisterAdmin' @{ fullName = 'Bad Email Admin'; email = 'not-an-email'; phone = ''; password = 'ValidPass!23' } $anonJar
Check 'GEN-A05' 'Malformed admin email is rejected with a friendly validation message' (($r.Status -eq 200) -and ($r.Body -like '*Enter a valid email address.*')) ("expected HTTP 200 with an email validation message, actual HTTP {0}: {1}" -f $r.Status, (Shorten $r.Body 200))
Remove-PersonByEmail 'not-an-email'

$r = Submit-Page '/Account/RegisterAdmin' '/Account/RegisterAdmin' @{ fullName = 'Long Password Admin'; email = "genc2.longpw.$runTag@giu.example"; phone = ''; password = ('A' * 101) } $anonJar
Check 'GEN-A06' 'Over-long admin password is rejected instead of being silently truncated' (($r.Status -eq 200) -and ($r.Body -like '*Password must be 100 characters or fewer.*')) ("expected HTTP 200 with a password length message, actual HTTP {0}: {1}" -f $r.Status, (Shorten $r.Body 200))
Remove-PersonByEmail "genc2.longpw.$runTag@giu.example"

$r = Submit-Page '/Account/RegisterAdmin' '/Account/RegisterAdmin' @{ fullName = 'GenC2 Administrator'; email = $adminEmail; phone = '+20 100 000 0300'; password = $adminPass } $anonJar
Check-Status 'GEN-A07' 'Valid first admin registration redirects to login' $r 302
Check-Location 'GEN-A08' 'Admin registration redirects to /Account/Login' $r '/Account/Login'
$adminId = Sql-Scalar $httpDb "SELECT person_id FROM dbo.Person WHERE email = '$adminEmail';"
Check 'GEN-A09' 'Registered admin person row exists' ($adminId -match '^\d+$') ("person_id: {0}" -f $adminId)
Check-Equal 'GEN-A10' 'Registered admin has a System_Admin role row' '1' (Sql-Scalar $httpDb "SELECT COUNT(*) FROM dbo.System_Admin WHERE person_id = $adminId;")
Check-Equal 'GEN-A11' 'Registered admin password is a salted SHA-256 hash (length 97)' '97' (Sql-Scalar $httpDb "SELECT LEN([password]) FROM dbo.Person WHERE person_id = $adminId;")

$r = Login-As $adminEmail $adminPass $adminJar
Check-LoginOk 'GEN-A12' 'Registered admin can log in' $r
$r = Http-Request -Path '/' -Jar $adminJar
Check-Contains 'GEN-A13' 'Home page shows the signed-in admin role' $r.Body '(Admin)'

$r = Submit-Page '/Account/RegisterAdmin' '/Account/RegisterAdmin' @{ fullName = 'Duplicate Admin'; email = $adminEmail; phone = ''; password = 'OtherPass!23' } $adminJar
Check-Status 'GEN-A14' 'Duplicate admin email is rejected with the form' $r 200
Check-Contains 'GEN-A15' 'Duplicate admin email shows a clear message' $r.Body 'An account with this email already exists.'

$r = Http-Request -Path '/Account/RegisterAdmin' -Jar $anonJar
Check 'GEN-A16' 'After the first admin exists, anonymous registration is redirected to login' (($r.Status -eq 302) -and ($r.Location -like '/Account/Login*')) ("HTTP {0} Location '{1}'" -f $r.Status, $r.Location)

# ---- b) Admin adds students, GIU academics, partner professors, company reps -
function Invoke-AddStudent {
    param([hashtable]$Fields)
    return Submit-Page '/Admin/AddStudent' '/Admin/AddStudent' $Fields $adminJar
}

$r = Http-Request -Path '/Admin/AddStudent' -Jar $adminJar
Check-Status 'GEN-B01' 'Admin can open the Add Student form' $r 200
Check-Contains 'GEN-B02' 'Add Student form renders the CV field' $r.Body 'CV link or file path'
$r = Http-Request -Path '/Admin/AddGiuAcademic' -Jar $adminJar
Check-Status 'GEN-B03' 'Admin can open the Add GIU Academic form' $r 200
$r = Http-Request -Path '/Admin/AddPartnerProfessor' -Jar $adminJar
Check-Status 'GEN-B04' 'Admin can open the Add Partner Professor form' $r 200
$r = Http-Request -Path '/Admin/AddCompanyRep' -Jar $adminJar
Check-Status 'GEN-B05' 'Admin can open the Add Company Representative form' $r 200

$r = Invoke-AddStudent @{ FullName = ''; Email = ''; Phone = ''; StudentNo = ''; CurrentSemester = ''; Gpa = ''; LanguageLevel = ''; ProgramId = ''; Cv = ''; Password = '' }
Check-Status 'GEN-B06' 'Empty Add Student submission is rejected' $r 200
Check-Contains 'GEN-B07' 'Missing student name is reported' $r.Body 'Full name is required.'
Check-Contains 'GEN-B08' 'Missing student email is reported' $r.Body 'Email is required.'
Check-Contains 'GEN-B09' 'Missing student password is reported' $r.Body 'Password is required.'

$r = Invoke-AddStudent @{ FullName = 'Bad Student'; Email = 'not-an-email'; Phone = ''; StudentNo = "B-$runTag"; CurrentSemester = '3'; Gpa = '3.00'; LanguageLevel = 'B1'; ProgramId = '1'; Cv = ''; Password = 'Student!23' }
Check-Contains 'GEN-B10' 'Invalid student email is rejected' $r.Body 'Enter a valid email address.'

$r = Invoke-AddStudent @{ FullName = 'Bad Program Student'; Email = "genc2.badprog.$runTag@giu.example"; Phone = ''; StudentNo = "BP-$runTag"; CurrentSemester = '3'; Gpa = '3.00'; LanguageLevel = 'B1'; ProgramId = '9999'; Cv = ''; Password = 'Student!23' }
Check-Contains 'GEN-B11' 'Nonexistent student program is rejected' $r.Body 'The selected program does not exist. Choose a program from the list.'

$r = Invoke-AddStudent @{ FullName = 'GenC2 Student'; Email = $studentEmail; Phone = '+20 100 000 0301'; StudentNo = $studentNo; CurrentSemester = '4'; Gpa = '3.10'; LanguageLevel = 'B2'; ProgramId = '1'; Cv = 'cv/genc2.pdf'; Password = $studentPass }
Check-Status 'GEN-B12' 'Valid Add Student redirects to the admin dashboard' $r 302
Check-Location 'GEN-B13' 'Add Student redirects to /Admin' $r '/Admin'
$newStudentId = Sql-Scalar $httpDb "SELECT person_id FROM dbo.Person WHERE email = '$studentEmail';"
Check 'GEN-B14' 'New student person row exists' ($newStudentId -match '^\d+$') ("person_id: {0}" -f $newStudentId)
Check-Equal 'GEN-B15' 'New student stores all profile fields and Active status' "4|3.10|B2|cv/genc2.pdf|1|Active" (Sql-Scalar $httpDb "SELECT CONCAT(s.current_semester,'|',s.gpa,'|',s.language_level,'|',ISNULL(s.cv,'<NULL>'),'|',s.program_id,'|',p.account_status) FROM dbo.Student s INNER JOIN dbo.Person p ON p.person_id = s.person_id WHERE s.person_id = $newStudentId;")
Check-Equal 'GEN-B16' 'New student password is stored as a salted SHA-256 hash (length 97)' '97' (Sql-Scalar $httpDb "SELECT LEN([password]) FROM dbo.Person WHERE person_id = $newStudentId;")

$r = Submit-Page '/Admin/AddGiuAcademic' '/Admin/AddGiuAcademic' @{ fullName = 'GenC2 GIU Academic'; email = $giuEmail; phone = '+20 100 000 0302'; academicRank = 'Lecturer'; deptId = '2'; password = 'GiuPass!23' } $adminJar
Check-Status 'GEN-B17' 'Valid GIU academic creation redirects to /Admin' $r 302
$giuId = Sql-Scalar $httpDb "SELECT person_id FROM dbo.Person WHERE email = '$giuEmail';"
Check-Equal 'GEN-B18' 'GIU academic role row stores rank and department' 'Lecturer|2' (Sql-Scalar $httpDb "SELECT CONCAT(academic_rank,'|',dept_id) FROM dbo.GIU_Academic WHERE person_id = $giuId;")
Check-Equal 'GEN-B19' 'GIU academic password is hashed (length 97)' '97' (Sql-Scalar $httpDb "SELECT LEN([password]) FROM dbo.Person WHERE person_id = $giuId;")

$r = Submit-Page '/Admin/AddGiuAcademic' '/Admin/AddGiuAcademic' @{ fullName = 'Bad Dept Academic'; email = "genc2.baddept.$runTag@giu.example"; phone = ''; academicRank = 'Lecturer'; deptId = '9999'; password = 'GiuPass!23' } $adminJar
Check-Contains 'GEN-B20' 'Nonexistent GIU department is rejected' $r.Body 'The selected department does not exist.'

$r = Submit-Page '/Admin/AddPartnerProfessor' '/Admin/AddPartnerProfessor' @{ fullName = 'GenC2 Partner Professor'; email = $ppEmail; phone = '+49 30 000 0303'; title = 'Professor'; pdeptId = '1'; password = 'PartnerPass!23' } $adminJar
Check-Status 'GEN-B21' 'Valid partner professor creation redirects to /Admin' $r 302
$ppId = Sql-Scalar $httpDb "SELECT person_id FROM dbo.Person WHERE email = '$ppEmail';"
Check-Equal 'GEN-B22' 'Partner professor role row stores title and department' 'Professor|1' (Sql-Scalar $httpDb "SELECT CONCAT(title,'|',pdept_id) FROM dbo.Partner_Professor WHERE person_id = $ppId;")

$r = Submit-Page '/Admin/AddCompanyRep' '/Admin/AddCompanyRep' @{ fullName = 'GenC2 Company Rep'; email = $crEmail; phone = '+49 89 000 0304'; companyName = 'GenC2 Industries GmbH'; sector = 'Software'; position = 'Engineer'; location = 'Berlin'; password = 'CompanyPass!23' } $adminJar
Check-Status 'GEN-B23' 'Valid company representative creation redirects to /Admin' $r 302
$crId = Sql-Scalar $httpDb "SELECT person_id FROM dbo.Person WHERE email = '$crEmail';"
Check-Equal 'GEN-B24' 'Company representative role row stores company details' 'GenC2 Industries GmbH|Software|Engineer|Berlin' (Sql-Scalar $httpDb "SELECT CONCAT(company_name,'|',sector,'|',position,'|',location) FROM dbo.Company_Rep WHERE person_id = $crId;")

$badGiuEmail = "genc2.nonlatin.$runTag@giu.example"
$r = Submit-Page '/Admin/AddGiuAcademic' '/Admin/AddGiuAcademic' @{ fullName = $nonLatinName; email = $badGiuEmail; phone = ''; academicRank = 'Lecturer'; deptId = '1'; password = 'GiuPass!23' } $adminJar
Check 'GEN-B25' 'Non-Latin person name is rejected instead of being stored as question marks' (($r.Status -eq 200) -and ($r.Body -like '*contains characters that this system cannot store*')) ("expected HTTP 200 with a storage validation message, actual HTTP {0}: {1}" -f $r.Status, (Shorten $r.Body 200))
Remove-PersonByEmail $badGiuEmail

$r = Login-As $studentEmail $studentPass $studentJar
Check-LoginOk 'GEN-B26' 'Newly created student can log in' $r
$r = Http-Request -Path '/Admin' -Jar $studentJar
Check-Status 'GEN-B27' 'Student cannot open the admin dashboard' $r 403
$r = Http-Request -Path '/Admin' -Jar $anonJar
Check 'GEN-B28' 'Anonymous admin access redirects to login' (($r.Status -eq 302) -and ($r.Location -like '/Account/Login*')) ("HTTP {0} Location '{1}'" -f $r.Status, $r.Location)

# ---- c) Login / logout for every role --------------------------------------
$roles = @(
    @{ Id = 'GEN-C01'; Name = 'Seeded student logs in'; Email = 'ahmed.hassan@student.giu.example'; Expect = 'Ahmed Hassan'; Jar = (New-Jar 'seed-student') },
    @{ Id = 'GEN-C02'; Name = 'Seeded coordinator logs in'; Email = 'hoda.mansour@giu.example'; Expect = 'Dr. Hoda Mansour'; Jar = $coordJar },
    @{ Id = 'GEN-C03'; Name = 'Seeded partner professor logs in'; Email = 'klaus.weber@tu-berlin.example'; Expect = 'Prof. Klaus Weber'; Jar = $partnerJar },
    @{ Id = 'GEN-C04'; Name = 'Seeded company representative logs in'; Email = 'hana.youssef@technova.example'; Expect = 'Hana Youssef'; Jar = $companyJar }
)
foreach ($entry in $roles) {
    $lr = Login-As $entry.Email $seedPass $entry.Jar
    Check-LoginOk $entry.Id $entry.Name $lr
    $homePage = Http-Request -Path '/' -Jar $entry.Jar
    Check-Contains ($entry.Id + 'R') ($entry.Name + ' and the home page shows the signed-in identity') $homePage.Body $entry.Expect
}

$studentJar = New-Jar 'student1'
$r = Login-As 'ahmed.hassan@student.giu.example' $seedPass $studentJar
Check-LoginOk 'GEN-C05' 'Seeded student session is ready for later checks' $r

$r = Login-As 'ahmed.hassan@student.giu.example' 'wrong-password' (New-Jar 'badpass')
Check-Status 'GEN-C06' 'Wrong password is rejected with the login form' $r 200
Check-Contains 'GEN-C07' 'Wrong password shows the invalid credentials message' $r.Body 'Invalid email or password.'

$r = Login-As 'karim.samir@student.giu.example' $seedPass (New-Jar 'suspended')
Check-Status 'GEN-C08' 'Suspended account login is rejected' $r 200
Check-Contains 'GEN-C09' 'Suspended account login explains the account state' $r.Body 'Account is not active. Please contact an administrator.'

$r = Submit-Page '/' '/Account/Logout' @{} $companyJar
Check 'GEN-C10' 'Logout redirects to the home page' (($r.Status -eq 302) -and ($r.Location -eq '/')) ("HTTP {0} Location '{1}'" -f $r.Status, $r.Location)
$r = Http-Request -Path '/Account/Profile' -Jar $companyJar
Check 'GEN-C11' 'After logout the account area requires login again' (($r.Status -eq 302) -and ($r.Location -like '/Account/Login*')) ("HTTP {0} Location '{1}'" -f $r.Status, $r.Location)

# ---- d) Admin views complete person information ----------------------------
$r = Http-Request -Path '/Admin/ViewPerson?personId=1' -Jar $adminJar
Check-Status 'GEN-D01' 'Admin can view an existing person' $r 200
Check-Contains 'GEN-D02' 'Person view shows the person name and email' $r.Body 'Ahmed Hassan'
Check-Contains 'GEN-D03' 'Student view resolves the Student role' $r.Body 'Student'
Check-Contains 'GEN-D04' 'Student view shows student-specific details' $r.Body '25-1001'
Check-Contains 'GEN-D05' 'Student view shows the program name' $r.Body 'BSc Computer Science'

$r = Http-Request -Path '/Admin/ViewPerson?personId=9' -Jar $adminJar
Check-Contains 'GEN-D06' 'GIU academic view shows the academic rank' $r.Body 'Academic rank'
Check-Contains 'GEN-D07' 'GIU academic view shows the department' $r.Body 'Department'

$r = Http-Request -Path '/Admin/ViewPerson?personId=13' -Jar $adminJar
Check-Contains 'GEN-D08' 'Partner professor view shows the Partner Professor role' $r.Body 'Partner Professor'
Check-Contains 'GEN-D09' 'Partner professor view shows the partner department' $r.Body 'Partner department'

$r = Http-Request -Path '/Admin/ViewPerson?personId=17' -Jar $adminJar
Check-Contains 'GEN-D10' 'Company representative view shows the Company Representative role' $r.Body 'Company Representative'
Check-Contains 'GEN-D11' 'Company representative view shows company details' $r.Body 'TechNova Solutions'

$r = Http-Request -Path '/Admin/ViewPerson?personId=99999' -Jar $adminJar
Check-Status 'GEN-D12' 'Viewing a missing person renders the page' $r 200
Check-Contains 'GEN-D13' 'Missing person shows a clear message' $r.Body 'Person not found.'

$r = Http-Request -Path '/Admin/ViewPerson?q=Ahmed' -Jar $adminJar
Check-Contains 'GEN-D14' 'Person search by name lists the matching person' $r.Body 'Ahmed Hassan'

# ---- e) Activate / deactivate / suspend ------------------------------------
$r = Submit-Page '/Admin/ViewPerson?personId=1' '/Admin/UpdateAccountStatus' @{ personId = '1'; accountStatus = 'Suspended' } $adminJar
Check-Status 'GEN-E01' 'Suspending a person redirects back to the person page' $r 302
Check-Equal 'GEN-E02' 'Suspending a person updates the database' 'Suspended' (Sql-Scalar $httpDb "SELECT account_status FROM dbo.Person WHERE person_id = 1;")
$r = Http-Request -Path '/StudentProfile' -Jar $studentJar
Check 'GEN-E03' 'An existing session is invalidated when the account is suspended' (($r.Status -eq 302) -and ($r.Location -like '/Account/Login*')) ("HTTP {0} Location '{1}'" -f $r.Status, $r.Location)
$r = Login-As 'ahmed.hassan@student.giu.example' $seedPass $studentJar
Check-Contains 'GEN-E04' 'Suspended student cannot log back in' $r.Body 'Account is not active. Please contact an administrator.'

$r = Submit-Page '/Admin/ViewPerson?personId=1' '/Admin/UpdateAccountStatus' @{ personId = '1'; accountStatus = 'Active' } $adminJar
Check-Equal 'GEN-E05' 'Reactivating a person updates the database' 'Active' (Sql-Scalar $httpDb "SELECT account_status FROM dbo.Person WHERE person_id = 1;")
$r = Login-As 'ahmed.hassan@student.giu.example' $seedPass $studentJar
Check-LoginOk 'GEN-E06' 'Reactivated student can log in again' $r

$r = Submit-Page '/Admin/ViewPerson?personId=1' '/Admin/UpdateAccountStatus' @{ personId = '1'; accountStatus = 'Deleted' } $adminJar
Check-Status 'GEN-E07' 'Invalid account status redirects back to the person page' $r 302
$r = Http-Request -Path '/Admin/ViewPerson?personId=1' -Jar $adminJar
Check-Contains 'GEN-E08' 'Invalid account status shows a clear message' $r.Body 'Status must be Active, Inactive, or Suspended.'

$r = Submit-Page "/Admin/ViewPerson?personId=$adminId" '/Admin/UpdateAccountStatus' @{ personId = $adminId; accountStatus = 'Suspended' } $adminJar
Check-Status 'GEN-E09' 'Admin self-suspension attempt redirects back' $r 302
$r = Http-Request -Path "/Admin/ViewPerson?personId=$adminId" -Jar $adminJar
Check-Contains 'GEN-E10' 'Admin cannot suspend or deactivate their own account' $r.Body 'You cannot suspend or deactivate your own admin account.'
Check-Equal 'GEN-E11' 'Self-suspension leaves the admin account active' 'Active' (Sql-Scalar $httpDb "SELECT account_status FROM dbo.Person WHERE person_id = $adminId;")

$r = Submit-Page '/Admin/ViewPerson?personId=99999' '/Admin/UpdateAccountStatus' @{ personId = '99999'; accountStatus = 'Active' } $adminJar
Check-Status 'GEN-E12' 'Updating a missing person redirects back' $r 302
$r = Http-Request -Path '/Admin/ViewPerson?personId=99999' -Jar $adminJar
Check-Contains 'GEN-E13' 'Missing person update reports Person not found' $r.Body 'Person not found.'

# ---- bonus) Profile picture: URL and upload --------------------------------
$r = Http-Request -Path '/Account/Profile' -Jar $studentJar
Check-Status 'GEN-P01' 'Student can open the account profile' $r 200
Check-Contains 'GEN-P02' 'Profile page offers a profile picture upload' $r.Body 'Upload a profile picture'

$avatarUrl = 'https://example.com/genc2-avatar.png'
$r = Submit-Page '/Account/Profile' '/Account/Profile' @{ profilePictureUrl = $avatarUrl } $studentJar
Check-Status 'GEN-P03' 'Valid profile picture URL submission redirects back' $r 302
Check-Equal 'GEN-P04' 'Profile picture URL is saved in the database' $avatarUrl (Sql-Scalar $httpDb "SELECT profile_picture FROM dbo.Person WHERE person_id = 1;")
$r = Http-Request -Path '/Account/Profile' -Jar $studentJar
Check-Contains 'GEN-P05' 'Profile page renders the saved picture' $r.Body $avatarUrl

$r = Submit-Page '/Account/Profile' '/Account/Profile' @{ profilePictureUrl = 'javascript:alert(1)' } $studentJar
Check-Status 'GEN-P06' 'Invalid profile picture URL is rejected' $r 302
$r = Http-Request -Path '/Account/Profile' -Jar $studentJar
Check 'GEN-P07' 'Invalid picture URL shows a clear message' (($r.Body -like '*Choose an image or enter a valid image URL.*') -or ($r.Body -like '*Choose an image or enter a valid https:// image URL.*')) 'expected a clear invalid-image-URL message'
Check-Equal 'GEN-P08' 'Invalid picture URL does not overwrite the stored picture' $avatarUrl (Sql-Scalar $httpDb "SELECT profile_picture FROM dbo.Person WHERE person_id = 1;")

$r = Submit-Page '/Account/Profile' '/Account/Profile' @{ profilePictureUrl = '' } $studentJar
Check-Status 'GEN-P09' 'Empty profile picture submission redirects back' $r 302
$r = Http-Request -Path '/Account/Profile' -Jar $studentJar
Check-Contains 'GEN-P10' 'Empty profile picture shows the validation message' $r.Body 'Please provide a profile picture URL/path.'

$uploadedAvatarPath = ''
$pngPath = Join-Path $tmp 'valid-avatar.png'
New-PngFile $pngPath 64
$r = Submit-Multipart '/Account/Profile' '/Account/Profile' @{} $studentJar 'pictureFile' $pngPath
Check-Status 'GEN-P11' 'PNG profile picture upload redirects back' $r 302
$storedAvatar = Sql-Scalar $httpDb "SELECT ISNULL(profile_picture,'') FROM dbo.Person WHERE person_id = 1;"
Check 'GEN-P12' 'Uploaded PNG is stored under /Account/Avatar with a random file name' ($storedAvatar -match '^/Account/Avatar/[a-f0-9]{32}\.png$') ("stored: {0}" -f $storedAvatar)
if ($storedAvatar -match '^/Account/Avatar/([a-f0-9]{32}\.png)$') {
    $uploadedAvatarPath = Join-Path (Join-Path $webDir 'App_Data\avatars') $matches[1]
}
Check 'GEN-P13' 'Uploaded PNG file exists in App_Data/avatars' ($uploadedAvatarPath -ne '' -and (Test-Path $uploadedAvatarPath)) ("path: {0}" -f $uploadedAvatarPath)
$r = Http-Request -Path '/Account/Profile' -Jar $studentJar
Check-Contains 'GEN-P14' 'Profile page shows the uploaded avatar' $r.Body $storedAvatar
$r = Http-Request -Path $storedAvatar -Jar $studentJar
Check-Status 'GEN-P15' 'Avatar endpoint serves the uploaded image to the owner' $r 200
$r = Http-Request -Path $storedAvatar -Jar $anonJar
Check-Status 'GEN-P16' 'Avatar endpoint requires authentication' $r 401

$textPath = Join-Path $tmp 'not-an-image.txt'
Set-Content -Path $textPath -Value 'this is not an image file' -Encoding ASCII
$r = Submit-Multipart '/Account/Profile' '/Account/Profile' @{} $studentJar 'pictureFile' $textPath
Check-Status 'GEN-P17' 'Non-image upload redirects back' $r 302
$r = Http-Request -Path '/Account/Profile' -Jar $studentJar
Check-Contains 'GEN-P18' 'Non-image upload is rejected with a clear message' $r.Body 'Unsupported file. Choose a PNG or JPEG image.'

$bigPath = Join-Path $tmp 'too-large.png'
New-PngFile $bigPath (2 * 1024 * 1024 + 10)
$r = Submit-Multipart '/Account/Profile' '/Account/Profile' @{} $studentJar 'pictureFile' $bigPath
Check-Status 'GEN-P19' 'Oversized image upload redirects back' $r 302
$r = Http-Request -Path '/Account/Profile' -Jar $studentJar
Check-Contains 'GEN-P20' 'Oversized image upload is rejected with a clear message' $r.Body 'Choose a PNG or JPEG image up to 2 MB.'

# =============================================================================
# 6. Component 2 - cooperation agreements
# =============================================================================
Write-Host ''
Write-Host '=== 6. Component 2: cooperation agreements ==='

$r = Login-As 'tarek.zaki@giu.example' $seedPass $coord10Jar
Check-LoginOk 'AG-000' 'Second coordinator logs in for ownership checks' $r

$r = Http-Request -Path '/Agreements' -Jar $anonJar
Check 'AG-01' 'Anonymous agreement access redirects to login' (($r.Status -eq 302) -and ($r.Location -like '/Account/Login*')) ("HTTP {0} Location '{1}'" -f $r.Status, $r.Location)
$r = Http-Request -Path '/Agreements' -Jar $studentJar
Check-Status 'AG-02' 'Student cannot open the agreements area' $r 403
$r = Http-Request -Path '/Agreements' -Jar $coordJar
Check-Status 'AG-03' 'Coordinator can open the agreements index' $r 200
Check-Contains 'AG-04' 'Agreements index lists seeded agreements' $r.Body 'GIU - TU Berlin Student Exchange'

$r = Http-Request -Path '/Agreements/Create' -Jar $coordJar
Check-Status 'AG-05' 'Coordinator can open the create-agreement form' $r 200
Check-Contains 'AG-06' 'Create form offers partner universities' $r.Body 'TU Berlin'

$r = Submit-Page '/Agreements/Create' '/Agreements/Create' @{ Title = "C2 Bad Dates $runTag"; Scope = 'Scope'; StartDate = $today.AddDays(10).ToString('yyyy-MM-dd'); EndDate = $today.AddDays(5).ToString('yyyy-MM-dd'); PartnerUniId = '2'; SeatQuota = '5' } $coordJar
Check-Status 'AG-07' 'Agreement with end date before start date is rejected' $r 200
Check-Contains 'AG-08' 'Invalid agreement dates show a clear message' $r.Body 'End date cannot be earlier than start date.'

$r = Submit-Page '/Agreements/Create' '/Agreements/Create' @{ Title = "C2 Zero Seats $runTag"; Scope = 'Scope'; StartDate = $todayStr; EndDate = $today.AddDays(200).ToString('yyyy-MM-dd'); PartnerUniId = '2'; SeatQuota = '0' } $coordJar
Check-Status 'AG-09' 'Agreement with zero seat quota is rejected' $r 200
Check 'AG-10' 'Zero seat quota shows a clear validation message' (($r.Body -like '*Seat quota must be greater than 0.*') -or ($r.Body -like '*Seat quota must be between 1 and 500.*')) 'expected a clear seat-quota validation message'

$r = Submit-Page '/Agreements/Create' '/Agreements/Create' @{ Title = "C2 Bad Uni $runTag"; Scope = 'Scope'; StartDate = $todayStr; EndDate = $today.AddDays(200).ToString('yyyy-MM-dd'); PartnerUniId = '9999'; SeatQuota = '5' } $coordJar
Check-Status 'AG-11' 'Agreement with a nonexistent partner university is rejected' $r 200
Check-Contains 'AG-12' 'Nonexistent partner university shows a clear message' $r.Body 'Selected partner university does not exist.'

$r = Submit-Page '/Agreements/Create' '/Agreements/Create' @{ Title = $nonLatinName; Scope = 'Non-Latin scope'; StartDate = $todayStr; EndDate = $today.AddDays(200).ToString('yyyy-MM-dd'); PartnerUniId = '2'; SeatQuota = '5' } $coordJar
Check 'AG-13' 'Non-Latin agreement title is rejected instead of being stored as question marks' (($r.Status -eq 200) -and ($r.Body -like '*contains characters that this system cannot store*')) ("expected HTTP 200 with a storage validation message, actual HTTP {0}: {1}" -f $r.Status, (Shorten $r.Body 200))

$newAgreementTitle = "C2 Mobility Created $runTag"
$r = Submit-Page '/Agreements/Create' '/Agreements/Create' @{ Title = $newAgreementTitle; Scope = 'Semester exchange for acceptance tests'; StartDate = $todayStr; EndDate = $today.AddDays(400).ToString('yyyy-MM-dd'); PartnerUniId = '2'; ExchangeTerms = 'One semester'; DoubleDegreeTerms = 'Two years'; SeatQuota = '7'; TuitionArrangement = 'GIU tuition only' } $coordJar
Check-Status 'AG-14' 'Valid mobility agreement creation redirects to the index' $r 302
Check-Location 'AG-15' 'Agreement creation redirects to /Agreements' $r '/Agreements'
$newAgreementId = Sql-Scalar $httpDb "SELECT agreement_id FROM dbo.Cooperation_Agreement WHERE title = '$newAgreementTitle';"
Check 'AG-16' 'New agreement row exists with Active status and the logged-in coordinator' ($newAgreementId -match '^\d+$') ("agreement_id: {0}" -f $newAgreementId)
Check-Equal 'AG-17' 'New agreement stores partner university, coordinator, title, scope and dates' "2|9|$newAgreementTitle|Semester exchange for acceptance tests|$todayStr|$($today.AddDays(400).ToString('yyyy-MM-dd'))|Active" (Sql-Scalar $httpDb "SELECT CONCAT(partner_uni_id,'|',coordinator_id,'|',title,'|',scope,'|',CONVERT(varchar(10),start_date,120),'|',CONVERT(varchar(10),end_date,120),'|',status) FROM dbo.Cooperation_Agreement WHERE agreement_id = $newAgreementId;")
Check-Equal 'AG-18' 'New agreement stores mobility-specific terms and seat quota' 'One semester|Two years|7|GIU tuition only' (Sql-Scalar $httpDb "SELECT CONCAT(exchange_terms,'|',double_degree_terms,'|',seat_quota,'|',tuition_arrangement) FROM dbo.Mobility_Agreement WHERE agreement_id = $newAgreementId;")

$r = Http-Request -Path '/Agreements/UpdateStatus/1' -Jar $coordJar
Check-Status 'AG-19' 'Coordinator can open the agreement status form' $r 200
Check-Contains 'AG-20' 'Status form shows the agreement title and current status' $r.Body 'GIU - TU Berlin Student Exchange'

$r = Submit-Page '/Account/Profile' '/Agreements/UpdateStatus' @{ AgreementId = '1'; Title = 'GIU - TU Berlin Student Exchange'; CurrentStatus = 'Active'; NewStatus = 'Suspended' } $coordJar
Check-Status 'AG-21' 'Valid agreement status update redirects to the index' $r 302
Check-Equal 'AG-22' 'Agreement status update is persisted' 'Suspended' (Sql-Scalar $httpDb "SELECT status FROM dbo.Cooperation_Agreement WHERE agreement_id = 1;")

$r = Submit-Page '/Account/Profile' '/Agreements/UpdateStatus' @{ AgreementId = '1'; Title = 'GIU - TU Berlin Student Exchange'; CurrentStatus = 'Suspended'; NewStatus = 'Active' } $coordJar
Check-Equal 'AG-23' 'Agreement status can be restored to Active' 'Active' (Sql-Scalar $httpDb "SELECT status FROM dbo.Cooperation_Agreement WHERE agreement_id = 1;")

$r = Submit-Page '/Account/Profile' '/Agreements/UpdateStatus' @{ AgreementId = '1'; Title = 'GIU - TU Berlin Student Exchange'; CurrentStatus = 'Active'; NewStatus = 'Bogus' } $coordJar
Check-Status 'AG-24' 'Invalid agreement status is rejected with the form' $r 200
Check-Contains 'AG-25' 'Invalid agreement status shows a clear message' $r.Body 'Invalid status selected. Choose Active, Expired, Terminated, or Suspended.'
Check-Equal 'AG-26' 'Invalid agreement status does not change the database' 'Active' (Sql-Scalar $httpDb "SELECT status FROM dbo.Cooperation_Agreement WHERE agreement_id = 1;")

$r = Submit-Page '/Account/Profile' '/Agreements/UpdateStatus' @{ AgreementId = '999999'; Title = 'Missing'; CurrentStatus = 'Active'; NewStatus = 'Active' } $coordJar
Check-Status 'AG-27' 'Updating a nonexistent agreement is rejected' $r 404

$r = Submit-Page '/Account/Profile' '/Agreements/UpdateStatus' @{ AgreementId = $ownId; Title = $ownTitle; CurrentStatus = 'Active'; NewStatus = 'Suspended' } $coord10Jar
Check-Status 'AG-29' 'A coordinator cannot update an agreement owned by another coordinator' $r 403
Sql-Exec $httpDb "UPDATE dbo.Cooperation_Agreement SET status = 'Active' WHERE agreement_id = $ownId;"

$r = Http-Request -Path '/Agreements/Expiring?daysAhead=30' -Jar $coordJar
Check-Status 'AG-30' 'Coordinator can view agreements expiring within 30 days' $r 200
Check-Contains 'AG-31' 'Expiring page reflects the requested window' $r.Body 'Agreements Expiring Within 30 Days'
Check-Equal 'AG-32' 'Expiring list uses the active agreement IDs, not titles (no duplicate-title leak)' '1' (Count-Text $r.Body $expTitle)
Check 'AG-33' 'Terminated agreements are excluded from the expiring list' (($r.Status -eq 200) -and ($r.Body.IndexOf($termTitle, [System.StringComparison]::OrdinalIgnoreCase) -lt 0)) (("expected HTTP 200 without '{0}', actual HTTP {1}" -f $termTitle, $r.Status))

$r = Http-Request -Path '/Agreements/Expiring?daysAhead=-5' -Jar $coordJar
Check-Status 'AG-34' 'Negative expiring window renders the page' $r 200
Check-Contains 'AG-35' 'Negative expiring window shows a clear message' $r.Body 'Days ahead cannot be negative.'

$r = Http-Request -Path '/Agreements/PartnerHistory' -Jar $coordJar
Check-Status 'AG-36' 'Partner history page renders without a selection' $r 200
Check-Contains 'AG-37' 'Partner history offers the university selector' $r.Body 'Select Partner University'

$r = Http-Request -Path '/Agreements/PartnerHistory?partnerUniId=2' -Jar $coordJar
Check-Status 'AG-38' 'Partner history renders for a selected university' $r 200
Check-Contains 'AG-39' 'Partner history lists agreements for TU Berlin' $r.Body 'GIU - TU Berlin Student Exchange'
Check-Contains 'AG-40' 'Partner history lists the expired general MoU for TU Berlin' $r.Body 'GIU - TU Berlin General MoU'
Check-Contains 'AG-41' 'Partner history lists opportunities carried out under the agreements' $r.Body 'Fall 2026 Exchange at TU Berlin'
Check-Contains 'AG-42' 'Partner history lists professor visits carried out with the partner' $r.Body 'Guest lectures on machine learning'
Check-Contains 'AG-43' 'Partner history includes all visit records for the university' $r.Body 'Curriculum alignment visit'
Check-NotContains 'AG-44' 'Partner history is scoped to the selected university' $r.Body 'AI for Medical Imaging'

$r = Http-Request -Path '/Agreements/PartnerHistory?partnerUniId=9999' -Jar $coordJar
Check-Status 'AG-45' 'Partner history with a nonexistent university renders the page' $r 200
Check-Contains 'AG-46' 'Nonexistent partner university shows a clear message' $r.Body 'Selected partner university was not found.'

# =============================================================================
# 7. Component 2 - professor visits
# =============================================================================
Write-Host ''
Write-Host '=== 7. Component 2: professor visits ==='

$r = Http-Request -Path '/ProfessorVisits' -Jar $anonJar
Check 'VI-01' 'Anonymous professor-visit access redirects to login' (($r.Status -eq 302) -and ($r.Location -like '/Account/Login*')) ("HTTP {0} Location '{1}'" -f $r.Status, $r.Location)
$r = Http-Request -Path '/ProfessorVisits' -Jar $studentJar
Check-Status 'VI-02' 'Student cannot open the professor-visits area' $r 403
$r = Http-Request -Path '/ProfessorVisits' -Jar $coordJar
Check-Status 'VI-03' 'Coordinator can open the coordinated visits index' $r 200
Check-Contains 'VI-04' 'Coordinator index lists their coordinated visits' $r.Body 'Klaus Weber'

$r = Http-Request -Path '/ProfessorVisits/Details/3' -Jar $coordJar
Check-Status 'VI-05' 'A coordinator cannot open another coordinator''s visit details' $r 403
$r = Http-Request -Path '/ProfessorVisits/Details/1' -Jar $coordJar
Check-Status 'VI-06' 'Coordinator can open their own visit details' $r 200
Check-Contains 'VI-07' 'Visit details show the seeded agenda items' $r.Body 'Introduction to Deep Learning'
Check-Contains 'VI-08' 'Visit details show all seeded agenda items' $r.Body 'Joint Research Workshop'

$r = Http-Request -Path '/ProfessorVisits/Details/2' -Jar $coordJar
Check 'VI-09' 'The status control represents the visit''s actual status vocabulary (Planned)' ($r.Body.IndexOf('value="Planned"', [System.StringComparison]::OrdinalIgnoreCase) -ge 0) 'expected the status dropdown to contain/pre-select value="Planned"; the view only offers Pending/Scheduled/Completed/Cancelled'

$r = Http-Request -Path '/ProfessorVisits/Schedule' -Jar $coordJar
Check-Status 'VI-10' 'Coordinator can open the schedule-visit form' $r 200
Check-Contains 'VI-11' 'Schedule form lists active agreements' $r.Body 'GIU - TU Berlin Student Exchange'

$r = Submit-Page '/ProfessorVisits/Schedule' '/ProfessorVisits/Schedule' @{ AgreementId = '1'; PartnerProfId = '13'; HostFacultyId = '1'; StartDate = $today.AddDays(10).ToString('yyyy-MM-dd'); EndDate = $today.AddDays(8).ToString('yyyy-MM-dd'); Purpose = 'Bad dates' } $coordJar
Check-Status 'VI-12' 'Visit with end date before start date is rejected' $r 200
Check-Contains 'VI-13' 'Invalid visit dates show a clear message' $r.Body 'End date cannot be earlier than start date.'

$r = Submit-Page '/ProfessorVisits/Schedule' '/ProfessorVisits/Schedule' @{ AgreementId = '1'; PartnerProfId = '13'; HostFacultyId = '1'; StartDate = $today.AddDays(-2).ToString('yyyy-MM-dd'); EndDate = $today.AddDays(1).ToString('yyyy-MM-dd'); Purpose = 'Past dates' } $coordJar
Check-Contains 'VI-14' 'Visit with a past start date is rejected' $r.Body 'Start date cannot be in the past.'

$r = Submit-Page '/ProfessorVisits/Schedule' '/ProfessorVisits/Schedule' @{ AgreementId = '6'; PartnerProfId = '13'; HostFacultyId = '1'; StartDate = $today.AddDays(10).ToString('yyyy-MM-dd'); EndDate = $today.AddDays(11).ToString('yyyy-MM-dd'); Purpose = 'Expired agreement' } $coordJar
Check-Contains 'VI-15' 'Visit under a non-active agreement is rejected' $r.Body 'Selected agreement must exist and be Active.'

$r = Submit-Page '/ProfessorVisits/Schedule' '/ProfessorVisits/Schedule' @{ AgreementId = '1'; PartnerProfId = '14'; HostFacultyId = '1'; StartDate = $today.AddDays(10).ToString('yyyy-MM-dd'); EndDate = $today.AddDays(11).ToString('yyyy-MM-dd'); Purpose = 'Mismatched professor' } $coordJar
Check-Contains 'VI-16' 'Visit with a professor from another university is rejected' $r.Body 'Selected professor does not belong'

$schedStart = $today.AddDays(20).ToString('yyyy-MM-dd')
$schedEnd = $today.AddDays(22).ToString('yyyy-MM-dd')
$schedPurpose = "GenC2 scheduled visit $runTag"
$r = Submit-Page '/ProfessorVisits/Schedule' '/ProfessorVisits/Schedule' @{ AgreementId = '1'; PartnerProfId = '13'; HostFacultyId = '1'; StartDate = $schedStart; EndDate = $schedEnd; Purpose = $schedPurpose; TravelArr = 'Flight booked'; AccommodationArr = 'University guesthouse' } $coordJar
Check-Status 'VI-17' 'Valid visit scheduling redirects to the index' $r 302
Check-Location 'VI-18' 'Visit scheduling redirects to /ProfessorVisits' $r '/ProfessorVisits'
$scheduledVisitId = Sql-Scalar $httpDb "SELECT visit_id FROM dbo.Professor_Visit WHERE purpose = '$schedPurpose';"
Check 'VI-19' 'Scheduled visit row exists' ($scheduledVisitId -match '^\d+$') ("visit_id: {0}" -f $scheduledVisitId)
Check-Equal 'VI-20' 'Scheduled visit stores status, coordinator, professor, agreement, dates and arrangements' "Scheduled|9|13|1|$schedStart|$schedEnd|$schedPurpose|Flight booked|University guesthouse" (Sql-Scalar $httpDb "SELECT CONCAT(status,'|',coordinator_id,'|',partner_prof_id,'|',agreement_id,'|',CONVERT(varchar(10),start_date,120),'|',CONVERT(varchar(10),end_date,120),'|',purpose,'|',travel_arr,'|',accommodation_arr) FROM dbo.Professor_Visit WHERE visit_id = $scheduledVisitId;")

$r = Submit-Page '/ProfessorVisits/Schedule' '/ProfessorVisits/Schedule' @{ AgreementId = '1'; PartnerProfId = '13'; HostFacultyId = '1'; StartDate = $schedStart; EndDate = $schedEnd; Purpose = 'Duplicate visit' } $coordJar
Check-Status 'VI-21' 'Duplicate visit scheduling is rejected with the form' $r 200
Check-Contains 'VI-22' 'Duplicate visit shows a clear message' $r.Body 'already exists'

$r = Submit-Page '/ProfessorVisits/Schedule' '/ProfessorVisits/Schedule' @{ AgreementId = '1'; PartnerProfId = '13'; HostFacultyId = '2'; StartDate = $today.AddDays(25).ToString('yyyy-MM-dd'); EndDate = $today.AddDays(26).ToString('yyyy-MM-dd'); Purpose = $nonLatinName } $coordJar
Check 'VI-23' 'Non-Latin visit purpose is rejected instead of being stored as question marks' (($r.Status -eq 200) -and ($r.Body -like '*contains characters that this system cannot store*')) ("expected HTTP 200 with a storage validation message, actual HTTP {0}: {1}" -f $r.Status, (Shorten $r.Body 200))

$agendaTitle = "GenC2 Agenda $runTag"
$agendaCountBefore = Sql-Scalar $httpDb "SELECT COUNT(*) FROM dbo.Agenda_Item WHERE visit_id = $scheduledVisitId;"
$r = Submit-Page "/ProfessorVisits/Details/$scheduledVisitId" '/ProfessorVisits/AddAgendaItem' @{ visitId = $scheduledVisitId; activityType = 'Meeting'; title = $agendaTitle; dateTime = ($schedStart + 'T10:00'); location = 'Hall C'; audience = 'Students' } $coordJar
Check-Status 'VI-24' 'Adding a valid agenda item redirects back to the visit' $r 302
$agendaRow = Sql-Scalar $httpDb "SELECT CONCAT(seq_no,'|',activity_type,'|',title,'|',location,'|',audience) FROM dbo.Agenda_Item WHERE visit_id = $scheduledVisitId;"
Check-Equal 'VI-25' 'Agenda item is stored with an automatically assigned sequence number' "1|Meeting|$agendaTitle|Hall C|Students" $agendaRow
$r = Http-Request -Path "/ProfessorVisits/Details/$scheduledVisitId" -Jar $coordJar
Check-Contains 'VI-26' 'Visit details show the new agenda item' $r.Body $agendaTitle
Check-Contains 'VI-27' 'Successful agenda addition shows a success message' $r.Body 'Agenda item added successfully.'

$countBeforeBlank = Sql-Scalar $httpDb "SELECT COUNT(*) FROM dbo.Agenda_Item WHERE visit_id = $scheduledVisitId;"
$r = Submit-Page "/ProfessorVisits/Details/$scheduledVisitId" '/ProfessorVisits/AddAgendaItem' @{ visitId = $scheduledVisitId; activityType = ''; title = ''; dateTime = ($schedStart + 'T11:00'); location = ''; audience = '' } $coordJar
Check-Status 'VI-28' 'Blank agenda fields redirect back to the visit' $r 302
$r = Http-Request -Path "/ProfessorVisits/Details/$scheduledVisitId" -Jar $coordJar
Check-Contains 'VI-29' 'Blank agenda fields show a clear message' $r.Body 'All agenda item fields'
Check-Equal 'VI-30' 'Blank agenda fields do not insert a row' $countBeforeBlank (Sql-Scalar $httpDb "SELECT COUNT(*) FROM dbo.Agenda_Item WHERE visit_id = $scheduledVisitId;")

$countBeforeCancelled = Sql-Scalar $httpDb "SELECT COUNT(*) FROM dbo.Agenda_Item WHERE visit_id = 5;"
$r = Submit-Page '/ProfessorVisits/Details/5' '/ProfessorVisits/AddAgendaItem' @{ visitId = '5'; activityType = 'Meeting'; title = "Cancelled agenda $runTag"; dateTime = '2026-05-11T10:00'; location = 'Hall D'; audience = 'Students' } $coordJar
Check-Status 'VI-31' 'Adding agenda to a cancelled visit redirects back' $r 302
$r = Http-Request -Path '/ProfessorVisits/Details/5' -Jar $coordJar
Check 'VI-32' 'Cancelled visits reject new agenda items with an error' (($r.Body -notmatch 'Agenda item added successfully') -and ($r.Body -match 'Cannot add agenda|agenda items.*Cancelled|Cancelled.*agenda')) 'expected a clear cancellation error instead of a success message'
Check-Equal 'VI-33' 'Cancelled visits do not receive agenda rows' $countBeforeCancelled (Sql-Scalar $httpDb "SELECT COUNT(*) FROM dbo.Agenda_Item WHERE visit_id = 5;")

$countBeforeCompleted = Sql-Scalar $httpDb "SELECT COUNT(*) FROM dbo.Agenda_Item WHERE visit_id = 1;"
$r = Submit-Page '/ProfessorVisits/Details/1' '/ProfessorVisits/AddAgendaItem' @{ visitId = '1'; activityType = 'Meeting'; title = "Completed agenda $runTag"; dateTime = '2026-09-21T10:00'; location = 'Hall E'; audience = 'Students' } $coordJar
Check-Status 'VI-34' 'Adding agenda to a completed visit redirects back' $r 302
$r = Http-Request -Path '/ProfessorVisits/Details/1' -Jar $coordJar
Check 'VI-35' 'Completed visits reject new agenda items with an error' (($r.Body -notmatch 'Agenda item added successfully') -and ($r.Body -match 'Cannot add agenda|agenda items.*Completed|Completed.*agenda')) 'expected a clear completed-visit error instead of a success message'
Check-Equal 'VI-36' 'Completed visits do not receive agenda rows' $countBeforeCompleted (Sql-Scalar $httpDb "SELECT COUNT(*) FROM dbo.Agenda_Item WHERE visit_id = 1;")

$r = Submit-Page "/ProfessorVisits/Details/$scheduledVisitId" '/ProfessorVisits/UpdateStatus' @{ visitId = $scheduledVisitId; status = 'Planned' } $coordJar
Check-Status 'VI-37' 'Unknown visit status redirects back to the visit' $r 302
$r = Http-Request -Path "/ProfessorVisits/Details/$scheduledVisitId" -Jar $coordJar
Check-Contains 'VI-38' 'Unknown visit status shows a clear message' $r.Body 'Invalid visit status selected.'
Check-Equal 'VI-39' 'Unknown visit status does not change the database' 'Scheduled' (Sql-Scalar $httpDb "SELECT status FROM dbo.Professor_Visit WHERE visit_id = $scheduledVisitId;")

$r = Submit-Page "/ProfessorVisits/Details/$scheduledVisitId" '/ProfessorVisits/UpdateStatus' @{ visitId = $scheduledVisitId; status = 'Completed' } $coordJar
Check-Status 'VI-40' 'Valid visit status update redirects back to the visit' $r 302
Check-Equal 'VI-41' 'Valid visit status update is persisted' 'Completed' (Sql-Scalar $httpDb "SELECT status FROM dbo.Professor_Visit WHERE visit_id = $scheduledVisitId;")

$r = Submit-Page "/ProfessorVisits/Details/$scheduledVisitId" '/ProfessorVisits/UpdateStatus' @{ visitId = $scheduledVisitId; status = 'Scheduled' } $coordJar
Check-Status 'VI-42' 'Reopening a completed visit redirects back' $r 302
$r = Http-Request -Path "/ProfessorVisits/Details/$scheduledVisitId" -Jar $coordJar
Check-Contains 'VI-43' 'Completed visits cannot return to Scheduled' $r.Body 'Invalid status transition'
Check-Equal 'VI-44' 'Rejected transition leaves the visit Completed' 'Completed' (Sql-Scalar $httpDb "SELECT status FROM dbo.Professor_Visit WHERE visit_id = $scheduledVisitId;")

$r = Submit-Page '/ProfessorVisits/Details/5' '/ProfessorVisits/UpdateStatus' @{ visitId = '5'; status = 'Completed' } $coordJar
Check-Status 'VI-45' 'Updating a cancelled visit redirects back' $r 302
$r = Http-Request -Path '/ProfessorVisits/Details/5' -Jar $coordJar
Check-Contains 'VI-46' 'Cancelled visits cannot be marked Completed' $r.Body 'Invalid status transition'
Check-Equal 'VI-47' 'Rejected transition leaves the visit Cancelled' 'Cancelled' (Sql-Scalar $httpDb "SELECT status FROM dbo.Professor_Visit WHERE visit_id = 5;")

$r = Submit-Page '/ProfessorVisits/Details/1' '/ProfessorVisits/UpdateStatus' @{ visitId = '999999'; status = 'Completed' } $coordJar
Check-Status 'VI-48' 'Updating a nonexistent visit returns 404' $r 404

$r = Http-Request -Path '/ProfessorVisits' -Jar $partnerJar
Check-Status 'VI-49' 'Partner professor can open their visit list' $r 200
Check-Contains 'VI-50' 'Partner professor list shows visits under their agreements' $r.Body 'GIU - TU Berlin Student Exchange'
Check-NotContains 'VI-51' 'Partner professor list does not expose other professors'' visits' $r.Body 'GIU - TUM AI Research Collaboration'

$r = Http-Request -Path '/ProfessorVisits/Details/1' -Jar $partnerJar
Check-Status 'VI-52' 'Partner professor can view the agenda of their own visit' $r 200
Check-Contains 'VI-53' 'Partner professor sees agenda activities of their own visit' $r.Body 'Introduction to Deep Learning'
$r = Http-Request -Path '/ProfessorVisits/Details/2' -Jar $partnerJar
Check-Status 'VI-54' 'Partner professor cannot view another professor''s visit' $r 403

$r = Http-Request -Path '/ProfessorVisits/RequestVisit' -Jar $partnerJar
Check-Status 'VI-55' 'Partner professor can open the visit request form' $r 200
Check-Contains 'VI-56' 'Request form only offers agreements of the professor''s university' $r.Body 'GIU - TU Berlin Student Exchange'
Check-NotContains 'VI-57' 'Request form excludes agreements of other universities' $r.Body 'GIU - TUM AI Research Collaboration'

$r = Submit-Page '/ProfessorVisits/RequestVisit' '/ProfessorVisits/RequestVisit' @{ AgreementId = '4'; HostFacultyId = '1'; StartDate = $today.AddDays(30).ToString('yyyy-MM-dd'); EndDate = $today.AddDays(31).ToString('yyyy-MM-dd'); Purpose = 'Cross-university request' } $partnerJar
Check-Status 'VI-58' 'Request under another university''s agreement is rejected with the form' $r 200
Check-Contains 'VI-59' 'Cross-university request shows a clear message' $r.Body 'You can only request a visit under an agreement belonging to your own partner university.'

$r = Submit-Page '/ProfessorVisits/RequestVisit' '/ProfessorVisits/RequestVisit' @{ AgreementId = '1'; HostFacultyId = '1'; StartDate = $today.AddDays(-2).ToString('yyyy-MM-dd'); EndDate = $today.AddDays(1).ToString('yyyy-MM-dd'); Purpose = 'Past request' } $partnerJar
Check-Contains 'VI-60' 'Visit request with a past start date is rejected' $r.Body 'Start date cannot be in the past.'

$reqStart = $today.AddDays(40).ToString('yyyy-MM-dd')
$reqEnd = $today.AddDays(41).ToString('yyyy-MM-dd')
$reqPurpose = "GenC2 requested visit $runTag"
$r = Submit-Page '/ProfessorVisits/RequestVisit' '/ProfessorVisits/RequestVisit' @{ AgreementId = '1'; HostFacultyId = '3'; StartDate = $reqStart; EndDate = $reqEnd; Purpose = $reqPurpose } $partnerJar
Check-Status 'VI-61' 'Valid visit request redirects to the visit list' $r 302
Check-Location 'VI-62' 'Visit request redirects to /ProfessorVisits' $r '/ProfessorVisits'
$requestedVisitId = Sql-Scalar $httpDb "SELECT visit_id FROM dbo.Professor_Visit WHERE purpose = '$reqPurpose';"
Check 'VI-63' 'Requested visit row exists' ($requestedVisitId -match '^\d+$') ("visit_id: {0}" -f $requestedVisitId)
Check-Equal 'VI-64' 'Requested visit stores Pending status, the professor and the agreement coordinator' "Pending|13|9|1|$reqStart|$reqEnd" (Sql-Scalar $httpDb "SELECT CONCAT(status,'|',partner_prof_id,'|',coordinator_id,'|',agreement_id,'|',CONVERT(varchar(10),start_date,120),'|',CONVERT(varchar(10),end_date,120)) FROM dbo.Professor_Visit WHERE visit_id = $requestedVisitId;")

$r = Http-Request -Path '/ProfessorVisits?startDate=2026-09-20&endDate=2026-09-24' -Jar $coordJar
Check-Status 'VI-65' 'Coordinator can search visits for a date range' $r 200
Check-Contains 'VI-66' 'Period search shows visits fully inside the range' $r.Body 'Klaus Weber'

$r = Http-Request -Path '/ProfessorVisits?startDate=2026-09-22&endDate=2026-09-23' -Jar $coordJar
Check 'VI-67' 'Period search includes visits that overlap the range boundaries' ($r.Body.IndexOf('Klaus Weber', [System.StringComparison]::OrdinalIgnoreCase) -ge 0) 'expected a visit spanning the whole range to be included; the function requires strict containment'

$r = Http-Request -Path '/ProfessorVisits?startDate=2026-09-20' -Jar $coordJar
Check-Contains 'VI-68' 'Period search requires both dates' $r.Body 'Both Start Date and End Date are required'

$r = Http-Request -Path '/ProfessorVisits?startDate=2026-09-24&endDate=2026-09-20' -Jar $coordJar
Check-Contains 'VI-69' 'Period search rejects an end date before the start date' $r.Body 'End date cannot be earlier than start date.'

$r = Http-Request -Path '/ProfessorVisits?startDate=2030-01-01&endDate=2030-01-02' -Jar $coordJar
Check-Contains 'VI-70' 'Empty period search explains that no visits were found' $r.Body 'No visits found in the selected date range.'

# =============================================================================
# 8. SQL procedure smoke checks (isolated Executions database)
# =============================================================================
Write-Host ''
Write-Host '=== 8. Executions.sql smoke checks ==='
if ($execDeployed) {
    Check-Equal 'EXEC-01' 'Executions.sql created the three procedure-test agreements' '3' (Sql-Scalar $execDb "SELECT COUNT(*) FROM dbo.Cooperation_Agreement WHERE title IN ('Test Mobility Agreement','Test Research Agreement','Test General MoU');")
    Check-Equal 'EXEC-02' 'Executions.sql scheduled the procedure-test visit' '1|Scheduled' (Sql-Scalar $execDb "SELECT CONCAT(COUNT(*),'|',MIN(status)) FROM dbo.Professor_Visit WHERE purpose = 'Procedure test visit';")
    Check-Equal 'EXEC-03' 'Executions.sql completed visit 2 with a follow-up report' 'Completed|1' (Sql-Scalar $execDb "SELECT CONCAT(status,'|',CASE WHEN follow_up_report IS NULL OR follow_up_report = '' THEN 0 ELSE 1 END) FROM dbo.Professor_Visit WHERE visit_id = 2;")
    Check-Equal 'EXEC-04' 'Executions.sql added the agenda item to visit 1' '1' (Sql-Scalar $execDb "SELECT COUNT(*) FROM dbo.Agenda_Item WHERE title = 'Procedure Test Agenda Item';")
} else {
    Note-Result 'EXEC-00' 'Executions.sql smoke checks skipped because deployment failed' $execError
}

# =============================================================================
# 9. Results and cleanup
# =============================================================================
}
catch {
    Write-Host ''
    Write-Host ("SCRIPT ERROR: " + $_.Exception.Message) -ForegroundColor Red
    $script:fail++
}
finally {
    if ($script:app -and -not $script:app.HasExited) {
        Stop-Process -Id $script:app.Id -Force -ErrorAction SilentlyContinue
        Start-Sleep -Milliseconds 300
    }
    if ($uploadedAvatarPath -and (Test-Path $uploadedAvatarPath)) {
        Remove-Item $uploadedAvatarPath -Force -ErrorAction SilentlyContinue
    }
    if (-not $KeepDb) {
        Drop-Database $httpDb
        Drop-Database $execDb
    }
}

Write-Host ''
Write-Host '============================================================='
Write-Host ' RESULTS'
Write-Host '============================================================='
$total = $script:pass + $script:fail
Write-Host ("Checks run : {0}" -f $total)
Write-Host ("Passed     : {0}" -f $script:pass)
Write-Host ("Failed     : {0}" -f $script:fail)
Write-Host ("Notes      : {0}" -f $script:notes)
Write-Host ''
Write-Host 'Expected-correct behaviour that failed (implementation problems):'
$failed = @($script:results | Where-Object { $_.Status -eq 'FAIL' })
if ($failed.Count -eq 0) {
    Write-Host '  (none)'
} else {
    foreach ($f in $failed) { Write-Host ("  {0}  {1}" -f $f.Id, $f.Name) }
}

if ($KeepDb) {
    Write-Host ''
    Write-Host ("Kept databases: {0}, {1}" -f $httpDb, $execDb)
    Write-Host ("Kept logs and cookie jars in: {0}" -f $tmp)
    Write-Host ("App stdout: {0}" -f $script:appOut)
    Write-Host ("App stderr: {0}" -f $script:appErr)
} else {
    if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue }
    Write-Host ''
    Write-Host 'Disposable databases, app process and temporary files were cleaned up.'
}

# Save a machine-readable log in the project root
$logPath = Join-Path $root 'tests\tests_outputs\general-component2-test-results.log'
$lines = @()
$lines += "GIU Germany Connect General component + Component 2 acceptance test run"
$lines += "Started context: $((Get-Date).ToString('s'))"
$lines += "Passed=$($script:pass) Failed=$($script:fail) Notes=$($script:notes) Total=$($script:pass + $script:fail)"
$lines += ''
foreach ($r in $script:results) {
    $lines += ("[{0}] {1} {2}{3}" -f $r.Status, $r.Id, $r.Name, $(if ($r.Detail) { " :: $($r.Detail)" } else { '' }))
}
Set-Content -Path $logPath -Value ($lines -join "`r`n") -Encoding UTF8
Write-Host ''
Write-Host ("Detailed log: {0}" -f $logPath)

if ($script:fail -gt 0) { exit 1 } else { exit 0 }
