# Hub de Jogos — Multiplayer Wi-Fi & Online P2P (Android, iOS & PC)

Ecossistema em **Flutter** com **dois aplicativos independentes** — Mobile (**Android & iOS** em `app/`) e Computador (**Windows x64** em `pc_app/`) — com **100% de Cross-Play** entre celulares e PC em **9 jogos de tabuleiro**, tanto via **Online P2P (WebRTC)** quanto via **Wi-Fi Local**!

## Download Direto (Últimas Versões)

Os botões abaixo apontam sempre para as compilações mais recentes publicadas automaticamente pelo GitHub Actions:

<p align="left">
  <a href="https://github.com/gitjuan20120-blip/hub-de-jogos/releases/latest/download/HubDeJogos-Android.apk">
    <img src="https://img.shields.io/badge/Baixar%20para%20Android-APK%20Direto-3DDC84?style=for-the-badge&logo=android&logoColor=white" alt="Baixar para Android (APK)" />
  </a>
  &nbsp;
  <a href="https://github.com/gitjuan20120-blip/hub-de-jogos/releases/latest/download/HubDeJogos-iOS-unsigned.ipa">
    <img src="https://img.shields.io/badge/Baixar%20para%20iOS-IPA%20Direto-000000?style=for-the-badge&logo=apple&logoColor=white" alt="Baixar para iOS (IPA)" />
  </a>
  &nbsp;
  <a href="https://github.com/gitjuan20120-blip/hub-de-jogos/releases/download/pc-latest/HubDeJogos-PC-Windows-x64.zip">
    <img src="https://img.shields.io/badge/Baixar%20para%20PC-Windows%20x64%20(ZIP)-0078D6?style=for-the-badge&logo=windows&logoColor=white" alt="Baixar para PC (Windows x64)" />
  </a>
  &nbsp;
  <a href="https://github.com/gitjuan20120-blip/hub-de-jogos/releases">
    <img src="https://img.shields.io/badge/Todas%20as%20Vers%C3%B5es-GitHub%20Releases-24292E?style=for-the-badge&logo=github&logoColor=white" alt="Ver GitHub Releases" />
  </a>
</p>

> **Como instalar e jogar juntos (PC ↔ Android ↔ iOS):**
> - **Android (`.apk`):** baixe e instale diretamente no celular (habilite *Instalar apps desconhecidos* se solicitado).
> - **iOS (`.ipa` não assinado):** instale utilizando **AltStore**, **Sideloadly** ou **TrollStore**.
> - **PC Windows (`HubDeJogos-PC-Windows-x64.zip`):** extraia toda a pasta e abra **`hub_de_jogos_pc.exe`** (permite jogar na mesma sala com celulares Android e iOS!).
> - **Online P2P (qualquer rede — Wi-Fi ou 4G/5G):** toque em **ONLINE P2P**, crie uma sala e compartilhe o **código de 4 letras** (ex.: `K7P2`) com seus amigos no celular ou no PC!
> - **Wi-Fi Local (mesmo roteador):** um jogador cria em **CRIAR SALA (WI-FI)** e os demais entram em **ENTRAR EM SALA (WI-FI)** com descoberta automática.

## Estrutura Modular do Repositório

```text
├── games/                             # Documentação e regras de cada jogo em pastas separadas
│   ├── detetive_forense/              # Deception
│   ├── coup/                          # Coup
│   ├── uno/                           # UNO
│   ├── fishing/                       # Fishing
│   ├── flip7/                         # Flip 7 + Livro de Regras PT-BR
│   ├── scout/                         # Scout + Livro de Regras PT-BR
│   ├── the_mind/                      # The Mind
│   ├── unstable_unicorns/             # Unstable Unicorns (2ª Edição)
│   └── command_nature/                # Command of Nature (2P 1x1 & 4P 2x2)
├── app/                               # Aplicativo Mobile Flutter (Android & iOS)
│   ├── android/ & ios/                # Runners nativos Mobile com ícone oficial
│   ├── assets/                        # Assets otimizados dos 9 jogos e ícone do Hub
│   └── lib/
│       ├── core/                      # Rede Wi-Fi, núcleo WebRTC Online P2P, tema e chat de voz
│       ├── hub/                       # Biblioteca visual mobile dos 9 jogos
│       └── games/                     # 9 módulos isolados (models, data, engine, network, ui)
└── pc_app/                            # Aplicativo Desktop Separado (Windows x64)
    ├── windows/                       # Runner nativo Windows com ícone e janela 1280×800
    ├── tool/sync_assets.ps1           # Sincroniza assets compartilhados no build
    └── lib/desktop/                   # Layout próprio de PC + Cross-Play rápido PC ↔ Celular
```

## Jogos Disponíveis no Hub (9 Jogos)

