import 'dart:convert';
import 'dart:io';

import 'package:detetive_forense/games/detetive_forense/models/game_models.dart';
import 'package:detetive_forense/games/detetive_forense/network/local_host_server.dart';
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
    final latestVoiceLevels = <String, Map<String, double>>{};
    final sockets = <String, WebSocket>{};

    Future<void> connectPlayer(String id, String name) async {
      final ws = await WebSocket.connect('ws://127.0.0.1:${info.port}/ws');
      sockets[id] = ws;
      ws.listen((raw) {
        final msg = jsonDecode(raw as String) as Map<String, dynamic>;
        if (msg['type'] == 'state') {
          latestByPlayer[id] =
              GameState.fromJson(msg['state'] as Map<String, dynamic>);
        } else if (msg['type'] == 'voice_levels') {
          final levels = (msg['levels'] as Map<String, dynamic>?) ?? {};
          latestVoiceLevels[id] =
              levels.map((k, v) => MapEntry(k, (v as num).toDouble()));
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

    // Testa atividade vocal em tempo real (overlay estilo Discord) + limpeza ao mutar
    sockets['p2']!.add(jsonEncode({
      'type': 'voice_activity',
      'isSpeaking': true,
      'level': 0.72,
    }));
    await Future<void>.delayed(const Duration(milliseconds: 120));
    expect(latestVoiceLevels['p3']?['p2'], closeTo(0.72, 0.01));

    // Testa toggle de microfone sincronizado na rede (mutar zera atividade vocal!)
    sockets['p2']!.add(jsonEncode({'type': 'toggle_mute', 'isMuted': true}));
    await Future<void>.delayed(const Duration(milliseconds: 150));
    expect(latestByPlayer['p3']!.playerById('p2')!.isMuted, isTrue);
    expect(latestVoiceLevels['p3']?['p2'], isNull);

    for (final ws in sockets.values) {
      await ws.close();
    }
    await server.stop();
  });
}
