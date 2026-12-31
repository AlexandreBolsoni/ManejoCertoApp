import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/config/app_env.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/input_sanitizer.dart';
import '../../../../shared/widgets/widgets.dart';
import '../auth_controller.dart';

const String _googleLogoSvg = '''
<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">
  <path d="M12 10.2v3.9h5.4c-.2 1.2-.9 2.3-2 3l3.2 2.5c1.9-1.7 3-4.3 3-7.3 0-.7-.1-1.4-.2-2.1H12z" fill="#4285F4"/>
  <path d="M12 22c2.7 0 5-.9 6.6-2.4l-3.2-2.5c-.9.6-2 1-3.4 1-2.6 0-4.8-1.8-5.6-4.2H3.1v2.6C4.7 19.8 8.1 22 12 22z" fill="#34A853"/>
  <path d="M6.4 13.9c-.2-.6-.3-1.2-.3-1.9s.1-1.3.3-1.9V7.5H3.1C2.4 8.9 2 10.4 2 12s.4 3.1 1.1 4.5l3.3-2.6z" fill="#FBBC05"/>
  <path d="M12 5.9c1.5 0 2.8.5 3.8 1.5l2.8-2.8C16.9 3 14.7 2 12 2 8.1 2 4.7 4.2 3.1 7.5l3.3 2.6c.8-2.4 3-4.2 5.6-4.2z" fill="#EA4335"/>
</svg>
''';

/// Cartao de autenticacao e cadastro redesenhado com simetria rigorosa:
/// - Ritmo vertical de 8pt e rotulos externos uniformes acima de TODOS os campos;
/// - Alternador segmentado 50/50 (`Entrar` | `Criar conta`);
/// - Contraste alto e acessivel para telas de 360dp ate 2.0x textScaler.
class AuthFormCard extends ConsumerStatefulWidget {
  const AuthFormCard({
    super.key,
    this.initialMode = AuthFormMode.login,
    this.onAuthenticated,
    this.onContinueAsGuest,
    this.onOpenWebHome,
    this.isOffline = false,
  });

  final AuthFormMode initialMode;
  final VoidCallback? onAuthenticated;
  final VoidCallback? onContinueAsGuest;
  final VoidCallback? onOpenWebHome;
  final bool isOffline;

  @override
  ConsumerState<AuthFormCard> createState() => _AuthFormCardState();
}

