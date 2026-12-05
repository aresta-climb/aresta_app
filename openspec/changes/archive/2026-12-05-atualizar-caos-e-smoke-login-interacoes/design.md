# Design

## Context

Conforme descrito em `proposal.md` (*Why*), tanto o **Robô Caótico** (`frontend/test/caos/`) quanto o **Smoke Test Pós-Build** (`frontend/lib/services/smoke_ci/` e `frontend/tool/release_tools/`) já validam a estrutura básica de login e caderneta, mas ficaram defasados frente às adições recentes de foto de perfil/avatar, pílulas rápidas de voto de grau, edição/exclusão de alertas e comentários pelo autor, resolução com *"Desfazer"*, bolhas de alerta no `MapaInterativoPage`, atalho de configurações no login e escopo global de 5 idiomas (`EscopoIdiomaApp`). Além disso, sessões curtas iniciadas exclusivamente na `HomePage` impedem o Robô Caótico de exercitar estados profundos de forma consistente.

## Goals / Non-Goals

**Goals:**
- Garantir cobertura determinística, hermética (zero chamadas de rede externa) e 100% livre de mocks de classes internas para todos os fluxos novos de login, perfil e interações comunitárias.
- Preservar integralmente a propriedade de *shrinking* por busca binária (`EncolhedorCaminhoCrash` / `ddmin`) e o formato serializado `ReceitaCrashRobo`.
- Manter 100% de pureza binária física nos pacotes oficiais de loja (`.aab` e `.ipa`) inspecionados por `AuditorBinarioLoja`.
- Introduzir verificação fail-fast de cobertura funcional mínima em campanhas longas (`>= 60s`) do Robô Caótico.

**Non-Goals:**
- Alterar contratos de produção das tabelas Supabase ou schemas Protobuf (`croqui.proto` / `indice.proto`).
- Introduzir dependências de pacotes externos de automação nativa (como Appium ou Maestro) no CI.

## Decisions

### 1. Biblioteca `test-only` `SeletorFotoPerfilFake` + Gancho Condicional em Emulador/Simulator
- **Decisão:**
  - Para testes em VM e Robô Caótico, criar `frontend/test/fakes/seletor_foto_perfil_fake.dart` (com `seletor_foto_perfil_fake_test.dart`) implementando `SeletorFotoPerfil`, configurável para retornar um WebP `256x256` sintético em Data URI, `null` (cancelamento) ou erro simulado.
  - Para o Smoke Test Pós-Build em emulador Android e iOS Simulator, interceptar `selecionarFotoPerfil` no canal `app.escalada.croquis/seletor_midia` apenas quando a sessão de smoke em loopback estiver ativa (`BuildConfig.ARESTA_SMOKE_CI && ehEmuladorAndroid() && extrairConfiguracaoSmokeValida() != null` no Android; `#if targetEnvironment(simulator)` com `obterConfiguracaoSmokeSimulator() != null` no iOS), gerando em memória um bitmap `256x256` válido.
- **Racional e Alternativas:** Abrir o `Intent.ACTION_GET_CONTENT` / `UIImagePickerController` real no CI travaria o processo aguardando interação humana fora da árvore Flutter. Como `BuildConfig.ARESTA_SMOKE_CI` é `false` no `.aab` (eliminado pelo R8) e `#if targetEnvironment(simulator)` é excluído da compilação `iphoneos` (`.ipa`), os binários de loja permanecem fisicamente intocados.

### 2. Destravamento de Profundidade no Robô Caótico preservando `ddmin`
- **Decisão:**
  1. **Pontos de partida variados por `seed`:** No `AmbienteAppCaos`, usar `seed % N` após montar `TreeNavigationWrapper` para posicionar deterministicamente o estado inicial entre `HomePage`, `LoginPage`, `ViaPage` (com alertas/comentários), `MapaInterativoPage` (com POIs e bolhas de alerta), `CadernetaPage` e aba `Explorar`. Como essa navegação inicial faz parte de `montarCenarioComSeed(dataset, seed)`, o replay do `EncolhedorCaminhoCrash` parte exatamente do mesmo ponto inicial sem adicionar complexidade ao histórico de passos!
  2. **Fila de passos elementares planejados (`_filaPassosPlanejados`):** Quando o robô está na `LoginPage` e sorteia testar OTP completo, ele enfileira 4 `PassoRobo` atômicos normais (`digitarTexto` no e-mail → `tap` enviar → `digitarTexto` no código OTP → `tap` confirmar) que são consumidos um por iteração e gravados normalmente em `historicoPassos`. Assim, o `ReceitaCrashRobo` continua contendo apenas `PassoRobo` atômicos simples.
  3. **Novos seletores e gestos:** Incluir `SnackBarAction` e `PopupMenuButton` nos tipos clicáveis, e suportar arrastos bidimensionais (`deslocamentoDx`, `deslocamentoDy`) sobre `InteractiveViewer` e `SuperficieGloboExplorar`.

