import 'package:flutter/material.dart';

import '../../../../core/theme/noir_theme.dart';
import '../../data/rats_relics_catalog.dart';
import '../../models/rats_relics_models.dart';
import '../widgets/rats_relics_card_widget.dart';

class RatsRelicsRulesScreen extends StatelessWidget {
  const RatsRelicsRulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final sampleRats = <RatCard>[];
    final seenRats = <RatKind>{};
    for (final r in RatsRelicsCatalog.buildOfficial30Rats()) {
      if (seenRats.add(r.kind)) sampleRats.add(r);
    }

    final sampleRelics = <RelicCard>[];
    final seenRelics = <RelicKind>{};
    for (final c in [
      ...RatsRelicsCatalog.buildOfficial30Relics(threePlayerMode: false),
      ...RatsRelicsCatalog.buildOfficial30Relics(threePlayerMode: true),
    ]) {
      if (seenRelics.add(c.kind)) sampleRelics.add(c);
    }

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Regras • Rats & Relics (PT-BR)'),
          bottom: const TabBar(
            indicatorColor: rrGold,
            labelColor: rrGold,
            unselectedLabelColor: NoirTheme.textSecondary,
            tabs: [
              Tab(icon: Icon(Icons.menu_book_rounded), text: 'Manual PT-BR'),
              Tab(icon: Icon(Icons.style_rounded), text: 'Cartas (9+16)'),
              Tab(icon: Icon(Icons.image_rounded), text: 'Original'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildManualTab(),
            _buildCardsTab(context, sampleRats, sampleRelics),
            _buildOriginalPagesTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildManualTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _RuleCard(
          title: 'Objetivo do Jogo (2 a 3 Jogadores)',
          icon: Icons.emoji_events_rounded,
          color: rrGold,
          body:
              'Nas ruínas de uma ordem caída, clãs de ratos lutam pelo controle de artefatos antigos.\n'
              'O jogo gira em torno de combinar 1 Rato + 1 Relíquia em pares na mesa. Cada Rato define QUANDO o efeito ativa, e a Relíquia define O QUE o efeito faz — incluindo condições instantâneas de VITÓRIA!',
        ),
        _RuleCard(
          title: 'Preparação e Limite de Mão',
          icon: Icons.layers_rounded,
          color: rrEmerald,
          body:
              '• 30 cartas de Ratos e 30 cartas de Relíquias em baralhos separados.\n'
              '• No modo de 3 jogadores, as 3 Coroas e 2 Machados são substituídos automaticamente por 3 Cetros e 2 Adagas.\n'
              '• Cada jogador começa com 3 Ratos e 3 Relíquias na mão.\n'
              '• Limite de mão: 10 cartas (5 Ratos e 5 Relíquias). Você sempre mantém quantidade igual de Ratos e Relíquias na mão, baralhos e descartes.\n'
              '• As pilhas de descarte são compartilhadas e ABERTAS para todos verem.',
        ),
        _RuleCard(
          title: 'No Seu Turno',
          icon: Icons.play_circle_fill_rounded,
          color: rrArcane,
          body: 'Escolha obrigatoriamente UMA das duas ações:\n'
              '1) Jogar 1 Rato + 1 Relíquia da mão em par na sua mesa (respeitando a condição de jogo do Rato — uma carta nunca satisfaz a própria condição).\n'
              'OU\n'
              '2) Comprar 1 Rato e 1 Relíquia clicando nos baralhos empilhados (apenas se tiver menos de 10 cartas na mão).\n\n'
              '• Caso raro: se tiver 5 Ratos na mão e nenhum puder ser jogado, você pode revelar a mão e encerrar a partida em EMPATE.',
        ),
        _RuleCard(
          title: 'Ordem de Resolução e Cadeias',
          icon: Icons.bolt_rounded,
          color: rrCrimson,
          body:
              '• Quando um evento dispara vários efeitos, o JOGADOR ATIVO resolve todos os seus primeiro (inclusive novas cadeias que ele gerar), depois o próximo jogador em sentido horário.\n'
              '• Um evento pode disparar a si mesmo (ex.: Bruxa com Pergaminho).\n'
              '• Se um único evento causar múltiplos efeitos para o mesmo jogador, ele escolhe a ordem de resolução.\n'
              '• Condições ativas de entrada (Sacrificar aliado ou Descartar da mão) ocorrem simultaneamente à entrada do Rato.\n'
              '• Se vários ratos morrem de uma vez, quem causou a morte escolhe a ordem em que vão para o descarte.',
        ),
        _RuleCard(
          title: 'Regras Específicas Importantes',
          icon: Icons.gavel_rounded,
          color: rrGold,
          body:
              '• Coroa (7 ratos) / Cetro (6 ratos em 3P) / Foice (4 Armas) / Lanterna (10 cartas na mão): verificam a condição APÓS a resolução do efeito. Se cumprida, o jogo acaba imediatamente!\n'
              '• Espelho: quem ativa PERDE imediatamente! Em 3 jogadores, o perdedor é eliminado, descarta todas as cartas da mão e mesa (sem disparar Armadilheiro) e a partida continua para os outros 2.\n'
              '• Rei: ativa 2 vezes ao entrar — a 2ª vez resolve mesmo se o Rei morrer na 1ª!\n'
              '• Ladino: dispara quando qualquer outro Ladino (aliado OU inimigo) entra em jogo.\n'
              '• Sino e Osso: colocam cartas em jogo sob seu controle IGNORANDO condições de jogo e disparando efeitos de entrada (Caçadora, Mercador, Ladino, Rei).\n'
              '• Alaúde: troca 1 aliado por 1 inimigo SEM disparar efeitos de entrada!\n'
              '• Chave: permite jogar outro par da mão mesmo fora do seu turno.',
        ),
      ],
    );
  }

