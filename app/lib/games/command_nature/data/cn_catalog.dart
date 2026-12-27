import '../models/cn_models.dart';

class CnFactionActionInfo {
  final int unlockLevel;
  final String title;
  final String description;

  const CnFactionActionInfo({
    required this.unlockLevel,
    required this.title,
    required this.description,
  });
}

class CnSagePack {
  final CnCard sage;
  final Map<int, CnCard> champions; // 4, 6, 8
  final List<CnCard> basics; // 4
  final List<CnCard> warriors; // 3
  final List<CnCard> commands; // 6

  const CnSagePack({
    required this.sage,
    required this.champions,
    required this.basics,
    required this.warriors,
    required this.commands,
  });

  List<CnCard> get allCards => [
        sage,
        ...champions.values,
        ...basics,
        ...warriors,
        ...commands,
      ];
}

class CnCatalog {
  static const String hubIconPath = 'assets/hub/icone_command_nature.png';
  static const String shieldTokenPath =
      'assets/games/command_nature/tokens/token_shield.png';
  static const String boostTokenPath =
      'assets/games/command_nature/tokens/token_boost.png';
  static const String gold1TokenPath =
      'assets/games/command_nature/tokens/token_gold1.png';
  static const String gold3TokenPath =
      'assets/games/command_nature/tokens/token_gold3.png';
  static const String damageTokenPath =
      'assets/games/command_nature/tokens/token_damage.png';

  static String _card(String filename) =>
      'assets/games/command_nature/cards/$filename';

  static List<CnFactionActionInfo> factionActionsFor(CnFaction faction) {
    switch (faction) {
      case CnFaction.droplet:
        return const [
          CnFactionActionInfo(
            unlockLevel: 4,
            title: 'Fluxo da Gota (Nv. 4)',
            description: 'Compre 2 cartas do seu baralho.',
          ),
          CnFactionActionInfo(
            unlockLevel: 6,
            title: 'Correnteza Livre (Nv. 6)',
            description:
                'Troque a posição de quaisquer 2 Elementais na sua formação (não precisam estar conectados).',
          ),
          CnFactionActionInfo(
            unlockLevel: 8,
            title: 'Maremoto do Sábio (Nv. 8)',
            description:
                'Cause dano a um Elemental inimigo conforme a fileira do seu Sábio: Fileira I = 4 DANO; Fileira II = 3 DANO; Fileira III = 2 DANO.',
          ),
        ];
      case CnFaction.leaf:
        return const [
          CnFactionActionInfo(
            unlockLevel: 4,
            title: 'Eco da Floresta (Nv. 4)',
            description:
                'Jogue um Comando de Ataque diretamente da sua pilha de descarte.',
          ),
          CnFactionActionInfo(
            unlockLevel: 6,
            title: 'Rebrota (Nv. 6)',
            description:
                'Mova 1 carta da sua pilha de descarte para o topo do seu baralho.',
          ),
          CnFactionActionInfo(
            unlockLevel: 8,
            title: 'Sacrifício Botânico (Nv. 8)',
            description:
                'Mova 1 Elemental conectado ao seu Sábio para a sua pilha de descarte e cause 3 de dano a um Elemental inimigo.',
          ),
        ];
      case CnFaction.pebble:
        return const [
          CnFactionActionInfo(
            unlockLevel: 4,
            title: 'Bastião Rochoso (Nv. 4)',
            description:
                'Adicione 1 escudo a cada Elemental de Seixo conectado ao seu Sábio.',
          ),
          CnFactionActionInfo(
            unlockLevel: 6,
            title: 'Fortaleza Móvel (Nv. 6)',
            description:
                'Remova todos os escudos da sua formação e redistribua essa mesma quantidade nos seus Elementais.',
          ),
          CnFactionActionInfo(
            unlockLevel: 8,
            title: 'Arremesso de Rocha (Nv. 8)',
            description:
                'Remova até 2 escudos do seu Sábio para causar dano a um Elemental inimigo (1 escudo = 2 DANO; 2 escudos = 4 DANO).',
          ),
        ];
      case CnFaction.twig:
        return const [
          CnFactionActionInfo(
            unlockLevel: 4,
            title: 'Fúria da Linha de Frente (Nv. 4)',
            description: 'Adicione 2 impulsos ao seu Elemental na Fileira I.',
          ),
          CnFactionActionInfo(
            unlockLevel: 6,
            title: 'Sinergia dos Galhos (Nv. 6)',
            description:
                'Adicione 1 impulso a um Elemental da sua formação para cada Elemental de Galho conectado a ele.',
          ),
          CnFactionActionInfo(
            unlockLevel: 8,
            title: 'Explosão de Impulsos (Nv. 8)',
            description:
                'Remova até 3 impulsos de um Elemental da sua formação para causar dano a um inimigo (1 = 1 DANO; 2 = 3 DANO; 3 = 5 DANO).',
          ),
        ];
      case CnFaction.neutral:
        return const [];
    }
  }

