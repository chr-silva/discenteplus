// Código do Skeleton Loading NÃO IMPLEMENTADO
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'sigaa_svg_icon.dart';
import 'sigaa_ui_components.dart';

class SigaaShimmer extends StatefulWidget {
  final Widget child;
  const SigaaShimmer({super.key, required this.child});

  @override
  State<SigaaShimmer> createState() => _SigaaShimmerState();
}

class _SigaaShimmerState extends State<SigaaShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    // Ritmo de 1.7s por ciclo, esquerda -> direita
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1700),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        final slide = (_ctrl.value * 2) - 1;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment(-1.0 + slide, 0.0),
              end: Alignment(1.0 + slide, 0.0),
              colors: const [
                Color(0xFFE6EBF1),
                Color(0xFFF8FAFC),
                Color(0xFFE6EBF1),
              ],
              stops: const [0.15, 0.5, 0.85],
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

class SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;

  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.radius = 8,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFE6EBF1),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class SkeletonCircle extends StatelessWidget {
  final double size;
  const SkeletonCircle({super.key, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: Color(0xFFE6EBF1),
        shape: BoxShape.circle,
      ),
    );
  }
}

class SigaaPageSkeleton extends StatelessWidget {
  final String pageType;
  final VoidCallback? onBack;

  const SigaaPageSkeleton({
    super.key,
    required this.pageType,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Carregando conteúdo da página',
      liveRegion: true,
      child: ExcludeSemantics(
        child: _buildByType(context),
      ),
    );
  }

  Widget _buildByType(BuildContext context) {
    switch (pageType) {
      case 'portal':
        return _buildPortalSkeleton();
      case 'notas':
        return _buildNotasSkeleton();
      case 'matricula':
        return _buildComprovanteMatriculaSkeleton();
      case 'turma_virtual':
        return _buildTurmaVirtualSkeleton(context);
      case 'participantes_turma':
        return _buildParticipantesSkeleton();
      case 'perfil_discente':
        return _buildPerfilSkeleton();
      case 'forum_lista':
        return _buildForumListaSkeleton();
      case 'forum_thread':
        return _buildForumThreadSkeleton(context);
      default:
        return _buildGenericoSkeleton();
    }
  }

