import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/network/network_info_service.dart';
import '../core/network/online_server_config.dart';
import '../core/theme/noir_theme.dart';
import 'game_registry.dart';

class HubScreen extends StatefulWidget {
  const HubScreen({super.key});

  @override
  State<HubScreen> createState() => _HubScreenState();
}

class _HubScreenState extends State<HubScreen> {
  @override
  void initState() {
    super.initState();
    OnlineServerConfig.instance.initialize();
  }

  void _openInviteDialog() {
    final inviteCtrl = TextEditingController();
    bool connecting = false;
    String? err;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: NoirTheme.surface,
          title: const Row(
            children: [
              Icon(Icons.confirmation_number_rounded,
                  color: NoirTheme.badgeGold),
              SizedBox(width: 8),
              Expanded(child: Text('Entrar por Convite (Internet)')),
            ],
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Cole o Convite Completo enviado por seu amigo (formato HUB|servidor|jogo|CODIGO):',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: NoirTheme.textSecondary,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: inviteCtrl,
                  decoration: InputDecoration(
                    labelText: 'Convite da Sala',
                    hintText: 'HUB|https://seu-servidor.com|rats_relics|A7K2',
                    prefixIcon: const Icon(Icons.paste_rounded),
                    suffixIcon: IconButton(
                      tooltip: 'Colar da área de transferência',
                      icon: const Icon(Icons.content_paste_go_rounded),
                      onPressed: () async {
                        final data =
                            await Clipboard.getData(Clipboard.kTextPlain);
                        if (data?.text != null) {
                          inviteCtrl.text = data!.text!.trim();
                        }
                      },
                    ),
                  ),
                ),
                if (err != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    err!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: NoirTheme.crimsonGlow,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancelar'),
            ),
            ElevatedButton.icon(
              onPressed: connecting
                  ? null
                  : () async {
                      final parsed =
                          OnlineServerConfig.parseInviteCode(inviteCtrl.text);
                      if (parsed == null) {
                        setDialogState(() {
                          err =
                              'Convite inválido. Peça ao anfitrião para clicar em "COPIAR CONVITE COMPLETO" no Lobby.';
                        });
                        return;
                      }
                      final game = GameRegistry.byId(parsed.gameId);
                      if (game == null) {
                        setDialogState(() {
                          err = 'Jogo não encontrado no Hub: ${parsed.gameId}';
                        });
                        return;
                      }
                      setDialogState(() {
                        connecting = true;
                        err = null;
                      });
                      await OnlineServerConfig.instance.configureServer(
                        parsed.serverUrl,
                        enableOnlineMode: true,
                      );
                      if (!ctx.mounted) return;
                      Navigator.of(ctx).pop();
                      if (!mounted) return;
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (c) =>
                              game.buildForDeepLink(c, parsed.roomCode),
                        ),
                      );
                    },
              icon: connecting
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.login_rounded, size: 18),
              label: const Text('Abrir Sala'),
            ),
          ],
        ),
      ),
    );
  }

  void _openOnlineServerDialog() {
    final cfg = OnlineServerConfig.instance;
    final urlCtrl = TextEditingController(text: cfg.serverBaseUrl ?? '');
    final portCtrl = TextEditingController(
      text: '${cfg.hostedServerPort > 0 ? cfg.hostedServerPort : 8080}',
    );
    bool testing = false;
    bool togglingHost = false;
    String? feedback;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => ListenableBuilder(
          listenable: OnlineServerConfig.instance,
          builder: (ctx, _) {
            final liveCfg = OnlineServerConfig.instance;
            return AlertDialog(
              backgroundColor: NoirTheme.surface,
              title: const Row(
                children: [
                  Icon(Icons.public_rounded, color: NoirTheme.locationGreen),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text('Jogar Online pela Internet (PC & Celular)'),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1) Conectar a Servidor Online na Nuvem / Remoto
                      const Text(
                        '1. CONECTAR A UM SERVIDOR ONLINE (NUVEM OU PC DE AMIGO)',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                          color: NoirTheme.badgeGold,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Cole o endereço do servidor (ex.: Render, VPS, Radmin VPN, Tailscale ou IP público com porta 8080). Fica salvo automaticamente no computador!',
                        style: TextStyle(
                          fontSize: 12,
                          color: NoirTheme.textSecondary,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: urlCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Endereço do Servidor Online',
                                hintText: 'https://seu-hub.onrender.com',
                                prefixIcon: Icon(Icons.link_rounded),
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: testing
                                ? null
                                : () async {
                                    setDialogState(() {
                                      testing = true;
                                      feedback = 'Testando conexão...';
                                    });
                                    final ok = await liveCfg.configureServer(
                                      urlCtrl.text,
                                      enableOnlineMode: true,
                                    );
                                    setDialogState(() {
                                      testing = false;
                                      feedback = ok
                                          ? 'Conectado e salvo com sucesso!'
                                          : (liveCfg.lastError ??
                                              'Não foi possível conectar neste endereço.');
                                    });
                                  },
                            child: testing
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  )
                                : const Text('Conectar'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Criar salas Online (Internet) por padrão',
                          style: TextStyle(
                              fontSize: 12.8, fontWeight: FontWeight.w700),
                        ),
                        subtitle: const Text(
                          'Desativado = cria salas Wi-Fi LAN locais por padrão.',
                          style: TextStyle(fontSize: 11),
                        ),
                        value: liveCfg.useOnlineMode,
                        onChanged: liveCfg.serverBaseUrl == null
                            ? null
                            : (v) async {
                                await liveCfg.setUseOnlineMode(v);
                                setDialogState(() {});
                              },
                      ),

                      if (NetworkInfoService.supportsEmbeddedServer) ...[
                        const Divider(height: 22),
                        const Text(
                          '2. HOSPEDAR SERVIDOR ONLINE NESTE COMPUTADOR',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                            color: NoirTheme.locationGreen,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Transforma este computador no Servidor Online para todos os 8 jogos (funciona com Port Forwarding TCP 8080, Radmin VPN, ZeroTier, Tailscale ou rede local).',
                          style: TextStyle(
                            fontSize: 12,
                            color: NoirTheme.textSecondary,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (!liveCfg.isHostingLocalServer)
                          Row(
                            children: [
                              SizedBox(
                                width: 92,
                                child: TextField(
                                  controller: portCtrl,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    labelText: 'Porta',
                                    isDense: true,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: NoirTheme.locationGreen,
                                    foregroundColor: Colors.black,
                                  ),
                                  onPressed: togglingHost
                                      ? null
                                      : () async {
                                          setDialogState(
                                              () => togglingHost = true);
                                          final p = int.tryParse(
                                                  portCtrl.text.trim()) ??
                                              8080;
                                          final ok = await liveCfg
                                              .startLocalInternetServer(
                                                  port: p);
                                          if (ok) {
                                            urlCtrl.text =
                                                liveCfg.serverBaseUrl ?? '';
                                          }
                                          setDialogState(() {
                                            togglingHost = false;
                                            feedback = ok
                                                ? 'Servidor Online ligado na porta ${liveCfg.hostedServerPort}!'
                                                : liveCfg.lastError;
                                          });
                                        },
                                  icon: const Icon(Icons.dns_rounded, size: 18),
                                  label: const Text(
                                    'LIGAR SERVIDOR NESTE PC',
                                    style:
                                        TextStyle(fontWeight: FontWeight.w900),
                                  ),
                                ),
                              ),
                            ],
                          )
                        else
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: NoirTheme.locationGreen
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                              border:
                                  Border.all(color: NoirTheme.locationGreen),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.check_circle_rounded,
                                        size: 16,
                                        color: NoirTheme.locationGreen),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        'Servidor Online ATIVO (porta ${liveCfg.hostedServerPort})',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                          fontSize: 12.5,
                                          color: NoirTheme.locationGreen,
                                        ),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () async {
                                        await liveCfg.stopLocalInternetServer();
                                        setDialogState(() {});
                                      },
                                      child: const Text(
                                        'Desligar',
                                        style: TextStyle(
                                            color: NoirTheme.crimsonGlow),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                if (liveCfg.localLanIp != null)
                                  Text(
                                    'Rede Local / VPN: http://${liveCfg.localLanIp}:${liveCfg.hostedServerPort}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        liveCfg.publicIpv4 != null
                                            ? 'IP Público (Internet): http://${liveCfg.publicIpv4}:${liveCfg.hostedServerPort}'
                                            : (liveCfg.isFetchingPublicIp
                                                ? 'Consultando IP Público...'
                                                : 'IP Público não consultado'),
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: NoirTheme.badgeGold,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Copiar endereço',
                                      icon: const Icon(Icons.copy_rounded,
                                          size: 16),
                                      onPressed: () {
                                        final addr =
                                            liveCfg.shareableServerAddress;
                                        if (addr != null) {
                                          Clipboard.setData(
                                              ClipboardData(text: addr));
                                          setDialogState(() {
                                            feedback =
                                                'Endereço $addr copiado!';
                                          });
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                      ],

                      if (feedback != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          feedback!,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: liveCfg.isReachable
                                ? NoirTheme.locationGreen
                                : NoirTheme.crimsonGlow,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Fechar'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final games = GameRegistry.games;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF14101C),
              NoirTheme.bgDark,
              Color(0xFF0A0F18),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1080),
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: NoirTheme.badgeGold
                                        .withValues(alpha: 0.7),
                                    width: 1.4,
                                  ),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(10.5),
                                  child: Image.asset(
                                    'assets/hub/app_icon_hub.png',
                                    fit: BoxFit.cover,
                                    cacheWidth: 144,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'BIBLIOTECA DE JOGOS',
                                      style: TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 1.6,
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'Jogue Online pela Internet ou via Wi-Fi com amigos (PC, Android & iOS)',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: NoirTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: NoirTheme.badgeGold,
                                  side: BorderSide(
                                    color: NoirTheme.badgeGold
                                        .withValues(alpha: 0.7),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 8),
                                ),
                                onPressed: _openInviteDialog,
                                icon: const Icon(
                                    Icons.confirmation_number_outlined,
                                    size: 16),
                                label: const Text(
                                  'CONVITE',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              ListenableBuilder(
                                listenable: OnlineServerConfig.instance,
                                builder: (context, _) {
                                  final cfg = OnlineServerConfig.instance;
                                  final online = cfg.isReachable;
                                  return OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: online
                                          ? NoirTheme.locationGreen
                                          : NoirTheme.weaponCyan,
                                      side: BorderSide(
                                        color: (online
                                                ? NoirTheme.locationGreen
                                                : NoirTheme.weaponCyan)
                                            .withValues(alpha: 0.75),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 8),
                                    ),
                                    onPressed: _openOnlineServerDialog,
                                    icon: Icon(
                                      cfg.isHostingLocalServer
                                          ? Icons.dns_rounded
                                          : (online
                                              ? Icons.public_rounded
                                              : Icons.wifi_rounded),
                                      size: 16,
                                    ),
                                    label: Text(
                                      cfg.isHostingLocalServer
                                          ? 'HOST PC'
                                          : (online
                                              ? 'ONLINE'
                                              : (cfg.isProbing
                                                  ? '...'
                                                  : 'INTERNET')),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          ListenableBuilder(
                            listenable: OnlineServerConfig.instance,
                            builder: (context, _) {
                              final cfg = OnlineServerConfig.instance;
                              final online = cfg.isReachable;
                              return InkWell(
                                onTap: _openOnlineServerDialog,
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: NoirTheme.surface,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: online
                                          ? NoirTheme.locationGreen
                                              .withValues(alpha: 0.55)
                                          : NoirTheme.border,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        online
                                            ? Icons.public_rounded
                                            : Icons.wifi,
                                        size: 16,
                                        color: online
                                            ? NoirTheme.locationGreen
                                            : NoirTheme.badgeGold,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          cfg.isHostingLocalServer
                                              ? '${games.length} jogos • Servidor Online ATIVO neste PC (porta ${cfg.hostedServerPort}) • Clique para ver endereço'
                                              : (online
                                                  ? '${games.length} jogos • Conectado Online pela Internet (${cfg.serverBaseUrl}) • Chat de Voz WebRTC ativo'
                                                  : '${games.length} jogos disponíveis • Clique em INTERNET para jogar online pela internet ou use Wi-Fi local'),
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: NoirTheme.textSecondary,
                                          ),
                                        ),
                                      ),
                                      const Icon(
                                        Icons.settings_rounded,
                                        size: 15,
                                        color: NoirTheme.textSecondary,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                    sliver: SliverGrid(
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 300,
                        mainAxisSpacing: 16,
                        crossAxisSpacing: 16,
                        childAspectRatio: 0.78,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => _HubGameCard(game: games[index]),
                        childCount: games.length,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HubGameCard extends StatelessWidget {
  final HubGameEntry game;

  const _HubGameCard({required this.game});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: NoirTheme.surface,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: game.screenBuilder),
          );
        },
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: game.accentColor.withValues(alpha: 0.65),
              width: 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 6,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    game.iconQuarterTurns == 0
                        ? Image.asset(
                            game.iconAssetPath,
                            fit: BoxFit.cover,
                            cacheWidth: 520,
                            filterQuality: FilterQuality.medium,
                          )
                        : RotatedBox(
                            quarterTurns: game.iconQuarterTurns,
                            child: Image.asset(
                              game.iconAssetPath,
                              fit: BoxFit.cover,
                              cacheWidth: 520,
                              filterQuality: FilterQuality.medium,
                            ),
                          ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: 44,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              NoirTheme.surface.withValues(alpha: 0.96),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 10,
                      right: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: game.accentColor.withValues(alpha: 0.8),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.public_rounded,
                                size: 12, color: game.accentColor),
                            const SizedBox(width: 4),
                            Text(
                              'ONLINE • WI-FI',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w900,
                                color: game.accentColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 4,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        game.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: NoirTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Expanded(
                        child: Text(
                          game.subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: NoirTheme.textSecondary,
                            height: 1.3,
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              game.playersLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: game.accentColor,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.play_circle_fill_rounded,
                            color: game.accentColor,
                            size: 24,
                          ),
                        ],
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
