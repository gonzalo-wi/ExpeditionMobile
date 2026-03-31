import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/reparto.dart';

class RepartoCard extends StatelessWidget {
  final Reparto reparto;
  final VoidCallback onTap;

  const RepartoCard({
    super.key,
    required this.reparto,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final (badgeColor, badgeBg, badgeIcon) = switch (reparto.estadoCarga) {
      EstadoCarga.pendiente => (
          AppTheme.pendiente,
          AppTheme.pendienteLight,
          Icons.schedule_rounded,
        ),
      EstadoCarga.incompleto => (
          AppTheme.warning,
          AppTheme.warningContainer,
          Icons.hourglass_top_rounded,
        ),
      EstadoCarga.completo => (
          AppTheme.success,
          AppTheme.successContainer,
          Icons.check_circle_rounded,
        ),
    };

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header: badge + estado ──────────────────────
              Row(
                children: [
                  // Reparto number
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppTheme.primary,
                      borderRadius:
                          BorderRadius.circular(AppTheme.radiusSm),
                    ),
                    child: Text(
                      'Rto ${reparto.nroRto}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Estado pill
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius:
                          BorderRadius.circular(AppTheme.radiusFull),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(badgeIcon, size: 13, color: badgeColor),
                        const SizedBox(width: 4),
                        Text(
                          switch (reparto.estadoCarga) {
                            EstadoCarga.pendiente => 'Pendiente',
                            EstadoCarga.incompleto => 'Incompleto',
                            EstadoCarga.completo => 'Completo',
                          },
                          style: TextStyle(
                            color: badgeColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: AppTheme.textTertiary,
                    size: 22,
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // ── Item chips ─────────────────────────────────
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: reparto.itemsRequeridos.map((item) {
                  final isP = item.tipo == 'P';
                  return Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: isP
                          ? const Color(0xFFE8F0FE)
                          : const Color(0xFFFCE4EC),
                      borderRadius:
                          BorderRadius.circular(AppTheme.radiusSm),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isP
                              ? Icons.vertical_distribute_rounded
                              : Icons.countertops_outlined,
                          size: 14,
                          color: isP
                              ? AppTheme.primary
                              : const Color(0xFFD81B60),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${item.cantidad} ${item.etiquetaTipo}',
                          style: tt.labelMedium!.copyWith(
                            color: isP
                                ? AppTheme.primary
                                : const Color(0xFFD81B60),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 14),

              // ── Progress bar ───────────────────────────────
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius:
                          BorderRadius.circular(AppTheme.radiusFull),
                      child: LinearProgressIndicator(
                        value: reparto.progreso,
                        minHeight: 6,
                        backgroundColor: AppTheme.surfaceDim,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          _colorProgreso(reparto),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${reparto.totalEscaneado}/${reparto.totalRequerido}',
                    style: tt.labelLarge!.copyWith(
                      color: AppTheme.textSecondary,
                      fontFeatures: [const FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _colorProgreso(Reparto reparto) {
    return switch (reparto.estadoCarga) {
      EstadoCarga.completo => AppTheme.success,
      EstadoCarga.incompleto => AppTheme.warning,
      EstadoCarga.pendiente => AppTheme.pendiente,
    };
  }
}
