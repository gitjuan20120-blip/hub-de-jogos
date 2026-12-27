import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:web_socket_channel/web_socket_channel.dart';

/// Envelope de sinalização trocado no barramento multi-relay estilo Trystero (MQTT sobre WSS).
class P2pSignalMessage {
  final String msgId;
  final String from;
  final String? to; // null = broadcast para a sala
  final String type;
  final Map<String, dynamic> data;

  const P2pSignalMessage({
    required this.msgId,
    required this.from,
    required this.to,
    required this.type,
    required this.data,
  });

  Map<String, dynamic> toJson() => {
        'id': msgId,
        'from': from,
        if (to != null) 'to': to,
        'type': type,
        'data': data,
      };

  static P2pSignalMessage? tryParse(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final id = decoded['id'] as String?;
      final from = decoded['from'] as String?;
      final type = decoded['type'] as String?;
      if (id == null || from == null || type == null) return null;
      return P2pSignalMessage(
        msgId: id,
        from: from,
        to: decoded['to'] as String?,
        type: type,
        data: Map<String, dynamic>.from(
            (decoded['data'] as Map?) ?? const <String, dynamic>{}),
      );
    } catch (_) {
      return null;
    }
  }
}

class MqttDecodedPacket {
  final int type; // 2=CONNACK, 3=PUBLISH, 9=SUBACK, 13=PINGRESP
  final String? topic;
  final String? payload;

  const MqttDecodedPacket({required this.type, this.topic, this.payload});
}

/// Codec MQTT 3.1.1 puro em Dart (zero dependências extras; suporta pacotes grandes > 4 KB e framing parcial).
class MqttWireCodec {
  static List<int> encodeRemainingLength(int len) {
    final out = <int>[];
    var x = len;
    do {
      var b = x % 128;
      x ~/= 128;
      if (x > 0) b |= 0x80;
      out.add(b);
    } while (x > 0);
    return out;
  }

  static List<int> encodeUtf8String(String s) {
    final b = utf8.encode(s);
    return [(b.length >> 8) & 0xFF, b.length & 0xFF, ...b];
  }

  static Uint8List buildConnect(String clientId, {int keepAliveSeconds = 25}) {
    final body = <int>[
      ...encodeUtf8String('MQTT'),
      0x04, // MQTT 3.1.1
      0x02, // CleanSession
      (keepAliveSeconds >> 8) & 0xFF,
      keepAliveSeconds & 0xFF,
      ...encodeUtf8String(clientId),
    ];
    return Uint8List.fromList([0x10, ...encodeRemainingLength(body.length), ...body]);
  }

  static Uint8List buildSubscribe(int packetId, String topic) {
    final body = <int>[
      (packetId >> 8) & 0xFF,
      packetId & 0xFF,
      ...encodeUtf8String(topic),
      0x00, // QoS 0
    ];
    return Uint8List.fromList([0x82, ...encodeRemainingLength(body.length), ...body]);
  }

  static Uint8List buildPublish(String topic, String payload) {
    final body = <int>[
      ...encodeUtf8String(topic),
      ...utf8.encode(payload),
    ];
    return Uint8List.fromList([0x30, ...encodeRemainingLength(body.length), ...body]);
  }

  static Uint8List buildPingReq() => Uint8List.fromList(const [0xC0, 0x00]);
  static Uint8List buildDisconnect() => Uint8List.fromList(const [0xE0, 0x00]);

  /// Extrai todos os pacotes completos presentes em [buffer] e remove os bytes consumidos.
  static List<MqttDecodedPacket> drainPackets(List<int> buffer) {
    final out = <MqttDecodedPacket>[];
    var offset = 0;

    while (offset + 2 <= buffer.length) {
      final header = buffer[offset];
      final type = (header >> 4) & 0x0F;
      final qos = (header >> 1) & 0x03;

      var pos = offset + 1;
      var mult = 1;
      var remLen = 0;
      var completeHeader = false;
      while (pos < buffer.length) {
        final b = buffer[pos++];
        remLen += (b & 0x7F) * mult;
        if ((b & 0x80) == 0) {
          completeHeader = true;
          break;
        }
        mult *= 128;
        if (mult > 128 * 128 * 128) {
          // Cabeçalho inválido — descarta buffer inteiro com segurança
          buffer.clear();
          return out;
        }
      }

      if (!completeHeader || pos + remLen > buffer.length) {
        break; // Aguarda o restante dos bytes do próximo chunk WebSocket
      }

      final end = pos + remLen;
      if (type == 3 && pos + 2 <= end) {
        final tLen = (buffer[pos] << 8) | buffer[pos + 1];
        pos += 2;
        if (pos + tLen <= end) {
          final topic = utf8.decode(buffer.sublist(pos, pos + tLen),
              allowMalformed: true);
          pos += tLen;
          if (qos > 0 && pos + 2 <= end) {
            pos += 2; // pula Packet Identifier em QoS 1/2
          }
          final payload =
              utf8.decode(buffer.sublist(pos, end), allowMalformed: true);
          out.add(MqttDecodedPacket(type: type, topic: topic, payload: payload));
        }
      } else {
        out.add(MqttDecodedPacket(type: type));
      }

      offset = end;
    }

    if (offset > 0) {
      buffer.removeRange(0, offset);
    }
    return out;
  }
}

