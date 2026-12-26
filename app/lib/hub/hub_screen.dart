import 'package:flutter/material.dart';

import '../core/platform/ios_pwa_detector.dart';
import '../core/theme/noir_theme.dart';
import 'game_registry.dart';

class HubScreen extends StatelessWidget {
  const HubScreen({super.key});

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
                                      'Escolha um jogo para jogar com amigos via Wi-Fi',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: NoirTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: NoirTheme.surface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: NoirTheme.border),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.wifi,
                                    size: 16, color: NoirTheme.locationGreen),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '${games.length} jogos disponíveis • Multiplayer Wi-Fi + Chat de Voz sem retorno',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: NoirTheme.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (shouldShowIosInstallHint) ...[
                            const SizedBox(height: 12),
                            const _IosInstallBanner(),
                          ],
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
                            Icon(Icons.wifi,
                                size: 12, color: game.accentColor),
                            const SizedBox(width: 4),
                            Text(
                              'WI-FI',
                              style: TextStyle(
                                fontSize: 10,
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

class _IosInstallBanner extends StatefulWidget {
  const _IosInstallBanner();

  @override
  State<_IosInstallBanner> createState() => _IosInstallBannerState();
}

class _IosInstallBannerState extends State<_IosInstallBanner> {
  bool _dismissed = false;

  @override
  Widget build(BuildContext context) {
    if (_dismissed) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: NoirTheme.badgeGold.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: NoirTheme.badgeGold.withValues(alpha: 0.55),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.ios_share_rounded,
            size: 22,
            color: NoirTheme.badgeGold,
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Instalar no iPhone (sem computador)',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: NoirTheme.badgeGold,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'No Safari, toque em Compartilhar (↑) e escolha "Adicionar à Tela de Início" para usar em tela cheia com ícone próprio.',
                  style: TextStyle(
                    fontSize: 12,
                    color: NoirTheme.textSecondary,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            onPressed: () => setState(() => _dismissed = true),
            icon: const Icon(
              Icons.close_rounded,
              size: 18,
              color: NoirTheme.textSecondary,
            ),
            tooltip: 'Fechar aviso',
          ),
        ],
      ),
    );
  }
}

