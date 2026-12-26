import 'package:flutter/material.dart';

import '../../../../core/theme/noir_theme.dart';

class UnoRulesScreen extends StatelessWidget {
  const UnoRulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Regras do UNO')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _card(
            'Objetivo e Preparação',
            '• Baralho clássico de 108 cartas (2 a 10 jogadores).\n'
                '• Cada jogador recebe 7 cartas no início.\n'
                '• Vence quem zerar a mão primeiro! O vencedor começa a próxima partida.',
          ),
          _card(
            'Como Jogar no Seu Turno',
            '• Combine a carta do topo da pilha pela mesma COR, mesmo NÚMERO/SÍMBOLO, ou jogue um Coringa / Coringa +4.\n'
                '• Se não puder (ou não quiser) jogar, toque no monte para comprar 1 carta: se ela servir, você pode jogá-la na hora ou passar a vez.',
          ),
          _card(
            'Cartas Especiais',
            '• Bloqueio: pula a vez do próximo jogador.\n'
                '• Reverter: inverte o sentido da partida (em 2 jogadores, funciona como Bloqueio e você joga novamente).\n'
                '• +2: o próximo jogador compra 2 cartas e perde a vez.\n'
                '• Coringa: você escolhe a nova cor ativa.\n'
                '• Coringa +4: você escolhe a nova cor ativa e o próximo jogador compra 4 cartas e perde a vez.',
          ),
          _card(
            'Gritar UNO!',
            '• Quando estiver com 2 cartas (antes de jogar) ou ficar com 1 carta, clique em "GRITAR UNO!".\n'
                '• Se esquecer, qualquer outro jogador pode clicar em "PEGAR SEM UNO (+2)" antes da próxima jogada!',
          ),
        ],
      ),
    );
  }

  Widget _card(String title, String body) {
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
                fontWeight: FontWeight.w900,
                color: NoirTheme.badgeGold,
              ),
            ),
            const SizedBox(height: 6),
            Text(body, style: const TextStyle(fontSize: 13, height: 1.45)),
          ],
        ),
      ),
    );
  }
}
