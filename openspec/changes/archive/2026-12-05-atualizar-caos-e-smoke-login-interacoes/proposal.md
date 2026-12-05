# Proposal

## Why

As funcionalidades mais recentes de login sem senha (atalho de configurações sem conta, troca entre os 5 idiomas no escopo global e seleção/upload de foto de perfil em WebP com exibição de avatar nos betas) e de interação comunitária (votação direta nas pílulas de grau `-2` a `+2`, bolhas de alerta Waze em croquis topográficos no `MapaInterativoPage`, edição/exclusão de alertas e comentários do autor e resolução com ação *"Desfazer"*) possuem pontos cegos tanto no **Robô Caótico** quanto no **Smoke Test Pós-Build**. Além disso, sessões curtas sempre iniciadas na `HomePage` com sorteio uniforme mantêm o Robô Caótico preso em telas rasas sem exercitar fluxos profundos ou exigir metas mínimas de cobertura funcional em campanhas pré-release.

## What Changes

- **Biblioteca `test-only` de Fake para Foto de Perfil e Isolamento Hermético:**
  - Criação de `SeletorFotoPerfilFake` (`frontend/test/fakes/seletor_foto_perfil_fake.dart` e respectivo `_test.dart`) retornando Data URI WebP `256x256` determinístico, cancelamento ou falha configurável conforme a `seed`.
  - Injeção de `SeletorFotoPerfilFake`, `ClienteClimaAltimetriaFake` e `EscopoIdiomaApp` (alternando os 5 idiomas iniciais por `seed`) no `AmbienteAppCaos`, eliminando chamadas HTTP externas acidentais durante campanhas.
- **Profundidade, Mapas Topográficos e Cobertura Garantida no Robô Caótico:**
  - Enriquecimento dos datasets `normal` e `toxico` (`FabricaDatasetCaos`) com `Mapa` Protobuf, imagem sintética local, `pontosDeInteresse` (polígonos e traçados vetoriais), `referencias` de vias e avatares públicos em perfis e comentários.
  - Variação determinística do ponto de partida da sessão por `seed` (`HomePage`, `LoginPage`, `ViaPage`, `MapaInterativoPage`, `CadernetaPage` e aba `Explorar`), aumento do orçamento padrão de passos por sessão (`45`), suporte a `SnackBarAction` (*"Desfazer"*), `PopupMenuButton`, arrastos 2D (`dx, dy`) em superfícies interativas (`InteractiveViewer` e `SuperficieGloboExplorar`) e sequências coordenadas de `PassoRobo` elementares para autenticação OTP (100% compatíveis com encolhimento `ddmin`).
  - Rastreamento de marcos funcionais no `RelatorioCampanhaRobo` com validação obrigatória de metas mínimas de cobertura em campanhas longas (`>= 60s`).
- **Expansão Ponta a Ponta do Smoke Test Pós-Build e Servidor Loopback:**
  - Suporte em `ServidorSmokeCi` para upload e leitura pública de avatares (`/storage/v1/object/avatars/...`), persistência de `avatar_url` em `/rest/v1/perfis` e `/auth/v1/user`, snapshots determinísticos de clima/altimetria (`/rest/v1/estado_clima_picos` e `/rest/v1/snapshots_altimetria_picos`) e `Mapa` Protobuf v5 com imagem PNG local e POI vinculado à via de smoke.
  - Retorno determinístico de avatar `256x256` no método `selecionarFotoPerfil` dentro das guardas exclusivas de emulador Android (`BuildConfig.ARESTA_SMOKE_CI && ehEmuladorAndroid()`) e iOS Simulator (`#if targetEnvironment(simulator)`), preservando 100% da pureza binária física dos pacotes `.aab` e `.ipa` auditados por `AuditorBinarioLoja`.
  - Envolvimento de `main_smoke_ci.dart` em `EscopoIdiomaApp` + `ServicoClimaAltimetria` local e ampliação de `ExecutorJornadaSmoke` para validar: atalho `btn_abrir_configuracoes_login` com troca de idioma, upload de foto de perfil no `DialogoEditarPerfil`, voto direto em pílula de grau, confirmação `+1` em bolha flutuante no `MapaInterativoPage`, edição de alerta do autor, resolução com acionamento de *"Desfazer"* e exclusão de comentário e alerta pelo autor.

## Capabilities

### New Capabilities
<!-- Nenhuma nova capability; estendemos as duas capabilities existentes de validação pré-release. -->

### Modified Capabilities
- `robo-caotico-testes-exploratorios`: Adiciona mapas topográficos e avatares aos datasets `normal`/`toxico`, isolamento hermético de foto/clima/5 idiomas por `seed`, variação determinística de tela inicial, descoberta de `SnackBarAction`/arrastos 2D/sequências elementares de OTP e metas mínimas obrigatórias de cobertura funcional em campanhas longas (`>= 60s`).
- `smoke-test-pos-build`: Estende o servidor local de loopback, os ganchos exclusivos de emulador/simulator e a jornada UI real pós-build para validar atalho de configurações/idiomas na tela de login, seleção e upload de foto de perfil no Storage, pílulas rápidas de voto de grau, bolhas de alerta Waze no `MapaInterativoPage` e ciclo completo de edição, resolução com *"Desfazer"* e exclusão de comentários e alertas pelo autor.

## Impact

- **Fakes e Testes Caóticos (`frontend/test/` e `frontend/integration_test/`):** `test/fakes/seletor_foto_perfil_fake.dart` (+ `_test.dart`), `test/caos/fabrica_dataset_caos.dart` (+ `_test.dart`), `test/caos/motor_robo_caotico.dart` (+ `_test.dart`), `test/caos/robo_caotico_exploratorio_test.dart`, `integration_test/robo_caotico_dispositivo_test.dart` e `test/caos/README.md`.
- **Smoke Test Pós-Build e Ferramentas de Release (`frontend/lib/services/smoke_ci/` e `frontend/tool/release_tools/`):** `main_smoke_ci.dart` (+ `_test.dart`), `executor_jornada_smoke.dart` (+ `_test.dart`), `piloto_arvore_ui_smoke.dart` (+ `_test.dart`), `servidor_smoke_ci.dart` (+ `_test.dart`) e `lib/services/smoke_ci/README.md`.
- **Camadas Nativas Mobile (exclusivas de emulador/simulator):** `frontend/android/app/src/main/kotlin/com/example/frontend/MainActivity.kt` e `frontend/ios/Runner/AppDelegate.swift` (sem alterar binários oficiais de loja `.aab` e `.ipa`).
