/// Converte códigos de horário do SIGAA (ex: `6M456`, `3T34`) em intervalos
/// legíveis de início e fim, com opção de exibir ou omitir os dias da semana.
class SigaaHorarioFormatter {
  static const Map<String, String> _diasSemana = {
    '1': 'Dom',
    '2': 'Seg',
    '3': 'Ter',
    '4': 'Qua',
    '5': 'Qui',
    '6': 'Sex',
    '7': 'Sáb',
  };
  /// Mapeia os horários de acordo com cada char `M`, `T` e `N`: `1` a `6`
  static const Map<String, Map<String, (String, String)>> _tabelaHorarios = {
    'M': {
      '1': ('07:00', '07:50'),
      '2': ('07:50', '08:40'),
      '3': ('08:40', '09:30'),
      '4': ('09:50', '10:40'),
      '5': ('10:40', '11:30'),
      '6': ('11:30', '12:20'),
    },
    'T': {
      '1': ('13:00', '13:50'),
      '2': ('13:50', '14:40'),
      '3': ('14:40', '15:30'),
      '4': ('15:50', '16:40'),
      '5': ('16:40', '17:30'),
      '6': ('17:30', '18:20'),
    },
    'N': {
      '1': ('19:00', '19:50'),
      '2': ('19:50', '20:40'),
      '3': ('20:40', '21:30'),
      '4': ('21:30', '22:20'),
      '5': ('22:20', '23:10'),
    },
  };

  // MUITO REGEX A PARTIR DAQUI

  /// Casa blocos no formato SIGAA: `<dígitos dos dias 1..7><turno M|T|N><slots 1..6>`  Exemplo: "24M12 6T34" -> bloco 1 (Seg/Qua manhã slots 1-2) e bloco 2 (Sex tarde slots 3-4).
  static final RegExp _regexBloco = RegExp(
    r'([1-7]+)\s*([MTN])\s*(\d+)',
    caseSensitive: false,
  );

  static List<_BlocoHorario> _extrairBlocos(String rawHorario) {
    // Remove anotações entre parênteses (ex: datas de módulo) e asteriscos antes do match
    final limpo = rawHorario
        .replaceAll(RegExp(r'\([^)]*\)'), ' ')
        .replaceAll('*', '')
        .trim();
    if (limpo.isEmpty) return const [];

    final blocos = <_BlocoHorario>[];
    for (final match in _regexBloco.allMatches(limpo)) {
      final diasCodigo = match.group(1) ?? '';
      final turno = (match.group(2) ?? '').toUpperCase();
      final slotsCodigo = match.group(3) ?? '';

      final mapaTurno = _tabelaHorarios[turno];
      if (mapaTurno == null || slotsCodigo.isEmpty) continue;

      String? inicio;
      String? fim;
      int? primeiroSlotNum;

      for (int i = 0; i < slotsCodigo.length; i++) {
        final slotChar = slotsCodigo[i];
        final par = mapaTurno[slotChar];
        if (par != null) {
          inicio ??= par.$1;
          fim = par.$2;
          primeiroSlotNum ??= int.tryParse(slotChar);
        }
      }

      if (inicio == null || fim == null) continue;

      final diasNomes = <String>[];
      for (int i = 0; i < diasCodigo.length; i++) {
        final nomeDia = _diasSemana[diasCodigo[i]];
        if (nomeDia != null && !diasNomes.contains(nomeDia)) {
          diasNomes.add(nomeDia);
        }
      }

      final baseTurno = turno == 'M' ? 0 : (turno == 'T' ? 100 : 200);
      final ordem = baseTurno + (primeiroSlotNum ?? 99);

      blocos.add(
        _BlocoHorario(
          diasCodigo: diasCodigo,
          diasLabel: diasNomes.join(', '),
          intervalo: '$inicio - $fim',
          ordem: ordem,
        ),
      );
    }
    return blocos;
  }

  /// Verifica se o código de horário ocorre no [diaSigaa] (1=Dom, 2=Seg .. 7=Sáb).
  static bool ocorreNoDia(String rawHorario, int diaSigaa) {
    final diaStr = diaSigaa.toString();
    return _extrairBlocos(rawHorario).any((b) => b.diasCodigo.contains(diaStr));
  }

  /// Retorna a ordem numérica do primeiro horário do [diaSigaa] para ordenação.
  static int ordemParaDia(String rawHorario, int diaSigaa) {
    final diaStr = diaSigaa.toString();
    final blocosDia = _extrairBlocos(rawHorario)
        .where((b) => b.diasCodigo.contains(diaStr))
        .toList();
    if (blocosDia.isEmpty) return 999;
    blocosDia.sort((a, b) => a.ordem.compareTo(b.ordem));
    return blocosDia.first.ordem;
  }

  /// Formata apenas com início e fim para a aba HOJE (sem repetir o dia da semana).
  static String formatarParaHoje(String rawHorario, {required int diaSigaa}) {
    final diaStr = diaSigaa.toString();
    final blocos = _extrairBlocos(rawHorario);
    if (blocos.isEmpty) {
      return rawHorario.trim().isNotEmpty
          ? rawHorario.trim()
          : 'Horário flexível';
    }

    final blocosHoje =
        blocos.where((b) => b.diasCodigo.contains(diaStr)).toList()
          ..sort((a, b) => a.ordem.compareTo(b.ordem));

    final selecionados = blocosHoje.isNotEmpty ? blocosHoje : blocos;
    final intervalos = <String>[];
    for (final b in selecionados) {
      if (!intervalos.contains(b.intervalo)) {
        intervalos.add(b.intervalo);
      }
    }
    return intervalos.join(' • ');
  }

  /// Formata com dias da semana + início e fim para a aba TODAS.
  static String formatarParaTodas(String rawHorario) {
    final blocos = _extrairBlocos(rawHorario);
    if (blocos.isEmpty) {
      return rawHorario.trim().isNotEmpty
          ? rawHorario.trim()
          : 'Horário flexível';
    }

    final linhas = <String>[];
    for (final b in blocos) {
      final texto = b.diasLabel.isNotEmpty
          ? '${b.diasLabel} • ${b.intervalo}'
          : b.intervalo;
      if (!linhas.contains(texto)) {
        linhas.add(texto);
      }
    }
    return linhas.join('\n');
  }
}

class _BlocoHorario {
  final String diasCodigo;
  final String diasLabel;
  final String intervalo;
  final int ordem;

  const _BlocoHorario({
    required this.diasCodigo,
    required this.diasLabel,
    required this.intervalo,
    required this.ordem,
  });
}
