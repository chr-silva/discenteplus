// Parsers das telas do Fórum do Curso:
// - `ForumParser.parseLista`: listagem de tópicos (`ForumCurso/listar.jsf` ou portal);
// - `ForumParser.parseThread`: mensagens de um tópico específico (`mostrar.jsf`);
// - `ForumNovoTopicoData`: identificação da tela de criação de tópico.
import 'package:beautiful_soup_dart/beautiful_soup.dart';

class ForumTopicoResumo {
  final int index;
  final String titulo;
  final String autorNome;
  final String autorMatricula;
  final String respostas;
  final String dataPostagem;

  const ForumTopicoResumo({
    required this.index,
    required this.titulo,
    required this.autorNome,
    required this.autorMatricula,
    required this.respostas,
    required this.dataPostagem,
  });
}

class ForumListaData {
  final String tituloCurso;
  final List<ForumTopicoResumo> topicos;

  const ForumListaData({
    required this.tituloCurso,
    required this.topicos,
  });
}

class ForumMensagemItem {
  final int rowIndex;
  final String autor;
  final String matricula;
  final String dataHora;
  final String avatarUrl;
  final String conteudo;
  final bool podeExcluir;

  const ForumMensagemItem({
    required this.rowIndex,
    required this.autor,
    required this.matricula,
    required this.dataHora,
    required this.avatarUrl,
    required this.conteudo,
    required this.podeExcluir,
  });
}

class ForumThreadData {
  final String tituloThread;
  final List<ForumMensagemItem> mensagens;
  final bool temPaginaAnterior;
  final bool temProximaPagina;

  const ForumThreadData({
    required this.tituloThread,
    required this.mensagens,
    required this.temPaginaAnterior,
    required this.temProximaPagina,
  });
}

class ForumParser {
  // Parser para a lista de tópicos do Fórum do Curso (listar.jsf ou portal)
  static ForumListaData parseLista(String html) {
    final soup = BeautifulSoup(html);

    final forumEl = soup.find('form', id: 'listagem') ??
        soup.find('div', id: 'forum') ??
        soup.find('form', id: 'form') ??
        soup.find('div', id: 'conteudo') ??
        soup.find('body');

    String tituloCurso = 'FÓRUM DO CURSO';
    final tituloEl = forumEl?.find('h2') ?? forumEl?.find('caption');
    if (tituloEl != null && tituloEl.text.trim().isNotEmpty) {
      final limpo = tituloEl.text
          .replaceFirst(
            RegExp(r'Portal\s*do\s*Estudante\s*>\s*', caseSensitive: false),
            '',
          )
          .trim();
      if (limpo.isNotEmpty) {
        tituloCurso = limpo;
      }
    }

    final topicos = <ForumTopicoResumo>[];
    final linhas = forumEl?.findAll('tr').where((tr) {
          final cls = tr.attributes['class'] ?? '';
          return cls.contains('linhaPar') || cls.contains('linhaImpar');
        }).toList() ??
        [];

    for (int i = 0; i < linhas.length; i++) {
      final cells = linhas[i].findAll('td');
      if (cells.length < 4) continue;

      final linkOriginal = cells[0].find('a');
      final titulo =
          linkOriginal != null ? linkOriginal.text.trim() : 'Tópico sem título';

      // No portal vem dentro de <acronym title="NOME">MATRICULA</acronym>
      // Na tela listar.jsf vem direto em <td class="nomeUsuario">NOME</td>
      final acronymTag = cells[1].find('acronym');
      String autorBruto;
      String autorMatricula;

      if (acronymTag != null) {
        autorBruto =
            acronymTag.attributes['title']?.trim() ?? acronymTag.text.trim();
        autorMatricula = acronymTag.text.trim();
      } else {
        autorBruto = cells[1].text.trim();
        autorMatricula = '';
      }

      if (autorBruto.isEmpty) {
        autorBruto = 'Autor Desconhecido';
      }

      final respostas = cells[2].text.trim();
      final dataPostagem = cells[3].text.trim();

      topicos.add(
        ForumTopicoResumo(
          index: i,
          titulo: titulo,
          autorNome: _titleCase(autorBruto),
          autorMatricula: autorMatricula,
          respostas: respostas,
          dataPostagem: dataPostagem,
        ),
      );
    }

    return ForumListaData(
      tituloCurso: tituloCurso,
      topicos: topicos,
    );
  }

