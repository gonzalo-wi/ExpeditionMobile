import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/date_utils.dart';
import '../../data/models/reparto.dart';
import '../../providers/repartos_provider.dart';
import '../../widgets/reparto_card.dart';
import 'reparto_detail_screen.dart';

class RepartosListScreen extends ConsumerStatefulWidget {
  const RepartosListScreen({super.key});

  @override
  ConsumerState<RepartosListScreen> createState() => _RepartosListScreenState();
}

class _RepartosListScreenState extends ConsumerState<RepartosListScreen>
    with SingleTickerProviderStateMixin {
  final _filtroController = TextEditingController();
  late final AnimationController _staggerController;

  @override
  void initState() {
    super.initState();
    _staggerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();
  }

  @override
  void dispose() {
    _filtroController.dispose();
    _staggerController.dispose();
    super.dispose();
  }

  Future<void> _seleccionarFecha() async {
    final fechaActual = ref.read(fechaSeleccionadaProvider);
    final fecha = await showDatePicker(
      context: context,
      initialDate: fechaActual,
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 30)),
      locale: const Locale('es', 'AR'),
    );
    if (fecha != null) {
      ref.read(fechaSeleccionadaProvider.notifier).state = fecha;
    }
  }

  void _onToggleChanged(bool verCargados) {
    ref.read(verCargadosProvider.notifier).state = verCargados;
    _staggerController.reset();
    _staggerController.forward();
  }

  @override
  Widget build(BuildContext context) {
    final fecha = ref.watch(fechaSeleccionadaProvider);
    final repartosAsync = ref.watch(repartosFiltradosProvider);
    final verCargados = ref.watch(verCargadosProvider);

    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          // ── Sliver AppBar ──────────────────────────────────
          SliverAppBar(
            expandedHeight: 120,
            floating: true,
            snap: true,
            pinned: true,
            titleSpacing: 20,
            title: const Text('Carga de Dispensers'),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh_rounded),
                onPressed: () {
                  ref.invalidate(repartosDelDiaProvider);
                  ref.invalidate(repartosCargadosProvider);
                  _staggerController.reset();
                  _staggerController.forward();
                },
                tooltip: 'Actualizar',
              ),
              const SizedBox(width: 4),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AppTheme.primaryDark,
                      AppTheme.primary,
                    ],
                  ),
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(16),
                  ),
                ),
              ),
            ),
          ),
        ],
        body: Column(
          children: [
            // ── Controls panel ─────────────────────────────────
            _ControlsPanel(
              fecha: fecha,
              verCargados: verCargados,
              filtroController: _filtroController,
              onSeleccionarFecha: _seleccionarFecha,
              onToggle: _onToggleChanged,
              onFiltroChanged: (value) {
                ref.read(filtroRepartoProvider.notifier).state = value;
                setState(() {});
              },
              onFiltroCleared: () {
                _filtroController.clear();
                ref.read(filtroRepartoProvider.notifier).state = '';
                setState(() {});
              },
            ),

            // ── Content ────────────────────────────────────────
            Expanded(
              child: repartosAsync.when(
                data: (repartos) {
                  if (repartos.isEmpty) {
                    return _EmptyState(
                      hayFiltro: ref.read(filtroRepartoProvider).isNotEmpty,
                      verCargados: verCargados,
                    );
                  }

                  return RefreshIndicator(
                    color: AppTheme.primary,
                    onRefresh: () async {
                      if (ref.read(verCargadosProvider)) {
                        ref.invalidate(repartosCargadosProvider);
                        await ref.read(repartosCargadosProvider.future);
                      } else {
                        ref.invalidate(repartosDelDiaProvider);
                        await ref.read(repartosDelDiaProvider.future);
                      }
                      _staggerController.reset();
                      _staggerController.forward();
                    },
                    child: ListView.builder(
                      padding: const EdgeInsets.only(top: 4, bottom: 100),
                      itemCount: repartos.length + 1,
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return _ResumenHeader(
                            repartos: repartos,
                            verCargados: verCargados,
                          );
                        }
                        final i = index - 1;
                        final reparto = repartos[i];

                        // Staggered fade + slide for each card
                        final delay = (i * 0.1).clamp(0.0, 0.6);
                        final animation = CurvedAnimation(
                          parent: _staggerController,
                          curve: Interval(delay, (delay + 0.4).clamp(0.0, 1.0),
                              curve: Curves.easeOutCubic),
                        );

                        return FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.15),
                              end: Offset.zero,
                            ).animate(animation),
                            child: RepartoCard(
                              reparto: reparto,
                              onTap: () => _abrirDetalle(reparto),
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
                loading: () => _SkeletonList(),
                error: (error, _) => _ErrorState(
                  error: error,
                  onRetry: () {
                    ref.invalidate(repartosDelDiaProvider);
                    ref.invalidate(repartosCargadosProvider);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _abrirDetalle(Reparto reparto) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RepartoDetailScreen(reparto: reparto),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// ── Controls Panel ─────────────────────────────────────────────────
// ═══════════════════════════════════════════════════════════════════

class _ControlsPanel extends StatelessWidget {
  final DateTime fecha;
  final bool verCargados;
  final TextEditingController filtroController;
  final VoidCallback onSeleccionarFecha;
  final ValueChanged<bool> onToggle;
  final ValueChanged<String> onFiltroChanged;
  final VoidCallback onFiltroCleared;

  const _ControlsPanel({
    required this.fecha,
    required this.verCargados,
    required this.filtroController,
    required this.onSeleccionarFecha,
    required this.onToggle,
    required this.onFiltroChanged,
    required this.onFiltroCleared,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final diaCapitalizado =
        DateFormat('EEEE', 'es').format(fecha).replaceRange(0, 1, DateFormat('EEEE', 'es').format(fecha)[0].toUpperCase());

    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.surfaceContainer,
        border: Border(
          bottom: BorderSide(color: AppTheme.outlineVariant),
        ),
      ),
      child: Column(
        children: [
          // Date selector
          InkWell(
            onTap: onSeleccionarFecha,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 16, 12),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    ),
                    child: const Icon(
                      Icons.calendar_today_rounded,
                      color: AppTheme.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppDateUtils.formatearFecha(fecha),
                          style: tt.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          diaCapitalizado,
                          style: tt.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.unfold_more_rounded,
                    color: AppTheme.textTertiary,
                    size: 22,
                  ),
                ],
              ),
            ),
          ),

          // Toggle
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                    value: false,
                    label: Text('Pendientes'),
                    icon: Icon(Icons.pending_actions_rounded, size: 18),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text('Cargados'),
                    icon: Icon(Icons.check_circle_outline_rounded, size: 18),
                  ),
                ],
                selected: {verCargados},
                onSelectionChanged: (s) => onToggle(s.first),
                showSelectedIcon: false,
                style: ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  side: WidgetStatePropertyAll(
                    BorderSide(color: AppTheme.outline),
                  ),
                  shape: WidgetStatePropertyAll(
                    RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    ),
                  ),
                  textStyle: WidgetStatePropertyAll(
                    tt.labelLarge!.copyWith(fontSize: 13),
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Search
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: TextField(
              controller: filtroController,
              keyboardType: TextInputType.number,
              style: const TextStyle(fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Buscar por Nº de reparto',
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppTheme.textTertiary,
                  size: 20,
                ),
                suffixIcon: filtroController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: onFiltroCleared,
                        color: AppTheme.textTertiary,
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 10),
                isDense: true,
              ),
              onChanged: onFiltroChanged,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// ── Summary Header ─────────────────────────────────────────────────
// ═══════════════════════════════════════════════════════════════════

class _ResumenHeader extends StatelessWidget {
  final List<Reparto> repartos;
  final bool verCargados;

  const _ResumenHeader({required this.repartos, this.verCargados = false});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final totalDispensers =
        repartos.fold<int>(0, (sum, r) => sum + r.totalRequerido);
    final completos =
        repartos.where((r) => r.estadoCarga == EstadoCarga.completo).length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
      child: Row(
        children: [
          // Count badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(AppTheme.radiusFull),
            ),
            child: Text(
              '${repartos.length} reparto${repartos.length == 1 ? '' : 's'}',
              style: tt.labelMedium!.copyWith(
                color: AppTheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '$totalDispensers dispensers',
            style: tt.bodySmall,
          ),
          const Spacer(),
          if (completos > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.successContainer,
                borderRadius: BorderRadius.circular(AppTheme.radiusFull),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.check_circle_rounded,
                      size: 13, color: AppTheme.success),
                  const SizedBox(width: 4),
                  Text(
                    '$completos/${repartos.length}',
                    style: tt.labelSmall!.copyWith(
                      color: AppTheme.success,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// ── Skeleton Loading ───────────────────────────────────────────────
// ═══════════════════════════════════════════════════════════════════

class _SkeletonList extends StatefulWidget {
  @override
  State<_SkeletonList> createState() => _SkeletonListState();
}

class _SkeletonListState extends State<_SkeletonList>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmerController;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _shimmerController,
      builder: (context, _) {
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          itemCount: 5,
          itemBuilder: (_, index) {
            final opacity =
                (0.3 + 0.4 * (1 + (_shimmerController.value * 2 * 3.14159).abs()).clamp(0.0, 1.0) / 2)
                    .clamp(0.3, 0.7);
            return Opacity(
              opacity: opacity,
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  border: Border.all(color: AppTheme.outlineVariant),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 80,
                          height: 28,
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceDim,
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusSm),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          width: 70,
                          height: 24,
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceDim,
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusFull),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      width: 160,
                      height: 14,
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceDim,
                        borderRadius:
                            BorderRadius.circular(AppTheme.radiusSm),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceDim,
                        borderRadius:
                            BorderRadius.circular(AppTheme.radiusSm),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// ── Empty State ────────────────────────────────────────────────────
// ═══════════════════════════════════════════════════════════════════

class _EmptyState extends StatelessWidget {
  final bool hayFiltro;
  final bool verCargados;

  const _EmptyState({required this.hayFiltro, this.verCargados = false});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final (icon, title, subtitle) = hayFiltro
        ? (
            Icons.search_off_rounded,
            'Sin resultados',
            'No hay repartos que coincidan con tu búsqueda'
          )
        : verCargados
            ? (
                Icons.check_circle_outline_rounded,
                'Sin cargas',
                'No hay repartos cargados para esta fecha'
              )
            : (
                Icons.local_shipping_outlined,
                'Sin repartos',
                'No hay repartos pendientes para esta fecha'
              );

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppTheme.surfaceContainerHigh,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 36, color: AppTheme.textTertiary),
            ),
            const SizedBox(height: 20),
            Text(title, style: tt.titleMedium),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: tt.bodyMedium!.copyWith(color: AppTheme.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// ── Error State ────────────────────────────────────────────────────
// ═══════════════════════════════════════════════════════════════════

class _ErrorState extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;

  const _ErrorState({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppTheme.errorContainer,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.cloud_off_rounded,
                  size: 36, color: AppTheme.error),
            ),
            const SizedBox(height: 20),
            Text('Error de conexión', style: tt.titleMedium),
            const SizedBox(height: 8),
            Text(
              error.toString(),
              textAlign: TextAlign.center,
              style: tt.bodySmall,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: 160,
              child: ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Reintentar'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
