import 'ios_pwa_detector_stub.dart'
    if (dart.library.js_interop) 'ios_pwa_detector_web.dart' as impl;

/// Informa se o app está aberto no navegador de um iPhone/iPad (Web)
/// ainda fora do modo "Adicionar à Tela de Início" (standalone).
bool get shouldShowIosInstallHint => impl.shouldShowIosInstallHintImpl;
