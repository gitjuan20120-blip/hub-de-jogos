# Hub de Jogos — Aplicativo Multiplayer pela Internet & Wi-Fi (PC, Android & iOS)

Aplicativo multiplataforma nativo em **Flutter** para **Computador (Windows, macOS e Linux)**, **Android** e **iOS**, estruturado como uma **Biblioteca / Hub extensível de 8 jogos de tabuleiro**, onde cada jogo possui sua própria pasta isolada de regras, modelos, motor, rede e telas — com suporte a **Multiplayer pela Internet (Cross-Play PC + Celular)** e **Wi-Fi Local**.

## Download Direto (Última Versão)

Os botões abaixo apontam sempre para a compilação mais recente publicada automaticamente pelo GitHub Actions:

<p align="left">
  <a href="https://github.com/gitjuan20120-blip/hub-de-jogos/releases/latest/download/HubDeJogos-Windows-x64.zip">
    <img src="https://img.shields.io/badge/Baixar%20para%20Windows-PC%20(ZIP)-0078D6?style=for-the-badge&logo=windows&logoColor=white" alt="Baixar para Windows (PC)" />
  </a>
  &nbsp;
  <a href="https://github.com/gitjuan20120-blip/hub-de-jogos/releases/latest/download/HubDeJogos-macOS.zip">
    <img src="https://img.shields.io/badge/Baixar%20para%20macOS-ZIP%20Direto-555555?style=for-the-badge&logo=apple&logoColor=white" alt="Baixar para macOS" />
  </a>
</p>

<p align="left">
  <a href="https://github.com/gitjuan20120-blip/hub-de-jogos/releases/latest/download/HubDeJogos-Android.apk">
    <img src="https://img.shields.io/badge/Baixar%20para%20Android-APK%20Direto-3DDC84?style=for-the-badge&logo=android&logoColor=white" alt="Baixar para Android (APK)" />
  </a>
  &nbsp;
  <a href="https://github.com/gitjuan20120-blip/hub-de-jogos/releases/latest/download/HubDeJogos-iOS-unsigned.ipa">
    <img src="https://img.shields.io/badge/Baixar%20para%20iOS-IPA%20Direto-000000?style=for-the-badge&logo=apple&logoColor=white" alt="Baixar para iOS (IPA)" />
  </a>
  &nbsp;
  <a href="https://render.com/deploy?repo=https://github.com/gitjuan20120-blip/hub-de-jogos">
    <img src="https://img.shields.io/badge/Servidor%20Online%20Gr%C3%A1tis-Deploy%20Render-00C7B7?style=for-the-badge&logo=render&logoColor=white" alt="Deploy Servidor Online no Render" />
  </a>
</p>

> **Como jogar online pela Internet no Computador (e Cross-Play com Celular):**
> 1. **Windows (PC):** baixe `HubDeJogos-Windows-x64.zip`, extraia a pasta e abra **`hub_de_jogos.exe`**.
> 2. **Escolha como conectar pela Internet (botão `INTERNET` no topo do Hub):**
>    - **Opção A — Servidor Online Grátis na Nuvem (mais fácil, zero configuração de roteador):** clique em **Deploy Render** acima para criar seu servidor gratuito (`https://seu-hub.onrender.com`), cole essa URL no botão **INTERNET** do app (ela fica salva automaticamente no computador!), crie uma sala em qualquer jogo e clique em **COPIAR CONVITE COMPLETO** (`HUB|...`).
>    - **Opção B — Hospedar Servidor Online direto no seu Computador:** abra **INTERNET → LIGAR SERVIDOR NESTE PC** dentro do próprio aplicativo (ou execute `HubDeJogos-ServidorOnline.exe` incluso no ZIP). Funciona pela Internet com redirecionamento de porta (`TCP 8080`) ou via **Radmin VPN / ZeroTier / Tailscale**.
> 3. **Entrar na sala de um amigo (1 clique):** clique no botão **CONVITE** no topo do Hub e cole o convite (`HUB|...`) recebido no Discord ou WhatsApp — o aplicativo conecta automaticamente no servidor do amigo, abre o jogo correto e preenche o código de 4 letras!
> 4. **Celular (Cross-Play):**
>    - **Android (`.apk`):** baixe e instale permitindo fontes desconhecidas.
>    - **iOS (`.ipa` não assinado):** instale utilizando **AltStore**, **Sideloadly** ou **TrollStore**.

