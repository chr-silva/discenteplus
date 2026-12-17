// Tela nativa de Participantes da Turma Virtual (docentes, colegas, busca e envio de mensagens).
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../parsers/participantes_parser.dart';
import '../theme/app_theme.dart';
import '../widgets/sigaa_svg_icon.dart';
import '../widgets/sigaa_ui_components.dart';

class ParticipantesPage extends StatefulWidget {
  final ParticipantesData data;
  final WebViewController controller;
  final VoidCallback? onVoltar;

  const ParticipantesPage({
    super.key,
    required this.data,
    required this.controller,
    this.onVoltar,
  });

  @override
  State<ParticipantesPage> createState() => _ParticipantesPageState();
}

class _ParticipantesPageState extends State<ParticipantesPage> {
  final TextEditingController _buscaCtrl = TextEditingController();
  String _termoAtual = '';
  bool _apenasOnline = false;

  @override
  void dispose() {
    _buscaCtrl.dispose();
    super.dispose();
  }

  List<AlunoParticipante> get _alunosFiltrados {
    return widget.data.alunos.where((a) {
      final matchTermo = _termoAtual.isEmpty ||
          a.nome.toLowerCase().contains(_termoAtual) ||
          a.matricula.contains(_termoAtual) ||
          a.curso.toLowerCase().contains(_termoAtual);

      if (_apenasOnline) {
        return matchTermo && a.isOnline;
      }
      return matchTermo;
    }).toList();
  }

  Future<void> _voltarPortalTurma() async {
    if (await widget.controller.canGoBack()) {
      await widget.controller.goBack();
    } else {
      await widget.controller.runJavaScript('''
        (function() {
          var link = document.querySelector('a[href*="verPortalDiscente.do"]');
          if (link) link.click();
          else window.location.href = '/sigaa/portais/discente/discente.jsf';
        })();
      ''');
    }
  }

  Future<void> _dispararMensagemSigaa(String mailOnclick) async {
    if (mailOnclick.isEmpty) return;
    await widget.controller.runJavaScript(mailOnclick);
  }

  void _abrirModalAluno(AlunoParticipante aluno) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final inicial =
            aluno.nome.isNotEmpty ? aluno.nome[0].toUpperCase() : 'A';

        return Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.fromLTRB(
            24,
            14,
            24,
            24 + MediaQuery.of(ctx).padding.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Handle bar (.part-modal-handle)
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),

