import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/date_formatters.dart';
import '../../../../core/utils/result.dart';
import '../../../../data/models/auth_models.dart';
import '../../../../data/sync/outbox_sync_coordinator.dart';
import '../../../../shared/widgets/widgets.dart';
import '../auth_controller.dart';
import 'account_delete_dialog.dart';
import 'logout_pending_dialog.dart';
import 'permissions_consent_sheet.dart';

const List<String> _roleOptions = [
  'Produtor(a) Rural',
  'Engenheiro(a) Agrônomo(a)',
  'Gerente de Lavoura',
  'Técnico(a) Agrícola',
  'Consultor(a) / Comprador',
];

String _computeInitials(String name) {
  final parts =
      name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.length >= 2) {
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
  if (parts.isNotEmpty) {
    return parts.first.substring(0, parts.first.length.clamp(1, 2)).toUpperCase();
  }
  return 'PR';
}

/// Cartao de perfil, seguranca, logout (Q6) e exclusao de conta in-app (Q8),
/// portado de `ManejoCerto/src/modules/account/views/AccountProfileSection.tsx`.
class AccountProfileCard extends ConsumerStatefulWidget {
  const AccountProfileCard({super.key});

  @override
  ConsumerState<AccountProfileCard> createState() => _AccountProfileCardState();
}

class _AccountProfileCardState extends ConsumerState<AccountProfileCard> {
  bool _editingProfile = false;
  String _securityPanel = 'none'; // 'none' | 'password' | 'email'
  String? _inlineFeedback;
  bool _inlineIsError = false;

  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  String _selectedRole = _roleOptions.first;

