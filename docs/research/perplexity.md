<img src="https://r2cdn.perplexity.ai/pplx-full-logo-primary-dark%402x.png" style="height:64px;margin-right:32px"/>

# 📋 Package Documentation - Gemini Computer Use API

## 🎯 Objectif de la Tâche

Intégrer **Gemini 2.5 Computer Use API** dans Gemini CLI existant pour permettre l'automatisation de tâches web via une boucle **screenshot → action → screenshot**. L'implémentation s'appuie sur le modèle `gemini-2.5-computer-use-preview-10-2025` et le dépôt officiel `google/computer-use-preview` pour créer des agents capables d'interagir avec les interfaces utilisateur web.

## 📚 Documentation Clé

### 1. Quickstart

**Étape 1** : Cloner le dépôt officiel dans Gemini CLI

```bash
cd /Users/sahebmlik/cli-agents-optimization/gemini-cli
mkdir -p vendor
cd vendor
git clone https://github.com/google/computer-use-preview.git
```

**Étape 2** : Configuration de l'environnement Python

```bash
cd computer-use-preview
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
```

**Étape 3** : Installation de Playwright et Chrome

```bash
playwright install-deps chrome
playwright install chrome
```

**Étape 4** : Configuration de l'authentification

```bash
export GEMINI_API_KEY="<votre_clé_api>"
```

**Étape 5** : Test de base

```bash
python main.py --query="Go to Google and search for 'AI news'" --env=playwright
```


### 2. API Reference (pertinente uniquement)

**Modèle requis** : `gemini-2.5-computer-use-preview-10-2025`

- **Endpoint** : Gemini API via Google AI Studio ou Vertex AI
- **Tool requis** : `computer_use` avec environnement `ENVIRONMENT_BROWSER`
- **Paramètres principaux** :
    - `tools` : Doit inclure `types.Tool(computer_use=types.ComputerUse(environment=types.Environment.ENVIRONMENT_BROWSER))`
    - `contents` : User request + screenshot (PNG bytes)
    - `model` : `gemini-2.5-computer-use-preview-10-2025`

**Exemple de requête** :

```python
from google import genai
from google.genai import types

config = types.GenerateContentConfig(
    tools=[types.Tool(computer_use=types.ComputerUse(
        environment=types.Environment.ENVIRONMENT_BROWSER
    ))]
)
```

**Réponse attendue** :

- `function_call` avec actions UI (`click_at`, `type_text_at`, `navigate`, etc.)
- Optionnel : `safety_decision` avec `require_confirmation`
- Coordonnées normalisées (0-999) à convertir en pixels réels


### 3. Configuration Requise

**Variables d'environnement** :

```bash
# Option 1 : Gemini API
export GEMINI_API_KEY="<votre_clé>"

# Option 2 : Vertex AI
export USE_VERTEXAI=true
export VERTEXAI_PROJECT="<project_id>"
export VERTEXAI_LOCATION="<region>"

# Optionnel : Browserbase (cloud)
export BROWSERBASE_API_KEY="<clé>"
export BROWSERBASE_PROJECT_ID="<project_id>"
```

**Dépendances** :

- Python 3.9+
- `pip install -r requirements.txt` (depuis le dépôt)
- Playwright + Chrome : `playwright install-deps chrome && playwright install chrome`

**Fichiers à modifier** :

- `~/.gemini/settings.json` : Ajouter configuration pour Computer Use tool
- `/Users/sahebmlik/cli-agents-optimization/gemini-cli/bin/gcu` : Script wrapper


### 4. Exemples de Code (Ready-to-Use)

**A) Script wrapper Gemini CLI (`bin/gcu`)**

```bash
#!/usr/bin/env zsh
set -euo pipefail

CLI_ROOT="/Users/sahebmlik/cli-agents-optimization/gemini-cli"
CUP_ROOT="$CLI_ROOT/vendor/computer-use-preview"
QUERY="${1:-Go to Google and search for 'Hello World'}"
INITIAL_URL="${2:-https://www.google.com}"

# Activer l'environnement virtuel
source "$CUP_ROOT/.venv/bin/activate"

# Lancer le Computer Use agent
python "$CUP_ROOT/main.py" \
  --query="$QUERY" \
  --env=playwright \
  --initial_url="$INITIAL_URL" \
  --highlight_mouse
```

