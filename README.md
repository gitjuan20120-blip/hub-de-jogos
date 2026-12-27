# Hub de Jogos — Biblioteca Multiplayer Online & Wi-Fi (Navegador, Android & iOS)

Aplicativo multiplataforma em **Flutter** (Web Online, Android e iOS) estruturado como uma **Biblioteca / Hub extensível de 8 jogos de tabuleiro**, onde cada jogo possui sua própria pasta isolada de regras, modelos, motor, rede e telas.

## Download Direto & Versão Web Online

Os botões abaixo apontam sempre para a compilação mais recente publicada automaticamente pelo GitHub Actions:

<p align="left">
  <a href="https://gitjuan20120-blip.github.io/hub-de-jogos/">
    <img src="https://img.shields.io/badge/Jogar%20no%20Navegador-GitHub%20Pages-4F46E5?style=for-the-badge&logo=googlechrome&logoColor=white" alt="Jogar no Navegador" />
  </a>
  &nbsp;
  <a href="https://render.com/deploy?repo=https://github.com/gitjuan20120-blip/hub-de-jogos">
    <img src="https://img.shields.io/badge/Hospedar%20Online%20Gr%C3%A1tis-Deploy%20no%20Render-00C7B7?style=for-the-badge&logo=render&logoColor=white" alt="Deploy no Render" />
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
  <a href="https://github.com/gitjuan20120-blip/hub-de-jogos/releases/latest">
    <img src="https://img.shields.io/badge/Ver%20Todas%20as%20Vers%C3%B5es-GitHub%20Releases-24292F?style=for-the-badge&logo=github&logoColor=white" alt="Ver GitHub Releases" />
  </a>
</p>

> **Como jogar online no navegador com amigos (Cross-Play Web + Celular):**
> 1. **Hospedagem Grátis na Nuvem (1 clique):** clique em **Hospedar Online Grátis (Deploy no Render)** — o repositório já inclui `Dockerfile` e `render.yaml` que servem o aplicativo Web **e** o servidor multiplayer WebSocket (`/ws/online`) na mesma URL pública (`https://seu-hub.onrender.com`).
> 2. **Rodar no seu PC / Servidor próprio:**
>    ```bash
>    cd app
>    flutter build web --release
>    dart run bin/online_server.dart 8080
>    ```
>    Abra `http://localhost:8080` no navegador, crie uma sala em qualquer um dos **8 jogos**, copie o **Link da Sala** (ou Código de 4 letras) e envie para seus amigos!
> 3. **Cross-Play com Android / iOS:** no aplicativo do celular, toque no botão **SERVIDOR** no topo do Hub e cole a URL do seu servidor online para jogar junto com quem está no navegador!
> 4. **Instalação Mobile:**
>    - **Android (`.apk`):** toque em **Baixar para Android**, abra o arquivo e permita fontes desconhecidas.
>    - **iOS (`.ipa` não assinado):** toque em **Baixar para iOS** e instale com **AltStore**, **Sideloadly** ou **TrollStore**.

## Estrutura Modular do Repositório

```text
├── Dockerfile                         # Build unificado Flutter Web + Servidor Online Dart
├── render.yaml                        # Deploy 1-clique gratuito no Render.com
├── games/                             # Documentação e regras de cada jogo em pastas separadas
│   ├── detetive_forense/              # Deception
│   ├── coup/                          # Coup
│   ├── uno/                           # UNO
│   ├── fishing/                       # Fishing
│   ├── flip7/                         # Flip 7 + Livro de Regras PT-BR
│   ├── scout/                         # Scout + Livro de Regras PT-BR
│   ├── the_mind/                      # The Mind
│   └── rats_relics/                   # Rats & Relics
└── app/                               # Aplicativo Flutter + Servidor Online em Dart puro
    ├── bin/online_server.dart         # Servidor Online unificado (HTTP Web + WS /ws/online p/ 8 jogos)
    ├── assets/                        # Assets otimizados dos 8 jogos e ícones do Hub
    └── lib/
        ├── core/                      # Rede Online & Wi-Fi/LAN, Voz WebRTC (STUN + LAN), Baralhos
        ├── online/                    # Motor do servidor multiplayer unificado (OnlineHubServer)
        ├── hub/                       # Biblioteca visual extensível + deep-link (?game=&room=)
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
- **Multiplayer Online no Navegador + Wi-Fi Local:** salas com código de 4 letras, lista de salas abertas ao vivo, link clicável de convite (`?game=...&room=...`) e fallback local com Bots.
- **Chat de Voz integrado (sem retorno):** áudio WebRTC peer-to-peer com STUN (Internet + LAN), cancelamento de eco, sem loopback da própria voz, animação de volume no microfone, viva-voz/Bluetooth e sobreposição lateral estilo Discord.
- **Modo Tela Cheia Imersivo (Android e iOS):** oculta automaticamente a barra de navegação durante a partida.

## Como Executar os Testes

```bash
cd app
flutter analyze
flutter test
```