### 3. Metas Mínimas de Visitação (`MetricasCoberturaCampanha`)
- **Decisão:** Adicionar em `MotorRoboCaotico` / `RelatorioCampanhaRobo` um coletor leve de marcos observáveis durante a execução da campanha (`loginOtpConcluido`, `viaVisitada`, `mapaInterativoVisitado`, `cadernetaVisitada`, `interacoesMutadas`). Quando `duracaoMaxima >= const Duration(seconds: 60)` e `falhasUnicas.isEmpty`, validar que todos os marcos críticos tiveram contagem `>= 1`, lançando falha descritiva caso algum fluxo tenha ficado inalcançável.
- **Racional:** Evita regressões silenciosas em que mudanças futuras de layout ou chaves bloqueiem o robô na superfície sem disparar exceções.

### 4. Mapa Topográfico Sintético e Storage Loopback no `ServidorSmokeCi`
- **Decisão:**
  - Gerar em memória um PNG válido mínimo (`64x64`) e um `Mapa` Protobuf v5 em `_gerarArtefatosProtobufSmoke()` com `larguraMapa = 1000`, `alturaMapa = 1000`, um `Mapa_PontoDeInteresse` (caixa/polígono) e uma `Mapa_Referencia` apontando para `viaSmokeCi0001`, servindo o arquivo de imagem em `/croquis/serra_smoke_ci/...`. Mesma estratégia aplicada em disco temporário na `FabricaDatasetCaos`.
  - Implementar em `ServidorSmokeCi` as rotas `POST /storage/v1/object/avatars/<caminho>` e `GET /storage/v1/object/public/avatars/<caminho>`, além de persistir `avatar_url` em `/rest/v1/perfis` e `/auth/v1/user`, e responder `200` com snapshot válido em `/rest/v1/estado_clima_picos` e `/rest/v1/snapshots_altimetria_picos`.

```mermaid
flowchart TD
    subgraph Caos["AmbienteAppCaos + MotorRoboCaotico"]
        Seed["Seed da Sessão"] --> Idioma["EscopoIdiomaApp (pt/es/en/de/nl)"]
        Seed --> Partida["Ponto de Partida (Home / Login / Via / Mapa / Caderneta / Explorar)"]
        Partida --> Motor["Passos Elementares (Tap, Texto/OTP, Scroll, Drag 2D, SnackBarAction)"]
        Motor --> Cobertura["RelatorioCampanhaRobo (Falhas Únicas + Metas >= 60s)"]
    end

    subgraph Smoke["Smoke Pós-Build (Emulador Android / iOS Simulator)"]
        App["main_smoke_ci.dart (EscopoIdiomaApp)"] --> Piloto["PilotoArvoreUiSmoke + ExecutorJornadaSmoke"]
        Piloto --> Nativo["Canais Nativos Virtualizados (OIDC + PKCE + Foto 256x256)"]
        Piloto --> Loopback["ServidorSmokeCi (Auth + Perfis + Storage Avatar + Fila + Mapa + Clima)"]
    end
```

## Risks / Trade-offs

- **[Risco] Tempo total da jornada de Smoke CI exceder o timeout em emuladores lentos** → Mitigação: Manter todas as interações novas enxutas sobre o mesmo croqui `serra_smoke_ci` já carregado (adicionando ~4–6 segundos à jornada atual, bem abaixo do `timeoutJornada` de `150s`).
- **[Risco] `NetworkImage` do avatar no Flutter disparar erro assíncrono caso o servidor local feche antes da decodificação da imagem** → Mitigação: Servir bytes PNG/WebP reais válidos na rota `GET /storage/v1/object/public/avatars/...` do `ServidorSmokeCi` e aguardar estabilização de quadros antes de encerrar a jornada.
- **[Risco] Falsos positivos no Robô Caótico por cliques em links externos (WhatsApp/Instagram/Vídeos)** → Mitigação: Manter `UrlLauncher` sob controle determinístico no ambiente de testes sem abrir navegadores externos do host.
