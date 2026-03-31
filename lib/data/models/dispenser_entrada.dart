class DispenserEntrada {
  final String codigoBarras;
  final DateTime fechaHora;
  final bool embolsado;

  const DispenserEntrada({
    required this.codigoBarras,
    required this.fechaHora,
    this.embolsado = false,
  });

  DispenserEntrada copyWith({bool? embolsado}) {
    return DispenserEntrada(
      codigoBarras: codigoBarras,
      fechaHora: fechaHora,
      embolsado: embolsado ?? this.embolsado,
    );
  }

  Map<String, dynamic> toJson() => {
        'codigoBarras': codigoBarras,
        'fechaHora': fechaHora.toIso8601String(),
        'embolsado': embolsado,
      };
}
