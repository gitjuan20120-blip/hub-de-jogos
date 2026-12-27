import 'dart:convert';
import 'dart:io';

import 'package:detetive_forense/core/network/lan_discovery_service.dart';
import 'package:detetive_forense/games/command_nature/data/cn_catalog.dart';
import 'package:detetive_forense/games/command_nature/network/cn_host_server.dart';
import 'package:detetive_forense/games/coup/data/coup_catalog.dart';
import 'package:detetive_forense/games/coup/models/coup_models.dart';
import 'package:detetive_forense/games/coup/network/coup_host_server.dart';
import 'package:detetive_forense/games/detetive_forense/network/local_host_server.dart';
import 'package:detetive_forense/games/fishing/data/fishing_catalog.dart';
import 'package:detetive_forense/games/fishing/network/fishing_host_server.dart';
import 'package:detetive_forense/games/flip7/data/flip7_catalog.dart';
import 'package:detetive_forense/games/flip7/network/flip7_host_server.dart';
import 'package:detetive_forense/games/scout/data/scout_catalog.dart';
import 'package:detetive_forense/games/scout/network/scout_host_server.dart';
import 'package:detetive_forense/games/the_mind/data/the_mind_catalog.dart';
import 'package:detetive_forense/games/the_mind/network/the_mind_host_server.dart';
import 'package:detetive_forense/games/uno/data/uno_catalog.dart';
import 'package:detetive_forense/games/uno/network/uno_host_server.dart';
import 'package:detetive_forense/games/unstable_unicorns/data/uu_catalog.dart';
import 'package:detetive_forense/games/unstable_unicorns/network/uu_host_server.dart';
import 'package:detetive_forense/hub/game_registry.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Isolamento entre Jogos e Integridade do Hub', () {
    test('Todos os 9 jogos possuem IDs, títulos, ícones e portas padrão exclusivos', () {
      final games = GameRegistry.games;
      expect(games.length, 9);

      final ids = games.map((g) => g.id).toSet();
      final titles = games.map((g) => g.title).toSet();
      final icons = games.map((g) => g.iconAssetPath).toSet();

      expect(ids.length, 9);
      expect(titles.length, 9);
      expect(icons.length, 9);
      expect(
        titles,
        containsAll([
          'Deception',
          'Coup',
          'UNO',
          'Fishing',
          'Flip 7',
          'Scout',
          'The Mind',
          'Unstable Unicorns',
          'Command of Nature',
        ]),
      );

      // Portas TCP/WebSocket únicas e distintas da porta UDP de descoberta (4546)
      final ports = {
        LanDiscoveryService.discoveryPort,
        LocalHostServer.defaultPort,
        CoupHostServer.defaultPort,
        UnoHostServer.defaultPort,
        FishingHostServer.defaultPort,
        Flip7HostServer.defaultPort,
        ScoutHostServer.defaultPort,
        TheMindHostServer.defaultPort,
        UuHostServer.defaultPort,
        CnHostServer.defaultPort,
      };
      expect(ports.length, 10);

      // Todos os ícones do Hub existem no disco e arquivos removidos não existem mais
      expect(File('assets/hub/app_icon_hub.png').existsSync(), isTrue);
      for (final g in games) {
        expect(File(g.iconAssetPath).existsSync(), isTrue, reason: g.iconAssetPath);
      }
      expect(File('assets/items/bullet.jpg').existsSync(), isFalse);
      expect(File('assets/games/fishing/icone.png').existsSync(), isFalse);

      // Assets principais de cada jogo existem
      expect(File(CoupCatalog.coinsAssetPath).existsSync(), isTrue);
      expect(File(UnoCatalog.cardBackPath).existsSync(), isTrue);
      expect(File(FishingCatalog.boatAssetPath).existsSync(), isTrue);
      expect(File(Flip7Catalog.cardBackPath).existsSync(), isTrue);
      expect(File(ScoutCatalog.scoutChipPath).existsSync(), isTrue);
      expect(File(TheMindCatalog.lifeCardPath).existsSync(), isTrue);
      expect(File(UuCatalog.cardBackPath).existsSync(), isTrue);
      expect(File(UuCatalog.turnReferencePath).existsSync(), isTrue);
      expect(File(CnCatalog.hubIconPath).existsSync(), isTrue);
      expect(File(CnCatalog.shieldTokenPath).existsSync(), isTrue);
      expect(File(CnCatalog.boostTokenPath).existsSync(), isTrue);
    });

    test('Servidor WebSocket rejeita conexão cruzada de outro jogo (sem sobreposição)', () async {
      final coupServer = CoupHostServer();
      final info = await coupServer.start(
        roomName: 'Mesa Coup Isolada',
        hostId: 'host_coup',
        hostName: 'Anfitrião',
        targetPlayerCount: 4,
        deckMode: CoupDeckMode.allSix,
        port: 0,
      );

      final ws = await WebSocket.connect('ws://127.0.0.1:${info.port}/ws');
      final firstReplyFuture = ws.first;

      // Simula um cliente de UNO tentando entrar manualmente na porta de uma sala de Coup
      ws.add(jsonEncode({
        'type': 'join',
        'gameId': 'uno',
        'playerId': 'intruder_uno',
        'name': 'Jogador UNO',
      }));

      final replyRaw = await firstReplyFuture.timeout(const Duration(seconds: 4));
      final reply = jsonDecode(replyRaw as String) as Map<String, dynamic>;
      expect(reply['type'], 'error');
      expect((reply['message'] as String), contains('Coup'));

      // Garante que nenhum jogador intruso vazou para o estado da sala
      expect(coupServer.authoritativeState!.players.length, 1);
      expect(coupServer.authoritativeState!.players.first.id, 'host_coup');

      await ws.close();
      await coupServer.stop();
    });

    test('Servidor Deception rejeita cliente de Flip 7 e inclui gameId no broadcast', () async {
      final deceptionServer = LocalHostServer();
      final info = await deceptionServer.start(
        roomName: 'Cena Isolada',
        hostId: 'host_dec',
        hostName: 'Anfitrião',
        targetPlayerCount: 5,
        preferredConnection: NetworkConnectionType.wifi,
        port: 0,
      );

      // 1) Rejeição cruzada (Flip 7 -> Deception)
      final wrongWs = await WebSocket.connect('ws://127.0.0.1:${info.port}/ws');
      final wrongReplyFuture = wrongWs.first;
      wrongWs.add(jsonEncode({
        'type': 'join',
        'gameId': 'flip7',
        'playerId': 'intruder_f7',
        'name': 'Intruso',
      }));
      final wrongReply =
          jsonDecode((await wrongReplyFuture.timeout(const Duration(seconds: 4))) as String)
              as Map<String, dynamic>;
      expect(wrongReply['type'], 'error');
      expect((wrongReply['message'] as String), contains('Deception'));
      await wrongWs.close();

      // 2) Conexão legítima do mesmo jogo recebe state com gameId correto
      final rightWs = await WebSocket.connect('ws://127.0.0.1:${info.port}/ws');
      final rightReplyFuture = rightWs.first;
      rightWs.add(jsonEncode({
        'type': 'join',
        'gameId': 'detetive_forense',
        'playerId': 'det_2',
        'name': 'Detetive 2',
      }));
      final rightReply =
          jsonDecode((await rightReplyFuture.timeout(const Duration(seconds: 4))) as String)
              as Map<String, dynamic>;
      expect(rightReply['type'], 'state');
      expect(rightReply['gameId'], 'detetive_forense');

      await rightWs.close();
      await deceptionServer.stop();
    });
  });
}
