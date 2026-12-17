import 'package:flutter_test/flutter_test.dart';
import 'package:discente_plus/parsers/discente_parser.dart';
import 'package:discente_plus/parsers/perfil_parser.dart';
import 'package:discente_plus/parsers/turma_virtual_parser.dart';
import 'package:discente_plus/utils/sigaa_horario_formatter.dart';

void main() {
  group('DiscenteParser', () {
    test('extrai nome com espaço, foto autenticada, disciplinas e fórum', () {
      const html = '''
        <div id="perfil-docente">
          <div class="foto">
            <img src="/sigaa/verFoto?idFoto=123&amp;key=abc" />
          </div>
          <p class="info-docente">
            <span class="nome">MARIA OLIVEIRA SILVA</span>
          </p>
        </div>
        <div id="atualizacoes-turma">
          <table>
            <tr><td>01/12/2026 - <a id="linkAt1" onclick="jsfcljs(form,'a','b');return false">Algoritmos</a></td></tr>
            <tr><td>  Novo   material   postado  </td></tr>
          </table>
        </div>
        <div id="turmas-portal">
          <table>
            <tr>
              <td class="descricao">
                <form id="form_acessarTurmaVirtual1">
                  <a id="turmaLink1" onclick="jsfcljs(f,'p','1');return false">
                    ESTRUTURA DE   DADOS
                  </a>
                </form>
              </td>
              <td class="info">Lab 02</td>
              <td class="info">24M12*</td>
            </tr>
          </table>
        </div>
        <div id="forum-portal">
          <h4>Fórum de Informática</h4>
          <table>
            <tr class="linhaPar">
              <td><a id="top1">Aviso Importante</a></td>
              <td><acronym title="JOÃO PEDRO">2026001</acronym></td>
              <td>3</td>
              <td>04/12/2026</td>
            </tr>
          </table>
        </div>
      ''';

      final data = DiscenteParser.parse(html);

      expect(data.nomeAluno, 'João');
      expect(data.urlFoto, 'https://sigaa.ifpa.edu.br/sigaa/verFoto?idFoto=123&key=abc');
      expect(data.atualizacoes.length, 1);
      expect(data.atualizacoes.first.disciplina, 'Algoritmos');
      expect(data.atualizacoes.first.descricao, 'Novo material postado');
      expect(data.disciplinas.length, 1);
      expect(data.disciplinas.first.nome, 'ESTRUTURA DE DADOS');
      expect(data.disciplinas.first.horarioStr, '24M12');
      expect(data.disciplinas.first.horarioTodas, 'Seg, Qua • 07:00 - 08:40');
      expect(data.tituloCurso, 'Fórum de Informática');
      expect(data.topicosForum.length, 1);
      expect(data.topicosForum.first.autorNome, 'João Pedro');
    });
  });

  group('SigaaHorarioFormatter', () {
    test('converte códigos 6M456 e 3T34 para início e fim', () {
      expect(
        SigaaHorarioFormatter.formatarParaHoje('6M456', diaSigaa: 6),
        '09:50 - 12:20',
      );
      expect(
        SigaaHorarioFormatter.formatarParaTodas('6M456'),
        'Sex • 09:50 - 12:20',
      );

      expect(
        SigaaHorarioFormatter.formatarParaHoje('3T34', diaSigaa: 3),
        '14:40 - 16:40',
      );
      expect(
        SigaaHorarioFormatter.formatarParaTodas('3T34'),
        'Ter • 14:40 - 16:40',
      );
    });

    test('suporta múltiplos blocos no mesmo código e filtra pelo dia em HOJE', () {
      const codigo = '24M12 6T34';
      expect(SigaaHorarioFormatter.ocorreNoDia(codigo, 4), isTrue);
      expect(SigaaHorarioFormatter.ocorreNoDia(codigo, 6), isTrue);
      expect(SigaaHorarioFormatter.ocorreNoDia(codigo, 3), isFalse);

      expect(
        SigaaHorarioFormatter.formatarParaHoje(codigo, diaSigaa: 4),
        '07:00 - 08:40',
      );
      expect(
        SigaaHorarioFormatter.formatarParaHoje(codigo, diaSigaa: 6),
        '14:40 - 16:40',
      );
      expect(
        SigaaHorarioFormatter.formatarParaTodas(codigo),
        'Seg, Qua • 07:00 - 08:40\nSex • 14:40 - 16:40',
      );
    });
  });

  group('PerfilParser', () {
    test('ignora ícones e extrai #fotoPerfil corretamente', () {
      const html = '''
        <form id="formPerfil" action="/sigaa/portais/discente/perfil.jsf">
          <img src="/sigaa/img/required.gif" />
          <img id="fotoPerfil" src="/sigaa/verFoto?idFoto=999&key=xyz" />
          <textarea id="descricaoPessoal">Olá mundo</textarea>
          <textarea id="areasInteresse">IA</textarea>
          <textarea id="assinatura">Att</textarea>
          <input type="text" id="curriculoLattes" value="http://lattes.cnpq.br/1" />
          <input type="text" id="dataNascimento" value="01/01/2000" />
        </form>
      ''';

      final data = PerfilParser.parse(html);

      expect(data.urlFoto, 'https://sigaa.ifpa.edu.br/sigaa/verFoto?idFoto=999&key=xyz');
      expect(data.temFotoCadastrada, isTrue);
      expect(data.descricao, 'Olá mundo');
      expect(data.areasInteresse, 'DS');
      expect(data.assinatura, 'Att');
      expect(data.lattes, 'http://lattes.cnpq.br/1');
      expect(data.dataNascimento, '01/01/2000');
    });
  });

  group('TurmaVirtualParser', () {
    test('preserva texto fora de <p>, quebras de <br> e listas sem indentação HTML', () {
      const html = '''
        <a id="linkCodigoTurma">  INF-101 </a>
        <a id="linkNomeTurma">
          Programação   Web
        </a>
        <a id="linkPeriodoTurma">2026.2</a>
        <div id="ultimaNoticia">
          <h4>Última Notícia   Prova Final</h4>
          <small>Prof.   Carlos</small>
          <div>
            Primeira   linha<br>
            Segunda linha
          </div>
          <ul>
            <li>Item 1</li>
            <li>Item 2</li>
          </ul>
        </div>
        <div class="topico-aula">
          <span class="titulo">  Aula 01 -   Introdução </span>
          <div class="conteudotopico">
            Texto solto inicial<br>
            continuação na linha seguinte.
            <p>
              Parágrafo   com
              indentação   feia.
            </p>
            <ul>
              <li>Tópico A</li>
              <li>Tópico B</li>
            </ul>
            <p><a href="https://example.com/guia">Guia Externo</a></p>
            <div class="item">
              <a id="mat1" onclick="baixar()">
                Apostila   Aula 1.pdf
              </a>
              <span class="descricao-item">Arquivo PDF</span>
            </div>
          </div>
        </div>
      ''';

      final data = TurmaVirtualParser.parse(html);

      expect(data.codigoMateria, 'INF101');
      expect(data.nomeMateria, 'Programação Web');
      expect(data.ultimaNoticia, isNotNull);
      expect(data.ultimaNoticia!.titulo, 'Prova Final');
      expect(data.ultimaNoticia!.autor, 'Prof. Carlos');
      expect(
        data.ultimaNoticia!.corpo,
        'Primeira linha\nSegunda linha\n\n• Item 1\n\n• Item 2',
      );

      expect(data.topicos.length, 1);
      final topico = data.topicos.first;
      expect(topico.titulo, 'Aula 01 - Introdução');
      expect(
        topico.descricao,
        contains('Texto solto inicial\ncontinuação na linha seguinte.'),
      );
      expect(topico.descricao, contains('Parágrafo com indentação feia.'));
      expect(topico.descricao, contains('• Tópico A'));
      expect(topico.descricao, isNot(contains('Apostila Aula 1.pdf')));
      expect(topico.descricao, isNot(contains('Guia Externo')));

      expect(topico.materiais.length, 2);
      expect(topico.materiais.any((m) => m.titulo == 'Apostila Aula 1.pdf'), isTrue);
      expect(topico.materiais.any((m) => m.titulo == 'Guia Externo'), isTrue);
    });
  });
}
