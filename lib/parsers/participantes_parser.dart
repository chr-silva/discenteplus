// Parser da lista de Participantes da Turma Virtual (`participantes.jsf`).
// Separa docentes e discentes a partir das linhas/células do SIGAA, extraindo
// foto, matrícula/departamento, e-mail, status online e ação de mensagem privada.
import 'package:beautiful_soup_dart/beautiful_soup.dart';

class DocenteParticipante {
  final String nome;
  final String fotoUrl;
  final String email;
  final String cargo;
  final String formacao;
  final bool isOnline;
  final String mailOnclick;

  const DocenteParticipante({
    required this.nome,
    required this.fotoUrl,
    required this.email,
    required this.cargo,
    required this.formacao,
    required this.isOnline,
    required this.mailOnclick,
  });
}

class AlunoParticipante {
  final String nome;
  final String fotoUrl;
  final String matricula;
  final String curso;
  final String email;
  final bool isOnline;
  final String mailOnclick;

  const AlunoParticipante({
    required this.nome,
    required this.fotoUrl,
    required this.matricula,
    required this.curso,
    required this.email,
    required this.isOnline,
    required this.mailOnclick,
  });
}

class ParticipantesData {
  final List<DocenteParticipante> docentes;
  final List<AlunoParticipante> alunos;

  const ParticipantesData({
    required this.docentes,
    required this.alunos,
  });
}

