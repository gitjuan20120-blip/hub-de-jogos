import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/network/p2p_online_transport.dart';
import '../../../../core/theme/game_atmosphere.dart';
import '../../../../core/theme/noir_theme.dart';
import '../../engine/uno_engine.dart';
import '../../network/uno_session_controller.dart';
import 'uno_lobby_screen.dart';

class UnoOnlineP2pScreen extends StatefulWidget {
  final UnoSessionController controller;

  const UnoOnlineP2pScreen({super.key, required this.controller});

  @override
  State<UnoOnlineP2pScreen> createState() => _UnoOnlineP2pScreenState();
}

class _UnoOnlineP2pScreenState extends State<UnoOnlineP2pScreen>
    with SingleTickerProviderStateMixin {
  static const Color _p2pAccent = Color(0xFF26C6DA);

  late final TabController _tabController;

  // Criar sala
  final _hostNameCtrl = TextEditingController(text: 'Anfitrião');
  final _roomNameCtrl = TextEditingController(text: 'Mesa UNO Online');
  int _playerCount = 4;
  bool _allowStacking = false;

  // Entrar em sala
  final _joinNameCtrl = TextEditingController(text: 'Jogador');
  final _codeCtrl = TextEditingController();

  // TURN opcional (compartilhado entre abas para 4G/5G com CGNAT estrito)
  final _turnUrlCtrl = TextEditingController();
  final _turnUserCtrl = TextEditingController();
  final _turnPassCtrl = TextEditingController();
  bool _showAdvancedTurn = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    widget.controller.clearError();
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

  Future<void> _createP2pRoom() async {
    final name = _hostNameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Digite seu nome para criar a sala P2P.')),
      );
      return;
    }

    final ok = await widget.controller.createOnlineP2pRoom(
      hostName: name,
      roomName: _roomNameCtrl.text.trim(),
      targetPlayerCount: _playerCount,
      allowStacking: _allowStacking,
      iceConfig: _buildIceConfig(),
    );

    if (!mounted) return;
    if (!ok) return;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => UnoLobbyScreen(controller: widget.controller),
      ),
    );
  }

  Future<void> _joinP2pRoom() async {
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

    final ok = await widget.controller.joinOnlineP2pRoom(
      roomCode: code,
      playerName: name,
      iceConfig: _buildIceConfig(),
    );

    if (!mounted) return;
    if (!ok) return;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => UnoLobbyScreen(controller: widget.controller),
      ),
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
        color: _p2pAccent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _p2pAccent.withValues(alpha: 0.45)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.hub_rounded, color: _p2pAccent, size: 22),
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
                    color: _p2pAccent,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Conexão direta entre jogadores sem servidor próprio. O Anfitrião gera um código de 4 letras; os demais entram com o código (Wi-Fi, 4G/5G ou navegador).',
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
                      labelText: 'URL TURN (ex.: turn:global.relay.metered.ca:80)',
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
    final connecting = widget.controller.isConnecting;
    final status = widget.controller.p2pStatusText;
    final err = widget.controller.errorMessage;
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
                : _p2pAccent.withValues(alpha: 0.5),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (connecting) ...[
              const LinearProgressIndicator(
                color: _p2pAccent,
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
                    color: err != null ? NoirTheme.crimsonGlow : _p2pAccent,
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

  Widget _buildCreateTab() {
    return SingleChildScrollView(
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
              const SizedBox(height: 14),
              Card(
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
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: _p2pAccent.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: _p2pAccent),
                            ),
                            child: Text(
                              '$_playerCount jogadores',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: _p2pAccent,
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
                            onPressed: _playerCount > UnoEngine.minPlayers
                                ? () => setState(() => _playerCount--)
                                : null,
                            icon: const Icon(Icons.remove_circle_outline),
                          ),
                          Expanded(
                            child: Slider(
                              value: _playerCount.toDouble(),
                              min: UnoEngine.minPlayers.toDouble(),
                              max: UnoEngine.maxPlayers.toDouble(),
                              divisions:
                                  UnoEngine.maxPlayers - UnoEngine.minPlayers,
                              activeColor: _p2pAccent,
                              label: '$_playerCount',
                              onChanged: (v) =>
                                  setState(() => _playerCount = v.round()),
                            ),
                          ),
                          IconButton(
                            onPressed: _playerCount < UnoEngine.maxPlayers
                                ? () => setState(() => _playerCount++)
                                : null,
                            icon: const Icon(Icons.add_circle_outline),
                          ),
                        ],
                      ),
                      const Divider(color: NoirTheme.border),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Permitir empilhar +2 e +4',
                          style: TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 13.5),
                        ),
                        subtitle: const Text(
                          'Desativado = regra clássica (compra imediata e perde a vez).',
                          style: TextStyle(
                              fontSize: 11.5, color: NoirTheme.textSecondary),
                        ),
                        value: _allowStacking,
                        activeThumbColor: NoirTheme.badgeGold,
                        onChanged: (v) => setState(() => _allowStacking = v),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _buildAdvancedTurnCard(),
              _buildLiveStatusCard(),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00838F),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
                onPressed:
                    widget.controller.isConnecting ? null : _createP2pRoom,
                icon: const Icon(Icons.public_rounded),
                label: Text(
                  widget.controller.isConnecting
                      ? 'ABRINDO SALA P2P...'
                      : 'CRIAR SALA ONLINE P2P',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildJoinTab() {
    return SingleChildScrollView(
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
                  color: _p2pAccent,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
                ],
                onChanged: (val) {
                  final upper = val.toUpperCase();
                  if (upper != val) {
                    _codeCtrl.value = TextEditingValue(
                      text: upper,
                      selection: TextSelection.collapsed(offset: upper.length),
                    );
                  }
                },
                decoration: InputDecoration(
                  labelText: 'Código da Sala (ex.: K7P2)',
                  counterText: '',
                  prefixIcon: const Icon(Icons.vpn_key_rounded, color: _p2pAccent),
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
                  backgroundColor: const Color(0xFF00838F),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
                onPressed: widget.controller.isConnecting ? null : _joinP2pRoom,
                icon: const Icon(Icons.link_rounded),
                label: Text(
                  widget.controller.isConnecting
                      ? 'NEGOCIANDO TÚNEL WEBRTC...'
                      : 'CONECTAR NA SALA P2P',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GameThemeScope(
      identity: GameVisualIdentity.uno,
      child: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('UNO • Online P2P'),
              bottom: TabBar(
                controller: _tabController,
                indicatorColor: _p2pAccent,
                labelColor: _p2pAccent,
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
            body: GameEnvironmentBackdrop(
              identity: GameVisualIdentity.uno,
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildCreateTab(),
                  _buildJoinTab(),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
