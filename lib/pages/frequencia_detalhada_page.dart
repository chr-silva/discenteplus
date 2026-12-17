// Tela nativa de Frequência Detalhada (filtro de período e mapa visual de presenças/faltas).
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../parsers/frequencia_detalhada_parser.dart';
import '../theme/app_theme.dart';
import '../widgets/sigaa_svg_icon.dart';
import '../widgets/sigaa_ui_components.dart';

enum _FiltroDisciplina { todas, comFaltas, emAtencao }

enum _OrdenacaoDisciplina { maisFaltas, menosFaltas, alfabetica }

class FrequenciaDetalhadaPage extends StatefulWidget {
  final FrequenciaDetalhadaData data;
  final WebViewController controller;
  final VoidCallback? onVoltar;

  const FrequenciaDetalhadaPage({
    super.key,
    required this.data,
    required this.controller,
    this.onVoltar,
  });

  @override
  State<FrequenciaDetalhadaPage> createState() =>
      _FrequenciaDetalhadaPageState();
}

class _FrequenciaDetalhadaPageState extends State<FrequenciaDetalhadaPage> {
  late String _periodoSelecionado;
  bool _enviandoFiltro = false;

  _FiltroDisciplina _filtroDisciplina = _FiltroDisciplina.todas;
  _OrdenacaoDisciplina _ordenacao = _OrdenacaoDisciplina.maisFaltas;

  final Set<String> _expandidos = {};
  final Map<String, String> _filtroDiasPorDisc =
      {}; // 'todos' | 'faltas' | 'nao_lancadas'

  static const Color _primarySoft = Color(0xFFE8F5E9);
  static const Color _safeGreen = Color(0xFF15803D);
  static const Color _amberSoft = Color(0xFFFFFBEB);
  static const Color _amberText = Color(0xFFB45309);
  static const Color _amberBar = Color(0xFFEAB308);
  static const Color _dangerSoft = Color(0xFFFEE2E2);
  static const Color _dangerColor = Color(0xFFDC2626);

  /// Extrai os 4 primeiros dígitos da matrícula (ex: "202522601173" -> 2025).
  int? _extrairAnoIngresso() {
    final matchMatricula =
        RegExp(r'\b(\d{4})\d{6,10}\b').firstMatch(widget.data.discente);
    if (matchMatricula == null) return null;
    final ano = int.tryParse(matchMatricula.group(1)!);
    if (ano == null || ano < 2000 || ano > 2100) return null;
    return ano;
  }

  /// Filtra apenas os períodos letivos a partir do ano de ingresso do aluno.
  List<PeriodoOption> _obterPeriodosValidos() {
    final todos = widget.data.periodos;
    final anoIngresso = _extrairAnoIngresso();
    if (anoIngresso == null) return todos;

    final filtrados = todos.where((p) {
      final matchAno = RegExp(r'\b(20\d{2})\b').firstMatch(p.label);
      if (matchAno == null) return true;
      final anoPeriodo = int.tryParse(matchAno.group(1)!);
      if (anoPeriodo == null) return true;
      return anoPeriodo >= anoIngresso;
    }).toList();

    return filtrados.isNotEmpty ? filtrados : todos;
  }

  @override
  void initState() {
    super.initState();
    final periodosValidos = _obterPeriodosValidos();
    final selectedVal = widget.data.periodoSelecionadoValue;

    if (selectedVal != '0' &&
        selectedVal.isNotEmpty &&
        periodosValidos.any((p) => p.value == selectedVal)) {
      _periodoSelecionado = selectedVal;
    } else if (periodosValidos.isNotEmpty) {
      final vigente = periodosValidos.where(
        (p) => p.label.toLowerCase().contains('vigente'),
      );
      _periodoSelecionado = vigente.isNotEmpty
          ? vigente.first.value
          : periodosValidos.last.value;
    } else {
      _periodoSelecionado = '0';
    }
  }

