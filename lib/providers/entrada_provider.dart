import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/entrada_reparto.dart';
import '../data/models/dispenser_entrada.dart';
import '../data/services/entrada_service.dart';

/// Provider global del servicio de entradas
final entradaServiceProvider = Provider<EntradaService>((ref) {
  final service = EntradaService();
  ref.onDispose(() => service.dispose());
  return service;
});

/// Fecha seleccionada para entradas (independiente de salidas)
final fechaEntradaProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
});

/// Toggle: false = en progreso, true = ya confirmadas
final verEntradasConfirmadasProvider = StateProvider<bool>((ref) => false);

/// Filtro por nro de reparto en entradas
final filtroEntradaProvider = StateProvider<String>((ref) => '');

/// Entradas confirmadas del día (historial)
final entradasConfirmadasProvider =
    FutureProvider<List<EntradaReparto>>((ref) async {
  final fecha = ref.watch(fechaEntradaProvider);
  final service = ref.watch(entradaServiceProvider);
  return service.obtenerEntradasPorFecha(fecha);
});

/// Entradas en progreso (creadas localmente, aún no confirmadas)
final entradasEnProgresoProvider =
    StateNotifierProvider<EntradasEnProgresoNotifier, List<EntradaReparto>>(
  (ref) => EntradasEnProgresoNotifier(),
);

class EntradasEnProgresoNotifier extends StateNotifier<List<EntradaReparto>> {
  EntradasEnProgresoNotifier() : super([]);

  void agregar(EntradaReparto entrada) {
    state = [...state, entrada];
  }

  void actualizar(int nroRto, EntradaReparto entrada) {
    state = [
      for (final e in state)
        if (e.nroRto == nroRto) entrada else e,
    ];
  }

  void eliminar(int nroRto) {
    state = state.where((e) => e.nroRto != nroRto).toList();
  }
}

/// Lista filtrada de entradas según toggle y filtro texto
final entradasFiltradasProvider =
    Provider<AsyncValue<List<EntradaReparto>>>((ref) {
  final verConfirmadas = ref.watch(verEntradasConfirmadasProvider);
  final filtro = ref.watch(filtroEntradaProvider).trim();

  if (verConfirmadas) {
    final confirmadasAsync = ref.watch(entradasConfirmadasProvider);
    return confirmadasAsync.whenData((entradas) {
      if (filtro.isEmpty) return entradas;
      return entradas
          .where((e) => e.nroRto.toString().contains(filtro))
          .toList();
    });
  } else {
    final enProgreso = ref.watch(entradasEnProgresoProvider);
    final filtradas = filtro.isEmpty
        ? enProgreso
        : enProgreso
            .where((e) => e.nroRto.toString().contains(filtro))
            .toList();
    return AsyncValue.data(filtradas);
  }
});

// ═══════════════════════════════════════════════════════════════════
// ── Estado de carga de entrada individual ─────────────────────────
// ═══════════════════════════════════════════════════════════════════

class EntradaCargaState {
  final int nroRto;
  final List<DispenserEntrada> escaneados;
  final bool guardando;
  final bool confirmado;
  final bool editando;
  final String? error;

  const EntradaCargaState({
    required this.nroRto,
    this.escaneados = const [],
    this.guardando = false,
    this.confirmado = false,
    this.editando = false,
    this.error,
  });

  int get totalEscaneado => escaneados.length;
  int get totalEmbolsados => escaneados.where((d) => d.embolsado).length;
  int get totalNoEmbolsados => escaneados.where((d) => !d.embolsado).length;
  bool get puedeGuardar =>
      escaneados.isNotEmpty && !guardando && (!confirmado || editando);
  bool get soloLectura => confirmado && !editando;

  bool codigoYaEscaneado(String codigo) =>
      escaneados.any((e) => e.codigoBarras == codigo);

