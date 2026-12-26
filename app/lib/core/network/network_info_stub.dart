import '../models/common_network_models.dart';
import 'network_info_service.dart';

bool get supportsEmbeddedServerImpl => false;

Future<List<LocalNetworkAddress>> listLocalAddressesImpl() async {
  return const [
    LocalNetworkAddress(
      ip: '127.0.0.1',
      interfaceName: 'navegador',
      type: NetworkConnectionType.wifi,
    ),
  ];
}
