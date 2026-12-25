import 'package:flutter/material.dart';
import '../../legal/data/legal_texts.dart';
import '../../legal/presentation/legal_document_view.dart';

/// Política de privacidade embutida no app, para abrir sem internet.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const LegalDocumentView(title: 'Política de Privacidade', text: LegalTexts.privacy);
}
