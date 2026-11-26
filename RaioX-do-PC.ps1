<#
  RAIO-X DO PC
  Gera uma ficha (pagina HTML) com os componentes deste computador.
  Apenas LE informacoes - nao altera nada no sistema.
  Uso: de dois cliques em "Abrir Raio-X.bat"
#>

$ErrorActionPreference = 'SilentlyContinue'
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}

# ---------- funcoes auxiliares ----------
function Txt($t) { if ($null -eq $t) { return '' }; return [System.Security.SecurityElement]::Escape([string]$t) }
function GB($b) { if (-not $b) { return '?' }; return ('{0:N1} GB' -f ([double]$b / 1GB)) }
function DataWmi($d) { if (-not $d) { return $null }; try { return [Management.ManagementDateTimeConverter]::ToDateTime($d) } catch { return $null } }
function Fmt($dt) { if ($dt) { return $dt.ToString('dd/MM/yyyy') }; return $null }
function Item($rot, $val, $dica) {
    if ($null -eq $val -or "$val" -eq '') { $val = 'não identificado' }
    $d = ''
    if ($dica) { $d = "<span class='dica'>$(Txt $dica)</span>" }
    return "<div class='item'><span class='rot'>$(Txt $rot)</span><span class='val'>$(Txt $val)$d</span></div>"
}
function Sub($t) { return "<h3>$(Txt $t)</h3>" }
function Card($id, $ic, $tit, $exp, $conteudo) {
    return "<section class='card' id='$id'><h2><span class='ic'>$ic</span>$(Txt $tit)</h2><p class='exp'>$exp</p>$conteudo</section>"
}

# ---------- abertura ----------
Clear-Host
Write-Host ''
Write-Host '  ==================================' -ForegroundColor Cyan
Write-Host '            RAIO-X DO PC' -ForegroundColor Cyan
Write-Host '  ==================================' -ForegroundColor Cyan
Write-Host ''
$nome = Read-Host '  Digite seu nome (ou os nomes da dupla)'
if (-not $nome) { $nome = 'Técnico(a) misterioso(a)' }
Write-Host ''
Write-Host '  Escaneando o computador... pode levar uns 30 segundos.' -ForegroundColor Yellow

# ---------- coleta ----------
$cs    = Get-WmiObject Win32_ComputerSystem
$os    = Get-WmiObject Win32_OperatingSystem
$cpu   = @(Get-WmiObject Win32_Processor)
$bios  = Get-WmiObject Win32_BIOS
$mb    = Get-WmiObject Win32_BaseBoard
$enc   = Get-WmiObject Win32_SystemEnclosure
$ram   = @(Get-WmiObject Win32_PhysicalMemory)
$ramArr= @(Get-WmiObject Win32_PhysicalMemoryArray)
$disks = @(Get-WmiObject Win32_DiskDrive | Sort-Object Index)
$vols  = @(Get-WmiObject Win32_LogicalDisk -Filter 'DriveType=3')
$gpu   = @(Get-WmiObject Win32_VideoController)
$adapt = @(Get-WmiObject Win32_NetworkAdapter -Filter 'PhysicalAdapter=True')
$net   = @(Get-WmiObject Win32_NetworkAdapterConfiguration -Filter 'IPEnabled=True')
$prob  = @(Get-WmiObject Win32_PnPEntity | Where-Object { $_.ConfigManagerErrorCode -ne 0 -and $_.ConfigManagerErrorCode -ne $null })
$av    = @(Get-WmiObject -Namespace 'root\SecurityCenter2' -Class AntiVirusProduct)
$bat   = @(Get-WmiObject Win32_Battery)
$pd    = @(Get-WmiObject -Namespace 'root\Microsoft\Windows\Storage' -Class MSFT_PhysicalDisk)
$sd    = @(Get-WmiObject -Namespace 'root\Microsoft\Windows\Storage' -Class MSFT_Disk)
$parts = @(Get-WmiObject Win32_DiskPartition)
$tpm   = Get-WmiObject -Namespace 'root\CIMV2\Security\MicrosoftTpm' -Class Win32_Tpm
$hot   = @(Get-HotFix | Where-Object { $_.InstalledOn } | Sort-Object InstalledOn -Descending | Select-Object -First 3)
$cv    = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
$sbReg = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\State'

Write-Host '  Verificando licença do Windows...' -ForegroundColor Yellow
$lic   = Get-WmiObject SoftwareLicensingProduct -Filter "ApplicationID='55c92734-d682-4d71-983e-d6ec3f16059f' AND PartialProductKey IS NOT NULL" | Select-Object -First 1
$lsvc  = Get-WmiObject SoftwareLicensingService

