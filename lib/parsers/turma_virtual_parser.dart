// Parser da Turma Virtual do SIGAA.
// Extrai cabeçalho da disciplina, última notícia formatada e todos os tópicos
// de aula com seus respectivos materiais (arquivos, atividades, YouTube e links),
// deduplicando links que aparecem simultaneamente em `.item` e no texto livre.
import 'package:beautiful_soup_dart/beautiful_soup.dart';

enum TipoMaterialTurma {
  youtube,
  linkExterno,
  atividade,
  arquivo,
}

enum StatusPrazoAtividade {
  ativo,
  expirado,
  futuro,
}

class NoticiaTurma {
  final String titulo;
  final String corpo;
  final String autor;

  const NoticiaTurma({
    required this.titulo,
    required this.corpo,
    required this.autor,
  });
}

class MaterialTurmaItem {
  final TipoMaterialTurma tipo;
  final String titulo;
  final String url;
  final String youtubeId;
  final String idOriginal;
  final String onclickAttr;
  final String extensao;
  final StatusPrazoAtividade statusPrazo;
  final String badgePrazo;

  const MaterialTurmaItem({
    required this.tipo,
    required this.titulo,
    this.url = '',
    this.youtubeId = '',
    this.idOriginal = '',
    this.onclickAttr = '',
    this.extensao = '.pdf',
    this.statusPrazo = StatusPrazoAtividade.ativo,
    this.badgePrazo = '',
  });
}

class TopicoAula {
  final String titulo;
  final String descricao;
  final List<MaterialTurmaItem> materiais;

  const TopicoAula({
    required this.titulo,
    required this.descricao,
    required this.materiais,
  });
}

class TurmaVirtualData {
  final String? mensagemErro;
  final String codigoMateria;
  final String nomeMateria;
  final String periodoMateria;
  final NoticiaTurma? ultimaNoticia;
  final List<TopicoAula> topicos;

  const TurmaVirtualData({
    this.mensagemErro,
    required this.codigoMateria,
    required this.nomeMateria,
    required this.periodoMateria,
    this.ultimaNoticia,
    required this.topicos,
  });
}

