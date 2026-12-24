import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../modeles.dart';

/// Analyses gardées sur le téléphone (SQLite). Le CV lui-même n'est pas enregistré.
class Historique {
  Database? _base;

  Future<Database> _ouvrir() async => _base ??= await openDatabase(
    p.join(await getDatabasesPath(), 'cvmatch.db'),
    version: 1,
    onCreate: (base, _) => base.execute('''
      CREATE TABLE analyses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        titre TEXT NOT NULL,
        date INTEGER NOT NULL,
        resultat TEXT NOT NULL
      )'''),
  );

  Future<void> ajouter(Analyse analyse) async {
    final base = await _ouvrir();
    await base.insert('analyses', {
      'titre': analyse.titre,
      'date': analyse.date.millisecondsSinceEpoch,
      'resultat': jsonEncode(analyse.resultat.versJson()),
    });
  }

  Future<List<Analyse>> lister() async {
    final base = await _ouvrir();
    final lignes = await base.query('analyses', orderBy: 'date DESC');
    return [
      for (final l in lignes)
        Analyse(
          id: l['id'] as int,
          titre: l['titre'] as String,
          date: DateTime.fromMillisecondsSinceEpoch(l['date'] as int),
          resultat: Resultat.depuisJson(
            jsonDecode(l['resultat'] as String) as Map<String, dynamic>,
          ),
        ),
    ];
  }

  Future<void> supprimer(int id) async {
    final base = await _ouvrir();
    await base.delete('analyses', where: 'id = ?', whereArgs: [id]);
  }
}
