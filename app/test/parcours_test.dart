import 'dart:convert';
import 'dart:io';

import 'package:cvmatch/main.dart';
import 'package:cvmatch/modeles.dart';
import 'package:cvmatch/services/api.dart';
import 'package:cvmatch/services/historique.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const offre =
    'Développeur mobile Flutter. Vous maîtrisez Flutter, Dart, Git, les API REST, Firebase et SQL. '
    'Vous écrivez des tests unitaires et connaissez la CI/CD.';

const resultat = Resultat(
  score: 75,
  presentes: ['Flutter', 'Dart', 'Git', 'API REST', 'Firebase', 'SQL'],
  manquantes: ['Tests unitaires', 'CI/CD'],
  conseils: [
    Conseil(
      competence: 'Tests unitaires',
      dansLeCv: "Développement d'une application de gestion de tâches.",
      proposition: "Si vous l'avez pratiqué, précisez l'outil et ce que vous avez testé.",
    ),
    Conseil(
      competence: 'CI/CD',
      dansLeCv: '',
      proposition: 'Automatisez vos tests avec GitHub Actions.',
    ),
  ],
);

http.Response json(Object corps, [int code = 200]) => http.Response.bytes(
  utf8.encode(jsonEncode(corps)),
  code,
  headers: {'content-type': 'application/json'},
);

Api apiFactice() => Api(
  client: MockClient((requete) async {
    if (requete.url.path == '/analyse') return json(resultat.versJson());
    return json({
      'competences': [...resultat.presentes, 'Figma', 'Java', 'Python', 'Docker'],
    });
  }),
);

class HistoriqueEnMemoire extends Historique {
  final analyses = <Analyse>[];

  @override
  Future<void> ajouter(Analyse a) async => analyses.insert(
    0,
    Analyse(
      id: analyses.length,
      titre: a.titre,
      date: DateTime(2026, 12, 24, 9, 5),
      resultat: a.resultat,
    ),
  );

  @override
  Future<List<Analyse>> lister() async => [...analyses];

  @override
  Future<void> supprimer(int id) async => analyses.removeWhere((a) => a.id == id);
}

final cv = FichierCv(nom: 'mon_cv.pdf', octets: Uint8List.fromList([1, 2, 3]));

Future<void> capture(WidgetTester tester, String nom) async {
  if (!Platform.environment.containsKey('CAPTURES')) return;
  await expectLater(find.byType(MaterialApp), matchesGoldenFile('captures/$nom.png'));
}

