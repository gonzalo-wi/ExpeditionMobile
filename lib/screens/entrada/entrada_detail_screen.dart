import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/entrada_reparto.dart';
import '../../../data/models/dispenser_entrada.dart';
import '../../../providers/entrada_provider.dart';
import '../../../widgets/scanner_modal.dart';

class EntradaDetailScreen extends ConsumerStatefulWidget {
  final int nroRto;
  final EntradaReparto? entradaExistente;

  const EntradaDetailScreen({
    super.key,
    required this.nroRto,
    this.entradaExistente,
  });

  @override
  ConsumerState<EntradaDetailScreen> createState() =>
      _EntradaDetailScreenState();
}

class _EntradaDetailScreenState extends ConsumerState<EntradaDetailScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.entradaExistente != null) {
      Future.microtask(() {
        if (!mounted) return;
        ref.read(entradaCargaProvider(widget.nroRto).notifier).cargarDatos(
              widget.entradaExistente!.dispensers,
              confirmado: widget.entradaExistente!.confirmado,
            );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cargaState = ref.watch(entradaCargaProvider(widget.nroRto));
    final notifier = ref.read(entradaCargaProvider(widget.nroRto).notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text('Entrada Rto ${widget.nroRto}'),
        backgroundColor: const Color(0xFF00897B),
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
                      'Confirmada',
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
                // Info header
                _InfoEntrada(nroRto: widget.nroRto),
                const SizedBox(height: 16),

                // Stats
                _EstadisticasEntrada(state: cargaState),
                const SizedBox(height: 20),

                // Scanned list
                _ListaEscaneados(
                  escaneados: cargaState.escaneados,
                  soloLectura: cargaState.soloLectura,
                  onEliminar: (codigo) => notifier.quitarCodigo(codigo),
                  onToggleEmbolsado: (codigo) =>
                      notifier.toggleEmbolsado(codigo),
                ),
                const SizedBox(height: 80),
              ],
            ),
          ),
          _BarraAcciones(
            cargaState: cargaState,
            onEscanear: () => _abrirScanner(context, notifier, cargaState),
            onGuardar: () => _confirmarEntrada(context, notifier),
            onModificar: () => _habilitarEdicion(context, notifier),
            onCancelarEdicion: () =>
                notifier.cancelarEdicion(
                  widget.entradaExistente?.dispensers ?? [],
                ),
          ),
        ],
      ),
    );
  }

  Future<void> _abrirScanner(BuildContext context,
      EntradaCargaNotifier notifier, EntradaCargaState cargaState) async {
    if (cargaState.soloLectura) return;

    final codigosExistentes =
        cargaState.escaneados.map((e) => e.codigoBarras).toSet();

    final codigo = await ScannerModal.mostrar(
      context,
      codigosExistentes: codigosExistentes,
    );

    if (codigo == null || !mounted) return;

    final resultado = notifier.escanearCodigo(codigo);

    switch (resultado) {
      case EscaneoEntradaExitoso():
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

      case EscaneoEntradaDuplicado(:final codigo):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('El código "$codigo" ya fue escaneado'),
            backgroundColor: AppTheme.error,
          ),
        );
    }
  }

  void _habilitarEdicion(
      BuildContext context, EntradaCargaNotifier notifier) {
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
        title: const Text('Modificar entrada'),
        content: const Text(
            '¿Querés modificar esta entrada? Podrás agregar o quitar dispensers y cambiar el estado de embolsado.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              notifier.habilitarEdicion();
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.warning),
            child: const Text('Modificar'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmarEntrada(
      BuildContext context, EntradaCargaNotifier notifier) async {
    final error = await notifier.confirmarEntrada();

    if (!mounted) return;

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
      // Move from en-progreso to confirmed
      ref
          .read(entradasEnProgresoProvider.notifier)
          .eliminar(widget.nroRto);

      if (!mounted) return;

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
          title: const Text('Entrada confirmada'),
          content: Text(
              'La entrada del Rto ${widget.nroRto} fue registrada correctamente.'),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).pop();
              },
              style:
                  ElevatedButton.styleFrom(backgroundColor: AppTheme.success),
              child: const Text('Volver a entradas'),
            ),
          ],
        ),
      );
    }
  }
}

// ═══════════════════════════════════════════════════════════════════
// ── Info header ───────────────────────────────────────────────────
// ═══════════════════════════════════════════════════════════════════

class _InfoEntrada extends StatelessWidget {
  final int nroRto;

