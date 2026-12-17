// Parser da Frequência Detalhada / Mapa de Frequência do SIGAA.
// Opera em dois modos: tela de filtro inicial (`isTelaFiltro = true`, quando a
// tabela de mapa ainda não existe no HTML) e mapa completo com matriz de aulas
// por mês/dia, presenças, faltas e margem restante.
import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;
import '../utils/sigaa_horario_formatter.dart';

class PeriodoOption {
  final String value;
  final String label;
  final bool selected;

  const PeriodoOption({
    required this.value,
    required this.label,
    this.selected = false,
  });
}

enum StatusAulaDia {
  semAula,      // '-'
  naoLancada,   // bola_vermelha.png
  presenca,     // verde_negrito
  falta,        // vermelho_negrito
}

class RegistroAulaDia {
  final String mesAno;
  final String dia;
  final StatusAulaDia status;
  final int quantidade;

  const RegistroAulaDia({
    required this.mesAno,
    required this.dia,
    required this.status,
    required this.quantidade,
  });

  String get dataCurta => '$dia/${_mesNumero(mesAno)}';

  static String _mesNumero(String mesAno) {
    final m = mesAno.split('/').first.toUpperCase();
    const mapa = {
      'JAN': '01',
      'FEV': '02',
      'MAR': '03',
      'ABR': '04',
      'MAI': '05',
      'JUN': '06',
      'JUL': '07',
      'AGO': '08',
      'SET': '09',
      'OUT': '10',
      'NOV': '11',
      'DEZ': '12',
    };
    return mapa[m] ?? m;
  }
}

class DisciplinaFrequencia {
  final String codigoTurma;
  final String periodo;
  final String codigoComponente;
  final String nomeComponente;
  final String horario;
  final List<RegistroAulaDia> registros;
  final int presencas;
  final int faltas;
  final double percentualPresenca;

  const DisciplinaFrequencia({
    required this.codigoTurma,
    required this.periodo,
    required this.codigoComponente,
    required this.nomeComponente,
    required this.horario,
    required this.registros,
    required this.presencas,
    required this.faltas,
    required this.percentualPresenca,
  });

  int get aulasLancadas => presencas + faltas;
  int get naoLancadas =>
      registros.where((r) => r.status == StatusAulaDia.naoLancada).length;

  int get margemFaltasAtual {
    if (aulasLancadas == 0) return 0;
    final maxFaltas = (aulasLancadas * 0.25).floor();
    return (maxFaltas - faltas).clamp(0, 999);
  }
}

class FrequenciaDetalhadaData {
  final String discente;
  final String curso;
  final String dataEmissao;
  final bool isTelaFiltro;
  final List<PeriodoOption> periodos;
  final String periodoSelecionadoValue;
  final bool mesEspecifico;
  final List<String> meses;
  final List<DisciplinaFrequencia> disciplinas;
  final int totalGeralPresencas;
  final int totalGeralFaltas;

  const FrequenciaDetalhadaData({
    required this.discente,
    required this.curso,
    required this.dataEmissao,
    required this.isTelaFiltro,
    required this.periodos,
    required this.periodoSelecionadoValue,
    required this.mesEspecifico,
    required this.meses,
    required this.disciplinas,
    required this.totalGeralPresencas,
    required this.totalGeralFaltas,
  });

  double get percentualGeral {
    final total = totalGeralPresencas + totalGeralFaltas;
    if (total == 0) return 100.0;
    return (totalGeralPresencas / total) * 100.0;
  }

