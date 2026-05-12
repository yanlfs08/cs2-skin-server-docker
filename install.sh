#!/usr/bin/env bash
set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BOLD='\033[1m'; NC='\033[0m'; RED='\033[0;31m'; GREEN='\033[0;32m'
YELLOW='\033[1;33m'; BLUE='\033[0;34m'; CYAN='\033[0;36m'; MUTED='\033[0;37m'
ok()   { echo -e "  ${GREEN}✔${NC}  $1"; }
info() { echo -e "  ${CYAN}→${NC}  $1"; }
warn() { echo -e "  ${YELLOW}⚠${NC}  $1"; }
err()  { echo -e "  ${RED}✘${NC}  $1" >&2; exit 1; }
S()    { echo -e "\n  ${BLUE}${BOLD}▸ $1${NC}\n  ${BLUE}$(printf '─%.0s' {1..52})${NC}"; }
prompt()  { read -rp "  ${CYAN}$1${NC} [$2]: " _v; echo "${_v:-$2}"; }
promptr() { local v=""; while [[ -z "$v" ]]; do read -rp "  ${CYAN}$1${NC}: " v; done; echo "$v"; }
gen()     { tr -dc 'a-zA-Z0-9' < /dev/urandom | head -c "${1:-32}" 2>/dev/null || openssl rand -base64 32 | tr -dc 'a-zA-Z0-9' | head -c "${1:-32}"; }

[[ $EUID -eq 0 ]] && err "Não rode como root."

clear
echo -e "${BOLD}${CYAN}"
cat << 'BANNER'
   ██████╗███████╗██████╗     ███████╗██╗  ██╗██╗███╗   ██╗
  ██╔════╝██╔════╝╚════██╗    ██╔════╝██║ ██╔╝██║████╗  ██║
  ██║     ███████╗ █████╔╝    ███████╗█████╔╝ ██║██╔██╗ ██║
  ██║     ╚════██║ ╚═══██╗    ╚════██║██╔═██╗ ██║██║╚██╗██║
  ╚██████╗███████║██████╔╝    ███████║██║  ██╗██║██║ ╚████║
   ╚═════╝╚══════╝╚═════╝     ╚══════╝╚═╝  ╚═╝╚═╝╚═╝  ╚═══╝
           SERVER + SKINS — Docker Edition (ARM64 + x86_64)
BANNER
echo -e "${NC}"
ARCH=$(uname -m)
echo -e "  Sistema: $(lsb_release -ds 2>/dev/null || uname -sr) | Arch: ${CYAN}${ARCH}${NC}"
[[ "$ARCH" == "aarch64" ]] \
  && echo -e "  ${YELLOW}Oracle ARM64 → CS2 vai rodar via emulação QEMU/amd64 ✓${NC}" \
  || echo -e "  ${GREEN}x86_64 → execução nativa ✓${NC}"
echo ""; read -rp "  Pressione ENTER para começar..."

S "SERVIDOR CS2"
SERVER_NAME=$(prompt  "Nome do servidor"  "CS2 Skin Test Server")
DEFAULT_MAP=$(prompt  "Mapa padrão"       "de_dust2")
MAX_PLAYERS=$(prompt  "Max jogadores"     "16")
RCON_PASSWORD=$(promptr "Senha RCON")

S "STEAM"
echo -e "  ${MUTED}GSLT:    steamcommunity.com/dev/managegameservers${NC}"
echo -e "  ${MUTED}API Key: steamcommunity.com/dev/apikey${NC}\n"
GSLT_TOKEN=$(promptr    "GSLT Token")
STEAM_API_KEY=$(promptr "Steam API Key")

