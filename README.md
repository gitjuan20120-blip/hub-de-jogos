# Detetive Forense (Android APK & iOS)

Aplicativo multiplataforma em **Flutter** (Android e iOS) fiel às regras em [`Regras do jogo.txt`](./Regras%20do%20jogo.txt), utilizando **todas as 327 imagens originais** fornecidas na pasta do projeto sem alterar o conteúdo original das cartas.

## Funcionalidades Implementadas

- **Regras Completas (4 a 12 jogadores):**
  - Distribuição exata de cartas de jogador (Regras 2.1 – 2.9): Cientista Forense, Assassino, Cúmplice, Testemunha e Investigadores.
  - Preparação do cenário com 4 Armas do Crime + 4 Pistas do Crime por jogador, escolha secreta do Assassino com apoio do Cúmplice, revelação à Testemunha sem identificar quem é quem.
  - Jogabilidade do Cientista Forense com **Causa da Morte**, escolha de 1 dentre os **4 Locais do Crime**, 2 Pistas Marrons iniciais (nunca evento na 1ª rodada), marcação com o **Marcador de Bala** (`bala.jpg`), e até 6 cartas na mesa ao fim das 3 rodadas.
  - **Distintivo** (`distintivo.jpg`) utilizável a qualquer momento durante a investigação, com **Caçada à Testemunha** em partidas de 5 a 12 jogadores.
  - Todos os **5 Eventos Especiais** totalmente jogáveis: *Contagem Regressiva*, *Evidência Excluída* (sentido anti-horário protegendo a Evidência-chave do Assassino), *Pista Falsa*, *Pista Valiosa* e *Testemunho Secreto*.
- **Multiplayer Wi-Fi (Primário) e LAN:**
  - Prioriza automaticamente a interface **Wi-Fi** como fonte primária de conexão, com suporte completo a **LAN**.
  - Servidor WebSocket + descoberta automática UDP embutido diretamente no app do Anfitrião (sem servidor externo!).
  - Entrada rápida com 1 toque nas salas descobertas na rede ou conexão direta por `IP:Porta`.
- **Chat de Voz Integrado com Mute:**
  - Áudio peer-to-peer WebRTC operando 100% na rede Wi-Fi/LAN local (sem servidores STUN/TURN externos).
  - Botão persistente de **Mutar / Desmutar Microfone** sincronizado com todos os jogadores da mesa.
- **Zoom Interativo nas Cartas:**
  - Toque em qualquer carta de qualquer jogador (Armas ou Pistas) ou em qualquer carta do Cientista Forense (com a Bala visível) para abrir o visualizador fullscreen com gestos pinch-to-zoom (1x–5x), duplo toque e controles `− / + / 100%`.
- **Privacidade Total (Requisito Não-Funcional):**
  - **Zero coleta de dados**, zero telemetria, zero analytics, zero login obrigatório e zero comunicação com servidores externos. Toda a partida ocorre apenas na memória local dos dispositivos conectados ao Wi-Fi/LAN.

## Instalação

### Android (APK)
- O APK pronto para instalação encontra-se na pasta `releases/detetive-forense.apk` (ou compilado via `cd app && flutter build apk --release`).
- Transfira o `.apk` para o celular Android e autorize a instalação de fontes desconhecidas.

### iOS (iPhone / iPad)
- O projeto nativo iOS está completo em `app/ios/` com todas as permissões configuradas em `Info.plist` (`NSMicrophoneUsageDescription`, `NSLocalNetworkUsageDescription`, `NSBonjourServices`, `NSAllowsLocalNetworking`).
- Para instalar em um iPhone/iPad via Mac com Xcode:
  ```bash
  cd app
  flutter pub get
  flutter build ios --release
  ```
  Ou abra `app/ios/Runner.xcworkspace` no Xcode, selecione sua equipe de desenvolvimento (Apple ID) e clique em **Run**.
- O workflow `.github/workflows/build.yml` também compila automaticamente o APK Android e o build iOS no GitHub Actions.

## Como Executar os Testes

```bash
cd app
flutter analyze
flutter test
```
