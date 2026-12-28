import 'package:detetive_forense/core/models/common_network_models.dart';
import 'package:detetive_forense/core/network/network_info_service.dart';
import 'package:detetive_forense/core/theme/noir_theme.dart';
import 'package:detetive_forense/core/widgets/p2p_online_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'pc_game_catalog.dart';
import 'pc_game_stage.dart';
import 'pc_quick_join_screen.dart';

enum _PcNavSection {
  library,
  quickJoin,
  network,
}

/// Shell principal dedicado do aplicativo de computador (`Hub de Jogos PC`).
///
/// Projetado desde o início para telas de desktop (barra lateral fixa, busca,
/// filtros por categoria, grade widescreen, painel lateral de detalhes e
/// entrada rápida Cross-Play com celulares Android/iOS).
class PcDesktopShell extends StatefulWidget {
  const PcDesktopShell({super.key});

  @override
  State<PcDesktopShell> createState() => _PcDesktopShellState();
}

class _PcDesktopShellState extends State<PcDesktopShell> {
  _PcNavSection _section = _PcNavSection.library;
  PcGameCategory _category = PcGameCategory.all;
  String _searchQuery = '';
  PcGameDefinition _selectedGame = PcGameCatalog.games.first;

  List<LocalNetworkAddress> _localAddresses = const [];
  bool _loadingNetwork = false;

  @override
  void initState() {
    super.initState();
    _refreshNetwork();
  }

  Future<void> _refreshNetwork() async {
    setState(() => _loadingNetwork = true);
    final addrs = await NetworkInfoService.listLocalAddresses();
    if (!mounted) return;
    setState(() {
      _localAddresses = addrs;
      _loadingNetwork = false;
    });
  }

  List<PcGameDefinition> get _filteredGames {
    final q = _searchQuery.trim().toLowerCase();
    return PcGameCatalog.games.where((g) {
      if (_category != PcGameCategory.all && g.category != _category) {
        return false;
      }
      if (q.isEmpty) return true;
      return g.title.toLowerCase().contains(q) ||
          g.subtitle.toLowerCase().contains(q) ||
          g.category.label.toLowerCase().contains(q);
    }).toList();
  }

  void _openGame(PcGameDefinition game) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PcGameStage(game: game),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wideSidebar = constraints.maxWidth >= 900;
        final showInspector = constraints.maxWidth >= 1180;

