// Tela nativa de edição do Perfil do Discente (foto, descrição, áreas de interesse e Lattes).
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../parsers/perfil_parser.dart';
import '../theme/app_theme.dart';
import '../widgets/sigaa_svg_icon.dart';
import '../widgets/sigaa_ui_components.dart';

class PerfilDiscentePage extends StatefulWidget {
  final PerfilDiscenteData data;
  final WebViewController controller;
  final Future<String?> Function()? onAbrirSeletorFoto;
  final VoidCallback? onVoltar;

  const PerfilDiscentePage({
    super.key,
    required this.data,
    required this.controller,
    this.onAbrirSeletorFoto,
    this.onVoltar,
  });

  @override
  State<PerfilDiscentePage> createState() => _PerfilDiscentePageState();
}

class _PerfilDiscentePageState extends State<PerfilDiscentePage> {
  late final TextEditingController _descricaoCtrl;
  late final TextEditingController _areasCtrl;
  late final TextEditingController _lattesCtrl;
  late final TextEditingController _assinaturaCtrl;
  late final TextEditingController _dataNascCtrl;
  final TextEditingController _senhaCtrl = TextEditingController();

  bool _salvando = false;
  bool _senhaVisivel = false;
  String? _nomeArquivoFoto;

  @override
  void initState() {
    super.initState();
    _descricaoCtrl = TextEditingController(text: widget.data.descricao);
    _areasCtrl = TextEditingController(text: widget.data.areasInteresse);
    _lattesCtrl = TextEditingController(text: widget.data.lattes);
    _assinaturaCtrl = TextEditingController(text: widget.data.assinatura);
    _dataNascCtrl = TextEditingController(text: widget.data.dataNascimento);

    _exibirErroSeHouver(widget.data.mensagemErro);
  }

  @override
  void didUpdateWidget(covariant PerfilDiscentePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    setState(() {
      _salvando = false;
      if (oldWidget.data != widget.data) {
        if (widget.data.descricao.isNotEmpty) {
          _descricaoCtrl.text = widget.data.descricao;
        }
        if (widget.data.areasInteresse.isNotEmpty) {
          _areasCtrl.text = widget.data.areasInteresse;
        }
        if (widget.data.lattes.isNotEmpty) {
          _lattesCtrl.text = widget.data.lattes;
        }
        if (widget.data.assinatura.isNotEmpty) {
          _assinaturaCtrl.text = widget.data.assinatura;
        }
        if (widget.data.dataNascimento.isNotEmpty) {
          _dataNascCtrl.text = widget.data.dataNascimento;
        }
        if (!widget.data.temFotoCadastrada) {
          _nomeArquivoFoto = null;
        }
      }
    });
    if (oldWidget.data.mensagemErro != widget.data.mensagemErro) {
      _exibirErroSeHouver(widget.data.mensagemErro);
    }
  }

