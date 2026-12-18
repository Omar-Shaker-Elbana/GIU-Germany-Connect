# =============================================================================
# GIU Germany Connect - full project acceptance tests (all five components)
# -----------------------------------------------------------------------------
# NON-INVASIVE: this script never edits application source code. It builds the
# web project, deploys disposable localhost databases, starts a disposable app
# instance and exercises every component over HTTP and SQL:
#
#   General        System Admin, account registration, login, roles, profiles
#   Component 1    Catalogue (programs, partner universities, courses),
#                  student profiles, opportunities
#   Component 2    Cooperation agreements and professor visits
#   Component 3    Student opportunity browsing and applications
#   Component 4    Interviews, decisions and participations
#   Component 5    Research projects, notifications and reports
#
# It also verifies the static project inventory (every controller action, view,
# model, helper and database object) and the seed data. The assertions describe
# CORRECT behaviour, not the current behaviour. Checks that fail are reported as
# implementation problems.
#
# Coverage definition used here: every controller action, every Razor view,
# every model/helper file and every database object is either exercised over
# HTTP/SQL or verified statically. This is behavioural coverage of the project,
# not a line-coverage instrumentation report.
#
# Usage:
#   powershell -ExecutionPolicy Bypass -File .\comprehensive-project-test.ps1
#   powershell -ExecutionPolicy Bypass -File .\comprehensive-project-test.ps1 -KeepDb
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
$tmp = Join-Path $preferredTemp 'giu-comprehensive-run'
if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue }
New-Item -ItemType Directory -Force -Path $tmp | Out-Null

$script:sqlServer = 'localhost'
$script:base = 'http://127.0.0.1:5099'
$httpDb = 'GIU_Comprehensive_Http'
$execDb = 'GIU_Comprehensive_Exec'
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
    throw 'App did not become ready on http://127.0.0.1:5099 within 32 seconds.'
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

# =============================================================================
# 1b. Static project inventory - every controller action, view, model, helper
#     and database object is present and wired.
# =============================================================================
Write-Host ''
Write-Host '=== 1b. Static project inventory ==='

$controllersDir = Join-Path $webDir 'Controllers'
$modelsDir      = Join-Path $webDir 'Models'
$helpersDir     = Join-Path $webDir 'helpers'
$viewsDir       = Join-Path $webDir 'Views'
$dbProcsDir     = Join-Path $root 'GIU_Germany_Connect_DB\dbo\StoredProcedures'
$dbFuncsDir     = Join-Path $root 'GIU_Germany_Connect_DB\dbo\Functions'

Check-Equal 'SRC-001' 'Project contains all 15 MVC controllers' '15' (Get-ChildItem $controllersDir -Filter *.cs -File).Count
Check-Equal 'SRC-002' 'Project contains all 58 model files' '58' (Get-ChildItem $modelsDir -Filter *.cs -File).Count
Check-Equal 'SRC-003' 'Project contains all 7 helper files' '7' (Get-ChildItem $helpersDir -Filter *.cs -File).Count
Check-Equal 'SRC-004' 'Project contains all 58 Razor views' '58' (Get-ChildItem $viewsDir -Recurse -Filter *.cshtml -File).Count
Check-Equal 'SRC-005' 'Database project contains all 85 stored-procedure definitions' '85' (Get-ChildItem $dbProcsDir -Filter *.sql -File).Count
Check-Equal 'SRC-006' 'Database project contains all 49 table-valued functions' '49' (Get-ChildItem $dbFuncsDir -Filter *.sql -File).Count

$programText = Get-Content (Join-Path $webDir 'Program.cs') -Raw
Check 'SRC-007' 'Program.cs registers MVC, sessions, EF Core, routing and authorization' (
    $programText -match 'AddControllersWithViews' -and
    $programText -match 'AddDistributedMemoryCache' -and
    $programText -match 'UseSession' -and
    $programText -match 'AddDbContext<GIUGermanyConnectContext>' -and
    $programText -match 'UseRouting' -and
    $programText -match 'UseAuthorization' -and
    $programText -match 'MapControllerRoute'
) 'expected MVC, session, EF Core, routing and authorization middleware in Program.cs'

$csprojText = Get-Content $webProj -Raw
Check 'SRC-008' 'Web project targets .NET 10 with EF Core SQL Server 10.0.15 and nullable enabled' (
    $csprojText -match '<TargetFramework>net10\.0</TargetFramework>' -and
    $csprojText -match 'Microsoft\.EntityFrameworkCore\.SqlServer" Version="10\.0\.15' -and
    $csprojText -match '<Nullable>enable</Nullable>'
) 'expected net10.0 + EF Core SQL Server 10.0.15 + nullable enabled'

Check 'SRC-009' 'Development connection string points at LocalDB (development database is never touched by tests)' (
    (Get-Content (Join-Path $webDir 'appsettings.json') -Raw) -match '\(localdb\)\\\\MSSQLLocalDB;Database=GIU_Germany_Connect'
) 'expected (localdb)\MSSQLLocalDB;Database=GIU_Germany_Connect'

$expectedControllers = @('Account','Admin','Agreements','CatalogueAdmin','Courses','Home','Notifications','Opportunities','ProfessorVisits','Reports','Research','Selection','StudentApplications','StudentParticipations','StudentProfile')
$missingControllers = @()
foreach ($c in $expectedControllers) {
    $p = Join-Path $controllersDir ($c + 'Controller.cs')
    if (-not (Test-Path $p)) { $missingControllers += $c }
}
Check 'SRC-010' 'Every expected controller file exists' ($missingControllers.Count -eq 0) ("missing: " + ($missingControllers -join ', '))

$expectedActions = @{
    'Account' = @('Login','RegisterAdmin','SwitchRole','Logout','Profile','Avatar','ProfilePicture')
    'Admin' = @('Index','AddStudent','AddGiuAcademic','AddPartnerProfessor','AddCompanyRep','ViewPerson','UpdateAccountStatus')
    'Agreements' = @('Index','Create','UpdateStatus','Expiring','PartnerHistory')
    'CatalogueAdmin' = @('Index','AddProgram','AddPartnerUniversity')
    'Courses' = @('Index','Details','Create')
    'Home' = @('Index','Privacy','Error')
    'Notifications' = @('Index','Read','Send')
    'Opportunities' = @('Index','Details','Create','Edit','AddEligibleProgram')
    'ProfessorVisits' = @('Index','Details','Schedule','RequestVisit','AddAgendaItem','UpdateStatus')
    'Reports' = @('Partners','FillRates')
    'Research' = @('Index','Create','Join')
    'Selection' = @('Index','ScheduleInterview','DecideApplication','CreateParticipation')
    'StudentApplications' = @('Index','Eligible','Details','Apply','MyApplications','Withdraw')
    'StudentParticipations' = @('Interviews','Participations')
    'StudentProfile' = @('Index','Edit','CompletedCourses','AddCompletedCourse','Skills','AddSkill')
}
$missingActions = @()
foreach ($c in $expectedActions.Keys) {
    $text = Get-Content (Join-Path $controllersDir ($c + 'Controller.cs')) -Raw
    foreach ($a in $expectedActions[$c]) {
        if ($text -notmatch ('\b' + [regex]::Escape($a) + '\s*\(')) { $missingActions += ($c + '/' + $a) }
    }
}
Check 'SRC-011' 'Every controller action (66) is declared in its controller' ($missingActions.Count -eq 0) ("missing: " + ($missingActions -join ', '))

$expectedViews = @(
    'Account/Login','Account/Profile','Account/ProfilePicture','Account/RegisterAdmin',
    'Admin/AddCompanyRep','Admin/AddGiuAcademic','Admin/AddPartnerProfessor','Admin/AddStudent','Admin/Index','Admin/ViewPerson',
    'Agreements/Create','Agreements/Expiring','Agreements/Index','Agreements/PartnerHistory','Agreements/UpdateStatus',
    'CatalogueAdmin/AddPartnerUniversity','CatalogueAdmin/AddProgram','CatalogueAdmin/Index',
    'Courses/Create','Courses/Details','Courses/Index',
    'Home/Index','Home/Privacy',
    'Notifications/Index','Notifications/Send',
    'Opportunities/AddEligibleProgram','Opportunities/Create','Opportunities/Details','Opportunities/Edit','Opportunities/Index',
    'ProfessorVisits/Details','ProfessorVisits/Index','ProfessorVisits/ProfessorIndex','ProfessorVisits/RequestVisit','ProfessorVisits/Schedule',
    'Reports/FillRates','Reports/Partners',
    'Research/Create','Research/Index','Research/Projects',
    'Selection/Index',
    'Shared/Error','Shared/_Layout','Shared/_StatusMessages','Shared/_StudentProfileNav','Shared/_ValidationScriptsPartial',
    'StudentApplications/Details','StudentApplications/Eligible','StudentApplications/Index','StudentApplications/MyApplications',
    'StudentParticipations/Interviews','StudentParticipations/Participations',
    'StudentProfile/CompletedCourses','StudentProfile/Edit','StudentProfile/Index','StudentProfile/Skills',
    '_ViewImports','_ViewStart'
)
$missingViews = @()
foreach ($v in $expectedViews) {
    if (-not (Test-Path (Join-Path $viewsDir ($v + '.cshtml')))) { $missingViews += $v }
}
Check 'SRC-012' 'Every expected Razor view exists' ($missingViews.Count -eq 0) ("missing: " + ($missingViews -join ', '))

$layoutText = Get-Content (Join-Path $viewsDir 'Shared\_Layout.cshtml') -Raw
$layoutLinks = @('Courses','Agreements','ProfessorVisits','Opportunities','Selection','StudentParticipations','StudentApplications','StudentProfile','Notifications','Research','Reports','CatalogueAdmin','Admin')
$missingLinks = @()
foreach ($l in $layoutLinks) { if ($layoutText -notmatch ('asp-controller="' + $l + '"')) { $missingLinks += $l } }
Check 'SRC-013' 'Navigation layout links to every component area' ($missingLinks.Count -eq 0) ("missing: " + ($missingLinks -join ', '))

$badProcFiles = @()
foreach ($f in Get-ChildItem $dbProcsDir -Filter *.sql -File) {
    $t = Get-Content $f.FullName -Raw
    if ($t -notmatch '(?i)CREATE\s+(OR\s+ALTER\s+)?PROC(EDURE)?') { $badProcFiles += $f.BaseName }
}
Check 'SRC-014' 'Every stored-procedure file contains a CREATE PROCEDURE definition' ($badProcFiles.Count -eq 0) ("invalid: " + ($badProcFiles -join ', '))

$badFuncFiles = @()
foreach ($f in Get-ChildItem $dbFuncsDir -Filter *.sql -File) {
    $t = Get-Content $f.FullName -Raw
    if ($t -notmatch '(?i)CREATE\s+(OR\s+ALTER\s+)?FUNCTION') { $badFuncFiles += $f.BaseName }
}
Check 'SRC-015' 'Every function file contains a CREATE FUNCTION definition' ($badFuncFiles.Count -eq 0) ("invalid: " + ($badFuncFiles -join ', '))

$allSource = Get-ChildItem $webDir -Recurse -File -Include *.cs,*.cshtml | Where-Object { $_.FullName -notmatch '\\(bin|obj)\\' } | ForEach-Object { Get-Content $_.FullName -Raw }
$notImplemented = @($allSource | Where-Object { $_ -match 'NotImplementedException|TODO:\s*implement' }).Count
Check-Equal 'SRC-016' 'No application source file contains an unimplemented placeholder' '0' $notImplemented

