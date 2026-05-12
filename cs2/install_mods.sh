#!/usr/bin/env bash
set -euo pipefail
ONLY="${1:-}"
CS2_DIR="/home/steam/cs2"
CSGO="$CS2_DIR/game/csgo"
ADDONS="$CSGO/addons"
CSS="$ADDONS/counterstrikesharp"
PLUGINS="$CSS/plugins"
GAMEDATA="$CSS/gamedata"
CFGP="$CSS/configs/plugins"
C='\033[0;36m'; G='\033[0;32m'; Y='\033[1;33m'; NC='\033[0m'
ok()   { echo -e "${G}[mods]${NC} ✔ $1"; }
info() { echo -e "${C}[mods]${NC} → $1"; }
warn() { echo -e "${Y}[mods]${NC} ⚠ $1"; }
mkdir -p "$ADDONS" "$PLUGINS" "$GAMEDATA" "$CFGP"

gh_dl() {
  local REPO="$1" NAME="$2" DEST="$3" F="${4:-.zip}"
  info "Baixando $NAME..."
  local URL TMP
  URL=$(curl -s "https://api.github.com/repos/$REPO/releases/latest" \
    | grep -o "\"browser_download_url\": *\"[^\"]*${F}[^\"]*\"" | head -1 | cut -d'"' -f4)
  [[ -z "$URL" ]] && URL=$(curl -s "https://api.github.com/repos/$REPO/releases/latest" \
    | grep -o '"browser_download_url": *"[^"]*\.zip[^"]*"' | head -1 | cut -d'"' -f4)
  [[ -z "$URL" ]] && { warn "$NAME: não encontrado"; return 1; }
  TMP=$(mktemp -d)
  wget -q --tries=3 "$URL" -O "$TMP/p.zip" && unzip -q -o "$TMP/p.zip" -d "$TMP/o/"
  [[ -d "$TMP/o/addons" ]] && cp -r "$TMP/o/addons/." "$DEST/" \
    || { mkdir -p "$PLUGINS/$NAME"; find "$TMP/o" -name "*.dll" -exec cp {} "$PLUGINS/$NAME/" \; 2>/dev/null || true; }
  rm -rf "$TMP"; ok "$NAME instalado"
}

