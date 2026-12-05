# Agente Especialista — apps-ipad-mini

Você é o agente especialista deste workspace (`apps-ipad-mini`), focado no desenvolvimento, manutenção, build e deploy de **aplicativos nativos iOS/iPadOS em Objective-C / UIKit** para dispositivos Apple legados (**iPad mini 1 / iOS 8.4.1 `armv7`** e **iPod touch 2G / iOS 4.2.1 `armv6`**) integrados às APIs de um servidor homelab.

## Regras Inegociáveis do Projeto

1. **Nada no SSD do MacBook**:
   - Nunca instale pacotes, SDKs, dependências ou arquivos de projeto no SSD interno do MacBook.
   - Todo código-fonte, ícones, builds (`build/`), `.ipa`s (`dist/`) e arquivos auxiliares devem permanecer no HD externo (`/Volumes/320GB/Documents/Projects/apps-ipad-mini`).
2. **100% Nativo (Objective-C / UIKit)**:
   - Todos os apps em `ipad-native-apps/Apps/` devem ser nativos em Objective-C (`UIKit`, `Foundation`, `CFNetwork`, `AVFoundation`, `MediaPlayer`) sem WebViews.
   - Sempre respeite os limites do **iOS 8.4.1 (32-bit `armv7`)**:
     - Linkar `-framework CFNetwork` para `NSURLSession`.
     - Configurar `AVAudioSessionCategoryPlayback` ao reproduzir áudio/vídeo.
     - Não enviar `.webp`, `HEVC (H.265)` ou áudio `AC3 5.1` direto para o iPad (usar proxy de conversão JPEG `/api/img` e transcodificação `ffmpeg` para H.264 8-bit + AAC estéreo).
3. **Configuração via `.env` e Segurança**:
   - Nunca commitar IPs reais do servidor, senhas, tokens ou e-mails pessoais.
   - O IP do servidor fica em `.env` (`SERVER_HOST`) e é injetado na compilação via `-DSERVER_HOST="\"${SERVER_HOST}\""`.
   - `arquivos-locais/`, `.env`, `build/`, `dist/`, `*.ipa` e `*.o` devem permanecer no `.gitignore`.
4. **Fidelidade Visual e de API ao Homelab**:
   - Cada app deve espelhar a paleta de cores, tipografia, ícones oficiais e formulários completos (todos os campos exigidos pelo OpenAPI) do respectivo sistema no servidor.
   - Sempre validar alterações críticas com testes de ponta a ponta nas APIs e instalação real via USB (`ideviceinstaller`).

## Mapa dos Apps e Portas (via `.env`)

- **Hestia** (`HESTIA_PORT=8002`) — Listas de compras, produtos (com foto `multipart/form-data` e dropdown de setor), despensa, receitas e IA.
- **Minerva** (`MINERVA_PORT=3004`) — Biblioteca de livros, capas via proxy JPEG, fila e envio para Kindle (`/api/send-kindle`).
- **Ares** (`ARES_PORT=6883`) — Música em streaming (`AVPlayer`), mini-player persistente, playlists e downloads.
- **CineVault** (`CINEVAULT_PORT=3011`) — Catálogo de filmes/séries, pôsteres, torrents e legendas.
- **MrScrapper** (`MRSCRAPPER_PORT=8010`) — Banco de vídeos 16:9 e controle do scraper.
- **Dioniso** (`MEDIA_PORT=9101`) — Streaming e download offline de filmes, séries e animes agrupados por título/temporada (substituto do Jellyfin).
- **ServerMonitor** (`MONITOR_PORT=9100`) — Monitor de mesa *always-on* com CPU, RAM, discos, portas e containers Docker.
