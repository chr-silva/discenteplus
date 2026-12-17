// Tela nativa do Boletim de Notas agrupado por período letivo e disciplina.
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../parsers/notas_parser.dart';
import '../theme/app_theme.dart';
import '../widgets/sigaa_svg_icon.dart';
import '../widgets/sigaa_ui_components.dart';

class NotasPage extends StatefulWidget {
  final BoletimNotasData data;
  final WebViewController controller;
  final VoidCallback? onVoltar;

  const NotasPage({
    super.key,
    required this.data,
    required this.controller,
    this.onVoltar,
  });

  @override
  State<NotasPage> createState() => _NotasPageState();
}

class _NotasPageState extends State<NotasPage> {
  final Set<String> _expandidos = {};

  Future<void> _voltarAoPortal() async {
    await widget.controller.runJavaScript('''
      (function() {
        var link = document.querySelector('a[href*="verPortalDiscente.do"]');
        if (link) { link.click(); }
        else { window.location.href = '/sigaa/portais/discente/discente.jsf'; }
      })();
    ''');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgPage,
      body: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SigaaHeader(
              tag: 'IFPA • Boletim Eletrônico',
              title: widget.data.nomeAluno,
              subtitle: 'Matrícula: ${widget.data.matriculaAluno}',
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
                  'barChart',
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
                      'ESTRUTURA DE ENSINO',
                      style: TextStyle(
                        color: AppColors.sectionTitle,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  SigaaCard(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const SigaaSvgIcon(
                          'graduationCap',
                          color: AppColors.primary,
                          size: 22,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            widget.data.cursoAluno,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMain,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Padding(
                    padding: EdgeInsets.only(top: 4, bottom: 8),
                    child: Text(
                      'TOQUE EM UMA MATÉRIA PARA VER AS AVALIAÇÕES',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),

                  if (widget.data.periodos.isEmpty)
                    const SigaaEmptyBox('Nenhum registro de notas processado.')
                  else
                    ...widget.data.periodos.map(_buildBlocoPeriodo),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBlocoPeriodo(PeriodoNotas periodo) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 24, bottom: 12),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'SEMESTRE ${periodo.periodoLetivo.toUpperCase()}',
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
        ...periodo.disciplinas.asMap().entries.map((entry) {
          final chave = '${periodo.periodoLetivo}_${entry.key}_${entry.value.codigo}';
          return _buildCardMateriaNota(entry.value, chave);
        }),
      ],
    );
  }

  Widget _buildCardMateriaNota(DisciplinaNota d, String chave) {
    final expandido = _expandidos.contains(chave);
    final sitUpper = d.situacao.toUpperCase();

    Color corBordaCard = const Color(0xFFCBD5E1);
    Color corStatus = const Color(0xFF334155);
    Color fundoStatus = const Color(0xFFF1F5F9);

    if (sitUpper.contains('APROVADO')) {
      corBordaCard = const Color(0xFFA7F3D0);
      corStatus = AppColors.primary;
      fundoStatus = AppColors.primaryBg;
    } else if (sitUpper.contains('REPROVADO')) {
      corBordaCard = const Color(0xFFFECACA);
      corStatus = AppColors.danger;
      fundoStatus = const Color(0xFFFEF2F2);
    } else if (sitUpper.contains('MATRICULADO') || sitUpper.contains('CURSANDO')) {
      corBordaCard = AppColors.primary;
      corStatus = AppColors.primary;
      fundoStatus = AppColors.primaryBg;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: corBordaCard, width: 2),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Cabeçalho clicável (<summary>)
          InkWell(
            onTap: () {
              setState(() {
                if (expandido) {
                  _expandidos.remove(chave);
                } else {
                  _expandidos.add(chave);
                }
              });
            },
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              child: Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (d.codigo.isNotEmpty)
                            Container(
                              margin: const EdgeInsets.only(bottom: 6),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryBg,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                d.codigo.toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          Text(
                            d.disciplina,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textMain,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: fundoStatus,
                      borderRadius: BorderRadius.circular(50),
                    ),
                    child: Text(
                      d.situacao.toUpperCase(),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: corStatus,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SigaaSvgIcon(
                    expandido ? 'chevronUp' : 'chevronDown',
                    color: AppColors.textMuted,
                    size: 18,
                  ),
                ],
              ),
            ),
          ),

          // Detalhes das avaliações (expansível)
          if (expandido)
            Container(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(color: Color(0xFFF1F5F9)),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 14, bottom: 8),
                    child: Text(
                      'AVALIAÇÕES',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),

                  // Grid das 4 avaliações (AV1..AV4)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.inputBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFF1F5F9)),
                    ),
                    child: IntrinsicHeight(
                      child: Row(
                        children: [
                          Expanded(child: _AvalItem(label: 'AV1', valor: d.aval1)),
                          const VerticalDivider(color: AppColors.border, width: 1),
                          Expanded(child: _AvalItem(label: 'AV2', valor: d.aval2)),
                          const VerticalDivider(color: AppColors.border, width: 1),
                          Expanded(child: _AvalItem(label: 'AV3', valor: d.aval3)),
                          const VerticalDivider(color: AppColors.border, width: 1),
                          Expanded(child: _AvalItem(label: 'AV4', valor: d.aval4)),
                        ],
                      ),
                    ),
                  ),

