import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/date_utils.dart';
import '../../data/models/reparto.dart';
import '../../providers/carga_provider.dart';
import '../../widgets/progreso_carga.dart';
import '../../widgets/dispenser_escaneado_tile.dart';
import '../../widgets/scanner_modal.dart';

class RepartoDetailScreen extends ConsumerWidget {
  final Reparto reparto;

  const RepartoDetailScreen({super.key, required this.reparto});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cargaState = ref.watch(cargaProvider(reparto));
    final notifier = ref.read(cargaProvider(reparto).notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text('Reparto ${reparto.nroRto}'),
        actions: [
          if (cargaState.confirmado && !cargaState.editando)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle_rounded,
                        size: 14, color: Colors.white),
                    SizedBox(width: 5),
                    Text(
                      'Confirmado',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
          if (cargaState.confirmado && cargaState.editando)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppTheme.warning.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.edit_rounded, size: 14, color: Colors.white),
                    SizedBox(width: 5),
                    Text(
                      'Editando',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
              children: [
                _InfoReparto(reparto: reparto),
                const SizedBox(height: 16),
                ProgresoCarga(
                  totalRequerido: cargaState.totalRequerido,
                  totalEscaneado: cargaState.totalEscaneado,
                  faltantes: cargaState.faltantes,
                  progreso: cargaState.progreso,
                ),
                const SizedBox(height: 16),
                _ItemsRequeridos(reparto: reparto),
                const SizedBox(height: 20),
                _ListaEscaneados(
                  escaneados: cargaState.escaneados,
                  soloLectura: cargaState.soloLectura,
                  onEliminar: (codigo) => notifier.quitarCodigo(codigo),
                ),
                const SizedBox(height: 80),
              ],
            ),
          ),
          _BarraAcciones(
            cargaState: cargaState,
            onEscanear: () => _abrirScanner(context, ref),
            onGuardar: () => _confirmarCarga(context, ref),
            onModificar: () => _habilitarEdicion(context, ref),
            onCancelarEdicion: () => notifier.cancelarEdicion(),
          ),
        ],
      ),
    );
  }

  Future<void> _abrirScanner(BuildContext context, WidgetRef ref) async {
    final cargaState = ref.read(cargaProvider(reparto));

    if (cargaState.soloLectura) return;

    if (cargaState.cargaCompleta) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ya se escanearon todos los dispensers requeridos'),
          backgroundColor: AppTheme.warning,
        ),
      );
      return;
    }

    final codigosExistentes =
        cargaState.escaneados.map((e) => e.codigoBarras).toSet();

    final codigo = await ScannerModal.mostrar(
      context,
      codigosExistentes: codigosExistentes,
    );

    if (codigo == null) return;

    final notifier = ref.read(cargaProvider(reparto).notifier);
    final resultado = notifier.escanearCodigo(codigo);

    if (!context.mounted) return;

    switch (resultado) {
      case EscaneoExitoso():
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded,
                    color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text('Código $codigo agregado')),
              ],
            ),
            backgroundColor: AppTheme.success,
            duration: const Duration(seconds: 1),
          ),
        );
        final nuevoState = ref.read(cargaProvider(reparto));
        if (!nuevoState.cargaCompleta && context.mounted) {
          _preguntarSeguirEscaneando(context, ref, nuevoState.faltantes);
        }

      case EscaneoDuplicado(:final codigo):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('El código "$codigo" ya fue escaneado'),
            backgroundColor: AppTheme.error,
          ),
        );

      case EscaneoExceso():
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ya se escanearon todos los dispensers requeridos'),
            backgroundColor: AppTheme.warning,
          ),
        );
    }
  }

  void _preguntarSeguirEscaneando(
      BuildContext context, WidgetRef ref, int faltantes) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
            'Faltan $faltantes dispenser${faltantes > 1 ? 's' : ''}. ¿Seguir escaneando?'),
        backgroundColor: AppTheme.primary,
        duration: const Duration(seconds: 3),
        action: SnackBarAction(
          label: 'ESCANEAR',
          textColor: Colors.white,
          onPressed: () => _abrirScanner(context, ref),
        ),
      ),
    );
  }

  void _habilitarEdicion(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: AppTheme.warningContainer,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.edit_rounded,
              color: AppTheme.warning, size: 28),
        ),
        title: const Text('Modificar carga'),
        content: const Text(
            '¿Querés modificar la carga de este reparto? Podrás quitar o agregar dispensers y volver a confirmar.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              ref.read(cargaProvider(reparto).notifier).habilitarEdicion();
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.warning),
            child: const Text('Modificar'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmarCarga(BuildContext context, WidgetRef ref) async {
    final notifier = ref.read(cargaProvider(reparto).notifier);
    final error = await notifier.confirmarCarga();

    if (!context.mounted) return;

    if (error != null) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppTheme.warningContainer,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.warning_amber_rounded,
                color: AppTheme.warning, size: 28),
          ),
          title: const Text('No se puede confirmar'),
          content: Text(error),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Entendido'),
            ),
          ],
        ),
      );
    } else {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          icon: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppTheme.successContainer,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_circle_rounded,
                color: AppTheme.success, size: 36),
          ),
          title: const Text('Carga confirmada'),
          content: Text(
              'El reparto ${reparto.nroRto} fue cargado correctamente.'),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).pop();
              },
              style:
                  ElevatedButton.styleFrom(backgroundColor: AppTheme.success),
              child: const Text('Volver a repartos'),
            ),
          ],
        ),
      );
    }
  }
}

