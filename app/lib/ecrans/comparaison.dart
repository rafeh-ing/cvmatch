import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../modeles.dart';
import '../theme.dart';
import 'conseils.dart';

/// Écran 2 : le score, puis chaque compétence côté CV et côté offre.
class EcranComparaison extends StatelessWidget {
  const EcranComparaison({super.key, required this.resultat});

  final Resultat resultat;

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    final total = resultat.presentes.length + resultat.manquantes.length;
    final legende = textes.labelMedium?.copyWith(color: Couleurs.secondaire);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
                children: [
                  const EnTete('Ce qui se recoupe'),
                  const SizedBox(height: 16),
                  Semantics(
                    label: 'Score de correspondance : ${resultat.score} %',
                    child: ExcludeSemantics(
                      child: AspectRatio(
                        aspectRatio: 308 / 200,
                        child: CustomPaint(
                          painter: _Recoupement(resultat.score, textes.titleMedium!),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _Ligne(
                    nom: Text(
                      '${resultat.presentes.length} ${resultat.presentes.length > 1 ? 'compétences' : 'compétence'} sur $total',
                      style: legende,
                    ),
                    cv: Text('CV', style: legende),
                    offre: Text('Offre', style: legende),
                  ),
                  for (final nom in resultat.manquantes) _competence(textes, nom, presente: false),
                  for (final nom in resultat.presentes) _competence(textes, nom, presente: true),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: FilledButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => EcranConseils(conseils: resultat.conseils),
                  ),
                ),
                child: const Text('Améliorer mon CV'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _competence(TextTheme textes, String nom, {required bool presente}) => DecoratedBox(
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: Couleurs.filet)),
    ),
    child: _Ligne(
      nom: Text(
        nom,
        style: textes.bodyLarge?.copyWith(fontWeight: presente ? FontWeight.w500 : FontWeight.w800),
      ),
      cv: _Pastille(
        couleur: presente ? Couleurs.cv : null,
        coche: Couleurs.encre,
        description: presente ? 'dans le CV' : 'absente du CV',
      ),
      offre: const _Pastille(
        couleur: Couleurs.offre,
        coche: Colors.white,
        description: "demandée par l'offre",
      ),
    ),
  );
}

class _Ligne extends StatelessWidget {
  const _Ligne({required this.nom, required this.cv, required this.offre});

  final Widget nom, cv, offre;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Expanded(child: nom),
            SizedBox(width: 56, child: Center(child: cv)),
            SizedBox(width: 56, child: Center(child: offre)),
          ],
        ),
      ),
    );
  }
}

class _Pastille extends StatelessWidget {
  const _Pastille({required this.couleur, required this.coche, required this.description});

  /// Null : compétence absente, dessinée comme un cercle vide.
  final Color? couleur;
  final Color coche;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: description,
      child: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: couleur,
          border: couleur == null ? Border.all(color: const Color(0xFF6B7F99), width: 2) : null,
        ),
        child: couleur == null ? null : Icon(Icons.check, size: 17, color: coche),
      ),
    );
  }
}

/// Deux cercles qui se croisent, avec le score au milieu.
class _Recoupement extends CustomPainter {
  _Recoupement(this.score, this.style);

  final int score;
  final TextStyle style;

  @override
  void paint(Canvas toile, Size taille) {
    final rayon = min(taille.height / 2, taille.width / 3.08);
    final centre = taille.center(Offset.zero);
    final gauche = Path()
      ..addOval(Rect.fromCircle(center: centre.translate(-rayon * .54, 0), radius: rayon));
    final droite = Path()
      ..addOval(Rect.fromCircle(center: centre.translate(rayon * .54, 0), radius: rayon));
    toile
      ..drawPath(gauche, Paint()..color = Couleurs.cv)
      ..drawPath(droite, Paint()..color = Couleurs.offre)
      ..drawPath(
        Path.combine(PathOperation.intersect, gauche, droite),
        Paint()..color = Couleurs.encre,
      );
    _ecrire(toile, '$score %', centre, rayon * .31, Colors.white);
    _ecrire(toile, 'CV', centre.translate(-rayon * 1.02, 0), rayon * .19, Couleurs.encre);
    _ecrire(toile, 'Offre', centre.translate(rayon * 1.02, 0), rayon * .19, Colors.white);
  }

  void _ecrire(Canvas toile, String texte, Offset centre, double corps, Color couleur) {
    final peintre = TextPainter(
      text: TextSpan(
        text: texte,
        style: style.copyWith(fontSize: corps, color: couleur, height: 1),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    peintre.paint(toile, centre - Offset(peintre.width / 2, peintre.height / 2));
  }

  @override
  bool shouldRepaint(_Recoupement ancien) => ancien.score != score;
}
