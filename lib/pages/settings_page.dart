// Tela de Configurações (credenciais salvas, notificações, cache da WebView, feedback e créditos).
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'credits_page.dart';
import 'onboarding_page.dart';
import '../widgets/sigaa_svg_icon.dart';

class SettingsPage extends StatefulWidget {
  final Future<void> Function()? onClearWebViewCache;

  const SettingsPage({
    super.key,
    this.onClearWebViewCache,
  });

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  static const Color _primaryGreen = Color(0xFF0F5F2E);
  static const Color _softGreenBg = Color(0xFFE8F5E9);
  static const String _tallyFeedbackUrl = 'https://tally.so/r/GeRzxp';

  final _storage = const FlutterSecureStorage();

  String? _matriculaSalva;
  bool _perguntarSalvarLogin = true;
  bool _receberAvisosGerais = true;
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    _carregarPreferencias();
  }

  Future<void> _carregarPreferencias() async {
    final prefs = await SharedPreferences.getInstance();
    final matricula = prefs.getString('matricula_salva');
    final naoPerguntar = prefs.getBool('nao_perguntar_salvar') ?? false;
    final avisosAtivos = prefs.getBool('notif_avisos_gerais') ?? true;

    if (mounted) {
      setState(() {
        _matriculaSalva = matricula;
        _perguntarSalvarLogin = !naoPerguntar;
        _receberAvisosGerais = avisosAtivos;
        _carregando = false;
      });
    }
  }

  Future<void> _alternarPerguntarLogin(bool valor) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('nao_perguntar_salvar', !valor);
    setState(() => _perguntarSalvarLogin = valor);
  }

  Future<void> _alternarAvisosGerais(bool valor) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notif_avisos_gerais', valor);
    setState(() => _receberAvisosGerais = valor);

    try {
      if (valor) {
        await FirebaseMessaging.instance.subscribeToTopic('avisos_gerais');
      } else {
        await FirebaseMessaging.instance.unsubscribeFromTopic('avisos_gerais');
      }
    } catch (e) {
      debugPrint('Erro ao atualizar inscrição no tópico: $e');
    }
  }

 Future<void> _apagarDadosLogin() async {
    final confirmar = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'ApagarDados',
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
                    child: const Icon(
                      Icons.delete_outline_rounded,
                      color: Color(0xFFDC2626),
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Apagar dados salvos?',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Sua matrícula e senha serão removidas deste aparelho e o aviso de salvamento voltará a aparecer no próximo login.',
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
                          onPressed: () => Navigator.of(dialogContext).pop(false),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12.0),
                            side: const BorderSide(color: Color(0xFFE2E8F0)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'CANCELAR',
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
                          onPressed: () => Navigator.of(dialogContext).pop(true),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFDC2626),
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 12.0),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'APAGAR',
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

    if (confirmar != true) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('matricula_salva');
    await prefs.remove('nao_perguntar_salvar');
    await _storage.delete(key: 'senha_salva');

    if (mounted) {
      setState(() {
        _matriculaSalva = null;
        _perguntarSalvarLogin = true;
      });
      _mostrarSnack('Dados de acesso removidos com sucesso.');
    }
  }
  
  Future<void> _limparCachePortal() async {
    if (widget.onClearWebViewCache != null) {
      await widget.onClearWebViewCache!();
    }
    if (mounted) {
      _mostrarSnack('Cache do portal SIGAA limpo.');
    }
  }

  Future<void> _abrirFeedback() async {
    final uri = Uri.parse(_tallyFeedbackUrl);
    try {
      final abriu = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!abriu && mounted) {
        _mostrarSnack('Não foi possível abrir o formulário de feedback.');
      }
    } catch (e) {
      debugPrint('Erro ao abrir link do Tally: $e');
      if (mounted) {
        _mostrarSnack('Erro ao abrir o navegador.');
      }
    }
  }

  void _mostrarSnack(String texto) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(texto),
        backgroundColor: _primaryGreen,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: AppBar(
        backgroundColor: _primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          tooltip: 'Voltar',
          onPressed: () => Navigator.of(context).pop(),
          icon: const SigaaSvgIcon(
            'chevronLeft',
            size: 26,
            color: Colors.white,
          ),
        ),
        title: const Text(
          'Configurações',
          style: TextStyle(
            fontFamily: 'Oxanium',
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: _carregando
          ? const Center(
              child: CircularProgressIndicator(color: _primaryGreen),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              children: [
                _buildSectionLabel('ACESSO E PRIVACIDADE'),
                _buildCardContainer(
                  children: [
                    _buildActionTile(
                      icon: Icons.badge_rounded,
                      title: 'Credenciais salvas',
                      subtitle: _matriculaSalva != null
                          ? 'Matrícula ativa: $_matriculaSalva'
                          : 'Nenhum login salvo no aparelho',
                      trailing: _matriculaSalva != null
                          ? TextButton(
                              onPressed: _apagarDadosLogin,
                              style: TextButton.styleFrom(
                                foregroundColor: const Color(0xFFDC2626),
                                padding: const EdgeInsets.symmetric(horizontal: 10),
                              ),
                              child: const Text(
                                'Apagar',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
                              ),
                            )
                          : null,
                    ),
                    const Divider(height: 1, color: Color(0xFFF1F5F9)),
                    _buildSwitchTile(
                      icon: Icons.lock_clock_rounded,
                      title: 'Perguntar ao fazer login',
                      subtitle: 'Exibir opção para salvar usuário e senha ao entrar',
                      value: _perguntarSalvarLogin,
                      onChanged: _alternarPerguntarLogin,
                    ),
                  ],
                ),

                const SizedBox(height: 22),
                _buildSectionLabel('NOTIFICAÇÕES E PERMISSÕES'),
                _buildCardContainer(
                  children: [
                    _buildSwitchTile(
                      icon: Icons.notifications_active_rounded,
                      title: 'Avisos gerais do Discente+',
                      subtitle: 'Receber comunicados sobre atualizações e instabilidades',
                      value: _receberAvisosGerais,
                      onChanged: _alternarAvisosGerais,
                    ),
                    const Divider(height: 1, color: Color(0xFFF1F5F9)),
                    _buildActionTile(
                      icon: Icons.admin_panel_settings_rounded,
                      title: 'Permissões do aplicativo',
                      subtitle: 'Gerenciar notificações e armazenamento no Android',
                      onTap: () => openAppSettings(),
                    ),
                  ],
                ),

                const SizedBox(height: 22),
                _buildSectionLabel('NAVEGAÇÃO E SISTEMA'),
                _buildCardContainer(
                  children: [
                    _buildActionTile(
                      icon: Icons.cleaning_services_rounded,
                      title: 'Limpar cache do portal',
                      subtitle: 'Resolve travamentos ou páginas desatualizadas do SIGAA',
                      onTap: _limparCachePortal,
                    ),
                    const Divider(height: 1, color: Color(0xFFF1F5F9)),
                    _buildActionTile(
                      icon: Icons.slideshow_rounded,
                      title: 'Rever introdução do app',
                      subtitle: 'Abrir novamente a apresentação inicial do Discente+',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const OnboardingPage()),
                        );
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 22),
                _buildSectionLabel('SOBRE O PROJETO'),
                _buildCardContainer(
                  children: [
                    _buildActionTile(
                      icon: Icons.feedback_rounded,
                      title: 'Enviar feedback ou reportar erro',
                      subtitle: 'Sugira melhorias ou envie prints de problemas no app',
                      onTap: _abrirFeedback,
                    ),
                    const Divider(height: 1, color: Color(0xFFF1F5F9)),
                    _buildActionTile(
                      icon: Icons.groups_rounded,
                      title: 'Créditos e Equipe',
                      subtitle: 'Programadores, contribuidores e testadores alpha',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const CreditsPage()),
                        );
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 28),
                const Center(
                  child: Text(
                    'Discente+ • Versão 0.0.4-alpha',
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFF94A3B8),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildSectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.bold,
          color: Color(0xFF64748B),
          letterSpacing: 0.6,
        ),
      ),
    );
  }

  Widget _buildCardContainer({required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: Column(children: children),
    );
  }

  Widget _buildSwitchTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _softGreenBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: _primaryGreen, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            activeThumbColor: _primaryGreen,
            activeTrackColor: _softGreenBg,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
    Widget? trailing,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _softGreenBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: _primaryGreen, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null)
              trailing
            else if (onTap != null)
              const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8)),
          ],
        ),
      ),
    );
  }
}