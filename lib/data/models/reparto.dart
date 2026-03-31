import 'item_requerido.dart';
import 'dispenser_escaneado.dart';

enum EstadoCarga { pendiente, incompleto, completo }

class Reparto {
  final int id;
  final int nroRto;
  final DateTime fecha;
  final List<ItemRequerido> itemsRequeridos;
  final List<DispenserEscaneado> dispensersEscaneados;
  final bool confirmado;

  const Reparto({
    required this.id,
    required this.nroRto,
    required this.fecha,
    required this.itemsRequeridos,
    this.dispensersEscaneados = const [],
    this.confirmado = false,
  });

  int get totalRequerido =>
      itemsRequeridos.fold(0, (sum, item) => sum + item.cantidad);

  int get totalEscaneado => dispensersEscaneados.length;

  int get faltantes => totalRequerido - totalEscaneado;

  bool get cargaCompleta => totalEscaneado == totalRequerido;

  bool get tieneExceso => totalEscaneado > totalRequerido;

  EstadoCarga get estadoCarga {
    if (confirmado) return EstadoCarga.completo;
    if (totalEscaneado == 0) return EstadoCarga.pendiente;
    if (cargaCompleta) return EstadoCarga.completo;
    return EstadoCarga.incompleto;
  }

  double get progreso {
    if (totalRequerido == 0) return 1.0;
    return (totalEscaneado / totalRequerido).clamp(0.0, 1.0);
  }

  factory Reparto.fromJson(Map<String, dynamic> json) {
    return Reparto(
      id: json['id'] as int,
      nroRto: json['nroRto'] as int,
      fecha: DateTime.parse(json['fecha'] as String),
      itemsRequeridos: (json['itemsRequeridos'] as List)
          .map((e) => ItemRequerido.fromJson(e as Map<String, dynamic>))
          .toList(),
      dispensersEscaneados: (json['dispensersEscaneados'] as List?)
              ?.map((e) => DispenserEscaneado(
                    codigoBarras: e['codigoBarras'] as String,
                    fechaHora: DateTime.parse(e['fechaHora'] as String),
                  ))
              .toList() ??
          [],
      confirmado: json['confirmado'] as bool? ?? false,
    );
  }

  Reparto copyWith({
    List<DispenserEscaneado>? dispensersEscaneados,
    bool? confirmado,
  }) {
    return Reparto(
      id: id,
      nroRto: nroRto,
      fecha: fecha,
      itemsRequeridos: itemsRequeridos,
      dispensersEscaneados: dispensersEscaneados ?? this.dispensersEscaneados,
      confirmado: confirmado ?? this.confirmado,
    );
  }
}
