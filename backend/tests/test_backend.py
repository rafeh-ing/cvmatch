import httpx
import pytest
from fastapi.testclient import TestClient
from fpdf import FPDF

from app import gemini
from app.competences import extraire_competences
from app.cv import anonymiser
from app.main import app

client = TestClient(app)

# Personne fictive.
CV = """Amine Exemple
Tunis | +216 00 111 222 | amine.exemple@example.com
github.com/amine-exemple
2022 - 2026 Ecole d'ingenieurs
Developpement d'une application Flutter de gestion de taches avec Firebase.
Skills: Dart, Git, REST, SQL, JavaScript"""
OFFRE = ("Développeur mobile Flutter. Vous maîtrisez Flutter, Dart, Git, les API REST, Firebase et SQL. "
         "Vous écrivez des tests unitaires et connaissez la CI/CD.")


def pdf(texte: str) -> bytes:
    document = FPDF()
    document.add_page()
    document.set_font("Helvetica", size=11)
    if texte:
        document.multi_cell(0, 6, texte)
    return bytes(document.output())


@pytest.fixture(autouse=True)
def sans_cle(monkeypatch):
    monkeypatch.delenv("GEMINI_API_KEY", raising=False)


def envoyer(contenu=None, offre=OFFRE):
    return client.post("/analyse", files={"cv": ("cv.pdf", contenu or pdf(CV))}, data={"offre": offre})


def test_pas_de_faux_positifs():
    assert extraire_competences("JavaScript") == ["JavaScript"]
    assert extraire_competences("C++ et C#") == ["C++", "C#"]
    assert "SQL" not in extraire_competences("MySQL")
    assert extraire_competences("Le reste de la communication interne") == []


def test_variantes_francais_anglais():
    assert extraire_competences("Unit testing, entrepôt de données") == ["Tests unitaires", "Data Warehouse"]


def test_score_et_manquantes():
    corps = envoyer().json()
    assert corps["score"] == 75
    assert corps["presentes"] == ["Flutter", "Dart", "Git", "API REST", "Firebase", "SQL"]
    assert corps["manquantes"] == ["Tests unitaires", "CI/CD"]
    assert len(corps["conseils"]) == 3
    assert corps["source"] == "regles"


def test_anonymisation():
    texte = anonymiser(CV)
    for secret in ("Amine", "Exemple", "111 222", "@", "github.com"):
        assert secret not in texte
    assert "2022 - 2026" in texte


def test_erreurs_claires():
    assert envoyer(b"pas un pdf").status_code == 422
    assert envoyer(pdf("")).status_code == 422
    assert envoyer(offre="court").status_code == 422
    assert envoyer(offre="Nous cherchons une personne motivée et souriante.").status_code == 422


def test_gemini(monkeypatch):
    monkeypatch.setenv("GEMINI_API_KEY", "cle-de-test")
    envoye = {}

    def faux_post(url, headers, json: dict, timeout):
        envoye["texte"] = json["contents"][0]["parts"][0]["text"]
        contenu = {
            "competences_offre": ["Flutter", "API RESTful", "Autonomie"],
            "competences_cv": ["Flutter"],
            "conseils": [{"competence": "CI/CD", "dans_le_cv": "", "proposition": "Essayez."}],
        }
        import json as j
        return httpx.Response(200, request=httpx.Request("POST", url), json={
            "candidates": [{"content": {"parts": [{"text": j.dumps(contenu)}]}}]})

    monkeypatch.setattr(gemini.httpx, "post", faux_post)
    corps = envoyer().json()
    assert corps["source"] == "gemini"
    assert corps["manquantes"] == ["Tests unitaires", "CI/CD", "Autonomie"]
    assert corps["score"] == 67
    assert corps["conseils"][0]["proposition"] == "Essayez."
    assert "example.com" not in envoye["texte"] and "111 222" not in envoye["texte"]


@pytest.mark.parametrize("reponse", [(429, {}), (200, {"candidates": []})])
def test_gemini_en_panne(monkeypatch, reponse):
    monkeypatch.setenv("GEMINI_API_KEY", "cle-de-test")
    monkeypatch.setattr(gemini.httpx, "post", lambda url, **k: httpx.Response(
        reponse[0], request=httpx.Request("POST", url), json=reponse[1]))
    corps = envoyer().json()
    assert (corps["source"], corps["score"]) == ("regles", 75)
