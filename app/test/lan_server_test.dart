import 'dart:convert';
import 'dart:io';

import 'package:detetive_forense/models/game_models.dart';
import 'package:detetive_forense/network/local_host_server.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Servidor Wi-Fi/LAN embarcado conecta 4 jogadores via WebSocket e mantém sigilo de papéis', () async {
    final server = LocalHostServer();
    final info = await server.start(
      roomName: 'Sala LAN Teste',
      hostId: 'h1',
      hostName: 'Anfitrião',
      targetPlayerCount: 4,
      preferredConnection: NetworkConnectionType.wifi,
      port: 0,
    );

    final latestByPlayer = <String, GameState>{};
    final sockets = <String, WebSocket>{};

    Future<void> connectPlayer(String id, String name) async {
      final ws = await WebSocket.connect('ws://127.0.0.1:${info.port}/ws');
      sockets[id] = ws;
      ws.listen((raw) {
        final msg = jsonDecode(raw as String) as Map<String, dynamic>;
        if (msg['type'] == 'state') {
          latestByPlayer[id] =
              GameState.fromJson(msg['state'] as Map<String, dynamic>);
        }
      });
      ws.add(jsonEncode({'type': 'join', 'playerId': id, 'name': name}));
    }

    await connectPlayer('h1', 'Anfitrião');
    await connectPlayer('p2', 'Alice');
    await connectPlayer('p3', 'Bruno');
    await connectPlayer('p4', 'Carla');

    await Future<void>.delayed(const Duration(milliseconds: 250));

    expect(latestByPlayer['h1']?.players.length, 4);
    expect(latestByPlayer['p4']?.roomCode, info.roomCode);

    // Anfitrião inicia partida
    sockets['h1']!.add(jsonEncode({'type': 'start_game'}));
    await Future<void>.delayed(const Duration(milliseconds: 250));

    final auth = server.authoritativeState!;
    expect(auth.phase, GamePhase.roleReveal);
    expect(auth.scientistId, isNotNull);
    expect(auth.murdererId, isNotNull);

    // Verifica que nenhum investigador recebeu o murdererId pela rede!
    for (final p in auth.players) {
      if (p.id != auth.scientistId && p.id != auth.murdererId) {
        final view = latestByPlayer[p.id]!;
        expect(view.murdererId, isNull);
        expect(view.chosenWeaponId, isNull);
      }
    }

    // Testa toggle de microfone sincronizado na rede
    sockets['p2']!.add(jsonEncode({'type': 'toggle_mute', 'isMuted': true}));
    await Future<void>.delayed(const Duration(milliseconds: 150));
    expect(latestByPlayer['p3']!.playerById('p2')!.isMuted, isTrue);

    for (final ws in sockets.values) {
      await ws.close();
    }
    await server.stop();
  });
}