                  // Calculadora de Meta (28 pontos)
                  _buildMetaBox(d),

                  // Rodapé (Média Atual, Média Final, Recuperação e Faltas)
                  const SizedBox(height: 14),
                  const Divider(color: AppColors.border, height: 1),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            RichText(
                              text: TextSpan(
                                style: const TextStyle(
                                  fontFamily: 'Oxanium',
                                  fontSize: 12,
                                  color: AppColors.textMuted,
                                ),
                                children: [
                                  const TextSpan(text: 'Média Atual: '),
                                  TextSpan(
                                    text: d.somaAtual.toStringAsFixed(1),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const TextSpan(
                                    text: '  |  ',
                                    style: TextStyle(color: Color(0xFFCBD5E1)),
                                  ),
                                  const TextSpan(text: 'Média Final: '),
                                  TextSpan(
                                    text: d.resultado,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textMain,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (d.recuperacao.isNotEmpty &&
                                d.recuperacao != '--' &&
                                d.recuperacao != '-')
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Row(
                                  children: [
                                    const SigaaSvgIcon(
                                      'refreshCw',
                                      size: 13,
                                      color: AppColors.danger,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Recuperação: ${d.recuperacao}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.danger,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                      RichText(
                        text: TextSpan(
                          style: const TextStyle(
                            fontFamily: 'Oxanium',
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          ),
                          children: [
                            const TextSpan(text: 'Faltas: '),
                            TextSpan(
                              text: d.faltas,
                              style: const TextStyle(
                                color: AppColors.danger,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMetaBox(DisciplinaNota d) {
    const double metaTotal = 28.0;
    const double maxNotaPorAvaliacao = 10.0;
    final sitUpper = d.situacao.toUpperCase();

    if (sitUpper.contains('APROVADO') || d.somaAtual >= metaTotal) {
      return Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.primaryBg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SigaaSvgIcon(
              'checkCircle',
              size: 15,
              color: AppColors.primary,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                'Aprovado por média (${d.somaAtual.toStringAsFixed(1)} pts)',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (sitUpper.contains('REPROVADO')) {
      return Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF2F2),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SigaaSvgIcon(
              'xCircle',
              size: 15,
              color: AppColors.danger,
            ),
            SizedBox(width: 6),
            Flexible(
              child: Text(
                'Disciplina encerrada sem atingir a média.',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.danger,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final quantoFalta = (metaTotal - d.somaAtual).clamp(0.0, metaTotal);
    final maximoPossivelRestante = d.avaliacoesPendentes * maxNotaPorAvaliacao;

    if (d.avaliacoesPendentes > 0) {
      if (quantoFalta > maximoPossivelRestante) {
        return Container(
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFFEF2F2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFFECACA)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  SigaaSvgIcon(
                    'alertTriangle',
                    size: 16,
                    color: AppColors.danger,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Inviável passar direto',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.danger,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              RichText(
                text: TextSpan(
                  style: const TextStyle(
                    fontFamily: 'Oxanium',
                    color: AppColors.textMuted,
                    fontSize: 11,
                    height: 1.4,
                  ),
                  children: [
                    const TextSpan(text: 'Faltam '),
                    TextSpan(
                      text: '${quantoFalta.toStringAsFixed(1)} pts',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    TextSpan(
                      text:
                          ', mas o máximo possível nas ${d.avaliacoesPendentes} prova(s) restante(s) é ',
                    ),
                    TextSpan(
                      text: '${maximoPossivelRestante.toStringAsFixed(1)} pts',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const TextSpan(text: '. Encaminhado para recuperação.'),
                  ],
                ),
              ),
            ],
          ),
        );
      }

      final mediaNecessaria = quantoFalta / d.avaliacoesPendentes;
      return Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBEB),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFFEF3C7)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'META (28 PTS):',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFB45309),
                    letterSpacing: 0.5,
                  ),
                ),
                RichText(
                  text: TextSpan(
                    style: const TextStyle(
                      fontFamily: 'Oxanium',
                      fontSize: 13,
                      color: Color(0xFFB45309),
                    ),
                    children: [
                      const TextSpan(text: 'Faltam '),
                      TextSpan(
                        text: '${quantoFalta.toStringAsFixed(1)} pts',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            RichText(
              text: TextSpan(
                style: const TextStyle(
                  fontFamily: 'Oxanium',
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
                children: [
                  TextSpan(
                    text:
                        'Média necessária em ${d.avaliacoesPendentes} avaliação(ões) restante(s): ',
                  ),
                  TextSpan(
                    text: mediaNecessaria.toStringAsFixed(1),
                    style: const TextStyle(
                      color: Color(0xFFB45309),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const TextSpan(text: ' cada.'),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        'Todas as notas lançadas. Soma: ${d.somaAtual.toStringAsFixed(1)} (Mínimo: 28)',
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 11,
          color: AppColors.danger,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _AvalItem extends StatelessWidget {
  final String label;
  final String valor;

  const _AvalItem({required this.label, required this.valor});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            color: AppColors.textMuted,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          valor,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.textMain,
          ),
        ),
      ],
    );
  }
}