  /// Constrói o Pacote de Sábio oficial de exatamente 17 cartas para cada facção.
  static CnSagePack buildSagePack(CnFaction faction, String ownerPrefix) {
    final p = ownerPrefix;
    final fx = faction.name;
    List<CnCard> commonCommands() => [
          CnCard(
            id: '${p}_close_1',
            templateId: '${fx}_golpe_proximo',
            name: 'Golpe Próximo',
            englishName: 'Close Strike',
            faction: faction,
            kind: CnCardKind.attackMelee,
            isSagePack: true,
            activeRows: const [1],
            rangeDistance: 1,
            effectId: CnEffectId.closeStrike,
            description:
                'Ataque Corpo a Corpo (Fileira I): cause dano igual à FOR do atacante a um Elemental na Fileira I do oponente.',
            assetPath: _card('${fx}_golpe_proximo.jpg'),
          ),
          CnCard(
            id: '${p}_close_2',
            templateId: '${fx}_golpe_proximo',
            name: 'Golpe Próximo',
            englishName: 'Close Strike',
            faction: faction,
            kind: CnCardKind.attackMelee,
            isSagePack: true,
            activeRows: const [1],
            rangeDistance: 1,
            effectId: CnEffectId.closeStrike,
            description:
                'Ataque Corpo a Corpo (Fileira I): cause dano igual à FOR do atacante a um Elemental na Fileira I do oponente.',
            assetPath: _card('${fx}_golpe_proximo.jpg'),
          ),
          CnCard(
            id: '${p}_far_1',
            templateId: '${fx}_golpe_distante',
            name: 'Golpe Distante',
            englishName: 'Far Strike',
            faction: faction,
            kind: CnCardKind.attackRanged,
            isSagePack: true,
            activeRows: const [1, 2],
            rangeDistance: 2,
            effectId: CnEffectId.farStrike,
            description:
                'Ataque à Distância (2 fileiras): cause dano igual à FOR do atacante a um Elemental a 2 fileiras de distância (I→II ou II→I).',
            assetPath: _card('${fx}_golpe_distante.jpg'),
          ),
          CnCard(
            id: '${p}_nat_rest',
            templateId: '${fx}_restauracao_natural',
            name: 'Restauração Natural',
            englishName: 'Natural Restoration',
            faction: faction,
            kind: CnCardKind.instantCommand,
            isSagePack: true,
            effectId: CnEffectId.naturalRestoration,
            description:
                'Instantâneo (0 AP): jogue quando um Elemental da sua formação for atacado. Reduza o dano causado em 1.',
            assetPath: _card('${fx}_restauracao_natural.jpg'),
          ),
        ];

    switch (faction) {
      case CnFaction.droplet:
        return CnSagePack(
          sage: CnCard(
            id: '${p}_sage',
            templateId: 'droplet_torrent_sabio_elemental',
            name: 'Torrent (Sábio)',
            englishName: 'Torrent',
            faction: CnFaction.droplet,
            kind: CnCardKind.sage,
            isSagePack: true,
            str: 3,
            hp: 12,
            timing: CnEffectTiming.daybreak,
            activeRows: const [1, 2, 3],
            effectId: CnEffectId.sageDaybreak3Gold,
            description: 'Amanhecer (Fileiras I, II, III): colete 3 de ouro.',
            assetPath: _card('droplet_torrent_sabio_elemental.jpg'),
          ),
          champions: {
            4: CnCard(
              id: '${p}_champ_4',
              templateId: 'droplet_virador_de_mares',
              name: 'Virador de Marés',
              englishName: 'Tide Turner',
              faction: CnFaction.droplet,
              kind: CnCardKind.championElemental,
              isSagePack: true,
              str: 4,
              hp: 4,
              championLevel: 4,
              timing: CnEffectTiming.triggered,
              activeRows: const [1, 2],
              effectId: CnEffectId.tideTurner,
              description:
                  'Gatilho (Fileiras I, II): quando este Elemental for atacado, compre 1 carta.',
              assetPath: _card('droplet_virador_de_mares.jpg'),
            ),
            6: CnCard(
              id: '${p}_champ_6',
              templateId: 'droplet_rei_crustaceo',
              name: 'Rei Crustáceo',
              englishName: 'King Crustacean',
              faction: CnFaction.droplet,
              kind: CnCardKind.championElemental,
              isSagePack: true,
              str: 3,
              hp: 7,
              championLevel: 6,
              timing: CnEffectTiming.triggered,
              activeRows: const [1, 2],
              effectId: CnEffectId.kingCrustacean,
              description:
                  'Gatilho (Fileiras I, II): quando um Elemental conectado fosse sofrer dano, você pode trocar de posição com ele e receber o dano no lugar.',
              assetPath: _card('droplet_rei_crustaceo.jpg'),
            ),
            8: CnCard(
              id: '${p}_champ_8',
              templateId: 'droplet_imperador_da_geada',
              name: 'Imperador da Geada',
              englishName: 'Frostfall Emperor',
              faction: CnFaction.droplet,
              kind: CnCardKind.championElemental,
              isSagePack: true,
              str: 2,
              hp: 12,
              championLevel: 8,
              timing: CnEffectTiming.triggered,
              activeRows: const [1, 2],
              effectId: CnEffectId.frostfallEmperor,
              description:
                  'Gatilho (Fileiras I, II): quando este Elemental entrar na sua Fileira I, cause 2 de dano a um Elemental na Fileira III inimiga.',
              assetPath: _card('droplet_imperador_da_geada.jpg'),
            ),
          },
          basics: List.generate(
            4,
            (i) => CnCard(
              id: '${p}_basic_${i + 1}',
              templateId: 'droplet_gotejo',
              name: 'Gotejo',
              englishName: 'Dribble',
              faction: CnFaction.droplet,
              kind: CnCardKind.basicElemental,
              isSagePack: true,
              str: 2,
              hp: 2,
              description: 'Elemental Básico da Gota (FOR 2 / HP 2).',
              assetPath: _card('droplet_gotejo.jpg'),
            ),
          ),
          warriors: [
            CnCard(
              id: '${p}_war_1',
              templateId: 'droplet_coiote_costeiro',
              name: 'Coiote Costeiro',
              englishName: 'Coastal Coyote',
              faction: CnFaction.droplet,
              kind: CnCardKind.warriorElemental,
              isSagePack: true,
              str: 3,
              hp: 3,
              timing: CnEffectTiming.triggered,
              activeRows: const [2],
              effectId: CnEffectId.coastalCoyote,
              description:
                  'Gatilho (Fileira II): quando outro Elemental da Gota entrar na sua Fileira II, colete 2 de ouro.',
              assetPath: _card('droplet_coiote_costeiro.jpg'),
            ),
            CnCard(
              id: '${p}_war_2',
              templateId: 'droplet_guaxinim_do_rio',
              name: 'Ladino do Rio',
              englishName: 'River Rogue',
              faction: CnFaction.droplet,
              kind: CnCardKind.warriorElemental,
              isSagePack: true,
              str: 2,
              hp: 4,
              timing: CnEffectTiming.daybreak,
              activeRows: const [2],
              effectId: CnEffectId.riverRogue,
              description:
                  'Amanhecer (Fileira II): troque a posição de um Elemental da sua Fileira II com um da sua Fileira III.',
              assetPath: _card('droplet_guaxinim_do_rio.jpg'),
            ),
            CnCard(
              id: '${p}_war_3',
              templateId: 'droplet_lontra_da_correnteza',
              name: 'Tigre da Correnteza',
              englishName: 'Riptide Tiger',
              faction: CnFaction.droplet,
              kind: CnCardKind.warriorElemental,
              isSagePack: true,
              str: 2,
              hp: 4,
              timing: CnEffectTiming.triggered,
              activeRows: const [1],
              effectId: CnEffectId.riptideTiger,
              description:
                  'Gatilho (Fileira I): quando este Elemental entrar na sua Fileira I, compre 1 carta.',
              assetPath: _card('droplet_lontra_da_correnteza.jpg'),
            ),
          ],
          commands: [
            ...commonCommands(),
            CnCard(
              id: '${p}_charm',
              templateId: 'droplet_amuleto_da_gota',
              name: 'Amuleto da Gota',
              englishName: 'Droplet Charm',
              faction: CnFaction.droplet,
              kind: CnCardKind.instantCommand,
              isSagePack: true,
              effectId: CnEffectId.dropletCharm,
              description:
                  'Instantâneo (0 AP): jogue quando um Elemental da Gota for atacado. Compre 1 carta (e +1 carta extra se ele for derrotado pelo ataque).',
              assetPath: _card('droplet_amuleto_da_gota.jpg'),
            ),
            CnCard(
              id: '${p}_ritual',
              templateId: 'droplet_adivinhacao_da_gota',
              name: 'Adivinhação da Gota',
              englishName: 'Droplet Divination',
              faction: CnFaction.droplet,
              kind: CnCardKind.ritualCommand,
              isSagePack: true,
              ritualMinCount: 3,
              effectId: CnEffectId.dropletDivination,
              description:
                  'Ritual (3 conectados da mesma facção): compre 3 cartas se tiver pelo menos 2 Elementais Básicos na sua formação.',
              assetPath: _card('droplet_adivinhacao_da_gota.jpg'),
            ),
          ],
        );

      case CnFaction.leaf:
        return CnSagePack(
          sage: CnCard(
            id: '${p}_sage',
            templateId: 'leaf_porella_sabia_elemental',
            name: 'Porella (Sábia)',
            englishName: 'Porella',
            faction: CnFaction.leaf,
            kind: CnCardKind.sage,
            isSagePack: true,
            str: 3,
            hp: 12,
            timing: CnEffectTiming.daybreak,
            activeRows: const [1, 2, 3],
            effectId: CnEffectId.sageDaybreak3Gold,
            description: 'Amanhecer (Fileiras I, II, III): colete 3 de ouro.',
            assetPath: _card('leaf_porella_sabia_elemental.jpg'),
          ),
          champions: {
            4: CnCard(
              id: '${p}_champ_4',
              templateId: 'leaf_atacante_agil',
              name: 'Atacante Ágil',
              englishName: 'Agile Assailant',
              faction: CnFaction.leaf,
              kind: CnCardKind.championElemental,
              isSagePack: true,
              str: 3,
              hp: 5,
              championLevel: 4,
              timing: CnEffectTiming.triggered,
              activeRows: const [2],
              effectId: CnEffectId.agileAssailant,
              description:
                  'Gatilho (Fileira II): quando um Elemental entra na sua formação, ganha +1 impulso; quando sai, ganha +1 escudo.',
              assetPath: _card('leaf_atacante_agil.jpg'),
            ),
            6: CnCard(
              id: '${p}_champ_6',
              templateId: 'leaf_praga_do_pantano',
              name: 'Praga do Pântano',
              englishName: 'Bog Blight',
              faction: CnFaction.leaf,
              kind: CnCardKind.championElemental,
              isSagePack: true,
              str: 4,
              hp: 5,
              championLevel: 6,
              timing: CnEffectTiming.daybreak,
              activeRows: const [1],
              effectId: CnEffectId.bogBlight,
              description:
                  'Amanhecer (Fileira I): mova este Elemental para o seu descarte e cause 3 de dano a um Elemental na Fileira I ou II inimiga.',
              assetPath: _card('leaf_praga_do_pantano.jpg'),
            ),
            8: CnCard(
              id: '${p}_champ_8',
              templateId: 'leaf_parente_komodo',
              name: 'Parente Komodo',
              englishName: 'Komodo Kin',
              faction: CnFaction.leaf,
              kind: CnCardKind.championElemental,
              isSagePack: true,
              str: 8,
              hp: 6,
              championLevel: 8,
              timing: CnEffectTiming.triggered,
              activeRows: const [1, 2],
              effectId: CnEffectId.komodoKin,
              description:
                  'Gatilho (Fileiras I, II): quando este Elemental derrotar um inimigo, mova 1 Elemental do seu descarte direto para a formação.',
              assetPath: _card('leaf_parente_komodo.jpg'),
            ),
          },
          basics: List.generate(
            4,
            (i) => CnCard(
              id: '${p}_basic_${i + 1}',
              templateId: 'leaf_broto',
              name: 'Broto',
              englishName: 'Sprout',
              faction: CnFaction.leaf,
              kind: CnCardKind.basicElemental,
              isSagePack: true,
              str: 2,
              hp: 2,
              description: 'Elemental Básico da Folha (FOR 2 / HP 2).',
              assetPath: _card('leaf_broto.jpg'),
            ),
          ),
          warriors: [
            CnCard(
              id: '${p}_war_1',
              templateId: 'leaf_esgrimista_de_espinhos',
              name: 'Esgrimista de Espinhos',
              englishName: 'Thorn Fencer',
              faction: CnFaction.leaf,
              kind: CnCardKind.warriorElemental,
              isSagePack: true,
              str: 2,
              hp: 4,
              timing: CnEffectTiming.daybreak,
              activeRows: const [1],
              effectId: CnEffectId.thornFencer,
              description:
                  'Amanhecer (Fileira I): adicione +1 impulso OU +1 escudo a este Elemental.',
              assetPath: _card('leaf_esgrimista_de_espinhos.jpg'),
            ),
            CnCard(
              id: '${p}_war_2',
              templateId: 'leaf_mago_das_petalas',
              name: 'Mago das Pétalas',
              englishName: 'Petal Mage',
              faction: CnFaction.leaf,
              kind: CnCardKind.warriorElemental,
              isSagePack: true,
              str: 2,
              hp: 3,
              timing: CnEffectTiming.triggered,
              activeRows: const [2],
              effectId: CnEffectId.petalMage,
              description:
                  'Gatilho (Fileira II): quando este Elemental entrar na sua Fileira II, mova 1 carta do seu descarte para a sua mão.',
              assetPath: _card('leaf_mago_das_petalas.jpg'),
            ),
            CnCard(
              id: '${p}_war_3',
              templateId: 'leaf_presas_botanicas',
              name: 'Presas Botânicas',
              englishName: 'Botanic Fangs',
              faction: CnFaction.leaf,
              kind: CnCardKind.warriorElemental,
              isSagePack: true,
              str: 3,
              hp: 4,
              timing: CnEffectTiming.triggered,
              activeRows: const [2],
              effectId: CnEffectId.botanicFangs,
              description:
                  'Gatilho (Fileira II): quando um Elemental entrar na sua formação, colete 1 ouro (+1 ouro extra se for da Folha).',
              assetPath: _card('leaf_presas_botanicas.jpg'),
            ),
          ],
          commands: [
            ...commonCommands(),
            CnCard(
              id: '${p}_charm',
              templateId: 'leaf_amuleto_da_folha',
              name: 'Amuleto da Folha',
              englishName: 'Leaf Charm',
              faction: CnFaction.leaf,
              kind: CnCardKind.instantCommand,
              isSagePack: true,
              effectId: CnEffectId.leafCharm,
              description:
                  'Instantâneo (0 AP): jogue quando um Elemental da Folha for atacado. Cause 1 de dano ao Elemental atacante.',
              assetPath: _card('leaf_amuleto_da_folha.jpg'),
            ),
            CnCard(
              id: '${p}_ritual',
              templateId: 'leaf_cancao_de_ninar_da_folha',
              name: 'Canção de Ninar da Folha',
              englishName: 'Leaf Lullaby',
              faction: CnFaction.leaf,
              kind: CnCardKind.ritualCommand,
              isSagePack: true,
              ritualMinCount: 3,
              effectId: CnEffectId.leafLullaby,
              description:
                  'Ritual (3 conectados da mesma facção): mova até 2 cartas do seu descarte para a mão se tiver pelo menos 2 Elementais Básicos na formação.',
              assetPath: _card('leaf_cancao_de_ninar_da_folha.jpg'),
            ),
          ],
        );

      case CnFaction.pebble:
        return CnSagePack(
          sage: CnCard(
            id: '${p}_sage',
            templateId: 'pebble_gravel_sabio_elemental',
            name: 'Gravel (Sábio)',
            englishName: 'Gravel',
            faction: CnFaction.pebble,
            kind: CnCardKind.sage,
            isSagePack: true,
            str: 3,
            hp: 12,
            timing: CnEffectTiming.daybreak,
            activeRows: const [1, 2, 3],
            effectId: CnEffectId.sageDaybreak3Gold,
            description: 'Amanhecer (Fileiras I, II, III): colete 3 de ouro.',
            assetPath: _card('pebble_gravel_sabio_elemental.jpg'),
          ),
          champions: {
            4: CnCard(
              id: '${p}_champ_4',
              templateId: 'pebble_tita_de_jade',
              name: 'Titã de Jade',
              englishName: 'Jade Titan',
              faction: CnFaction.pebble,
              kind: CnCardKind.championElemental,
              isSagePack: true,
              str: 3,
              hp: 5,
              championLevel: 4,
              timing: CnEffectTiming.triggered,
              activeRows: const [1],
              effectId: CnEffectId.jadeTitan,
              description:
                  'Gatilho (Fileira I): quando este Elemental causar dano atacando, adicione 1 escudo ao seu Sábio.',
              assetPath: _card('pebble_tita_de_jade.jpg'),
            ),
            6: CnCard(
              id: '${p}_champ_6',
              templateId: 'pebble_bruto_couraca_de_pedra',
              name: 'Bruto Couraça de Pedra',
              englishName: 'Boulderhide Brute',
              faction: CnFaction.pebble,
              kind: CnCardKind.championElemental,
              isSagePack: true,
              str: 6,
              hp: 6,
              championLevel: 6,
              timing: CnEffectTiming.triggered,
              activeRows: const [1, 2],
              effectId: CnEffectId.boulderhideBrute,
              description:
                  'Gatilho (Fileiras I, II): quando você adicionar qualquer quantidade de escudos a este Elemental, adicione +1 impulso a ele.',
              assetPath: _card('pebble_bruto_couraca_de_pedra.jpg'),
            ),
            8: CnCard(
              id: '${p}_champ_8',
              templateId: 'pebble_boi_vingador',
              name: 'Boi Vingador',
              englishName: 'Oxen Avenger',
              faction: CnFaction.pebble,
              kind: CnCardKind.championElemental,
              isSagePack: true,
              str: 8,
              hp: 7,
              championLevel: 8,
              timing: CnEffectTiming.triggered,
              activeRows: const [1, 2],
              effectId: CnEffectId.oxenAvenger,
              description:
                  'Gatilho (Fileiras I, II): quando um Elemental da sua formação tiver escudos removidos, cause 1 de dano a um Elemental inimigo.',
              assetPath: _card('pebble_boi_vingador.jpg'),
            ),
          },
          basics: List.generate(
            4,
            (i) => CnCard(
              id: '${p}_basic_${i + 1}',
              templateId: 'pebble_pedregulho',
              name: 'Pedregulho',
              englishName: 'Cobble',
              faction: CnFaction.pebble,
              kind: CnCardKind.basicElemental,
              isSagePack: true,
              str: 2,
              hp: 2,
              description: 'Elemental Básico do Seixo (FOR 2 / HP 2).',
              assetPath: _card('pebble_pedregulho.jpg'),
            ),
          ),
          warriors: [
            CnCard(
              id: '${p}_war_1',
              templateId: 'pebble_doninha_geo',
              name: 'Doninha Geo',
              englishName: 'Geo Weasel',
              faction: CnFaction.pebble,
              kind: CnCardKind.warriorElemental,
              isSagePack: true,
              str: 1,
              hp: 4,
              timing: CnEffectTiming.triggered,
              activeRows: const [2],
              effectId: CnEffectId.geoWeasel,
              description:
                  'Gatilho (Fileira II): quando um Elemental da sua formação for atacado, colete 1 ouro (+1 ouro extra se for de Seixo).',
              assetPath: _card('pebble_doninha_geo.jpg'),
            ),
            CnCard(
              id: '${p}_war_2',
              templateId: 'pebble_muralha_de_granito',
              name: 'Muralha de Granito',
              englishName: 'Granite Rampart',
              faction: CnFaction.pebble,
              kind: CnCardKind.warriorElemental,
              isSagePack: true,
              str: 2,
              hp: 3,
              timing: CnEffectTiming.daybreak,
              activeRows: const [1, 2],
              effectId: CnEffectId.graniteRampart,
              description:
                  'Amanhecer (Fileiras I, II): compre 1 carta se este Elemental tiver pelo menos 1 escudo.',
              assetPath: _card('pebble_muralha_de_granito.jpg'),
            ),
            CnCard(
              id: '${p}_war_3',
              templateId: 'pebble_portador_de_onix',
              name: 'Portador de Ônix',
              englishName: 'Onyx Bearer',
              faction: CnFaction.pebble,
              kind: CnCardKind.warriorElemental,
              isSagePack: true,
              str: 3,
              hp: 4,
              timing: CnEffectTiming.daybreak,
              activeRows: const [2],
              effectId: CnEffectId.onyxBearer,
              description:
                  'Amanhecer (Fileira II): adicione 1 escudo a um Elemental na sua Fileira I.',
              assetPath: _card('pebble_portador_de_onix.jpg'),
            ),
          ],
          commands: [
            ...commonCommands(),
            CnCard(
              id: '${p}_charm',
              templateId: 'pebble_amuleto_do_seixo',
              name: 'Amuleto do Seixo',
              englishName: 'Pebble Charm',
              faction: CnFaction.pebble,
              kind: CnCardKind.instantCommand,
              isSagePack: true,
              effectId: CnEffectId.pebbleCharm,
              description:
                  'Instantâneo (0 AP): jogue quando um Elemental de Seixo for atacado. Adicione 1 escudo a outro Elemental da sua formação.',
              assetPath: _card('pebble_amuleto_do_seixo.jpg'),
            ),
            CnCard(
              id: '${p}_ritual',
              templateId: 'pebble_protecao_do_seixo',
              name: 'Proteção do Seixo',
              englishName: 'Pebble Protection',
              faction: CnFaction.pebble,
              kind: CnCardKind.ritualCommand,
              isSagePack: true,
              ritualMinCount: 3,
              effectId: CnEffectId.pebbleProtection,
              description:
                  'Ritual (3 conectados da mesma facção): adicione 2 escudos a um Elemental na Fileira I ou II se tiver pelo menos 2 Básicos na formação.',
              assetPath: _card('pebble_protecao_do_seixo.jpg'),
            ),
          ],
        );

      case CnFaction.twig:
      case CnFaction.neutral:
        return CnSagePack(
          sage: CnCard(
            id: '${p}_sage',
            templateId: 'twig_cedar_sabio_elemental',
            name: 'Cedar (Sábio)',
            englishName: 'Cedar',
            faction: CnFaction.twig,
            kind: CnCardKind.sage,
            isSagePack: true,
            str: 3,
            hp: 12,
            timing: CnEffectTiming.daybreak,
            activeRows: const [1, 2, 3],
            effectId: CnEffectId.sageDaybreak3Gold,
            description: 'Amanhecer (Fileiras I, II, III): colete 3 de ouro.',
            assetPath: _card('twig_cedar_sabio_elemental.jpg'),
          ),
          champions: {
            4: CnCard(
              id: '${p}_champ_4',
              templateId: 'twig_vanguarda_vix',
              name: 'Vanguarda Vix',
              englishName: 'Vix Vanguard',
              faction: CnFaction.twig,
              kind: CnCardKind.championElemental,
              isSagePack: true,
              str: 3,
              hp: 6,
              championLevel: 4,
              timing: CnEffectTiming.daybreak,
              activeRows: const [1],
              effectId: CnEffectId.vixVanguard,
              description:
                  'Amanhecer (Fileira I): compre 1 carta se este Elemental tiver pelo menos 1 impulso.',
              assetPath: _card('twig_vanguarda_vix.jpg'),
            ),
            6: CnCard(
              id: '${p}_champ_6',
              templateId: 'twig_oco_chifrudo',
              name: 'Oco Chifrudo',
              englishName: 'Horned Hollow',
              faction: CnFaction.twig,
              kind: CnCardKind.championElemental,
              isSagePack: true,
              str: 6,
              hp: 4,
              championLevel: 6,
              timing: CnEffectTiming.triggered,
              activeRows: const [1, 2],
              effectId: CnEffectId.hornedHollow,
              description:
                  'Gatilho (Fileiras I, II): quando este Elemental derrotar um inimigo, remova todos os contadores de dano deste Elemental.',
              assetPath: _card('twig_oco_chifrudo.jpg'),
            ),
            8: CnCard(
              id: '${p}_champ_8',
              templateId: 'twig_leopardo_da_calamidade',
              name: 'Leopardo da Calamidade',
              englishName: 'Calamity Leopard',
              faction: CnFaction.twig,
              kind: CnCardKind.championElemental,
              isSagePack: true,
              str: 3,
              hp: 8,
              championLevel: 8,
              timing: CnEffectTiming.triggered,
              activeRows: const [1, 2],
              effectId: CnEffectId.calamityLeopard,
              description:
                  'Gatilho (Fileiras I, II): quando este Elemental atacar, NÃO remova os impulsos dele!',
              assetPath: _card('twig_leopardo_da_calamidade.jpg'),
            ),
          },
          basics: List.generate(
            4,
            (i) => CnCard(
              id: '${p}_basic_${i + 1}',
              templateId: 'twig_madeira',
              name: 'Madeira',
              englishName: 'Timber',
              faction: CnFaction.twig,
              kind: CnCardKind.basicElemental,
              isSagePack: true,
              str: 2,
              hp: 2,
              description: 'Elemental Básico do Galho (FOR 2 / HP 2).',
              assetPath: _card('twig_madeira.jpg'),
            ),
          ),
          warriors: [
            CnCard(
              id: '${p}_war_1',
              templateId: 'twig_escudeiro_bolota',
              name: 'Escudeiro Bolota',
              englishName: 'Acorn Squire',
              faction: CnFaction.twig,
              kind: CnCardKind.warriorElemental,
              isSagePack: true,
              str: 2,
              hp: 3,
              timing: CnEffectTiming.triggered,
              activeRows: const [1, 2],
              effectId: CnEffectId.acornSquire,
              description:
                  'Gatilho (Fileiras I, II): quando este Elemental atacar, colete ouro igual à FOR dele.',
              assetPath: _card('twig_escudeiro_bolota.jpg'),
            ),
            CnCard(
              id: '${p}_war_2',
              templateId: 'twig_espinho_dorsal',
              name: 'Espinho Dorsal',
              englishName: 'Quill Thornback',
              faction: CnFaction.twig,
              kind: CnCardKind.warriorElemental,
              isSagePack: true,
              str: 3,
              hp: 4,
              timing: CnEffectTiming.triggered,
              activeRows: const [1],
              effectId: CnEffectId.quillThornback,
              description:
                  'Gatilho (Fileira I): quando outro Elemental de Galho realizar um ataque à distância, adicione +1 impulso a este Elemental.',
              assetPath: _card('twig_espinho_dorsal.jpg'),
            ),
            CnCard(
              id: '${p}_war_3',
              templateId: 'twig_lenhador_sonolento',
              name: 'Lenhador Sonolento',
              englishName: 'Slumber Jack',
              faction: CnFaction.twig,
              kind: CnCardKind.warriorElemental,
              isSagePack: true,
              str: 1,
              hp: 4,
              timing: CnEffectTiming.daybreak,
              activeRows: const [2],
              effectId: CnEffectId.slumberJack,
              description:
                  'Amanhecer (Fileira II): adicione +1 impulso a um Elemental na sua Fileira I.',
              assetPath: _card('twig_lenhador_sonolento.jpg'),
            ),
          ],
          commands: [
            ...commonCommands(),
            CnCard(
              id: '${p}_charm',
              templateId: 'twig_amuleto_de_galho',
              name: 'Amuleto de Galho',
              englishName: 'Twig Charm',
              faction: CnFaction.twig,
              kind: CnCardKind.instantCommand,
              isSagePack: true,
              effectId: CnEffectId.twigCharm,
              description:
                  'Instantâneo (0 AP): jogue quando um Elemental de Galho for atacado. Adicione +1 impulso a outro Elemental da sua formação.',
              assetPath: _card('twig_amuleto_de_galho.jpg'),
            ),
            CnCard(
              id: '${p}_ritual',
              templateId: 'twig_tradicao_do_galho',
              name: 'Tradição do Galho',
              englishName: 'Twig Tradition',
              faction: CnFaction.twig,
              kind: CnCardKind.ritualCommand,
              isSagePack: true,
              ritualMinCount: 3,
              effectId: CnEffectId.twigTradition,
              description:
                  'Ritual (3 conectados da mesma facção): adicione 2 impulsos a um Elemental na Fileira I se tiver pelo menos 2 Básicos na formação.',
              assetPath: _card('twig_tradicao_do_galho.jpg'),
            ),
          ],
        );
    }
  }

