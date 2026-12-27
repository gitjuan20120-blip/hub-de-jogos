import 'package:flutter/material.dart';

import '../../../../core/theme/noir_theme.dart';
import '../../data/cn_catalog.dart';
import '../../models/cn_models.dart';
import '../widgets/cn_card_widget.dart';

class CnRulesScreen extends StatefulWidget {
  const CnRulesScreen({super.key});

  @override
  State<CnRulesScreen> createState() => _CnRulesScreenState();
}

class _CnRulesScreenState extends State<CnRulesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  final TextEditingController _searchCtrl = TextEditingController();
  CnFaction? _selectedFaction;
  String _kindFilter = 'todos';

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Regras • Command of Nature (PT-BR)'),
        bottom: TabBar(
          controller: _tabCtrl,
          indicatorColor: cnPrimary,
          labelColor: cnPrimary,
          unselectedLabelColor: NoirTheme.textSecondary,
          tabs: const [
            Tab(icon: Icon(Icons.menu_book_rounded, size: 18), text: 'Regras'),
            Tab(icon: Icon(Icons.shield_rounded, size: 18), text: 'Sábios'),
            Tab(icon: Icon(Icons.style_rounded, size: 18), text: '140 Cartas'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _buildRulesTab(),
          _buildSageBoardsTab(),
          _buildCardsEncyclopediaTab(),
        ],
      ),
    );
  }

  Widget _buildRulesTab() {
    const sections = [
      (
        title: '1. Objetivo do Jogo',
        body:
            'Você assume o papel de um Sábio liderando guerreiros das facções Gota (Droplet), Folha (Leaf), Seixo (Pebble) ou Galho (Twig).\n'
            '• Em 2 jogadores (1x1): derrote o Sábio inimigo para conquistar o título de Mestre dos Elementos!\n'
            '• Em 4 jogadores (2x2 em Duplas): a equipe que derrotar AMBOS os Sábios adversários vence!',
      ),
      (
        title: '2. Preparação Oficial & Formação Triangular',
        body:
            '• Cada jogador escolhe 1 Sábio com seu Pacote de 17 cartas: 1 Sábio (FOR 3 / HP 12), 3 Campeões (Níveis 4, 6 e 8 no Tabuleiro), 4 Básicos, 3 Guerreiros e 6 Comandos.\n'
            '• Formação inicial (6 espaços em triângulo 1–2–3):\n'
            '  – Fileira I (frente): 1 Elemental Básico.\n'
            '  – Fileira II (meio): 2 Elementais Básicos.\n'
            '  – Fileira III (retaguarda): Guerreiro • Sábio (centro) • Guerreiro.\n'
            '• Baralho pessoal inicial: 8 cartas (4º Básico + 3º Guerreiro + 6 Comandos) embaralhadas; compre 5 cartas.\n'
            '• Ouro inicial: Time 1 começa com 0 ouro; Time 2 começa com 3 ouro (2P) ou 4 ouro (4P). Limite de ouro: 12 (2P) ou 20 (4P).\n'
            '• Mercados: 3 Elementais abertos + baralho de Elementais; 3 Comandos abertos + baralho de Comandos.',
      ),
      (
        title: '3. Fase I • Amanhecer (Daybreak)',
        body:
            '• Elementais com ícone de Sol (Amanhecer) que já iniciaram o turno em sua Fileira ativa podem ser ativados na ordem que você escolher (0 AP).\n'
            '• O efeito de Amanhecer do seu Sábio (Fileiras I, II ou III) gera +3 de ouro para o seu time!\n'
            '• Quando terminar (ou se não quiser ativar mais efeitos), avance para a Fase II.',
      ),
      (
        title: '4. Fase II • Ações (4 AP em 2P • 6 AP em 4P)',
        body:
            'Gaste seus Pontos de Ação (AP) livremente entre:\n'
            '• INVOCAR (1 AP): jogue 1 Elemental da mão para a fileira MAIS À FRENTE que tiver espaço vazio.\n'
            '• JOGAR COMANDO (1 AP): Ataque (Corpo a Corpo ou Distância), Utilidade ou Ritual.\n'
            '  – Ataque Corpo a Corpo: Fileira I → Fileira I inimiga.\n'
            '  – Ataque à Distância: alcance 2 (I→II ou II→I) ou alcance 3 (I→III, II→II, III→I).\n'
            '  – Cada Elemental só pode ATACAR 1 vez por turno (mas Rituais não consomem o ataque!).\n'
            '  – Ritual: exige 3 ou 4 Elementais CONECTADOS da mesma facção na sua formação.\n'
            '• TROCAR (1 AP): troque a posição de 2 Elementais CONECTADOS na sua formação.\n'
            '• COMPRAR (1 AP): clique no seu baralho para comprar 1 carta.\n'
            '• AÇÃO DE FACÇÃO (1 AP, máx. 1 por turno): use habilidades desbloqueadas nos Níveis 4, 6 ou 8 no seu Tabuleiro de Sábio.',
      ),
      (
        title: '5. Combate, Instantâneos (0 AP), Impulsos, Escudos e Shift',
        body:
            '• Fórmula de dano: Dano Final = max(0, (Dano Base + Impulsos − Redução Instantânea) − Escudos).\n'
            '• Janela Instantânea (0 AP): durante o turno inimigo, defensores podem responder com Comandos Instantâneos sem gastar AP!\n'
            '• Após atacar, TODOS os Impulsos do atacante são removidos (exceto Leopardo da Calamidade).\n'
            '• Ao sofrer dano (> 0 antes dos escudos), TODOS os Escudos do defensor são removidos (mesmo se o dano final for 0).\n'
            '• Derrota & Nível: Elementais derrotados saem do jogo (exceto Víbora de Musgo / Recuador das Ondas) e o atacante sobe +1 Nível (até 8). Nos Níveis 4, 6 e 8, seu Campeão vai direto ao TOPO do seu descarte e sua Ação de Facção desbloqueia!\n'
            '• Avanço Obrigatório (Shift): sempre que surgir um espaço vazio à frente com Elementais atrás, o time afetado DEVE escolher um Elemental da fileira traseira para avançar!',
      ),
      (
        title: '6. Fase III • Mercados (Ouro)',
        body:
            'Não gasta AP! Use o ouro do time quantas vezes puder:\n'
            '• COMPRAR: pague o custo da carta; ela vai para a sua pilha de descarte e o mercado é reposto IMEDIATAMENTE.\n'
            '• INVOCAÇÃO DIRETA (+2 ouro): ao comprar um Elemental do mercado, pague +2 ouro extras para colocá-lo direto na formação (fileira mais à frente aberta)!\n'
            '• VENDER: remova uma carta da mão do jogo para ganhar ouro (carta de Pacote de Sábio ★ = 1 ouro; carta de Mercado = metade do custo arredondada para cima).\n'
            '• ATUALIZAR MERCADO (1 ouro): coloca as 3 cartas abertas no fundo do baralho do mercado e revela 3 novas.',
      ),
      (
        title: '7. Fase IV • Limpeza de Mão',
        body:
            '• Descarte quantas cartas quiser da sua mão (obrigatório ficar com no máximo 5 cartas).\n'
            '• Em seguida, clique no seu Baralho para comprar até completar 5 cartas na mão (reembaralhando automaticamente o descarte quando o baralho zerar).\n'
            '• Em 4P (2x2), ambos os aliados fazem a limpeza para passar o turno.',
      ),
      (
        title: '8. Regras Especiais de 4 Jogadores (2x2 Duplas)',
        body:
            '• Os dois parceiros compartilham uma Formação combinada (2–4–6), um cofre de Ouro (limite 20) e 6 AP por turno.\n'
            '• Parceiros podem ver a mão um do outro para coordenar ataques, rituais e invocações!\n'
            '• Se um Sábio da dupla for derrotado, esse jogador continua na partida normalmente, mas não pode mais subir de nível nem usar Ações de Facção. A equipe só perde quando os DOIS Sábios caírem!',
      ),
    ];

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: sections.length,
      itemBuilder: (context, i) {
        final s = sections[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: cnPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  s.body,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    color: NoirTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSageBoardsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final faction in CnFactionExt.playable) ...[
          _SageBoardReferenceCard(faction: faction),
          const SizedBox(height: 14),
        ],
      ],
    );
  }

  Widget _buildCardsEncyclopediaTab() {
    final all = CnCatalog.uniqueCardShowcase();
    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = all.where((c) {
      if (_selectedFaction != null && c.faction != _selectedFaction) return false;
      if (_kindFilter == 'elementais' && !c.isElemental) return false;
      if (_kindFilter == 'ataques' && !c.kind.isAttack) return false;
      if (_kindFilter == 'instantaneos' &&
          c.kind != CnCardKind.instantCommand) {
        return false;
      }
      if (_kindFilter == 'rituais' && c.kind != CnCardKind.ritualCommand) {
        return false;
      }
      if (_kindFilter == 'utilidades' && c.kind != CnCardKind.utilityCommand) {
        return false;
      }
      if (q.isNotEmpty) {
        final hay =
            '${c.name} ${c.englishName} ${c.description}'.toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Buscar carta por nome ou efeito (${filtered.length}/140)...',
              prefixIcon: const Icon(Icons.search_rounded),
              isDense: true,
              suffixIcon: _searchCtrl.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() {});
                      },
                    )
                  : null,
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Row(
            children: [
              _FilterChip(
                label: 'Todas Facções',
                selected: _selectedFaction == null,
                color: cnPrimary,
                onTap: () => setState(() => _selectedFaction = null),
              ),
              for (final f in CnFaction.values)
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: _FilterChip(
                    label: f.shortName,
                    selected: _selectedFaction == f,
                    color: cnFactionColor(f),
                    onTap: () => setState(() => _selectedFaction = f),
                  ),
                ),
            ],
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Row(
            children: [
              for (final entry in const [
                ('todos', 'Todos Tipos'),
                ('elementais', 'Elementais'),
                ('ataques', 'Ataques'),
                ('instantaneos', 'Instantâneos'),
                ('rituais', 'Rituais'),
                ('utilidades', 'Utilidades'),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: _FilterChip(
                    label: entry.$2,
                    selected: _kindFilter == entry.$1,
                    color: cnGold,
                    onTap: () => setState(() => _kindFilter = entry.$1),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(12),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 128,
              childAspectRatio: 0.69,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: filtered.length,
            itemBuilder: (context, i) {
              final card = filtered[i];
              return CnCardTile(
                card: card,
                onTap: () => showCnSwipeableCardZoom(
                  context,
                  cards: filtered,
                  initialIndex: i,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SageBoardReferenceCard extends StatelessWidget {
  final CnFaction faction;

  const _SageBoardReferenceCard({required this.faction});

  @override
  Widget build(BuildContext context) {
    final color = cnFactionColor(faction);
    final actions = CnCatalog.factionActionsFor(faction);
    final pack = CnCatalog.buildSagePack(faction, 'ref_${faction.name}');

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: color.withValues(alpha: 0.65)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Image.asset(faction.tokenAssetPath, width: 28, height: 28),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${faction.sageName} • ${faction.displayName}',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                faction.boardAssetPath,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 10),
            for (final act in actions) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: color.withValues(alpha: 0.35)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${act.title} • Campeão: ${pack.champions[act.unlockLevel]?.name ?? ""}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      act.description,
                      style: const TextStyle(
                        fontSize: 12,
                        color: NoirTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.22) : NoirTheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? color : NoirTheme.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: selected ? color : NoirTheme.textSecondary,
          ),
        ),
      ),
    );
  }
}
