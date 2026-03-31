class DispenserEscaneado {
  final String codigoBarras;
  final DateTime fechaHora;

  const DispenserEscaneado({
    required this.codigoBarras,
    required this.fechaHora,
  });

  Map<String, dynamic> toJson() => {
        'codigoBarras': codigoBarras,
        'fechaHora': fechaHora.toIso8601String(),
      };
}
