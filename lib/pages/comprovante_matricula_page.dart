// Tela nativa do Comprovante de Matrícula, exibindo dados do curso, busca e turmas.
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../parsers/comprovante_matricula_parser.dart';
import '../theme/app_theme.dart';
import '../utils/sigaa_horario_formatter.dart';
import '../widgets/sigaa_svg_icon.dart';
import '../widgets/sigaa_ui_components.dart';

class ComprovanteMatriculaPage extends StatefulWidget {
  final ComprovanteMatriculaData data;
  final WebViewController controller;
  final VoidCallback? onVoltar;

  const ComprovanteMatriculaPage({
    super.key,
    required this.data,
    required this.controller,
    this.onVoltar,
  });

  @override
  State<ComprovanteMatriculaPage> createState() =>
      _ComprovanteMatriculaPageState();
}

class _ComprovanteMatriculaPageState extends State<ComprovanteMatriculaPage> {
  final TextEditingController _searchController = TextEditingController();
  String _termoBusca = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _voltarAoPortal() async {
    await widget.controller.runJavaScript('''
      (function() {
        var link = document.querySelector('a[href*="verPortalDiscente.do"]');
        if (link) { link.click(); }
        else { window.location.href = '/sigaa/portais/discente/discente.jsf'; }
      })();
    ''');
  }

