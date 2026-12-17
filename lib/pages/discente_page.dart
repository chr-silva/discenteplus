// Tela principal do Portal do Discente (painel de avisos, disciplinas de hoje/todas, atalhos e fórum).
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../parsers/discente_parser.dart';
import '../theme/app_theme.dart';
import '../widgets/sigaa_svg_icon.dart';
import '../widgets/sigaa_ui_components.dart';

class DiscentePage extends StatefulWidget {
  final DiscentePortalData data;
  final WebViewController controller;
  final VoidCallback onAbrirConfiguracoes;
  final VoidCallback onEncerrarSessao;

  const DiscentePage({
    super.key,
    required this.data,
    required this.controller,
    required this.onAbrirConfiguracoes,
    required this.onEncerrarSessao,
  });

  @override
  State<DiscentePage> createState() => _DiscentePageState();
}

class _DiscentePageState extends State<DiscentePage> {
  bool _abaHoje = true;
  int _indiceAvisoAtual = 0;
  Timer? _timerRotator;

  @override
  void initState() {
    super.initState();
    _iniciarTimerRotator();
  }

  @override
  void didUpdateWidget(covariant DiscentePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data.atualizacoes != widget.data.atualizacoes) {
      if (widget.data.atualizacoes.isEmpty) {
        _indiceAvisoAtual = 0;
      } else if (_indiceAvisoAtual >= widget.data.atualizacoes.length) {
        _indiceAvisoAtual = 0;
      }
      _iniciarTimerRotator();
    }
  }

  @override
  void dispose() {
    _timerRotator?.cancel();
    super.dispose();
  }

  void _iniciarTimerRotator() {
    _timerRotator?.cancel();
    if (widget.data.atualizacoes.length <= 1) return;

    _timerRotator = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted) return;
      setState(() {
        _indiceAvisoAtual =
            (_indiceAvisoAtual + 1) % widget.data.atualizacoes.length;
      });
    });
  }

  void _mudarAviso(int direcao) {
    final total = widget.data.atualizacoes.length;
    if (total <= 1) return;
    setState(() {
      _indiceAvisoAtual = (_indiceAvisoAtual + direcao + total) % total;
    });
    _iniciarTimerRotator();
  }

  /// Dispara ações padrão do menu JSCookMenu do SIGAA (com busca dinâmica de ID no script)
  Future<void> _dispararSigaa(String acaoFallback, {String? chaveBusca}) async {
    await widget.controller.runJavaScript('''
      (function() {
        var formMenu = document.forms['menu:form_menu_discente'] || document.querySelector('form[id*="form_menu_discente"]');
        if (!formMenu || !formMenu['jscook_action']) return;
        var acaoFinal = ${jsonEncode(acaoFallback)};
        var chave = ${jsonEncode(chaveBusca ?? '')};
        if (chave) {
          var scripts = Array.from(document.scripts).map(function(s) { return s.textContent || ''; }).join('\\n');
          var regex = new RegExp("['\\"](menu_form_menu_discente_[^'\\"]*" + chave.replace(/\\./g, '\\\\.') + "[^'\\"]*)['\\"]", "i");
          var match = scripts.match(regex);
          if (match && match[1]) acaoFinal = match[1];
        }
        formMenu['jscook_action'].value = acaoFinal;
        formMenu.submit();
      })();
    ''');
  }

  /// Abre Frequência Detalhada (extrai action dinâmica ou dispara clique no menu oculto)
  Future<void> _abrirFrequenciaDetalhada() async {
    await widget.controller.runJavaScript('''
      (function() {
        var formMenu = document.forms['menu:form_menu_discente'] || document.querySelector('form[id*="form_menu_discente"]');
        var scripts = Array.from(document.scripts).map(function(s) { return s.textContent; }).join('\\n');
        var match = scripts.match(/['"](menu_form_menu_discente_[^'"]*FrequenciaDetalhada[^'"]*)['"]/i);
        if (match && match[1] && formMenu && formMenu['jscook_action']) {
          formMenu['jscook_action'].value = match[1];
          formMenu.submit();
          return;
        }
        var item = Array.from(document.querySelectorAll('.ThemeOfficeMenuItemText'))
          .find(function(el) { return el.textContent.replace(/\\s+/g, '').includes('ConsultarFrequênciaDetalhada'); });
        if (item && item.parentElement) {
          item.parentElement.dispatchEvent(new MouseEvent('mouseup', { bubbles: true }));
        }
      })();
    ''');
  }

  /// Dispara download da Declaração de Vínculo via fetch + FlutterUI channel
  Future<void> _dispararDownloadDeclaracao() async {
    await widget.controller.runJavaScript('''
      (function() {
        var form = document.forms['menu:form_menu_discente'] || document.forms[0];
        if (!form) return;
        var formData = new FormData(form);
        var acaoDecl = 'menu_form_menu_discente_j_id_jsp_340461267_98_menu:A]#{declaracaoVinculo.emitirDeclaracao}';
        var scripts = Array.from(document.scripts).map(function(s) { return s.textContent || ''; }).join('\\n');
        var matchDecl = scripts.match(/['"](menu_form_menu_discente_[^'"]*declaracaoVinculo\\.emitirDeclaracao[^'"]*)['"]/i);
        if (matchDecl && matchDecl[1]) acaoDecl = matchDecl[1];
        formData.set('jscook_action', acaoDecl);
        var nomeArquivo = 'Declaracao_de_Vinculo.pdf';

        if (window.FlutterUI) {
          window.FlutterUI.postMessage(JSON.stringify({ evento: 'download_iniciado', nomeArquivo: nomeArquivo }));
        }

        fetch(form.action, {
          method: 'POST',
          body: new URLSearchParams(formData),
          headers: { 'Content-Type': 'application/x-www-form-urlencoded' }
        })
        .then(function(response) {
          if (!response.ok) throw new Error('Erro');
          var disposition = response.headers.get('Content-Disposition');
          if (disposition && disposition.includes('filename=')) {
            var matches = /filename[^;=\\n]*=((['"]).*?\\2|[^;\\n]*)/.exec(disposition);
            if (matches && matches[1]) nomeArquivo = matches[1].replace(/['"]/g, '');
          }
          return response.blob();
        })
        .then(function(blob) {
          var reader = new FileReader();
          reader.readAsDataURL(blob);
          reader.onloadend = function() {
            if (window.FlutterUI) {
              window.FlutterUI.postMessage(JSON.stringify({
                evento: 'download_concluido',
                nomeArquivo: nomeArquivo,
                base64: reader.result
              }));
            }
          };
        });
      })();
    ''');
  }

  Future<void> _clicarElementoPorIdOuOnclick(String id, String onclickJs) async {
    if (id.isNotEmpty) {
      await widget.controller.runJavaScript('''
        (function() {
          var el = document.getElementById(${jsonEncode(id)});
          if (el) el.click();
        })();
      ''');
    } else if (onclickJs.isNotEmpty) {
      await widget.controller.runJavaScript('(function() { $onclickJs })();');
    }
  }

  _EstiloMateria _obterEstiloMateria(String nomeMateria) {
    final nome = nomeMateria.toLowerCase();
    if (nome.contains('matemática') ||
        nome.contains('cálculo') ||
        nome.contains('estatística') ||
        nome.contains('algebr')) {
      return const _EstiloMateria(
        cor: Color(0xFF2E7D32),
        badgeBg: Color(0xFFE8F5E9),
        icone: 'calculator',
      );
    } else if (nome.contains('programação') ||
        nome.contains('software') ||
        nome.contains('algoritmo') ||
        nome.contains('web') ||
        nome.contains('banco de dados')) {
      return const _EstiloMateria(
        cor: Color(0xFF1565C0),
        badgeBg: Color(0xFFE3F2FD),
        icone: 'code',
      );
    } else if (nome.contains('física') ||
        nome.contains('química') ||
        nome.contains('biologia')) {
      return const _EstiloMateria(
        cor: Color(0xFFF57C00),
        badgeBg: Color(0xFFFFF3E0),
        icone: 'flask',
      );
    } else if (nome.contains('rede') ||
        nome.contains('eletrônica') ||
        nome.contains('hardware')) {
      return const _EstiloMateria(
        cor: Color(0xFF6A1B9A),
        badgeBg: Color(0xFFF3E5F5),
        icone: 'cpu',
      );
    }
    return const _EstiloMateria(
      cor: AppColors.primary,
      badgeBg: AppColors.primaryBg,
      icone: 'bookOpen',
    );
  }

  @override
  Widget build(BuildContext context) {
    final listaDisciplinas =
        _abaHoje ? widget.data.disciplinasHoje : widget.data.disciplinas;

    return Scaffold(
      backgroundColor: AppColors.bgPage,
      body: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cabeçalho do Portal
            SigaaHeader(
              tag: 'Portal do Aluno',
              title: 'Olá, ${widget.data.nomeAluno}!',
              subtitle: 'Bem-vindo(a) ao Discente+!',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _HeaderCircleButton(
                    iconName: 'logOut',
                    tooltip: 'Encerrar Sessão',
                    onTap: widget.onEncerrarSessao,
                  ),
                  const SizedBox(width: 8),
                  _HeaderCircleButton(
                    iconName: 'settings',
                    tooltip: 'Configurações',
                    onTap: widget.onAbrirConfiguracoes,
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => widget.controller.loadRequest(
                      Uri.parse(widget.data.urlPerfil),
                    ),
                    child: _buildAvatar(),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(22, 16, 22, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Seção Últimas Atualizações + Botões do Rotator
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'ÚLTIMAS ATUALIZAÇÕES',
                        style: TextStyle(
                          color: AppColors.sectionTitle,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
                      if (widget.data.atualizacoes.length > 1)
                        Row(
                          children: [
                            _RotatorArrowButton(
                              iconName: 'chevronLeft',
                              onTap: () => _mudarAviso(-1),
                            ),
                            const SizedBox(width: 6),
                            _RotatorArrowButton(
                              iconName: 'chevronRight',
                              onTap: () => _mudarAviso(1),
                            ),
                          ],
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _buildRotatorAvisos(),

                  const SizedBox(height: 24),

                  // Seção Minhas Disciplinas + Tabs HOJE / TODAS
                  const Text(
                    'MINHAS DISCIPLINAS',
                    style: TextStyle(
                      color: AppColors.sectionTitle,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8ECEF),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _TabButton(
                            active: _abaHoje,
                            svgIcon: 'calendarClock',
                            label: 'HOJE (${widget.data.disciplinasHoje.length})',
                            onTap: () => setState(() => _abaHoje = true),
                          ),
                        ),
                        Expanded(
                          child: _TabButton(
                            active: !_abaHoje,
                            svgIcon: 'libraryBig',
                            label: 'TODAS (${widget.data.disciplinas.length})',
                            onTap: () => setState(() => _abaHoje = false),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildGridDisciplinas(listaDisciplinas),

                  // Seção Acesso Rápido
                  const SigaaSectionTitle('Acesso rápido'),
                  SigaaActionCard(
                    svgIcon: 'grade',
                    title: 'Minhas Notas',
                    subtitle: 'Consulte seu boletim acadêmico atualizado',
                    onTap: () => _dispararSigaa(
                      'menu_form_menu_discente_j_id_jsp_340461267_98_menu:A]#{relatorioNotasAluno.gerarRelatorio}',
                      chaveBusca: 'relatorioNotasAluno.gerarRelatorio',
                    ),
                  ),
                  SigaaActionCard(
                    svgIcon: 'fileText',
                    title: 'Comprovante de Matrícula',
                    subtitle: 'Consulte seu comprovante de matrícula',
                    onTap: () => _dispararSigaa(
                      'menu_form_menu_discente_j_id_jsp_340461267_98_menu:A]#{atestadoMatricula.selecionaDiscente}',
                      chaveBusca: 'atestadoMatricula',
                    ),
                  ),
                  SigaaActionCard(
                    svgIcon: 'barChart',
                    title: 'Frequência Detalhada',
                    subtitle: 'Acompanhe suas faltas e presenças por dia',
                    onTap: _abrirFrequenciaDetalhada,
                  ),
                  SigaaActionCard(
                    svgIcon: 'scrollText',
                    title: 'Declaração de Vínculo',
                    subtitle: 'Emita seu comprovante oficial de matrícula',
                    onTap: _dispararDownloadDeclaracao,
                  ),

                  // Seção Fórum do Curso
                  SigaaSectionTitle(widget.data.tituloCurso),
                  _buildFeedForum(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatar() {
    if (widget.data.urlFoto.isNotEmpty) {
      final isAsset = widget.data.urlFoto.startsWith('asset:');
      return Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.4),
            width: 2,
          ),
        ),
        child: ClipOval(
          child: isAsset
              ? Image.asset(
                  widget.data.urlFoto.replaceFirst('asset:', ''),
                  width: 50,
                  height: 50,
                  fit: BoxFit.cover,
                )
              : SigaaAuthImage(
                  imageUrl: widget.data.urlFoto,
                  controller: widget.controller,
                  width: 50,
                  height: 50,
                  fit: BoxFit.cover,
                  fallback: _buildDefaultAvatarIcon(),
                ),
        ),
      );
    }
    return _buildDefaultAvatarIcon();
  }
  Widget _buildDefaultAvatarIcon() {
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: const SigaaSvgIcon(
        'graduationCap',
        color: Colors.white,
        size: 24,
      ),
    );
  }

  Widget _buildRotatorAvisos() {
    if (widget.data.atualizacoes.isEmpty) {
      return const SigaaEmptyBox('Nenhuma atualização recente.');
    }

    final total = widget.data.atualizacoes.length;
    final idx = _indiceAvisoAtual.clamp(0, total - 1);
    final item = widget.data.atualizacoes[idx];

    return GestureDetector(
      onTap: () => _clicarElementoPorIdOuOnclick(item.linkId, item.onclickJs),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: Container(
          key: ValueKey(idx),
          width: double.infinity,
          height: total > 1 ? 124 : 106,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: AppShadows.actionCard,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBg,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        item.disciplina.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Row(
                    children: [
                      const SigaaSvgIcon(
                        'clock',
                        size: 12,
                        color: Color(0xFF999999),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        item.data,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF999999),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Expanded(
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Text(
                    item.descricao,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF333333),
                      height: 1.4,
                    ),
                  ),
                ),
              ),
              if (total > 1) ...[
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(total, (i) {
                    final active = i == idx;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      height: 6,
                      width: active ? 16 : 6,
                      decoration: BoxDecoration(
                        color: active
                            ? AppColors.primary
                            : const Color(0xFFCBD5E1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    );
                  }),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGridDisciplinas(List<DisciplinaPortal> lista) {
    if (lista.isEmpty) {
      if (_abaHoje) {
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: AppShadows.card,
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SigaaSvgIcon(
                'checkCircle',
                size: 16,
                color: AppColors.primary,
              ),
              SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Nenhuma aula agendada para hoje!',
                  style: TextStyle(
                    color: Color(0xFF777777),
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        );
      }
      return const SigaaEmptyBox('Nenhuma disciplina encontrada.');
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: lista.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.0,
      ),
      itemBuilder: (context, index) {
        final d = lista[index];
        final estilo = _obterEstiloMateria(d.nome);
        final horarioTexto = _abaHoje ? d.horarioHoje : d.horarioTodas;

        return Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(_abaHoje ? 18 : 14),
          child: InkWell(
            onTap: () => _clicarElementoPorIdOuOnclick(d.linkId, d.onclickJs),
            borderRadius: BorderRadius.circular(_abaHoje ? 18 : 14),
            child: Ink(
              padding: EdgeInsets.all(_abaHoje ? 14 : 10),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(_abaHoje ? 18 : 14),
                border: Border.all(color: estilo.cor, width: 2),
                boxShadow: AppShadows.card,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: _abaHoje
                        ? MainAxisAlignment.spaceBetween
                        : MainAxisAlignment.end,
                    children: [
                      if (_abaHoje)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: estilo.badgeBg,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'HOJE',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: estilo.cor,
                            ),
                          ),
                        ),
                      SigaaSvgIcon(
                        estilo.icone,
                        color: estilo.cor,
                        size: _abaHoje ? 20 : 18,
                      ),
                    ],
                  ),
                  Text(
                    d.nome,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: _abaHoje ? 13 : 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMain,
                      height: 1.25,
                    ),
                  ),
                  Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SigaaSvgIcon(
                            'pin',
                            size: 12,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 3),
                          Flexible(
                            child: Text(
                              d.local,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const SigaaSvgIcon(
                            'clock',
                            size: 12,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 3),
                          Flexible(
                            child: Text(
                              horarioTexto,
                              maxLines: _abaHoje ? 1 : 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textMuted,
                                height: 1.2,
                              ),
                            ),
                          ),
                        ],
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

  Widget _buildFeedForum() {
    if (widget.data.topicosForum.isEmpty) {
      return const SigaaEmptyBox('Nenhum tópico encontrado.');
    }

    return Column(
      children: widget.data.topicosForum.map((topico) {
        final inicial =
            topico.autorNome.isNotEmpty ? topico.autorNome[0] : '?';

        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              onTap: () => _clicarElementoPorIdOuOnclick(
                topico.linkId,
                topico.onclickJs,
              ),
              borderRadius: BorderRadius.circular(20),
              child: Ink(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: AppShadows.actionCard,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: const BoxDecoration(
                            color: AppColors.primaryBg,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            inicial,
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                topico.autorNome,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF222222),
                                ),
                              ),
                              Text(
                                'Matrícula: ${topico.autorMatricula}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFFAAAAAA),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryBg,
                            borderRadius: BorderRadius.circular(50),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SigaaSvgIcon(
                                'messageCircleText',
                                size: 13,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                topico.respostas,
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      topico.titulo,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const SigaaSvgIcon(
                          'clock',
                          size: 13,
                          color: Color(0xFF999999),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          topico.dataPostagem,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF999999),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _EstiloMateria {
  final Color cor;
  final Color badgeBg;
  final String icone;

  const _EstiloMateria({
    required this.cor,
    required this.badgeBg,
    required this.icone,
  });
}

class _HeaderCircleButton extends StatelessWidget {
  final String iconName;
  final String tooltip;
  final VoidCallback onTap;

  const _HeaderCircleButton({
    required this.iconName,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.18),
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.25),
            ),
          ),
          alignment: Alignment.center,
          child: SigaaSvgIcon(
            iconName,
            color: Colors.white,
            size: 19,
          ),
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  final bool active;
  final String svgIcon;
  final String label;
  final VoidCallback onTap;

  const _TabButton({
    required this.active,
    required this.svgIcon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active ? AppColors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SigaaSvgIcon(
              svgIcon,
              size: 15,
              color: active ? AppColors.primary : const Color(0xFF666666),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: active ? AppColors.primary : const Color(0xFF666666),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RotatorArrowButton extends StatelessWidget {
  final String iconName;
  final VoidCallback onTap;

  const _RotatorArrowButton({required this.iconName, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 28,
        height: 28,
        decoration: const BoxDecoration(
          color: Color(0xFFF1F5F9),
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: SigaaSvgIcon(
          iconName,
          color: AppColors.primary,
          size: 16,
        ),
      ),
    );
  }
}