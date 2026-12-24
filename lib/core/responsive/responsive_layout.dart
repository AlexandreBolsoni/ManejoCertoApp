import 'package:flutter/material.dart';

import 'breakpoints.dart';

/// Builder adaptativo que fornece [ResponsiveInfo] baseado na largura real do container.
class ResponsiveBuilder extends StatelessWidget {
  const ResponsiveBuilder({
    super.key,
    required this.builder,
  });

  final Widget Function(BuildContext context, ResponsiveInfo info) builder;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final info = ResponsiveInfo.fromConstraints(constraints, context);
        return builder(context, info);
      },
    );
  }
}

/// Seleciona widgets dedicados para celular compacto, tablet retrato e tablet paisagem/desktop.
class AdaptiveLayout extends StatelessWidget {
  const AdaptiveLayout({
    super.key,
    required this.compact,
    this.medium,
    this.expanded,
    this.large,
  });

  final Widget compact;
  final Widget? medium;
  final Widget? expanded;
  final Widget? large;

  @override
  Widget build(BuildContext context) {
    return ResponsiveBuilder(
      builder: (context, info) {
        return switch (info.sizeClass) {
          WindowSizeClass.large => large ?? expanded ?? medium ?? compact,
          WindowSizeClass.expanded => expanded ?? medium ?? compact,
          WindowSizeClass.medium => medium ?? compact,
          WindowSizeClass.compact => compact,
        };
      },
    );
  }
}

/// Limita largura maxima de leitura em tablets/telas grandes (`max-width: 1380px` no web)
/// e aplica padding horizontal adaptativo.
class AdaptiveContentContainer extends StatelessWidget {
  const AdaptiveContentContainer({
    super.key,
    required this.child,
    this.topPadding = 16,
    this.bottomPadding = 24,
  });

  final Widget child;
  final double topPadding;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    return ResponsiveBuilder(
      builder: (context, info) {
        final mediaPad = MediaQuery.paddingOf(context);
        final effectiveTop = info.isCompact
            ? topPadding + mediaPad.top + 60
            : topPadding;
        final effectiveBottom = info.isCompact
            ? bottomPadding + 138 + mediaPad.bottom
            : bottomPadding;
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: info.maxContentWidth),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                info.horizontalPadding,
                effectiveTop,
                info.horizontalPadding,
                effectiveBottom,
              ),
              child: child,
            ),
          ),
        );
      },
    );
  }
}

/// Grade adaptativa sem overflow para cards bento (1 coluna celular, 2 tablet retrato,
/// 2-4 colunas tablet paisagem/desktop), permitindo `columnSpan` por item.
class AdaptiveBentoGrid extends StatelessWidget {
  const AdaptiveBentoGrid({
    super.key,
    required this.items,
  });

  final List<AdaptiveBentoItem> items;

  @override
  Widget build(BuildContext context) {
    return ResponsiveBuilder(
      builder: (context, info) {
        final totalCols = info.gridColumns;
        final gap = info.gridGap;

        if (totalCols <= 1) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < items.length; i++) ...[
                items[i].child,
                if (i < items.length - 1) SizedBox(height: gap),
              ],
            ],
          );
        }

        // Agrupa itens em linhas respeitando o span configurado para cada classe.
        final rows = <List<_ResolvedSpanItem>>[];
        var currentRow = <_ResolvedSpanItem>[];
        var usedCols = 0;

        for (final item in items) {
          final rawSpan = switch (info.sizeClass) {
            WindowSizeClass.compact => 1,
            WindowSizeClass.medium => item.mediumSpan,
            WindowSizeClass.expanded || WindowSizeClass.large => item.expandedSpan,
          };
          final span = rawSpan.clamp(1, totalCols);

          if (usedCols + span > totalCols && currentRow.isNotEmpty) {
            rows.add(currentRow);
            currentRow = [];
            usedCols = 0;
          }

          currentRow.add(_ResolvedSpanItem(child: item.child, span: span));
          usedCols += span;

          if (usedCols == totalCols) {
            rows.add(currentRow);
            currentRow = [];
            usedCols = 0;
          }
        }
        if (currentRow.isNotEmpty) {
          rows.add(currentRow);
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var r = 0; r < rows.length; r++) ...[
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _buildRowChildren(rows[r], totalCols, gap),
                ),
              ),
              if (r < rows.length - 1) SizedBox(height: gap),
            ],
          ],
        );
      },
    );
  }

  List<Widget> _buildRowChildren(
    List<_ResolvedSpanItem> row,
    int totalCols,
    double gap,
  ) {
    final children = <Widget>[];
    final used = row.fold<int>(0, (sum, entry) => sum + entry.span);
    // Distribui a largura total de forma simetrica quando a ultima linha
    // tiver menos itens que colunas, evitando espacos vazios orfaos.
    final distributeEqually = used < totalCols && row.isNotEmpty;

    for (var i = 0; i < row.length; i++) {
      final entry = row[i];
      children.add(
        Expanded(
          flex: distributeEqually ? 1 : entry.span,
          child: entry.child,
        ),
      );
      if (i < row.length - 1) {
        children.add(SizedBox(width: gap));
      }
    }

    return children;
  }
}

class AdaptiveBentoItem {
  const AdaptiveBentoItem({
    required this.child,
    this.mediumSpan = 1,
    this.expandedSpan = 2,
  });

  final Widget child;
  final int mediumSpan;
  final int expandedSpan;
}

class _ResolvedSpanItem {
  const _ResolvedSpanItem({required this.child, required this.span});
  final Widget child;
  final int span;
}
