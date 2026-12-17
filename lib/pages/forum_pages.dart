// Telas nativas do Fórum do Curso: listagem de tópicos, visualização de thread e criação de tópico.
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../parsers/forum_parser.dart';
import '../theme/app_theme.dart';
import '../widgets/sigaa_svg_icon.dart';
import '../widgets/sigaa_ui_components.dart';

/// ============================================================================
/// TELA 1: LISTA DE TÓPICOS DO FÓRUM
/// ============================================================================
class ForumListaPage extends StatelessWidget {
  final ForumListaData data;
  final WebViewController controller;
  final VoidCallback? onVoltar;

  const ForumListaPage({
    super.key,
    required this.data,
    required this.controller,
    this.onVoltar,
  });

  Future<void> _abrirTopico(int index) async {
    await controller.runJavaScript('''
      (function() {
        var linhas = document.querySelectorAll('tr.linhaPar, tr.linhaImpar');
        if (linhas[$index]) {
          var link = linhas[$index].querySelector('td a');
          if (link) link.click();
        }
      })();
    ''');
  }

  Future<void> _novoTopico() async {
    await controller.runJavaScript('''
      (function() {
        var btn = Array.from(document.querySelectorAll('a, input[type="submit"], button')).find(function(el) {
          var txt = (el.textContent || el.value || '').replace(/\\s+/g, ' ').trim().toLowerCase();
          return txt.includes('cadastrar novo tópico') ||
                 txt.includes('cadastrarnovotópico') ||
                 txt.includes('novo tópico') ||
                 txt.includes('novotópico') ||
                 (el.id || '').toLowerCase().includes('novo');
        });
        if (btn) {
          btn.click();
          return;
        }
        var img = document.querySelector('img[alt*="Cadastrar"], img[src*="adicionar.gif"]');
        if (img && img.parentElement && img.parentElement.tagName === 'A') {
          img.parentElement.click();
        }
      })();
    ''');
  }

  Future<void> _atualizarLista() async {
    await controller.runJavaScript('''
      (function() {
        var btn = Array.from(document.querySelectorAll('a, input[type="submit"], button')).find(function(el) {
          var txt = (el.textContent || el.value || '').toLowerCase();
          return txt.includes('listar') || (el.id || '').toLowerCase().includes('listar');
        });
        if (btn) btn.click();
        else window.location.reload();
      })();
    ''');
  }

