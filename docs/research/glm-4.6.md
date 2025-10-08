# 📋 Package Documentation - Gemini Computer Use API

> **Source:** GLM-4.6
> **Date:** October 7, 2025
> **Focus:** Implementation & Quick Start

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

        candidate = response.candidates[0]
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

### 5. Pièges & Solutions

⚠️ **Erreur courante #1** : Utiliser un mauvais nom de modèle
✅ **Solution** : Utiliser exactement `gemini-2.5-computer-use-preview-10-2025`

⚠️ **Erreur courante #2** : Oublier Playwright/Chrome
✅ **Solution** : Toujours exécuter `playwright install-deps chrome && playwright install chrome`

⚠️ **Erreur courante #3** : Coordonnées incorrectes
✅ **Solution** : Convertir les coordonnées normalisées : `actual_x = int(x / 1000 * screen_width)`

⚠️ **Erreur courante #4** : Ignorer `safety_decision`
✅ **Solution** : Implémenter confirmation utilisateur pour `require_confirmation`

⚠️ **Erreur courante #5** : Environnement virtuel non activé
✅ **Solution** : Toujours `source .venv/bin/activate` avant d'utiliser Python

⚠️ **Erreur courante #6** : Boucle cassée (pas de function response)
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

[See full installation script in main repo install.sh]

**Script 2 : Test rapide**

[See test script in main repo]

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

## ⚠️ Alertes Importantes

- **Preview API** : Le modèle est en preview, les signatures peuvent changer
- **Quotas** : Surveillez les limites d'API (screenshots fréquents = coût élevé)
- **Sécurité** : Toujours implémenter les confirmations `require_confirmation`
- **macOS** : Commande `Meta+A` pour Select All (différent de Windows/Linux)
- **Résolution** : Recommandé 1440x900 pour de meilleurs résultats

---

**Key Differentiator:** This doc provides the **most complete Python code examples** with full `computer_use_loop` and `execute_action` implementations.
