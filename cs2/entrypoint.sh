#!/usr/bin/env bash
set -euo pipefail
CS2_DIR="/home/steam/cs2"
FLAG="$CS2_DIR/.cs2_installed"
G='\033[0;32m'; C='\033[0;36m'; Y='\033[1;33m'; NC='\033[0m'
ok()   { echo -e "${G}[CS2]${NC} ✔ $1"; }
info() { echo -e "${C}[CS2]${NC} → $1"; }
warn() { echo -e "${Y}[CS2]${NC} ⚠ $1"; }

mkdir -p "$CS2_DIR"

if [[ ! -f "$FLAG" ]]; then
  echo -e "${C}╔═══════════════════════════════════════════════════════════╗${NC}"
  echo -e "${C}║  PRIMEIRO BOOT — Baixando CS2 (~30 GB, aguarde 30+ min)  ║${NC}"
  echo -e "${C}╚═══════════════════════════════════════════════════════════╝${NC}"
  info "Baixando CS2 Dedicated Server..."
  /home/steam/steamcmd/steamcmd.sh \
    +force_install_dir "$CS2_DIR" \
    +login anonymous \
    +app_update 730 validate \
    +quit
  ok "CS2 baixado com sucesso"
  info "Instalando mods..."
  bash /home/steam/install_mods.sh
  touch "$FLAG"
  ok "Setup completo!"
else
  info "CS2 já instalado — atualizando configs..."
  bash /home/steam/install_mods.sh --only-configs
fi

# Gerar server.cfg
CFG="$CS2_DIR/game/csgo/cfg"
mkdir -p "$CFG"
cat > "$CFG/server.cfg" << CFGEOF
hostname        "${SERVER_NAME:-CS2 Skin Server}"
sv_password     ""
rcon_password   "${RCON_PASSWORD:-changeme}"
sv_lan          0
sv_region       3
mp_maxrounds    30
mp_round_restart_delay 5
mp_freezetime   3
mp_buy_anywhere 1
mp_buytime      999
sv_cheats       0
CFGEOF

# Aguardar MySQL
MHOST="${MYSQL_HOST:-mysql}"
MPORT="${MYSQL_PORT:-3306}"
info "Aguardando MySQL em $MHOST:$MPORT..."
for i in $(seq 1 20); do
  (echo > /dev/tcp/"$MHOST"/"$MPORT") 2>/dev/null && ok "MySQL pronto" && break
  sleep 3
  [[ $i -eq 20 ]] && warn "MySQL não respondeu — iniciando mesmo assim"
done

info "Iniciando CS2: ${SERVER_NAME:-CS2 Skin Server} | ${DEFAULT_MAP:-de_dust2}"
exec "$CS2_DIR/game/bin/linuxsteamrt64/cs2" \
  -dedicated -console -usercon \
  +sv_setsteamaccount "${GSLT_TOKEN:-}" \
  +map "${DEFAULT_MAP:-de_dust2}" \
  +maxplayers "${MAX_PLAYERS:-16}" \
  +game_type 0 +game_mode 1 \
  +exec server.cfg
