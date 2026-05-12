#!/usr/bin/env bash
REPO_NAME="${1:-cs2-skin-server}"
VISIBILITY="${2:---public}"
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
command -v git &>/dev/null || { echo "❌ git não encontrado."; exit 1; }
if ! command -v gh &>/dev/null; then
  echo "Instalando GitHub CLI..."
  curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg | sudo dd of=/usr/share/keyrings/githubcli-archive-keyring.gpg
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" | sudo tee /etc/apt/sources.list.d/github-cli.list > /dev/null
  sudo apt update -qq && sudo apt install -y gh
fi
gh auth status &>/dev/null || gh auth login
GH_USER=$(gh api user --jq '.login')
cd "$REPO_DIR"
[[ ! -d ".git" ]] && git init && git branch -M main
gh repo view "$GH_USER/$REPO_NAME" &>/dev/null || \
  gh repo create "$REPO_NAME" "$VISIBILITY" --description "CS2 Skin Server — Docker (ARM64 + x86_64)" --source="$REPO_DIR" --remote=origin --push 2>/dev/null || true
git remote get-url origin &>/dev/null || git remote add origin "https://github.com/$GH_USER/$REPO_NAME.git"
git add -A
git reset HEAD .env 2>/dev/null || true
git commit -m "🎮 CS2 Skin Server v2.0 — Docker Edition (ARM64 + x86_64)" --allow-empty 2>/dev/null || true
git push -u origin main --force
echo ""
echo "✔ Publicado: https://github.com/$GH_USER/$REPO_NAME"
echo ""
echo "  Para instalar em qualquer VPS:"
echo "  git clone https://github.com/$GH_USER/$REPO_NAME"
echo "  cd $REPO_NAME && chmod +x install.sh && ./install.sh"
