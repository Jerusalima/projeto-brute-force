# 🔐 Ataques de Força Bruta com Kali Linux e Medusa

Projeto desenvolvido para o desafio de projeto do **Bootcamp Santander — Cibersegurança do Zero à Prática (DIO)**.

O objetivo é simular, em ambiente **totalmente isolado e controlado**, ataques de força bruta contra três serviços diferentes — **FTP**, **formulário web (DVWA)** e **SMB** — usando o **Medusa**, documentando cada etapa, os comandos utilizados, os resultados obtidos e as recomendações de mitigação correspondentes.

> ⚠️ **Aviso legal e ético**: todos os testes aqui descritos foram realizados **exclusivamente** em máquinas virtuais de laboratório (Metasploitable 2 e DVWA), criadas propositalmente como ambientes vulneráveis para fins educacionais, em uma rede **host-only** sem acesso à internet ou a qualquer sistema de terceiros. Realizar ataques de força bruta contra sistemas que não sejam seus ou sem autorização explícita é **crime** (Lei 12.737/2012 no Brasil, e legislações equivalentes em outros países). Use este material apenas para fins de estudo em ambiente próprio e isolado.

---

## 📑 Sumário

- [Objetivo](#-objetivo)
- [Arquitetura do laboratório](#-arquitetura-do-laboratório)
- [Ferramentas utilizadas](#-ferramentas-utilizadas)
- [Preparação do ambiente](#-preparação-do-ambiente)
- [Cenário 1 — Força bruta em FTP](#-cenário-1--força-bruta-em-ftp)
- [Cenário 2 — Força bruta em formulário web (DVWA)](#-cenário-2--força-bruta-em-formulário-web-dvwa)
- [Cenário 3 — Password spraying em SMB](#-cenário-3--password-spraying-em-smb)
- [Recomendações de mitigação](#-recomendações-de-mitigação)
- [Aprendizados](#-aprendizados)
- [Estrutura do repositório](#-estrutura-do-repositório)
- [Referências](#-referências)

---

## 🎯 Objetivo

Compreender na prática como funcionam ataques de força bruta em diferentes tipos de serviço (autenticação de arquivo, autenticação web e autenticação de rede corporativa), utilizando o Kali Linux e o Medusa como ferramenta de auditoria, e propor medidas de mitigação realistas para cada caso.

## 🏗️ Arquitetura do laboratório

| Máquina | Função | IP (rede host-only) |
|---|---|---|
| Kali Linux | Máquina atacante | `192.168.56.101` |
| Metasploitable 2 | Alvo (FTP, SMB, DVWA hospedado nela ou em VM separada) | `192.168.56.102` |

- **Hypervisor**: VirtualBox
- **Modo de rede**: *Host-only Adapter*, para garantir que o tráfego de ataque nunca saia da máquina física, isolando completamente o laboratório da internet e de qualquer rede real.
- As duas VMs foram configuradas no mesmo adaptador host-only e a comunicação foi validada com `ping` e `nmap -sn` antes de iniciar os testes.

```
┌─────────────────────┐        rede host-only        ┌──────────────────────────┐
│     Kali Linux       │ ───────────────────────────► │     Metasploitable 2     │
│  192.168.56.101       │        (vboxnet0)             │  192.168.56.102           │
│  Medusa / Nmap        │                                │  FTP / SMB / DVWA         │
└─────────────────────┘                                └──────────────────────────┘
```

*(Captura de tela da configuração de rede host-only no VirtualBox: `images/01-rede-hostonly.png`)*

## 🛠️ Ferramentas utilizadas

- **Kali Linux** — distribuição voltada para testes de segurança.
- **Medusa** — ferramenta de força bruta paralelizada para múltiplos serviços.
- **Metasploitable 2** — máquina virtual propositalmente vulnerável, usada como alvo de FTP e SMB.
- **DVWA (Damn Vulnerable Web Application)** — aplicação web vulnerável usada para o teste de força bruta via formulário.
- **Nmap** — reconhecimento de portas e serviços.
- **enum4linux** — enumeração de usuários via SMB.

## ⚙️ Preparação do ambiente

1. Instalação do VirtualBox e importação das imagens de **Kali Linux** e **Metasploitable 2**.
2. Criação de uma rede **host-only** (`Arquivo > Gerenciador de Rede Host-only`) e configuração das duas VMs para usar esse adaptador.
3. Verificação de conectividade:
   ```bash
   ping -c 3 192.168.56.102
   nmap -sn 192.168.56.0/24
   ```
4. Levantamento de portas e serviços abertos no alvo:
   ```bash
   nmap -sV -p- 192.168.56.102
   ```
5. Para o cenário web, o DVWA foi acessado em `http://192.168.56.102/dvwa/login.php`, com o nível de segurança ajustado para **low** em `DVWA Security`, e o banco de dados inicializado em `Setup`.

*(Capturas de tela do scan inicial: `images/02-nmap-scan.png`)*

---

## 🧨 Cenário 1 — Força bruta em FTP

**Serviço-alvo**: FTP (porta 21) no Metasploitable 2, conhecido por aceitar o usuário padrão `msfadmin`.

**Wordlists usadas**: [`wordlists/usuarios.txt`](wordlists/usuarios.txt) e [`wordlists/senhas.txt`](wordlists/senhas.txt) — listas simples contendo credenciais padrão e senhas comuns, geralmente associadas a ambientes mal configurados.

**Comando utilizado** ([script completo](scripts/01_ftp_bruteforce.sh)):

```bash
medusa -h 192.168.56.102 \
       -U wordlists/usuarios.txt \
       -P wordlists/senhas.txt \
       -M ftp \
       -t 4 \
       -f \
       -O resultado_ftp.log
```

Onde:
- `-h` → host alvo
- `-U` / `-P` → wordlists de usuário e senha
- `-M ftp` → módulo do serviço (FTP)
- `-t 4` → 4 tentativas em paralelo
- `-f` → interrompe assim que encontra a primeira combinação válida
- `-O` → salva o log de saída

**Resultado esperado**: o Medusa retorna uma linha `ACCOUNT FOUND` ao testar o par `msfadmin`/`msfadmin`, credencial padrão conhecida do Metasploitable 2.

*(Captura de tela do resultado: `images/03-ftp-sucesso.png`)*

**Validação de acesso**: após encontrar a credencial, o acesso foi validado manualmente:
```bash
ftp 192.168.56.102
# usuário: msfadmin / senha: msfadmin
```

---

## 🕸️ Cenário 2 — Força bruta em formulário web (DVWA)

**Serviço-alvo**: módulo *Brute Force* do DVWA, nível de segurança **low** (sem proteções como CAPTCHA, delay ou bloqueio de tentativas).

**Passos**:
1. Login manual no DVWA para capturar o cookie de sessão (`PHPSESSID`) e o cookie `security=low`, exigidos pelo Medusa para manter a sessão autenticada durante as tentativas.
2. Execução do ataque ([script completo](scripts/02_dvwa_bruteforce.sh)):

```bash
medusa -h 192.168.56.102 \
       -U wordlists/usuarios.txt \
       -P wordlists/senhas.txt \
       -M http \
       -m DIR:/dvwa/vulnerabilities/brute/ \
       -m FORM:"username=^USER^&password=^PASS^&Login=Login" \
       -m COOKIE:"PHPSESSID=<valor_capturado>; security=low" \
       -m DENY_SIGNAL:"Username and/or password incorrect" \
       -t 4 \
       -O resultado_dvwa.log
```

Onde:
- `-m DIR` → caminho do endpoint do formulário de login
- `-m FORM` → corpo da requisição POST, com `^USER^`/`^PASS^` substituídos pelas wordlists
- `-m COOKIE` → cookies de sessão necessários para o DVWA aceitar a requisição
- `-m DENY_SIGNAL` → texto que aparece na resposta quando a tentativa falha; usado pelo Medusa para identificar sucesso por ausência desse texto

**Resultado esperado**: o Medusa identifica a credencial válida `admin`/`password`, usuário e senha padrão do DVWA.

*(Captura de tela do resultado: `images/04-dvwa-sucesso.png`)*

**Observação importante**: ao repetir o teste com o nível de segurança do DVWA em **medium** ou **high**, o ataque se torna significativamente mais lento ou ineficaz, pois essas configurações introduzem atrasos artificiais (`sleep`) e tokens anti-CSRF — uma boa demonstração prática de como controles simples já dificultam bastante um ataque de força bruta.

---

## 🧭 Cenário 3 — Password spraying em SMB com enumeração de usuários

**Serviço-alvo**: SMB (porta 445) no Metasploitable 2.

Diferente dos cenários anteriores, aqui a estratégia é **password spraying**: em vez de testar muitas senhas contra um usuário (o que gera bloqueios de conta), testa-se **poucas senhas comuns contra muitos usuários**, reduzindo o risco de lockout.

**Passo 1 — Enumeração de usuários via SMB**:
```bash
enum4linux -U 192.168.56.102
```
Esse comando explora o SMB para listar contas de usuário válidas no sistema, mesmo sem autenticação prévia (RID cycling), o que por si só já é uma falha relevante de segurança.

**Passo 2 — Password spraying com Medusa** ([script completo](scripts/03_smb_password_spraying.sh)):
```bash
medusa -h 192.168.56.102 \
       -U usuarios_smb_enumerados.txt \
       -P wordlists/senhas.txt \
       -M smbnt \
       -t 2 \
       -f \
       -O resultado_smb.log
```

**Resultado esperado**: enumeração de contas de usuário do sistema via SMB e identificação de ao menos uma credencial fraca entre as contas enumeradas.

*(Captura de tela do resultado: `images/05-smb-sucesso.png`)*

---

## 🛡️ Recomendações de mitigação

| Vetor | Risco identificado | Recomendação |
|---|---|---|
| FTP | Credenciais padrão (`msfadmin`/`msfadmin`), sem bloqueio de tentativas | Desativar contas padrão, usar autenticação por chave/certificado, migrar para SFTP, configurar `fail2ban` para bloquear IPs após N tentativas |
| Formulário web (DVWA) | Ausência de limite de tentativas, CAPTCHA ou atraso progressivo | Implementar bloqueio temporário de conta após tentativas falhas, CAPTCHA, autenticação multifator (MFA) e *rate limiting* por IP |
| SMB | Enumeração anônima de usuários (RID cycling) e senhas fracas | Restringir sessões nulas/anônimas no SMB, aplicar política de senha forte, habilitar bloqueio de conta após tentativas falhas e segmentar a rede para reduzir exposição do serviço |
| Geral | Falta de monitoramento | Centralizar logs de autenticação (SIEM), alertar sobre picos de tentativas de login e revisar contas/senhas padrão periodicamente |

## 📚 Aprendizados

- Força bruta não é um ataque único: cada protocolo (arquivo, web, rede) exige uma abordagem e uma ferramenta/configuração específica do Medusa.
- Controles simples (delay, CAPTCHA, bloqueio de conta) têm impacto real na viabilidade de um ataque de força bruta, como ficou evidente ao comparar os níveis de segurança do DVWA.
- *Password spraying* é uma técnica mais furtiva que o força bruta tradicional, pois evita bloqueios de conta ao distribuir as tentativas entre múltiplos usuários.
- A enumeração de usuários (SMB, neste caso) costuma ser o primeiro passo de qualquer ataque de força bruta bem-sucedido — e é, por si só, uma vulnerabilidade a ser corrigida.

## 📁 Estrutura do repositório

```
.
├── README.md
├── wordlists/
│   ├── usuarios.txt
│   └── senhas.txt
├── scripts/
│   ├── 01_ftp_bruteforce.sh
│   ├── 02_dvwa_bruteforce.sh
│   └── 03_smb_password_spraying.sh
└── images/
    ├── 01-rede-hostonly.png
    ├── 02-nmap-scan.png
    ├── 03-ftp-sucesso.png
    ├── 04-dvwa-sucesso.png
    └── 05-smb-sucesso.png
```

> As imagens citadas são placeholders de onde você deve inserir suas próprias capturas de tela do laboratório — a pasta `images/` está vazia e pronta para recebê-las.

## 🔗 Referências

- [Kali Linux — site oficial](https://www.kali.org/)
- [DVWA — Damn Vulnerable Web Application](http://www.dvwa.co.uk/)
- [Medusa — documentação oficial](http://www.foofus.net/jmk/medusa/medusa.html)
- [Nmap — manual oficial](https://nmap.org/book/)
- Bootcamp **Santander — Cibersegurança do Zero à Prática**, Digital Innovation One (DIO)

---

**Autor**: *(coloque seu nome/usuário do GitHub aqui)*
**Projeto desenvolvido como parte do desafio de projeto do Bootcamp Santander Cibersegurança do Zero à Prática — DIO.**
