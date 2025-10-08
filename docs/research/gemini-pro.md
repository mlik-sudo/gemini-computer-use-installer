# 📋 Package Documentation - Intégration & Évaluation de Gemini 2.5 Computer Use

> **Source:** Gemini 2.5 Pro
> **Date:** October 7, 2025

## 🎯 Objectif de la Tâche

Intégrer le modèle Gemini 2.5 Computer Use dans Gemini CLI en s'appuyant sur l'implémentation de référence officielle (google/computer-use-preview). Ajouter une capacité d'évaluation robuste en encapsulant le framework open-source Stagehand Evals CLI pour mesurer les performances de l'agent sur des benchmarks standards (OnlineMind2Web, WebVoyager) et générer des rapports détaillés.

## 📚 Documentation Clé (Intégration)

### 1. Quickstart (Intégration via le dépôt officiel)

L'approche recommandée est d'utiliser le projet open-source de Google comme base.

Cloner le dépôt computer-use-preview :

```bash
git clone https://github.com/google/computer-use-preview.git /Users/sahebmlik/cli-agents-optimization/computer-use-preview
cd /Users/sahebmlik/cli-agents-optimization/computer-use-preview
```

Créer et activer un environnement virtuel :

```bash
python3 -m venv .venv
source .venv/bin/activate
```

Installer les dépendances :

```bash
pip install -r requirements.txt
playwright install-deps chrome
playwright install chrome
```

Configurer l'API Key :

```bash
export GEMINI_API_KEY="YOUR_GEMINI_API_KEY"
```

Exécuter un test :

```bash
python main.py --query="Go to Google and search for 'Latest AI news'" --env="playwright"
```

### 2. API Reference (Core Logic)

L'interaction fondamentale reste un appel à la méthode generate_content du SDK Python, en utilisant le mode "tool calling" avec une capture d'écran.

**Modèle:** `gemini-2.5-computer-use-preview-10-2025`

**Méthode:** `model.generate_content(contents, tools=['computer_use'])`

**Paramètres requis (contents):** Une liste contenant une instruction textuelle et une image de l'écran (objet PIL.Image).

**Réponse attendue:** Un FunctionCall contenant l'action à exécuter (click, type_text, scroll, Maps_to_url, finish) et ses arguments.

### 3. Configuration Requise

**Variables d'environnement:**

- `GEMINI_API_KEY` : Clé API Gemini Developer ayant accès au modèle en preview.
- OU (pour Vertex AI) : `USE_VERTEXAI=true`, `VERTEXAI_PROJECT`, `VERTEXAI_LOCATION`.

**Dépendances:** Python 3.x, pip, venv. Les paquets sont listés dans requirements.txt.

**Navigateur:** Chromium, installé et géré via Playwright.

## 🧪 Documentation Clé (Évaluation via Stagehand)

### 4. Commande d'Évaluation Intégrée (gemini eval:web)

L'approche recommandée est d'utiliser un wrapper Node.js/TypeScript qui exécute le Stagehand Evals CLI, capture les résultats, et génère un rapport JSON/HTML complet.

[See full TypeScript implementation in chatgpt5-thinking.md]

### 5. Scripts d'Installation et d'Utilisation

**Script 1 : Installation du Runner d'Évaluation (Node.js)**

[See installation script in chatgpt5-thinking.md]

**Script 2 : Utilisation**

```bash
# Exemple 1: Lancer une évaluation sur OnlineMind2Web avec l'API Gemini
export GEMINI_API_KEY="<VOTRE_CLE_API>"
./bin/gemini-eval-web online-mind2web --max-steps 50 --timeout 180 --concurrency 8

# Ouvrir le rapport HTML de la dernière exécution
npm run report:open

# Exemple 2: Utiliser Vertex AI et le benchmark WebVoyager
export USE_VERTEXAI=true
export VERTEXAI_PROJECT="<votre_projet_gcp>"
export VERTEXAI_LOCATION="<votre_region>"
./bin/gemini-eval-web webvoyager --max-steps 75 --timeout 240 --concurrency 4
npm run report:open
```

## ⚠️ Pièges & Solutions (Mis à jour)

⚠️ **Erreur courante #1** : Le modèle résout les CAPTCHAs.
✅ **Solution** : NON. C'est l'infrastructure (Browserbase) qui les résout lorsque son mode Stealth est activé. Il est crucial d'attribuer correctement cette capacité à la plateforme et non au modèle Gemini.

⚠️ **Erreur courante #2** : Les benchmarks sont instables.
✅ **Solution** : Les sites web réels changent, rendant les tâches obsolètes. Pour des comparaisons fiables, il faut se baser sur les jeux de données et traces publiés par Browserbase, qui servent de "version" fixe du benchmark.

⚠️ **Erreur courante #3** : Le CLI stagehand-evals n'est pas trouvé.
✅ **Solution** : Assurez-vous que l'outil est installé (ex: npm i -g @browserbasehq/stagehand-evals) et accessible dans votre $PATH. Sinon, définissez la variable d'environnement EVAL_CMD pour pointer vers le binaire (export EVAL_CMD=/chemin/vers/stagehand-evals).

⚠️ **Erreur courante #4** : Coûts d'évaluation élevés.
✅ **Solution** : L'étude de Browserbase a cumulé 4000 heures de navigation. Les évaluations à grande échelle ont un coût (API + infrastructure). Commencez avec des exécutions limitées (--max-steps 10, faible --concurrency) pour estimer le budget.

⚠️ **Erreur courante #5** : Permissions sur le script.
✅ **Solution** : Assurez-vous que le script est exécutable : chmod +x bin/gemini-eval-web.js.

## 📈 Métriques de Succès (Mis à jour)

✅ L'intégration est réussie si :
- [ ] Le script main.py du dépôt google/computer-use-preview s'exécute et accomplit une tâche simple (ex: recherche Google).

✅ L'évaluation est réussie si :
- [ ] La commande ./bin/gemini-eval-web <benchmark> s'exécute sans erreur.
- [ ] Un dossier est créé dans eval-runs/ contenant :
  - run.json : un rapport de métadonnées sur l'exécution.
  - report.html : un rapport HTML affichant les métriques, les logs et les résultats par tâche.
- [ ] Si le Stagehand Evals CLI génère un results.json, ses métriques (ex: successRate, avgSteps) sont automatiquement intégrées dans le rapport HTML.

## 🌐 Ressources Externes (Mis à jour)

- [Dépôt GitHub Google Computer Use Preview](https://github.com/google/computer-use-preview) (Implémentation de référence)
- [Blog Browserbase : Evaluating Browser Agents](https://www.browserbase.com/blog/evaluating-browser-agents) (Source des benchmarks et résultats)
- [Rétractation de Simon Willison sur la résolution de CAPTCHA](https://simonwillison.net/2024/Oct/22/computer-use-captcha/) (Clarification importante)
- [Stagehand Docs](https://docs.stagehand.dev) (Framework d'automatisation sous-jacent)

---

**Key Differentiator:** This doc emphasizes **critical warnings** that other sources miss or underemphasize:

1. **CAPTCHA Attribution:** Explicitly clarifies Browserbase solves CAPTCHAs, NOT Gemini
2. **Cost Reality:** 4000 hours study = expensive, start small
3. **Benchmark Stability:** Real websites change, use published traces
