import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:detetive_forense/core/network/online_server_config.dart';
import 'package:detetive_forense/online/online_hub_server.dart';
import 'package:flutter_test/flutter_test.dart';

Future<Map<String, dynamic>> _nextMessageOfType(
  StreamIterator<dynamic> it,
  String expectedType,
) async {
  while (await it.moveNext().timeout(const Duration(seconds: 5))) {
    final decoded = jsonDecode(it.current as String) as Map<String, dynamic>;
    if (decoded['type'] == expectedType) return decoded;
  }
  throw StateError('Stream closed before $expectedType');
}

void main() {
  group('Servidor Online Unificado (Desktop PC / Mobile / 8 Jogos)', () {
    late OnlineHubServer server;
    late int port;

    setUp(() async {
      server = OnlineHubServer();
      port = await server.start(address: InternetAddress.loopbackIPv4, port: 0);
    });

    tearDown(() async {
      await server.stop();
    });

    test('Normalização de URLs do cliente OnlineServerConfig', () {
      expect(
        OnlineServerConfig.normalizeServerUrl('hub-de-jogos.onrender.com/'),
        'https://hub-de-jogos.onrender.com',
      );
      expect(
        OnlineServerConfig.normalizeServerUrl('http://127.0.0.1:8080/ws/online'),
        'http://127.0.0.1:8080',
      );
      expect(
        OnlineServerConfig.buildWebSocketUri('https://hub.example.com')
            .toString(),
        'wss://hub.example.com/ws/online',
      );
      expect(
        OnlineServerConfig.buildWebSocketUri('http://127.0.0.1:8080')
            .toString(),
        'ws://127.0.0.1:8080/ws/online',
      );
      final parsed = OnlineServerConfig.parseInviteCode(
        'HUB|https://meu-hub.onrender.com|rats_relics|wacd',
      );
      expect(parsed, isNotNull);
      expect(parsed!.serverUrl, 'https://meu-hub.onrender.com');
      expect(parsed.gameId, 'rats_relics');
      expect(parsed.roomCode, 'WACD');
    });

    test('Endpoint HTTP /api/health e WebSocket ping/pong reportam os 8 jogos', () async {
      final client = HttpClient();
      final req = await client.get('127.0.0.1', port, '/api/health');
      final resp = await req.close();
      expect(resp.statusCode, 200);
      final body =
          jsonDecode(await resp.transform(utf8.decoder).join()) as Map<String, dynamic>;
      expect(body['ok'], isTrue);
      expect((body['games'] as List).length, 8);
      client.close();

      final ws = await WebSocket.connect('ws://127.0.0.1:$port/ws/online');
      final it = StreamIterator(ws);
      ws.add(jsonEncode({'type': 'ping'}));
      final pong = await _nextMessageOfType(it, 'pong');
      expect(pong['games'], 8);
      await ws.close();
    });

    test('Fluxo Multiplayer Online completo: criar sala Rats & Relics, listar, entrar por código, iniciar e sincronizar jogada', () async {
      final wsHost = await WebSocket.connect('ws://127.0.0.1:$port/ws/online');
      final itHost = StreamIterator(wsHost);

      // 1) Host cria sala online de Rats & Relics
      wsHost.add(jsonEncode({
        'type': 'create_room',
        'gameId': 'rats_relics',
        'roomName': 'Clube Online',
        'playerId': 'host_1',
        'name': 'Ana',
        'targetPlayerCount': 2,
      }));
      final hostState1 = await _nextMessageOfType(itHost, 'state');
      expect(hostState1['gameId'], 'rats_relics');
      final roomCode = (hostState1['state'] as Map)['roomCode'] as String;
      expect(roomCode.length, 4);

      // 2) Consulta salas abertas via WS list_rooms
      final wsBrowse = await WebSocket.connect('ws://127.0.0.1:$port/ws/online');
      final itBrowse = StreamIterator(wsBrowse);
      wsBrowse.add(jsonEncode({'type': 'list_rooms', 'gameId': 'rats_relics'}));
      final roomsResp = await _nextMessageOfType(itBrowse, 'rooms_list');
      final rooms = roomsResp['rooms'] as List;
      expect(rooms.length, 1);
      expect((rooms.first as Map)['roomCode'], roomCode);
      await wsBrowse.close();

      // 3) Rejeição cruzada: cliente UNO tentando entrar na sala de Rats & Relics
      final wsWrong = await WebSocket.connect('ws://127.0.0.1:$port/ws/online');
      final itWrong = StreamIterator(wsWrong);
      wsWrong.add(jsonEncode({
        'type': 'join',
        'gameId': 'uno',
        'roomCode': roomCode,
        'playerId': 'wrong_1',
        'name': 'Intruso',
      }));
      final errMsg = await _nextMessageOfType(itWrong, 'error');
      expect((errMsg['message'] as String), contains('outro jogo'));
      await wsWrong.close();

      // 4) Segundo jogador entra pelo código de 4 letras
      final wsGuest = await WebSocket.connect('ws://127.0.0.1:$port/ws/online');
      final itGuest = StreamIterator(wsGuest);
      wsGuest.add(jsonEncode({
        'type': 'join',
        'gameId': 'rats_relics',
        'roomCode': roomCode,
        'playerId': 'guest_2',
        'name': 'Bruno',
      }));
      final guestState1 = await _nextMessageOfType(itGuest, 'state');
      expect(((guestState1['state'] as Map)['players'] as List).length, 2);

      // Sinalização WebRTC bidirecional (`rtc_peer_joined`)
      final hostPeerNotice = await _nextMessageOfType(itHost, 'rtc_peer_joined');
      expect(hostPeerNotice['peerId'], 'guest_2');

      // 5) Host inicia partida; mãos são entregues e ocultadas do adversário!
      wsHost.add(jsonEncode({'type': 'start_game'}));
      final hostStarted = await _nextMessageOfType(itHost, 'state');
      final guestStarted = await _nextMessageOfType(itGuest, 'state');
      final hostPlayers = (hostStarted['state'] as Map)['players'] as List;
      final guestPlayers = (guestStarted['state'] as Map)['players'] as List;

      // Host vê suas 3 cartas e 0 do guest; Guest vê suas 3 cartas e 0 do host
      expect((hostPlayers[0] as Map)['handRats'].length, 3);
      expect((hostPlayers[1] as Map)['handRats'].length, 0);
      expect((guestPlayers[0] as Map)['handRats'].length, 0);
      expect((guestPlayers[1] as Map)['handRats'].length, 3);

      // 6) Jogador ativo compra um par e ambos recebem o novo turno sincronizado!
      final activeIdx = (hostStarted['state'] as Map)['activePlayerIndex'] as int;
      final activeWs = activeIdx == 0 ? wsHost : wsGuest;
      activeWs.add(jsonEncode({'type': 'draw_pair'}));

      final hostAfterDraw = await _nextMessageOfType(itHost, 'state');
      final guestAfterDraw = await _nextMessageOfType(itGuest, 'state');
      expect((hostAfterDraw['state'] as Map)['turnNumber'], 2);
      expect((guestAfterDraw['state'] as Map)['turnNumber'], 2);

      await wsGuest.close();
      await wsHost.close();
    });

    test('Suporte multi-jogo simultâneo: salas paralelas de UNO e The Mind coexistem isoladas', () async {
      final wsUno = await WebSocket.connect('ws://127.0.0.1:$port/ws/online');
      final itUno = StreamIterator(wsUno);
      wsUno.add(jsonEncode({
        'type': 'create_room',
        'gameId': 'uno',
        'roomName': 'Mesa UNO',
        'playerId': 'u1',
        'name': 'Carla',
        'targetPlayerCount': 2,
        'allowStacking': true,
      }));
      final unoState = await _nextMessageOfType(itUno, 'state');
      expect(unoState['gameId'], 'uno');

      final wsMind = await WebSocket.connect('ws://127.0.0.1:$port/ws/online');
      final itMind = StreamIterator(wsMind);
      wsMind.add(jsonEncode({
        'type': 'create_room',
        'gameId': 'the_mind',
        'roomName': 'Mesa Mind',
        'playerId': 'm1',
        'name': 'Diego',
        'targetPlayerCount': 2,
      }));
      final mindState = await _nextMessageOfType(itMind, 'state');
      expect(mindState['gameId'], 'the_mind');

      expect(server.activeRoomCount, 2);
      expect(server.listRoomsJson(gameId: 'uno').length, 1);
      expect(server.listRoomsJson(gameId: 'the_mind').length, 1);

      await wsUno.close();
      await wsMind.close();
    });
  });
}
