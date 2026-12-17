// Fluxo inicial de apresentação (onboarding) e solicitação de permissões do app.
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import '../home_page.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> with WidgetsBindingObserver {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  bool _notifGranted = false;
  bool _storageGranted = false;

  static const Color _primaryGreen = Color(0xFF0F5F2E);
  static const Color _softGreenBg = Color(0xFFE8F5E9);

  final List _pages = [
    {
      'tag': 'BEM-VINDO',
      'title': 'Conheça o Discente+',
      'subtitle': 'O seu portal acadêmico reformulado para oferecer a melhor experiência possível no seu celular.',
      'type': 'welcome',
      'icon': Icons.school_rounded,
    },
    {
      'tag': 'PRATICIDADE',
      'title': 'Notas e Fóruns em 1 Toque',
      'subtitle': 'Chega de se perder em menus complexos. Consulte seu boletim e participe das discussões instantaneamente.',
      'type': 'features',
      'icon': Icons.dashboard_rounded,
    },
    {
      'tag': 'PERMISSÕES',
      'title': 'Tudo Pronto para Você',
      'subtitle': 'Ative as permissões abaixo para salvar seus PDFs, comprovantes e receber avisos importantes.',
      'type': 'permissions',
      'icon': Icons.verified_user_rounded,
    },
    {
      'tag': '100% SEGURO',
      'title': 'Privacidade Total',
      'subtitle': 'Seus dados ficam protegidos somente no seu aparelho, sem passar por nenhum servidor externo.',
      'type': 'ready',
      'icon': Icons.lock_rounded,
    },
  ];

  bool get _canProceed {
    if (_pages[_currentPage]['type'] == 'permissions') {
      return _notifGranted && _storageGranted;
    }
    return true;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkPermissionsStatus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pageController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPermissionsStatus();
    }
  }

  Future<void> _checkPermissionsStatus() async {
    if (!Platform.isAndroid) {
      if (mounted) {
        setState(() {
          _notifGranted = true;
          _storageGranted = true;
        });
      }
      return;
    }

    final notifStatus = await Permission.notification.status;
    final storageStatus = await Permission.storage.status;
    final manageStatus = await Permission.manageExternalStorage.status;

    if (mounted) {
      setState(() {
        _notifGranted = notifStatus.isGranted;
        _storageGranted = storageStatus.isGranted || manageStatus.isGranted;
      });
    }
  }

  Future<void> _requestNotificationPermission() async {
    if (!Platform.isAndroid) return;
    final status = await Permission.notification.request();
    if (status.isPermanentlyDenied) {
      await openAppSettings();
    }
    await _checkPermissionsStatus();
  }

  Future<void> _requestStoragePermission() async {
    if (!Platform.isAndroid) return;
    var status = await Permission.storage.request();
    if (!status.isGranted) {
      status = await Permission.manageExternalStorage.request();
    }
    if (status.isPermanentlyDenied) {
      await openAppSettings();
    }
    await _checkPermissionsStatus();
  }

  Future<void> _concluirOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('viu_onboarding', true);

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const MyHomePage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                children: [
                  Text(
                    'Discente+',
                    style: TextStyle(
                      fontFamily: 'Oxanium',
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: _primaryGreen,
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: PageView.builder(
                controller: _pageController,
                physics: _canProceed
                    ? const BouncingScrollPhysics()
                    : const NeverScrollableScrollPhysics(),
                itemCount: _pages.length,
                onPageChanged: (index) {
                  setState(() {
                    _currentPage = index;
                  });
                },
                itemBuilder: (context, index) {
                  final page = _pages[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: _softGreenBg,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            page['tag'],
                            style: const TextStyle(
                              color: _primaryGreen,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ).animate().fadeIn().scale(delay: 100.ms),

                        const SizedBox(height: 28),

                        if (page['type'] == 'features') ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _buildFeatureIcon(Icons.assessment_rounded, 'Notas'),
                              const SizedBox(width: 12),
                              _buildFeatureIcon(Icons.forum_rounded, 'Fóruns'),
                              const SizedBox(width: 12),
                              _buildFeatureIcon(Icons.folder_rounded, 'Arquivos'),
                            ],
                          ).animate().fadeIn(delay: 200.ms).scale(),
                        ] else if (page['type'] == 'permissions') ...[
                          Column(
                            children: [
                              _buildPermissionCard(
                                icon: Icons.notifications_active_rounded,
                                title: 'Notificações',
                                description: 'Receba alertas sobre novidades e status de downloads.',
                                isGranted: _notifGranted,
                                onTap: _requestNotificationPermission,
                              ),
                              const SizedBox(height: 12),
                              _buildPermissionCard(
                                icon: Icons.folder_open_rounded,
                                title: 'Armazenamento',
                                description: 'Salve boletins, comprovantes e materiais na pasta Downloads.',
                                isGranted: _storageGranted,
                                onTap: _requestStoragePermission,
                              ),
                            ],
                          ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.15, end: 0),
                        ] else if (page['type'] == 'ready') ...[
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                              boxShadow: const [
                                BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, 4)),
                              ],
                            ),
                            child: Column(
                              children: [
                                _buildSecurityItem(
                                  Icons.language_rounded,
                                  'Acesso Direto ao Site Oficial',
                                  'Você navega direto no portal oficial do SIGAA IFPA, apenas com um visual adaptado.',
                                ),
                                const Divider(height: 20, color: Color(0xFFF1F5F9)),
                                _buildSecurityItem(
                                  Icons.shield_rounded,
                                  'Sem Servidores Intermediários',
                                  'O app não usa APIs externas nem envia sua matrícula ou senha para terceiros.',
                                ),
                                const Divider(height: 20, color: Color(0xFFF1F5F9)),
                                _buildSecurityItem(
                                  Icons.phonelink_lock_rounded,
                                  'Criptografia Local',
                                  'Se você escolher salvar o login, ele fica criptografado apenas no seu celular.',
                                ),
                              ],
                            ),
                          ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.15, end: 0),
                        ] else ...[
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: const BoxDecoration(
                              color: _softGreenBg,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              page['icon'],
                              size: 56,
                              color: _primaryGreen,
                            ),
                          ).animate().scale(duration: 500.ms, curve: Curves.elasticOut),
                        ],

                        const SizedBox(height: 28),

                        Text(
                          page['title'],
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E293B),
                          ),
                        ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.2, end: 0),

                        const SizedBox(height: 12),

                        Text(
                          page['subtitle'],
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 14.5,
                            color: Color(0xFF64748B),
                            height: 1.5,
                          ),
                        ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.2, end: 0),
                      ],
                    ),
                  );
                },
              ),
            ),

            SmoothPageIndicator(
              controller: _pageController,
              count: _pages.length,
              effect: const ExpandingDotsEffect(
                activeDotColor: _primaryGreen,
                dotColor: Color(0xFFCBD5E1),
                dotHeight: 8,
                dotWidth: 8,
                expansionFactor: 3,
                spacing: 6,
              ),
            ),

            const SizedBox(height: 24),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _canProceed
                      ? () {
                          if (_currentPage < _pages.length - 1) {
                            _pageController.nextPage(
                              duration: const Duration(milliseconds: 400),
                              curve: Curves.easeInOut,
                            );
                          } else {
                            _concluirOnboarding();
                          }
                        }
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryGreen,
                    disabledBackgroundColor: const Color(0xFFCBD5E1),
                    disabledForegroundColor: const Color(0xFF64748B),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    _currentPage == _pages.length - 1
                        ? 'Começar Agora'
                        : (_canProceed ? 'Próximo' : 'Conceda as permissões acima'),
                    style: TextStyle(
                      color: _canProceed ? Colors.white : const Color(0xFF64748B),
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildSecurityItem(IconData icon, String title, String description) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _softGreenBg,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 20, color: _primaryGreen),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF64748B),
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPermissionCard({
    required IconData icon,
    required String title,
    required String description,
    required bool isGranted,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: isGranted ? null : onTap,
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isGranted ? _primaryGreen : const Color(0xFFE2E8F0),
            width: isGranted ? 1.5 : 1,
          ),
          boxShadow: const [
            BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 3)),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isGranted ? _softGreenBg : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                icon,
                color: isGranted ? _primaryGreen : const Color(0xFF475569),
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: isGranted ? _softGreenBg : _primaryGreen,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isGranted) ...[
                    const Icon(Icons.check_rounded, size: 15, color: _primaryGreen),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    isGranted ? 'Ativo' : 'Permitir',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: isGranted ? _primaryGreen : Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureIcon(IconData icon, String label) {
    return Container(
      width: 92,
      height: 92,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 28, color: _primaryGreen),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E293B),
            ),
          ),
        ],
      ),
    );
  }
}