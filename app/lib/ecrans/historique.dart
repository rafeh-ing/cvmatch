import 'package:material_ui/material_ui.dart';

import '../modeles.dart';
import '../services/historique.dart';
import '../theme.dart';
import 'comparaison.dart';

class EcranHistorique extends StatefulWidget {
  const EcranHistorique({super.key, required this.historique});

  final Historique historique;

  @override
  State<EcranHistorique> createState() => _EcranHistoriqueState();
}

class _EcranHistoriqueState extends State<EcranHistorique> {
  List<Analyse>? _analyses;
  bool _erreur = false;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    try {
      final analyses = await widget.historique.lister();
      if (mounted) setState(() => _analyses = analyses);
    } on Exception {
      if (mounted) setState(() => _erreur = true);
    }
  }

  Future<void> _supprimer(Analyse analyse) async {
    await widget.historique.supprimer(analyse.id!);
    await _charger();
  }

  static String _date(DateTime d) {
    String deux(int n) => n.toString().padLeft(2, '0');
    return '${deux(d.day)}/${deux(d.month)}/${d.year} à ${deux(d.hour)}:${deux(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    final analyses = _analyses;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          children: [
            const EnTete('Analyses récentes'),
            const SizedBox(height: 20),
            if (_erreur)
              Text("L'historique n'a pas pu être lu.", style: textes.bodyLarge)
            else if (analyses != null && analyses.isEmpty)
              Text('Vos comparaisons apparaîtront ici.', style: textes.bodyLarge),
            for (final a in analyses ?? const <Analyse>[])
              Container(
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: Couleurs.filet)),
                ),
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(builder: (_) => EcranComparaison(resultat: a.resultat)),
                  ),
                  leading: SizedBox(
                    width: 64,
                    child: Text(
                      '${a.resultat.score} %',
                      style: textes.titleMedium?.copyWith(color: Couleurs.offre),
                    ),
                  ),
                  title: Text(
                    a.titre,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textes.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    _date(a.date),
                    style: textes.bodyMedium?.copyWith(color: Couleurs.secondaire),
                  ),
                  trailing: IconButton(
                    tooltip: 'Supprimer',
                    color: Couleurs.secondaire,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _supprimer(a),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
