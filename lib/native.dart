import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

/// Ponte com o modulo nativo Android (leitura de ofertas + cartao flutuante).
/// No iOS nada disso existe: o sistema nao permite ler a tela de outro app.
class Native {
  static const MethodChannel _ch = MethodChannel('rotacerta/native');

  static bool get disponivel => Platform.isAndroid;

  static Future<void> salvarConfig(Map<String, dynamic> cfg) async {
    if (!disponivel) return;
    try {
      await _ch.invokeMethod('saveConfig', jsonEncode(cfg));
    } catch (_) {}
  }

  static Future<bool> servicoAtivo() async {
    if (!disponivel) return false;
    try {
      return (await _ch.invokeMethod('isServiceEnabled')) == true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> abrirAcessibilidade() async {
    if (!disponivel) return;
    try {
      await _ch.invokeMethod('openAccessibilitySettings');
    } catch (_) {}
  }

  static Future<void> abrirBateria() async {
    if (!disponivel) return;
    try {
      await _ch.invokeMethod('openBatterySettings');
    } catch (_) {}
  }

  /// true se o cartao de teste foi exibido (servico de acessibilidade ligado).
  static Future<bool> testarCartao() async {
    if (!disponivel) return false;
    try {
      return (await _ch.invokeMethod('testCard')) == true;
    } catch (_) {
      return false;
    }
  }

  static Future<List<Map<String, dynamic>>> ofertas() async {
    if (!disponivel) return [];
    try {
      final s = await _ch.invokeMethod('getOffers');
      if (s is String && s.isNotEmpty) {
        final l = jsonDecode(s);
        if (l is List) {
          return l
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      }
    } catch (_) {}
    return [];
  }

  static Future<void> limparOfertas() async {
    if (!disponivel) return;
    try {
      await _ch.invokeMethod('clearOffers');
    } catch (_) {}
  }

  static Future<void> abrirMapa(String endereco) async {
    if (!disponivel) return;
    try {
      await _ch.invokeMethod('openMap', endereco);
    } catch (_) {}
  }

  /// Ultimo texto lido da tela do app de corrida (para diagnostico/calibracao).
  static Future<String> ultimoTexto() async {
    if (!disponivel) return '';
    try {
      final s = await _ch.invokeMethod('getLastText');
      return s is String ? s : '';
    } catch (_) {
      return '';
    }
  }
}