class TurmaVirtualParser {
  static TurmaVirtualData parse(String html) {
    final soup = BeautifulSoup(html);

    // 1. Mensagem de erro/aviso (#painel-erros)
    String? mensagemErro;
    final painelErros = soup.find('div', id: 'painel-erros');
    if (painelErros != null) {
      final liErro = painelErros.find('li');
      final txt = _limparTextoInline(liErro != null ? liErro.text : painelErros.text);
      if (txt.isNotEmpty) mensagemErro = txt;
    }

    // 2. Cabeçalho da disciplina
    final codigoRaw = _limparTextoInline(
      soup.find('a', id: 'linkCodigoTurma')?.text.replaceAll('-', '') ?? '',
    );
    final codigoMateria = codigoRaw.isNotEmpty ? codigoRaw : 'TURMA';
    final nomeRaw = _limparTextoInline(
      soup.find('a', id: 'linkNomeTurma')?.text ?? '',
    );
    final nomeMateria = nomeRaw.isNotEmpty ? nomeRaw : 'Disciplina';
    final periodoMateria = _limparTextoInline(
      soup.find('a', id: 'linkPeriodoTurma')?.text ?? '',
    );

    // 3. Última Notícia (preservando parágrafos, <br>, listas e removendo indentação HTML)
    NoticiaTurma? ultimaNoticia;
    final blocoNoticia = soup.find('div', id: 'ultimaNoticia') ??
        soup.find('div', id: 'j_id_jsp_981471333_135_body') ??
        soup.find('div', class_: 'descricaoOperacao');

    if (blocoNoticia != null && _limparTextoInline(blocoNoticia.text).length > 5) {
      // Clona o bloco em um fragmento isolado para remover cabeçalho/rodapé/scripts
      // com `.decompose()` sem mutar a árvore DOM principal.
      final fragNoticia = BeautifulSoup('<div>${blocoNoticia.innerHtml}</div>');
      final rootNoticia = fragNoticia.find('div')!;

      final h4 = rootNoticia.find('h4');
      String tituloNoticia = '';
      if (h4 != null) {
        tituloNoticia = _limparTextoInline(
          h4.text.replaceFirst(
            RegExp(r'Última\s*Not[íi]cia', caseSensitive: false),
            '',
          ),
        );
        h4.decompose();
      }

      final small = rootNoticia.find('small');
      String autorNoticia = '';
      if (small != null) {
        autorNoticia = _limparTextoInline(small.text);
        small.decompose();
      }

      for (final tag in rootNoticia.findAll('script') + rootNoticia.findAll('style')) {
        tag.decompose();
      }

      final corpoCompleto = _htmlParaTextoLimpo(rootNoticia.innerHtml);

      if (tituloNoticia.isNotEmpty || corpoCompleto.isNotEmpty) {
        ultimaNoticia = NoticiaTurma(
          titulo: tituloNoticia,
          corpo: corpoCompleto,
          autor: autorNoticia,
        );
      }
    }

    // 4. Varredura dos tópicos de aula (.topico-aula)
    final topicos = <TopicoAula>[];
    final topicosEls = soup.findAll('div', class_: 'topico-aula');

    for (int i = 0; i < topicosEls.length; i++) {
      final topicoEl = topicosEls[i];
      final tituloEl = topicoEl.find('*', class_: 'titulo');
      final tituloLimpo = _limparTextoInline(tituloEl?.text ?? '');
      final tituloTexto =
          tituloLimpo.isNotEmpty ? tituloLimpo : 'Tópico ${i + 1}';

      final materiais = <MaterialTurmaItem>[];
      final hrefsOuIdsProcessados = <String>{};

      // 4.1 Blocos .item
      for (final item in topicoEl.findAll('*', class_: 'item')) {
        final linkA = item.find('a');
        String nomeItem = _limparTextoInline(linkA?.text ?? '');
        if (nomeItem.isEmpty) {
          nomeItem = _limparTextoInline(
            (item.find('h1') ??
                        item.find('h2') ??
                        item.find('h3') ??
                        item.find('b'))
                    ?.text ??
                '',
          );
        }

        final hrefUrl = linkA?.attributes['href'] ?? '';
        final idOriginal = linkA?.attributes['id'] ?? '';
        final onclickAttr = linkA?.attributes['onclick'] ?? '';

        // Ignora blocos .item vazios que o SIGAA cria como espaçadores
        if (nomeItem.isEmpty && idOriginal.isEmpty && onclickAttr.isEmpty) {
          continue;
        }

        if (idOriginal.isNotEmpty) hrefsOuIdsProcessados.add(idOriginal);
        if (hrefUrl.isNotEmpty && hrefUrl != '#') {
          hrefsOuIdsProcessados.add(hrefUrl);
        }

        final descItemEl = item.find('*', class_: 'descricao-item');
        final descTexto = _limparTextoInline(descItemEl?.text ?? '');
        final infoPrazo = _analisarStatusPrazo(descTexto);

        final embedTag = item.find('embed');
        final paramMovie = item.find('param', attrs: {'name': 'movie'});
        final ytSource = (embedTag?.attributes['src'] ?? '').isNotEmpty
            ? embedTag!.attributes['src']!
            : (paramMovie?.attributes['value'] ?? '').isNotEmpty
                ? paramMovie!.attributes['value']!
                : hrefUrl;

        final videoId = _extrairYouTubeId(ytSource);
        if (videoId.isNotEmpty ||
            ytSource.contains('youtube.com') ||
            ytSource.contains('youtu.be')) {
          if (videoId.isNotEmpty) {
            materiais.add(
              MaterialTurmaItem(
                tipo: TipoMaterialTurma.youtube,
                titulo: nomeItem.isNotEmpty ? nomeItem : 'Vídeo do YouTube',
                url: 'https://www.youtube.com/watch?v=$videoId',
                youtubeId: videoId,
              ),
            );
          }
          continue;
        }

        final imgAnterior = item.find('img');
        final imgSrc = (imgAnterior?.attributes['src'] ?? '').toLowerCase();
        final idLower = idOriginal.toLowerCase();
        final onclickLower = onclickAttr.toLowerCase();

        final isAtividade = idLower.contains('tarefa') ||
            idLower.contains('questionario') ||
            idLower.contains('forum') ||
            onclickLower.contains('tarefa') ||
            onclickLower.contains('questionario') ||
            onclickLower.contains('forum') ||
            imgSrc.contains('questionario.png') ||
            imgSrc.contains('tarefa.png');

        if (isAtividade) {
          materiais.add(
            MaterialTurmaItem(
              tipo: TipoMaterialTurma.atividade,
              titulo: nomeItem,
              idOriginal: idOriginal,
              onclickAttr: onclickAttr,
              statusPrazo: infoPrazo.status,
              badgePrazo: infoPrazo.badge,
            ),
          );
        } else {
          materiais.add(
            MaterialTurmaItem(
              tipo: TipoMaterialTurma.arquivo,
              titulo: nomeItem,
              idOriginal: idOriginal,
              onclickAttr: onclickAttr,
              extensao: _detectarExtensao(nomeItem, imgSrc),
            ),
          );
        }
      }

      // 4.2 Links soltos fora de .item
      // Varre o restante do tópico ignorando links já capturados em 4.1 para evitar
      // cards duplicados quando o docente cola links externos no texto livre.
      for (final link in topicoEl.findAll('a')) {
        if (_estaDentroDeItem(link)) continue;

        final idOriginal = link.attributes['id'] ?? '';
        final hrefUrl = link.attributes['href'] ?? '';
        final onclickAttr = link.attributes['onclick'] ?? '';
        final nomeItem = _limparTextoInline(link.text);

        if (idOriginal.isNotEmpty && hrefsOuIdsProcessados.contains(idOriginal)) {
          continue;
        }
        if (hrefUrl.isNotEmpty &&
            hrefUrl != '#' &&
            hrefsOuIdsProcessados.contains(hrefUrl)) {
          continue;
        }
        if (nomeItem.isEmpty && hrefUrl.isEmpty) continue;

        final videoId = _extrairYouTubeId(hrefUrl);
        final isYouTube = videoId.isNotEmpty ||
            hrefUrl.contains('youtube.com') ||
            hrefUrl.contains('youtu.be');
        final isExternalLink = hrefUrl.startsWith('http') &&
            !hrefUrl.contains('sigaa.ifpa.edu.br');

        final idLower = idOriginal.toLowerCase();
        final onclickLower = onclickAttr.toLowerCase();
        final imgAnterior = link.parent?.find('img');
        final imgSrc = (imgAnterior?.attributes['src'] ?? '').toLowerCase();

        final isAtividade = idLower.contains('tarefa') ||
            idLower.contains('questionario') ||
            idLower.contains('forum') ||
            onclickLower.contains('tarefa') ||
            onclickLower.contains('questionario') ||
            onclickLower.contains('forum') ||
            imgSrc.contains('questionario.png') ||
            imgSrc.contains('tarefa.png');

        if (isYouTube) {
          if (videoId.isNotEmpty) {
            materiais.add(
              MaterialTurmaItem(
                tipo: TipoMaterialTurma.youtube,
                titulo: nomeItem.isNotEmpty ? nomeItem : 'Vídeo do YouTube',
                url: 'https://www.youtube.com/watch?v=$videoId',
                youtubeId: videoId,
              ),
            );
          }
        } else if (isExternalLink) {
          materiais.add(
            MaterialTurmaItem(
              tipo: TipoMaterialTurma.linkExterno,
              titulo: nomeItem.isNotEmpty ? nomeItem : hrefUrl,
              url: hrefUrl,
            ),
          );
        } else if (isAtividade) {
          materiais.add(
            MaterialTurmaItem(
              tipo: TipoMaterialTurma.atividade,
              titulo: nomeItem,
              idOriginal: idOriginal,
              onclickAttr: onclickAttr,
            ),
          );
        } else if (idOriginal.isNotEmpty || onclickAttr.isNotEmpty) {
          materiais.add(
            MaterialTurmaItem(
              tipo: TipoMaterialTurma.arquivo,
              titulo: nomeItem,
              idOriginal: idOriginal,
              onclickAttr: onclickAttr,
              extensao: _detectarExtensao(nomeItem, imgSrc),
            ),
          );
        }
      }

      // 4.3 Descrição textual limpa do tópico (.conteudotopico)
      // Ignora <script>, <style>, .item, .descricao-item e links que viraram cards
      final conteudoEl = topicoEl.find('*', class_: 'conteudotopico');
      final descricaoTexto = _extrairDescricaoLimpa(conteudoEl, materiais);

      topicos.add(
        TopicoAula(
          titulo: tituloTexto,
          descricao: descricaoTexto,
          materiais: materiais,
        ),
      );
    }

    return TurmaVirtualData(
      mensagemErro: mensagemErro,
      codigoMateria: codigoMateria,
      nomeMateria: nomeMateria,
      periodoMateria: periodoMateria,
      ultimaNoticia: ultimaNoticia,
      topicos: topicos,
    );
  }

