import '../models/uu_models.dart';

class UuCatalog {
  static const String hubIconPath = 'assets/hub/icone_unstable_unicorns.png';
  static const String cardBackPath =
      'assets/games/unstable_unicorns/verso_carta.png';
  static const String turnReferencePath =
      'assets/games/unstable_unicorns/referencia_turno.png';

  static String _a(String filename) =>
      'assets/games/unstable_unicorns/$filename';

  /// 12 Unicórnios Bebês do Berçário (Nursery Deck).
  static List<UuCard> buildNurseryDeck() {
    const desc =
        'Se esta carta for sacrificada, destruída ou retornada à mão, ela volta imediatamente para o Berçário.';
    return List.generate(12, (i) {
      final num = (i + 1).toString().padLeft(2, '0');
      return UuCard(
        id: 'bebe_$num',
        templateId: 'unicornio_bebe',
        name: 'Unicórnio Bebê #$num',
        type: UuCardType.babyUnicorn,
        effectId: UuEffectId.none,
        description: desc,
        assetPath: _a('unicornio_bebe_$num.png'),
      );
    });
  }

  /// Baralho Principal completo (107 cartas correspondentes a todos os arquivos da pasta).
  static List<UuCard> buildMainDeck({bool twoPlayerOfficialVariant = false}) {
    final cards = <UuCard>[];

    void addCard({
      required String id,
      required String templateId,
      required String name,
      required UuCardType type,
      required UuEffectId effectId,
      required String description,
      required String file,
    }) {
      cards.add(UuCard(
        id: id,
        templateId: templateId,
        name: name,
        type: type,
        effectId: effectId,
        description: description,
        assetPath: _a(file),
      ));
    }

    // 1) Unicórnios Básicos (21 clássicos + 1 Narval Básico = 22)
    if (!twoPlayerOfficialVariant) {
      for (int i = 1; i <= 16; i++) {
        final num = i.toString().padLeft(2, '0');
        addCard(
          id: 'basico_${num}_a',
          templateId: 'unicornio_basico_$num',
          name: 'Unicórnio Básico',
          type: UuCardType.basicUnicorn,
          effectId: UuEffectId.none,
          description:
              'Unicórnio Básico sem habilidades especiais. Conta para a vitória no seu Estábulo.',
          file: 'unicornio_basico_$num.png',
        );
        if (i <= 5) {
          addCard(
            id: 'basico_${num}_b',
            templateId: 'unicornio_basico_$num',
            name: 'Unicórnio Básico',
            type: UuCardType.basicUnicorn,
            effectId: UuEffectId.none,
            description:
                'Unicórnio Básico sem habilidades especiais. Conta para a vitória no seu Estábulo.',
            file: 'unicornio_basico_$num.png',
          );
        }
      }
      addCard(
        id: 'narval_basico',
        templateId: 'narval',
        name: 'Narval',
        type: UuCardType.basicUnicorn,
        effectId: UuEffectId.none,
        description:
            'Unicórnio Básico (Narval). Não tem poderes especiais, mas com certeza é fofo!',
        file: 'narval.png',
      );
    }

    // 2) Cartas Instantâneas (14 Neigh + 1 Super Neigh = 15)
    for (int i = 1; i <= 12; i++) {
      final num = i.toString().padLeft(2, '0');
      addCard(
        id: 'neigh_${num}_a',
        templateId: 'neigh',
        name: 'Neigh',
        type: UuCardType.instant,
        effectId: UuEffectId.neigh,
        description:
            'Jogue quando qualquer jogador tentar jogar uma carta para negá-la e enviá-la ao Descarte.',
        file: 'neigh_$num.png',
      );
      if (i == 8) {
        addCard(
          id: 'neigh_08_b',
          templateId: 'neigh',
          name: 'Neigh',
          type: UuCardType.instant,
          effectId: UuEffectId.neigh,
          description:
              'Jogue quando qualquer jogador tentar jogar uma carta para negá-la e enviá-la ao Descarte.',
          file: 'neigh_08.png',
        );
        addCard(
          id: 'neigh_08_c',
          templateId: 'neigh',
          name: 'Neigh',
          type: UuCardType.instant,
          effectId: UuEffectId.neigh,
          description:
              'Jogue quando qualquer jogador tentar jogar uma carta para negá-la e enviá-la ao Descarte.',
          file: 'neigh_08.png',
        );
      }
    }
    addCard(
      id: 'super_neigh',
      templateId: 'super_neigh',
      name: 'Super Neigh',
      type: UuCardType.instant,
      effectId: UuEffectId.superNeigh,
      description:
          'Impeça qualquer carta de ser jogada e envie diretamente para o Descarte. Esta carta NÃO pode ser negada!',
      file: 'super_neigh.png',
    );

    // 3) Unicórnios Mágicos (23)
    addCard(
      id: 'americornio',
      templateId: 'americornio',
      name: 'Americórnio',
      type: UuCardType.magicalUnicorn,
      effectId: UuEffectId.americornio,
      description:
          'Quando entra no seu Estábulo, você pode mover 1 carta aleatória da mão de qualquer jogador para a sua mão.',
      file: 'americornio.png',
    );
    addCard(
      id: 'espiga_de_unicornio',
      templateId: 'espiga_de_unicornio',
      name: 'Espiga de Unicórnio',
      type: UuCardType.magicalUnicorn,
      effectId: UuEffectId.espigaDeUnicornio,
      description:
          'Quando entra no seu Estábulo, COMPRE 2 cartas e DESCARTE 1 carta.',
      file: 'espiga_de_unicornio.png',
    );
    addCard(
      id: 'narval_atraente',
      templateId: 'narval_atraente',
      name: 'Narval Atraente',
      type: UuCardType.magicalUnicorn,
      effectId: UuEffectId.narvalAtraente,
      description:
          'Quando entra no seu Estábulo, você pode mover 1 carta de Upgrade de qualquer estábulo para o seu.',
      file: 'narval_atraente.png',
    );
    addCard(
      id: 'narval_charmoso',
      templateId: 'narval_charmoso',
      name: 'Narval Charmoso',
      type: UuCardType.magicalUnicorn,
      effectId: UuEffectId.narvalCharmoso,
      description:
          'Quando entra no seu Estábulo, você pode procurar no deck por 1 carta de Upgrade, adicioná-la à sua mão e embaralhar o deck.',
      file: 'narval_charmoso.png',
    );
    addCard(
      id: 'o_grande_narval',
      templateId: 'o_grande_narval',
      name: 'O Grande Narval',
      type: UuCardType.magicalUnicorn,
      effectId: UuEffectId.oGrandeNarval,
      description:
          'Quando entra no seu Estábulo, você pode procurar no deck por 1 carta com "Narval" no nome, adicioná-la à sua mão e embaralhar o deck.',
      file: 'o_grande_narval.png',
    );
    addCard(
      id: 'pontudo_o_unicornio',
      templateId: 'pontudo_o_unicornio',
      name: 'Pontudo, o Unicórnio',
      type: UuCardType.magicalUnicorn,
      effectId: UuEffectId.pontudoOUnicornio,
      description:
          'Se esta carta for sacrificada ou destruída, você pode DESTRUIR 1 Unicórnio.',
      file: 'pontudo_o_unicornio.png',
    );
    addCard(
      id: 'rinocornio',
      templateId: 'rinocornio',
      name: 'Rinocórnio',
      type: UuCardType.magicalUnicorn,
      effectId: UuEffectId.rinocornio,
      description:
          'Se estiver no seu Estábulo no início do seu turno, você pode DESTRUIR 1 Unicórnio e então terminar seu turno imediatamente.',
      file: 'rinocornio.png',
    );
    addCard(
      id: 'shabby_o_narval',
      templateId: 'shabby_o_narval',
      name: 'Shabby, o Narval',
      type: UuCardType.magicalUnicorn,
      effectId: UuEffectId.shabbyONarval,
      description:
          'Quando entra no seu Estábulo, você pode procurar no deck por 1 carta de Downgrade, adicioná-la à sua mão e embaralhar o deck.',
      file: 'shabby_o_narval.png',
    );
    addCard(
      id: 'torpedo_narval',
      templateId: 'torpedo_narval',
      name: 'Torpedo Narval',
      type: UuCardType.magicalUnicorn,
      effectId: UuEffectId.torpedoNarval,
      description:
          'Quando entra no seu Estábulo, SACRIFIQUE todos os Downgrades no seu Estábulo.',
      file: 'torpedo_narval.png',
    );
    addCard(
      id: 'tubarao_com_chifre',
      templateId: 'tubarao_com_chifre',
      name: 'Tubarão com Chifre',
      type: UuCardType.magicalUnicorn,
      effectId: UuEffectId.tubaraoComChifre,
      description:
          'Quando entra no seu Estábulo, você pode DESTRUIR 1 Unicórnio. Se fizer isso, SACRIFIQUE esta carta.',
      file: 'tubarao_com_chifre.png',
    );
    addCard(
      id: 'unicao',
      templateId: 'unicao',
      name: 'UniCão',
      type: UuCardType.magicalUnicorn,
      effectId: UuEffectId.unicao,
      description:
          'Ao fim do seu turno, mova o UniCão para o Estábulo do jogador à sua esquerda. NÃO pode ser sacrificado ou destruído.',
      file: 'unicao.png',
    );
    if (!twoPlayerOfficialVariant) {
      addCard(
        id: 'unicornio_abelha_rainha',
        templateId: 'unicornio_abelha_rainha',
        name: 'Unicórnio Abelha Rainha',
        type: UuCardType.magicalUnicorn,
        effectId: UuEffectId.unicornioAbelhaRainha,
        description:
            'Enquanto estiver no seu Estábulo, nenhum outro jogador (exceto você) pode jogar Unicórnios Básicos.',
        file: 'unicornio_abelha_rainha.png',
      );
      addCard(
        id: 'unicornio_arco_iris',
        templateId: 'unicornio_arco_iris',
        name: 'Unicórnio Arco-íris',
        type: UuCardType.magicalUnicorn,
        effectId: UuEffectId.unicornioArcoIris,
        description:
            'Quando entra no seu Estábulo, você também pode trazer 1 Unicórnio Básico diretamente da sua mão para o Estábulo.',
        file: 'unicornio_arco_iris.png',
      );
    }
    addCard(
      id: 'unicornio_cavaleiro_negro',
      templateId: 'unicornio_cavaleiro_negro',
      name: 'Unicórnio Cavaleiro Negro',
      type: UuCardType.magicalUnicorn,
      effectId: UuEffectId.unicornioCavaleiroNegro,
      description:
          'Se um dos seus Unicórnios for destruído, você pode SACRIFICAR esta carta ao invés.',
      file: 'unicornio_cavaleiro_negro.png',
    );
    addCard(
      id: 'unicornio_magico_voador',
      templateId: 'unicornio_magico_voador',
      name: 'Unicórnio Mágico Voador',
      type: UuCardType.magicalUnicorn,
      effectId: UuEffectId.unicornioMagicoVoador,
      description:
          'Quando entra no Estábulo, escolha 1 Mágica do Descarte e adicione à sua mão. Se for sacrificado ou destruído, volte-o para sua mão.',
      file: 'unicornio_magico_voador.png',
    );
    addCard(
      id: 'unicornio_majestoso_voador',
      templateId: 'unicornio_majestoso_voador',
      name: 'Unicórnio Majestoso Voador',
      type: UuCardType.magicalUnicorn,
      effectId: UuEffectId.unicornioMajestosoVoador,
      description:
          'Quando entra no Estábulo, escolha 1 Unicórnio do Descarte e adicione à sua mão. Se for sacrificado ou destruído, volte-o para sua mão.',
      file: 'unicornio_majestoso_voador.png',
    );
    addCard(
      id: 'unicornio_motosserra',
      templateId: 'unicornio_motosserra',
      name: 'Unicórnio Motosserra',
      type: UuCardType.magicalUnicorn,
      effectId: UuEffectId.unicornioMotosserra,
      description:
          'Quando entra no seu Estábulo, você pode SACRIFICAR ou DESTRUIR 1 carta de Upgrade ou Downgrade.',
      file: 'unicornio_motosserra.png',
    );
    addCard(
      id: 'unicornio_obesidade_morbida',
      templateId: 'unicornio_obesidade_morbida',
      name: 'Unicórnio Obesidade Mórbida',
      type: UuCardType.magicalUnicorn,
      effectId: UuEffectId.unicornioObesidadeMorbida,
      description:
          'Conta como DOIS Unicórnios no seu Estábulo! Porém, enquanto estiver lá, você não pode jogar cartas Instantâneas.',
      file: 'unicornio_obesidade_morbida.png',
    );
    addCard(
      id: 'unicornio_rico_voador',
      templateId: 'unicornio_rico_voador',
      name: 'Unicórnio Rico Voador',
      type: UuCardType.magicalUnicorn,
      effectId: UuEffectId.unicornioRicoVoador,
      description:
          'Quando entra no Estábulo, COMPRE 1 carta. Se for sacrificado ou destruído, retorne-o para sua mão.',
      file: 'unicornio_rico_voador.png',
    );
    addCard(
      id: 'unicornio_sedutor',
      templateId: 'unicornio_sedutor',
      name: 'Unicórnio Sedutor',
      type: UuCardType.magicalUnicorn,
      effectId: UuEffectId.unicornioSedutor,
      description:
          'Quando entra no Estábulo, mova 1 Unicórnio de qualquer estábulo para o seu. Se o Sedutor sair do seu Estábulo, devolva-o.',
      file: 'unicornio_sedutor.png',
    );
    addCard(
      id: 'unicornio_sereia',
      templateId: 'unicornio_sereia',
      name: 'Unicórnio Sereia',
      type: UuCardType.magicalUnicorn,
      effectId: UuEffectId.unicornioSereia,
      description:
          'Quando entra no Estábulo, você pode retornar 1 carta do Estábulo de qualquer jogador para a mão daquele jogador.',
      file: 'unicornio_sereia.png',
    );
    addCard(
      id: 'unicornio_voador_agil',
      templateId: 'unicornio_voador_agil',
      name: 'Unicórnio Voador Ágil',
      type: UuCardType.magicalUnicorn,
      effectId: UuEffectId.unicornioVoadorAgil,
      description:
          'Quando entra no Estábulo, escolha 1 Instantânea do Descarte e adicione à sua mão. Se for sacrificado ou destruído, volte-o à mão.',
      file: 'unicornio_voador_agil.png',
    );
    addCard(
      id: 'unicornio_voador_irritante',
      templateId: 'unicornio_voador_irritante',
      name: 'Unicórnio Voador Irritante',
      type: UuCardType.magicalUnicorn,
      effectId: UuEffectId.unicornioVoadorIrritante,
      description:
          'Quando entra no Estábulo, escolha qualquer jogador para descartar 1 carta. Se for sacrificado ou destruído, volte-o à mão.',
      file: 'unicornio_voador_irritante.png',
    );

    // 4) Upgrades (14)
    addCard(
      id: 'aura_arco_iris',
      templateId: 'aura_arco_iris',
      name: 'Aura Arco-íris',
      type: UuCardType.upgrade,
      effectId: UuEffectId.auraArcoIris,
      description:
          'Enquanto esta carta estiver no seu Estábulo, seus Unicórnios NÃO podem ser destruídos.',
      file: 'aura_arco_iris.png',
    );
    for (final s in ['01', '02']) {
      addCard(
        id: 'bomba_de_glitter_$s',
        templateId: 'bomba_de_glitter',
        name: 'Bomba de Glitter',
        type: UuCardType.upgrade,
        effectId: UuEffectId.bombaDeGlitter,
        description:
            'No início do seu turno, você pode SACRIFICAR 1 carta e então DESTRUIR qualquer carta.',
        file: 'bomba_de_glitter_$s.png',
      );
    }
    if (!twoPlayerOfficialVariant) {
      for (final pair in [
        ('cauda_extra_a', 'cauda_extra.png'),
        ('cauda_extra_b', 'cauda_extra_01.png'),
        ('cauda_extra_c', 'cauda_extra_02.png'),
      ]) {
        addCard(
          id: pair.$1,
          templateId: 'cauda_extra',
          name: 'Cauda Extra',
          type: UuCardType.upgrade,
          effectId: UuEffectId.caudaExtra,
          description:
              'Requer 1 Unicórnio Básico no seu Estábulo. No início do seu turno, você pode COMPRAR 1 carta extra.',
          file: pair.$2,
        );
      }
      for (final pair in [
        ('crina_colorida_a', 'crina_colorida.png'),
        ('crina_colorida_b', 'crina_colorida_01.png'),
        ('crina_colorida_c', 'crina_colorida_02.png'),
      ]) {
        addCard(
          id: pair.$1,
          templateId: 'crina_colorida',
          name: 'Crina Colorida',
          type: UuCardType.upgrade,
          effectId: UuEffectId.crinaColorida,
          description:
              'Requer 1 Unicórnio Básico no Estábulo. No início do seu turno, pode trazer 1 Unicórnio Básico da mão direto ao Estábulo.',
          file: pair.$2,
        );
      }
    }
    addCard(
      id: 'corda_dupla',
      templateId: 'corda_dupla',
      name: 'Corda Dupla',
      type: UuCardType.upgrade,
      effectId: UuEffectId.cordaDupla,
      description:
          'Se estiver no seu Estábulo no início do seu turno, você pode jogar DUAS cartas na Fase de Ação em vez de uma!',
      file: 'corda_dupla.png',
    );
    addCard(
      id: 'laco_de_unicornio',
      templateId: 'laco_de_unicornio',
      name: 'Laço de Unicórnio',
      type: UuCardType.upgrade,
      effectId: UuEffectId.lacoDeUnicornio,
      description:
          'No início do seu turno, mova 1 Unicórnio de qualquer Estábulo para o seu. Ao fim do turno, devolva-o.',
      file: 'laco_de_unicornio.png',
    );
    addCard(
      id: 'ritual_de_invocacao',
      templateId: 'ritual_de_invocacao',
      name: 'Ritual de Invocação',
      type: UuCardType.upgrade,
      effectId: UuEffectId.ritualDeInvocacao,
      description:
          'No início do seu turno, você pode DESCARTAR 2 Unicórnios e trazer 1 Unicórnio do Descarte direto ao seu Estábulo.',
      file: 'ritual_de_invocacao.png',
    );
    for (final s in ['01', '02']) {
      addCard(
        id: 'yay_$s',
        templateId: 'yay',
        name: 'YAY',
        type: UuCardType.upgrade,
        effectId: UuEffectId.yay,
        description:
            'Enquanto estiver no seu Estábulo, suas cartas NÃO sofrem efeito de "Neigh".',
        file: 'yay_$s.png',
      );
    }

    // 5) Downgrades (8)
    addCard(
      id: 'arame_farpado',
      templateId: 'arame_farpado',
      name: 'Arame Farpado',
      type: UuCardType.downgrade,
      effectId: UuEffectId.arameFarpado,
      description:
          'Enquanto estiver no seu Estábulo, você deve DESCARTAR 1 carta cada vez que um Unicórnio entra ou sai do seu Estábulo.',
      file: 'arame_farpado.png',
    );
    addCard(
      id: 'baba_eletronica',
      templateId: 'baba_eletronica',
      name: 'Babá Eletrônica',
      type: UuCardType.downgrade,
      effectId: UuEffectId.babaEletronica,
      description:
          'Enquanto estiver no seu Estábulo, você joga mostrando sua mão aberta para todos os jogadores.',
      file: 'baba_eletronica.png',
    );
    addCard(
      id: 'diminuindo_a_velocidade',
      templateId: 'diminuindo_a_velocidade',
      name: 'Diminuindo a Velocidade',
      type: UuCardType.downgrade,
      effectId: UuEffectId.diminuindoAVelocidade,
      description:
          'Enquanto estiver no seu Estábulo, você NÃO pode jogar cartas Instantâneas.',
      file: 'diminuindo_a_velocidade.png',
    );
    addCard(
      id: 'estabulo_quebrado',
      templateId: 'estabulo_quebrado',
      name: 'Estábulo Quebrado',
      type: UuCardType.downgrade,
      effectId: UuEffectId.estabuloQuebrado,
      description:
          'Enquanto estiver no seu Estábulo, você NÃO pode jogar cartas de Upgrade.',
      file: 'estabulo_quebrado.png',
    );
    addCard(
      id: 'luz_cegante',
      templateId: 'luz_cegante',
      name: 'Luz Cegante',
      type: UuCardType.downgrade,
      effectId: UuEffectId.luzCegante,
      description:
          'Enquanto estiver no seu Estábulo, os efeitos das suas cartas de Unicórnio não podem ser ativados.',
      file: 'luz_cegante.png',
    );
    addCard(
      id: 'pandamonio',
      templateId: 'pandamonio',
      name: 'Pandamônio',
      type: UuCardType.downgrade,
      effectId: UuEffectId.pandamonio,
      description:
          'Todos os seus Unicórnios são considerados Pandas e NÃO Unicórnios (não contam para vitória e cartas que afetam unicórnios não afetam pandas).',
      file: 'pandamonio.png',
    );
    addCard(
      id: 'pequeno_curral',
      templateId: 'pequeno_curral',
      name: 'Pequeno Curral',
      type: UuCardType.downgrade,
      effectId: UuEffectId.pequenoCurral,
      description:
          'Enquanto estiver no seu Estábulo, você só pode ter no máximo 5 Unicórnios no seu Estábulo.',
      file: 'pequeno_curral.png',
    );
    addCard(
      id: 'ritual_sadista',
      templateId: 'ritual_sadista',
      name: 'Ritual Sadista',
      type: UuCardType.downgrade,
      effectId: UuEffectId.ritualSadista,
      description:
          'No início do seu turno, SACRIFIQUE 1 Unicórnio e logo em seguida COMPRE 1 carta extra.',
      file: 'ritual_sadista.png',
    );

    // 6) Mágicas (25)
    for (final s in ['01', '02']) {
      addCard(
        id: 'barganha_injusta_$s',
        templateId: 'barganha_injusta',
        name: 'Barganha Injusta',
        type: UuCardType.magic,
        effectId: UuEffectId.barganhaInjusta,
        description: 'Troque de mãos com qualquer jogador.',
        file: 'barganha_injusta_$s.png',
      );
    }
    addCard(
      id: 'bom_negocio',
      templateId: 'bom_negocio',
      name: 'Bom Negócio',
      type: UuCardType.magic,
      effectId: UuEffectId.bomNegocio,
      description: 'COMPRE 3 cartas, então DESCARTE 1 carta.',
      file: 'bom_negocio.png',
    );
    addCard(
      id: 'botao_de_reset',
      templateId: 'botao_de_reset',
      name: 'Botão de Reset',
      type: UuCardType.magic,
      effectId: UuEffectId.botaoDeReset,
      description:
          'Todos os jogadores devem SACRIFICAR todos os seus Upgrades e Downgrades. Embaralhe o Descarte no deck.',
      file: 'botao_de_reset.png',
    );
    addCard(
      id: 'chacoalha_tudo',
      templateId: 'chacoalha_tudo',
      name: 'Chacoalha Tudo',
      type: UuCardType.magic,
      effectId: UuEffectId.chacoalhaTudo,
      description:
          'Embaralhe esta carta, sua mão e a pilha de Descarte no deck, em seguida COMPRE 5 cartas.',
      file: 'chacoalha_tudo.png',
    );
    for (final pair in [
      ('coice_a', 'coice.png'),
      ('coice_b', 'coice_01.png'),
      ('coice_c', 'coice_02.png'),
    ]) {
      addCard(
        id: pair.$1,
        templateId: 'coice',
        name: 'Coice',
        type: UuCardType.magic,
        effectId: UuEffectId.coice,
        description:
            'Retorne 1 carta de qualquer Estábulo para a mão daquele jogador. Ele então deve DESCARTAR 1 carta.',
        file: pair.$2,
      );
    }
    addCard(
      id: 'diminuidor_de_unicornios',
      templateId: 'diminuidor_de_unicornios',
      name: 'Diminuidor de Unicórnios',
      type: UuCardType.magic,
      effectId: UuEffectId.diminuidorDeUnicornios,
      description:
          'Substitua todos os Unicórnios no Estábulo de qualquer jogador por Bebês Unicórnios do Berçário (os substituídos vão ao Descarte).',
      file: 'diminuidor_de_unicornios.png',
    );
    for (final s in ['01', '02']) {
      addCard(
        id: 'dois_por_um_$s',
        templateId: 'dois_por_um',
        name: 'Dois por Um',
        type: UuCardType.magic,
        effectId: UuEffectId.doisPorUm,
        description: 'SACRIFIQUE 1 carta, em seguida DESTRUA 2 cartas.',
        file: 'dois_por_um_$s.png',
      );
    }
    addCard(
      id: 'mira_precisa',
      templateId: 'mira_precisa',
      name: 'Mira Precisa',
      type: UuCardType.magic,
      effectId: UuEffectId.miraPrecisa,
      description: 'SACRIFIQUE ou DESTRUA 1 carta de Upgrade ou Downgrade.',
      file: 'mira_precisa.png',
    );
    for (final suffix in ['a', 'b']) {
      addCard(
        id: 'mudanca_de_alvo_$suffix',
        templateId: 'mudanca_de_alvo',
        name: 'Mudança de Alvo',
        type: UuCardType.magic,
        effectId: UuEffectId.mudancaDeAlvo,
        description:
            'Mova 1 Upgrade ou Downgrade do Estábulo de qualquer jogador para o Estábulo de qualquer outro jogador.',
        file: 'mudanca_de_alvo.png',
      );
    }
    addCard(
      id: 'roubo_em_flagrante',
      templateId: 'roubo_em_flagrante',
      name: 'Roubo em Flagrante',
      type: UuCardType.magic,
      effectId: UuEffectId.rouboEmFlagrante,
      description:
          'Olhe para a mão de outro jogador, escolha 1 carta e adicione-a à sua mão.',
      file: 'roubo_em_flagrante.png',
    );
    for (final suffix in ['a', 'b']) {
      addCard(
        id: 'tornado_de_glitter_$suffix',
        templateId: 'tornado_de_glitter',
        name: 'Tornado de Glitter',
        type: UuCardType.magic,
        effectId: UuEffectId.tornadoDeGlitter,
        description:
            'Retorne 1 carta do Estábulo de CADA jogador para a mão daquele jogador.',
        file: 'tornado_de_glitter.png',
      );
    }
    for (final s in ['01', '02']) {
      addCard(
        id: 'trevo_da_sorte_$s',
        templateId: 'trevo_da_sorte',
        name: 'Trevo da Sorte',
        type: UuCardType.magic,
        effectId: UuEffectId.trevoDaSorte,
        description:
            'COMPRE 2 cartas, DESCARTE 3 cartas e jogue mais um turno!',
        file: 'trevo_da_sorte_$s.png',
      );
    }
    for (final suffix in ['a', 'b']) {
      addCard(
        id: 'troca_de_unicornios_$suffix',
        templateId: 'troca_de_unicornios',
        name: 'Troca de Unicórnios',
        type: UuCardType.magic,
        effectId: UuEffectId.trocaDeUnicornios,
        description:
            'Troque 1 Unicórnio do seu Estábulo por 1 Unicórnio do Estábulo de outro jogador.',
        file: 'troca_de_unicornios.png',
      );
    }
    for (final pair in [
      ('veneno_a', 'veneno_de_unicornio.png'),
      ('veneno_b', 'veneno_de_unicornio_01.png'),
      ('veneno_c', 'veneno_de_unicornio_02.png'),
    ]) {
      addCard(
        id: pair.$1,
        templateId: 'veneno_de_unicornio',
        name: 'Veneno de Unicórnio',
        type: UuCardType.magic,
        effectId: UuEffectId.venenoDeUnicornio,
        description: 'DESTRUA 1 Unicórnio.',
        file: pair.$2,
      );
    }
    addCard(
      id: 'vortex_mistico',
      templateId: 'vortex_mistico',
      name: 'Vórtex Místico',
      type: UuCardType.magic,
      effectId: UuEffectId.vortexMistico,
      description:
          'Cada jogador deve DESCARTAR 1 carta. Coloque a pilha de Descarte de volta no deck e embaralhe.',
      file: 'vortex_mistico.png',
    );

    return cards;
  }

  /// Lista única de templates para visualização no Guia de Regras e Cartas.
  static List<UuCard> uniqueCardShowcase() {
    final all = [...buildNurseryDeck().take(1), ...buildMainDeck()];
    final seen = <String>{};
    final out = <UuCard>[];
    for (final c in all) {
      final key = c.type == UuCardType.basicUnicorn && c.name != 'Narval'
          ? 'unicornio_basico'
          : c.templateId;
      if (seen.add(key)) {
        out.add(c);
      }
    }
    return out;
  }

  /// Todos os caminhos de assets necessários para validação em testes.
  static List<String> allAssetPaths() {
    final paths = <String>{
      hubIconPath,
      cardBackPath,
      turnReferencePath,
      ...buildNurseryDeck().map((c) => c.assetPath),
      ...buildMainDeck().map((c) => c.assetPath),
    };
    return paths.toList()..sort();
  }
}
