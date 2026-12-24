"""Lecture du CV : texte du PDF et retrait des données personnelles."""

import io
import re

from pypdf import PdfReader


class CvIllisible(ValueError):
    """Le fichier n'est pas un PDF exploitable."""


def lire_pdf(contenu: bytes) -> str:
    try:
        lecteur = PdfReader(io.BytesIO(contenu))
        texte = "\n".join(page.extract_text() or "" for page in lecteur.pages)
    except Exception as erreur:
        raise CvIllisible("Ce fichier n'est pas un PDF lisible.") from erreur
    if len(texte.strip()) < 40:
        raise CvIllisible(
            "Aucun texte trouvé dans ce PDF. S'il est scanné, exportez-le depuis Word ou LaTeX."
        )
    return texte


def anonymiser(texte: str) -> str:
    """Retire le nom et les coordonnées avant tout envoi au LLM.

    Le nom est supposé être la première ligne du CV : c'est une heuristique.
    """
    lignes = [ligne for ligne in texte.splitlines() if ligne.strip()]
    if not lignes:
        return ""
    nom, reste = lignes[0].strip(), "\n".join(lignes[1:])
    if len(nom.split()) <= 5:
        for mot in nom.split():
            if len(mot) > 2:
                reste = re.sub(rf"\b{re.escape(mot)}\b", "[NOM]", reste, flags=re.IGNORECASE)
    else:
        reste = nom + "\n" + reste
    reste = re.sub(r"\S+@\S+", "[EMAIL]", reste)
    reste = re.sub(r"(?:https?://|www\.)\S+|\b(?:github|linkedin|gitlab)\.com/\S+", "[LIEN]",
                   reste, flags=re.IGNORECASE)
    # Numéro : au moins 8 chiffres, mais pas une plage d'années comme 2024 - 2026.
    reste = re.sub(r"(?<!\d)(?!(?:19|20)\d\d\s*[-–]\s*(?:19|20)\d\d)\+?\d(?:[\s().-]?\d){7,14}(?!\d)",
                   "[TEL]", reste)
    return reste
