// Parser da tela de Login do SIGAA.
// Detecta mensagens de falha de autenticação e extrai as URLs de recuperação
// de login/senha do HTML (com fallback para as rotas padrão do SIGAA IFPA).
import 'package:beautiful_soup_dart/beautiful_soup.dart';

class LoginPageData {
  final String? mensagemErro;
  final String urlRecuperarLogin;
  final String urlRecuperarSenha;

  const LoginPageData({
    this.mensagemErro,
    required this.urlRecuperarLogin,
    required this.urlRecuperarSenha,
  });
}

class LoginParser {
  static LoginPageData parse(String html) {
    final soup = BeautifulSoup(html);

    // Equivalente a: SigaaMap.get(SigaaMap.login.erros) || document.querySelector('#conteudo, center')
    final erroEl = soup.find('div', id: 'conteudo') ??
        soup.find('center') ??
        soup.find('body');

    final textoErro = erroEl?.text ?? '';
    String? mensagemErro;
    if (textoErro.contains('Usuário e/ou senha') ||
        textoErro.contains('inválidos')) {
      mensagemErro = 'Usuário e/ou senha inválidos. Verifique os dados e tente novamente.';
    }

    // Extrai links reais de recuperação se existirem no HTML, com fallback padrão do SIGAA IFPA
    String urlRecuperarLogin =
        'https://sigaa.ifpa.edu.br/sigaa/public/cadastro/cadastro.jsf';
    String urlRecuperarSenha =
        'https://sigaa.ifpa.edu.br/sigaa/public/recuperar_senha.jsf';

    for (final a in soup.findAll('a')) {
      final texto = a.text.toLowerCase();
      final href = a.attributes['href'] ?? '';
      if (href.isEmpty) continue;

      if (texto.contains('esqueceu o login') || href.contains('cadastro')) {
        urlRecuperarLogin = _resolverUrl(href);
      } else if (texto.contains('esqueceu a senha') || href.contains('recuperar_senha')) {
        urlRecuperarSenha = _resolverUrl(href);
      }
    }

    return LoginPageData(
      mensagemErro: mensagemErro,
      urlRecuperarLogin: urlRecuperarLogin,
      urlRecuperarSenha: urlRecuperarSenha,
    );
  }

  static String _resolverUrl(String href) {
    if (href.startsWith('http')) return href;
    if (href.startsWith('/')) return 'https://sigaa.ifpa.edu.br$href';
    return 'https://sigaa.ifpa.edu.br/sigaa/$href';
  }
}