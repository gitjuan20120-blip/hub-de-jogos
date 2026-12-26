import 'package:flutter/material.dart';

import '../../../../core/theme/noir_theme.dart';
import '../../data/flip7_catalog.dart';
import '../widgets/flip7_card_widget.dart';

class Flip7RulesScreen extends StatelessWidget {
  const Flip7RulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Livro de Regras • Flip 7 (PT-BR)'),
          bottom: const TabBar(
            indicatorColor: Color(0xFFF5B700),
            labelColor: Color(0xFFF5B700),
            unselectedLabelColor: NoirTheme.textSecondary,
            tabs: [
              Tab(
                icon: Icon(Icons.translate_rounded, size: 18),
                text: 'Livro Traduzido (PT-BR)',
              ),
              Tab(
                icon: Icon(Icons.photo_library_rounded, size: 18),
                text: 'Páginas Originais',
              ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildTranslatedRulebook(context),
            _buildOriginalPagesTab(context),
          ],
        ),
      ),
    );
  }

  Widget _buildTranslatedRulebook(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        // Todas as 11 páginas oficiais traduzidas página por página, começando pela Página 1 no topo
        ...Flip7Catalog.translatedRulebook.map((page) => Card(
              margin: const EdgeInsets.only(bottom: 12),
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
                            color: const Color(0xFF18A999)
                                .withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFF18A999)),
                          ),
                          child: Text(
                            'PÁG. ${page.pageNumber}/11',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF2DD4BF),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            page.titlePtBr,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFFF5B700),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Ver página original com zoom',
                          icon: const Icon(Icons.image_search_rounded,
                              size: 20, color: NoirTheme.badgeGold),
                          onPressed: () => Flip7ZoomModal.showImage(
                            context,
                            title: page.titlePtBr,
                            assetPath: page.originalAssetPath,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      page.translatedTextPtBr,
                      style: const TextStyle(
                        fontSize: 13.2,
                        color: NoirTheme.textPrimary,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            )),
        const SizedBox(height: 6),

        // Guia visual rápido das cartas especiais ao final para consulta ilustrada
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
                color: const Color(0xFFF5B700).withValues(alpha: 0.6)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.auto_awesome_rounded,
                        color: Color(0xFFF5B700), size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Resumo Ilustrado das Cartas Especiais (Toque para Zoom)',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFFF5B700),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _cardPreviewTile(
                  context,
                  asset: 'assets/games/flip7/freeze.png',
                  title: 'FREEZE — Congelar (3 cópias)',
                  desc:
                      'Escolha qualquer jogador ativo (ou você mesmo): ele trava imediatamente seus pontos atuais e sai da rodada.',
                ),
                _cardPreviewTile(
                  context,
                  asset: 'assets/games/flip7/flip_three.png',
                  title: 'FLIP THREE — Virar Três (3 cópias)',
                  desc:
                      'O alvo precisa virar as próximas 3 cartas uma de cada vez (para antes se estourar ou fizer Flip 7). Outras Ações tiradas no meio só resolvem ao final se não estourar.',
                ),
                _cardPreviewTile(
                  context,
                  asset: 'assets/games/flip7/second_chance.png',
                  title: 'SECOND CHANCE — 2ª Chance (3 cópias)',
                  desc:
                      'Escudo contra 1 número repetido! Se tirar um número repetido, descarta os dois e segue na rodada. Limite de 1 por jogador.',
                ),
                _cardPreviewTile(
                  context,
                  asset: 'assets/games/flip7/vezes_2.png',
                  title: 'MODIFICADORES (+2, +4, +6, +8, +10 e ×2)',
                  desc:
                      'Nunca estouram! Ordem exata do cálculo: 1º soma dos Números → 2º multiplica por ×2 → 3º soma os +pontos → 4º soma +15 se completou Flip 7.',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOriginalPagesTab(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(14),
      itemCount: Flip7Catalog.translatedRulebook.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (ctx, i) {
        final page = Flip7Catalog.translatedRulebook[i];
        return Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => Flip7ZoomModal.showImage(
              ctx,
              title: page.titlePtBr,
              assetPath: page.originalAssetPath,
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
                          page.titlePtBr,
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
                Image.asset(page.originalAssetPath, fit: BoxFit.contain),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _cardPreviewTile(
    BuildContext context, {
    required String asset,
    required String title,
    required String desc,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => Flip7ZoomModal.showImage(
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
                  width: 48,
                  height: 72,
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
                        fontSize: 12.8,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFF5B700),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      desc,
                      style: const TextStyle(
                        fontSize: 12,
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