$expectedModels = @('AccountRoles','AgendaItem','Application','ApplicationDocument','CatalogueViewModels','CompanyRep','Component2ViewModels','CooperationAgreement','Course','CourseEquivalency','DashboardViewModels','Department','DevSession','ErrorViewModel','Faculty','Field','FundingOpportunity','GeneralMoU','Giu','GiuAcademic','GiuParticipate','Interview','Interviewer','MobAgrSemester','Mobility','MobilityAgreement','MobilityProgram','Notification','OppLanguageReq','Opportunity','OppRelevantDate','Participation','PartnerDepartment','PartnerProfessor','PartnerProgram','PartnerUniversity','Person','PpParticipate','ProfessorVisit','Program','ProgramParticipation','ProjectDeadline','ResearchAgreement','ResearchArea','ResearchOutput','ResearchProject','ResearchViewModels','SelectionViewModels','ShortProgram','Skill','Student','StudentInterest','StudentProfileViewModels','SystemAdmin','ThesisTopic','TopicProvider','University','VisitOutcome')
$missingModels = @()
foreach ($m in $expectedModels) { if (-not (Test-Path (Join-Path $modelsDir ($m + '.cs')))) { $missingModels += $m } }
Check 'SRC-017' 'Every expected domain/view model file exists' ($missingModels.Count -eq 0) ("missing: " + ($missingModels -join ', '))

$expectedHelpers = @('CvReferenceValidator','DbClock','LoginThrottle','PersonFieldValidator','RegisterAdminGuardAttribute','SqlErrorHelper','SqlTextValidator')
$missingHelpers = @()
foreach ($h in $expectedHelpers) { if (-not (Test-Path (Join-Path $helpersDir ($h + '.cs')))) { $missingHelpers += $h } }
Check 'SRC-018' 'Every expected helper/attribute file exists' ($missingHelpers.Count -eq 0) ("missing: " + ($missingHelpers -join ', '))

Write-Host ''
Write-Host '=== 2. Deploying disposable databases ==='
Deploy-Database $httpDb $false
$tableCount = Sql-Scalar $httpDb "SELECT COUNT(*) FROM sys.tables WHERE is_ms_shipped = 0;"
Check-Equal 'DB-001' 'HTTP database deployed from Correct_SQL (Tables + Procedures + Insertions)' '67' $tableCount

$execDeployed = $true
$execError = ''
try { Deploy-Database $execDb $true } catch { $execDeployed = $false; $execError = $_.Exception.Message }
Check 'DB-002' 'Executions database deployed and Executions.sql ran without error' $execDeployed $execError

Check-Equal 'DB-003' 'Deployed database contains all 85 stored procedures' '85' (Sql-Scalar $httpDb "SELECT COUNT(*) FROM sys.procedures WHERE is_ms_shipped = 0;")
Check-Equal 'DB-004' 'Deployed database contains all 49 user functions' '49' (Sql-Scalar $httpDb "SELECT COUNT(*) FROM sys.objects WHERE is_ms_shipped = 0 AND type IN ('FN','IF','TF','FS','FT');")
Check-Equal 'DB-005' 'Every table in Tables.sql was created (67 real tables)' '67' (Sql-Scalar $httpDb "SELECT COUNT(*) FROM sys.tables WHERE is_ms_shipped = 0;")
Check 'DB-006' 'Schema declares primary and foreign keys' ((Sql-Scalar $httpDb "SELECT COUNT(*) FROM sys.foreign_keys;") -ge 50) ("foreign keys: " + (Sql-Scalar $httpDb "SELECT COUNT(*) FROM sys.foreign_keys;"))

$seedCounts = [ordered]@{
    Person = 19; Student = 8; GIU_Academic = 4; Partner_Professor = 4; Company_Rep = 2
    Interviewer = 4; Topic_Provider = 5; Notification = 7; Opportunity = 11; Application = 21
    Application_Document = 13; Interview = 7; Participation = 7; Research_Project = 3; Research_Output = 5
    Funding_Opportunity = 4; Cooperation_Agreement = 7; Professor_Visit = 5; Agenda_Item = 6
    Course = 12; Program = 6; University = 6; Student_Skill = 13; Completed_Course = 12
}
$seedProblems = @()
foreach ($t in $seedCounts.Keys) {
    $actual = Sql-Scalar $httpDb ("SELECT COUNT(*) FROM dbo.[" + $t + "];")
    if ([string]$actual -ne [string]$seedCounts[$t]) { $seedProblems += ("$t expected $($seedCounts[$t]) actual $actual") }
}
Check 'DB-007' 'Insertions.sql seeded every expected row' ($seedProblems.Count -eq 0) ($seedProblems -join '; ')

Check-Equal 'DB-008' 'All 19 seeded accounts have a 32-char salt + SHA-256 hash (length 97)' '19|97' (Sql-Scalar $httpDb "SELECT CONCAT(COUNT(*),'|',MIN(LEN([password]))) FROM dbo.Person WHERE [password] IS NOT NULL;")
Check-Equal 'DB-009' 'Seed accounts are Active except the two deliberate suspended/inactive students' '17|1|1' (Sql-Scalar $httpDb "SELECT CONCAT(SUM(CASE WHEN account_status='Active' THEN 1 ELSE 0 END),'|',SUM(CASE WHEN account_status='Suspended' THEN 1 ELSE 0 END),'|',SUM(CASE WHEN account_status='Inactive' THEN 1 ELSE 0 END)) FROM dbo.Person;")
Check 'DB-010' 'All database constraints are satisfied by the seed data' ((Sql-Scalar $httpDb "SET NOCOUNT ON; IF EXISTS (SELECT 1 FROM sys.check_constraints WHERE is_disabled = 1) SELECT 1 ELSE SELECT 0;") -eq '0') 'expected no disabled check constraints'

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
# 8. Components 1, 3, 4 and 5 - catalogue, applications, selection and research
# =============================================================================
Write-Host ''
Write-Host '=== 8. Component 1: catalogue, student profiles and opportunities ==='

# Topic-provider fixture: person 19 has no role row in the seed, so adding only
# Topic_Provider gives a clean topic-provider session (the seeded providers all
# hold a higher-priority role, so UserLogin would never select TopicProvider).
Sql-Exec $httpDb "INSERT INTO dbo.Topic_Provider (person_id) VALUES (19);"
$tpJar = New-Jar 'topic19'
$r = Login-As 'sherif.gamal@giu.example' $seedPass $tpJar
Check-LoginOk 'C1-000' 'Topic-provider fixture account logs in' $r

# ---- 8a. Academic catalogue (CatalogueAdmin) -------------------------------
$r = Http-Request -Path '/CatalogueAdmin' -Jar $anonJar
Check 'C1-001' 'Anonymous catalogue access redirects to login' (($r.Status -eq 302) -and ($r.Location -like '/Account/Login*')) ("HTTP {0} Location '{1}'" -f $r.Status, $r.Location)
$r = Http-Request -Path '/CatalogueAdmin' -Jar $studentJar
Check-Status 'C1-002' 'Student cannot open the catalogue admin area' $r 403
$r = Http-Request -Path '/CatalogueAdmin' -Jar $coordJar
Check-Status 'C1-003' 'Coordinator cannot open the catalogue admin area' $r 403
$r = Http-Request -Path '/CatalogueAdmin' -Jar $adminJar
Check-Status 'C1-004' 'Admin can open the catalogue landing page' $r 200
Check-Contains 'C1-005' 'Catalogue landing page links all three catalogue tasks' $r.Body 'Academic Catalogue'

$r = Http-Request -Path '/CatalogueAdmin/AddProgram' -Jar $adminJar
Check-Status 'C1-006' 'Admin can open the add-program form' $r 200
Check-Contains 'C1-007' 'Add-program form lists departments' $r.Body 'Computer Science'

$r = Submit-Page '/CatalogueAdmin/AddProgram' '/CatalogueAdmin/AddProgram' @{ Name = 'BSc Computer Science'; DegreeLevel = 'Bachelor'; TotalCreditHours = '144'; Description = 'Duplicate'; DeptId = '1' } $adminJar
Check-Status 'C1-008' 'Duplicate program name in the same department is rejected' $r 200
Check-Contains 'C1-009' 'Duplicate program shows a clear message' $r.Body 'This department already has a program with that name. Use a different name or choose another department.'

$r = Submit-Page '/CatalogueAdmin/AddProgram' '/CatalogueAdmin/AddProgram' @{ Name = "C1 Bad Department $runTag"; DegreeLevel = 'Master'; TotalCreditHours = '90'; Description = 'Bad department'; DeptId = '9999' } $adminJar
Check-Status 'C1-010' 'Program with a nonexistent department is rejected' $r 200
Check-Contains 'C1-011' 'Nonexistent department shows a clear message' $r.Body 'The selected department does not exist. Choose a department from the list.'

$r = Submit-Page '/CatalogueAdmin/AddProgram' '/CatalogueAdmin/AddProgram' @{ Name = $nonLatinName; DegreeLevel = 'Master'; TotalCreditHours = '90'; Description = 'Non-Latin'; DeptId = '1' } $adminJar
Check 'C1-012' 'Non-Latin program name is rejected instead of being stored as question marks' (($r.Status -eq 200) -and ($r.Body -like '*contains characters that this system cannot store*')) ("expected HTTP 200 with a storage validation message, actual HTTP {0}: {1}" -f $r.Status, (Shorten $r.Body 200))

$newProgramName = "C1 Program $runTag"
$r = Submit-Page '/CatalogueAdmin/AddProgram' '/CatalogueAdmin/AddProgram' @{ Name = $newProgramName; DegreeLevel = 'Master'; TotalCreditHours = '90'; Description = 'C1 programme description'; DeptId = '1' } $adminJar
Check-Status 'C1-013' 'Valid program creation redirects back to the form' $r 302
Check-Location 'C1-014' 'Program creation redirects to AddProgram' $r '/CatalogueAdmin/AddProgram'
$newProgramId = Sql-Scalar $httpDb "SELECT program_id FROM dbo.Program WHERE name = '$newProgramName';"
Check 'C1-015' 'New program row exists' ($newProgramId -match '^\d+$') ("program_id: {0}" -f $newProgramId)
Check-Equal 'C1-016' 'New program stores degree level, credit hours, description and department' "Master|90|C1 programme description|1" (Sql-Scalar $httpDb "SELECT CONCAT(degree_level,'|',total_credit_hours,'|',description,'|',dept_id) FROM dbo.Program WHERE program_id = $newProgramId;")
$r = Http-Request -Path '/CatalogueAdmin/AddProgram' -Jar $adminJar
Check-Contains 'C1-017' 'Successful program creation shows a success message' $r.Body 'was added successfully.'

$r = Http-Request -Path '/CatalogueAdmin/AddPartnerUniversity' -Jar $adminJar
Check-Status 'C1-018' 'Admin can open the add-partner-university form' $r 200
Check-Contains 'C1-019' 'Add-university form renders the partnership status selector' $r.Body 'Partnership status'

$r = Submit-Page '/CatalogueAdmin/AddPartnerUniversity' '/CatalogueAdmin/AddPartnerUniversity' @{ Name = 'Technical University of Berlin'; Country = 'Germany'; City = 'Berlin'; Description = 'Duplicate'; PartnershipStatus = 'Active'; ContactInfo = 'old@example.org' } $adminJar
Check-Status 'C1-020' 'Duplicate partner university is rejected' $r 200
Check-Contains 'C1-021' 'Duplicate university shows a clear message' $r.Body 'A university with that name already exists in that country. Check the name and country.'

