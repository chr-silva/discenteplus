// Parser do Portal do Discente (`discente.jsf`).
// Extrai perfil resumido do aluno, últimas atualizações das turmas,
// grade de disciplinas (filtrando aulas de hoje) e tópicos do fórum do curso.
import 'package:beautiful_soup_dart/beautiful_soup.dart';
import '../utils/sigaa_horario_formatter.dart';

class AtualizacaoPortal {
  final String data;
  final String disciplina;
  final String descricao;
  final String linkId;
  final String onclickJs;

  const AtualizacaoPortal({
    required this.data,
    required this.disciplina,
    required this.descricao,
    required this.linkId,
    required this.onclickJs,
  });
}

class DisciplinaPortal {
  final int id;
  final String nome;
  final String linkId;
  final String onclickJs;
  final String local;
  final String horarioStr;
  final String horarioHoje;
  final String horarioTodas;
  final bool eHoje;
  final int ordemHorario;

  const DisciplinaPortal({
    required this.id,
    required this.nome,
    required this.linkId,
    required this.onclickJs,
    required this.local,
    required this.horarioStr,
    required this.horarioHoje,
    required this.horarioTodas,
    required this.eHoje,
    required this.ordemHorario,
  });
}

class TopicoForumPortal {
  final String titulo;
  final String linkId;
  final String onclickJs;
  final String autorNome;
  final String autorMatricula;
  final String respostas;
  final String dataPostagem;

  const TopicoForumPortal({
    required this.titulo,
    required this.linkId,
    required this.onclickJs,
    required this.autorNome,
    required this.autorMatricula,
    required this.respostas,
    required this.dataPostagem,
  });
}

class DiscentePortalData {
  final String nomeAluno;
  final String urlFoto;
  final String urlPerfil;
  final List<AtualizacaoPortal> atualizacoes;
  final List<DisciplinaPortal> disciplinas;
  final List<DisciplinaPortal> disciplinasHoje;
  final String tituloCurso;
  final List<TopicoForumPortal> topicosForum;

  const DiscentePortalData({
    required this.nomeAluno,
    required this.urlFoto,
    required this.urlPerfil,
    required this.atualizacoes,
    required this.disciplinas,
    required this.disciplinasHoje,
    required this.tituloCurso,
    required this.topicosForum,
  });
}