  List<TurmaMatriculada> get _turmasFiltradas {
    final query = _termoBusca.trim().toLowerCase();
    if (query.isEmpty) return widget.data.turmas;

    return widget.data.turmas.where((t) {
      return t.componente.toLowerCase().contains(query) ||
          t.codigo.toLowerCase().contains(query) ||
          t.docente.toLowerCase().contains(query) ||
          t.local.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final turmasVisiveis = _turmasFiltradas;

    return Scaffold(
      backgroundColor: AppColors.bgPage,
      body: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SigaaHeader(
              tag: 'IFPA • Comprovante',
              title: widget.data.nome,
              subtitle: 'Matrícula: ${widget.data.matricula}',
              onBack: widget.onVoltar ?? _voltarAoPortal,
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

            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text(
                      'DADOS DO CURSO',
                      style: TextStyle(
                        color: AppColors.sectionTitle,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),

                  // Card de Dados do Curso
                  Container(
                    margin: const EdgeInsets.only(bottom: 24),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.border),
                      boxShadow: AppShadows.card,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.data.curso,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMain,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _DadoLinha(
                                label: 'Período:',
                                valor: widget.data.periodo,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _DadoLinha(
                                label: 'Nível:',
                                valor: widget.data.nivel,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _DadoLinha(
                                label: 'Vínculo:',
                                valor: widget.data.vinculo,
                                valorColor: AppColors.primary,
                                valorBold: true,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _DadoLinha(
                                label: 'Campus:',
                                valor: widget.data.campus,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _DadoLinha(
                                label: 'Início:',
                                valor: widget.data.dataInicio,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _DadoLinha(
                                label: 'Fim:',
                                valor: widget.data.dataFim,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Divider(color: AppColors.border, height: 1),
                        const SizedBox(height: 12),
                        _DadoLinha(
                          label: 'Forma de Ingresso:',
                          valor: widget.data.formaIngresso,
                          fontSize: 12,
                        ),
                      ],
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'TURMAS MATRICULADAS',
                          style: TextStyle(
                            color: AppColors.sectionTitle,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                          ),
                        ),
                        Text(
                          '${turmasVisiveis.length}/${widget.data.turmas.length}',
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Barra de pesquisa simples (fundo branco puro)
                  if (widget.data.turmas.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (value) {
                          setState(() => _termoBusca = value);
                        },
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textMain,
                        ),
                        decoration: InputDecoration(
                          filled: false,
                          hintText: 'Pesquisar matéria, código ou docente...',
                          hintStyle: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textMuted,
                          ),
                          prefixIcon: const Padding(
                            padding: EdgeInsets.all(13),
                            child: SigaaSvgIcon(
                              'search',
                              size: 16,
                              color: AppColors.textMuted,
                            ),
                          ),
                          prefixIconConstraints: const BoxConstraints(
                            minWidth: 42,
                            minHeight: 42,
                          ),
                          suffixIcon: _termoBusca.isNotEmpty
                              ? IconButton(
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _termoBusca = '');
                                  },
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: AppColors.textMuted,
                                  ),
                                )
                              : null,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),

                  if (widget.data.turmas.isEmpty)
                    const SigaaEmptyBox(
                      'Nenhuma turma identificada nos seletores atuais.',
                    )
                  else if (turmasVisiveis.isEmpty)
                    const SigaaEmptyBox(
                      'Nenhuma matéria encontrada para essa pesquisa.',
                    )
                  else
                    ...turmasVisiveis.map(_buildTurmaCard),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTurmaCard(TurmaMatriculada turma) {
    final horarioFormatado =
        SigaaHorarioFormatter.formatarParaTodas(turma.horario);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Linha superior: Código + Badge Status
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (turma.codigo.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    turma.codigo.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                      height: 1.1,
                    ),
                  ),
                )
              else
                const SizedBox.shrink(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryBg,
                  borderRadius: BorderRadius.circular(50),
                ),
                child: Text(
                  turma.status.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                    height: 1.1,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // MATÉRIA
          Text(
            turma.componente,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textMain,
              height: 1.3,
            ),
          ),

          // Professor: ...
          if (turma.docente.isNotEmpty) ...[
            const SizedBox(height: 6),
            _DadoLinha(
              label: 'Professor:',
              valor: turma.docente,
            ),
          ],

          // Turma: ...
          if (turma.turma.isNotEmpty) ...[
            const SizedBox(height: 4),
            _DadoLinha(
              label: 'Turma:',
              valor: turma.turma,
            ),
          ],

          // (data de modulo)
          if (turma.periodoModulo.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              turma.periodoModulo,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],

          const SizedBox(height: 12),

          // Local: ...
          if (turma.local.isNotEmpty)
            _InfoLinhaCard(
              iconName: 'pin',
              label: 'Local:',
              valor: turma.local,
            ),

          if (turma.local.isNotEmpty && turma.tipo.isNotEmpty)
            const SizedBox(height: 6),

          // Tipo: ...
          if (turma.tipo.isNotEmpty)
            _InfoLinhaCard(
              iconName: 'info',
              label: 'Tipo:',
              valor: turma.tipo,
            ),

          const SizedBox(height: 12),

          // Horário formatado em card neutro limpo
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: Center(
                    child: SigaaSvgIcon(
                      'clock',
                      size: 14,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      style: const TextStyle(
                        fontFamily: 'Oxanium',
                        fontSize: 12.5,
                        color: AppColors.textMain,
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                      ),
                      children: [
                        const TextSpan(
                          text: 'Horário: ',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        TextSpan(text: horarioFormatado),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoLinhaCard extends StatelessWidget {
  final String iconName;
  final String label;
  final String valor;

  const _InfoLinhaCard({
    required this.iconName,
    required this.label,
    required this.valor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 18,
          height: 18,
          child: Center(
            child: SigaaSvgIcon(
              iconName,
              size: 14,
              color: AppColors.primary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text.rich(
            TextSpan(
              style: const TextStyle(
                fontFamily: 'Oxanium',
                fontSize: 13,
                color: Color(0xFF334155),
                height: 1.35,
              ),
              children: [
                TextSpan(
                  text: '$label ',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                TextSpan(text: valor),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DadoLinha extends StatelessWidget {
  final String label;
  final String valor;
  final Color? valorColor;
  final bool valorBold;
  final double fontSize;

  const _DadoLinha({
    required this.label,
    required this.valor,
    this.valorColor,
    this.valorBold = false,
    this.fontSize = 13,
  });

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        style: TextStyle(
          fontFamily: 'Oxanium',
          fontSize: fontSize,
          color: AppColors.textMuted,
        ),
        children: [
          TextSpan(
            text: '$label ',
            style: const TextStyle(
              color: Color(0xFF334155),
              fontWeight: FontWeight.w700,
            ),
          ),
          TextSpan(
            text: valor,
            style: TextStyle(
              color: valorColor ?? AppColors.textMuted,
              fontWeight: valorBold ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}