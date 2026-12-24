"""Comparaison CV / offre : score, compétences manquantes et conseils."""

import logging

from . import gemini
from .competences import contient, extraire_competences, normaliser
from .cv import anonymiser

journal = logging.getLogger("cvmatch")

CONSEILS_PRECIS = {
    "Tests unitaires": "Si vous en avez écrit, précisez l'outil et ce que vous avez testé. "
                       "Sinon, ajoutez-en à un projet existant puis citez-le.",
    "CI/CD": "Automatisez les tests d'un de vos projets avec GitHub Actions, puis mentionnez-le.",
    "Docker": "Créez l'image Docker d'un de vos projets et ajoutez le lien du dépôt au CV.",
    "Anglais": "Indiquez votre niveau (B1, B2, C1) et, si possible, une certification.",
    "Français": "Indiquez votre niveau (B1, B2, C1) et, si possible, une certification.",
    "Agile": "Si vous avez travaillé en sprints, dites-le dans la description du projet concerné.",
}


def _sans_doublon(noms: list[str]) -> list[str]:
    vus, resultat = set(), []
    for nom in noms:
        cle = normaliser(nom)
        if cle and cle not in vus:
            vus.add(cle)
            resultat.append(nom)
    return resultat


def _nom_connu(nom: str) -> str:
    """Ramène « API RESTful » ou « Pyspark » au nom du lexique quand il est sans ambiguïté."""
    connus = extraire_competences(nom)
    return connus[0] if len(connus) == 1 else nom


def _phrase_du_cv(cv: str, competence: str) -> str:
    lignes = [l.strip(" •-–\t") for l in cv.splitlines() if contient(l, competence)]
    phrases = [l for l in lignes if 30 <= len(l) <= 160 and ":" not in l]
    return phrases[0] if phrases else ""


def _conseils_simples(cv: str, presentes: list[str], manquantes: list[str]) -> list[dict]:
    conseils = [
        {
            "competence": nom,
            "dans_le_cv": "",
            "proposition": CONSEILS_PRECIS.get(
                nom,
                f"Si vous avez pratiqué {nom}, ajoutez-le avec un exemple concret. "
                "Sinon, réalisez un petit projet qui l'utilise puis citez-le.",
            ),
        }
        for nom in manquantes[:3]
    ]
    for nom in presentes:
        if len(conseils) >= 3:
            break
        conseils.append(
            {
                "competence": nom,
                "dans_le_cv": _phrase_du_cv(cv, nom),
                "proposition": f"L'offre demande {nom} : placez cette expérience plus haut "
                               "et ajoutez un résultat chiffré.",
            }
        )
    return conseils


def analyser(cv: str, offre: str) -> dict:
    cv_anonyme = anonymiser(cv)
    demandees = extraire_competences(offre)
    presentes = [nom for nom in demandees if contient(cv, nom)]
    conseils, source = [], "regles"

    if gemini.est_configure():
        try:
            llm = gemini.analyser(cv_anonyme, offre)
            demandees = _sans_doublon(demandees + [_nom_connu(n) for n in llm["competences_offre"]])
            du_llm = {normaliser(_nom_connu(n)) for n in llm["competences_cv"]}
            presentes = [n for n in demandees if contient(cv, n) or normaliser(n) in du_llm]
            conseils, source = llm["conseils"], "gemini"
        except gemini.LlmIndisponible as erreur:
            journal.warning("Gemini indisponible (%s), analyse par règles.", erreur)

    manquantes = [nom for nom in demandees if nom not in presentes]
    if not conseils:
        conseils = _conseils_simples(cv_anonyme, presentes, manquantes)
    return {
        # Le score est calculé ici, pas par le LLM : deux analyses identiques donnent le même score.
        "score": round(100 * len(presentes) / len(demandees)) if demandees else None,
        "presentes": presentes,
        "manquantes": manquantes,
        "conseils": conseils,
        "source": source,
    }
