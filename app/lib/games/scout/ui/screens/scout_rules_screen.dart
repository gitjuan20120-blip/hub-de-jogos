import 'package:flutter/material.dart';

import '../../../../core/theme/noir_theme.dart';
import '../../data/scout_catalog.dart';
import '../widgets/scout_card_widget.dart';

/// Livro de Regras completo do SCOUT traduzido para Português (PT-BR)
/// com resumo interativo + todas as 8 páginas oficiais com zoom.
class ScoutRulesScreen extends StatelessWidget {
  const ScoutRulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Regras do SCOUT (PT-BR)'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
        children: [
          // Cartão resumo rápido
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  scoutIndigo.withValues(alpha: 0.45),
                  NoirTheme.surface,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: scoutAccent.withValues(alpha: 0.6)),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.auto_awesome_rounded,
                        color: scoutGold, size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'RESUMO RÁPIDO — COMO JOGAR SCOUT',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 13.5,
                          color: scoutGold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8),
                Text(
                  '1. REGRA DE OURO: você NÃO PODE reorganizar a ordem das cartas na mão durante a rodada!\n'
                  '2. INÍCIO DA RODADA: olhe sua mão e decida se mantém ou gira a MÃO INTEIRA em 180° (trazendo os números de baixo para cima).\n'
                  '3. SHOW: jogue 1 ou mais cartas ADJACENTES da mão (Iguais ou Sequência crescente/decrescente) mais fortes que o Conjunto Ativo da mesa. Mais cartas sempre vence > Iguais vencem Sequência > Número maior vence.\n'
                  '4. SCOUT: pegue 1 carta de uma das PONTAS da mesa, escolha o lado (topo/base) e insira onde quiser na mão! O dono da mesa ganha +1 Ficha de Scout (+1 pt).\n'
                  '5. SCOUT & SHOW (1x por rodada, 3–5 jogadores): faça um Scout e imediatamente um Show no mesmo turno.\n'
                  '6. PONTUAÇÃO: +1 por carta capturada + 1 por Ficha de Scout − 1 por carta na mão (quem trancar a mesa sem ninguém superar seu Show NÃO perde pontos pela mão!).',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: NoirTheme.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Referência visual das fichas oficiais
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: NoirTheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: NoirTheme.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'FICHAS OFICIAIS DO JOGO',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: scoutGold,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    _tokenPill(
                      ScoutCatalog.startingPlayerMarkerPath,
                      '1º Jogador',
                      rotate180: false,
                    ),
                    _tokenPill(
                      ScoutCatalog.scoutChipPath,
                      'Ficha Scout (+1 pt)',
                      rotate180: true,
                    ),
                    _tokenPill(ScoutCatalog.scoreChip1Path, '+1 pt'),
                    _tokenPill(ScoutCatalog.scoreChip2Path, '+2 pts'),
                    _tokenPill(ScoutCatalog.scoreChip5Path, '+5 pts'),
                    _tokenPill(ScoutCatalog.scoreChip10Path, '+10 pts'),
                    _tokenPill(ScoutCatalog.scoreChip20Path, '+20 pts'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          const Text(
            'LIVRO DE REGRAS TRADUZIDO (8 PÁGINAS OFICIAIS)',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: NoirTheme.textSecondary,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Toque em qualquer página original para abrir com zoom interativo.',
            style: TextStyle(fontSize: 11.5, color: NoirTheme.textSecondary),
          ),
          const SizedBox(height: 10),

          ...ScoutCatalog.rulePages.map(
            (page) => Container(
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: NoirTheme.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: NoirTheme.border),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: scoutAccent.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: scoutAccent),
                          ),
                          child: Text(
                            'PÁG. ${page.pageNumber}/8',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              color: scoutGold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            page.titlePtBr,
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      page.translatedTextPtBr,
                      style: const TextStyle(
                        fontSize: 12.8,
                        height: 1.48,
                        color: NoirTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => ScoutZoomDialog.showRuleImage(
                        context,
                        assetPath: page.originalAssetPath,
                        title: 'Manual Original • Página ${page.pageNumber}/8',
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: NoirTheme.surfaceElevated,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: NoirTheme.border),
                        ),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: Image.asset(
                                page.originalAssetPath,
                                width: 64,
                                height: 64,
                                cacheWidth: 160,
                                fit: BoxFit.cover,
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Ver página original do manual',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Toque para ampliar com zoom',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: NoirTheme.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.zoom_in_rounded,
                                color: scoutGold),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tokenPill(String assetPath, String label, {bool rotate180 = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: NoirTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: NoirTheme.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          RotatedBox(
            quarterTurns: rotate180 ? 2 : 0,
            child: Image.asset(
              assetPath,
              width: 20,
              height: 20,
              cacheWidth: 64,
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
