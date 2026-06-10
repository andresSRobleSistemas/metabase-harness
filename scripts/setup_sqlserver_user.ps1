param(
    [string]$SqlHost           = "sql.internal.roble",
    [int]   $SqlPort           = 1433,
    [string]$DbName            = "Roble0000",
    [string]$Schema            = "reportes",
    [string]$UserName          = "INFORMES",
    [string]$SaUser            = "sa",
    [switch]$GrantDbDataReader,
    [switch]$DryRun
)

Add-Type -AssemblyName System.Data

Write-Host "======================================="
Write-Host " SETUP USUARIO SQL SERVER"
Write-Host "======================================="
Write-Host "Fecha  : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Write-Host "Equipo : $env:COMPUTERNAME"
Write-Host ""
Write-Host "  SQL Server : $SqlHost,$SqlPort"
Write-Host "  Base       : $DbName"
Write-Host "  Schema     : $Schema"
Write-Host "  Usuario    : $UserName"
Write-Host "  Admin SQL  : $SaUser"
Write-Host ""

if ($DryRun) {
    Write-Host "MODO DRYRUN: no se ejecuta ninguna operacion."
    Write-Host ""
    Write-Host "--- PLAN ---"
    Write-Host "  [1] Conectar a SQL Server con $SaUser"
    Write-Host "  [2] Verificar login $UserName a nivel servidor - crear si falta"
    Write-Host "  [3] Verificar usuario $UserName en $DbName - crear si falta"
    if ($GrantDbDataReader) {
        Write-Host "  [4] ALTER ROLE db_datareader ADD MEMBER $UserName (acceso lectura completo)"
    } else {
        Write-Host "  [4] GRANT SELECT ON SCHEMA::$Schema TO $UserName"
    }
    Write-Host "  [5] Verificar conexion con credenciales de $UserName"
    Write-Host ""
    Write-Host "  Passwords que se pediran:"
    Write-Host "  - $SaUser (sysadmin SQL Server)"
    Write-Host "  - $UserName (password a configurar)"
    Write-Host ""
    Write-Host "======================================="
    Write-Host " RESULTADO FINAL: DRYRUN completado"
    Write-Host "======================================="
    exit 0
}