**B) Configuration `~/.gemini/settings.json`**

```json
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
```

**C) Code Python d'intégration directe**

```python
from google import genai
from google.genai import types
from playwright.sync_api import sync_playwright

# Configuration
client = genai.Client()
SCREEN_WIDTH = 1440
SCREEN_HEIGHT = 900

# Setup Playwright
playwright = sync_playwright().start()
browser = playwright.chromium.launch(headless=False)
context = browser.new_context(viewport={"width": SCREEN_WIDTH, "height": SCREEN_HEIGHT})
page = context.new_page()

# Configuration du modèle
config = types.GenerateContentConfig(
    tools=[types.Tool(computer_use=types.ComputerUse(
        environment=types.Environment.ENVIRONMENT_BROWSER
    ))]
)

# Boucle agent
def computer_use_loop(user_prompt, initial_url="https://www.google.com"):
    page.goto(initial_url)
    screenshot = page.screenshot(type="png")
    
    contents = [types.Content(role="user", parts=[
        types.Part(text=user_prompt),
        types.Part.from_bytes(data=screenshot, mime_type='image/png')
    ])]
    
    for turn in range(5):  # Limite de tours
        response = client.models.generate_content(
            model='gemini-2.5-computer-use-preview-10-2025',
            contents=contents,
            config=config
        )
        
        candidate = response.candidates[^1_0]
        contents.append(candidate.content)
        
        # Vérifier s'il y a des function calls
        function_calls = [part.function_call for part in candidate.content.parts if part.function_call]
        
        if not function_calls:
            print("Tâche terminée")
            break
            
        # Exécuter les actions
        for fc in function_calls:
            execute_action(page, fc, SCREEN_WIDTH, SCREEN_HEIGHT)
        
        # Capturer nouvel état
        new_screenshot = page.screenshot(type="png")
        current_url = page.url
        
        # Ajouter function responses
        function_responses = []
        for fc in function_calls:
            function_responses.append(types.FunctionResponse(
                name=fc.name,
                response={"url": current_url},
                parts=[types.FunctionResponsePart(inline_data=types.FunctionResponseBlob(
                    mime_type="image/png", data=new_screenshot
                ))]
            ))
        
        contents.append(types.Content(role="user", parts=[
            types.Part(function_response=fr) for fr in function_responses
        ]))

def execute_action(page, function_call, screen_width, screen_height):
    fname = function_call.name
    args = function_call.args
    
    if fname == "click_at":
        x = int(args["x"] / 1000 * screen_width)
        y = int(args["y"] / 1000 * screen_height)
        page.mouse.click(x, y)
    elif fname == "type_text_at":
        x = int(args["x"] / 1000 * screen_width)
        y = int(args["y"] / 1000 * screen_height)
        page.mouse.click(x, y)
        page.keyboard.press("Meta+A")  # Select all (macOS)
        page.keyboard.press("Backspace")
        page.keyboard.type(args["text"])
        if args.get("press_enter", False):
            page.keyboard.press("Enter")
    elif fname == "navigate":
        page.goto(args["url"])
    elif fname == "scroll_document":
        if args["direction"] == "down":
            page.keyboard.press("PageDown")
        elif args["direction"] == "up":
            page.keyboard.press("PageUp")
    
    page.wait_for_load_state(timeout=5000)
    time.sleep(1)
```


### 5. Pièges \& Solutions

⚠️ **Erreur courante \#1** : Utiliser un mauvais nom de modèle
✅ **Solution** : Utiliser exactement `gemini-2.5-computer-use-preview-10-2025`

⚠️ **Erreur courante \#2** : Oublier Playwright/Chrome
✅ **Solution** : Toujours exécuter `playwright install-deps chrome && playwright install chrome`

⚠️ **Erreur courante \#3** : Coordonnées incorrectes
✅ **Solution** : Convertir les coordonnées normalisées : `actual_x = int(x / 1000 * screen_width)`