$newUniName = "C1 Partner University $runTag"
$r = Submit-Page '/CatalogueAdmin/AddPartnerUniversity' '/CatalogueAdmin/AddPartnerUniversity' @{ Name = $newUniName; Country = 'Germany'; City = 'Munich'; Description = 'C1 partner description'; PartnershipStatus = 'Active'; ContactInfo = 'partner-contact@example.org' } $adminJar
Check-Status 'C1-022' 'Valid partner university creation redirects back to the form' $r 302
Check-Location 'C1-023' 'Partner university creation redirects to AddPartnerUniversity' $r '/CatalogueAdmin/AddPartnerUniversity'
$newUniId = Sql-Scalar $httpDb "SELECT uni_id FROM dbo.University WHERE name = '$newUniName';"
Check 'C1-024' 'New university row exists' ($newUniId -match '^\d+$') ("uni_id: {0}" -f $newUniId)
Check-Equal 'C1-025' 'New university stores country, city and description' "Germany|Munich|C1 partner description" (Sql-Scalar $httpDb "SELECT CONCAT(country,'|',city,'|',description) FROM dbo.University WHERE uni_id = $newUniId;")
Check-Equal 'C1-026' 'New partner university stores status and contact information' 'Active|partner-contact@example.org' (Sql-Scalar $httpDb "SELECT CONCAT(partnership_status,'|',contact_info) FROM dbo.Partner_University WHERE uni_id = $newUniId;")
$r = Http-Request -Path '/CatalogueAdmin/AddPartnerUniversity' -Jar $adminJar
Check-Contains 'C1-027' 'Successful university creation shows a success message' $r.Body 'was added successfully.'

$profilePage = Http-Request -Path '/StudentProfile/Edit' -Jar $studentJar
$token = Get-Token $profilePage.Body
$r = Http-Request -Method POST -Path '/CatalogueAdmin/AddProgram' -Form @{ Name = 'C1 Forbidden Program'; DegreeLevel = 'Master'; TotalCreditHours = '90'; DeptId = '1'; __RequestVerificationToken = $token } -Jar $studentJar
Check-Status 'C1-028' 'Student POST to add a program is forbidden' $r 403
$loginPage = Http-Request -Path '/Account/Login' -Jar $anonJar
$token = Get-Token $loginPage.Body
$r = Http-Request -Method POST -Path '/CatalogueAdmin/AddProgram' -Form @{ Name = 'C1 Anonymous Program'; DegreeLevel = 'Master'; TotalCreditHours = '90'; DeptId = '1'; __RequestVerificationToken = $token } -Jar $anonJar
Check 'C1-029' 'Anonymous POST to add a program redirects to login' (($r.Status -eq 302) -and ($r.Location -like '/Account/Login*')) ("HTTP {0} Location '{1}'" -f $r.Status, $r.Location)

# ---- 8b. Courses -----------------------------------------------------------
$r = Http-Request -Path '/Courses' -Jar $anonJar
Check 'C1-030' 'Anonymous course access redirects to login' (($r.Status -eq 302) -and ($r.Location -like '/Account/Login*')) ("HTTP {0} Location '{1}'" -f $r.Status, $r.Location)
$r = Http-Request -Path '/Courses' -Jar $studentJar
Check-Status 'C1-031' 'Student can browse the course catalogue' $r 200
Check-Contains 'C1-032' 'Student catalogue explains the program filter' $r.Body 'Showing courses for your program.'
Check-Contains 'C1-033' 'Student sees courses from their own program' $r.Body 'CSEN101'
Check-NotContains 'C1-034' 'Student does not see courses from another program' $r.Body 'DSEN201'
$r = Http-Request -Path '/Courses' -Jar $adminJar
Check-Status 'C1-035' 'Admin can browse the full course catalogue' $r 200
Check-Contains 'C1-036' 'Admin catalogue includes courses from every program' $r.Body 'DSEN201'
Check-Contains 'C1-037' 'Admin catalogue offers the add-course action' $r.Body 'Add course'
$r = Http-Request -Path '/Courses' -Jar $coordJar
Check-Contains 'C1-038' 'Non-student roles see the full catalogue' $r.Body 'MCTR101'

$r = Http-Request -Path '/Courses/Details/1' -Jar $studentJar
Check-Status 'C1-039' 'Student can open course details' $r 200
Check-Contains 'C1-040' 'Course details show the course code and title' $r.Body 'Introduction to Programming'
$r = Http-Request -Path '/Courses/Details/9999' -Jar $studentJar
Check-Status 'C1-041' 'Missing course details return 404' $r 404
$r = Http-Request -Path '/Courses/Details' -Jar $studentJar
Check-Status 'C1-042' 'Course details without an id return 404' $r 404
$r = Http-Request -Path '/Courses/Create' -Jar $studentJar
Check-Status 'C1-043' 'Student cannot open the add-course form' $r 403
$r = Http-Request -Path '/Courses/Create' -Jar $anonJar
Check 'C1-044' 'Anonymous add-course access redirects to login' (($r.Status -eq 302) -and ($r.Location -like '/Account/Login*')) ("HTTP {0} Location '{1}'" -f $r.Status, $r.Location)
$r = Http-Request -Path '/Courses/Create' -Jar $adminJar
Check-Status 'C1-045' 'Admin can open the add-course form' $r 200
Check-Contains 'C1-046' 'Add-course form lists programs' $r.Body 'BSc Computer Science'

$r = Submit-Page '/Courses/Create' '/Courses/Create' @{ Code = "C1BAD$runTag"; Title = 'Bad program course'; CreditHours = '6'; Level = '1'; ProgramId = '9999' } $adminJar
Check-Status 'C1-047' 'Course with a nonexistent program is rejected' $r 200
Check-Contains 'C1-048' 'Nonexistent program shows a clear message' $r.Body 'The selected program does not exist. Choose a program from the list.'
$r = Submit-Page '/Courses/Create' '/Courses/Create' @{ Code = 'CSEN101'; Title = 'Duplicate code course'; CreditHours = '6'; Level = '1'; ProgramId = '1' } $adminJar
Check-Status 'C1-049' 'Course with a duplicate code is rejected' $r 200
Check-Contains 'C1-050' 'Duplicate course code shows a clear message' $r.Body 'A course with this code already exists. Use a different course code.'

$newCourseCode = "C1$runTag"
$newCourseTitle = 'C1 Test Course'
$r = Submit-Page '/Courses/Create' '/Courses/Create' @{ Code = $newCourseCode; Title = $newCourseTitle; CreditHours = '6'; Level = '1'; ProgramId = '1' } $adminJar
Check-Status 'C1-051' 'Valid course creation redirects to the catalogue' $r 302
Check-Location 'C1-052' 'Course creation redirects to /Courses' $r '/Courses'
$newCourseId = Sql-Scalar $httpDb "SELECT course_id FROM dbo.Course WHERE code = '$newCourseCode';"
Check 'C1-053' 'New course row exists' ($newCourseId -match '^\d+$') ("course_id: {0}" -f $newCourseId)
Check-Equal 'C1-054' 'New course stores code, title, credit hours, level and program' "$newCourseCode|$newCourseTitle|6|1|1" (Sql-Scalar $httpDb "SELECT CONCAT(code,'|',title,'|',credit_hours,'|',level,'|',program_id) FROM dbo.Course WHERE course_id = $newCourseId;")
$r = Http-Request -Path '/Courses' -Jar $adminJar
Check-Contains 'C1-055' 'Successful course creation shows a success message' $r.Body 'was added successfully.'
$r = Submit-Page '/StudentProfile/Edit' '/Courses/Create' @{ Code = 'C1NOPE'; Title = 'Nope'; CreditHours = '6'; Level = '1'; ProgramId = '1' } $studentJar
Check-Status 'C1-056' 'Student POST to add a course is forbidden' $r 403

# ---- 8c. Student profile ---------------------------------------------------
$r = Http-Request -Path '/StudentProfile' -Jar $anonJar
Check 'C1-057' 'Anonymous student-profile access redirects to login' (($r.Status -eq 302) -and ($r.Location -like '/Account/Login*')) ("HTTP {0} Location '{1}'" -f $r.Status, $r.Location)
$r = Http-Request -Path '/StudentProfile' -Jar $coordJar
Check-Status 'C1-058' 'Coordinator cannot open the student profile area' $r 403
$r = Http-Request -Path '/StudentProfile' -Jar $studentJar
Check-Status 'C1-059' 'Student can open their profile' $r 200
Check-Contains 'C1-060' 'Profile shows the signed-in student' $r.Body 'Ahmed Hassan'
Check-Contains 'C1-061' 'Profile resolves the program, department and faculty' $r.Body 'BSc Computer Science'
Check-Contains 'C1-062' 'Profile shows the completed-profile data' $r.Body '25-1001'

$r = Http-Request -Path '/StudentProfile/Edit' -Jar $studentJar
Check-Status 'C1-063' 'Student can open the profile update form' $r 200
Check-Contains 'C1-064' 'Profile update form renders the language level choices' $r.Body 'Update my profile'
$r = Submit-Page '/StudentProfile/Edit' '/StudentProfile/Edit' @{ CurrentSemester = '6'; LanguageLevel = 'Z9'; Cv = 'cv/ahmed_hassan.pdf' } $studentJar
Check-Status 'C1-065' 'Invalid language level is rejected with the form' $r 200
Check-Contains 'C1-066' 'Invalid language level shows a clear message' $r.Body 'Choose a language level from the list (A1 to C2).'
$r = Submit-Page '/StudentProfile/Edit' '/StudentProfile/Edit' @{ CurrentSemester = '6'; LanguageLevel = 'C1'; Cv = 'cv/ahmed_hassan.pdf' } $studentJar
Check-Status 'C1-067' 'Valid profile update redirects to the profile' $r 302
Check-Location 'C1-068' 'Profile update redirects to /StudentProfile' $r '/StudentProfile'
Check-Equal 'C1-069' 'Profile update persists semester, language level and CV' '6|C1|cv/ahmed_hassan.pdf' (Sql-Scalar $httpDb "SELECT CONCAT(current_semester,'|',language_level,'|',cv) FROM dbo.Student WHERE person_id = 1;")
$r = Http-Request -Path '/StudentProfile' -Jar $studentJar
Check-Contains 'C1-070' 'Successful profile update shows a success message' $r.Body 'Your profile was updated successfully.'
$r = Submit-Page '/StudentProfile/Edit' '/StudentProfile/Edit' @{ CurrentSemester = '5'; LanguageLevel = 'B2'; Cv = 'cv/ahmed_hassan.pdf' } $studentJar
Check-Equal 'C1-071' 'Profile update can restore the seeded semester and language level' '5|B2|cv/ahmed_hassan.pdf' (Sql-Scalar $httpDb "SELECT CONCAT(current_semester,'|',language_level,'|',cv) FROM dbo.Student WHERE person_id = 1;")