# --- Passwords ---
Write-Host "Credenciales:"
$saSecure  = Read-Host "  Password $SaUser (sysadmin)" -AsSecureString
$saPass    = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto(
                 [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($saSecure))

$infSecure = Read-Host "  Password a configurar para $UserName" -AsSecureString
$infPass   = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto(
                 [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($infSecure))

$infPassEsc = $infPass.Replace("'", "''")

Write-Host ""

# --- Helpers ---
function New-SqlConn {
    param([string]$db, [string]$user, [string]$pass)
    $c = New-Object System.Data.SqlClient.SqlConnection
    $c.ConnectionString = "Server=$SqlHost,$SqlPort;Database=$db;User Id=$user;Password=$pass;Connect Timeout=15;TrustServerCertificate=True;"
    $c.Open()
    return $c
}

function Invoke-Scalar {
    param($conn, [string]$sql)
    $cmd = $conn.CreateCommand()
    $cmd.CommandText = $sql
    $cmd.CommandTimeout = 30
    return $cmd.ExecuteScalar()
}

function Invoke-NonQuery {
    param($conn, [string]$sql)
    $cmd = $conn.CreateCommand()
    $cmd.CommandText = $sql
    $cmd.CommandTimeout = 30
    $cmd.ExecuteNonQuery() | Out-Null
}

# --- [1] Conexion sysadmin ---
Write-Host "[1] Conectando a SQL Server ($SaUser)..."
try {
    $connMaster = New-SqlConn "master" $SaUser $saPass
    Write-Host "  PASS: Conexion exitosa."
} catch {
    Write-Host "FAIL: No se pudo conectar. Verificar host, puerto y credenciales."
    Write-Host "  $($_.Exception.Message)"
    $saPass = $null; $infPass = $null; $infPassEsc = $null
    exit 1
}

# --- [2] Login a nivel servidor ---
Write-Host "[2] Verificando login $UserName..."
try {
    $loginExists = [int](Invoke-Scalar $connMaster "SELECT COUNT(*) FROM sys.server_principals WHERE name = '$UserName' AND type_desc = 'SQL_LOGIN'") -gt 0
    if ($loginExists) {
        Write-Host "  INFO: Login $UserName ya existe - actualizando DEFAULT_DATABASE a master..."
        Invoke-NonQuery $connMaster "ALTER LOGIN [$UserName] WITH DEFAULT_DATABASE = [master]"
        Write-Host "  PASS: DEFAULT_DATABASE actualizado a master."
    } else {
        Invoke-NonQuery $connMaster "CREATE LOGIN [$UserName] WITH PASSWORD = '$infPassEsc', DEFAULT_DATABASE = [master], CHECK_POLICY = OFF"
        Write-Host "  PASS: Login $UserName creado."
    }
} catch {
    Write-Host "FAIL: Error al verificar/crear login $UserName."
    Write-Host "  $($_.Exception.Message)"
    $connMaster.Close()
    $saPass = $null; $infPass = $null; $infPassEsc = $null
    exit 1
}

# --- [3] Usuario en la base ---
Write-Host "[3] Verificando usuario $UserName en $DbName..."
try {
    $connDb     = New-SqlConn $DbName $SaUser $saPass
    $userExists = [int](Invoke-Scalar $connDb "SELECT COUNT(*) FROM sys.database_principals WHERE name = '$UserName'") -gt 0
    if ($userExists) {
        Write-Host "  INFO: Usuario $UserName ya existe en $DbName - remapeando login..."
        Invoke-NonQuery $connDb "ALTER USER [$UserName] WITH LOGIN = [$UserName]"
        Write-Host "  PASS: Mapeo usuario-login verificado."
    } else {
        Invoke-NonQuery $connDb "CREATE USER [$UserName] FOR LOGIN [$UserName]"
        Write-Host "  PASS: Usuario $UserName creado en $DbName."
    }
} catch {
    Write-Host "FAIL: Error al verificar/crear usuario en $DbName."
    Write-Host "  $($_.Exception.Message)"
    $connMaster.Close()
    $saPass = $null; $infPass = $null; $infPassEsc = $null
    exit 1
}

# --- [4] Permisos ---
if ($GrantDbDataReader) {
    Write-Host "[4] Otorgando db_datareader a $UserName en $DbName..."
    try {
        $roleExists = [int](Invoke-Scalar $connDb "SELECT COUNT(*) FROM sys.database_role_members rm JOIN sys.database_principals r ON r.principal_id = rm.role_principal_id JOIN sys.database_principals m ON m.principal_id = rm.member_principal_id WHERE r.name = 'db_datareader' AND m.name = '$UserName'") -gt 0
        if ($roleExists) {
            Write-Host "  INFO: $UserName ya es miembro de db_datareader - SKIP."
        } else {
            Invoke-NonQuery $connDb "ALTER ROLE db_datareader ADD MEMBER [$UserName]"
            Write-Host "  PASS: $UserName agregado a db_datareader (SELECT en todas las tablas)."
            Write-Host "  NOTA: Restringir a SCHEMA::[$Schema] cuando existan las vistas de reporte."
        }
    } catch {
        Write-Host "FAIL: Error al otorgar db_datareader."
        Write-Host "  $($_.Exception.Message)"
        $connMaster.Close(); $connDb.Close()
        $saPass = $null; $infPass = $null; $infPassEsc = $null
        exit 1
    }
} else {
    Write-Host "[4] Verificando schema $Schema en $DbName..."
    try {
        $schemaExists = [int](Invoke-Scalar $connDb "SELECT COUNT(*) FROM sys.schemas WHERE name = '$Schema'") -gt 0
        if ($schemaExists) {
            Invoke-NonQuery $connDb "GRANT SELECT ON SCHEMA::[$Schema] TO [$UserName]"
            Write-Host "  PASS: SELECT ON SCHEMA::$Schema otorgado a $UserName."
        } else {
            Write-Host "  WARN: Schema '$Schema' no existe en $DbName."
            Write-Host "  El schema debe crearse antes de otorgar permisos."
            Write-Host "  Cuando exista ejecutar: GRANT SELECT ON SCHEMA::[$Schema] TO [$UserName]"
            Write-Host "  O re-ejecutar: setup_sqlserver_user.ps1 -GrantDbDataReader para acceso completo de lectura."
        }
    } catch {
        Write-Host "FAIL: Error al verificar/otorgar permisos en schema $Schema."
        Write-Host "  $($_.Exception.Message)"
        $connMaster.Close(); $connDb.Close()
        $saPass = $null; $infPass = $null; $infPassEsc = $null
        exit 1
    }
}

$connMaster.Close()
$connDb.Close()

# --- [5] Verificar conexion con INFORMES ---
Write-Host "[5] Verificando conexion con $UserName..."
try {
    $connTest = New-SqlConn $DbName $UserName $infPass
    if ($GrantDbDataReader) {
        $tablas = [int](Invoke-Scalar $connTest "SELECT COUNT(*) FROM INFORMATION_SCHEMA.TABLES")
        $connTest.Close()
        Write-Host "  PASS: Conexion exitosa. Tablas visibles en $DbName`: $tablas"
    } else {
        $tablas = [int](Invoke-Scalar $connTest "SELECT COUNT(*) FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = '$Schema'")
        $connTest.Close()
        Write-Host "  PASS: Conexion exitosa. Tablas en schema $Schema`: $tablas"
    }
} catch {
    Write-Host "FAIL: No se pudo conectar con $UserName."
    Write-Host "  $($_.Exception.Message)"
    $saPass = $null; $infPass = $null; $infPassEsc = $null
    exit 1
}

$saPass = $null; $infPass = $null; $infPassEsc = $null

Write-Host ""
Write-Host "======================================="
Write-Host " RESULTADO FINAL: PASS"
Write-Host "======================================="
Write-Host ""
Write-Host "  Usuario  : $UserName"
Write-Host "  Base     : $DbName"
Write-Host "  Schema   : $Schema"
if ($GrantDbDataReader) {
    Write-Host "  Permisos : db_datareader (SELECT en todas las tablas de $DbName)"
} else {
    Write-Host "  Permisos : SELECT ON SCHEMA::$Schema"
}
