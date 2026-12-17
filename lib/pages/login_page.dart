// Tela nativa de Login do SIGAA com preenchimento automático via armazenamento seguro.
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../parsers/login_parser.dart';
import '../theme/app_theme.dart';
import '../widgets/sigaa_svg_icon.dart';

class LoginPage extends StatefulWidget {
  final LoginPageData data;
  final WebViewController controller;
  final VoidCallback onAbrirAjuda;
  final void Function(String matricula, String senha) onTentativaLogin;

  const LoginPage({
    super.key,
    required this.data,
    required this.controller,
    required this.onAbrirAjuda,
    required this.onTentativaLogin,
  });

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage>
    with SingleTickerProviderStateMixin {
  final _userController = TextEditingController();
  final _passController = TextEditingController();
  final _passFocusNode = FocusNode();
  final _storage = const FlutterSecureStorage();

  bool _obscurePassword = true;
  bool _isSubmitting = false;
  bool _temDadosSalvos = false;
  String? _erroLocal;

  late final AnimationController _animController;
  late final Animation<Offset> _slideAnim;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _erroLocal = widget.data.mensagemErro;

    // Equivalente ao @keyframes uiSlideUp (0.35s)
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    ));
    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );
    _animController.forward();

    _verificarDadosSalvos();
  }

  @override
  void didUpdateWidget(covariant LoginPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.data.mensagemErro != oldWidget.data.mensagemErro) {
      setState(() {
        _erroLocal = widget.data.mensagemErro;
        _isSubmitting = false;
      });
    }
  }

  @override
  void dispose() {
    _userController.dispose();
    _passController.dispose();
    _passFocusNode.dispose();
    _animController.dispose();
    super.dispose();
  }

  Future<void> _verificarDadosSalvos() async {
    final prefs = await SharedPreferences.getInstance();
    final matricula = prefs.getString('matricula_salva');
    final senha = await _storage.read(key: 'senha_salva');

    if (mounted) {
      setState(() {
        _temDadosSalvos = matricula != null &&
            matricula.isNotEmpty &&
            senha != null &&
            senha.isNotEmpty;
      });
    }
  }

  Future<void> _preencherComDadosSalvos() async {
    final prefs = await SharedPreferences.getInstance();
    final matricula = prefs.getString('matricula_salva');
    final senha = await _storage.read(key: 'senha_salva');

    if (matricula != null && senha != null && mounted) {
      setState(() {
        _userController.text = matricula;
        _passController.text = senha;
        _erroLocal = null;
      });
    }
  }

  Future<void> _apagarDadosSalvos() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Apagar dados salvos?'),
        content: const Text(
          'Deseja apagar os dados de acesso salvos neste aplicativo e reativar o aviso de salvamento?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Apagar',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('matricula_salva');
    await prefs.remove('nao_perguntar_salvar');
    await _storage.delete(key: 'senha_salva');

    if (mounted) {
      setState(() => _temDadosSalvos = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Dados de acesso apagados com sucesso.'),
          backgroundColor: AppColors.primary,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _realizarLogin() async {
    final usuario = _userController.text.trim();
    final senha = _passController.text;

    if (usuario.isEmpty || senha.isEmpty) {
      setState(() {
        _erroLocal = 'Por favor, preencha seu usuário e senha.';
      });
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _erroLocal = null;
      _isSubmitting = true;
    });

    // Dispara a verificação de salvar/atualizar credenciais no shell
    widget.onTentativaLogin(usuario, senha);

    // Preenche e submete o formulário nativo do SIGAA na WebView oculta
    await widget.controller.runJavaScript('''
      (function() {
        var form = document.forms['loginForm'] || document.forms[0];
        if (!form) return;
        var uField = form.querySelector('input[name="user.login"]') || document.getElementById('user.login');
        var pField = form.querySelector('input[name="user.senha"]') || document.getElementById('user.senha');
        if (uField) uField.value = ${jsonEncode(usuario)};
        if (pField) pField.value = ${jsonEncode(senha)};
        form.submit();
      })();
    ''');
  }

  Future<void> _abrirUrlExterna(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgPage,
      body: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: Column(
          children: [
            // Banner superior com gradiente (--primary -> --primary-vibrant)
            Container(
              width: double.infinity,
              height: 270,
              padding: const EdgeInsets.only(top: 56),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.primary, AppColors.primaryVibrant],
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(36),
                  bottomRight: Radius.circular(36),
                ),
              ),
              child: Column(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    alignment: Alignment.center,
                    child: const SigaaSvgIcon(
                      'graduationCap',
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                  const Text(
                    'Discente+',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Uma nova forma de acessar o SIGAA',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),

            // Card sobreposto (-100px)
            Transform.translate(
              offset: const Offset(0, -100),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
                child: FadeTransition(
                  opacity: _fadeAnim,
                  child: SlideTransition(
                    position: _slideAnim,
                    child: Container(
                      width: double.infinity,
                      constraints: const BoxConstraints(maxWidth: 380),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 28,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.10),
                            blurRadius: 28,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Alerta de erro (se houver)
                          if (_erroLocal != null && _erroLocal!.isNotEmpty)
                            Container(
                              margin: const EdgeInsets.only(bottom: 20),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF2F2),
                                borderRadius: BorderRadius.circular(8),
                                border: const Border(
                                  left: BorderSide(
                                    color: Color(0xFFEF4444),
                                    width: 3,
                                  ),
                                ),
                              ),
                              child: Text(
                                _erroLocal!,
                                style: const TextStyle(
                                  color: Color(0xFF991B1B),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  height: 1.4,
                                ),
                              ),
                            ),

                          // Aviso de case-sensitive
                          Container(
                            margin: const EdgeInsets.only(bottom: 20),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.inputBg,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: RichText(
                              text: const TextSpan(
                                style: TextStyle(
                                  color: Color(0xFF475569),
                                  fontSize: 11,
                                  height: 1.4,
                                  fontFamily: 'Oxanium',
                                ),
                                children: [
                                  TextSpan(
                                    text: 'Atenção: ',
                                    style: TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  TextSpan(
                                    text: 'A senha diferencia maiúsculas de minúsculas.',
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // Campo Usuário
                          const Text(
                            'USUÁRIO',
                            style: TextStyle(
                              color: Color(0xFF475569),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _userController,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.username],
                            onSubmitted: (_) => _passFocusNode.requestFocus(),
                            decoration: const InputDecoration(
                              hintText: 'Matrícula',
                              prefixIcon: Padding(
                                padding: EdgeInsets.all(14),
                                child: SigaaSvgIcon(
                                  'user',
                                  color: Color(0xFF94A3B8),
                                  size: 20,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 16),

                          // Campo Senha
                          const Text(
                            'SENHA',
                            style: TextStyle(
                              color: Color(0xFF475569),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _passController,
                            focusNode: _passFocusNode,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.go,
                            autofillHints: const [AutofillHints.password],
                            onSubmitted: (_) => _realizarLogin(),
                            decoration: InputDecoration(
                              hintText: 'Sua senha do SIGAA',
                              prefixIcon: const Padding(
                                padding: EdgeInsets.all(14),
                                child: SigaaSvgIcon(
                                  'lock',
                                  color: Color(0xFF94A3B8),
                                  size: 20,
                                ),
                              ),
                              suffixIcon: IconButton(
                                icon: SigaaSvgIcon(
                                  _obscurePassword ? 'eye' : 'eyeOff',
                                  color: const Color(0xFF94A3B8),
                                  size: 20,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _obscurePassword = !_obscurePassword;
                                  });
                                },
                              ),
                            ),
                          ),

                          const SizedBox(height: 20),

                          // Botão ENTRAR
                          Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: AppShadows.primaryButton,
                            ),
                            child: ElevatedButton(
                              onPressed: _isSubmitting ? null : _realizarLogin,
                              child: const Text('ENTRAR'),
                            ),
                          ),

                          // Botão Autofill (visível se houver dados salvos)
                          if (_temDadosSalvos) ...[
                            const SizedBox(height: 12),
                            OutlinedButton(
                              onPressed: _isSubmitting
                                  ? null
                                  : _preencherComDadosSalvos,
                              child: const Text('Usar dados salvos no aparelho'),
                            ),
                          ],

                          // Link de ajuda
                          const SizedBox(height: 16),
                          Center(
                            child: GestureDetector(
                              onTap: widget.onAbrirAjuda,
                              child: const Text(
                                'Não conseguiu logar? Clique aqui para ver soluções',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ),

                          // Rodapé com recuperação e apagar dados
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.only(top: 14),
                            decoration: const BoxDecoration(
                              border: Border(
                                top: BorderSide(color: Color(0xFFF1F5F9)),
                              ),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceAround,
                                  children: [
                                    GestureDetector(
                                      onTap: () => _abrirUrlExterna(
                                        widget.data.urlRecuperarLogin,
                                      ),
                                      child: const Text(
                                        'Esqueceu o login?',
                                        style: TextStyle(
                                          color: AppColors.primary,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    GestureDetector(
                                      onTap: () => _abrirUrlExterna(
                                        widget.data.urlRecuperarSenha,
                                      ),
                                      child: const Text(
                                        'Esqueceu a senha?',
                                        style: TextStyle(
                                          color: AppColors.primary,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (_temDadosSalvos) ...[
                                  const SizedBox(height: 10),
                                  GestureDetector(
                                    onTap: _apagarDadosSalvos,
                                    child: const Text(
                                      'Apagar dados salvos',
                                      style: TextStyle(
                                        color: Color(0xFFEF4444),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        decoration: TextDecoration.underline,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),

                          if (_isSubmitting) ...[
                            const SizedBox(height: 15),
                            const Text(
                              'Autenticando...',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.primary,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}