⚠️ **Erreur courante \#4** : Ignorer `safety_decision`
✅ **Solution** : Implémenter confirmation utilisateur pour `require_confirmation`

⚠️ **Erreur courante \#5** : Environnement virtuel non activé
✅ **Solution** : Toujours `source .venv/bin/activate` avant d'utiliser Python

⚠️ **Erreur courante \#6** : Boucle cassée (pas de function response)
✅ **Solution** : Toujours renvoyer screenshot + URL après chaque action

### 6. Comparaison d'Approches

| Approche | Avantages | Inconvénients | Recommandation |
| :-- | :-- | :-- | :-- |
| **Dépôt officiel** | Maintenu par Google, prêt à l'emploi | Moins personnalisable | ✅ **Pour démarrer rapidement** |
| **Intégration directe** | Contrôle total, personnalisable | Plus de code à maintenir | Pour intégration avancée |
| **Browserbase cloud** | Pas de gestion infrastructure | Coût supplémentaire, dépendance externe | Pour production à grande échelle |

### 7. Checklist Pré-Exécution

- [ ] Dépôt `computer-use-preview` cloné dans `vendor/`
- [ ] Python venv créé et activé
- [ ] Requirements installés (`pip install -r requirements.txt`)
- [ ] Playwright et Chrome installés (`playwright install-deps chrome && playwright install chrome`)
- [ ] Variable `GEMINI_API_KEY` configurée
- [ ] Script `bin/gcu` créé et exécutable (`chmod +x`)
- [ ] `~/.gemini/settings.json` mis à jour
- [ ] Test basique réussi


### 8. Scripts Proposés

**Script 1 : Installation complète**

```bash
#!/usr/bin/env zsh
# Installation automatique Gemini Computer Use

CLI_ROOT="/Users/sahebmlik/cli-agents-optimization/gemini-cli"
VENDOR_DIR="$CLI_ROOT/vendor"

echo "🚀 Installation Gemini Computer Use..."

# 1. Clonage du dépôt officiel
mkdir -p "$VENDOR_DIR"
cd "$VENDOR_DIR"
if [ ! -d "computer-use-preview" ]; then
    git clone https://github.com/google/computer-use-preview.git
fi

# 2. Setup Python
cd computer-use-preview
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt

# 3. Installation Playwright
playwright install-deps chrome
playwright install chrome

# 4. Création du script wrapper
mkdir -p "$CLI_ROOT/bin"
cat > "$CLI_ROOT/bin/gcu" <<'EOF'
#!/usr/bin/env zsh
set -euo pipefail

CLI_ROOT="/Users/sahebmlik/cli-agents-optimization/gemini-cli"
CUP_ROOT="$CLI_ROOT/vendor/computer-use-preview"
QUERY="${1:-Go to Google and search for 'Hello World'}"
INITIAL_URL="${2:-https://www.google.com}"

source "$CUP_ROOT/.venv/bin/activate"
python "$CUP_ROOT/main.py" --query="$QUERY" --env=playwright --initial_url="$INITIAL_URL"
EOF

chmod +x "$CLI_ROOT/bin/gcu"

# 5. Configuration Gemini CLI
SETTINGS_FILE="$HOME/.gemini/settings.json"
mkdir -p "$(dirname "$SETTINGS_FILE")"

if [ ! -f "$SETTINGS_FILE" ]; then
    cat > "$SETTINGS_FILE" <<'EOF'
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
EOF
fi

echo "✅ Installation terminée!"
echo "💡 N'oubliez pas : export GEMINI_API_KEY=\"<votre_clé>\""
echo "🧪 Test : $CLI_ROOT/bin/gcu \"Search for latest AI news\""
```

**Script 2 : Test rapide**