### 1. Deception (`games/detetive_forense`)
- 4 a 12 jogadores (4–5 sem Cúmplice/Testemunha; 6–12 com Cúmplice e Testemunha).
- Escolha 100% livre das 4 cartas de Local do Crime pelo Cientista Forense, ícone vetorial de bala forense, todas as 327 imagens originais, todos os 5 eventos especiais e zoom interativo.

### 2. Coup (`games/coup`)
- 3 a 10 jogadores, baralho da Corte escalado automaticamente e seleção entre **Corte Completa (6 personagens)**, **Clássico (Embaixador)** ou **Reforma (Inquisidor)**.
- Todos os 6 personagens completos (**Duque**, **Capitão**, **Assassino**, **Condessa**, **Embaixador** e **Inquisidor**), bloqueios, contestações e Golpe de Estado customizado.

### 3. UNO (`games/uno`)
- 2 a 10 jogadores, baralho oficial completo de **108 cartas**, Bloqueio, Reverter, +2, Coringa, Coringa +4, empilhamento opcional, botão **UNO!** e rolagem invisível na mão.

### 4. Fishing (`games/fishing`)
- 3 a 5 jogadores, 8 rodadas, 100 cartas (40 iniciais 0★ + 60 do Baralho do Oceano 1★–5★), todas as 7 Boias especiais, Pesca Predatória (*Overfishing*) e guia em PT-BR.

### 5. Flip 7 (`games/flip7`)
- 3 a 18 jogadores em baralho oficial de 94 cartas, compra interativa no baralho empilhado com animação, *Freeze*, *Flip Three*, *Second Chance*, bônus Flip 7 (+15 pts) e Livro de Regras PT-BR.

### 6. Scout (`games/scout`)
- 2 a 5 jogadores, 45 cartas duplas com mão fixa, Show, Scout, Scout & Show, variante oficial para 2 jogadores e Livro de Regras PT-BR.

### 7. The Mind (`games/the_mind`)
- 2 a 12 jogadores (**cooperativo em tempo real**), cartas `1–100`, 12 níveis, Vidas, Estrela Ninja (*Shuriken*) com votação unânime e Bots com relógio mental.

### 8. Unstable Unicorns (`games/unstable_unicorns`)
- 2 a 8 jogadores (meta de **7 Unicórnios** para 2–5 jogadores ou **6 Unicórnios** para 6–8 jogadores), com todos os **12 Unicórnios Bebês** no Berçário e todas as **107 cartas do Baralho Principal** (Unicórnios Básicos, Unicórnios Mágicos, Mágicas, Upgrades, Downgrades, Neigh e Super Neigh).
- Fluxo fiel das **4 fases do turno** (Início do Turno com escolha de ordem, Fase de Compra clicando no Baralho empilhado com animação, Fase de Ação e Fim do Turno com limite de 7 cartas), **pilha LIFO de Neigh & Super Neigh**, **Regra Global do Unicórnio Bebê** (sempre retorna ao Berçário), **Bots** e Guia de Regras + Catálogo completo em PT-BR.

### 9. Command of Nature (`games/command_nature`)
- 2 jogadores (**1x1 Duelo**, 4 AP, Ouro máx. 12, Triângulo 1–2–3) ou 4 jogadores (**2x2 Duplas**, 6 AP, Ouro máx. 20, Formação combinada 2–4–6 com mão visível entre parceiros).
- Todos os **4 Sábios** com seus Pacotes oficiais de 17 cartas e Tabuleiros (**Torrent — Gota**, **Porella — Folha**, **Gravel — Seixo**, **Cedar — Galho**), todas as **85 cartas do Mercado de Comandos** e **57 cartas do Mercado de Elementais** (**140 cartas únicas** + fichas reais de Escudo, Impulso, Dano e Ouro).
- Fluxo oficial completo das **4 fases** (Amanhecer, Ações com AP, Mercados com reposição imediata / Invocação Direta +2 / Venda / Atualização e Limpeza de Mão com recompra animada no Baralho), **Janela Instantânea (0 AP)**, **Avanço Obrigatório da Formação (Shift)**, **Subida de Nível (1→8)** com desbloqueio de Campeões no topo do descarte e Ações de Facção, **Bots** e Guia + Tabuleiros + Enciclopédia em PT-BR.

## Recursos Compartilhados pelo Hub
- **Multiplayer 100% Wi-Fi:** descoberta automática de salas na rede Wi-Fi com portas isoladas por jogo e conexão direta por IP como alternativa.
- **Chat de Voz integrado via Wi-Fi (sem retorno):** áudio WebRTC peer-to-peer local, cancelamento de eco, sem loopback da própria voz, animação de volume no microfone, viva-voz/Bluetooth e sobreposição lateral estilo Discord.
- **Tela Cheia Imersiva Mobile:** oculta automaticamente as barras do sistema no Android e iOS durante as partidas.

## Como Executar os Testes

```bash
cd app
flutter analyze
flutter test
```
