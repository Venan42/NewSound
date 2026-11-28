import 'package:flutter/foundation.dart';

class Configuracao {
  Configuracao._();

  static const String _servidorManual = String.fromEnvironment('SERVIDOR');

  static String get servidor {
    if (_servidorManual.isNotEmpty) return _servidorManual;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return '10.0.2.2';
    }
    return '127.0.0.1';
  }

  // Portas publicadas no docker-compose.yml
  static const int portaEquipamentos = 5001;
  static const int portaComentarios = 5002;
  static const int portaCompras = 5003;
  static const int portaArquivos = 5010;

  static String get urlEquipamentos => 'http://$servidor:$portaEquipamentos';
  static String get urlComentarios => 'http://$servidor:$portaComentarios';
  static String get urlCompras => 'http://$servidor:$portaCompras';
  static String get urlArquivos => 'http://$servidor:$portaArquivos';
}