# Hub de Jogos — Biblioteca Multiplayer Wi-Fi (Android APK & iOS)

Aplicativo multiplataforma em **Flutter** (Android e iOS) estruturado como uma **Biblioteca / Hub extensível de jogos de tabuleiro**, onde cada jogo possui sua própria pasta isolada de regras, modelos, motor, rede e telas.

## Download Direto (Última Versão)

Os botões abaixo apontam sempre para a compilação mais recente publicada automaticamente pelo GitHub Actions:

<p align="left">
  <a href="https://github.com/gitjuan20120-blip/hub-de-jogos/releases/latest/download/HubDeJogos-Android.apk">
    <img src="https://img.shields.io/badge/Baixar%20para%20Android-APK%20Direto-3DDC84?style=for-the-badge&logo=android&logoColor=white" alt="Baixar para Android (APK)" />
  </a>
  &nbsp;
  <a href="https://github.com/gitjuan20120-blip/hub-de-jogos/releases/latest/download/HubDeJogos-iOS-unsigned.ipa">
    <img src="https://img.shields.io/badge/Baixar%20para%20iOS-IPA%20Direto-000000?style=for-the-badge&logo=apple&logoColor=white" alt="Baixar para iOS (IPA)" />
  </a>
  &nbsp;
  <a href="https://github.com/gitjuan20120-blip/hub-de-jogos/releases/latest">
    <img src="https://img.shields.io/badge/Ver%20Todas%20as%20Vers%C3%B5es-GitHub%20Releases-24292F?style=for-the-badge&logo=github&logoColor=white" alt="Ver GitHub Releases" />
  </a>
</p>

> **Como instalar:**
> - **Android (`.apk`):** toque no botão **Baixar para Android**, abra o arquivo baixado e permita a instalação de fontes desconhecidas.
> - **iOS (`.ipa` não assinado):** toque no botão **Baixar para iOS** e instale utilizando **AltStore**, **Sideloadly** ou **TrollStore**.

## Estrutura Modular do Repositório

```text
├── games/                             # Documentação e regras de cada jogo em pastas separadas
│   ├── detetive_forense/
│   │   ├── README.txt
│   │   └── Regras do jogo.txt
│   ├── coup/
│   │   └── README_COUP.txt
│   ├── uno/
│   │   └── README_UNO.md
│   ├── fishing/
│   │   └── README_FISHING.txt
│   ├── flip7/
│   │   ├── README_FLIP7.txt
│   │   └── LIVRO_DE_REGRAS_PTBR.md
│   ├── scout/
│   │   ├── README_SCOUT.txt
│   │   └── LIVRO_DE_REGRAS_PTBR.md
│   └── the_mind/
│       └── README_THE_MIND.txt
└── app/                               # Aplicativo Flutter (Hub + jogos modulares)
    ├── assets/
    │   ├── hub/                       # Ícone do APK e capas exibidas no Hub
    │   ├── cards/ & items/            # Assets originais do Deception
    │   ├── games/coup/                # Assets originais do Coup (6 personagens, moedas, regras)
    │   ├── games/uno/                 # Assets originais do UNO (baralho completo e verso)
    │   ├── games/fishing/             # Assets originais do Fishing (100 cartas, Barco, Pescador, regras)
    │   ├── games/flip7/               # Assets originais do Flip 7 (94 cartas, verso e 11 páginas de regras)
    │   ├── games/scout/               # Assets originais do Scout (45 cartas duplas, fichas e 8 páginas de regras)
    │   └── games/the_mind/            # Assets originais do The Mind (100 cartas, 12 níveis, Vida e Estrela Ninja)
    └── lib/
        ├── core/                      # Rede Wi-Fi/LAN, Voz WebRTC sem retorno, Overlay estilo Discord, Baralhos
        ├── hub/                       # Biblioteca visual extensível de jogos
        └── games/
            ├── detetive_forense/      # Código completo e isolado do Deception
            ├── coup/                  # Código completo e isolado do Coup
            ├── uno/                   # Código completo e isolado do UNO
            ├── fishing/               # Código completo e isolado do Fishing
            ├── flip7/                 # Código completo e isolado do Flip 7
            ├── scout/                 # Código completo e isolado do Scout
            └── the_mind/              # Código completo e isolado do The Mind
```

## Jogos Disponíveis no Hub

### 1. Deception (`games/detetive_forense`)
- 4 a 12 jogadores (4–5 sem Cúmplice/Testemunha; 6–12 com Cúmplice e Testemunha).
- Escolha 100% livre das 4 cartas de Local do Crime pelo Cientista Forense, ícone vetorial de bala forense, todas as 327 imagens originais, todos os 5 eventos especiais e zoom interativo.

### 2. Coup (`games/coup`)
- 3 a 10 jogadores via **Wi-Fi**, baralho da Corte escalado automaticamente (3–6 / 7–8 / 9–10 jogadores) e seleção entre **Corte Completa (6 personagens)**, **Clássico (Embaixador)** ou **Reforma (Inquisidor)**.
- Todos os 6 personagens completos: **Duque**, **Capitão**, **Assassino**, **Condessa**, **Embaixador** e **Inquisidor** (*Trocar* e *Investigar*), incluindo bloqueios, contestações e obrigatoriedade de Golpe de Estado com 10+ moedas.
- **Golpe de Estado customizado:** paga 7 moedas, escolhe o alvo e declara qual carta acredita que ele possui — acertando, o alvo perde aquela carta; errando, o atacante perde apenas as 7 moedas.
- **Ordem horária:** começa pelo vencedor da última partida na sala (ou por sorteio aleatório se ainda não houver vencedor).

