import 'dart:typed_data';

class FichierCv {
  const FichierCv({required this.nom, required this.octets});

  final String nom;
  final Uint8List octets;
}

class Conseil {
  const Conseil({required this.competence, required this.dansLeCv, required this.proposition});

  factory Conseil.depuisJson(Map<String, dynamic> json) => Conseil(
    competence: json['competence'] as String,
    dansLeCv: json['dans_le_cv'] as String,
    proposition: json['proposition'] as String,
  );

  final String competence;

  /// Phrase actuelle du CV, vide si la compétence n'y figure pas.
  final String dansLeCv;
  final String proposition;

  Map<String, dynamic> versJson() => {
    'competence': competence,
    'dans_le_cv': dansLeCv,
    'proposition': proposition,
  };
}

class Resultat {
  const Resultat({
    required this.score,
    required this.presentes,
    required this.manquantes,
    required this.conseils,
  });

  factory Resultat.depuisJson(Map<String, dynamic> json) => Resultat(
    score: json['score'] as int,
    presentes: (json['presentes'] as List).cast<String>(),
    manquantes: (json['manquantes'] as List).cast<String>(),
    conseils: [
      for (final c in json['conseils'] as List) Conseil.depuisJson(c as Map<String, dynamic>),
    ],
  );

  final int score;
  final List<String> presentes;
  final List<String> manquantes;
  final List<Conseil> conseils;

  Map<String, dynamic> versJson() => {
    'score': score,
    'presentes': presentes,
    'manquantes': manquantes,
    'conseils': [for (final c in conseils) c.versJson()],
  };
}

class Analyse {
  const Analyse({this.id, required this.titre, required this.date, required this.resultat});

  final int? id;
  final String titre;
  final DateTime date;
  final Resultat resultat;
}

/// Début de l'offre, pour la reconnaître dans l'historique.
String titreDeLOffre(String offre) {
  final debut = offre.trim().split(RegExp(r'[\n.!?]')).first.trim();
  return debut.length <= 60 ? debut : '${debut.substring(0, 57).trimRight()}…';
}