void main() {
  setUpAll(() async {
    final police = FontLoader('Bricolage Grotesque');
    for (final graisse in [400, 500, 700, 800]) {
      police.addFont(rootBundle.load('polices/BricolageGrotesque-$graisse.ttf'));
    }
    await police.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<HistoriqueEnMemoire> lancer(WidgetTester tester, {Api? api}) async {
    tester.view
      ..physicalSize = const Size(390 * 2, 844 * 2)
      ..devicePixelRatio = 2
      ..padding = const FakeViewPadding(top: 64);
    addTearDown(tester.view.reset);
    final historique = HistoriqueEnMemoire();
    await tester.pumpWidget(
      CvMatch(api: api ?? apiFactice(), historique: historique, choisirCv: () async => cv),
    );
    await tester.pumpAndSettle();
    return historique;
  }

  testWidgets('import, comparaison, conseils puis historique', (tester) async {
    final historique = await lancer(tester);
    await capture(tester, '0-vide');

    await tester.tap(find.text('Choisir un PDF'));
    await tester.pumpAndSettle();
    expect(find.text('10 compétences trouvées'), findsOneWidget);
    expect(find.text('+ 2 autres'), findsOneWidget);

    await tester.enterText(find.byType(TextField), offre);
    await tester.pumpAndSettle();
    await capture(tester, '1-import');

    await tester.tap(find.text('Comparer'));
    await tester.pumpAndSettle();
    expect(find.text('6 compétences sur 8'), findsOneWidget);
    expect(historique.analyses.single.titre, 'Développeur mobile Flutter');
    await capture(tester, '2-comparaison');

    await tester.tap(find.text('Améliorer mon CV'));
    await tester.pumpAndSettle();
    expect(find.text('Copier le texte'), findsNWidgets(2));
    await capture(tester, '3-conseils');

    await tester.tap(find.text('Nouvelle comparaison'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Analyses récentes'));
    await tester.pumpAndSettle();
    expect(find.text('75 %'), findsOneWidget);
    await capture(tester, '4-historique');

    await tester.tap(find.byTooltip('Supprimer'));
    await tester.pumpAndSettle();
    expect(find.text('Vos comparaisons apparaîtront ici.'), findsOneWidget);
  });

  testWidgets('petit écran et texte agrandi : rien ne déborde', (tester) async {
    await lancer(tester);
    tester.view.physicalSize = const Size(320 * 2, 568 * 2);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choisir un PDF'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(TextField));
    await tester.enterText(find.byType(TextField), offre);
    await tester.ensureVisible(find.text('Comparer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Comparer'));
    await tester.pumpAndSettle();
    expect(find.text('Améliorer mon CV'), findsOneWidget);
    await tester.tap(find.text('Améliorer mon CV'));
    await tester.pumpAndSettle();
    expect(find.text('Avant et après'), findsOneWidget);
  });

  testWidgets("sans CV ou sans offre, l'app explique quoi faire", (tester) async {
    await lancer(tester);
    await tester.tap(find.text('Comparer'));
    await tester.pumpAndSettle();
    expect(find.text("Choisissez d'abord votre CV en PDF."), findsOneWidget);
  });

  testWidgets('serveur arrêté : message, puis nouvel essai possible', (tester) async {
    await lancer(
      tester,
      api: Api(client: MockClient((_) async => throw http.ClientException('refus'))),
    );
    await tester.tap(find.text('Choisir un PDF'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Serveur injoignable'), findsOneWidget);
    expect(find.text('Relancer la lecture du CV'), findsOneWidget);
  });

  test("le message d'erreur du serveur est repris", () async {
    final api = Api(client: MockClient((_) async => json({'detail': 'PDF illisible.'}, 422)));
    await expectLater(
      api.analyser(cv, offre),
      throwsA(isA<ErreurApi>().having((e) => e.message, 'message', 'PDF illisible.')),
    );
  });

  test("l'adresse du serveur est complétée et mémorisée", () async {
    final api = Api();
    expect(await api.adresse(), Api.adresseParDefaut);
    await api.changerAdresse(' 192.168.1.20:8000/ ');
    expect(await api.adresse(), 'http://192.168.1.20:8000');
    await api.changerAdresse('');
    expect(await api.adresse(), Api.adresseParDefaut);
  });

  test('historique SQLite : ajout, lecture, suppression', () async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final dossier = await Directory.systemTemp.createTemp();
    await databaseFactory.setDatabasesPath(dossier.path);
    final historique = Historique();
    await historique.ajouter(Analyse(titre: 'Offre', date: DateTime(2026), resultat: resultat));
    final lues = await historique.lister();
    expect(lues.single.resultat.versJson(), resultat.versJson());
    await historique.supprimer(lues.single.id!);
    expect(await historique.lister(), isEmpty);
  });

  // Lancé seulement si un vrai serveur tourne : SERVEUR=http://127.0.0.1:8000 CV=chemin.pdf
  final serveur = Platform.environment['SERVEUR'];
  test('vrai serveur', () async {
    HttpOverrides.global = null;
    final api = Api();
    await api.changerAdresse(serveur!);
    final fichier = FichierCv(
      nom: 'cv.pdf',
      octets: await File(Platform.environment['CV']!).readAsBytes(),
    );
    expect(await api.competencesDuCv(fichier), isNotEmpty);
    final r = await api.analyser(fichier, offre);
    expect(r.presentes.length + r.manquantes.length, 8);
    expect(r.conseils, isNotEmpty);
  }, skip: serveur == null);
}