# ---------- tipo de computador ----------
$tipoPC = 'Computador'
$chassi = @($enc.ChassisTypes)
if ($chassi | Where-Object { @(8,9,10,14,31,32) -contains $_ }) { $tipoPC = 'Notebook' }
elseif ($chassi | Where-Object { @(3,4,5,6,7,15,16,35) -contains $_ }) { $tipoPC = 'Desktop (gabinete)' }
elseif ($chassi | Where-Object { $_ -eq 13 }) { $tipoPC = 'All-in-one (tudo em um)' }
elseif ($bat.Count -gt 0) { $tipoPC = 'Notebook' }

# ---------- PROCESSADOR ----------
$h = ''
foreach ($c in $cpu) {
    $fab = $c.Manufacturer
    if ($fab -match 'Intel') { $fab = 'Intel' } elseif ($fab -match 'AMD') { $fab = 'AMD' }
    $h += Item 'Modelo' (($c.Name -replace '\s+', ' ').Trim())
    $h += Item 'Fabricante' $fab
    $h += Item 'Núcleos' $c.NumberOfCores 'cada núcleo é um "cérebro" trabalhando ao mesmo tempo'
    $h += Item 'Threads (linhas de execução)' $c.NumberOfLogicalProcessors 'tarefas que ele consegue tocar em paralelo'
    if ($c.MaxClockSpeed) { $h += Item 'Velocidade (clock)' ('{0:N2} GHz' -f ($c.MaxClockSpeed / 1000)) 'quantos bilhões de ciclos por segundo' }
    $h += Item 'Soquete' $c.SocketDesignation 'o "encaixe" do processador na placa-mãe'
}
$h += Item 'Arquitetura do sistema' $os.OSArchitecture
$cardCPU = Card 'cpu' '🧠' 'Processador (CPU)' 'É o cérebro do computador: faz todos os cálculos e executa os programas.' $h

# ---------- MEMORIA RAM ----------
$tipos = @{ 20='DDR'; 21='DDR2'; 24='DDR3'; 26='DDR4'; 34='DDR5'; 27='LPDDR'; 28='LPDDR2'; 29='LPDDR3'; 30='LPDDR4'; 35='LPDDR5' }
$formatos = @{ 8='DIMM (pente de desktop)'; 12='SODIMM (pente de notebook, menor)'; 0='?' }
$ramSoma = ($ram | Measure-Object -Property Capacity -Sum).Sum
if (-not $ramSoma) { $ramSoma = $cs.TotalPhysicalMemory }
$slots = 0
foreach ($a in $ramArr) { $slots += [int]$a.MemoryDevices }
$h = Item 'Total de memória' (GB $ramSoma)
$h += Item 'Pentes instalados' $ram.Count
if ($slots -gt 0) {
    $livres = $slots - $ram.Count
    if ($livres -lt 0) { $livres = 0 }
    $h += Item 'Slots na placa-mãe' $slots
    $h += Item 'Slots livres' $livres 'espaço para colocar mais memória'
}
$i = 1
foreach ($p in $ram) {
    $t = $tipos[[int]$p.SMBIOSMemoryType]
    if (-not $t) { $t = $tipos[[int]$p.MemoryType] }
    $f = $formatos[[int]$p.FormFactor]
    $desc = (GB $p.Capacity)
    if ($t) { $desc += " $t" }
    if ($p.Speed) { $desc += " - $($p.Speed) MHz" }
    $h += Sub ("Pente $i" + $(if ($p.DeviceLocator) { " ($($p.DeviceLocator))" } else { '' }))
    $h += Item 'Capacidade / tipo' $desc
    if ($f -and $f -ne '?') { $h += Item 'Formato' $f }
    if ($p.Manufacturer -and $p.Manufacturer -notmatch '^(0+|Undefined|Unknown)') { $h += Item 'Fabricante do pente' $p.Manufacturer.Trim() }
    $i++
}
$cardRAM = Card 'ram' '🧩' 'Memória RAM' 'É a "mesa de trabalho" do computador: guarda o que está aberto agora. Quando desliga, ela esvazia.' $h

