import 'package:flutter/material.dart';

import '../../../../core/theme/noir_theme.dart';
import '../../data/coup_catalog.dart';
import '../../models/coup_models.dart';
import '../widgets/coup_card_widget.dart';

class CoupRulesScreen extends StatelessWidget {
  const CoupRulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Regras da Corte • Coup')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: NoirTheme.badgeGold, width: 1.4),
            ),
            child: const Padding(
              padding: EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Regra Especial de Golpe de Estado',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: NoirTheme.badgeGold,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Ao dar um Golpe de Estado (7 moedas — obrigatório com 10+ moedas), você escolhe o jogador alvo e declara qual carta acredita que ele possui:\n'
                    '• Se acertar uma das cartas vivas dele, ele perde aquela carta imediatamente!\n'
                    '• Se errar, ele não perde nenhuma carta e você perde apenas as 7 moedas pagas.\n'
                    '• Não pode ser bloqueado nem contestado.',
                    style: TextStyle(fontSize: 13, height: 1.45),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ordem dos Turnos',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: NoirTheme.weaponCyan,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    '• A partida acontece sempre no sentido horário.\n'
                    '• Quem venceu a partida anterior começa jogando; na primeira partida (sem vencedor anterior), o jogador inicial é sorteado aleatoriamente.',
                    style: TextStyle(fontSize: 13, height: 1.45),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Personagens da Corte (toque para dar zoom)',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: NoirTheme.badgeGold,
            ),
          ),
          const SizedBox(height: 8),
          ...CoupCatalog.allCharacters.map((ch) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.asset(
                      ch.assetPath,
                      width: 40,
                      height: 62,
                      fit: BoxFit.cover,
                    ),
                  ),
                  title: Text(
                    ch.displayName,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    ch.abilitySummary,
                    style: const TextStyle(
                      fontSize: 12,
                      color: NoirTheme.textSecondary,
                    ),
                  ),
                  trailing:
                      const Icon(Icons.zoom_in, color: NoirTheme.badgeGold),
                  onTap: () => CoupZoomModal.show(
                    context,
                    title: ch.displayName,
                    subtitle: ch.abilitySummary,
                    assetPath: ch.assetPath,
                  ),
                ),
              )),
          const SizedBox(height: 14),
          const Text(
            'Cartas Oficiais de Referência (toque para dar zoom)',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: NoirTheme.badgeGold,
            ),
          ),
          const SizedBox(height: 8),
          ...CoupCatalog.ruleSheets.map((sheet) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.asset(
                      sheet.assetPath,
                      width: 40,
                      height: 62,
                      fit: BoxFit.cover,
                    ),
                  ),
                  title: Text(
                    sheet.title,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    sheet.subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: NoirTheme.textSecondary,
                    ),
                  ),
                  trailing:
                      const Icon(Icons.zoom_in, color: NoirTheme.badgeGold),
                  onTap: () => CoupZoomModal.show(
                    context,
                    title: sheet.title,
                    subtitle: sheet.subtitle,
                    assetPath: sheet.assetPath,
                  ),
                ),
              )),
        ],
      ),
    );
  }
}
