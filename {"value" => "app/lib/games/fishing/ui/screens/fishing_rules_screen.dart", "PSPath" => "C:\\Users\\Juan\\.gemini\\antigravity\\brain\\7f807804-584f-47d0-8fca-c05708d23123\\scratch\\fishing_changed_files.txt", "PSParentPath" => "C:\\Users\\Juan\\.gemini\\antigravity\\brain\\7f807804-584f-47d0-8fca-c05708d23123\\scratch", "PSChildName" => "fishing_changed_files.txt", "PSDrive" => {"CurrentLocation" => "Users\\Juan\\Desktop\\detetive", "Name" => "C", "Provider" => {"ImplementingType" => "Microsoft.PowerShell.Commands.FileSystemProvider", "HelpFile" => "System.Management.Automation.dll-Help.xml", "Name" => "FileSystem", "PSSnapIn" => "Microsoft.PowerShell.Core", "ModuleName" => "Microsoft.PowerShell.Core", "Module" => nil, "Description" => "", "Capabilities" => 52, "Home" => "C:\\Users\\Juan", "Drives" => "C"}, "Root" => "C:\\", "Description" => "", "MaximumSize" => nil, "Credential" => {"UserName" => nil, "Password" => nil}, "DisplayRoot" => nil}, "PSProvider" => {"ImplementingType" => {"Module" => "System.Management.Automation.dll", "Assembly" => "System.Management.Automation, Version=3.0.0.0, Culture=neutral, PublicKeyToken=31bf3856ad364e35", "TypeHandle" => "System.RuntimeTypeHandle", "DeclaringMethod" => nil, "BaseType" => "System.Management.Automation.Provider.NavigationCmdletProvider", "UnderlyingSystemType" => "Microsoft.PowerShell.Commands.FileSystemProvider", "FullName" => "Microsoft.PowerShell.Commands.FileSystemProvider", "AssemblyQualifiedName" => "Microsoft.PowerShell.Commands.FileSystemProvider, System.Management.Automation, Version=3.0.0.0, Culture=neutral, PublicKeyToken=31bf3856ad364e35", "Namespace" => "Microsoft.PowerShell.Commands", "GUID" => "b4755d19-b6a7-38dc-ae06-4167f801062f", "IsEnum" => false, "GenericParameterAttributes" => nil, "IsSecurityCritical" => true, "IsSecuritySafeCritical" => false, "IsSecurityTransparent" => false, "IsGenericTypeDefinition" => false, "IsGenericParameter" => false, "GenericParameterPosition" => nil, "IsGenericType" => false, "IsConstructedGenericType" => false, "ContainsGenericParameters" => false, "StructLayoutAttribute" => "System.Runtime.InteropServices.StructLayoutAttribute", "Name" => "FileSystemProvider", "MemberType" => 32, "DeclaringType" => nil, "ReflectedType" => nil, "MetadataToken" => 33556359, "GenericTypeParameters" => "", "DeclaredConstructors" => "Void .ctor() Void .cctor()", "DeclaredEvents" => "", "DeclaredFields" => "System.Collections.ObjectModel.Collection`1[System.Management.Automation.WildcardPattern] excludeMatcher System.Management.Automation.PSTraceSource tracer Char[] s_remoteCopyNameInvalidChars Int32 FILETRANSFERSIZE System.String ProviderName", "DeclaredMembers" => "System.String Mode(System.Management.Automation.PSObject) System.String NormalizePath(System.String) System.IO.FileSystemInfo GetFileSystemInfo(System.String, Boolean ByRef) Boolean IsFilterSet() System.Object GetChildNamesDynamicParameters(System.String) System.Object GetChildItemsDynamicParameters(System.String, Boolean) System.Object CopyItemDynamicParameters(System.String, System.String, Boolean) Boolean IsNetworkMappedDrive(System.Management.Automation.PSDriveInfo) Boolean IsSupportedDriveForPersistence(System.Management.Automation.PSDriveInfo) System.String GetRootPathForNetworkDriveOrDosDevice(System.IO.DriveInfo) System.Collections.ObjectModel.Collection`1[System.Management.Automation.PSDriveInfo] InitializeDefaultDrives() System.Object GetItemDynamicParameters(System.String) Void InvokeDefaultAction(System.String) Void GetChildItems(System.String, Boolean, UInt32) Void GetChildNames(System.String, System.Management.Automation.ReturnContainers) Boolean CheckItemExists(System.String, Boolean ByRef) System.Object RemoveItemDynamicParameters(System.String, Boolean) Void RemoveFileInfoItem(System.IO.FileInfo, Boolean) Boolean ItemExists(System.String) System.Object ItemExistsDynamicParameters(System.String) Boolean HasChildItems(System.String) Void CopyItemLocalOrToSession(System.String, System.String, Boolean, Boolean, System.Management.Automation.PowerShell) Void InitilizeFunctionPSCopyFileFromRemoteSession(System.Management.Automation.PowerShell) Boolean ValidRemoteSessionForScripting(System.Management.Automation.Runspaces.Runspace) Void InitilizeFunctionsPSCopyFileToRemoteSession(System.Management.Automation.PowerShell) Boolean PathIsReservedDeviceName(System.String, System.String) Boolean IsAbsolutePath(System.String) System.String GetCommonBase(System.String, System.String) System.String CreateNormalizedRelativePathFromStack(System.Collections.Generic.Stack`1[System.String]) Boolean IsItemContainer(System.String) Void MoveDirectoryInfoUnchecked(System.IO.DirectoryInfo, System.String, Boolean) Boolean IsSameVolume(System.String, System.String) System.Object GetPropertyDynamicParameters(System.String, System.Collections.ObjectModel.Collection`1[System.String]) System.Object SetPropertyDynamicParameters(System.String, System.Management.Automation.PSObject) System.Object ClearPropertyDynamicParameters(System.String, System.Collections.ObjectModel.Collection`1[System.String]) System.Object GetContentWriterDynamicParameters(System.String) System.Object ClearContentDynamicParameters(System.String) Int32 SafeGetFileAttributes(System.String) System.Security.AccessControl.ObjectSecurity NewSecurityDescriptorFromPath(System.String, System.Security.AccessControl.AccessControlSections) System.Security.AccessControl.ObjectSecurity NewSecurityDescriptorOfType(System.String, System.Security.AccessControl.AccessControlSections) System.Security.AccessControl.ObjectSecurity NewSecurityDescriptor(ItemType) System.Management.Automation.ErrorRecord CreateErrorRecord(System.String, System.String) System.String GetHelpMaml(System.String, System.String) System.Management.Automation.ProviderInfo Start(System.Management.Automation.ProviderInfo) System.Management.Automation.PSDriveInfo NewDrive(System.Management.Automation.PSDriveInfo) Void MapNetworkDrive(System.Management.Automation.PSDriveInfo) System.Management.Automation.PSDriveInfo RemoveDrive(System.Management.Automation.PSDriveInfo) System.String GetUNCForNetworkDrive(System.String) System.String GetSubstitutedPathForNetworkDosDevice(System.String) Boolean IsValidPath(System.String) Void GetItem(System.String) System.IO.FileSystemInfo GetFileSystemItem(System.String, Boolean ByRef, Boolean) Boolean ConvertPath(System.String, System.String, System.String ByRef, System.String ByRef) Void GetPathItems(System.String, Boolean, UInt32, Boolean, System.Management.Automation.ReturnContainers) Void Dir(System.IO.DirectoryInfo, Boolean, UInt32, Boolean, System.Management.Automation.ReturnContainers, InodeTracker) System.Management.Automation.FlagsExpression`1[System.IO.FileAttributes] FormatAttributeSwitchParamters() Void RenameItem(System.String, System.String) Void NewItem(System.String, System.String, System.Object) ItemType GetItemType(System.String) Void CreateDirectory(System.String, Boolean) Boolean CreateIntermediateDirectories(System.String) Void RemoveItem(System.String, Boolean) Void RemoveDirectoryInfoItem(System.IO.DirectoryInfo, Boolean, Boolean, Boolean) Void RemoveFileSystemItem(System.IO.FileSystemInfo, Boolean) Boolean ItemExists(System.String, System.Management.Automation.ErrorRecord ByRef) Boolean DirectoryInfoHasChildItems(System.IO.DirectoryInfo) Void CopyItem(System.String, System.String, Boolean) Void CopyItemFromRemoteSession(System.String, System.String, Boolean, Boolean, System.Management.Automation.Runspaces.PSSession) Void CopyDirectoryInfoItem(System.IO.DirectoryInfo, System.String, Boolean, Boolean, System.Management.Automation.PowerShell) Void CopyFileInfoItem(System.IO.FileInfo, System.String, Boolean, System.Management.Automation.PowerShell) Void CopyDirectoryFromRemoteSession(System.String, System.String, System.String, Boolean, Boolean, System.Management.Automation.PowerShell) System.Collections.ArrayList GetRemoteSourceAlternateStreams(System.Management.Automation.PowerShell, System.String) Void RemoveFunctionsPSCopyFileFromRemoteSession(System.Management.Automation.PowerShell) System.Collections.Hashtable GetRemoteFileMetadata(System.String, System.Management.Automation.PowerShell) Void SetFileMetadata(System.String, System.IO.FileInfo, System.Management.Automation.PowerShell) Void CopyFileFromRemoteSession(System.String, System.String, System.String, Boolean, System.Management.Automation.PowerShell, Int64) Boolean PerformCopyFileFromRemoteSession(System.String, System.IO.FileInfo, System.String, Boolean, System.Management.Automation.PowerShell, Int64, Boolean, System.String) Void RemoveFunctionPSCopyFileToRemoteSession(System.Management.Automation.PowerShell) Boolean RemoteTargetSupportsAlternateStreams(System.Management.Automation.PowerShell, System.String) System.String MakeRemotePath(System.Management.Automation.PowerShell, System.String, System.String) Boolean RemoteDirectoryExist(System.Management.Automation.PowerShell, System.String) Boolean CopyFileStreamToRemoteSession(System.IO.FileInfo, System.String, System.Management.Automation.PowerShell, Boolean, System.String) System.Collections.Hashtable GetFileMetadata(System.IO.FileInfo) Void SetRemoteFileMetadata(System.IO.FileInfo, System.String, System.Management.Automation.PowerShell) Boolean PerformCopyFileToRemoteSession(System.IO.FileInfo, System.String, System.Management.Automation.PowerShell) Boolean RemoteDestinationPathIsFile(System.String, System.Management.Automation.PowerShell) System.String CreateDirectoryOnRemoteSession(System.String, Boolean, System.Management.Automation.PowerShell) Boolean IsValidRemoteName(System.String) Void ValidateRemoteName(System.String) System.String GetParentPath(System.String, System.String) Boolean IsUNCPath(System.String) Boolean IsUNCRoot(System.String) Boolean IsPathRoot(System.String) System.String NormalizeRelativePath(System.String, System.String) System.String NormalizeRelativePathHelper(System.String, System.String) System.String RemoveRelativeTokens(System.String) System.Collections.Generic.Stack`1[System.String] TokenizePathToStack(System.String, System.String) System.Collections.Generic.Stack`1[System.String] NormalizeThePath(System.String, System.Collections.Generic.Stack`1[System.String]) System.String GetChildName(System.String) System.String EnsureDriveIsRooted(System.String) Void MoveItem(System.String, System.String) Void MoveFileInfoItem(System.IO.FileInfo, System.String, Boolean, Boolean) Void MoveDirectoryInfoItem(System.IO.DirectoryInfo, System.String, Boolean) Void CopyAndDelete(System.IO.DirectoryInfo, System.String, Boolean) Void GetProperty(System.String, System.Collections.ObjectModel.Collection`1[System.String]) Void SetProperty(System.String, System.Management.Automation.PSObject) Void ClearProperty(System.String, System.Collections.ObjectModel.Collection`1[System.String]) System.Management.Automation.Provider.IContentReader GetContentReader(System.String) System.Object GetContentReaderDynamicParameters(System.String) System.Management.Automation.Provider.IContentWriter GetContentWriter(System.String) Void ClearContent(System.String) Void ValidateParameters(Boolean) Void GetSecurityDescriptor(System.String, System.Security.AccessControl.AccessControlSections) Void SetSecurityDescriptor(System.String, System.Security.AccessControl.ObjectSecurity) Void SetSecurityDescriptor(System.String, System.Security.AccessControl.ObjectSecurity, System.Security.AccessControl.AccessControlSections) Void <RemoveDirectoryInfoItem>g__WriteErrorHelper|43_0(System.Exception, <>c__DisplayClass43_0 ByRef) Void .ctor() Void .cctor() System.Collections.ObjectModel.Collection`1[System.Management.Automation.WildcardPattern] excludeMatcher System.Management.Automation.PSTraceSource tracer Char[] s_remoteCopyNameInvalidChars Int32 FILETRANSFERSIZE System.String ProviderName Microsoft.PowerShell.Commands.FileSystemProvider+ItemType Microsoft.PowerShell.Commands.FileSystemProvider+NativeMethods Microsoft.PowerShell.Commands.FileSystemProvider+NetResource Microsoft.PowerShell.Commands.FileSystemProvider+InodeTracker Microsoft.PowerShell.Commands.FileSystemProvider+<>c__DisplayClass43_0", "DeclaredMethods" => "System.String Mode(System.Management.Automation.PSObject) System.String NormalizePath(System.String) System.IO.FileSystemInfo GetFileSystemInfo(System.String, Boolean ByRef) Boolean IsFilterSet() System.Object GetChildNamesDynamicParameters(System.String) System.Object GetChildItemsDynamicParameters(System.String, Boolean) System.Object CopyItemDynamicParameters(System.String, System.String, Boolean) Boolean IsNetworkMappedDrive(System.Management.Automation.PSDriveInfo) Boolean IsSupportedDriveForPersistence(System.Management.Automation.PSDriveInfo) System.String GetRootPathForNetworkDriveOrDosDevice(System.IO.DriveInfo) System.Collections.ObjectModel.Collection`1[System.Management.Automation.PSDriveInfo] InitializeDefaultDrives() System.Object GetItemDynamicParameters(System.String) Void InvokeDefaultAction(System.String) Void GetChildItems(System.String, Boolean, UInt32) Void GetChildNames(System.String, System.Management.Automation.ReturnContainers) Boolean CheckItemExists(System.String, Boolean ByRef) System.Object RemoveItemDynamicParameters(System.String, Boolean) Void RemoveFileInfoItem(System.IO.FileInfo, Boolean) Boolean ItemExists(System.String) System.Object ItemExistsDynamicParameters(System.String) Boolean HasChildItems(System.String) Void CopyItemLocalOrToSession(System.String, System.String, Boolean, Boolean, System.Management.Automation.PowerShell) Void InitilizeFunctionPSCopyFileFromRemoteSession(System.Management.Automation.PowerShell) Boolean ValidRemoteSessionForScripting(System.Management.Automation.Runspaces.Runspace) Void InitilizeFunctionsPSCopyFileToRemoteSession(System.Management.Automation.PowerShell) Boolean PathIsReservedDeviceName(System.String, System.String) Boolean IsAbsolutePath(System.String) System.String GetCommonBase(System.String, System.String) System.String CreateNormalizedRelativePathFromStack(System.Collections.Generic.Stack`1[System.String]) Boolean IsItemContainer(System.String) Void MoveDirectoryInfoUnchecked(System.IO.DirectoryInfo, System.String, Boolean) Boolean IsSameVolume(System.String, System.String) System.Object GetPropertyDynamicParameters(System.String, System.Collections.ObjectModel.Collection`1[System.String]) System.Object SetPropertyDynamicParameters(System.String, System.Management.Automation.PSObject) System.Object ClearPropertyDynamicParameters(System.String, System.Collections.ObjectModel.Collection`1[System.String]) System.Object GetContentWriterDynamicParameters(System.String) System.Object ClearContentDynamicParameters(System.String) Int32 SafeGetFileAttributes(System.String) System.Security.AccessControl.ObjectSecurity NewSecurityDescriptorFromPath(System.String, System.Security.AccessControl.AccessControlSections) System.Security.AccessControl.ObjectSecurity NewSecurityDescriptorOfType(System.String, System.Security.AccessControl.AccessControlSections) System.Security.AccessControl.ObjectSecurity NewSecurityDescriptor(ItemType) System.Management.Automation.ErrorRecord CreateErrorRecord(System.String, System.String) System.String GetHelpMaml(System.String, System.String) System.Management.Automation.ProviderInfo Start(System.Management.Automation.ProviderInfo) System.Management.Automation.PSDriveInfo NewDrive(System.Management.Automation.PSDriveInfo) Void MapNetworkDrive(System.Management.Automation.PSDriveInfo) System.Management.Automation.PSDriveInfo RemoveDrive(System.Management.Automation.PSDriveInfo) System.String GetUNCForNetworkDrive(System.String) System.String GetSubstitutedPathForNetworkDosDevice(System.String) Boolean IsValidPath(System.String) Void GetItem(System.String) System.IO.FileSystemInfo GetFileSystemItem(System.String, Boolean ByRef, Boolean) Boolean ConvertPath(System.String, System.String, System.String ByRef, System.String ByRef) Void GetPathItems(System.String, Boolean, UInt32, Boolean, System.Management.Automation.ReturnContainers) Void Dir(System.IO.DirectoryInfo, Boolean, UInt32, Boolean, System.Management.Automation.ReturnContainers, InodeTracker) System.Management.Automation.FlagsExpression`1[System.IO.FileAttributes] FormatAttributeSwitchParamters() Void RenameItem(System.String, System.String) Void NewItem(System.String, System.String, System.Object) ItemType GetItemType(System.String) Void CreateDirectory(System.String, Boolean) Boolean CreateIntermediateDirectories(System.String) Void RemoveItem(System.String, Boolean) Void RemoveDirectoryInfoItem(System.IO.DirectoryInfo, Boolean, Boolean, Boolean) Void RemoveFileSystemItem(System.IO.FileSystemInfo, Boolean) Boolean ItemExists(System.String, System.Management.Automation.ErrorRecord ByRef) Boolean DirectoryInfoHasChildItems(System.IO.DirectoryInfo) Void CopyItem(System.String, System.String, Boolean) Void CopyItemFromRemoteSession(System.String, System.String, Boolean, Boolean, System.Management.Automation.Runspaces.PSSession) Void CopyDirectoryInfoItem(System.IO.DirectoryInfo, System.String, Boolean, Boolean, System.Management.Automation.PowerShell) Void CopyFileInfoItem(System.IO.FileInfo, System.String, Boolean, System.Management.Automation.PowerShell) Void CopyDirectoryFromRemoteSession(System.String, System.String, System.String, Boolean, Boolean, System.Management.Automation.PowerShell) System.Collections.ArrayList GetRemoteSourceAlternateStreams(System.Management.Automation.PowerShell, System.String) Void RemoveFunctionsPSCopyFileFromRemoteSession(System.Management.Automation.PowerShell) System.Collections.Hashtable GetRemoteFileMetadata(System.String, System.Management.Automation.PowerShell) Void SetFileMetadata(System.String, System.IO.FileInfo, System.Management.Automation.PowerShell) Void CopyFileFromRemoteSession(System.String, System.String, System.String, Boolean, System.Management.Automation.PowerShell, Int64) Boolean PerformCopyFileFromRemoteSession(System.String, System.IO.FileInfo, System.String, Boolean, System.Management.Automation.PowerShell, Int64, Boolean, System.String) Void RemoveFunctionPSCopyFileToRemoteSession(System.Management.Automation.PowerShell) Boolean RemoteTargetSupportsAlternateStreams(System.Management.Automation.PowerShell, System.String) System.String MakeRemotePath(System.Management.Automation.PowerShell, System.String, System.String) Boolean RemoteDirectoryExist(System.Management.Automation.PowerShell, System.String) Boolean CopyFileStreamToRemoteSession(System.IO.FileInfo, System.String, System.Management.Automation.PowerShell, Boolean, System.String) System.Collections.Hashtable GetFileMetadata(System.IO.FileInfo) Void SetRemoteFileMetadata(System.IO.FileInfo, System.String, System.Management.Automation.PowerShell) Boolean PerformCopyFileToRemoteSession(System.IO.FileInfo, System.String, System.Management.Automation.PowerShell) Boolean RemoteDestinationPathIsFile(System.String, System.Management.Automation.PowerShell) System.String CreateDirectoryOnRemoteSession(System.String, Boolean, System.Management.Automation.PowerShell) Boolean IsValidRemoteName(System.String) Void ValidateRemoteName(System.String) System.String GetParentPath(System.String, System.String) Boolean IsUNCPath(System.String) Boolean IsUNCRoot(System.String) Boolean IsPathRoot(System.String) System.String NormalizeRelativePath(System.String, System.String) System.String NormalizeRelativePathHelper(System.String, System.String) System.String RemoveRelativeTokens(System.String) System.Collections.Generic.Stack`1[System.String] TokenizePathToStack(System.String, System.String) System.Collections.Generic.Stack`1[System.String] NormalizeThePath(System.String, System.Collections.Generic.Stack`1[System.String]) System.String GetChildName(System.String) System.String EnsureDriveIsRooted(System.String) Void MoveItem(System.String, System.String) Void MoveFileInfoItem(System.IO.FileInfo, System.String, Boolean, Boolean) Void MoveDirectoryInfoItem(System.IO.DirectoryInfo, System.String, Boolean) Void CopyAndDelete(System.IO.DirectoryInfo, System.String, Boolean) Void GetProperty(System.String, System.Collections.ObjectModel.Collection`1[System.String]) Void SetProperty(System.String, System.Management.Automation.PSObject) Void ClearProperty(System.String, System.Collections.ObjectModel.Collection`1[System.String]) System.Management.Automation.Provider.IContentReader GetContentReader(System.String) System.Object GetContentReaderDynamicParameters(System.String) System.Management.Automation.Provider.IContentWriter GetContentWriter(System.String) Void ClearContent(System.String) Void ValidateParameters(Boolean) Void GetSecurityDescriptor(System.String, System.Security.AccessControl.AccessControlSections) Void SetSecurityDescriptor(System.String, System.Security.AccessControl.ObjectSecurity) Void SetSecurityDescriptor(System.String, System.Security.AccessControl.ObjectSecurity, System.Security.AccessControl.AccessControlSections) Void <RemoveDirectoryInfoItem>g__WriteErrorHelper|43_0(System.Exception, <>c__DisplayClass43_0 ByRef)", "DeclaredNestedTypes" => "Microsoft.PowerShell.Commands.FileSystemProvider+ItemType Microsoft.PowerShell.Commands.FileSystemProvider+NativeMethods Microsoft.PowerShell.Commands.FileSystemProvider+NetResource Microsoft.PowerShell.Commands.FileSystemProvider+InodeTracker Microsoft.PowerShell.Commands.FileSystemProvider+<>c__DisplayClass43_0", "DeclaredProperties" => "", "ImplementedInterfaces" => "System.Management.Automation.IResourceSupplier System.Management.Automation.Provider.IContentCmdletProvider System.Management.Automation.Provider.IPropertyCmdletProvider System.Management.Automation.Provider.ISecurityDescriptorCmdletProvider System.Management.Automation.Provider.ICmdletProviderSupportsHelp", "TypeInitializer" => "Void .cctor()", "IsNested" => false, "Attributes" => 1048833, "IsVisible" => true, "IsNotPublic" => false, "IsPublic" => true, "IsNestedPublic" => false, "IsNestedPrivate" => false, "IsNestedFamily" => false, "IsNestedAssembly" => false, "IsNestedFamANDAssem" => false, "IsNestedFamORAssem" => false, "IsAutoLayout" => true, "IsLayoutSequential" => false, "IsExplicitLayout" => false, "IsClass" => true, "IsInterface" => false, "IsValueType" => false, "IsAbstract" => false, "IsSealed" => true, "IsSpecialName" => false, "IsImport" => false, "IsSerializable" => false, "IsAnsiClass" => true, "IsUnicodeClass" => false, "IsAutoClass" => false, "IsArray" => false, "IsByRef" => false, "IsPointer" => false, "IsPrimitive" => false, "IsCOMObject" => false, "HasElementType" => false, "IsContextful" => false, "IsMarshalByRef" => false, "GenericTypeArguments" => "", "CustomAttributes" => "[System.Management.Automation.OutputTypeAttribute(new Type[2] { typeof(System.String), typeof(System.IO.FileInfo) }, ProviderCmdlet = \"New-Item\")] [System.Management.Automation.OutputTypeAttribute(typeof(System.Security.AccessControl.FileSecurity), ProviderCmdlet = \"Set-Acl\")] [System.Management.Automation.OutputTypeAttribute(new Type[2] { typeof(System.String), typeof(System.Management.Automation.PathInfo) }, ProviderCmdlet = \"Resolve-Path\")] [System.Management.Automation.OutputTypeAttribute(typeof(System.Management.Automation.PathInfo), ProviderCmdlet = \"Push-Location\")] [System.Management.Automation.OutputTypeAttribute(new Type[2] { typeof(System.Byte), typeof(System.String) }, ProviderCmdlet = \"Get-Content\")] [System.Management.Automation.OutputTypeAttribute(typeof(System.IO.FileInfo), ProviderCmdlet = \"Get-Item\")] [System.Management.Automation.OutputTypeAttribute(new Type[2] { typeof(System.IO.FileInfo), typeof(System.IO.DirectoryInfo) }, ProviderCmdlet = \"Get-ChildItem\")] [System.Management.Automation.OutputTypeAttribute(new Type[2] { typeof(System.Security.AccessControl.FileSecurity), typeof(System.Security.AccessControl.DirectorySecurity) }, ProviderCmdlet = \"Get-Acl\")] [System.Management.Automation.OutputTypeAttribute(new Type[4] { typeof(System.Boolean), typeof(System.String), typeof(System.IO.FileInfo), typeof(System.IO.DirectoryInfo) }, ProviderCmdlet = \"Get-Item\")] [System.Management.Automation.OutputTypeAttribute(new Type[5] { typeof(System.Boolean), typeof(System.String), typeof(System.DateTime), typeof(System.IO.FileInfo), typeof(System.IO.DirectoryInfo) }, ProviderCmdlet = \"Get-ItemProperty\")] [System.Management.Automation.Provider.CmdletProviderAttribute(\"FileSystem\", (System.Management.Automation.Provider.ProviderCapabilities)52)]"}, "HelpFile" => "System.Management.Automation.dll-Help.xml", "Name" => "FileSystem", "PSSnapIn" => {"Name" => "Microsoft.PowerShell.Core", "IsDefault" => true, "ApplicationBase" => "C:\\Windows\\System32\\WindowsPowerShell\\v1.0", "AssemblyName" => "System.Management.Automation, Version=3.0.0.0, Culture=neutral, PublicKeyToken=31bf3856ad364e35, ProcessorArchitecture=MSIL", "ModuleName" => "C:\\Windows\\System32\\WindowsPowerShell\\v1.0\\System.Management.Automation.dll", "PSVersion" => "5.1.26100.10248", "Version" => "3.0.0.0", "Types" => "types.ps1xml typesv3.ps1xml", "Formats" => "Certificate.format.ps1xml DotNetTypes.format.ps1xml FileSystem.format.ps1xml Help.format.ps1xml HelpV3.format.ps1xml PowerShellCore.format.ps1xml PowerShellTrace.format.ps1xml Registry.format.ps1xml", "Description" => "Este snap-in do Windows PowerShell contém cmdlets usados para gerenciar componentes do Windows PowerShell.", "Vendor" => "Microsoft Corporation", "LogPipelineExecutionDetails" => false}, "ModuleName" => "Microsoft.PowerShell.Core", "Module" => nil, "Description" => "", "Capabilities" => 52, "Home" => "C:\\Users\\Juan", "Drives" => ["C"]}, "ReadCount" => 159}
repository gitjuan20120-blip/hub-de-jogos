import 'package:flutter/material.dart';

