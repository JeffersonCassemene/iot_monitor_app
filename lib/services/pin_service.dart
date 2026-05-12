import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class PinService {
  static const _storage = FlutterSecureStorage();
  static const _pinKey = 'app_pin';
  static const _pinEnabledKey = 'pin_enabled';

  // Verificar se PIN está configurado
  Future<bool> isPinEnabled() async {
    final enabled = await _storage.read(key: _pinEnabledKey);
    return enabled == 'true';
  }

  // Configurar PIN
  Future<void> setPin(String pin) async {
    await _storage.write(key: _pinKey, value: pin);
    await _storage.write(key: _pinEnabledKey, value: 'true');
  }

  // Validar PIN
  Future<bool> validatePin(String pin) async {
    final savedPin = await _storage.read(key: _pinKey);
    return savedPin == pin;
  }

  // Desabilitar PIN
  Future<void> disablePin() async {
    await _storage.delete(key: _pinKey);
    await _storage.write(key: _pinEnabledKey, value: 'false');
  }

  // Verificar se tem PIN configurado
  Future<bool> hasPin() async {
    final pin = await _storage.read(key: _pinKey);
    return pin != null && pin.isNotEmpty;
  }

  // Obter PIN (apenas para configuraçÀo)
  Future<String?> getPin() async {
    return await _storage.read(key: _pinKey);
  }
}


