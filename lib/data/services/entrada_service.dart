// ignore: unused_import
import 'dart:convert';
// ignore: unused_import
import 'package:http/http.dart' as http;

// ignore: unused_import
import '../../core/constants/api_constants.dart';
import '../models/entrada_reparto.dart';
import '../models/dispenser_entrada.dart';

/// Servicio para consumir la API de entradas (recepción de dispensers).
///
/// Actualmente devuelve datos mock para desarrollo.
class EntradaService {
  final http.Client _client;

  EntradaService({http.Client? client}) : _client = client ?? http.Client();

  /// Obtener entradas registradas para una fecha
  Future<List<EntradaReparto>> obtenerEntradasPorFecha(DateTime fecha) async {
    // --- IMPLEMENTACIÓN REAL (descomentar cuando el backend esté listo) ---
    // final url = Uri.parse(
    //     '${ApiConstants.baseUrl}/entradas?fecha=${fecha.toIso8601String().split('T')[0]}');
    // final response = await _client.get(url).timeout(ApiConstants.timeout);
    // if (response.statusCode == 200) {
    //   final List<dynamic> data = json.decode(response.body);
    //   return data.map((e) => EntradaReparto.fromJson(e)).toList();
    // }
    // throw Exception('Error al obtener entradas: ${response.statusCode}');

    // --- DATOS MOCK PARA DESARROLLO ---
    await Future.delayed(const Duration(milliseconds: 800));
    return _generarEntradasMock(fecha);
  }

  /// Confirmar una entrada
  Future<bool> confirmarEntrada(EntradaReparto entrada) async {
    // --- IMPLEMENTACIÓN REAL ---
    // final url = Uri.parse('${ApiConstants.baseUrl}/entradas/confirmar');
    // final response = await _client
    //     .post(url, headers: {'Content-Type': 'application/json'},
    //       body: json.encode(entrada.toJson()))
    //     .timeout(ApiConstants.timeout);
    // return response.statusCode == 200;

    // --- MOCK ---
    await Future.delayed(const Duration(milliseconds: 500));
    return true;
  }

  // ── Datos mock ──────────────────────────────────────────────────

  List<EntradaReparto> _generarEntradasMock(DateTime fecha) {
    return [
      EntradaReparto(
        nroRto: 2,
        fecha: fecha,
        dispensers: [
          DispenserEntrada(
            codigoBarras: 'DSP-100-P',
            fechaHora: DateTime.now().subtract(const Duration(hours: 4)),
            embolsado: true,
          ),
          DispenserEntrada(
            codigoBarras: 'DSP-101-M',
            fechaHora: DateTime.now().subtract(const Duration(hours: 4)),
          ),
        ],
        confirmado: true,
      ),
      EntradaReparto(
        nroRto: 7,
        fecha: fecha,
        dispensers: [
          DispenserEntrada(
            codigoBarras: 'DSP-200-P',
            fechaHora: DateTime.now().subtract(const Duration(hours: 2)),
          ),
          DispenserEntrada(
            codigoBarras: 'DSP-201-P',
            fechaHora: DateTime.now().subtract(const Duration(hours: 2)),
            embolsado: true,
          ),
          DispenserEntrada(
            codigoBarras: 'DSP-202-M',
            fechaHora: DateTime.now().subtract(const Duration(hours: 2)),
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