  Future<void> _gerarFrequencia() async {
    if (_periodoSelecionado == '0' || _enviandoFiltro) return;
    setState(() => _enviandoFiltro = true);

    await widget.controller.runJavaScript('''
      (function() {
        var sel = document.getElementById('form:selectCalendario');
        if (sel) {
          sel.value = '$_periodoSelecionado';
          sel.dispatchEvent(new Event('change', { bubbles: true }));
        }
        setTimeout(function() {
          var btn = document.getElementById('form:confirmar') ||
                    document.querySelector('input[value*="Gerar"]');
          if (btn) btn.click();
        }, 450);
      })();
    ''');
  }

  Future<void> _voltarParaFiltro() async {
    await widget.controller.loadRequest(
      Uri.parse(
        'https://sigaa.ifpa.edu.br/sigaa/ensino/acompanhamento_discente/filtroFrequenciaDetalhada.jsf',
      ),
    );
  }

  List<DisciplinaFrequencia> _obterDisciplinasFiltradasEOrdenadas() {
    final lista = widget.data.disciplinas.where((d) {
      switch (_filtroDisciplina) {
        case _FiltroDisciplina.todas:
          return true;
        case _FiltroDisciplina.comFaltas:
          return d.faltas > 0;
        case _FiltroDisciplina.emAtencao:
          return d.percentualPresenca < 85.0;
      }
    }).toList();

    lista.sort((a, b) {
      switch (_ordenacao) {
        case _OrdenacaoDisciplina.maisFaltas:
          final cmp = b.faltas.compareTo(a.faltas);
          return cmp != 0
              ? cmp
              : a.nomeComponente.compareTo(b.nomeComponente);
        case _OrdenacaoDisciplina.menosFaltas:
          final cmp = a.faltas.compareTo(b.faltas);
          return cmp != 0
              ? cmp
              : a.nomeComponente.compareTo(b.nomeComponente);
        case _OrdenacaoDisciplina.alfabetica:
          return a.nomeComponente
              .toLowerCase()
              .compareTo(b.nomeComponente.toLowerCase());
      }
    });

    return lista;
  }

  String _labelOrdenacao(_OrdenacaoDisciplina ord) {
    switch (ord) {
      case _OrdenacaoDisciplina.maisFaltas:
        return 'Mais faltas';
      case _OrdenacaoDisciplina.menosFaltas:
        return 'Menos faltas';
      case _OrdenacaoDisciplina.alfabetica:
        return 'A–Z';
    }
  }

