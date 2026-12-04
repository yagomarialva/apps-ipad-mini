# 📱 apps-ipad-mini

Ecossistema de **aplicativos nativos em Objective-C / UIKit (32-bit `armv7`, iOS 8.4+)** e utilitários para **iPad mini 1 (iOS 8.4.1)** e **iPod touch 2G (iOS 4.2.1)**, integrados diretamente às APIs do homelab.

---

## 🖥️ Sistemas do Servidor & Prints

### 1. Hestia (`:8002` / `:3005`) — Listas de Compras, Despensa & IA
![Hestia](docs/screenshots/hestia.png)
- **App iPad**: `Hestia` (`com.yagobentes.Hestia`)
- **Identidade**: `#FCF9F2` + Coral `#FF6B6B` + Laranja `#FCA311`
- **Funcionalidades**: criação e marcação de listas de compras, controle de despensa, geração de listas a partir da despensa e via Hestia IA.

### 2. Minerva (`:3004`) — Biblioteca & Envio para Kindle
![Minerva](docs/screenshots/minerva.png)
- **App iPad**: `Minerva` (`com.yagobentes.Minerva`)
- **Identidade**: Tema Kindle (`#F6F4EE` papel, `#232F3E` navy, `#E47911` âmbar) com ícone da coruja oficial
- **Funcionalidades**: estante com capas dos livros (com conversão automática `.webp` → JPEG via proxy), busca e download para o servidor, fila de downloads, conversão e envio direto para o Kindle (`POST /api/send-kindle`).

### 3. Ares (`:6883` / `:8083`) — Música, Playlists & Streaming
![Ares](docs/screenshots/ares.png)
- **App iPad**: `Ares` (`com.yagobentes.Ares`)
- **Identidade**: Cyberpunk Neon (`#0B0C14` + Neon Pink `#FF127C` + Ciano `#00BFFF`)
- **Funcionalidades**: streaming nativo via `AVPlayer`, mini-player persistente acima da tab bar, tela *Now Playing*, playlists, busca e fila de downloads.

### 4. CineVault (`:3011` / `:3010`) — Catálogo de Filmes, Séries & Torrents
![CineVault](docs/screenshots/cinevault.png)
- **App iPad**: `CineVault` (`com.yagobentes.CineVault`)
- **Identidade**: Dark Glassmorphism (`#0A0A0F` + `#1A1A2E` + Vermelho `#E50914` + Dourado IMDb `#F5C518`)
- **Funcionalidades**: grade de pôsteres (*Em Alta*, *Populares*, *Top*, *Recentes*), séries, busca, cópia de links Magnet e consulta de legendas.

### 5. Mr. Scrapper (`:8010` / `:4200`) — Banco de Vídeos & Scraper
![Mr. Scrapper](docs/screenshots/mrscrapper.png)
- **App iPad**: `MrScrapper` (`com.yagobentes.MrScrapper`)
- **Identidade**: Dark Violet-Blue (`#0A0A0F` + `#7C3AED` + `#2563EB`)
- **Funcionalidades**: grade 16:9 com thumbnails, player nativo `MPMoviePlayerViewController` e painel de controle para iniciar/parar o scraper.

### 6. Dioniso (`:9101`) — Streaming & Download Offline dos HDs (Alternativa ao Jellyfin)
- **App iPad**: `Dioniso` (`com.yagobentes.Dioniso`)
- **Funcionalidades**: substitui o Jellyfin (incompatível com iOS 8.4.1), agrupando filmes, séries, animes e torrents por título e temporada. Faz streaming direto (`HTTP 206`) para `.mp4` H.264 e conversão em tempo real via `ffmpeg` (incluindo áudio `AC3 5.1` → `AAC estéreo` e vídeos `HEVC`/`MPEG-4` → `H.264`). Permite baixar vídeos para assistir **offline** no iPad.

### 7. ServerMonitor (`:9100`) — Monitor de Mesa Always-On
- **App iPad**: `ServerMonitor` (`com.yagobentes.ServerMonitor`)
- **Funcionalidades**: mantém a tela do iPad sempre acesa (`Tela Ativa: ON`) exibindo CPU, RAM, discos, temperatura, status das APIs e containers Docker em tempo real (atualização a cada 3s).

*(Infraestrutura adicional no servidor: Portainer `:9000`)*
![Portainer](docs/screenshots/portainer.png)

---

## 📋 Compatibilidade de Dispositivos

| Dispositivo | Arquitetura | iOS | Projetos Compatíveis |
|---|---|---|---|
| **iPad mini 1** (`iPad2,5`) | `armv7` (32-bit) | `8.4.1` (Jailbreak) | `ipad-native-apps/*`, `PocketReader`, `NativeWebApps`, `ipad-mars` |
| **iPod touch 2G** (`iPod2,1`) | `armv6` | `4.2.1` (Jailbreak) | `ipod-touch-2g-mars` (`mars_main.c`) |

---

## ⚙️ Passo a Passo de Configuração e Uso

### 1. Pré-requisitos no Mac
```bash
brew install libimobiledevice ideviceinstaller ldid
```
- Ter o **Xcode** (ou Command Line Tools) e o SDK `iPhoneOS10.3.sdk` (ex.: em `~/theos/sdks/iPhoneOS10.3.sdk`).
- O iPad/iPod deve estar com **Jailbreak** (ex.: EverPwnage) e conectado via cabo USB.

### 2. Serviços auxiliares no Servidor (`YOUR_SERVER_IP`)
Além dos containers Docker (`Hestia`, `Minerva`, `Ares`, `CineVault`, `Mr. Scrapper`), os apps `ServerMonitor`, `Dioniso` e o proxy de capas do `Minerva` utilizam dois serviços leves em Python no servidor:
- **Telemetria (`:9100`)**: `~/server-monitor-api/monitor_server.py`
- **Mídia HD & Proxy de Imagens (`:9101`)**: `~/jellyfin-ipad-api/media_server.py`

### 3. Executar o Wizard de Instalação
Conecte o iPad ou iPod na USB, desbloqueie a tela, toque em **Confiar** e execute:

```bash
chmod +x install_wizard.sh
./install_wizard.sh
```

O wizard detecta automaticamente o modelo e a versão do iOS na USB, valida a compatibilidade e permite:
1. Instalar **todos** os apps compatíveis de uma vez;
2. Instalar apenas um app específico;
3. Trocar o IP do servidor (`YOUR_SERVER_IP`) nos códigos-fonte antes de compilar;
4. Listar os apps já instalados no dispositivo.
