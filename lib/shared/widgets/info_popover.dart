import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme_extension.dart';

/// Botao circular `28×28` `(i)` fiel ao `InfoPopover` da Biblia Visual (§6):
/// - Mobile (`<= 680 dp`): abre Bottom-Sheet com backdrop escuro;
/// - Tablet / Desktop (`> 680 dp`): abre dialogo compacto de `320px`.
class InfoPopoverButton extends StatelessWidget {
  const InfoPopoverButton({
    super.key,
    required this.title,
    required this.body,
    this.sourceNote,
    this.tooltip = 'Ver detalhes e fontes',
  });

  final String title;
  final String body;
  final String? sourceNote;
  final String tooltip;

  void _open(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width <= 680) {
      showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _InfoContentPanel(
          title: title,
          body: body,
          sourceNote: sourceNote,
          isBottomSheet: true,
        ),
      );
      return;
    }

    showDialog<void>(
      context: context,
      useRootNavigator: true,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: _InfoContentPanel(
            title: title,
            body: body,
            sourceNote: sourceNote,
            isBottomSheet: false,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => _open(context),
        child: Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: mc.bgCardSubtle,
            border: Border.all(color: mc.borderSubtle),
          ),
          child: Text(
            'i',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: mc.textSecondary,
              height: 1.0,
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoContentPanel extends StatelessWidget {
  const _InfoContentPanel({
    required this.title,
    required this.body,
    required this.isBottomSheet,
    this.sourceNote,
  });

  final String title;
  final String body;
  final String? sourceNote;
  final bool isBottomSheet;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Container(
      margin: isBottomSheet
          ? EdgeInsets.fromLTRB(12, 0, 12, 16 + bottomInset)
          : EdgeInsets.zero,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: mc.bgCardStrong,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: mc.borderSubtle),
        boxShadow: mc.cardShadows,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: context.mcText.titleMedium?.copyWith(
                    color: mc.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Fechar',
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                icon: Icon(Icons.close, size: 18, color: mc.textSecondary),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: context.mcText.bodyMedium?.copyWith(color: mc.textSecondary),
          ),
          if (sourceNote != null && sourceNote!.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: mc.brandSoftBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                sourceNote!,
                style: context.mcText.labelSmall?.copyWith(
                  color: mc.brandSoftText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
