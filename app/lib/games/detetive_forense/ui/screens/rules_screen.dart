import 'package:flutter/material.dart';

import '../../data/card_catalog.dart';
import '../../../../core/theme/noir_theme.dart';
import '../widgets/card_zoom_modal.dart';

class RulesScreen extends StatelessWidget {
  const RulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Como Jogar')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _section(
            'Jogadores e Papéis (4 a 12)',
            '• Mínimo de 4 e máximo de 12 jogadores.\n'
                '• 4 jogadores: 1 Cientista Forense, 1 Assassino e 2 Investigadores.\n'
                '• 5 jogadores: 1 Cientista Forense, 1 Assassino e 3 Investigadores.\n'
                '• 6 a 12 jogadores: 1 Cientista Forense, 1 Assassino, 1 Cúmplice, 1 Testemunha e de 2 a 8 Investigadores.',
          ),
          _section(
            'Preparação do Cenário',
            '• O Cientista Forense revela sua carta e se identifica.\n'
                '• Todos os outros jogadores recebem 4 Cartas de Arma do Crime e 4 Cartas de Pista do Crime visíveis para toda a mesa, além de 1 Distintivo.\n'
                '• Todos fecham os olhos. Apenas o Assassino e o Cúmplice (em jogos de 6 ou mais jogadores) abrem os olhos: o Assassino escolhe 1 Arma e 1 Pista dentre suas cartas.\n'
                '• Em jogos de 6 ou mais jogadores, apenas a Testemunha abre os olhos e vê quem são o Assassino e o Cúmplice, sem saber qual é qual.',
          ),
          _section(
            'Papel do Cientista Forense',
            '• Na 1ª rodada, o Cientista Forense escolhe livremente 1 das 4 cartas de Local do Crime e marca com o indicador de bala as 4 cartas iniciais: Causa da Morte, Local do Crime escolhido e 2 Pistas Marrons.\n'
                '• Nenhuma carta de Evento é retirada na 1ª rodada.\n'
                '• Ao final da 1ª e da 2ª rodadas, o Cientista puxa 1 nova carta aleatória do baralho (chegando a 6 cartas na mesa ao final da 3ª rodada, salvo se um Evento alterar a mesa).',
          ),
          _section(
            'Investigadores, Testemunha, Assassino e Cúmplice',
            '• A cada rodada, os jogadores falam em ordem começando pelo 1º à esquerda do Cientista Forense.\n'
                '• Qualquer jogador não-cientista pode usar seu Distintivo a qualquer momento para dar 1 único palpite (Suspeito + Arma + Pista). Se errar, perde o distintivo.\n'
                '• Se o último jogador da 3ª rodada passar a vez sem ninguém acertar, o Assassino (e o Cúmplice, se houver) vencem.\n'
                '• Se o crime for descoberto em partidas com Testemunha (6+ jogadores), o Assassino tem 1 última chance de apontar quem é a Testemunha: se acertar, vira o jogo e vence!',
          ),
          const SizedBox(height: 8),
          const Text(
            'Cartas de Evento (toque para dar zoom)',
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
                  trailing:
                      const Icon(Icons.zoom_in, color: NoirTheme.badgeGold),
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