        return Scaffold(
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF101320),
                  NoirTheme.bgDark,
                  Color(0xFF070B12),
                ],
              ),
            ),
            child: Row(
              children: [
                _buildSidebar(expanded: wideSidebar),
                const VerticalDivider(
                    width: 1, thickness: 1, color: NoirTheme.border),
                Expanded(
                  child: switch (_section) {
                    _PcNavSection.library =>
                      _buildLibraryView(showInspector: showInspector),
                    _PcNavSection.quickJoin => const PcQuickJoinPanel(),
                    _PcNavSection.network => _buildNetworkDiagnosticsView(),
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSidebar({required bool expanded}) {
    final width = expanded ? 248.0 : 78.0;
    return Container(
      width: width,
      color: const Color(0xFF0C1018),
      padding: EdgeInsets.symmetric(
        horizontal: expanded ? 14 : 8,
        vertical: 18,
      ),
      child: Column(
        crossAxisAlignment:
            expanded ? CrossAxisAlignment.stretch : CrossAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment:
                expanded ? MainAxisAlignment.start : MainAxisAlignment.center,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: kP2pOnlineAccent.withValues(alpha: 0.8),
                    width: 1.5,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(9.5),
                  child: Image.asset(
                    'assets/hub/app_icon_hub.png',
                    fit: BoxFit.cover,
                    cacheWidth: 128,
                  ),
                ),
              ),
              if (expanded) ...[
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'HUB DE JOGOS',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'EDIÇÃO PC • v1.1.0',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: kP2pOnlineAccent,
                          letterSpacing: 0.9,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 24),
          _SidebarItem(
            icon: Icons.grid_view_rounded,
            label: 'Biblioteca (9 Jogos)',
            selected: _section == _PcNavSection.library,
            expanded: expanded,
            onTap: () => setState(() => _section = _PcNavSection.library),
          ),
          const SizedBox(height: 6),
          _SidebarItem(
            icon: Icons.vpn_key_rounded,
            label: 'Entrar por Código P2P',
            selected: _section == _PcNavSection.quickJoin,
            expanded: expanded,
            accentColor: kP2pOnlineAccent,
            onTap: () => setState(() => _section = _PcNavSection.quickJoin),
          ),
          const SizedBox(height: 6),
          _SidebarItem(
            icon: Icons.devices_rounded,
            label: 'Rede & Cross-Play',
            selected: _section == _PcNavSection.network,
            expanded: expanded,
            onTap: () {
              setState(() => _section = _PcNavSection.network);
              _refreshNetwork();
            },
          ),
          const Spacer(),
          if (expanded)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: kP2pOnlineAccent.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: kP2pOnlineAccent.withValues(alpha: 0.35),
                ),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.hub_rounded,
                          size: 16, color: kP2pOnlineAccent),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Cross-Play Ativo',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: kP2pOnlineAccentLight,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Compatível com Android e iOS via Online P2P (WebRTC) e Wi-Fi local.',
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.35,
                      color: NoirTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            )
          else
            const Tooltip(
              message: 'Cross-Play PC ↔ Android ↔ iOS ativo',
              child: Icon(Icons.hub_rounded, color: kP2pOnlineAccent, size: 22),
            ),
        ],
      ),
    );
  }

  Widget _buildLibraryView({required bool showInspector}) {
    final games = _filteredGames;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Cabeçalho Desktop com busca e filtros
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'BIBLIOTECA DE JOGOS • PC',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.4,
                                ),
                              ),
                              SizedBox(height: 3),
                              Text(
                                'Jogue no computador com amigos no celular (Android/iOS) via Online P2P ou Wi-Fi.',
                                style: TextStyle(
                                  fontSize: 12.8,
                                  color: NoirTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        SizedBox(
                          width: 240,
                          child: TextField(
                            onChanged: (v) => setState(() => _searchQuery = v),
                            decoration: const InputDecoration(
                              hintText: 'Buscar jogo...',
                              prefixIcon: Icon(Icons.search_rounded, size: 19),
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final cat in PcGameCategory.values)
                          FilterChip(
                            label: Text(cat == PcGameCategory.all
                                ? '${cat.label} (${PcGameCatalog.games.length})'
                                : cat.label),
                            selected: _category == cat,
                            selectedColor:
                                kP2pOnlineAccent.withValues(alpha: 0.22),
                            checkmarkColor: kP2pOnlineAccent,
                            onSelected: (_) => setState(() => _category = cat),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: NoirTheme.border),

              // Grade Widescreen de Jogos
              Expanded(
                child: games.isEmpty
                    ? const Center(
                        child: Text(
                          'Nenhum jogo encontrado para este filtro.',
                          style: TextStyle(color: NoirTheme.textSecondary),
                        ),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.all(24),
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 270,
                          mainAxisSpacing: 16,
                          crossAxisSpacing: 16,
                          childAspectRatio: 0.78,
                        ),
                        itemCount: games.length,
                        itemBuilder: (context, index) {
                          final game = games[index];
                          final isSelected =
                              showInspector && _selectedGame.id == game.id;
                          return _PcGameCard(
                            game: game,
                            selected: isSelected,
                            onSelect: () {
                              if (showInspector) {
                                setState(() => _selectedGame = game);
                              } else {
                                _openGame(game);
                              }
                            },
                            onLaunch: () => _openGame(game),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),

        // Painel lateral de inspeção (em telas >= 1180px)
        if (showInspector) ...[
          const VerticalDivider(
              width: 1, thickness: 1, color: NoirTheme.border),
          SizedBox(
            width: 310,
            child: _buildInspectorPanel(_selectedGame),
          ),
        ],
      ],
    );
  }

  Widget _buildInspectorPanel(PcGameDefinition game) {
    return Container(
      color: const Color(0xFF0D111A),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 0.95,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: game.accentColor.withValues(alpha: 0.75),
                  width: 1.8,
                ),
                boxShadow: [
                  BoxShadow(
                    color: game.accentColor.withValues(alpha: 0.25),
                    blurRadius: 20,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.asset(
                  game.iconAssetPath,
                  fit: BoxFit.cover,
                  cacheWidth: 520,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            game.title,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _MiniBadge(
                  label: game.visualIdentity.environmentTag,
                  color: game.visualIdentity.accent),
              _MiniBadge(label: game.playersLabel, color: game.accentColor),
              _MiniBadge(label: game.category.label, color: NoirTheme.badgeGold),
              const _MiniBadge(label: 'WI-FI • P2P', color: kP2pOnlineAccent),
            ],
          ),
          const SizedBox(height: 14),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    game.description,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.45,
                      color: NoirTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: NoirTheme.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: NoirTheme.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Cross-Play: Android • iOS • PC',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: game.accentColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '• Online P2P via código de 4 letras (WebRTC)\n'
                          '• Wi-Fi Local porta padrão ${game.wifiPort}\n'
                          '• Chat de Voz integrado sem retorno',
                          style: const TextStyle(
                            fontSize: 11.5,
                            height: 1.4,
                            color: NoirTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: game.accentColor,
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(vertical: 15),
            ),
            onPressed: () => _openGame(game),
            icon: const Icon(Icons.play_arrow_rounded, size: 22),
            label: Text(
              'ABRIR ${game.title.toUpperCase()}',
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNetworkDiagnosticsView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.devices_rounded,
                      color: kP2pOnlineAccent, size: 28),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'REDE & CROSS-PLAY (PC ↔ CELULAR)',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Como conectar seu computador com celulares Android e iOS.',
                          style: TextStyle(
                            fontSize: 13,
                            color: NoirTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _loadingNetwork ? null : _refreshNetwork,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Atualizar IPs'),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.hub_rounded, color: kP2pOnlineAccent),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Modo Online P2P (Recomendado para qualquer rede)',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        '• Funciona entre PC (Wi-Fi ou cabo), Android e iOS mesmo em redes diferentes (Wi-Fi ↔ 4G/5G).\n'
                        '• Basta criar a sala em qualquer jogo clicando em "ONLINE P2P" e enviar o código de 4 letras (ex.: K7P2) para os amigos.\n'
                        '• Você também pode usar a aba "Entrar por Código P2P" na barra lateral para entrar direto na sala de um celular.',
                        style: TextStyle(
                          fontSize: 12.8,
                          height: 1.5,
                          color: NoirTheme.textSecondary,
                        ),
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.wifi_rounded,
                              color: NoirTheme.locationGreen),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'IPs Locais deste Computador (Wi-Fi / Rede Local)',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Se estiverem na mesma rede doméstica/roteador, celulares podem conectar direto pelo IP abaixo (permita o aplicativo no Firewall do Windows se solicitado):',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: NoirTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (_loadingNetwork)
                        const LinearProgressIndicator()
                      else if (_localAddresses.isEmpty)
                        const Text(
                          'Nenhum IP local detectado (ou executando em modo navegador). Use o modo Online P2P.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: NoirTheme.badgeGold,
                          ),
                        )
                      else
                        ..._localAddresses.map(
                          (addr) => ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              addr.type == NetworkConnectionType.wifi
                                  ? Icons.wifi_rounded
                                  : Icons.settings_ethernet_rounded,
                              color: NoirTheme.locationGreen,
                            ),
                            title: Text(
                              addr.ip,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                            subtitle: Text(addr.interfaceName),
                            trailing: IconButton(
                              tooltip: 'Copiar IP',
                              icon: const Icon(Icons.copy_rounded, size: 18),
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: addr.ip));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('IP ${addr.ip} copiado!'),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.architecture_rounded,
                              color: NoirTheme.badgeGold),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Aplicativo Separado (pc_app)',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Este aplicativo de computador vive em um projeto totalmente separado (pc_app/) do app mobile (app/), pronto para receber layouts exclusivos de PC por jogo sem alterar o visual do celular, mantendo 100% de compatibilidade nas partidas.',
                        style: TextStyle(
                          fontSize: 12.8,
                          height: 1.5,
                          color: NoirTheme.textSecondary,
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

class _SidebarItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final bool expanded;
  final Color accentColor;
  final VoidCallback onTap;

  const _SidebarItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.expanded,
    this.accentColor = NoirTheme.badgeGold,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = selected ? accentColor.withValues(alpha: 0.16) : Colors.transparent;
    final fg = selected ? accentColor : NoirTheme.textSecondary;

    final content = Container(
      padding: EdgeInsets.symmetric(
        horizontal: expanded ? 12 : 10,
        vertical: 11,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: selected ? accentColor.withValues(alpha: 0.55) : Colors.transparent,
        ),
      ),
      child: Row(
        mainAxisAlignment:
            expanded ? MainAxisAlignment.start : MainAxisAlignment.center,
        children: [
          Icon(icon, size: 20, color: fg),
          if (expanded) ...[
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? NoirTheme.textPrimary : fg,
                ),
              ),
            ),
          ],
        ],
      ),
    );

    final btn = InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: content,
    );

    return expanded ? btn : Tooltip(message: label, child: btn);
  }
}

