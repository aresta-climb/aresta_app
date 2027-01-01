# Proposta: Fichas de Loja como Código (9 Idiomas), `release_notes` JSON Estrito e Sincronização de Lojas (`PMA-0055` — PR 5b)

## Governança PMA
- **PMA aprovada**: `PMA-0055` (`frontend/lib/aresta_api/pmas/PMA-0055-internacionalizacao-web-emails-lojas-ecossistema.md` + `frontend/lib/aresta_api/pmas/anexos/PMA-0055-anexo-tecnico.md`, seções 4.1, 4.2, 4.3 e 6 — Fatia PR 5b).
- **Dependências de contrato/merge**: `aresta-climb/aresta_api#66` (`catalogoIdiomasOficiaisAresta` com `localeGooglePlay`, `localeAppStore` e `prefixoWeb`), `aresta-climb/arestaclimb.com#51` (URLs localizadas `/politica-de-privacidade`, `/contato`, `/app`) e `aresta-climb/aresta_app#138` (PR 5a empilhado).

## Por quê
1. **Descoberta global nas lojas sem trabalho manual em 18 formulários**: o aplicativo já suporta os 9 idiomas oficiais, mas as fichas da Google Play e da App Store Connect e as notas de lançamento (`release_notes`) ainda estavam restritas ao português (`whatsnew-pt-BR` e `'pt-BR'`/`'default'`). Versionar as 9 fichas em texto puro (`lojas/metadados/`) e exigir `release_notes` JSON estrito nos 9 idiomas fecha a paridade de distribuição global do Aresta Climb.
2. **Qualidade verificada no CI sem binários no Git**: proibir PNGs binários versionados em `lojas/`, validar limites duros de cada loja (Google Play `30`/`80`/`4000`, App Store `30`/`30`/`100`/`170`/`4000`, `release_notes <= 500` por idioma) e verificar URLs localizadas em `arestaclimb.com` em todo PR impede regressões e rejeições nas lojas antes do disparo de release.
3. **Publicação segura e auditável com pré-visualização**: o workflow manual `sincronizar_fichas_lojas.yml` (padrão `dry_run: true`, Actions pinadas por SHA-40) gera screenshots compostos em resolução oficial (`1080×1920` e `1320×2868`) como artifact de pré-visualização antes de qualquer envio atômico via Google Play `androidpublisher v3` e Fastlane `deliver`.

## O que muda
1. Criar `lojas/metadados/fichas/{pt-BR,en,es,fr,de,it,nl,ja,ar}.yaml` (SPDX MPL-2.0, texto puro sem PNGs binários no Git) e `lojas/metadados/screenshots/roteiro.yaml` (5 telas canônicas com legendas nos 9 idiomas e resoluções alvo).
2. Criar a biblioteca CLI testada `frontend/tool/release_tools/validador_lojas_e_release_notes.dart` (+ espelho `frontend/test/tool/release_tools/validador_lojas_e_release_notes_test.dart`) derivando todos os 9 locales diretamente de `catalogoIdiomasOficiaisAresta` (`aresta_api`) com os subcomandos `validar-fichas`, `validar-notas`, `gerar-whatsnew`, `gerar-notas-ios` e `gerar-metadados-lojas`.
3. Criar o orquestrador de captura em emulador KVM `frontend/tool/release_tools/orquestrador_captura_screenshots.dart` (+ espelho `frontend/test/tool/release_tools/orquestrador_captura_screenshots_test.dart`) e o entrypoint descartável `frontend/integration_test/captura_screenshots_lojas_main.dart` (confinado fora de `lib/`), o compositor `dart:ui` `frontend/tool/release_tools/compositor_screenshots_loja.dart` (+ espelho `frontend/test/tool/release_tools/compositor_screenshots_loja_test.dart` e runner `frontend/integration_test/executar_compositor_screenshots_test.dart`), e o publicador Python testado `frontend/tool/release_tools/publicar_fichas_google_play.py` (+ `frontend/tool/release_tools/publicar_fichas_google_play_test.py`).
4. Atualizar `.github/workflows/pr-code-validator.yml`, `.github/workflows/release_new_app_version.yml` (validação Fail-Early `< 10s` + validação canônica `aresta_api`), `.github/workflows/build_android.yml` (9 arquivos `whatsnew-<locale_google_play>`), `.github/workflows/submit_ios_review.yml` (passagem segura de `NOTAS_LANCAMENTO_JSON` por variável de ambiente, sem interpolação em shell) e `frontend/ios/fastlane/Fastfile` (`release_notes` nos 9 locales + nova lane `sincronizar_fichas`).
5. Criar `.github/workflows/sincronizar_fichas_lojas.yml` (`workflow_dispatch`, `dry_run: true` padrão, todas as Actions em SHA-40) e ampliar `frontend/test/architecture/pipeline_release_arquitetura_test.dart` para validar os novos contratos de CI, ausência de PNGs sob `lojas/` e paridade 1:1 das fichas.

## Fora de escopo
- Versionamento de imagens PNG binárias de screenshots no Git.
- Alteração nos documentos legais `.md` já existentes em `frontend/legal/repo/`.
- Execução real de publicação nas lojas (`dry_run: false`) — registrada como passo operacional pós-merge no relatório final.
