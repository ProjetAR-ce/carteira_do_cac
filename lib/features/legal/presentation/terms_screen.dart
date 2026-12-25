import 'package:flutter/material.dart';
import '../data/legal_texts.dart';
import 'legal_document_view.dart';

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const LegalDocumentView(title: 'Termos de Uso', text: LegalTexts.terms);
}
