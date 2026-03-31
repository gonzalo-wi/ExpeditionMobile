import 'dispenser_entrada.dart';

class EntradaReparto {
  final int nroRto;
  final DateTime fecha;
  final List<DispenserEntrada> dispensers;
  final bool confirmado;

  const EntradaReparto({
    required this.nroRto,
    required this.fecha,
    this.dispensers = const [],
    this.confirmado = false,
  });

  int get totalEscaneado => dispensers.length;
  int get totalEmbolsados => dispensers.where((d) => d.embolsado).length;
  int get totalNoEmbolsados => dispensers.where((d) => !d.embolsado).length;

  EntradaReparto copyWith({
    List<DispenserEntrada>? dispensers,
    bool? confirmado,
  }) {
    return EntradaReparto(
      nroRto: nroRto,
      fecha: fecha,
      dispensers: dispensers ?? this.dispensers,
      confirmado: confirmado ?? this.confirmado,
    );
  }

  Map<String, dynamic> toJson() => {
        'nroRto': nroRto,
        'fecha': fecha.toIso8601String(),
        'dispensers': dispensers.map((d) => d.toJson()).toList(),
      };
}