$r = Http-Request -Path '/StudentProfile/CompletedCourses' -Jar $studentJar
Check-Status 'C1-072' 'Student can open the completed-courses page' $r 200
Check-Contains 'C1-073' 'Completed courses show the program filter note' $r.Body 'Showing courses for your program.'
Check-Contains 'C1-074' 'Completed courses list the seeded completed courses' $r.Body 'CSEN101'
$r = Submit-Page '/StudentProfile/CompletedCourses' '/StudentProfile/AddCompletedCourse' @{ courseId = '3' } $studentJar
Check-Status 'C1-075' 'Recording a completed course redirects back to the list' $r 302
Check-Equal 'C1-076' 'Completed course is stored for the student' '1' (Sql-Scalar $httpDb "SELECT COUNT(*) FROM dbo.Completed_Course WHERE student_id = 1 AND course_id = 3;")
$r = Http-Request -Path '/StudentProfile/CompletedCourses' -Jar $studentJar
Check-Contains 'C1-077' 'Successful course record shows a success message' $r.Body 'Course recorded as completed.'
$r = Submit-Page '/StudentProfile/CompletedCourses' '/StudentProfile/AddCompletedCourse' @{ courseId = '1' } $studentJar
Check-Status 'C1-078' 'Recording a duplicate completed course redirects back' $r 302
$r = Http-Request -Path '/StudentProfile/CompletedCourses' -Jar $studentJar
Check-Contains 'C1-079' 'Duplicate completed course shows a clear message' $r.Body 'You have already recorded this course as completed.'
$r = Submit-Page '/StudentProfile/CompletedCourses' '/StudentProfile/AddCompletedCourse' @{ courseId = '9999' } $studentJar
Check-Status 'C1-080' 'Recording a nonexistent completed course redirects back' $r 302
$r = Http-Request -Path '/StudentProfile/CompletedCourses' -Jar $studentJar
Check-Contains 'C1-081' 'Nonexistent completed course shows a clear message' $r.Body 'That course does not exist. Choose a course from the list.'

$r = Http-Request -Path '/StudentProfile/Skills' -Jar $studentJar
Check-Status 'C1-082' 'Student can open the skills page' $r 200
Check-Contains 'C1-083' 'Skills page lists the seeded skills' $r.Body 'Python Programming'
$r = Submit-Page '/StudentProfile/Skills' '/StudentProfile/AddSkill' @{ skillId = '3' } $studentJar
Check-Status 'C1-084' 'Adding a skill redirects back to the list' $r 302
Check-Equal 'C1-085' 'Skill is stored for the student' '1' (Sql-Scalar $httpDb "SELECT COUNT(*) FROM dbo.Student_Skill WHERE student_id = 1 AND skill_id = 3;")
$r = Http-Request -Path '/StudentProfile/Skills' -Jar $studentJar
Check-Contains 'C1-086' 'Successful skill addition shows a success message' $r.Body 'Skill added to your profile.'
$r = Submit-Page '/StudentProfile/Skills' '/StudentProfile/AddSkill' @{ skillId = '1' } $studentJar
Check-Status 'C1-087' 'Adding a duplicate skill redirects back' $r 302
$r = Http-Request -Path '/StudentProfile/Skills' -Jar $studentJar
Check-Contains 'C1-088' 'Duplicate skill shows a clear message' $r.Body 'You have already added this skill.'
$r = Submit-Page '/StudentProfile/Skills' '/StudentProfile/AddSkill' @{ skillId = '9999' } $studentJar
Check-Status 'C1-089' 'Adding a nonexistent skill redirects back' $r 302
$r = Http-Request -Path '/StudentProfile/Skills' -Jar $studentJar
Check-Contains 'C1-090' 'Nonexistent skill shows a clear message' $r.Body 'That skill does not exist. Choose a skill from the list.'

# ---- 8d. Opportunities ----------------------------------------------------
$r = Http-Request -Path '/Opportunities' -Jar $anonJar
Check 'C1-091' 'Anonymous opportunity access redirects to login' (($r.Status -eq 302) -and ($r.Location -like '/Account/Login*')) ("HTTP {0} Location '{1}'" -f $r.Status, $r.Location)
$r = Http-Request -Path '/Opportunities' -Jar $studentJar
Check 'C1-092' 'Students are sent to the student application browser' (($r.Status -eq 302) -and ($r.Location -like '/StudentApplications*')) ("HTTP {0} Location '{1}'" -f $r.Status, $r.Location)
$r = Http-Request -Path '/Opportunities' -Jar $coordJar
Check-Status 'C1-093' 'Coordinator can open the management opportunity list' $r 200
Check-Contains 'C1-094' 'Management list includes seeded opportunities' $r.Body 'Berlin Summer School on AI'
Check-Contains 'C1-095' 'Management list offers the eligible-program action' $r.Body 'Add Eligible Program'

$r = Http-Request -Path '/Opportunities/Create' -Jar $coordJar
Check-Status 'C1-096' 'Coordinator can open the create-opportunity form' $r 200
Check-Contains 'C1-097' 'Coordinator create form offers program types' $r.Body 'Mobility Program'
$r = Submit-Page '/Opportunities/Create' '/Opportunities/Create' @{ Title = "C1 Bad Type $runTag"; Description = 'Bad type'; Type = 'Thesis'; AppOpenDate = $todayStr; AppCloseDate = $today.AddDays(30).ToString('yyyy-MM-dd'); Capacity = '2'; LocationMode = 'Online'; AgreementId = '1' } $coordJar
Check-Status 'C1-098' 'Coordinator cannot create a thesis through the coordinator form' $r 200
Check-Contains 'C1-099' 'Coordinator type restriction shows a clear message' $r.Body 'Coordinators can create only Short Program or Mobility Program opportunities.'
$r = Submit-Page '/Opportunities/Create' '/Opportunities/Create' @{ Title = "C1 Missing Short Details $runTag"; Description = 'Missing details'; Type = 'Short Program'; AppOpenDate = $todayStr; AppCloseDate = $today.AddDays(30).ToString('yyyy-MM-dd'); Capacity = '2'; LocationMode = 'Online' } $coordJar
Check-Contains 'C1-100' 'Short program without its required details is rejected' $r.Body 'Short Program requires agreement, host university, duration, and location.'
$r = Submit-Page '/Opportunities/Create' '/Opportunities/Create' @{ Title = "C1 Missing Dates $runTag"; Description = 'Missing dates'; Type = 'Short Program'; AppOpenDate = ''; AppCloseDate = ''; Capacity = '2'; LocationMode = 'Online'; AgreementId = '1'; duration = '1 week'; location = 'Berlin'; hostUniId = '2' } $coordJar
Check-Contains 'C1-101' 'Opportunity without dates is rejected' $r.Body 'Application open and close dates are required.'
$r = Submit-Page '/Opportunities/Create' '/Opportunities/Create' @{ Title = "C1 Zero Capacity $runTag"; Description = 'Zero capacity'; Type = 'Short Program'; AppOpenDate = $todayStr; AppCloseDate = $today.AddDays(30).ToString('yyyy-MM-dd'); Capacity = '0'; LocationMode = 'Online'; AgreementId = '1'; duration = '1 week'; location = 'Berlin'; hostUniId = '2' } $coordJar
Check-Contains 'C1-102' 'Opportunity with zero capacity is rejected' $r.Body 'Capacity must be a positive number.'
$r = Submit-Page '/Opportunities/Create' '/Opportunities/Create' @{ Title = "C1 Bad Date Order $runTag"; Description = 'Bad date order'; Type = 'Short Program'; AppOpenDate = $today.AddDays(10).ToString('yyyy-MM-dd'); AppCloseDate = $today.AddDays(5).ToString('yyyy-MM-dd'); Capacity = '2'; LocationMode = 'Online'; AgreementId = '1'; duration = '1 week'; location = 'Berlin'; hostUniId = '2' } $coordJar
Check-Contains 'C1-103' 'Opportunity with a close date before the open date is rejected' $r.Body 'The application close date cannot be before the open date.'

$shortTitle = "C1 Short Program $runTag"
$shortOpen = $todayStr
$shortClose = $today.AddDays(45).ToString('yyyy-MM-dd')
$r = Submit-Page '/Opportunities/Create' '/Opportunities/Create' @{ Title = $shortTitle; Description = 'C1 short program description'; Type = 'Short Program'; AppOpenDate = $shortOpen; AppCloseDate = $shortClose; Capacity = '5'; LocationMode = 'Online'; AgreementId = '1'; duration = '2 weeks'; location = 'Berlin'; hostingArrangements = 'Hostel stay'; hostUniId = '2' } $coordJar
Check-Status 'C1-104' 'Valid short-program creation redirects to the list' $r 302
Check-Location 'C1-105' 'Short-program creation redirects to /Opportunities' $r '/Opportunities'
$shortOppId = Sql-Scalar $httpDb "SELECT opp_id FROM dbo.Opportunity WHERE title = '$shortTitle';"
Check 'C1-106' 'Short-program opportunity row exists' ($shortOppId -match '^\d+$') ("opp_id: {0}" -f $shortOppId)
Check-Equal 'C1-107' 'Short program stores type, status, dates, capacity, location mode and agreement' "Short Program|Open|$shortOpen|$shortClose|5|Online|1" (Sql-Scalar $httpDb "SELECT CONCAT([type],'|',status,'|',CONVERT(varchar(10),app_open_date,120),'|',CONVERT(varchar(10),app_close_date,120),'|',capacity,'|',location_mode,'|',agreement_id) FROM dbo.Opportunity WHERE opp_id = $shortOppId;")
Check-Equal 'C1-108' 'Short program stores its duration, location, arrangements and host university' '2 weeks|Berlin|Hostel stay|2' (Sql-Scalar $httpDb "SELECT CONCAT(duration,'|',location,'|',hosting_arrangements,'|',host_uni_id) FROM dbo.Short_Program WHERE opp_id = $shortOppId;")
$rShortList = Http-Request -Path '/Opportunities' -Jar $coordJar

$mobTitle = "C1 Mobility Program $runTag"
$mobOpen = $todayStr
$mobClose = $today.AddDays(60).ToString('yyyy-MM-dd')
$r = Submit-Page '/Opportunities/Create' '/Opportunities/Create' @{ Title = $mobTitle; Description = 'C1 mobility program description'; Type = 'Mobility Program'; AppOpenDate = $mobOpen; AppCloseDate = $mobClose; Capacity = '4'; LocationMode = 'Hybrid'; AgreementId = '2'; mobilityType = 'Exchange'; mobilityDuration = '6 months'; sendingUniId = '1'; mobilityHostUniId = '3' } $coordJar
Check-Status 'C1-109' 'Valid mobility-program creation redirects to the list' $r 302
$mobOppId = Sql-Scalar $httpDb "SELECT opp_id FROM dbo.Opportunity WHERE title = '$mobTitle';"
Check 'C1-110' 'Mobility-program opportunity row exists' ($mobOppId -match '^\d+$') ("opp_id: {0}" -f $mobOppId)
Check-Equal 'C1-111' 'Mobility program stores type, status and agreement' "Mobility Program|Open|2" (Sql-Scalar $httpDb "SELECT CONCAT([type],'|',status,'|',agreement_id) FROM dbo.Opportunity WHERE opp_id = $mobOppId;")
Check-Equal 'C1-112' 'Mobility program stores its type, duration and universities' 'Exchange|6 months|1|3' (Sql-Scalar $httpDb "SELECT CONCAT(mobility_type,'|',duration,'|',sending_uni_id,'|',host_uni_id) FROM dbo.Mobility_Program WHERE opp_id = $mobOppId;")
$r = Http-Request -Path '/Opportunities' -Jar $coordJar
Check-Contains 'C1-113' 'Successful short-program creation shows a success message' $rShortList.Body 'Short program created successfully.'
Check-Contains 'C1-114' 'Successful mobility-program creation shows a success message' $r.Body 'Mobility program created successfully.'