class _AuthFormCardState extends ConsumerState<AuthFormCard> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  late AuthFormMode _mode;
  bool _showPassword = false;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
  }

  @override
  void didUpdateWidget(covariant AuthFormCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialMode != widget.initialMode) {
      _mode = widget.initialMode;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _switchMode(AuthFormMode next) {
    if (_mode == next) return;
    setState(() {
      _mode = next;
      _showPassword = false;
    });
    ref.read(authSessionProvider.notifier).clearFeedback();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    final notifier = ref.read(authSessionProvider.notifier);

    final ok = switch (_mode) {
      AuthFormMode.login => await notifier.signInWithEmail(
          _emailCtrl.text,
          _passwordCtrl.text,
        ),
      AuthFormMode.register => await notifier.registerWithEmail(
          name: _nameCtrl.text,
          email: _emailCtrl.text,
          password: _passwordCtrl.text,
          confirmPassword: _confirmCtrl.text,
        ),
      AuthFormMode.reset => await notifier.sendPasswordReset(_emailCtrl.text),
    };

    if (ok && mounted && _mode != AuthFormMode.reset) {
      widget.onAuthenticated?.call();
    }
  }

  Future<void> _googleSignIn() async {
    FocusScope.of(context).unfocus();
    final ok = await ref.read(authSessionProvider.notifier).signInWithGoogle();
    if (ok && mounted) {
      widget.onAuthenticated?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final authState = ref.watch(authSessionProvider);
    final busy = authState.isBusy;

    if (authState.isLoading) {
      return const AppSkeletonCard(lines: 5);
    }

    final title = switch (_mode) {
      AuthFormMode.reset => 'Recuperar senha',
      AuthFormMode.register => 'Crie sua conta gratuita',
      AuthFormMode.login => 'Acesse sua propriedade',
    };
    final subtitle = switch (_mode) {
      AuthFormMode.reset =>
        'Digite o e-mail cadastrado para receber o link de redefinição.',
      AuthFormMode.register =>
        'Salve suas áreas, culturas e alertas sincronizados com segurança.',
      AuthFormMode.login =>
        'Entre com Google, e-mail ou continue como visitante.',
    };

    return AppCard(
      highlighted: false,
      borderRadius: BorderRadius.circular(24),
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: context.mcText.headlineSmall?.copyWith(
                color: mc.textPrimary,
                fontWeight: FontWeight.w800,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: context.mcText.bodyMedium?.copyWith(
                color: mc.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            if (!AppEnv.isFirebaseConfigured) ...[
              const SizedBox(height: 14),
              const _FeedbackBanner(
                isError: false,
                isWarning: true,
                message:
                    'Firebase ainda não configurado neste build. Você pode navegar como visitante.',
              ),
            ],
            if (widget.isOffline) ...[
              const SizedBox(height: 12),
              const _FeedbackBanner(
                isError: false,
                isWarning: true,
                message:
                    'Sem conexão com a internet. Login e cadastro exigem rede.',
              ),
            ],
            const SizedBox(height: 18),
            if (_mode != AuthFormMode.reset) ...[
              _AuthTabsSwitch(
                mode: _mode,
                onChanged: busy ? null : _switchMode,
              ),
              const SizedBox(height: 16),
            ],
            if (authState.errorMessage != null) ...[
              _FeedbackBanner(
                isError: true,
                message: authState.errorMessage!,
              ),
              const SizedBox(height: 14),
            ],
            if (authState.successMessage != null) ...[
              _FeedbackBanner(
                isError: false,
                message: authState.successMessage!,
              ),
              const SizedBox(height: 14),
            ],
            if (_mode != AuthFormMode.reset) ...[
              _GoogleAuthButton(
                label: _mode == AuthFormMode.login
                    ? 'Continuar com Google'
                    : 'Cadastrar com Google',
                enabled: !busy && !widget.isOffline,
                onPressed: _googleSignIn,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: Divider(color: mc.divider, height: 1)),
                  Flexible(
                    flex: 3,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text(
                        'ou com e-mail',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: context.mcText.labelSmall?.copyWith(
                          color: mc.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  Expanded(child: Divider(color: mc.divider, height: 1)),
                ],
              ),
              const SizedBox(height: 16),
            ],
            if (_mode == AuthFormMode.register) ...[
              const _UniformFieldLabel(label: 'Nome completo'),
              const SizedBox(height: 6),
              TextFormField(
                controller: _nameCtrl,
                enabled: !busy,
                autofillHints: const [AutofillHints.name],
                textInputAction: TextInputAction.next,
                decoration: _inputDecoration(
                  context,
                  hint: 'Ex.: João Silva',
                  prefixIcon: AppIconName.user,
                ),
                validator: (value) {
                  if ((value ?? '').trim().isEmpty) {
                    return 'Informe seu nome completo.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
            ],
            const _UniformFieldLabel(label: 'E-mail'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _emailCtrl,
              enabled: !busy,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              autofillHints: const [AutofillHints.email],
              textInputAction: _mode == AuthFormMode.reset
                  ? TextInputAction.done
                  : TextInputAction.next,
              onFieldSubmitted: (_) {
                if (_mode == AuthFormMode.reset) _submit();
              },
              decoration: _inputDecoration(
                context,
                hint: 'voce@fazenda.com.br',
                prefixMaterialIcon: Icons.mail_outline_rounded,
              ),
              validator: (value) {
                final v = (value ?? '').trim();
                if (v.isEmpty || !v.contains('@') || !v.contains('.')) {
                  return 'Informe um endereço de e-mail válido.';
                }
                return null;
              },
            ),
            if (_mode != AuthFormMode.reset) ...[
              const SizedBox(height: 14),
              _UniformFieldLabel(
                label: 'Senha',
                trailing: _mode == AuthFormMode.login
                    ? TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: const Size(0, 32),
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed:
                            busy ? null : () => _switchMode(AuthFormMode.reset),
                        child: Text(
                          'Esqueci minha senha',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.mcText.labelSmall?.copyWith(
                            color: mc.brandSoftText,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      )
                    : null,
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _passwordCtrl,
                enabled: !busy,
                obscureText: !_showPassword,
                autofillHints: [
                  _mode == AuthFormMode.login
                      ? AutofillHints.password
                      : AutofillHints.newPassword,
                ],
                textInputAction: _mode == AuthFormMode.login
                    ? TextInputAction.done
                    : TextInputAction.next,
                onFieldSubmitted: (_) {
                  if (_mode == AuthFormMode.login) _submit();
                },
                decoration: _inputDecoration(
                  context,
                  hint: _mode == AuthFormMode.login
                      ? 'Sua senha'
                      : 'Mínimo de ${InputSanitizer.minPasswordLength} caracteres',
                  prefixIcon: AppIconName.shield,
                  suffixIcon: IconButton(
                    tooltip: _showPassword ? 'Ocultar senha' : 'Mostrar senha',
                    onPressed: () =>
                        setState(() => _showPassword = !_showPassword),
                    icon: AppIcon(
                      AppIconName.eye,
                      size: 18,
                      color: _showPassword ? mc.brandPrimary : mc.textMuted,
                    ),
                  ),
                ),
                validator: (value) {
                  if (_mode == AuthFormMode.login) {
                    return (value ?? '').isEmpty ? 'Digite sua senha.' : null;
                  }
                  return InputSanitizer.validatePasswordStrength(value ?? '');
                },
              ),
            ],
            if (_mode == AuthFormMode.register) ...[
              const SizedBox(height: 14),
              const _UniformFieldLabel(label: 'Confirmar senha'),
              const SizedBox(height: 6),
              TextFormField(
                controller: _confirmCtrl,
                enabled: !busy,
                obscureText: !_showPassword,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
                decoration: _inputDecoration(
                  context,
                  hint: 'Repita a senha acima',
                  prefixIcon: AppIconName.shield,
                ),
                validator: (value) {
                  if (value != _passwordCtrl.text) {
                    return 'As senhas não conferem.';
                  }
                  return null;
                },
              ),
            ],
            const SizedBox(height: 20),
            AppButton(
              label: busy
                  ? 'Processando...'
                  : switch (_mode) {
                      AuthFormMode.reset => 'Enviar link de recuperação',
                      AuthFormMode.login => 'Entrar na minha conta',
                      AuthFormMode.register => 'Criar conta grátis',
                    },
              loading: busy,
              expanded: true,
              onPressed: busy || widget.isOffline ? null : _submit,
            ),
            if (_mode == AuthFormMode.reset) ...[
              const SizedBox(height: 10),
              TextButton(
                onPressed: busy ? null : () => _switchMode(AuthFormMode.login),
                child: const Text('← Voltar para o login'),
              ),
            ],
            if (widget.onContinueAsGuest != null) ...[
              const SizedBox(height: 14),
              AppButton(
                label: 'Continuar como visitante',
                variant: AppButtonVariant.quiet,
                expanded: true,
                onPressed: widget.onContinueAsGuest,
              ),
            ],
            if (widget.onOpenWebHome != null) ...[
              const SizedBox(height: 4),
              Center(
                child: TextButton(
                  onPressed: widget.onOpenWebHome,
                  child: Text(
                    'Abrir versão web (${AppEnv.appDisplayName})',
                    style: context.mcText.labelSmall?.copyWith(
                      color: mc.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AppIcon(AppIconName.shield, size: 13, color: mc.textMuted),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Seus dados e áreas ficam protegidos na sua conta',
                    style: context.mcText.labelSmall?.copyWith(
                      color: mc.textMuted,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(
    BuildContext context, {
    required String hint,
    AppIconName? prefixIcon,
    IconData? prefixMaterialIcon,
    Widget? suffixIcon,
  }) {
    final mc = context.mcColors;
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: mc.inputBg,
      prefixIcon: prefixIcon != null
          ? Padding(
              padding: const EdgeInsets.all(13),
              child: AppIcon(prefixIcon, size: 18, color: mc.textMuted),
            )
          : (prefixMaterialIcon != null
              ? Icon(prefixMaterialIcon, size: 19, color: mc.textMuted)
              : null),
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: mc.borderSubtle),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: mc.borderSubtle),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: mc.brandPrimary, width: 1.5),
      ),
    );
  }
}

class _UniformFieldLabel extends StatelessWidget {
  const _UniformFieldLabel({
    required this.label,
    this.trailing,
  });

  final String label;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.mcText.labelMedium?.copyWith(
              color: mc.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (trailing != null) Flexible(flex: 2, child: trailing!),
      ],
    );
  }
}

class _AuthTabsSwitch extends StatelessWidget {
  const _AuthTabsSwitch({
    required this.mode,
    required this.onChanged,
  });

  final AuthFormMode mode;
  final ValueChanged<AuthFormMode>? onChanged;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    Widget tab(AuthFormMode target, String label) {
      final selected = mode == target;
      return Expanded(
        child: Semantics(
          button: true,
          selected: selected,
          child: InkWell(
            borderRadius: AppRadii.pillBorder,
            onTap: onChanged == null ? null : () => onChanged!(target),
            child: AnimatedContainer(
              duration: AppDurations.fast,
              constraints: const BoxConstraints(minHeight: 42),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? mc.brandPrimary : Colors.transparent,
                borderRadius: AppRadii.pillBorder,
              ),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.mcText.labelLarge?.copyWith(
                  color: selected ? mc.onBrand : mc.textSecondary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: mc.bgCardSubtle,
        borderRadius: AppRadii.pillBorder,
        border: Border.all(color: mc.borderSubtle),
      ),
      child: Row(
        children: [
          tab(AuthFormMode.login, 'Entrar'),
          const SizedBox(width: 4),
          tab(AuthFormMode.register, 'Criar conta'),
        ],
      ),
    );
  }
}

class _GoogleAuthButton extends StatelessWidget {
  const _GoogleAuthButton({
    required this.label,
    required this.enabled,
    required this.onPressed,
  });

  final String label;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          elevation: 0,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: enabled ? onPressed : null,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: context.isDarkMode
                      ? const Color(0x59FFFFFF)
                      : mc.borderHighlight,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SvgPicture.string(_googleLogoSvg, width: 18, height: 18),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.mcText.labelLarge?.copyWith(
                        color: const Color(0xFF1C2B1B),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FeedbackBanner extends StatelessWidget {
  const _FeedbackBanner({
    required this.isError,
    required this.message,
    this.isWarning = false,
  });

  final bool isError;
  final bool isWarning;
  final String message;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final (bg, border, fg, icon) = isError
        ? (
            mc.dangerBg,
            AppColors.statusDanger.withValues(alpha: 0.45),
            mc.dangerText,
            AppIconName.alertTriangle,
          )
        : (isWarning
            ? (
                mc.alertWarningBg,
                mc.alertWarningBorder.withValues(alpha: 0.65),
                mc.alertWarningText,
                AppIconName.wifi,
              )
            : (
                mc.brandSoftBg,
                mc.borderHighlight,
                mc.brandSoftText,
                AppIconName.check,
              ));

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: AppIcon(icon, size: 16, color: fg),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                message,
                style: context.mcText.bodySmall?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