# ---------- PLACA-MAE E BIOS ----------
$fw = $env:firmware_type
if ($fw -eq 'Legacy') { $fw = 'Legacy (BIOS tradicional)' }
elseif ($fw -eq 'UEFI') { $fw = 'UEFI (BIOS moderna)' }
else { $fw = $null }
$sbTxt = $null
if ($null -ne $sbReg -and $null -ne $sbReg.UEFISecureBootEnabled) {
    if ($sbReg.UEFISecureBootEnabled -eq 1) { $sbTxt = 'Ligado' } else { $sbTxt = 'Desligado' }
} elseif ($env:firmware_type -eq 'Legacy') { $sbTxt = 'Não disponível (BIOS Legacy)' }
$tpmTxt = 'precisa abrir como administrador - confira na BIOS!'
if ($tpm) {
    $v = ''
    if ($tpm.SpecVersion) { $v = ' - versão ' + (($tpm.SpecVersion -split ',')[0]).Trim() }
    $tpmTxt = 'Sim' + $v
}
$fabPC = "$($cs.Manufacturer)"
$tecla = 'Del ou F2 (teste ao ligar!)'
if ($fabPC -match 'Dell') { $tecla = 'F2 (F12 = menu de boot)' }
elseif ($fabPC -match 'HP|Hewlett') { $tecla = 'Esc e depois F10 (F9 = menu de boot)' }
elseif ($fabPC -match 'Lenovo') { $tecla = 'F1 (desktop) ou F2 / Fn+F2 (notebook)' }
elseif ($fabPC -match 'Acer') { $tecla = 'F2 (F12 = menu de boot)' }
elseif ($fabPC -match 'ASUS') { $tecla = 'Del ou F2 (F8 / Esc = menu de boot)' }
elseif ($fabPC -match 'Samsung') { $tecla = 'F2' }

$h = Item 'Fabricante da placa-mãe' $mb.Manufacturer
$h += Item 'Modelo da placa-mãe' $mb.Product
$h += Sub 'BIOS / SETUP'
$h += Item 'Fabricante da BIOS' $bios.Manufacturer
$h += Item 'Versão da BIOS' $bios.SMBIOSBIOSVersion
$h += Item 'Data da BIOS' (Fmt (DataWmi $bios.ReleaseDate))
$h += Item 'Tipo de firmware' $fw 'UEFI é o padrão atual; Legacy é o modelo antigo'
$h += Item 'Secure Boot' $sbTxt 'proteção que só deixa iniciar sistemas confiáveis'
$h += Item 'Chip TPM' $tpmTxt 'chip de segurança exigido pelo Windows 11'
$h += Item 'Tecla para entrar no SETUP' $tecla
$cardMB = Card 'placa' '🔌' 'Placa-mãe e BIOS' 'A placa-mãe conecta todas as peças. A BIOS/UEFI é o programa gravado nela que liga o computador antes do Windows.' $h

# ---------- ARMAZENAMENTO ----------
$h = ''
foreach ($d in $disks) {
    $p = $pd | Where-Object { "$($_.DeviceId)" -eq "$($d.Index)" } | Select-Object -First 1
    $s = $sd | Where-Object { "$($_.Number)" -eq "$($d.Index)" } | Select-Object -First 1
    $tipo = $null
    if ($p) {
        switch ([int]$p.MediaType) { 3 { $tipo = 'HD (disco mecânico, com prato girando)' } 4 { $tipo = 'SSD (memória flash, sem partes móveis)' } }
    }
    if (-not $tipo) {
        if ($d.Model -match 'SSD|NVMe|Solid') { $tipo = 'SSD (identificado pelo nome)' }
        elseif ($d.InterfaceType -eq 'USB') { $tipo = 'Dispositivo USB (pendrive ou HD externo)' }
    }
    $bus = $d.InterfaceType
    if ($p) {
        switch ([int]$p.BusType) { 7 { $bus = 'USB' } 11 { $bus = 'SATA' } 17 { $bus = 'NVMe (M.2, muito rápido)' } 3 { $bus = 'ATA/IDE (antigo)' } 8 { $bus = 'RAID' } 12 { $bus = 'Cartão SD' } }
    }
    $estilo = $null
    if ($s) {
        switch ([int]$s.PartitionStyle) { 1 { $estilo = 'MBR (padrão antigo, até 2 TB)' } 2 { $estilo = 'GPT (padrão novo, usado com UEFI)' } 0 { $estilo = 'RAW (disco sem partições)' } }
    }
    if (-not $estilo) {
        $pp = @($parts | Where-Object { $_.DiskIndex -eq $d.Index })
        if ($pp | Where-Object { $_.Type -match 'GPT' }) { $estilo = 'GPT (padrão novo, usado com UEFI)' }
        elseif ($pp.Count -gt 0) { $estilo = 'MBR (padrão antigo, até 2 TB)' }
    }
    $h += Sub ("Disco $($d.Index)")
    $h += Item 'Modelo' $d.Model
    $h += Item 'Capacidade' (GB $d.Size) 'o fabricante conta 1 GB = 1000 MB, o Windows conta 1024 - por isso parece menor!'
    $h += Item 'Tipo' $tipo
    $h += Item 'Conexão' $bus
    $h += Item 'Estilo de partição' $estilo
    $h += Item 'Quantidade de partições' $d.Partitions
}
$h += Sub 'Unidades (partições com letra)'
foreach ($v in $vols) {
    $tam = [double]$v.Size
    $liv = [double]$v.FreeSpace
    $pct = 0
    if ($tam -gt 0) { $pct = [math]::Round((($tam - $liv) / $tam) * 100) }
    $cor = 'ok'
    if ($pct -ge 90) { $cor = 'cheio' } elseif ($pct -ge 75) { $cor = 'atencao' }
    $fsd = $null
    switch ($v.FileSystem) { 'NTFS' { $fsd = 'padrão do Windows' } 'FAT32' { $fsd = 'antigo: arquivos de no máximo 4 GB' } 'exFAT' { $fsd = 'bom para pendrives e HDs externos' } }
    $rot = "$($v.DeviceID)"
    if ($v.VolumeName) { $rot += " ($($v.VolumeName))" }
    $h += "<div class='vol'><div class='volt'><b>$(Txt $rot)</b> <span class='val'>$(Txt $v.FileSystem)" + $(if ($fsd) { "<span class='dica'>$(Txt $fsd)</span>" } else { '' }) + "</span></div>"
    $h += "<div class='barra'><div class='$cor' style='width:$pct%'></div></div>"
    $h += "<div class='volinfo'>Usado: $pct% &middot; Livre: <span class='val'>$(Txt (GB $liv))</span> de <span class='val'>$(Txt (GB $tam))</span></div></div>"
}
$cardDisco = Card 'disco' '💾' 'Armazenamento (HD / SSD)' 'É o "armário" do computador: guarda tudo de forma permanente, mesmo desligado. Pode ser dividido em partições.' $h

