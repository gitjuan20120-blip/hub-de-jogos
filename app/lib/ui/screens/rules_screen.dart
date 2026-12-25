import 'package:flutter/material.dart';

import '../../data/card_catalog.dart';
import '../theme/noir_theme.dart';
import '../widgets/card_zoom_modal.dart';

class RulesScreen extends StatelessWidget {
  const RulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Regras do Jogo')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _section(
            '1. Jogadores e Distribuição (4 a 12)',
            '• Mínimo de 4 e máximo de 12 jogadores.\n'
                '• 4 jogadores: 1 Cientista Forense, 1 Assassino e 2 Investigadores.\n'
                '• 5 a 12 jogadores: 1 Cientista Forense, 1 Assassino, 1 Cúmplice, 1 Testemunha e de 1 a 8 Investigadores.',
          ),
          _section(
            '2. Preparação do Cenário',
            '• O Cientista Forense revela sua carta e se identifica.\n'
                '• Todos os outros jogadores recebem 4 Cartas de Arma do Crime e 4 Cartas de Pista do Crime visíveis para toda a mesa, além de 1 Distintivo.\n'
                '• Todos fecham os olhos. Apenas o Assassino e o Cúmplice (se em jogo) abrem os olhos: o Assassino escolhe 1 Arma e 1 Pista dentre suas cartas (o Cúmplice pode sugerir).\n'
                '• Em seguida, apenas a Testemunha (em jogos de 5+ jogadores) abre os olhos e vê quem são o Assassino e o Cúmplice, sem saber qual é qual.',
          ),
          _section(
            '3. Jogabilidade do Cientista Forense',
            '• Na 1ª rodada, o Cientista coloca 4 peças na mesa marcadas com a Bala: Causa da Morte, 1 Local do Crime (escolhido entre os 4 disponíveis) e 2 Pistas Marrons.\n'
                '• Uma carta de Evento NUNCA é retirada na 1ª rodada.\n'
                '• Ao final da 1ª e da 2ª rodadas, o Cientista puxa 1 nova carta aleatória do baralho (chegando a 6 cartas na mesa ao final da 3ª rodada, salvo se um Evento alterar a mesa).',
          ),
          _section(
            '4. Investigadores, Testemunha, Assassino e Cúmplice',
            '• A cada rodada, os jogadores falam em ordem começando pelo 1º à esquerda do Cientista Forense.\n'
                '• Qualquer jogador não-cientista pode usar seu Distintivo A QUALQUER MOMENTO para dar 1 único palpite (Suspeito + Arma + Pista). Se errar, perde o distintivo.\n'
                '• Se o último jogador da 3ª rodada passar a vez sem ninguém acertar, o Assassino (e Cúmplice) vencem!\n'
                '• Se o crime for descoberto e houver Testemunha em jogo, o Assassino (com apoio do Cúmplice) tem 1 última chance de apontar quem é a Testemunha: se acertar, vence o jogo!',
          ),
          const SizedBox(height: 8),
          const Text(
            '5. Cartas de Evento (toque para dar zoom)',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: NoirTheme.badgeGold,
            ),
          ),
          const SizedBox(height: 10),
          ...CardCatalog.eventTiles.map((ev) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.asset(
                      ev.frontAssetPath,
                      width: 38,
                      height: 56,
                      fit: BoxFit.cover,
                    ),
                  ),
                  title: Text(
                    ev.title,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      ev.eventDescription ?? '',
                      style: const TextStyle(
                        fontSize: 12,
                        color: NoirTheme.textSecondary,
                      ),
                    ),
                  ),
                  trailing: const Icon(Icons.zoom_in, color: NoirTheme.badgeGold),
                  onTap: () => CardZoomModal.showScientistTile(
                    context,
                    tile: ev,
                  ),
                ),
              )),
        ],
      ),
    );
  }

  Widget _section(String title, String body) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: NoirTheme.badgeGold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              body,
              style: const TextStyle(
                fontSize: 13,
                height: 1.45,
                color: NoirTheme.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
