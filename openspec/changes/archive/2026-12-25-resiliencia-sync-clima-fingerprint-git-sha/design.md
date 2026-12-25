# Design

## Context

Veja `proposal.md` para a motivação. No `aresta_app`, a sincronização climática e dinâmica é acionada por múltiplos gatilhos oportunistas (`setupAppServices`, `ExplorarViewModel._inicializarDadosAuxiliares`, `ExplorarViewModel._aoAtualizarDataset`, `PicoViewModel._inicializarClimaPico`, `definirRadarClimaMapaAtivo` e `aoRetornarAoPrimeiroPlano`), enquanto pull-to-refresh usa `forcar: true` e o timer periódico de 10 minutos usa `respeitarTtl: false`.

## Goals / Non-Goals

**Goals:**
- Eliminar rajadas de retentativas imediatas após falha sem penalizar a recuperação quando o escalador recupera sinal 4G (`30 s` para conectividade vs `5 min` para erro definitivo do servidor).
- Garantir agrupamento 1:1 no Sentry por falha real de endpoint/contrato via `scope.fingerprint`, independentemente do ViewModel chamador.
- Garantir que builds oficiais (CI Android/iOS) e builds locais de desenvolvimento (Android `flutter run`) enviem `git_sha` e `git_commit_data` ao Sentry para exibição direta nas Issues do GitHub pelo `aresta-alertas-worker`.

**Non-Goals:**
- Alterar o formato de `options.release` (mantido idêntico para preservar símbolos/source maps e validação de lojas).
- Adicionar *Run Script Phase* no `project.pbxproj` do iOS para builds locais (no iOS o CI injeta `--dart-define=GIT_SHA` e `--dart-define=GIT_COMMIT_DATA`).

## Decisions

### 1. Estado único de cooldown diferenciado (`_proximaTentativaAposFalhaEm`)
- **Escolha:** Em `SyncDinamicoService`, armazenar `DateTime? _proximaTentativaAposFalhaEm` e `bool _ultimaFalhaFoiConectividade`. Ao falhar uma rodada, grava `agora + 30s` (se `teveFalhaConectividade`) ou `agora + 5min` (se erro de servidor/validação); ao concluir com sucesso (`sucesso && artefatosComFalha == 0`), limpa `_proximaTentativaAposFalhaEm = null`. Em chamadas com `respeitarTtl == true` dentro da janela, retorna `ResultadoSyncDinamico(sucesso: false, ignoradoPorTtl: true, teveFalhaConectividade: _ultimaFalhaFoiConectividade)`.
- **Justificativa:** Preserva o curto-circuito do Supabase em `ServicoClimaAltimetria._executarSincronizacaoAcoplada` durante os `30 s` de cooldown offline, enquanto `forcar: true` e o timer periódico (`respeitarTtl: false`) furam o cooldown automaticamente.
- **Em `ServicoClimaAltimetria`:** Manter `_proximaTentativaSincronizacaoEm` (para o ciclo principal/altimetria) e `_proximaTentativaHistoricoEm` (para `_sincronizarHistoricoSeNecessario`), usando `AppLogger.isFalhaConexaoOuTimeout(e)` para escolher entre `30 s` e `5 min`, sempre respeitando `forcar: true`.

### 2. `AppLogger.gerarFingerprintFalhaSync` + `scope.fingerprint`
- **Escolha:** Adicionar `List<String>? fingerprint` em `configurarEscopoSentry`, `_registrarExcecaoSentry`, `sentryCaptureOverride`, `logError`, `logCrash` e `logFalhaSyncOuDownload`, mais o gerador puro `AppLogger.gerarFingerprintFalhaSync({required String servico, Object? error, Uri? uri, int? statusCode})` que normaliza `uri` removendo `queryParameters` (`${uri.host}${uri.path}`) e extrai código HTTP via `statusCode` / `ExcecaoComStatusHttp` / `_padraoCodigoStatusHttp`.
- **Alternativa descartada:** Configurar regras manuais no painel web do Sentry. Manter o fingerprint versionado no código é testável em TDD e cobre novas rotas automaticamente.

### 3. Captura híbrida de `git_sha` e `git_commit_data`
- **Escolha:** `resolverMetadadosCommitBuild` lê primeiro `String.fromEnvironment('GIT_SHA')` e `String.fromEnvironment('GIT_COMMIT_DATA')`. Somente quando `GIT_SHA` estiver vazio, consulta `obterMetadadosBuild` no canal `app.escalada.croquis/ciclo_vida` (já utilizado por `detectarExecucaoFirebaseTestLab`), onde `MainActivity.kt` lê `BuildConfig.ARESTA_GIT_SHA` e `BuildConfig.ARESTA_GIT_DATA` injetados pelo `build.gradle.kts` via `git rev-parse --short=8 HEAD` (+ `-dirty` quando `git status --porcelain` não vazio) e `git show -s --format=%cs HEAD`.
- **Justificativa:** Nos workflows `build_android.yml` e `build_ios.yml`, a extração de `candidato.tar.gz` modifica arquivos do working tree; passar `--dart-define=GIT_SHA` e `--dart-define=GIT_COMMIT_DATA` no CI evita falso `-dirty` em builds oficiais enquanto garante captura automática sem flags no `flutter run` local Android.

## Risks / Trade-offs

- **[Risco] Conflito menor com a PR `#95` aberta em `app_logger.dart` / `sync_dinamico_service.dart`** → As alterações são aditivas e concentradas em assinaturas opcionais e blocos isolados, permitindo rebase trivial.
- **[Risco] Ambiente local sem `git` no PATH durante build Gradle** → A execução em `build.gradle.kts` trata falha/ausência do executável retornando string vazia sem quebrar o build.