import '../../../../core/theme/noir_theme.dart';
import '../../data/fishing_catalog.dart';
import '../widgets/fishing_card_widget.dart';

class FishingRulesScreen extends StatelessWidget {
  const FishingRulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Regras e Como Jogar • Fishing'),
          bottom: const TabBar(
            indicatorColor: Color(0xFF1995AD),
            labelColor: Color(0xFF38BDF8),
            unselectedLabelColor: NoirTheme.textSecondary,
            tabs: [
              Tab(
                icon: Icon(Icons.menu_book_rounded, size: 18),
                text: 'Como Jogar (PT-BR)',
              ),
              Tab(
                icon: Icon(Icons.photo_library_rounded, size: 18),
                text: 'Folhas Oficiais',
              ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildPortugueseGuide(context),
            _buildOfficialSheetsTab(context),
          ],
        ),
      ),
    );
  }

  Widget _buildPortugueseGuide(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _sectionCard(
          icon: Icons.emoji_events_rounded,
          accent: NoirTheme.badgeGold,
          title: '1. Objetivo do Jogo',
          bullets: const [
            'Fishing é um jogo de vazas (trick-taking) com construção de baralho para 3 a 5 jogadores em 8 rodadas.',
            'Cada carta capturada em uma vaza vai para o seu Pescador (Rede) e vale +1 ponto ao final da rodada.',
            'As cartas que você captura formam o seu próprio baralho (Barco) para as rodadas seguintes. Quem somar mais pontos ao fim da 8ª rodada vence!',
          ],
        ),
        const SizedBox(height: 12),
        _sectionCard(
          icon: Icons.layers_rounded,
          accent: const Color(0xFF1995AD),
          title: '2. Baralho Inicial e Cartas por Rodada',
          bullets: const [
            '3 jogadores: removem-se todos os 1 e 2, mais 3 Azul e 3 Vermelho (30 cartas). Mãos por rodada: 10, 10, 11, 11, 12, 12, 13, 13.',
            '4 jogadores: removem-se todos os 1 (36 cartas). Mãos por rodada: 9, 9, 10, 10, 11, 11, 12, 12.',
            '5 jogadores: todas as 40 cartas de 1 a 10 nas 4 cores. Mãos por rodada: 8, 8, 9, 9, 10, 10, 11, 11.',
            'Baralho do Oceano (60 cartas): organizado em pilhas de 1★ (topo) até 5★ (base), trazendo valores 11–18, Trunfos Verdes (1–16), cartas 0 e Boias especiais.',
          ],
        ),
        const SizedBox(height: 12),
        _sectionCard(
          icon: Icons.style_rounded,
          accent: const Color(0xFF4ADE80),
          title: '3. Como Jogar uma Vaza',
          bullets: const [
            'O 1º jogador abre jogando qualquer carta (definindo o naipe puxado). Se abrir com uma Boia, a próxima carta colorida/trunfo define o naipe.',
            'No sentido horário, os demais devem seguir o naipe puxado, se tiverem. Quem não tiver pode descartar qualquer cor ou jogar um Trunfo Verde (Peixe).',
            'Exceção das Boias: cartas de Boia podem ser jogadas a qualquer momento, mesmo tendo cartas do naipe puxado!',
            'Quem vence a vaza: se houver Trunfos Verdes (Peixe), vence o maior Trunfo; caso contrário, vence a maior carta da cor puxada. O vencedor recolhe as cartas no seu Pescador e abre a próxima vaza.',
          ],
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.auto_awesome_rounded,
                        color: Color(0xFF38BDF8), size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '4. Cartas Especiais do Oceano (Toque para Zoom)',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF38BDF8),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _specialCardRow(
                  context,
                  asset: 'assets/games/fishing/caranguejo_00.png',
                  title: 'Cartas de Valor "0" (1★ / Peixe 0: 3★)',
                  desc:
                      'Seguem o naipe normalmente e nunca vencem a vaza, mas antes de o vencedor recolher, você escolhe 1 outra carta da vaza para o seu Pescador! Se houver vários "0", escolhem na ordem em que foram jogados.',
                ),
                _specialCardRow(
                  context,
                  asset: 'assets/games/fishing/boia_2_estrelas_seta_carta.png',
                  title: 'Boia 2★ — Passar 1 carta à esquerda',
                  desc:
                      'Ao fim da vaza, todos os jogadores escolhem simultaneamente 1 carta da mão e passam para o jogador à sua esquerda.',
                ),
                _specialCardRow(
                  context,
                  asset: 'assets/games/fishing/boia_3_estrelas_menos_3.png',
                  title: 'Boia 3★ — -3 Pontos (2 cópias no Oceano)',
                  desc:
                      'Quem capturar esta Boia para o seu Pescador perde 3 pontos imediatamente! No final da rodada, ela ainda conta +1 carta normalmente (saldo líquido -2).',
                ),
                _specialCardRow(
                  context,
                  asset: 'assets/games/fishing/boia_3_estrelas_carta_1.png',
                  title: 'Boia 3★ — Jogar 1º na próxima vaza',
                  desc:
                      'Quem jogou esta Boia inicia a próxima vaza no lugar do vencedor (efeito perdido se jogada na última vaza da rodada).',
                ),
                _specialCardRow(
                  context,
                  asset:
                      'assets/games/fishing/boia_3_estrelas_interrogacao_naipes.png',
                  title: 'Boia 3★ — Definir a cor da próxima vaza',
                  desc:
                      'Escolhe qual cor (inclusive Trunfo Verde) todos — até o 1º a jogar — terão de seguir na próxima vaza. Se ninguém seguir nem trunfar, quem escolheu a cor vence a vaza!',
                ),
                _specialCardRow(
                  context,
                  asset: 'assets/games/fishing/boia_4_estrelas_carta_0.png',
                  title: 'Boia 4★ — Menor carta vence a próxima',
                  desc:
                      'Na próxima vaza, vence o menor valor do naipe (ou o menor Trunfo Verde, se houver). Cartas "0" continuam sem vencer.',
                ),
                _specialCardRow(
                  context,
                  asset: 'assets/games/fishing/boia_5_estrelas_troca_peixe.png',
                  title: 'Boia 5★ — Capturar todas as outras cartas',
                  desc:
                      'Coloca todas as outras cartas da vaza no seu Pescador! Um "0" jogado depois dela captura a própria Boia 5★; o vencedor da maior carta ainda começa a próxima vaza.',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _sectionCard(
          icon: Icons.directions_boat_rounded,
          accent: NoirTheme.badgeGold,
          title: '5. Fim de Rodada, Barco e Pesca Predatória',
          bullets: const [
            'Pontuação: cada carta no seu Pescador (Rede) vale +1 ponto no placar total.',
            'Barco (Estoque): suas cartas recém-capturadas são embaralhadas e colocadas ABAIXO das cartas antigas que sobraram no seu Barco.',
            'Nova mão: compre o número de cartas da nova rodada do topo do seu Barco. Se faltar, complete comprando do Baralho do Oceano (quem precisa de mais cartas compra primeiro).',
            'Quem abre a nova rodada: o jogador com menos pontos totais (em caso de empate, quem jogou mais cedo na última vaza).',
            'Pesca Predatória (Overfishing): se o Baralho do Oceano não tiver cartas suficientes para todos completarem a mão na nova rodada, o jogo termina imediatamente e vence quem tiver mais pontos!',
          ],
        ),
      ],
    );
  }

  Widget _buildOfficialSheetsTab(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(14),
      itemCount: FishingCatalog.officialRuleSheets.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (ctx, i) {
        final sheet = FishingCatalog.officialRuleSheets[i];
        return Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => FishingZoomModal.showImage(
              ctx,
              title: sheet.title,
              assetPath: sheet.assetPath,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          sheet.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                      const Icon(Icons.zoom_in,
                          size: 18, color: NoirTheme.badgeGold),
                    ],
                  ),
                ),
                Image.asset(sheet.assetPath, fit: BoxFit.contain),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _sectionCard({
    required IconData icon,
    required Color accent,
    required String title,
    required List<String> bullets,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: accent, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: accent,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...bullets.map((b) => Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('• ',
                          style: TextStyle(
                              color: accent, fontWeight: FontWeight.w900)),
                      Expanded(
                        child: Text(
                          b,
                          style: const TextStyle(
                            fontSize: 13,
                            color: NoirTheme.textPrimary,
                            height: 1.38,
                          ),
                        ),
                      ),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }

  Widget _specialCardRow(
    BuildContext context, {
    required String asset,
    required String title,
    required String desc,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => FishingZoomModal.showImage(
          context,
          title: title,
          assetPath: asset,
          subtitle: desc,
        ),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: NoirTheme.surfaceElevated,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: NoirTheme.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Image.asset(
                  asset,
                  width: 50,
                  height: 76,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: NoirTheme.badgeGold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      desc,
                      style: const TextStyle(
                        fontSize: 12.2,
                        color: NoirTheme.textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
