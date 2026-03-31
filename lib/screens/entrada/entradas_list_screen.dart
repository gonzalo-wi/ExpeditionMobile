import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/entrada_reparto.dart';
import '../../../providers/entrada_provider.dart';
import 'entrada_detail_screen.dart';

class EntradasListScreen extends ConsumerStatefulWidget {
  const EntradasListScreen({super.key});

  @override
  ConsumerState<EntradasListScreen> createState() =>
      _EntradasListScreenState();
}

class _EntradasListScreenState extends ConsumerState<EntradasListScreen>
    with SingleTickerProviderStateMixin {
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
    _staggerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fecha = ref.watch(fechaEntradaProvider);
    final entradasAsync = ref.watch(entradasFiltradasProvider);
    final verConfirmadas = ref.watch(verEntradasConfirmadasProvider);

    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            expandedHeight: 120,
            floating: true,
            snap: true,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF00695C), Color(0xFF00897B)],
                  ),
                ),
              ),
              title: const Text(
                'Entrada de Dispensers',
                style: TextStyle(color: Colors.white),
              ),
              titlePadding:
                  const EdgeInsets.only(left: 52, bottom: 16),
            ),
            backgroundColor: const Color(0xFF00897B),
            iconTheme: const IconThemeData(color: Colors.white),
          ),
        ],
        body: Column(
          children: [
            _ControlsPanel(
              fecha: fecha,
              verConfirmadas: verConfirmadas,
              onFechaChanged: (d) =>
                  ref.read(fechaEntradaProvider.notifier).state = d,
              onToggle: (v) =>
                  ref.read(verEntradasConfirmadasProvider.notifier).state = v,
              onFiltroChanged: (v) =>
                  ref.read(filtroEntradaProvider.notifier).state = v,
            ),
            Expanded(
              child: entradasAsync.when(
                data: (entradas) {
                  if (entradas.isEmpty && !verConfirmadas) {
                    return const _EmptyState();
                  }
                  if (entradas.isEmpty && verConfirmadas) {
                    return const _EmptyConfirmadas();
                  }
                  _staggerController.forward(from: 0);
                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                    itemCount: entradas.length,
                    itemBuilder: (context, i) {
                      final delay = (i * 0.1).clamp(0.0, 0.6);
                      final animation = CurvedAnimation(
                        parent: _staggerController,
                        curve: Interval(delay, delay + 0.4,
                            curve: Curves.easeOutCubic),
                      );
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.15),
                            end: Offset.zero,
                          ).animate(animation),
                          child: _EntradaCard(
                            entrada: entradas[i],
                            onTap: () => _abrirDetalle(entradas[i]),
                          ),
                        ),
                      );
                    },
                  );
                },
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Error: $e')),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: verConfirmadas
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _crearNuevaEntrada(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Nueva Entrada'),
              backgroundColor: const Color(0xFF00897B),
            ),
    );
  }

  Future<void> _crearNuevaEntrada(BuildContext context) async {
    final nroRto = await _mostrarDialogoNroReparto(context);
    if (nroRto == null || !mounted) return;

    // Check if already exists in progreso
    final enProgreso = ref.read(entradasEnProgresoProvider);
    if (enProgreso.any((e) => e.nroRto == nroRto)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ya existe una entrada para el Rto $nroRto'),
          backgroundColor: AppTheme.warning,
        ),
      );
      return;
    }

    final nueva = EntradaReparto(
      nroRto: nroRto,
      fecha: DateTime.now(),
    );

    ref.read(entradasEnProgresoProvider.notifier).agregar(nueva);

    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EntradaDetailScreen(nroRto: nroRto),
      ),
    );
  }

  Future<int?> _mostrarDialogoNroReparto(BuildContext context) {
    final controller = TextEditingController();
    return showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Container(
          width: 56,
          height: 56,
          decoration: const BoxDecoration(
            color: Color(0xFFE0F2F1),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.local_shipping_rounded,
              color: Color(0xFF00897B), size: 28),
        ),
        title: const Text('Nº de Reparto'),
        content: SingleChildScrollView(
          child: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'Ej: 9',
              labelText: 'Número de reparto',
              prefixIcon: Icon(Icons.tag_rounded),
            ),
            onSubmitted: (value) {
              final n = int.tryParse(value.trim());
              Navigator.of(ctx).pop(n);
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              final n = int.tryParse(controller.text.trim());
              if (n != null && n > 0) {
                Navigator.of(ctx).pop(n);
              }
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00897B)),
            child: const Text('Continuar'),
          ),
        ],
      ),
    );
  }

  void _abrirDetalle(EntradaReparto entrada) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EntradaDetailScreen(
          nroRto: entrada.nroRto,
          entradaExistente: entrada,
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// ── Controls panel ────────────────────────────────────────────────
// ═══════════════════════════════════════════════════════════════════

class _ControlsPanel extends StatelessWidget {
  final DateTime fecha;
  final bool verConfirmadas;
  final ValueChanged<DateTime> onFechaChanged;
  final ValueChanged<bool> onToggle;
  final ValueChanged<String> onFiltroChanged;

  const _ControlsPanel({
    required this.fecha,
    required this.verConfirmadas,
    required this.onFechaChanged,
    required this.onToggle,
    required this.onFiltroChanged,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final dayName =
        DateFormat.EEEE('es').format(fecha).replaceRange(0, 1, DateFormat.EEEE('es').format(fecha)[0].toUpperCase());

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      color: AppTheme.surfaceContainer,
      child: Column(
        children: [
          // Date selector
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F2F1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: const Icon(Icons.calendar_today_rounded,
                    color: Color(0xFF00897B), size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: fecha,
                      firstDate:
                          DateTime.now().subtract(const Duration(days: 365)),
                      lastDate:
                          DateTime.now().add(const Duration(days: 365)),
                      locale: const Locale('es', 'AR'),
                    );
                    if (picked != null) onFechaChanged(picked);
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        DateFormat('dd/MM/yyyy').format(fecha),
                        style: tt.titleMedium,
                      ),
                      Text(dayName, style: tt.bodySmall),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Toggle
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                  value: false,
                  label: Text('En progreso'),
                  icon: Icon(Icons.pending_actions_rounded, size: 18),
                ),
                ButtonSegment(
                  value: true,
                  label: Text('Confirmadas'),
                  icon: Icon(Icons.check_circle_rounded, size: 18),
                ),
              ],
              selected: {verConfirmadas},
              onSelectionChanged: (s) => onToggle(s.first),
              style: SegmentedButton.styleFrom(
                selectedBackgroundColor:
                    const Color(0xFF00897B).withValues(alpha: 0.12),
                selectedForegroundColor: const Color(0xFF00897B),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Search
          TextField(
            onChanged: onFiltroChanged,
            decoration: InputDecoration(
              hintText: 'Buscar por Nº reparto...',
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              isDense: true,
              filled: true,
              fillColor: AppTheme.surfaceContainerHigh,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// ── Entrada card ──────────────────────────────────────────────────
// ═══════════════════════════════════════════════════════════════════

class _EntradaCard extends StatelessWidget {
  final EntradaReparto entrada;
  final VoidCallback onTap;

  const _EntradaCard({required this.entrada, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final emb = entrada.totalEmbolsados;
    final noEmb = entrada.totalNoEmbolsados;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF00897B),
                      borderRadius:
                          BorderRadius.circular(AppTheme.radiusSm),
                    ),
                    child: Text(
                      'Rto ${entrada.nroRto}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (entrada.confirmado)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppTheme.successContainer,
                        borderRadius:
                            BorderRadius.circular(AppTheme.radiusFull),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.check_circle_rounded,
                              size: 13, color: AppTheme.success),
                          SizedBox(width: 4),
                          Text(
                            'Confirmada',
                            style: TextStyle(
                              color: AppTheme.success,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const Spacer(),
                  Icon(Icons.chevron_right_rounded,
                      color: AppTheme.textTertiary, size: 22),
                ],
              ),
              const SizedBox(height: 14),

              // Stats chips
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _StatChip(
                    icon: Icons.qr_code_2_rounded,
                    label: '${entrada.totalEscaneado} escaneados',
                    color: const Color(0xFF00897B),
                  ),
                  if (emb > 0)
                    _StatChip(
                      icon: Icons.inventory_2_rounded,
                      label: '$emb embolsados',
                      color: AppTheme.primary,
                    ),
                  if (noEmb > 0)
                    _StatChip(
                      icon: Icons.no_backpack_rounded,
                      label: '$noEmb sin embalar',
                      color: AppTheme.warning,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _StatChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// ── Empty states ──────────────────────────────────────────────────
// ═══════════════════════════════════════════════════════════════════

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppTheme.surfaceDim,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.download_rounded,
                size: 36, color: AppTheme.textTertiary),
          ),
          const SizedBox(height: 16),
          Text('Sin entradas en progreso',
              style: tt.titleSmall!.copyWith(color: AppTheme.textSecondary)),
          const SizedBox(height: 6),
          Text('Usá el botón + para crear una', style: tt.bodySmall),
        ],
      ),
    );
  }
}

class _EmptyConfirmadas extends StatelessWidget {
  const _EmptyConfirmadas();

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppTheme.surfaceDim,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.inbox_rounded,
                size: 36, color: AppTheme.textTertiary),
          ),
          const SizedBox(height: 16),
          Text('No hay entradas confirmadas',
              style: tt.titleSmall!.copyWith(color: AppTheme.textSecondary)),
          const SizedBox(height: 6),
          Text('Las entradas confirmadas aparecerán aquí',
              style: tt.bodySmall),
        ],
      ),
    );
  }
}
