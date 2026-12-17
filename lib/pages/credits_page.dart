// Tela de Créditos do aplicativo (desenvolvimento, contribuições de UI/UX e testadores).
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../widgets/sigaa_svg_icon.dart';

class CreditsPage extends StatelessWidget {
  const CreditsPage({super.key});

  static const Color _primaryGreen = Color(0xFF0F5F2E);
  static const Color _softGreenBg = Color(0xFFE8F5E9);

  static const _programadores = [
    {
      'nome': 'Christian Silva',
      'cargo': 'Idealizador & Desenvolvedor Principal',
      'detalhe': 'Arquitetura Flutter, WebView e Interface',
      'link': 'https://github.com/chr-silva',
    },
  ];

  static const List<String> _contribuidoresUx = [
    'Caio Ryan Tavares Ramos',
    'Carlos Eduardo Pereira Neves',
    'Kiverlly Karollynne Marques Campos',
    'Laís Silva de Oliveira',
    'Luís Henrique Ferreira Borges',
    'Marcos Silva Lopes',
    'Matheus Ribeiro Oliveira',
    'Pedro Vinícius Spinelli Alves'
  ];

  static const List<String> _testadoresAlpha = [
    'Ana Paula Pereira Raad',
    'Caio Ryan Tavares Ramos',
    'Carlos Eduardo Pereira Neves',
    'Davi Lima Cruz',
    'Débora Costa de Oliveira',
    'Júlia Harumi Andrade Kuribayashi',
    'Kiverlly Karollynne Marques Campos',
    'Laís Silva de Oliveira',
    'Luís Henrique Ferreira Borges',
    'Marcos Silva Lopes',
    'Matheus Ribeiro Oliveira',
    'Pedro Vinícius Spinelli Alves',
  ];

  Future<void> _abrirLink(String url) async {
    if (url.isEmpty) return;
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication); // abre no navegador externo
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: AppBar(
        backgroundColor: _primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          tooltip: 'Voltar',
          onPressed: () => Navigator.of(context).pop(),
          icon: const SigaaSvgIcon(
            'chevronLeft',
            size: 26,
            color: Colors.white,
          ),
        ),
        title: const Text(
          'Créditos',
          style: TextStyle(
            fontFamily: 'Oxanium',
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    color: _softGreenBg,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.school_rounded,
                    size: 38,
                    color: _primaryGreen,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Discente+',
                  style: TextStyle(
                    fontFamily: 'Oxanium',
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _softGreenBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'VERSÃO ALPHA 4.0',
                    style: TextStyle(
                      color: _primaryGreen,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Uma iniciativa independente feita de estudantes para estudantes, tornando o acesso ao portal acadêmico mais rápido e intuitivo.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: Color(0xFF64748B),
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _buildSectionLabel('PROGRAMAÇÃO E DESENVOLVIMENTO'),
          ..._programadores.map(
            (p) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _buildMemberCard(p, Icons.code_rounded),
            ),
          ),
          if (_contribuidoresUx.isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildSectionLabel('DESIGN & SUGESTÕES DE UI/UX'),
            _buildGroupCard(
              descricao:
                  'Colaboração direta com ideias de interface, layout e experiência de uso:',
              nomes: _contribuidoresUx,
              iconeChip: Icons.palette_rounded,
            ),
          ],
          if (_testadoresAlpha.isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildSectionLabel('TESTADORES ALPHA'),
            _buildGroupCard(
              descricao:
                  'Agradecimento especial aos alunos que testaram o app antecipadamente e ajudaram a encontrar erros:',
              nomes: _testadoresAlpha,
              iconeChip: Icons.verified_rounded,
            ),
          ],
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text(
              'Aviso: O Discente+ é um projeto independente e não possui vínculo institucional oficial com o IFPA. Nenhum dado acadêmico é coletado ou armazenado em servidores externos.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5,
                color: Color(0xFF64748B),
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.bold,
          color: Color(0xFF64748B),
          letterSpacing: 0.6,
        ),
      ),
    );
  }

  Widget _buildGroupCard({
    required String descricao,
    required List<String> nomes,
    required IconData iconeChip,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            descricao,
            style: const TextStyle(
              fontSize: 12.5,
              color: Color(0xFF64748B),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: nomes.map((nome) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: _softGreenBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(iconeChip, size: 14, color: _primaryGreen),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        nome,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          color: _primaryGreen,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildMemberCard(Map<String, String> member, IconData badgeIcon) {
    final link = member['link'] ?? '';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: _softGreenBg,
              shape: BoxShape.circle,
            ),
            child: Icon(badgeIcon, color: _primaryGreen, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member['nome'] ?? '',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  member['cargo'] ?? '',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: _primaryGreen,
                  ),
                ),
                if ((member['detalhe'] ?? '').isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    member['detalhe']!,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (link.isNotEmpty)
            IconButton(
              onPressed: () => _abrirLink(link),
              icon: const Icon(
                Icons.open_in_new_rounded,
                color: _primaryGreen,
                size: 20,
              ),
            ),
        ],
      ),
    );
  }
}