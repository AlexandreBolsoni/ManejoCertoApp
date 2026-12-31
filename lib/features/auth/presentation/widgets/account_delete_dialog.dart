import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../../../data/models/auth_models.dart';
import '../../../../shared/widgets/widgets.dart';

/// Dialogo do pedido de exclusao de conta, com 15 dias para recuperar (Q8).
class AccountDeleteDialog extends StatefulWidget {
  const AccountDeleteDialog({
    super.key,
    required this.provider,
  });

  final AuthProviderKind provider;

  static Future<({bool confirmed, String? password})?> show(
    BuildContext context, {
    required AuthProviderKind provider,
  }) {
    return showDialog<({bool confirmed, String? password})>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AccountDeleteDialog(provider: provider),
    );
  }

  @override
  State<AccountDeleteDialog> createState() => _AccountDeleteDialogState();
}

class _AccountDeleteDialogState extends State<AccountDeleteDialog> {
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _understood = false;

  @override
  void dispose() {
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  bool get _canConfirm {
    final keywordOk = _confirmCtrl.text.trim().toUpperCase() == 'EXCLUIR';
    final passwordOk = widget.provider != AuthProviderKind.password ||
        _passwordCtrl.text.isNotEmpty;
    return _understood && keywordOk && passwordOk;
  }

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;

    return AlertDialog(
      backgroundColor: mc.bgCardStrong,
      shape: RoundedRectangleBorder(borderRadius: AppRadii.cardBorder),
      title: Row(
        children: [
          AppIcon(
            AppIconName.alertTriangle,
            size: 20,
            color: mc.dangerText,
          ),
          const SizedBox(width: 8),
          const Expanded(child: Text('Excluir sua conta?')),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Seu perfil, localizações, ações de alerta e relatos de chuva '
              'serão apagados. Você sai da conta agora e tem 15 dias para mudar '
              'de ideia: basta entrar de novo e tocar em Recuperar. Depois '
              'disso, a exclusão é definitiva.',
              style: context.mcText.bodyMedium?.copyWith(color: mc.textSecondary),
            ),
            const SizedBox(height: AppSpacing.md),
            if (widget.provider == AuthProviderKind.password) ...[
              TextField(
                controller: _passwordCtrl,
                obscureText: true,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Senha atual (reautenticação obrigatória)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            TextField(
              controller: _confirmCtrl,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Digite EXCLUIR para confirmar',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _understood,
              onChanged: (v) => setState(() => _understood = v ?? false),
              title: Text(
                'Entendo que, após 15 dias, meus dados serão apagados para sempre.',
                style: context.mcText.bodySmall,
              ),
              controlAffinity: ListTileControlAffinity.leading,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.statusDanger,
            foregroundColor: Colors.white,
          ),
          onPressed: _canConfirm
              ? () => Navigator.of(context).pop((
                    confirmed: true,
                    password: widget.provider == AuthProviderKind.password
                        ? _passwordCtrl.text
                        : null,
                  ))
              : null,
          child: const Text('Excluir conta'),
        ),
      ],
    );
  }
}
