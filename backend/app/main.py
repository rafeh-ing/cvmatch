from fastapi import FastAPI, File, Form, HTTPException, UploadFile

from . import gemini
from .analyse import analyser
from .competences import extraire_competences
from .cv import CvIllisible, lire_pdf

TAILLE_MAX = 5 * 1024 * 1024

app = FastAPI(title="CVMatch", description="Compare un CV à une offre d'emploi.")


def _texte_du_cv(cv: UploadFile) -> str:
    contenu = cv.file.read(TAILLE_MAX + 1)
    if len(contenu) > TAILLE_MAX:
        raise HTTPException(413, "Le CV dépasse 5 Mo.")
    try:
        return lire_pdf(contenu)
    except CvIllisible as erreur:
        raise HTTPException(422, str(erreur)) from erreur


@app.get("/")
def etat() -> dict:
    return {"service": "CVMatch", "llm": gemini.est_configure()}


@app.post("/cv/competences")
def competences_du_cv(cv: UploadFile = File(...)) -> dict:
    return {"competences": extraire_competences(_texte_du_cv(cv))}


@app.post("/analyse")
def analyse(cv: UploadFile = File(...), offre: str = Form(...)) -> dict:
    if len(offre.strip()) < 30:
        raise HTTPException(422, "Collez le texte complet de l'offre.")
    resultat = analyser(_texte_du_cv(cv), offre)
    if resultat["score"] is None:
        raise HTTPException(422, "Aucune compétence reconnue dans cette offre. Collez son texte complet.")
    return resultat
