import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/utils/result.dart';
import '../../../../data/sync/outbox_sync_coordinator.dart';
import '../auth_controller.dart';

/// Cobre o app quando a conta conectada foi excluida: a pessoa precisa
/// escolher entre recuperar a conta ou sair dela.
class AccountRecoveryOverlay extends ConsumerStatefulWidget {
  const AccountRecoveryOverlay({super.key});

  @override
  ConsumerState<AccountRecoveryOverlay> createState() =>
      _AccountRecoveryOverlayState();
}

class _AccountRecoveryOverlayState
    extends ConsumerState<AccountRecoveryOverlay> {
  bool _busy = false;
  String? _error;

  Future<void> _recover() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final res = await ref.read(authSessionProvider.notifier).recoverAccount();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = res is Failure<void>
          ? 'Não foi possível recuperar a conta agora. Confira a internet e '
              'tente de novo.'
          : null;
    });
  }

  Future<void> _signOut() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    await ref
        .read(authSessionProvider.notifier)
        .signOut(LogoutPendingAction.syncNow);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final deadline = ref.watch(
      authSessionProvider.select((s) => s.pendingDeletionAtUtc),
    );
    if (deadline == null) return const SizedBox.shrink();

    final mc = context.mcColors;
    final error = _error;
    final canRecover = deadline.isAfter(DateTime.now());
    final date = MaterialLocalizations.of(context)
        .formatCompactDate(deadline.toLocal());

    return Stack(
      fit: StackFit.expand,
      children: [
        const ModalBarrier(dismissible: false, color: Colors.black87),
        SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Material(
                  color: mc.bgCardStrong,
                  borderRadius: AppRadii.cardBorder,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Conta excluída',
                          style: context.mcText.titleLarge,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          canRecover
                              ? 'Você excluiu esta conta. Ela pode ser recuperada '
                                  'até $date. Depois disso, será apagada '
                                  'permanentemente.'
                              : 'O prazo para recuperar esta conta terminou em '
                                  '$date. Ela será apagada permanentemente.',
                          style: context.mcText.bodyMedium
                              ?.copyWith(color: mc.textSecondary),
                        ),
                        if (error != null) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            error,
                            style: context.mcText.bodySmall
                                ?.copyWith(color: mc.dangerText),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.md),
                        if (canRecover) ...[
                          FilledButton(
                            onPressed: _busy ? null : _recover,
                            child: const Text('Recuperar conta'),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                        ],
                        OutlinedButton(
                          onPressed: _busy ? null : _signOut,
                          child: Text(
                            canRecover ? 'Não recuperar e sair' : 'Sair',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