  EntradaCargaState copyWith({
    List<DispenserEntrada>? escaneados,
    bool? guardando,
    bool? confirmado,
    bool? editando,
    String? error,
  }) {
    return EntradaCargaState(
      nroRto: nroRto,
      escaneados: escaneados ?? this.escaneados,
      guardando: guardando ?? this.guardando,
      confirmado: confirmado ?? this.confirmado,
      editando: editando ?? this.editando,
      error: error,
    );
  }
}

sealed class ResultadoEscaneoEntrada {}
class EscaneoEntradaExitoso extends ResultadoEscaneoEntrada {}
class EscaneoEntradaDuplicado extends ResultadoEscaneoEntrada {
  final String codigo;
  EscaneoEntradaDuplicado(this.codigo);
}

class EntradaCargaNotifier extends StateNotifier<EntradaCargaState> {
  final EntradaService _service;

  EntradaCargaNotifier(int nroRto, this._service)
      : super(EntradaCargaState(nroRto: nroRto));

  /// Load existing data (e.g. from a confirmed entry)
  void cargarDatos(List<DispenserEntrada> dispensers, {bool confirmado = false}) {
    state = EntradaCargaState(
      nroRto: state.nroRto,
      escaneados: List.from(dispensers),
      confirmado: confirmado,
    );
  }

  ResultadoEscaneoEntrada escanearCodigo(String codigo) {
    if (state.soloLectura) return EscaneoEntradaExitoso();

    final codigoLimpio = codigo.trim();
    if (codigoLimpio.isEmpty) return EscaneoEntradaExitoso();

    if (state.codigoYaEscaneado(codigoLimpio)) {
      return EscaneoEntradaDuplicado(codigoLimpio);
    }

    final nuevoDispenser = DispenserEntrada(
      codigoBarras: codigoLimpio,
      fechaHora: DateTime.now(),
      embolsado: false, // default NO embolsado
    );

    state = state.copyWith(
      escaneados: [...state.escaneados, nuevoDispenser],
    );

    return EscaneoEntradaExitoso();
  }

  void toggleEmbolsado(String codigo) {
    if (state.soloLectura) return;
    state = state.copyWith(
      escaneados: state.escaneados.map((d) {
        if (d.codigoBarras == codigo) {
          return d.copyWith(embolsado: !d.embolsado);
        }
        return d;
      }).toList(),
    );
  }

  void quitarCodigo(String codigo) {
    if (state.soloLectura) return;
    state = state.copyWith(
      escaneados:
          state.escaneados.where((e) => e.codigoBarras != codigo).toList(),
    );
  }

  Future<String?> confirmarEntrada() async {
    if (state.escaneados.isEmpty) {
      return 'No hay dispensers escaneados';
    }

    state = state.copyWith(guardando: true, error: null);

    try {
      final entrada = EntradaReparto(
        nroRto: state.nroRto,
        fecha: DateTime.now(),
        dispensers: state.escaneados,
      );

      final ok = await _service.confirmarEntrada(entrada);

      if (ok) {
        state = state.copyWith(
            guardando: false, confirmado: true, editando: false);
        return null;
      } else {
        state = state.copyWith(
          guardando: false,
          error: 'Error al confirmar la entrada en el servidor',
        );
        return state.error;
      }
    } catch (e) {
      state = state.copyWith(
        guardando: false,
        error: 'Error de conexión: $e',
      );
      return state.error;
    }
  }

  void habilitarEdicion() {
    if (!state.confirmado) return;
    state = state.copyWith(editando: true);
  }

  void cancelarEdicion(List<DispenserEntrada> originales) {
    if (!state.editando) return;
    state = EntradaCargaState(
      nroRto: state.nroRto,
      escaneados: List.from(originales),
      confirmado: true,
      editando: false,
    );
  }
}

/// Provider family by nroRto
final entradaCargaProvider = StateNotifierProvider.family<
    EntradaCargaNotifier, EntradaCargaState, int>(
  (ref, nroRto) {
    final service = ref.watch(entradaServiceProvider);
    return EntradaCargaNotifier(nroRto, service);
  },
);
