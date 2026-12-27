import 'package:flutter/material.dart';

import '../../../../core/theme/noir_theme.dart';
import '../../data/uu_catalog.dart';
import '../../models/uu_models.dart';
import '../widgets/uu_card_widget.dart';

class UuRulesScreen extends StatefulWidget {
  const UuRulesScreen({super.key});

  @override
  State<UuRulesScreen> createState() => _UuRulesScreenState();
}

class _UuRulesScreenState extends State<UuRulesScreen> {
  UuCardType? _filterType;

  @override
  Widget build(BuildContext context) {
    final showcase = UuCatalog.uniqueCardShowcase();
    final filtered = _filterType == null
        ? showcase
        : showcase.where((c) => c.type == _filterType).toList();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Regras • Unstable Unicorns (PT-BR)'),
          bottom: const TabBar(
            indicatorColor: uuAccent,
            labelColor: uuAccent,
            unselectedLabelColor: NoirTheme.textSecondary,
            tabs: [
              Tab(icon: Icon(Icons.menu_book_rounded), text: 'Regras & Turno'),
              Tab(icon: Icon(Icons.style_rounded), text: 'Cartas'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Aba 1: Regras completas em Português
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 340),
                      child: Image.asset(
                        UuCatalog.turnReferencePath,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const _RuleSection(
                  title: '1. Objetivo & Vitória',
                  color: uuAccent,
                  body:
                      'Seja o primeiro jogador a reunir o número necessário de Unicórnios no seu Estábulo:\n'
                      '• 2 a 5 jogadores: 7 Unicórnios.\n'
                      '• 6 a 8 jogadores: 6 Unicórnios.\n'
                      '• Baralho esgotado: se o Baralho Principal acabar, vence quem tiver mais Unicórnios no Estábulo (desempate pela soma das letras nos nomes dos unicórnios).',
                ),
                const _RuleSection(
                  title: '2. Preparação (Setup)',
                  color: uuCyan,
                  body:
                      '• Os Unicórnios Bebês ficam separados no Berçário (Nursery).\n'
                      '• Cada jogador começa com 1 Unicórnio Bebê no seu Estábulo e 5 cartas na mão.\n'
                      '• Regra do Unicórnio Bebê: se um Unicórnio Bebê for sacrificado, destruído ou devolvido à mão, ele SEMPRE volta para o Berçário (nunca para o Descarte ou mão).',
                ),
                const _RuleSection(
                  title: '3. As 4 Fases Obrigatórias do Turno',
                  color: uuGold,
                  body:
                      '1) Início do Turno: ative efeitos de cartas no seu Estábulo que disparam no início do turno. Se houver mais de um, você escolhe a ordem!\n'
                      '2) Fase de Compra: clique no Baralho Principal para comprar 1 carta.\n'
                      '3) Fase de Ação: jogue 1 carta da mão (Unicórnio, Mágica, Upgrade ou Downgrade) OU clique no Baralho Principal para comprar 1 carta adicional.\n'
                      '4) Fim do Turno: se tiver mais de 7 cartas na mão, descarte o excesso até ficar com 7.',
                ),
                const _RuleSection(
                  title: '4. Pilha de Relinchar (Neigh & Super Neigh)',
                  color: Color(0xFFEF5350),
                  body:
                      'Sempre que alguém tenta jogar uma carta (exceto se protegido por YAY), abre-se uma janela para cartas Instantâneas:\n'
                      '• Qualquer outro jogador pode jogar Neigh para tentar cancelar a carta.\n'
                      '• Outro jogador pode jogar outro Neigh sobre o Neigh para cancelar o cancelamento (pilha LIFO).\n'
                      '• Número ÍMPAR de Neighs = carta original cancelada (vai ao Descarte).\n'
                      '• Número PAR de Neighs = carta original executada normalmente.\n'
                      '• Super Neigh cancela imediatamente e NÃO pode ser negado por outro Neigh!',
                ),
                const _RuleSection(
                  title: '5. Palavras-Chave & Tipos de Cartas',
                  color: Color(0xFF66BB6A),
                  body:
                      '• SACRIFICAR: enviar uma carta do SEU Estábulo para o Descarte.\n'
                      '• DESTRUIR: enviar uma carta do Estábulo de OUTRO jogador para o Descarte.\n'
                      '• DESCARTAR: enviar uma carta da sua MÃO para o Descarte.\n'
                      '• TRAGA DIRETAMENTE: coloca direto no Estábulo sem gastar sua ação do turno.\n'
                      '• Upgrades (Melhorias): benefícios contínuos no seu Estábulo.\n'
                      '• Downgrades (Desvantagens): penalidades jogadas no Estábulo de um oponente.',
                ),
              ],
            ),

            // Aba 2: Catálogo visual de todas as cartas com zoom
            Column(
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: const Text('Todas'),
                        selected: _filterType == null,
                        selectedColor: uuAccent,
                        onSelected: (_) => setState(() => _filterType = null),
                      ),
                      const SizedBox(width: 6),
                      ...UuCardType.values.map((t) => Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text(t.label),
                              selected: _filterType == t,
                              selectedColor: uuTypeColor(t),
                              onSelected: (_) =>
                                  setState(() => _filterType = t),
                            ),
                          )),
                    ],
                  ),
                ),
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.all(12),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 150,
                      childAspectRatio: 0.68,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                    ),
                    itemCount: filtered.length,
                    itemBuilder: (ctx, i) {
                      final c = filtered[i];
                      return UuCardWidget(
                        card: c,
                        onTap: () => showUuSwipeableCardZoom(
                          ctx,
                          cards: filtered,
                          initialIndex: i,
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RuleSection extends StatelessWidget {
  final String title;
  final Color color;
  final String body;

  const _RuleSection({
    required this.title,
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
        border: Border.all(color: color.withValues(alpha: 0.55)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: const TextStyle(
              fontSize: 13,
              color: NoirTheme.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