# ---------- VIDEO ----------
$h = ''
foreach ($g in $gpu) {
    $tg = $null
    if ($g.Name -match 'Basic Display|Básico|VGA padr|Standard VGA') { $tg = 'SEM DRIVER! O Windows está usando o driver genérico.' }
    elseif ($g.Name -match 'GeForce|RTX|GTX|Quadro|Radeon RX|Radeon HD [5-9]|Radeon R[579]|Arc A') { $tg = 'Dedicada (placa de vídeo separada, provável)' }
    elseif ($g.Name -match 'Intel|UHD|Iris|Radeon\(TM\) Graphics|Vega|Radeon Graphics') { $tg = 'Integrada (dentro do processador, provável)' }
    $h += Sub $g.Name
    $h += Item 'Tipo' $tg
    $h += Item 'Versão do driver' $g.DriverVersion
    if ($g.CurrentHorizontalResolution) { $h += Item 'Resolução da tela' ("$($g.CurrentHorizontalResolution) x $($g.CurrentVerticalResolution)") 'quantidade de pontinhos (pixels) na tela' }
}
$cardVideo = Card 'video' '🖥️' 'Placa de vídeo (GPU)' 'Desenha tudo o que aparece na tela. Pode vir dentro do processador (integrada) ou ser uma placa separada (dedicada).' $h

