import 'dart:io';

import '../models/common_network_models.dart';
import 'network_info_service.dart';

bool get supportsEmbeddedServerImpl => true;

bool _isWifiInterface(String name) {
  final lower = name.toLowerCase();
  return lower.contains('wlan') ||
      lower.contains('wi-fi') ||
      lower.contains('wifi') ||
      lower.startsWith('wl') ||
      lower == 'en0' || // Padrão Wi-Fi no iOS e macOS
      lower.startsWith('bridge') || // Acesso Pessoal (Hotspot) no iPhone
      lower.startsWith('ap');
}

bool _isLanInterface(String name) {
  final lower = name.toLowerCase();
  return lower.contains('eth') ||
      lower.contains('ethernet') ||
      lower.startsWith('en') ||
      lower.contains('lan');
}

bool _isPrivateIpv4(String ip) {
  return ip.startsWith('192.168.') ||
      ip.startsWith('10.') ||
      RegExp(r'^172\.(1[6-9]|2[0-9]|3[0-1])\.').hasMatch(ip);
}

Future<List<LocalNetworkAddress>> listLocalAddressesImpl() async {
  try {
    final interfaces = await NetworkInterface.list(
      includeLoopback: false,
      type: InternetAddressType.IPv4,
    );

    final wifiList = <LocalNetworkAddress>[];
    final lanList = <LocalNetworkAddress>[];
    final otherList = <LocalNetworkAddress>[];

    for (final iface in interfaces) {
      final name = iface.name;
      // Ignora interfaces virtuais/celulares/internas (VPN, Docker, 5G/4G pdp_ip, AWDL)
      final lower = name.toLowerCase();
      final isVirtual = lower.contains('vethernet') ||
          lower.contains('docker') ||
          lower.contains('vbox') ||
          lower.contains('vmware') ||
          lower.contains('tun') ||
          lower.contains('wg') ||
          lower.startsWith('pdp_ip') ||
          lower.startsWith('ipsec') ||
          lower.startsWith('awdl') ||
          lower.startsWith('llw') ||
          lower.startsWith('anpi');

      for (final addr in iface.addresses) {
        final ip = addr.address;
        if (addr.isLoopback || ip.startsWith('169.254.')) continue;

        if (_isWifiInterface(name) && !isVirtual) {
          wifiList.add(LocalNetworkAddress(
            ip: ip,
            interfaceName: name,
            type: NetworkConnectionType.wifi,
          ));
        } else if (_isLanInterface(name) && !isVirtual) {
          lanList.add(LocalNetworkAddress(
            ip: ip,
            interfaceName: name,
            type: NetworkConnectionType.lan,
          ));
        } else if (_isPrivateIpv4(ip) && !isVirtual) {
          lanList.add(LocalNetworkAddress(
            ip: ip,
            interfaceName: name,
            type: NetworkConnectionType.lan,
          ));
        } else {
          otherList.add(LocalNetworkAddress(
            ip: ip,
            interfaceName: name,
            type: NetworkConnectionType.lan,
          ));
        }
      }
    }

    // Sempre mantém Wi-Fi primeiro (fonte primária da conexão entre os jogadores).
    return [...wifiList, ...lanList, ...otherList];
  } catch (_) {
    return const [];
  }
}
