import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'ecrans/import.dart';
import 'modeles.dart';
import 'services/api.dart';
import 'services/historique.dart';
import 'theme.dart';

void main() {
  runApp(CvMatch(api: Api(), historique: Historique(), choisirCv: choisirPdf));
}

/// Ouvre le sélecteur de fichiers d'Android. Null si l'utilisateur annule.
Future<FichierCv?> choisirPdf() async {
  final fichier = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['pdf']);
  if (fichier == null) return null;
  return FichierCv(nom: fichier.name, octets: await fichier.readAsBytes());
}

class CvMatch extends StatelessWidget {
  const CvMatch({super.key, required this.api, required this.historique, required this.choisirCv});

  final Api api;
  final Historique historique;
  final Future<FichierCv?> Function() choisirCv;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CVMatch',
      debugShowCheckedModeBanner: false,
      theme: themeCvMatch(),
      home: EcranImport(api: api, historique: historique, choisirCv: choisirCv),
    );
  }
}