```bash
#!/usr/bin/env zsh
# Test de validation

CLI_ROOT="/Users/sahebmlik/cli-agents-optimization/gemini-cli"

# Vérification des prérequis
echo "🔍 Vérification de l'installation..."

if [ ! -f "$CLI_ROOT/vendor/computer-use-preview/main.py" ]; then
    echo "❌ Dépôt computer-use-preview manquant"
    exit 1
fi

if [ -z "${GEMINI_API_KEY:-}" ]; then
    echo "❌ GEMINI_API_KEY non configuré"
    exit 1
fi

if [ ! -x "$CLI_ROOT/bin/gcu" ]; then
    echo "❌ Script gcu non exécutable"
    exit 1
fi

# Test d'exécution
echo "🧪 Lancement du test..."
"$CLI_ROOT/bin/gcu" "Go to example.com and take a screenshot"

echo "✅ Test terminé!"
```


### 9. Métriques de Success

✅ La tâche est réussie si :

- [ ] Le navigateur Chrome s'ouvre automatiquement avec Playwright
- [ ] Les actions `click_at`, `type_text_at`, `navigate` sont exécutées
- [ ] Les screenshots sont capturés et envoyés au modèle
- [ ] La boucle agent fonctionne (action → screenshot → nouvelle action)
- [ ] Les confirmations de sécurité sont gérées (`require_confirmation`)
- [ ] L'URL courante est trackée et renvoyée dans les function responses
- [ ] Le processus se termine proprement (pas de boucle infinie)


### 10. Ressources Externes

- [Computer Use - Gemini API Docs](https://ai.google.dev/gemini-api/docs/computer-use)
- [Dépôt officiel google/computer-use-preview](https://github.com/google/computer-use-preview)
- [Browserbase Computer Use integration](https://docs.browserbase.com/integrations/openai-cua/introduction)
- [Gemini CLI documentation](https://github.com/google-gemini/gemini-cli)
- [Playwright Python documentation](https://playwright.dev/python/)

**⚠️ Alertes Importantes**

- **Preview API** : Le modèle est en preview, les signatures peuvent changer
- **Quotas** : Surveillez les limites d'API (screenshots fréquents = coût élevé)
- **Sécurité** : Toujours implémenter les confirmations `require_confirmation`
- **macOS** : Commande `Meta+A` pour Select All (différent de Windows/Linux)
- **Résolution** : Recommandé 1440x900 pour de meilleurs résultats
<span style="display:none">[^1_1][^1_10][^1_11][^1_12][^1_13][^1_14][^1_15][^1_16][^1_17][^1_18][^1_19][^1_2][^1_20][^1_21][^1_3][^1_4][^1_5][^1_6][^1_7][^1_8][^1_9]</span>

<div align="center">⁂</div>

[^1_1]: https://ai.google.dev/gemini-api/docs/computer-use

[^1_2]: gemini_computer_use_api_guide_integre_pdf_ready_2025_10_07.md

[^1_3]: https://blog.google/technology/google-deepmind/gemini-computer-use-model/

[^1_4]: https://ai.google.dev/gemini-api/docs

[^1_5]: https://ai.google.dev/gemini-api/docs/models

[^1_6]: https://ai.google.dev/api

[^1_7]: https://github.com/google/computer-use-preview/pulls

[^1_8]: https://www.gemini-cli.blog/docs/install/how-to-install-gemini-cli

[^1_9]: https://docs.browserbase.com/integrations/openai-cua/introduction

[^1_10]: https://www.reddit.com/r/Bard/comments/1o0pmvo/introducing_the_gemini_25_computer_use_model/

[^1_11]: https://github.com/browser-use/browser-use

[^1_12]: https://blog.getbind.co/2025/09/03/how-to-install-gemini-cli/

[^1_13]: https://github.com/browserbase/integrations

[^1_14]: https://ai.google.dev

[^1_15]: https://www.browserbase.com/blog/evaluating-browser-agents

[^1_16]: https://codelabs.developers.google.com/gemini-cli-hands-on

[^1_17]: https://www.browserbase.com/computer-use

[^1_18]: https://gemini.google.com

[^1_19]: https://www.linkedin.com/posts/sahar-mor_running-openais-computer-use-model-just-activity-7313213626188709888-hcUq

[^1_20]: https://github.com/google-gemini/gemini-cli

[^1_21]: https://blog.skyvern.com/browser-use-vs-browserbase-comparison-reviews-and-alternatives/

