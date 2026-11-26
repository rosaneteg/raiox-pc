🔍 Raio-X do PC

Ficha técnica do computador em um clique: sem instalar nada, sem internet e sem alterar o sistema.

O Raio-X do PC é uma ferramenta educacional gratuita que gera uma página colorida e interativa com os componentes do computador: processador, memória RAM, placa-mãe, BIOS/UEFI, armazenamento, vídeo, rede, Windows, drivers e antivírus. Foi criado para professores e professoras de Montagem, Configuração e Manutenção de Computadores usarem em aula, com os alunos analisando as máquinas reais do laboratório.

💡 Por que usar esta alternativa?

Programas de diagnóstico como CPU-Z, HWiNFO, Speccy e AIDA64 são o padrão do mercado, mas nem sempre podem ser usados em sala de aula:

Laboratórios com instalação bloqueada: em muitas escolas e instituições, o aluno (e às vezes o professor) não tem permissão de administrador para instalar programas.
Políticas de TI e segurança: a equipe de TI pode proibir executáveis baixados da internet, e programas de terceiros podem ser bloqueados pelo antivírus ou exigir aprovação.
Sem internet ou com internet instável: nem sempre é possível baixar programas na hora da aula.
Computadores com poucos recursos: máquinas antigas não rodam bem programas pesados ou máquinas virtuais.
Licenças: algumas ferramentas são pagas ou gratuitas só para uso não comercial.
Instaladores com "brindes": alguns instaladores oferecem programas extras, o que exige cuidado redobrado com turmas iniciantes.

O Raio-X do PC resolve isso usando apenas recursos que já vêm no Windows (PowerShell e WMI). Não há instalação, nem download durante a aula, nem alteração de configurações: o programa só lê as informações e monta a ficha no navegador.

O objetivo não é substituir as ferramentas profissionais. Ele é uma porta de entrada: o aluno aprende a ler as informações do hardware e, quando possível, compara os resultados com o CPU-Z ou o HWiNFO, como faz um técnico de verdade.

🧩 O que aparece na ficha
Seção	Informações
🧠 Processador	Modelo, fabricante, núcleos, threads, clock e soquete
🧩 Memória RAM	Total, pentes instalados, slots livres, tipo (DDR3/DDR4/DDR5), formato (DIMM/SODIMM)
🔌 Placa-mãe e BIOS	Modelo, versão e data da BIOS, UEFI ou Legacy, Secure Boot, TPM e a tecla para entrar no SETUP
💾 Armazenamento	HD ou SSD, conexão (SATA/NVMe/USB), MBR ou GPT, partições, sistema de arquivos e espaço livre
🖥️ Vídeo	Placa integrada ou dedicada, versão do driver e resolução (avisa quando está sem driver)
🌐 Rede	Wi-Fi ou cabo, IP, máscara, gateway, DNS, DHCP, MAC, domínio ou grupo de trabalho
🪟 Windows	Versão, build, data de instalação, ativação, tipo de licença (OEM/Varejo/KMS) e últimas atualizações
🔧 Drivers	Dispositivos com problema e o significado de cada código de erro
🛡️ Antivírus	Antivírus instalado, se está ligado e se está atualizado
🔋 Bateria	Carga e situação (só em notebooks)
🚀 Windows 11	Checklist dos requisitos mínimos

Cada item tem uma explicação curta em linguagem simples, pensada para estudantes iniciantes.

🎮 Recursos para a aula
Missões com pontuação: 12 desafios no fim da ficha para as duplas resolverem e marcarem pontos.
Modo desafio: borra as respostas; um aluno pergunta e o outro tenta adivinhar antes de clicar para revelar.
Comparação entre máquinas: cada ficha leva o nome do aluno ou da dupla, o que facilita comparar PCs e notebooks do laboratório.
Impressão: a ficha pode ser impressa ou salva em PDF pelo navegador.
Conteúdos que podem ser trabalhados

Identificação de componentes · BIOS/SETUP e UEFI · particionamento (MBR/GPT) e sistemas de arquivos · ativação e licenças do Windows · drivers · atualizações · configuração de rede e domínio · antivírus · requisitos do Windows 11.

▶️ Como usar
Baixe o repositório (Code > Download ZIP) e extraia a pasta.
Copie a pasta para o computador ou para um pendrive.
Dê dois cliques em Abrir Raio-X.bat.
Digite o nome do aluno ou da dupla e aperte Enter.
Em cerca de 30 segundos a ficha abre no navegador e também é salva na Área de Trabalho.

Aviso do Windows: se aparecer a tela azul "O Windows protegeu o computador", clique em Mais informações e depois em Executar assim mesmo.

TPM: para ver o chip TPM, clique com o botão direito no .bat e escolha Executar como administrador. Sem isso, o restante funciona normalmente.

Requisitos
Windows 10 ou Windows 11 (no Windows 7, alguns itens podem aparecer como "não identificado")
Windows PowerShell, que já vem instalado no sistema
Qualquer navegador
Se o PowerShell estiver bloqueado

Use as ferramentas que já vêm no Windows:

Win + R → msinfo32 (Informações do Sistema)
Win + R → dxdiag (vídeo e sistema)
Ctrl + Shift + Esc → aba Desempenho
Win + X → Gerenciador de Dispositivos
🔒 Segurança e privacidade
O programa apenas lê informações; nenhuma configuração é alterada.
Nenhum dado é enviado para a internet: tudo fica no próprio computador.
O código é aberto e pode ser conferido no arquivo RaioX-do-PC.ps1.
A chave do Windows não é exibida, apenas os 5 últimos caracteres.
A ficha mostra IP e MAC do computador; se for publicar fichas da turma, apague essas informações antes.
📁 Arquivos
Arquivo	Função
Abrir Raio-X.bat	Atalho para iniciar o programa com dois cliques
RaioX-do-PC.ps1	Script em PowerShell que coleta os dados e gera a ficha
LEIA-ME.txt	Instruções rápidas para deixar junto no laboratório
👩‍🏫 Para educadores

Sinta-se à vontade para usar, adaptar e compartilhar em suas aulas. Sugestões, relatos de uso e melhorias são bem-vindos pelas Issues ou Pull Requests deste repositório.

Desenvolvido para as aulas de Montagem, Configuração e Manutenção de Computadores da Profª Rosanete Grassiani dos Santos - rosaneteg@gmail.com.
