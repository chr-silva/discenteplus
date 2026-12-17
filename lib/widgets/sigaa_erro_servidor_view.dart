// Tela de contingência exibida quando o servidor do SIGAA retorna erro HTTP (ex: 502).
import 'package:flutter/material.dart';
import 'sigaa_svg_icon.dart';

class SigaaErroServidorView extends StatelessWidget {
  final VoidCallback onTentarNovamente;

  const SigaaErroServidorView({
    super.key,
    required this.onTentarNovamente,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF6F7FB),
      width: double.infinity,
      height: double.infinity,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: Color(0xFFFEF3C7),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const SigaaSvgIcon(
              'alertTriangle',
              size: 36,
              color: Color(0xFFD97706),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            "SIGAA Fora do Ar",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            "O servidor da instituição retornou um erro de gateway (502 Bad Gateway). Isso significa que o portal está temporariamente instável ou sobrecarregado.",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Color(0xFF64748B),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: onTentarNovamente,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F5F2E),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 4,
              shadowColor: const Color(0xFF0F5F2E).withValues(alpha: 0.3),
            ),
            icon: const SigaaSvgIcon(
              'refreshCw',
              size: 18,
              color: Colors.white,
            ),
            label: const Text(
              "Tentar Novamente",
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}