$r = Http-Request -Path '/Opportunities/Create' -Jar $tpJar
Check-Status 'C1-115' 'Topic provider can open the create-opportunity form' $r 200
Check-Contains 'C1-116' 'Topic provider create form offers the thesis type' $r.Body 'Thesis'
$r = Submit-Page '/Opportunities/Create' '/Opportunities/Create' @{ Title = "C1 Bad Supervisor $runTag"; Description = 'Bad supervisor'; Type = 'Thesis'; AppOpenDate = $todayStr; AppCloseDate = $today.AddDays(90).ToString('yyyy-MM-dd'); Capacity = '1'; LocationMode = 'Hybrid'; AgreementId = '4'; supervisorId = '9999' } $tpJar
Check-Contains 'C1-117' 'Thesis with a nonexistent supervisor is rejected' $r.Body 'The selected supervisor does not exist. Choose a GIU academic from the list.'
$thesisTitle = "C1 Thesis Topic $runTag"
$thesisOpen = $todayStr
$thesisClose = $today.AddDays(90).ToString('yyyy-MM-dd')
$r = Submit-Page '/Opportunities/Create' '/Opportunities/Create' @{ Title = $thesisTitle; Description = 'C1 thesis description'; Type = 'Short Program'; AppOpenDate = $thesisOpen; AppCloseDate = $thesisClose; Capacity = '1'; LocationMode = 'Hybrid'; AgreementId = '4'; expectedOutcomes = 'C1 expected outcomes'; fundingInfo = 'C1 funding'; travelInfo = 'C1 travel'; accommodationInfo = 'C1 accommodation'; supervisorId = '9'; coSupervisorId = '13' } $tpJar
Check-Status 'C1-118' 'Valid thesis-topic creation redirects to the list' $r 302
Check-Location 'C1-119' 'Thesis-topic creation redirects to /Opportunities' $r '/Opportunities'
$thesisOppId = Sql-Scalar $httpDb "SELECT opp_id FROM dbo.Opportunity WHERE title = '$thesisTitle';"
Check 'C1-120' 'Thesis opportunity row exists' ($thesisOppId -match '^\d+$') ("opp_id: {0}" -f $thesisOppId)
Check-Equal 'C1-121' 'Topic-provider type is forced to Thesis regardless of the submitted type' 'Thesis|Open|1|Hybrid|4' (Sql-Scalar $httpDb "SELECT CONCAT([type],'|',status,'|',capacity,'|',location_mode,'|',agreement_id) FROM dbo.Opportunity WHERE opp_id = $thesisOppId;")
Check-Equal 'C1-122' 'Thesis topic stores the provider, supervisor, co-supervisor and requirement details' "19|9|13|C1 expected outcomes|C1 funding|C1 travel|C1 accommodation" (Sql-Scalar $httpDb "SELECT CONCAT(provider_id,'|',supervisor_id,'|',co_supervisor_id,'|',expected_outcomes,'|',funding_info,'|',travel_info,'|',accommodation_info) FROM dbo.Thesis_Topic WHERE opp_id = $thesisOppId;")
$r = Http-Request -Path '/Opportunities' -Jar $tpJar
Check-Status 'C1-123' 'Topic provider can open their submitted-topic list' $r 200
Check-Contains 'C1-124' 'Topic provider list shows the newly submitted topic' $r.Body $thesisTitle
Check-Contains 'C1-125' 'Topic provider list shows a success message after creation' $r.Body 'Thesis topic submitted successfully.'

$r = Http-Request -Path '/Opportunities/Details/5' -Jar $coordJar
Check-Status 'C1-126' 'Coordinator can open details of a manageable opportunity' $r 200
Check-Contains 'C1-127' 'Coordinator details offer status editing and eligible-program management' $r.Body 'Add Eligible Program'
$r = Http-Request -Path '/Opportunities/Details/1' -Jar $studentJar
Check 'C1-128' 'Student opportunity details redirect to the application details page' (($r.Status -eq 302) -and ($r.Location -like '/StudentApplications/Details/1*')) ("HTTP {0} Location '{1}'" -f $r.Status, $r.Location)
$r = Http-Request -Path '/Opportunities/Details/1' -Jar $coordJar
Check-Status 'C1-129' 'Coordinator can still read a thesis they do not manage' $r 200
Check-Contains 'C1-130' 'Opportunity details show the thesis title' $r.Body 'Deep Learning for Medical Image Segmentation'
$r = Http-Request -Path '/Opportunities/Details/9999' -Jar $coordJar
Check-Status 'C1-131' 'Missing opportunity details return 404' $r 404
$r = Http-Request -Path '/Opportunities/Details/1' -Jar $anonJar
Check 'C1-132' 'Anonymous opportunity details redirect to login' (($r.Status -eq 302) -and ($r.Location -like '/Account/Login*')) ("HTTP {0} Location '{1}'" -f $r.Status, $r.Location)
$r = Http-Request -Path "/Opportunities/Details/$thesisOppId" -Jar $tpJar
Check-Status 'C1-133' 'Topic provider can open their own thesis details' $r 200
Check-Contains 'C1-134' 'Topic-provider details offer the thesis edit action' $r.Body 'Edit / Update Status'

$r = Http-Request -Path '/Opportunities/Edit/1' -Jar $coordJar
Check-Status 'C1-135' 'Coordinator cannot edit a thesis topic' $r 403
$r = Http-Request -Path '/Opportunities/Edit/5' -Jar $studentJar
Check-Status 'C1-136' 'Student cannot edit an opportunity' $r 403
$r = Http-Request -Path '/Opportunities/Edit/5' -Jar $anonJar
Check 'C1-137' 'Anonymous opportunity edit redirects to login' (($r.Status -eq 302) -and ($r.Location -like '/Account/Login*')) ("HTTP {0} Location '{1}'" -f $r.Status, $r.Location)
$r = Http-Request -Path '/Opportunities/Edit/5' -Jar $coordJar
Check-Status 'C1-138' 'Coordinator can open the edit form for a short program' $r 200
Check-Contains 'C1-139' 'Edit form renders the opportunity controls' $r.Body 'Edit Opportunity'
$r = Http-Request -Path "/Opportunities/Edit/$thesisOppId" -Jar $tpJar
Check-Status 'C1-140' 'Topic provider can open the edit form for a thesis' $r 200
$r = Submit-Page "/Opportunities/Edit/$thesisOppId" "/Opportunities/Edit/$thesisOppId" @{ status = 'Open'; description = 'C1 updated thesis description'; capacity = '5'; appCloseDate = '2027-01-31' } $tpJar
Check-Status 'C1-141' 'Topic-provider thesis update redirects to the list' $r 302
Check-Location 'C1-142' 'Thesis update redirects to /Opportunities' $r '/Opportunities'
Check-Equal 'C1-143' 'Thesis update persists status, description, capacity and close date' 'Open|5|2027-01-31|C1 updated thesis description' (Sql-Scalar $httpDb "SELECT CONCAT(status,'|',capacity,'|',CONVERT(varchar(10),app_close_date,120),'|',description) FROM dbo.Opportunity WHERE opp_id = $thesisOppId;")
$r = Http-Request -Path '/Opportunities' -Jar $tpJar
Check-Contains 'C1-144' 'Successful thesis update shows a success message' $r.Body 'Thesis topic updated.'
$r = Http-Request -Path '/Opportunities/Edit/5' -Jar $tpJar
Check-Status 'C1-145' 'Topic provider cannot edit a short program' $r 403

$r = Http-Request -Path '/Opportunities/AddEligibleProgram/3' -Jar $coordJar
Check-Status 'C1-146' 'Coordinator can open the eligible-program form' $r 200
Check-Contains 'C1-147' 'Eligible-program form lists degree programs' $r.Body 'BSc Computer Science'
$r = Http-Request -Path '/Opportunities/AddEligibleProgram/1' -Jar $studentJar
Check-Status 'C1-148' 'Student cannot manage eligible programs' $r 403
$r = Http-Request -Path '/Opportunities/AddEligibleProgram/1' -Jar $anonJar
Check 'C1-149' 'Anonymous eligible-program access redirects to login' (($r.Status -eq 302) -and ($r.Location -like '/Account/Login*')) ("HTTP {0} Location '{1}'" -f $r.Status, $r.Location)
$r = Submit-Page '/Opportunities/AddEligibleProgram/1' '/Opportunities/AddEligibleProgram' @{ oppId = '1'; programId = '1' } $coordJar
Check-Status 'C1-150' 'Duplicate eligible program redirects back to the form' $r 302
Check-Location 'C1-151' 'Duplicate eligible program redirects to the matching form' $r '/Opportunities/AddEligibleProgram/1'
$r = Http-Request -Path '/Opportunities/AddEligibleProgram/1' -Jar $coordJar
Check-Contains 'C1-152' 'Duplicate eligible program shows a clear message' $r.Body 'This program is already eligible for this opportunity. Choose a different program.'
$r = Submit-Page '/Opportunities/AddEligibleProgram/1' '/Opportunities/AddEligibleProgram' @{ oppId = '1'; programId = '5' } $coordJar
Check-Status 'C1-153' 'Valid eligible program redirects to the opportunity details' $r 302
Check-Location 'C1-154' 'Eligible-program creation redirects to details' $r '/Opportunities/Details/1'
Check-Equal 'C1-155' 'Eligible program is stored for the opportunity' '1' (Sql-Scalar $httpDb "SELECT COUNT(*) FROM dbo.Opp_Eligible_Program WHERE opp_id = 1 AND program_id = 5;")
$r = Submit-Page '/Opportunities/AddEligibleProgram/1' '/Opportunities/AddEligibleProgram' @{ oppId = '9999'; programId = '1' } $coordJar
Check-Status 'C1-156' 'Adding an eligible program to a missing opportunity returns 404' $r 404

# =============================================================================
# 9. Component 3 - student applications
# =============================================================================
Write-Host ''
Write-Host '=== 9. Component 3: student applications ==='

$r = Http-Request -Path '/StudentApplications' -Jar $anonJar
Check 'C3-001' 'Anonymous application browsing redirects to login' (($r.Status -eq 302) -and ($r.Location -like '/Account/Login*')) ("HTTP {0} Location '{1}'" -f $r.Status, $r.Location)
$r = Http-Request -Path '/StudentApplications' -Jar $studentJar
Check-Status 'C3-002' 'Student can browse open opportunities' $r 200
Check-Contains 'C3-003' 'Browse page renders the open-opportunity heading' $r.Body 'Open Opportunities'
Check-Contains 'C3-004' 'Browse page lists thesis opportunities' $r.Body 'Deep Learning for Medical Image Segmentation'
Check-Contains 'C3-005' 'Browse page lists short programs' $r.Body 'Berlin Summer School on AI'
$r = Http-Request -Path '/StudentApplications?type=Thesis' -Jar $studentJar
Check-Status 'C3-006' 'Type filter returns the browse page' $r 200
Check-Contains 'C3-007' 'Type filter keeps thesis opportunities' $r.Body 'Deep Learning for Medical Image Segmentation'
Check-NotContains 'C3-008' 'Type filter hides short programs' $r.Body 'Berlin Summer School on AI'

