// ignore: unused_import
import 'dart:convert';
// ignore: unused_import
import 'package:http/http.dart' as http;

// ignore: unused_import
import '../../core/constants/api_constants.dart';
import '../models/reparto.dart';
import '../models/confirmacion_carga.dart';
import '../models/item_requerido.dart';
import '../models/dispenser_escaneado.dart';

/// Servicio para consumir la API de repartos.
///
/// Actualmente devuelve datos mock para desarrollo.
/// Reemplazar los métodos mock por llamadas HTTP reales al conectar el backend.
class RepartoService {
  final http.Client _client;

  RepartoService({http.Client? client}) : _client = client ?? http.Client();

  /// Obtener repartos para una fecha determinada
  Future<List<Reparto>> obtenerRepartosPorFecha(DateTime fecha) async {
    // --- IMPLEMENTACIÓN REAL (descomentar cuando el backend esté listo) ---
    // final url = Uri.parse(
    //     '${ApiConstants.baseUrl}/repartos?fecha=${AppDateUtils.formatearFechaApi(fecha)}');
    // final response = await _client.get(url).timeout(ApiConstants.timeout);
    // if (response.statusCode == 200) {
    //   final List<dynamic> data = json.decode(response.body);
    //   return data.map((e) => Reparto.fromJson(e)).toList();
    // }
    // throw Exception('Error al obtener repartos: ${response.statusCode}');

    // --- DATOS MOCK PARA DESARROLLO ---
    await Future.delayed(const Duration(milliseconds: 800));
    return _generarRepartosMock(fecha);
  }

  /// Confirmar la carga de un reparto
  Future<bool> confirmarCarga(ConfirmacionCarga confirmacion) async {
    // --- IMPLEMENTACIÓN REAL ---
    // final url = Uri.parse('${ApiConstants.baseUrl}/repartos/confirmar-carga');
    // final response = await _client
    //     .post(
    //       url,
    //       headers: {'Content-Type': 'application/json'},
    //       body: json.encode(confirmacion.toJson()),
    //     )
    //     .timeout(ApiConstants.timeout);
    // return response.statusCode == 200;

    // --- MOCK ---
    await Future.delayed(const Duration(milliseconds: 500));
    return true;
  }

  /// Registrar un escaneo individual (para auditoría futura)
  Future<bool> registrarEscaneo({
    required int repartoId,
    required DispenserEscaneado dispenser,
  }) async {
    // --- IMPLEMENTACIÓN REAL ---
    // final url = Uri.parse('${ApiConstants.baseUrl}/repartos/$repartoId/escaneos');
    // final response = await _client
    //     .post(
    //       url,
    //       headers: {'Content-Type': 'application/json'},
    //       body: json.encode(dispenser.toJson()),
    //     )
    //     .timeout(ApiConstants.timeout);
    // return response.statusCode == 200 || response.statusCode == 201;

    // --- MOCK ---
    await Future.delayed(const Duration(milliseconds: 100));
    return true;
  }

  /// Obtener repartos ya cargados/confirmados para una fecha determinada
  Future<List<Reparto>> obtenerRepartosCargados(DateTime fecha) async {
    // --- IMPLEMENTACIÓN REAL ---
    // final url = Uri.parse(
    //     '${ApiConstants.baseUrl}/repartos/cargados?fecha=${AppDateUtils.formatearFechaApi(fecha)}');
    // final response = await _client.get(url).timeout(ApiConstants.timeout);
    // if (response.statusCode == 200) {
    //   final List<dynamic> data = json.decode(response.body);
    //   return data.map((e) => Reparto.fromJson(e)).toList();
    // }
    // throw Exception('Error al obtener repartos cargados: ${response.statusCode}');

    // --- DATOS MOCK PARA DESARROLLO ---
    await Future.delayed(const Duration(milliseconds: 800));
    return _generarRepartosCargadosMock(fecha);
  }

  // ── Datos mock ──────────────────────────────────────────────────────

