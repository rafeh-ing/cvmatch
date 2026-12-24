import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../modeles.dart';

/// Erreur dont le message peut être affiché tel quel.
class ErreurApi implements Exception {
  const ErreurApi(this.message);

  final String message;
}

class Api {
  Api({http.Client? client}) : _client = client ?? http.Client();

  static const _cle = 'adresse_serveur';

  /// Modifiable à la compilation : flutter build apk --dart-define=API_URL=https://...
  static const adresseParDefaut = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://127.0.0.1:8000',
  );

  final http.Client _client;

  Future<String> adresse() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getString(_cle) ?? adresseParDefaut;
  }

  /// Une adresse vide rétablit celle par défaut.
  Future<void> changerAdresse(String valeur) async {
    final preferences = await SharedPreferences.getInstance();
    final propre = valeur.trim().replaceAll(RegExp(r'/+$'), '');
    if (propre.isEmpty) {
      await preferences.remove(_cle);
    } else {
      await preferences.setString(_cle, propre.contains('://') ? propre : 'http://$propre');
    }
  }

  Future<List<String>> competencesDuCv(FichierCv cv) async {
    final json = await _envoyer('/cv/competences', cv, const {});
    return (json['competences'] as List).cast<String>();
  }

  Future<Resultat> analyser(FichierCv cv, String offre) async =>
      Resultat.depuisJson(await _envoyer('/analyse', cv, {'offre': offre}));

  Future<Map<String, dynamic>> _envoyer(
    String chemin,
    FichierCv cv,
    Map<String, String> champs,
  ) async {
    final http.Response reponse;
    try {
      final requete = http.MultipartRequest('POST', Uri.parse('${await adresse()}$chemin'))
        ..fields.addAll(champs)
        ..files.add(http.MultipartFile.fromBytes('cv', cv.octets, filename: cv.nom));
      // Un hébergement gratuit peut mettre une minute à se réveiller.
      reponse = await _client
          .send(requete)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 100));
    } on TimeoutException {
      throw const ErreurApi('Le serveur met trop de temps à répondre. Réessayez.');
    } on Exception {
      // Réseau coupé, serveur arrêté ou adresse mal écrite.
      throw const ErreurApi('Serveur injoignable. Vérifiez votre connexion et son adresse.');
    }

    Object? corps;
    try {
      corps = jsonDecode(utf8.decode(reponse.bodyBytes));
    } on FormatException {
      corps = null;
    }
    if (reponse.statusCode == 200 && corps is Map<String, dynamic>) return corps;
    if (corps case {'detail': final String detail}) throw ErreurApi(detail);
    throw ErreurApi('Le serveur a répondu une erreur (${reponse.statusCode}).');
  }
}