$r = Http-Request -Path '/StudentApplications/Eligible' -Jar $anonJar
Check 'C3-009' 'Anonymous eligible-opportunity access redirects to login' (($r.Status -eq 302) -and ($r.Location -like '/Account/Login*')) ("HTTP {0} Location '{1}'" -f $r.Status, $r.Location)
$r = Http-Request -Path '/StudentApplications/Eligible' -Jar $studentJar
Check-Status 'C3-010' 'Student can open the eligible-opportunity list' $r 200
Check-Contains 'C3-011' 'Eligible list explains how eligibility is decided' $r.Body 'based on your program, prerequisites, and skills'
Check-Contains 'C3-012' 'Eligible list includes a matching short program' $r.Body 'Berlin Summer School on AI'
Check-Contains 'C3-013' 'Eligible list includes a matching thesis' $r.Body 'NLP Chatbot for Customer Support'
Check-NotContains 'C3-014' 'Eligible list excludes opportunities for other programs' $r.Body 'Online Winter School on Data Science'

$r = Http-Request -Path '/StudentApplications/Details/5' -Jar $anonJar
Check 'C3-015' 'Anonymous opportunity details redirect to login' (($r.Status -eq 302) -and ($r.Location -like '/Account/Login*')) ("HTTP {0} Location '{1}'" -f $r.Status, $r.Location)
$r = Http-Request -Path '/StudentApplications/Details/5' -Jar $studentJar
Check-Status 'C3-016' 'Student can open an opportunity detail page' $r 200
Check-Contains 'C3-017' 'Opportunity details show the selected opportunity' $r.Body 'Berlin Summer School on AI'
Check-Contains 'C3-018' 'Opportunity details offer the apply form' $r.Body 'Application Info (optional)'
$r = Http-Request -Path '/StudentApplications/Details/9999' -Jar $studentJar
Check-Status 'C3-019' 'Missing opportunity details return 404' $r 404
$r = Http-Request -Path '/StudentApplications/Details' -Jar $studentJar
Check-Status 'C3-020' 'Opportunity details without an id return 404' $r 404

$r = Submit-Page '/StudentApplications/Details/5' '/StudentApplications/Apply' @{ oppId = '1'; info = 'C3 duplicate application' } $studentJar
Check-Status 'C3-021' 'Duplicate application redirects back to the opportunity' $r 302
Check-Location 'C3-022' 'Duplicate application redirects to details' $r '/StudentApplications/Details/1'
$r = Http-Request -Path '/StudentApplications/Details/1' -Jar $studentJar
Check-Contains 'C3-023' 'Duplicate application shows the stored application state' $r.Body 'You have already applied for this opportunity'
$r = Submit-Page '/StudentApplications/Details/5' '/StudentApplications/Apply' @{ oppId = '1'; info = 'C3 duplicate application' } $studentJar
Check-Status 'C3-024' 'Duplicate application is refused by the database procedure' $r 302
$r = Http-Request -Path '/StudentApplications/Details/1' -Jar $studentJar
Check-Contains 'C3-025' 'Duplicate application shows a clear message' $r.Body 'You have already applied for this opportunity'

$r = Submit-Page '/StudentApplications/Details/5' '/StudentApplications/Apply' @{ oppId = '6'; info = 'C3 ineligible application' } $studentJar
Check-Status 'C3-026' 'Ineligible application redirects back to the opportunity' $r 302
Check-Location 'C3-027' 'Ineligible application redirects to the matching details page' $r '/StudentApplications/Details/6'
$r = Http-Request -Path '/StudentApplications/Details/6' -Jar $studentJar
Check-Contains 'C3-028' 'Ineligible application shows the eligibility message' $r.Body 'You are not eligible for this opportunity'

$r = Submit-Page '/StudentApplications/Details/5' '/StudentApplications/Apply' @{ oppId = '5'; info = 'C3 eligible application' } $studentJar
Check-Status 'C3-029' 'Valid application redirects to the application list' $r 302
Check-Location 'C3-030' 'Valid application redirects to MyApplications' $r '/StudentApplications/MyApplications'
$c3AppId = Sql-Scalar $httpDb "SELECT app_id FROM dbo.Application WHERE student_id = 1 AND opp_id = 5;"
Check 'C3-031' 'Submitted application row exists' ($c3AppId -match '^\d+$') ("app_id: {0}" -f $c3AppId)
Check-Equal 'C3-032' 'Submitted application is stored as pending with its note' "Pending|C3 eligible application|1|5" (Sql-Scalar $httpDb "SELECT CONCAT(status,'|',info,'|',student_id,'|',opp_id) FROM dbo.Application WHERE app_id = $c3AppId;")
$r = Http-Request -Path '/StudentApplications/MyApplications' -Jar $studentJar
Check-Status 'C3-033' 'Student can open the application list' $r 200
Check-Contains 'C3-034' 'Application list shows the success message' $r.Body 'Application submitted successfully.'
Check-Contains 'C3-035' 'Application list shows the new opportunity' $r.Body 'Berlin Summer School on AI'
Check-Contains 'C3-036' 'Application list also shows earlier applications' $r.Body 'Deep Learning for Medical Image Segmentation'

$r = Submit-Page '/StudentApplications/MyApplications' '/StudentApplications/Withdraw' @{ appId = $c3AppId } $studentJar
Check-Status 'C3-037' 'Withdrawing a pending application redirects back to the list' $r 302
Check-Location 'C3-038' 'Withdraw redirects to MyApplications' $r '/StudentApplications/MyApplications'
Check-Equal 'C3-039' 'Withdrawn application status is persisted' 'Withdrawn' (Sql-Scalar $httpDb "SELECT status FROM dbo.Application WHERE app_id = $c3AppId;")
$r = Http-Request -Path '/StudentApplications/MyApplications' -Jar $studentJar
Check-Contains 'C3-040' 'Successful withdrawal shows a clear message' $r.Body 'Application withdrawn successfully.'
$r = Submit-Page '/StudentApplications/MyApplications' '/StudentApplications/Withdraw' @{ appId = $c3AppId } $studentJar
Check-Status 'C3-041' 'Withdrawing the same application again redirects back' $r 302
$r = Http-Request -Path '/StudentApplications/MyApplications' -Jar $studentJar
Check-Contains 'C3-042' 'Repeated withdrawal shows the unavailable message' $r.Body 'It was not found or is no longer pending.'
$r = Submit-Page '/StudentApplications/MyApplications' '/StudentApplications/Withdraw' @{ appId = '13' } $studentJar
Check-Status 'C3-043' 'Withdrawing another student application redirects back' $r 302
$r = Http-Request -Path '/StudentApplications/MyApplications' -Jar $studentJar
Check-Contains 'C3-044' 'Withdrawal is scoped to the signed-in student' $r.Body 'It was not found or is no longer pending.'

# =============================================================================
# 10. Component 4 - application selection and student participations
# =============================================================================
Write-Host ''
Write-Host '=== 10. Component 4: selection and student participations ==='

$r = Http-Request -Path '/Selection' -Jar $anonJar
Check-Status 'C4-001' 'Anonymous selection access is unauthorized' $r 401
$r = Http-Request -Path '/Selection' -Jar $studentJar
Check-Status 'C4-002' 'Student selection access is unauthorized' $r 401
$r = Http-Request -Path '/Selection' -Jar $coordJar
Check-Status 'C4-003' 'Coordinator can open the selection page' $r 200
Check-Contains 'C4-004' 'Selection page renders its heading' $r.Body 'Application selection'
Check-Contains 'C4-005' 'Selection page asks for an opportunity when no id is supplied' $r.Body 'Choose an opportunity'
$r = Http-Request -Path '/Selection?id=2' -Jar $coordJar
Check-Status 'C4-006' 'Coordinator can view applications for an opportunity' $r 200
Check-Contains 'C4-007' 'Application list shows the selected opportunity' $r.Body 'Scalable Graph Databases for Big Data'
Check-Contains 'C4-008' 'Application list shows the pending applicant' $r.Body 'Ahmed Hassan'
$r = Http-Request -Path '/Selection?id=9999' -Jar $coordJar
Check-Status 'C4-009' 'Missing selection opportunity returns 404' $r 404

$futureSlot = $today.AddDays(90).ToString('yyyy-MM-dd')
$r = Submit-Page '/Selection?id=2' '/Selection/ScheduleInterview/2' @{ appId = '20'; date = $futureSlot; time = '10:00'; location = '' } $coordJar
Check-Status 'C4-010' 'Interview without a location redirects back' $r 302
$r = Http-Request -Path '/Selection?id=2' -Jar $coordJar
Check-Contains 'C4-011' 'Interview without a location shows the validation message' $r.Body 'Enter a location or meeting mode up to 30 characters.'
$r = Submit-Page '/Selection?id=2' '/Selection/ScheduleInterview/2' @{ appId = '20'; date = $futureSlot; time = '10:00'; location = ('L' * 31) } $coordJar
Check-Status 'C4-012' 'Overlong interview location redirects back' $r 302
$r = Http-Request -Path '/Selection?id=2' -Jar $coordJar
Check-Contains 'C4-013' 'Overlong interview location shows the validation message' $r.Body 'Enter a location or meeting mode up to 30 characters.'
$r = Submit-Page '/Selection?id=2' '/Selection/ScheduleInterview/2' @{ appId = '20'; date = '2020-01-01'; time = '10:00'; location = 'Online' } $coordJar
Check-Status 'C4-014' 'Past interview date redirects back' $r 302
$r = Http-Request -Path '/Selection?id=2' -Jar $coordJar
Check-Contains 'C4-015' 'Past interview date shows the future-date message' $r.Body 'Choose a future date and time.'
$r = Submit-Page '/Selection?id=4' '/Selection/ScheduleInterview/4' @{ appId = '5'; date = $futureSlot; time = '10:00'; location = 'Online' } $coordJar
Check-Status 'C4-016' 'Interview for a decided application redirects back' $r 302
$r = Http-Request -Path '/Selection?id=4' -Jar $coordJar
Check-Contains 'C4-017' 'Decided application cannot be scheduled' $r.Body 'Choose a pending application.'
$r = Submit-Page '/Selection?id=2' '/Selection/ScheduleInterview/2' @{ appId = '9999'; date = $futureSlot; time = '10:00'; location = 'Online' } $coordJar
Check-Status 'C4-018' 'Interview for a missing application returns 404' $r 404
$r = Submit-Page '/Selection?id=2' '/Selection/ScheduleInterview/2' @{ appId = '20'; date = $futureSlot; time = '10:00'; location = 'Online' } $coordJar
Check-Status 'C4-019' 'Valid interview scheduling redirects back' $r 302
Check-Equal 'C4-020' 'Scheduled interview row is stored' '1' (Sql-Scalar $httpDb "SELECT COUNT(*) FROM dbo.Interview WHERE app_id = 20 AND [date] = '$futureSlot' AND CONVERT(varchar(5),[time],108) = '10:00';")
$r = Http-Request -Path '/Selection?id=2' -Jar $coordJar
Check-Contains 'C4-021' 'Successful interview scheduling shows a message' $r.Body 'Interview scheduled.'
$r = Submit-Page '/Selection?id=2' '/Selection/ScheduleInterview/2' @{ appId = '20'; date = $futureSlot; time = '10:00'; location = 'Online' } $coordJar
Check-Status 'C4-022' 'Duplicate interview slot redirects back' $r 302
$r = Http-Request -Path '/Selection?id=2' -Jar $coordJar
Check-Contains 'C4-023' 'Duplicate interview slot shows the conflict message' $r.Body 'This student already has an interview at that time. Choose another slot.'
$r = Submit-Page '/StudentProfile/Edit' '/Selection/ScheduleInterview/2' @{ appId = '20'; date = $futureSlot; time = '11:00'; location = 'Online' } $studentJar
Check-Status 'C4-024' 'Student cannot schedule an interview' $r 401