  static FrequenciaDetalhadaData parse(String html) {
    final doc = html_parser.parse(html);

    String discente = '';
    String curso = '';
    String dataEmissao = '';

    for (final tr in doc.querySelectorAll('table.formulario tr')) {
      final text = _clean(tr.text);
      if (text.startsWith('Nome:')) {
        discente = text.replaceFirst('Nome:', '').trim();
      } else if (text.startsWith('Matrícula:') && discente.isNotEmpty) {
        final mat = text.replaceFirst('Matrícula:', '').trim();
        if (!discente.contains(mat)) discente = '$mat - $discente';
      } else if (text.startsWith('Discente:')) {
        discente = text.replaceFirst('Discente:', '').trim();
      } else if (text.startsWith('Curso:')) {
        curso = text.replaceFirst('Curso:', '').trim();
      } else if (text.startsWith('Data da Emissão')) {
        dataEmissao = text
            .replaceFirst(RegExp(r'^Data da Emissão\s*:?\s*'), '')
            .trim();
      }
    }

    final periodos = <PeriodoOption>[];
    String periodoSelecionadoValue = '0';
    final selectCal = doc.querySelector('select[id*="selectCalendario"]');
    if (selectCal != null) {
      for (final opt in selectCal.querySelectorAll('option')) {
        final val = opt.attributes['value'] ?? '0';
        final label = _clean(opt.text);
        final selected = opt.attributes.containsKey('selected');
        if (val != '0') {
          periodos.add(
            PeriodoOption(value: val, label: label, selected: selected),
          );
          if (selected) periodoSelecionadoValue = val;
        }
      }
    }

    final radioMes = doc.querySelector('input[id="form:filtro:1"]');
    final bool mesEspecifico =
        radioMes != null && radioMes.attributes.containsKey('checked');

    Element? tabelaMapa;
    for (final table in doc.querySelectorAll('table.formulario')) {
      final caption = _clean(table.querySelector('caption')?.text ?? '');
      if (caption.toLowerCase().contains('mapa de frequência')) {
        tabelaMapa = table;
        break;
      }
    }

    if (tabelaMapa == null) {
      return FrequenciaDetalhadaData(
        discente: discente,
        curso: curso,
        dataEmissao: dataEmissao,
        isTelaFiltro: true,
        periodos: periodos,
        periodoSelecionadoValue: periodoSelecionadoValue,
        mesEspecifico: mesEspecifico,
        meses: const [],
        disciplinas: const [],
        totalGeralPresencas: 0,
        totalGeralFaltas: 0,
      );
    }

    final theadRows = tabelaMapa.querySelectorAll('thead tr');
    final datasColunas = <({String mesAno, String dia})>[];
    final mesesUnicos = <String>[];

    // O cabeçalho do mapa possui duas linhas:
    // - theadRows[0]: meses com `colspan` indicando quantos dias pertencem a cada mês;
    // - theadRows[1]: números dos dias alinhados coluna a coluna.
    // Expandimos os meses via `colspan` para mapear cada coluna de dia ao seu mês/ano.
    if (theadRows.length >= 2) {
      final rowMeses = theadRows[0].querySelectorAll('td, th');
      final rowDias = theadRows[1].querySelectorAll('td, th');

      final mesesExpandidos = <String>[];
      for (final cell in rowMeses) {
        if (cell.attributes.containsKey('rowspan')) continue;
        final mesLabel = _clean(cell.text);
        final colspan =
            int.tryParse(cell.attributes['colspan'] ?? '1') ?? 1;
        if (mesLabel.isNotEmpty && !mesesUnicos.contains(mesLabel)) {
          mesesUnicos.add(mesLabel);
        }
        for (int i = 0; i < colspan; i++) {
          mesesExpandidos.add(mesLabel);
        }
      }

      for (int i = 0; i < rowDias.length; i++) {
        final dia = _clean(rowDias[i].text);
        final mes = i < mesesExpandidos.length ? mesesExpandidos[i] : '';
        datasColunas.add((mesAno: mes, dia: dia));
      }
    }

    final disciplinas = <DisciplinaFrequencia>[];
    int totalGeralPresencas = 0;
    int totalGeralFaltas = 0;

    for (final tr in tabelaMapa.querySelectorAll('tbody tr')) {
      final tds = tr.querySelectorAll('td');
      if (tds.isEmpty) continue;

      // Ignora linhas de rodapé/resumo diário que compartilham o mesmo tbody das disciplinas
      final primeiraCol = _clean(tds[0].text);
      final primeiraColSemEspaco = primeiraCol.replaceAll(' ', '');
      if (primeiraColSemEspaco == 'TotaldeAulasdoDia' ||
          primeiraColSemEspaco == 'TotaldeFaltasdoDia' ||
          primeiraColSemEspaco == 'PorcentagemdeFrequênciaDiária') {
        continue;
      }

      if (primeiraCol == 'Total') {
        if (tds.length >= 3) {
          totalGeralPresencas =
              int.tryParse(_clean(tds[tds.length - 2].text)) ?? 0;
          totalGeralFaltas =
              int.tryParse(_clean(tds[tds.length - 1].text)) ?? 0;
        }
        continue;
      }

      if (tds.length < 8) continue;

      final codigoTurma = _clean(tds[0].text);
      final periodo = _clean(tds[1].text);
      final compRaw = _clean(tds[2].text);
      final horarioRaw = _clean(tds[3].text);
      final horario = horarioRaw.isEmpty
          ? ''
          : SigaaHorarioFormatter.formatarParaTodas(horarioRaw)
              .replaceAll('\n', ' • ');

      String codigoComp = '';
      String nomeComp = compRaw;
      final dashIdx = compRaw.indexOf('-');
      if (dashIdx > 0) {
        codigoComp = compRaw.substring(0, dashIdx).trim();
        nomeComp = compRaw.substring(dashIdx + 1).trim();
      }

      final presencas = int.tryParse(_clean(tds[tds.length - 3].text)) ?? 0;
      final faltas = int.tryParse(_clean(tds[tds.length - 2].text)) ?? 0;
      final percRaw =
          _clean(tds[tds.length - 1].text).replaceAll(',', '.');
      final percentual = double.tryParse(percRaw) ?? 100.0;

      // Colunas fixas: [0..3] = Turma, Período, Componente, Horário;
      // [4..tds.length-4] = dias letivos; últimas 3 colunas = Presenças, Faltas, % Frequência.
      final registros = <RegistroAulaDia>[];
      final fimDias = tds.length - 3;

      for (int c = 4; c < fimDias; c++) {
        final td = tds[c];
        final diaIdx = c - 4;
        final meta = diaIdx < datasColunas.length
            ? datasColunas[diaIdx]
            : (mesAno: '', dia: '${diaIdx + 1}');

        final hasBolaVermelha =
            td.querySelector('img[src*="bola_vermelha"]') != null;
        final span = td.querySelector('span');
        final classes =
            '${td.attributes['class'] ?? ''} ${span?.attributes['class'] ?? ''}';
        final txt = _clean(td.text);
        final qtd = int.tryParse(txt) ?? 0;

        StatusAulaDia status;
        if (hasBolaVermelha) {
          status = StatusAulaDia.naoLancada;
        } else if (classes.contains('vermelho_negrito')) {
          status = StatusAulaDia.falta;
        } else if (classes.contains('verde_negrito')) {
          status = StatusAulaDia.presenca;
        } else {
          status = StatusAulaDia.semAula;
        }

        registros.add(
          RegistroAulaDia(
            mesAno: meta.mesAno,
            dia: meta.dia,
            status: status,
            quantidade: qtd,
          ),
        );
      }

      disciplinas.add(
        DisciplinaFrequencia(
          codigoTurma: codigoTurma,
          periodo: periodo,
          codigoComponente: codigoComp,
          nomeComponente: nomeComp,
          horario: horario,
          registros: registros,
          presencas: presencas,
          faltas: faltas,
          percentualPresenca: percentual,
        ),
      );
    }

    if (totalGeralPresencas == 0 && disciplinas.isNotEmpty) {
      totalGeralPresencas =
          disciplinas.fold(0, (acc, d) => acc + d.presencas);
      totalGeralFaltas = disciplinas.fold(0, (acc, d) => acc + d.faltas);
    }

    return FrequenciaDetalhadaData(
      discente: discente,
      curso: curso,
      dataEmissao: dataEmissao,
      isTelaFiltro: false,
      periodos: periodos,
      periodoSelecionadoValue: periodoSelecionadoValue,
      mesEspecifico: mesEspecifico,
      meses: mesesUnicos,
      disciplinas: disciplinas,
      totalGeralPresencas: totalGeralPresencas,
      totalGeralFaltas: totalGeralFaltas,
    );
  }

  static String _clean(String s) {
    return s.replaceAll('\u00A0', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  }
}