class MqttRelaySpec {
  final String name;
  final String url;

  const MqttRelaySpec(this.name, this.url);
}

class _MqttRelayConn {
  final MqttRelaySpec spec;
  WebSocketChannel? channel;
  StreamSubscription<dynamic>? sub;
  Timer? pingTimer;
  final List<int> rxBuffer = [];
  bool subscribed = false;

  _MqttRelayConn(this.spec);

  Future<void> close() async {
    pingTimer?.cancel();
    pingTimer = null;
    try {
      if (subscribed) {
        channel?.sink.add(MqttWireCodec.buildDisconnect());
      }
    } catch (_) {}
    await sub?.cancel();
    sub = null;
    try {
      await channel?.sink.close();
    } catch (_) {}
    channel = null;
    subscribed = false;
    rxBuffer.clear();
  }
}

/// Barramento de sinalização multi-relay estilo Trystero (estratégia MQTT sobre WSS).
///
/// Conecta em paralelo a 3 brokers públicos WSS (EMQX, HiveMQ, Mosquitto), fica pronto
/// assim que o primeiro responder e deduplica mensagens automaticamente por `msgId`.
/// Funciona em Android, iOS e Web sem servidor próprio!
class TrysteroMqttSignalingBus {
  static const List<MqttRelaySpec> defaultRelays = [
    MqttRelaySpec('EMQX', 'wss://broker.emqx.io:8084/mqtt'),
    MqttRelaySpec('HiveMQ', 'wss://broker.hivemq.com:8884/mqtt'),
    MqttRelaySpec('Mosquitto', 'wss://test.mosquitto.org:8081/mqtt'),
  ];

  final String gameId;
  final String roomCode;
  final String selfPeerId;
  final List<MqttRelaySpec> _relays;
  final VoidCallback? onRelaysChanged;

  final StreamController<P2pSignalMessage> _signals =
      StreamController<P2pSignalMessage>.broadcast();
  final List<_MqttRelayConn> _conns = [];
  final Set<String> _seenIds = {};
  final List<String> _seenQueue = [];
  final Random _rng = Random();

  bool _disposed = false;
  int _seq = 0;

  TrysteroMqttSignalingBus({
    required this.gameId,
    required String roomCode,
    required this.selfPeerId,
    List<MqttRelaySpec>? relays,
    this.onRelaysChanged,
  })  : roomCode = roomCode.trim().toUpperCase(),
        _relays = relays ?? defaultRelays;

  String get roomTopic => 'hubdejogos/p2p/v1/$gameId/$roomCode';

  Stream<P2pSignalMessage> get onSignal => _signals.stream;

  List<String> get connectedRelayNames => _conns
      .where((c) => c.subscribed)
      .map((c) => c.spec.name)
      .toList(growable: false);

  bool get hasConnectedRelay => _conns.any((c) => c.subscribed);

  /// Conecta em paralelo aos relays públicos e retorna `true` assim que pelo menos 1 ficar pronto.
  Future<bool> connect({Duration timeout = const Duration(seconds: 8)}) async {
    if (_disposed) return false;
    final firstReady = Completer<bool>();
    int failedCount = 0;

    for (final spec in _relays) {
      final conn = _MqttRelayConn(spec);
      _conns.add(conn);
      unawaited(_connectSingleRelay(
        conn,
        onReady: () {
          if (!firstReady.isCompleted) firstReady.complete(true);
        },
        onFail: () {
          failedCount++;
          if (failedCount >= _relays.length && !firstReady.isCompleted) {
            firstReady.complete(false);
          }
        },
      ));
    }

    return firstReady.future.timeout(timeout, onTimeout: () => hasConnectedRelay);
  }