  // Parser para a Thread / Mensagens de um tópico (mostrar.jsf)
  static ForumThreadData parseThread(String html) {
    final soup = BeautifulSoup(html);

    final tagTitulo = soup.find('h2');
    String tituloThread = tagTitulo != null
        ? tagTitulo.text
            .replaceFirst(
              RegExp(r'Portal\s*do\s*Estudante\s*>\s*', caseSensitive: false),
              '',
            )
            .replaceFirst(
              RegExp(r'^Discussão\s*sobre\s*', caseSensitive: false),
              '',
            )
            .trim()
        : 'Discussão';
    if (tituloThread.isEmpty) tituloThread = 'Discussão';

    final tabelaMensagens = soup.find('table', class_: 'formulario') ??
        soup.find('form')?.find('table');

    final mensagens = <ForumMensagemItem>[];

    if (tabelaMensagens != null) {
      final tbody = tabelaMensagens.find('tbody');
      final linhas = tbody != null
          ? tbody.findAll('tr')
          : tabelaMensagens.findAll('tr');

      // Cada postagem ocupa duas linhas consecutivas no tbody:
      // linhas[i] = cabeçalho (data/hora, autor, ação de excluir)
      // linhas[i + 1] = corpo (avatar e conteúdo da mensagem)
      for (int i = 0; i + 1 < linhas.length; i += 2) {
        final headerRow = linhas[i];
        final bodyRow = linhas[i + 1];

        final headerCells = headerRow
            .findAll('td')
            .followedBy(headerRow.findAll('th'))
            .toList();
        final bodyCells = bodyRow.findAll('td');

        if (headerCells.length < 2 || bodyCells.isEmpty) continue;

        final dataHora = headerCells[0].text.trim();
        final autorBruto = headerCells[1].text;
        final textoLimpo = autorBruto
            .replaceFirst(RegExp(r'postado\s*por:', caseSensitive: false), '')
            .trim();

        final matchMatricula = RegExp(r'-\s*(\d+)$').firstMatch(textoLimpo);
        final matricula = matchMatricula?.group(1) ?? '';
        final autorSemMat =
            textoLimpo.replaceFirst(RegExp(r'\s*-\s*\d*$'), '').trim();
        final autorLimpo =
            autorSemMat.isEmpty ? 'Usuário' : _titleCase(autorSemMat);

        final imgAvatar = bodyCells[0].find('img');
        final srcBruto = imgAvatar?.attributes['src'] ?? '';
        final avatarUrl = _resolverAvatar(srcBruto);

        final conteudoEl = bodyCells.length > 1 ? bodyCells[1] : bodyCells[0];
        final conteudo = conteudoEl.text.trim();

        final podeExcluir = headerRow
            .findAll('a')
            .followedBy(bodyRow.findAll('a'))
            .any((a) => (a.attributes['id'] ?? '').contains('remMensagensTopico'));

        mensagens.add(
          ForumMensagemItem(
            rowIndex: i,
            autor: autorLimpo,
            matricula: matricula,
            dataHora: dataHora,
            avatarUrl: avatarUrl,
            conteudo: conteudo,
            podeExcluir: podeExcluir,
          ),
        );
      }
    }

    final temAnterior = soup.findAll('a').any(
          (a) => (a.attributes['id'] ?? '').contains('pagePrevious'),
        );
    final temProximo = soup.findAll('a').any(
          (a) => (a.attributes['id'] ?? '').contains('pageNext'),
        );

    return ForumThreadData(
      tituloThread: tituloThread,
      mensagens: mensagens,
      temPaginaAnterior: temAnterior,
      temProximaPagina: temProximo,
    );
  }

  static String _titleCase(String input) {
    return input.toLowerCase().split(RegExp(r'\s+')).map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1);
    }).join(' ');
  }

  static String _resolverAvatar(String src) {
    if (src.isEmpty || src.contains('no_picture')) return '';
    if (src.startsWith('http')) return src;
    if (src.startsWith('/')) return 'https://sigaa.ifpa.edu.br$src';
    return 'https://sigaa.ifpa.edu.br/sigaa/$src';
  }
  
}

class ForumNovoTopicoData {
  final String tituloPagina;

  const ForumNovoTopicoData({
    this.tituloPagina = 'Novo Tópico',
  });

  static bool isNovoTopicoHtml(String html) {
    return html.contains('form:cadTopicos') ||
        html.contains('ForumCurso/novo.jsf');
  }

  static ForumNovoTopicoData parse(String html) {
    return const ForumNovoTopicoData(tituloPagina: 'Novo Tópico');
  }
}