class ParticipantesParser {
  static ParticipantesData parse(String html) {
    final soup = BeautifulSoup(html);

    final docentes = <DocenteParticipante>[];
    final alunos = <AlunoParticipante>[];

    // 1. Raspagem de Docentes
    for (final tr in soup.findAll('tr')) {
      final strongEl = tr.find('strong') ?? tr.find('b');
      final tdTexto = tr.text;

      if (strongEl != null &&
          (tdTexto.contains('Docente') ||
              tdTexto.contains('Professor') ||
              tdTexto.contains('Departamento:'))) {
        final nomeBruto = strongEl.text.trim();
        final nomeFormatado = _formatarTexto(nomeBruto);
        if (nomeFormatado.isEmpty ||
            docentes.any((p) => p.nome == nomeFormatado)) {
          continue;
        }

        final imgEl = tr.findAll('img').where((img) {
          final src = img.attributes['src'] ?? '';
          return src.contains('verFoto') || src.contains('foto');
        }).firstOrNull;

        final fotoBruta = imgEl?.attributes['src'] ?? '';
        final fotoUrl =
            (fotoBruta.contains('no_picture.png') || fotoBruta.contains('sem_foto'))
                ? ''
                : _resolverUrl(fotoBruta);

        final emailMatch =
            RegExp(r'E-Mail:\s*([^\s\n]+)', caseSensitive: false)
                .firstMatch(tdTexto);
        final email = emailMatch?.group(1)?.trim() ?? '';

        final deptoMatch =
            RegExp(r'Departamento:\s*([^\n\r]+)', caseSensitive: false)
                .firstMatch(tdTexto);
        final depto = deptoMatch?.group(1)?.trim() ?? 'Docente';

        final formacaoMatch =
            RegExp(r'Formação:\s*([^\n\r<]+)', caseSensitive: false)
                    .firstMatch(tdTexto) ??
                RegExp(r'Grau Acadêmico:\s*([^\n\r<]+)', caseSensitive: false)
                    .firstMatch(tdTexto);
        final formacaoBruta = formacaoMatch?.group(1)?.trim() ?? '';

        final statusImg = tr.findAll('img').where((img) {
          final src = img.attributes['src'] ?? '';
          return src.contains('online.png') || src.contains('offline.png');
        }).firstOrNull;
        final isOnline =
            statusImg?.attributes['src']?.contains('online.png') ?? false;

        final mailLink = tr.findAll('a').where((a) {
          return (a.attributes['onclick'] ?? '').contains('Mensagem.show');
        }).firstOrNull;

        docentes.add(
          DocenteParticipante(
            nome: nomeFormatado,
            fotoUrl: fotoUrl,
            email: email,
            cargo: depto,
            formacao: formacaoBruta.isNotEmpty ? _formatarTexto(formacaoBruta) : '',
            isOnline: isOnline,
            mailOnclick: mailLink?.attributes['onclick'] ?? '',
          ),
        );
      }
    }

    // 2. Raspagem de Alunos
    final celulas = soup.findAll('td');
    for (int i = 0; i < celulas.length; i++) {
      final tdDados = celulas[i];
      final tdText = tdDados.text;
      final matMatch =
          RegExp(r'Matrícula:\s*(\d+)', caseSensitive: false).firstMatch(tdText);

      if (matMatch == null) continue;
      final matricula = matMatch.group(1)!;
      if (alunos.any((a) => a.matricula == matricula)) continue;

      final strongEl = tdDados.find('strong') ?? tdDados.find('b');
      String nomeRaw = '';
      if (strongEl != null) {
        nomeRaw = strongEl.text.trim();
      }
      if (nomeRaw.isEmpty) continue;

      // Na tabela de alunos, a foto fica em uma célula <td> dedicada imediatamente
      // à esquerda da célula de dados (`celulas[i - 1]`), ignorando ícones do sistema.
      String fotoUrl = '';
      if (i > 0) {
        final tdAnterior = celulas[i - 1];
        final imgEl = tdAnterior.find('img');
        if (imgEl != null) {
          final src = imgEl.attributes['src'] ?? '';
          if (!src.contains('no_picture.png') &&
              !src.contains('sem_foto') &&
              !src.contains('ico_')) {
            fotoUrl = _resolverUrl(src);
          }
        }
      }

      final cursoMatch =
          RegExp(r'Curso:\s*([^\n\r<]+)', caseSensitive: false)
              .firstMatch(tdText);
      final curso = cursoMatch?.group(1)?.trim() ?? 'Curso Técnico';

      final emailMatch =
          RegExp(r'E-mail:\s*([^\s\n]+)', caseSensitive: false)
              .firstMatch(tdText);
      final email = emailMatch?.group(1)?.trim() ?? '';

      final statusImg = tdDados.findAll('img').where((img) {
        final src = img.attributes['src'] ?? '';
        return src.contains('online.png') || src.contains('offline.png');
      }).firstOrNull;
      final isOnline =
          statusImg?.attributes['src']?.contains('online.png') ?? false;

      final mailLink = tdDados.findAll('a').where((a) {
        return (a.attributes['onclick'] ?? '').contains('Mensagem.show');
      }).firstOrNull;

      alunos.add(
        AlunoParticipante(
          nome: _formatarTexto(nomeRaw),
          fotoUrl: fotoUrl,
          matricula: matricula,
          curso: _formatarTexto(curso),
          email: email,
          isOnline: isOnline,
          mailOnclick: mailLink?.attributes['onclick'] ?? '',
        ),
      );
    }

    return ParticipantesData(
      docentes: docentes,
      alunos: alunos,
    );
  }

  static String _formatarTexto(String str) {
    if (str.trim().isEmpty) return '';
    const conectivos = {'de', 'da', 'do', 'dos', 'das', 'e'};
    return str.trim().toLowerCase().split(RegExp(r'\s+')).asMap().entries.map((e) {
      final p = e.value;
      if (p.isEmpty) return p;
      if (e.key > 0 && conectivos.contains(p)) return p;
      return p[0].toUpperCase() + p.substring(1);
    }).join(' ');
  }

  static String _resolverUrl(String src) {
    if (src.isEmpty) return '';
    if (src.startsWith('http')) return src;
    if (src.startsWith('/')) return 'https://sigaa.ifpa.edu.br$src';
    return 'https://sigaa.ifpa.edu.br/sigaa/$src';
  }
}