import 'dispenser_escaneado.dart';

class ConfirmacionCarga {
  final int repartoId;
  final int nroRto;
  final DateTime fecha;
  final List<DispenserEscaneado> dispensersEscaneados;

  const ConfirmacionCarga({
    required this.repartoId,
    required this.nroRto,
    required this.fecha,
    required this.dispensersEscaneados,
  });

  Map<String, dynamic> toJson() => {
        'repartoId': repartoId,
        'nroRto': nroRto,
        'fecha': fecha.toIso8601String(),
        'dispensersEscaneados':
            dispensersEscaneados.map((d) => d.toJson()).toList(),
      };
}