  Future<void> _voltarAoPainel() async {
    await controller.runJavaScript('''
      (function() {
        var btnVoltar = document.querySelector('input[id*="voltar"]');
        if (btnVoltar) {
          btnVoltar.click();
          return;
        }
        var link = document.querySelector('a[href*="verPortalDiscente.do"]');
        if (link) link.click();
        else window.location.href = '/sigaa/portais/discente/discente.jsf';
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
              tag: 'Comunidade Acadêmica',
              title: data.tituloCurso,
              subtitle:
                  'Este ambiente é destinado para discussões e avisos relacionados ao seu curso.',
              onBack: onVoltar ?? _voltarAoPainel,
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      // Expanded(
                      //   child: SizedBox(
                      //     height: 46,
                      //     child: ElevatedButton.icon(
                      //       onPressed: _novoTopico,
                      //       icon: const SigaaSvgIcon(
                      //         'messageCircleText',
                      //         size: 17,
                      //         color: Colors.white,
                      //       ),
                      //       label: const Text(
                      //         'Novo Tópico',
                      //         style: TextStyle(fontSize: 13),
                      //       ),
                      //     ),
                      //   ),
                      // ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SizedBox(
                          height: 46,
                          child: OutlinedButton.icon(
                            onPressed: _atualizarLista,
                            style: OutlinedButton.styleFrom(
                              backgroundColor: AppColors.surface,
                              foregroundColor: AppColors.primary,
                              side: const BorderSide(
                                color: AppColors.primary,
                                width: 1.5,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: const SigaaSvgIcon(
                              'refreshCw',
                              size: 16,
                              color: AppColors.primary,
                            ),
                            label: const Text(
                              'Atualizar',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text(
                      'DISCUSSÕES RECENTES',
                      style: TextStyle(
                        color: AppColors.sectionTitle,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  if (data.topicos.isEmpty)
                    const SigaaEmptyBox('Nenhum tópico criado neste fórum ainda.')
                  else
                    ...data.topicos.map((topico) {
                      final inicial = topico.autorNome.isNotEmpty
                          ? topico.autorNome[0].toUpperCase()
                          : '?';
                      return InkWell(
                        onTap: () => _abrirTopico(topico.index),
                        borderRadius: BorderRadius.circular(18),
                        child: SigaaCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 38,
                                    height: 38,
                                    decoration: const BoxDecoration(
                                      color: AppColors.primaryBg,
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      inicial,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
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
                                            color: AppColors.textMain,
                                          ),
                                        ),
                                        if (topico.autorMatricula.isNotEmpty)
                                          Text(
                                            'Matrícula: ${topico.autorMatricula}',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: AppColors.textMuted,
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
                                          size: 12,
                                          color: AppColors.primary,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          topico.respostas,
                                          style: const TextStyle(
                                            color: AppColors.primary,
                                            fontSize: 11,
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
                                    color: AppColors.textMuted,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    'Postado em: ${topico.dataPostagem}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ============================================================================
/// TELA 2: THREAD / DISCUSSÃO DO FÓRUM
/// ============================================================================
class ForumThreadPage extends StatefulWidget {
  final ForumThreadData data;
  final WebViewController controller;
  final VoidCallback? onVoltar;

  const ForumThreadPage({
    super.key,
    required this.data,
    required this.controller,
    this.onVoltar,
  });

  @override
  State<ForumThreadPage> createState() => _ForumThreadPageState();
}

class _ForumThreadPageState extends State<ForumThreadPage> {
  final TextEditingController _msgCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  bool _enviando = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.jumpTo(_scrollCtrl.position.maxScrollExtent);
      }
    });
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _voltar() async {
    final clicouVoltarNativo = await widget.controller.runJavaScriptReturningResult('''
      (function() {
        var btnVoltar = document.querySelector('input[id*="voltarMsg"], input[value*="Voltar"]');
        if (btnVoltar) {
          btnVoltar.click();
          return 'OK';
        }
        return 'NONE';
      })();
    ''');

    if (clicouVoltarNativo.toString().contains('OK')) return;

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

  Future<void> _enviarResposta() async {
    final texto = _msgCtrl.text.trim();
    if (texto.isEmpty || _enviando) return;

    setState(() => _enviando = true);

    final res = await widget.controller.runJavaScriptReturningResult('''
      (function() {
        var campo = document.querySelector('textarea[id*="mensagem"]');
        var botao = document.querySelector('input[id*="postarmensagens"]');
        if (campo && botao) {
          campo.value = ${jsonEncode(texto)};
          botao.click();
          return 'OK';
        }
        return 'ERR';
      })();
    ''');

    if (res.toString().contains('OK')) {
      _msgCtrl.clear();
    } else if (mounted) {
      setState(() => _enviando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Erro: Mecanismo de formulário nativo do SIGAA ausente.'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Future<void> _excluirComentario(int rowIndex) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir comentário'),
        content: const Text('Deseja realmente remover esta mensagem do tópico?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    // Sobrescreve window.confirm para não bloquear o onclick original que chama jsfcljs(...)
    await widget.controller.runJavaScript('''
      (function() {
        var tabela = document.querySelector('table.formulario') || document.querySelector('form table');
        if (!tabela) return;
        var linhas = tabela.querySelectorAll('tbody > tr');
        if (!linhas.length) linhas = tabela.querySelectorAll('tr');
        var header = linhas[$rowIndex];
        var body = linhas[${rowIndex + 1}];
        var del = (header && header.querySelector('a[id*="remMensagensTopico"]')) ||
                  (body && body.querySelector('a[id*="remMensagensTopico"]'));
        if (del) {
          var origConfirm = window.confirm;
          window.confirm = function() { return true; };
          try {
            del.click();
          } finally {
            window.confirm = origConfirm;
          }
        }
      })();
    ''');
  }

  Future<void> _paginar(bool proxima) async {
    final termoId = proxima ? 'pageNext' : 'pagePrevious';
    await widget.controller.runJavaScript('''
      (function() {
        var link = document.querySelector('a[id*="$termoId"]');
        if (link) link.click();
      })();
    ''');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgPage,
      body: Column(
        children: [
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
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
              boxShadow: AppShadows.header,
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: widget.onVoltar ?? _voltar,
                  tooltip: 'Voltar',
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
                      Text(
                        widget.data.tituloThread,
                        style: const TextStyle(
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

          Expanded(
            child: ListView(
              controller: _scrollCtrl,
              physics: const ClampingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
              children: [
                if (widget.data.mensagens.isEmpty)
                  const SigaaEmptyBox('Nenhuma mensagem encontrada.')
                else
                  ...widget.data.mensagens.map(_buildPostCard),

                if (widget.data.temPaginaAnterior || widget.data.temProximaPagina)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: widget.data.temPaginaAnterior
                              ? OutlinedButton.icon(
                                  onPressed: () => _paginar(false),
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: AppColors.surface,
                                    foregroundColor: AppColors.primary,
                                    side: const BorderSide(color: AppColors.border),
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  icon: const SigaaSvgIcon(
                                    'arrowLeft',
                                    size: 16,
                                    color: AppColors.primary,
                                  ),
                                  label: const Text(
                                    'Página Anterior',
                                    style: TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: widget.data.temProximaPagina
                              ? OutlinedButton(
                                  onPressed: () => _paginar(true),
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: AppColors.surface,
                                    foregroundColor: AppColors.primary,
                                    side: const BorderSide(color: AppColors.border),
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Próxima Página',
                                        style: TextStyle(fontWeight: FontWeight.w700),
                                      ),
                                      SizedBox(width: 6),
                                      SigaaSvgIcon(
                                        'arrowRight',
                                        size: 16,
                                        color: AppColors.primary,
                                      ),
                                    ],
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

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
              boxShadow: [
                BoxShadow(
                  color: Color(0x0A000000),
                  blurRadius: 12,
                  offset: Offset(0, -4),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _msgCtrl,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _enviarResposta(),
                    decoration: InputDecoration(
                      hintText: 'Escreva sua resposta...',
                      hintStyle: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 14,
                      ),
                      filled: true,
                      fillColor: AppColors.inputBg,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide: const BorderSide(
                          color: AppColors.primary,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                InkWell(
                  onTap: _enviando ? null : _enviarResposta,
                  borderRadius: BorderRadius.circular(50),
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: _enviando
                        ? const Padding(
                            padding: EdgeInsets.all(11),
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Center(
                            child: SigaaSvgIcon(
                              'send',
                              color: Colors.white,
                              size: 18,
                            ),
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

  Widget _buildPostCard(ForumMensagemItem post) {
    final inicial =
        post.autor.isNotEmpty ? post.autor[0].toUpperCase() : 'U';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: AppShadows.card,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: AppColors.primaryBg,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: post.avatarUrl.isNotEmpty
                ? ClipOval(
                    child: SigaaAuthImage(
                      imageUrl: post.avatarUrl,
                      controller: widget.controller,
                      width: 42,
                      height: 42,
                      fit: BoxFit.cover,
                      fallback: Text(
                        inicial,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  )
                : Text(
                    inicial,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: AppColors.primary,
                    ),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            post.autor,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: AppColors.textMain,
                            ),
                          ),
                          if (post.dataHora.isNotEmpty)
                            Text(
                              post.dataHora,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          if (post.matricula.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryBg,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Matrícula: ${post.matricula}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (post.podeExcluir)
                      InkWell(
                        onTap: () => _excluirComentario(post.rowIndex),
                        borderRadius: BorderRadius.circular(8),
                        child: const Padding(
                          padding: EdgeInsets.all(4),
                          child: SigaaSvgIcon(
                            'trash',
                            size: 16,
                            color: Color(0xFFEF4444),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.inputBg,
                    border: Border.all(color: const Color(0xFFF1F5F9)),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(4),
                      topRight: Radius.circular(16),
                      bottomLeft: Radius.circular(16),
                      bottomRight: Radius.circular(16),
                    ),
                  ),
                  child: SelectableText(
                    post.conteudo,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF334155),
                      height: 1.5,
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

/// ============================================================================
/// TELA 3: CADASTRAR NOVO TÓPICO (novo.jsf)
/// ============================================================================
class ForumNovoTopicoPage extends StatefulWidget {
  final ForumNovoTopicoData data;
  final WebViewController controller;
  final VoidCallback? onVoltar;

  const ForumNovoTopicoPage({
    super.key,
    required this.data,
    required this.controller,
    this.onVoltar,
  });

  @override
  State<ForumNovoTopicoPage> createState() => _ForumNovoTopicoPageState();
}

class _ForumNovoTopicoPageState extends State<ForumNovoTopicoPage> {
  final TextEditingController _tituloCtrl = TextEditingController();
  final TextEditingController _conteudoCtrl = TextEditingController();
  bool _enviando = false;

  @override
  void dispose() {
    _tituloCtrl.dispose();
    _conteudoCtrl.dispose();
    super.dispose();
  }

  Future<void> _voltar() async {
    final res = await widget.controller.runJavaScriptReturningResult('''
      (function() {
        var btnVoltar = document.getElementById('form:btnVolta') ||
                        document.querySelector('input[id*="btnVolta"]');
        if (btnVoltar) {
          btnVoltar.click();
          return 'OK';
        }
        return 'NONE';
      })();
    ''');

    if (res.toString().contains('OK')) return;

    if (await widget.controller.canGoBack()) {
      await widget.controller.goBack();
    }
  }

  Future<void> _cadastrarTopico() async {
    final titulo = _tituloCtrl.text.trim();
    final conteudo = _conteudoCtrl.text.trim();

    if (titulo.isEmpty || conteudo.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Preencha o título e o conteúdo do tópico.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    if (_enviando) return;
    setState(() => _enviando = true);

    final res = await widget.controller.runJavaScriptReturningResult('''
      (function() {
        var inputTitulo = document.getElementById('form:titulo') ||
                          document.querySelector('input[id*="titulo"]');
        var textDesc = document.getElementById('form:descricao') ||
                       document.querySelector('textarea[id*="descricao"]');
        var btnCad = document.getElementById('form:cadTopicos') ||
                     document.querySelector('input[id*="cadTopicos"]');

        if (inputTitulo && textDesc && btnCad) {
          inputTitulo.value = ${jsonEncode(titulo)};
          textDesc.value = ${jsonEncode(conteudo)};
          btnCad.click();
          return 'OK';
        }
        return 'ERR';
      })();
    ''');

    if (!res.toString().contains('OK') && mounted) {
      setState(() => _enviando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Erro: Formulário nativo do SIGAA não encontrado.'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgPage,
      body: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        padding: EdgeInsets.only(
          bottom: 36 + MediaQuery.of(context).padding.bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SigaaHeader(
              tag: 'Comunidade Acadêmica',
              title: widget.data.tituloPagina,
              subtitle:
                  'A partir do tópico é que as discussões serão realizadas no fórum do curso.',
              onBack: widget.onVoltar ?? _voltar,
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SigaaSectionTitle('Dados da Discussão'),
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
                        const Text(
                          'Título *',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMain,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _tituloCtrl,
                          maxLength: 100,
                          enabled: !_enviando,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            hintText: 'Ex: Dúvida sobre entrega do projeto...',
                            hintStyle: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 13.5,
                            ),
                            filled: true,
                            fillColor: AppColors.inputBg,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 14,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide:
                                  const BorderSide(color: AppColors.border),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide:
                                  const BorderSide(color: AppColors.border),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: AppColors.primary,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Conteúdo *',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMain,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _conteudoCtrl,
                          maxLines: 6,
                          minLines: 5,
                          enabled: !_enviando,
                          decoration: InputDecoration(
                            hintText:
                                'Escreva a mensagem inicial da discussão...',
                            hintStyle: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 13.5,
                            ),
                            filled: true,
                            fillColor: AppColors.inputBg,
                            contentPadding: const EdgeInsets.all(14),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide:
                                  const BorderSide(color: AppColors.border),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide:
                                  const BorderSide(color: AppColors.border),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: AppColors.primary,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton.icon(
                            onPressed: _enviando ? null : _cadastrarTopico,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: _enviando
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const SigaaSvgIcon(
                                    'send',
                                    color: Colors.white,
                                    size: 18,
                                  ),
                            label: Text(
                              _enviando
                                  ? 'Publicando tópico...'
                                  : 'Cadastrar Tópico',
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
              ),
            ),
          ],
        ),
      ),
    );
  }
}