class DiscenteParser {
  static DiscentePortalData parse(String html) {
    final soup = BeautifulSoup(html);

    // Raspagem do Perfil (#perfil-docente) <- que na verdade é discente
    String nomeAluno = 'aluno!';
    String urlFoto = '';
    final perfilEl = soup.find('div', id: 'perfil-docente');

    if (perfilEl != null) {
      final nomeEl = perfilEl.find('*', class_: 'nome') ??
          perfilEl.find('p', class_: 'info-docente');
      final nomeRaw = _limparEspacos(nomeEl?.text ?? '');
      if (nomeRaw.isNotEmpty) {
        final partes = nomeRaw
            .toLowerCase()
            .split(' ')
            .where((p) => p.isNotEmpty)
            .map((p) => p[0].toUpperCase() + p.substring(1))
            .toList();
        if (partes.isNotEmpty) {
          nomeAluno = partes.length > 1
              ? '${partes[0]} ${partes[1]}'
              : partes[0];
        }
      }

      final imgSrc = perfilEl.find('', selector: '.foto img')?.attributes['src'] ??
          perfilEl.find('img')?.attributes['src'] ??
          '';
      if (imgSrc.isNotEmpty &&
          !imgSrc.contains('no_picture') &&
          !imgSrc.contains('sem_foto')) {
        urlFoto = _resolverUrl(imgSrc);
      }
    }

    // Raspagem das Últimas Atualizações (#atualizacoes-turma)
    final atualizacoes = <AtualizacaoPortal>[];
    final atualizacoesEl = soup.find('div', id: 'atualizacoes-turma');
    if (atualizacoesEl != null) {
      for (final tabela in atualizacoesEl.findAll('table')) {
        final linhas = tabela.findAll('tr');
        if (linhas.length >= 2) {
          final topoTexto = _limparEspacos(linhas[0].text);
          final linkEl = linhas[0].find('a');
          final descricao = _limparEspacos(linhas[1].text);
          if (topoTexto.isNotEmpty && descricao.isNotEmpty) {
            final partes = topoTexto.split('-');
            atualizacoes.add(
              AtualizacaoPortal(
                data: partes.isNotEmpty ? partes[0].trim() : '',
                disciplina: linkEl != null
                    ? _limparEspacos(linkEl.text)
                    : (partes.length > 1 ? partes[1].trim() : ''),
                descricao: descricao,
                linkId: linkEl?.attributes['id'] ?? '',
                onclickJs: linkEl?.attributes['onclick'] ?? '',
              ),
            );
          }
        }
      }
    }

    // 3. Raspagem das Disciplinas (#turmas-portal)
    // Converte o padrão Dart (1=Seg..7=Dom) para o código de dia do SIGAA (1=Dom..7=Sáb)
    final diaSemanaDart = DateTime.now().weekday; // 1=Seg .. 7=Dom
    final diaSigaaHoje = diaSemanaDart == 7 ? 1 : diaSemanaDart + 1;

    final disciplinas = <DisciplinaPortal>[];
    var formsList = soup.findAll(
      '',
      selector: "td.descricao form[id^='form_acessarTurmaVirtual']",
    );
    if (formsList.isEmpty) {
      formsList = soup.findAll(
        '',
        selector: "form[id^='form_acessarTurmaVirtual']",
      );
    }
    if (formsList.isEmpty) {
      formsList = soup.find('div', id: 'turmas-portal')?.findAll('form') ?? [];
    }

    for (int i = 0; i < formsList.length; i++) {
      final form = formsList[i];
      final link = form.find('a');
      if (link == null) continue;

      final nome = _limparEspacos(link.text);
      if (nome.isEmpty) continue;

      final linkId = link.attributes['id'] ?? '';
      final onclickJs = link.attributes['onclick'] ?? '';

      // Sobe na árvore DOM até a linha <tr> da disciplina para ler as colunas irmãs
      // `td.info`, que contêm respectivamente o local e o código de horário SIGAA.
      Bs4Element? tr = form.parent;
      while (tr != null && tr.name != 'tr') {
        tr = tr.parent;
      }

      final tdsInfo = tr?.findAll('td', class_: 'info') ?? [];
      final localRaw = tdsInfo.isNotEmpty ? _limparEspacos(tdsInfo[0].text) : '';
      final local = localRaw.isNotEmpty ? localRaw : 'Local não informado';
      final horario = tdsInfo.length > 1
          ? _limparEspacos(tdsInfo[1].text).replaceAll('*', '').trim()
          : '';

      final eHoje = horario.isNotEmpty &&
          SigaaHorarioFormatter.ocorreNoDia(horario, diaSigaaHoje);
      final ordemHorario = horario.isNotEmpty
          ? SigaaHorarioFormatter.ordemParaDia(horario, diaSigaaHoje)
          : 999;

      disciplinas.add(
        DisciplinaPortal(
          id: i,
          nome: nome,
          linkId: linkId,
          onclickJs: onclickJs,
          local: local,
          horarioStr: horario.isNotEmpty ? horario : 'Horário flexível',
          horarioHoje: SigaaHorarioFormatter.formatarParaHoje(
            horario,
            diaSigaa: diaSigaaHoje,
          ),
          horarioTodas: SigaaHorarioFormatter.formatarParaTodas(horario),
          eHoje: eHoje,
          ordemHorario: ordemHorario,
        ),
      );
    }

    final disciplinasHoje = disciplinas.where((d) => d.eHoje).toList()
      ..sort((a, b) => a.ordemHorario.compareTo(b.ordemHorario));

    // Raspagem do Fórum do Curso (#forum-portal)
    String tituloCurso = 'FÓRUM DO CURSO';
    final topicosForum = <TopicoForumPortal>[];
    final forumEl = soup.find('div', id: 'forum-portal');

    if (forumEl != null) {
      final tituloEl = forumEl.find('h4') ?? forumEl.find('caption');
      final tituloTexto = _limparEspacos(tituloEl?.text ?? '');
      if (tituloTexto.isNotEmpty) {
        tituloCurso = tituloTexto;
      }

      final linhasTopicos = forumEl.findAll('tr').where((tr) {
        final cls = tr.attributes['class'] ?? '';
        return cls.contains('linhaPar') || cls.contains('linhaImpar');
      }).toList();
      for (final tr in linhasTopicos) {
        final cells = tr.findAll('td');
        if (cells.length < 4) continue;

        final linkOriginal = cells[0].find('a');
        final tituloBruto = _limparEspacos(linkOriginal?.text ?? '');
        final titulo = tituloBruto.isNotEmpty ? tituloBruto : 'Tópico sem título';
        final linkId = linkOriginal?.attributes['id'] ?? '';
        final onclickJs = linkOriginal?.attributes['onclick'] ?? '';

        // No portal, o SIGAA exibe apenas a matrícula dentro de <acronym> e guarda o nome completo no atributo `title`
        final acronymTag = cells[1].find('acronym');
        final autorRaw = _limparEspacos(acronymTag?.attributes['title'] ?? '');
        final autorMatricula = _limparEspacos(acronymTag?.text ?? '');
        final respostas = _limparEspacos(cells[2].text);
        final dataPostagem = _limparEspacos(cells[3].text);

        final autorNome = autorRaw.isEmpty
            ? 'Autor Desconhecido'
            : autorRaw
                .toLowerCase()
                .split(' ')
                .where((p) => p.isNotEmpty)
                .map((p) => p[0].toUpperCase() + p.substring(1))
                .join(' ');

        topicosForum.add(
          TopicoForumPortal(
            titulo: titulo,
            linkId: linkId,
            onclickJs: onclickJs,
            autorNome: autorNome,
            autorMatricula: autorMatricula,
            respostas: respostas,
            dataPostagem: dataPostagem,
          ),
        );
      }
    }

    return DiscentePortalData(
      nomeAluno: nomeAluno,
      urlFoto: urlFoto,
      urlPerfil: 'https://sigaa.ifpa.edu.br/sigaa/portais/discente/perfil.jsf',
      atualizacoes: atualizacoes,
      disciplinas: disciplinas,
      disciplinasHoje: disciplinasHoje,
      tituloCurso: tituloCurso,
      topicosForum: topicosForum,
    );
  }

  static String _limparEspacos(String input) {
    return input.replaceAll('\u00a0', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static String _resolverUrl(String src) {
    if (src.startsWith('http')) return src;
    if (src.startsWith('/')) return 'https://sigaa.ifpa.edu.br$src';
    return 'https://sigaa.ifpa.edu.br/sigaa/$src';
  }
}