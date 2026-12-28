import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../voice/voice_chat_service.dart';
import 'p2p_online_transport.dart';

/// Ponte reutilizável que integra o transporte Online P2P (`P2pOnlineHost` /
/// `P2pOnlineClient`) + Chat de Voz WebRTC (STUN/TURN, sem eco) em qualquer
/// controlador de sessão dos jogos do Hub.
class P2pSessionBridge {
  P2pOnlineHost? _host;
  P2pOnlineClient? _client;
  VoiceChatService? _voice;

  String? _gameId;
  String? _hostPlayerId;
  final Map<String, String> _peerToPlayerId = {};
  final Map<String, String> _playerToPeerId = {};
  final Map<String, double> _hostVoiceLevels = {};

  void Function(Map<String, double> levels)? _onVoiceLevelsUpdated;
  VoidCallback? _onStatusNotify;
  String _statusText = '';

  bool get isActive => _host != null || _client != null;
  bool get isHost => _host != null;
  bool get isClient => _client != null;
  String get statusText => _statusText;
  List<String> get connectedRelays =>
      _host?.connectedRelayNames ?? _client?.connectedRelayNames ?? const [];
  int get remotePeersCount => _host?.connectedPeerIds.length ?? 0;

  static String generateRoomCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rng = Random();
    return List.generate(4, (_) => chars[rng.nextInt(chars.length)]).join();
  }

  /// Inicia o Anfitrião Online P2P nos relays públicos (EMQX/HiveMQ/Mosquitto)
  /// e configura o Chat de Voz WebRTC com os mesmos servidores ICE (STUN/TURN).
  Future<({bool ok, String? error})> startHost({
    required String gameId,
    required String gameDisplayName,
    required String roomCode,
    required String hostPlayerId,
    required String roomName,
    required String hostName,
    required P2pIceConfig iceConfig,
    required VoiceChatService voice,
    required void Function(String peerId, String playerId, String name)
        onClientJoin,
    required void Function(String playerId, Map<String, dynamic> payload)
        onClientAction,
    required void Function(String playerId) onClientDisconnected,
    required void Function(Map<String, double> levels) onVoiceLevelsUpdated,
    required VoidCallback onStatusNotify,
  }) async {
    await stop();
    _gameId = gameId;
    _hostPlayerId = hostPlayerId;
    _voice = voice;
    _onVoiceLevelsUpdated = onVoiceLevelsUpdated;
    _onStatusNotify = onStatusNotify;
    _statusText = 'Iniciando sala Online P2P...';
    onStatusNotify();

    final host = P2pOnlineHost(
      gameId: gameId,
      roomCode: roomCode,
      hostPeerId: hostPlayerId,
      roomName: roomName,
      hostName: hostName,
      iceConfig: iceConfig,
      onPeerMessage: (peerId, decoded) {
        final type = decoded['type'] as String? ?? '';
        if (type == 'join') {
          final incomingGameId = decoded['gameId'] as String?;
          if (incomingGameId != null &&
              incomingGameId.isNotEmpty &&
              incomingGameId != gameId) {
            _host?.sendToPeer(peerId, {
              'type': 'error',
              'message': 'Esta sala Online P2P é de $gameDisplayName.',
            });
            return;
          }
          final pid = decoded['playerId'] as String? ?? peerId;
          final name = decoded['name'] as String? ?? 'Jogador';
          onClientJoin(peerId, pid, name);
          return;
        }

        final boundPid = _peerToPlayerId[peerId];
        if (boundPid == null) return;

        if (type == 'voice_ready') {
          notifyVoicePeerJoined(boundPid);
          return;
        }
        if (type == 'voice_activity') {
          final lvl =
              ((decoded['level'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 1.0);
          final speaking = decoded['isSpeaking'] as bool? ?? false;
          updateHostVoiceLevel(boundPid, speaking ? lvl : 0.0);
          return;
        }
        if (type == 'rtc_offer' || type == 'rtc_answer' || type == 'rtc_ice') {
          relayVoiceSignal(boundPid, decoded);
          return;
        }

        onClientAction(boundPid, decoded);
      },
      onPeerDisconnected: (peerId) {
        final pid = _peerToPlayerId.remove(peerId);
        if (pid == null) return;
        _playerToPeerId.remove(pid);
        _hostVoiceLevels.remove(pid);
        _voice?.removePeer(pid);
        for (final otherPeer in _playerToPeerId.values.toList()) {
          _host?.sendToPeer(
            otherPeer,
            {'type': 'rtc_peer_left', 'peerId': pid},
          );
        }
        onClientDisconnected(pid);
      },
      onStatusChanged: (st) {
        _statusText = st;
        _onStatusNotify?.call();
      },
    );
    _host = host;

    final started = await host.start();
    if (!started) {
      final err = host.statusText;
      await stop();
      return (ok: false, error: err);
    }

    unawaited(voice.initialize(
      selfId: hostPlayerId,
      signalSender: (sig) => relayVoiceSignal(hostPlayerId, sig),
      onLocalActivity: (level, speaking) =>
          updateHostVoiceLevel(hostPlayerId, speaking ? level : 0.0),
      iceServers: iceConfig.toIceServersList(),
    ));

    return (ok: true, error: null);
  }

  /// Vincula o peer WebRTC ao `playerId` recém-aceito na sala e inicia
  /// o pareamento do Chat de Voz com os demais participantes.
  void bindAcceptedClient(String peerId, String playerId) {
    _peerToPlayerId[peerId] = playerId;
    _playerToPeerId[playerId] = peerId;
    notifyVoicePeerJoined(playerId);
  }

  void notifyVoicePeerJoined(String newPid) {
    final hostId = _hostPlayerId;
    if (hostId != null && newPid != hostId) {
      _voice?.onPeerJoined(newPid);
      final newPeerId = _playerToPeerId[newPid];
      if (newPeerId != null) {
        _host?.sendToPeer(
          newPeerId,
          {'type': 'rtc_peer_joined', 'peerId': hostId},
        );
      }
    }
    final newPeerId = _playerToPeerId[newPid];
    for (final entry in _playerToPeerId.entries.toList()) {
      if (entry.key == newPid) continue;
      _host?.sendToPeer(
        entry.value,
        {'type': 'rtc_peer_joined', 'peerId': newPid},
      );
      if (newPeerId != null) {
        _host?.sendToPeer(
          newPeerId,
          {'type': 'rtc_peer_joined', 'peerId': entry.key},
        );
      }
    }
  }

  void relayVoiceSignal(String fromPid, Map<String, dynamic> signal) {
    final targetPid = signal['to'] as String?;
    // Blindagem contra retorno/eco: nunca encaminhar sinal para o próprio remetente.
    if (targetPid == null || targetPid == fromPid) return;
    final routed = {...signal, 'from': fromPid};
    if (targetPid == _hostPlayerId) {
      _voice?.handleSignal(routed);
      return;
    }
    final targetPeerId = _playerToPeerId[targetPid];
    if (targetPeerId != null) {
      _host?.sendToPeer(targetPeerId, routed);
    }
  }

  void updateHostVoiceLevel(String pid, double level) {
    _hostVoiceLevels[pid] = level;
    _onVoiceLevelsUpdated?.call(Map<String, double>.from(_hostVoiceLevels));
    for (final peerId in _playerToPeerId.values.toList()) {
      _host?.sendToPeer(peerId, {
        'type': 'voice_levels',
        'levels': _hostVoiceLevels,
      });
    }
  }

  void sendToPeer(String peerId, Map<String, dynamic> payload) {
    _host?.sendToPeer(peerId, payload);
  }

  void sendErrorToPeer(String peerId, String message) {
    _host?.sendToPeer(peerId, {'type': 'error', 'message': message});
  }

  void sendErrorToPlayer(String playerId, String message) {
    final peerId = _playerToPeerId[playerId];
    if (peerId != null) {
      _host?.sendToPeer(peerId, {'type': 'error', 'message': message});
    }
  }

  /// Envia o estado filtrado individualmente para cada jogador remoto conectado.
  void broadcastStatePerPlayer(
    Map<String, dynamic> Function(String playerId) stateJsonForPlayer,
  ) {
    final gid = _gameId;
    if (_host == null || gid == null) return;
    for (final entry in _playerToPeerId.entries.toList()) {
      _host?.sendToPeer(entry.value, {
        'type': 'state',
        'gameId': gid,
        'state': stateJsonForPlayer(entry.key),
      });
    }
  }

  /// Conecta um jogador convidado via Código da Sala (4 letras) e abre o túnel WebRTC.
  Future<({bool ok, String? error})> startClient({
    required String gameId,
    required String roomCode,
    required String clientPlayerId,
    required String playerName,
    required P2pIceConfig iceConfig,
    required VoiceChatService voice,
    required void Function(Map<String, dynamic> stateJson) onStateReceived,
    required void Function(String message) onErrorMessage,
    required void Function(Map<String, double> levels) onVoiceLevelsUpdated,
    required VoidCallback onDisconnected,
    required VoidCallback onStatusNotify,
  }) async {
    await stop();
    _gameId = gameId;
    _voice = voice;
    _onVoiceLevelsUpdated = onVoiceLevelsUpdated;
    _onStatusNotify = onStatusNotify;
    _statusText = 'Conectando Online P2P...';
    onStatusNotify();

    final cleanCode = roomCode.trim().toUpperCase();
    final firstStateCompleter = Completer<bool>();
    String? rejectError;

    final client = P2pOnlineClient(
      gameId: gameId,
      roomCode: cleanCode,
      clientPeerId: clientPlayerId,
      iceConfig: iceConfig,
      onMessage: (decoded) {
        final type = decoded['type'] as String? ?? '';
        if (type == 'state') {
          final stateGameId = decoded['gameId'] as String?;
          if (stateGameId != null && stateGameId != gameId) {
            rejectError = 'Esta sala pertence a outro jogo do Hub.';
            onErrorMessage(rejectError!);
            if (!firstStateCompleter.isCompleted) {
              firstStateCompleter.complete(false);
            }
            return;
          }
          final stateMap = decoded['state'] as Map<String, dynamic>?;
          if (stateMap != null) {
            onStateReceived(stateMap);
            if (!firstStateCompleter.isCompleted) {
              firstStateCompleter.complete(true);
            }
          }
        } else if (type == 'error') {
          final msg = decoded['message'] as String? ?? 'Erro na sala P2P.';
          rejectError = msg;
          onErrorMessage(msg);
          if (!firstStateCompleter.isCompleted) {
            firstStateCompleter.complete(false);
          }
        } else if (type == 'voice_levels') {
          final rawLevels =
              (decoded['levels'] as Map<String, dynamic>?) ?? const {};
          onVoiceLevelsUpdated(
            rawLevels.map((k, v) => MapEntry(k, (v as num).toDouble())),
          );
        } else if (type == 'rtc_peer_joined') {
          final peerId = decoded['peerId'] as String?;
          if (peerId != null) voice.onPeerJoined(peerId);
        } else if (type == 'rtc_peer_left') {
          final peerId = decoded['peerId'] as String?;
          if (peerId != null) voice.removePeer(peerId);
        } else if (type == 'rtc_offer' ||
            type == 'rtc_answer' ||
            type == 'rtc_ice') {
          unawaited(voice.handleSignal(decoded));
        }
      },
      onDisconnected: () {
        _statusText = 'Desconectado';
        if (!firstStateCompleter.isCompleted) {
          firstStateCompleter.complete(false);
        }
        onDisconnected();
      },
      onStatusChanged: (st) {
        _statusText = st;
        _onStatusNotify?.call();
      },
    );
    _client = client;

    final connected = await client.connect();
    if (!connected) {
      final err = client.lastError ?? 'Falha ao conectar via WebRTC P2P.';
      await stop();
      return (ok: false, error: err);
    }

    client.send({
      'type': 'join',
      'gameId': gameId,
      'playerId': clientPlayerId,
      'name': playerName,
    });

    final joined = await firstStateCompleter.future
        .timeout(const Duration(seconds: 7), onTimeout: () => false);
    if (!joined) {
      final err = rejectError ??
          'Túnel P2P abriu, mas o anfitrião não confirmou a entrada na sala.';
      await stop();
      return (ok: false, error: err);
    }

    unawaited(voice.initialize(
      selfId: clientPlayerId,
      signalSender: sendFromClient,
      onLocalActivity: (level, speaking) => sendFromClient({
        'type': 'voice_activity',
        'isSpeaking': speaking,
        'level': level,
      }),
      iceServers: iceConfig.toIceServersList(),
    ));

    return (ok: true, error: null);
  }

  void sendFromClient(Map<String, dynamic> payload) {
    _client?.send(payload);
  }

  Future<void> stop() async {
    await _client?.close();
    _client = null;
    await _host?.stop();
    _host = null;
    _peerToPlayerId.clear();
    _playerToPeerId.clear();
    _hostVoiceLevels.clear();
    _statusText = '';
    _voice = null;
    _onVoiceLevelsUpdated = null;
    _onStatusNotify = null;
    _hostPlayerId = null;
    _gameId = null;
  }
}