if [[ "$ONLY" != "--only-configs" ]]; then
  # Metamod
  if [[ ! -d "$ADDONS/metamod" ]]; then
    info "Instalando Metamod..."
    F=$(curl -s "https://mms.alliedmods.net/mmsdrop/2.0/" | grep -oP 'mmsource-2\.[0-9.]+-git[0-9]+-linux\.tar\.gz' | sort -V | tail -1)
    [[ -z "$F" ]] && F="mmsource-2.0.0-git1313-linux.tar.gz"
    T=$(mktemp -d); wget -q "https://mms.alliedmods.net/mmsdrop/2.0/$F" -O "$T/m.tar.gz"
    [[ $(stat -c%s "$T/m.tar.gz") -lt 500000 ]] && wget -q "https://mms.alliedmods.net/mmsdrop/2.0/mmsource-2.0.0-git1313-linux.tar.gz" -O "$T/m.tar.gz"
    tar -xzf "$T/m.tar.gz" -C "$CSGO/" && rm -rf "$T"
    GI="$CSGO/gameinfo.gi"
    [[ -f "$GI" ]] && ! grep -q "metamod" "$GI" && sed -i '/Game_LowViolence/a\\t\t\tGame\tcsgo/addons/metamod' "$GI"
    ok "Metamod instalado"
  fi
  # CSS#
  if [[ ! -d "$CSS/bin" ]]; then
    info "Instalando CounterStrikeSharp..."
    R=$(curl -s "https://api.github.com/repos/roflmuffin/CounterStrikeSharp/releases/latest")
    U=$(echo "$R" | grep -o '"browser_download_url": *"[^"]*with-runtime[^"]*linux[^"]*"' | head -1 | cut -d'"' -f4)
    T=$(mktemp -d); wget -q "$U" -O "$T/c.zip" && unzip -q "$T/c.zip" -d "$T/o/"
    cp -r "$T/o/addons/." "$ADDONS/" && rm -rf "$T"; ok "CSS# instalado"
  fi
  gh_dl "NickFox007/AnyBaseLibCS2"     "AnyBaseLib"     "$CSGO" "AnyBase"
  gh_dl "NickFox007/PlayerSettingsCS2" "PlayerSettings" "$CSGO" "PlayerSettings"
  gh_dl "NickFox007/MenuManagerCS2"    "MenuManager"    "$CSGO" "MenuManager"
  # WeaponPaints
  info "Instalando WeaponPaints..."
  WPR=$(curl -s "https://api.github.com/repos/Nereziel/cs2-WeaponPaints/releases/latest")
  WPU=$(echo "$WPR" | grep -o '"browser_download_url": *"[^"]*\.zip[^"]*"' | head -1 | cut -d'"' -f4)
  T=$(mktemp -d); wget -q "$WPU" -O "$T/wp.zip" && unzip -q "$T/wp.zip" -d "$T/o/"
  [[ -d "$T/o/addons" ]] && cp -r "$T/o/addons/." "$ADDONS/"
  GDF=$(find "$T/o" -name "weaponpaints.json" 2>/dev/null | head -1)
  [[ -n "$GDF" ]] && cp "$GDF" "$GAMEDATA/" && ok "weaponpaints.json → gamedata"
  rm -rf "$T"; ok "WeaponPaints instalado"
  gh_dl "K4ryuu/CS2_SimpleRanks"     "K4-SimpleRank"  "$CSGO" "K4-SimpleRank"
  gh_dl "schwarper/CS2MenuManager"   "CS2MenuManager" "$CSGO" ""
  gh_dl "Salvatore-Als/cs2-fake-rcon" "FakeRCON"      "$CSGO" "fake-rcon"
fi

# core.json
mkdir -p "$CSS/configs"
echo '{"PublicChatTrigger":["!"],"SilentChatTrigger":["/"],"FollowCS2ServerGuidelines":false}' > "$CSS/configs/core.json"

# WeaponPaints.json
mkdir -p "$CFGP/WeaponPaints"
cat > "$CFGP/WeaponPaints/WeaponPaints.json" << WPEOF
{
  "Version": 4,
  "DatabaseHost": "${MYSQL_HOST:-mysql}",
  "DatabasePort": ${MYSQL_PORT:-3306},
  "DatabaseUser": "${MYSQL_USER:-cs2user}",
  "DatabasePassword": "${MYSQL_PASSWORD:-}",
  "DatabaseName": "${MYSQL_DATABASE:-cs2skins}",
  "CmdRefreshCooldownSeconds": 30,
  "Prefix": "[WeaponPaints]",
  "Website": "${SITE_URL:-http://localhost}",
  "Messages": {
    "WebsiteMessageCommand": "🎨 Configure suas skins: {WEBSITE} | Use !wp para sincronizar.",
    "SynchronizeMessageCommand": "",
    "KnifeMessageCommand": "",
    "CooldownRefreshCommand": "Aguarde antes de sincronizar."
  },
  "Additional": {
    "SkinEnabled": true, "KnifeEnabled": true, "GloveEnabled": true,
    "MusicEnabled": false, "AgentEnabled": true, "PinsEnabled": false,
    "CommandWpEnabled": true, "CommandKillEnabled": false
  }
}
WPEOF

# FakeRcon
mkdir -p "$CFGP/FakeRcon"
echo "{\"rcon_password\":\"${RCON_PASSWORD:-changeme}\",\"rcon_port\":27020}" > "$CFGP/FakeRcon/FakeRcon.json"

# admins.json
[[ ! -f "$CSS/configs/admins.json" ]] && echo '{}' > "$CSS/configs/admins.json"

ok "Todos os mods configurados"
