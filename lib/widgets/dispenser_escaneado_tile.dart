import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/date_utils.dart';
import '../../data/models/dispenser_escaneado.dart';

class DispenserEscaneadoTile extends StatelessWidget {
  final DispenserEscaneado dispenser;
  final int index;
  final bool soloLectura;
  final VoidCallback? onEliminar;

  const DispenserEscaneadoTile({
    super.key,
    required this.dispenser,
    required this.index,
    this.soloLectura = false,
    this.onEliminar,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;

    final tile = Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
              color: AppTheme.success.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppTheme.radiusSm),
            ),
            alignment: Alignment.center,
            child: Text(
              '${index + 1}',
              style: tt.labelLarge!.copyWith(
                color: AppTheme.success,
                fontFeatures: [const FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Code + time
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dispenser.codigoBarras,
                  style: tt.titleSmall!.copyWith(
                    fontFamily: 'monospace',
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  AppDateUtils.formatearFechaHora(dispenser.fechaHora),
                  style: tt.bodySmall,
                ),
              ],
            ),
          ),
          // Action
          if (soloLectura)
            Icon(
              Icons.check_circle_rounded,
              color: AppTheme.success,
              size: 20,
            )
          else
            IconButton(
              icon: Icon(
                Icons.remove_circle_outline_rounded,
                color: AppTheme.error.withValues(alpha: 0.7),
                size: 20,
              ),
              onPressed: onEliminar,
              tooltip: 'Quitar',
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            ),
        ],
      ),
    );

    // Swipe to delete when editable
    if (soloLectura || onEliminar == null) return tile;

    return Dismissible(
      key: ValueKey(dispenser.codigoBarras),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 8),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppTheme.error,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        ),
        child: const Icon(Icons.delete_outline_rounded,
            color: Colors.white, size: 22),
      ),
      confirmDismiss: (_) async {
        onEliminar!();
        return false; // State manages removal
      },
      child: tile,
    );
  }
}