  Widget _buildCardsTab(
    BuildContext context,
    List<RatCard> rats,
    List<RelicCard> relics,
  ) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'OS 9 RATOS (TOQUE PARA AMPLIAR)',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w900,
            color: rrEmerald,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 10),
        ...rats.map(
          (r) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            color: NoirTheme.surface,
            child: ListTile(
              onTap: () => showRatZoomDialog(context, r),
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Image.asset(r.assetPath,
                    width: 44, height: 60, fit: BoxFit.cover, cacheWidth: 140),
              ),
              title: Text(
                r.namePtBr,
                style: const TextStyle(
                    fontWeight: FontWeight.w900, color: rrGold),
              ),
              subtitle: Text(
                'Condição: ${r.playConditionPtBr}\nGatilho: ${r.triggerPtBr}',
                style: const TextStyle(fontSize: 12, height: 1.3),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'AS 16 RELÍQUIAS (BERLOQUE T • ARMA W • ARCANO A)',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w900,
            color: rrGold,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 10),
        ...relics.map(
          (c) {
            final col = relicTypeColor(c.type);
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              color: NoirTheme.surface,
              child: ListTile(
                onTap: () => showRelicZoomDialog(context, c),
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Image.asset(c.assetPath,
                      width: 44,
                      height: 60,
                      fit: BoxFit.cover,
                      cacheWidth: 140),
                ),
                title: Row(
                  children: [
                    Text(
                      c.namePtBr,
                      style:
                          TextStyle(fontWeight: FontWeight.w900, color: col),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: col.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: col),
                      ),
                      child: Text(
                        '${c.type.labelPtBr} (${c.type.shortCode})',
                        style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: col),
                      ),
                    ),
                  ],
                ),
                subtitle: Text(
                  c.effectPtBr,
                  style: const TextStyle(fontSize: 12, height: 1.3),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildOriginalPagesTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Folheto Oficial de Regras (use pinça ou scroll para dar zoom):',
          style: TextStyle(fontSize: 12.5, color: NoirTheme.textSecondary),
        ),
        const SizedBox(height: 12),
        for (int i = 0; i < 2; i++) ...[
          Text(
            'Página ${i + 1}',
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              color: rrGold,
            ),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: InteractiveViewer(
              minScale: 1.0,
              maxScale: 4.0,
              child: Image.asset(
                i == 0
                    ? RatsRelicsCatalog.ruleSheet1Path
                    : RatsRelicsCatalog.ruleSheet2Path,
                fit: BoxFit.contain,
              ),
            ),
          ),
          const SizedBox(height: 18),
        ],
      ],
    );
  }
}

class _RuleCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final String body;

  const _RuleCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: NoirTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: const TextStyle(
              fontSize: 12.8,
              color: NoirTheme.textPrimary,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}
