import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/reparto.dart';
import '../data/services/reparto_service.dart';

/// Provider global del servicio de repartos
final repartoServiceProvider = Provider<RepartoService>((ref) {
  final service = RepartoService();
  ref.onDispose(() => service.dispose());
  return service;
});

/// Provider de la fecha seleccionada
final fechaSeleccionadaProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
});

/// Provider async que obtiene los repartos para la fecha seleccionada
final repartosDelDiaProvider = FutureProvider<List<Reparto>>((ref) async {
  final fecha = ref.watch(fechaSeleccionadaProvider);
  final service = ref.watch(repartoServiceProvider);
  return service.obtenerRepartosPorFecha(fecha);
});

/// Provider del texto de filtro por número de reparto
final filtroRepartoProvider = StateProvider<String>((ref) => '');

/// Toggle: false = pendientes de cargar, true = ya cargados
final verCargadosProvider = StateProvider<bool>((ref) => false);

/// Provider async que obtiene los repartos ya cargados para la fecha seleccionada
final repartosCargadosProvider = FutureProvider<List<Reparto>>((ref) async {
  final fecha = ref.watch(fechaSeleccionadaProvider);
  final service = ref.watch(repartoServiceProvider);
  return service.obtenerRepartosCargados(fecha);
});

/// Provider que filtra la lista de repartos según el texto y el toggle
final repartosFiltradosProvider = Provider<AsyncValue<List<Reparto>>>((ref) {
  final verCargados = ref.watch(verCargadosProvider);
  final repartosAsync = verCargados
      ? ref.watch(repartosCargadosProvider)
      : ref.watch(repartosDelDiaProvider);
  final filtro = ref.watch(filtroRepartoProvider).trim();

  return repartosAsync.whenData((repartos) {
    if (filtro.isEmpty) return repartos;
    return repartos
        .where((r) => r.nroRto.toString().contains(filtro))
        .toList();
  });
});
