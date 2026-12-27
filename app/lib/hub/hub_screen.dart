import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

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
    _initOnlineAndDeepLink();
  }

  Future<void> _initOnlineAndDeepLink() async {
    await OnlineServerConfig.instance.initialize();
    if (!mounted) return;
    final link = OnlineServerConfig.instance.consumeDeepLink();
    if (link != null) {
      final game = GameRegistry.byId(link.gameId);
      if (game != null && mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (ctx) => game.buildForDeepLink(ctx, link.roomCode),
            ),
          );
        });
      }
    }
  }

  void _openOnlineServerDialog() {
    final cfg = OnlineServerConfig.instance;
    final urlCtrl = TextEditingController(text: cfg.serverBaseUrl ?? '');
    bool testing = false;
    String? feedback;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: NoirTheme.surface,
          title: const Row(
            children: [
              Icon(Icons.public_rounded, color: NoirTheme.locationGreen),
              SizedBox(width: 8),
              Expanded(child: Text('Modo Online (Navegador / Internet)')),
            ],
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  cfg.isReachable
                      ? 'Conectado ao Servidor Online (${cfg.serverBaseUrl}). Todos os ${GameRegistry.games.length} jogos podem criar e entrar em salas por código de 4 letras!'
                      : 'Informe o endereço do Servidor Online do Hub de Jogos (ex.: https://hub-de-jogos.onrender.com ou http://127.0.0.1:8080) para jogar online pela internet com amigos no navegador ou celular.',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: NoirTheme.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: urlCtrl,
                  decoration: const InputDecoration(
                    labelText: 'URL do Servidor Online',
                    hintText: 'https://seu-hub.onrender.com',
                    prefixIcon: Icon(Icons.link_rounded),
                  ),
                ),
                const SizedBox(height: 10),
                if (!kIsWeb)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Priorizar Salas Online ao criar sala',
                      style:
                          TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                    subtitle: const Text(
                      'Desativado = cria salas Wi-Fi LAN locais por padrão.',
                      style: TextStyle(fontSize: 11.5),
                    ),
                    value: cfg.useOnlineMode,
                    onChanged: cfg.serverBaseUrl == null
                        ? null
                        : (v) {
                            cfg.setUseOnlineMode(v);
                            setDialogState(() {});
                          },
                  ),
                if (feedback != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    feedback!,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: cfg.isReachable
                          ? NoirTheme.locationGreen
                          : NoirTheme.crimsonGlow,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Fechar'),
            ),
            ElevatedButton.icon(
              onPressed: testing
                  ? null
                  : () async {
                      setDialogState(() {
                        testing = true;
                        feedback = 'Testando conexão...';
                      });
                      final ok = await cfg.configureServer(
                        urlCtrl.text,
                        enableOnlineMode: true,
                      );
                      setDialogState(() {
                        testing = false;
                        feedback = ok
                            ? 'Servidor Online conectado com sucesso!'
                            : (cfg.lastError ??
                                'Não foi possível conectar neste servidor.');
                      });
                    },
              icon: testing
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check_circle_outline_rounded, size: 18),
              label: const Text('Conectar'),
            ),
          ],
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
              constraints: const BoxConstraints(maxWidth: 960),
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
                                      'Jogue Online no Navegador ou via Wi-Fi com amigos',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: NoirTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              ListenableBuilder(
                                listenable: OnlineServerConfig.instance,
                                builder: (context, _) {
                                  final cfg = OnlineServerConfig.instance;
                                  final online = cfg.isReachable;
                                  return OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: online
                                          ? NoirTheme.locationGreen
                                          : NoirTheme.badgeGold,
                                      side: BorderSide(
                                        color: (online
                                                ? NoirTheme.locationGreen
                                                : NoirTheme.badgeGold)
                                            .withValues(alpha: 0.7),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 8),
                                    ),
                                    onPressed: _openOnlineServerDialog,
                                    icon: Icon(
                                      online
                                          ? Icons.public_rounded
                                          : Icons.wifi_rounded,
                                      size: 16,
                                    ),
                                    label: Text(
                                      online
                                          ? 'ONLINE'
                                          : (cfg.isProbing
                                              ? '...'
                                              : 'SERVIDOR'),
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
                                          online
                                              ? '${games.length} jogos • Modo Online Ativo (salas com código + chat de voz WebRTC)'
                                              : '${games.length} jogos disponíveis • Multiplayer Online / Wi-Fi + Chat de Voz sem retorno',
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
