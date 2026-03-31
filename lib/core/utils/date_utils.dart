import 'package:intl/intl.dart';

class AppDateUtils {
  AppDateUtils._();

  static final _formatoFecha = DateFormat('dd/MM/yyyy');
  static final _formatoFechaApi = DateFormat('yyyy-MM-dd');
  static final _formatoHora = DateFormat('HH:mm:ss');

  static String formatearFecha(DateTime fecha) => _formatoFecha.format(fecha);
  static String formatearFechaApi(DateTime fecha) =>
      _formatoFechaApi.format(fecha);
  static String formatearHora(DateTime fecha) => _formatoHora.format(fecha);
  static String formatearFechaHora(DateTime fecha) =>
      '${_formatoFecha.format(fecha)} ${_formatoHora.format(fecha)}';
}
