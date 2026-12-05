# Tasks

## 1. Biblioteca Fake de Foto de Perfil e Isolamento de Ambientes

- [x] 1.1 Criar em TDD a biblioteca `test-only` `frontend/test/fakes/seletor_foto_perfil_fake.dart` e seu teste espelhado `frontend/test/fakes/seletor_foto_perfil_fake_test.dart`, validando via `flutter test test/fakes/seletor_foto_perfil_fake_test.dart` retorno de Data URI WebP `256x256` válido, cancelamento (`null`) e erro determinístico.
- [x] 1.2 Isolar fronteiras externas em `AmbienteAppCaos` (`frontend/test/caos/fabrica_dataset_caos.dart`), injetando `SeletorFotoPerfilFake`, `ClienteClimaAltimetriaFake`, controle determinístico de `UrlLauncher` e envolvimento em `EscopoIdiomaApp` sorteando entre os 5 idiomas (`pt`, `es`, `en`, `de`, `nl`) por `seed`, verificando com `flutter test test/caos/fabrica_dataset_caos_test.dart`.

## 2. Evolução dos Datasets, Motor e Metas de Cobertura do Robô Caótico

- [x] 2.1 Enriquecer em TDD `FabricaDatasetCaos` (`normal` e `toxico`) com `Mapa` Protobuf topográfico, imagem sintética local no diretório temporário, `pontosDeInteresse` (polígono e traçado vetorial), `referencias` de vias e avatares públicos em perfis/comentários, além de variar o ponto de partida inicial de navegação por `seed` (`HomePage`, `LoginPage`, `ViaPage`, `MapaInterativoPage`, `CadernetaPage` e aba `Explorar`), validando em `flutter test test/caos/fabrica_dataset_caos_test.dart`.
- [x] 2.2 Evoluir em TDD `MotorRoboCaotico` (`frontend/test/caos/motor_robo_caotico.dart`) para descobrir `SnackBarAction` (*"Desfazer"*) e `PopupMenuButton`, executar arrastos bidimensionais (`dx, dy`) em superfícies interativas (`InteractiveViewer` e `SuperficieGloboExplorar`), emitir sequências planejadas de `PassoRobo` elementares para Magic Code OTP e validar metas mínimas de cobertura funcional (`MetricasCoberturaCampanha`) em campanhas `>= 60s`, verificando com `flutter test test/caos/motor_robo_caotico_test.dart`.
- [x] 2.3 Atualizar `robo_caotico_exploratorio_test.dart`, `robo_caotico_dispositivo_test.dart` (`maxPassosPorSessao: 45`) e a documentação `frontend/test/caos/README.md`, validando toda a suíte `flutter test test/caos/`.

## 3. Evolução do Smoke Test Pós-Build, Servidor Loopback e Canais Nativos

- [x] 3.1 Estender em TDD `ServidorSmokeCi` (`frontend/tool/release_tools/servidor_smoke_ci.dart`) para suportar upload e leitura pública de avatares (`/storage/v1/object/avatars/...` e `/storage/v1/object/public/avatars/...`), persistência de `avatar_url` em `/rest/v1/perfis` e `/auth/v1/user`, snapshots determinísticos de clima/altimetria (`/rest/v1/estado_clima_picos` e `/rest/v1/snapshots_altimetria_picos`) e `Mapa` Protobuf v5 com imagem PNG local e POI vinculado a `viaSmokeCi0001`, validando com `flutter test test/tool/release_tools/servidor_smoke_ci_test.dart`.
- [x] 3.2 Adicionar retorno determinístico de avatar `256x256` para `selecionarFotoPerfil` exclusivamente dentro das guardas de smoke em emulador Android (`MainActivity.kt`) e iOS Simulator (`AppDelegate.swift`), confirmando preservação da pureza binária via `flutter test test/tool/release_tools/auditar_binario_loja_test.dart test/architecture/isolamento_smoke_ci_test.dart`.
- [x] 3.3 Atualizar em TDD `main_smoke_ci.dart` (envolvendo em `EscopoIdiomaApp` e `ServicoClimaAltimetria` local), `piloto_arvore_ui_smoke.dart` (suporte a toque em `SnackBarAction` quando necessário), `executor_jornada_smoke.dart` (cobrindo atalho de configurações/idiomas no login, upload de foto no `DialogoEditarPerfil`, voto direto em pílula de grau, confirmação `+1` em bolha flutuante no `MapaInterativoPage`, edição de alerta do autor, resolução com *"Desfazer"* e exclusão de comentário e alerta pelo autor) e `frontend/lib/services/smoke_ci/README.md`, validando com `flutter test test/services/smoke_ci/ test/tool/release_tools/`.

## 4. Campanha Caótica de 10 Minutos, Smoke Completo e Estabilização Zero-Issues

- [x] 4.1 Executar campanha exploratória do Robô Caótico por 10 minutos (`DURACAO_CAMPANHA_CAOS_SEGUNDOS=600`), corrigir em TDD com testes comportamentais e receitas de regressão quaisquer crashes, `FlutterError` ou erros em `AppLogger.logError` encontrados e reexecutar até obter uma run completa de 10 minutos 100% limpa e com todas as metas de cobertura cumpridas.
- [x] 4.2 Executar a bateria completa de Smoke Tests, `flutter analyze --fatal-infos --fatal-warnings` e a suíte integral `flutter test`, corrigindo eventuais falhas até obter execução 100% limpa.

## Workflow follow-up

- Sincronizar as delta specs em `openspec/specs/` e arquivar `atualizar-caos-e-smoke-login-interacoes` via `/openspec-archive-change`.
- Realizar commit e push em `origin/main`.
- Disparar e acompanhar o workflow de release interno (`publicar_nas_lojas: false`, `enviar_para_producao: false`) validando compilação e smoke test pós-build multiplataforma sem publicar nas lojas.
