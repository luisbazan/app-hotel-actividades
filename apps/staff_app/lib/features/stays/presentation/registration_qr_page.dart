import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../injection.dart';
import '../../checkin/presentation/access_pages.dart';
import '../../checkin/presentation/checkin_widgets.dart';

/// Estadía para la vista 0.6; [guestId] preselecciona a un huésped.
final class GuestQrArgs {
  const GuestQrArgs(this.stay, {this.guestId, this.checkInFlow = false});

  final Stay stay;
  final String? guestId;

  /// Viene de «¿Cómo entregamos el acceso?»: al final cierra el check-in.
  final bool checkInFlow;
}

/// Estado 0.6: huésped seleccionado y los QR ya emitidos por persona.
final class GuestQrState {
  const GuestQrState({
    required this.guestId,
    this.tokens = const {},
    this.loading = false,
    this.error,
  });

  final String guestId;
  final Map<String, LinkToken> tokens;
  final bool loading;
  final String? error;

  LinkToken? get token => tokens[guestId];
}

/// Emite un QR por huésped (token ligado a su [Guest.id]) — así la app
/// sabe quién la usa y recepción ve quién falta por vincular.
class GuestQrCubit extends Cubit<GuestQrState> {
  GuestQrCubit(this._generate, this._holder, this.stay, String guestId)
    : super(GuestQrState(guestId: guestId));

  final GenerateLinkToken _generate;
  final StaffSessionHolder _holder;
  final Stay stay;

  Future<void> select(String guestId) async {
    emit(GuestQrState(guestId: guestId, tokens: state.tokens));
    if (state.tokens.containsKey(guestId)) return;
    emit(GuestQrState(guestId: guestId, tokens: state.tokens, loading: true));
    final r = await _generate(
      stay.id,
      _holder.user?.uid ?? '',
      guestId: guestId,
    );
    if (state.guestId != guestId) return;
    emit(switch (r) {
      Ok(:final value) => GuestQrState(
        guestId: guestId,
        tokens: {...state.tokens, guestId: value},
      ),
      Err(:final failure) => GuestQrState(
        guestId: guestId,
        tokens: state.tokens,
        error: 'No se pudo generar el QR (${failure.runtimeType})',
      ),
    });
  }
}

/// Tramo 0 · 0.6 — un QR por huésped (RF-S4). Cada persona lo escanea
/// con su app → Tramo 1. Token opaco, de un solo uso y con expiración.
class RegistrationQrPage extends StatelessWidget {
  const RegistrationQrPage({super.key, required this.args});

  final GuestQrArgs args;

  @override
  Widget build(BuildContext context) {
    final stay = args.stay;
    final first = args.guestId ??
        stay.allGuests
            .firstWhere((g) => !stay.isLinked(g.id), orElse: () => stay.guest)
            .id;
    return BlocProvider(
      create: (_) => GuestQrCubit(getIt(), getIt(), stay, first)..select(first),
      child: BlocBuilder<GuestQrCubit, GuestQrState>(
        builder: (context, state) {
          final guest = stay.guestById(state.guestId) ?? stay.guest;
          return _GuestQrView(
            stay: stay,
            guest: guest,
            state: state,
            checkInFlow: args.checkInFlow,
          );
        },
      ),
    );
  }
}

class _GuestQrView extends StatelessWidget {
  const _GuestQrView({
    required this.stay,
    required this.guest,
    required this.state,
    required this.checkInFlow,
  });

  final Stay stay;
  final Guest guest;
  final GuestQrState state;
  final bool checkInFlow;

  Stay get _stay => stay;
  LinkToken get _token => state.token!;

  Future<void> _sendEmail(BuildContext context) async {
    final uri = Uri(
      scheme: 'mailto',
      path: guest.email ?? _stay.guest.email ?? '',
      query: _encode({
        'subject': 'Tu itinerario en Vira Vira',
        'body': 'Hola ${guest.firstName},\n\n'
            'Abre la app de Vira Vira e ingresa este código para ver tu '
            'itinerario: ${_token.token}\n\n'
            'Válido hasta ${_fmt(_token.expiresAt)} y de un solo uso.',
      }),
    );
    final ok = await launchUrl(uri);
    if (!ok && context.mounted) {
      await Clipboard.setData(ClipboardData(text: _token.token));
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Sin app de correo: código copiado')));
    }
  }