  static bool _estaDentroDeItem(Bs4Element el) {
    Bs4Element? atual = el.parent;
    while (atual != null) {
      if (atual.classes.contains('item') ||
          atual.classes.contains('descricao-item')) {
        return true;
      }
      atual = atual.parent;
    }
    return false;
  }

  static String _limparTextoInline(String input) {
    return input
        .replaceAll('\u00a0', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Converte HTML arbitrário para texto limpo preservando quebras de linha
  /// semânticas (<br>, <p>, <div>, <li>) e removendo indentação crua do HTML.
  static String _htmlParaTextoLimpo(String rawHtml) {
    if (rawHtml.trim().isEmpty) return '';

    // Primeiro colapsa espaços/quebras literais da indentação do HTML fonte,
    // depois reinjeta quebras de linha apenas onde há tags estruturais semânticas.
    var html = rawHtml.replaceAll(RegExp(r'[ \t\r\n]+'), ' ');
    html = html.replaceAll(RegExp(r'<br\b[^>]*>', caseSensitive: false), '\n');
    html = html.replaceAll(RegExp(r'<li\b[^>]*>', caseSensitive: false), '\n• ');
    html = html.replaceAll(
      RegExp(r'</(p|div|li|h[1-6]|blockquote|tr)>', caseSensitive: false),
      '\n\n',
    );
    html = html.replaceAll(
      RegExp(
        r'<(p|div|h[1-6]|blockquote|ul|ol|tr)\b[^>]*>',
        caseSensitive: false,
      ),
      '\n',
    );

    final root = BeautifulSoup('<div>$html</div>').find('div');
    final textoDecodificado =
        (root?.text ?? '').replaceAll('\u00a0', ' ');

    final linhas = textoDecodificado
        .split('\n')
        .map((l) => l.replaceAll(RegExp(r'\s+'), ' ').trim())
        .toList();

    final resultado = <String>[];
    bool ultimaVazia = true;
    for (final linha in linhas) {
      if (linha.isEmpty) {
        if (!ultimaVazia) {
          resultado.add('');
          ultimaVazia = true;
        }
      } else {
        resultado.add(linha);
        ultimaVazia = false;
      }
    }

    while (resultado.isNotEmpty && resultado.last.isEmpty) {
      resultado.removeLast();
    }

    return resultado.join('\n');
  }

  /// Extrai apenas o texto real do tópico, filtrando <script>, <style>,
  /// blocos .item, tabelas de materiais e links já convertidos em cards.
  static String _extrairDescricaoLimpa(
    Bs4Element? conteudoEl,
    List<MaterialTurmaItem> materiais,
  ) {
    if (conteudoEl == null) return '';

    final frag = BeautifulSoup('<div>${conteudoEl.innerHtml}</div>');
    final root = frag.find('div')!;

    final remover = root.findAll('*').where((el) {
      final tag = (el.name ?? '').toLowerCase();
      if (tag == 'script' ||
          tag == 'style' ||
          tag == 'object' ||
          tag == 'embed' ||
          tag == 'table') {
        return true;
      }
      if (el.id.contains('listaMateriais') ||
          el.classes.contains('item') ||
          el.classes.contains('descricao-item')) {
        return true;
      }
      return false;
    }).toList();

    for (final el in remover) {
      el.decompose();
    }

    // Remove links que já viraram cards (quando formam o bloco inteiro)
    final titulosMateriais = materiais
        .map((m) => _limparTextoInline(m.titulo))
        .where((t) => t.isNotEmpty)
        .toSet();

    for (final link in root.findAll('a').toList()) {
      final textoLink = _limparTextoInline(link.text);
      final href = link.attributes['href'] ?? '';
      final ehCard = titulosMateriais.contains(textoLink) ||
          href.contains('youtube.com') ||
          href.contains('youtu.be') ||
          (href.startsWith('http') && !href.contains('sigaa.ifpa.edu.br'));
      if (!ehCard) continue;

      final pai = link.parent;
      if (pai != null &&
          pai.element != root.element &&
          (pai.name == 'p' || pai.name == 'div' || pai.name == 'li') &&
          _limparTextoInline(pai.text) == textoLink) {
        pai.decompose();
      } else if (_limparTextoInline(root.text) == textoLink) {
        link.decompose();
      }
    }

    return _htmlParaTextoLimpo(root.innerHtml);
  }

  static String _detectarExtensao(String nomeItem, String imgSrc) {
    final lower = nomeItem.toLowerCase();
    if (lower.contains('.pptx') || lower.contains('.ppt')) return '.pptx';
    if (lower.contains('.xlsx') || lower.contains('.xls')) return '.xlsx';
    if (lower.contains('.docx') || lower.contains('.doc')) return '.docx';
    if (lower.contains('.zip') || lower.contains('.rar')) return '.zip';
    if (lower.contains('.pdf') || imgSrc.contains('pdf')) return '.pdf';
    return '.pdf';
  }

  static String _extrairYouTubeId(String url) {
    if (url.isEmpty) return '';
    if (url.contains('youtu.be/')) {
      return url.split('youtu.be/')[1].split('?')[0].split('&')[0];
    }
    if (url.contains('youtube.com/v/')) {
      return url.split('youtube.com/v/')[1].split('?')[0].split('&')[0];
    }
    if (url.contains('youtube.com/embed/')) {
      return url.split('youtube.com/embed/')[1].split('?')[0].split('&')[0];
    }
    if (url.contains('watch?v=')) {
      return url.split('watch?v=')[1].split('&')[0];
    }
    return '';
  }

  static DateTime? _parseDataSigaa(String strData) {
    final match = RegExp(
      r'(\d{2})/(\d{2})/(\d{4})\s+às\s+(\d{1,2})h(\d{0,2})',
      caseSensitive: false,
    ).firstMatch(strData);
    if (match == null) return null;

    final dia = int.parse(match.group(1)!);
    final mes = int.parse(match.group(2)!);
    final ano = int.parse(match.group(3)!);
    final hora = int.parse(match.group(4)!);
    final minuto =
        (match.group(5) != null && match.group(5)!.isNotEmpty)
            ? int.parse(match.group(5)!)
            : 0;

    return DateTime(ano, mes, dia, hora, minuto);
  }

  static ({StatusPrazoAtividade status, String badge}) _analisarStatusPrazo(
    String descricaoTexto,
  ) {
    if (descricaoTexto.isEmpty) {
      return (status: StatusPrazoAtividade.ativo, badge: '');
    }

    final matchFim = RegExp(
      r'finaliza em\s+(\d{2}/\d{2}/\d{4}\s+às\s+\d{1,2}h\d{0,2})',
      caseSensitive: false,
    ).firstMatch(descricaoTexto);

    final matchIni = RegExp(
      r'inicia em\s+(\d{2}/\d{2}/\d{4}\s+às\s+\d{1,2}h\d{0,2})',
      caseSensitive: false,
    ).firstMatch(descricaoTexto);

    final agora = DateTime.now();

    if (matchFim != null) {
      final dataFim = _parseDataSigaa(matchFim.group(1)!);
      if (dataFim != null && agora.isAfter(dataFim)) {
        return (
          status: StatusPrazoAtividade.expirado,
          badge: 'Prazo Encerrado',
        );
      }
    }

    if (matchIni != null) {
      final dataIni = _parseDataSigaa(matchIni.group(1)!);
      if (dataIni != null && agora.isBefore(dataIni)) {
        return (
          status: StatusPrazoAtividade.futuro,
          badge: 'Em Breve',
        );
      }
    }

    return (status: StatusPrazoAtividade.ativo, badge: '');
  }
}