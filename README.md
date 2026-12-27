# Hub de Jogos — Aplicativo Multiplayer Wi-Fi (Android & iOS)

Aplicativo mobile nativo em **Flutter** para **Android** e **iOS**, estruturado como uma **Biblioteca / Hub extensível de 8 jogos de tabuleiro**, onde cada jogo possui sua própria pasta isolada de regras, modelos, motor, rede Wi-Fi e telas.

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
    <img src="https://img.shields.io/badge/Todas%20as%20Vers%C3%B5es-GitHub%20Releases-24292E?style=for-the-badge&logo=github&logoColor=white" alt="Ver GitHub Releases" />
  </a>
</p>

> **Como instalar e jogar via Wi-Fi:**
> - **Android (`.apk`):** baixe e instale diretamente no celular (habilite *Instalar apps desconhecidos* se solicitado).
> - **iOS (`.ipa` não assinado):** instale utilizando **AltStore**, **Sideloadly** ou **TrollStore**.
> - **Como jogar juntos:** conecte todos os celulares na **mesma rede Wi-Fi** (ou no roteador/hotspot de um dos celulares). Um jogador toca em **CRIAR SALA (WI-FI)** e os demais tocam em **ENTRAR EM SALA (WI-FI)** — a sala aparece automaticamente na tela!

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
│   └── rats_relics/                   # Rats & Relics
└── app/                               # Aplicativo Flutter (Android & iOS)
    ├── android/ & ios/                # Runners nativos Mobile com ícone oficial
    ├── assets/                        # Assets otimizados dos 8 jogos e ícone do Hub
    └── lib/
        ├── core/                      # Descoberta automática Wi-Fi, tema e chat de voz WebRTC
        ├── hub/                       # Biblioteca visual extensível dos 8 jogos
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
- **Multiplayer 100% Wi-Fi:** descoberta automática de salas na rede Wi-Fi com portas isoladas por jogo e conexão direta por IP como alternativa.
- **Chat de Voz integrado via Wi-Fi (sem retorno):** áudio WebRTC peer-to-peer local, cancelamento de eco, sem loopback da própria voz, animação de volume no microfone, viva-voz/Bluetooth e sobreposição lateral estilo Discord.
- **Tela Cheia Imersiva Mobile:** oculta automaticamente as barras do sistema no Android e iOS durante as partidas.

## Como Executar os Testes

```bash
cd app
flutter analyze
flutter test
```