class _PcGameCard extends StatefulWidget {
  final PcGameDefinition game;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback onLaunch;

  const _PcGameCard({
    required this.game,
    required this.selected,
    required this.onSelect,
    required this.onLaunch,
  });

  @override
  State<_PcGameCard> createState() => _PcGameCardState();
}

class _PcGameCardState extends State<_PcGameCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    final highlight = widget.selected || _hovered;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onSelect,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          decoration: BoxDecoration(
            color: NoirTheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: highlight
                  ? game.accentColor
                  : game.accentColor.withValues(alpha: 0.38),
              width: highlight ? 2.0 : 1.2,
            ),
            boxShadow: highlight
                ? [
                    BoxShadow(
                      color: game.accentColor.withValues(alpha: 0.25),
                      blurRadius: 18,
                    ),
                  ]
                : null,
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 6,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      game.iconAssetPath,
                      fit: BoxFit.cover,
                      cacheWidth: 460,
                      filterQuality: FilterQuality.medium,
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
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.74),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: kP2pOnlineAccent.withValues(alpha: 0.8),
                          ),
                        ),
                        child: const Text(
                          'WI-FI • P2P',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w900,
                            color: kP2pOnlineAccentLight,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 4,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        game.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Expanded(
                        child: Text(
                          game.subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: NoirTheme.textSecondary,
                            height: 1.25,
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
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: game.accentColor,
                              foregroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              minimumSize: const Size(0, 28),
                            ),
                            onPressed: widget.onLaunch,
                            child: const Text(
                              'JOGAR',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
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

class _MiniBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _MiniBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}
