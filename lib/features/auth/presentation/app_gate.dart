import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';
import '../../legal/data/consent_service.dart';
import '../../legal/presentation/consent_screen.dart';
import '../data/auth_service.dart';
import 'lock_screen.dart';

/// Porteiro do app, por fora da navegação (fica no `builder` do MaterialApp):
///
/// 1. sem o aceite dos termos, o conteúdo nem é montado;
/// 2. ao voltar do segundo plano depois de [grace], cobre tudo com a tela de
///    bloqueio. A navegação continua viva por baixo, então câmera, galeria,
///    compartilhar ou um formulário pela metade não se perdem.
class AppGate extends StatefulWidget {
  const AppGate({
    super.key,
    required this.child,
    this.beforeOpen,
    this.onReady,
    this.grace = const Duration(seconds: 30),
    @visibleForTesting this.isAccepted,
  });

  final Widget child;

  /// Preparação que precisa terminar antes de qualquer tela do app. Uma falha
  /// aqui não impede a abertura.
  final Future<void> Function()? beforeOpen;

  /// Chamado uma vez, quando o app é liberado depois do aceite.
  final VoidCallback? onReady;
  final Duration grace;
  final Future<bool> Function()? isAccepted;

  @override
  State<AppGate> createState() => _AppGateState();
}

enum _Stage { loading, consent, open }

class _AppGateState extends State<AppGate> with WidgetsBindingObserver {
  final _overlayNavigator = GlobalKey<NavigatorState>();
  final _auth = AuthService.instance;

  _Stage _stage = _Stage.loading;
  bool _locked = false;
  DateTime? _hiddenAt;
  bool _childHandlesBack = false;

  bool get _covering => _stage == _Stage.consent || _locked;

  @override
  void initState() {
    super.initState();
    // Registrado antes do Router (que é filho): com a cobertura na tela, o
    // botão voltar é tratado aqui e não mexe na navegação de baixo.
    WidgetsBinding.instance.addObserver(this);
    _auth.authSuccesses.addListener(_unlock);
    _prepare();
  }

  @override
  void dispose() {
    _auth.authSuccesses.removeListener(_unlock);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _prepare() async {
    try {
      await widget.beforeOpen?.call();
    } catch (e) {
      debugPrint('Falha na preparação da abertura: $e');
    }
    var accepted = false;
    try {
      accepted = await (widget.isAccepted ?? ConsentService.instance.isAccepted)();
    } catch (e) {
      debugPrint('Falha ao ler o aceite dos termos: $e');
    }
    if (!mounted) return;
    if (accepted) {
      _open();
    } else {
      setState(() => _stage = _Stage.consent);
      SystemNavigator.setFrameworkHandlesBack(true);
    }
  }

  void _open() {
    if (!mounted || _stage == _Stage.open) return;
    setState(() => _stage = _Stage.open);
    SystemNavigator.setFrameworkHandlesBack(_childHandlesBack);
    widget.onReady?.call();
  }

  // ---------- Bloqueio ao voltar ----------

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        // `inactive` fica de fora: é o estado durante o Face ID, a central de
        // notificações e os pedidos de permissão.
        _hiddenAt ??= _auth.clock();
      case AppLifecycleState.resumed:
        final since = _hiddenAt;
        _hiddenAt = null;
        if (since != null) _lockIfDue(since);
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        break;
    }
  }

  void _lockIfDue(DateTime since) {
    if (_locked || _stage != _Stage.open) return;
    if (!_auth.sessionUnlocked || !_auth.isProtectedCached) return;
    // O próprio pedido de senha do celular pode mandar o app para segundo
    // plano; se ele acabou de dar certo, trancar de novo viraria um laço.
    final success = _auth.lastSuccess;
    if (success != null && !success.isBefore(since)) return;
    final away = _auth.clock().difference(since);
    // Negativo = o relógio do celular foi atrasado; na dúvida, tranca.
    if (!away.isNegative && away < widget.grace) return;

    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _locked = true);
    SystemNavigator.setFrameworkHandlesBack(true);
  }

  void _unlock() {
    if (!mounted || !_locked) return;
    setState(() => _locked = false);
    SystemNavigator.setFrameworkHandlesBack(_childHandlesBack);
  }

  // ---------- Botão voltar com a cobertura na tela ----------

  Future<void> _popOverlay() async {
    final handled = await _overlayNavigator.currentState?.maybePop() ?? false;
    if (!handled) unawaited(SystemNavigator.pop());
  }

  @override
  Future<bool> didPopRoute() async {
    if (!_covering) return false;
    await _popOverlay();
    return true;
  }

  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) => _covering;

  @override
  void handleCommitBackGesture() {
    if (_covering) _popOverlay();
  }

  bool _onChildNavigation(NavigationNotification notification) {
    _childHandlesBack = notification.canHandlePop;
    return _covering;
  }

  Widget _overlay(Widget screen) {
    return NotificationListener<NavigationNotification>(
      onNotification: (_) => true,
      child: HeroControllerScope.none(
        child: Navigator(
          key: _overlayNavigator,
          onGenerateRoute: (_) => MaterialPageRoute<void>(builder: (_) => screen),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_stage == _Stage.loading) {
      return const ColoredBox(color: AppColors.background, child: SizedBox.expand());
    }
    if (_stage == _Stage.consent) {
      return _overlay(ConsentScreen(onAccepted: _open));
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(
          excluding: _locked,
          child: ExcludeFocus(
            excluding: _locked,
            child: NotificationListener<NavigationNotification>(
              onNotification: _onChildNavigation,
              child: widget.child,
            ),
          ),
        ),
        if (_locked) _overlay(LockScreen(onUnlocked: _unlock)),
      ],
    );
  }
}
