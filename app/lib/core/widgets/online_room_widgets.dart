import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../network/online_server_config.dart';
import '../theme/noir_theme.dart';

/// Cartão de convite Online exibido no Lobby quando a sala está rodando pela Internet:
/// mostra o Código de 4 letras em destaque e botão 1-clique para copiar o Convite Completo!
class OnlineLobbyInviteCard extends StatelessWidget {
  final String gameId;
  final String roomCode;
  final Color accentColor;

  const OnlineLobbyInviteCard({
    super.key,
    required this.gameId,
    required this.roomCode,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: OnlineServerConfig.instance,
      builder: (context, _) {
        final inviteCode = OnlineServerConfig.instance.buildInviteCode(
          gameId: gameId,
          roomCode: roomCode,
        );
        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                accentColor.withValues(alpha: 0.22),
                NoirTheme.surface,
              ],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: accentColor.withValues(alpha: 0.8), width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.public_rounded, color: accentColor, size: 20),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'SALA ONLINE PELA INTERNET',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: accentColor),
                    ),
                    child: SelectableText(
                      roomCode,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2.2,
                        color: accentColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Envie o Convite Completo (ou o código $roomCode) pelo Discord/WhatsApp para seus amigos entrarem pelo aplicativo do PC ou celular:',
                style: const TextStyle(
                  fontSize: 12,
                  color: NoirTheme.textSecondary,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accentColor,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: inviteCode));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Convite copiado! Seu amigo só precisa colar em "Entrar por Convite" no Hub.',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.share_rounded, size: 18),
                      label: const Text(
                        'COPIAR CONVITE COMPLETO',
                        style: TextStyle(
                            fontWeight: FontWeight.w900, fontSize: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: roomCode));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Código $roomCode copiado!')),
                      );
                    },
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: const Text('Código'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Seção pronta de "Entrar em Sala Online" (aceita Código de 4 letras OU Convite `HUB|...`
/// + lista ao vivo de salas abertas) reutilizável por todos os 8 jogos do Hub!
class OnlineJoinSection extends StatefulWidget {
  final String gameId;
  final String gameTitle;
  final Color accentColor;
  final String? initialRoomCode;
  final bool busy;
  final Future<void> Function(String roomCode) onJoinRoomCode;

  const OnlineJoinSection({
    super.key,
    required this.gameId,
    required this.gameTitle,
    required this.accentColor,
    this.initialRoomCode,
    required this.busy,
    required this.onJoinRoomCode,
  });

  @override
  State<OnlineJoinSection> createState() => _OnlineJoinSectionState();
}

class _OnlineJoinSectionState extends State<OnlineJoinSection> {
  late final TextEditingController _codeCtrl;
  List<OnlineRoomSummary> _rooms = const [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _codeCtrl = TextEditingController(
      text: widget.initialRoomCode?.trim().toUpperCase() ?? '',
    );
    _refresh();
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final cfg = OnlineServerConfig.instance;
    if (!cfg.isInitialized) {
      await cfg.initialize();
    }
    if (cfg.webSocketUri == null) return;
    if (mounted) setState(() => _loading = true);
    final rooms = await cfg.listOnlineRooms(widget.gameId);
    if (mounted) {
      setState(() {
        _rooms = rooms;
        _loading = false;
      });
    }
  }

  Future<void> _submitCodeOrInvite() async {
    final raw = _codeCtrl.text.trim();
    if (raw.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Digite o código de 4 letras ou cole um Convite HUB|...'),
        ),
      );
      return;
    }

    final parsed = OnlineServerConfig.parseInviteCode(raw);
    if (parsed != null) {
      await OnlineServerConfig.instance.configureServer(
        parsed.serverUrl,
        enableOnlineMode: true,
      );
      await widget.onJoinRoomCode(parsed.roomCode);
      return;
    }

    await widget.onJoinRoomCode(raw.toUpperCase());
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: OnlineServerConfig.instance,
      builder: (context, _) {
        final cfg = OnlineServerConfig.instance;
        final onlineReady = cfg.webSocketUri != null;

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: NoirTheme.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: cfg.isReachable
                  ? widget.accentColor.withValues(alpha: 0.75)
                  : NoirTheme.border,
              width: 1.4,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.public_rounded,
                    size: 18,
                    color: cfg.isReachable
                        ? widget.accentColor
                        : NoirTheme.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'SALAS ONLINE (INTERNET) • ${widget.gameTitle.toUpperCase()}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.7,
                        color: cfg.isReachable
                            ? widget.accentColor
                            : NoirTheme.textSecondary,
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Atualizar salas online',
                    icon: _loading
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: widget.accentColor,
                            ),
                          )
                        : const Icon(Icons.refresh_rounded, size: 19),
                    onPressed: _loading ? null : _refresh,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _codeCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Código da Sala ou Convite (HUB|...)',
                        hintText: 'Ex: A7K2 ou cole o convite completo',
                        prefixIcon: Icon(Icons.tag_rounded, size: 18),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: widget.accentColor,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 14),
                    ),
                    onPressed: widget.busy ? null : _submitCodeOrInvite,
                    icon: const Icon(Icons.login_rounded, size: 18),
                    label: Text(
                      widget.busy ? '...' : 'ENTRAR',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (!onlineReady)
                const Text(
                  'Configure o Servidor Online no botão "INTERNET" da tela inicial do Hub, ou cole um Convite Completo (HUB|...) acima para entrar direto!',
                  style: TextStyle(
                    fontSize: 12,
                    color: NoirTheme.textSecondary,
                    height: 1.35,
                  ),
                )
              else if (_rooms.isEmpty)
                Text(
                  cfg.isReachable
                      ? 'Nenhuma sala aberta de ${widget.gameTitle} neste servidor agora. Crie uma nova sala ou digite o código acima!'
                      : (cfg.lastError ??
                          'Servidor online não respondeu. Verifique o endereço em "INTERNET" no Hub.'),
                  style: const TextStyle(
                    fontSize: 12,
                    color: NoirTheme.textSecondary,
                    height: 1.35,
                  ),
                )
              else
                ..._rooms.map(
                  (room) => Card(
                    margin: const EdgeInsets.only(top: 6),
                    color: NoirTheme.bgDark.withValues(alpha: 0.6),
                    child: ListTile(
                      dense: true,
                      leading: CircleAvatar(
                        radius: 16,
                        backgroundColor:
                            widget.accentColor.withValues(alpha: 0.2),
                        child: Text(
                          room.roomCode.substring(
                              0, room.roomCode.length.clamp(0, 2)),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: widget.accentColor,
                          ),
                        ),
                      ),
                      title: Text(
                        '${room.roomName} (${room.roomCode})',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                      subtitle: Text(
                        'Host: ${room.hostName} • ${room.currentPlayers}/${room.maxPlayers} jogadores',
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      trailing: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: widget.accentColor,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                        ),
                        onPressed: widget.busy || room.started
                            ? null
                            : () => widget.onJoinRoomCode(room.roomCode),
                        child: Text(
                          room.started ? 'Em jogo' : 'Entrar',
                          style: const TextStyle(
                              fontWeight: FontWeight.w900, fontSize: 12),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Seletor compacto de Modo de Rede ("Online (Internet)" vs "Wi-Fi Local (LAN)")
/// exibido nas telas de Criar Sala de cada jogo.
class NetworkModeSelectorCard extends StatelessWidget {
  final bool useOnline;
  final Color accentColor;
  final ValueChanged<bool> onChanged;

  const NetworkModeSelectorCard({
    super.key,
    required this.useOnline,
    required this.accentColor,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: OnlineServerConfig.instance,
      builder: (context, _) {
        final cfg = OnlineServerConfig.instance;
        final onlineAvailable = cfg.webSocketUri != null;

        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: NoirTheme.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: useOnline
                  ? accentColor.withValues(alpha: 0.7)
                  : NoirTheme.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    useOnline ? Icons.public_rounded : Icons.wifi_rounded,
                    size: 18,
                    color: useOnline ? accentColor : NoirTheme.locationGreen,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Modo de Conexão da Sala',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: (cfg.isReachable
                              ? NoirTheme.locationGreen
                              : NoirTheme.badgeGold)
                          .withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      cfg.isReachable ? 'Internet Ativa' : 'Wi-Fi Local',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: cfg.isReachable
                            ? NoirTheme.locationGreen
                            : NoirTheme.badgeGold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _ModeChip(
                      selected: useOnline,
                      icon: Icons.public_rounded,
                      label: 'Online (Internet)',
                      accentColor: accentColor,
                      enabled: onlineAvailable,
                      onTap: () => onChanged(true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ModeChip(
                      selected: !useOnline,
                      icon: Icons.wifi_rounded,
                      label: 'Wi-Fi Local (LAN)',
                      accentColor: NoirTheme.locationGreen,
                      enabled: true,
                      onTap: () => onChanged(false),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                useOnline
                    ? (cfg.isReachable
                        ? 'Cria uma sala Online pela Internet com Código de 4 letras e Convite 1-clique para PC, Android e iOS!'
                        : 'Configure ou ligue o Servidor Online no botão "INTERNET" da tela inicial do Hub.')
                    : 'Hospeda localmente na sua rede Wi-Fi/LAN (PC, Android ou iOS) sem depender da Internet.',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: NoirTheme.textSecondary,
                  height: 1.3,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ModeChip extends StatelessWidget {
  final bool selected;
  final IconData icon;
  final String label;
  final Color accentColor;
  final bool enabled;
  final VoidCallback onTap;

  const _ModeChip({
    required this.selected,
    required this.icon,
    required this.label,
    required this.accentColor,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(10),
      child: Opacity(
        opacity: enabled ? 1.0 : 0.45,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 10),
          decoration: BoxDecoration(
            color: selected
                ? accentColor.withValues(alpha: 0.2)
                : NoirTheme.bgDark.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? accentColor : NoirTheme.border,
              width: selected ? 1.6 : 1.0,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon,
                  size: 16,
                  color: selected ? accentColor : NoirTheme.textSecondary),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: selected ? accentColor : NoirTheme.textSecondary,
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
