import 'package:flutter/material.dart';

import '../../../../core/theme/noir_theme.dart';
import '../../data/the_mind_catalog.dart';
import '../widgets/the_mind_card_widget.dart';

class TheMindRulesScreen extends StatelessWidget {
  const TheMindRulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Regras do The Mind (PT-BR)')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
        children: [
          _sectionCard(
            title: '1. VISÃO GERAL E OBJETIVO',
            body:
                '• Cooperativo para 2 a 12 jogadores, em TEMPO REAL (não existem turnos!).\n'
                '• COMUNICAÇÃO ZERO: é estritamente proibido falar números, fazer sinais ou dar dicas sobre as cartas da sua mão.\n'
                '• Objetivo: vencer todos os níveis em equipe jogando todas as cartas no centro da mesa em ORDEM ESTRITAMENTE CRESCENTE (do menor para o maior número de 1 a 100).',
          ),
          const SizedBox(height: 12),
          _sectionCard(
            title: '2. PREPARAÇÃO POR JOGADORES',
            body:
                '• 2 jogadores: 2 Vidas | 1 Estrela Ninja | 12 Níveis para vencer.\n'
                '• 3 jogadores: 3 Vidas | 1 Estrela Ninja | 10 Níveis para vencer.\n'
                '• 4 a 12 jogadores: 4 Vidas | 1 Estrela Ninja | 8 Níveis para vencer.\n\n'
                'Limite máximo da reserva comum: até 5 Vidas e até 3 Estrelas Ninjas.',
          ),
          const SizedBox(height: 12),
          _sectionCard(
            title: '3. COMO JOGAR CADA NÍVEL',
            body:
                '1. Distribuição: no Nível N, cada jogador recebe exatamente N cartas sorteadas de 1 a 100 (já ordenadas na sua mão).\n'
                '2. Concentração: todos clicam em "Pronto / Concentrar" para sincronizar as mentes e liberar a mesa.\n'
                '3. Tempo Real: quando sentir que chegou a hora, jogue a MENOR carta da sua mão no centro (você nunca pode pular uma carta menor para jogar uma maior).\n'
                '4. Erro (-1 Vida): se alguém jogar X enquanto qualquer colega ainda segurava carta(s) menor(es) que X, o jogo pausa imediatamente, a equipe perde 1 Vida, todas as cartas menores que X são reveladas e descartadas, e vocês se reconcentram para continuar. Se as vidas chegarem a 0, a equipe perde!',
          ),
          const SizedBox(height: 12),
          _sectionCard(
            title: '4. ESTRELA NINJA (SHURIKEN) & RECOMPENSAS',
            body:
                '• Estrela Ninja: a qualquer momento durante o nível, qualquer jogador pode pedir Estrela Ninja. O jogo pausa para votação — TODOS precisam concordar (unanimidade). Se todos aceitarem, gasta-se 1 Estrela e CADA jogador descarta visivelmente a menor carta da sua mão!\n\n'
                '• Recompensas ao concluir um nível:\n'
                '  – Níveis 2, 5 e 8: +1 Estrela Ninja (máx. 3)\n'
                '  – Níveis 3, 6 e 9: +1 Vida (máx. 5)\n'
                '  – Demais níveis (1, 4, 7, 10, 11, 12): sem recompensa.',
          ),
          const SizedBox(height: 16),
          const Text(
            'CARTAS ESPECIAIS E CARTAS DE NÍVEL (TOQUE PARA ZOOM)',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: mindGlow,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _galleryCard(context, TheMindCatalog.lifeCardPath, 'Vida (Coelho)'),
              _galleryCard(
                  context, TheMindCatalog.shurikenCardPath, 'Estrela Ninja'),
              _galleryCard(
                  context, TheMindCatalog.cardBackPath, 'Verso do Baralho'),
              for (int lvl = 1; lvl <= 12; lvl++)
                _galleryCard(
                  context,
                  TheMindCatalog.levelCardPath(lvl),
                  'Nível $lvl${TheMindCatalog.rewardDescriptionForLevel(lvl) != null ? " ★" : ""}',
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sectionCard({required String title, required String body}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: NoirTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: mindAccent.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: mindAccent,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: const TextStyle(
              fontSize: 12.6,
              height: 1.45,
              color: NoirTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _galleryCard(BuildContext context, String assetPath, String label) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => TheMindZoomDialog.show(
        context,
        assetPath: assetPath,
        title: label,
      ),
      child: SizedBox(
        width: 82,
        child: Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: AspectRatio(
                aspectRatio: 0.65,
                child: Image.asset(
                  assetPath,
                  fit: BoxFit.cover,
                  cacheWidth: 200,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: NoirTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
