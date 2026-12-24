import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../modeles.dart';
import '../services/api.dart';
import '../services/historique.dart';
import '../theme.dart';
import 'comparaison.dart';
import 'historique.dart';

/// Écran 1 : le CV en haut (jaune), l'offre en bas (bleu).
class EcranImport extends StatefulWidget {
  const EcranImport({
    super.key,
    required this.api,
    required this.historique,
    required this.choisirCv,
  });

  final Api api;
  final Historique historique;
  final Future<FichierCv?> Function() choisirCv;

  @override
  State<EcranImport> createState() => _EcranImportState();
}

class _EcranImportState extends State<EcranImport> {
  static const _chipsVisibles = 8;

  final _offre = TextEditingController();
  FichierCv? _cv;
  List<String>? _competences;
  bool _lecture = false;
  bool _comparaison = false;
  bool _toutAfficher = false;

  @override
  void dispose() {
    _offre.dispose();
    super.dispose();
  }

  void _message(String texte) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texte), backgroundColor: Couleurs.encre));
  }

  Future<void> _choisirCv() async {
    final FichierCv? cv;
    try {
      cv = await widget.choisirCv();
    } on Exception {
      return _message("Ce fichier n'a pas pu être ouvert.");
    }
    if (cv == null || !mounted) return;
    setState(() {
      _cv = cv;
      _competences = null;
      _toutAfficher = false;
    });
    await _lireCv(cv);
  }

  Future<void> _lireCv(FichierCv cv) async {
    setState(() => _lecture = true);
    try {
      final competences = await widget.api.competencesDuCv(cv);
      if (mounted) setState(() => _competences = competences);
    } on ErreurApi catch (e) {
      _message(e.message);
    } finally {
      if (mounted) setState(() => _lecture = false);
    }
  }

  Future<void> _comparer() async {
    FocusScope.of(context).unfocus();
    final cv = _cv;
    final offre = _offre.text.trim();
    if (cv == null) return _message("Choisissez d'abord votre CV en PDF.");
    if (offre.length < 30) return _message("Collez le texte complet de l'offre.");

    setState(() => _comparaison = true);
    try {
      final resultat = await widget.api.analyser(cv, offre);
      final analyse = Analyse(
        titre: titreDeLOffre(offre),
        date: DateTime.now(),
        resultat: resultat,
      );
      try {
        await widget.historique.ajouter(analyse);
      } on Exception {
        _message("Le résultat n'a pas pu être ajouté à l'historique.");
      }
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => EcranComparaison(resultat: resultat)),
      );
    } on ErreurApi catch (e) {
      _message(e.message);
    } finally {
      if (mounted) setState(() => _comparaison = false);
    }
  }

  Future<void> _reglerServeur() async {
    final champ = TextEditingController(text: await widget.api.adresse());
    if (!mounted) return;
    final adresse = await showDialog<String>(
      context: context,
      builder: (contexte) => AlertDialog(
        title: const Text('Serveur d’analyse'),
        content: TextField(
          controller: champ,
          keyboardType: TextInputType.url,
          autocorrect: false,
          decoration: const InputDecoration(
            labelText: 'Adresse',
            helperText: 'Laissez vide pour l’adresse par défaut.',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(contexte), child: const Text('Annuler')),
          TextButton(
            onPressed: () => Navigator.pop(contexte, champ.text),
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
    if (adresse != null) await widget.api.changerAdresse(adresse);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Couleurs.offre,
        body: LayoutBuilder(
          builder: (context, taille) => SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: Column(
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(minHeight: (taille.maxHeight * 0.45).roundToDouble()),
                  child: _zoneCv(),
                ),
                _boutonComparer(),
                _zoneOffre(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _zoneCv() {
    final textes = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      color: Couleurs.cv,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 12, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text('Votre CV', style: textes.displaySmall)),
                  IconButton(
                    tooltip: 'Analyses récentes',
                    color: Couleurs.encre,
                    icon: const Icon(Icons.history),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => EcranHistorique(historique: widget.historique),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Serveur d’analyse',
                    color: Couleurs.encre,
                    icon: const Icon(Icons.settings_outlined),
                    onPressed: _reglerServeur,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: _cv == null ? _cvVide(textes) : _cvChoisi(textes, _cv!),
              ),
            ],
          ),
        ),
      ),
    );
  }

  ButtonStyle get _styleContour => OutlinedButton.styleFrom(
    foregroundColor: Couleurs.encre,
    side: const BorderSide(color: Couleurs.encre, width: 1.5),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    minimumSize: const Size(48, 48),
    textStyle: Theme.of(context).textTheme.labelMedium?.copyWith(fontSize: 15),
  );

  Widget _cvVide(TextTheme textes) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Importez votre CV au format PDF pour en extraire les compétences.',
        style: textes.bodyLarge,
      ),
      const SizedBox(height: 20),
      OutlinedButton.icon(
        onPressed: _choisirCv,
        style: _styleContour,
        icon: const Icon(Icons.upload_file),
        label: const Text('Choisir un PDF'),
      ),
    ],
  );

  Widget _cvChoisi(TextTheme textes, FichierCv cv) {
    final competences = _competences;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.description_outlined),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                cv.nom,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textes.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
              ),
            ),
            const SizedBox(width: 10),
            OutlinedButton(
              onPressed: _lecture || _comparaison ? null : _choisirCv,
              style: _styleContour,
              child: const Text('Changer'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (_lecture)
          Text('Lecture du CV…', style: textes.bodyLarge)
        else if (competences == null)
          TextButton.icon(
            onPressed: () => _lireCv(cv),
            style: TextButton.styleFrom(foregroundColor: Couleurs.encre, padding: EdgeInsets.zero),
            icon: const Icon(Icons.refresh),
            label: const Text('Relancer la lecture du CV'),
          )
        else ...[
          Text(switch (competences.length) {
            0 => 'Aucune compétence reconnue',
            1 => '1 compétence trouvée',
            final n => '$n compétences trouvées',
          }, style: textes.labelMedium?.copyWith(fontSize: 16)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in _toutAfficher ? competences : competences.take(_chipsVisibles))
                _Etiquette(c),
              if (competences.length > _chipsVisibles)
                InkWell(
                  onTap: () => setState(() => _toutAfficher = !_toutAfficher),
                  child: _Etiquette(
                    _toutAfficher ? 'Réduire' : '+ ${competences.length - _chipsVisibles} autres',
                    plein: true,
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  /// Bouton à cheval sur les deux couleurs.
  Widget _boutonComparer() => SizedBox(
    height: 64,
    child: Stack(
      alignment: Alignment.center,
      children: [
        const Column(
          children: [
            Expanded(
              child: ColoredBox(color: Couleurs.cv, child: SizedBox.expand()),
            ),
            Expanded(
              child: ColoredBox(color: Couleurs.offre, child: SizedBox.expand()),
            ),
          ],
        ),
        FilledButton(
          onPressed: _comparaison ? null : _comparer,
          style: FilledButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: Couleurs.encre,
            disabledBackgroundColor: Colors.white,
            disabledForegroundColor: Couleurs.encre,
            minimumSize: const Size(190, 64),
            textStyle: Theme.of(context).textTheme.titleMedium,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_comparaison ? 'Analyse en cours' : 'Comparer'),
              const SizedBox(width: 10),
              if (_comparaison)
                const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2.5, color: Couleurs.encre),
                )
              else
                const Icon(Icons.arrow_downward),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _zoneOffre() {
    final textes = Theme.of(context).textTheme;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("L'offre", style: textes.displaySmall?.copyWith(color: Colors.white)),
            const SizedBox(height: 14),
            TextField(
              controller: _offre,
              minLines: 9,
              maxLines: 9,
              cursorColor: Colors.white,
              style: textes.bodyLarge?.copyWith(color: Colors.white),
              decoration: InputDecoration(
                filled: true,
                fillColor: Couleurs.offreFonce,
                hintText: "Collez ici le texte de l'offre d'emploi",
                hintStyle: textes.bodyLarge?.copyWith(color: const Color(0xFFD6E6FA)),
                contentPadding: const EdgeInsets.all(16),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Colors.white, width: 2),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Etiquette extends StatelessWidget {
  const _Etiquette(this.texte, {this.plein = false});

  final String texte;
  final bool plein;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: plein ? Couleurs.encre : null,
        border: Border.all(color: Couleurs.encre, width: 1.5),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        texte,
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: plein ? Colors.white : Couleurs.encre),
      ),
    );
  }
}
