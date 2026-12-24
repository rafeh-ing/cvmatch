import 'package:material_ui/material_ui.dart';

/// Une couleur par document : jaune pour le CV, bleu pour l'offre.
abstract final class Couleurs {
  static const cv = Color(0xFFFFBB4E);
  static const offre = Color(0xFF0061C8);
  static const offreFonce = Color(0xFF0052AB);
  static const encre = Color(0xFF0A2342);
  static const secondaire = Color(0xFF44566E);
  static const filet = Color(0xFFD3DFEE);
  static const fondBouton = Color(0xFFE8F1FB);
}

ThemeData themeCvMatch() {
  return ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: Couleurs.offre,
      primary: Couleurs.offre,
      onSurface: Couleurs.encre,
      surface: Colors.white,
    ),
    scaffoldBackgroundColor: Colors.white,
    fontFamily: 'Bricolage Grotesque',
    textTheme: const TextTheme(
      displaySmall: TextStyle(
        letterSpacing: 0,
        fontSize: 34,
        height: 1.1,
        fontWeight: FontWeight.w800,
      ),
      headlineSmall: TextStyle(
        letterSpacing: 0,
        fontSize: 24,
        height: 1.2,
        fontWeight: FontWeight.w800,
      ),
      titleMedium: TextStyle(
        letterSpacing: 0,
        fontSize: 19,
        height: 1.3,
        fontWeight: FontWeight.w800,
      ),
      bodyLarge: TextStyle(letterSpacing: 0, fontSize: 16, height: 1.45),
      bodyMedium: TextStyle(letterSpacing: 0, fontSize: 15, height: 1.45),
      labelMedium: TextStyle(
        letterSpacing: 0,
        fontSize: 14,
        height: 1.4,
        fontWeight: FontWeight.w700,
      ),
    ).apply(bodyColor: Couleurs.encre, displayColor: Couleurs.encre),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontFamily: 'Bricolage Grotesque',
          fontSize: 17,
          letterSpacing: 0,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );
}

/// Titre d'écran avec bouton retour.
class EnTete extends StatelessWidget {
  const EnTete(this.titre, {super.key});

  final String titre;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          onPressed: () => Navigator.pop(context),
          tooltip: 'Retour',
          style: IconButton.styleFrom(
            backgroundColor: Couleurs.fondBouton,
            foregroundColor: Couleurs.encre,
            minimumSize: const Size(48, 48),
          ),
          icon: const Icon(Icons.chevron_left),
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(titre, style: Theme.of(context).textTheme.headlineSmall)),
      ],
    );
  }
}