# ---------- REDE ----------
$h = ''
$h += Sub 'Placas de rede'
foreach ($a in $adapt) {
    if ($a.Name -match 'Bluetooth|Virtual|VPN|Hyper-V|VMware|VirtualBox|TAP') { continue }
    $tr = 'Cabo (Ethernet / RJ45)'
    if ($a.Name -match 'Wi-?Fi|Wireless|802\.11|WLAN|Wifi') { $tr = 'Wi-Fi (sem fio)' }
    $st = 'Desligada'
    switch ([int]$a.NetConnectionStatus) { 2 { $st = 'Conectada' } 7 { $st = 'Desconectada (sem cabo / sem sinal)' } 1 { $st = 'Conectando...' } 0 { $st = 'Desconectada' } }
    $val = "$tr - $st"
    if ([int]$a.NetConnectionStatus -eq 2 -and $a.Speed) { $val += ' - ' + [math]::Round([double]$a.Speed / 1000000) + ' Mbps' }
    $h += Item $a.Name $val
}
foreach ($n in $net) {
    $ip = @($n.IPAddress | Where-Object { $_ -match '^\d+\.\d+\.\d+\.\d+$' })
    if ($ip.Count -eq 0) { continue }
    $mask = @($n.IPSubnet | Where-Object { $_ -match '^\d+\.\d+\.\d+\.\d+$' })
    $h += Sub ("Configuração: " + $n.Description)
    $h += Item 'Endereço IP' ($ip -join ', ') 'o "endereço da casa" do PC na rede - pode mudar'
    $h += Item 'Máscara de sub-rede' ($mask -join ', ')
    $h += Item 'Gateway (saída para a internet)' (@($n.DefaultIPGateway) -join ', ')
    $h += Item 'DNS' (@($n.DNSServerSearchOrder) -join ', ') 'transforma nomes (google.com) em números (IP)'
    $h += Item 'IP automático (DHCP)?' $(if ($n.DHCPEnabled) { 'Sim' } else { 'Não - IP fixo' })
    $h += Item 'Endereço MAC' $n.MACAddress 'a "identidade" da placa de rede - vem de fábrica'
}
if ($cs.PartOfDomain) { $grp = "Domínio: $($cs.Domain)" } else { $grp = "Grupo de trabalho: $($cs.Workgroup)" }
$h += Sub 'Identificação na rede'
$h += Item 'Nome do computador' $env:COMPUTERNAME
$h += Item 'Domínio ou grupo de trabalho' $grp 'domínio = rede de empresa com controle central; grupo de trabalho = cada PC manda em si'
$cardRede = Card 'rede' '🌐' 'Rede' 'É como o computador conversa com outros computadores e com a internet, por cabo ou Wi-Fi.' $h

# ---------- WINDOWS ----------
$build = "$($os.BuildNumber)"
if ($cv.UBR) { $build += ".$($cv.UBR)" }
$nomeWin = "$($os.Caption)" -replace 'Microsoft ', ''
if ([int]$os.BuildNumber -ge 22000 -and $nomeWin -match 'Windows 10') { $nomeWin = $nomeWin -replace 'Windows 10', 'Windows 11' }
$dicaWin = $null
if ($nomeWin -match 'Windows 10') { $dicaWin = 'atenção: o suporte do Windows 10 terminou em outubro de 2025' }
$ver = $cv.DisplayVersion
if (-not $ver) { $ver = $cv.ReleaseId }
$boot = DataWmi $os.LastBootUpTime
$ligado = $null
if ($boot) { $ts = (Get-Date) - $boot; $ligado = ('{0} dia(s) e {1} hora(s)' -f $ts.Days, $ts.Hours) }

$atv = $null; $canal = $null; $chave = $null
if ($lic) {
    switch ([int]$lic.LicenseStatus) { 0 { $atv = 'Não licenciado' } 1 { $atv = 'ATIVADO ✔' } 2 { $atv = 'Período de carência (ainda não ativado)' } 3 { $atv = 'Período extra' } 4 { $atv = 'Licença não original' } 5 { $atv = 'NÃO ATIVADO (modo de aviso)' } 6 { $atv = 'Carência estendida' } }
    $dsc = "$($lic.Description)"
    if ($dsc -match 'OEM') { $canal = 'OEM - veio junto com o computador' }
    elseif ($dsc -match 'RETAIL') { $canal = 'Varejo - comprada separadamente' }
    elseif ($dsc -match 'VOLUME') { $canal = 'Volume/KMS - licença de empresa ou escola' }
    else { $canal = $dsc }
    $chave = 'termina em ' + $lic.PartialProductKey
}
$oem = 'Não'
if ($lsvc -and $lsvc.OA3xOriginalProductKey) { $oem = 'Sim - a chave veio gravada na placa-mãe' }

$h = Item 'Sistema' $nomeWin $dicaWin
$h += Item 'Versão' $ver 'ex.: 22H2 = lançada no 2º semestre de 2022'
$h += Item 'Build (compilação)' $build
$h += Item 'Instalado em' (Fmt (DataWmi $os.InstallDate)) 'data da última formatação/instalação'
$h += Item 'Ligado há' $ligado
$h += Sub 'Ativação'
$h += Item 'Situação' $atv
$h += Item 'Tipo de licença' $canal
$h += Item 'Chave do produto' $chave 'só os 5 últimos caracteres, por segurança'
$h += Item 'Chave gravada na BIOS?' $oem
$h += Sub 'Últimas atualizações (Windows Update)'
if ($hot.Count -gt 0) {
    foreach ($u in $hot) { $h += Item $u.HotFixID (Fmt $u.InstalledOn) $u.Description }
} else { $h += Item 'Atualizações' 'nenhuma encontrada' }
$cardWin = Card 'windows' '🪟' 'Sistema operacional (Windows)' 'É o programa principal que controla o computador e deixa a gente usar os outros programas.' $h

