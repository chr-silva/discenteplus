// Tela nativa da Turma Virtual (última notícia, tópicos de aula, downloads, atividades e YouTube).
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../parsers/turma_virtual_parser.dart';
import '../theme/app_theme.dart';
import '../widgets/sigaa_svg_icon.dart';
import '../widgets/sigaa_ui_components.dart';

class TurmaVirtualPage extends StatefulWidget {
  final TurmaVirtualData data;
  final WebViewController controller;
  final VoidCallback? onVoltar;

  const TurmaVirtualPage({
    super.key,
    required this.data,
    required this.controller,
    this.onVoltar,
  });

  @override
  State<TurmaVirtualPage> createState() => _TurmaVirtualPageState();
}

class _TurmaVirtualPageState extends State<TurmaVirtualPage> {
  @override
  void initState() {
    super.initState();
    if (widget.data.mensagemErro != null &&
        widget.data.mensagemErro!.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.data.mensagemErro!),
            backgroundColor: AppColors.danger,
            behavior: SnackBarBehavior.floating,
          ),
        );
      });
    }
  }

  Future<void> _abrirParticipantes() async {
    await widget.controller.runJavaScript('''
      (function() {
        var candidatos = Array.from(document.querySelectorAll('.itemMenu, a, span'));
        var alvo = candidatos.find(function(el) {
          return (el.innerText || el.textContent || '').trim().toLowerCase() === 'participantes';
        });
        if (alvo) {
          var link = alvo.tagName === 'A' ? alvo : alvo.closest('a');
          if (link) { link.click(); return; }
          alvo.click();
        } else {
          window.location.href = '/sigaa/ava/participantes.jsf';
        }
      })();
    ''');
  }

  Future<void> _voltarPortalDiscente() async {
    await widget.controller.runJavaScript('''
      window.location.href = '/sigaa/verPortalDiscente.do';
    ''');
  }

  Future<void> _abrirUrlExterna(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _acessarAtividade(MaterialTurmaItem item) async {
    if (item.statusPrazo == StatusPrazoAtividade.expirado ||
        item.statusPrazo == StatusPrazoAtividade.futuro) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Esta atividade encontra-se indisponível (${item.badgePrazo.toLowerCase()}).',
          ),
          backgroundColor: AppColors.textMuted,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    await widget.controller.runJavaScript('''
      (function() {
        var el = ${jsonEncode(item.idOriginal)} ? document.getElementById(${jsonEncode(item.idOriginal)}) : null;
        var scriptOnclick = ${jsonEncode(item.onclickAttr)} || (el ? el.getAttribute('onclick') : '');
        if (scriptOnclick) {
          var limpo = scriptOnclick.replace(/return\\s+false;?/gi, '');
          eval(limpo);
        } else if (el) {
          el.click();
        }
      })();
    ''');
  }

  Future<void> _baixarArquivo(MaterialTurmaItem item) async {
    await widget.controller.runJavaScript('''
      (function() {
        var idOriginal = ${jsonEncode(item.idOriginal)};
        var onclickAttr = ${jsonEncode(item.onclickAttr)};
        var nomeBruto = ${jsonEncode(item.titulo)};
        var extensao = ${jsonEncode(item.extensao)};

        var elOriginal = idOriginal ? document.getElementById(idOriginal) : null;
        var scriptOnclick = onclickAttr || (elOriginal ? elOriginal.getAttribute('onclick') : '');
        var form = elOriginal ? elOriginal.closest('form') : document.forms['formAva'];
        if (!form) {
          if (elOriginal) elOriginal.click();
          return;
        }

        var formData = new FormData(form);
        if (scriptOnclick) {
          var matchParams = scriptOnclick.match(/jsfcljs\\s*\\([^,]+,\\s*'([^']+)'/);
          if (matchParams && matchParams[1]) {
            var pares = matchParams[1].split(',');
            for (var i = 0; i < pares.length; i += 2) {
              if (pares[i] && pares[i+1] !== undefined) {
                formData.set(pares[i], pares[i+1]);
              }
            }
          }
        }

        var nomeLimpo = (nomeBruto || 'material_sigaa').trim()
          .replace(/(\\.[a-zA-Z0-9]{2,4})+\$/i, '')
          .replace(/[^a-zA-Z0-9_\\-\\.]/g, '_') + extensao;

        if (window.FlutterUI) {
          window.FlutterUI.postMessage(JSON.stringify({
            evento: 'download_iniciado',
            nomeArquivo: nomeLimpo
          }));
        }

        fetch(form.action, {
          method: 'POST',
          body: new URLSearchParams(formData),
          headers: { 'Content-Type': 'application/x-www-form-urlencoded' }
        })
        .then(function(response) {
          if (!response.ok) throw new Error('Erro no servidor');
          return response.blob();
        })
        .then(function(blob) {
          var reader = new FileReader();
          reader.readAsDataURL(blob);
          reader.onloadend = function() {
            if (window.FlutterUI) {
              window.FlutterUI.postMessage(JSON.stringify({
                evento: 'download_concluido',
                nomeArquivo: nomeLimpo,
                base64: reader.result
              }));
            }
          };
        })
        .catch(function(err) {
          if (elOriginal) elOriginal.click();
        });
      })();
    ''');
  }

  @override
  Widget build(BuildContext context) {
    final badgeHeader =
        '${widget.data.codigoMateria} ${widget.data.periodoMateria}'.trim();

    return Scaffold(
      backgroundColor: AppColors.bgPage,
      body: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 60),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header da Turma (.turma-header)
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
                    onPressed: widget.onVoltar ?? _voltarPortalDiscente,
                    tooltip: 'Voltar',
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
                          child: Text(
                            badgeHeader,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        Text(
                          widget.data.nomeMateria,
                          style: const TextStyle(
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

            // Barra de ações rápidas (Participantes)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: SizedBox(
                height: 44,
                child: OutlinedButton.icon(
                  onPressed: _abrirParticipantes,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.surface,
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const SigaaSvgIcon(
                    'users',
                    size: 18,
                    color: AppColors.primary,
                  ),
                  label: const Text(
                    'Participantes',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Card de Última Notícia
                  if (widget.data.ultimaNoticia != null)
                    _buildNoticiaCard(widget.data.ultimaNoticia!),

                  // Título da seção de tópicos
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Row(
                      children: [
                        const SigaaSvgIcon(
                          'bookOpen',
                          size: 16,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'TÓPICOS DE AULA E MATERIAIS (${widget.data.topicos.length})',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textMuted,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Lista de Tópicos
                  if (widget.data.topicos.isEmpty)
                    const SigaaEmptyBox(
                      'Nenhum tópico ou material encontrado nesta matéria.',
                    )
                  else
                    ...widget.data.topicos.map(_buildTopicoCard),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoticiaCard(NoticiaTurma noticia) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFDE68A)),
        boxShadow: AppShadows.card,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: const BoxDecoration(
          border: Border(
            left: BorderSide(color: Color(0xFFB45309), width: 4),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                SigaaSvgIcon('pin', size: 14, color: Color(0xFFB45309)),
                SizedBox(width: 6),
                Text(
                  'ÚLTIMA NOTÍCIA',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFB45309),
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
            if (noticia.titulo.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                noticia.titulo,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF78350F),
                  height: 1.35,
                ),
              ),
            ],
            if (noticia.corpo.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                noticia.corpo,
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF334155),
                  height: 1.5,
                ),
              ),
            ],
            if (noticia.autor.isNotEmpty) ...[
              const SizedBox(height: 10),
              const Divider(color: Color(0xFFFCD34D), height: 1),
              const SizedBox(height: 8),
              Text(
                noticia.autor,
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF92400E),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
  Widget _buildTopicoCard(TopicoAula topico) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            topico.titulo,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F172A),
              height: 1.3,
            ),
          ),
          if (topico.descricao.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              topico.descricao,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF475569),
                height: 1.5,
              ),
            ),
          ],
          if (topico.materiais.isNotEmpty) ...[
            const SizedBox(height: 6),
            ...topico.materiais.map(_buildMaterialItem),
          ],
        ],
      ),
    );
  }

  Widget _buildMaterialItem(MaterialTurmaItem item) {
    switch (item.tipo) {
      case TipoMaterialTurma.youtube:
        return Container(
          margin: const EdgeInsets.only(top: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: () => _abrirUrlExterna(item.url),
                child: Row(
                  children: [
                    const SigaaSvgIcon(
                      'play',
                      color: AppColors.primary,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        item.titulo,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: () => _abrirUrlExterna(item.url),
                borderRadius: BorderRadius.circular(10),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.network(
                          'https://img.youtube.com/vi/${item.youtubeId}/hqdefault.jpg',
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            color: Colors.black87,
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.smart_display_rounded,
                              color: Colors.white,
                              size: 48,
                            ),
                          ),
                        ),
                        Container(
                          color: Colors.black.withValues(alpha: 0.28),
                          alignment: Alignment.center,
                          child: Container(
                            width: 54,
                            height: 38,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFF0000),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.play_arrow_rounded,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );

      case TipoMaterialTurma.linkExterno:
        return InkWell(
          onTap: () => _abrirUrlExterna(item.url),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: Row(
              children: [
                const SigaaSvgIcon(
                  'globe',
                  size: 17,
                  color: Color(0xFF1D4ED8),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.titulo,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1E40AF),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Acessar site',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF1D4ED8),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(width: 3),
                    SigaaSvgIcon(
                      'chevronRight',
                      size: 15,
                      color: Color(0xFF1D4ED8),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );

      case TipoMaterialTurma.atividade:
        final isDisabled = item.statusPrazo == StatusPrazoAtividade.expirado ||
            item.statusPrazo == StatusPrazoAtividade.futuro;
        final bgCard =
            isDisabled ? const Color(0xFFF1F5F9) : const Color(0xFFFDF4FF);
        final borderColor =
            isDisabled ? const Color(0xFFCBD5E1) : const Color(0xFFF5D0FE);
        final textColor =
            isDisabled ? AppColors.textMuted : const Color(0xFF701A75);

        return Opacity(
          opacity: isDisabled ? 0.75 : 1.0,
          child: InkWell(
            onTap: () => _acessarAtividade(item),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: bgCard,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                children: [
                  SigaaSvgIcon(
                    'fileText',
                    size: 18,
                    color: textColor,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      children: [
                        Text(
                          item.titulo,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: textColor,
                          ),
                        ),
                        if (item.badgePrazo.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: isDisabled
                                  ? AppColors.border
                                  : const Color(0xFFFCE7F3),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              item.badgePrazo,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: textColor,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isDisabled ? 'Indisponível' : 'Acessar',
                    style: TextStyle(
                      fontSize: 12,
                      color: textColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

      case TipoMaterialTurma.arquivo:
        final isPlanilhaOuSlide = item.extensao == '.pptx' ||
            item.extensao == '.xlsx';
        return InkWell(
          onTap: () => _baixarArquivo(item),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8F9FA),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                SigaaSvgIcon(
                  isPlanilhaOuSlide ? 'barChart' : 'filePdf',
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.titulo,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMain,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SigaaSvgIcon(
                      'download',
                      size: 14,
                      color: AppColors.primary,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Baixar',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
    }
  }
}