  void _abrirSeletorOrdenacao() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const Text(
                  'Ordenar disciplinas por',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textMain,
                  ),
                ),
                const SizedBox(height: 12),
                _buildOpcaoOrdenacao(
                  ctx,
                  _OrdenacaoDisciplina.maisFaltas,
                  'Mais faltas primeiro',
                  'Prioriza disciplinas com maior número de faltas',
                  Icons.trending_down_rounded,
                ),
                _buildOpcaoOrdenacao(
                  ctx,
                  _OrdenacaoDisciplina.menosFaltas,
                  'Menos faltas primeiro',
                  'Mostra primeiro as disciplinas com menos faltas',
                  Icons.trending_up_rounded,
                ),
                _buildOpcaoOrdenacao(
                  ctx,
                  _OrdenacaoDisciplina.alfabetica,
                  'Ordem alfabética (A–Z)',
                  'Organiza pelo nome da disciplina',
                  Icons.sort_by_alpha_rounded,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildOpcaoOrdenacao(
    BuildContext ctx,
    _OrdenacaoDisciplina valor,
    String titulo,
    String subtitulo,
    IconData icone,
  ) {
    final selecionada = _ordenacao == valor;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () {
        setState(() => _ordenacao = valor);
        Navigator.of(ctx).pop();
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.bgPage,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selecionada ? AppColors.primary : AppColors.border,
            width: selecionada ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icone,
              size: 20,
              color: selecionada ? AppColors.primary : AppColors.textMuted,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color:
                          selecionada ? AppColors.primary : AppColors.textMain,
                    ),
                  ),
                  Text(
                    subtitulo,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            if (selecionada)
              const Icon(
                Icons.check_circle_rounded,
                color: AppColors.primary,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgPage,
      body: SingleChildScrollView(
        padding: EdgeInsets.only(
          bottom: 36 + MediaQuery.of(context).padding.bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SigaaHeader(
              tag: 'Acompanhamento Acadêmico',
              title: 'Frequência Detalhada',
              subtitle: widget.data.isTelaFiltro
                  ? 'Selecione o período letivo para gerar o mapa'
                  : (widget.data.dataEmissao.isNotEmpty
                      ? 'Emitido em ${widget.data.dataEmissao}'
                      : 'Mapa de presenças e faltas por disciplina'),
              onBack: widget.onVoltar,
              trailing: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.center,
                child: const SigaaSvgIcon(
                  'checkCircle',
                  color: Colors.white,
                  size: 24,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: widget.data.isTelaFiltro
                  ? _buildTelaFiltro()
                  : _buildTelaMapa(),
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // ETAPA 1: SELEÇÃO DE PERÍODO
  // ===========================================================================
  Widget _buildTelaFiltro() {
    final periodosValidos = _obterPeriodosValidos();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SigaaSectionTitle('Critérios de Busca'),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
            boxShadow: AppShadows.card,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.data.discente.isNotEmpty) ...[
                const Text(
                  'DISCENTE',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMuted,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.data.discente,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMain,
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Divider(color: AppColors.border, height: 1),
                ),
              ],
              const Text(
                'Ano / Período Letivo',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMain,
                ),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue:
                    periodosValidos.any((p) => p.value == _periodoSelecionado)
                        ? _periodoSelecionado
                        : null,
                isExpanded: true,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppColors.bgPage,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: AppColors.primary,
                      width: 1.5,
                    ),
                  ),
                ),
                items: periodosValidos.reversed
                    .map(
                      (p) => DropdownMenuItem<String>(
                        value: p.value,
                        child: Text(
                          p.label,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMain,
                          ),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: _enviandoFiltro
                    ? null
                    : (val) {
                        if (val != null) {
                          setState(() => _periodoSelecionado = val);
                        }
                      },
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _enviandoFiltro ? null : _gerarFrequencia,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: _enviandoFiltro
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : const SigaaSvgIcon(
                          'barChart',
                          color: Colors.white,
                          size: 18,
                        ),
                  label: Text(
                    _enviandoFiltro
                        ? 'Gerando relatório...'
                        : 'Gerar Frequência Detalhada',
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // ETAPA 2: MAPA DE FREQUÊNCIA DETALHADO
  // ===========================================================================
  Widget _buildTelaMapa() {
    final percGeral = widget.data.percentualGeral;
    final corGeral = _corPercentual(percGeral);
    final disciplinasVisiveis = _obterDisciplinasFiltradasEOrdenadas();

    final totalTodas = widget.data.disciplinas.length;
    final totalComFaltas =
        widget.data.disciplinas.where((d) => d.faltas > 0).length;
    final totalEmAtencao = widget.data.disciplinas
        .where((d) => d.percentualPresenca < 85.0)
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Card Resumo Geral + Botão Trocar Período com fundo branco do card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
            boxShadow: AppShadows.card,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'FREQUÊNCIA GERAL',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMuted,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              '${percGeral.toStringAsFixed(1).replaceAll('.', ',')}%',
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                color: corGeral,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              '(mín. 75%)',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textMuted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Material(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      onTap: _voltarParaFiltro,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SigaaSvgIcon(
                              'calendar',
                              color: AppColors.primary,
                              size: 15,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Mudar período',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textMain,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: (percGeral / 100).clamp(0.0, 1.0),
                  minHeight: 8,
                  backgroundColor: AppColors.bgPage,
                  valueColor: AlwaysStoppedAnimation<Color>(corGeral),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _buildMetricPill(
                    label: 'Presenças',
                    value: '${widget.data.totalGeralPresencas}',
                    fg: AppColors.primary,
                  ),
                  const SizedBox(width: 10),
                  _buildMetricPill(
                    label: 'Faltas',
                    value: '${widget.data.totalGeralFaltas}',
                    fg: _dangerColor,
                  ),
                  const SizedBox(width: 10),
                  _buildMetricPill(
                    label: 'Disciplinas',
                    value: '$totalTodas',
                    fg: AppColors.textMain,
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Barra de Filtros de Disciplina
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _buildChipFiltroDisciplina(
                _FiltroDisciplina.todas,
                'Todas ($totalTodas)',
              ),
              const SizedBox(width: 8),
              _buildChipFiltroDisciplina(
                _FiltroDisciplina.comFaltas,
                'Com faltas ($totalComFaltas)',
              ),
              const SizedBox(width: 8),
              _buildChipFiltroDisciplina(
                _FiltroDisciplina.emAtencao,
                'Em atenção ($totalEmAtencao)',
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Cabeçalho da seção com botão de Ordenação
        Row(
          children: [
            Expanded(
              child: Text(
                'DISCIPLINAS (${disciplinasVisiveis.length})',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textMuted,
                  letterSpacing: 0.7,
                ),
              ),
            ),
            Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                onTap: _abrirSeletorOrdenacao,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.sort_rounded,
                        size: 16,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        _labelOrdenacao(_ordenacao),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textMain,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        if (disciplinasVisiveis.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: const Center(
              child: Text(
                'Nenhuma disciplina encontrada para este filtro.',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          )
        else
          ...disciplinasVisiveis.map(_buildDisciplinaCard),
      ],
    );
  }

  Widget _buildMetricPill({
    required String label,
    required String value,
    required Color fg,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        decoration: BoxDecoration(
          color: AppColors.bgPage,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChipFiltroDisciplina(_FiltroDisciplina filtro, String label) {
    final ativo = _filtroDisciplina == filtro;
    return GestureDetector(
      onTap: () => setState(() => _filtroDisciplina = filtro),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: ativo ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: ativo ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: ativo ? Colors.white : AppColors.textMuted,
          ),
        ),
      ),
    );
  }

  Widget _buildDisciplinaCard(DisciplinaFrequencia disc) {
    final idComponente = disc.codigoComponente.isNotEmpty
        ? disc.codigoComponente
        : disc.nomeComponente;
    final key = '${disc.codigoTurma}_$idComponente';
    final expandido = _expandidos.contains(key);
    final filtroDias = _filtroDiasPorDisc[key] ?? 'todos';

    final perc = disc.percentualPresenca;
    final bool isRisco = perc < 75.0;
    final bool isAtencao = perc >= 75.0 && perc < 85.0;

    final Color corTexto = isRisco
        ? _dangerColor
        : (isAtencao ? _amberText : _safeGreen);
    final Color corBarra = isRisco
        ? _dangerColor
        : (isAtencao ? _amberBar : _safeGreen);
    final Color corBadgeBg = isRisco
        ? _dangerSoft
        : (isAtencao ? _amberSoft : _primarySoft);
    final String statusLabel =
        isRisco ? 'Risco' : (isAtencao ? 'Atenção' : 'Regular');

    final registrosVisiveis = disc.registros.where((r) {
      if (r.status == StatusAulaDia.semAula) return false;
      if (filtroDias == 'faltas') return r.status == StatusAulaDia.falta;
      if (filtroDias == 'nao_lancadas') {
        return r.status == StatusAulaDia.naoLancada;
      }
      return true;
    }).toList();

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            setState(() {
              if (expandido) {
                _expandidos.remove(key);
              } else {
                _expandidos.add(key);
              }
            });
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Cabeçalho do Card: Código + Nome à esquerda | % + Tag à direita
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (disc.codigoComponente.isNotEmpty ||
                              disc.horario.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text(
                                [
                                  if (disc.codigoComponente.isNotEmpty)
                                    disc.codigoComponente,
                                  if (disc.horario.isNotEmpty) disc.horario,
                                ].join(' • '),
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textMuted,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ),
                          Text(
                            disc.nomeComponente,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textMain,
                              height: 1.25,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${perc.toStringAsFixed(perc % 1 == 0 ? 0 : 1).replaceAll('.', ',')}%',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: corTexto,
                            height: 1.0,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: corBadgeBg,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            statusLabel,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: corTexto,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                // Barra de progresso individual da disciplina
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: (perc / 100).clamp(0.0, 1.0),
                    minHeight: 6,
                    backgroundColor: AppColors.bgPage,
                    valueColor: AlwaysStoppedAnimation<Color>(corBarra),
                  ),
                ),
                const SizedBox(height: 12),

                // Métricas + Botão Ver dias
                Row(
                  children: [
                    _buildMiniStat(
                      '${disc.presencas} presenças',
                      AppColors.primary,
                    ),
                    const SizedBox(width: 12),
                    _buildMiniStat(
                      '${disc.faltas} faltas',
                      disc.faltas > 0 ? _dangerColor : AppColors.textMuted,
                    ),
                    const Spacer(),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          expandido ? 'Ocultar dias' : 'Ver dias',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          expandido
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          size: 18,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ],
                ),

                // Aviso discreto de aulas não lançadas pelo professor
                if (disc.naoLancadas > 0) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.bgPage,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.schedule_rounded,
                          size: 14,
                          color: _amberText,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            disc.naoLancadas == 1
                                ? '1 dia aguardando lançamento do docente'
                                : '${disc.naoLancadas} dias aguardando lançamento do docente',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Gaveta expansível com filtro de registros diários
                if (expandido) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(color: AppColors.border, height: 1),
                  ),
                  Row(
                    children: [
                      _buildMiniDiaFilter(key, filtroDias, 'todos', 'Todos'),
                      const SizedBox(width: 6),
                      _buildMiniDiaFilter(key, filtroDias, 'faltas', 'Faltas'),
                      if (disc.naoLancadas > 0) ...[
                        const SizedBox(width: 6),
                        _buildMiniDiaFilter(
                          key,
                          filtroDias,
                          'nao_lancadas',
                          'Não lançadas',
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (registrosVisiveis.isEmpty)
                    const Text(
                      'Nenhum registro para o filtro selecionado.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textMuted,
                      ),
                    )
                  else
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: registrosVisiveis.map(_buildDiaChip).toList(),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMiniDiaFilter(
    String discKey,
    String atual,
    String valor,
    String label,
  ) {
    final ativo = atual == valor;
    return Material(
      color: ativo ? AppColors.primary : AppColors.bgPage,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => setState(() => _filtroDiasPorDisc[discKey] = valor),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: ativo ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: ativo ? Colors.white : AppColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMiniStat(String text, Color color) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: color,
      ),
    );
  }

  Widget _buildDiaChip(RegistroAulaDia reg) {
    Color bg;
    Color fg;
    String sufixo;

    switch (reg.status) {
      case StatusAulaDia.presenca:
        bg = _primarySoft;
        fg = _safeGreen;
        sufixo = '+${reg.quantidade}';
        break;
      case StatusAulaDia.falta:
        bg = _dangerSoft;
        fg = _dangerColor;
        sufixo = '-${reg.quantidade}F';
        break;
      case StatusAulaDia.naoLancada:
        bg = _amberSoft;
        fg = _amberText;
        sufixo = 'Pendente';
        break;
      case StatusAulaDia.semAula:
        bg = AppColors.bgPage;
        fg = AppColors.textMuted;
        sufixo = '-';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '${reg.dataCurta} ($sufixo)',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }

  Color _corPercentual(double p) {
    if (p >= 85.0) return _safeGreen;
    if (p >= 75.0) return _amberText;
    return _dangerColor;
  }
}