# ---------- DRIVERS ----------
$erros = @{ 1='configurado incorretamente'; 3='driver corrompido'; 10='não consegue iniciar'; 12='sem recursos livres'; 14='precisa reiniciar'; 18='reinstale o driver'; 19='erro no registro'; 21='sendo removido'; 22='DESATIVADO'; 24='não presente / com falha'; 28='DRIVER NÃO INSTALADO'; 29='desativado pela BIOS'; 31='driver não carrega'; 32='serviço do driver desativado'; 39='driver ausente ou corrompido'; 43='o Windows parou o dispositivo (falha)'; 45='desconectado' }
$h = ''
$probReal = @($prob | Where-Object { $_.ConfigManagerErrorCode -ne 45 })
if ($probReal.Count -eq 0) {
    $h += "<p class='festa'>🎉 Nenhum dispositivo com problema! Todos os drivers estão funcionando.</p>"
} else {
    $h += "<p class='alerta'>⚠️ Encontramos $($probReal.Count) dispositivo(s) com problema. No Gerenciador de Dispositivos eles aparecem com um ponto de exclamação amarelo.</p>"
    foreach ($x in $probReal) {
        $m = $erros[[int]$x.ConfigManagerErrorCode]
        if (-not $m) { $m = 'erro' }
        $nm = $x.Name
        if (-not $nm) { $nm = 'Dispositivo desconhecido' }
        $hid = @($x.HardwareID) | Select-Object -First 1
        $h += Item $nm ("Código $($x.ConfigManagerErrorCode): $m") $(if ($hid) { "ID de hardware: $hid" } else { $null })
    }
}
$h += "<p class='exp'>Dica: aperte <b>Windows + X</b> e abra o <b>Gerenciador de Dispositivos</b> para conferir.</p>"
$cardDrv = Card 'drivers' '🔧' 'Drivers' 'Driver é o "tradutor" entre a peça e o Windows. Sem ele, a peça até está lá, mas o Windows não sabe usar.' $h

# ---------- ANTIVIRUS ----------
$h = ''
if ($av.Count -eq 0) {
    $h += Item 'Antivírus' 'não encontrado (ou bloqueado para consulta)'
} else {
    foreach ($a in $av) {
        $hex = '{0:x6}' -f [int]$a.productState
        $lig = 'Ligado'
        if ($hex.Substring(2, 2) -eq '00' -or $hex.Substring(2, 2) -eq '01') { $lig = 'DESLIGADO' }
        $atu = 'Atualizado'
        if ($hex.Substring(4, 2) -ne '00') { $atu = 'DESATUALIZADO' }
        $h += Item $a.displayName "$lig - $atu"
    }
}
$cardAV = Card 'antivirus' '🛡️' 'Antivírus' 'Protege o computador contra vírus e programas maliciosos. Precisa estar ligado e atualizado.' $h

# ---------- BATERIA ----------
$cardBat = ''
if ($bat.Count -gt 0) {
    $h = ''
    foreach ($b in $bat) {
        $h += Item 'Carga atual' ("$($b.EstimatedChargeRemaining)%")
        $stb = 'Usando bateria'
        if (@(2, 6, 7, 8, 9) -contains [int]$b.BatteryStatus) { $stb = 'Na tomada' }
        $h += Item 'Situação' $stb
    }
    $cardBat = Card 'bateria' '🔋' 'Bateria' 'Só existe em notebooks: deixa o computador funcionar longe da tomada.' $h
}

# ---------- WINDOWS 11? ----------
function Chk($ok, $txt) {
    if ($ok -eq $true) { $s = '✅' } elseif ($ok -eq $false) { $s = '❌' } else { $s = '❓' }
    return "<div class='chk'><span>$s</span> $(Txt $txt)</div>"
}
$discoC = $vols | Where-Object { $_.DeviceID -eq 'C:' } | Select-Object -First 1
$ok64 = ("$($os.OSArchitecture)" -match '64')
$okRam = ([double]$ramSoma -ge 3.8GB)
$okDisk = $null; if ($discoC) { $okDisk = ([double]$discoC.Size -ge 60GB) }
$okUefi = $null; if ($env:firmware_type) { $okUefi = ($env:firmware_type -eq 'UEFI') }
$okSb = $null; if ($null -ne $sbReg -and $null -ne $sbReg.UEFISecureBootEnabled) { $okSb = $true } elseif ($env:firmware_type -eq 'Legacy') { $okSb = $false }
$okTpm = $null; if ($tpm) { $okTpm = ("$($tpm.SpecVersion)" -match '^\s*2') }
$h = Chk $ok64 'Processador e sistema de 64 bits'
$h += Chk $okRam 'Pelo menos 4 GB de memória RAM'
$h += Chk $okDisk 'Pelo menos 64 GB de armazenamento'
$h += Chk $okUefi 'Firmware UEFI'
$h += Chk $okSb 'Suporte a Secure Boot'
$h += Chk $okTpm 'Chip TPM 2.0 (se aparecer ❓, confira na BIOS)'
$h += Chk $null 'Processador na lista oficial da Microsoft (pesquise o modelo!)'
$cardW11 = Card 'win11' '🚀' 'Este PC aguenta o Windows 11?' 'O Windows 11 tem requisitos mínimos. Veja o que este computador cumpre:' $h

