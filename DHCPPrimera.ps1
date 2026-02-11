# Solicitar parámetros al usuario
$ipserver = Read-Host "Introduce la dirección IP del servidor (por ejemplo, 169.254.150.1)"
$ipinicio = Read-Host "Introduce la IP inicial del ámbito (por ejemplo, 169.254.150.200)"
$ipfinal = Read-Host "Introduce la IP final del ámbito (por ejemplo, 169.254.150.250)"
$masck = Read-Host "Introduce la máscara de subred (por ejemplo, 255.255.255.0)"
$interfaceAlias = Read-Host "Introduce el nombre de la interfaz de red (por ejemplo, Ethernet 2)"

# Función para validar una dirección IP
function Test-IPAddress {
    param (
        [string]$ip
    )
    return $ip -match "^\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3}$"
}

# Función para validar la máscara de subred
function Test-SubnetMask {
    param (
        [string]$mask
    )
    return $mask -match "^\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3}$"
}

# Validar la dirección IP del servidor
if (-not (Test-IPAddress $ipserver)) {
    Write-Host "Error: La dirección IP del servidor ($ipserver) no es válida." -ForegroundColor Red
    exit
}

# Validar la IP inicial del ámbito
if (-not (Test-IPAddress $ipinicio)) {
    Write-Host "Error: La IP inicial del ámbito ($ipinicio) no es válida." -ForegroundColor Red
    exit
}

# Validar la IP final del ámbito
if (-not (Test-IPAddress $ipfinal)) {
    Write-Host "Error: La IP final del ámbito ($ipfinal) no es válida." -ForegroundColor Red
    exit
}

# Validar la máscara de subred
if (-not (Test-SubnetMask $masck)) {
    Write-Host "Error: La máscara de subred ($masck) no es válida." -ForegroundColor Red
    exit
}

# Validar que la interfaz de red exista
if (-not (Get-NetAdapter -Name $interfaceAlias -ErrorAction SilentlyContinue)) {
    Write-Host "Error: La interfaz de red '$interfaceAlias' no existe. Verifica el nombre de la interfaz." -ForegroundColor Red
    exit
}

# Validar que el rango de IPs sea válido
if ([System.Net.IPAddress]::Parse($ipinicio).Address -ge [System.Net.IPAddress]::Parse($ipfinal).Address) {
    Write-Host "Error: La IP inicial ($ipinicio) debe ser menor que la IP final ($ipfinal)." -ForegroundColor Red
    exit
}

# Instalar el rol DHCP y las herramientas de administración
Write-Host "Instalando el rol de DHCP y las herramientas de administración..." -ForegroundColor Green
Install-WindowsFeature -Name DHCP -IncludeManagementTools

# Configurar la dirección IP estática en la interfaz de red
Write-Host "Configurando la dirección IP estática en la interfaz '$interfaceAlias'..." -ForegroundColor Green
New-NetIPAddress -InterfaceAlias $interfaceAlias -IPAddress $ipserver -PrefixLength 24

# Crear el ámbito DHCP
Write-Host "Creando el ámbito DHCP 'aprobados'..." -ForegroundColor Green
Add-DhcpServerv4Scope -Name "aprobados" -StartRange $ipinicio -EndRange $ipfinal -SubnetMask $masck -State Active

# Configurar opciones de ámbito (gateway y DNS)
$gateway = Read-Host "Introduce la dirección IP del gateway (por ejemplo, 169.254.150.1)"
$dnsServers = Read-Host "Introduce las direcciones IP de los servidores DNS (separadas por comas, por ejemplo, 8.8.8.8, 8.8.4.4)"

# Validar el gateway
if (-not (Test-IPAddress $gateway)) {
    Write-Host "Error: La dirección IP del gateway ($gateway) no es válida." -ForegroundColor Red
    exit
}

# Validar los servidores DNS
$dnsServers = $dnsServers -split ","
foreach ($dns in $dnsServers) {
    if (-not (Test-IPAddress $dns)) {
        Write-Host "Error: La dirección IP del servidor DNS ($dns) no es válida." -ForegroundColor Red
        exit
    }
}

# Configurar el gateway y los servidores DNS en el ámbito DHCP
Write-Host "Configurando opciones de ámbito (gateway y DNS)..." -ForegroundColor Green
Set-DhcpServerv4OptionValue -ScopeId $ipinicio -Router $gateway
Set-DhcpServerv4OptionValue -ScopeId $ipinicio -DnsServer $dnsServers

Write-Host "Configuración completada exitosamente." -ForegroundColor Green