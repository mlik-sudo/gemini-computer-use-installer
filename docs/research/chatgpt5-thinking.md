# 📋 Package Documentation — **Gemini Computer Use API** + Repo officiel `google/computer-use-preview`

> **But** : Document unique, copiable/collable et exportable en **PDF** pour intégrer **Gemini 2.5 Computer Use (Preview)** dans *Gemini CLI*, avec scripts prêts‑à‑l’emploi, patchs de commande `gemini eval:web`, et addendum Evals/Stagehand.
>
> **Modèle** : `gemini-2.5-computer-use-preview-10-2025` (Preview).  
> **Dépôt officiel** : `https://github.com/google/computer-use-preview` (Apache‑2.0).  
> **Boucle agent** : `screenshot → action → screenshot` (confirmations possibles).  
> **Environnements** : Playwright (local) ou Browserbase (cloud).

---

## 🧭 Table des matières
1. [Objectif de la tâche](#-objectif-de-la-tâche)
2. [Documentation clé](#-documentation-clé)
   - [Quickstart](#1-quickstart)
   - [API Reference (pertinente)](#2-api-reference-pertinente-uniquement)
3. [Configuration requise](#3-configuration-requise)
4. [Exemples de code (Ready‑to‑Use)](#4-exemples-de-code-ready-to-use)
5. [Pièges & solutions](#5-pièges--solutions)
6. [Comparaison d’approches](#6-comparaison-dapproches)
7. [Checklist pré‑exécution](#7-checklist-pré-exécution)
8. [Scripts proposés](#8-scripts-proposés)
9. [Métriques de succès](#9-métriques-de-success)
10. [Ressources externes](#10-ressources-externes)
11. [Addendum — Evals & Intégration Stagehand](#-addendum--evals--intégration-stagehand)
12. [Patch — commande `gemini eval:web` (zsh)](#-patch--commande-gemini-evalweb-zsh)
13. [Patch Node/TypeScript — `gemini eval:web` + rapport JSON/HTML](#-patch-nodetypescript--gemini-evalweb--rapport-jsonhtml)
14. [Alertes & bonnes pratiques](#-alertes--bonnes-pratiques)
15. [Licence & crédits](#-licence--crédits)

---

## 🎯 Objectif de la Tâche
Intégrer **Gemini 2.5 Computer Use (Preview)** à *Gemini CLI* pour piloter un navigateur via la boucle **screenshot → action → screenshot**, en s’appuyant sur le dépôt **officiel** `google/computer-use-preview` (Apache‑2.0). Le modèle exposé via Gemini API / Vertex AI est **`gemini-2.5-computer-use-preview-10-2025`**.

---

## 📚 Documentation Clé

### 1) Quickstart

**Cloner & installer** (venv + dépendances + Playwright/Chrome) :
```bash
git clone https://github.com/google/computer-use-preview.git
cd computer-use-preview
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
playwright install-deps chrome
playwright install chrome
```

**Configurer l’auth** :
```bash
# Gemini API
export GEMINI_API_KEY="<clé>"

# Vertex AI (alternative)
export USE_VERTEXAI=true
export VERTEXAI_PROJECT="<id>"
export VERTEXAI_LOCATION="<region>"
```

**Lancer l’agent CLI du repo** (Playwright local par défaut) :
```bash
python main.py --query="Go to Google and type 'Hello World' into the search bar"
# Options utiles : --env playwright|browserbase, --initial_url, --highlight_mouse
```

**Browserbase (optionnel)** :
```bash
# Variables requises si --env=browserbase
export BROWSERBASE_API_KEY="<key>"
export BROWSERBASE_PROJECT_ID="<projectId>"
```

### 2) API Reference (pertinente uniquement)
- **Modèle** : `gemini-2.5-computer-use-preview-10-2025` (Preview)
- **Accès** : Gemini API (Google AI Studio) **ou** Vertex AI
- **Boucle agent requise** : entrée = *user request + screenshot + historique récent* → sortie = `function_call` (ex. `click_at`, `type_text_at`, `navigate`), parfois `require_confirmation`, puis renvoyer **nouveau screenshot + URL** après exécution.
- **CLI du repo (extraits utiles)** :
  - `--query` (obligatoire)
  - `--env` = `playwright` (local) ou `browserbase` (cloud)
  - `--initial_url` (défaut `https://www.google.com`)
  - `--highlight_mouse` (debug visuel)
  - Env vars `BROWSERBASE_API_KEY`/`BROWSERBASE_PROJECT_ID` si `--env=browserbase`

---

## 3) Configuration Requise

**Variables d’environnement**
- `GEMINI_API_KEY` **ou** (`USE_VERTEXAI`, `VERTEXAI_PROJECT`, `VERTEXAI_LOCATION`)
- (Si Browserbase) `BROWSERBASE_API_KEY`, `BROWSERBASE_PROJECT_ID`

**Dépendances (macOS)**
- Python 3.9+ ; `pip install -r requirements.txt` ; `playwright install-deps chrome` ; `playwright install chrome`

**Fichiers à modifier**
- `~/.gemini/settings.json` (*Gemini CLI*) pour exposer un **runner** qui appelle `computer-use-preview/main.py` (exemple ci‑dessous).

---

## 4) Exemples de Code (Ready‑to‑Use)

### A) Hook Gemini CLI → repo officiel (zsh)
```bash
# /Users/sahebmlik/cli-agents-optimization/gemini-cli/bin/gcu
#!/usr/bin/env zsh
set -euo pipefail
CLI_ROOT="/Users/sahebmlik/cli-agents-optimization/gemini-cli"
CUP_ROOT="$CLI_ROOT/vendor/computer-use-preview"
QUERY="${1:-Go to Google and type 'Hello World' into the search bar}"
# Activer venv du repo
source "$CUP_ROOT/.venv/bin/activate"
# URL initiale (2e arg facultatif)
INITIAL_URL="${2:-https://www.google.com}"
python "$CUP_ROOT/main.py" --query="$QUERY" --env="playwright" --initial_url="$INITIAL_URL"
```

### B) Wiring côté *Gemini CLI* (`~/.gemini/settings.json`)
```json
{
  "model": "gemini-2.5-computer-use-preview-10-2025",
  "tools": {
    "computer_use": { "enabled": true, "environment": "browser" }
  },
  "runners": {
    "google_computer_use_preview": "/Users/sahebmlik/cli-agents-optimization/gemini-cli/bin/gcu"
  }
}
```

### C) Installer le repo en vendor dans *Gemini CLI* (bash)
```bash
CLI_ROOT="/Users/sahebmlik/cli-agents-optimization/gemini-cli"
mkdir -p "$CLI_ROOT/vendor" && cd "$CLI_ROOT/vendor"
git clone https://github.com/google/computer-use-preview.git
cd computer-use-preview
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
playwright install-deps chrome
playwright install chrome
```

---

## 5) Pièges & Solutions
- ⚠️ **Oublier Playwright/Chrome** → le navigateur ne se lance pas.  
  ✅ `playwright install-deps chrome && playwright install chrome`
- ⚠️ **Mauvais environnement** (`--env` absent avec Browserbase).  
  ✅ Passer `--env=browserbase` **+** `BROWSERBASE_API_KEY`/`BROWSERBASE_PROJECT_ID`
- ⚠️ **Clé manquante** (`GEMINI_API_KEY`) ou Vertex non configuré.  
  ✅ Exporter la clé (ou `USE_VERTEXAI=true`, `VERTEXAI_PROJECT`, `VERTEXAI_LOCATION`)
- ⚠️ **Confusion de modèle** (`gemini-2.5-pro` ≠ Computer Use).  
  ✅ Utiliser **`gemini-2.5-computer-use-preview-10-2025`**
- ⚠️ **Oublier la boucle** (*exec action → screenshot + URL → renvoi*).  
  ✅ Respecter strictement la **loop**
- ⚠️ **Ignorer `require_confirmation`** pour actions sensibles.  
  ✅ Activer et honorer les confirmations (per‑step safety)

---

## 6) Comparaison d’Approches

| Approche | Description | Avantages | Limites | Reco |
|---|---|---|---|---|
| **Repo officiel `computer-use-preview`** | Utilise `main.py`/`agent.py` fournis (Playwright/Browserbase) | Maintenu par Google, options CLI prêtes, compat prouvée | Moins personnalisable que runner maison | ✅ **Démarrer vite** |
| Runner custom (Playwright + `google-genai`) | Code maison (ex : runner précédent) | Sur‑mesure pour *Gemini CLI* | Maintenance à votre charge | À adopter après POC |

---

## 7) Checklist Pré‑Exécution
- [ ] Repo `computer-use-preview` cloné sous `gemini-cli/vendor/`
- [ ] Venv activé + `pip install -r requirements.txt`
- [ ] `playwright install-deps chrome && playwright install chrome` exécutés
- [ ] `GEMINI_API_KEY` **ou** (Vertex : `USE_VERTEXAI=true`, `VERTEXAI_PROJECT`, `VERTEXAI_LOCATION`)
- [ ] Hook `bin/gcu` présent et exécutable
- [ ] `~/.gemini/settings.json` mis à jour (runner + tool `computer_use`)

---

## 8) Scripts Proposés

### Script 1 : Installation complète (macOS/zsh)
```bash
# Variables
CLI_ROOT="/Users/sahebmlik/cli-agents-optimization/gemini-cli"
VENDOR="$CLI_ROOT/vendor"

# Clone + setup
mkdir -p "$VENDOR" && cd "$VENDOR"
git clone https://github.com/google/computer-use-preview.git
cd computer-use-preview
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
playwright install-deps chrome
playwright install chrome

# Auth Gemini
echo 'export GEMINI_API_KEY="<TA_CLE_GEMINI_API_STUDIO>"' >> ~/.zshrc
source ~/.zshrc

# Hook CLI
mkdir -p "$CLI_ROOT/bin"
cat > "$CLI_ROOT/bin/gcu" <<'ZSH'
#!/usr/bin/env zsh
set -euo pipefail
CLI_ROOT="/Users/sahebmlik/cli-agents-optimization/gemini-cli"
CUP_ROOT="$CLI_ROOT/vendor/computer-use-preview"
QUERY="${1:-Go to Google and type 'Hello World' into the search bar}"
INITIAL_URL="${2:-https://www.google.com}"
source "$CUP_ROOT/.venv/bin/activate"
python "$CUP_ROOT/main.py" --query="$QUERY" --env="playwright" --initial_url="$INITIAL_URL"
ZSH
chmod +x "$CLI_ROOT/bin/gcu"
```

### Script 2 : Test rapide
```bash
# Playwright local
/Users/sahebmlik/cli-agents-optimization/gemini-cli/bin/gcu \
  "Search for AI news" "https://news.ycombinator.com"

# Browserbase (si clés dispos)
/Users/sahebmlik/cli-agents-optimization/gemini-cli/vendor/computer-use-preview/.venv/bin/python \
  /Users/sahebmlik/cli-agents-optimization/gemini-cli/vendor/computer-use-preview/main.py \
  --query="Fill out contact form" --env="browserbase"
```

---

## 9) Métriques de Success
- [ ] Lancement d’un Chrome Playwright et exécution d’actions (`click_at`, `type_text_at`, `navigate`)
- [ ] Logs cohérents de la boucle (action → **nouveau screenshot + URL** → action…)
- [ ] Avec `--env=browserbase`, exécution côté cloud (clés Browserbase reconnues)

---

## 10) Ressources Externes
- **Repo officiel** : `google/computer-use-preview` (README, `main.py`, `agent.py`, options CLI, env vars)
- **Computer Use — Gemini API** : flow, sécurité, liste d’actions, intégration client
- **Computer Use — Vertex AI** : doc modèle & outil, bonnes pratiques
- **Annonce** : *Introducing the Gemini 2.5 Computer Use model* (démos Browserbase, contexte, perfs)

> *Conserver les URLs d’origine dans votre version HTML ; lors de l’export PDF, elles restent cliquables.*

---

## ➕ Addendum — Evals & Intégration Stagehand

### ⚡️ Ce que ça apporte
- **Evals reproductibles** (OnlineMind2Web, WebVoyager + 3 772 tasks publiées) et transparence des traces.
- **Templates “day‑1 support”** pour Gemini 2.5 Computer Use en TypeScript & Python via `create-browser-app` (Stagehand) + **Browserbase**.
- **Rappel** : CAPTCHA auto‑solved par **Browserbase** (Stealth actif), **pas** par le modèle. Journaliser distinctement.

### 🚀 Quickstart Stagehand (à côté de *Gemini CLI*)
**TypeScript**
```bash
npx create-browser-app --template gemini-cua
cd gemini-cua
npm i
echo 'GEMINI_API_KEY='"$GEMINI_API_KEY" >> .env.local
npm run dev
```

**Python**
```bash
# Requiert uv (ou remplace par pipx)
uvx create-browser-app --template gemini-cua
cd gemini-cua
uv sync  # ou: pip install -r requirements.txt
export GEMINI_API_KEY="$GEMINI_API_KEY"
python app.py
```

### 🧪 Brancher les Evals (reproductibles)
1) Installer **Stagehand Evals CLI** (dans un dir séparé de ta CLI).  
2) Renseigner tes clés (Gemini/Vertex + Browserbase si cloud).  
3) Lancer un run limité en steps/timeout et comparer aux baselines.

**Exemple générique** (adapter à la version du CLI)
```bash
stagehand-evals run online-mind2web \
  --model gemini-2.5-computer-use-preview-10-2025 \
  --max-steps 50 --timeout 180 \
  --concurrency 8 \
  --output ./eval-runs/$(date +%Y%m%d-%H%M%S)
```

**Métriques additionnelles utiles**
- Task success @ N steps (ex: OM2W@50, WV@75)
- Latency par action & coût/run (tuning des boucles)
- Taux d’intervention Stealth/CAPTCHA (attribuer à Browserbase, pas au modèle)

**Alertes spécifiques**
- **CAPTCHAs** : résolus par Browserbase si Stealth actif → **documenter** qui résout quoi
- **Benchmarks mouvants** : sites réels évoluent → comparer sur la même révision de tâches/traces
- **Coûts** : runs massifs (ex. 4000h cumulées) → **budgéter**

---

## 🔧 Patch — commande `gemini eval:web` (zsh)

### 1) Fichier ajouté : `bin/gemini-eval-web`
```bash
#!/usr/bin/env zsh
# Gemini CLI — web agent eval runner
# Usage:
#   gemini-eval-web online-mind2web --max-steps 50 --timeout 180 --concurrency 8
#   gemini-eval-web webvoyager        --max-steps 75 --timeout 240 --concurrency 8
# Env:
#   EVAL_CMD: binaire Stagehand Evals CLI (défaut: stagehand-evals)
#   GEMINI_API_KEY | (USE_VERTEXAI=true, VERTEXAI_PROJECT, VERTEXAI_LOCATION)
#   Optionnel Browserbase: BROWSERBASE_API_KEY, BROWSERBASE_PROJECT_ID

set -euo pipefail
EVAL_CMD="${EVAL_CMD:-stagehand-evals}"
CLI_ROOT="/Users/sahebmlik/cli-agents-optimization/gemini-cli"
RUNS_DIR="$CLI_ROOT/eval-runs"
MODEL_ID="${MODEL_ID:-gemini-2.5-computer-use-preview-10-2025}"
mkdir -p "$RUNS_DIR"

if ! command -v "$EVAL_CMD" >/dev/null 2>&1; then
  echo "[ERROR] '$EVAL_CMD' introuvable dans le PATH."
  echo "Installe le Stagehand Evals CLI ou exporte EVAL_CMD vers le binaire."
  exit 127
fi

if [[ -z "${GEMINI_API_KEY:-}" && -z "${USE_VERTEXAI:-}" ]]; then
  echo "[ERROR] Configure une auth: GEMINI_API_KEY ou USE_VERTEXAI=true + VERTEXAI_PROJECT + VERTEXAI_LOCATION"
  exit 2
fi

if [[ $# -lt 1 ]]; then
  echo "Usage: gemini-eval-web <benchmark> [args...]"
  echo "Benchmarks connus: online-mind2web, webvoyager"
  exit 1
fi

BENCH="$1"; shift || true
STAMP=$(date +%Y%m%d-%H%M%S)
OUT="$RUNS_DIR/${BENCH}-${STAMP}"

echo "[INFO] Lancement Evals :: bench=${BENCH} model=${MODEL_ID}"
echo "[INFO] Sortie: $OUT"

"$EVAL_CMD" run "$BENCH" \
  --model "$MODEL_ID" \
  --output "$OUT" \
  "$@"
RC=$?
if [[ $RC -eq 0 ]]; then
  echo "[OK] Evals terminé. Résultats: $OUT"
else
  echo "[FAIL] Evals a échoué (code $RC). Résultats partiels: $OUT"
fi
exit $RC
```

### 2) Doc : `docs/evals.md` (extrait)
```md
# Evals Web Agents (Stagehand)

## Commande
bin/gemini-eval-web online-mind2web --max-steps 50 --timeout 180 --concurrency 8
bin/gemini-eval-web webvoyager      --max-steps 75 --timeout 240 --concurrency 8

## Prérequis
- Stagehand Evals CLI dans $PATH (binaire `stagehand-evals`)
- Auth Gemini API (`GEMINI_API_KEY`) ou Vertex AI (`USE_VERTEXAI=true`, `VERTEXAI_PROJECT`, `VERTEXAI_LOCATION`)
- Optionnel Browserbase: `BROWSERBASE_API_KEY`, `BROWSERBASE_PROJECT_ID`

## Paramétrage `~/.gemini/settings.json`
{
  "runners": {
    "eval_web": "/Users/sahebmlik/cli-agents-optimization/gemini-cli/bin/gemini-eval-web"
  }
}
```

### 3) Script d’installation (macOS/zsh)
```bash
CLI_ROOT="/Users/sahebmlik/cli-agents-optimization/gemini-cli"
mkdir -p "$CLI_ROOT/bin" "$CLI_ROOT/docs" "$CLI_ROOT/eval-runs"

# Create bin/gemini-eval-web
cat > "$CLI_ROOT/bin/gemini-eval-web" <<'ZSH'
# (colle ici le contenu du script zsh ci-dessus)
ZSH
chmod +x "$CLI_ROOT/bin/gemini-eval-web"

# Docs
cat > "$CLI_ROOT/docs/evals.md" <<'MD'
# (colle ici le contenu de docs/evals.md ci-dessus)
MD

# Wire runner into ~/.gemini/settings.json
SETTINGS="$HOME/.gemini/settings.json"
mkdir -p "$(dirname "$SETTINGS")"
if [[ ! -f "$SETTINGS" ]]; then
  cat > "$SETTINGS" <<JSON
{ "runners": { "eval_web": "$CLI_ROOT/bin/gemini-eval-web" } }
JSON
else
  if command -v jq >/dev/null 2>&1; then
    TMP=$(mktemp)
    jq --arg path "$CLI_ROOT/bin/gemini-eval-web" '.runners |= (. // {}) | .runners.eval_web = $path' "$SETTINGS" > "$TMP" && mv "$TMP" "$SETTINGS"
  else
    echo "[WARN] Installe jq pour modifier proprement $SETTINGS, sinon édite à la main."
  fi
fi

echo "[DONE] Lance: $CLI_ROOT/bin/gemini-eval-web online-mind2web --max-steps 50 --timeout 180 --concurrency 8"
```

---

## 🔧 Patch Node/TypeScript — `gemini eval:web` avec rapport **JSON/HTML**

### 1) Fichiers à ajouter (racine *gemini-cli*)
`package.json`
```json
{
  "name": "gemini-cli-evals",
  "private": true,
  "type": "module",
  "version": "1.0.0",
  "bin": { "gemini-eval-web": "./bin/gemini-eval-web.js" },
  "scripts": {
    "build": "tsc -p tsconfig.json",
    "eval:web": "node ./bin/gemini-eval-web.js",
    "report:open": "open $(ls -td eval-runs/*/ | head -n1)/report.html"
  },
  "dependencies": {},
  "devDependencies": {
    "@types/node": "^22.5.0",
    "ts-node": "^10.9.2",
    "typescript": "^5.5.4"
  }
}
```

`tsconfig.json`
```json
{
  "compilerOptions": {
    "target": "ES2022",
    "module": "ES2022",
    "moduleResolution": "Bundler",
    "lib": ["ES2022"],
    "outDir": "dist",
    "rootDir": "src",
    "esModuleInterop": true,
    "strict": true,
    "skipLibCheck": true
  },
  "include": ["src"]
}
```

`bin/gemini-eval-web.js`
```js
#!/usr/bin/env node
import { main } from "../dist/evalRunner.js";
main().catch(err => { console.error("[gemini-eval-web] Fatal:", err?.stack || err); process.exit(1); });
```

`src/evalRunner.ts` (version **avec merge auto** des métriques → JSON & HTML)
```ts
// (colle ici le contenu complet de la variante "enhanced" fournie)
```

### 2) Script d’installation (macOS/zsh)
```bash
# À la racine du repo gemini-cli
cat > package.json <<'JSON'
{ "name":"gemini-cli-evals","private":true,"type":"module","version":"1.0.0",
  "bin":{"gemini-eval-web":"./bin/gemini-eval-web.js"},
  "scripts":{"build":"tsc -p tsconfig.json","eval:web":"node ./bin/gemini-eval-web.js","report:open":"open $(ls -td eval-runs/*/ | head -n1)/report.html"},
  "dependencies":{},
  "devDependencies":{"@types/node":"^22.5.0","ts-node":"^10.9.2","typescript":"^5.5.4"} }
JSON

cat > tsconfig.json <<'JSON'
{ "compilerOptions":{"target":"ES2022","module":"ES2022","moduleResolution":"Bundler","lib":["ES2022"],"outDir":"dist","rootDir":"src","esModuleInterop":true,"strict":true,"skipLibCheck":true},
  "include":["src"] }
JSON

mkdir -p src bin
cat > bin/gemini-eval-web.js <<'JS'
#!/usr/bin/env node
import { main } from "../dist/evalRunner.js";
main().catch(err => { console.error("[gemini-eval-web] Fatal:", err?.stack || err); process.exit(1); });
JS
chmod +x bin/gemini-eval-web.js

cat > src/evalRunner.ts <<'TS'
// (colle ici le contenu TypeScript "enhanced" ci-dessus)
TS

npm i
npm run build
```

### 3) Utilisation
```bash
# A) Evals avec Gemini API (local)
export GEMINI_API_KEY="<TA_CLE>"
./bin/gemini-eval-web online-mind2web --max-steps 50 --timeout 180 --concurrency 8
npm run report:open

# B) Vertex AI
export USE_VERTEXAI=true
export VERTEXAI_PROJECT="<project>"
export VERTEXAI_LOCATION="<region>"
./bin/gemini-eval-web webvoyager --max-steps 75 --timeout 240 --concurrency 8
npm run report:open

# C) Cloud avec Browserbase (optionnel)
export BROWSERBASE_API_KEY="<key>"
export BROWSERBASE_PROJECT_ID="<projectId>"
./bin/gemini-eval-web online-mind2web --max-steps 50 --timeout 180 --concurrency 16
npm run report:open
```

**Notes**
- Le wrapper **génère toujours** `run.json` + `report.html` (aperçu stdout/stderr + résumé env + métriques si dispo).
- Le code de retour du binaire d’evals est **propagé** (utile en CI).

---

## 🚨 Alertes & Bonnes Pratiques
- **Preview** : IDs, latence, signatures peuvent évoluer → suivre README + pages API.
- **Coûts** : la boucle envoie des captures fréquentes → surveiller **quotas/prix**.
- **Sécurité** : activer les confirmations (`require_confirmation`), privilégier profils/VM sandbox.
- **Compat. OS** : `playwright install-deps chrome` peut demander des paquets système (Linux CI). Sur macOS, Playwright gère.
- **Attribution CAPTCHA** : consigner que **Browserbase** résout (si Stealth), **pas** le modèle.

---

## 📜 Licence & Crédits
- **Repo** : `google/computer-use-preview` — Licence Apache‑2.0.
- **Docs** : Google AI for Developers (Gemini API), Google Cloud Vertex AI (Generative AI / Computer Use).
- **Stagehand / Browserbase** : outils et templates pour agents navigateurs & Evals.

> Ce guide est pensé pour être exporté tel quel en **PDF** (titres, sommaire, blocs code, tableaux). Pour publication HTML, conserver les liens et blocs code tels quels.

