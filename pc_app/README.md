# Hub de Jogos — Edição PC (`pc_app`)

Aplicativo de computador (**Windows x64**) criado como um **projeto totalmente separado** do aplicativo mobile (`../app`), mantendo **100% de compatibilidade Cross-Play** (Online P2P WebRTC, Wi-Fi Local e Chat de Voz) com jogadores no **Android** e **iOS**.

## Estrutura pensada para layouts próprios de PC

```text
pc_app/
├── lib/
│   ├── main.dart                     # Entrada dedicada do aplicativo Desktop
│   └── desktop/
│       ├── pc_desktop_shell.dart     # Shell principal (barra lateral, busca, filtros, inspetor lateral)
│       ├── pc_game_catalog.dart      # Registro dos 9 jogos e slots de layout PC
│       ├── pc_game_stage.dart        # Barra superior Desktop + alternador Widescreen/Mesa
│       ├── pc_quick_join_screen.dart # Entrada rápida Cross-Play por código P2P (PC <-> Celular)
│       └── games/                    # (Futuro) Layouts exclusivos de PC por jogo!
├── tool/
│   └── sync_assets.ps1               # Sincroniza assets compartilhados de ../app/assets
└── windows/                          # Runner nativo Windows (ícone, janela 1280x800)
```

### Como criar um layout próprio de PC para qualquer jogo no futuro
1. Crie a tela exclusiva de desktop em `pc_app/lib/desktop/games/<jogo>/` importando apenas o **controlador e modelos** do pacote `detetive_forense` (ex.: `UnoSessionController`, `CnSessionController`).
2. Atualize o `pcLayoutBuilder` daquele jogo em `pc_app/lib/desktop/pc_game_catalog.dart`.
3. O aplicativo mobile (`app/`) permanece intacto, e PC + Android + iOS continuam jogando na mesma sala normalmente!
