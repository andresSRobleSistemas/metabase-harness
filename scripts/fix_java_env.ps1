$javaHome = "C:\Program Files\Eclipse Adoptium\jdk-21.0.11.10-hotspot"
$javaBin  = "$javaHome\bin"
$psqlBin  = "C:\Program Files\PostgreSQL\18\bin"

$machinePath = [System.Environment]::GetEnvironmentVariable("PATH", "Machine")

[System.Environment]::SetEnvironmentVariable("JAVA_HOME", $javaHome, "Machine")

if ($machinePath -notlike "*Eclipse Adoptium*") {
    $machinePath = "$machinePath;$javaBin"
    Write-Host "PASS: Java agregado al PATH del sistema."
} else {
    Write-Host "INFO: Java ya estaba en PATH del sistema."
}

if ($machinePath -notlike "*PostgreSQL\18*") {
    $machinePath = "$machinePath;$psqlBin"
    Write-Host "PASS: psql agregado al PATH del sistema."
} else {
    Write-Host "INFO: psql ya estaba en PATH del sistema."
}

[System.Environment]::SetEnvironmentVariable("PATH", $machinePath, "Machine")

$env:JAVA_HOME = $javaHome
$env:PATH      = "$env:PATH;$javaBin;$psqlBin"

Write-Host ""
Write-Host "JAVA_HOME : $env:JAVA_HOME"
Write-Host ""
java -version
Write-Host ""
psql --version
