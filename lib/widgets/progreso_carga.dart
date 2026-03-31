import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class ProgresoCarga extends StatelessWidget {
  final int totalRequerido;
  final int totalEscaneado;
  final int faltantes;
  final double progreso;

  const ProgresoCarga({
    super.key,
    required this.totalRequerido,
    required this.totalEscaneado,
    required this.faltantes,
    required this.progreso,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final esCompleto = faltantes == 0 && totalEscaneado > 0;
    final tieneExceso = totalEscaneado > totalRequerido;

    final progressColor = tieneExceso
        ? AppTheme.error
        : esCompleto
            ? AppTheme.success
            : AppTheme.warning;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.sectionDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with percentage
          Row(
            children: [
              Text('Progreso de Carga', style: tt.titleSmall),
              const Spacer(),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: progreso),
                duration: const Duration(milliseconds: 600),
                curve: Curves.easeOutCubic,
                builder: (context, value, child) => Text(
                  '${(value * 100).round()}%',
                  style: tt.headlineMedium!.copyWith(
                    color: progressColor,
                    fontFeatures: [const FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Animated progress bar
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: progreso),
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeOutCubic,
            builder: (context, value, child) => ClipRRect(
              borderRadius: BorderRadius.circular(AppTheme.radiusFull),
              child: SizedBox(
                height: 10,
                child: LinearProgressIndicator(
                  value: value,
                  backgroundColor: AppTheme.surfaceDim,
                  valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Stat cards
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: 'Requeridos',
                  valor: totalRequerido,
                  color: AppTheme.primary,
                  icon: Icons.inventory_2_outlined,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatCard(
                  label: 'Escaneados',
                  valor: totalEscaneado,
                  color: totalEscaneado > 0 ? AppTheme.success : AppTheme.textTertiary,
                  icon: Icons.qr_code_scanner_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatCard(
                  label: 'Faltantes',
                  valor: faltantes,
                  color: faltantes > 0 ? AppTheme.warning : AppTheme.success,
                  icon: faltantes > 0
                      ? Icons.pending_outlined
                      : Icons.check_circle_outline_rounded,
                ),
              ),
            ],
          ),

          // Excess warning
          if (tieneExceso) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppTheme.errorContainer,
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded,
                      color: AppTheme.error, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${totalEscaneado - totalRequerido} dispenser${(totalEscaneado - totalRequerido) > 1 ? 's' : ''} de más',
                      style: tt.bodySmall!.copyWith(
                        color: AppTheme.error,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final int valor;
  final Color color;
  final IconData icon;

  const _StatCard({
    required this.label,
    required this.valor,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 6),
          TweenAnimationBuilder<int>(
            tween: IntTween(begin: 0, end: valor),
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutCubic,
            builder: (context, value, child) => Text(
              '$value',
              style: tt.headlineMedium!.copyWith(
                color: color,
                fontFeatures: [const FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: tt.labelSmall!.copyWith(
              color: AppTheme.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
