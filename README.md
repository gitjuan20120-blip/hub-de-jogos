# Hub de Jogos — Biblioteca Multiplayer Wi-Fi (Android APK & iOS)

Aplicativo multiplataforma em **Flutter** (Android e iOS) estruturado como uma **Biblioteca / Hub extensível de jogos de tabuleiro**, onde cada jogo possui sua própria pasta isolada de regras, modelos, motor, rede e telas.

## Estrutura Modular do Repositório

```text
├── games/                             # Documentação e regras de cada jogo em pastas separadas
│   ├── detetive_forense/
│   │   ├── README.txt
│   │   └── Regras do jogo.txt
│   ├── coup/
│   │   └── README_COUP.txt
│   └── uno/
│       └── README_UNO.md
└── app/                               # Aplicativo Flutter (Hub + jogos modulares)
    ├── assets/
    │   ├── hub/                       # Ícones exibidos no Hub
    │   ├── cards/ & items/            # Assets originais do Detetive Forense
    │   ├── games/coup/                # Assets originais do Coup (6 personagens, moedas, regras)
    │   └── games/uno/                 # Assets originais do UNO (baralho completo e verso)
    └── lib/
        ├── core/                      # Rede Wi-Fi/LAN, Voz WebRTC sem retorno, Overlay estilo Discord
        ├── hub/                       # Biblioteca visual extensível de jogos
        └── games/
            ├── detetive_forense/      # Código completo e isolado do Detetive Forense
            ├── coup/                  # Código completo e isolado do Coup
            └── uno/                   # Código completo e isolado do UNO
```

## Jogos Disponíveis no Hub

### 1. Detetive Forense (`games/detetive_forense`)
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
