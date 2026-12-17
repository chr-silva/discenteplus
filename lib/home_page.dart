// Orquestrador principal da arquitetura híbrida (WebView oculta + UI Nativa).
// Mantém a sessão oficial do SIGAA na WebView, identifica a página carregada via
// `sigaa_js_loader.js`, extrai apenas o HTML necessário, executa o parsing em
// isolate (`compute`) e renderiza a respectiva tela Flutter por cima.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:discente_plus/widgets/offline.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import 'services/notification_service.dart';
import 'services/sigaa_asset_service.dart';
import 'pages/settings_page.dart';
import 'widgets/sigaa_erro_servidor_view.dart';
import 'widgets/sigaa_svg_icon.dart';

// Parsers
import 'parsers/comprovante_matricula_parser.dart';
import 'parsers/discente_parser.dart';
import 'parsers/forum_parser.dart';
import 'parsers/frequencia_detalhada_parser.dart';
import 'parsers/login_parser.dart';
import 'parsers/notas_parser.dart';
import 'parsers/participantes_parser.dart';
import 'parsers/perfil_parser.dart';
import 'parsers/turma_virtual_parser.dart';

// Telas Nativas
import 'pages/comprovante_matricula_page.dart';
import 'pages/discente_page.dart';
import 'pages/forum_pages.dart';
import 'pages/frequencia_detalhada_page.dart';
import 'pages/login_page.dart';
import 'pages/notas_page.dart';
import 'pages/participantes_page.dart';
import 'pages/perfil_page.dart';
import 'pages/turma_virtual_page.dart';

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  WebViewController? _controller;
  Widget? _nativeView;

  bool _isLoading = true;
  bool _isServerOff = false;
  bool _isOffline = false;
  bool _isReloading = false;

  // Controle de sequência e histórico para navegação segura sem voltar ao Login
  int _pageSeq = 0;
  String _currentPageType = 'login';
  String _previousPageType = '';
  final List<String> _pageStack = [];
  bool _isAuthenticated = false;
  bool _isLoggingOut = false;
  bool _indoParaTrasViaGoBack = false;
  bool _tentandoRecuperarPortal = false;

  final _storage = const FlutterSecureStorage();
  final SigaaAssetService _assetService = SigaaAssetService();

  Timer? _reloadTimeoutTimer;
  int _unmappedRetries = 0;
  static const int _maxUnmappedRetries = 3;

  late StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;

  @override
  void initState() {
    super.initState();
    _initNetworkListener();
    NotificationService.initForegroundListener(context);
    _initApp();
  }

  @override
  void dispose() {
    NotificationService.dispose();
    _reloadTimeoutTimer?.cancel();
    _connectivitySubscription.cancel();
    super.dispose();
  }

  void _initNetworkListener() {
    _connectivitySubscription = Connectivity()
        .onConnectivityChanged
        .listen((List<ConnectivityResult> results) {
      final bool hasConnection = !results.contains(ConnectivityResult.none);
      if (!mounted) return;

      setState(() {
        if (!hasConnection) {
          _isOffline = true;
          _isLoading = false;
        } else if (_isOffline && !_isReloading) {
          _isReloading = true;
          _isOffline = false;
          _isLoading = true;

          _controller?.loadRequest(
            Uri.parse('https://sigaa.ifpa.edu.br/sigaa/verPortalDiscente.do'),
          );
          _startReloadTimeout();
        }
      });
    });
  }

  void _startReloadTimeout() {
    _reloadTimeoutTimer?.cancel();
    _reloadTimeoutTimer = Timer(const Duration(seconds: 12), () {
      if (mounted) {
        setState(() {
          _isReloading = false;
          _isLoading = false;
        });
      }
    });
  }

  Future<void> _initApp() async {
    final connectivityResult = await Connectivity().checkConnectivity();
    if (connectivityResult.contains(ConnectivityResult.none)) {
      if (mounted) {
        setState(() {
          _isOffline = true;
          _isLoading = false;
        });
      }
      return;
    }

    await _assetService.preloadAssets();

    if (mounted) {
      _initWebViewController();
    }
  }

  void _initWebViewController() {
    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..enableZoom(false)
      ..addJavaScriptChannel(
        'FlutterUI',
        onMessageReceived: (JavaScriptMessage message) async {
          await _handleJavaScriptMessage(message.message);
        },
      )
      ..setBackgroundColor(const Color(0xFFF6F7FB))
      ..setUserAgent(
        "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36",
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onWebResourceError: (WebResourceError error) {
            final isNetworkError =
                error.description.contains('net::ERR_INTERNET_DISCONNECTED') ||
                error.description.contains('net::ERR_NAME_NOT_RESOLVED') ||
                error.description.contains('net::ERR_CONNECTION_TIMED_OUT') ||
                error.description.contains('net::ERR_ADDRESS_UNREACHABLE') ||
                error.description.contains('net::ERR_NETWORK_CHANGED');

            if (isNetworkError && !_isReloading && mounted) {
              setState(() {
                _isOffline = true;
                _isLoading = false;
              });
            }
          },
          onPageStarted: (String url) {
            _pageSeq++;
            if (mounted && !_isLoading) {
              setState(() => _isLoading = true);
            }
          },
          onNavigationRequest: (NavigationRequest request) async {
            final String url = request.url.toLowerCase();
            if (url.contains('sigaa.ifpa.edu.br')) {
              if (_isAuthenticated &&
                  !_isLoggingOut &&
                  url.contains('vertelalogin.do')) {
                unawaited(_voltarAoPortalDiscente());
                return NavigationDecision.prevent;
              }
              return NavigationDecision.navigate;
            }
            final Uri externalUri = Uri.parse(request.url);
            if (await canLaunchUrl(externalUri)) {
              await launchUrl(externalUri, mode: LaunchMode.externalApplication);
            }
            return NavigationDecision.prevent;
          },
          onPageFinished: (String url) async {
            _reloadTimeoutTimer?.cancel();
            if (_isReloading && mounted) {
              setState(() => _isReloading = false);
            }

            // Ignora apenas URLs intermediárias de redirect puro
            final urlLower = url.toLowerCase();
            final isRedirectIntermediario =
                urlLower.contains('paginainicial.do') ||
                urlLower.contains('telasposselecaovinculos.jsf') ||
                urlLower.contains('verportaldiscente.do') ||
                urlLower.contains('logar.do');
            if (isRedirectIntermediario) {
              if (_indoParaTrasViaGoBack) {
                _indoParaTrasViaGoBack = false;
                if (_isAuthenticated && !_isLoggingOut) {
                  await _voltarAoPortalDiscente();
                }
              }
              return;
            }
            _indoParaTrasViaGoBack = false;

            final int seq = ++_pageSeq;

            try {
              if (_controller == null) return;

              // No portal discente, aguarda 250ms para o JSF/RichFaces terminar de montar o DOM
              if (urlLower.contains('discente.jsf')) {
                await Future.delayed(const Duration(milliseconds: 250));
                if (!mounted || seq != _pageSeq || _controller == null) return;
              }

              // 1. Identifica o tipo de tela via sigaa_js_loader.js
              final loaderJS =
                  _assetService.getAsset('assets/JS/sigaa_js_loader.js');
              final result =
                  await _controller!.runJavaScriptReturningResult(loaderJS);
              if (!mounted || seq != _pageSeq || _controller == null) return;

              var pageType = result.toString().replaceAll('"', '').trim();

              // Garantia extra pela URL caso o loader ainda não tenha atualizado
              if (pageType == 'login' && urlLower.contains('discente.jsf')) {
                pageType = 'portal';
              }

              // Impede retorno acidental ao login pelo histórico da WebView enquanto autenticado
              if (pageType == 'login' && _isAuthenticated && !_isLoggingOut) {
                if (!_tentandoRecuperarPortal) {
                  _tentandoRecuperarPortal = true;
                  await _voltarAoPortalDiscente();
                  return;
                }
                // Se o próprio portal redirecionou para login, a sessão realmente expirou
                _tentandoRecuperarPortal = false;
                _isAuthenticated = false;
                _pageStack.clear();
              }

              debugPrint("[Discente+ Nativo] Página carregada: $pageType ($url)");

              if (pageType != 'default') _unmappedRetries = 0;

              if (pageType == 'erro_servidor') {
                if (mounted) {
                  setState(() {
                    _isServerOff = true;
                    _isLoading = false;
                  });
                }
                return;
              }

              // 2. Extrai apenas o HTML necessário (evita copiar o menu JSCook gigante no portal discente)
              String html = await _extrairHtmlPagina(pageType);
              if (!mounted || seq != _pageSeq || _controller == null) return;

              // Se o portal ainda veio vazio (DOM em transição), tenta mais uma vez após 400ms
              if (pageType == 'portal' &&
                  !html.contains('perfil-docente') &&
                  !html.contains('turmas-portal') &&
                  !html.contains('form_acessarTurmaVirtual')) {
                await Future.delayed(const Duration(milliseconds: 400));
                if (!mounted || seq != _pageSeq || _controller == null) return;
                html = await _extrairHtmlPagina(pageType);
                if (!mounted || seq != _pageSeq || _controller == null) return;
              }

              // 3. Faz o parsing em isolate de background e constrói a tela Flutter
              final Widget? telaNativa =
                  await _buildNativePageAsync(pageType, html);
              if (!mounted || seq != _pageSeq) return;

              if (telaNativa != null) {
                setState(() {
                  if (_currentPageType != pageType) {
                    _previousPageType = _currentPageType;
                  }
                  _currentPageType = pageType;
                  if (pageType == 'portal') {
                    _isAuthenticated = true;
                    _isLoggingOut = false;
                    _tentandoRecuperarPortal = false;
                    _pageStack
                      ..clear()
                      ..add('portal');
                  } else if (pageType == 'login') {
                    _isAuthenticated = false;
                    _isLoggingOut = false;
                    _tentandoRecuperarPortal = false;
                    _pageStack.clear();
                  } else {
                    // Qualquer tela interna confirma que o usuário está autenticado
                    _isAuthenticated = true;
                    _tentandoRecuperarPortal = false;
                    if (_pageStack.length >= 2 &&
                        _pageStack[_pageStack.length - 2] == pageType) {
                      _pageStack.removeLast();
                    } else if (_pageStack.isEmpty) {
                      _pageStack
                        ..add('portal')
                        ..add(pageType);
                    } else if (_pageStack.last != pageType) {
                      _pageStack.add(pageType);
                    }
                  }
                  _nativeView = telaNativa;
                  _isLoading = false;
                });
                return;
              }

              if (pageType == 'declaracao_vinculo') {
                setState(() {
                  _isAuthenticated = true;
                  _previousPageType = _currentPageType;
                  _currentPageType = pageType;
                  if (_pageStack.isEmpty) _pageStack.add('portal');
                  if (_pageStack.last != pageType) _pageStack.add(pageType);
                  _nativeView = null;
                  _isLoading = false;
                });
                return;
              }

              _unmappedRetries++;
              if (_unmappedRetries < _maxUnmappedRetries) {
                await _controller?.loadRequest(
                  Uri.parse(
                    'https://sigaa.ifpa.edu.br/sigaa/portais/discente/discente.jsf',
                  ),
                );
                _startReloadTimeout();
              } else {
                _unmappedRetries = 0;
                setState(() {
                  _nativeView = null;
                  _isLoading = false;
                });
              }
            } catch (err) {
              debugPrint("[Discente+ Nativo] Erro ao processar página: $err");
              if (mounted && seq == _pageSeq) {
                setState(() => _isLoading = false);
              }
            }
          },
        ),
      );

    if (controller.platform is AndroidWebViewController) {
      final androidController = controller.platform as AndroidWebViewController;
      Future.microtask(() async {
        await androidController.setGeolocationPermissionsPromptCallbacks(
          onShowPrompt: (GeolocationPermissionsRequestParams params) async {
            return const GeolocationPermissionsResponse(
              allow: false,
              retain: false,
            );
          },
        );
        await androidController.setOnShowFileSelector(
          (FileSelectorParams params) async => await _abrirSeletorNativo(),
        );
      });
    }

    setState(() => _controller = controller);
    _controller?.loadRequest(
      Uri.parse('https://sigaa.ifpa.edu.br/sigaa/verTelaLogin.do'),
    );
  }

  Future<String> _extrairHtmlPagina(String pageType) async {
    if (_controller == null) return '';

    final String script = pageType == 'portal'
        ? '''
      (function() {
        if (!document.body) return '';
        var partes = [];
        var seletores = ['#perfil-docente', '#atualizacoes-turma', '#turmas-portal', '#forum-portal'];
        for (var i = 0; i < seletores.length; i++) {
          var el = document.querySelector(seletores[i]);
          if (el) {
            var c = el.cloneNode(true);
            c.querySelectorAll('script, style, link, noscript').forEach(function(n) { n.remove(); });
            partes.push(c.outerHTML);
          }
        }
        if (!document.querySelector('#turmas-portal')) {
          var formTurma = document.querySelector("form[id^='form_acessarTurmaVirtual']");
          var tabelaTurmas = formTurma ? formTurma.closest('table') : null;
          if (tabelaTurmas) {
            var ct = tabelaTurmas.cloneNode(true);
            ct.querySelectorAll('script, style, link, noscript').forEach(function(n) { n.remove(); });
            partes.push(ct.outerHTML);
          }
        }
        if (partes.length > 0) return partes.join('\\n');
        var clone = document.body.cloneNode(true);
        clone.querySelectorAll('script, style, link, noscript').forEach(function(n) { n.remove(); });
        return clone.innerHTML;
      })();
    '''
        : '''
      (function() {
        if (!document.body) return '';
        var clone = document.body.cloneNode(true);
        clone.querySelectorAll('script, style, link, noscript, svg').forEach(function(el) { el.remove(); });
        return clone.innerHTML;
      })();
    ''';

    final rawHtmlResult =
        await _controller!.runJavaScriptReturningResult(script);
    return _decodeJsString(rawHtmlResult);
  }

  /// Decodifica o retorno JSON-encoded do runJavaScriptReturningResult
  String _decodeJsString(Object? raw) {
    if (raw == null) return '';
    final str = raw.toString();
    if (str.startsWith('"') && str.endsWith('"')) {
      try {
        return jsonDecode(str) as String;
      } catch (_) {
        return str.substring(1, str.length - 1);
      }
    }
    return str;
  }

  Future<Widget?> _buildNativePageAsync(String pageType, String html) async {
    final controller = _controller!;

    switch (pageType) {
      case 'login':
        final data = await compute(LoginParser.parse, html);
        return LoginPage(
          data: data,
          controller: controller,
          onAbrirAjuda: _mostrarModalAjudaLogin,
          onTentativaLogin: (matricula, senha) =>
              _verificarSalvarCredenciais(matricula, senha),
        );

      case 'portal':
        final data = await compute(DiscenteParser.parse, html);
        return DiscentePage(
          data: data,
          controller: controller,
          onAbrirConfiguracoes: _abrirConfiguracoes,
          onEncerrarSessao: _mostrarDialogoSair,
        );

      case 'notas':
        final data = await compute(NotasParser.parse, html);
        return NotasPage(
          data: data,
          controller: controller,
          onVoltar: _handleVoltarTela,
        );

      case 'matricula':
        final data = await compute(ComprovanteMatriculaParser.parse, html);
        return ComprovanteMatriculaPage(
          data: data,
          controller: controller,
          onVoltar: _handleVoltarTela,
        );

      case 'frequencia_detalhada':
        final data = await compute(FrequenciaDetalhadaData.parse, html);
        return FrequenciaDetalhadaPage(
          data: data,
          controller: controller,
          onVoltar: _handleVoltarTela,
        );

      case 'turma_virtual':
        final data = await compute(TurmaVirtualParser.parse, html);
        return TurmaVirtualPage(
          data: data,
          controller: controller,
          onVoltar: _handleVoltarTela,
        );

      case 'participantes_turma':
        final data = await compute(ParticipantesParser.parse, html);
        return ParticipantesPage(
          data: data,
          controller: controller,
          onVoltar: _handleVoltarTela,
        );

      case 'perfil_discente':
        final data = await compute(PerfilParser.parse, html);
        return PerfilDiscentePage(
          data: data,
          controller: controller,
          onAbrirSeletorFoto: _injetarFotoNoPerfilWebView,
          onVoltar: _handleVoltarTela,
        );

      case 'forum_lista':
        final data = await compute(ForumParser.parseLista, html);
        return ForumListaPage(
          data: data,
          controller: controller,
          onVoltar: _handleVoltarTela,
        );

      case 'forum_thread':
        final data = await compute(ForumParser.parseThread, html);
        return ForumThreadPage(
          data: data,
          controller: controller,
          onVoltar: _handleVoltarTela,
        );

      default:
        return null;
    }
  }

  // ===========================================================================
  // MÉTODOS AUXILIARES (PONTE FLUTTER <-> WEBVIEW)
  // ===========================================================================

  Future<String?> _injetarFotoNoPerfilWebView() async {
    try {
      final paths = await _abrirSeletorNativo();
      if (paths.isEmpty || _controller == null) return null;

      final filePath = paths.first.replaceFirst('file://', '');
      final file = File(filePath);
      if (!await file.exists()) return null;

      final bytes = await file.readAsBytes();
      final base64Image = base64Encode(bytes);
      final fileName = file.path.split('/').last;
      final mimeType = fileName.endsWith('.png') ? 'image/png' : 'image/jpeg';

      await _controller!.runJavaScript("""
        (function() {
          var input = document.querySelector('input[type="file"]');
          if (input) {
            var byteCharacters = atob('$base64Image');
            var byteNumbers = new Array(byteCharacters.length);
            for (var i = 0; i < byteCharacters.length; i++) {
              byteNumbers[i] = byteCharacters.charCodeAt(i);
            }
            var byteArray = new Uint8Array(byteNumbers);
            var blob = new Blob([byteArray], {type: '$mimeType'});
            var file = new File([blob], '$fileName', {type: '$mimeType'});

            var dataTransfer = new DataTransfer();
            dataTransfer.items.add(file);
            input.files = dataTransfer.files;
            input.dispatchEvent(new Event('change', { bubbles: true }));
          }
        })();
      """);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Foto selecionada: $fileName'),
            backgroundColor: const Color(0xFF0F5F2E),
          ),
        );
      }
      return fileName;
    } catch (e) {
      debugPrint("Erro ao selecionar foto: $e");
      return null;
    }
  }

  Future<List<String>> _abrirSeletorNativo() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (image != null) {
        return <String>[Uri.file(image.path).toString()];
      }
      return <String>[];
    } catch (e) {
      debugPrint("Erro no ImagePicker: $e");
      return <String>[];
    }
  }

  Future<void> _handleJavaScriptMessage(String rawMessage) async {
    try {
      if (rawMessage.startsWith('{')) {
        final data = jsonDecode(rawMessage);
        if (data['evento'] == 'download_iniciado') {
          final String nomeArquivo = data['nomeArquivo'] ?? 'arquivo.pdf';
          if (mounted) {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Baixando $nomeArquivo...'),
                backgroundColor: const Color(0xFF0F5F2E),
                duration: const Duration(seconds: 2),
              ),
            );
          }
        }
        if (data['evento'] == 'download_concluido') {
          final currentMessenger = ScaffoldMessenger.of(context);
          final String nomeArquivo = data['nomeArquivo'] ?? 'arquivo.pdf';
          final String base64Data = data['base64'] ?? '';
          if (base64Data.isNotEmpty) {
            final String cleanBase64 = base64Data.contains(',')
                ? base64Data.split(',')[1]
                : base64Data;
            final bytes = base64Decode(cleanBase64);
            Directory? downloadsDirectory = Platform.isAndroid
                ? (await Directory('/storage/emulated/0/Download').exists()
                    ? Directory('/storage/emulated/0/Download')
                    : await getExternalStorageDirectory())
                : await getApplicationDocumentsDirectory();

            if (downloadsDirectory != null) {
              final file = File('${downloadsDirectory.path}/$nomeArquivo');
              await file.writeAsBytes(bytes);
              if (mounted) {
                currentMessenger.hideCurrentSnackBar();
                currentMessenger.showSnackBar(
                  SnackBar(
                    content: Text('Salvo em Downloads: $nomeArquivo'),
                    backgroundColor: const Color(0xFF0F5F2E),
                    duration: const Duration(seconds: 3),
                  ),
                );
              }
            }
          }
        }
      }
    } catch (e) {
      debugPrint("Erro ao processar download via JS: $e");
    }
  }

  Future<void> _verificarSalvarCredenciais(
    String novaMatricula,
    String novaSenha,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final String? matriculaSalva = prefs.getString('matricula_salva');
    final bool naoPerguntar = prefs.getBool('nao_perguntar_salvar') ?? false;

    if (matriculaSalva != null && !naoPerguntar) {
      _showReplaceDialog(novaMatricula, novaSenha);
    } else if (matriculaSalva == null && !naoPerguntar) {
      _showSaveDialog(novaMatricula, novaSenha);
    }
  }

  void _abrirConfiguracoes() {
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SettingsPage(
          onClearWebViewCache: () async {
            await _controller?.clearCache();
          },
        ),
      ),
    );
  }

  void _mostrarModalAjudaLogin() {
    if (!mounted) return;

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'AjudaLogin',
      barrierColor: Colors.black.withValues(alpha: 0.4),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return Center(
          child: Material(
            color: Colors.transparent,
            child: Container(
              width: MediaQuery.of(dialogContext).size.width * 0.88,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 16,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: const BoxDecoration(
                      color: Color(0xFFE8F5E9),
                      shape: BoxShape.circle,
                    ),
                    child: const SigaaSvgIcon(
                      'info',
                      color: Color(0xFF0F5F2E),
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Soluções para o Login',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Se você está enfrentando problemas para entrar no SIGAA, verifique os pontos abaixo:',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF64748B),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      children: [
                        _buildDicaLoginItem(
                            'Verifique se as letras maiúsculas e minúsculas da senha estão corretas.'),
                        const SizedBox(height: 10),
                        _buildDicaLoginItem(
                            'Confirme se está digitando sua matrícula atual ou CPF sem erros.'),
                        const SizedBox(height: 10),
                        _buildDicaLoginItem(
                            'Se alterou a senha recentemente, aguarde alguns minutos para sincronizar.'),
                        const SizedBox(height: 10),
                        _buildDicaLoginItem(
                            'Em períodos de matrícula, o servidor do SIGAA pode apresentar instabilidade.'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F5F2E),
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'ENTENDI',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDicaLoginItem(String texto) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 4),
          child: Icon(Icons.circle, size: 6, color: Color(0xFF0F5F2E)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            texto,
            style: const TextStyle(
              fontSize: 12.5,
              color: Color(0xFF334155),
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }

  void _mostrarDialogoSair() {
    if (!mounted) return;
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'EncerrarSessao',
      barrierColor: Colors.black.withValues(alpha: 0.4),
      transitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return Center(
          child: Material(
            color: Colors.transparent,
            child: Container(
              width: MediaQuery.of(dialogContext).size.width * 0.85,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 16,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: const BoxDecoration(
                      color: Color(0xFFFEE2E2),
                      shape: BoxShape.circle,
                    ),
                    child: const SigaaSvgIcon(
                      'logOut',
                      color: Color(0xFFDC2626),
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    "Encerrar Sessão?",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "Deseja sair do aplicativo e invalidar a sessão atual do SIGAA?",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF64748B),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(dialogContext).pop(),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12.0),
                            side: const BorderSide(color: Color(0xFFE2E8F0)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            "CANCELAR",
                            style: TextStyle(
                              color: Color(0xFF64748B),
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            Navigator.of(dialogContext).pop();
                            if (mounted) {
                              setState(() {
                                _isLoggingOut = true;
                                _isAuthenticated = false;
                                _tentandoRecuperarPortal = false;
                                _indoParaTrasViaGoBack = false;
                                _pageStack.clear();
                                _currentPageType = 'login';
                                _previousPageType = '';
                                _nativeView = null;
                                _isLoading = true;
                              });
                            }

                            // 1. Invalida a sessão no servidor do SIGAA ANTES de apagar os cookies
                            try {
                              await _controller?.runJavaScript('''
                                (function() {
                                  window.alert = function() {};
                                  window.confirm = function() { return true; };
                                  fetch('/sigaa/logar.do?dispatch=logOff', { credentials: 'include' })
                                    .catch(function() {});
                                })();
                              ''');
                              await Future.delayed(const Duration(milliseconds: 350));
                            } catch (_) {}

                            // 2. Agora limpa cookies e cache locais
                            await WebViewCookieManager().clearCookies();
                            await _controller?.clearCache();

                            // 3. Vai direto para a tela de login limpa
                            await _controller?.loadRequest(
                              Uri.parse(
                                'https://sigaa.ifpa.edu.br/sigaa/verTelaLogin.do',
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFDC2626),
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 12.0),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            "SAIR",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showSaveDialog(String m, String s) {
    Future.delayed(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      bool naoPerguntarNovamente = false;

      showGeneralDialog(
        context: context,
        barrierDismissible: false,
        barrierLabel: 'LembrarAcesso',
        barrierColor: Colors.black.withValues(alpha: 0.4),
        transitionDuration: const Duration(milliseconds: 200),
        pageBuilder: (dialogContext, animation, secondaryAnimation) {
          return StatefulBuilder(
            builder: (context, setStateModal) {
              return Center(
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    width: MediaQuery.of(dialogContext).size.width * 0.85,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black12,
                          blurRadius: 16,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: const BoxDecoration(
                            color: Color(0xFFE8F5E9),
                            shape: BoxShape.circle,
                          ),
                          child: const SigaaSvgIcon(
                            'lock',
                            color: Color(0xFF0F5F2E),
                            size: 28,
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          "Lembrar Acesso?",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          "Deseja salvar sua matrícula e senha para entrar automaticamente da próxima vez?",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF64748B),
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Checkbox(
                              value: naoPerguntarNovamente,
                              activeColor: const Color(0xFF0F5F2E),
                              onChanged: (val) => setStateModal(
                                () => naoPerguntarNovamente = val ?? false,
                              ),
                            ),
                            const Expanded(
                              child: Text(
                                "Não perguntar novamente",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () async {
                                  final prefs =
                                      await SharedPreferences.getInstance();
                                  if (naoPerguntarNovamente) {
                                    await prefs.setBool(
                                        'nao_perguntar_salvar', true);
                                  }
                                  if (dialogContext.mounted) {
                                    Navigator.of(dialogContext).pop();
                                  }
                                },
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 12.0),
                                  side: const BorderSide(
                                      color: Color(0xFFE2E8F0)),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Text(
                                  "NÃO",
                                  style: TextStyle(
                                    color: Color(0xFF64748B),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () async {
                                  final prefs =
                                      await SharedPreferences.getInstance();
                                  await prefs.setString('matricula_salva', m);
                                  await _storage.write(
                                      key: 'senha_salva', value: s);
                                  if (naoPerguntarNovamente) {
                                    await prefs.setBool(
                                        'nao_perguntar_salvar', true);
                                  }
                                  if (dialogContext.mounted) {
                                    Navigator.of(dialogContext).pop();
                                  }
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF0F5F2E),
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 12.0),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Text(
                                  "SIM, SALVAR",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      );
    });
  }

  void _showReplaceDialog(String m, String s) {
    Future.delayed(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      bool naoPerguntarNovamente = false;

      showGeneralDialog(
        context: context,
        barrierDismissible: false,
        barrierLabel: 'SobrescreverAcesso',
        barrierColor: Colors.black.withValues(alpha: 0.4),
        transitionDuration: const Duration(milliseconds: 200),
        pageBuilder: (dialogContext, animation, secondaryAnimation) {
          return StatefulBuilder(
            builder: (context, setStateModal) {
              return Center(
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    width: MediaQuery.of(dialogContext).size.width * 0.85,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black12,
                          blurRadius: 16,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: const BoxDecoration(
                            color: Color(0xFFFEF3C7),
                            shape: BoxShape.circle,
                          ),
                          child: const SigaaSvgIcon(
                            'refreshCw',
                            color: Color(0xFFD97706),
                            size: 28,
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          "Atualizar Dados Salvos?",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          "Já existem credenciais salvas neste aparelho. Deseja substituir pelos novos dados informados?",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF64748B),
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Checkbox(
                              value: naoPerguntarNovamente,
                              activeColor: const Color(0xFF0F5F2E),
                              onChanged: (val) => setStateModal(
                                () => naoPerguntarNovamente = val ?? false,
                              ),
                            ),
                            const Expanded(
                              child: Text(
                                "Não perguntar novamente",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () async {
                                  final prefs =
                                      await SharedPreferences.getInstance();
                                  if (naoPerguntarNovamente) {
                                    await prefs.setBool(
                                        'nao_perguntar_salvar', true);
                                  }
                                  if (dialogContext.mounted) {
                                    Navigator.of(dialogContext).pop();
                                  }
                                },
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 12.0),
                                  side: const BorderSide(
                                      color: Color(0xFFE2E8F0)),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Text(
                                  "MANTER ANTIGOS",
                                  style: TextStyle(
                                    color: Color(0xFF64748B),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () async {
                                  final prefs =
                                      await SharedPreferences.getInstance();
                                  await prefs.setString('matricula_salva', m);
                                  await _storage.write(
                                      key: 'senha_salva', value: s);
                                  if (naoPerguntarNovamente) {
                                    await prefs.setBool(
                                        'nao_perguntar_salvar', true);
                                  }
                                  if (dialogContext.mounted) {
                                    Navigator.of(dialogContext).pop();
                                  }
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF0F5F2E),
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 12.0),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Text(
                                  "SUBSTITUIR",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      );
    });
  }

  void _handleVoltarTela() {
    if (!mounted) return;
    _navegarVoltarSistema(Navigator.of(context));
  }

  Future<void> _voltarAoPortalDiscente() async {
    if (_controller == null) return;
    await _controller!.runJavaScript('''
      (function() {
        var link = document.querySelector('a[href*="verPortalDiscente.do"]');
        if (link) { link.click(); }
        else { window.location.href = '/sigaa/verPortalDiscente.do'; }
      })();
    ''');
  }

  Future<void> _navegarVoltarSistema(NavigatorState navigator) async {
    if (_controller == null) return;

    // 1. Se houver algum modal/rota Flutter empilhada (ex: SettingsPage, Dialogs), fecha ela primeiro
    if (navigator.canPop()) {
      navigator.pop();
      return;
    }

    // 2. Só fecha/minimiza o app se realmente estiver na raiz (Portal Discente ou Login)
    // NÃO checar currentUrl.contains('discente.jsf'), pois o JSF mantém essa URL em várias subtelas!
    if (_currentPageType == 'portal' || _currentPageType == 'login') {
      await SystemNavigator.pop();
      return;
    }

    // 3. Verifica se há botão nativo "Voltar" dentro de subfluxos do SIGAA (ex: mensagens, formulários JSF)
    final dynamic usedNativeReturn =
        await _controller!.runJavaScriptReturningResult("""
      (function() {
        var btnVoltar = document.querySelector('input[id*="voltarMsg"]') ||
                        document.querySelector('input[value="<< Voltar"]') ||
                        document.querySelector('input[value="Voltar"]');
        if (btnVoltar) {
          btnVoltar.click();
          return true;
        }
        return false;
      })();
    """);

    if (usedNativeReturn.toString() == 'true') return;

    final String? targetPrev =
        _pageStack.length >= 2 ? _pageStack[_pageStack.length - 2] : null;

    // 4. Telas cujo nível anterior é o Portal Discente voltam diretamente a ele (nunca para Login)
    if (targetPrev == 'portal' ||
        _currentPageType == 'turma_virtual' ||
        _currentPageType == 'notas' ||
        _currentPageType == 'matricula' ||
        _currentPageType == 'perfil_discente' ||
        _currentPageType == 'forum_lista' ||
        _currentPageType == 'frequencia_detalhada' ||
        _currentPageType == 'declaracao_vinculo') {
      await _voltarAoPortalDiscente();
      return;
    }

    // 5. Subtelas internas (ex: participantes_turma -> turma_virtual, forum_thread -> forum_lista)
    if (await _controller!.canGoBack() &&
        !(_isAuthenticated && _previousPageType == 'login')) {
      _indoParaTrasViaGoBack = true;
      await _controller!.goBack();
      return;
    }

    // 6. Fallback seguro: nunca fecha o app a partir de uma subtela; volta ao portal
    await _voltarAoPortalDiscente();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop || _controller == null) return;
        final NavigatorState navigator = Navigator.of(context);
        await _navegarVoltarSistema(navigator);
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        extendBodyBehindAppBar: true,
        backgroundColor: const Color(0xFFF6F7FB),
        body: Stack(
          children: [
            // 1. WebView sempre com tamanho válido atrás das telas nativas (evita deadlock de SurfaceView 0x0 no Android)
            if (_controller case final controller?)
              WebViewWidget(controller: controller),

            // 2. Tela Nativa Flutter (cobre 100% da tela com fundo opaco)
            if (_nativeView != null && !_isServerOff && !_isOffline)
              Positioned.fill(
                child: Material(
                  color: const Color(0xFFF6F7FB),
                  child: _nativeView!,
                ),
              ),

            // 3. Tela de Erro de Servidor
            if (_isServerOff)
              SigaaErroServidorView(
                onTentarNovamente: () {
                  setState(() {
                    _isServerOff = false;
                    _isLoading = true;
                  });
                  _controller?.loadRequest(
                    Uri.parse(
                      'https://sigaa.ifpa.edu.br/sigaa/verPortalDiscente.do',
                    ),
                  );
                  _startReloadTimeout();
                },
              ),

            // 4. Tela Offline
            if (_isOffline)
              OfflineScreen(
                onTentarNovamente: () async {
                  if (_isReloading) return;
                  final currentMessenger = ScaffoldMessenger.of(context);
                  final result = await Connectivity().checkConnectivity();
                  if (!mounted) return;

                  if (!result.contains(ConnectivityResult.none)) {
                    setState(() {
                      _isReloading = true;
                      _isOffline = false;
                      _isLoading = true;
                    });
                    if (_controller != null) {
                      _controller?.loadRequest(
                        Uri.parse(
                          'https://sigaa.ifpa.edu.br/sigaa/verPortalDiscente.do',
                        ),
                      );
                      _startReloadTimeout();
                    } else {
                      _initWebViewController();
                      if (mounted) setState(() => _isReloading = false);
                    }
                  } else {
                    currentMessenger.showSnackBar(
                      const SnackBar(
                        content: Text('Ainda sem conexão com a internet.'),
                        backgroundColor: Colors.red,
                        duration: Duration(seconds: 2),
                      ),
                    );
                  }
                },
              ),

            // 5. Overlay de carregamento nativo
            if ((_isLoading || _controller == null) &&
                !_isServerOff &&
                !_isOffline)
              Container(
                color: const Color(0xFFF6F7FB),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Color(0xFF0F5F2E),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        "Carregando ;)",
                        style: TextStyle(
                          color: Colors.green[800],
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Oxanium',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}