  static String _encode(Map<String, String> params) => params.entries
      .map((e) =>
          '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
      .join('&');

  static String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/'
      '${d.month.toString().padLeft(2, '0')} '
      '${d.hour.toString().padLeft(2, '0')}:'
      '${d.minute.toString().padLeft(2, '0')}';

  Guest? get _next {
    final all = _stay.allGuests;
    final i = all.indexWhere((g) => g.id == guest.id);
    return i >= 0 && i < all.length - 1 ? all[i + 1] : null;
  }

  void _finish(BuildContext context) {
    final next = _next;
    if (next != null) {
      context.read<GuestQrCubit>().select(next.id);
    } else if (checkInFlow) {
      context.pushReplacement(
        '/stays/${_stay.id}/done',
        extra: CheckInDoneArgs(_stay, room: false),
      );
    } else {
      Navigator.of(context).maybePop();
    }
  }

  String _status(Guest g) {
    if (g.id == guest.id) return 'QR en pantalla';
    if (state.tokens.containsKey(g.id) || _stay.isLinked(g.id)) {
      return 'QR listo ✓';
    }
    return 'Pendiente';
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final guests = _stay.allGuests;
    final index = guests.indexWhere((g) => g.id == guest.id) + 1;
    final room = _stay.roomNumber;
    final hasRoom = room != null && room.isNotEmpty;
    final next = _next;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CheckInHeader(
              title: guests.length > 1
                  ? 'QR personal · $index de ${guests.length}'
                  : 'QR personal',
            ),
            Expanded(
              child: ListView(
                padding:
                    const EdgeInsets.symmetric(horizontal: VvSpacing.lg),
                children: [
                  if (guests.length > 1) ...[
                    Container(
                      padding: const EdgeInsets.all(VvSpacing.xs),
                      decoration: BoxDecoration(
                        color: VvColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(VvRadii.field),
                      ),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final g in guests)
                              GestureDetector(
                                onTap: () =>
                                    context.read<GuestQrCubit>().select(g.id),
                                child: Container(
                                  constraints:
                                      const BoxConstraints(minWidth: 110),
                                  padding: const EdgeInsets.all(VvSpacing.sm),
                                  decoration: BoxDecoration(
                                    color: g.id == guest.id
                                        ? VvColors.surface
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(
                                        VvRadii.field - 4),
                                  ),
                                  child: Row(
                                    children: [
                                      GuestAvatar(g.fullName, size: 28),
                                      const SizedBox(width: VvSpacing.sm),
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(g.firstName,
                                              style: t.labelMedium),
                                          Text(_status(g),
                                              style: t.bodySmall
                                                  ?.copyWith(fontSize: 11)),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: VvSpacing.md),
                  ],
                  Text(guest.fullName, style: t.headlineSmall),
                  const SizedBox(height: VvSpacing.xs),
                  Text(
                    'Código personal: la app se abre directo con el plan y '
                    'la información de ${guest.firstName}.',
                    style: t.bodySmall,
                  ),
                  if (_stay.isLinked(guest.id))
                    Text('Ya usa la app — un QR nuevo vincula otro teléfono.',
                        style: t.bodySmall),
                  const SizedBox(height: VvSpacing.md),
                  GestureDetector(
                    onTap: state.token == null
                        ? null
                        : () => showFullScreenQr(
                              context,
                              token: _token.token,
                              title: guest.fullName,
                              body: 'Abre la cámara del teléfono y apunta '
                                  'al código.',
                              doneLabel: next != null
                                  ? 'Siguiente: QR de ${next.firstName}'
                                  : 'Listo, ya lo escaneó',
                              onDone: () => _finish(context),
                            ),
                    child: Container(
                      padding: const EdgeInsets.all(VvSpacing.lg),
                      decoration: BoxDecoration(
                        color: VvColors.surface,
                        borderRadius:
                            BorderRadius.circular(VvRadii.cardLarge),
                        border: Border.all(color: VvColors.border),
                      ),
                      child: Center(
                        child: state.token != null
                            ? QrImageView(data: _token.token, size: 220)
                            : SizedBox(
                                height: 220,
                                child: Center(
                                  child: state.loading
                                      ? const CircularProgressIndicator()
                                      : Text(state.error ?? ''),
                                ),
                              ),
                      ),
                    ),
                  ),
                  if (hasRoom) ...[
                    const SizedBox(height: VvSpacing.md),
                    CheckInNote(
                      tone: NoteTone.success,
                      icon: Icons.tablet_mac_outlined,
                      text: guests.length > 1
                          ? 'También enviamos los ${guests.length} códigos a '
                              'la tablet de la habitación $room.'
                          : 'También lo enviamos a la tablet de la '
                              'habitación $room.',
                    ),
                  ],
                  if (state.token != null) ...[
                    const SizedBox(height: VvSpacing.sm),
                    Center(
                      child: SelectableText(
                        _token.token,
                        style: t.bodySmall?.copyWith(
                            fontFamily: 'monospace', letterSpacing: 1),
                      ),
                    ),
                    Center(
                      child: TextButton(
                        onPressed: () => _sendEmail(context),
                        child: const Text('Enviar link por email'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            CheckInBottomBar(
              label: next != null
                  ? 'Siguiente: QR de ${next.firstName}'
                  : checkInFlow
                      ? 'Terminar check-in'
                      : 'Listo',
              onPressed: state.token == null ? null : () => _finish(context),
            ),
          ],
        ),
      ),
    );
  }
}
