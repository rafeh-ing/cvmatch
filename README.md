# CVMatch

Assistant de recrutement : l'application compare un CV en PDF à une offre d'emploi.

- Import d'un CV PDF et extraction des compétences
- Analyse d'une offre collée dans l'application
- Score de correspondance et compétences manquantes
- Conseils pour améliorer le CV
- Historique des analyses sur le téléphone

| Import | Comparaison | Conseils |
| --- | --- | --- |
| ![Import](docs/1-import.png) | ![Comparaison](docs/2-comparaison.png) | ![Conseils](docs/3-conseils.png) |

## Fonctionnement

```
Application Flutter  --PDF + offre-->  API FastAPI  --texte anonymisé-->  Gemini (facultatif)
   (Android)         <--score, conseils--  (Python)  <--compétences, conseils--
```

1. `pypdf` extrait le texte du CV.
2. Un lexique français/anglais reconnaît les compétences du CV et de l'offre, avec leurs variantes
   (`backend/app/competences.py`).
3. Si une clé Gemini est configurée, le LLM complète les compétences et rédige les conseils.
   Sans clé, ou si Gemini ne répond pas, des règles prennent le relais.
4. Le serveur calcule le score : compétences de l'offre présentes dans le CV / compétences demandées.

| Dossier | Contenu |
| --- | --- |
| `app/lib/ecrans` | Les écrans : import, comparaison, conseils, historique |
| `app/lib/services` | Appels HTTP (`api.dart`) et base SQLite (`historique.dart`) |
| `backend/app` | API, lecture du PDF, lexique, calcul du score, appel à Gemini |

## Lancer le serveur

Il faut Python 3.11 ou plus récent.

```bash
cd backend
python -m venv .venv
source .venv/bin/activate        # Windows : .venv\Scripts\activate
pip install -r requirements.txt
export GEMINI_API_KEY=votre_cle  # facultatif ; PowerShell : $env:GEMINI_API_KEY="votre_cle"
uvicorn app.main:app --host 0.0.0.0 --port 8000
```

La documentation interactive est sur <http://127.0.0.1:8000/docs>. Une clé gratuite se crée sur
[Google AI Studio](https://aistudio.google.com/apikey). `GEMINI_MODEL` permet de changer de modèle.

## Lancer l'application

Il faut Flutter 3.50 et un téléphone Android avec le débogage USB activé.

```bash
adb reverse tcp:8000 tcp:8000    # le téléphone joint le serveur du PC par le câble USB
cd app
flutter run --release
```

Sans câble, le téléphone et le PC doivent être sur le même Wi-Fi. Dans l'application, touchez la roue
dentée et saisissez l'adresse du PC, par exemple `192.168.1.20:8000`.

Pour se passer du PC, hébergez le serveur avec `render.yaml`, puis saisissez son adresse `https://...`
de la même façon. L'offre gratuite de Render s'endort après 15 minutes : ouvrez l'adresse une minute
avant une démonstration.

## Tests

```bash
cd backend && pip install -r requirements-dev.txt && python -m pytest
cd app && flutter test
```

## Données personnelles

- Le serveur n'enregistre ni le CV ni l'offre. Le téléphone garde seulement les résultats.
- L'e-mail, le téléphone, les liens et le nom (supposé être la première ligne) sont retirés avant
  l'envoi à Gemini. Ce filtre est simple et peut laisser passer d'autres détails, comme une adresse.
- Avec l'offre gratuite de Gemini, Google peut utiliser les textes reçus pour améliorer ses produits.

## Limites

- Un CV scanné (image) n'est pas lisible : il faut un PDF contenant du texte.
- Sans Gemini, une compétence absente du lexique n'est pas reconnue.