## Estrutura Modular do Repositório

```text
├── Dockerfile                         # Servidor Online leve em Dart puro (sem navegador)
├── render.yaml                        # Deploy gratuito 1-clique do Servidor Online no Render
├── games/                             # Documentação e regras de cada jogo em pastas separadas
│   ├── detetive_forense/              # Deception
│   ├── coup/                          # Coup
│   ├── uno/                           # UNO
│   ├── fishing/                       # Fishing
│   ├── flip7/                         # Flip 7 + Livro de Regras PT-BR
│   ├── scout/                         # Scout + Livro de Regras PT-BR
│   ├── the_mind/                      # The Mind
│   └── rats_relics/                   # Rats & Relics
└── app/                               # Aplicativo Flutter (Windows, macOS, Linux, Android, iOS)
    ├── windows/ & macos/ & linux/     # Runners nativos de Computador com ícone oficial
    ├── android/ & ios/                # Runners nativos Mobile
    ├── bin/online_server.dart         # Servidor Online dedicado (WS /ws/online p/ 8 jogos)
    ├── assets/                        # Assets otimizados dos 8 jogos e ícones do Hub
    └── lib/
        ├── core/                      # Rede Internet (persistente + Host PC) & Wi-Fi/LAN, Voz WebRTC STUN
        ├── online/                    # Motor do servidor multiplayer unificado (OnlineHubServer)
        ├── hub/                       # Biblioteca visual extensível + Convite 1-clique (HUB|...)
        └── games/                     # 8 módulos 100% isolados (models, data, engine, network, ui)
```

## Jogos Disponíveis no Hub (8 Jogos)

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

### 8. Rats & Relics (`games/rats_relics`)
- 2 a 3 jogadores, 30 cartas de **Ratos** (9 tipos: Eremita, Caçadora, Ladino, Mercador, Armadilheiro, Sacerdote, Bobo da Corte, Bruxa e Rei) + 30 cartas de **Relíquias** (Berloques `T`, Armas `W`, Arcanos `A`).
- **Modo 3 jogadores oficial:** substitui automaticamente Coroas e Machados por **Cetros** (vitória com 6 ratos) e **Adagas** (mata 1 rato), com eliminação pelo Espelho sem disparar Armadilheiro.
- **Motor completo de regras e cadeias:** condições de jogo sem autossatisfação, sacrifícios e descartes simultâneos, prioridade do jogador ativo, escolha da ordem de efeitos, vitória instantânea por Coroa/Cetro/Foice/Lanterna, baralhos empilhados com animação de compra, descartes abertos, Bots táticos e guia completo traduzido para PT-BR.

## Recursos Compartilhados pelo Hub
- **Multiplayer pela Internet (Cross-Play PC + Celular) + Wi-Fi Local:** salas com código de 4 letras, lista de salas abertas ao vivo, convite 1-clique (`HUB|...`), servidor online embutido direto no PC e salvamento automático do servidor.
- **Chat de Voz integrado pela Internet & LAN (sem retorno):** áudio WebRTC peer-to-peer com STUN, cancelamento de eco, sem loopback da própria voz, animação de volume no microfone, viva-voz/Bluetooth e sobreposição lateral estilo Discord.
- **Experiência Nativa em Cada Plataforma:** janela desktop redimensionável com ícone oficial no PC e modo tela cheia imersivo no Android/iOS.

## Como Executar os Testes

```bash
cd app
flutter analyze
flutter test
```
