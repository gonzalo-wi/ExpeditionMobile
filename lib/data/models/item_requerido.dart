class ItemRequerido {
  final String tipo;
  final String descripcion;
  final int cantidad;

  const ItemRequerido({
    required this.tipo,
    required this.descripcion,
    required this.cantidad,
  });

  factory ItemRequerido.fromJson(Map<String, dynamic> json) {
    return ItemRequerido(
      tipo: json['tipo'] as String,
      descripcion: json['descripcion'] as String,
      cantidad: json['cantidad'] as int,
    );
  }

  Map<String, dynamic> toJson() => {
        'tipo': tipo,
        'descripcion': descripcion,
        'cantidad': cantidad,
      };

  /// Etiqueta legible para el tipo de dispenser
  String get etiquetaTipo {
    switch (tipo) {
      case 'P':
        return 'De Pie';
      case 'M':
        return 'De Mesada';
      default:
        return tipo;
    }
  }
}
