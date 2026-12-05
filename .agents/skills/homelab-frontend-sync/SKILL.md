---
name: homelab-frontend-sync
description: >-
  Inspeciona os sistemas do servidor homelab (OpenAPI, schemas, CSS/design tokens e ícones/SVGs)
  para manter os apps nativos do iPad sincronizados com as alterações de backend e identidade visual
  dos frontends web, incluindo testes de ponta a ponta.
---

# Homelab Frontend & API Sync

Use esta skill sempre que algum sistema do servidor sofrer alterações de API ou visual e precisar ser refletido nos apps do iPad.

## Fluxo de Sincronização

1. **Inspecionar Backend (OpenAPI / Rotas)**:
   - Consultar `http://${SERVER_HOST}:<PORT>/openapi.json` (FastAPI) ou ler os arquivos de rotas (Go/Express) no servidor.
   - Conferir `requestBody` exato: verificar se o endpoint exige `application/json` ou `multipart/form-data` (como upload de foto em `/api/v1/products`), campos obrigatórios (`product_id`, `theme`, etc.) e tipos de arrays/objetos.
2. **Inspecionar Frontend (Cores, Layout e Opções)**:
   - Ler `globals.css`, `styles.scss` ou `index.css` do frontend ativo (conferindo o diretório real via `docker inspect` para evitar pastas antigas).
   - Extrair listas fixas de selects/dropdowns (ex.: `PRODUCT_TYPES` para o seletor de setor do Hestia).
3. **Extrair e Renderizar Ícones Oficiais**:
   - Se o frontend tiver PNG (`Ares`): redimensionar com `sips -z` para `76x76`, `152x152` e `120x120`.
   - Se tiver SVG (`Minerva`, `Hestia`): converter com `qlmanage -t -s 152` e redimensionar com `sips` (removendo o `.svg.png` temporário depois).
   - Se usar favicon emoji/texto: renderizar com `render_emoji_icons.swift`.
4. **Teste de Ponta a Ponta (E2E)**:
   - Antes de finalizar, testar os fluxos reais (`POST` criar -> `GET` listar -> `PATCH/PUT` atualizar -> `DELETE` limpar) contra a API ativa do servidor.
   - Confirmar que nenhum IP real (`192.168.*`) ou senha foi adicionado fora do `.env`.
