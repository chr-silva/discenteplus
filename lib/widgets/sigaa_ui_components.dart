// Biblioteca de componentes visuais reutilizáveis (cabeçalho, cards, botões e badges)
// compartilhados entre as telas nativas do Discente+.
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../theme/app_theme.dart';
import 'sigaa_svg_icon.dart';

/// Equivalente ao .ui-header + SigaaUI.Header()
class SigaaHeader extends StatelessWidget {
  final String? tag;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onBack;

  const SigaaHeader({
    super.key,
    this.tag,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        onBack != null ? 10 : 24,
        topPadding + 20,
        24,
        26,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryLight],
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
        boxShadow: AppShadows.header,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (onBack != null)
            IconButton(
              onPressed: onBack,
              tooltip: 'Voltar',
              icon: const SigaaSvgIcon(
                'chevronLeft',
                size: 26,
                color: Colors.white,
              ),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (tag != null && tag!.isNotEmpty) ...[
                  Text(
                    tag!.toUpperCase(),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.88),
                      fontSize: 13,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 12),
            trailing!,
          ],
        ],
      ),
    );
  }
}

/// Equivalente ao .ui-section-title
class SigaaSectionTitle extends StatelessWidget {
  final String text;

  const SigaaSectionTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          color: AppColors.sectionTitle,
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

/// Equivalente ao .ui-card
class SigaaCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;

  const SigaaCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.margin = const EdgeInsets.only(bottom: 14),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: child,
    );
  }
}

/// Equivalente ao .ui-badge-green
class SigaaBadgeGreen extends StatelessWidget {
  final String text;

  const SigaaBadgeGreen(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primaryBg,
        borderRadius: BorderRadius.circular(50),
      ),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

/// Renderiza imagens internas do SIGAA (/sigaa/verFoto?...) extraindo os bytes
/// diretamente da WebView autenticada via Canvas, com cache em memória.
class SigaaAuthImage extends StatefulWidget {
  final String imageUrl;
  final WebViewController controller;
  final double width;
  final double height;
  final BoxFit fit;
  final Widget fallback;

  const SigaaAuthImage({
    super.key,
    required this.imageUrl,
    required this.controller,
    required this.width,
    required this.height,
    this.fit = BoxFit.cover,
    required this.fallback,
  });

  @override
  State<SigaaAuthImage> createState() => _SigaaAuthImageState();
}

class _SigaaAuthImageState extends State<SigaaAuthImage> {
  static final Map<String, Uint8List> _memoryCache = {};
  static const int _maxCacheEntries = 80;
  Uint8List? _bytes;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _carregarImagemAutenticada();
  }

  @override
  void didUpdateWidget(covariant SigaaAuthImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl) {
      _bytes = null;
      _failed = false;
      _carregarImagemAutenticada();
    }
  }

  Future<void> _carregarImagemAutenticada({int tentativa = 0}) async {
    final url = widget.imageUrl.trim().replaceAll('&amp;', '&');
    if (url.isEmpty ||
        url.contains('no_picture') ||
        url.contains('sem_foto')) {
      if (mounted) setState(() => _failed = true);
      return;
    }

    if (_memoryCache.containsKey(url)) {
      if (mounted) setState(() => _bytes = _memoryCache[url]);
      return;
    }

    try {
      final jsResult = await widget.controller.runJavaScriptReturningResult('''
        (function() {
          function norm(u) {
            return (u || '').replace(/&amp;/g, '&').replace(/^https?:\\/\\/[^/]+/i, '').trim();
          }
          var alvoUrl = ${jsonEncode(url)};
          var alvoNorm = norm(alvoUrl);
          var imgs = Array.from(document.querySelectorAll('img'));
          var alvo = imgs.find(function(i) {
            var attrSrc = i.getAttribute('src') || '';
            var propSrc = i.src || '';
            var attrNorm = norm(attrSrc);
            var propNorm = norm(propSrc);
            return attrSrc === alvoUrl ||
                   propSrc === alvoUrl ||
                   (alvoNorm && (attrNorm === alvoNorm || propNorm === alvoNorm || propNorm.indexOf(alvoNorm) !== -1 || attrNorm.indexOf(alvoNorm) !== -1));
          });
          if (!alvo) return 'NOT_FOUND';
          if (!alvo.complete || alvo.naturalWidth === 0) return 'LOADING';
          try {
            var canvas = document.createElement('canvas');
            canvas.width = alvo.naturalWidth;
            canvas.height = alvo.naturalHeight;
            var ctx = canvas.getContext('2d');
            ctx.drawImage(alvo, 0, 0);
            return canvas.toDataURL('image/png');
          } catch (e) {
            return 'ERR';
          }
        })();
      ''');

      var dataUrl = jsResult.toString();
      if (dataUrl.startsWith('"') && dataUrl.endsWith('"')) {
        dataUrl = jsonDecode(dataUrl) as String;
      }

      if (dataUrl == 'LOADING' && tentativa < 8) {
        await Future.delayed(const Duration(milliseconds: 300));
        if (mounted) {
          await _carregarImagemAutenticada(tentativa: tentativa + 1);
        }
        return;
      }

      if (dataUrl.startsWith('data:image') && dataUrl.contains(',')) {
        final bytes = base64Decode(dataUrl.split(',')[1]);
        if (_memoryCache.length >= _maxCacheEntries) {
          _memoryCache.remove(_memoryCache.keys.first);
        }
        _memoryCache[url] = bytes;
        if (mounted) setState(() => _bytes = bytes);
      } else {
        if (mounted) setState(() => _failed = true);
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_bytes != null) {
      return Image.memory(
        _bytes!,
        width: widget.width,
        height: widget.height,
        fit: widget.fit,
        gaplessPlayback: true,
      );
    }
    if (_failed) return widget.fallback;

    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: widget.fallback,
    );
  }
}

/// Equivalente ao .ui-action-card + .ui-action-icon
class SigaaActionCard extends StatelessWidget {
  final String svgIcon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  const SigaaActionCard({
    super.key,
    required this.svgIcon,
    required this.title,
    this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          splashColor: AppColors.primaryBg,
          highlightColor: AppColors.inputBg,
          child: Ink(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              boxShadow: AppShadows.actionCard,
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.primaryBg,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  alignment: Alignment.center,
                  child: SigaaSvgIcon(
                    svgIcon,
                    size: 24,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: AppColors.textMain,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (subtitle != null && subtitle!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SigaaSvgIcon(
                  'chevronRight',
                  size: 20,
                  color: AppColors.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Equivalente ao .ui-btn-back
class SigaaBackButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const SigaaBackButton({
    super.key,
    this.label = 'Voltar ao Portal Discente',
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
              boxShadow: AppShadows.card,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SigaaSvgIcon(
                  'arrowLeft',
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Equivalente ao .ui-empty-box + SigaaUI.EmptyBox()
class SigaaEmptyBox extends StatelessWidget {
  final String message;

  const SigaaEmptyBox(this.message, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Color(0xFF777777),
          fontWeight: FontWeight.w600,
          fontSize: 13,
          height: 1.4,
        ),
      ),
    );
  }
}