  const _InfoEntrada({required this.nroRto});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF00897B).withValues(alpha: 0.06),
            const Color(0xFF00897B).withValues(alpha: 0.02),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(
            color: const Color(0xFF00897B).withValues(alpha: 0.12)),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xFF00897B),
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            ),
            child: const Icon(Icons.download_rounded,
                color: Colors.white, size: 26),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Entrada Rto Nº $nroRto', style: tt.titleLarge),
                const SizedBox(height: 4),
                Text(
                  'Recepción de dispensers',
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
// ── Estadísticas ──────────────────────────────────────────────────
// ═══════════════════════════════════════════════════════════════════

class _EstadisticasEntrada extends StatelessWidget {
  final EntradaCargaState state;

  const _EstadisticasEntrada({required this.state});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.sectionDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Resumen', style: tt.titleSmall),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _StatBox(
                  label: 'Escaneados',
                  value: state.totalEscaneado,
                  color: const Color(0xFF00897B),
                  icon: Icons.qr_code_2_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatBox(
                  label: 'Embolsados',
                  value: state.totalEmbolsados,
                  color: AppTheme.primary,
                  icon: Icons.inventory_2_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatBox(
                  label: 'Sin embalar',
                  value: state.totalNoEmbolsados,
                  color: AppTheme.warning,
                  icon: Icons.no_backpack_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  final IconData icon;

  const _StatBox({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      ),
      child: Column(
        children: [
          Icon(icon, size: 22, color: color),
          const SizedBox(height: 8),
          TweenAnimationBuilder<int>(
            tween: IntTween(begin: 0, end: value),
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutCubic,
            builder: (context, val, child) => Text(
              '$val',
              style: tt.headlineMedium!.copyWith(
                color: color,
                fontFeatures: [const FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: tt.labelSmall!.copyWith(color: AppTheme.textSecondary),
            textAlign: TextAlign.center,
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
  final List<DispenserEntrada> escaneados;
  final bool soloLectura;
  final ValueChanged<String> onEliminar;
  final ValueChanged<String> onToggleEmbolsado;

  const _ListaEscaneados({
    required this.escaneados,
    required this.soloLectura,
    required this.onEliminar,
    required this.onToggleEmbolsado,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('Dispensers Escaneados', style: tt.titleSmall),
            const Spacer(),
            if (escaneados.isNotEmpty)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF00897B).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                ),
                child: Text(
                  '${escaneados.length}',
                  style: tt.labelMedium!.copyWith(
                    color: const Color(0xFF00897B),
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
              border: Border.all(color: AppTheme.outlineVariant),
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
                  'Escaneá los dispensers que trajo el camión',
                  style: tt.bodySmall,
                ),
              ],
            ),
          )
        else
          ...List.generate(
            escaneados.length,
            (i) => _DispenserEntradaTile(
              dispenser: escaneados[i],
              index: i,
              soloLectura: soloLectura,
              onEliminar: () => onEliminar(escaneados[i].codigoBarras),
              onToggleEmbolsado: () =>
                  onToggleEmbolsado(escaneados[i].codigoBarras),
            ),
          ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// ── Dispenser tile (Entrada - con toggle embolsado) ───────────────
// ═══════════════════════════════════════════════════════════════════

class _DispenserEntradaTile extends StatelessWidget {
  final DispenserEntrada dispenser;
  final int index;
  final bool soloLectura;
  final VoidCallback onEliminar;
  final VoidCallback onToggleEmbolsado;

  const _DispenserEntradaTile({
    required this.dispenser,
    required this.index,
    required this.soloLectura,
    required this.onEliminar,
    required this.onToggleEmbolsado,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;

    return Dismissible(
      key: ValueKey(dispenser.codigoBarras),
      direction:
          soloLectura ? DismissDirection.none : DismissDirection.endToStart,
      confirmDismiss: (_) async {
        onEliminar();
        return false;
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: AppTheme.error.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        ),
        child: const Icon(Icons.delete_rounded, color: AppTheme.error),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppTheme.surfaceContainer,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(color: AppTheme.outlineVariant),
        ),
        child: Row(
          children: [
            // Index badge
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: const Color(0xFF00897B).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
              ),
              child: Center(
                child: Text(
                  '${index + 1}',
                  style: tt.labelMedium!.copyWith(
                    color: const Color(0xFF00897B),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Code
            Expanded(
              child: Text(
                dispenser.codigoBarras,
                style: tt.bodyMedium!.copyWith(
                  fontFamily: 'monospace',
                  letterSpacing: 0.5,
                ),
              ),
            ),

            // Embolsado toggle
            GestureDetector(
              onTap: soloLectura ? null : onToggleEmbolsado,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: dispenser.embolsado
                      ? AppTheme.primary.withValues(alpha: 0.1)
                      : AppTheme.warning.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                  border: Border.all(
                    color: dispenser.embolsado
                        ? AppTheme.primary.withValues(alpha: 0.3)
                        : AppTheme.warning.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      dispenser.embolsado
                          ? Icons.inventory_2_rounded
                          : Icons.no_backpack_rounded,
                      size: 14,
                      color: dispenser.embolsado
                          ? AppTheme.primary
                          : AppTheme.warning,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      dispenser.embolsado ? 'Emb.' : 'No emb.',
                      style: TextStyle(
                        color: dispenser.embolsado
                            ? AppTheme.primary
                            : AppTheme.warning,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Remove button
            if (!soloLectura) ...[
              const SizedBox(width: 6),
              IconButton(
                onPressed: onEliminar,
                icon: Icon(Icons.remove_circle_outline_rounded,
                    color: AppTheme.error.withValues(alpha: 0.7),
                    size: 20),
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// ── Barra de acciones ─────────────────────────────────────────────
// ═══════════════════════════════════════════════════════════════════

class _BarraAcciones extends StatelessWidget {
  final EntradaCargaState cargaState;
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
    // Confirmed (read-only)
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
                  'Entrada confirmada',
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall!
                      .copyWith(color: AppTheme.success),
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

    // Edit / New mode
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
                Expanded(
                  flex: 3,
                  child: ElevatedButton.icon(
                    onPressed: onEscanear,
                    icon:
                        const Icon(Icons.qr_code_scanner_rounded, size: 20),
                    label: const Text('Escanear'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00897B),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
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