  List<Reparto> _generarRepartosMock(DateTime fecha) {
    return [
      Reparto(
        id: 1,
        nroRto: 3,
        fecha: fecha,
        itemsRequeridos: const [
          ItemRequerido(tipo: 'P', descripcion: 'Dispenser de Pie', cantidad: 1),
          ItemRequerido(
              tipo: 'M', descripcion: 'Dispenser de Mesada', cantidad: 2),
        ],
      ),
      Reparto(
        id: 2,
        nroRto: 5,
        fecha: fecha,
        itemsRequeridos: const [
          ItemRequerido(tipo: 'P', descripcion: 'Dispenser de Pie', cantidad: 3),
        ],
      ),
      Reparto(
        id: 3,
        nroRto: 9,
        fecha: fecha,
        itemsRequeridos: const [
          ItemRequerido(tipo: 'P', descripcion: 'Dispenser de Pie', cantidad: 2),
          ItemRequerido(
              tipo: 'M', descripcion: 'Dispenser de Mesada', cantidad: 1),
        ],
      ),
      Reparto(
        id: 4,
        nroRto: 12,
        fecha: fecha,
        itemsRequeridos: const [
          ItemRequerido(tipo: 'P', descripcion: 'Dispenser de Pie', cantidad: 4),
          ItemRequerido(
              tipo: 'M', descripcion: 'Dispenser de Mesada', cantidad: 2),
        ],
      ),
      Reparto(
        id: 5,
        nroRto: 15,
        fecha: fecha,
        itemsRequeridos: const [
          ItemRequerido(
              tipo: 'M', descripcion: 'Dispenser de Mesada', cantidad: 3),
        ],
      ),
      Reparto(
        id: 6,
        nroRto: 21,
        fecha: fecha,
        itemsRequeridos: const [
          ItemRequerido(tipo: 'P', descripcion: 'Dispenser de Pie', cantidad: 1),
          ItemRequerido(
              tipo: 'M', descripcion: 'Dispenser de Mesada', cantidad: 1),
        ],
      ),
    ];
  }

  List<Reparto> _generarRepartosCargadosMock(DateTime fecha) {
    return [
      Reparto(
        id: 101,
        nroRto: 2,
        fecha: fecha,
        itemsRequeridos: const [
          ItemRequerido(tipo: 'P', descripcion: 'Dispenser de Pie', cantidad: 2),
          ItemRequerido(
              tipo: 'M', descripcion: 'Dispenser de Mesada', cantidad: 1),
        ],
        dispensersEscaneados: [
          DispenserEscaneado(
            codigoBarras: 'DSP-001-P',
            fechaHora: DateTime.now().subtract(const Duration(hours: 3)),
          ),
          DispenserEscaneado(
            codigoBarras: 'DSP-002-P',
            fechaHora: DateTime.now().subtract(const Duration(hours: 3)),
          ),
          DispenserEscaneado(
            codigoBarras: 'DSP-003-M',
            fechaHora: DateTime.now().subtract(const Duration(hours: 3)),
          ),
        ],
        confirmado: true,
      ),
      Reparto(
        id: 102,
        nroRto: 7,
        fecha: fecha,
        itemsRequeridos: const [
          ItemRequerido(tipo: 'P', descripcion: 'Dispenser de Pie', cantidad: 1),
        ],
        dispensersEscaneados: [
          DispenserEscaneado(
            codigoBarras: 'DSP-010-P',
            fechaHora: DateTime.now().subtract(const Duration(hours: 2)),
          ),
        ],
        confirmado: true,
      ),
      Reparto(
        id: 103,
        nroRto: 11,
        fecha: fecha,
        itemsRequeridos: const [
          ItemRequerido(tipo: 'M', descripcion: 'Dispenser de Mesada', cantidad: 2),
          ItemRequerido(tipo: 'P', descripcion: 'Dispenser de Pie', cantidad: 3),
        ],
        dispensersEscaneados: [
          DispenserEscaneado(
            codigoBarras: 'DSP-020-M',
            fechaHora: DateTime.now().subtract(const Duration(hours: 1)),
          ),
          DispenserEscaneado(
            codigoBarras: 'DSP-021-M',
            fechaHora: DateTime.now().subtract(const Duration(hours: 1)),
          ),
          DispenserEscaneado(
            codigoBarras: 'DSP-022-P',
            fechaHora: DateTime.now().subtract(const Duration(hours: 1)),
          ),
          DispenserEscaneado(
            codigoBarras: 'DSP-023-P',
            fechaHora: DateTime.now().subtract(const Duration(hours: 1)),
          ),
          DispenserEscaneado(
            codigoBarras: 'DSP-024-P',
            fechaHora: DateTime.now().subtract(const Duration(hours: 1)),
          ),
        ],
        confirmado: true,
      ),
    ];
  }

  void dispose() {
    _client.close();
  }
}
