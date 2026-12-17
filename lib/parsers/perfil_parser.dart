// Parser do Perfil do Discente (`perfil.jsf`).
// Extrai mensagens de erro de validação, foto atual do perfil, campos textuais
// (descrição, áreas de interesse, assinatura) e metadados (Lattes e nascimento).
import 'package:beautiful_soup_dart/beautiful_soup.dart';

class PerfilDiscenteData {
  final String? mensagemErro;
  final String urlFoto;
  final bool temFotoCadastrada;
  final String descricao;
  final String areasInteresse;
  final String lattes;
  final String assinatura;
  final String dataNascimento;

  const PerfilDiscenteData({
    this.mensagemErro,
    required this.urlFoto,
    required this.temFotoCadastrada,
    required this.descricao,
    required this.areasInteresse,
    required this.lattes,
    required this.assinatura,
    required this.dataNascimento,
  });
}

class PerfilParser {
  static PerfilDiscenteData parse(String html) {
    final soup = BeautifulSoup(html);

    // 1. Captura erro do SIGAA (#painel-erros, .erros, #mensagens)
    String? mensagemErro;
    final errosEl = soup.find('div', id: 'painel-erros')?.findAll('li') ??
        soup.find('ul', class_: 'erros')?.findAll('li') ??
        soup.find('div', id: 'mensagens')?.findAll('li') ??
        [];

    final textosErro = errosEl
        .map((e) => e.text.trim())
        .where((t) => t.isNotEmpty)
        .toList();

    if (textosErro.isNotEmpty) {
      mensagemErro = textosErro.join('\n');
    }

    // Localiza o formulário principal usando heurística flexível porque o SIGAA
    // gera IDs JSF dinâmicos diferentes dependendo do fluxo de navegação.
    final form = soup.findAll('form').where((f) {
      final id = f.attributes['id'] ?? '';
      return id.contains('perfil') ||
          f.findAll('textarea').isNotEmpty ||
          f.findAll('input').any((i) => i.attributes['type'] == 'file');
    }).firstOrNull ?? soup.find('body');

    String urlFoto = '';
    bool temFotoCadastrada = false;
    String descricao = '';
    String areasInteresse = '';
    String lattes = '';
    String assinatura = '';
    String dataNascimento = '';

    if (form != null) {
      // Foto atual (#fotoPerfil ou img[src*="verFoto"])
      final img = form.find('img', id: 'fotoPerfil') ??
          soup.find('img', id: 'fotoPerfil') ??
          form.findAll('img').where((i) {
            final src = i.attributes['src'] ?? '';
            return src.isNotEmpty &&
                (src.contains('verFoto') || src.contains('foto')) &&
                !src.contains('calendar.gif') &&
                !src.contains('no_picture') &&
                !src.contains('sem_foto');
          }).firstOrNull;

      if (img != null) {
        final src = img.attributes['src'] ?? '';
        if (src.isNotEmpty &&
            !src.contains('no_picture') &&
            !src.contains('sem_foto')) {
          urlFoto = _resolverUrl(src);
          temFotoCadastrada = urlFoto.isNotEmpty;
        }
      }

      // Verifica também se existe o link/botão de remover foto
      if (!temFotoCadastrada) {
        temFotoCadastrada = form.findAll('a').any((a) {
          final id = (a.attributes['id'] ?? '').toLowerCase();
          final txt = a.text.toLowerCase();
          final onclick = a.attributes['onclick'] ?? '';
          return id.contains('excluirfoto') ||
              txt.contains('excluir') ||
              txt.contains('remover') ||
              onclick.contains('excluirFoto');
        });
      }

      // Textareas na ordem do SIGAA: [0] Descrição, [1] Áreas, [2] Assinatura
      final textareas = form.findAll('textarea');
      if (textareas.isNotEmpty) descricao = textareas[0].text.trim();
      if (textareas.length > 1) areasInteresse = textareas[1].text.trim();
      if (textareas.length > 2) assinatura = textareas[2].text.trim();

      // Inputs de texto: Lattes e Data de Nascimento
      for (final inp in form.findAll('input')) {
        final type = (inp.attributes['type'] ?? 'text').toLowerCase();
        if (type != 'text') continue;

        final id = (inp.attributes['id'] ?? '').toLowerCase();
        final name = (inp.attributes['name'] ?? '').toLowerCase();
        final val = (inp.attributes['value'] ?? '').trim();

        if (id.contains('lattes') || name.contains('lattes')) {
          lattes = val;
        } else if (id.endsWith(':data') ||
            name.endsWith(':data') ||
            id.contains('data') ||
            name.contains('data') ||
            RegExp(r'^\d{2}/\d{2}/\d{4}$').hasMatch(val)) {
          dataNascimento = val;
        }
      }
    }

    return PerfilDiscenteData(
      mensagemErro: mensagemErro,
      urlFoto: urlFoto,
      temFotoCadastrada: temFotoCadastrada,
      descricao: descricao,
      areasInteresse: areasInteresse,
      lattes: lattes,
      assinatura: assinatura,
      dataNascimento: dataNascimento,
    );
  }

  static String _resolverUrl(String src) {
    if (src.startsWith('http')) return src;
    if (src.startsWith('/')) return 'https://sigaa.ifpa.edu.br$src';
    return 'https://sigaa.ifpa.edu.br/sigaa/$src';
  }
}