  void _exibirErroSeHouver(String? erro) {
    if (erro != null && erro.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(erro),
            backgroundColor: AppColors.danger,
            behavior: SnackBarBehavior.floating,
          ),
        );
      });
    }
  }

  @override
  void dispose() {
    _descricaoCtrl.dispose();
    _areasCtrl.dispose();
    _lattesCtrl.dispose();
    _assinaturaCtrl.dispose();
    _dataNascCtrl.dispose();
    _senhaCtrl.dispose();
    super.dispose();
  }

  Future<void> _selecionarFoto() async {
    if (widget.onAbrirSeletorFoto != null) {
      final nome = await widget.onAbrirSeletorFoto!();
      if (nome != null && nome.isNotEmpty && mounted) {
        setState(() => _nomeArquivoFoto = nome);
      }
      return;
    }

    await widget.controller.runJavaScript('''
      (function() {
        var form = document.querySelector('form[action*="perfil.jsf"]') || document;
        var inp = form.querySelector('input[type="file"]');
        if (inp) {
          inp.setAttribute('accept', 'image/*');
          inp.click();
        }
      })();
    ''');

    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    final res = await widget.controller.runJavaScriptReturningResult('''
      (function() {
        var form = document.querySelector('form[action*="perfil.jsf"]') || document;
        var inp = form.querySelector('input[type="file"]');
        return (inp && inp.files && inp.files.length > 0) ? inp.files[0].name : '';
      })();
    ''');
    final nome = res.toString().replaceAll('"', '').trim();
    if (nome.isNotEmpty && mounted) {
      setState(() => _nomeArquivoFoto = nome);
    }
  }


  Future<void> _cancelar() async {
    await widget.controller.runJavaScript('''
      (function() {
        window.confirm = function() { return true; };
        var form = document.querySelector('form[action*="perfil.jsf"]') || document;
        var btnCancel = form.querySelector('input[type="submit"][value*="Cancelar"]') ||
                        Array.from(form.querySelectorAll('input[type="submit"], button')).find(function(b) {
                          return ((b.value || '') + ' ' + (b.textContent || '')).toLowerCase().includes('cancelar');
                        });
        if (btnCancel) { btnCancel.click(); return; }
        window.location.href = '/sigaa/portais/discente/discente.jsf';
      })();
    ''');
  }

  String _gerarScriptPreenchimentoForm() {
    return '''
      function preencherCampo(el, valor) {
        if (!el) return;
        el.removeAttribute('onfocus');
        el.removeAttribute('onclick');
        el.removeAttribute('onkeypress');
        el.value = valor;
        el.dispatchEvent(new Event('input', { bubbles: true }));
        el.dispatchEvent(new Event('change', { bubbles: true }));
      }

      var form = document.querySelector('form[action*="perfil.jsf"]') ||
                 Array.from(document.forms).find(function(f) {
                   return f.querySelector('input[value*="Gravar"]') || f.querySelector('input[type="file"]');
                 }) ||
                 document.forms[0];
      if (!form) return null;

      var radioArquivo = document.getElementById('tipoenviofotoarquivo');
      if (radioArquivo) {
        radioArquivo.checked = true;
        if (typeof exibirFlash === 'function') exibirFlash();
      }

      var elDesc = form.querySelector('textarea[id\$=":descricaoPessoal"], textarea[name\$=":descricaoPessoal"]') ||
                   form.querySelectorAll('textarea')[0];
      preencherCampo(elDesc, ${jsonEncode(_descricaoCtrl.text)});

      var elAreas = form.querySelector('textarea[id\$=":areasInteresse"], textarea[name\$=":areasInteresse"]') ||
                    form.querySelectorAll('textarea')[1];
      preencherCampo(elAreas, ${jsonEncode(_areasCtrl.text)});

      var inpLattes = form.querySelector('input[id\$=":curriculoLattes"], input[name\$=":curriculoLattes"]') ||
                      Array.from(form.querySelectorAll('input[type="text"]')).find(function(i) {
                        return ((i.id || '') + ' ' + (i.name || '')).toLowerCase().includes('lattes');
                      });
      preencherCampo(inpLattes, ${jsonEncode(_lattesCtrl.text)});

      var textareas = form.querySelectorAll('textarea');
      var elAssinatura = textareas.length > 2 ? textareas[2] : null;
      preencherCampo(elAssinatura, ${jsonEncode(_assinaturaCtrl.text)});

      var boxConfirmacao = form.querySelector('.confirmaSenha, table.confirmacao') || form;
      var inpData = boxConfirmacao.querySelector('input[id\$=":Data"], input[name\$=":Data"]') ||
                    boxConfirmacao.querySelector('input[type="text"]');
      preencherCampo(inpData, ${jsonEncode(_dataNascCtrl.text.trim())});

      var inpSenha = boxConfirmacao.querySelector('input[id\$=":senha"], input[name\$=":senha"]') ||
                     boxConfirmacao.querySelector('input[type="password"]') ||
                     form.querySelector('input[id\$=":senha"], input[name\$=":senha"]');
      preencherCampo(inpSenha, ${jsonEncode(_senhaCtrl.text)});
    ''';
  }

  Future<void> _removerFotoAtual() async {
    if (_dataNascCtrl.text.trim().isEmpty || _senhaCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Preencha sua data de nascimento e sua senha atual abaixo antes de remover a foto.',
          ),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remover Foto'),
        content: const Text('Deseja remover a foto atual do seu perfil?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Remover'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    setState(() => _salvando = true);

    await widget.controller.runJavaScript('''
      (function() {
        window.confirm = function() { return true; };
        ${_gerarScriptPreenchimentoForm()}

        var link = form.querySelector('a[id\$=":btnExcluirFoto"], a.btnExcluirFoto') ||
                   Array.from(form.querySelectorAll('a')).find(function(a) {
                     var t = (a.textContent || '').toLowerCase();
                     var oc = a.getAttribute('onclick') || '';
                     return t.includes('excluir') || t.includes('remover') || oc.includes('btnExcluirFoto');
                   });
        if (link) {
          link.click();
        }
      })();
    ''');

    Future.delayed(const Duration(seconds: 4), () {
      if (mounted && _salvando) {
        setState(() => _salvando = false);
      }
    });
  }

  Future<void> _gravarPerfil() async {
    if (_dataNascCtrl.text.trim().isEmpty || _senhaCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Preencha sua data de nascimento e sua senha atual.'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _salvando = true);

    await widget.controller.runJavaScript('''
      (function() {
        ${_gerarScriptPreenchimentoForm()}

        var btnGravar = form.querySelector('input[type="submit"][value*="Gravar"]') ||
                        Array.from(form.querySelectorAll('input[type="submit"], button')).find(function(b) {
                          var v = ((b.value || '') + ' ' + (b.textContent || '')).toLowerCase();
                          return v.includes('gravar') || v.includes('alterar') || v.includes('salvar');
                        });
        if (btnGravar) {
          btnGravar.click();
        } else {
          form.submit();
        }
      })();
    ''');

    Future.delayed(const Duration(seconds: 4), () {
      if (mounted && _salvando) {
        setState(() => _salvando = false);
      }
    });
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgPage,
      body: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 50),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SigaaHeader(
              tag: 'Portal Discente',
              title: 'Editar Perfil',
              subtitle:
                  'A foto adicionada será utilizada no Portal da Turma como parte de sua identificação.',
              onBack: widget.onVoltar ?? _cancelar,
            ),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Card de Foto de Perfil
                  SigaaCard(
                    child: Column(
                      children: [
                        if (widget.data.urlFoto.isNotEmpty)
                          Container(
                            width: 100,
                            height: 125,
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppColors.border,
                                width: 2,
                              ),
                              boxShadow: AppShadows.card,
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: SigaaAuthImage(
                                imageUrl: widget.data.urlFoto,
                                controller: widget.controller,
                                width: 100,
                                height: 125,
                                fit: BoxFit.cover,
                                fallback: const Center(
                                  child: SigaaSvgIcon(
                                    'user',
                                    size: 48,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ),
                            ),
                          ),

                        if (widget.data.temFotoCadastrada)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: InkWell(
                              onTap: _removerFotoAtual,
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFEBEE),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: const Color(0xFFFFCDD2),
                                  ),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SigaaSvgIcon(
                                      'xCircle',
                                      size: 16,
                                      color: AppColors.danger,
                                    ),
                                    SizedBox(width: 6),
                                    Text(
                                      'Remover Foto Atual',
                                      style: TextStyle(
                                        color: AppColors.danger,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                        // Botão Escolher Foto da Galeria
                        InkWell(
                          onTap: _selecionarFoto,
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryBg,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppColors.primary,
                                width: 1.5,
                              ),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SigaaSvgIcon(
                                  'fileText',
                                  size: 20,
                                  color: AppColors.primary,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Escolher Foto da Galeria',
                                  style: TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 6),
                        if (_nomeArquivoFoto != null &&
                            _nomeArquivoFoto!.isNotEmpty)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SigaaSvgIcon(
                                'checkCircle',
                                size: 14,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  _nomeArquivoFoto!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          )
                        else
                          const Text(
                            'Nenhuma imagem selecionada',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                      ],
                    ),
                  ),

                  // Card de Campos Textuais
                  SigaaCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Descrição Pessoal:',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMain,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _descricaoCtrl,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            hintText: 'Fale um pouco sobre você...',
                          ),
                        ),

                        const SizedBox(height: 16),

                        const Text(
                          'Áreas de Interesse:',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMain,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          '(Áreas de interesse de ensino e pesquisa)',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _areasCtrl,
                          maxLines: 3,
                        ),

                        const SizedBox(height: 16),

                        const Text(
                          'Currículo Lattes:',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMain,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _lattesCtrl,
                          keyboardType: TextInputType.url,
                          decoration: const InputDecoration(
                            hintText: 'http://lattes.cnpq.br/...',
                          ),
                        ),

                        const SizedBox(height: 16),

                        const Text(
                          'Assinatura:',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMain,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          '(Utilizada nas mensagens da caixa postal)',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _assinaturaCtrl,
                          maxLines: 3,
                        ),
                      ],
                    ),
                  ),

                  // Card Confirme Seus Dados
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.primary,
                        width: 1.5,
                      ),
                      boxShadow: AppShadows.card,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Center(
                          child: Text(
                            'CONFIRME SEUS DADOS',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),

                        const Text(
                          'Data de Nascimento:',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMain,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _dataNascCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [_DataMaskFormatter()],
                          decoration: const InputDecoration(
                            hintText: 'DD/MM/AAAA',
                          ),
                        ),

                        const SizedBox(height: 14),

                        const Text(
                          'Senha Atual do SIGAA:',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMain,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _senhaCtrl,
                          obscureText: !_senhaVisivel,
                          decoration: InputDecoration(
                            hintText: 'Digite sua senha para confirmar',
                            suffixIcon: IconButton(
                              onPressed: () {
                                setState(() {
                                  _senhaVisivel = !_senhaVisivel;
                                });
                              },
                              tooltip: _senhaVisivel
                                  ? 'Ocultar senha'
                                  : 'Ver senha',
                              icon: Icon(
                                _senhaVisivel
                                    ? Icons.visibility_off_rounded
                                    : Icons.visibility_rounded,
                                color: AppColors.textMuted,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Grid de botões Cancelar / Gravar
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 50,
                          child: OutlinedButton(
                            onPressed: _salvando ? null : _cancelar,
                            style: OutlinedButton.styleFrom(
                              backgroundColor: AppColors.surface,
                              foregroundColor: AppColors.danger,
                              side: const BorderSide(
                                color: AppColors.border,
                                width: 1.5,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text(
                              'Cancelar',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _salvando ? null : _gravarPerfil,
                          child: Text(_salvando ? 'Salvando...' : 'Gravar'),
                        ),
                      ),
                    ],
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

class _DataMaskFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 8) digits = digits.substring(0, 8);

    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i == 2 || i == 4) buffer.write('/');
      buffer.write(digits[i]);
    }

    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}