  /// Baralho do Mercado de Comandos (85 cartas exatas conforme a pasta `comandos elementais`).
  static List<CnCard> buildCommandMarketDeck() {
    final deck = <CnCard>[];
    void addCopies(int count, CnCard template) {
      for (int i = 1; i <= count; i++) {
        deck.add(template.withInstanceId('${template.templateId}_$i'));
      }
    }

    addCopies(
      3,
      CnCard(
        id: 'cmd_barreira_a_distancia',
        templateId: 'cmd_barreira_a_distancia',
        name: 'Barreira à Distância',
        englishName: 'Ranged Barrier',
        faction: CnFaction.neutral,
        kind: CnCardKind.instantCommand,
        cost: 3,
        effectId: CnEffectId.rangedBarrier,
        description:
            'Instantâneo (0 AP): jogue ao sofrer um ataque à distância. Reduza o dano em 2.',
        assetPath: _card('cmd_barreira_a_distancia.jpg'),
      ),
    );
    addCopies(
      1,
      CnCard(
        id: 'cmd_barreira_estatica',
        templateId: 'cmd_barreira_estatica',
        name: 'Barreira Estática',
        englishName: 'Static Barrier',
        faction: CnFaction.neutral,
        kind: CnCardKind.instantCommand,
        cost: 5,
        effectId: CnEffectId.staticBarrier,
        description:
            'Instantâneo (0 AP): jogue quando um Elemental seu for atacado. Descarte 1 carta da mão e reduza o dano em 3.',
        assetPath: _card('cmd_barreira_estatica.jpg'),
      ),
    );
    addCopies(
      1,
      CnCard(
        id: 'cmd_chicote_perfurante',
        templateId: 'cmd_chicote_perfurante',
        name: 'Chicote Perfurante',
        englishName: 'Piercing Lash',
        faction: CnFaction.neutral,
        kind: CnCardKind.instantCommand,
        cost: 3,
        effectId: CnEffectId.piercingLash,
        description:
            'Instantâneo (0 AP): jogue quando um Elemental entrar na Fileira I inimiga. Roube 1 impulso ou 1 escudo dele para sua Fileira I.',
        assetPath: _card('cmd_chicote_perfurante.jpg'),
      ),
    );
    addCopies(
      2,
      CnCard(
        id: 'cmd_cometa_divino',
        templateId: 'cmd_cometa_divino',
        name: 'Cometa Divino',
        englishName: 'Divine Comet',
        faction: CnFaction.neutral,
        kind: CnCardKind.ritualCommand,
        cost: 6,
        ritualMinCount: 4,
        effectId: CnEffectId.divineComet,
        description:
            'Ritual (4 conectados): cause 4 de dano a um Elemental na Fileira III do oponente.',
        assetPath: _card('cmd_cometa_divino.jpg'),
      ),
    );
    addCopies(
      4,
      CnCard(
        id: 'cmd_defesa_natural',
        templateId: 'cmd_defesa_natural',
        name: 'Defesa Natural',
        englishName: 'Natural Defense',
        faction: CnFaction.neutral,
        kind: CnCardKind.instantCommand,
        cost: 3,
        effectId: CnEffectId.naturalDefense,
        description:
            'Instantâneo (0 AP): jogue quando um Elemental seu for atacado. Reduza o dano em 1.',
        assetPath: _card('cmd_defesa_natural.jpg'),
      ),
    );
    addCopies(
      2,
      CnCard(
        id: 'cmd_deleite_divino',
        templateId: 'cmd_deleite_divino',
        name: 'Deleite Divino',
        englishName: 'Divine Delight',
        faction: CnFaction.neutral,
        kind: CnCardKind.ritualCommand,
        cost: 3,
        ritualMinCount: 3,
        effectId: CnEffectId.divineDelight,
        description: 'Ritual (3 conectados): colete 6 de ouro.',
        assetPath: _card('cmd_deleite_divino.jpg'),
      ),
    );
    addCopies(
      4,
      CnCard(
        id: 'cmd_disparo_guardiao',
        templateId: 'cmd_disparo_guardiao',
        name: 'Disparo Guardião',
        englishName: 'Guardian Shot',
        faction: CnFaction.neutral,
        kind: CnCardKind.attackRanged,
        cost: 3,
        activeRows: const [1, 2],
        rangeDistance: 2,
        effectId: CnEffectId.guardianShot,
        description:
            'Ataque à Distância (2 fileiras): cause dano = FOR, depois adicione 1 escudo ao atacante.',
        assetPath: _card('cmd_disparo_guardiao.jpg'),
      ),
    );
    addCopies(
      1,
      CnCard(
        id: 'cmd_elixir_de_energia',
        templateId: 'cmd_elixir_de_energia',
        name: 'Elixir de Energia',
        englishName: 'Energy Elixir',
        faction: CnFaction.neutral,
        kind: CnCardKind.instantCommand,
        cost: 3,
        effectId: CnEffectId.energyElixir,
        description:
            'Instantâneo (0 AP): jogue quando um Elemental entrar na sua formação. Adicione +1 impulso e +1 escudo a ele.',
        assetPath: _card('cmd_elixir_de_energia.jpg'),
      ),
    );
    addCopies(
      2,
      CnCard(
        id: 'cmd_encantamento_elemental',
        templateId: 'cmd_encantamento_elemental',
        name: 'Encantamento Elemental',
        englishName: 'Elemental Incantation',
        faction: CnFaction.neutral,
        kind: CnCardKind.utilityCommand,
        cost: 5,
        effectId: CnEffectId.elementalIncantation,
        description:
            'Utilidade: descarte 3 cartas da mão. Escolha até 6 Elementais inimigos e cause 1 de dano a cada um.',
        assetPath: _card('cmd_encantamento_elemental.jpg'),
      ),
    );
    addCopies(
      3,
      CnCard(
        id: 'cmd_escudo_corpo_a_corpo',
        templateId: 'cmd_escudo_corpo_a_corpo',
        name: 'Escudo Corpo a Corpo',
        englishName: 'Melee Shield',
        faction: CnFaction.neutral,
        kind: CnCardKind.instantCommand,
        cost: 3,
        effectId: CnEffectId.meleeShield,
        description:
            'Instantâneo (0 AP): jogue ao sofrer ataque Corpo a Corpo. Reduza o dano em 2.',
        assetPath: _card('cmd_escudo_corpo_a_corpo.jpg'),
      ),
    );
    addCopies(
      2,
      CnCard(
        id: 'cmd_estrelas_astrais',
        templateId: 'cmd_estrelas_astrais',
        name: 'Estrelas Astrais',
        englishName: 'Astral Stars',
        faction: CnFaction.neutral,
        kind: CnCardKind.ritualCommand,
        cost: 5,
        ritualMinCount: 4,
        effectId: CnEffectId.astralStars,
        description:
            'Ritual (4 conectados): escolha até 6 Elementais na formação inimiga e cause 1 de dano a cada um.',
        assetPath: _card('cmd_estrelas_astrais.jpg'),
      ),
    );
    addCopies(
      3,
      CnCard(
        id: 'cmd_explosao_de_projetil',
        templateId: 'cmd_explosao_de_projetil',
        name: 'Explosão de Projétil',
        englishName: 'Projectile Blast',
        faction: CnFaction.neutral,
        kind: CnCardKind.attackRanged,
        cost: 2,
        activeRows: const [1, 2],
        rangeDistance: 2,
        effectId: CnEffectId.projectileBlast,
        description:
            'Ataque à Distância (2 fileiras): cause dano igual à FOR do atacante a um Elemental a 2 fileiras.',
        assetPath: _card('cmd_explosao_de_projetil.jpg'),
      ),
    );
    addCopies(
      3,
      CnCard(
        id: 'cmd_flecha_meteoro',
        templateId: 'cmd_flecha_meteoro',
        name: 'Flecha Meteoro',
        englishName: 'Meteor Arrow',
        faction: CnFaction.neutral,
        kind: CnCardKind.attackRanged,
        cost: 7,
        activeRows: const [1, 2],
        rangeDistance: 2,
        effectId: CnEffectId.meteorArrow,
        description:
            'Ataque à Distância (2 fileiras): cause dano = FOR. Se o dano não for reduzido, cause 1 de dano a todos os outros inimigos da mesma facção.',
        assetPath: _card('cmd_flecha_meteoro.jpg'),
      ),
    );
    addCopies(
      1,
      CnCard(
        id: 'cmd_floracao_fumegante',
        templateId: 'cmd_floracao_fumegante',
        name: 'Explosão Fumegante',
        englishName: 'Smoking Boom',
        faction: CnFaction.neutral,
        kind: CnCardKind.attackRanged,
        cost: 9,
        activeRows: const [1, 2],
        rangeDistance: 0,
        effectId: CnEffectId.smokingBoom,
        description:
            'Ataque à Distância (Sábio em Fileira I ou II): use seu Sábio para causar dano = FOR do Sábio a até 3 inimigos nas Fileiras I e II.',
        assetPath: _card('cmd_floracao_fumegante.jpg'),
      ),
    );
    addCopies(
      4,
      CnCard(
        id: 'cmd_foice_do_eclipse',
        templateId: 'cmd_foice_do_eclipse',
        name: 'Foice do Eclipse',
        englishName: 'Eclipse Scythe',
        faction: CnFaction.neutral,
        kind: CnCardKind.attackMelee,
        cost: 3,
        activeRows: const [1],
        rangeDistance: 1,
        effectId: CnEffectId.eclipseScythe,
        description:
            'Ataque Corpo a Corpo: cause dano = FOR à Fileira I inimiga, depois adicione +1 impulso a um Elemental conectado.',
        assetPath: _card('cmd_foice_do_eclipse.jpg'),
      ),
    );
    addCopies(
      1,
      CnCard(
        id: 'cmd_fortitude_da_faccao',
        templateId: 'cmd_fortitude_da_faccao',
        name: 'Fortitude da Facção',
        englishName: 'Faction Fortitude',
        faction: CnFaction.neutral,
        kind: CnCardKind.instantCommand,
        cost: 5,
        effectId: CnEffectId.factionFortitude,
        description:
            'Instantâneo (0 AP): jogue quando for atacado. Reduza o dano pelo número de facções diferentes na sua formação.',
        assetPath: _card('cmd_fortitude_da_faccao.jpg'),
      ),
    );
    addCopies(
      2,
      CnCard(
        id: 'cmd_fragmento_nulo',
        templateId: 'cmd_fragmento_nulo',
        name: 'Fragmento Nulo',
        englishName: 'Null Shard',
        faction: CnFaction.neutral,
        kind: CnCardKind.instantCommand,
        cost: 5,
        effectId: CnEffectId.nullShard,
        description:
            'Instantâneo (0 AP): jogue quando o oponente jogar um Instantâneo. Esse Instantâneo é removido do jogo após o uso.',
        assetPath: _card('cmd_fragmento_nulo.jpg'),
      ),
    );
    addCopies(
      3,
      CnCard(
        id: 'cmd_frenesi_da_previsao',
        templateId: 'cmd_frenesi_da_previsao',
        name: 'Frenesi da Previsão',
        englishName: 'Farsight Frenzy',
        faction: CnFaction.neutral,
        kind: CnCardKind.attackRanged,
        cost: 3,
        activeRows: const [1, 2, 3],
        rangeDistance: 3,
        effectId: CnEffectId.farsightFrenzy,
        description:
            'Ataque à Distância (3 fileiras): cause dano = FOR − 1 a um Elemental a 3 fileiras de distância (I→III, II→II, III→I).',
        assetPath: _card('cmd_frenesi_da_previsao.jpg'),
      ),
    );
    addCopies(
      3,
      CnCard(
        id: 'cmd_furia_focada',
        templateId: 'cmd_furia_focada',
        name: 'Fúria Focada',
        englishName: 'Focused Fury',
        faction: CnFaction.neutral,
        kind: CnCardKind.attackMelee,
        cost: 2,
        activeRows: const [1],
        rangeDistance: 1,
        effectId: CnEffectId.focusedFury,
        description:
            'Ataque Corpo a Corpo: cause dano = FOR − 1 à Fileira I inimiga. Remova todos os escudos do atacante para somar +1 FOR por escudo removido.',
        assetPath: _card('cmd_furia_focada.jpg'),
      ),
    );
    addCopies(
      1,
      CnCard(
        id: 'cmd_golpe_cruzado',
        templateId: 'cmd_golpe_cruzado',
        name: 'Golpe Cruzado',
        englishName: 'Crusader Strike',
        faction: CnFaction.neutral,
        kind: CnCardKind.attackMelee,
        cost: 7,
        activeRows: const [1],
        rangeDistance: 1,
        effectId: CnEffectId.crusaderStrike,
        description:
            'Ataque Corpo a Corpo: cause dano = FOR + 1 para cada outro Elemental da mesma facção na sua formação.',
        assetPath: _card('cmd_golpe_cruzado.jpg'),
      ),
    );
    addCopies(
      2,
      CnCard(
        id: 'cmd_golpe_da_unidade',
        templateId: 'cmd_golpe_da_unidade',
        name: 'Golpe da Unidade',
        englishName: 'Unity Strike',
        faction: CnFaction.neutral,
        kind: CnCardKind.utilityCommand,
        cost: 6,
        effectId: CnEffectId.unityStrike,
        description:
            'Utilidade: cause dano igual ao nº de facções diferentes na sua formação a um Elemental na Fileira I inimiga.',
        assetPath: _card('cmd_golpe_da_unidade.jpg'),
      ),
    );
    addCopies(
      2,
      CnCard(
        id: 'cmd_golpe_de_eter_magico',
        templateId: 'cmd_golpe_de_eter_magico',
        name: 'Golpe de Éter Mágico',
        englishName: 'Magic Ether Strike',
        faction: CnFaction.neutral,
        kind: CnCardKind.attackRanged,
        cost: 5,
        activeRows: const [1],
        rangeDistance: 0,
        effectId: CnEffectId.magicEtherStrike,
        description:
            'Ataque à Distância (Fileira I): cause dano = FOR − 1 a QUALQUER Elemental na formação inimiga.',
        assetPath: _card('cmd_golpe_de_eter_magico.jpg'),
      ),
    );
    addCopies(
      2,
      CnCard(
        id: 'cmd_golpe_duplo_distante',
        templateId: 'cmd_golpe_duplo_distante',
        name: 'Golpe Duplo Distante',
        englishName: 'Distant Double Strike',
        faction: CnFaction.neutral,
        kind: CnCardKind.attackRanged,
        cost: 3,
        activeRows: const [1, 2],
        rangeDistance: 0,
        effectId: CnEffectId.distantDoubleStrike,
        description:
            'Ataque à Distância (Fileiras I, II): escolha até 2 Elementais na Fileira II inimiga e cause FOR − 2 a cada um.',
        assetPath: _card('cmd_golpe_duplo_distante.jpg'),
      ),
    );
    addCopies(
      2,
      CnCard(
        id: 'cmd_golpe_primitivo',
        templateId: 'cmd_golpe_primitivo',
        name: 'Golpe Primitivo',
        englishName: 'Primitive Strike',
        faction: CnFaction.neutral,
        kind: CnCardKind.attackRanged,
        cost: 3,
        activeRows: const [1, 2],
        rangeDistance: 2,
        effectId: CnEffectId.primitiveStrike,
        description:
            'Ataque à Distância (2 fileiras): cause dano = FOR (+1 se o atacante for Elemental Básico).',
        assetPath: _card('cmd_golpe_primitivo.jpg'),
      ),
    );
    addCopies(
      4,
      CnCard(
        id: 'cmd_impacto_reforcado',
        templateId: 'cmd_impacto_reforcado',
        name: 'Impacto Reforçado',
        englishName: 'Reinforced Impact',
        faction: CnFaction.neutral,
        kind: CnCardKind.attackMelee,
        cost: 2,
        activeRows: const [1],
        rangeDistance: 1,
        effectId: CnEffectId.reinforcedImpact,
        description:
            'Ataque Corpo a Corpo: cause dano = FOR − 1 à Fileira I inimiga e adicione 2 escudos ao atacante.',
        assetPath: _card('cmd_impacto_reforcado.jpg'),
      ),
    );
    addCopies(
      3,
      CnCard(
        id: 'cmd_ira_da_natureza',
        templateId: 'cmd_ira_da_natureza',
        name: 'Ira da Natureza',
        englishName: "Nature's Wrath",
        faction: CnFaction.neutral,
        kind: CnCardKind.attackMelee,
        cost: 2,
        activeRows: const [1],
        rangeDistance: 1,
        effectId: CnEffectId.naturesWrath,
        description:
            'Ataque Corpo a Corpo: cause dano = FOR (+2 se o atacante for Elemental Básico) à Fileira I inimiga.',
        assetPath: _card('cmd_ira_da_natureza.jpg'),
      ),
    );
    addCopies(
      4,
      CnCard(
        id: 'cmd_lamina_sombria',
        templateId: 'cmd_lamina_sombria',
        name: 'Lâmina Sombria',
        englishName: 'Grim Blade',
        faction: CnFaction.neutral,
        kind: CnCardKind.attackMelee,
        cost: 3,
        activeRows: const [1],
        rangeDistance: 1,
        effectId: CnEffectId.grimBlade,
        description:
            'Ataque Corpo a Corpo: cause dano = FOR (+2 se o atacante realizou um Ritual neste turno).',
        assetPath: _card('cmd_lamina_sombria.jpg'),
      ),
    );
    addCopies(
      1,
      CnCard(
        id: 'cmd_manuscrito_mistico',
        templateId: 'cmd_manuscrito_mistico',
        name: 'Manuscrito Místico',
        englishName: 'Mystic Manuscript',
        faction: CnFaction.neutral,
        kind: CnCardKind.attackMelee,
        cost: 5,
        activeRows: const [1],
        rangeDistance: 1,
        effectId: CnEffectId.mysticManuscript,
        description:
            'Ataque Corpo a Corpo (Sábio na Fileira I): use seu Sábio para causar dano igual ao seu Nível atual à Fileira I inimiga.',
        assetPath: _card('cmd_manuscrito_mistico.jpg'),
      ),
    );
    addCopies(
      2,
      CnCard(
        id: 'cmd_obliterar',
        templateId: 'cmd_obliterar',
        name: 'Obliterar',
        englishName: 'Obliterate',
        faction: CnFaction.neutral,
        kind: CnCardKind.utilityCommand,
        cost: 5,
        effectId: CnEffectId.obliterate,
        description:
            'Utilidade: remova todos os impulsos e escudos de um Elemental inimigo e cause 2 de dano a ele.',
        assetPath: _card('cmd_obliterar.jpg'),
      ),
    );
    addCopies(
      2,
      CnCard(
        id: 'cmd_olho_fortalecedor',
        templateId: 'cmd_olho_fortalecedor',
        name: 'Olho Fortalecedor',
        englishName: 'Empowering Eye',
        faction: CnFaction.neutral,
        kind: CnCardKind.ritualCommand,
        cost: 4,
        ritualMinCount: 3,
        effectId: CnEffectId.empoweringEye,
        description:
            'Ritual (3 conectados): adicione 3 impulsos a um Elemental da sua formação que NÃO foi usado no ritual.',
        assetPath: _card('cmd_olho_fortalecedor.jpg'),
      ),
    );
    addCopies(
      1,
      CnCard(
        id: 'cmd_pelucia_protetora',
        templateId: 'cmd_pelucia_protetora',
        name: 'Pelúcia Protetora',
        englishName: 'Protective Plush',
        faction: CnFaction.neutral,
        kind: CnCardKind.instantCommand,
        cost: 5,
        effectId: CnEffectId.protectivePlush,
        description:
            'Instantâneo (0 AP): jogue quando for atacado. Reduza o dano a 0 e remova esta carta do jogo.',
        assetPath: _card('cmd_pelucia_protetora.jpg'),
      ),
    );
    addCopies(
      2,
      CnCard(
        id: 'cmd_portal_desconhecido',
        templateId: 'cmd_portal_desconhecido',
        name: 'Portal Desconhecido',
        englishName: 'Unknown Gateway',
        faction: CnFaction.neutral,
        kind: CnCardKind.ritualCommand,
        cost: 4,
        ritualMinCount: 3,
        effectId: CnEffectId.unknownGateway,
        description:
            'Ritual (3 conectados): escolha um baralho de Mercado, revele a carta do topo e adicione à sua mão.',
        assetPath: _card('cmd_portal_desconhecido.jpg'),
      ),
    );
    addCopies(
      1,
      CnCard(
        id: 'cmd_raio_arcano',
        templateId: 'cmd_raio_arcano',
        name: 'Raio Arcano',
        englishName: 'Arcane Bolt',
        faction: CnFaction.neutral,
        kind: CnCardKind.attackRanged,
        cost: 7,
        activeRows: const [1, 2],
        rangeDistance: 2,
        effectId: CnEffectId.arcaneBolt,
        description:
            'Ataque à Distância (Sábio em I ou II): use seu Sábio para causar FOR + 3 de dano a um inimigo a 2 fileiras.',
        assetPath: _card('cmd_raio_arcano.jpg'),
      ),
    );
    addCopies(
      2,
      CnCard(
        id: 'cmd_remedio_magico',
        templateId: 'cmd_remedio_magico',
        name: 'Remédio Mágico',
        englishName: 'Magic Remedy',
        faction: CnFaction.neutral,
        kind: CnCardKind.ritualCommand,
        cost: 3,
        ritualMinCount: 3,
        effectId: CnEffectId.magicRemedy,
        description:
            'Ritual (3 conectados): remova até 3 contadores de dano de um Elemental da sua formação.',
        assetPath: _card('cmd_remedio_magico.jpg'),
      ),
    );
    addCopies(
      2,
      CnCard(
        id: 'cmd_ritual_de_poder',
        templateId: 'cmd_ritual_de_poder',
        name: 'Ritual de Poder',
        englishName: 'Power Ritual',
        faction: CnFaction.neutral,
        kind: CnCardKind.ritualCommand,
        cost: 4,
        ritualMinCount: 4,
        effectId: CnEffectId.powerRitual,
        description:
            'Ritual (4 conectados): adicione +1 impulso a cada Elemental usado para realizar este ritual.',
        assetPath: _card('cmd_ritual_de_poder.jpg'),
      ),
    );
    addCopies(
      2,
      CnCard(
        id: 'cmd_ritual_de_protecao',
        templateId: 'cmd_ritual_de_protecao',
        name: 'Ritual de Proteção',
        englishName: 'Protection Ritual',
        faction: CnFaction.neutral,
        kind: CnCardKind.ritualCommand,
        cost: 4,
        ritualMinCount: 3,
        effectId: CnEffectId.protectionRitual,
        description:
            'Ritual (3 conectados): adicione +1 escudo a cada Elemental usado para realizar este ritual.',
        assetPath: _card('cmd_ritual_de_protecao.jpg'),
      ),
    );
    addCopies(
      1,
      CnCard(
        id: 'cmd_tabua_proibida',
        templateId: 'cmd_tabua_proibida',
        name: 'Tábua Proibida',
        englishName: 'Forbidden Tablet',
        faction: CnFaction.neutral,
        kind: CnCardKind.attackMelee,
        cost: 5,
        activeRows: const [1],
        rangeDistance: 1,
        effectId: CnEffectId.forbiddenTablet,
        description:
            'Ataque Corpo a Corpo (Sábio na Fileira I): use seu Sábio para causar FOR + 4 de dano à Fileira I inimiga.',
        assetPath: _card('cmd_tabua_proibida.jpg'),
      ),
    );
    addCopies(
      2,
      CnCard(
        id: 'cmd_troca_da_natureza',
        templateId: 'cmd_troca_da_natureza',
        name: 'Troca da Natureza',
        englishName: 'Exchange of Nature',
        faction: CnFaction.neutral,
        kind: CnCardKind.utilityCommand,
        cost: 2,
        effectId: CnEffectId.exchangeOfNature,
        description:
            'Utilidade: troque a posição de um Elemental da sua Fileira I com um da sua Fileira III.',
        assetPath: _card('cmd_troca_da_natureza.jpg'),
      ),
    );
    addCopies(
      2,
      CnCard(
        id: 'cmd_troca_elemental',
        templateId: 'cmd_troca_elemental',
        name: 'Troca Elemental',
        englishName: 'Elemental Swap',
        faction: CnFaction.neutral,
        kind: CnCardKind.utilityCommand,
        cost: 2,
        effectId: CnEffectId.elementalSwap,
        description:
            'Utilidade: troque a posição de um Elemental da Fileira I inimiga com um da Fileira II inimiga.',
        assetPath: _card('cmd_troca_elemental.jpg'),
      ),
    );

    return deck;
  }

