import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../network/p2p_online_transport.dart';
import '../theme/game_atmosphere.dart';
import '../theme/noir_theme.dart';

const Color kP2pOnlineAccent = Color(0xFF26C6DA);
const Color kP2pOnlineAccentLight = Color(0xFF4DD0E1);
const Color kP2pOnlineButtonBg = Color(0xFF00838F);

/// Botão oficial padronizado de entrada no modo Online P2P para todos os jogos do Hub.
class P2pOnlineMenuButton extends StatelessWidget {
  final VoidCallback onPressed;

  const P2pOnlineMenuButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        side: const BorderSide(color: kP2pOnlineAccent, width: 1.5),
        foregroundColor: kP2pOnlineAccent,
        backgroundColor: kP2pOnlineAccent.withValues(alpha: 0.08),
        padding: const EdgeInsets.symmetric(vertical: 15),
      ),
      onPressed: onPressed,
      icon: const Icon(Icons.hub_rounded, size: 22),
      label: const Text(
        'ONLINE P2P',
        style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.5),
      ),
    );
  }
}

/// Seletor padronizado de quantidade de jogadores (à prova de overflow em telas estreitas).
class P2pPlayerCountCard extends StatelessWidget {
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;
  final String? helperText;
  final Widget? footer;

  const P2pPlayerCountCard({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.helperText,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text(
                    'Quantidade de Jogadores',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: kP2pOnlineAccent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: kP2pOnlineAccent),
                  ),
                  child: Text(
                    '$value jogadores',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: kP2pOnlineAccent,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                IconButton(
                  onPressed: value > min ? () => onChanged(value - 1) : null,
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Expanded(
                  child: Slider(
                    value: value.clamp(min, max).toDouble(),
                    min: min.toDouble(),
                    max: max.toDouble(),
                    divisions: max > min ? max - min : 1,
                    activeColor: kP2pOnlineAccent,
                    label: '$value',
                    onChanged: (v) => onChanged(v.round()),
                  ),
                ),
                IconButton(
                  onPressed: value < max ? () => onChanged(value + 1) : null,
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
            if (helperText != null && helperText!.isNotEmpty) ...[
              Text(
                helperText!,
                style: const TextStyle(
                  fontSize: 11.8,
                  color: NoirTheme.textSecondary,
                ),
              ),
            ],
            if (footer != null) ...[
              const Divider(color: NoirTheme.border),
              footer!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Tela oficial unificada de criação/entrada em sala Online P2P (WebRTC) para todos os jogos.
class P2pOnlineRoomScreen extends StatefulWidget {
  final String gameTitle;
  final String defaultRoomName;
  final String defaultHostName;
  final String defaultGuestName;
  final GameVisualIdentity? visualIdentity;
  final Listenable controllerListenable;
  final bool Function() isConnecting;
  final String Function() statusText;
  final String? Function() errorMessage;
  final VoidCallback onClearError;
  final Widget? createOptions;
  final Future<bool> Function({
    required String hostName,
    required String roomName,
    required P2pIceConfig iceConfig,
  }) onCreateRoom;
  final Future<bool> Function({
    required String roomCode,
    required String playerName,
    required P2pIceConfig iceConfig,
  }) onJoinRoom;
  final WidgetBuilder lobbyBuilder;

  const P2pOnlineRoomScreen({
    super.key,
    required this.gameTitle,
    required this.defaultRoomName,
    this.defaultHostName = 'Anfitrião',
    this.defaultGuestName = 'Jogador',
    this.visualIdentity,
    required this.controllerListenable,
    required this.isConnecting,
    required this.statusText,
    required this.errorMessage,
    required this.onClearError,
    this.createOptions,
    required this.onCreateRoom,
    required this.onJoinRoom,
    required this.lobbyBuilder,
  });

  @override
  State<P2pOnlineRoomScreen> createState() => _P2pOnlineRoomScreenState();
}

class _P2pOnlineRoomScreenState extends State<P2pOnlineRoomScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final TextEditingController _hostNameCtrl;
  late final TextEditingController _roomNameCtrl;
  late final TextEditingController _joinNameCtrl;
  final _codeCtrl = TextEditingController();

  final _turnUrlCtrl = TextEditingController();
  final _turnUserCtrl = TextEditingController();
  final _turnPassCtrl = TextEditingController();
  bool _showAdvancedTurn = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _hostNameCtrl = TextEditingController(text: widget.defaultHostName);
    _roomNameCtrl = TextEditingController(text: widget.defaultRoomName);
    _joinNameCtrl = TextEditingController(text: widget.defaultGuestName);
    widget.onClearError();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _hostNameCtrl.dispose();
    _roomNameCtrl.dispose();
    _joinNameCtrl.dispose();
    _codeCtrl.dispose();
    _turnUrlCtrl.dispose();
    _turnUserCtrl.dispose();
    _turnPassCtrl.dispose();
    super.dispose();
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

  Future<void> _handleCreate() async {
    final name = _hostNameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Digite seu nome para criar a sala P2P.')),
      );
      return;
    }
    final ok = await widget.onCreateRoom(
      hostName: name,
      roomName: _roomNameCtrl.text.trim().isEmpty
          ? widget.defaultRoomName
          : _roomNameCtrl.text.trim(),
      iceConfig: _buildIceConfig(),
    );
    if (!mounted || !ok) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: widget.lobbyBuilder),
    );
  }

  Future<void> _handleJoin() async {
    final name = _joinNameCtrl.text.trim();
    final code = _codeCtrl.text.trim().toUpperCase();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Digite seu nome para entrar na sala.')),
      );
      return;
    }
    if (code.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Digite o código de 4 letras da sala (ex.: K7P2).'),
        ),
      );
      return;
    }
    final ok = await widget.onJoinRoom(
      roomCode: code,
      playerName: name,
      iceConfig: _buildIceConfig(),
    );
    if (!mounted || !ok) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: widget.lobbyBuilder),
    );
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

  Widget _buildInfoBanner() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: kP2pOnlineAccent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kP2pOnlineAccent.withValues(alpha: 0.45)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.hub_rounded, color: kP2pOnlineAccent, size: 22),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Online P2P (WebRTC)',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: kP2pOnlineAccent,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Conexão direta entre jogadores sem servidor próprio. O Anfitrião gera um código de 4 letras e os amigos entram à distância (Wi-Fi ou 4G/5G) com Chat de Voz integrado.',
                  style: TextStyle(
                    fontSize: 11.8,
                    height: 1.35,
                    color: NoirTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdvancedTurnCard() {
    return Card(
      child: Column(
        children: [
          ListTile(
            dense: true,
            leading: const Icon(Icons.tune_rounded,
                color: NoirTheme.textSecondary, size: 20),
            title: const Text(
              'Opções Avançadas: Servidor TURN (opcional)',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            subtitle: const Text(
              'Necessário apenas se ambos estiverem em 4G/5G com NAT simétrico estrito.',
              style: TextStyle(fontSize: 11, color: NoirTheme.textSecondary),
            ),
            trailing: Icon(
              _showAdvancedTurn
                  ? Icons.keyboard_arrow_up_rounded
                  : Icons.keyboard_arrow_down_rounded,
              color: NoirTheme.textSecondary,
            ),
            onTap: () => setState(() => _showAdvancedTurn = !_showAdvancedTurn),
          ),
          if (_showAdvancedTurn)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Column(
                children: [
                  const Divider(color: NoirTheme.border),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _turnUrlCtrl,
                    decoration: const InputDecoration(
                      labelText:
                          'URL TURN (ex.: turn:global.relay.metered.ca:80)',
                      prefixIcon: Icon(Icons.dns_outlined, size: 19),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _turnUserCtrl,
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
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLiveStatusCard() {
    final connecting = widget.isConnecting();
    final status = widget.statusText();
    final err = widget.errorMessage();
    if (!connecting && status.isEmpty && err == null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: err != null
              ? NoirTheme.crimson.withValues(alpha: 0.14)
              : NoirTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: err != null
                ? NoirTheme.crimsonGlow
                : kP2pOnlineAccent.withValues(alpha: 0.5),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (connecting) ...[
              const LinearProgressIndicator(
                color: kP2pOnlineAccent,
                backgroundColor: NoirTheme.border,
              ),
              const SizedBox(height: 8),
            ],
            if (status.isNotEmpty)
              Row(
                children: [
                  Icon(
                    connecting
                        ? Icons.sync_rounded
                        : (err != null
                            ? Icons.error_outline_rounded
                            : Icons.check_circle_outline_rounded),
                    size: 18,
                    color: err != null
                        ? NoirTheme.crimsonGlow
                        : kP2pOnlineAccent,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      status,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: err != null
                            ? NoirTheme.crimsonGlow
                            : NoirTheme.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            if (err != null && err != status) ...[
              const SizedBox(height: 6),
              Text(
                err,
                style: const TextStyle(
                  fontSize: 12,
                  color: NoirTheme.crimsonGlow,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final identity = widget.visualIdentity;
    return ListenableBuilder(
      listenable: widget.controllerListenable,
      builder: (context, _) {
        final connecting = widget.isConnecting();
        final tabBody = TabBarView(
          controller: _tabController,
          children: [
              // Aba 1: Criar Sala P2P
              SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 540),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildInfoBanner(),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _hostNameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Seu nome na mesa',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _roomNameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Nome da sala',
                            prefixIcon: Icon(Icons.meeting_room_outlined),
                          ),
                        ),
                        if (widget.createOptions != null) ...[
                          const SizedBox(height: 14),
                          widget.createOptions!,
                        ],
                        const SizedBox(height: 12),
                        _buildAdvancedTurnCard(),
                        _buildLiveStatusCard(),
                        const SizedBox(height: 18),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: kP2pOnlineButtonBg,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                          ),
                          onPressed: connecting ? null : _handleCreate,
                          icon: const Icon(Icons.public_rounded),
                          label: Text(
                            connecting
                                ? 'ABRINDO SALA P2P...'
                                : 'CRIAR SALA ONLINE P2P',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Aba 2: Entrar por Código
              SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 540),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildInfoBanner(),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _joinNameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Seu nome na mesa',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _codeCtrl,
                          textCapitalization: TextCapitalization.characters,
                          maxLength: 6,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 6,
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
                            labelText: 'Código da Sala (ex.: K7P2)',
                            counterText: '',
                            prefixIcon: const Icon(Icons.vpn_key_rounded,
                                color: kP2pOnlineAccent),
                            suffixIcon: IconButton(
                              tooltip: 'Colar código',
                              icon: const Icon(Icons.content_paste_rounded),
                              onPressed: _pasteCode,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        _buildAdvancedTurnCard(),
                        _buildLiveStatusCard(),
                        const SizedBox(height: 18),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: kP2pOnlineButtonBg,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                          ),
                          onPressed: connecting ? null : _handleJoin,
                          icon: const Icon(Icons.link_rounded),
                          label: Text(
                            connecting
                                ? 'NEGOCIANDO TÚNEL WEBRTC...'
                                : 'CONECTAR NA SALA P2P',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );

        final scaffold = Scaffold(
          appBar: AppBar(
            title: Text('${widget.gameTitle} • Online P2P'),
            bottom: TabBar(
              controller: _tabController,
              indicatorColor: kP2pOnlineAccent,
              labelColor: kP2pOnlineAccent,
              unselectedLabelColor: NoirTheme.textSecondary,
              tabs: const [
                Tab(
                  icon: Icon(Icons.add_circle_outline_rounded, size: 19),
                  text: 'Criar Sala P2P',
                ),
                Tab(
                  icon: Icon(Icons.vpn_key_rounded, size: 19),
                  text: 'Entrar por Código',
                ),
              ],
            ),
          ),
          body: identity != null
              ? GameEnvironmentBackdrop(identity: identity, child: tabBody)
              : tabBody,
        );

        return identity != null
            ? GameThemeScope(identity: identity, child: scaffold)
            : scaffold;
      },
    );
  }
}

/// Cartão padronizado exibido no Lobby de qualquer jogo quando conectado em modo Online P2P.
class P2pLobbyRoomCard extends StatelessWidget {
  final String roomCode;
  final String subtitle;
  final bool isHost;
  final List<String> connectedRelays;
  final int remotePeersCount;
  final Widget? footer;

  const P2pLobbyRoomCard({
    super.key,
    required this.roomCode,
    required this.subtitle,
    required this.isHost,
    required this.connectedRelays,
    required this.remotePeersCount,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.hub_rounded, color: kP2pOnlineAccent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    subtitle.isEmpty
                        ? 'Online P2P (WebRTC)'
                        : 'Online P2P (WebRTC) • $subtitle',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: kP2pOnlineAccent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: kP2pOnlineAccent.withValues(alpha: 0.55),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'CÓDIGO DA SALA P2P',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                            color: NoirTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            roomCode,
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 6,
                              color: kP2pOnlineAccentLight,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kP2pOnlineButtonBg,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                    ),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: roomCode));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Código $roomCode copiado! Envie para seus amigos.',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: const Text('COPIAR'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: NoirTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: NoirTheme.border),
                  ),
                  child: Text(
                    connectedRelays.isNotEmpty
                        ? 'Relays: ${connectedRelays.join(', ')}'
                        : 'Túnel direto WebRTC ativo',
                    style: const TextStyle(
                      fontSize: 11,
                      color: NoirTheme.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (isHost)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: NoirTheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: NoirTheme.border),
                    ),
                    child: Text(
                      'Túneis WebRTC abertos: $remotePeersCount',
                      style: const TextStyle(
                        fontSize: 11,
                        color: kP2pOnlineAccentLight,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            if (footer != null) ...[
              const SizedBox(height: 6),
              footer!,
            ],
          ],
        ),
      ),
    );
  }
}
