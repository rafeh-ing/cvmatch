import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../modeles.dart';
import '../theme.dart';

/// Écran 3 : ce que dit le CV aujourd'hui, et ce qu'il pourrait dire.
class EcranConseils extends StatelessWidget {
  const EcranConseils({super.key, required this.conseils});

  final List<Conseil> conseils;

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
                children: [
                  const EnTete('Avant et après'),
                  const SizedBox(height: 22),
                  for (final conseil in conseils) ...[_Carte(conseil), const SizedBox(height: 22)],
                  Text(
                    'Reprenez une proposition seulement si elle décrit ce que vous avez fait.',
                    style: textes.bodyMedium?.copyWith(color: Couleurs.secondaire),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: FilledButton(
                onPressed: () => Navigator.popUntil(context, (route) => route.isFirst),
                child: const Text('Nouvelle comparaison'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Carte extends StatelessWidget {
  const _Carte(this.conseil);

  final Conseil conseil;

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    final present = conseil.dansLeCv.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(conseil.competence, style: textes.titleMedium),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                color: Couleurs.cv,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Dans votre CV', style: textes.labelMedium),
                    Text(
                      present ? conseil.dansLeCv : 'Pas d’exemple relevé.',
                      style: textes.bodyLarge,
                    ),
                  ],
                ),
              ),
              Container(
                width: double.infinity,
                color: Couleurs.offre,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Proposition', style: textes.labelMedium?.copyWith(color: Colors.white)),
                    Text(
                      conseil.proposition,
                      style: textes.bodyLarge?.copyWith(color: Colors.white),
                    ),
                    TextButton(
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: conseil.proposition));
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(const SnackBar(content: Text('Texte copié.')));
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(48, 48),
                        textStyle: textes.labelMedium?.copyWith(
                          fontSize: 15,
                          decoration: TextDecoration.underline,
                          decorationColor: Colors.white,
                        ),
                      ),
                      child: const Text('Copier le texte'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
