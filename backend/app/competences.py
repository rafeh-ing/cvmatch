"""Extraction des compétences par lexique (NLP à base de règles).

Chaque compétence a un nom affiché et des variantes, en français et en anglais.
Le texte est normalisé (minuscules, sans accents) avant la recherche.
"""

import re
import unicodedata

LEXIQUE: dict[str, list[str]] = {
    # Langages
    "Python": ["python"],
    "Java": ["java"],
    "Kotlin": ["kotlin"],
    "Dart": ["dart"],
    "Swift": ["swift"],
    "JavaScript": ["javascript", "js"],
    "TypeScript": ["typescript"],
    "C": ["langage c", "c/c++"],
    "C++": ["c++"],
    "C#": ["c#"],
    "PHP": ["php"],
    "Go": ["golang"],
    "Rust": ["rust"],
    "Scala": ["scala"],
    "HTML": ["html", "html5"],
    "CSS": ["css", "css3"],
    "Bash": ["bash", "shell scripting", "scripts shell"],
    # Mobile
    "Flutter": ["flutter"],
    "React Native": ["react native"],
    "Android": ["android", "android studio", "android sdk"],
    "iOS": ["ios"],
    "Jetpack Compose": ["jetpack compose"],
    # Web et API
    "React": ["react", "reactjs", "react.js"],
    "Angular": ["angular"],
    "Vue.js": ["vue", "vuejs", "vue.js"],
    "Node.js": ["node", "nodejs", "node.js"],
    "Spring Boot": ["spring boot", "springboot"],
    "Django": ["django"],
    "Flask": ["flask"],
    "FastAPI": ["fastapi"],
    "Laravel": ["laravel"],
    ".NET": [".net", "asp.net"],
    "API REST": ["rest", "api rest", "rest api", "apis rest", "restful"],
    "GraphQL": ["graphql"],
    "Microservices": ["microservice", "microservices"],
    "Postman": ["postman"],
    # Données
    "SQL": ["sql"],
    "MySQL": ["mysql"],
    "PostgreSQL": ["postgresql", "postgres"],
    "SQLite": ["sqlite"],
    "Oracle": ["oracle"],
    "MongoDB": ["mongodb", "mongo"],
    "Redis": ["redis"],
    "Firebase": ["firebase", "firestore"],
    "Pandas": ["pandas"],
    "NumPy": ["numpy"],
    "Spark": ["spark", "pyspark", "spark sql", "apache spark"],
    "Databricks": ["databricks"],
    "Delta Lake": ["delta lake", "delta tables"],
    "Kafka": ["kafka"],
    "Airflow": ["airflow"],
    "dbt": ["dbt"],
    "Snowflake": ["snowflake"],
    "BigQuery": ["bigquery"],
    "Hadoop": ["hadoop"],
    "ETL": ["etl", "elt"],
    "Data Warehouse": ["data warehouse", "entrepot de donnees", "entrepots de donnees"],
    "Power BI": ["power bi", "powerbi"],
    "Tableau": ["tableau software", "tableau desktop"],
    "Excel": ["excel"],
    # Intelligence artificielle
    "Machine Learning": ["machine learning", "apprentissage automatique"],
    "Deep Learning": ["deep learning", "apprentissage profond"],
    "NLP": ["nlp", "traitement du langage naturel", "traitement automatique des langues"],
    "LLM": ["llm", "llms", "grands modeles de langage", "large language models"],
    "RAG": ["rag", "retrieval augmented generation"],
    "TensorFlow": ["tensorflow"],
    "PyTorch": ["pytorch"],
    "scikit-learn": ["scikit-learn", "sklearn", "scikit learn"],
    "Computer Vision": ["computer vision", "vision par ordinateur"],
    # DevOps et cloud
    "Git": ["git", "github", "gitlab"],
    "CI/CD": ["ci/cd", "ci cd", "integration continue", "continuous integration", "ci pipeline"],
    "Jenkins": ["jenkins"],
    "GitHub Actions": ["github actions"],
    "Docker": ["docker"],
    "Kubernetes": ["kubernetes", "k8s"],
    "Ansible": ["ansible"],
    "Terraform": ["terraform"],
    "Linux": ["linux"],
    "AWS": ["aws", "amazon web services"],
    "Azure": ["azure"],
    "Google Cloud": ["gcp", "google cloud"],
    "Grafana": ["grafana"],
    "Prometheus": ["prometheus"],
    "Datadog": ["datadog"],
    "n8n": ["n8n"],
    "MuleSoft": ["mulesoft"],
    # Qualité et méthodes
    "Tests unitaires": ["tests unitaires", "test unitaire", "unit test", "unit tests",
                        "unit testing", "junit", "pytest"],
    "SonarQube": ["sonarqube"],
    "Maven": ["maven"],
    "Agile": ["agile", "scrum", "kanban"],
    "Jira": ["jira"],
    "UML": ["uml"],
    "POO": ["poo", "oop", "programmation orientee objet", "object-oriented programming",
            "object oriented programming"],
    "Figma": ["figma"],
    # Langues et savoir-être
    "Français": ["francais", "french"],
    "Anglais": ["anglais", "english"],
    "Travail en équipe": ["travail en equipe", "esprit d'equipe", "teamwork", "team player"],
    "Communication": ["competences en communication", "communication skills",
                      "sens de la communication", "bonne communication",
                      "communication, leadership"],
    "Leadership": ["leadership"],
    "Gestion du temps": ["gestion du temps", "time management"],
}


def normaliser(texte: str) -> str:
    texte = texte.replace("’", "'").replace("ﬁ", "fi").replace("ﬂ", "fl").lower()
    texte = unicodedata.normalize("NFD", texte)
    texte = "".join(c for c in texte if unicodedata.category(c) != "Mn")
    return re.sub(r"\s+", " ", texte)


def _motif(variantes: list[str]) -> re.Pattern[str]:
    choix = "|".join(re.escape(v) for v in sorted(variantes, key=len, reverse=True))
    # Les bornes évitent « java » dans « javascript » ou « c++ » coupé en « c ».
    return re.compile(rf"(?<![a-z0-9+#.])(?:{choix})(?![a-z0-9+#])")


_MOTIFS = {nom: _motif(variantes) for nom, variantes in LEXIQUE.items()}


def extraire_competences(texte: str) -> list[str]:
    """Compétences trouvées, dans leur ordre d'apparition."""
    propre = normaliser(texte)
    trouvees = []
    for nom, motif in _MOTIFS.items():
        trouvaille = motif.search(propre)
        if trouvaille:
            trouvees.append((trouvaille.start(), nom))
    return [nom for _, nom in sorted(trouvees)]


def contient(texte: str, competence: str) -> bool:
    motif = _MOTIFS.get(competence) or _motif([normaliser(competence)])
    return motif.search(normaliser(texte)) is not None