  ///DiscentePage
  Widget _buildPortalSkeleton() {
    return Scaffold(
      backgroundColor: AppColors.bgPage,
      body: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SigaaHeader(
              tag: 'Portal do Aluno',
              title: 'Portal Discente',
              subtitle: 'Sincronizando dados com o SIGAA...',
            ),
            SigaaShimmer(
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Row(
                        children: [
                          SkeletonCircle(size: 56),
                          SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SkeletonBox(width: 170, height: 15),
                                SizedBox(height: 8),
                                SkeletonBox(width: 120, height: 12),
                                SizedBox(height: 8),
                                SkeletonBox(width: 200, height: 11),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    const SkeletonBox(width: 145, height: 14),
                    const SizedBox(height: 12),
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.05,
                      children: List.generate(
                        4,
                        (_) => Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SkeletonBox(width: 64, height: 12, radius: 6),
                              SizedBox(height: 12),
                              SkeletonBox(height: 14),
                              SizedBox(height: 6),
                              SkeletonBox(width: 100, height: 14),
                              Spacer(),
                              SkeletonBox(width: 85, height: 11),
                            ],
                          ),
                        ),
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

  ///NotasPage
  Widget _buildNotasSkeleton() {
    return Scaffold(
      backgroundColor: AppColors.bgPage,
      body: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SigaaHeader(
              tag: 'IFPA • Boletim Eletrônico',
              title: 'Minhas Notas',
              subtitle: 'Carregando avaliações...',
              onBack: onBack,
              trailing: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.center,
                child: const SigaaSvgIcon(
                  'barChart',
                  color: Colors.white,
                  size: 24,
                ),
              ),
            ),
            SigaaShimmer(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: SkeletonBox(width: 145, height: 12, radius: 6),
                      ),
                    ),
                    // Card ESTRUTURA DE ENSINO
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Row(
                        children: [
                          SkeletonBox(width: 22, height: 22, radius: 6),
                          SizedBox(width: 10),
                          Expanded(child: SkeletonBox(height: 14)),
                        ],
                      ),
                    ),
                    // Dica centralizada
                    const Center(
                      child: SkeletonBox(width: 230, height: 10, radius: 5),
                    ),
                    // Cabeçalho de Semestre
                    const Padding(
                      padding: EdgeInsets.only(top: 24, bottom: 12),
                      child: Row(
                        children: [
                          SkeletonCircle(size: 8),
                          SizedBox(width: 8),
                          SkeletonBox(width: 125, height: 12, radius: 6),
                        ],
                      ),
                    ),
                    // Cards de Disciplinas (borda 2px, badge código, título e pílula status)
                    ...List.generate(
                      4,
                      (_) => Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 16,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: const Color(0xFFE2E8F0),
                            width: 2,
                          ),
                        ),
                        child: const Row(
                          children: [
                            Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(right: 10),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SkeletonBox(width: 68, height: 16, radius: 6),
                                    SizedBox(height: 8),
                                    SkeletonBox(height: 14),
                                    SizedBox(height: 5),
                                    SkeletonBox(width: 150, height: 14),
                                  ],
                                ),
                              ),
                            ),
                            SkeletonBox(width: 78, height: 22, radius: 50),
                            SizedBox(width: 8),
                            SkeletonBox(width: 18, height: 18, radius: 4),
                          ],
                        ),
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

  /// ComprovanteMatriculaPage
  Widget _buildComprovanteMatriculaSkeleton() {
    return Scaffold(
      backgroundColor: AppColors.bgPage,
      body: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SigaaHeader(
              tag: 'IFPA • Comprovante',
              title: 'Comprovante de Matrícula',
              subtitle: 'Carregando turmas matriculadas...',
              onBack: onBack,
              trailing: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.center,
                child: const SigaaSvgIcon(
                  'fileText',
                  color: Colors.white,
                  size: 24,
                ),
              ),
            ),
            SigaaShimmer(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: SkeletonBox(width: 125, height: 12, radius: 6),
                      ),
                    ),
                    // Card DADOS DO CURSO
                    Container(
                      margin: const EdgeInsets.only(bottom: 24),
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SkeletonBox(width: 230, height: 15),
                          SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(child: SkeletonBox(height: 12)),
                              SizedBox(width: 16),
                              Expanded(child: SkeletonBox(height: 12)),
                            ],
                          ),
                          SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(child: SkeletonBox(height: 12)),
                              SizedBox(width: 16),
                              Expanded(child: SkeletonBox(height: 12)),
                            ],
                          ),
                          SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(child: SkeletonBox(height: 12)),
                              SizedBox(width: 16),
                              Expanded(child: SkeletonBox(height: 12)),
                            ],
                          ),
                          SizedBox(height: 14),
                          Divider(color: AppColors.border, height: 1),
                          SizedBox(height: 12),
                          SkeletonBox(width: 210, height: 12),
                        ],
                      ),
                    ),
                    // Título TURMAS MATRICULADAS + contador
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          SkeletonBox(width: 155, height: 12, radius: 6),
                          SkeletonBox(width: 34, height: 12, radius: 6),
                        ],
                      ),
                    ),
                    // Barra de pesquisa
                    Container(
                      height: 46,
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                    ),
                    // Cards de Turmas Matriculadas
                    ...List.generate(
                      2,
                      (_) => Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                SkeletonBox(width: 68, height: 20, radius: 6),
                                SkeletonBox(width: 84, height: 20, radius: 50),
                              ],
                            ),
                            SizedBox(height: 12),
                            SkeletonBox(width: 220, height: 15),
                            SizedBox(height: 8),
                            SkeletonBox(width: 185, height: 12),
                            SizedBox(height: 6),
                            SkeletonBox(width: 110, height: 12),
                            SizedBox(height: 14),
                            SkeletonBox(width: 175, height: 12),
                            SizedBox(height: 12),
                            SkeletonBox(height: 38, radius: 12),
                          ],
                        ),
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

  ///TurmaVirtualPage
  Widget _buildTurmaVirtualSkeleton(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgPage,
      body: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header idêntico ao da TurmaVirtualPage
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(
                10,
                MediaQuery.of(context).padding.top + 16,
                20,
                24,
              ),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.primary, AppColors.primaryLight],
                ),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(24),
                ),
                boxShadow: AppShadows.header,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: onBack,
                    icon: const SigaaSvgIcon(
                      'chevronLeft',
                      size: 26,
                      color: Colors.white,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'TURMA VIRTUAL',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        const Text(
                          'Carregando disciplina...',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SigaaShimmer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Botão Participantes (44px)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Card Última Notícia (borda esquerda 4px)
                        Container(
                          margin: const EdgeInsets.only(bottom: 20),
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: const BoxDecoration(
                              border: Border(
                                left: BorderSide(
                                  color: Color(0xFFCBD5E1),
                                  width: 4,
                                ),
                              ),
                            ),
                            child: const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SkeletonBox(width: 110, height: 11, radius: 5),
                                SizedBox(height: 8),
                                SkeletonBox(width: 210, height: 14),
                                SizedBox(height: 8),
                                SkeletonBox(height: 12),
                                SizedBox(height: 5),
                                SkeletonBox(width: 190, height: 12),
                              ],
                            ),
                          ),
                        ),
                        // Título TÓPICOS DE AULA E MATERIAIS
                        const Padding(
                          padding: EdgeInsets.only(bottom: 14),
                          child: Row(
                            children: [
                              SkeletonBox(width: 16, height: 16, radius: 4),
                              SizedBox(width: 6),
                              SkeletonBox(width: 210, height: 12, radius: 6),
                            ],
                          ),
                        ),
                        // Cards de Tópicos + itens de material
                        ...List.generate(
                          2,
                          (_) => Container(
                            margin: const EdgeInsets.only(bottom: 16),
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: const Color(0xFFF1F5F9)),
                            ),
                            child: const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SkeletonBox(width: 200, height: 15),
                                SizedBox(height: 8),
                                SkeletonBox(height: 12),
                                SizedBox(height: 5),
                                SkeletonBox(width: 240, height: 12),
                                SizedBox(height: 12),
                                SkeletonBox(height: 44, radius: 12),
                                SizedBox(height: 8),
                                SkeletonBox(height: 44, radius: 12),
                              ],
                            ),
                          ),
                        ),
                      ],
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

  ///ParticipantesPage
  Widget _buildParticipantesSkeleton() {
    return Scaffold(
      backgroundColor: AppColors.bgPage,
      body: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SigaaHeader(
              tag: 'Turma Virtual',
              title: 'Participantes',
              subtitle: 'Carregando docentes e alunos...',
              onBack: onBack,
            ),
            SigaaShimmer(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Card de Docente (borda esquerda 5px + avatar 56x56)
                    Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: const BoxDecoration(
                          border: Border(
                            left: BorderSide(
                              color: Color(0xFFCBD5E1),
                              width: 5,
                            ),
                          ),
                        ),
                        child: const Row(
                          children: [
                            SkeletonCircle(size: 56),
                            SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      SkeletonBox(
                                        width: 64,
                                        height: 16,
                                        radius: 6,
                                      ),
                                      SizedBox(width: 6),
                                      SkeletonBox(
                                        width: 82,
                                        height: 16,
                                        radius: 6,
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: 6),
                                  SkeletonBox(width: 175, height: 15),
                                  SizedBox(height: 5),
                                  SkeletonBox(width: 130, height: 12),
                                  SizedBox(height: 5),
                                  SkeletonBox(width: 160, height: 11),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Barra de Busca
                    Container(
                      height: 48,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                    ),
                    // Chips de filtro (Todos / Online agora)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 16),
                      child: Row(
                        children: [
                          SkeletonBox(width: 96, height: 32, radius: 20),
                          SizedBox(width: 8),
                          SkeletonBox(width: 112, height: 32, radius: 20),
                        ],
                      ),
                    ),
                    // Grid 2 colunas de Alunos (childAspectRatio: 1.05, avatar 52x52)
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: EdgeInsets.zero,
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.05,
                      children: List.generate(
                        4,
                        (_) => Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SkeletonCircle(size: 52),
                              SizedBox(height: 10),
                              SkeletonBox(width: 112, height: 13),
                              SizedBox(height: 5),
                              SkeletonBox(width: 78, height: 11),
                            ],
                          ),
                        ),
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

  ///PerfilDiscente
  Widget _buildPerfilSkeleton() {
    return Scaffold(
      backgroundColor: AppColors.bgPage,
      body: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Column(
          children: [
            SigaaHeader(
              tag: 'Portal Discente',
              title: 'Editar Perfil',
              subtitle: 'Carregando informações pessoais...',
              onBack: onBack,
            ),
            SigaaShimmer(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Column(
                        children: [
                          SkeletonBox(width: 100, height: 125, radius: 14),
                          SizedBox(height: 14),
                          SkeletonBox(height: 44, radius: 14),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SkeletonBox(width: 130, height: 13),
                          SizedBox(height: 8),
                          SkeletonBox(height: 76, radius: 12),
                          SizedBox(height: 16),
                          SkeletonBox(width: 130, height: 13),
                          SizedBox(height: 8),
                          SkeletonBox(height: 76, radius: 12),
                        ],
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

  /// ForumListaPage
  Widget _buildForumListaSkeleton() {
    return Scaffold(
      backgroundColor: AppColors.bgPage,
      body: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SigaaHeader(
              tag: 'Comunidade Acadêmica',
              title: 'Fórum do Curso',
              subtitle:
                  'Este ambiente é destinado para discussões e avisos relacionados ao seu curso.',
              onBack: onBack,
            ),
            SigaaShimmer(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 2 botões superiores lado a lado (height 46)
                    const Row(
                      children: [
                        Expanded(child: SkeletonBox(height: 46, radius: 14)),
                        SizedBox(width: 10),
                        Expanded(child: SkeletonBox(height: 46, radius: 14)),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: SkeletonBox(width: 155, height: 12, radius: 6),
                      ),
                    ),
                    // Cards de tópicos (avatar 38x38, autor/matrícula, badge respostas, título e data)
                    ...List.generate(
                      3,
                      (_) => Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                SkeletonCircle(size: 38),
                                SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      SkeletonBox(width: 150, height: 14),
                                      SizedBox(height: 5),
                                      SkeletonBox(width: 115, height: 10),
                                    ],
                                  ),
                                ),
                                SkeletonBox(width: 46, height: 22, radius: 50),
                              ],
                            ),
                            SizedBox(height: 14),
                            SkeletonBox(height: 15),
                            SizedBox(height: 6),
                            SkeletonBox(width: 210, height: 15),
                            SizedBox(height: 14),
                            SkeletonBox(width: 155, height: 11),
                          ],
                        ),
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

  /// ForumThreadPage
  Widget _buildForumThreadSkeleton(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgPage,
      body: Column(
        children: [
          // Header idêntico ao ForumThreadPage
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              14,
              MediaQuery.of(context).padding.top + 16,
              20,
              24,
            ),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primary, AppColors.primaryLight],
              ),
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(28),
              ),
              boxShadow: AppShadows.header,
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: onBack,
                  icon: const SigaaSvgIcon(
                    'chevronLeft',
                    color: Colors.white,
                    size: 26,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Carregando discussão...',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'TÓPICO DE DISCUSSÃO',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.white.withValues(alpha: 0.85),
                          letterSpacing: 0.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Lista de mensagens (avatar 42x42 + metadados + balão assimétrico)
          Expanded(
            child: SigaaShimmer(
              child: ListView.builder(
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                itemCount: 4,
                itemBuilder: (_, index) {
                  final alturaBalao = index == 0 ? 96.0 : 68.0;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFF1F5F9)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SkeletonCircle(size: 42),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  SkeletonBox(width: 120, height: 13),
                                  SizedBox(width: 8),
                                  SkeletonBox(width: 75, height: 10),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Container(
                                width: double.infinity,
                                height: alturaBalao,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFE6EBF1),
                                  borderRadius: BorderRadius.only(
                                    topLeft: Radius.circular(4),
                                    topRight: Radius.circular(16),
                                    bottomLeft: Radius.circular(16),
                                    bottomRight: Radius.circular(16),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),

          // Barra de resposta fixa no rodapé idêntica à ForumThreadPage
          Container(
            padding: EdgeInsets.fromLTRB(
              16,
              12,
              16,
              12 + MediaQuery.of(context).padding.bottom,
            ),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: const SigaaShimmer(
              child: Row(
                children: [
                  Expanded(child: SkeletonBox(height: 44, radius: 999)),
                  SizedBox(width: 10),
                  SkeletonCircle(size: 42),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGenericoSkeleton() {
    return const Scaffold(
      backgroundColor: AppColors.bgPage,
      body: Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
        ),
      ),
    );
  }
}