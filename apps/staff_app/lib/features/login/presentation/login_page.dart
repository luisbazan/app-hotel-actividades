import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../injection.dart';
import '../../../main.dart';
import '../../checkin/presentation/checkin_widgets.dart';
import 'login_cubit.dart';

/// Dominio de las cuentas del equipo: «paula.recepcion» entra como
/// paula.recepcion@viravira.cl; un correo completo se usa tal cual.
const staffEmailDomain = String.fromEnvironment(
  'STAFF_EMAIL_DOMAIN',
  defaultValue: 'viravira.cl',
);

String staffEmailFor(String user) {
  final u = user.trim().toLowerCase();
  return u.contains('@') ? u : '$u@$staffEmailDomain';
}

/// RF-S1: login staff (recepción, coordinador, guía, administración).
/// Textos en español — herramienta interna del hotel.
class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => LoginCubit(getIt(), getIt()),
    child: const _LoginView(),
  );
}

class _LoginView extends StatefulWidget {
  const _LoginView();

  @override
  State<_LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<_LoginView> {
  final _user = TextEditingController();
  final _password = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _obscure = true;

  @override
  void dispose() {
    _user.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return BlocConsumer<LoginCubit, LoginState>(
      listener: (context, state) {
        if (state is LoginSuccess) {
          context.go(StaffApp.homeOf(state.user));
        }
      },
      builder: (context, state) {
        final loading = state is LoginLoading;
        return Scaffold(
          body: SafeArea(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(
                        VvSpacing.lg,
                        VvSpacing.lg,
                        VvSpacing.lg,
                        VvSpacing.lg,
                      ),
                      children: [
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: BrandMark(),
                        ),
                        const SizedBox(height: 56),
                        Text(
                          'Ingresa con tu cuenta',
                          style: t.headlineSmall?.copyWith(fontSize: 28),
                        ),
                        const SizedBox(height: VvSpacing.xs),
                        Text(
                          'Tu rol (recepción o guía) viene de tu cuenta: no '
                          'tienes que elegirlo.',
                          style: t.bodySmall,
                        ),
                        const SizedBox(height: VvSpacing.lg),
                        const _FieldLabel('Usuario'),
                        TextFormField(
                          controller: _user,
                          keyboardType: TextInputType.emailAddress,
                          autocorrect: false,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            hintText: 'nombre.apellido',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Ingresa tu usuario'
                              : null,
                        ),
                        const SizedBox(height: VvSpacing.md),
                        const _FieldLabel('Contraseña'),
                        TextFormField(
                          controller: _password,
                          obscureText: _obscure,
                          decoration: InputDecoration(
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              tooltip: _obscure
                                  ? 'Mostrar contraseña'
                                  : 'Ocultar contraseña',
                              icon: Icon(
                                _obscure
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              onPressed: () =>
                                  setState(() => _obscure = !_obscure),
                            ),
                          ),
                          validator: (v) => (v == null || v.isEmpty)
                              ? 'Ingresa tu contraseña'
                              : null,
                          onFieldSubmitted: loading
                              ? null
                              : (_) => _submit(context),
                        ),
                        if (state is LoginFailure) ...[
                          const SizedBox(height: VvSpacing.md),
                          Text(
                            _message(state.failure),
                            style: t.bodyMedium?.copyWith(
                              color: VvColors.error,
                            ),
                          ),
                        ],
                        const SizedBox(height: VvSpacing.lg),
                        const CheckInNote(
                          icon: Icons.download_outlined,
                          text:
                              'Sin señal puedes entrar si ya usaste este '
                              'teléfono. Los cambios se sincronizan al volver '
                              'al wifi del lodge.',
                        ),
                      ],
                    ),
                  ),
                  DecoratedBox(
                    decoration: const BoxDecoration(
                      border: Border(
                        top: BorderSide(color: VvColors.surfaceMuted),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        VvSpacing.lg,
                        VvSpacing.md,
                        VvSpacing.lg,
                        VvSpacing.md,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              onPressed: loading
                                  ? null
                                  : () => _submit(context),
                              child: loading
                                  ? const SizedBox.square(
                                      dimension: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text('Ingresar'),
                            ),
                          ),
                          const SizedBox(height: VvSpacing.sm),
                          Text(
                            '¿Olvidaste tu contraseña? Pide un reinicio a '
                            'gerencia.',
                            style: t.bodySmall,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _submit(BuildContext context) {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<LoginCubit>().submit(
      staffEmailFor(_user.text),
      _password.text,
    );
  }

  String _message(Failure f) => switch (f) {
    UnauthorizedFailure(:final message)
        when message?.contains('rol') ?? false =>
      'La cuenta existe pero no tiene rol de equipo '
          'asignado — pide a administración que la vincule.',
    UnauthorizedFailure() => 'Usuario o contraseña incorrectos.',
    NetworkFailure() => 'Sin conexión — revisa tu red e inténtalo de nuevo.',
    _ => 'No se pudo iniciar sesión. Inténtalo de nuevo.',
  };
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: VvSpacing.sm),
    child: Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.bodySmall?.copyWith(color: VvColors.textMuted),
    ),
  );
}
