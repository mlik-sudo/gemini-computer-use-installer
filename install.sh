#!/usr/bin/env zsh
# 🚀 Gemini Computer Use - Installation Complète
# Source: ChatGPT-5 Thinking documentation (comprehensive multi-AI research)
# Date: 2025-10-08
# License: MIT

set -euo pipefail

# ============================================================================
# CONFIGURATION
# ============================================================================
CLI_ROOT="/Users/sahebmlik/cli-agents-optimization/gemini-cli"
VENDOR_DIR="$CLI_ROOT/vendor"
CUP_ROOT="$VENDOR_DIR/computer-use-preview"
SETTINGS_FILE="$HOME/.gemini/settings.json"

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🤖 Gemini Computer Use - Installation Script"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "📁 CLI Root: $CLI_ROOT"
echo "📦 Vendor: $VENDOR_DIR"
echo "⚙️  Settings: $SETTINGS_FILE"
echo ""

# ============================================================================
# ÉTAPE 1: Clone du dépôt officiel Google
# ============================================================================
echo "📦 [1/6] Clonage du dépôt google/computer-use-preview..."
mkdir -p "$VENDOR_DIR"
cd "$VENDOR_DIR"

if [ -d "computer-use-preview" ]; then
    echo "   ℹ️  Dépôt déjà existant, mise à jour..."
    cd computer-use-preview
    git pull origin main 2>/dev/null || echo "   ⚠️  Impossible de mettre à jour (peut-être modifié localement)"
else
    echo "   ⬇️  Clonage depuis GitHub..."
    git clone https://github.com/google/computer-use-preview.git
    cd computer-use-preview
fi

echo "   ✅ Dépôt prêt"
echo ""

# ============================================================================
# ÉTAPE 2: Setup Python Virtual Environment
# ============================================================================
echo "🐍 [2/6] Configuration environnement Python..."
if [ ! -d ".venv" ]; then
    echo "   🔧 Création du venv..."
    python3 -m venv .venv
else
    echo "   ℹ️  Venv déjà existant"
fi

echo "   🔌 Activation du venv..."
source .venv/bin/activate

echo "   📥 Installation des dépendances Python..."
pip install --quiet --upgrade pip
pip install --quiet -r requirements.txt

echo "   ✅ Python setup complet"
echo ""

# ============================================================================
# ÉTAPE 3: Installation Playwright + Chrome
# ============================================================================
echo "🎭 [3/6] Installation Playwright et Chrome..."
echo "   📦 Installation des dépendances système..."
playwright install-deps chrome 2>/dev/null || echo "   ⚠️  Certaines dépendances système peuvent nécessiter sudo"

echo "   🌐 Installation de Chrome..."
playwright install chrome

echo "   ✅ Playwright + Chrome installés"
echo ""

# ============================================================================
# ÉTAPE 4: Création du hook bin/gcu
# ============================================================================
echo "🔗 [4/6] Création du hook Gemini CLI (bin/gcu)..."
mkdir -p "$CLI_ROOT/bin"

cat > "$CLI_ROOT/bin/gcu" <<'HOOK_EOF'
#!/usr/bin/env zsh
# Gemini Computer Use - CLI Hook
# Usage: gcu "Your query" [initial_url]

set -euo pipefail

CLI_ROOT="/Users/sahebmlik/cli-agents-optimization/gemini-cli"
CUP_ROOT="$CLI_ROOT/vendor/computer-use-preview"
QUERY="${1:-Go to Google and search for 'Hello World'}"
INITIAL_URL="${2:-https://www.google.com}"

# Vérification API Key
if [ -z "${GEMINI_API_KEY:-}" ]; then
    echo "❌ GEMINI_API_KEY non configuré"
    echo "💡 Exportez votre clé: export GEMINI_API_KEY='<votre_clé>'"
    exit 1
fi

# Activation venv
source "$CUP_ROOT/.venv/bin/activate"

# Lancement Computer Use agent
echo "🚀 Lancement Computer Use Agent..."
echo "📝 Query: $QUERY"
echo "🌐 URL initiale: $INITIAL_URL"
echo ""

python "$CUP_ROOT/main.py" \
  --query="$QUERY" \
  --env=playwright \
  --initial_url="$INITIAL_URL" \
  --highlight_mouse
