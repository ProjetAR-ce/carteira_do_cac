import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/responsive_body.dart';

/// Tela de leitura dos textos legais. Entende só o que eles usam: títulos
/// (`#`, `##`), listas (`- `) e negrito (`**`).
class LegalDocumentView extends StatelessWidget {
  final String title;
  final String text;

  const LegalDocumentView({super.key, required this.title, required this.text});

  @override
  Widget build(BuildContext context) {
    final lines = [
      for (final line in text.split('\n'))
        // O título principal já está na barra do topo.
        if (line.trim().isNotEmpty && !line.startsWith('# ')) line.trim(),
    ];
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(title),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: SafeArea(
        top: false,
        child: SelectionArea(
          child: ListView.builder(
            padding: responsivePadding(context, horizontal: 20, top: 20, bottom: 32),
            itemCount: lines.length,
            itemBuilder: (_, i) => LegalLine(lines[i]),
          ),
        ),
      ),
    );
  }
}

/// Uma linha de texto legal, já formatada.
class LegalLine extends StatelessWidget {
  final String line;
  const LegalLine(this.line, {super.key});

  static const _style = TextStyle(color: AppColors.textSecondary, fontSize: 15, height: 1.5);

  @override
  Widget build(BuildContext context) {
    if (line.startsWith('## ')) {
      return Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Semantics(
          header: true,
          child: Text(
            line.substring(3),
            style: const TextStyle(color: AppColors.textPrimary, fontSize: 17, fontWeight: FontWeight.w700),
          ),
        ),
      );
    }

    final isItem = line.startsWith('- ');
    final parts = (isItem ? line.substring(2) : line).split('**');
    final text = Text.rich(
      TextSpan(
        children: [
          for (final (i, part) in parts.indexed)
            TextSpan(
              text: part,
              style: i.isOdd
                  ? const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700)
                  : null,
            ),
        ],
      ),
      style: _style,
    );
    return Padding(
      padding: EdgeInsets.only(bottom: isItem ? 6 : 10),
      child: isItem
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(right: 10),
                  child: Text('•', style: TextStyle(color: AppColors.accent, fontSize: 15, height: 1.5)),
                ),
                Expanded(child: text),
              ],
            )
          : text,
    );
  }
}
