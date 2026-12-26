import '../models/common_network_models.dart';
import 'network_info_stub.dart'
    if (dart.library.io) 'network_info_io.dart' as impl;

class LocalNetworkAddress {
  final String ip;
  final String interfaceName;
  final NetworkConnectionType type;

  const LocalNetworkAddress({
    required this.ip,
    required this.interfaceName,
    required this.type,
  });
}

class NetworkInfoService {
  /// Retorna todos os endereços IPv4 locais, ordenados com Wi-Fi como fonte primária
  /// e LAN como secundária (conforme requisito não-funcional do README).
  static Future<List<LocalNetworkAddress>> listLocalAddresses() =>
      impl.listLocalAddressesImpl();

  /// Seleciona o endereço preferencial de acordo com o modo escolhido (Wi-Fi primário por padrão).
  static Future<LocalNetworkAddress> pickPrimaryAddress({
    NetworkConnectionType preferred = NetworkConnectionType.wifi,
  }) async {
    final all = await listLocalAddresses();
    if (all.isEmpty) {
      return LocalNetworkAddress(
        ip: '127.0.0.1',
        interfaceName: 'local',
        type: preferred,
      );
    }
    for (final addr in all) {
      if (addr.type == preferred) return addr;
    }
    // Fallback: prioriza sempre Wi-Fi se existir, depois LAN.
    for (final addr in all) {
      if (addr.type == NetworkConnectionType.wifi) return addr;
    }
    return all.first;
  }

  static bool get supportsEmbeddedServer => impl.supportsEmbeddedServerImpl;
}
