import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/theme/app_theme.dart';

class ScannerModal extends StatefulWidget {
  final Set<String> codigosExistentes;

  const ScannerModal({
    super.key,
    required this.codigosExistentes,
  });

  static Future<String?> mostrar(
    BuildContext context, {
    required Set<String> codigosExistentes,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ScannerModal(codigosExistentes: codigosExistentes),
    );
  }

  @override
  State<ScannerModal> createState() => _ScannerModalState();
}

class _ScannerModalState extends State<ScannerModal>
    with SingleTickerProviderStateMixin {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
  );
  late final AnimationController _scanLineController;
  bool _procesando = false;
  String? _ultimoError;

  @override
  void initState() {
    super.initState();
    _scanLineController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _scanLineController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_procesando) return;

    final barcode = capture.barcodes.firstOrNull;
    if (barcode == null || barcode.rawValue == null) return;

    final codigo = barcode.rawValue!.trim();
    if (codigo.isEmpty) return;

    setState(() => _procesando = true);

    if (widget.codigosExistentes.contains(codigo)) {
      HapticFeedback.heavyImpact();
      setState(() {
        _ultimoError = 'Código "$codigo" ya fue escaneado';
        _procesando = false;
      });
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) setState(() => _ultimoError = null);
      });
      return;
    }

    HapticFeedback.mediumImpact();
    Navigator.of(context).pop(codigo);
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;

    return Container(
      height: MediaQuery.of(context).size.height * 0.78,
      decoration: const BoxDecoration(
        color: AppTheme.surfaceContainer,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppTheme.radiusXl)),
      ),
      child: Column(
        children: [
          // Handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 4),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 16),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                  child: const Icon(Icons.qr_code_scanner_rounded,
                      color: AppTheme.primary, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Escanear Dispenser', style: tt.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        'Apuntá la cámara al código de barras',
                        style: tt.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceContainerHigh,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.close_rounded, size: 18,
                        color: AppTheme.textSecondary),
                  ),
                ),
              ],
            ),
          ),

          // Scanner viewport
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                border: Border.all(color: AppTheme.outlineVariant),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    MobileScanner(
                      controller: _controller,
                      onDetect: _onDetect,
                    ),

                    // Animated viewfinder with scan line
                    AnimatedBuilder(
                      animation: _scanLineController,
                      builder: (context, child) => CustomPaint(
                        painter: _ScanOverlayPainter(
                          scanLineProgress: _scanLineController.value,
                        ),
                        child: const SizedBox.expand(),
                      ),
                    ),

                    // Error toast
                    if (_ultimoError != null)
                      Positioned(
                        bottom: 16,
                        left: 16,
                        right: 16,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: AppTheme.error,
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusMd),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.error_outline_rounded,
                                  color: Colors.white, size: 18),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _ultimoError!,
                                  style: tt.bodySmall!
                                      .copyWith(color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),

          // Manual entry button
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: OutlinedButton.icon(
              onPressed: () => _ingresarManual(context),
              icon: const Icon(Icons.keyboard_rounded, size: 20),
              label: const Text('Ingresar código manualmente'),
            ),
          ),
          SizedBox(height: MediaQuery.of(context).padding.bottom + 8),
        ],
      ),
    );
  }

  Future<void> _ingresarManual(BuildContext context) async {
    final controller = TextEditingController();
    final codigo = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.keyboard_rounded,
            color: AppTheme.primary, size: 32),
        title: const Text('Ingreso manual'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Código de barras',
            hintText: 'Ingresá el código',
          ),
          onSubmitted: (value) =>
              Navigator.of(ctx)
                  .pop(value.trim().isNotEmpty ? value.trim() : null),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              final val = controller.text.trim();
              Navigator.of(ctx).pop(val.isNotEmpty ? val : null);
            },
            child: const Text('Agregar'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (codigo != null && context.mounted) {
      if (widget.codigosExistentes.contains(codigo)) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Código "$codigo" ya fue escaneado'),
              backgroundColor: AppTheme.error,
            ),
          );
        }
        return;
      }
      if (context.mounted) Navigator.of(context).pop(codigo);
    }
  }
}

class _ScanOverlayPainter extends CustomPainter {
  final double scanLineProgress;

  _ScanOverlayPainter({required this.scanLineProgress});

  @override
  void paint(Canvas canvas, Size size) {
    final cornerPaint = Paint()
      ..color = AppTheme.primary
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const cornerLen = 28.0;
    final rect = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: size.width * 0.72,
      height: size.width * 0.46,
    );

    // Semi-transparent overlay outside viewfinder
    final bgPaint = Paint()..color = Colors.black.withValues(alpha: 0.35);
    canvas.drawPath(
      Path()
        ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
        ..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(8)))
        ..fillType = PathFillType.evenOdd,
      bgPaint,
    );

    // Corner brackets
    // Top-left
    canvas.drawLine(rect.topLeft + const Offset(0, 1), rect.topLeft + Offset(cornerLen, 1), cornerPaint);
    canvas.drawLine(rect.topLeft + const Offset(1, 0), rect.topLeft + Offset(1, cornerLen), cornerPaint);

    // Top-right
    canvas.drawLine(rect.topRight + const Offset(0, 1), rect.topRight + Offset(-cornerLen, 1), cornerPaint);
    canvas.drawLine(rect.topRight + const Offset(-1, 0), rect.topRight + Offset(-1, cornerLen), cornerPaint);

    // Bottom-left
    canvas.drawLine(rect.bottomLeft + const Offset(0, -1), rect.bottomLeft + Offset(cornerLen, -1), cornerPaint);
    canvas.drawLine(rect.bottomLeft + const Offset(1, 0), rect.bottomLeft + Offset(1, -cornerLen), cornerPaint);

    // Bottom-right
    canvas.drawLine(rect.bottomRight + const Offset(0, -1), rect.bottomRight + Offset(-cornerLen, -1), cornerPaint);
    canvas.drawLine(rect.bottomRight + const Offset(-1, 0), rect.bottomRight + Offset(-1, -cornerLen), cornerPaint);

    // Animated scan line
    final lineY = rect.top + rect.height * scanLineProgress;
    final linePaint = Paint()
      ..shader = LinearGradient(
        colors: [
          AppTheme.primary.withValues(alpha: 0.0),
          AppTheme.primary.withValues(alpha: 0.6),
          AppTheme.primary.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(Rect.fromLTWH(rect.left, lineY - 1, rect.width, 2));
    canvas.drawLine(
      Offset(rect.left + 8, lineY),
      Offset(rect.right - 8, lineY),
      linePaint..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant _ScanOverlayPainter oldDelegate) =>
      oldDelegate.scanLineProgress != scanLineProgress;
}