# ---------- MONTAGEM DA PAGINA ----------
$css = @'
*{box-sizing:border-box}
body{margin:0;font-family:"Segoe UI",Arial,sans-serif;background:#0f172a;color:#e2e8f0}
header{background:linear-gradient(135deg,#2563eb,#7c3aed);padding:24px 20px;text-align:center}
header h1{margin:0;font-size:2em;letter-spacing:1px}
header .sub{opacity:.9;margin-top:6px}
.id{display:flex;flex-wrap:wrap;gap:10px;justify-content:center;margin-top:14px}
.id div{background:rgba(255,255,255,.15);padding:6px 12px;border-radius:20px;font-size:.95em}
.barraBtn{display:flex;gap:10px;justify-content:center;flex-wrap:wrap;padding:14px;position:sticky;top:0;background:#0f172a;z-index:5;border-bottom:1px solid #1e293b}
button{background:#f59e0b;color:#111;border:0;border-radius:8px;padding:10px 16px;font-weight:bold;font-size:1em;cursor:pointer}
button.sec{background:#334155;color:#e2e8f0}
main{max-width:1200px;margin:auto;padding:16px;display:grid;grid-template-columns:repeat(auto-fill,minmax(340px,1fr));gap:16px}
.card{background:#1e293b;border-radius:14px;padding:16px 18px;border-top:4px solid #3b82f6}
.card h2{margin:0 0 6px;font-size:1.3em}
.card h3{margin:14px 0 4px;font-size:1em;color:#93c5fd;border-bottom:1px dashed #334155;padding-bottom:3px}
.ic{margin-right:8px}
.exp{color:#94a3b8;font-size:.92em;margin:4px 0 10px}
.item{display:flex;justify-content:space-between;gap:12px;padding:6px 0;border-bottom:1px solid #273449}
.rot{color:#cbd5e1}
.val{text-align:right;font-weight:600;color:#fff}
.dica{display:block;font-weight:normal;font-size:.78em;color:#fbbf24}
.vol{margin:8px 0 12px}
.barra{height:14px;background:#334155;border-radius:7px;overflow:hidden;margin:5px 0}
.barra div{height:100%}
.ok{background:#22c55e}.atencao{background:#f59e0b}.cheio{background:#ef4444}
.volinfo{font-size:.85em;color:#94a3b8}
.chk{padding:5px 0}
.festa{background:#14532d;padding:10px;border-radius:8px}
.alerta{background:#7f1d1d;padding:10px;border-radius:8px}
#missoes{max-width:1200px;margin:0 auto 30px;padding:0 16px}
#missoes .card{border-top-color:#f59e0b}
.missao{display:flex;gap:10px;align-items:flex-start;padding:9px 0;border-bottom:1px solid #273449;cursor:pointer;font-size:1.02em}
.missao input{width:22px;height:22px;flex-shrink:0;margin-top:1px}
#pts{font-size:1.6em;color:#f59e0b}
.desafio .val{filter:blur(7px);cursor:pointer;user-select:none;transition:filter .2s}
.desafio .val.vis{filter:none}
footer{text-align:center;color:#64748b;padding:20px;font-size:.85em}
@media print{body{background:#fff;color:#000}.card{background:#fff;border:1px solid #999;break-inside:avoid}.val,.rot{color:#000}.barraBtn{display:none}header{color:#000;background:#eee}}
'@

$js = @'
function pontos(){var n=document.querySelectorAll('.missao input:checked').length;document.getElementById('pts').textContent=n*10;}
function desafio(){var b=document.body;b.classList.toggle('desafio');var v=document.querySelectorAll('.val');for(var i=0;i<v.length;i++){v[i].classList.remove('vis');}
document.getElementById('btnDes').textContent=b.classList.contains('desafio')?'👀 Mostrar tudo':'🎯 Modo desafio (esconder respostas)';}
document.addEventListener('click',function(e){if(!document.body.classList.contains('desafio'))return;var el=e.target;while(el&&el!==document.body){if(el.classList&&el.classList.contains('val')){el.classList.add('vis');return;}el=el.parentNode;}});
'@

$missoes = @(
    '🧠 Qual é o processador deste PC e quantos núcleos ele tem?',
    '🧩 Quantos pentes de memória estão instalados? Sobra slot livre para colocar mais?',
    '💾 O armazenamento é HD ou SSD? Explique a diferença com suas palavras.',
    '🗂️ O disco usa MBR ou GPT? A BIOS é UEFI ou Legacy? Essas duas coisas combinam?',
    '📁 Qual o sistema de arquivos da unidade C: e quanto espaço livre ainda tem?',
    '🌐 Anote o IP e o MAC. Compare com a dupla vizinha: o que muda e o que nunca se repete?',
    '🔧 Existe algum dispositivo com problema de driver? Confirme no Gerenciador de Dispositivos.',
    '🪟 Qual versão do Windows está instalada? Ela está ativada? Que tipo de licença usa?',
    '🛡️ Qual antivírus protege este PC? Ele está ligado e atualizado?',
    '🚀 Este PC pode receber o Windows 11? Justifique com os requisitos.',
    '🔑 Descubra a tecla de entrada na BIOS e confira lá dentro se as informações batem (lembre: sair SEM salvar!).',
    '🏆 Comparem com outra dupla: quem tem mais RAM, mais armazenamento e o processador mais rápido?'
)
$mh = ''
foreach ($m in $missoes) { $mh += "<label class='missao'><input type='checkbox' onchange='pontos()'><span>$(Txt $m)</span></label>" }

$agora = Get-Date -Format 'dd/MM/yyyy HH:mm'
$modelo = "$($cs.Manufacturer) $($cs.Model)".Trim()

$html = @"
<!DOCTYPE html>
<html lang="pt-BR"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Raio-X do PC - $(Txt $env:COMPUTERNAME)</title>
<style>$css</style></head>
<body>
<header>
  <h1>🔍 RAIO-X DO PC</h1>
  <div class="sub">Ficha técnica gerada por <b>$(Txt $nome)</b></div>
  <div class="id">
    <div>💻 $(Txt $tipoPC)</div>
    <div>🏷️ $(Txt $modelo)</div>
    <div>📛 $(Txt $env:COMPUTERNAME)</div>
    <div>🕒 $agora</div>
  </div>
</header>
<div class="barraBtn">
  <button id="btnDes" onclick="desafio()">🎯 Modo desafio (esconder respostas)</button>
  <button class="sec" onclick="document.getElementById('missoes').scrollIntoView()">📋 Ir para as missões</button>
  <button class="sec" onclick="window.print()">🖨️ Imprimir</button>
</div>
<main>
$cardCPU
$cardRAM
$cardMB
$cardDisco
$cardVideo
$cardRede
$cardWin
$cardDrv
$cardAV
$cardBat
$cardW11
</main>
<section id="missoes"><div class="card">
  <h2>📋 Missões da dupla <span style="float:right">Pontos: <span id="pts">0</span></span></h2>
  <p class="exp">Encontre cada resposta, anote no caderno e marque a missão. Cada uma vale 10 pontos.<br>
  No <b>modo desafio</b> as respostas ficam borradas: um da dupla pergunta, o outro tenta adivinhar antes de clicar para revelar.</p>
  $mh
</div></section>
<footer>Raio-X do PC &middot; este programa só lê informações, não altera nada no computador.</footer>
<script>$js</script>
</body></html>
"@

# ---------- salvar e abrir ----------
$pasta = [Environment]::GetFolderPath('Desktop')
if (-not $pasta -or -not (Test-Path $pasta)) { $pasta = $env:TEMP }
$arqNome = 'RaioX_' + $env:COMPUTERNAME + '_' + (Get-Date -Format 'yyyy-MM-dd_HHmm') + '.html'
$arq = Join-Path $pasta $arqNome
$html | Out-File -FilePath $arq -Encoding UTF8
if (-not (Test-Path $arq)) {
    $arq = Join-Path $env:TEMP $arqNome
    $html | Out-File -FilePath $arq -Encoding UTF8
}
Write-Host ''
if (Test-Path $arq) {
    Write-Host '  Pronto! Ficha salva em:' -ForegroundColor Green
    Write-Host "  $arq" -ForegroundColor Green
    Start-Process $arq
} else {
    Write-Host '  Não consegui salvar a ficha. Chame o(a) professor(a).' -ForegroundColor Red
}
Write-Host ''
Start-Sleep -Seconds 4
