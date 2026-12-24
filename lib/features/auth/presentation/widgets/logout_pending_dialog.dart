import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../../../data/sync/outbox_sync_coordinator.dart';
import '../../../../shared/widgets/widgets.dart';

/// Dialogo explicito de logout quando ha escritas pendentes na outbox (decisao Q6).
class LogoutPendingDialog extends StatelessWidget {
  const LogoutPendingDialog({
    super.key,
    required this.pendingCount,
  });

  final int pendingCount;

  static Future<LogoutPendingAction?> show(
    BuildContext context, {
    required int pendingCount,
  }) {
    return showDialog<LogoutPendingAction>(
      context: context,
      builder: (_) => LogoutPendingDialog(pendingCount: pendingCount),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final label = pendingCount == 1
        ? '1 alteração ainda não foi sincronizada'
        : '$pendingCount alterações ainda não foram sincronizadas';

    return AlertDialog(
      backgroundColor: mc.bgCardStrong,
      shape: RoundedRectangleBorder(borderRadius: AppRadii.cardBorder),
      title: Row(
        children: [
          AppIcon(
            AppIconName.alertTriangle,
            size: 20,
            color: mc.alertWarningText,
          ),
          const SizedBox(width: 8),
          const Expanded(child: Text('Pendências de sincronização')),
        ],
      ),
      content: Text(
        '$label. Escolha como deseja encerrar sua sessão:',
        style: context.mcText.bodyMedium?.copyWith(color: mc.textSecondary),
      ),
      actionsAlignment: MainAxisAlignment.end,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Cancelar'),
        ),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: mc.dangerText),
          onPressed: () =>
              Navigator.of(context).pop(LogoutPendingAction.discardPending),
          child: const Text('Descartar e sair'),
        ),
        OutlinedButton(
          onPressed: () =>
              Navigator.of(context).pop(LogoutPendingAction.keepPendingForUid),
          child: const Text('Manter para próxima entrada'),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.of(context).pop(LogoutPendingAction.syncNow),
          child: const Text('Sincronizar agora'),
        ),
      ],
    );
  }
}