### 3. UNO (`games/uno`)
- 2 a 10 jogadores via **Wi-Fi**, baralho oficial completo de **108 cartas** com todas as artes originais e zoom interativo nas cartas.
- **Regras oficiais completas:** 7 cartas iniciais, primeira carta numérica no descarte, **Bloqueio**, **Reverter** (em 2 jogadores funciona como Bloqueio), **+2**, **Coringa**, **Coringa +4**, compra com opção de jogar imediatamente ou passar a vez, reembaralhamento automático do descarte, botão **UNO!** e penalidade **+2** para quem esquecer de gritar.
- **Opção no Lobby:** empilhamento opcional de `+2` e `+4` e **Bots** (`+ Bot` / `Preencher`) para testar sozinho.
- **Nova partida:** o vencedor da partida anterior começa automaticamente a próxima rodada.

### 4. Fishing (`games/fishing`)
- 3 a 5 jogadores via **Wi-Fi**, 8 rodadas, baralho oficial de **100 cartas** (40 iniciais 0★ + 60 do Baralho do Oceano empilhadas de 1★ a 5★).
- **Motor estrito de regras:** valida seguir naipe, exceção das Boias, Trunfos Verdes (Peixe), todas as 7 Boias especiais (`-3` imediato, `Passar 1 carta à esquerda`, `Jogar 1º`, `Definir cor`, `Menor carta vence`, `Capturar todas as outras cartas`), cartas de valor `0` em ordem de jogada, transição Barco/Pescador, reabastecimento por maior déficit do Oceano e Pesca Predatória (*Overfishing*).
- **Guia em Português + Folhas Oficiais:** botão dedicado de **Regras e Como Jogar (PT-BR)** acessível tanto na tela inicial quanto durante a partida, além de Bots opcionais no lobby para testar sozinho.

### 5. Flip 7 (`games/flip7`)
- 3 ou mais jogadores via **Wi-Fi** (até 18 jogadores em 1 baralho oficial de **94 cartas**: 79 cartas de número `0` a `12`, 6 modificadores `+2/+4/+6/+8/+10/x2` e 9 cartas de ação `Freeze`, `Flip Three` e `Second Chance`).
- **Forçar a sorte (Push-Your-Luck):** clique no baralho empilhado ao lado com animação de compra para virar cartas (`Hit`) ou pare (`Stay`) para garantir seus pontos; complete 7 números diferentes para ativar o bônus **Flip 7 (+15 pts)** e encerrar a rodada imediatamente!
- **Livro de Regras Completo Traduzido para Português (PT-BR):** tradução fiel das 11 páginas oficiais do manual + visualização das páginas originais com zoom, acessível pela tela inicial, lobby e barra superior da partida.

### 6. Scout (`games/scout`)
- 2 a 5 jogadores via **Wi-Fi**, baralho oficial de **45 cartas de dupla face** (pares `1–10`, filtrado automaticamente: 36 cartas em 3J, 44 em 2J/4J e 45 em 5J), fichas oficiais de Scout, Pontuação e Marcador de 1º Jogador.
- **Regra de Ouro da Mão Fixa:** proibição total de reordenar a mão durante a rodada; opção inicial de girar a mão inteira 180° antes de travar.
- **Ações oficiais completas:** **Show** (validação estrita de adjacência, Sequência crescente/decrescente, Iguais e hierarquia de força), **Scout** (recrutar ponta esquerda/direita da mesa com rotação opcional 180°, escolha exata do espaço de inserção e animação de voo da carta), **Scout & Show** (1x por rodada) e **variante oficial para 2 jogadores** (22 cartas reservadas, 3 fichas de Scout, turno contínuo após Scout).
- **Livro de Regras Traduzido (PT-BR):** tradução fiel das 8 páginas oficiais do manual com zoom + Bots opcionais no lobby.

### 7. The Mind (`games/the_mind`)
- 2 a 12 jogadores via **Wi-Fi** (**cooperativo em tempo real**, sem turnos e sem comunicação), baralho oficial de **100 cartas** (`1` a `100`), **12 cartas de nível**, cartas de **Vida** (coelho) e **Estrela Ninja** (*Shuriken*).
- **Regras oficiais completas:** setup automático por jogadores (2J: 2 vidas / 12 níveis; 3J: 3 vidas / 10 níveis; 4–12J: 4 vidas / 8 níveis), fase de concentração (**Pronto / Concentrar**), jogada em tempo real sempre pela menor carta da mão, detecção imediata de erro (`-1 vida` + descarte visível das cartas menores), votação unânime da **Estrela Ninja** e recompensas automáticas por nível (máx. 5 vidas e 3 estrelas).
- **Bots cooperativos com relógio mental** no lobby para jogar e testar sozinho + tela de Regras PT-BR e galeria das cartas de nível.

## Recursos Compartilhados pelo Hub
- **Conexão Wi-Fi local** sem servidor externo e sem coleta de dados.
- **Chat de Voz integrado (sem retorno):** áudio WebRTC peer-to-peer com cancelamento de eco, sem loopback da própria voz, animação de altura da voz no próprio ícone do microfone, mute instantâneo e sobreposição discreta na lateral estilo Discord.
- **Modo Tela Cheia Imersivo (Android e iOS):** oculta automaticamente a barra de navegação inferior do celular durante o jogo.

## Como Executar os Testes

```bash
cd app
flutter analyze
flutter test
```
