import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../injection.dart';
import 'catalog_cubit.dart';

/// Etiquetas UI de las categorías de actividad.
const categoryLabels = {
  ActivityCategory.trekking: 'Trekking',
  ActivityCategory.equestrian: 'Cabalgata',
  ActivityCategory.water: 'Agua',
  ActivityCategory.bike: 'Bicicleta',
  ActivityCategory.winter: 'Invierno',
  ActivityCategory.air: 'Helicóptero',
  ActivityCategory.culture: 'Cultura',
  ActivityCategory.wellness: 'Bienestar',
  ActivityCategory.family: 'Familia',
};

/// RF-S5: catálogo del hotel — actividades y guías en dos pestañas.
class CatalogPage extends StatelessWidget {
  const CatalogPage({super.key});

  @override
  Widget build(BuildContext context) {
    final staff = getIt<StaffSessionHolder>().user;
    return BlocProvider(
      create: (_) => CatalogCubit(
          getIt(), getIt(), getIt(), getIt(), staff?.hotelId ?? 'vira-vira')
        ..load(),
      child: _CatalogView(staff: staff),
    );
  }
}

class _CatalogView extends StatelessWidget {
  const _CatalogView({required this.staff});

  final StaffUser? staff;

  bool get _canEdit => staff?.role == StaffRole.coordinator ||
      staff?.role == StaffRole.admin;

  bool get _canEditGuides => staff?.role == StaffRole.admin;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Catálogo'),
          bottom: const TabBar(tabs: [
            Tab(text: 'Actividades', icon: Icon(Icons.hiking)),
            Tab(text: 'Guías', icon: Icon(Icons.badge_outlined)),
          ]),
        ),
        body: BlocConsumer<CatalogCubit, CatalogState>(
          listener: (context, state) {
            if (state is CatalogReady && state.notice != null) {
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(state.notice!)));
            }
          },
          builder: (context, state) => switch (state) {
            CatalogLoading() => ListView(
                padding: const EdgeInsets.all(VvSpacing.md),
                children: const [VvSkeletonList(itemCount: 4)],
              ),
            CatalogFailure() => Center(
                child: Text('No se pudo cargar el catálogo.',
                    style: Theme.of(context).textTheme.bodyMedium)),
            CatalogReady() => TabBarView(children: [
                _ActivitiesTab(
                    activities: state.activities, canEdit: _canEdit),
                _GuidesTab(guides: state.guides, canEdit: _canEditGuides),
              ]),
          },
        ),
        floatingActionButton:
            BlocBuilder<CatalogCubit, CatalogState>(
          builder: (context, state) {
            if (state is! CatalogReady) return const SizedBox.shrink();
            return ListenableBuilder(
              listenable: DefaultTabController.of(context),
              builder: (context, _) {
                final tab = DefaultTabController.of(context).index;
                final can = tab == 0 ? _canEdit : _canEditGuides;
                if (!can) return const SizedBox.shrink();
                return FloatingActionButton.extended(
                  icon: const Icon(Icons.add),
                  label: Text(
                      tab == 0 ? 'Nueva actividad' : 'Nuevo guía'),
                  onPressed: () {
                    final cubit = context.read<CatalogCubit>();
                    context
                        .push(tab == 0
                            ? '/catalog/activity'
                            : '/catalog/guide')
                        .then((_) => cubit.load());
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _ActivitiesTab extends StatelessWidget {
  const _ActivitiesTab({required this.activities, required this.canEdit});

  final List<Activity> activities;
  final bool canEdit;

  @override
  Widget build(BuildContext context) {
    if (activities.isEmpty) {
      return Center(
        child: Text('Sin actividades cargadas.',
            style: Theme.of(context).textTheme.bodyMedium),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(VvSpacing.md),
      itemCount: activities.length,
      separatorBuilder: (_, _) => const SizedBox(height: VvSpacing.sm),
      itemBuilder: (context, i) {
        final a = activities[i];
        return Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: VvColors.accent.withValues(alpha: 0.15),
              child: const Icon(Icons.hiking, color: VvColors.accent),
            ),
            title: Text(a.name.of('es')),
            subtitle: Text(
                '${categoryLabels[a.category]} · ${a.durationMinutes} min${a.distanceKm == null ? '' : ' · ${a.distanceKm} km'}'),
            trailing: a.isActive
                ? null
                : const Icon(Icons.visibility_off_outlined),
            onTap: canEdit
                ? () {
                    final cubit = context.read<CatalogCubit>();
                    context
                        .push('/catalog/activity', extra: a)
                        .then((_) => cubit.load());
                  }
                : null,
          ),
        );
      },
    );
  }
}

class _GuidesTab extends StatelessWidget {
  const _GuidesTab({required this.guides, required this.canEdit});

  final List<Guide> guides;
  final bool canEdit;

  @override
  Widget build(BuildContext context) {
    if (guides.isEmpty) {
      return Center(
        child: Text('Sin guías registrados.',
            style: Theme.of(context).textTheme.bodyMedium),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(VvSpacing.md),
      itemCount: guides.length,
      separatorBuilder: (_, _) => const SizedBox(height: VvSpacing.sm),
      itemBuilder: (context, i) {
        final g = guides[i];
        return Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundImage:
                  g.photoUrl == null ? null : NetworkImage(g.photoUrl!),
              child: g.photoUrl == null
                  ? Text(g.displayName.isEmpty ? '?' : g.displayName[0])
                  : null,
            ),
            title: Text(g.displayName),
            subtitle: Text([
              if (g.specialty.isNotEmpty) g.specialty,
              if (g.yearsExperience != null) '${g.yearsExperience} años',
              if (g.languages.isNotEmpty) g.languages.join('/'),
            ].join(' · ')),
            onTap: canEdit
                ? () {
                    final cubit = context.read<CatalogCubit>();
                    context
                        .push('/catalog/guide', extra: g)
                        .then((_) => cubit.load());
                  }
                : null,
          ),
        );
      },
    );
  }
}