// ═══════════════════════════════════════════════════════════════════
// ── Info del reparto ──────────────────────────────────────────────
// ═══════════════════════════════════════════════════════════════════

class _InfoReparto extends StatelessWidget {
  final Reparto reparto;

  const _InfoReparto({required this.reparto});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.primary.withValues(alpha: 0.06),
            AppTheme.primary.withValues(alpha: 0.02),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppTheme.primary.withValues(alpha: 0.12)),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppTheme.primary,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            ),
            child: const Icon(Icons.local_shipping_rounded,
                color: Colors.white, size: 26),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Reparto Nº ${reparto.nroRto}',
                  style: tt.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  AppDateUtils.formatearFecha(reparto.fecha),
                  style: tt.bodySmall,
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
// ── Items requeridos ──────────────────────────────────────────────
// ═══════════════════════════════════════════════════════════════════

class _ItemsRequeridos extends StatelessWidget {
  final Reparto reparto;

  const _ItemsRequeridos({required this.reparto});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.sectionDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Dispensers Requeridos', style: tt.titleSmall),
          const SizedBox(height: 14),
          ...reparto.itemsRequeridos.map(
            (item) {
              final isP = item.tipo == 'P';
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: isP
                            ? const Color(0xFFE8F0FE)
                            : const Color(0xFFFCE4EC),
                        borderRadius:
                            BorderRadius.circular(AppTheme.radiusSm),
                      ),
                      child: Icon(
                        isP
                            ? Icons.vertical_distribute_rounded
                            : Icons.countertops_outlined,
                        color:
                            isP ? AppTheme.primary : const Color(0xFFD81B60),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.descripcion, style: tt.titleSmall),
                          Text('Tipo ${item.tipo}', style: tt.bodySmall),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withValues(alpha: 0.08),
                        borderRadius:
                            BorderRadius.circular(AppTheme.radiusFull),
                      ),
                      child: Text(
                        '${item.cantidad}',
                        style: tt.titleMedium!.copyWith(
                          color: AppTheme.primary,
                          fontFeatures: [const FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text('Total requerido', style: tt.bodySmall),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                ),
                child: Text(
                  '${reparto.totalRequerido}',
                  style: tt.titleSmall!.copyWith(
                    color: Colors.white,
                    fontFeatures: [const FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// ── Lista de escaneados ───────────────────────────────────────────
// ═══════════════════════════════════════════════════════════════════

class _ListaEscaneados extends StatelessWidget {
  final List escaneados;
  final bool soloLectura;
  final ValueChanged<String> onEliminar;

  const _ListaEscaneados({
    required this.escaneados,
    required this.soloLectura,
    required this.onEliminar,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section header
        Row(
          children: [
            Text('Dispensers Escaneados', style: tt.titleSmall),
            const Spacer(),
            if (escaneados.isNotEmpty)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.success.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                ),
                child: Text(
                  '${escaneados.length}',
                  style: tt.labelMedium!.copyWith(
                    color: AppTheme.success,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),

        if (escaneados.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: AppTheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(AppTheme.radiusLg),
              border: Border.all(
                color: AppTheme.outlineVariant,
                style: BorderStyle.solid,
              ),
            ),
            child: Column(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceDim,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.qr_code_2_rounded,
                      size: 28, color: AppTheme.textTertiary),
                ),
                const SizedBox(height: 12),
                Text(
                  'Aún no se escanearon dispensers',
                  style: tt.bodyMedium!
                      .copyWith(color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tocá el botón de escanear para comenzar',
                  style: tt.bodySmall,
                ),
              ],
            ),
          )
        else
          ...List.generate(
            escaneados.length,
            (i) => DispenserEscaneadoTile(
              dispenser: escaneados[i],
              index: i,
              soloLectura: soloLectura,
              onEliminar: () => onEliminar(escaneados[i].codigoBarras),
            ),
          ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// ── Barra de acciones inferior ────────────────────────────────────
// ═══════════════════════════════════════════════════════════════════

class _BarraAcciones extends StatelessWidget {
  final CargaState cargaState;
  final VoidCallback onEscanear;
  final VoidCallback onGuardar;
  final VoidCallback onModificar;
  final VoidCallback onCancelarEdicion;

  const _BarraAcciones({
    required this.cargaState,
    required this.onEscanear,
    required this.onGuardar,
    required this.onModificar,
    required this.onCancelarEdicion,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;

    // ── Confirmed (read-only) ─────────────────────────────
    if (cargaState.confirmado && !cargaState.editando) {
      return Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 16, 14),
        decoration: BoxDecoration(
          color: AppTheme.successContainer,
          border: const Border(
            top: BorderSide(color: AppTheme.successLight, width: 1),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              const Icon(Icons.check_circle_rounded,
                  color: AppTheme.success, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Carga confirmada',
                  style: tt.titleSmall!.copyWith(color: AppTheme.success),
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: onModificar,
                icon: const Icon(Icons.edit_rounded, size: 18),
                label: const Text('Modificar'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.warning.withValues(alpha: 0.15),
                  foregroundColor: AppTheme.warning,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // ── Edit mode / New load ──────────────────────────────
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainer,
        border: const Border(
          top: BorderSide(color: AppTheme.outlineVariant, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                // Scan button
                Expanded(
                  flex: 3,
                  child: ElevatedButton.icon(
                    onPressed: cargaState.cargaCompleta ? null : onEscanear,
                    icon: const Icon(Icons.qr_code_scanner_rounded, size: 20),
                    label: Text(
                      cargaState.faltantes > 0
                          ? 'Escanear (${cargaState.faltantes})'
                          : 'Escanear',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                // Save button
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: cargaState.guardando ? null : onGuardar,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: cargaState.puedeGuardar
                          ? AppTheme.success
                          : null,
                      disabledBackgroundColor: AppTheme.surfaceDim,
                    ),
                    child: cargaState.guardando
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.check_rounded, size: 18),
                              SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Confirmar',
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ],
            ),
            if (cargaState.editando) ...[
              const SizedBox(height: 6),
              TextButton(
                onPressed: onCancelarEdicion,
                child: Text(
                  'Cancelar edición',
                  style: TextStyle(
                    color: AppTheme.error.withValues(alpha: 0.8),
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
