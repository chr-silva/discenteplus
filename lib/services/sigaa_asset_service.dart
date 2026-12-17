import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

// Serviço de pré-carregamento e cache em memória de scripts locais (assets)
// injetados na WebView para identificação de telas do SIGAA.

class SigaaAssetService {
  final Map<String, String> _assetCache = {};

  Future<void> preloadAssets() async {
    final jsPaths = [
      'assets/JS/sigaa_js_loader.js'
    ];

    // Carrega JS como texto puro
    for (final path in jsPaths) {
      try {
        _assetCache[path] = await rootBundle.loadString(path);
      } catch (e) {
        debugPrint("Aviso ao pré-carregar JS $path: $e");
      }
    }
  }

  String getAsset(String path) {
    return _assetCache[path] ?? '';
  }
}