  final _currentPwdCtrl = TextEditingController();
  final _newPwdCtrl = TextEditingController();
  final _confirmPwdCtrl = TextEditingController();
  final _newEmailCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _currentPwdCtrl.dispose();
    _newPwdCtrl.dispose();
    _confirmPwdCtrl.dispose();
    _newEmailCtrl.dispose();
    super.dispose();
  }

  void _toggleProfileEditor(AuthUserModel user) {
    setState(() {
      _editingProfile = !_editingProfile;
      if (_editingProfile) {
        _nameCtrl.text = user.name;
        _phoneCtrl.text = user.phone ?? '';
        _selectedRole = _roleOptions.contains(user.roleLabel)
            ? user.roleLabel!
            : _roleOptions.first;
      }
    });
  }

  Future<void> _saveProfile() async {
    final res = await ref.read(authSessionProvider.notifier).updateProfile(
          name: _nameCtrl.text,
          roleLabel: _selectedRole,
          phone: _phoneCtrl.text,
        );
    if (!mounted) return;
    setState(() {
      if (res is Success<AuthUserModel>) {
        _editingProfile = false;
        _inlineIsError = false;
        _inlineFeedback =
            'Perfil salvo neste aparelho · aguardando sincronização.';
      } else {
        _inlineIsError = true;
        _inlineFeedback = (res as Failure<AuthUserModel>).error.message;
      }
    });
  }

  Future<void> _submitPasswordChange() async {
    final res = await ref.read(authSessionProvider.notifier).changePassword(
          currentPassword: _currentPwdCtrl.text,
          newPassword: _newPwdCtrl.text,
          confirmPassword: _confirmPwdCtrl.text,
        );
    if (!mounted) return;
    setState(() {
      if (res is Success<void>) {
        _currentPwdCtrl.clear();
        _newPwdCtrl.clear();
        _confirmPwdCtrl.clear();
        _securityPanel = 'none';
        _inlineIsError = false;
        _inlineFeedback = 'Senha alterada com sucesso.';
      } else {
        _inlineIsError = true;
        _inlineFeedback = (res as Failure<void>).error.message;
      }
    });
  }

  Future<void> _submitEmailChange() async {
    final res =
        await ref.read(authSessionProvider.notifier).requestLoginEmailChange(
              currentPassword: _currentPwdCtrl.text,
              newEmail: _newEmailCtrl.text,
            );
    if (!mounted) return;
    setState(() {
      if (res is Success<void>) {
        _currentPwdCtrl.clear();
        _newEmailCtrl.clear();
        _securityPanel = 'none';
        _inlineIsError = false;
        _inlineFeedback =
            'Confirmação enviada para o novo endereço de e-mail.';
      } else {
        _inlineIsError = true;
        _inlineFeedback = (res as Failure<void>).error.message;
      }
    });
  }

  Future<void> _handleLogout() async {
    final notifier = ref.read(authSessionProvider.notifier);
    final pending = await notifier.countPendingOutbox();
    if (!mounted) return;

    var action = LogoutPendingAction.keepPendingForUid;
    if (pending > 0) {
      final selected = await LogoutPendingDialog.show(
        context,
        pendingCount: pending,
      );
      if (selected == null || !mounted) return;
      action = selected;
    }

    await notifier.signOut(action);
  }

  Future<void> _handleDeleteAccount(AuthUserModel user) async {
    final result = await AccountDeleteDialog.show(
      context,
      provider: user.provider,
    );
    if (result == null || !result.confirmed || !mounted) return;

    final res = await ref
        .read(authSessionProvider.notifier)
        .requestAccountDeletion(currentPasswordForReauth: result.password);
    if (!mounted) return;

    if (res is Failure<void>) {
      setState(() {
        _inlineIsError = true;
        _inlineFeedback = res.error.message;
      });
    } else {
      context.go(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final authState = ref.watch(authSessionProvider);

    if (authState.isLoading) {
      return const AppSkeletonCard(lines: 4);
    }

    final user = authState.user;
    if (user == null) {
      return AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: mc.bgCardSubtle,
                  child: Text(
                    '?',
                    style: context.mcText.headlineSmall?.copyWith(
                      color: mc.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AppStatusBadge(
                        label: 'Modo visitante',
                        tone: AppBadgeTone.warning,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Entre ou crie sua conta grátis',
                        style: context.mcText.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'No modo visitante você vê um resumo limitado. Crie uma '
                        'conta grátis ou entre com Google para salvar sua foto, '
                        'localizações no mapa e alertas.',
                        style: context.mcText.bodyMedium?.copyWith(
                          color: mc.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                AppButton(
                  label: 'Criar conta grátis',
                  onPressed: () => context.push('${AppRoutes.login}?mode=register'),
                ),
                AppButton(
                  label: 'Entrar / Login com Google',
                  variant: AppButtonVariant.quiet,
                  onPressed: () => context.push(AppRoutes.login),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final syncLabel =
        AppDateFormatters.formatLastSyncCompact(authState.lastSyncedAtUtc);
    final isPassword = user.provider == AuthProviderKind.password;

    return AdaptiveBentoGrid(
      items: [
        AdaptiveBentoItem(
          mediumSpan: 2,
          expandedSpan: 2,
          child: AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: mc.brandSoftBg,
                      child: Text(
                        _computeInitials(user.name),
                        style: context.mcText.titleLarge?.copyWith(
                          color: mc.brandSoftText,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              AppStatusBadge(
                                label: isPassword
                                    ? 'Conta com e-mail e senha'
                                    : 'Conectado com Google',
                                tone: AppBadgeTone.brand,
                              ),
                              AppStatusBadge(
                                label: user.roleLabel ?? 'Produtor(a) Rural',
                                tone: AppBadgeTone.neutral,
                              ),
                              if (authState.isFromOfflineCache)
                                AppStatusBadge(
                                  label: syncLabel.isNotEmpty
                                      ? 'Cache · $syncLabel'
                                      : 'Salvo localmente',
                                  tone: AppBadgeTone.warning,
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(user.name, style: context.mcText.headlineSmall),
                          const SizedBox(height: 2),
                          Text(
                            user.phone != null && user.phone!.isNotEmpty
                                ? '${user.email} · ${user.phone}'
                                : user.email,
                            style: context.mcText.bodyMedium?.copyWith(
                              color: mc.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    AppButton(
                      label: _editingProfile ? 'Fechar edição' : 'Editar perfil',
                      onPressed: () => _toggleProfileEditor(user),
                    ),
                    AppButton(
                      label: 'Permissões',
                      icon: AppIconName.shield,
                      variant: AppButtonVariant.quiet,
                      onPressed: () => PermissionsConsentSheet.show(context),
                    ),
                    AppButton(
                      label: 'Sair da conta',
                      icon: AppIconName.logout,
                      variant: AppButtonVariant.quiet,
                      onPressed: authState.isBusy ? null : _handleLogout,
                    ),
                  ],
                ),
                if (_inlineFeedback != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  AppStatusBadge(
                    label: _inlineFeedback!,
                    tone: _inlineIsError
                        ? AppBadgeTone.danger
                        : AppBadgeTone.brand,
                  ),
                ],
                if (_editingProfile) ...[
                  const SizedBox(height: AppSpacing.md),
                  Divider(color: mc.divider, height: 1),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nome de exibição',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedRole,
                    items: [
                      for (final role in _roleOptions)
                        DropdownMenuItem(value: role, child: Text(role)),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedRole = v);
                    },
                    decoration: const InputDecoration(
                      labelText: 'Função na propriedade',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'WhatsApp ou telefone (opcional)',
                      hintText: '(27) 99999-9999',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Align(
                    alignment: Alignment.centerRight,
                    child: AppButton(
                      label: 'Salvar perfil',
                      loading: authState.isBusy,
                      onPressed: authState.isBusy ? null : _saveProfile,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        AdaptiveBentoItem(
          mediumSpan: 2,
          expandedSpan: 2,
          child: AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AppCardTopline(
                  label: 'Segurança e exclusão de conta',
                  leading: AppIcon(AppIconName.shield, size: 16),
                ),
                const SizedBox(height: AppSpacing.sm),
                if (isPassword) ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      AppButton(
                        label: 'Alterar senha',
                        variant: _securityPanel == 'password'
                            ? AppButtonVariant.primary
                            : AppButtonVariant.quiet,
                        onPressed: () => setState(() {
                          _securityPanel =
                              _securityPanel == 'password' ? 'none' : 'password';
                        }),
                      ),
                      AppButton(
                        label: 'Alterar e-mail',
                        variant: _securityPanel == 'email'
                            ? AppButtonVariant.primary
                            : AppButtonVariant.quiet,
                        onPressed: () => setState(() {
                          _newEmailCtrl.text = user.email;
                          _securityPanel =
                              _securityPanel == 'email' ? 'none' : 'email';
                        }),
                      ),
                    ],
                  ),
                  if (_securityPanel == 'password') ...[
                    const SizedBox(height: AppSpacing.sm),
                    TextField(
                      controller: _currentPwdCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Senha atual',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    TextField(
                      controller: _newPwdCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Nova senha (mín. 8 caracteres)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    TextField(
                      controller: _confirmPwdCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Confirmar nova senha',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppButton(
                      label: 'Salvar nova senha',
                      loading: authState.isBusy,
                      expanded: true,
                      onPressed: authState.isBusy ? null : _submitPasswordChange,
                    ),
                  ],
                  if (_securityPanel == 'email') ...[
                    const SizedBox(height: AppSpacing.sm),
                    TextField(
                      controller: _newEmailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Novo e-mail de login',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    TextField(
                      controller: _currentPwdCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Senha atual para confirmar',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppButton(
                      label: 'Atualizar e-mail',
                      loading: authState.isBusy,
                      expanded: true,
                      onPressed: authState.isBusy ? null : _submitEmailChange,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  Divider(color: mc.divider, height: 1),
                  const SizedBox(height: AppSpacing.md),
                ] else ...[
                  Text(
                    'Seu e-mail e senha são gerenciados diretamente pelo Google.',
                    style: context.mcText.bodyMedium?.copyWith(
                      color: mc.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Divider(color: mc.divider, height: 1),
                  const SizedBox(height: AppSpacing.md),
                ],
                Text(
                  'Zona de risco · Exclusão de conta (LGPD)',
                  style: context.mcText.titleSmall?.copyWith(
                    color: mc.dangerText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Você tem 15 dias para recuperar a conta. Depois disso, apaga '
                  'permanentemente sua conta no Firebase e remove todos '
                  'os dados salvos neste aparelho.',
                  style: context.mcText.bodySmall?.copyWith(
                    color: mc.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: mc.dangerBg,
                    foregroundColor: mc.dangerText,
                    side: BorderSide(color: mc.dangerBorder, width: 1.2),
                    minimumSize: const Size.fromHeight(
                      AppSpacing.minTouchTarget,
                    ),
                    textStyle: context.mcText.labelLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  onPressed:
                      authState.isBusy ? null : () => _handleDeleteAccount(user),
                  icon: AppIcon(
                    AppIconName.alertTriangle,
                    size: 16,
                    color: mc.dangerText,
                  ),
                  label: const Text('Excluir minha conta'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