S "SITE DE SKINS"
AUTO_IP=$(curl -s --max-time 5 https://api.ipify.org 2>/dev/null || echo "")
SITE_IP=$(prompt "IP ou domínio" "${AUTO_IP:-SEU_IP}")
[[ "$SITE_IP" != http* ]] && SITE_URL="http://$SITE_IP" || SITE_URL="$SITE_IP"

MYSQL_ROOT=$(gen 24); MYSQL_PASS=$(gen 20); SESSION=$(gen 40)

S "RESUMO"
echo -e "\n  ${BOLD}$SERVER_NAME${NC} | $DEFAULT_MAP | $MAX_PLAYERS players"
echo -e "  Site: ${CYAN}$SITE_URL${NC} | Arch: ${CYAN}$ARCH${NC}\n"
read -rp "  Confirmar instalação? [s/N]: " _c
[[ "${_c,,}" != "s" ]] && echo "Abortado." && exit 0

cat > "$REPO_DIR/.env" << ENVEOF
SERVER_NAME=$SERVER_NAME
DEFAULT_MAP=$DEFAULT_MAP
MAX_PLAYERS=$MAX_PLAYERS
RCON_PASSWORD=$RCON_PASSWORD
GSLT_TOKEN=$GSLT_TOKEN
STEAM_API_KEY=$STEAM_API_KEY
APP_URL=$SITE_URL
SITE_URL=$SITE_URL
MYSQL_ROOT_PASSWORD=$MYSQL_ROOT
MYSQL_DATABASE=cs2skins
MYSQL_USER=cs2user
MYSQL_PASSWORD=$MYSQL_PASS
SESSION_SECRET=$SESSION
ENVEOF
chmod 600 "$REPO_DIR/.env"
ok ".env gerado"

S "DOCKER"
if ! command -v docker &>/dev/null; then
  info "Instalando Docker..."; curl -fsSL https://get.docker.com | sudo sh; ok "Docker instalado"
else
  ok "Docker: $(docker --version | cut -d' ' -f3 | tr -d ',')"
fi
sudo systemctl enable docker --quiet; sudo systemctl start docker; sleep 2
ok "Docker daemon ativo"
sudo usermod -aG docker "$USER" 2>/dev/null || true

if [[ "$ARCH" == "aarch64" ]]; then
  S "QEMU (emulação amd64)"
  info "Instalando QEMU user-static..."
  sudo apt-get install -y -qq qemu-user-static binfmt-support 2>/dev/null || true
  info "Registrando binfmt amd64..."
  sudo docker run --privileged --rm tonistiigi/binfmt --install amd64 2>/dev/null || \
    sudo update-binfmts --enable 2>/dev/null || true
  ok "QEMU amd64 configurado"
fi

S "FIREWALL"
command -v ufw &>/dev/null || sudo apt-get install -y -qq ufw
sudo ufw allow ssh >/dev/null; sudo ufw allow 80/tcp >/dev/null
sudo ufw allow 27015/tcp >/dev/null; sudo ufw allow 27015/udp >/dev/null
sudo ufw allow 27020/udp >/dev/null; echo "y" | sudo ufw enable >/dev/null 2>&1 || true
sudo iptables -I INPUT -p tcp --dport 27015 -j ACCEPT 2>/dev/null || true
sudo iptables -I INPUT -p udp --dport 27015 -j ACCEPT 2>/dev/null || true
sudo iptables -I INPUT -p tcp --dport 80    -j ACCEPT 2>/dev/null || true
sudo netfilter-persistent save >/dev/null 2>&1 || true
ok "Portas 80, 27015 (TCP/UDP), 27020 (UDP) abertas"

S "INICIANDO SERVIÇOS"
cd "$REPO_DIR"
info "Build das imagens Docker (pode demorar na primeira vez)..."
sudo docker compose build
info "Subindo containers..."
sudo docker compose up -d
sleep 8
ok "Containers rodando:"; sudo docker compose ps

echo ""; echo -e "${GREEN}${BOLD}"
echo "  ╔══════════════════════════════════════════════════════════╗"
echo "  ║       ✔  SETUP COMPLETO — CS2 INICIANDO EM BACKGROUND  ║"
echo "  ╚══════════════════════════════════════════════════════════╝"
echo -e "${NC}"
echo -e "  ${BOLD}CS2 Server:${NC}   connect ${CYAN}${AUTO_IP:-SEU_IP}:27015${NC}"
echo -e "  ${BOLD}Site Skins:${NC}   ${CYAN}$SITE_URL${NC}"
echo ""
echo -e "  ${YELLOW}⚠  PRIMEIRO BOOT: baixando ~30 GB em background${NC}"
echo -e "  ${YELLOW}   Acompanhe: ${CYAN}sudo docker compose logs -f cs2${NC}"
echo -e "  ${YELLOW}   O servidor inicia automaticamente após o download${NC}"
echo ""
echo -e "  ${YELLOW}⚠  Oracle Cloud: abra TCP/UDP 27015 e UDP 27020 no painel${NC}"
echo -e "  ${MUTED}   Networking → VCN → Security Lists → Ingress Rules${NC}"
