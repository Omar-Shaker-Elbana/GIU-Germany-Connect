# =============================================================================
# GIU Germany Connect - full-scale, non-invasive test harness
# -----------------------------------------------------------------------------
# Does NOT edit application source. It builds the projects, deploys two
# disposable localhost databases (one for HTTP tests, one for Executions.sql),
# runs Correct_SQL seed/function assertions, starts a disposable app instance and
# exercises every implemented controller action over HTTP.
#
# Usage:
#   powershell -ExecutionPolicy Bypass -File .\full-scale-test.ps1
#   powershell -ExecutionPolicy Bypass -File .\full-scale-test.ps1 -KeepDb
#
# Requirements: dotnet SDK, sqlcmd, curl.exe, SQL Server on localhost.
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
$sqlProj = Join-Path $root 'GIU_Germany_Connect_DB\GIU_Germany_Connect_DB.sqlproj'
$sqlDir  = Join-Path $root 'Correct_SQL'

$preferredTemp = 'C:\Users\omars\AppData\Local\Temp\opencode'
if (-not (Test-Path $preferredTemp)) { $preferredTemp = $env:TEMP }
$tmp = Join-Path $preferredTemp 'giu-full-scale-run'
if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue }
New-Item -ItemType Directory -Force -Path $tmp | Out-Null

$script:sqlServer = 'localhost'
$script:base = 'http://127.0.0.1:5099'
$httpDb = 'GIU_FullTest_Http'
$execDb = 'GIU_FullTest_Exec'
$runTag = Get-Date -Format 'HHmmss'
$script:app = $null
$script:appOut = Join-Path $tmp 'app.out.log'
$script:appErr = Join-Path $tmp 'app.err.log'

# ---- result tracking --------------------------------------------------------
$script:pass = 0
$script:fail = 0
$script:defect = 0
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
        'PASS'   { '[PASS]  ' }
        'FAIL'   { '[FAIL]  ' }
        'NOTE'   { '[NOTE]  ' }
        default  { '[????]  ' }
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

