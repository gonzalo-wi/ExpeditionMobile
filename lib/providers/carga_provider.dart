import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/reparto.dart';
import '../data/models/dispenser_escaneado.dart';
import '../data/models/confirmacion_carga.dart';
import '../data/services/reparto_service.dart';
import 'repartos_provider.dart';

/// Estado de carga para un reparto específico
class CargaState {
  final Reparto reparto;
  final List<DispenserEscaneado> escaneados;
  final bool guardando;
  final bool confirmado;
  final bool editando;
  final String? error;

  const CargaState({
    required this.reparto,
    this.escaneados = const [],
    this.guardando = false,
    this.confirmado = false,
    this.editando = false,
    this.error,
  });

  int get totalRequerido => reparto.totalRequerido;
  int get totalEscaneado => escaneados.length;
  int get faltantes => (totalRequerido - totalEscaneado).clamp(0, totalRequerido);
  bool get cargaCompleta => totalEscaneado >= totalRequerido;
  bool get tieneExceso => totalEscaneado > totalRequerido;
  bool get puedeGuardar =>
      cargaCompleta && !tieneExceso && !guardando && (!confirmado || editando);

  double get progreso {
    if (totalRequerido == 0) return 1.0;
    return (totalEscaneado / totalRequerido).clamp(0.0, 1.0);
  }

  bool codigoYaEscaneado(String codigo) =>
      escaneados.any((e) => e.codigoBarras == codigo);

  /// Si el estado está solo lectura (confirmado y no editando)
  bool get soloLectura => confirmado && !editando;

  CargaState copyWith({
    List<DispenserEscaneado>? escaneados,
    bool? guardando,
    bool? confirmado,
    bool? editando,
    String? error,
  }) {
    return CargaState(
      reparto: reparto,
      escaneados: escaneados ?? this.escaneados,
      guardando: guardando ?? this.guardando,
      confirmado: confirmado ?? this.confirmado,
      editando: editando ?? this.editando,
      error: error,
    );
  }
}

/// Resultado al intentar escanear un código
sealed class ResultadoEscaneo {}

class EscaneoExitoso extends ResultadoEscaneo {}

class EscaneoDuplicado extends ResultadoEscaneo {
  final String codigo;
  EscaneoDuplicado(this.codigo);
}

class EscaneoExceso extends ResultadoEscaneo {}

/// Notifier para manejar la lógica de carga de un reparto
class CargaNotifier extends StateNotifier<CargaState> {
  final RepartoService _service;

  CargaNotifier(Reparto reparto, this._service)
      : super(CargaState(
          reparto: reparto,
          escaneados: List.from(reparto.dispensersEscaneados),
          confirmado: reparto.confirmado,
        ));

  /// Intenta agregar un código escaneado
  ResultadoEscaneo escanearCodigo(String codigo) {
    if (state.soloLectura) return EscaneoExitoso();

    final codigoLimpio = codigo.trim();
    if (codigoLimpio.isEmpty) return EscaneoExitoso();

    // Verificar duplicado
    if (state.codigoYaEscaneado(codigoLimpio)) {
      return EscaneoDuplicado(codigoLimpio);
    }

    // Verificar exceso
    if (state.totalEscaneado >= state.totalRequerido) {
      return EscaneoExceso();
    }

    final nuevoDispenser = DispenserEscaneado(
      codigoBarras: codigoLimpio,
      fechaHora: DateTime.now(),
    );

    state = state.copyWith(
      escaneados: [...state.escaneados, nuevoDispenser],
    );

    return EscaneoExitoso();
  }

  /// Quitar un código escaneado de la lista
  void quitarCodigo(String codigo) {
    if (state.soloLectura) return;
    state = state.copyWith(
      escaneados:
          state.escaneados.where((e) => e.codigoBarras != codigo).toList(),
    );
  }

  /// Validar y confirmar la carga
  Future<String?> confirmarCarga() async {
    // Validaciones
    if (state.totalEscaneado == 0) {
      return 'No hay dispensers escaneados';
    }

    if (state.faltantes > 0) {
      return 'Faltan escanear ${state.faltantes} dispenser${state.faltantes > 1 ? 's' : ''} antes de confirmar la carga';
    }

    if (state.tieneExceso) {
      return 'Hay más dispensers escaneados de los requeridos';
    }

    state = state.copyWith(guardando: true, error: null);

    try {
      final confirmacion = ConfirmacionCarga(
        repartoId: state.reparto.id,
        nroRto: state.reparto.nroRto,
        fecha: DateTime.now(),
        dispensersEscaneados: state.escaneados,
      );

      final ok = await _service.confirmarCarga(confirmacion);

      if (ok) {
        state = state.copyWith(guardando: false, confirmado: true, editando: false);
        return null; // Sin error = éxito
      } else {
        state = state.copyWith(
          guardando: false,
          error: 'Error al confirmar la carga en el servidor',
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

  /// Habilitar modo edición para un reparto previamente confirmado
  void habilitarEdicion() {
    if (!state.confirmado) return;
    state = state.copyWith(editando: true);
  }

  /// Cancelar edición y volver al estado confirmado
  void cancelarEdicion() {
    if (!state.editando) return;
    // Restaurar los escaneos originales del reparto
    state = CargaState(
      reparto: state.reparto,
      escaneados: List.from(state.reparto.dispensersEscaneados),
      confirmado: true,
      editando: false,
    );
  }
}

/// Provider family para el estado de carga de cada reparto
final cargaProvider =
    StateNotifierProvider.family<CargaNotifier, CargaState, Reparto>(
  (ref, reparto) {
    final service = ref.watch(repartoServiceProvider);
    return CargaNotifier(reparto, service);
  },
);
