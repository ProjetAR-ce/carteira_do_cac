import 'dart:async';
import 'package:flutter/material.dart';
import '../data/support_service.dart';
import 'support_screen.dart';

/// Entrada para a tela de apoio. Só ocupa espaço quando a loja devolve os
/// produtos; sem internet, sem produto cadastrado ou fora da loja, some.
///
/// [builder] desenha o item no estilo de quem usa (Sobre, menu lateral).
class SupportEntry extends StatefulWidget {
  static const label = 'Apoiar o app';

  final Widget Function(BuildContext context, VoidCallback open) builder;

  /// Troca a loja nos testes.
  final SupportService? service;

  const SupportEntry({super.key, required this.builder, this.service});

  @override
  State<SupportEntry> createState() => _SupportEntryState();
}

class _SupportEntryState extends State<SupportEntry> {
  SupportService get _service => widget.service ?? SupportService.instance;

  @override
  void initState() {
    super.initState();
    unawaited(_service.start());
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _service,
        builder: (context, _) => _service.products.isEmpty
            ? const SizedBox.shrink()
            : widget.builder(
                context,
                () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => SupportScreen(service: widget.service)),
                ),
              ),
      );
}