$r = Submit-Page '/Selection?id=2' '/Selection/DecideApplication/2' @{ appId = '20'; status = 'Bogus' } $coordJar
Check-Status 'C4-025' 'Invalid decision status returns HTTP 400' $r 400
$r = Submit-Page '/Selection?id=4' '/Selection/DecideApplication/4' @{ appId = '5'; status = 'Accepted' } $coordJar
Check-Status 'C4-026' 'Decision on a decided application redirects back' $r 302
$r = Http-Request -Path '/Selection?id=4' -Jar $coordJar
Check-Contains 'C4-027' 'Decision on a decided application shows the pending message' $r.Body 'Choose a pending application.'
$r = Submit-Page '/Selection?id=1' '/Selection/DecideApplication/1' @{ appId = '2'; status = 'Accepted' } $coordJar
Check-Status 'C4-028' 'Accepting a pending application redirects back' $r 302
Check-Equal 'C4-029' 'Accepted decision is stored' 'Accepted' (Sql-Scalar $httpDb "SELECT status FROM dbo.Application WHERE app_id = 2;")
$r = Http-Request -Path '/Selection?id=1' -Jar $coordJar
Check-Contains 'C4-030' 'Successful acceptance shows a message' $r.Body 'Application accepted.'
$r = Submit-Page '/Selection?id=9' '/Selection/DecideApplication/9' @{ appId = '15'; status = 'Rejected' } $coordJar
Check-Status 'C4-031' 'Rejecting a pending application redirects back' $r 302
Check-Equal 'C4-032' 'Rejected decision is stored' 'Rejected' (Sql-Scalar $httpDb "SELECT status FROM dbo.Application WHERE app_id = 15;")
$r = Http-Request -Path '/Selection?id=9' -Jar $coordJar
Check-Contains 'C4-033' 'Successful rejection shows a message' $r.Body 'Application rejected.'

$r = Submit-Page '/Selection?id=8' '/Selection/CreateParticipation/8' @{ appId = '13'; start = '2027-05-10'; end = '2027-05-01' } $coordJar
Check-Status 'C4-034' 'Participation with reversed dates redirects back' $r 302
$r = Http-Request -Path '/Selection?id=8' -Jar $coordJar
Check-Contains 'C4-035' 'Reversed participation dates show the date message' $r.Body 'Choose both dates with the end on or after the start.'
$r = Submit-Page '/Selection?id=9' '/Selection/CreateParticipation/9' @{ appId = '15'; start = '2027-06-01'; end = '2027-06-30' } $coordJar
Check-Status 'C4-036' 'Participation for a rejected application redirects back' $r 302
$r = Http-Request -Path '/Selection?id=9' -Jar $coordJar
Check-Contains 'C4-037' 'Rejected application cannot create a participation' $r.Body 'Accept the application first.'
$r = Submit-Page '/Selection?id=7' '/Selection/CreateParticipation/7' @{ appId = '9'; start = '2027-06-01'; end = '2027-06-30' } $coordJar
Check-Status 'C4-038' 'Participation for an existing record redirects back' $r 302
$r = Http-Request -Path '/Selection?id=7' -Jar $coordJar
Check-Contains 'C4-039' 'Existing participation shows the duplicate message' $r.Body 'Participation already exists. Refresh the list.'
$r = Submit-Page '/Selection?id=8' '/Selection/DecideApplication/8' @{ appId = '13'; status = 'Accepted' } $coordJar
Check-Status 'C4-040' 'Accepting the participation candidate redirects back' $r 302
$r = Submit-Page '/Selection?id=8' '/Selection/CreateParticipation/8' @{ appId = '13'; start = '2027-06-01'; end = '2027-06-30' } $coordJar
Check-Status 'C4-041' 'Valid participation creation redirects back' $r 302
Check-Equal 'C4-042' 'Participation row and its mobility record are stored' 'Active|2027-06-01|2027-06-30|3' (Sql-Scalar $httpDb "SELECT CONCAT(p.status,'|',CONVERT(varchar(10),p.start_date,120),'|',CONVERT(varchar(10),p.end_date,120),'|',m.host_uni_id) FROM dbo.Participation p INNER JOIN dbo.Mobility m ON m.part_id = p.part_id WHERE p.app_id = 13;")
$r = Http-Request -Path '/Selection?id=8' -Jar $coordJar
Check-Contains 'C4-043' 'Successful participation creation shows a message' $r.Body 'Participation created.'
$r = Submit-Page '/StudentProfile/Edit' '/Selection/CreateParticipation/8' @{ appId = '13'; start = '2027-06-01'; end = '2027-06-30' } $studentJar
Check-Status 'C4-044' 'Student cannot create a participation' $r 401

$r = Http-Request -Path '/StudentParticipations/Interviews' -Jar $anonJar
Check-Status 'C4-045' 'Anonymous interview access is unauthorized' $r 401
$r = Http-Request -Path '/StudentParticipations/Interviews' -Jar $coordJar
Check-Status 'C4-046' 'Coordinator cannot open the student interview list' $r 401
$r = Http-Request -Path '/StudentParticipations/Interviews' -Jar $studentJar
Check-Status 'C4-047' 'Student can open the interview list' $r 200
Check-Contains 'C4-048' 'Interview list shows the student interview' $r.Body 'Deep Learning for Medical Image Segmentation'
$r = Http-Request -Path '/StudentParticipations/Participations' -Jar $anonJar
Check-Status 'C4-049' 'Anonymous participation access is unauthorized' $r 401
$r = Http-Request -Path '/StudentParticipations/Participations' -Jar $coordJar
Check-Status 'C4-050' 'Coordinator cannot open the student participation list' $r 401
$r = Http-Request -Path '/StudentParticipations/Participations' -Jar $studentJar
Check-Status 'C4-051' 'Student can open the participation list' $r 200
Check-Contains 'C4-052' 'Participation list shows the student exchange' $r.Body 'Fall 2026 Exchange at TU Berlin'

# =============================================================================
# 11. Component 5 - research, notifications and reports
# =============================================================================
Write-Host ''
Write-Host '=== 11. Component 5: research, notifications and reports ==='

$r = Http-Request -Path '/Research' -Jar $anonJar
Check-Status 'C5-001' 'Anonymous research access is unauthorized' $r 401
$r = Http-Request -Path '/Research' -Jar $studentJar
Check-Status 'C5-002' 'Student research access is unauthorized' $r 401
$r = Http-Request -Path '/Research' -Jar $coordJar
Check-Status 'C5-003' 'Coordinator can open their research projects' $r 200
Check-Contains 'C5-004' 'Coordinator research page renders its heading' $r.Body 'My research projects'
Check-Contains 'C5-005' 'Coordinator research list shows a led project' $r.Body 'AI for Medical Imaging'
Check-Contains 'C5-006' 'Coordinator research list shows a co-investigated project' $r.Body 'Big Data Analytics for Smart Cities'
# Person 13 is both a topic provider and a partner professor, so UserLogin picks the
# higher-priority TopicProvider role. Person 14 is a partner professor only, which
# gives this fixture a clean PartnerProfessor session for the research actions.
$researchPartnerJar = New-Jar 'partner14'
$r = Login-As 'anna.rossi@polimi.example' $seedPass $researchPartnerJar
Check-LoginOk 'C5-006A' 'Partner-professor research fixture logs in' $r
$r = Http-Request -Path '/Research' -Jar $researchPartnerJar
Check-Status 'C5-007' 'Partner professor can open the research collaboration page' $r 200
Check-Contains 'C5-008' 'Partner page renders its heading' $r.Body 'Research collaboration'
Check-Contains 'C5-009' 'Partner page lists the project they joined' $r.Body 'AI for Medical Imaging'
Check-Contains 'C5-010' 'Partner page lists available projects' $r.Body 'Federated Learning for Privacy'

$r = Http-Request -Path '/Research/Create' -Jar $coordJar
Check-Status 'C5-011' 'Coordinator can open the create-project form' $r 200
Check-Contains 'C5-012' 'Create-project form explains the principal-investigator role' $r.Body 'You will be registered as the principal investigator.'
$r = Http-Request -Path '/Research/Create' -Jar $researchPartnerJar
Check-Status 'C5-013' 'Partner professor cannot create a research project' $r 401
$r = Http-Request -Path '/Research/Create' -Jar $studentJar
Check-Status 'C5-014' 'Student cannot create a research project' $r 401
$r = Submit-Page '/Research/Create' '/Research/Create' @{ Title = 'C5 Bad Dates'; Description = 'Bad dates'; AgreementId = '5'; StartDate = '2027-06-30'; EndDate = '2027-01-01' } $coordJar
Check-Status 'C5-015' 'Research project with reversed dates stays on the form' $r 200
Check-Contains 'C5-016' 'Reversed research dates show a clear message' $r.Body 'Choose an end date on or after the start date.'
$r = Submit-Page '/Research/Create' '/Research/Create' @{ Title = 'C5 Bad Agreement'; Description = 'Bad agreement'; AgreementId = '9999'; StartDate = '2027-01-01'; EndDate = '2027-06-30' } $coordJar
Check-Status 'C5-017' 'Research project with a missing agreement stays on the form' $r 200
Check-Contains 'C5-018' 'Missing research agreement shows a clear message' $r.Body 'Select a research agreement.'

$c5Title = "C5 Research Project $runTag"
$r = Submit-Page '/Research/Create' '/Research/Create' @{ Title = $c5Title; Description = 'C5 joint research description'; AgreementId = '5'; StartDate = '2027-01-01'; EndDate = '2027-06-30' } $coordJar
Check-Status 'C5-019' 'Valid research project creation redirects to the project list' $r 302
Check-Location 'C5-020' 'Research creation redirects to /Research' $r '/Research'
Check-Equal 'C5-021' 'New research project is stored with its agreement' "$c5Title|Active|2027-01-01|2027-06-30|5" (Sql-Scalar $httpDb "SELECT CONCAT(title,'|',status,'|',CONVERT(varchar(10),start_date,120),'|',CONVERT(varchar(10),end_date,120),'|',res_agreement_id) FROM dbo.Research_Project WHERE title = '$c5Title';")
Check-Equal 'C5-022' 'Creator is recorded as principal investigator' 'Principal Investigator' (Sql-Scalar $httpDb "SELECT role FROM dbo.GIU_Participates WHERE project_id = (SELECT project_id FROM dbo.Research_Project WHERE title = '$c5Title') AND academic_id = 9;")
$r = Http-Request -Path '/Research' -Jar $coordJar
Check-Contains 'C5-023' 'Successful research creation shows a message' $r.Body 'Project created. You are the principal investigator.'
Check-Contains 'C5-024' 'Research project list shows the new project' $r.Body $c5Title

