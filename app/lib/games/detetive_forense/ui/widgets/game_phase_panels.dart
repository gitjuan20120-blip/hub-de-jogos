import 'package:flutter/material.dart';

import '../../data/card_catalog.dart';
import '../../models/card_models.dart';
import '../../models/game_models.dart';
import '../../network/game_session_controller.dart';
import '../../../../core/theme/noir_theme.dart';
import 'card_zoom_modal.dart';
import 'game_card_widget.dart';

/// Painel da Fase 1: Revelação secreta da carta de papel (Regra 1.2 + 3.1).
class RoleRevealPanel extends StatefulWidget {
  final GameSessionController controller;
  final GameState state;
  final PlayerState self;

  const RoleRevealPanel({
    super.key,
    required this.controller,
    required this.state,
    required this.self,
  });

  @override
  State<RoleRevealPanel> createState() => _RoleRevealPanelState();
}

class _RoleRevealPanelState extends State<RoleRevealPanel> {
  bool _revealed = false;

  @override
  Widget build(BuildContext context) {
    final role = widget.self.role ?? RoleType.investigator;
    final isScientist = role == RoleType.forensicScientist;
    final sciPlayer = widget.state.playerById(widget.state.scientistId);
    final readyCount =
        widget.state.players.where((p) => p.isReady || p.isBot).length;

    return Card(
      color: NoirTheme.surface,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              'SUA CARTA DE JOGADOR',
              style: TextStyle(
                color: NoirTheme.badgeGold,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.0,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 6),
            if (sciPlayer != null)
              Text(
                'Cientista Forense revelado: ${sciPlayer.name}',
                style: const TextStyle(
                  fontSize: 13,
                  color: NoirTheme.weaponCyan,
                  fontWeight: FontWeight.w700,
                ),
              ),
            const SizedBox(height: 14),
            GestureDetector(
              onTap: () => setState(() => _revealed = !_revealed),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                child: SizedBox(
                  key: ValueKey(_revealed || isScientist),
                  height: 220,
                  width: 152,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: (_revealed || isScientist)
                            ? NoirTheme.badgeGold
                            : NoirTheme.border,
                        width: 2.2,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: (_revealed || isScientist)
                          ? OrientedCardImage(
                              assetPath: role.assetPath,
                              quarterTurns: role.quarterTurns,
                            )
                          : const OrientedCardImage(
                              assetPath: ItemAssets.roleBackPath,
                              quarterTurns: ItemAssets.roleBackQuarterTurns,
                            ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              (_revealed || isScientist)
                  ? role.displayName.toUpperCase()
                  : 'Toque na carta acima para revelar seu papel em segredo',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: (_revealed || isScientist) ? 18 : 13,
                fontWeight: FontWeight.w900,
                color: (_revealed || isScientist)
                    ? NoirTheme.textPrimary
                    : NoirTheme.textSecondary,
              ),
            ),
            if (_revealed || isScientist) ...[
              const SizedBox(height: 6),
              Text(
                role.shortDescription,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: NoirTheme.textSecondary,
                  height: 1.4,
                ),
              ),
            ],
            const SizedBox(height: 14),
            if (!widget.self.isReady)
              ElevatedButton.icon(
                onPressed: (_revealed || isScientist)
                    ? widget.controller.confirmRoleSeen
                    : () => setState(() => _revealed = true),
                icon: Icon((_revealed || isScientist)
                    ? Icons.check_circle_outline
                    : Icons.visibility),
                label: Text((_revealed || isScientist)
                    ? 'ESTOU PRONTO'
                    : 'REVELAR MEU PAPEL'),
              )
            else
              Text(
                'Aguardando outros jogadores ($readyCount/${widget.state.players.length})...',
                style: const TextStyle(
                  color: NoirTheme.locationGreen,
                  fontWeight: FontWeight.w700,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Painel da Fase 2: Noite — Assassino escolhe 1 Arma e 1 Pista; Cúmplice pode sugerir (Regra 3.2).
class NightKillerPanel extends StatefulWidget {
  final GameSessionController controller;
  final GameState state;
  final PlayerState self;

  const NightKillerPanel({
    super.key,
    required this.controller,
    required this.state,
    required this.self,
  });

  @override
  State<NightKillerPanel> createState() => _NightKillerPanelState();
}

class _NightKillerPanelState extends State<NightKillerPanel> {
  String? _selectedWeaponId;
  String? _selectedClueId;

  @override
  Widget build(BuildContext context) {
    final role = widget.self.role;
    final isMurderer = role == RoleType.murderer;
    final isAccomplice = role == RoleType.accomplice;
    final isScientist = role == RoleType.forensicScientist;

    if (!isMurderer && !isAccomplice && !isScientist) {
      return _NightSleepCard(
        title: 'NOITE • OLHOS FECHADOS',
        subtitle:
            'Apenas o Assassino${widget.state.players.length >= 6 ? ' e o Cúmplice' : ''} estão acordados escolhendo a Arma do Crime e a Pista do Crime...',
      );
    }

    final murderer = widget.state.playerById(widget.state.murdererId);
    final accomplice = widget.state.playerById(widget.state.accompliceId);

    if (isScientist) {
      return Card(
        color: NoirTheme.surface,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const Icon(Icons.visibility, color: NoirTheme.badgeGold, size: 32),
              const SizedBox(height: 8),
              const Text(
                'CIENTISTA FORENSE • OBSERVANDO O CRIME',
                style: TextStyle(
                  color: NoirTheme.badgeGold,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Assassino: ${murderer?.name ?? "?"}${accomplice != null ? '  •  Cúmplice: ${accomplice.name}' : ''}',
                style: const TextStyle(
                    fontWeight: FontWeight.w800, color: NoirTheme.crimsonGlow),
              ),
              const SizedBox(height: 6),
              const Text(
                'Aguardando o Assassino escolher 1 Arma do Crime e 1 Pista do Crime dentre as cartas dele...',
                textAlign: TextAlign.center,
                style: TextStyle(color: NoirTheme.textSecondary, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    if (murderer == null) return const SizedBox.shrink();

    return Card(
      color: NoirTheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: NoirTheme.crimson, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isMurderer
                  ? 'ASSASSINO • ESCOLHA A ARMA E A PISTA DO CRIME'
                  : 'CÚMPLICE • SUGIRA A ARMA E A PISTA PARA ${murderer.name.toUpperCase()}',
              style: const TextStyle(
                color: NoirTheme.crimsonGlow,
                fontWeight: FontWeight.w900,
                fontSize: 13.5,
              ),
            ),
            if (accomplice != null && isMurderer)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Seu Cúmplice é: ${accomplice.name}. ${widget.state.accompliceSuggestedWeaponId != null ? "Ele destacou uma sugestão em verde!" : "Ele pode indicar uma sugestão."}',
                  style: const TextStyle(
                      fontSize: 12, color: NoirTheme.locationGreen),
                ),
              ),
            const SizedBox(height: 12),
            const Text(
              '1) Escolha 1 Arma do Crime:',
              style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: NoirTheme.weaponCyan),
            ),
            const SizedBox(height: 8),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 0.72,
              children: murderer.weaponIds.map((wId) {
                final card = CardCatalog.weaponById(wId);
                return EvidenceCardTile(
                  assetPath: card.assetPath,
                  label: card.name,
                  isWeapon: true,
                  isSelected: _selectedWeaponId == wId,
                  isSuggested: widget.state.accompliceSuggestedWeaponId == wId,
                  onTap: () => setState(() => _selectedWeaponId = wId),
                  onZoomTap: () => CardZoomModal.showEvidence(
                    context,
                    title: card.name,
                    subtitle: 'Arma do Crime • ${murderer.name}',
                    assetPath: card.assetPath,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            const Text(
              '2) Escolha 1 Pista do Crime:',
              style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: NoirTheme.clueAmber),
            ),
            const SizedBox(height: 8),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 0.72,
              children: murderer.clueIds.map((cId) {
                final card = CardCatalog.clueById(cId);
                return EvidenceCardTile(
                  assetPath: card.assetPath,
                  label: card.name,
                  isWeapon: false,
                  isSelected: _selectedClueId == cId,
                  isSuggested: widget.state.accompliceSuggestedClueId == cId,
                  onTap: () => setState(() => _selectedClueId = cId),
                  onZoomTap: () => CardZoomModal.showEvidence(
                    context,
                    title: card.name,
                    subtitle: 'Pista do Crime • ${murderer.name}',
                    assetPath: card.assetPath,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: (_selectedWeaponId != null && _selectedClueId != null)
                  ? () {
                      if (isMurderer) {
                        widget.controller.murdererSelectCrime(
                          _selectedWeaponId!,
                          _selectedClueId!,
                        );
                      } else {
                        widget.controller.accompliceSuggestCrime(
                          _selectedWeaponId!,
                          _selectedClueId!,
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content:
                                  Text('Sugestão enviada ao Assassino!')),
                        );
                      }
                    }
                  : null,
              icon: Icon(isMurderer ? Icons.check_circle : Icons.lightbulb),
              label: Text(isMurderer
                  ? 'CONFIRMAR ARMA E PISTA DO CRIME'
                  : 'ENVIAR SUGESTÃO AO ASSASSINO'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Painel da Fase 3: Noite — Testemunha vê os dois suspeitos sem saber quem é quem (Regra 3.3).
class NightWitnessPanel extends StatelessWidget {
  final GameSessionController controller;
  final GameState state;
  final PlayerState self;

  const NightWitnessPanel({
    super.key,
    required this.controller,
    required this.state,
    required this.self,
  });

  @override
  Widget build(BuildContext context) {
    final isWitness = self.role == RoleType.witness;
    final isScientist = self.role == RoleType.forensicScientist;

    if (!isWitness && !isScientist) {
      return const _NightSleepCard(
        title: 'NOITE • OLHOS FECHADOS',
        subtitle:
            'A Testemunha está abrindo os olhos para visualizar quem são os dois suspeitos (Assassino e Cúmplice)...',
      );
    }

    if (isScientist) {
      final witness = state.playerById(state.witnessId);
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const Icon(Icons.remove_red_eye,
                  color: NoirTheme.locationGreen, size: 30),
              const SizedBox(height: 8),
              Text(
                'Mostrando os suspeitos para a Testemunha (${witness?.name ?? "?"})...',
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      );
    }

    final suspects = state.witnessSuspectIds
        .map((id) => state.playerById(id)?.name ?? '?')
        .toList();

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: NoirTheme.locationGreen, width: 1.6),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Icon(Icons.visibility_rounded,
                color: NoirTheme.locationGreen, size: 34),
            const SizedBox(height: 8),
            const Text(
              'TESTEMUNHA • SEUS SUSPEITOS',
              style: TextStyle(
                color: NoirTheme.locationGreen,
                fontWeight: FontWeight.w900,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'O Cientista Forense apontou para estes dois jogadores. Um é o Assassino e o outro é o Cúmplice (você não sabe qual é qual!):',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: NoirTheme.textSecondary),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: suspects
                  .map((name) => Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: NoirTheme.crimson.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: NoirTheme.crimsonGlow),
                        ),
                        child: Text(
                          name,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: NoirTheme.crimsonGlow,
                          ),
                        ),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: controller.witnessConfirmSeen,
              icon: const Icon(Icons.check),
              label: const Text('MEMORIZEI • FECHAR OS OLHOS'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Painel da Fase 4: Cientista Forense prepara as 4 cartas da Rodada 1 (Regras 4.1, 4.2, 4.3).
class ScientistSetupRound1Panel extends StatefulWidget {
  final GameSessionController controller;
  final GameState state;
  final PlayerState self;

  const ScientistSetupRound1Panel({
    super.key,
    required this.controller,
    required this.state,
    required this.self,
  });

  @override
  State<ScientistSetupRound1Panel> createState() =>
      _ScientistSetupRound1PanelState();
}

class _ScientistSetupRound1PanelState extends State<ScientistSetupRound1Panel> {
  int? _causeOption;
  String? _selectedLocationId;
  int? _locationOption;
  final Map<String, int> _sceneOptions = {};

  bool get _isComplete =>
      _causeOption != null &&
      _selectedLocationId != null &&
      _locationOption != null &&
      widget.state.scientistSetupSceneIds
          .every((id) => _sceneOptions.containsKey(id));

  @override
  Widget build(BuildContext context) {
    if (widget.self.role != RoleType.forensicScientist) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: const [
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: NoirTheme.badgeGold,
                ),
              ),
              SizedBox(width: 14),
              Expanded(
                child: Text(
                  'Todos abram os olhos! O Cientista Forense está analisando a cena e escolhendo as 4 pistas iniciais (Causa da Morte, Local e 2 Pistas)...',
                  style: TextStyle(fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final ScientistTile? selectedLocTile = _selectedLocationId != null
        ? CardCatalog.scientistTileById(_selectedLocationId!)
        : null;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: NoirTheme.badgeGold, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'CIENTISTA FORENSE • PREPARAÇÃO DA RODADA 1',
              style: TextStyle(
                color: NoirTheme.badgeGold,
                fontWeight: FontWeight.w900,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              '1) Escolha livremente qual das 4 cartas de Local do Crime deseja usar.\n2) Toque na opção desejada em cada uma das 4 cartas para posicionar o marcador de bala.',
              style: TextStyle(fontSize: 12, color: NoirTheme.textSecondary),
            ),
            const SizedBox(height: 12),

            // 1) Mostrar todas as 4 cartas completas de Local do Crime para escolha 100% livre do Cientista
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Escolha 1 das 4 cartas de Local do Crime:',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: NoirTheme.locationGreen,
                  ),
                ),
                if (_selectedLocationId != null)
                  const Text(
                    'Escolhida ✓',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: NoirTheme.locationGreen,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 214,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: widget.state.scientistSetupLocationIds.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (ctx, i) {
                  final locId = widget.state.scientistSetupLocationIds[i];
                  final tile = CardCatalog.scientistTileById(locId);
                  final isPicked = _selectedLocationId == locId;
                  return GestureDetector(
                    onTap: () => setState(() {
                      if (_selectedLocationId != locId) {
                        _selectedLocationId = locId;
                        _locationOption = null;
                      }
                    }),
                    child: SizedBox(
                      width: 102,
                      child: Column(
                        children: [
                          Expanded(
                            child: ScientistTileWidget(
                              tile: tile,
                              isHighlighted: isPicked,
                              onTapCard: () => setState(() {
                                if (_selectedLocationId != locId) {
                                  _selectedLocationId = locId;
                                  _locationOption = null;
                                }
                              }),
                              onZoomTap: () => CardZoomModal.showScientistTile(
                                context,
                                tile: tile,
                              ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 5, vertical: 3),
                            decoration: BoxDecoration(
                              color: isPicked
                                  ? NoirTheme.locationGreen
                                      .withValues(alpha: 0.25)
                                  : NoirTheme.surfaceElevated,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: isPicked
                                    ? NoirTheme.locationGreen
                                    : NoirTheme.border,
                              ),
                            ),
                            child: Text(
                              isPicked ? 'SELECIONADA' : 'ESCOLHER',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w900,
                                color: isPicked
                                    ? NoirTheme.locationGreen
                                    : NoirTheme.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),

            // 2) As 4 cartas da Rodada 1 para posicionar as 4 balas
            const Text(
              'Marque 1 opção com a bala em cada carta:',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: NoirTheme.badgeGold,
              ),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _InteractiveTilePicker(
                    tile: CardCatalog.causeOfDeathTile,
                    selectedOption: _causeOption,
                    onSelect: (opt) => setState(() => _causeOption = opt),
                  ),
                  const SizedBox(width: 12),
                  if (selectedLocTile != null)
                    _InteractiveTilePicker(
                      tile: selectedLocTile,
                      selectedOption: _locationOption,
                      onSelect: (opt) => setState(() => _locationOption = opt),
                    )
                  else
                    Container(
                      width: 158,
                      height: 336,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: NoirTheme.surfaceElevated,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: NoirTheme.locationGreen.withValues(alpha: 0.55),
                          width: 1.4,
                        ),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.touch_app_rounded,
                              color: NoirTheme.locationGreen, size: 34),
                          SizedBox(height: 10),
                          Text(
                            'Selecione 1 das 4 cartas de Local do Crime acima para marcar a bala',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: NoirTheme.locationGreen,
                            ),
                          ),
                        ],
                      ),
                    ),
                  for (final sceneId in widget.state.scientistSetupSceneIds) ...[
                    const SizedBox(width: 12),
                    _InteractiveTilePicker(
                      tile: CardCatalog.scientistTileById(sceneId),
                      selectedOption: _sceneOptions[sceneId],
                      onSelect: (opt) =>
                          setState(() => _sceneOptions[sceneId] = opt),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: _isComplete
                  ? () {
                      widget.controller.scientistSubmitRound1Setup(
                        causeOptionIndex: _causeOption!,
                        selectedLocationTileId: _selectedLocationId!,
                        locationOptionIndex: _locationOption!,
                        sceneOptionIndices: Map<String, int>.from(_sceneOptions),
                      );
                    }
                  : null,
              icon: const Icon(Icons.check_circle_outline),
              label: Text(_isComplete
                  ? 'CONFIRMAR 4 MARCAÇÕES E INICIAR RODADA 1'
                  : (_selectedLocationId == null
                      ? 'ESCOLHA 1 LOCAL DO CRIME E MARQUE AS 4 CARTAS'
                      : 'MARQUE A BALA EM TODAS AS 4 CARTAS')),
            ),
          ],
        ),
      ),
    );
  }
}

/// Painel da Fase 6: Virada de Rodada (2 ou 3) — Cientista marca a nova Pista Marrom (Regra 4.4 / 8.2).
class ScientistNextRoundPanel extends StatefulWidget {
  final GameSessionController controller;
  final GameState state;
  final PlayerState self;

  const ScientistNextRoundPanel({
    super.key,
    required this.controller,
    required this.state,
    required this.self,
  });

  @override
  State<ScientistNextRoundPanel> createState() =>
      _ScientistNextRoundPanelState();
}

class _ScientistNextRoundPanelState extends State<ScientistNextRoundPanel> {
  int? _selectedOpt;

  @override
  Widget build(BuildContext context) {
    if (widget.self.role != RoleType.forensicScientist ||
        widget.state.pendingScientistTileId == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: const [
              SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                    strokeWidth: 2.5, color: NoirTheme.clueAmber),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Virada de rodada! O Cientista Forense puxou uma nova carta de pista e está posicionando a bala...',
                  style: TextStyle(fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final tile =
        CardCatalog.scientistTileById(widget.state.pendingScientistTileId!);

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: NoirTheme.clueAmber, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Text(
              'NOVA PISTA PARA RODADA ${widget.state.round + 1}/${widget.state.maxRounds}',
              style: const TextStyle(
                color: NoirTheme.clueAmber,
                fontWeight: FontWeight.w900,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Leia a carta para os jogadores, escolha a melhor opção com a bala e coloque na mesa:',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: NoirTheme.textSecondary),
            ),
            const SizedBox(height: 12),
            _InteractiveTilePicker(
              tile: tile,
              selectedOption: _selectedOpt,
              onSelect: (opt) => setState(() => _selectedOpt = opt),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _selectedOpt != null
                  ? () => widget.controller.scientistPlaceNextTile(_selectedOpt!)
                  : null,
              icon: const Icon(Icons.add_task),
              label: const Text('COLOCAR PISTA NA MESA'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Painel da Fase de Evento: suporta todos os 5 eventos oficiais das cartas!
class EventResolutionPanel extends StatefulWidget {
  final GameSessionController controller;
  final GameState state;
  final PlayerState self;

  const EventResolutionPanel({
    super.key,
    required this.controller,
    required this.state,
    required this.self,
  });

  @override
  State<EventResolutionPanel> createState() => _EventResolutionPanelState();
}

class _EventResolutionPanelState extends State<EventResolutionPanel> {
  // Para Contagem Regressiva
  final Set<String> _countdownReplaceIds = {};
  final Map<String, int> _countdownNewOpts = {};

  // Para Pista Falsa
  String? _falseClueTileId;
  int? _falseClueNewOpt;

  // Para Pista Valiosa
  String? _valuableChosenNewId;
  String? _valuableReplaceId;
  int? _valuableNewOpt;

  // Para Testemunho Secreto
  String? _witnessEliminateId;
  int? _secretRepOpt;

  @override
  Widget build(BuildContext context) {
    final ev = widget.state.activeEvent;
    if (ev == null) return const SizedBox.shrink();
    final eventTile = CardCatalog.scientistTileById(ev.eventTileId);
    final isScientist = widget.self.role == RoleType.forensicScientist;
    final isWitness = widget.self.role == RoleType.witness;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: NoirTheme.weaponCyan, width: 1.8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: () => CardZoomModal.showScientistTile(
                    context,
                    tile: eventTile,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.asset(
                      eventTile.frontAssetPath,
                      width: 56,
                      height: 88,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        eventTile.title.toUpperCase(),
                        style: const TextStyle(
                          color: NoirTheme.weaponCyan,
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        eventTile.eventDescription ?? '',
                        style: const TextStyle(
                          fontSize: 12,
                          color: NoirTheme.textSecondary,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(color: NoirTheme.border, height: 20),
            if (ev.eventType == EventType.countdown)
              _buildCountdownBody(ev, isScientist)
            else if (ev.eventType == EventType.excludedEvidence)
              _buildExcludedEvidenceBody(ev)
            else if (ev.eventType == EventType.falseClue)
              _buildFalseClueBody(isScientist)
            else if (ev.eventType == EventType.valuableClue)
              _buildValuableClueBody(ev, isScientist)
            else if (ev.eventType == EventType.secretTestimony)
              _buildSecretTestimonyBody(ev, isScientist, isWitness),
          ],
        ),
      ),
    );
  }

  Widget _buildCountdownBody(ActiveEventState ev, bool isScientist) {
    if (!isScientist) {
      return const Text(
        'O Cientista Forense está escolhendo 2 peças na mesa para substituir pelas 2 novas peças. A próxima rodada será a última!',
        textAlign: TextAlign.center,
        style: TextStyle(color: NoirTheme.badgeGold, fontWeight: FontWeight.w700),
      );
    }
    final expected = ev.candidateTileIds.length >= 2 ? 2 : ev.candidateTileIds.length;
    final canConfirm = _countdownReplaceIds.length == expected &&
        ev.candidateTileIds
            .take(expected)
            .every((id) => _countdownNewOpts.containsKey(id));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '1) Selecione $expected peças da mesa para serem substituídas:',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: widget.state.boardTiles.map((b) {
            final t = CardCatalog.scientistTileById(b.tileId);
            final selected = _countdownReplaceIds.contains(b.tileId);
            return FilterChip(
              label: Text(t.title),
              selected: selected,
              onSelected: (v) {
                setState(() {
                  if (v && _countdownReplaceIds.length < expected) {
                    _countdownReplaceIds.add(b.tileId);
                  } else {
                    _countdownReplaceIds.remove(b.tileId);
                  }
                });
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        const Text(
          '2) Marque a bala nas 2 novas peças:',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ev.candidateTileIds.take(expected).map((id) {
              return Padding(
                padding: const EdgeInsets.only(right: 12),
                child: _InteractiveTilePicker(
                  tile: CardCatalog.scientistTileById(id),
                  selectedOption: _countdownNewOpts[id],
                  onSelect: (opt) =>
                      setState(() => _countdownNewOpts[id] = opt),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: canConfirm
              ? () => widget.controller.resolveCountdownEvent(
                    replaceBoardTileIds: _countdownReplaceIds.toList(),
                    newTileOptionIndices: Map<String, int>.from(_countdownNewOpts),
                  )
              : null,
          child: const Text('CONFIRMAR SUBSTITUIÇÃO E INICIAR ÚLTIMA RODADA'),
        ),
      ],
    );
  }

  Widget _buildExcludedEvidenceBody(ActiveEventState ev) {
    final currentPickerId =
        ev.pendingPlayerIds.isNotEmpty ? ev.pendingPlayerIds.first : null;
    final currentPicker = widget.state.playerById(currentPickerId);
    final isMyTurn = currentPickerId == widget.self.id;

    if (!isMyTurn) {
      return Text(
        'SEM DISCUSSÃO! Aguardando ${currentPicker?.name ?? "..."} virar 1 de suas Cartas de Pista ao contrário (sentido anti-horário)...',
        textAlign: TextAlign.center,
        style: const TextStyle(color: NoirTheme.badgeGold, fontWeight: FontWeight.w700),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'SUA VEZ! Toque em 1 de suas Cartas de Pista do Crime para virá-la ao contrário (removendo-a do jogo):',
          style: TextStyle(
              color: NoirTheme.crimsonGlow, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 0.72,
          children: widget.self.clueIds.map((cId) {
            final excluded = widget.self.excludedClueIds.contains(cId);
            final blockedKey = widget.self.id == widget.state.murdererId &&
                cId == widget.state.chosenClueId;
            final card = CardCatalog.clueById(cId);
            return Opacity(
              opacity: (excluded || blockedKey) ? 0.45 : 1.0,
              child: EvidenceCardTile(
                assetPath: card.assetPath,
                label: blockedKey ? 'CHAVE (bloqueada)' : card.name,
                isWeapon: false,
                isFaceDown: excluded,
                isKeyEvidence: blockedKey,
                onTap: (excluded || blockedKey)
                    ? null
                    : () => widget.controller.resolveExcludedEvidencePick(cId),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildFalseClueBody(bool isScientist) {
    if (!isScientist) {
      return const Text(
        'O Cientista Forense está escolhendo 1 peça em jogo para mover o Marcador de Bala para outra opção...',
        textAlign: TextAlign.center,
        style: TextStyle(color: NoirTheme.badgeGold, fontWeight: FontWeight.w700),
      );
    }

    final currentBoardTile = widget.state.boardTiles.firstWhere(
      (b) => b.tileId == _falseClueTileId,
      orElse: () => widget.state.boardTiles.first,
    );
    _falseClueTileId ??= currentBoardTile.tileId;
    final tile = CardCatalog.scientistTileById(currentBoardTile.tileId);
    final canConfirm = _falseClueNewOpt != null &&
        _falseClueNewOpt != currentBoardTile.selectedOptionIndex;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          '1) Escolha a peça em jogo:',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: widget.state.boardTiles.map((b) {
            final t = CardCatalog.scientistTileById(b.tileId);
            return ChoiceChip(
              label: Text(t.title),
              selected: _falseClueTileId == b.tileId,
              onSelected: (_) => setState(() {
                _falseClueTileId = b.tileId;
                _falseClueNewOpt = null;
              }),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        Center(
          child: _InteractiveTilePicker(
            tile: tile,
            selectedOption: _falseClueNewOpt,
            onSelect: (opt) => setState(() => _falseClueNewOpt = opt),
          ),
        ),
        const SizedBox(height: 10),
        ElevatedButton(
          onPressed: canConfirm
              ? () => widget.controller.resolveFalseClueEvent(
                    boardTileId: currentBoardTile.tileId,
                    newOptionIndex: _falseClueNewOpt!,
                  )
              : null,
          child: const Text('MOVER BALA PARA NOVA INFORMAÇÃO'),
        ),
      ],
    );
  }

  Widget _buildValuableClueBody(ActiveEventState ev, bool isScientist) {
    if (!isScientist) {
      return const Text(
        'O Cientista Forense comprou 5 Peças de Cena do Crime e está escolhendo 1 para substituir uma peça da mesa...',
        textAlign: TextAlign.center,
        style: TextStyle(color: NoirTheme.badgeGold, fontWeight: FontWeight.w700),
      );
    }

    _valuableChosenNewId ??=
        ev.candidateTileIds.isNotEmpty ? ev.candidateTileIds.first : null;
    _valuableReplaceId ??= widget.state.boardTiles.isNotEmpty
        ? widget.state.boardTiles.last.tileId
        : null;

    final canConfirm = _valuableChosenNewId != null &&
        _valuableReplaceId != null &&
        _valuableNewOpt != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          '1) Escolha qual peça da mesa será substituída:',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: widget.state.boardTiles.map((b) {
            final t = CardCatalog.scientistTileById(b.tileId);
            return ChoiceChip(
              label: Text(t.title),
              selected: _valuableReplaceId == b.tileId,
              onSelected: (_) => setState(() => _valuableReplaceId = b.tileId),
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
        const Text(
          '2) Escolha 1 dentre as 5 novas peças compradas:',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: ev.candidateTileIds.map((id) {
            final t = CardCatalog.scientistTileById(id);
            return ChoiceChip(
              label: Text(t.title),
              selected: _valuableChosenNewId == id,
              onSelected: (_) => setState(() {
                _valuableChosenNewId = id;
                _valuableNewOpt = null;
              }),
            );
          }).toList(),
        ),
        if (_valuableChosenNewId != null) ...[
          const SizedBox(height: 12),
          Center(
            child: _InteractiveTilePicker(
              tile: CardCatalog.scientistTileById(_valuableChosenNewId!),
              selectedOption: _valuableNewOpt,
              onSelect: (opt) => setState(() => _valuableNewOpt = opt),
            ),
          ),
        ],
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: canConfirm
              ? () => widget.controller.resolveValuableClueEvent(
                    chosenNewTileId: _valuableChosenNewId!,
                    replaceBoardTileId: _valuableReplaceId!,
                    newOptionIndex: _valuableNewOpt!,
                  )
              : null,
          child: const Text('SUBSTITUIR PEÇA NA MESA'),
        ),
      ],
    );
  }

  Widget _buildSecretTestimonyBody(
    ActiveEventState ev,
    bool isScientist,
    bool isWitness,
  ) {
    if (ev.waitingForWitness) {
      if (!isWitness) {
        return const _NightSleepCard(
          title: 'TESTEMUNHO SECRETO • OLHOS FECHADOS',
          subtitle:
              'A Testemunha está escolhendo silenciosamente 1 peça na mesa para eliminar...',
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'TESTEMUNHA: Escolha 1 Peça de Cena do Crime da mesa para eliminar:',
            style: TextStyle(
                color: NoirTheme.locationGreen, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: widget.state.boardTiles.map((b) {
              final t = CardCatalog.scientistTileById(b.tileId);
              return ChoiceChip(
                label: Text(t.title),
                selected: _witnessEliminateId == b.tileId,
                onSelected: (_) => setState(() => _witnessEliminateId = b.tileId),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _witnessEliminateId != null
                ? () => widget.controller
                    .resolveSecretTestimonyWitnessPick(_witnessEliminateId!)
                : null,
            child: const Text('ELIMINAR PEÇA SELECIONADA'),
          ),
        ],
      );
    }

    // Parte B: Cientista marca a bala na peça substituta
    if (!isScientist || ev.replacementTileId == null) {
      return const Text(
        'A Testemunha eliminou uma peça! O Cientista Forense está posicionando a bala na peça substituta...',
        textAlign: TextAlign.center,
        style: TextStyle(color: NoirTheme.badgeGold, fontWeight: FontWeight.w700),
      );
    }

    final repTile = CardCatalog.scientistTileById(ev.replacementTileId!);
    return Column(
      children: [
        Text(
          'Peça substituta sorteada: ${repTile.title}',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        _InteractiveTilePicker(
          tile: repTile,
          selectedOption: _secretRepOpt,
          onSelect: (opt) => setState(() => _secretRepOpt = opt),
        ),
        const SizedBox(height: 10),
        ElevatedButton(
          onPressed: _secretRepOpt != null
              ? () => widget.controller
                  .resolveSecretTestimonyScientistMark(_secretRepOpt!)
              : null,
          child: const Text('CONFIRMAR SUBSTITUIÇÃO'),
        ),
      ],
    );
  }
}

/// Painel da Fase 7: Última Chance — Assassino (com apoio do Cúmplice) tenta apontar a Testemunha (Regras 6.1 & 7.1).
class WitnessHuntPanel extends StatefulWidget {
  final GameSessionController controller;
  final GameState state;
  final PlayerState self;

  const WitnessHuntPanel({
    super.key,
    required this.controller,
    required this.state,
    required this.self,
  });

  @override
  State<WitnessHuntPanel> createState() => _WitnessHuntPanelState();
}

class _WitnessHuntPanelState extends State<WitnessHuntPanel> {
  String? _selectedTargetId;

  @override
  Widget build(BuildContext context) {
    final isMurderer = widget.self.role == RoleType.murderer;
    final isAccomplice = widget.self.role == RoleType.accomplice;

    final candidates = widget.state.players
        .where((p) =>
            p.id != widget.state.scientistId &&
            p.id != widget.state.murdererId &&
            p.id != widget.state.accompliceId)
        .toList();

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: NoirTheme.crimsonGlow, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'ÚLTIMA CHANCE • CAÇADA À TESTEMUNHA',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: NoirTheme.crimsonGlow,
                fontWeight: FontWeight.w900,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'A Arma e a Pista do crime foram descobertas! Porém, se o Assassino descobrir quem é a Testemunha, ele vira o jogo e vence!',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: NoirTheme.textSecondary),
            ),
            const SizedBox(height: 12),
            if (isMurderer || isAccomplice) ...[
              if (isMurderer &&
                  widget.state.accompliceSuggestedWitnessId != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Sugestão do Cúmplice: ${widget.state.playerById(widget.state.accompliceSuggestedWitnessId)?.name ?? ""}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: NoirTheme.locationGreen,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: candidates.map((p) {
                  return ChoiceChip(
                    label: Text(p.name),
                    selected: _selectedTargetId == p.id,
                    selectedColor: NoirTheme.crimson.withValues(alpha: 0.35),
                    onSelected: (_) => setState(() => _selectedTargetId = p.id),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                onPressed: _selectedTargetId != null
                    ? () {
                        if (isMurderer) {
                          widget.controller
                              .murdererGuessWitness(_selectedTargetId!);
                        } else {
                          widget.controller
                              .accompliceSuggestWitness(_selectedTargetId!);
                        }
                      }
                    : null,
                icon: Icon(isMurderer ? Icons.gps_fixed : Icons.lightbulb),
                label: Text(isMurderer
                    ? 'APONTAR TESTEMUNHA (DECISÃO FINAL)'
                    : 'SUGERIR TESTEMUNHA AO ASSASSINO'),
              ),
            ] else
              const Text(
                'Aguardando o Assassino e o Cúmplice decidirem quem eles acham que é a Testemunha...',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: NoirTheme.badgeGold,
                  fontWeight: FontWeight.w700,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Painel da Fase 8: Fim de Jogo com revelação completa de papéis, Arma e Pista do crime!
class GameOverPanel extends StatelessWidget {
  final GameSessionController controller;
  final GameState state;

  const GameOverPanel({
    super.key,
    required this.controller,
    required this.state,
  });

  @override
  Widget build(BuildContext context) {
    final investigatorsWon = state.winnerTeam == WinnerTeam.investigators;
    final accent =
        investigatorsWon ? NoirTheme.locationGreen : NoirTheme.crimsonGlow;
    final murderer = state.playerById(state.murdererId);
    final weapon = state.chosenWeaponId != null
        ? CardCatalog.weaponById(state.chosenWeaponId!)
        : null;
    final clue = state.chosenClueId != null
        ? CardCatalog.clueById(state.chosenClueId!)
        : null;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: accent, width: 2.2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(
              investigatorsWon ? Icons.verified_rounded : Icons.warning_rounded,
              color: accent,
              size: 42,
            ),
            const SizedBox(height: 8),
            Text(
              investigatorsWon
                  ? 'VITÓRIA DOS INVESTIGADORES!'
                  : 'VITÓRIA DO ASSASSINO${state.accompliceId != null ? ' E CÚMPLICE' : ''}!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: accent,
              ),
            ),
            if (state.winReason != null) ...[
              const SizedBox(height: 6),
              Text(
                state.winReason!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13.5, height: 1.4),
              ),
            ],
            if (weapon != null && clue != null) ...[
              const SizedBox(height: 14),
              Text(
                'SOLUÇÃO DO CRIME (${murderer?.name ?? "?"})',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: NoirTheme.badgeGold,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 96,
                    height: 132,
                    child: EvidenceCardTile(
                      assetPath: weapon.assetPath,
                      label: weapon.name,
                      isWeapon: true,
                      isKeyEvidence: true,
                      onZoomTap: () => CardZoomModal.showEvidence(
                        context,
                        title: weapon.name,
                        subtitle: 'Arma do Crime escolhida pelo Assassino',
                        assetPath: weapon.assetPath,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  SizedBox(
                    width: 96,
                    height: 132,
                    child: EvidenceCardTile(
                      assetPath: clue.assetPath,
                      label: clue.name,
                      isWeapon: false,
                      isKeyEvidence: true,
                      onZoomTap: () => CardZoomModal.showEvidence(
                        context,
                        title: clue.name,
                        subtitle: 'Pista do Crime escolhida pelo Assassino',
                        assetPath: clue.assetPath,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const Divider(color: NoirTheme.border, height: 22),
            const Text(
              'PAPÉIS REVELADOS:',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: NoirTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: state.players.map((p) {
                final r = p.role ?? RoleType.investigator;
                return Chip(
                  backgroundColor: NoirTheme.surfaceElevated,
                  side: BorderSide(
                    color: r.isEvil
                        ? NoirTheme.crimsonGlow
                        : (r == RoleType.forensicScientist
                            ? NoirTheme.badgeGold
                            : NoirTheme.locationGreen),
                  ),
                  label: Text(
                    '${p.name}: ${r.displayName}',
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            if (controller.isHost)
              ElevatedButton.icon(
                onPressed: controller.resetToLobby,
                icon: const Icon(Icons.replay_rounded),
                label: const Text('JOGAR NOVAMENTE NA MESMA SALA'),
              )
            else
              const Text(
                'Aguardando o Anfitrião iniciar uma nova partida...',
                textAlign: TextAlign.center,
                style: TextStyle(color: NoirTheme.textSecondary),
              ),
          ],
        ),
      ),
    );
  }
}

class _InteractiveTilePicker extends StatelessWidget {
  final ScientistTile tile;
  final int? selectedOption;
  final ValueChanged<int> onSelect;

  const _InteractiveTilePicker({
    required this.tile,
    required this.selectedOption,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 158,
      child: Column(
        children: [
          ScientistTileWidget(
            tile: tile,
            selectedOptionIndex: selectedOption,
            interactiveOptions: true,
            isHighlighted: selectedOption != null,
            onOptionSelected: onSelect,
            onZoomTap: () => CardZoomModal.showScientistTile(
              context,
              tile: tile,
              selectedOptionIndex: selectedOption,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            selectedOption != null
                ? 'Bala: ${tile.options[selectedOption!]}'
                : 'Toque em 1 opção',
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: selectedOption != null
                  ? NoirTheme.badgeGold
                  : NoirTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _NightSleepCard extends StatelessWidget {
  final String title;
  final String subtitle;

  const _NightSleepCard({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF0B0E17),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFF283152), width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(Icons.nights_stay_rounded,
                size: 38, color: Color(0xFF7B90D2)),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 15,
                letterSpacing: 0.8,
                color: Color(0xFFB4C5F5),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: NoirTheme.textSecondary,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
