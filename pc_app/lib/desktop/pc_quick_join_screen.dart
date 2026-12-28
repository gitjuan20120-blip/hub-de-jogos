import 'package:detetive_forense/core/network/p2p_online_transport.dart';
import 'package:detetive_forense/core/theme/noir_theme.dart';
import 'package:detetive_forense/core/widgets/p2p_online_widgets.dart';
import 'package:detetive_forense/games/command_nature/network/cn_session_controller.dart';
import 'package:detetive_forense/games/command_nature/ui/screens/cn_lobby_screen.dart';
import 'package:detetive_forense/games/coup/network/coup_session_controller.dart';
import 'package:detetive_forense/games/coup/ui/screens/coup_lobby_screen.dart';
import 'package:detetive_forense/games/detetive_forense/network/game_session_controller.dart';
import 'package:detetive_forense/games/detetive_forense/ui/screens/lobby_screen.dart';
import 'package:detetive_forense/games/fishing/network/fishing_session_controller.dart';
import 'package:detetive_forense/games/fishing/ui/screens/fishing_lobby_screen.dart';
import 'package:detetive_forense/games/flip7/network/flip7_session_controller.dart';
import 'package:detetive_forense/games/flip7/ui/screens/flip7_lobby_screen.dart';
import 'package:detetive_forense/games/scout/network/scout_session_controller.dart';
import 'package:detetive_forense/games/scout/ui/screens/scout_lobby_screen.dart';
import 'package:detetive_forense/games/the_mind/network/the_mind_session_controller.dart';
import 'package:detetive_forense/games/the_mind/ui/screens/the_mind_lobby_screen.dart';
import 'package:detetive_forense/games/uno/network/uno_session_controller.dart';
import 'package:detetive_forense/games/uno/ui/screens/uno_lobby_screen.dart';
import 'package:detetive_forense/games/unstable_unicorns/network/uu_session_controller.dart';
import 'package:detetive_forense/games/unstable_unicorns/ui/screens/uu_lobby_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'pc_game_catalog.dart';
import 'pc_game_stage.dart';

/// Painel exclusivo da versão de PC para entrar rapidamente pelo Código de 4 letras
/// em uma sala Online P2P criada por amigos no celular (Android/iOS) ou em outro PC.
class PcQuickJoinPanel extends StatefulWidget {
  const PcQuickJoinPanel({super.key});

  @override
  State<PcQuickJoinPanel> createState() => _PcQuickJoinPanelState();
}