  /// Baralho do Mercado de Elementais (57 cartas exatas correspondentes à pasta `mercado de elementais`).
  static List<CnCard> buildElementalMarketDeck() {
    final deck = <CnCard>[];
    void addCopies(int count, CnCard template) {
      for (int i = 1; i <= count; i++) {
        deck.add(template.withInstanceId('${template.templateId}_$i'));
      }
    }

    // Básicos do Mercado (8 pares = 16 cartas)
    addCopies(
      2,
      CnCard(
        id: 'elm_bruce',
        templateId: 'elm_bruce',
        name: 'Bruce',
        englishName: 'Bruce',
        faction: CnFaction.twig,
        kind: CnCardKind.basicElemental,
        cost: 2,
        str: 3,
        hp: 3,
        description: 'Elemental Básico do Galho (FOR 3 / HP 3).',
        assetPath: _card('elm_bruce.jpg'),
      ),
    );
    addCopies(
      2,
      CnCard(
        id: 'elm_cogumelo',
        templateId: 'elm_cogumelo',
        name: 'Cogumelo',
        englishName: 'Mush',
        faction: CnFaction.leaf,
        kind: CnCardKind.basicElemental,
        cost: 1,
        str: 1,
        hp: 3,
        description: 'Elemental Básico da Folha (FOR 1 / HP 3).',
        assetPath: _card('elm_cogumelo.jpg'),
      ),
    );
    addCopies(
      2,
      CnCard(
        id: 'elm_herbert',
        templateId: 'elm_herbert',
        name: 'Herbert',
        englishName: 'Herbert',
        faction: CnFaction.leaf,
        kind: CnCardKind.basicElemental,
        cost: 2,
        str: 3,
        hp: 3,
        description: 'Elemental Básico da Folha (FOR 3 / HP 3).',
        assetPath: _card('elm_herbert.jpg'),
      ),
    );
    addCopies(
      2,
      CnCard(
        id: 'elm_orvalho',
        templateId: 'elm_orvalho',
        name: 'Orvalho',
        englishName: 'Dewy',
        faction: CnFaction.droplet,
        kind: CnCardKind.basicElemental,
        cost: 2,
        str: 3,
        hp: 3,
        description: 'Elemental Básico da Gota (FOR 3 / HP 3).',
        assetPath: _card('elm_orvalho.jpg'),
      ),
    );
    addCopies(
      2,
      CnCard(
        id: 'elm_rocco',
        templateId: 'elm_rocco',
        name: 'Rocco',
        englishName: 'Rocco',
        faction: CnFaction.pebble,
        kind: CnCardKind.basicElemental,
        cost: 2,
        str: 3,
        hp: 3,
        description: 'Elemental Básico do Seixo (FOR 3 / HP 3).',
        assetPath: _card('elm_rocco.jpg'),
      ),
    );
    addCopies(
      2,
      CnCard(
        id: 'elm_salgueiro',
        templateId: 'elm_salgueiro',
        name: 'Salgueiro',
        englishName: 'Willow',
        faction: CnFaction.twig,
        kind: CnCardKind.basicElemental,
        cost: 1,
        str: 1,
        hp: 3,
        description: 'Elemental Básico do Galho (FOR 1 / HP 3).',
        assetPath: _card('elm_salgueiro.jpg'),
      ),
    );
    addCopies(
      2,
      CnCard(
        id: 'elm_silex',
        templateId: 'elm_silex',
        name: 'Sílex',
        englishName: 'Flint',
        faction: CnFaction.pebble,
        kind: CnCardKind.basicElemental,
        cost: 1,
        str: 1,
        hp: 3,
        description: 'Elemental Básico do Seixo (FOR 1 / HP 3).',
        assetPath: _card('elm_silex.jpg'),
      ),
    );
    addCopies(
      2,
      CnCard(
        id: 'elm_wade',
        templateId: 'elm_wade',
        name: 'Wade',
        englishName: 'Wade',
        faction: CnFaction.droplet,
        kind: CnCardKind.basicElemental,
        cost: 1,
        str: 1,
        hp: 3,
        description: 'Elemental Básico da Gota (FOR 1 / HP 3).',
        assetPath: _card('elm_wade.jpg'),
      ),
    );

    // 41 Guerreiros Elementais do Mercado
    final warriors = <CnCard>[
      CnCard(
        id: 'elm_acrobata_do_terreno',
        templateId: 'elm_acrobata_do_terreno',
        name: 'Acrobata do Terreno',
        englishName: 'Terrain Tumbler',
        faction: CnFaction.pebble,
        kind: CnCardKind.warriorElemental,
        cost: 5,
        str: 2,
        hp: 6,
        timing: CnEffectTiming.triggered,
        activeRows: const [2],
        effectId: CnEffectId.terrainTumbler,
        description:
            'Gatilho (Fileira II): quando um Elemental da sua Fileira I fosse sofrer dano, este Elemental pode receber o dano no lugar.',
        assetPath: _card('elm_acrobata_do_terreno.jpg'),
      ),
      CnCard(
        id: 'elm_alpaca_gargalhante',
        templateId: 'elm_alpaca_gargalhante',
        name: 'Garra Gargalhante',
        englishName: 'Cackle Ripclaw',
        faction: CnFaction.pebble,
        kind: CnCardKind.warriorElemental,
        cost: 4,
        str: 2,
        hp: 4,
        timing: CnEffectTiming.triggered,
        activeRows: const [1],
        effectId: CnEffectId.cackleRipclaw,
        description:
            'Gatilho (Fileira I): quando um Elemental da sua formação sofrer ataque à distância, reduza o dano em 2.',
        assetPath: _card('elm_alpaca_gargalhante.jpg'),
      ),
      CnCard(
        id: 'elm_arauto_zumbidor',
        templateId: 'elm_arauto_zumbidor',
        name: 'Arauto Zumbidor',
        englishName: 'Humming Herald',
        faction: CnFaction.leaf,
        kind: CnCardKind.warriorElemental,
        cost: 5,
        str: 4,
        hp: 3,
        timing: CnEffectTiming.triggered,
        activeRows: const [2],
        effectId: CnEffectId.hummingHerald,
        description:
            'Gatilho (Fileira II): quando um Elemental entrar na sua formação, adicione +1 impulso a um Elemental na sua Fileira I.',
        assetPath: _card('elm_arauto_zumbidor.jpg'),
      ),
      CnCard(
        id: 'elm_basilisco_aquatico',
        templateId: 'elm_basilisco_aquatico',
        name: 'Basilisco Aquático',
        englishName: 'Splash Basilisk',
        faction: CnFaction.droplet,
        kind: CnCardKind.warriorElemental,
        cost: 5,
        str: 3,
        hp: 5,
        timing: CnEffectTiming.triggered,
        activeRows: const [1],
        effectId: CnEffectId.splashBasilisk,
        description:
            'Gatilho (Fileira I): quando um Elemental entrar na sua Fileira II, adicione +1 escudo a ele.',
        assetPath: _card('elm_basilisco_aquatico.jpg'),
      ),
      CnCard(
        id: 'elm_batedor_da_floresta',
        templateId: 'elm_batedor_da_floresta',
        name: 'Batedor da Floresta',
        englishName: 'Forage Thumper',
        faction: CnFaction.leaf,
        kind: CnCardKind.warriorElemental,
        cost: 5,
        str: 2,
        hp: 5,
        timing: CnEffectTiming.daybreak,
        activeRows: const [1, 2],
        effectId: CnEffectId.forageThumper,
        description:
            'Amanhecer (Fileiras I, II): descarte até 3 cartas da mão e cause dano igual às cartas descartadas à Fileira I inimiga.',
        assetPath: _card('elm_batedor_da_floresta.jpg'),
      ),
      CnCard(
        id: 'elm_berserker_de_bambu',
        templateId: 'elm_berserker_de_bambu',
        name: 'Berserker de Bambu',
        englishName: 'Bamboo Berserker',
        faction: CnFaction.leaf,
        kind: CnCardKind.warriorElemental,
        cost: 9,
        str: 6,
        hp: 6,
        timing: CnEffectTiming.daybreak,
        activeRows: const [1, 2],
        effectId: CnEffectId.bambooBerserker,
        description:
            'Amanhecer (Fileiras I, II): mova até 3 cartas do seu descarte para a sua mão.',
        assetPath: _card('elm_berserker_de_bambu.jpg'),
      ),
      CnCard(
        id: 'elm_besouro_do_arbusto',
        templateId: 'elm_besouro_do_arbusto',
        name: 'Besouro do Arbusto',
        englishName: 'Shrub Beetle',
        faction: CnFaction.leaf,
        kind: CnCardKind.warriorElemental,
        cost: 3,
        str: 1,
        hp: 4,
        timing: CnEffectTiming.triggered,
        activeRows: const [1],
        effectId: CnEffectId.shrubBeetle,
        description:
            'Gatilho (Fileira I): quando um Elemental sair da sua formação, adicione +1 impulso e +1 escudo a este Elemental.',
        assetPath: _card('elm_besouro_do_arbusto.jpg'),
      ),
      CnCard(
        id: 'elm_bico_de_madeira',
        templateId: 'elm_bico_de_madeira',
        name: 'Bico de Madeira',
        englishName: 'Wood Beak',
        faction: CnFaction.twig,
        kind: CnCardKind.warriorElemental,
        cost: 4,
        str: 2,
        hp: 4,
        timing: CnEffectTiming.triggered,
        activeRows: const [1, 2, 3],
        effectId: CnEffectId.woodBeak,
        description:
            'Gatilho (Fileiras I, II, III): quando usar este Elemental em um ritual, adicione +3 impulsos a ele.',
        assetPath: _card('elm_bico_de_madeira.jpg'),
      ),
      CnCard(
        id: 'elm_bufao_da_selva',
        templateId: 'elm_bufao_da_selva',
        name: 'Bufão da Selva',
        englishName: 'Jungle Jester',
        faction: CnFaction.leaf,
        kind: CnCardKind.warriorElemental,
        cost: 6,
        str: 4,
        hp: 4,
        timing: CnEffectTiming.triggered,
        activeRows: const [2],
        effectId: CnEffectId.jungleJester,
        description:
            'Gatilho (Fileira II): quando um Elemental conectado sair da sua formação, adicione +3 impulsos a este Elemental.',
        assetPath: _card('elm_bufao_da_selva.jpg'),
      ),
      CnCard(
        id: 'elm_cacador_de_moedas',
        templateId: 'elm_cacador_de_moedas',
        name: 'Caçador de Moedas',
        englishName: 'Coin Hunter',
        faction: CnFaction.leaf,
        kind: CnCardKind.warriorElemental,
        cost: 4,
        str: 3,
        hp: 3,
        timing: CnEffectTiming.daybreak,
        activeRows: const [2],
        effectId: CnEffectId.coinHunter,
        description:
            'Amanhecer (Fileira II): mova 1 Elemental conectado para o seu descarte e colete 4 de ouro.',
        assetPath: _card('elm_cacador_de_moedas.jpg'),
      ),
      CnCard(
        id: 'elm_camaleao_camuflado',
        templateId: 'elm_camaleao_camuflado',
        name: 'Camaleão Camuflado',
        englishName: 'Camou Chameleon',
        faction: CnFaction.twig,
        kind: CnCardKind.warriorElemental,
        cost: 7,
        str: 4,
        hp: 5,
        timing: CnEffectTiming.daybreak,
        activeRows: const [2],
        effectId: CnEffectId.camouChameleon,
        description:
            'Amanhecer (Fileira II): escolha até 2 Elementais na sua Fileira II e adicione +1 impulso a cada um.',
        assetPath: _card('elm_camaleao_camuflado.jpg'),
      ),
      CnCard(
        id: 'elm_cervo_de_rocha',
        templateId: 'elm_cervo_de_rocha',
        name: 'Cervo de Rocha',
        englishName: 'Rock Buck',
        faction: CnFaction.pebble,
        kind: CnCardKind.warriorElemental,
        cost: 7,
        str: 5,
        hp: 5,
        timing: CnEffectTiming.triggered,
        activeRows: const [2],
        effectId: CnEffectId.rockBuck,
        description:
            'Gatilho (Fileira II): quando você remover escudos de um Elemental da sua formação, compre 1 carta.',
        assetPath: _card('elm_cervo_de_rocha.jpg'),
      ),
      CnCard(
        id: 'elm_chicote_do_redemoinho',
        templateId: 'elm_chicote_do_redemoinho',
        name: 'Chicote do Redemoinho',
        englishName: 'Whirl Whipper',
        faction: CnFaction.droplet,
        kind: CnCardKind.warriorElemental,
        cost: 4,
        str: 3,
        hp: 4,
        timing: CnEffectTiming.daybreak,
        activeRows: const [1, 2],
        effectId: CnEffectId.whirlWhipper,
        description:
            'Amanhecer (Fileiras I, II): troque a posição de um Elemental da sua Fileira I com um da sua Fileira II.',
        assetPath: _card('elm_chicote_do_redemoinho.jpg'),
      ),
      CnCard(
        id: 'elm_conjurador_da_correnteza',
        templateId: 'elm_conjurador_da_correnteza',
        name: 'Conjurador da Correnteza',
        englishName: 'Current Conjurer',
        faction: CnFaction.droplet,
        kind: CnCardKind.warriorElemental,
        cost: 3,
        str: 1,
        hp: 4,
        timing: CnEffectTiming.triggered,
        activeRows: const [2],
        effectId: CnEffectId.currentConjurer,
        description:
            'Gatilho (Fileira II): quando outro Elemental entrar na sua Fileira II, adicione +1 impulso a ele.',
        assetPath: _card('elm_conjurador_da_correnteza.jpg'),
      ),
      CnCard(
        id: 'elm_conjurador_grou',
        templateId: 'elm_conjurador_grou',
        name: 'Conjurador Grou',
        englishName: 'Crane Conjurer',
        faction: CnFaction.leaf,
        kind: CnCardKind.warriorElemental,
        cost: 5,
        str: 2,
        hp: 2,
        timing: CnEffectTiming.daybreak,
        activeRows: const [3],
        effectId: CnEffectId.craneConjurer,
        description:
            'Amanhecer (Fileira III): cause 2 de dano a um Elemental inimigo (+1 dano extra se este Elemental tiver ao menos 1 impulso).',
        assetPath: _card('elm_conjurador_grou.jpg'),
      ),
      CnCard(
        id: 'elm_defensor_esmagador',
        templateId: 'elm_defensor_esmagador',
        name: 'Defensor de Pedra',
        englishName: 'Stone Defender',
        faction: CnFaction.pebble,
        kind: CnCardKind.warriorElemental,
        cost: 8,
        str: 7,
        hp: 5,
        timing: CnEffectTiming.daybreak,
        activeRows: const [1],
        effectId: CnEffectId.stoneDefender,
        description:
            'Amanhecer (Fileira I): colete ouro igual à quantidade de escudos sobre este Elemental.',
        assetPath: _card('elm_defensor_esmagador.jpg'),
      ),
      CnCard(
        id: 'elm_doninha_de_vime',
        templateId: 'elm_doninha_de_vime',
        name: 'Doninha de Vime',
        englishName: 'Wicker Weasel',
        faction: CnFaction.twig,
        kind: CnCardKind.warriorElemental,
        cost: 4,
        str: 3,
        hp: 3,
        timing: CnEffectTiming.triggered,
        activeRows: const [1, 2],
        effectId: CnEffectId.wickerWeasel,
        description:
            'Gatilho (Fileiras I, II): quando um Comando de Ritual for jogado, adicione +1 impulso a este Elemental.',
        assetPath: _card('elm_doninha_de_vime.jpg'),
      ),
      CnCard(
        id: 'elm_esmagador_da_correnteza',
        templateId: 'elm_esmagador_da_correnteza',
        name: 'Esmagador da Correnteza',
        englishName: 'Current Crusher',
        faction: CnFaction.droplet,
        kind: CnCardKind.warriorElemental,
        cost: 5,
        str: 4,
        hp: 4,
        timing: CnEffectTiming.daybreak,
        activeRows: const [1, 2],
        effectId: CnEffectId.currentCrusher,
        description:
            'Amanhecer (Fileiras I, II): descarte até 2 cartas da mão e compre 1 carta para cada carta descartada.',
        assetPath: _card('elm_esmagador_da_correnteza.jpg'),
      ),
      CnCard(
        id: 'elm_felino_de_barbante',
        templateId: 'elm_felino_de_barbante',
        name: 'Felino de Barbante',
        englishName: 'Twine Feline',
        faction: CnFaction.twig,
        kind: CnCardKind.warriorElemental,
        cost: 5,
        str: 3,
        hp: 5,
        timing: CnEffectTiming.daybreak,
        activeRows: const [2],
        effectId: CnEffectId.twineFeline,
        description:
            'Amanhecer (Fileira II): descarte 1 carta da mão e adicione +2 impulsos a um Elemental da sua formação.',
        assetPath: _card('elm_felino_de_barbante.jpg'),
      ),
      CnCard(
        id: 'elm_ferrao_de_lasca',
        templateId: 'elm_ferrao_de_lasca',
        name: 'Ferrão de Lasca',
        englishName: 'Splinter Stinger',
        faction: CnFaction.twig,
        kind: CnCardKind.warriorElemental,
        cost: 5,
        str: 3,
        hp: 5,
        timing: CnEffectTiming.triggered,
        activeRows: const [1],
        effectId: CnEffectId.splinterStinger,
        description:
            'Gatilho (Fileira I): após este Elemental causar dano atacando, adicione +1 impulso a ele.',
        assetPath: _card('elm_ferrao_de_lasca.jpg'),
      ),
      CnCard(
        id: 'elm_garra_de_madeira',
        templateId: 'elm_garra_de_madeira',
        name: 'Garra de Madeira',
        englishName: 'Lumber Claw',
        faction: CnFaction.twig,
        kind: CnCardKind.warriorElemental,
        cost: 4,
        str: 2,
        hp: 4,
        timing: CnEffectTiming.triggered,
        activeRows: const [1],
        effectId: CnEffectId.lumberClaw,
        description:
            'Gatilho (Fileira I): quando realizar um ataque Corpo a Corpo, escolha até 2 inimigos na Fileira II e cause 1 de dano a cada um.',
        assetPath: _card('elm_garra_de_madeira.jpg'),
      ),
      CnCard(
        id: 'elm_guarda_iguana',
        templateId: 'elm_guarda_iguana',
        name: 'Guarda Iguana',
        englishName: 'Iguana Guard',
        faction: CnFaction.leaf,
        kind: CnCardKind.warriorElemental,
        cost: 5,
        str: 3,
        hp: 4,
        timing: CnEffectTiming.triggered,
        activeRows: const [2],
        effectId: CnEffectId.iguanaGuard,
        description:
            'Gatilho (Fileira II): quando um Elemental entrar na sua formação, adicione +1 escudo a um Elemental na sua Fileira I.',
        assetPath: _card('elm_guarda_iguana.jpg'),
      ),
      CnCard(
        id: 'elm_guarda_jacare',
        templateId: 'elm_guarda_jacare',
        name: 'Guarda Jacaré',
        englishName: 'Gator Guard',
        faction: CnFaction.pebble,
        kind: CnCardKind.warriorElemental,
        cost: 5,
        str: 2,
        hp: 2,
        timing: CnEffectTiming.daybreak,
        activeRows: const [3],
        effectId: CnEffectId.gatorGuard,
        description:
            'Amanhecer (Fileira III): remova 2 contadores de dano de um Elemental conectado (+1 dano extra removido se este tiver escudo).',
        assetPath: _card('elm_guarda_jacare.jpg'),
      ),
      CnCard(
        id: 'elm_guardiao_da_perola',
        templateId: 'elm_guardiao_da_perola',
        name: 'Guardião da Pérola',
        englishName: 'Pearl Keeper',
        faction: CnFaction.droplet,
        kind: CnCardKind.warriorElemental,
        cost: 5,
        str: 2,
        hp: 2,
        timing: CnEffectTiming.daybreak,
        activeRows: const [3],
        effectId: CnEffectId.pearlKeeper,
        description:
            'Amanhecer (Fileira III): compre 1 carta (+1 carta extra se este Elemental tiver pelo menos 1 escudo).',
        assetPath: _card('elm_guardiao_da_perola.jpg'),
      ),
      CnCard(
        id: 'elm_guardiao_de_betula',
        templateId: 'elm_guardiao_de_betula',
        name: 'Guardião Rubi',
        englishName: 'Ruby Guardian',
        faction: CnFaction.pebble,
        kind: CnCardKind.warriorElemental,
        cost: 3,
        str: 2,
        hp: 3,
        timing: CnEffectTiming.daybreak,
        activeRows: const [2, 3],
        effectId: CnEffectId.rubyGuardian,
        description:
            'Amanhecer (Fileiras II, III): descarte até 2 cartas e adicione 2 escudos a um Elemental da sua formação por carta descartada.',
        assetPath: _card('elm_guardiao_de_betula.jpg'),
      ),
      CnCard(
        id: 'elm_javali_acrobata',
        templateId: 'elm_javali_acrobata',
        name: 'Acrobata Aquático',
        englishName: 'Aqua Acrobat',
        faction: CnFaction.droplet,
        kind: CnCardKind.warriorElemental,
        cost: 5,
        str: 4,
        hp: 4,
        timing: CnEffectTiming.triggered,
        activeRows: const [1, 2],
        effectId: CnEffectId.aquaAcrobat,
        description:
            'Gatilho (Fileiras I, II): quando usar este Elemental em um ritual, você pode trocar sua posição com um Elemental conectado.',
        assetPath: _card('elm_javali_acrobata.jpg'),
      ),
      CnCard(
        id: 'elm_lamina_errante',
        templateId: 'elm_lamina_errante',
        name: 'Lâmina Errante',
        englishName: 'Roaming Razor',
        faction: CnFaction.droplet,
        kind: CnCardKind.warriorElemental,
        cost: 8,
        str: 5,
        hp: 8,
        timing: CnEffectTiming.triggered,
        activeRows: const [1, 2],
        effectId: CnEffectId.roamingRazor,
        description:
            'Gatilho (Fileiras I, II): após causar dano atacando, troque a posição deste Elemental com um Elemental conectado.',
        assetPath: _card('elm_lamina_errante.jpg'),
      ),
      CnCard(
        id: 'elm_lebre_de_betula',
        templateId: 'elm_lebre_de_betula',
        name: 'Lebre de Bétula',
        englishName: 'Birch Hare',
        faction: CnFaction.twig,
        kind: CnCardKind.warriorElemental,
        cost: 5,
        str: 2,
        hp: 2,
        timing: CnEffectTiming.daybreak,
        activeRows: const [3],
        effectId: CnEffectId.birchHare,
        description:
            'Amanhecer (Fileira III): adicione 2 impulsos a um Elemental conectado (+1 impulso extra se esta Lebre tiver ao menos 1 impulso).',
        assetPath: _card('elm_lebre_de_betula.jpg'),
      ),
      CnCard(
        id: 'elm_lumbertron_de_carvalho',
        templateId: 'elm_lumbertron_de_carvalho',
        name: 'Lumbertron de Carvalho',
        englishName: 'Oak Lumbertron',
        faction: CnFaction.twig,
        kind: CnCardKind.warriorElemental,
        cost: 9,
        str: 6,
        hp: 6,
        timing: CnEffectTiming.daybreak,
        activeRows: const [1, 2],
        effectId: CnEffectId.oakLumbertron,
        description:
            'Amanhecer (Fileiras I, II): descarte até 3 cartas e adicione +1 impulso na Fileira I por carta descartada.',
        assetPath: _card('elm_lumbertron_de_carvalho.jpg'),
      ),
      CnCard(
        id: 'elm_minerador_da_terra',
        templateId: 'elm_minerador_da_terra',
        name: 'Minerador da Terra',
        englishName: 'Terra Miner',
        faction: CnFaction.pebble,
        kind: CnCardKind.warriorElemental,
        cost: 3,
        str: 0,
        hp: 5,
        timing: CnEffectTiming.triggered,
        activeRows: const [1, 2],
        effectId: CnEffectId.terraMiner,
        description:
            'Gatilho (Fileiras I, II): quando este Elemental atacar, adicione 3 escudos a um Elemental conectado.',
        assetPath: _card('elm_minerador_da_terra.jpg'),
      ),
      CnCard(
        id: 'elm_monge_da_esfera_marinha',
        templateId: 'elm_monge_da_esfera_marinha',
        name: 'Monge da Esfera Marinha',
        englishName: 'Surgesphere Monk',
        faction: CnFaction.droplet,
        kind: CnCardKind.warriorElemental,
        cost: 3,
        str: 1,
        hp: 4,
        timing: CnEffectTiming.triggered,
        activeRows: const [2],
        effectId: CnEffectId.surgesphereMonk,
        description:
            'Gatilho (Fileira II): quando outro Elemental entrar na sua Fileira II, adicione +1 escudo a ele.',
        assetPath: _card('elm_monge_da_esfera_marinha.jpg'),
      ),
      CnCard(
        id: 'elm_mordedor_de_pinheiro',
        templateId: 'elm_mordedor_de_pinheiro',
        name: 'Mordedor de Pinheiro',
        englishName: 'Pine Snapper',
        faction: CnFaction.twig,
        kind: CnCardKind.warriorElemental,
        cost: 3,
        str: 1,
        hp: 4,
        timing: CnEffectTiming.triggered,
        activeRows: const [2],
        effectId: CnEffectId.pineSnapper,
        description:
            'Gatilho (Fileira II): quando um Elemental da sua Fileira I fizer ataque Corpo a Corpo, some +1 FOR por contador de dano sobre este Elemental.',
        assetPath: _card('elm_mordedor_de_pinheiro.jpg'),
      ),
      CnCard(
        id: 'elm_patife_de_pedra',
        templateId: 'elm_patife_de_pedra',
        name: 'Patife de Pedra',
        englishName: 'Stone Scoundrel',
        faction: CnFaction.pebble,
        kind: CnCardKind.warriorElemental,
        cost: 5,
        str: 4,
        hp: 3,
        timing: CnEffectTiming.triggered,
        activeRows: const [1, 2],
        effectId: CnEffectId.stoneScoundrel,
        description:
            'Gatilho (Fileiras I, II): quando usar este Elemental em um ritual, adicione +1 escudo a cada Elemental usado no ritual.',
        assetPath: _card('elm_patife_de_pedra.jpg'),
      ),
      CnCard(
        id: 'elm_pedra_vermelha',
        templateId: 'elm_pedra_vermelha',
        name: 'Pedra Vermelha',
        englishName: 'Redstone',
        faction: CnFaction.pebble,
        kind: CnCardKind.warriorElemental,
        cost: 4,
        str: 3,
        hp: 3,
        timing: CnEffectTiming.daybreak,
        activeRows: const [2],
        effectId: CnEffectId.redstone,
        description:
            'Amanhecer (Fileira II): adicione +1 impulso e +1 escudo a um Elemental da sua formação.',
        assetPath: _card('elm_pedra_vermelha.jpg'),
      ),
      CnCard(
        id: 'elm_puma_runico',
        templateId: 'elm_puma_runico',
        name: 'Puma Rúnico',
        englishName: 'Rune Puma',
        faction: CnFaction.pebble,
        kind: CnCardKind.warriorElemental,
        cost: 5,
        str: 3,
        hp: 3,
        timing: CnEffectTiming.triggered,
        activeRows: const [2],
        effectId: CnEffectId.runePuma,
        description:
            'Gatilho (Fileira II): quando um Elemental na sua Fileira I sofrer ataque Corpo a Corpo, reduza o dano causado a 0.',
        assetPath: _card('elm_puma_runico.jpg'),
      ),
      CnCard(
        id: 'elm_punho_de_tufao',
        templateId: 'elm_punho_de_tufao',
        name: 'Punho de Tufão',
        englishName: 'Typhoon Fist',
        faction: CnFaction.droplet,
        kind: CnCardKind.warriorElemental,
        cost: 4,
        str: 2,
        hp: 4,
        timing: CnEffectTiming.triggered,
        activeRows: const [1],
        effectId: CnEffectId.typhoonFist,
        description:
            'Gatilho (Fileira I): quando este Elemental entrar na sua Fileira I, cause 2 de dano a um Elemental na Fileira I inimiga.',
        assetPath: _card('elm_punho_de_tufao.jpg'),
      ),
      CnCard(
        id: 'elm_recuador_das_ondas',
        templateId: 'elm_recuador_das_ondas',
        name: 'Recuador das Ondas',
        englishName: 'Ripple Retreater',
        faction: CnFaction.droplet,
        kind: CnCardKind.warriorElemental,
        cost: 7,
        str: 5,
        hp: 5,
        timing: CnEffectTiming.triggered,
        activeRows: const [1, 2],
        effectId: CnEffectId.rippleRetreater,
        description:
            'Gatilho (Fileiras I, II): quando este Elemental for derrotado, mova-o para o seu descarte em vez de removê-lo do jogo.',
        assetPath: _card('elm_recuador_das_ondas.jpg'),
      ),
      CnCard(
        id: 'elm_rei_dos_corais',
        templateId: 'elm_rei_dos_corais',
        name: 'Rei Cobra',
        englishName: 'Cobra King',
        faction: CnFaction.leaf,
        kind: CnCardKind.warriorElemental,
        cost: 4,
        str: 3,
        hp: 3,
        timing: CnEffectTiming.triggered,
        activeRows: const [1, 2],
        effectId: CnEffectId.cobraKing,
        description:
            'Gatilho (Fileiras I, II): quando usar este Elemental em um ritual, adicione +1 impulso e +1 escudo a ele.',
        assetPath: _card('elm_rei_dos_corais.jpg'),
      ),
      CnCard(
        id: 'elm_sentinela_balancante',
        templateId: 'elm_sentinela_balancante',
        name: 'Sentinela Balançante',
        englishName: 'Swinging Sentinel',
        faction: CnFaction.twig,
        kind: CnCardKind.warriorElemental,
        cost: 5,
        str: 3,
        hp: 5,
        timing: CnEffectTiming.triggered,
        activeRows: const [1],
        effectId: CnEffectId.swingingSentinel,
        description:
            'Gatilho (Fileira I): ao atacar, remova até 3 impulsos de Elementais conectados para somar +1 FOR por impulso removido.',
        assetPath: _card('elm_sentinela_balancante.jpg'),
      ),
      CnCard(
        id: 'elm_trocador_solene',
        templateId: 'elm_trocador_solene',
        name: 'Gato Solene',
        englishName: 'Solemn Swiper',
        faction: CnFaction.leaf,
        kind: CnCardKind.warriorElemental,
        cost: 5,
        str: 4,
        hp: 4,
        timing: CnEffectTiming.triggered,
        activeRows: const [1],
        effectId: CnEffectId.solemnSwiper,
        description:
            'Gatilho (Fileira I): quando derrotar um inimigo na Fileira I, adicione +1 impulso a até 2 Elementais da sua Fileira II.',
        assetPath: _card('elm_trocador_solene.jpg'),
      ),
      CnCard(
        id: 'elm_vibora_de_musgo',
        templateId: 'elm_vibora_de_musgo',
        name: 'Víbora de Musgo',
        englishName: 'Moss Viper',
        faction: CnFaction.leaf,
        kind: CnCardKind.warriorElemental,
        cost: 5,
        str: 4,
        hp: 2,
        timing: CnEffectTiming.triggered,
        activeRows: const [1, 2],
        effectId: CnEffectId.mossViper,
        description:
            'Gatilho (Fileiras I, II): quando este Elemental for derrotado, devolva-o para a sua mão em vez de removê-lo do jogo.',
        assetPath: _card('elm_vibora_de_musgo.jpg'),
      ),
    ];

    for (final w in warriors) {
      addCopies(1, w);
    }

    return deck;
  }

  /// Lista de todas as 140 cartas únicas para a Enciclopédia do Guia de Regras.
  static List<CnCard> uniqueCardShowcase() {
    final all = <CnCard>[
      for (final f in CnFactionExt.playable) ...buildSagePack(f, f.name).allCards,
      ...buildCommandMarketDeck(),
      ...buildElementalMarketDeck(),
    ];
    final seen = <String>{};
    final out = <CnCard>[];
    for (final c in all) {
      if (seen.add(c.templateId)) out.add(c);
    }
    return out;
  }

  /// Todos os caminhos de assets para validação em testes unitários.
  static List<String> allAssetPaths() {
    final paths = <String>{
      hubIconPath,
      shieldTokenPath,
      boostTokenPath,
      gold1TokenPath,
      gold3TokenPath,
      damageTokenPath,
      for (final f in CnFactionExt.playable) ...[
        f.boardAssetPath,
        f.tokenAssetPath,
      ],
      ...uniqueCardShowcase().map((c) => c.assetPath),
    };
    return paths.toList()..sort();
  }
}