              // Foto + Nome + Status
              Row(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: const BoxDecoration(
                      color: AppColors.primaryBg,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: aluno.fotoUrl.isNotEmpty
                        ? ClipOval(
                            child: SigaaAuthImage(
                              imageUrl: aluno.fotoUrl,
                              controller: widget.controller,
                              width: 64,
                              height: 64,
                              fit: BoxFit.cover,
                              fallback: Text(
                                inicial,
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          )
                        : Text(
                            inicial,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          aluno.nome,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textMain,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Container(
                              width: 9,
                              height: 9,
                              decoration: BoxDecoration(
                                color: aluno.isOnline
                                    ? const Color(0xFF22C55E)
                                    : const Color(0xFFCBD5E1),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              aluno.isOnline ? 'Online no SIGAA' : 'Offline',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: aluno.isOnline
                                    ? const Color(0xFF16A34A)
                                    : AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // Caixa de detalhes
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.inputBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFF1F5F9)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ModalInfoLinha(
                      label: 'Matrícula:',
                      valor: aluno.matricula,
                    ),
                    const SizedBox(height: 6),
                    _ModalInfoLinha(
                      label: 'Curso:',
                      valor: aluno.curso,
                    ),
                    const SizedBox(height: 6),
                    _ModalInfoLinha(
                      label: 'E-mail:',
                      valor: aluno.email.isNotEmpty
                          ? aluno.email
                          : 'Não informado',
                      valorColor: AppColors.primary,
                      valorBold: true,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Botões Enviar Mensagem + Fechar
              Row(
                children: [
                  if (aluno.mailOnclick.isNotEmpty) ...[
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _dispararMensagemSigaa(aluno.mailOnclick);
                        },
                        icon: const SigaaSvgIcon(
                          'messageCircleText',
                          size: 17,
                          color: Colors.white,
                        ),
                        label: const Text('Enviar Mensagem'),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    flex: aluno.mailOnclick.isNotEmpty ? 0 : 1,
                    child: SizedBox(
                      height: 50,
                      child: TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: TextButton.styleFrom(
                          backgroundColor: const Color(0xFFF1F5F9),
                          foregroundColor: AppColors.textMuted,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Fechar',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtrados = _alunosFiltrados;

    return Scaffold(
      backgroundColor: AppColors.bgPage,
      body: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SigaaHeader(
              tag: 'Turma Virtual',
              title: 'Participantes',
              subtitle:
                  '${widget.data.docentes.length} Docente(s) • ${widget.data.alunos.length} Aluno(s)',
              onBack: widget.onVoltar ?? _voltarPortalTurma,
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Cards de Docentes
                  ...widget.data.docentes.map(_buildDocenteCard),

                  // Barra de Busca
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: AppShadows.card,
                    ),
                    child: TextField(
                      controller: _buscaCtrl,
                      onChanged: (val) {
                        setState(() => _termoAtual = val.toLowerCase().trim());
                      },
                      decoration: const InputDecoration(
                        hintText: 'Buscar por nome, matrícula ou curso...',
                        prefixIcon: Padding(
                          padding: EdgeInsets.all(14),
                          child: SigaaSvgIcon(
                            'search',
                            color: AppColors.textMuted,
                            size: 18,
                          ),
                        ),
                        fillColor: AppColors.surface,
                      ),
                    ),
                  ),

                  // Chips de Filtro (Todos / Online agora)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Row(
                      children: [
                        _FiltroChip(
                          label: 'Todos (${widget.data.alunos.length})',
                          ativo: !_apenasOnline,
                          onTap: () => setState(() => _apenasOnline = false),
                        ),
                        const SizedBox(width: 8),
                        _FiltroChip(
                          label: 'Online agora',
                          mostrarPontoVerde: true,
                          ativo: _apenasOnline,
                          onTap: () => setState(() => _apenasOnline = true),
                        ),
                      ],
                    ),
                  ),

                  // Grid de Alunos (2 colunas)
                  if (filtrados.isEmpty)
                    const SigaaEmptyBox('Nenhum aluno encontrado.')
                  else
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: EdgeInsets.zero,
                      itemCount: filtrados.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 1.05,
                      ),
                      itemBuilder: (context, index) {
                        return _buildAlunoGridCard(filtrados[index]);
                      },
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDocenteCard(DocenteParticipante p) {
    final inicial = p.nome.isNotEmpty ? p.nome[0].toUpperCase() : 'D';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          border: Border(
            left: BorderSide(color: AppColors.primary, width: 5),
          ),
        ),
        child: Row(
          children: [
            // Avatar 56x56 + ponto online/offline
            Stack(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    color: AppColors.primaryBg,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: p.fotoUrl.isNotEmpty
                      ? ClipOval(
                          child: SigaaAuthImage(
                            imageUrl: p.fotoUrl,
                            controller: widget.controller,
                            width: 56,
                            height: 56,
                            fit: BoxFit.cover,
                            fallback: Text(
                              inicial,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                                fontSize: 18,
                              ),
                            ),
                          ),
                        )
                      : Text(
                          inicial,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                            fontSize: 18,
                          ),
                        ),
                ),
                Positioned(
                  bottom: 2,
                  right: 2,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: p.isOnline
                          ? const Color(0xFF22C55E)
                          : AppColors.textMuted,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 14),

            // Dados do docente
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBg,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'DOCENTE',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      if (p.formacao.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SigaaSvgIcon(
                                'graduationCap',
                                size: 13,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                p.formacao,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textMain,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    p.nome,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMain,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const SigaaSvgIcon(
                        'info',
                        size: 13,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          p.cargo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (p.email.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const SigaaSvgIcon(
                          'mail',
                          size: 13,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            p.email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildAlunoGridCard(AlunoParticipante a) {
    final inicial = a.nome.isNotEmpty ? a.nome[0].toUpperCase() : 'A';

    return InkWell(
      onTap: () => _abrirModalAluno(a),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
          boxShadow: AppShadows.card,
        ),
        child: Stack(
          children: [
            // Indicador online no canto superior direito
            Positioned(
              top: 0,
              right: 0,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: a.isOnline
                      ? const Color(0xFF22C55E)
                      : const Color(0xFFCBD5E1),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
              ),
            ),

            // Conteúdo centralizado
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: const BoxDecoration(
                      color: AppColors.primaryBg,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: a.fotoUrl.isNotEmpty
                        ? ClipOval(
                            child: SigaaAuthImage(
                              imageUrl: a.fotoUrl,
                              controller: widget.controller,
                              width: 52,
                              height: 52,
                              fit: BoxFit.cover,
                              fallback: Text(
                                inicial,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                  fontSize: 18,
                                ),
                              ),
                            ),
                          )
                        : Text(
                            inicial,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                              fontSize: 18,
                            ),
                          ),
                  ),
                  Text(
                    a.nome,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMain,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    a.matricula,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w600,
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
}

class _FiltroChip extends StatelessWidget {
  final String label;
  final bool ativo;
  final bool mostrarPontoVerde;
  final VoidCallback onTap;

  const _FiltroChip({
    required this.label,
    required this.ativo,
    this.mostrarPontoVerde = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: ativo ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: ativo
              ? null
              : Border.all(color: AppColors.border, width: 1.5),
          boxShadow: ativo
              ? const [
                  BoxShadow(
                    color: Color(0x260F5F2E),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (mostrarPontoVerde) ...[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: ativo ? Colors.white : const Color(0xFF22C55E),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: ativo ? Colors.white : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModalInfoLinha extends StatelessWidget {
  final String label;
  final String valor;
  final Color? valorColor;
  final bool valorBold;

  const _ModalInfoLinha({
    required this.label,
    required this.valor,
    this.valorColor,
    this.valorBold = false,
  });

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        style: const TextStyle(
          fontFamily: 'Oxanium',
          fontSize: 12,
          color: AppColors.textMuted,
        ),
        children: [
          TextSpan(
            text: '$label ',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          TextSpan(
            text: valor,
            style: TextStyle(
              color: valorColor ?? AppColors.textMain,
              fontWeight: valorBold ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}