function Check-ForbiddenIntended {
    param([string]$Id, [string]$Name, $Response)
    $status = 0
    if ($null -ne $Response) { $status = [int]$Response.Status }
    if ($status -eq 403) {
        Check $Id $Name $true
        return
    }
    if ($status -eq 500) {
        $script:defect++
        Check $Id $Name $false ("KNOWN DEFECT: intended 403, actual 500 (Forbid() with no authentication scheme). " + (Shorten $Response.Body 180))
        return
    }
    Check $Id $Name $false ("intended 403, actual HTTP {0}" -f $status)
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

function Sql-Kv {
    param([string]$Database, [string]$Query)
    $map = @{}
    foreach ($line in (Invoke-SqlRaw $Database $Query)) {
        if ($line -match '^\s*([A-Za-z0-9_]+)\s*=(.*)$') {
            $map[$matches[1]] = $matches[2].Trim()
        }
    }
    return $map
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

function Http-Request {
    param(
        [string]$Method = 'GET',
        [string]$Path,
        [hashtable]$Form = @{},
        [string]$Jar = ''
    )
    $bodyFile = Join-Path $tmp ('body-' + [guid]::NewGuid().ToString('N') + '.html')
    $hdrFile  = Join-Path $tmp ('hdr-'  + [guid]::NewGuid().ToString('N') + '.txt')
    $curlArgs = @('-sS', '-o', $bodyFile, '-D', $hdrFile, '-w', '%{http_code}')
    if ($Jar) { $curlArgs += @('-b', $Jar, '-c', $Jar) }
    $curlArgs += @('-H', 'Accept: text/html')
    if ($Method -eq 'POST') {
        $curlArgs += @('-X', 'POST')
        foreach ($k in $Form.Keys) {
            $curlArgs += @('--data-urlencode', ('{0}={1}' -f $k, [string]$Form[$k]))
        }
    }
    $curlArgs += ($script:base + $Path)

    $raw = @(& curl.exe @curlArgs 2>&1)
    $text = ($raw | Out-String).Trim()
    $status = 0
    $m = [regex]::Match($text, '(\d{3})\s*$')
    if ($m.Success) { [void][int]::TryParse($m.Groups[1].Value, [ref]$status) }

    $body = ''
    if (Test-Path $bodyFile) {
        $body = Get-Content $bodyFile -Raw -Encoding UTF8 -ErrorAction SilentlyContinue
    }
    $location = ''
    if (Test-Path $hdrFile) {
        $h = Get-Content $hdrFile -Raw -Encoding UTF8 -ErrorAction SilentlyContinue
        $lm = [regex]::Matches($h, '(?im)^Location:\s*(.+?)\r?$')
        if ($lm.Count -gt 0) { $location = $lm[$lm.Count - 1].Groups[1].Value.Trim() }
    }
    Remove-Item $bodyFile, $hdrFile -Force -ErrorAction SilentlyContinue
    return [pscustomobject]@{ Status = $status; Body = $body; Location = $location; Path = $Path }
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

function Get-PageToken {
    param([string]$Path, [string]$Jar)
    $r = Http-Request -Path $Path -Jar $Jar
    return [pscustomobject]@{ Response = $r; Token = (Get-Token $r.Body) }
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

function Login-As {
    param([string]$Email, [string]$Password, [string]$Jar)
    $g = Http-Request -Path '/Account/Login' -Jar $Jar
    $token = Get-Token $g.Body
    $form = @{ email = $Email; password = $Password }
    if ($token) { $form['__RequestVerificationToken'] = $token }
    return Http-Request -Method POST -Path '/Account/Login' -Form $form -Jar $Jar
}

function Check-LoginOk {
    param([string]$Id, [string]$Name, $Response)
    $ok = ($Response.Status -eq 302 -and ($Response.Location -eq '/' -or $Response.Location -like '/Home*' -or $Response.Location -like '/StudentProfile*'))
    Check $Id $Name $ok ("expected 302 to home or the student start page, actual HTTP {0} Location '{1}'" -f $Response.Status, $Response.Location)
}

function Check-LoginRejected {
    param([string]$Id, [string]$Name, $Response, [string]$Message)
    $ok = ($Response.Status -eq 200 -and $Response.Body.IndexOf($Message, [System.StringComparison]::OrdinalIgnoreCase) -ge 0)
    Check $Id $Name $ok ("expected HTTP 200 containing '{0}', actual HTTP {1}. Body: {2}" -f $Message, $Response.Status, (Shorten $Response.Body 200))
}

function Set-HashPassword {
    param([int]$PersonId, [string]$Password)
    $pwdSql = $Password -replace "'", "''"
    $sql = @'
DECLARE @salt varchar(32) = CONVERT(varchar(32), CRYPT_GEN_RANDOM(16), 2);
DECLARE @pwd varchar(100) = '{1}';
UPDATE dbo.Person
SET [password] = @salt + '$' + CONVERT(varchar(64), HASHBYTES('SHA2_256', @salt + @pwd), 2)
WHERE person_id = {0};
'@ -f $PersonId, $pwdSql
    Sql-Exec $httpDb $sql
}

# =============================================================================
# PART 2 - build, database deployment, SQL/seed assertions, app startup
# =============================================================================

Write-Host ''
Write-Host '====================================================================='
Write-Host ' GIU Germany Connect - full-scale test run'
Write-Host (' Started: {0}' -f (Get-Date))
Write-Host '====================================================================='

# ---- 1. builds --------------------------------------------------------------
Write-Host ''
Write-Host '=== 1. Builds ==='
$webBuildLog = Join-Path $tmp 'build-web.log'
& dotnet build $webProj -v m 2>&1 | Set-Content -Path $webBuildLog -Encoding UTF8
$webBuildExit = $LASTEXITCODE
$webBuildText = Get-Content $webBuildLog -Raw
Check 'BUILD-WEB' 'Web project builds successfully' ($webBuildExit -eq 0) ("dotnet build exit {0}. {1}" -f $webBuildExit, (Shorten $webBuildText 500))
$nu1901 = ([regex]::Matches($webBuildText, 'warning NU1901')).Count
$nu1901Unique = @([regex]::Matches($webBuildText, "warning NU1901: Package '([^']+)'") | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
Check 'BUILD-WARN' 'Build has no warnings other than the pre-existing NU1901 package advisories' ( $webBuildText -notmatch 'warning (CS|MSB|NU1(?!901))') ("NU1901 occurrences: {0}; unique packages: {1}" -f $nu1901, ($nu1901Unique -join ', '))
Note-Result 'BUILD-NOTE' 'Pre-existing package warnings remain' ("{0} x NU1901 for {1} (6.12.1, low severity, pre-existing)" -f $nu1901, ($nu1901Unique -join ' / '))

$sqlBuildLog = Join-Path $tmp 'build-sql.log'
& dotnet build $sqlProj -v m 2>&1 | Set-Content -Path $sqlBuildLog -Encoding UTF8
$sqlBuildExit = $LASTEXITCODE
Check 'BUILD-SQL' 'SQL database project builds successfully' ($sqlBuildExit -eq 0) ("dotnet build exit {0}. {1}" -f $sqlBuildExit, (Shorten (Get-Content $sqlBuildLog -Raw) 500))

if ($webBuildExit -ne 0 -or $sqlBuildExit -ne 0) {
    throw 'Build failed; aborting before deployment.'
}

# ---- 2. disposable database deployment -------------------------------------
Write-Host ''
Write-Host '=== 2. Disposable databases ==='
Deploy-Database -Database $httpDb -WithExecutions $false
Deploy-Database -Database $execDb -WithExecutions $true

Check 'DB-HTTP' 'HTTP database deployed from Correct_SQL (Tables + Procedures + Insertions)' ((Sql-Scalar $httpDb "SELECT COUNT(*) FROM sys.tables WHERE is_ms_shipped = 0;") -eq '67')
Check 'DB-EXEC' 'Executions database deployed and Executions.sql ran without error' ((Sql-Scalar $execDb "SELECT COUNT(*) FROM sys.tables WHERE is_ms_shipped = 0;") -eq '67')

# ---- 3. structural and seed assertions -------------------------------------
Write-Host ''
Write-Host '=== 3. Schema, seed data, stored functions ==='

$kvSql = @'
SELECT 'TABLES=' + CONVERT(varchar(10), COUNT(*)) FROM sys.tables WHERE is_ms_shipped = 0;
SELECT 'PROCS=' + CONVERT(varchar(10), COUNT(*)) FROM sys.procedures WHERE is_ms_shipped = 0;
SELECT 'FUNCS=' + CONVERT(varchar(10), COUNT(*)) FROM sys.objects WHERE type IN ('FN','IF','TF') AND is_ms_shipped = 0;
SELECT 'PEOPLE=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Person;
SELECT 'STUDENTS=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Student;
SELECT 'PROGRAMS=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Program;
SELECT 'COURSES=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Course;
SELECT 'SKILLS=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Skill;
SELECT 'OPPS=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Opportunity;
SELECT 'APPS=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Application;
SELECT 'UNIS=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.University;
SELECT 'AGREEMENTS=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Cooperation_Agreement;
SELECT 'DEPTS=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Department;
SELECT 'FACULTIES=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Faculty;
SELECT 'THESIS=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Thesis_Topic;
SELECT 'SHORT=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Short_Program;
SELECT 'MOBILITY=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Mobility_Program;
SELECT 'J_ELIG=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Opp_Eligible_Program;
SELECT 'J_PREREQ=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Opp_Prereq_Course;
SELECT 'J_SKILL=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Opp_Skill;
SELECT 'J_LANG=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Opp_Language_Req;
SELECT 'J_FIELD=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Opp_Field;
SELECT 'ADMINS=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.System_Admin;
SELECT 'GIU=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.GIU_Academic;
SELECT 'TP=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Topic_Provider;
SELECT 'CR=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Company_Rep;
SELECT 'PP=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Partner_Professor;
SELECT 'ACTIVE=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Person WHERE account_status = 'Active';
SELECT 'SUSP=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Person WHERE account_status = 'Suspended';
SELECT 'INACT=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Person WHERE account_status = 'Inactive';
SELECT 'OPP_OPEN=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Opportunity WHERE status = 'Open';
SELECT 'OPP_CLOSED=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Opportunity WHERE status = 'Closed';
SELECT 'THESIS_OPEN=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Opportunity WHERE type = 'Thesis' AND status = 'Open';
SELECT 'SHORT_OPEN=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Opportunity WHERE type = 'Short Program' AND status = 'Open';
SELECT 'MOB_OPEN=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Opportunity WHERE type = 'Mobility Program' AND status = 'Open';
SELECT 'MOB_CLOSED=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Opportunity WHERE type = 'Mobility Program' AND status = 'Closed';
SELECT 'CAP1=' + CONVERT(varchar(10), dbo.GetRemainingCapacity(1));
SELECT 'CAP2=' + CONVERT(varchar(10), dbo.GetRemainingCapacity(2));
SELECT 'CAP5=' + CONVERT(varchar(10), dbo.GetRemainingCapacity(5));
SELECT 'CAP7=' + CONVERT(varchar(10), dbo.GetRemainingCapacity(7));
SELECT 'CAP11=' + CONVERT(varchar(10), dbo.GetRemainingCapacity(11));
SELECT 'ELIG1=' + ISNULL((SELECT STRING_AGG(CONVERT(varchar(10), opp_id), ',') WITHIN GROUP (ORDER BY opp_id) FROM dbo.ViewEligibleOpportunities(1)), '');
SELECT 'ELIG2=' + ISNULL((SELECT STRING_AGG(CONVERT(varchar(10), opp_id), ',') WITHIN GROUP (ORDER BY opp_id) FROM dbo.ViewEligibleOpportunities(2)), '');
SELECT 'CE_1_1=' + CONVERT(varchar(1), dbo.CheckEligibility(1,1));
SELECT 'CE_1_2=' + CONVERT(varchar(1), dbo.CheckEligibility(1,2));
SELECT 'CE_1_3=' + CONVERT(varchar(1), dbo.CheckEligibility(1,3));
SELECT 'CE_1_5=' + CONVERT(varchar(1), dbo.CheckEligibility(1,5));
SELECT 'CE_1_8=' + CONVERT(varchar(1), dbo.CheckEligibility(1,8));
SELECT 'CE_2_1=' + CONVERT(varchar(1), dbo.CheckEligibility(2,1));
SELECT 'CE_2_11=' + CONVERT(varchar(1), dbo.CheckEligibility(2,11));
SELECT 'BROWSE_NULL=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.BrowseOpenOpportunities(NULL);
SELECT 'BROWSE_ALL=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.BrowseOpenOpportunities('__ALL__');
SELECT 'BROWSE_THESIS=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.BrowseOpenOpportunities('Thesis');
SELECT 'BROWSE_SHORT=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.BrowseOpenOpportunities('Short Program');
SELECT 'BROWSE_MOB=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.BrowseOpenOpportunities('Mobility Program');
SELECT 'BROWSE_BOGUS=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.BrowseOpenOpportunities('No Such Type');
SELECT 'APPS1=' + ISNULL((SELECT STRING_AGG(CONVERT(varchar(10), app_id) + ':' + CONVERT(varchar(10), opp_id) + ':' + status, ',') WITHIN GROUP (ORDER BY app_id) FROM dbo.ViewMyApplications(1)), '');
SELECT 'APPS2=' + ISNULL((SELECT STRING_AGG(CONVERT(varchar(10), app_id) + ':' + CONVERT(varchar(10), opp_id) + ':' + status, ',') WITHIN GROUP (ORDER BY app_id) FROM dbo.ViewMyApplications(2)), '');
SELECT 'SUBMITTED13=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.ViewMySubmittedTopics(13);
SELECT 'SUBMITTED13_OPP=' + ISNULL((SELECT STRING_AGG(CONVERT(varchar(10), opp_id) + ':' + status, ',') WITHIN GROUP (ORDER BY opp_id) FROM dbo.ViewMySubmittedTopics(13)), '');
SELECT 'PROFILE1_NAME=' + full_name FROM dbo.ViewMyProfile(1);
SELECT 'PROFILE1_PROGRAM=' + ISNULL(program, '') FROM dbo.ViewMyProfile(1);
SELECT 'PROFILE1_DEPT=' + ISNULL(department, '') FROM dbo.ViewMyProfile(1);
SELECT 'PROFILE1_FACULTY=' + ISNULL(faculty, '') FROM dbo.ViewMyProfile(1);
SELECT 'PINFO1_ROLE=' + person_role FROM dbo.ViewPersonInfo(1);
SELECT 'PINFO9_ROLE=' + person_role FROM dbo.ViewPersonInfo(9);
SELECT 'PINFO13_ROLE=' + person_role FROM dbo.ViewPersonInfo(13);
SELECT 'PINFO14_ROLE=' + person_role FROM dbo.ViewPersonInfo(14);
SELECT 'PINFO18_ROLE=' + person_role FROM dbo.ViewPersonInfo(18);
SELECT 'PINFO18_COMPANY=' + ISNULL(company_name, '') FROM dbo.ViewPersonInfo(18);
SELECT 'COURSE1_CODE=' + ISNULL(code, '') FROM dbo.Course WHERE course_id = 1;
SELECT 'COURSE1_TITLE=' + ISNULL(title, '') FROM dbo.Course WHERE course_id = 1;
SELECT 'OPP5_TITLE=' + ISNULL(title, '') FROM dbo.Opportunity WHERE opp_id = 5;
SELECT 'OPP11_TITLE=' + ISNULL(title, '') FROM dbo.Opportunity WHERE opp_id = 11;
SELECT 'STUDENT1_COURSES=' + ISNULL((SELECT STRING_AGG(CONVERT(varchar(10), course_id), ',') WITHIN GROUP (ORDER BY course_id) FROM dbo.Completed_Course WHERE student_id = 1), '');
SELECT 'STUDENT1_SKILLS=' + ISNULL((SELECT STRING_AGG(CONVERT(varchar(10), skill_id), ',') WITHIN GROUP (ORDER BY skill_id) FROM dbo.Student_Skill WHERE student_id = 1), '');
'@

$kv = Sql-Kv $httpDb $kvSql
$expected = [ordered]@{
    TABLES = '67'; PROCS = '85'; FUNCS = '49'
    PEOPLE = '19'; STUDENTS = '8'; PROGRAMS = '6'; COURSES = '12'; SKILLS = '8'
    OPPS = '11'; APPS = '21'; UNIS = '6'; AGREEMENTS = '7'; DEPTS = '5'; FACULTIES = '3'
    THESIS = '5'; SHORT = '2'; MOBILITY = '4'
    J_ELIG = '25'; J_PREREQ = '8'; J_SKILL = '8'; J_LANG = '10'; J_FIELD = '12'
    ADMINS = '0'; GIU = '4'; TP = '5'; CR = '2'; PP = '4'
    ACTIVE = '17'; SUSP = '1'; INACT = '1'
    OPP_OPEN = '8'; OPP_CLOSED = '3'; THESIS_OPEN = '4'; SHORT_OPEN = '2'; MOB_OPEN = '2'; MOB_CLOSED = '2'
    CAP1 = '1'; CAP2 = '0'; CAP5 = '19'; CAP7 = '1'; CAP11 = '1'
    ELIG1 = '3,5'; ELIG2 = '1,2,3,5'
    CE_1_1 = '0'; CE_1_2 = '0'; CE_1_3 = '1'; CE_1_5 = '1'; CE_1_8 = '0'; CE_2_1 = '1'; CE_2_11 = '0'
    BROWSE_NULL = '8'; BROWSE_ALL = '11'; BROWSE_THESIS = '4'; BROWSE_SHORT = '2'; BROWSE_MOB = '2'; BROWSE_BOGUS = '0'
    APPS1 = '2:1:Pending,9:7:Accepted,20:2:Pending'
    APPS2 = '1:1:Accepted,10:7:Accepted,13:8:Pending,21:11:Pending'
    SUBMITTED13 = '1'; SUBMITTED13_OPP = '11:Open'
    PROFILE1_NAME = 'Ahmed Hassan'; PROFILE1_PROGRAM = 'BSc Computer Science'
    PROFILE1_DEPT = 'Computer Science'; PROFILE1_FACULTY = 'Faculty of Informatics and Computer Science'
    PINFO1_ROLE = 'Student'; PINFO9_ROLE = 'GIU Academic'; PINFO13_ROLE = 'Partner Professor'
    PINFO14_ROLE = 'Partner Professor'; PINFO18_ROLE = 'Company Representative'; PINFO18_COMPANY = 'AutoDrive GmbH'
    COURSE1_CODE = 'CSEN101'; COURSE1_TITLE = 'Introduction to Programming'
    OPP5_TITLE = 'Berlin Summer School on AI'; OPP11_TITLE = 'Quantum-Inspired Optimization for Supply Chains'
    STUDENT1_COURSES = '1,2'; STUDENT1_SKILLS = '1,2'
}
$n = 0
foreach ($k in $expected.Keys) {
    $n++
    $actual = $kv[$k]
    Check ('SQL-{0:D3}' -f $n) ("Seed/schema assertion: {0}" -f $k) ([string]$expected[$k] -ceq [string]$actual) ("expected '{0}', actual '{1}'" -f $expected[$k], $actual)
}

# ---- 4. Executions.sql smoke results ---------------------------------------
Write-Host ''
Write-Host '=== 4. Executions.sql smoke assertions ==='
$execKvSql = @'
SELECT 'EXEC_TABLES=' + CONVERT(varchar(10), COUNT(*)) FROM sys.tables WHERE is_ms_shipped = 0;
SELECT 'EXEC_PROCS=' + CONVERT(varchar(10), COUNT(*)) FROM sys.procedures WHERE is_ms_shipped = 0;
SELECT 'EXEC_FUNCS=' + CONVERT(varchar(10), COUNT(*)) FROM sys.objects WHERE type IN ('FN','IF','TF') AND is_ms_shipped = 0;
SELECT 'EXEC_PEOPLE=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Person;
SELECT 'EXEC_STUDENTS=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Student;
SELECT 'EXEC_PROGRAMS=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Program;
SELECT 'EXEC_COURSES=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Course;
SELECT 'EXEC_SKILLS=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Skill;
SELECT 'EXEC_OPPS=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Opportunity;
SELECT 'EXEC_APPS=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Application;
SELECT 'EXEC_UNIS=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.University;
SELECT 'EXEC_AGREEMENTS=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Cooperation_Agreement;
SELECT 'EXEC_DEPTS=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Department;
SELECT 'EXEC_FACULTIES=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.Faculty;
SELECT 'EXEC_SUBMITTED13=' + CONVERT(varchar(10), COUNT(*)) FROM dbo.ViewMySubmittedTopics(13);
SELECT 'EXEC_ELIG1=' + ISNULL((SELECT STRING_AGG(CONVERT(varchar(10), opp_id), ',') WITHIN GROUP (ORDER BY opp_id) FROM dbo.ViewEligibleOpportunities(1)), '');
'@
$execKv = Sql-Kv $execDb $execKvSql
$execExpected = [ordered]@{
    EXEC_TABLES = '67'; EXEC_PROCS = '85'; EXEC_FUNCS = '49'
    EXEC_PEOPLE = '23'; EXEC_STUDENTS = '9'; EXEC_PROGRAMS = '7'; EXEC_COURSES = '13'; EXEC_SKILLS = '9'
    EXEC_OPPS = '16'; EXEC_APPS = '22'; EXEC_UNIS = '7'; EXEC_AGREEMENTS = '10'; EXEC_DEPTS = '6'; EXEC_FACULTIES = '4'
    EXEC_SUBMITTED13 = '1'; EXEC_ELIG1 = '2,5,8,14,15'
}
$n = 0
foreach ($k in $execExpected.Keys) {
    $n++
    Check ('EXEC-{0:D2}' -f $n) ("Executions.sql result: {0}" -f $k) ([string]$execExpected[$k] -ceq [string]$execKv[$k]) ("expected '{0}', actual '{1}'" -f $execExpected[$k], $execKv[$k])
}

# ---- 5. deterministic passwords for seeded accounts ------------------------
Write-Host ''
Write-Host '=== 5. Preparing seeded login passwords ==='
$studentPass = 'Passw0rd!'
$coordPass = 'LegacyPass!'
$partnerPass = 'CasePass'
$providerPass = 'Passw0rd!'
$companyPass = 'Passw0rd!'

foreach ($hashPersonId in @(1, 2, 7, 8, 13, 18)) { Set-HashPassword $hashPersonId $studentPass }
Set-HashPassword 14 $providerPass
Sql-Exec $httpDb "UPDATE dbo.Person SET [password] = '$coordPass' WHERE person_id = 9;"
Sql-Exec $httpDb "UPDATE dbo.Person SET [password] = '$partnerPass' WHERE person_id = 14;"

$hash1 = Sql-Scalar $httpDb "SELECT LEN([password]) FROM dbo.Person WHERE person_id = 1;"
Check 'AUTH-HASH' 'Seeded hash format is 32-char salt + $ + 64-char SHA-256 (length 97)' ($hash1 -eq '97') ("length: {0}" -f $hash1)
$legacyLen = Sql-Scalar $httpDb "SELECT [password] FROM dbo.Person WHERE person_id = 9;"
Check 'AUTH-LEGACY' 'Coordinator starts with a legacy plaintext password for upgrade testing' ($legacyLen -eq $coordPass) ("stored: {0}" -f $legacyLen)

# ---- 6. start disposable app ----------------------------------------------
Write-Host ''
Write-Host '=== 6. Starting disposable app instance ==='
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
    throw 'App did not become ready on http://127.0.0.1:5099 within 32 seconds.'
}

$script:app = Start-TestApp
Check 'APP-START' 'Disposable app instance started and homepage responds 200' ($null -ne $script:app) 'app process started'

# =============================================================================
# PART 3 - anonymous access, admin registration/login, authorisation,
#          Admin Add Student
# =============================================================================

$adminJar    = New-Jar 'admin'
$studentJar  = New-Jar 'student1'
$coordJar    = New-Jar 'coordinator'
$providerJar = New-Jar 'provider'
$partnerJar  = New-Jar 'partner'
$companyJar  = New-Jar 'company'
$student2Jar = New-Jar 'student2'
$anonJar     = New-Jar 'anonymous'

$adminEmail    = "admin.$runTag@giu.example"
$adminPass     = 'AdminPass!23'
$newStudentEmail = "test.student.$runTag@giu.example"
$newStudentPass  = 'NewStudent!23'
$newStudentNo    = "T-$runTag"

# ---- 7. anonymous access ----------------------------------------------------
Write-Host ''
Write-Host '=== 7. Anonymous access ==='
$r = Http-Request -Path '/' -Jar $anonJar
Check-Status 'ANON-001' 'GET / returns 200' $r 200
Check-Contains 'ANON-002' 'Home page shows the product name' $r.Body 'GIU Germany Connect'
Check-Contains 'ANON-003' 'Anonymous home offers a login call-to-action' $r.Body 'Log in'

$r = Http-Request -Path '/Home/Privacy' -Jar $anonJar
Check-Status 'ANON-004' 'GET /Home/Privacy returns 200' $r 200
Check-Contains 'ANON-005' 'Privacy page renders' $r.Body 'Privacy'

$r = Http-Request -Path '/Home/Error' -Jar $anonJar
Check-Status 'ANON-006' 'GET /Home/Error returns 200' $r 200
Check-Contains 'ANON-007' 'Error page renders' $r.Body 'An error occurred'

$protected = @(
    @('/Admin', 'ADMIN-INDEX'),
    @('/Admin/AddStudent', 'ADMIN-ADDSTUDENT'),
    @('/Admin/AddGiuAcademic', 'ADMIN-ADDGIU'),
    @('/Admin/AddPartnerProfessor', 'ADMIN-ADDPP'),
    @('/Admin/AddCompanyRep', 'ADMIN-ADDCR'),
    @('/Admin/ViewPerson', 'ADMIN-VIEWPERSON'),
    @('/CatalogueAdmin', 'CAT-INDEX'),
    @('/CatalogueAdmin/AddProgram', 'CAT-ADDPROGRAM'),
    @('/CatalogueAdmin/AddPartnerUniversity', 'CAT-ADDUNI'),
    @('/Courses', 'COURSES-INDEX'),
    @('/Courses/Create', 'COURSES-CREATE'),
    @('/Courses/Details/1', 'COURSES-DETAILS'),
    @('/Opportunities', 'OPP-INDEX'),
    @('/Opportunities/Create', 'OPP-CREATE'),
    @('/Opportunities/Details/1', 'OPP-DETAILS'),
    @('/Opportunities/Edit/1', 'OPP-EDIT'),
    @('/Opportunities/AddEligibleProgram/5', 'OPP-ADDELIG'),
    @('/StudentApplications', 'APPS-INDEX'),
    @('/StudentApplications/Eligible', 'APPS-ELIGIBLE'),
    @('/StudentApplications/Details/1', 'APPS-DETAILS'),
    @('/StudentApplications/MyApplications', 'APPS-MINE'),
    @('/StudentProfile', 'PROFILE-INDEX'),
    @('/StudentProfile/Edit', 'PROFILE-EDIT'),
    @('/StudentProfile/CompletedCourses', 'PROFILE-COURSES'),
    @('/StudentProfile/Skills', 'PROFILE-SKILLS'),
    @('/Account/Profile', 'ACCOUNT-PROFILE')
)
$i = 0
foreach ($entry in $protected) {
    $i++
    $resp = Http-Request -Path $entry[0] -Jar $anonJar
    Check ('ANON-{0:D3}' -f (10 + $i)) ("Anonymous {0} redirects to login" -f $entry[1]) ($resp.Status -eq 302 -and $resp.Location -like '/Account/Login*') ("HTTP {0} Location '{1}'" -f $resp.Status, $resp.Location)
}

# ---- 8. first-time admin registration --------------------------------------
Write-Host ''
Write-Host '=== 8. System admin registration ==='
$r = Http-Request -Path '/Account/RegisterAdmin' -Jar $anonJar
Check-Status 'REG-001' 'First-time setup allows GET /Account/RegisterAdmin' $r 200
Check-Contains 'REG-002' 'Register page renders the registration form' $r.Body 'Register System Admin'

$r = Submit-Page '/Account/RegisterAdmin' '/Account/RegisterAdmin' @{ fullName = ''; email = ''; phone = ''; password = '' } $anonJar
Check-Status 'REG-003' 'Empty admin registration is rejected with the form' $r 200
Check-Contains 'REG-004' 'Empty admin registration explains required fields' $r.Body 'Full name, email, and password are required.'

$r = Submit-Page '/Account/RegisterAdmin' '/Account/RegisterAdmin' @{ fullName = 'Test Administrator'; email = $adminEmail; phone = '+20 100 000 0099'; password = $adminPass } $anonJar
Check-Status 'REG-005' 'Valid first admin registration redirects to login' $r 302
Check-Location 'REG-006' 'Admin registration redirects to /Account/Login' $r '/Account/Login'

$adminId = Sql-Scalar $httpDb "SELECT person_id FROM dbo.Person WHERE email = '$adminEmail';"
Check 'REG-007' 'New admin person row was created' ($adminId -match '^\d+$') ("person_id: {0}" -f $adminId)
$adminHash = Sql-Scalar $httpDb "SELECT LEN([password]) FROM dbo.Person WHERE email = '$adminEmail';"
Check 'REG-008' 'Registered admin password is stored as a salted SHA-256 hash' ($adminHash -eq '97') ("length: {0}" -f $adminHash)
$adminRoleRows = Sql-Scalar $httpDb "SELECT COUNT(*) FROM dbo.System_Admin WHERE person_id = $adminId;"
Check 'REG-009' 'Registered admin has a System_Admin role row' ($adminRoleRows -eq '1') ("rows: {0}" -f $adminRoleRows)

$r = Http-Request -Path '/Account/RegisterAdmin' -Jar $anonJar
Check 'REG-010' 'After first admin exists, anonymous registration redirects to login' ($r.Status -eq 302 -and $r.Location -like '/Account/Login*') ("HTTP {0} Location '{1}'" -f $r.Status, $r.Location)

# ---- 9. login behaviour ----------------------------------------------------
Write-Host ''
Write-Host '=== 9. Login behaviour ==='
$r = Login-As $adminEmail 'wrong-password' $adminJar
Check-Status 'LOGIN-001' 'Wrong password is rejected with the login form' $r 200
Check-Contains 'LOGIN-002' 'Wrong password shows the invalid credentials message' $r.Body 'Invalid email or password.'

$r = Login-As 'unknown.person@giu.example' 'whatever' $adminJar
Check-LoginRejected 'LOGIN-003' 'Unknown email is rejected' $r 'Invalid email or password.'

$r = Login-As $adminEmail '' $adminJar
Check-LoginRejected 'LOGIN-004' 'Blank password is rejected' $r 'Email and password are required.'

$r = Login-As 'karim.samir@student.giu.example' $studentPass $adminJar
Check-LoginRejected 'LOGIN-005' 'Suspended account cannot log in' $r 'Account is not active'

$r = Login-As 'laila.farouk@student.giu.example' $studentPass $adminJar
Check-LoginRejected 'LOGIN-006' 'Inactive account cannot log in' $r 'Account is not active'

$r = Login-As $adminEmail $adminPass $adminJar
Check-LoginOk 'LOGIN-007' 'Admin logs in with a salted SHA-256 password' $r
Check-Location 'LOGIN-008' 'Admin login redirects to the home page' $r '/'

$r = Http-Request -Path '/' -Jar $adminJar
Check-Contains 'LOGIN-009' 'Home page shows the signed-in admin' $r.Body 'Signed in as'
Check-Contains 'LOGIN-010' 'Home page shows the Admin role' $r.Body '(Admin)'

$r = Http-Request -Path '/Admin' -Jar $adminJar
Check-Status 'LOGIN-011' 'Admin can open the admin dashboard' $r 200
Check-Contains 'LOGIN-012' 'Admin dashboard renders the management links' $r.Body 'Add Student'

$r = Http-Request -Path '/CatalogueAdmin' -Jar $adminJar
Check-Status 'LOGIN-013' 'Admin can open the academic catalogue' $r 200

$r = Http-Request -Path '/Account/RegisterAdmin' -Jar $adminJar
Check-Status 'LOGIN-014' 'A logged-in admin may open the register-admin page' $r 200

$r = Http-Request -Path '/Account/Profile' -Jar $adminJar
Check-Status 'LOGIN-015' 'Admin can open the account profile' $r 200
Check-Contains 'LOGIN-016' 'Account profile shows the admin email' $r.Body $adminEmail
Check-Contains 'LOGIN-017' 'Account profile shows admin services' $r.Body 'Admin services'

$r = Http-Request -Path '/Account/ProfilePicture' -Jar $adminJar
Check 'LOGIN-018' 'GET /Account/ProfilePicture redirects to /Account/Profile' ($r.Status -eq 302 -and $r.Location -like '/Account/Profile*') ("HTTP {0} Location '{1}'" -f $r.Status, $r.Location)

$r = Submit-Page '/Account/Profile' '/Account/Profile' @{ profilePictureUrl = '' } $adminJar
Check-Status 'LOGIN-019' 'Empty profile picture submission redirects back' $r 302
$r = Http-Request -Path '/Account/Profile' -Jar $adminJar
Check-Contains 'LOGIN-020' 'Empty profile picture shows the validation message' $r.Body 'Please provide a profile picture URL/path.'

$avatar = 'https://example.com/avatar.png'
$r = Submit-Page '/Account/Profile' '/Account/Profile' @{ profilePictureUrl = $avatar } $adminJar
Check-Status 'LOGIN-021' 'Valid profile picture submission redirects back' $r 302
$avatarDb = Sql-Scalar $httpDb "SELECT ISNULL(profile_picture, '') FROM dbo.Person WHERE person_id = $adminId;"
Check 'LOGIN-022' 'Profile picture is saved in the database' ($avatarDb -eq $avatar) ("stored: {0}" -f $avatarDb)
$r = Http-Request -Path '/Account/Profile' -Jar $adminJar
Check-Contains 'LOGIN-023' 'Profile page shows the saved picture' $r.Body $avatar

# logout / re-login round trip
$g = Http-Request -Path '/Account/Profile' -Jar $adminJar
$tok = Get-Token $g.Body
$r = Http-Request -Method POST -Path '/Account/Logout' -Jar $adminJar -Form @{ __RequestVerificationToken = $tok }
Check 'LOGIN-024' 'Logout clears the session and redirects home' ($r.Status -eq 302 -and $r.Location -eq '/') ("HTTP {0} Location '{1}'" -f $r.Status, $r.Location)
$r = Http-Request -Path '/Admin' -Jar $adminJar
Check 'LOGIN-025' 'After logout the admin area requires login again' ($r.Status -eq 302 -and $r.Location -like '/Account/Login*') ("HTTP {0} Location '{1}'" -f $r.Status, $r.Location)
$r = Login-As $adminEmail $adminPass $adminJar
Check-LoginOk 'LOGIN-026' 'Admin can log in again after logout' $r

# ---- 10. student login and role authorisation ------------------------------
Write-Host ''
Write-Host '=== 10. Student login and role authorisation ==='
$r = Login-As 'ahmed.hassan@student.giu.example' $studentPass $studentJar
Check-LoginOk 'ROLE-001' 'Seeded student logs in with the hashed password' $r
$r = Http-Request -Path '/' -Jar $studentJar
Check-Contains 'ROLE-002' 'Student home shows the student quick links' $r.Body 'Browse opportunities'
Check-Contains 'ROLE-003' 'Student home shows the signed-in role' $r.Body '(Student)'

$roleDenied = @(
    @('/Admin', 'admin dashboard'),
    @('/Admin/AddStudent', 'add student'),
    @('/Admin/AddGiuAcademic', 'add GIU academic'),
    @('/Admin/AddPartnerProfessor', 'add partner professor'),
    @('/Admin/AddCompanyRep', 'add company representative'),
    @('/Admin/ViewPerson', 'view person'),
    @('/CatalogueAdmin', 'catalogue admin'),
    @('/CatalogueAdmin/AddProgram', 'add program'),
    @('/CatalogueAdmin/AddPartnerUniversity', 'add partner university'),
    @('/Courses/Create', 'create course'),
    @('/Account/RegisterAdmin', 'register admin')
)
$i = 0
foreach ($entry in $roleDenied) {
    $i++
    $resp = Http-Request -Path $entry[0] -Jar $studentJar
    Check ('ROLE-{0:D3}' -f (3 + $i)) ("Student is forbidden from {0}" -f $entry[1]) ($resp.Status -eq 403) ("HTTP {0}" -f $resp.Status)
}

$r = Http-Request -Path '/Courses' -Jar $studentJar
Check-Status 'ROLE-020' 'Student can browse the course catalogue' $r 200
Check-NotContains 'ROLE-021' 'Student catalogue has no Add course button' $r.Body 'Add course'

$r = Http-Request -Path '/Opportunities' -Jar $studentJar
Check 'ROLE-022' 'Student /Opportunities redirects to StudentApplications' ($r.Status -eq 302 -and $r.Location -like '/StudentApplications*') ("HTTP {0} Location '{1}'" -f $r.Status, $r.Location)
$r = Http-Request -Path '/Opportunities/Details/1' -Jar $studentJar
Check 'ROLE-023' 'Student opportunity details redirect to student details' ($r.Status -eq 302 -and $r.Location -like '/StudentApplications/Details/1*') ("HTTP {0} Location '{1}'" -f $r.Status, $r.Location)

$r = Http-Request -Path '/Opportunities/Create' -Jar $studentJar
Check-ForbiddenIntended 'ROLE-024' 'Student is intended to be forbidden from creating opportunities' $r

# ---- 11. Admin: Add Student ------------------------------------------------
Write-Host ''
Write-Host '=== 11. Admin Add Student ==='
$r = Http-Request -Path '/Admin/AddStudent' -Jar $adminJar
Check-Status 'STU-001' 'Admin can open the Add Student form' $r 200
Check-Contains 'STU-002' 'Add Student form offers an unset language option' $r.Body 'Not set'
Check-Contains 'STU-003' 'Add Student form lists degree programs' $r.Body '(Bachelor)'
Check-Contains 'STU-004' 'Add Student form has the CV field' $r.Body 'CV link or file path'

$baseStudent = @{
    FullName = 'Test Student'
    Email = $newStudentEmail
    Phone = '+20 100 000 0101'
    StudentNo = $newStudentNo
    CurrentSemester = '3'
    Gpa = '3.25'
    LanguageLevel = 'B1'
    ProgramId = '2'
    Cv = 'cv/test_student.pdf'
    Password = $newStudentPass
}

function Invoke-AddStudent {
    param([hashtable]$Fields)
    return Submit-Page '/Admin/AddStudent' '/Admin/AddStudent' $Fields $adminJar
}

$r = Invoke-AddStudent @{ FullName = ''; Email = ''; Phone = ''; StudentNo = ''; CurrentSemester = ''; Gpa = ''; LanguageLevel = ''; ProgramId = ''; Cv = ''; Password = '' }
Check-Status 'STU-005' 'Empty Add Student submission is rejected' $r 200
Check-Contains 'STU-006' 'Missing full name is reported' $r.Body 'Full name is required.'
Check-Contains 'STU-007' 'Missing email is reported' $r.Body 'Email is required.'
Check-Contains 'STU-008' 'Missing password is reported' $r.Body 'Password is required.'

$bad = @{} + $baseStudent; $bad.Email = 'not-an-email'
$r = Invoke-AddStudent $bad
Check-Status 'STU-009' 'Invalid student email is rejected' $r 200
Check-Contains 'STU-010' 'Invalid email message is shown' $r.Body 'Enter a valid email address.'

$bad = @{} + $baseStudent; $bad.CurrentSemester = '0'
$r = Invoke-AddStudent $bad
Check-Contains 'STU-011' 'Semester 0 is rejected' $r.Body 'Current semester must be a number between 1 and 20.'

$bad = @{} + $baseStudent; $bad.CurrentSemester = '21'
$r = Invoke-AddStudent $bad
Check-Contains 'STU-012' 'Semester 21 is rejected' $r.Body 'Current semester must be a number between 1 and 20.'

$bad = @{} + $baseStudent; $bad.Gpa = '5.50'
$r = Invoke-AddStudent $bad
Check-Contains 'STU-013' 'GPA above 5 is rejected' $r.Body 'GPA must be between 0 and 5.'

$bad = @{} + $baseStudent; $bad.Gpa = '-0.50'
$r = Invoke-AddStudent $bad
Check-Contains 'STU-014' 'Negative GPA is rejected' $r.Body 'GPA must be between 0 and 5.'

$bad = @{} + $baseStudent; $bad.LanguageLevel = 'Z9'
$r = Invoke-AddStudent $bad
Check-Contains 'STU-015' 'Unknown language level is rejected' $r.Body 'Choose a language level from the list (A1 to C2), or leave it as Not set.'

$bad = @{} + $baseStudent; $bad.ProgramId = '9999'
$r = Invoke-AddStudent $bad
Check-Contains 'STU-016' 'Nonexistent program is rejected' $r.Body 'The selected program does not exist. Choose a program from the list.'

$badCvs = @('\\server\share\cv.pdf', 'C:/cv.pdf', 'javascript:alert(1)', '/var/cv.pdf', 'cv\my_cv.pdf')
$ci = 0
foreach ($cv in $badCvs) {
    $ci++
    $bad = @{} + $baseStudent; $bad.Cv = $cv
    $r = Invoke-AddStudent $bad
    Check ('STU-{0:D3}' -f (16 + $ci)) ("Invalid CV reference is rejected: {0}" -f $cv) ($r.Status -eq 200 -and $r.Body -like '*Enter the CV as an http(s) link or a relative file path*') ("HTTP {0}; body {1}" -f $r.Status, (Shorten $r.Body 160))
}
$bad = @{} + $baseStudent; $bad.Cv = ('a' * 301)
$r = Invoke-AddStudent $bad
Check-Contains 'STU-022' 'Over-long CV reference is rejected' $r.Body 'The CV link or path can be at most 300 characters.'

$bad = @{} + $baseStudent; $bad.FullName = "Test $([char]0x5F20)$([char]0x4E09)"
$r = Invoke-AddStudent $bad
Check-Status 'STU-023' 'Non-Latin student name is rejected' $r 200
Check-Contains 'STU-024' 'Non-Latin text explains the VARCHAR limitation' $r.Body 'contains characters that this system cannot store'

$bad = @{} + $baseStudent; $bad.Email = 'ahmed.hassan@student.giu.example'
$r = Invoke-AddStudent $bad
Check-Contains 'STU-025' 'Duplicate email is rejected' $r.Body 'An account with this email already exists.'

$bad = @{} + $baseStudent; $bad.StudentNo = '25-1001'
$r = Invoke-AddStudent $bad
Check-Contains 'STU-026' 'Duplicate student number is rejected' $r.Body 'A student with this student number already exists.'

$beforePeople = [int](Sql-Scalar $httpDb "SELECT COUNT(*) FROM dbo.Person;")
$r = Invoke-AddStudent $baseStudent
Check-Status 'STU-027' 'Valid Add Student redirects to the admin dashboard' $r 302
Check-Location 'STU-028' 'Valid Add Student redirects to /Admin' $r '/Admin'
$afterPeople = [int](Sql-Scalar $httpDb "SELECT COUNT(*) FROM dbo.Person;")
Check 'STU-029' 'Exactly one person row was added' (($afterPeople - $beforePeople) -eq 1) ("before {0}, after {1}" -f $beforePeople, $afterPeople)

$newId = Sql-Scalar $httpDb "SELECT person_id FROM dbo.Person WHERE email = '$newStudentEmail';"
Check 'STU-030' 'New student person row exists with the posted data' ($newId -match '^\d+$') ("person_id: {0}" -f $newId)
$newHash = Sql-Scalar $httpDb "SELECT LEN([password]) FROM dbo.Person WHERE person_id = $newId;"
Check 'STU-031' 'Add Student hashes the password (length 97)' ($newHash -eq '97') ("length: {0}" -f $newHash)
$newStudentRow = Sql-Scalar $httpDb "SELECT CONCAT(student_no, '|', current_semester, '|', CONVERT(varchar(10), gpa), '|', language_level, '|', cv, '|', program_id, '|', (SELECT account_status FROM dbo.Person WHERE person_id = $newId)) FROM dbo.Student WHERE person_id = $newId;"
Check 'STU-032' 'New student row stores semester, GPA, language, CV, program and Active status' ($newStudentRow -eq ("$newStudentNo|3|3.25|B1|cv/test_student.pdf|2|Active")) ("stored: {0}" -f $newStudentRow)

# CV trimming / empty CV -> NULL
$trimEmail = "trim.cv.$runTag@giu.example"
$trimForm = @{} + $baseStudent
$trimForm.Email = $trimEmail
$trimForm.StudentNo = "T-TRIM-$runTag"
$trimForm.Cv = '   https://example.com/cv.pdf   '
$r = Invoke-AddStudent $trimForm
Check-Status 'STU-033' 'Add Student accepts a valid absolute CV URL' $r 302
$trimId = Sql-Scalar $httpDb "SELECT person_id FROM dbo.Person WHERE email = '$trimEmail';"
$trimCv = Sql-Scalar $httpDb "SELECT ISNULL(cv, '<NULL>') FROM dbo.Student WHERE person_id = $trimId;"
Check 'STU-034' 'CV reference is trimmed before storage' ($trimCv -eq 'https://example.com/cv.pdf') ("stored: {0}" -f $trimCv)

$nullEmail = "null.cv.$runTag@giu.example"
$nullForm = @{} + $baseStudent
$nullForm.Email = $nullEmail
$nullForm.StudentNo = "T-NULL-$runTag"
$nullForm.Cv = '   '
$r = Invoke-AddStudent $nullForm
Check-Status 'STU-035' 'Add Student accepts a blank CV' $r 302
$nullId = Sql-Scalar $httpDb "SELECT person_id FROM dbo.Person WHERE email = '$nullEmail';"
$nullCv = Sql-Scalar $httpDb "SELECT CASE WHEN cv IS NULL THEN '<NULL>' ELSE cv END FROM dbo.Student WHERE person_id = $nullId;"
Check 'STU-036' 'Blank CV is stored as NULL' ($nullCv -eq '<NULL>') ("stored: {0}" -f $nullCv)

# student-number NULL edge case (only one NULL allowed by the unique constraint)
$nullNo1 = "nulno1.$runTag@giu.example"
$f1 = @{} + $baseStudent
$f1.Email = $nullNo1; $f1.StudentNo = ''; $f1.ProgramId = ''; $f1.LanguageLevel = ''; $f1.Cv = ''; $f1.CurrentSemester = ''; $f1.Gpa = ''
$r = Invoke-AddStudent $f1
Check 'STU-037' 'First student without a student number can be created' ($r.Status -eq 302) ("HTTP {0}; body {1}" -f $r.Status, (Shorten $r.Body 240))
$nullNo1Id = Sql-Scalar $httpDb "SELECT person_id FROM dbo.Person WHERE email = '$nullNo1';"
$nullNo1Values = Sql-Scalar $httpDb "SELECT CONCAT(ISNULL(student_no,'<NULL>'), '|', ISNULL(CONVERT(varchar(10), current_semester),'<NULL>'), '|', ISNULL(language_level,'<NULL>'), '|', ISNULL(cv,'<NULL>'), '|', ISNULL(CONVERT(varchar(10), program_id),'<NULL>')) FROM dbo.Student WHERE person_id = $nullNo1Id;"
Check 'STU-038' 'Omitted optional academic fields are stored as NULL' ($nullNo1Values -eq '<NULL>|<NULL>|<NULL>|<NULL>|<NULL>') ("stored: {0}" -f $nullNo1Values)

$nullNo2 = "nulno2.$runTag@giu.example"
$f2 = @{} + $baseStudent
$f2.Email = $nullNo2; $f2.StudentNo = ''
$r = Invoke-AddStudent $f2
Check 'STU-039' 'Second student without a student number is rejected clearly' ($r.Status -eq 200 -and $r.Body -like '*without a student number already exists*') ("HTTP {0}; body {1}" -f $r.Status, (Shorten $r.Body 220))

# login as the newly added student
$r = Login-As $newStudentEmail $newStudentPass $studentJar
Check-LoginOk 'STU-040' 'Newly created student can log in' $r
$r = Http-Request -Path '/StudentProfile' -Jar $studentJar
Check-Status 'STU-041' 'Newly created student can open their profile' $r 200
Check-Contains 'STU-042' 'New student profile shows the posted name' $r.Body 'Test Student'

# =============================================================================
# PART 4 - Admin academic/professor/company accounts, person management,
#          catalogue admin (programs, partner universities), courses
# =============================================================================

$giuEmail     = "giu.academic.$runTag@giu.example"
$giuPass      = 'GiuPass!23'
$ppEmail      = "partner.prof.$runTag@giu.example"
$ppPass       = 'PartnerPass!23'
$companyEmail = "company.rep.$runTag@giu.example"
$companyPass  = 'CompanyPass!23'

# ---- 12. Admin: Add GIU Academic -------------------------------------------
Write-Host ''
Write-Host '=== 12. Admin Add GIU Academic ==='
$r = Http-Request -Path '/Admin/AddGiuAcademic' -Jar $adminJar
Check-Status 'GIU-001' 'Admin can open the Add GIU Academic form' $r 200
Check-Contains 'GIU-002' 'Add GIU Academic form is rendered' $r.Body 'Add GIU Academic'

$r = Submit-Page '/Admin/AddGiuAcademic' '/Admin/AddGiuAcademic' @{ fullName = 'Test GIU Academic'; email = $giuEmail; phone = '+20 100 000 0201'; academicRank = 'Associate Professor'; deptId = '2'; password = $giuPass } $adminJar
Check-Status 'GIU-003' 'Valid GIU academic creation redirects to /Admin' $r 302
Check-Location 'GIU-004' 'GIU academic redirect target is /Admin' $r '/Admin'
$giuId = Sql-Scalar $httpDb "SELECT person_id FROM dbo.Person WHERE email = '$giuEmail';"
Check 'GIU-005' 'GIU academic person row exists' ($giuId -match '^\d+$') ("person_id: {0}" -f $giuId)
$giuRole = Sql-Scalar $httpDb "SELECT CONCAT(academic_rank, '|', dept_id) FROM dbo.GIU_Academic WHERE person_id = $giuId;"
Check 'GIU-006' 'GIU academic role row stores rank and department' ($giuRole -eq 'Associate Professor|2') ("stored: {0}" -f $giuRole)
$giuStored = Sql-Scalar $httpDb "SELECT [password] FROM dbo.Person WHERE person_id = $giuId;"
Check 'GIU-007' 'AddGIUAcademic stores a salted SHA-256 hash (length 97)' ($giuStored.Length -eq 97 -and $giuStored -ne $giuPass) ("stored length: {0}" -f $giuStored.Length)

$r = Submit-Page '/Admin/AddGiuAcademic' '/Admin/AddGiuAcademic' @{ fullName = 'Duplicate GIU'; email = $giuEmail; phone = ''; academicRank = 'Professor'; deptId = '1'; password = 'AnotherPass!1' } $adminJar
Check-Status 'GIU-008' 'Duplicate GIU academic email is rejected' $r 200
Check-Contains 'GIU-009' 'Duplicate GIU academic email shows the duplicate message' $r.Body 'An account with this email already exists.'

$r = Login-As $giuEmail $giuPass $coordJar
Check-LoginOk 'GIU-010' 'New GIU academic can log in (legacy plaintext)' $r
$giuHash = Sql-Scalar $httpDb "SELECT LEN([password]) FROM dbo.Person WHERE person_id = $giuId;"
Check 'GIU-011' 'Legacy GIU academic password is upgraded to a salted hash on login' ($giuHash -eq '97') ("length: {0}" -f $giuHash)
$r = Http-Request -Path '/' -Jar $coordJar
Check-Contains 'GIU-012' 'New GIU academic resolves to the Coordinator role' $r.Body '(Coordinator)'

# ---- 13. Admin: Add Partner Professor --------------------------------------
Write-Host ''
Write-Host '=== 13. Admin Add Partner Professor ==='
$r = Http-Request -Path '/Admin/AddPartnerProfessor' -Jar $adminJar
Check-Status 'PP-001' 'Admin can open the Add Partner Professor form' $r 200
Check-Contains 'PP-002' 'Add Partner Professor form is rendered' $r.Body 'Add Partner Professor'

$r = Submit-Page '/Admin/AddPartnerProfessor' '/Admin/AddPartnerProfessor' @{ fullName = 'Test Partner Professor'; email = $ppEmail; phone = '+49 30 000 0202'; title = 'Professor'; pdeptId = '5'; password = $ppPass } $adminJar
Check-Status 'PP-003' 'Valid partner professor creation redirects to /Admin' $r 302
$ppId = Sql-Scalar $httpDb "SELECT person_id FROM dbo.Person WHERE email = '$ppEmail';"
$ppRow = Sql-Scalar $httpDb "SELECT CONCAT(title, '|', pdept_id) FROM dbo.Partner_Professor WHERE person_id = $ppId;"
Check 'PP-004' 'Partner professor role row stores title and department' ($ppRow -eq 'Professor|5') ("stored: {0}" -f $ppRow)
$ppStored = Sql-Scalar $httpDb "SELECT [password] FROM dbo.Person WHERE person_id = $ppId;"
Check 'PP-005' 'AddPartnerProfessor stores a salted SHA-256 hash (length 97)' ($ppStored.Length -eq 97 -and $ppStored -ne $ppPass) ("stored length: {0}" -f $ppStored.Length)

$r = Submit-Page '/Admin/AddPartnerProfessor' '/Admin/AddPartnerProfessor' @{ fullName = 'Duplicate PP'; email = $ppEmail; phone = ''; title = 'Dr.'; pdeptId = '1'; password = 'AnotherPass!1' } $adminJar
Check-Status 'PP-006' 'Duplicate partner professor email is rejected' $r 200
Check-Contains 'PP-007' 'Duplicate partner professor message is shown' $r.Body 'An account with this email already exists.'

$r = Login-As $ppEmail $ppPass $partnerJar
Check-LoginOk 'PP-008' 'New partner professor can log in' $r
$ppHash = Sql-Scalar $httpDb "SELECT LEN([password]) FROM dbo.Person WHERE person_id = $ppId;"
Check 'PP-009' 'Partner professor password is upgraded on login' ($ppHash -eq '97') ("length: {0}" -f $ppHash)
$r = Http-Request -Path '/' -Jar $partnerJar
Check-Contains 'PP-010' 'Partner professor resolves to the PartnerProfessor role' $r.Body 'PartnerProfessor'

# ---- 14. Admin: Add Company Representative ---------------------------------
Write-Host ''
Write-Host '=== 14. Admin Add Company Representative ==='
$r = Http-Request -Path '/Admin/AddCompanyRep' -Jar $adminJar
Check-Status 'CR-001' 'Admin can open the Add Company Representative form' $r 200
Check-Contains 'CR-002' 'Add Company Representative form is rendered' $r.Body 'Add Company Representative'

$r = Submit-Page '/Admin/AddCompanyRep' '/Admin/AddCompanyRep' @{ fullName = 'Test Company Rep'; email = $companyEmail; phone = '+49 89 000 0203'; companyName = 'Test Industries GmbH'; sector = 'Automotive'; position = 'Innovation Lead'; location = 'Munich'; password = $companyPass } $adminJar
Check-Status 'CR-003' 'Valid company representative creation redirects to /Admin' $r 302
$companyId = Sql-Scalar $httpDb "SELECT person_id FROM dbo.Person WHERE email = '$companyEmail';"
$companyRow = Sql-Scalar $httpDb "SELECT CONCAT(company_name, '|', sector, '|', position, '|', location) FROM dbo.Company_Rep WHERE person_id = $companyId;"
Check 'CR-004' 'Company representative row stores company details' ($companyRow -eq 'Test Industries GmbH|Automotive|Innovation Lead|Munich') ("stored: {0}" -f $companyRow)
$companyStored = Sql-Scalar $httpDb "SELECT [password] FROM dbo.Person WHERE person_id = $companyId;"
Check 'CR-005' 'AddCompanyRep stores a salted SHA-256 hash (length 97)' ($companyStored.Length -eq 97 -and $companyStored -ne $companyPass) ("stored length: {0}" -f $companyStored.Length)

$r = Submit-Page '/Admin/AddCompanyRep' '/Admin/AddCompanyRep' @{ fullName = 'Duplicate CR'; email = $companyEmail; phone = ''; companyName = 'Other'; sector = 'IT'; position = 'Rep'; location = 'Berlin'; password = 'AnotherPass!1' } $adminJar
Check-Status 'CR-006' 'Duplicate company representative email is rejected' $r 200
Check-Contains 'CR-007' 'Duplicate company representative message is shown' $r.Body 'An account with this email already exists.'

$r = Login-As $companyEmail $companyPass $companyJar
Check-LoginOk 'CR-008' 'New company representative can log in' $r
$companyHash = Sql-Scalar $httpDb "SELECT LEN([password]) FROM dbo.Person WHERE person_id = $companyId;"
Check 'CR-009' 'Company representative password is upgraded on login' ($companyHash -eq '97') ("length: {0}" -f $companyHash)
$r = Http-Request -Path '/' -Jar $companyJar
Check-Contains 'CR-010' 'Company representative resolves to the CompanyRep role' $r.Body 'CompanyRep'

# ---- 15. Admin: ViewPerson and UpdateAccountStatus --------------------------
Write-Host ''
Write-Host '=== 15. Admin ViewPerson / account status ==='
$r = Http-Request -Path '/Admin/ViewPerson?personId=1' -Jar $adminJar
Check-Status 'VP-001' 'Admin can view an existing person' $r 200
Check-Contains 'VP-002' 'Person view shows the person name' $r.Body 'Ahmed Hassan'
Check-Contains 'VP-003' 'Person view shows the resolved Student role' $r.Body 'Student'
Check-Contains 'VP-004' 'Person view offers the account status update form' $r.Body 'Update Account Status'

$r = Http-Request -Path '/Admin/ViewPerson?personId=99999' -Jar $adminJar
Check-Status 'VP-005' 'Viewing a missing person renders the page' $r 200
Check-Contains 'VP-006' 'Missing person shows a clear message' $r.Body 'Person not found.'

$r = Submit-Page '/Admin/ViewPerson?personId=1' '/Admin/UpdateAccountStatus' @{ personId = '1'; accountStatus = 'Suspended' } $adminJar
Check-Status 'VP-007' 'Updating account status redirects' $r 302
Check-Location 'VP-008' 'Account status redirects back to the person page' $r '/Admin/ViewPerson'
$status1 = Sql-Scalar $httpDb "SELECT account_status FROM dbo.Person WHERE person_id = 1;"
Check 'VP-009' 'Suspending a person updates the database' ($status1 -eq 'Suspended') ("stored: {0}" -f $status1)

$r = Login-As 'ahmed.hassan@student.giu.example' $studentPass (New-Jar 'suspended-check')
Check-LoginRejected 'VP-010' 'Suspended student can no longer log in' $r 'Account is not active'

$r = Submit-Page '/Admin/ViewPerson?personId=1' '/Admin/UpdateAccountStatus' @{ personId = '1'; accountStatus = 'Active' } $adminJar
Check-Status 'VP-011' 'Reactivating account status redirects' $r 302
$status1 = Sql-Scalar $httpDb "SELECT account_status FROM dbo.Person WHERE person_id = 1;"
Check 'VP-012' 'Reactivating a person updates the database' ($status1 -eq 'Active') ("stored: {0}" -f $status1)

$r = Login-As 'ahmed.hassan@student.giu.example' $studentPass $studentJar
Check-LoginOk 'VP-013' 'Reactivated student can log in again' $r

$r = Submit-Page '/Admin/ViewPerson?personId=99999' '/Admin/UpdateAccountStatus' @{ personId = '99999'; accountStatus = 'Active' } $adminJar
Check-Status 'VP-014' 'Updating a missing person redirects' $r 302
$r = Http-Request -Path '/Admin/ViewPerson?personId=99999' -Jar $adminJar
Check-Contains 'VP-015' 'Missing person update reports Person not found' $r.Body 'Person not found.'

# ---- 16. Catalogue admin: program ------------------------------------------
Write-Host ''
Write-Host '=== 16. CatalogueAdmin Add Program ==='
$r = Http-Request -Path '/CatalogueAdmin' -Jar $adminJar
Check-Status 'CAT-001' 'Catalogue admin index renders' $r 200
Check-Contains 'CAT-002' 'Catalogue index links Add degree program' $r.Body 'Add degree program'
Check-Contains 'CAT-003' 'Catalogue index links Add course' $r.Body 'Add course'
Check-Contains 'CAT-004' 'Catalogue index links Add partner university' $r.Body 'Add partner university'

$r = Http-Request -Path '/CatalogueAdmin/AddProgram' -Jar $adminJar
Check-Status 'CAT-005' 'Add Program form renders' $r 200
Check-Contains 'CAT-006' 'Add Program form has the degree level field' $r.Body 'Degree Level'
Check-Contains 'CAT-007' 'Add Program form lists departments' $r.Body 'Computer Science'

function Invoke-AddProgram {
    param([hashtable]$Fields)
    return Submit-Page '/CatalogueAdmin/AddProgram' '/CatalogueAdmin/AddProgram' $Fields $adminJar
}

$baseProgram = @{ Name = "Test Programme $runTag"; DegreeLevel = 'Master'; TotalCreditHours = '120'; Description = 'Test programme description'; DeptId = '5' }
$r = Invoke-AddProgram @{ Name = ''; DegreeLevel = ''; TotalCreditHours = '0'; Description = ''; DeptId = '' }
Check-Status 'CAT-008' 'Empty Add Program submission is rejected' $r 200
Check-Contains 'CAT-009' 'Missing program name is reported' $r.Body 'Program name is required.'
Check-Contains 'CAT-010' 'Missing degree level is reported' $r.Body 'Degree level is required.'
Check-Contains 'CAT-011' 'Missing department is reported' $r.Body 'Please choose a department.'

$bad = @{} + $baseProgram; $bad.DegreeLevel = 'Diploma'
$r = Invoke-AddProgram $bad
Check-Contains 'CAT-012' 'Invalid degree level is rejected' $r.Body 'Choose a degree level from the list (Bachelor, Master or PhD).'

$bad = @{} + $baseProgram; $bad.TotalCreditHours = '0'
$r = Invoke-AddProgram $bad
Check-Contains 'CAT-013' 'Zero credit hours are rejected' $r.Body 'Total credit hours must be between 1 and 1000.'

$bad = @{} + $baseProgram; $bad.TotalCreditHours = '1001'
$r = Invoke-AddProgram $bad
Check-Contains 'CAT-014' 'Over-limit credit hours are rejected' $r.Body 'Total credit hours must be between 1 and 1000.'

$bad = @{} + $baseProgram; $bad.DeptId = '9999'
$r = Invoke-AddProgram $bad
Check-Contains 'CAT-015' 'Nonexistent department is rejected' $r.Body 'The selected department does not exist. Choose a department from the list.'

$bad = @{} + $baseProgram; $bad.Name = 'BSc Computer Science'; $bad.DeptId = '1'
$r = Invoke-AddProgram $bad
Check-Contains 'CAT-016' 'Duplicate program name in a department is rejected' $r.Body 'This department already has a program with that name.'

$bad = @{} + $baseProgram; $bad.Name = "Test $([char]0x5F20)$([char]0x4E09)"
$r = Invoke-AddProgram $bad
Check-Contains 'CAT-017' 'Non-Latin program name is rejected' $r.Body 'contains characters that this system cannot store'

$beforePrograms = [int](Sql-Scalar $httpDb "SELECT COUNT(*) FROM dbo.Program;")
$r = Invoke-AddProgram $baseProgram
Check-Status 'CAT-018' 'Valid program creation redirects back to the form' $r 302
Check-Location 'CAT-019' 'Program creation redirects to AddProgram' $r '/CatalogueAdmin/AddProgram'
$afterPrograms = [int](Sql-Scalar $httpDb "SELECT COUNT(*) FROM dbo.Program;")
Check 'CAT-020' 'Exactly one program row was added' (($afterPrograms - $beforePrograms) -eq 1) ("before {0}, after {1}" -f $beforePrograms, $afterPrograms)
$programRow = Sql-Scalar $httpDb "SELECT CONCAT(name, '|', degree_level, '|', total_credit_hours, '|', description, '|', dept_id) FROM dbo.Program WHERE name = 'Test Programme $runTag';"
Check 'CAT-021' 'Program row stores all posted values' ($programRow -eq "Test Programme $runTag|Master|120|Test programme description|5") ("stored: {0}" -f $programRow)

$r = Invoke-AddProgram $baseProgram
Check-Status 'CAT-022' 'Duplicate program creation is rejected on a second attempt' $r 200
Check-Contains 'CAT-023' 'Second duplicate program attempt shows the duplicate message' $r.Body 'This department already has a program with that name.'

# ---- 17. Catalogue admin: partner university -------------------------------
Write-Host ''
Write-Host '=== 17. CatalogueAdmin Add Partner University ==='
$r = Http-Request -Path '/CatalogueAdmin/AddPartnerUniversity' -Jar $adminJar
Check-Status 'UNI-001' 'Add Partner University form renders' $r 200
Check-Contains 'UNI-002' 'Add Partner University form has the status field' $r.Body 'Partnership Status'
Check-Contains 'UNI-003' 'Add Partner University form lists status options' $r.Body 'Pending'

function Invoke-AddUniversity {
    param([hashtable]$Fields)
    return Submit-Page '/CatalogueAdmin/AddPartnerUniversity' '/CatalogueAdmin/AddPartnerUniversity' $Fields $adminJar
}

$baseUni = @{ Name = "Test University $runTag"; Country = 'Germany'; City = 'Testville'; Description = 'Test partner university'; PartnershipStatus = 'Pending'; ContactInfo = 'partner@test.example' }
$r = Invoke-AddUniversity @{ Name = ''; Country = ''; City = ''; Description = ''; PartnershipStatus = ''; ContactInfo = '' }
Check-Status 'UNI-004' 'Empty partner university submission is rejected' $r 200
Check-Contains 'UNI-005' 'Missing university name is reported' $r.Body 'University name is required.'
Check-Contains 'UNI-006' 'Missing country is reported' $r.Body 'Country is required.'
Check-Contains 'UNI-007' 'Missing city is reported' $r.Body 'City is required.'

$bad = @{} + $baseUni; $bad.PartnershipStatus = 'Unknown'
$r = Invoke-AddUniversity $bad
Check-Contains 'UNI-008' 'Invalid partnership status is rejected' $r.Body 'Choose a partnership status from the list (Active, Pending or Inactive).'

$bad = @{} + $baseUni; $bad.Name = 'German International University'; $bad.Country = 'Egypt'
$r = Invoke-AddUniversity $bad
Check-Contains 'UNI-009' 'Duplicate university name/country is rejected' $r.Body 'A university with that name already exists in that country.'

$bad = @{} + $baseUni; $bad.City = "Test$([char]0x5F20)"
$r = Invoke-AddUniversity $bad
Check-Contains 'UNI-010' 'Non-Latin university city is rejected' $r.Body 'contains characters that this system cannot store'

$beforeUnis = [int](Sql-Scalar $httpDb "SELECT COUNT(*) FROM dbo.University;")
$r = Invoke-AddUniversity $baseUni
Check-Status 'UNI-011' 'Valid partner university creation redirects back to the form' $r 302
Check-Location 'UNI-012' 'Partner university creation redirects to AddPartnerUniversity' $r '/CatalogueAdmin/AddPartnerUniversity'
$afterUnis = [int](Sql-Scalar $httpDb "SELECT COUNT(*) FROM dbo.University;")
Check 'UNI-013' 'Exactly one university row was added' (($afterUnis - $beforeUnis) -eq 1) ("before {0}, after {1}" -f $beforeUnis, $afterUnis)
$uniId = Sql-Scalar $httpDb "SELECT uni_id FROM dbo.University WHERE name = 'Test University $runTag';"
$uniRow = Sql-Scalar $httpDb "SELECT CONCAT(u.name, '|', u.country, '|', u.city, '|', u.description, '|', p.partnership_status, '|', p.contact_info) FROM dbo.University u JOIN dbo.Partner_University p ON p.uni_id = u.uni_id WHERE u.uni_id = $uniId;"
Check 'UNI-014' 'University and Partner_University rows store all posted values' ($uniRow -eq "Test University $runTag|Germany|Testville|Test partner university|Pending|partner@test.example") ("stored: {0}" -f $uniRow)

$r = Invoke-AddUniversity $baseUni
Check-Status 'UNI-015' 'Duplicate partner university creation is rejected on a second attempt' $r 200
Check-Contains 'UNI-016' 'Second duplicate university attempt shows the duplicate message' $r.Body 'A university with that name already exists in that country.'

# ---- 18. Courses -----------------------------------------------------------
Write-Host ''
Write-Host '=== 18. Courses ==='
$r = Http-Request -Path '/Courses' -Jar $adminJar
Check-Status 'CRS-001' 'Admin can browse the course catalogue' $r 200
Check-Contains 'CRS-002' 'Course catalogue shows the All courses panel' $r.Body 'All courses'
Check-Contains 'CRS-003' 'Course catalogue shows the course count' $r.Body '12 courses'
Check-Contains 'CRS-004' 'Admin course catalogue offers Add course' $r.Body 'Add course'

$r = Http-Request -Path '/Courses/Details/1' -Jar $adminJar
Check-Status 'CRS-005' 'Course details page renders' $r 200
Check-Contains 'CRS-006' 'Course details shows the course code' $r.Body 'CSEN101'
Check-Contains 'CRS-007' 'Course details shows the course title' $r.Body 'Introduction to Programming'
Check-Contains 'CRS-008' 'Course details shows credit hours' $r.Body 'Credit hours'
Check-Contains 'CRS-009' 'Course details shows the level' $r.Body 'Level'
Check-Contains 'CRS-010' 'Course details shows the program' $r.Body 'Program'

$r = Http-Request -Path '/Courses/Details/999' -Jar $adminJar
Check-Status 'CRS-011' 'Unknown course details returns 404' $r 404
$r = Http-Request -Path '/Courses/Details' -Jar $adminJar
Check-Status 'CRS-012' 'Course details without an id returns 404' $r 404

$r = Http-Request -Path '/Courses/Create' -Jar $adminJar
Check-Status 'CRS-013' 'Admin can open the Add Course form' $r 200
Check-Contains 'CRS-014' 'Add Course form is rendered' $r.Body 'Add a course'

function Invoke-AddCourse {
    param([hashtable]$Fields)
    return Submit-Page '/Courses/Create' '/Courses/Create' $Fields $adminJar
}

$baseCourse = @{ Code = "TST$runTag"; Title = "Test Course $runTag"; CreditHours = '4'; Level = '2'; ProgramId = '2' }
$r = Invoke-AddCourse @{ Code = ''; Title = ''; CreditHours = '0'; Level = '0'; ProgramId = '' }
Check-Status 'CRS-015' 'Empty Add Course submission is rejected' $r 200
Check-Contains 'CRS-016' 'Missing course code is reported' $r.Body 'Course code is required.'
Check-Contains 'CRS-017' 'Missing course title is reported' $r.Body 'Course title is required.'
Check-Contains 'CRS-018' 'Missing program is reported' $r.Body 'Please choose a program.'

$bad = @{} + $baseCourse; $bad.CreditHours = '0'
$r = Invoke-AddCourse $bad
Check-Contains 'CRS-019' 'Zero credit hours are rejected' $r.Body 'Credit hours must be between 1 and 30.'

$bad = @{} + $baseCourse; $bad.CreditHours = '31'
$r = Invoke-AddCourse $bad
Check-Contains 'CRS-020' 'Over-limit credit hours are rejected' $r.Body 'Credit hours must be between 1 and 30.'

$bad = @{} + $baseCourse; $bad.Level = '0'
$r = Invoke-AddCourse $bad
Check-Contains 'CRS-021' 'Level 0 is rejected' $r.Body 'Level must be between 1 and 10.'

$bad = @{} + $baseCourse; $bad.Level = '11'
$r = Invoke-AddCourse $bad
Check-Contains 'CRS-022' 'Level 11 is rejected' $r.Body 'Level must be between 1 and 10.'

$bad = @{} + $baseCourse; $bad.ProgramId = '9999'
$r = Invoke-AddCourse $bad
Check-Contains 'CRS-023' 'Nonexistent program is rejected for a course' $r.Body 'The selected program does not exist. Choose a program from the list.'

$bad = @{} + $baseCourse; $bad.Code = 'CSEN101'
$r = Invoke-AddCourse $bad
Check-Contains 'CRS-024' 'Duplicate course code is rejected' $r.Body 'A course with this code already exists. Use a different course code.'

$bad = @{} + $baseCourse; $bad.Title = "Test $([char]0x5F20)$([char]0x4E09)"
$r = Invoke-AddCourse $bad
Check-Contains 'CRS-025' 'Non-Latin course title is rejected' $r.Body 'contains characters that this system cannot store'

$beforeCourses = [int](Sql-Scalar $httpDb "SELECT COUNT(*) FROM dbo.Course;")
$r = Invoke-AddCourse $baseCourse
Check-Status 'CRS-026' 'Valid course creation redirects to the catalogue' $r 302
Check-Location 'CRS-027' 'Course creation redirects to /Courses' $r '/Courses'
$afterCourses = [int](Sql-Scalar $httpDb "SELECT COUNT(*) FROM dbo.Course;")
Check 'CRS-028' 'Exactly one course row was added' (($afterCourses - $beforeCourses) -eq 1) ("before {0}, after {1}" -f $beforeCourses, $afterCourses)
$courseRow = Sql-Scalar $httpDb "SELECT CONCAT(code, '|', title, '|', credit_hours, '|', level, '|', program_id) FROM dbo.Course WHERE code = 'TST$runTag';"
Check 'CRS-029' 'Course row stores all posted values' ($courseRow -eq "TST$runTag|Test Course $runTag|4|2|2") ("stored: {0}" -f $courseRow)

$r = Invoke-AddCourse $baseCourse
Check-Status 'CRS-030' 'Duplicate course creation is rejected on a second attempt' $r 200
Check-Contains 'CRS-031' 'Second duplicate course attempt shows the duplicate message' $r.Body 'A course with this code already exists. Use a different course code.'

$r = Http-Request -Path '/Courses' -Jar $adminJar
Check-Contains 'CRS-032' 'Course catalogue count reflects the added course' $r.Body '13 courses'

$r = Http-Request -Path '/Courses' -Jar $coordJar
Check-Status 'CRS-033' 'Coordinator can browse the course catalogue' $r 200
Check-NotContains 'CRS-034' 'Coordinator catalogue has no Add course button' $r.Body 'Add course'

# =============================================================================
# PART 5 - Student profile, completed courses, skills, opportunities
# =============================================================================

# studentJar was switched to the newly created student in part 3/4; go back to person 1.
$r = Login-As 'ahmed.hassan@student.giu.example' $studentPass $studentJar
Check-LoginOk 'PROF-000' 'Seeded student 1 is logged in again for profile tests' $r

# ---- 19. Student profile: view / edit --------------------------------------
Write-Host ''
Write-Host '=== 19. Student profile ==='
$r = Http-Request -Path '/StudentProfile' -Jar $studentJar
Check-Status 'PROF-001' 'Student can open their profile' $r 200
Check-Contains 'PROF-002' 'Profile shows the student name' $r.Body 'Ahmed Hassan'
Check-Contains 'PROF-003' 'Profile shows the program' $r.Body 'BSc Computer Science'
Check-Contains 'PROF-004' 'Profile shows the department' $r.Body 'Computer Science'
Check-Contains 'PROF-005' 'Profile shows the faculty' $r.Body 'Faculty of Informatics and Computer Science'
Check-Contains 'PROF-006' 'Profile shows the seeded CV path' $r.Body 'cv/ahmed_hassan.pdf'
Check-Contains 'PROF-007' 'Profile navigation links to completed courses' $r.Body 'Completed courses'

$r = Http-Request -Path '/StudentProfile/Edit' -Jar $studentJar
Check-Status 'PROF-008' 'Student can open the profile edit form' $r 200
Check-Contains 'PROF-009' 'Edit form explains current academic information' $r.Body 'current academic information'
Check-Contains 'PROF-010' 'Edit form pre-selects the seeded language level' $r.Body 'B2'

function Invoke-ProfileEdit {
    param([hashtable]$Fields)
    return Submit-Page '/StudentProfile/Edit' '/StudentProfile/Edit' $Fields $studentJar
}

$r = Invoke-ProfileEdit @{ CurrentSemester = '0'; LanguageLevel = 'B2'; Cv = 'cv/ahmed.pdf' }
Check-Status 'PROF-011' 'Semester 0 is rejected by profile edit' $r 200
Check-Contains 'PROF-012' 'Profile edit explains the semester range' $r.Body 'Current semester must be a number between 1 and 20.'

$r = Invoke-ProfileEdit @{ CurrentSemester = '21'; LanguageLevel = 'B2'; Cv = 'cv/ahmed.pdf' }
Check-Contains 'PROF-013' 'Semester 21 is rejected by profile edit' $r.Body 'Current semester must be a number between 1 and 20.'

$r = Invoke-ProfileEdit @{ CurrentSemester = '5'; LanguageLevel = ''; Cv = 'cv/ahmed.pdf' }
Check-Contains 'PROF-014' 'Missing language level is rejected' $r.Body 'Please choose a language level.'

$r = Invoke-ProfileEdit @{ CurrentSemester = '5'; LanguageLevel = 'Z9'; Cv = 'cv/ahmed.pdf' }
Check-Contains 'PROF-015' 'Unknown language level is rejected by profile edit' $r.Body 'Choose a language level from the list (A1 to C2).'

$r = Invoke-ProfileEdit @{ CurrentSemester = '5'; LanguageLevel = 'B2'; Cv = 'C:/cv.pdf' }
Check-Contains 'PROF-016' 'Invalid CV is rejected by profile edit' $r.Body 'Enter the CV as an http(s) link or a relative file path'

$r = Invoke-ProfileEdit @{ CurrentSemester = '5'; LanguageLevel = 'B2'; Cv = ('x' * 301) }
Check-Contains 'PROF-017' 'Over-long CV is rejected by profile edit' $r.Body 'The CV link or path can be at most 300 characters.'

$r = Invoke-ProfileEdit @{ CurrentSemester = '6'; LanguageLevel = 'C1'; Cv = 'https://example.com/cv.pdf' }
Check-Status 'PROF-018' 'Valid profile update redirects to the profile' $r 302
Check-Location 'PROF-019' 'Profile update redirects to /StudentProfile' $r '/StudentProfile'
$profileRow = Sql-Scalar $httpDb "SELECT CONCAT(current_semester, '|', language_level, '|', cv) FROM dbo.Student WHERE person_id = 1;"
Check 'PROF-020' 'Profile update persists semester, language level and CV' ($profileRow -eq '6|C1|https://example.com/cv.pdf') ("stored: {0}" -f $profileRow)
$r = Http-Request -Path '/StudentProfile' -Jar $studentJar
Check-Contains 'PROF-021' 'Profile renders an HTTP CV as an Open CV link' $r.Body 'Open CV'
Check-Contains 'PROF-022' 'Profile links to the stored CV URL' $r.Body 'https://example.com/cv.pdf'

$r = Invoke-ProfileEdit @{ CurrentSemester = '6'; LanguageLevel = 'C1'; Cv = '' }
Check-Status 'PROF-023' 'Clearing the CV redirects to the profile' $r 302
$clearedCv = Sql-Scalar $httpDb "SELECT CASE WHEN cv IS NULL THEN '<NULL>' ELSE cv END FROM dbo.Student WHERE person_id = 1;"
Check 'PROF-024' 'Clearing the CV stores NULL' ($clearedCv -eq '<NULL>') ("stored: {0}" -f $clearedCv)
$r = Http-Request -Path '/StudentProfile' -Jar $studentJar
Check-Contains 'PROF-025' 'Profile shows No CV added yet after clearing' $r.Body 'No CV added yet'

# restore a relative CV for later checks
$r = Invoke-ProfileEdit @{ CurrentSemester = '5'; LanguageLevel = 'B2'; Cv = 'cv/ahmed_hassan.pdf' }
Check-Status 'PROF-026' 'Profile CV can be restored to a relative path' $r 302

# ---- 20. Completed courses and eligibility impact --------------------------
Write-Host ''
Write-Host '=== 20. Completed courses ==='
$r = Http-Request -Path '/StudentProfile/CompletedCourses' -Jar $studentJar
Check-Status 'CC-001' 'Student can open completed courses' $r 200
Check-Contains 'CC-002' 'Completed courses lists the seeded course 1' $r.Body 'CSEN101'
Check-Contains 'CC-003' 'Completed courses lists the seeded course 2' $r.Body 'CSEN201'
Check-Contains 'CC-004' 'Completed courses shows the seed count' $r.Body '2 courses'
Check-Contains 'CC-005' 'Completed courses has an add form' $r.Body 'Add a completed course'

$r = Submit-Page '/StudentProfile/CompletedCourses' '/StudentProfile/AddCompletedCourse' @{ courseId = '1' } $studentJar
Check-Status 'CC-006' 'Adding an already completed course redirects back' $r 302
$r = Http-Request -Path '/StudentProfile/CompletedCourses' -Jar $studentJar
Check-Contains 'CC-007' 'Duplicate completed course shows the duplicate message' $r.Body 'You have already recorded this course as completed.'

$r = Submit-Page '/StudentProfile/CompletedCourses' '/StudentProfile/AddCompletedCourse' @{ courseId = '9999' } $studentJar
Check-Status 'CC-008' 'Adding a nonexistent course redirects back' $r 302
$r = Http-Request -Path '/StudentProfile/CompletedCourses' -Jar $studentJar
Check-Contains 'CC-009' 'Nonexistent course shows the invalid reference message' $r.Body 'That course does not exist.'

$r = Submit-Page '/StudentProfile/CompletedCourses' '/StudentProfile/AddCompletedCourse' @{ courseId = '3' } $studentJar
Check-Status 'CC-010' 'Adding a new completed course redirects back' $r 302
$ccRow = Sql-Scalar $httpDb "SELECT COUNT(*) FROM dbo.Completed_Course WHERE student_id = 1 AND course_id = 3;"
Check 'CC-011' 'Completed course row was inserted' ($ccRow -eq '1') ("rows: {0}" -f $ccRow)
$r = Http-Request -Path '/StudentProfile/CompletedCourses' -Jar $studentJar
Check-Contains 'CC-012' 'Completed courses page now lists course 3' $r.Body 'CSEN301'
Check-Contains 'CC-013' 'Completed courses page updates the count' $r.Body '3 courses'

$ccElig = Sql-Scalar $httpDb "SELECT dbo.CheckEligibility(1, 2);"
Check 'CC-014' 'Adding CSEN301 makes the student eligible for opportunity 2' ($ccElig -eq '1') ("CheckEligibility(1,2): {0}" -f $ccElig)
$r = Http-Request -Path '/StudentApplications/Eligible' -Jar $studentJar
Check-Contains 'CC-015' 'Eligible list now includes the newly unlocked opportunity 2' $r.Body 'Scalable Graph Databases for Big Data'

$r = Submit-Page '/StudentProfile/CompletedCourses' '/StudentProfile/AddCompletedCourse' @{ courseId = '3' } $studentJar
Check-Status 'CC-016' 'Re-adding the same completed course redirects back' $r 302
$r = Http-Request -Path '/StudentProfile/CompletedCourses' -Jar $studentJar
Check-Contains 'CC-017' 'Re-adding the same course shows the duplicate message' $r.Body 'You have already recorded this course as completed.'

# ---- 21. Skills and eligibility impact ------------------------------------
Write-Host ''
Write-Host '=== 21. Skills ==='
$r = Http-Request -Path '/StudentProfile/Skills' -Jar $studentJar
Check-Status 'SK-001' 'Student can open the skills page' $r 200
Check-Contains 'SK-002' 'Skills page lists the seeded Python skill' $r.Body 'Python Programming'
Check-Contains 'SK-003' 'Skills page lists the seeded SQL skill' $r.Body 'SQL'
Check-Contains 'SK-004' 'Skills page shows the seed count' $r.Body '2 skills'

$r = Submit-Page '/StudentProfile/Skills' '/StudentProfile/AddSkill' @{ skillId = '1' } $studentJar
Check-Status 'SK-005' 'Adding an existing skill redirects back' $r 302
$r = Http-Request -Path '/StudentProfile/Skills' -Jar $studentJar
Check-Contains 'SK-006' 'Duplicate skill shows the duplicate message' $r.Body 'You have already added this skill.'

$r = Submit-Page '/StudentProfile/Skills' '/StudentProfile/AddSkill' @{ skillId = '9999' } $studentJar
Check-Status 'SK-007' 'Adding a nonexistent skill redirects back' $r 302
$r = Http-Request -Path '/StudentProfile/Skills' -Jar $studentJar
Check-Contains 'SK-008' 'Nonexistent skill shows the invalid reference message' $r.Body 'That skill does not exist.'

$r = Submit-Page '/StudentProfile/Skills' '/StudentProfile/AddSkill' @{ skillId = '3' } $studentJar
Check-Status 'SK-009' 'Adding a new skill redirects back' $r 302
$skillRow = Sql-Scalar $httpDb "SELECT COUNT(*) FROM dbo.Student_Skill WHERE student_id = 1 AND skill_id = 3;"
Check 'SK-010' 'Skill row was inserted' ($skillRow -eq '1') ("rows: {0}" -f $skillRow)
$r = Http-Request -Path '/StudentProfile/Skills' -Jar $studentJar
Check-Contains 'SK-011' 'Skills page now lists Java Programming' $r.Body 'Java Programming'
Check-Contains 'SK-012' 'Skills page updates the count' $r.Body '3 skills'

$r = Submit-Page '/StudentProfile/Skills' '/StudentProfile/AddSkill' @{ skillId = '5' } $studentJar
Check-Status 'SK-013' 'Adding the final required skill redirects back' $r 302
$opp1Elig = Sql-Scalar $httpDb "SELECT dbo.CheckEligibility(1, 1);"
Check 'SK-014' 'Adding Machine Learning Basics makes the student eligible for opportunity 1' ($opp1Elig -eq '1') ("CheckEligibility(1,1): {0}" -f $opp1Elig)
$r = Http-Request -Path '/StudentApplications/Eligible' -Jar $studentJar
Check-Contains 'SK-015' 'Eligible list now includes opportunity 1' $r.Body 'Deep Learning for Medical Image Segmentation'
$opp8Elig = Sql-Scalar $httpDb "SELECT dbo.CheckEligibility(1, 8);"
Check 'SK-016' 'Opportunity 8 becomes eligible once its prerequisite courses and skill are added' ($opp8Elig -eq '1') ("CheckEligibility(1,8): {0}" -f $opp8Elig)

# non-student access to student-only pages
$r = Http-Request -Path '/StudentProfile' -Jar $adminJar
Check-Status 'PROF-027' 'Admin is forbidden from the student profile' $r 403
$r = Http-Request -Path '/StudentProfile/Edit' -Jar $adminJar
Check-Status 'PROF-028' 'Admin is forbidden from editing a student profile' $r 403
$r = Http-Request -Path '/StudentProfile/CompletedCourses' -Jar $adminJar
Check-Status 'PROF-029' 'Admin is forbidden from completed courses' $r 403
$r = Http-Request -Path '/StudentProfile/Skills' -Jar $adminJar
Check-Status 'PROF-030' 'Admin is forbidden from skills' $r 403

# ---- 22. Opportunities: coordinator and provider ---------------------------
Write-Host ''
Write-Host '=== 22. Opportunities ==='
$r = Login-As 'klaus.weber@tu-berlin.example' $providerPass $providerJar
Check-LoginOk 'OPP-000' 'Seed topic provider logs in' $r

$r = Http-Request -Path '/Opportunities' -Jar $coordJar
Check-Status 'OPP-001' 'Coordinator can list opportunities' $r 200
Check-Contains 'OPP-002' 'Coordinator list offers Create New' $r.Body 'Create New'
Check-Contains 'OPP-003' 'Coordinator list shows a short program' $r.Body 'Berlin Summer School on AI'
Check-Contains 'OPP-004' 'Coordinator list shows a thesis' $r.Body 'Deep Learning for Medical Image Segmentation'
Check-Contains 'OPP-005' 'Coordinator list offers Edit/Status' $r.Body 'Edit/Status'
Check-Contains 'OPP-006' 'Coordinator list offers Add Eligible Program' $r.Body 'Add Eligible Program'

$r = Http-Request -Path '/Opportunities/Details/1' -Jar $coordJar
Check-Status 'OPP-007' 'Coordinator can open a thesis detail page' $r 200
Check-Contains 'OPP-008' 'Thesis details show thesis-specific information' $r.Body 'Expected Outcomes'
Check-NotContains 'OPP-009' 'Coordinator does not get the manage button on a thesis' $r.Body 'Edit / Update Status'

$r = Http-Request -Path '/Opportunities/Details/5' -Jar $coordJar
Check-Status 'OPP-010' 'Coordinator can open a short program detail page' $r 200
Check-Contains 'OPP-011' 'Short program details show duration' $r.Body 'Duration'
Check-Contains 'OPP-012' 'Coordinator gets the manage button on a short program' $r.Body 'Edit / Update Status'

$r = Http-Request -Path '/Opportunities/Details/999' -Jar $coordJar
Check-Status 'OPP-013' 'Unknown opportunity detail returns 404' $r 404
$r = Http-Request -Path '/Opportunities/Details' -Jar $coordJar
Check-Status 'OPP-014' 'Opportunity detail without id returns 404' $r 404

$r = Http-Request -Path '/Opportunities' -Jar $providerJar
Check-Status 'OPP-015' 'Topic provider can list their submitted topics' $r 200
Check-Contains 'OPP-016' 'Provider list shows their submitted topic' $r.Body 'Quantum-Inspired Optimization for Supply Chains'
Check-NotContains 'OPP-017' 'Provider list does not show unrelated short programs' $r.Body 'Berlin Summer School on AI'
Check-Contains 'OPP-018' 'Provider list offers Create New' $r.Body 'Create New'

$r = Http-Request -Path '/Opportunities/Details/11' -Jar $providerJar
Check-Status 'OPP-019' 'Provider can open their thesis details' $r 200
Check-Contains 'OPP-020' 'Provider thesis details show thesis information' $r.Body 'Expected Outcomes'
Check-Contains 'OPP-021' 'Provider gets the manage button on their thesis' $r.Body 'Edit / Update Status'

$r = Http-Request -Path '/Opportunities/Details/5' -Jar $providerJar
Check-Status 'OPP-022' 'Provider can view a short program detail page' $r 200
Check-NotContains 'OPP-023' 'Provider does not get the manage button on a short program' $r.Body 'Edit / Update Status'

$r = Http-Request -Path '/Opportunities' -Jar $adminJar
Check-Status 'OPP-024' 'Admin can list all opportunities (management view)' $r 200
Check-NotContains 'OPP-025' 'Admin list has no Create New button' $r.Body 'Create New'

$r = Http-Request -Path '/Opportunities/Create' -Jar $adminJar
Check-ForbiddenIntended 'OPP-026' 'Admin is intended to be forbidden from creating opportunities' $r

# Create forms
$r = Http-Request -Path '/Opportunities/Create' -Jar $coordJar
Check-Status 'OPP-027' 'Coordinator can open the create-opportunity form' $r 200
Check-Contains 'OPP-028' 'Coordinator form has short program fields' $r.Body 'Short Program fields'
Check-Contains 'OPP-029' 'Coordinator form has mobility program fields' $r.Body 'Mobility Program fields'

$r = Http-Request -Path '/Opportunities/Create' -Jar $providerJar
Check-Status 'OPP-030' 'Provider can open the create-opportunity form' $r 200
Check-Contains 'OPP-031' 'Provider form has thesis fields' $r.Body 'Thesis Topic fields'

# Coordinator validation
$shortForm = @{
    Type = 'Short Program'; Title = "Test Short $runTag"; Description = 'Short program created by the test';
    AppOpenDate = '2027-01-01'; AppCloseDate = '2027-02-01'; Capacity = '15'; LocationMode = 'On-site';
    AgreementId = '1'; duration = '3 weeks'; location = 'Berlin'; hostingArrangements = 'Dormitory'; hostUniId = '1'
}
$missing = @{} + $shortForm; $missing.Remove('duration'); $missing.Remove('location'); $missing.Remove('hostUniId')
$r = Submit-Page '/Opportunities/Create' '/Opportunities/Create' $missing $coordJar
Check-Status 'OPP-032' 'Short program missing subtype fields is rejected' $r 200
Check-Contains 'OPP-033' 'Short program validation explains the missing fields' $r.Body 'Short Program requires agreement, host university, duration, and location.'

$bad = @{} + $shortForm; $bad.Type = 'Thesis'
$r = Submit-Page '/Opportunities/Create' '/Opportunities/Create' $bad $coordJar
Check-Status 'OPP-034' 'Coordinator cannot create a thesis type' $r 200
Check-Contains 'OPP-035' 'Coordinator type validation message is shown' $r.Body 'Coordinators can create only Short Program or Mobility Program opportunities.'

$r = Submit-Page '/Opportunities/Create' '/Opportunities/Create' $shortForm $coordJar
Check-Status 'OPP-036' 'Valid short program creation redirects to the list' $r 302
Check-Location 'OPP-037' 'Short program creation redirects to /Opportunities' $r '/Opportunities'
if ($r.Status -ne 302) { throw ('Short program creation failed. Body: ' + (Shorten $r.Body 600)) }
$newShortId = Sql-Scalar $httpDb "SELECT opp_id FROM dbo.Opportunity WHERE title = 'Test Short $runTag';"
Check 'OPP-038' 'Short program opportunity row exists' ($newShortId -match '^\d+$') ("opp_id: {0}" -f $newShortId)
$shortRow = Sql-Scalar $httpDb "SELECT CONCAT(type, '|', status, '|', capacity, '|', location_mode, '|', agreement_id) FROM dbo.Opportunity WHERE opp_id = $newShortId;"
Check 'OPP-039' 'Short program opportunity stores type, status, capacity, mode and agreement' ($shortRow -eq 'Short Program|Open|15|On-site|1') ("stored: {0}" -f $shortRow)
$shortSub = Sql-Scalar $httpDb "SELECT CONCAT(duration, '|', location, '|', hosting_arrangements, '|', host_uni_id) FROM dbo.Short_Program WHERE opp_id = $newShortId;"
Check 'OPP-040' 'Short_Program subtype row stores the subtype fields' ($shortSub -eq '3 weeks|Berlin|Dormitory|1') ("stored: {0}" -f $shortSub)

# Mobility creation
$mobilityForm = @{
    Type = 'Mobility Program'; Title = "Test Mobility $runTag"; Description = 'Mobility program created by the test';
    AppOpenDate = '2027-02-01'; AppCloseDate = '2027-03-01'; Capacity = '5'; LocationMode = 'Hybrid';
    AgreementId = '2'; mobilityType = 'Erasmus+'; mobilityDuration = '1 semester';
    sendingUniId = '1'; mobilityHostUniId = '3'
}
$r = Submit-Page '/Opportunities/Create' '/Opportunities/Create' $mobilityForm $coordJar
Check-Status 'OPP-041' 'Valid mobility program creation redirects to the list' $r 302
$newMobId = Sql-Scalar $httpDb "SELECT opp_id FROM dbo.Opportunity WHERE title = 'Test Mobility $runTag';"
$mobRow = Sql-Scalar $httpDb "SELECT CONCAT(type, '|', status, '|', capacity, '|', location_mode, '|', agreement_id) FROM dbo.Opportunity WHERE opp_id = $newMobId;"
Check 'OPP-042' 'Mobility opportunity stores type, status, capacity, mode and agreement' ($mobRow -eq 'Mobility Program|Open|5|Hybrid|2') ("stored: {0}" -f $mobRow)
$mobSub = Sql-Scalar $httpDb "SELECT CONCAT(mobility_type, '|', duration, '|', sending_uni_id, '|', host_uni_id) FROM dbo.Mobility_Program WHERE opp_id = $newMobId;"
Check 'OPP-043' 'Mobility_Program subtype row stores the subtype fields' ($mobSub -eq 'Erasmus+|1 semester|1|3') ("stored: {0}" -f $mobSub)

$bad = @{} + $mobilityForm; $bad.Remove('sendingUniId'); $bad.Remove('mobilityHostUniId'); $bad.Remove('mobilityType')
$r = Submit-Page '/Opportunities/Create' '/Opportunities/Create' $bad $coordJar
Check-Status 'OPP-044' 'Mobility program missing subtype fields is rejected' $r 200
Check-Contains 'OPP-045' 'Mobility validation explains the missing fields' $r.Body 'Mobility Program requires agreement, mobility type, duration, sending university, and host university.'

# Thesis creation (provider)
$thesisForm = @{
    Type = 'Thesis'; Title = "Test Thesis $runTag"; Description = 'Thesis topic created by the test';
    AppOpenDate = '2027-03-01'; AppCloseDate = '2027-06-30'; Capacity = '2'; LocationMode = 'Hybrid';
    AgreementId = '1'; expectedOutcomes = 'A working prototype'; fundingInfo = 'Monthly stipend';
    travelInfo = 'Travel grant'; accommodationInfo = 'Student housing';
    supervisorId = '9'; coSupervisorId = '14'
}
$r = Submit-Page '/Opportunities/Create' '/Opportunities/Create' $thesisForm $providerJar
Check-Status 'OPP-046' 'Valid thesis submission redirects to the provider list' $r 302
$newThesisId = Sql-Scalar $httpDb "SELECT opp_id FROM dbo.Opportunity WHERE title = 'Test Thesis $runTag';"
Check 'OPP-047' 'Thesis opportunity row exists' ($newThesisId -match '^\d+$') ("opp_id: {0}" -f $newThesisId)
$thesisRow = Sql-Scalar $httpDb "SELECT CONCAT(type, '|', status, '|', capacity, '|', location_mode, '|', agreement_id) FROM dbo.Opportunity WHERE opp_id = $newThesisId;"
Check 'OPP-048' 'Thesis opportunity stores type, status, capacity, mode and agreement' ($thesisRow -eq 'Thesis|Open|2|Hybrid|1') ("stored: {0}" -f $thesisRow)
$thesisSub = Sql-Scalar $httpDb "SELECT CONCAT(expected_outcomes, '|', funding_info, '|', travel_info, '|', accommodation_info, '|', supervisor_id, '|', co_supervisor_id, '|', provider_id) FROM dbo.Thesis_Topic WHERE opp_id = $newThesisId;"
Check 'OPP-049' 'Thesis_Topic subtype row stores details and the session provider' ($thesisSub -eq 'A working prototype|Monthly stipend|Travel grant|Student housing|9|14|13') ("stored: {0}" -f $thesisSub)

$bad = @{} + $thesisForm; $bad.Remove('AgreementId')
$r = Submit-Page '/Opportunities/Create' '/Opportunities/Create' $bad $providerJar
Check-Status 'OPP-050' 'Thesis without an agreement is rejected' $r 200
Check-Contains 'OPP-051' 'Thesis validation explains the missing agreement' $r.Body 'Thesis topic requires a selected topic provider (session) and agreement.'

$beforeOpps = [int](Sql-Scalar $httpDb "SELECT COUNT(*) FROM dbo.Opportunity;")

$bad = @{} + $thesisForm; $bad.Title = "Test Bad Supervisor $runTag"; $bad.supervisorId = '99999'
$r = Submit-Page '/Opportunities/Create' '/Opportunities/Create' $bad $providerJar
Check-Status 'OPP-052' 'Thesis with a nonexistent supervisor is rejected with the form' $r 200
Check-Contains 'OPP-053' 'Nonexistent supervisor message is shown' $r.Body 'The selected supervisor does not exist.'

$bad = @{} + $thesisForm; $bad.Title = "Test Bad CoSupervisor $runTag"; $bad.coSupervisorId = '99999'
$r = Submit-Page '/Opportunities/Create' '/Opportunities/Create' $bad $providerJar
Check-Status 'OPP-054' 'Thesis with a nonexistent co-supervisor is rejected with the form' $r 200
Check-Contains 'OPP-055' 'Nonexistent co-supervisor message is shown' $r.Body 'The selected co-supervisor does not exist.'

$afterOpps = [int](Sql-Scalar $httpDb "SELECT COUNT(*) FROM dbo.Opportunity;")
Check 'OPP-056' 'Rejected thesis submissions left no orphan opportunity rows' ($afterOpps -eq $beforeOpps) ("before {0}, after {1}" -f $beforeOpps, $afterOpps)

# ---- 23. Opportunities: edit / status -------------------------------------
Write-Host ''
Write-Host '=== 23. Opportunity edit / status ==='
$r = Http-Request -Path "/Opportunities/Edit/$newShortId" -Jar $coordJar
Check-Status 'EDIT-001' 'Coordinator can open edit for a short program' $r 200
Check-Contains 'EDIT-002' 'Short program edit page explains only status is editable' $r.Body 'Only status can be updated for this opportunity type.'

$r = Submit-Page "/Opportunities/Edit/$newShortId" "/Opportunities/Edit/$newShortId" @{ status = 'Closed'; description = 'ignored'; capacity = '99'; appCloseDate = '2030-01-01' } $coordJar
Check-Status 'EDIT-003' 'Short program status update redirects to the list' $r 302
$shortStatus = Sql-Scalar $httpDb "SELECT CONCAT(status, '|', capacity, '|', location_mode) FROM dbo.Opportunity WHERE opp_id = $newShortId;"
Check 'EDIT-004' 'Short program status changes while other fields stay unchanged' ($shortStatus -eq 'Closed|15|On-site') ("stored: {0}" -f $shortStatus)

$r = Submit-Page "/Opportunities/Edit/$newShortId" "/Opportunities/Edit/$newShortId" @{ status = 'Open' } $coordJar
Check-Status 'EDIT-005' 'Short program can be reopened' $r 302

$r = Http-Request -Path "/Opportunities/Edit/$newThesisId" -Jar $providerJar
Check-Status 'EDIT-006' 'Provider can open edit for their thesis' $r 200
Check-Contains 'EDIT-007' 'Thesis edit page shows the description field' $r.Body 'Description'
Check-NotContains 'EDIT-008' 'Thesis edit page does not show the read-only notice' $r.Body 'Only status can be updated for this opportunity type.'

$r = Submit-Page "/Opportunities/Edit/$newThesisId" "/Opportunities/Edit/$newThesisId" @{ status = 'Closed'; description = 'Updated thesis description'; capacity = '4'; appCloseDate = '2027-07-31' } $providerJar
Check-Status 'EDIT-009' 'Thesis update redirects to the list' $r 302
$thesisUpdated = Sql-Scalar $httpDb "SELECT CONCAT(status, '|', description, '|', capacity, '|', CONVERT(varchar(10), app_close_date, 120)) FROM dbo.Opportunity WHERE opp_id = $newThesisId;"
Check 'EDIT-010' 'Thesis edit persists status, description, capacity and close date' ($thesisUpdated -eq 'Closed|Updated thesis description|4|2027-07-31') ("stored: {0}" -f $thesisUpdated)

$r = Http-Request -Path '/Opportunities/Edit/1' -Jar $coordJar
Check-ForbiddenIntended 'EDIT-011' 'Coordinator is intended to be forbidden from editing a thesis' $r
$r = Http-Request -Path '/Opportunities/Edit/99999' -Jar $coordJar
Check-Status 'EDIT-012' 'Editing an unknown opportunity returns 404' $r 404
$r = Http-Request -Path '/Opportunities/Edit' -Jar $coordJar
Check-Status 'EDIT-013' 'Editing without an id returns 404' $r 404

# ---- 24. Opportunities: add eligible program -------------------------------
Write-Host ''
Write-Host '=== 24. Add eligible program ==='
$r = Http-Request -Path '/Opportunities/AddEligibleProgram/5' -Jar $coordJar
Check-Status 'ELIG-001' 'Coordinator can open Add Eligible Program for a short program' $r 200
Check-Contains 'ELIG-002' 'Add Eligible Program shows the opportunity title' $r.Body 'Berlin Summer School on AI'
Check-Contains 'ELIG-003' 'Add Eligible Program offers programs' $r.Body 'BSc Business Administration'

$r = Http-Request -Path '/Opportunities/AddEligibleProgram/1' -Jar $coordJar
Check-Status 'ELIG-004' 'Coordinator can open Add Eligible Program for a thesis' $r 200
$r = Http-Request -Path '/Opportunities/AddEligibleProgram/5' -Jar $providerJar
Check-ForbiddenIntended 'ELIG-005' 'Topic provider is intended to be forbidden from Add Eligible Program' $r

$r = Submit-Page '/Opportunities/AddEligibleProgram/5' '/Opportunities/AddEligibleProgram' @{ oppId = '5'; programId = '6' } $coordJar
Check-Status 'ELIG-006' 'Adding an eligible program redirects' $r 302
Check-Location 'ELIG-007' 'Adding an eligible program redirects to opportunity details' $r '/Opportunities/Details/5'
$eligRow = Sql-Scalar $httpDb "SELECT COUNT(*) FROM dbo.Opp_Eligible_Program WHERE opp_id = 5 AND program_id = 6;"
Check 'ELIG-008' 'Eligible program row was inserted' ($eligRow -eq '1') ("rows: {0}" -f $eligRow)

$r = Submit-Page '/Opportunities/AddEligibleProgram/5' '/Opportunities/AddEligibleProgram' @{ oppId = '5'; programId = '6' } $coordJar
Check-Status 'ELIG-009' 'Duplicate eligible program redirects with an error' $r 302
Check-Location 'ELIG-010' 'Duplicate eligible program returns to the form' $r '/Opportunities/AddEligibleProgram/5'
$eligCount = Sql-Scalar $httpDb "SELECT COUNT(*) FROM dbo.Opp_Eligible_Program WHERE opp_id = 5 AND program_id = 6;"
Check 'ELIG-011' 'Duplicate eligible program did not create a second row' ($eligCount -eq '1') ("rows: {0}" -f $eligCount)

$r = Submit-Page '/Opportunities/AddEligibleProgram/5' '/Opportunities/AddEligibleProgram' @{ oppId = '5'; programId = '9999' } $coordJar
Check-Status 'ELIG-012' 'Nonexistent eligible program redirects with an error' $r 302
Check-Location 'ELIG-013' 'Nonexistent eligible program returns to the form' $r '/Opportunities/AddEligibleProgram/5'
$badEligCount = Sql-Scalar $httpDb "SELECT COUNT(*) FROM dbo.Opp_Eligible_Program WHERE opp_id = 5 AND program_id = 9999;"
Check 'ELIG-014' 'Nonexistent eligible program did not insert a row' ($badEligCount -eq '0') ("rows: {0}" -f $badEligCount)

# valid token from an allowed page can be reused for the POST that must return 404
$g = Http-Request -Path '/Opportunities/AddEligibleProgram/5' -Jar $coordJar
$tok = Get-Token $g.Body
$r = Http-Request -Method POST -Path '/Opportunities/AddEligibleProgram' -Jar $coordJar -Form @{ oppId = '99999'; programId = '1'; __RequestVerificationToken = $tok }
Check-Status 'ELIG-015' 'Adding a program to an unknown opportunity returns 404' $r 404

# =============================================================================
# PART 6 - Student applications (Component 3): browse, eligibility, details,
#          apply edge cases, my applications, withdraw
# =============================================================================

# Log back in as seeded student 1 after the account-status checks.
$r = Login-As 'ahmed.hassan@student.giu.example' $studentPass $studentJar
Check-LoginOk 'APP-000' 'Seeded student 1 is logged in for application tests' $r

# ---- 25. Browse open opportunities -----------------------------------------
Write-Host ''
Write-Host '=== 25. Browse open opportunities ==='
$r = Http-Request -Path '/StudentApplications' -Jar $studentJar
Check-Status 'BROWSE-001' 'Student can browse open opportunities' $r 200
Check-Contains 'BROWSE-002' 'Browse page title is rendered' $r.Body 'Open Opportunities'
Check-Contains 'BROWSE-003' 'Browse page links eligible opportunities' $r.Body 'Eligible Opportunities'
Check-Contains 'BROWSE-004' 'Browse page links my applications' $r.Body 'My Applications'
Check-NotContains 'BROWSE-005' 'Browse page excludes closed thesis opportunity 4' $r.Body 'Autonomous Driving Perception Stack'
Check-Contains 'BROWSE-006' 'Browse page lists open short program 5' $r.Body 'Berlin Summer School on AI'
Check-Contains 'BROWSE-007' 'Browse page filter has the All types option' $r.Body 'All types'
Check-Contains 'BROWSE-008' 'Browse page has a Filter button' $r.Body 'Filter'

$r = Http-Request -Path '/StudentApplications?type=Thesis' -Jar $studentJar
Check-Status 'BROWSE-009' 'Thesis filter returns 200' $r 200
Check-Contains 'BROWSE-010' 'Thesis filter shows an open thesis' $r.Body 'Quantum-Inspired Optimization for Supply Chains'
Check-NotContains 'BROWSE-011' 'Thesis filter excludes short programs' $r.Body 'Berlin Summer School on AI'

$r = Http-Request -Path '/StudentApplications?type=Short%20Program' -Jar $studentJar
Check-Status 'BROWSE-012' 'Short Program filter returns 200' $r 200
Check-Contains 'BROWSE-013' 'Short Program filter shows a short program' $r.Body 'Berlin Summer School on AI'
Check-NotContains 'BROWSE-014' 'Short Program filter excludes theses' $r.Body 'Quantum-Inspired Optimization for Supply Chains'

$r = Http-Request -Path '/StudentApplications?type=Mobility%20Program' -Jar $studentJar
Check-Status 'BROWSE-015' 'Mobility Program filter returns 200' $r 200
Check-Contains 'BROWSE-016' 'Mobility Program filter shows an open mobility program' $r.Body 'Double Degree in Computer Science at Stuttgart'

$r = Http-Request -Path '/StudentApplications?type=No%20Such%20Type' -Jar $studentJar
Check-Status 'BROWSE-017' 'Unknown type filter returns 200' $r 200
Check-NotContains 'BROWSE-018' 'Unknown type filter returns no opportunities' $r.Body 'Details / Apply'

# ---- 26. Eligible opportunities --------------------------------------------
Write-Host ''
Write-Host '=== 26. Eligible opportunities ==='
$r = Http-Request -Path '/StudentApplications/Eligible' -Jar $studentJar
Check-Status 'ELIGIBLE-001' 'Eligible opportunities page returns 200' $r 200
Check-Contains 'ELIGIBLE-002' 'Eligible page explains the eligibility basis' $r.Body 'based on your program, prerequisites, and skills'
$eligTitles = @(
    @{ Title = 'Scalable Graph Databases for Big Data'; Id = 2 },
    @{ Title = 'Berlin Summer School on AI'; Id = 5 },
    @{ Title = 'Deep Learning for Medical Image Segmentation'; Id = 1 }
)
$i = 0
foreach ($e in $eligTitles) {
    $i++
    Check ('ELIGIBLE-{0:D3}' -f (2 + $i)) ("Eligible list includes opportunity {0}" -f $e.Id) ($r.Body -like ('*' + $e.Title + '*')) ('missing title: ' + $e.Title)
}
$eligCount = Sql-Scalar $httpDb 'SELECT COUNT(*) FROM dbo.ViewEligibleOpportunities(1);'
Check-Equal 'ELIGIBLE-006' 'Eligible set grew after profile additions' 5 $eligCount

# ---- 27. Opportunity details from the student side -------------------------
Write-Host ''
Write-Host '=== 27. Student opportunity details ==='
$r = Http-Request -Path '/StudentApplications/Details/1' -Jar $studentJar
Check-Status 'SDET-001' 'Student can view an already-applied opportunity' $r 200
Check-Contains 'SDET-002' 'Details page shows the title' $r.Body 'Deep Learning for Medical Image Segmentation'
Check-Contains 'SDET-003' 'Details page shows the Requirements section' $r.Body 'Requirements'
Check-Contains 'SDET-004' 'Already-applied opportunity shows the already-applied message' $r.Body 'already applied'
Check-NotContains 'SDET-005' 'Already-applied opportunity has no Apply button' $r.Body '<button type="submit" class="btn btn-primary">Apply</button>'

$r = Http-Request -Path '/StudentApplications/Details/5' -Jar $studentJar
Check-Status 'SDET-006' 'Student can view eligible opportunity 5' $r 200
Check-Contains 'SDET-007' 'Short program details render the duration' $r.Body 'Duration'
Check-Contains 'SDET-008' 'Short program details render the location' $r.Body 'Location'
Check-Contains 'SDET-009' 'Eligible, unapplied opportunity shows an Apply form' $r.Body '>Apply</button>'
Check-NotContains 'SDET-010' 'Eligible, unapplied opportunity has no already-applied message' $r.Body 'already applied'

$r = Http-Request -Path '/StudentApplications/Details/4' -Jar $studentJar
Check-Status 'SDET-011' 'Student can view a closed opportunity' $r 200
Check-Contains 'SDET-012' 'Closed opportunity reports it is not open for applications' $r.Body 'not open for applications'
Check-NotContains 'SDET-013' 'Closed opportunity has no Apply button' $r.Body '>Apply</button>'

$r = Http-Request -Path '/StudentApplications/Details/9' -Jar $studentJar
Check-Status 'SDET-014' 'Student can view an ineligible open opportunity' $r 200
Check-Contains 'SDET-015' 'Ineligible opportunity still shows an Apply button (procedure enforces eligibility)' $r.Body '>Apply</button>'
Check-Contains 'SDET-016' 'Opportunity 9 details show the language requirement' $r.Body 'Language Requirements'

$r = Http-Request -Path '/StudentApplications/Details/999' -Jar $studentJar
Check-Status 'SDET-017' 'Unknown opportunity details returns 404' $r 404
$r = Http-Request -Path '/StudentApplications/Details' -Jar $studentJar
Check-Status 'SDET-018' 'Details without an id returns 404' $r 404

# ---- 28. SubmitApplication edge cases --------------------------------------
Write-Host ''
Write-Host '=== 28. Application submission rules ==='

function Submit-ApplicationForm {
    param([int]$OppId, [string]$Info = 'Test application info', [string]$Jar)
    $g = Http-Request -Path "/StudentApplications/Details/$OppId" -Jar $Jar
    $tok = Get-Token $g.Body
    $form = @{ oppId = [string]$OppId; info = $Info }
    if ($tok) { $form['__RequestVerificationToken'] = $tok }
    return Http-Request -Method POST -Path '/StudentApplications/Apply' -Jar $Jar -Form $form
}

# Duplicate application (student 1 already has app to opportunity 1)
$r = Submit-ApplicationForm -OppId 1 -Jar $studentJar
Check-Status 'SUBMIT-001' 'Duplicate application redirects to opportunity details' $r 302
Check-Location 'SUBMIT-002' 'Duplicate application redirects to /StudentApplications/Details/1' $r '/StudentApplications/Details/1'
$r = Http-Request -Path '/StudentApplications/Details/1' -Jar $studentJar
Check-Contains 'SUBMIT-003' 'Duplicate application message is displayed' $r.Body 'already applied for this opportunity'
$dupeCount = Sql-Scalar $httpDb 'SELECT COUNT(*) FROM dbo.Application WHERE student_id = 1 AND opp_id = 1;'
Check-Equal 'SUBMIT-004' 'Duplicate application did not create a second row' 1 $dupeCount

# Closed opportunity
$r = Submit-ApplicationForm -OppId 4 -Jar $studentJar
Check-Status 'SUBMIT-005' 'Closed opportunity submission redirects to details' $r 302
$r = Http-Request -Path '/StudentApplications/Details/4' -Jar $studentJar
Check-Contains 'SUBMIT-006' 'Closed opportunity message is displayed' $r.Body 'not open for applications'
$closedCount = Sql-Scalar $httpDb 'SELECT COUNT(*) FROM dbo.Application WHERE student_id = 1 AND opp_id = 4;'
Check-Equal 'SUBMIT-007' 'Closed opportunity application was not inserted' 0 $closedCount

# Ineligible opportunity (opportunity 9 is only open to programs 3 and 5; student 1 is in program 1)
$r = Submit-ApplicationForm -OppId 9 -Jar $studentJar
Check-Status 'SUBMIT-008' 'Ineligible opportunity submission redirects to details' $r 302
$r = Http-Request -Path '/StudentApplications/Details/9' -Jar $studentJar
Check-Contains 'SUBMIT-009' 'Ineligibility message is displayed' $r.Body 'not eligible for this opportunity'
$ineligCount = Sql-Scalar $httpDb 'SELECT COUNT(*) FROM dbo.Application WHERE student_id = 1 AND opp_id = 9;'
Check-Equal 'SUBMIT-010' 'Ineligible application was not inserted' 0 $ineligCount

# Valid application to eligible opportunity 5 (remaining capacity 19)
$beforeApps = [int](Sql-Scalar $httpDb 'SELECT COUNT(*) FROM dbo.Application;')
$r = Submit-ApplicationForm -OppId 5 -Info 'Interested in the AI summer school.' -Jar $studentJar
Check-Status 'SUBMIT-011' 'Valid application redirects to MyApplications' $r 302
Check-Location 'SUBMIT-012' 'Valid application redirect target is /StudentApplications/MyApplications' $r '/StudentApplications/MyApplications'
$afterApps = [int](Sql-Scalar $httpDb 'SELECT COUNT(*) FROM dbo.Application;')
Check 'SUBMIT-013' 'Exactly one application row was inserted' (($afterApps - $beforeApps) -eq 1) ("before {0}, after {1}" -f $beforeApps, $afterApps)
$newApp = Sql-Scalar $httpDb "SELECT CONCAT(opp_id, '|', status, '|', info) FROM dbo.Application WHERE student_id = 1 AND opp_id = 5;"
Check-Equal 'SUBMIT-014' 'New application stores opportunity, status and info' '5|Pending|Interested in the AI summer school.' $newApp
$newAppId = Sql-Scalar $httpDb 'SELECT MAX(app_id) FROM dbo.Application WHERE student_id = 1 AND opp_id = 5;'
$r = Http-Request -Path '/StudentApplications/MyApplications' -Jar $studentJar
Check-Contains 'SUBMIT-015' 'My Applications shows the new opportunity' $r.Body 'Berlin Summer School on AI'
Check-Contains 'SUBMIT-016' 'Success message is rendered on My Applications' $r.Body 'Application submitted successfully'
Check-Contains 'SUBMIT-017' 'My Applications renders the Withdraw button for a pending application' $r.Body 'Withdraw'

# ---- 29. Withdraw rules ----------------------------------------------------
Write-Host ''
Write-Host '=== 29. Withdraw applications ==='

function Submit-Withdraw {
    param([int]$AppId, [string]$Jar)
    $g = Http-Request -Path '/StudentApplications/MyApplications' -Jar $Jar
    $tok = Get-Token $g.Body
    $form = @{ appId = [string]$AppId }
    if ($tok) { $form['__RequestVerificationToken'] = $tok }
    return Http-Request -Method POST -Path '/StudentApplications/Withdraw' -Jar $Jar -Form $form
}

# Withdraw someone else's application: no row should be removed.
$otherApp = Sql-Scalar $httpDb 'SELECT app_id FROM dbo.Application WHERE student_id = 2 AND status = ''Pending'' ORDER BY app_id OFFSET 0 ROWS FETCH NEXT 1 ROWS ONLY;'
$beforeWithdraw = [int](Sql-Scalar $httpDb 'SELECT COUNT(*) FROM dbo.Application;')
$r = Submit-Withdraw -AppId ([int]$otherApp) -Jar $studentJar
Check-Status 'WITH-001' 'Withdrawing another student''s application redirects to MyApplications' $r 302
Check-Location 'WITH-002' 'Withdraw redirect target is /StudentApplications/MyApplications' $r '/StudentApplications/MyApplications'
$afterWithdraw = [int](Sql-Scalar $httpDb 'SELECT COUNT(*) FROM dbo.Application;')
Check 'WITH-003' 'Withdrawing another student''s application does not delete the row' ($afterWithdraw -eq $beforeWithdraw) ("before {0}, after {1}" -f $beforeWithdraw, $afterWithdraw)
$r = Http-Request -Path '/StudentApplications/MyApplications' -Jar $studentJar
Check-Contains 'WITH-004' 'Withdraw failure message is displayed' $r.Body 'Cannot withdraw application'

# Withdraw an accepted application (student 1 app 9 to opportunity 7) - status guards prevent it.
$acceptedApp = Sql-Scalar $httpDb 'SELECT app_id FROM dbo.Application WHERE student_id = 1 AND status = ''Accepted'' ORDER BY app_id OFFSET 0 ROWS FETCH NEXT 1 ROWS ONLY;'
$r = Submit-Withdraw -AppId ([int]$acceptedApp) -Jar $studentJar
Check-Status 'WITH-005' 'Withdrawing an accepted application redirects to MyApplications' $r 302
$acceptedStatus = Sql-Scalar $httpDb "SELECT status FROM dbo.Application WHERE app_id = $acceptedApp;"
Check-Equal 'WITH-006' 'Accepted application status is unchanged' 'Accepted' $acceptedStatus

# Valid withdraw of the pending application created above.
$r = Submit-Withdraw -AppId ([int]$newAppId) -Jar $studentJar
Check-Status 'WITH-007' 'Valid withdraw redirects to MyApplications' $r 302
$withdrawn = Sql-Scalar $httpDb "SELECT status FROM dbo.Application WHERE app_id = $newAppId;"
Check-Equal 'WITH-008' 'Withdrawn application is marked Withdrawn' 'Withdrawn' $withdrawn
$r = Http-Request -Path '/StudentApplications/MyApplications' -Jar $studentJar
Check-Contains 'WITH-009' 'Withdraw success message is displayed' $r.Body 'withdraw'
Check-Contains 'WITH-010' 'Withdrawn application is listed with the Withdrawn status' $r.Body 'Withdrawn'

# Withdraw non-existent app id is a no-op with a friendly message.
$r = Submit-Withdraw -AppId 99999 -Jar $studentJar
Check-Status 'WITH-011' 'Withdrawing an unknown application redirects to MyApplications' $r 302
$r = Http-Request -Path '/StudentApplications/MyApplications' -Jar $studentJar
Check-Contains 'WITH-012' 'Unknown application withdraw reports a failure' $r.Body 'Cannot withdraw application'

# ---- 30. Second student application flow ----------------------------------
Write-Host ''
Write-Host '=== 30. Second student application flow ==='
$r = Login-As 'sara.mostafa@student.giu.example' $studentPass $student2Jar
if ($r.Status -ne 302) {
    # Seed password may not have been set earlier; set it now and retry.
    Set-HashPassword 2 $studentPass
    $r = Login-As 'sara.mostafa@student.giu.example' $studentPass $student2Jar
}
Check-LoginOk 'STU2-001' 'Seeded student 2 logs in' $r
$r = Http-Request -Path '/StudentApplications/Eligible' -Jar $student2Jar
Check-Status 'STU2-002' 'Student 2 can view eligible opportunities' $r 200
$elig2 = Sql-Scalar $httpDb 'SELECT STRING_AGG(CONVERT(varchar(10), opp_id), '','') WITHIN GROUP (ORDER BY opp_id) FROM dbo.ViewEligibleOpportunities(2);'
Check 'STU2-003' 'Student 2 eligibility set reflects completed courses and skills' ($elig2 -eq '1,2,3,5') ("opportunities: {0}" -f $elig2)

$beforeApps2 = [int](Sql-Scalar $httpDb 'SELECT COUNT(*) FROM dbo.Application WHERE student_id = 2;')
$r = Submit-ApplicationForm -OppId 3 -Info 'Second student application' -Jar $student2Jar
Check-Status 'STU2-004' 'Student 2 valid application redirects to MyApplications' $r 302
$afterApps2 = [int](Sql-Scalar $httpDb 'SELECT COUNT(*) FROM dbo.Application WHERE student_id = 2;')
Check 'STU2-005' 'Student 2 application was inserted' (($afterApps2 - $beforeApps2) -eq 1) ("before {0}, after {1}" -f $beforeApps2, $afterApps2)
$r = Http-Request -Path '/StudentApplications/MyApplications' -Jar $student2Jar
Check-Contains 'STU2-006' 'Student 2 My Applications shows the new application' $r.Body 'NLP Chatbot for Customer Support'

# duplicate for student 2
$r = Submit-ApplicationForm -OppId 3 -Jar $student2Jar
$r = Http-Request -Path '/StudentApplications/Details/3' -Jar $student2Jar
Check-Contains 'STU2-007' 'Student 2 duplicate application message is displayed' $r.Body 'already applied for this opportunity'

# non-student access redirects
$r = Http-Request -Path '/StudentApplications' -Jar $coordJar
Check 'APP-001' 'Coordinator is redirected to login from student applications' ($r.Status -eq 302 -and $r.Location -like '/Account/Login*') ("HTTP {0} Location '{1}'" -f $r.Status, $r.Location)
$r = Submit-Page '/Opportunities/Create' '/StudentApplications/Apply' @{ oppId = '1'; info = 'x' } $coordJar
Check 'APP-002' 'Coordinator POST Apply is redirected to login' ($r.Status -eq 302 -and $r.Location -like '/Account/Login*') ("HTTP {0} Location '{1}'" -f $r.Status, $r.Location)
$r = Submit-Page '/Opportunities/Create' '/StudentApplications/Withdraw' @{ appId = '1' } $coordJar
Check 'APP-003' 'Coordinator POST Withdraw is redirected to login' ($r.Status -eq 302 -and $r.Location -like '/Account/Login*') ("HTTP {0} Location '{1}'" -f $r.Status, $r.Location)

# =============================================================================
# PART 7 - Extra edge cases, legacy login upgrade/case-sensitivity,
#          final summary, cleanup
# =============================================================================

Write-Host ''
Write-Host '=== 31. Legacy login & case-sensitivity ==='

# Person 9 (coordinator) was left as legacy plaintext 'LegacyPass!' in part 2.
$coordSeedJar = New-Jar 'coord-seed'
$r = Login-As 'hoda.mansour@giu.example' 'legacypass!' $coordSeedJar
Check-LoginRejected 'LEGACY-001' 'Legacy plaintext password is case-sensitive (wrong case rejected)' $r 'Invalid email or password.'

$r = Login-As 'hoda.mansour@giu.example' $coordPass $coordSeedJar
Check-LoginOk 'LEGACY-002' 'Legacy plaintext password logs in with the exact case' $r
$coordHash = Sql-Scalar $httpDb "SELECT LEN([password]) FROM dbo.Person WHERE person_id = 9;"
Check 'LEGACY-003' 'Legacy plaintext password is upgraded to a salted hash after login' ($coordHash -eq '97') ("length: {0}" -f $coordHash)
$r = Http-Request -Path '/' -Jar $coordSeedJar
Check-Contains 'LEGACY-004' 'Upgraded seeded coordinator resolves to Coordinator role' $r.Body '(Coordinator)'

# After upgrade, the same password should still work (hash path).
$coordSeedJar2 = New-Jar 'coord-seed2'
$r = Login-As 'hoda.mansour@giu.example' $coordPass $coordSeedJar2
Check-LoginOk 'LEGACY-005' 'Upgraded hashed password still authenticates' $r

# Person 14 was set to legacy plaintext 'CasePass' in part 2.
$ppSeedJar = New-Jar 'pp-seed'
$r = Login-As 'anna.rossi@polimi.example' 'casepass' $ppSeedJar
Check-LoginRejected 'LEGACY-006' 'Person 14 legacy password is case-sensitive (lowercase rejected)' $r 'Invalid email or password.'
$r = Login-As 'anna.rossi@polimi.example' 'CasePass' $ppSeedJar
Check-LoginOk 'LEGACY-007' 'Person 14 logs in with exact legacy password' $r
$pp14Hash = Sql-Scalar $httpDb "SELECT LEN([password]) FROM dbo.Person WHERE person_id = 14;"
Check 'LEGACY-008' 'Person 14 password is upgraded to a salted hash after login' ($pp14Hash -eq '97') ("length: {0}" -f $pp14Hash)
$r = Http-Request -Path '/' -Jar $ppSeedJar
Check-Contains 'LEGACY-009' 'Person 14 resolves to PartnerProfessor role (and not CompanyRep)' $r.Body 'PartnerProfessor'

# ---- 32. More negative / boundary checks -----------------------------------
Write-Host ''
Write-Host '=== 32. Additional negative / boundary checks ==='

# Admin cannot create course via student session
$r = Submit-Page '/StudentProfile/Skills' '/Courses/Create' @{ Code = 'HACK001'; Title = 'Hack'; CreditHours = '3'; Level = '1'; ProgramId = '1' } $studentJar
Check-Status 'NEG-001' 'Student POST to /Courses/Create is forbidden' $r 403
$hackCourse = Sql-Scalar $httpDb "SELECT COUNT(*) FROM dbo.Course WHERE code = 'HACK001';"
Check-Equal 'NEG-002' 'Forbidden course creation did not insert a row' 0 $hackCourse

# Student cannot POST to admin actions
$r = Submit-Page '/StudentProfile/Skills' '/Admin/AddStudent' @{ FullName='X'; Email='x@x.example'; Password='x' } $studentJar
Check-Status 'NEG-003' 'Student POST to /Admin/AddStudent is forbidden' $r 403

# Coordinator cannot access admin endpoints
$r = Http-Request -Path '/Admin' -Jar $coordJar
Check-Status 'NEG-004' 'Coordinator is forbidden from admin dashboard' $r 403

# Provider cannot access student profile
$r = Http-Request -Path '/StudentProfile' -Jar $providerJar
Check-Status 'NEG-005' 'Topic provider is forbidden from student profile' $r 403

# Student cannot access AddEligibleProgram
$r = Http-Request -Path '/Opportunities/AddEligibleProgram/5' -Jar $studentJar
Check-ForbiddenIntended 'NEG-006' 'Student is intended to be forbidden from Add Eligible Program' $r

# Admin can browse courses but not see Add Course button? (admin DOES see it - we checked). Coordinator doesn't (checked).
# Admin can open courses details.
$r = Http-Request -Path '/Courses/Details/2' -Jar $adminJar
Check-Status 'NEG-007' 'Admin can open another course details page' $r 200
Check-Contains 'NEG-008' 'Course 2 details show Data Structures' $r.Body 'Data Structures'

# Unknown routes / bad ids
$r = Http-Request -Path '/Opportunities/Edit/99999' -Jar $providerJar
Check-Status 'NEG-009' 'Editing a nonexistent opportunity as provider returns 404' $r 404

# StudentDetails redirect on Opportunities controller was covered. Also test /Opportunities/AddEligibleProgram without id.
$r = Http-Request -Path '/Opportunities/AddEligibleProgram' -Jar $coordJar
Check-Status 'NEG-010' 'Add Eligible Program without id returns 404' $r 404

# Apply to nonexistent opportunity (id 99999) - SubmitApplication will say not open.
$tokR = Http-Request -Path '/StudentApplications/Details/5' -Jar $studentJar
$tok = Get-Token $tokR.Body
$r = Http-Request -Method POST -Path '/StudentApplications/Apply' -Jar $studentJar -Form @{ oppId = '99999'; info = 'x'; __RequestVerificationToken = $tok }
Check-Status 'NEG-011' 'Applying to a nonexistent opportunity redirects to details' $r 302
Check-Location 'NEG-012' 'Nonexistent opportunity apply redirects to details/99999' $r '/StudentApplications/Details/99999'

# Verify no stray row was created for nonexistent opp
$ghostApp = Sql-Scalar $httpDb 'SELECT COUNT(*) FROM dbo.Application WHERE opp_id = 99999;'
Check-Equal 'NEG-013' 'No application row was created for a nonexistent opportunity' 0 $ghostApp

# ---- 33. Database side-effect sanity checks --------------------------------
Write-Host ''
Write-Host '=== 33. Database side-effect sanity checks ==='
# New admin exists
$adminCount = Sql-Scalar $httpDb "SELECT COUNT(*) FROM dbo.System_Admin sa JOIN dbo.Person p ON p.person_id = sa.person_id WHERE p.email = '$adminEmail';"
Check-Equal 'DB-001' 'Exactly one admin row exists for the registered admin' 1 $adminCount

# No password is stored as plain text for the accounts we explicitly hashed
$plainHashed = Sql-Scalar $httpDb "SELECT COUNT(*) FROM dbo.Person WHERE person_id IN (1,2,7,8,13,18,$adminId) AND (LEN([password]) <> 97 OR CHARINDEX('`$', [password]) <> 33);"
Check-Equal 'DB-002' 'All explicitly-hashed accounts remain in salted-hash format' 0 $plainHashed

# Student profile update persisted (person 1 semester back to 5)
$p1 = Sql-Scalar $httpDb "SELECT CONCAT(current_semester,'|',language_level,'|',ISNULL(cv,'<NULL>')) FROM dbo.Student WHERE person_id = 1;"
Check-Equal 'DB-003' 'Student 1 profile reflects final restored values' '5|B2|cv/ahmed_hassan.pdf' $p1

# The app did not create stray admin rows
$totalAdmins = Sql-Scalar $httpDb 'SELECT COUNT(*) FROM dbo.System_Admin;'
Check-Equal 'DB-004' 'Only the one registered admin exists' 1 $totalAdmins

# Opportunities created during tests exist
$createdOpps = Sql-Scalar $httpDb "SELECT COUNT(*) FROM dbo.Opportunity WHERE title IN ('Test Short $runTag','Test Mobility $runTag','Test Thesis $runTag');"
Check-Equal 'DB-005' 'All three test-created opportunities exist' 3 $createdOpps

# ---- 34. Cleanup -----------------------------------------------------------
Write-Host ''
Write-Host '=== 34. Cleanup ==='
if ($script:app -and -not $script:app.HasExited) {
    try {
        Stop-Process -Id $script:app.Id -Force -ErrorAction SilentlyContinue
        Start-Sleep -Milliseconds 500
        Write-Host "Stopped test app process (PID $($script:app.Id))."
    } catch {
        Write-Host "Could not stop app process: $($_.Exception.Message)"
    }
} else {
    Write-Host 'No running test app process to stop.'
}

if (-not $KeepDb) {
    try { Drop-Database $httpDb; Write-Host "Dropped disposable DB $httpDb." } catch { Write-Host "Could not drop ${httpDb}: $($_.Exception.Message)" }
    try { Drop-Database $execDb; Write-Host "Dropped disposable DB $execDb." } catch { Write-Host "Could not drop ${execDb}: $($_.Exception.Message)" }
} else {
    Write-Host "Keeping disposable databases as requested: $httpDb, $execDb"
}

# ---- 35. Summary -----------------------------------------------------------
Write-Host ''
Write-Host '====================================================================='
Write-Host ' FULL-SCALE TEST SUMMARY'
Write-Host '====================================================================='
Write-Host (" Passed : {0}" -f $script:pass)
Write-Host (" Failed : {0}" -f $script:fail)
Write-Host (" Defects: {0} (counted within FAILs above)" -f $script:defect)
Write-Host (" Notes  : {0}" -f $script:notes)
Write-Host (" Total  : {0}" -f ($script:pass + $script:fail))
Write-Host '---------------------------------------------------------------------'

$failed = @($script:results | Where-Object { $_.Status -eq 'FAIL' })
if ($failed.Count -gt 0) {
    Write-Host ''
    Write-Host 'FAILURES / DEFECTS:'
    foreach ($f in $failed) {
        Write-Host (" - {0} {1}" -f $f.Id, $f.Name)
        Write-Host ("   {0}" -f $f.Detail)
    }
} else {
    Write-Host 'No failures.'
}

$noted = @($script:results | Where-Object { $_.Status -eq 'NOTE' })
if ($noted.Count -gt 0) {
    Write-Host ''
    Write-Host 'NOTES:'
    foreach ($n in $noted) {
        Write-Host (" - {0} {1}: {2}" -f $n.Id, $n.Name, $n.Detail)
    }
}

# Save a machine-readable log
$logPath = Join-Path $root 'tests\tests_outputs\full-scale-test-results.log'
$lines = @()
$lines += "GIU Germany Connect full-scale test run"
$lines += "Started context: $((Get-Date).ToString('s'))"
$lines += "Passed=$($script:pass) Failed=$($script:fail) Defects=$($script:defect) Notes=$($script:notes) Total=$($script:pass + $script:fail)"
$lines += ''
foreach ($r in $script:results) {
    $lines += ("[{0}] {1} {2}{3}" -f $r.Status, $r.Id, $r.Name, $(if ($r.Detail) { " :: $($r.Detail)" } else { '' }))
}
Set-Content -Path $logPath -Value ($lines -join "`r`n") -Encoding UTF8
Write-Host ''
Write-Host ("Detailed log: {0}" -f $logPath)

if ($script:fail -gt 0) { exit 1 } else { exit 0 }