$r = Submit-Page '/Research' '/Research/Join/2' @{ role = '' } $researchPartnerJar
Check-Status 'C5-025' 'Joining without a role redirects back' $r 302
$r = Http-Request -Path '/Research' -Jar $researchPartnerJar
Check-Contains 'C5-026' 'Missing project role shows a clear message' $r.Body 'Enter a project role of up to 50 characters.'
$r = Submit-Page '/Research' '/Research/Join/2' @{ role = ('R' * 51) } $researchPartnerJar
Check-Status 'C5-027' 'Joining with an overlong role redirects back' $r 302
$r = Http-Request -Path '/Research' -Jar $researchPartnerJar
Check-Contains 'C5-028' 'Overlong project role shows a clear message' $r.Body 'Enter a project role of up to 50 characters.'
$r = Submit-Page '/Research' '/Research/Join/9999' @{ role = 'Researcher' } $researchPartnerJar
Check-Status 'C5-029' 'Joining a missing project redirects back' $r 302
$r = Http-Request -Path '/Research' -Jar $researchPartnerJar
Check-Contains 'C5-030' 'Missing project shows the unavailable message' $r.Body 'This project is unavailable. Choose an active or planned project.'
$r = Submit-Page '/Research' '/Research/Join/1' @{ role = 'Researcher' } $researchPartnerJar
Check-Status 'C5-031' 'Joining an already joined project redirects back' $r 302
$r = Http-Request -Path '/Research' -Jar $researchPartnerJar
Check-Contains 'C5-032' 'Duplicate project join shows a clear message' $r.Body 'You already joined this project. See My projects below.'
$r = Submit-Page '/Research' '/Research/Join/2' @{ role = 'Data Scientist' } $researchPartnerJar
Check-Status 'C5-033' 'Valid project join redirects back' $r 302
Check-Equal 'C5-034' 'Project membership is stored with the chosen role' 'Data Scientist' (Sql-Scalar $httpDb "SELECT role FROM dbo.PP_Participates WHERE project_id = 2 AND partner_prof_id = 14;")
$r = Http-Request -Path '/Research' -Jar $researchPartnerJar
Check-Contains 'C5-035' 'Successful project join shows a message' $r.Body 'You joined the project.'
$r = Submit-Page '/StudentProfile/Edit' '/Research/Join/2' @{ role = 'Researcher' } $studentJar
Check-Status 'C5-036' 'Student cannot join a research project' $r 401
$r = Submit-Page '/Selection' '/Research/Join/2' @{ role = 'Researcher' } $coordJar
Check-Status 'C5-037' 'Coordinator cannot join a research project through the partner action' $r 401

$r = Http-Request -Path '/Notifications' -Jar $anonJar
Check 'C5-038' 'Anonymous notification access redirects to login' (($r.Status -eq 302) -and ($r.Location -like '/Account/Login*')) ("HTTP {0} Location '{1}'" -f $r.Status, $r.Location)
$r = Http-Request -Path '/Notifications' -Jar $studentJar
Check-Status 'C5-039' 'Student can open their notification inbox' $r 200
Check-Contains 'C5-040' 'Inbox shows read notifications' $r.Body 'Welcome to GIU Germany Connect'
Check-Contains 'C5-041' 'Inbox shows unread notifications' $r.Body 'Your interview is scheduled for 12 November'
$r = Http-Request -Path '/Notifications?unread=true' -Jar $studentJar
Check-Status 'C5-042' 'Unread filter returns the inbox' $r 200
Check-Contains 'C5-043' 'Unread filter keeps unread notifications' $r.Body 'Your interview is scheduled for 12 November'
Check-NotContains 'C5-044' 'Unread filter hides read notifications' $r.Body 'Welcome to GIU Germany Connect'
$r = Submit-Page '/Notifications' '/Notifications/Read' @{ id = '3'; unread = 'false' } $studentJar
Check-Status 'C5-045' 'Marking a notification as read redirects to the inbox' $r 302
Check-Equal 'C5-046' 'Notification read status is persisted' 'Read' (Sql-Scalar $httpDb "SELECT read_status FROM dbo.Notification WHERE notif_id = 3;")
$r = Http-Request -Path '/Notifications' -Jar $studentJar
Check-Contains 'C5-047' 'Successful read shows a clear message' $r.Body 'Notification marked as read.'
$r = Submit-Page '/Notifications' '/Notifications/Read' @{ id = '3'; unread = 'false' } $studentJar
Check-Status 'C5-048' 'Re-reading a notification redirects back' $r 302
$r = Http-Request -Path '/Notifications' -Jar $studentJar
Check-Contains 'C5-049' 'Re-reading an already-read notification remains idempotent' $r.Body 'Notification marked as read.'
$r = Submit-Page '/Notifications' '/Notifications/Read' @{ id = '1'; unread = 'false' } $studentJar
Check-Status 'C5-050' 'Reading another person notification redirects back' $r 302
$r = Http-Request -Path '/Notifications' -Jar $studentJar
Check-Contains 'C5-051' 'Notification reads are scoped to the recipient' $r.Body 'Notification unavailable. Refresh your inbox.'
$loginPage = Http-Request -Path '/Account/Login' -Jar $anonJar
$token = Get-Token $loginPage.Body
$r = Http-Request -Method POST -Path '/Notifications/Read' -Form @{ id = '3'; unread = 'false'; __RequestVerificationToken = $token } -Jar $anonJar
Check-Status 'C5-052' 'Anonymous notification read is unauthorized' $r 401

$r = Http-Request -Path '/Notifications/Send' -Jar $studentJar
Check-Status 'C5-053' 'Student cannot open the send-notification form' $r 401
$r = Http-Request -Path '/Notifications/Send' -Jar $anonJar
Check-Status 'C5-054' 'Anonymous send-notification access is unauthorized' $r 401
$r = Http-Request -Path '/Notifications/Send' -Jar $adminJar
Check-Status 'C5-055' 'Admin can open the send-notification form' $r 200
Check-Contains 'C5-056' 'Send form renders the recipient list' $r.Body 'Choose a person'
$r = Submit-Page '/Notifications/Send' '/Notifications/Send' @{ RecipientId = '9999'; Message = ''; Category = ''; Urgency = 'Bogus' } $adminJar
Check-Status 'C5-057' 'Invalid notification stays on the form' $r 200
Check-Contains 'C5-058' 'Missing notification recipient is reported' $r.Body 'Choose a recipient.'
Check-Contains 'C5-059' 'Missing notification message is reported' $r.Body 'Enter a message of up to 500 characters.'
Check-Contains 'C5-060' 'Missing notification category is reported' $r.Body 'Enter a category of up to 30 characters.'
Check-Contains 'C5-061' 'Invalid notification urgency is reported' $r.Body 'Choose an urgency level.'
$c5Message = "C5 Notification $runTag"
$r = Submit-Page '/Notifications/Send' '/Notifications/Send' @{ RecipientId = '1'; Message = $c5Message; Category = 'General'; Urgency = 'High' } $adminJar
Check-Status 'C5-062' 'Valid notification send redirects to the inbox' $r 302
Check-Location 'C5-063' 'Send redirects to /Notifications' $r '/Notifications'
Check-Equal 'C5-064' 'Sent notification is stored for the recipient' "1|General|High|Unread" (Sql-Scalar $httpDb "SELECT CONCAT(COUNT(*),'|',MIN(category),'|',MIN(urgency),'|',MIN(read_status)) FROM dbo.Notification WHERE recipient_id = 1 AND message = '$c5Message';")
$r = Http-Request -Path '/Notifications' -Jar $adminJar
Check-Contains 'C5-065' 'Successful send shows a clear message' $r.Body 'Notification sent.'
$r = Submit-Page '/Notifications' '/Notifications/Send' @{ RecipientId = '1'; Message = 'C5 forbidden notification'; Category = 'General'; Urgency = 'Low' } $studentJar
Check-Status 'C5-066' 'Student cannot send a notification' $r 401

$r = Http-Request -Path '/Reports/Partners' -Jar $anonJar
Check-Status 'C5-067' 'Anonymous partner report is unauthorized' $r 401
$r = Http-Request -Path '/Reports/Partners' -Jar $studentJar
Check-Status 'C5-068' 'Student partner report is unauthorized' $r 401
# Give person 19 a coordinator role but no agreements or visits, so the cooperation gate is false.
Sql-Exec $httpDb "INSERT INTO dbo.GIU_Academic (person_id, academic_rank, dept_id) VALUES (19, 'Lecturer', 1);"
$plainCoordJar = New-Jar 'plaincoord19'
$r = Login-As 'sherif.gamal@giu.example' $seedPass $plainCoordJar
Check-LoginOk 'C5-068A' 'Coordinator-without-cooperation fixture logs in' $r
$r = Http-Request -Path '/Reports/Partners' -Jar $plainCoordJar
Check-Status 'C5-069' 'Coordinator without cooperation duties cannot open the partner report' $r 401
$r = Http-Request -Path '/Reports/Partners' -Jar $coordJar
Check-Status 'C5-070' 'Cooperation coordinator can open the partner report' $r 200
Check-Contains 'C5-071' 'Partner report renders its heading' $r.Body 'Partner universities'
Check-Contains 'C5-072' 'Partner report lists partner universities' $r.Body 'Technical University of Berlin'
$r = Http-Request -Path '/Reports/FillRates' -Jar $anonJar
Check-Status 'C5-073' 'Anonymous fill-rate report is unauthorized' $r 401
$r = Http-Request -Path '/Reports/FillRates' -Jar $studentJar
Check-Status 'C5-074' 'Student fill-rate report is unauthorized' $r 401
$r = Http-Request -Path '/Reports/FillRates' -Jar $coordJar
Check-Status 'C5-075' 'Coordinator can open the fill-rate report' $r 200
Check-Contains 'C5-076' 'Fill-rate report renders its heading' $r.Body 'Opportunity fill rates'
Check-Contains 'C5-077' 'Fill-rate report lists an open opportunity' $r.Body 'Berlin Summer School on AI'
$r = Http-Request -Path '/Reports/FillRates' -Jar $coord10Jar
Check-Status 'C5-078' 'Every coordinator can open the fill-rate report' $r 200

# =============================================================================
# 12. SQL procedure smoke checks (isolated Executions database)
# =============================================================================
Write-Host ''
Write-Host '=== 12. Executions.sql smoke checks ==='
if ($execDeployed) {
    Check-Equal 'EXEC-01' 'Executions.sql created the three procedure-test agreements' '3' (Sql-Scalar $execDb "SELECT COUNT(*) FROM dbo.Cooperation_Agreement WHERE title IN ('Test Mobility Agreement','Test Research Agreement','Test General MoU');")
    Check-Equal 'EXEC-02' 'Executions.sql scheduled the procedure-test visit' '1|Scheduled' (Sql-Scalar $execDb "SELECT CONCAT(COUNT(*),'|',MIN(status)) FROM dbo.Professor_Visit WHERE purpose = 'Procedure test visit';")
    Check-Equal 'EXEC-03' 'Executions.sql completed visit 2 with a follow-up report' 'Completed|1' (Sql-Scalar $execDb "SELECT CONCAT(status,'|',CASE WHEN follow_up_report IS NULL OR follow_up_report = '' THEN 0 ELSE 1 END) FROM dbo.Professor_Visit WHERE visit_id = 2;")
    Check-Equal 'EXEC-04' 'Executions.sql added the agenda item to visit 1' '1' (Sql-Scalar $execDb "SELECT COUNT(*) FROM dbo.Agenda_Item WHERE title = 'Procedure Test Agenda Item';")
} else {
    Note-Result 'EXEC-00' 'Executions.sql smoke checks skipped because deployment failed' $execError
}

# =============================================================================
# 13. Results and cleanup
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
$logPath = Join-Path $root 'tests\tests_outputs\comprehensive-project-test-results.log'
$lines = @()
$lines += "GIU Germany Connect comprehensive project acceptance test run"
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
