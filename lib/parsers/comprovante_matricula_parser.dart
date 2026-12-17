// Parser do Comprovante de Matrícula do SIGAA.
// Extrai os dados cadastrais do discente e a lista de turmas matriculadas,
// suportando tanto o layout atual (`#matriculas` com `<span>`) quanto tabelas legadas.
import 'package:beautiful_soup_dart/beautiful_soup.dart';

class TurmaMatriculada {
  final String codigo;
  final String componente;
  final String docente;
  final String turma;
  final String tipo;
  final String periodoModulo;
  final String local;
  final String status;
  final String horario;

  const TurmaMatriculada({
    required this.codigo,
    required this.componente,
    required this.docente,
    required this.turma,
    required this.tipo,
    required this.periodoModulo,
    required this.local,
    required this.status,
    required this.horario,
  });
}

class ComprovanteMatriculaData {
  final String nome;
  final String matricula;
  final String curso;
  final String periodo;
  final String vinculo;
  final String campus;
  final String nivel;
  final String dataInicio;
  final String dataFim;
  final String formaIngresso;
  final List<TurmaMatriculada> turmas;

  const ComprovanteMatriculaData({
    required this.nome,
    required this.matricula,
    required this.curso,
    required this.periodo,
    required this.vinculo,
    required this.campus,
    required this.nivel,
    required this.dataInicio,
    required this.dataFim,
    required this.formaIngresso,
    required this.turmas,
  });
}

class ComprovanteMatriculaParser {
  static String _limparEspacos(String? texto) {
    if (texto == null) return '';
    return texto
        .replaceAll('\u00a0', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static ComprovanteMatriculaData parse(String html) {
    final soup = BeautifulSoup(html);

    // 1. Captura dos dados do estudante (mantida exatamente como no original)
    // Percorre <td> e <th> sequencialmente procurando pares "Rótulo:" -> célula seguinte
    final todasCelulas =
        soup.findAll('td').followedBy(soup.findAll('th')).toList();

    String obterDadoPorTexto(String termo) {
      for (int i = 0; i < todasCelulas.length; i++) {
        final txt = todasCelulas[i].text.trim();
        if (txt.contains(termo)) {
          if (i + 1 < todasCelulas.length) {
            final val = todasCelulas[i + 1].text.trim();
            if (val.isNotEmpty) return val;
          }
        }
      }
      return '---';
    }

    String nome = obterDadoPorTexto('Nome:');
    String matricula = obterDadoPorTexto('Matrícula:');
    String curso = obterDadoPorTexto('Curso:');
    final periodo = obterDadoPorTexto('Período Letivo:');
    final vinculo = obterDadoPorTexto('Vínculo:');
    final campus = obterDadoPorTexto('Campus:');
    final nivel = obterDadoPorTexto('Nível:');
    final dataInicio = obterDadoPorTexto('Data de Início:');
    final dataFim = obterDadoPorTexto('Data de Fim:');
    final formaIngresso = obterDadoPorTexto('Forma de Ingresso:');

    // Fallback para layout legado do SIGAA (tags <strong>)
    if (matricula == '---') {
      final strongs = soup.findAll('strong');
      if (strongs.length >= 9) {
        matricula = strongs[4].text.trim();
        nome = strongs[6].text.trim();
        curso = strongs[8].text.trim();
      }
    }

    if (nome == '---' || nome.isEmpty) {
      nome = 'Estudante';
    }

    // 2. Captura das disciplinas matriculadas
    final tabelas = soup.findAll('table');
    Bs4Element? tabelaMatriculas = soup.find('table', id: 'matriculas') ??
        soup.find('table', class_: 'listagem');

    if (tabelaMatriculas == null && tabelas.length > 1) {
      tabelaMatriculas = tabelas[1];
    }

    final turmas = <TurmaMatriculada>[];

    if (tabelaMatriculas != null) {
      final linhas = tabelaMatriculas.findAll('tr').where((tr) {
        final cls = tr.attributes['class'] ?? '';
        return cls.contains('linhaPar') ||
            cls.contains('linhaImpar') ||
            tr.findAll('td').length >= 3;
      }).toList();

      for (final tr in linhas) {
        final tds = tr.findAll('td');
        if (tds.length < 3) continue;

        final codigo = _limparEspacos(
          tr.find('td', class_: 'codigo')?.text ?? tds[0].text,
        );

        // No SIGAA, componente, docente, tipoComponente e local são <span class="...">
        final spanComponente = tr.find('span', class_: 'componente');
        final componente = _limparEspacos(
          spanComponente?.text ??
              tr.find('td', class_: 'componente')?.text ??
              tds[1].text,
        );

        if (componente.isEmpty) continue;

        final docente = _limparEspacos(
          tr.find('span', class_: 'docente')?.text ??
              tr.find('td', class_: 'docente')?.text ??
              (spanComponente == null && tds.length > 2 ? tds[2].text : ''),
        );

        // Ex: "Tipo: MODULO (23/01 a 30/12)"
        final tipoRaw = _limparEspacos(
          tr.find('span', class_: 'tipoComponente')?.text ??
              tr.find('td', class_: 'tipo')?.text ??
              '',
        ).replaceFirst(RegExp(r'^Tipo:\s*', caseSensitive: false), '').trim();

        String periodoModulo = '';
        String tipoLimpo = tipoRaw;
        final matchPeriodo = RegExp(r'\([^)]+\)').firstMatch(tipoRaw);
        if (matchPeriodo != null) {
          periodoModulo = matchPeriodo.group(0)!;
          tipoLimpo = _limparEspacos(tipoRaw.replaceFirst(periodoModulo, ''));
        }

        // Ex: "Local: Belém/PA"
        final local = _limparEspacos(
          tr.find('span', class_: 'local')?.text ??
              tr.find('td', class_: 'local')?.text ??
              '',
        ).replaceFirst(RegExp(r'^Local:\s*', caseSensitive: false), '').trim();

        // O SIGAA alterna entre layout rico (com <span class="componente"> e 5 colunas
        // fixas em #matriculas) e layout tabular simples (docente na 3ª coluna).
        // Quando spanComponente != null, os índices das colunas mudam de significado.
        final turmaCodigo = _limparEspacos(
          tr.find('td', class_: 'turma')?.text ??
              (spanComponente != null && tds.length > 2 ? tds[2].text : ''),
        );

        final status = _limparEspacos(
          tr.find('td', class_: 'status')?.text ??
              (spanComponente != null && tds.length > 3 ? tds[3].text : 'MATRICULADO'),
        );

        final horario = _limparEspacos(
          tr.find('td', class_: 'horario')?.text ??
              (spanComponente != null && tds.length > 4
                  ? tds[4].text
                  : (tds.length > 5 ? tds[5].text : '')),
        );

        turmas.add(
          TurmaMatriculada(
            codigo: codigo,
            componente: componente,
            docente: docente,
            turma: turmaCodigo,
            tipo: tipoLimpo.isEmpty ? '---' : tipoLimpo,
            periodoModulo: periodoModulo,
            local: local.isEmpty ? 'Não especificado' : local,
            status: status.isEmpty ? 'MATRICULADO' : status,
            horario: horario.isEmpty ? 'Não informado' : horario,
          ),
        );
      }
    }

    return ComprovanteMatriculaData(
      nome: nome,
      matricula: matricula,
      curso: curso,
      periodo: periodo,
      vinculo: vinculo,
      campus: campus,
      nivel: nivel,
      dataInicio: dataInicio,
      dataFim: dataFim,
      formaIngresso: formaIngresso,
      turmas: turmas,
    );
  }
}