  Future<void> _connectSingleRelay(
    _MqttRelayConn conn, {
    required VoidCallback onReady,
    required VoidCallback onFail,
  }) async {
    bool settled = false;
    void markFail() {
      if (!settled) {
        settled = true;
        onFail();
      }
    }

    try {
      final ch = WebSocketChannel.connect(
        Uri.parse(conn.spec.url),
        protocols: const ['mqtt'],
      );
      await ch.ready.timeout(const Duration(seconds: 7));
      if (_disposed) {
        try {
          await ch.sink.close();
        } catch (_) {}
        return;
      }
      conn.channel = ch;

      conn.sub = ch.stream.listen(
        (raw) {
          if (_disposed) return;
          List<int> bytes;
          if (raw is Uint8List) {
            bytes = raw;
          } else if (raw is List<int>) {
            bytes = raw;
          } else if (raw is String) {
            bytes = utf8.encode(raw);
          } else {
            return;
          }
          conn.rxBuffer.addAll(bytes);
          final packets = MqttWireCodec.drainPackets(conn.rxBuffer);
          for (final pkt in packets) {
            if (pkt.type == 2) {
              // CONNACK -> inscreve no tópico da sala
              try {
                ch.sink.add(MqttWireCodec.buildSubscribe(1, roomTopic));
              } catch (_) {}
            } else if (pkt.type == 9) {
              // SUBACK -> pronto para sinalizar!
              conn.subscribed = true;
              conn.pingTimer ??= Timer.periodic(
                const Duration(seconds: 20),
                (_) {
                  try {
                    if (conn.subscribed) {
                      ch.sink.add(MqttWireCodec.buildPingReq());
                    }
                  } catch (_) {}
                },
              );
              onRelaysChanged?.call();
              if (!settled) {
                settled = true;
                onReady();
              }
            } else if (pkt.type == 3 && pkt.payload != null) {
              _handleIncomingPayload(pkt.payload!);
            }
          }
        },
        onError: (_) {
          conn.subscribed = false;
          onRelaysChanged?.call();
          markFail();
        },
        onDone: () {
          conn.subscribed = false;
          onRelaysChanged?.call();
          markFail();
        },
      );

      final rndA = _rng.nextInt(0xFFFFFF).toRadixString(16).padLeft(6, '0');
      final rndB = _rng.nextInt(0xFFFFFF).toRadixString(16).padLeft(6, '0');
      final safeClientId = 'hdj_${rndA}_$rndB';
      ch.sink.add(MqttWireCodec.buildConnect(safeClientId));
    } catch (_) {
      conn.subscribed = false;
      markFail();
    }
  }

  void _handleIncomingPayload(String raw) {
    final msg = P2pSignalMessage.tryParse(raw);
    if (msg == null) return;
    if (msg.from == selfPeerId) return; // ignora próprio eco do tópico
    if (msg.to != null && msg.to != selfPeerId) return; // direcionado a outro peer
    if (!_seenIds.add(msg.msgId)) return; // deduplicação entre EMQX/HiveMQ/Mosquitto
    _seenQueue.add(msg.msgId);
    if (_seenQueue.length > 500) {
      _seenIds.remove(_seenQueue.removeAt(0));
    }
    if (!_signals.isClosed) {
      _signals.add(msg);
    }
  }

  void send({
    String? toPeerId,
    required String type,
    Map<String, dynamic> data = const {},
  }) {
    if (_disposed) return;
    _seq++;
    final msg = P2pSignalMessage(
      msgId: '${selfPeerId}_${DateTime.now().microsecondsSinceEpoch}_$_seq',
      from: selfPeerId,
      to: toPeerId,
      type: type,
      data: data,
    );
    _seenIds.add(msg.msgId);
    final pkt = MqttWireCodec.buildPublish(roomTopic, jsonEncode(msg.toJson()));
    for (final c in _conns) {
      if (!c.subscribed || c.channel == null) continue;
      try {
        c.channel!.sink.add(pkt);
      } catch (_) {}
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    for (final c in _conns) {
      await c.close();
    }
    _conns.clear();
    if (!_signals.isClosed) {
      await _signals.close();
    }
  }
}

typedef VoidCallback = void Function();
