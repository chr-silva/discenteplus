// Parser do Boletim de Notas (`#relatorio` / `.tabelaRelatorio`).
// Extrai identificação do estudante, agrupa as disciplinas por período letivo
// e calcula a soma parcial e quantidade de avaliações ainda pendentes.
import 'package:beautiful_soup_dart/beautiful_soup.dart';

class DisciplinaNota {
  final String codigo;
  final String disciplina;
  final String aval1;
  final String aval2;
  final String aval3;
  final String aval4;
  final String recuperacao;
  final String resultado;
  final String faltas;
  final String situacao;
  final double somaAtual;
  final int avaliacoesPendentes;

  const DisciplinaNota({
    required this.codigo,
    required this.disciplina,
    required this.aval1,
    required this.aval2,
    required this.aval3,
    required this.aval4,
    required this.recuperacao,
    required this.resultado,
    required this.faltas,
    required this.situacao,
    required this.somaAtual,
    required this.avaliacoesPendentes,
  });
}

class PeriodoNotas {
  final String periodoLetivo;
  final List<DisciplinaNota> disciplinas;

  const PeriodoNotas({
    required this.periodoLetivo,
    required this.disciplinas,
  });
}

class BoletimNotasData {
  final String nomeAluno;
  final String matriculaAluno;
  final String cursoAluno;
  final List<PeriodoNotas> periodos;

  const BoletimNotasData({
    required this.nomeAluno,
    required this.matriculaAluno,
    required this.cursoAluno,
    required this.periodos,
  });
}

class NotasParser {
  static BoletimNotasData parse(String html) {
    final soup = BeautifulSoup(html);

    // 1. Captura dos dados do aluno (#identificacao ou tabela de cabeçalho)
    String nomeAluno = 'Discente';
    String matriculaAluno = '---';
    String cursoAluno = '---';

    final tabelaIdent = soup.find('table', id: 'identificacao') ??
        soup.find('div', id: 'relatorio')?.find('table');

    if (tabelaIdent != null) {
      final textoIdent = tabelaIdent.text;

      final matchAluno =
          RegExp(r'Aluno\(a\):\s*([^-]+)-\s*(\d+)', caseSensitive: false)
              .firstMatch(textoIdent);
      if (matchAluno != null) {
        nomeAluno = (matchAluno.group(1) ?? '').trim();
        matriculaAluno = (matchAluno.group(2) ?? '').trim();
      }

      final matchCurso =
          RegExp(r'Curso:\s*([^\n\r]+)', caseSensitive: false)
              .firstMatch(textoIdent);
      if (matchCurso != null) {
        cursoAluno = (matchCurso.group(1) ?? '').trim();
      }
    }

    // 2. Raspagem dinâmica das tabelas de notas (por ano/semestre)
    final relatorioEl = soup.find('div', id: 'relatorio') ?? soup.find('body');
    final tabelas = relatorioEl?.findAll('table', class_: 'tabelaRelatorio') ??
        relatorioEl?.findAll('table') ??
        [];

    final periodos = <PeriodoNotas>[];

    for (final tabela in tabelas) {
      final captionEl = tabela.find('caption');
      final periodoLetivo = captionEl != null && captionEl.text.trim().isNotEmpty
          ? captionEl.text.trim()
          : 'Período Geral';

      final disciplinas = <DisciplinaNota>[];

      for (final tr in tabela.findAll('tr')) {
        final cells = tr.findAll('td');
        if (cells.length < 8) continue;

        final codigo = cells[0].text.trim();
        final disciplina = cells[1].text.trim();
        if (disciplina.isEmpty) continue;

        final strAval1 = cells[2].text.trim().isEmpty ? '-' : cells[2].text.trim();
        final strAval2 = cells[3].text.trim().isEmpty ? '-' : cells[3].text.trim();
        final strAval3 = cells[4].text.trim().isEmpty ? '-' : cells[4].text.trim();
        final strAval4 = cells[5].text.trim().isEmpty ? '-' : cells[5].text.trim();
        final recuperacao = cells[6].text.trim();
        final resultado = cells[7].text.trim().isEmpty ? '-' : cells[7].text.trim();
        final faltas = cells.length > 8 && cells[8].text.trim().isNotEmpty
            ? cells[8].text.trim()
            : '0';
        final situacao = cells.length > 9 && cells[9].text.trim().isNotEmpty
            ? cells[9].text.trim()
            : 'MATRICULADO';

        final n1 = _parseNota(strAval1);
        final n2 = _parseNota(strAval2);
        final n3 = _parseNota(strAval3);
        final n4 = _parseNota(strAval4);

        int pendentes = 0;
        if (_isPendente(strAval1)) pendentes++;
        if (_isPendente(strAval2)) pendentes++;
        if (_isPendente(strAval3)) pendentes++;
        if (_isPendente(strAval4)) pendentes++;

        disciplinas.add(
          DisciplinaNota(
            codigo: codigo,
            disciplina: disciplina,
            aval1: strAval1,
            aval2: strAval2,
            aval3: strAval3,
            aval4: strAval4,
            recuperacao: recuperacao,
            resultado: resultado,
            faltas: faltas,
            situacao: situacao,
            somaAtual: n1 + n2 + n3 + n4,
            avaliacoesPendentes: pendentes,
          ),
        );
      }

      if (disciplinas.isNotEmpty) {
        periodos.add(
          PeriodoNotas(
            periodoLetivo: periodoLetivo,
            disciplinas: disciplinas,
          ),
        );
      }
    }

    return BoletimNotasData(
      nomeAluno: nomeAluno,
      matriculaAluno: matriculaAluno,
      cursoAluno: cursoAluno,
      periodos: periodos,
    );
  }

  static bool _isPendente(String val) {
    return val.isEmpty || val == '-' || val == '--';
  }

  static double _parseNota(String val) {
    if (_isPendente(val)) return 0.0;
    return double.tryParse(val.replaceAll(',', '.')) ?? 0.0;
  }
}