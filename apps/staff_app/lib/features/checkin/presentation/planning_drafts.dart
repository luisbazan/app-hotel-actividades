import 'package:core/core.dart';
import 'package:flutter/foundation.dart';

/// Avance de un guía cuya ficha otro tomó antes (mockup G.3): queda en
/// este teléfono hasta que lo envía a quien la tiene ahora.
final class PlanningDraft {
  const PlanningDraft({
    required this.stayId,
    required this.title,
    required this.ownerName,
    required this.group,
    required this.perGuest,
  });

  final String stayId;

  /// «Familia Miller».
  final String title;

  /// Guía que tiene la ficha ahora.
  final String ownerName;
  final GuestProfile group;
  final Map<String, GuestProfile> perGuest;
}

class PlanningDrafts {
  final _drafts = <String, PlanningDraft>{};

  /// Sube cuando una ficha cambia de paso o se completa → el inicio del
  /// guía se recarga aunque siga montado debajo.
  final changed = ValueNotifier<int>(0);

  void touch() => changed.value++;

  List<PlanningDraft> get all => _drafts.values.toList();

  void keep(PlanningDraft d) => _drafts[d.stayId] = d;

  void drop(String stayId) => _drafts.remove(stayId);
}