HOOK_EOF

chmod +x "$CLI_ROOT/bin/gcu"

echo "   ✅ Hook créé: $CLI_ROOT/bin/gcu"
echo ""

# ============================================================================
# ÉTAPE 5: Configuration ~/.gemini/settings.json
# ============================================================================
echo "⚙️  [5/6] Configuration Gemini CLI settings..."
mkdir -p "$(dirname "$SETTINGS_FILE")"

if [ ! -f "$SETTINGS_FILE" ]; then
    echo "   📝 Création de $SETTINGS_FILE..."
    cat > "$SETTINGS_FILE" <<'SETTINGS_EOF'
{
  "model": "gemini-2.5-computer-use-preview-10-2025",
  "tools": {
    "computer_use": {
      "enabled": true,
      "environment": "browser"
    }
  },
  "runners": {
    "computer_use": "/Users/sahebmlik/cli-agents-optimization/gemini-cli/bin/gcu"
  }
}
SETTINGS_EOF
    echo "   ✅ Settings créé"
else
    echo "   ℹ️  Settings déjà existant, vérification..."
    if command -v jq >/dev/null 2>&1; then
        TMP_SETTINGS=$(mktemp)
        jq --arg runner "$CLI_ROOT/bin/gcu" \
           '.runners |= (. // {}) | .runners.computer_use = $runner' \
           "$SETTINGS_FILE" > "$TMP_SETTINGS"
        mv "$TMP_SETTINGS" "$SETTINGS_FILE"
        echo "   ✅ Settings mis à jour (runner ajouté)"
    else
        echo "   ⚠️  jq non installé, éditer manuellement $SETTINGS_FILE"
        echo "   💡 Ajouter: {\"runners\": {\"computer_use\": \"$CLI_ROOT/bin/gcu\"}}"
    fi
fi

echo ""

# ============================================================================
# ÉTAPE 6: Validation de l'installation
# ============================================================================
echo "✅ [6/6] Validation de l'installation..."

# Check 1: Dépôt
if [ -f "$CUP_ROOT/main.py" ]; then
    echo "   ✅ Dépôt computer-use-preview: OK"
else
    echo "   ❌ main.py manquant"
fi

# Check 2: Venv
if [ -d "$CUP_ROOT/.venv" ]; then
    echo "   ✅ Virtual environment: OK"
else
    echo "   ❌ Venv manquant"
fi

# Check 3: Hook
if [ -x "$CLI_ROOT/bin/gcu" ]; then
    echo "   ✅ Hook bin/gcu: OK (exécutable)"
else
    echo "   ❌ Hook non exécutable"
fi

# Check 4: Settings
if [ -f "$SETTINGS_FILE" ]; then
    echo "   ✅ Settings Gemini CLI: OK"
else
    echo "   ❌ Settings manquant"
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🎉 Installation terminée !"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "📋 PROCHAINES ÉTAPES:"
echo ""
echo "1️⃣  Configurer votre API Key:"
echo "    export GEMINI_API_KEY='<votre_clé_gemini>'"
echo ""
echo "2️⃣  Tester l'installation:"
echo "    $CLI_ROOT/bin/gcu \"Go to example.com\""
echo ""
echo "3️⃣  Exemple avancé:"
echo "    $CLI_ROOT/bin/gcu \"Search for latest AI news\" \"https://news.ycombinator.com\""
echo ""
echo "⚠️  RAPPELS IMPORTANTS (basé sur recherche multi-AI):"
echo ""
echo "    🔑 Modèle: gemini-2.5-computer-use-preview-10-2025"
echo ""
echo "    💰 Coûts: Screenshots fréquents = consommation API élevée"
echo "       Tip: Commencer avec des tests courts"
echo ""
echo "    🤖 CAPTCHA: Résolu par Browserbase (si cloud), PAS par Gemini"
echo "       Source: Recherche ChatGPT-5 Thinking + Gemini Pro"
echo ""
echo "    📊 Benchmarks: Sites réels changent → utiliser traces publiées"
echo "       pour comparaisons reproductibles"
echo ""
echo "📚 Documentation complète:"
echo "    - Repo officiel: $CUP_ROOT/README.md"
echo "    - Multi-AI research: https://github.com/mlik-sudo/gemini-computer-use-installer"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