class _PcQuickJoinPanelState extends State<PcQuickJoinPanel> {
  String _selectedGameId = 'uno';
  final _nameCtrl = TextEditingController(text: 'Jogador PC');
  final _codeCtrl = TextEditingController();
  final _turnUrlCtrl = TextEditingController();
  final _turnUserCtrl = TextEditingController();
  final _turnPassCtrl = TextEditingController();
  bool _showTurn = false;
  bool _connecting = false;
  String _status = '';
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _codeCtrl.dispose();
    _turnUrlCtrl.dispose();
    _turnUserCtrl.dispose();
    _turnPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _pasteCode() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final raw = (data?.text ?? '')
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9]'), '');
    if (raw.isEmpty || !mounted) return;
    setState(() {
      _codeCtrl.text = raw.length > 6 ? raw.substring(0, 6) : raw;
    });
  }

  P2pIceConfig _buildIceConfig() => P2pIceConfig(
        turnUrl: _turnUrlCtrl.text.trim().isEmpty
            ? null
            : _turnUrlCtrl.text.trim(),
        turnUsername: _turnUserCtrl.text.trim().isEmpty
            ? null
            : _turnUserCtrl.text.trim(),
        turnCredential: _turnPassCtrl.text.trim().isEmpty
            ? null
            : _turnPassCtrl.text.trim(),
      );

  Future<void> _connectQuick() async {
    final name = _nameCtrl.text.trim();
    final code = _codeCtrl.text.trim().toUpperCase();
    if (name.isEmpty) {
      setState(() => _error = 'Digite seu nome para entrar na sala.');
      return;
    }
    if (code.length < 4) {
      setState(
          () => _error = 'Digite o código de 4 letras da sala (ex.: K7P2).');
      return;
    }

    final game = PcGameCatalog.byId(_selectedGameId);
    final ice = _buildIceConfig();

    setState(() {
      _connecting = true;
      _error = null;
      _status = 'Conectando ao ${game.title} (sala $code)...';
    });

    await _launchJoinForGame(game, code, name, ice);
  }

  Future<void> _launchJoinForGame(
    PcGameDefinition game,
    String code,
    String name,
    P2pIceConfig ice,
  ) async {
    Future<void> finishFailure(String? err) async {
      if (!mounted) return;
      setState(() {
        _connecting = false;
        _error = err ?? 'Não foi possível entrar na sala $code.';
        _status = '';
      });
    }

    Future<void> openManagedLobby({
      required VoidCallback onDispose,
      required WidgetBuilder lobbyBuilder,
    }) async {
      if (!mounted) {
        onDispose();
        return;
      }
      setState(() {
        _connecting = false;
        _status = '';
        _error = null;
      });
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => _DisposingLobbyHost(
            game: game,
            onDispose: onDispose,
            lobbyBuilder: lobbyBuilder,
          ),
        ),
      );
    }

    switch (game.id) {
      case 'uno':
        final c = UnoSessionController();
        void l() {
          if (mounted && _connecting) {
            setState(() => _status = c.p2pStatusText);
          }
        }
        c.addListener(l);
        final ok = await c.joinOnlineP2pRoom(
            roomCode: code, playerName: name, iceConfig: ice);
        c.removeListener(l);
        if (!ok) {
          final err = c.errorMessage;
          c.dispose();
          return finishFailure(err);
        }
        return openManagedLobby(
          onDispose: c.dispose,
          lobbyBuilder: (_) => UnoLobbyScreen(controller: c),
        );

      case 'detetive_forense':
        final c = GameSessionController();
        void l() {
          if (mounted && _connecting) {
            setState(() => _status = c.p2pStatusText);
          }
        }
        c.addListener(l);
        final ok = await c.joinOnlineP2pRoom(
            roomCode: code, playerName: name, iceConfig: ice);
        c.removeListener(l);
        if (!ok) {
          final err = c.errorMessage;
          c.dispose();
          return finishFailure(err);
        }
        return openManagedLobby(
          onDispose: c.dispose,
          lobbyBuilder: (_) => LobbyScreen(controller: c),
        );

      case 'coup':
        final c = CoupSessionController();
        void l() {
          if (mounted && _connecting) {
            setState(() => _status = c.p2pStatusText);
          }
        }
        c.addListener(l);
        final ok = await c.joinOnlineP2pRoom(
            roomCode: code, playerName: name, iceConfig: ice);
        c.removeListener(l);
        if (!ok) {
          final err = c.errorMessage;
          c.dispose();
          return finishFailure(err);
        }
        return openManagedLobby(
          onDispose: c.dispose,
          lobbyBuilder: (_) => CoupLobbyScreen(controller: c),
        );

      case 'fishing':
        final c = FishingSessionController();
        void l() {
          if (mounted && _connecting) {
            setState(() => _status = c.p2pStatusText);
          }
        }
        c.addListener(l);
        final ok = await c.joinOnlineP2pRoom(
            roomCode: code, playerName: name, iceConfig: ice);
        c.removeListener(l);
        if (!ok) {
          final err = c.errorMessage;
          c.dispose();
          return finishFailure(err);
        }
        return openManagedLobby(
          onDispose: c.dispose,
          lobbyBuilder: (_) => FishingLobbyScreen(controller: c),
        );

      case 'flip7':
        final c = Flip7SessionController();
        void l() {
          if (mounted && _connecting) {
            setState(() => _status = c.p2pStatusText);
          }
        }
        c.addListener(l);
        final ok = await c.joinOnlineP2pRoom(
            roomCode: code, playerName: name, iceConfig: ice);
        c.removeListener(l);
        if (!ok) {
          final err = c.errorMessage;
          c.dispose();
          return finishFailure(err);
        }
        return openManagedLobby(
          onDispose: c.dispose,
          lobbyBuilder: (_) => Flip7LobbyScreen(controller: c),
        );

      case 'scout':
        final c = ScoutSessionController();
        void l() {
          if (mounted && _connecting) {
            setState(() => _status = c.p2pStatusText);
          }
        }
        c.addListener(l);
        final ok = await c.joinOnlineP2pRoom(
            roomCode: code, playerName: name, iceConfig: ice);
        c.removeListener(l);
        if (!ok) {
          final err = c.errorMessage;
          c.dispose();
          return finishFailure(err);
        }
        return openManagedLobby(
          onDispose: c.dispose,
          lobbyBuilder: (_) => ScoutLobbyScreen(controller: c),
        );

      case 'the_mind':
        final c = TheMindSessionController();
        void l() {
          if (mounted && _connecting) {
            setState(() => _status = c.p2pStatusText);
          }
        }
        c.addListener(l);
        final ok = await c.joinOnlineP2pRoom(
            roomCode: code, playerName: name, iceConfig: ice);
        c.removeListener(l);
        if (!ok) {
          final err = c.errorMessage;
          c.dispose();
          return finishFailure(err);
        }
        return openManagedLobby(
          onDispose: c.dispose,
          lobbyBuilder: (_) => TheMindLobbyScreen(controller: c),
        );

      case 'unstable_unicorns':
        final c = UuSessionController();
        void l() {
          if (mounted && _connecting) {
            setState(() => _status = c.p2pStatusText);
          }
        }
        c.addListener(l);
        final ok = await c.joinOnlineP2pRoom(
            roomCode: code, playerName: name, iceConfig: ice);
        c.removeListener(l);
        if (!ok) {
          final err = c.errorMessage;
          c.dispose();
          return finishFailure(err);
        }
        return openManagedLobby(
          onDispose: c.dispose,
          lobbyBuilder: (_) => UuLobbyScreen(controller: c),
        );

      case 'command_nature':
      default:
        final c = CnSessionController();
        void l() {
          if (mounted && _connecting) {
            setState(() => _status = c.p2pStatusText);
          }
        }
        c.addListener(l);
        final ok = await c.joinOnlineP2pRoom(
            roomCode: code, playerName: name, iceConfig: ice);
        c.removeListener(l);
        if (!ok) {
          final err = c.errorMessage;
          c.dispose();
          return finishFailure(err);
        }
        return openManagedLobby(
          onDispose: c.dispose,
          lobbyBuilder: (_) => CnLobbyScreen(controller: c),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedGame = PcGameCatalog.byId(_selectedGameId);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(
                children: [
                  Icon(Icons.hub_rounded, color: kP2pOnlineAccent, size: 28),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ENTRAR RÁPIDO POR CÓDIGO P2P',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Conecte seu computador diretamente à sala criada em um celular Android, iOS ou outro PC.',
                          style: TextStyle(
                            fontSize: 13,
                            color: NoirTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '1. Escolha o jogo da sala',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final g in PcGameCatalog.games)
                            ChoiceChip(
                              avatar: CircleAvatar(
                                backgroundImage: AssetImage(g.iconAssetPath),
                                radius: 10,
                              ),
                              label: Text(g.title),
                              selected: g.id == _selectedGameId,
                              selectedColor:
                                  g.accentColor.withValues(alpha: 0.28),
                              side: BorderSide(
                                color: g.id == _selectedGameId
                                    ? g.accentColor
                                    : NoirTheme.border,
                              ),
                              onSelected: _connecting
                                  ? null
                                  : (_) =>
                                      setState(() => _selectedGameId = g.id),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        '2. Digite seu nome e o código de 4 letras',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: TextField(
                              controller: _nameCtrl,
                              enabled: !_connecting,
                              decoration: const InputDecoration(
                                labelText: 'Seu nome na mesa',
                                prefixIcon: Icon(Icons.person_outline_rounded),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            flex: 2,
                            child: TextField(
                              controller: _codeCtrl,
                              enabled: !_connecting,
                              maxLength: 6,
                              textCapitalization: TextCapitalization.characters,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 5,
                                color: kP2pOnlineAccent,
                              ),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                    RegExp(r'[a-zA-Z0-9]')),
                              ],
                              onChanged: (val) {
                                final upper = val.toUpperCase();
                                if (upper != val) {
                                  _codeCtrl.value = TextEditingValue(
                                    text: upper,
                                    selection: TextSelection.collapsed(
                                        offset: upper.length),
                                  );
                                }
                              },
                              decoration: InputDecoration(
                                labelText: 'Código (ex.: K7P2)',
                                counterText: '',
                                suffixIcon: IconButton(
                                  tooltip: 'Colar código',
                                  icon:
                                      const Icon(Icons.content_paste_rounded),
                                  onPressed: _connecting ? null : _pasteCode,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => setState(() => _showTurn = !_showTurn),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              const Icon(Icons.tune_rounded,
                                  size: 18, color: NoirTheme.textSecondary),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  'Opções Avançadas: Servidor TURN (opcional para redes restritas)',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: NoirTheme.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Icon(
                                _showTurn
                                    ? Icons.keyboard_arrow_up_rounded
                                    : Icons.keyboard_arrow_down_rounded,
                                color: NoirTheme.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_showTurn) ...[
                        const SizedBox(height: 8),
                        TextField(
                          controller: _turnUrlCtrl,
                          enabled: !_connecting,
                          decoration: const InputDecoration(
                            labelText:
                                'URL TURN (ex.: turn:global.relay.metered.ca:80)',
                            isDense: true,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _turnUserCtrl,
                                enabled: !_connecting,
                                decoration: const InputDecoration(
                                  labelText: 'Usuário TURN',
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _turnPassCtrl,
                                enabled: !_connecting,
                                obscureText: true,
                                decoration: const InputDecoration(
                                  labelText: 'Credencial / Senha',
                                  isDense: true,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (_connecting ||
                          _status.isNotEmpty ||
                          _error != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _error != null
                                ? NoirTheme.crimson.withValues(alpha: 0.14)
                                : NoirTheme.surfaceElevated,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: _error != null
                                  ? NoirTheme.crimsonGlow
                                  : kP2pOnlineAccent.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (_connecting) ...[
                                const LinearProgressIndicator(
                                  color: kP2pOnlineAccent,
                                  backgroundColor: NoirTheme.border,
                                ),
                                const SizedBox(height: 8),
                              ],
                              Text(
                                _error ?? _status,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: _error != null
                                      ? NoirTheme.crimsonGlow
                                      : NoirTheme.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kP2pOnlineButtonBg,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        onPressed: _connecting ? null : _connectQuick,
                        icon: const Icon(Icons.link_rounded),
                        label: Text(
                          _connecting
                              ? 'CONECTANDO VIA WEBRTC P2P...'
                              : 'ENTRAR NA SALA DE ${selectedGame.title.toUpperCase()}',
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DisposingLobbyHost extends StatefulWidget {
  final PcGameDefinition game;
  final VoidCallback onDispose;
  final WidgetBuilder lobbyBuilder;

  const _DisposingLobbyHost({
    required this.game,
    required this.onDispose,
    required this.lobbyBuilder,
  });

  @override
  State<_DisposingLobbyHost> createState() => _DisposingLobbyHostState();
}

class _DisposingLobbyHostState extends State<_DisposingLobbyHost> {
  @override
  void dispose() {
    widget.onDispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PcGameStage(
      game: widget.game,
      customInitialScreenBuilder: widget.lobbyBuilder,
    );
  }
}
