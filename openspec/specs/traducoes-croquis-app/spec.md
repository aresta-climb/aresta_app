# Spec: Tradução Offline-First de Croquis no App (PEA-0023 — Fase 2)

## Purpose

Regula o carregamento, validação de integridade, resolução offline-first em segundo plano e transparência editorial dos pacotes binários de tradução de croquis nos idiomas suportados pelo aplicativo.

## Requirements

### Requirement: Resolução O(1) em BCP 47 via Isolate e chaves tipadas
O aplicativo MUST decodificar pacotes `PacoteTraducaoCroqui` fora do UI Isolate (`Isolate.run`), resolver traduções em `O(1)` utilizando `CamposTraducaoCroqui` e aplicar negociação hierárquica BCP 47 (`idiomasEquivalentes`) entre o idioma ativo do aplicativo e `Croqui.idiomaOriginal`.

#### Scenario: Troca instantânea de idioma e equivalência regional BCP 47
- **WHEN** o usuário abre um croqui com `idioma_original: pt-BR` no idioma `en` e posteriormente alterna para `pt-BR` (ou possui `idioma_original: pt-PT` no app em `pt-BR`)
- **THEN** o app exibe os textos traduzidos de `traducoes/en.binarypb` em inglês e retorna sem I/O para o texto original quando os idiomas são equivalentes.

### Requirement: Carregamento offline íntegro e online sob demanda com observabilidade Sentry
O aplicativo MUST validar SHA-256 antes de aplicar `traducoes/<tagBcp47>.binarypb` tanto no modo offline quanto via `ServicoCroquiOnline.carregarPacoteTraducaoRemoto`, reportando corrupção, divergência de hash ou erro HTTP ao Sentry via `AppLogger` com fallback ao idioma original.

#### Scenario: Pacote corrompido ou SHA-256 divergente
- **WHEN** um pacote local ou remoto possui checksum diferente do declarado em `Croqui.arquivosExternos`
- **THEN** o erro é reportado ao Sentry via `AppLogger` e o texto original do croqui é preservado sem travar a tela.

### Requirement: Selo de transparência editorial e toggle exibirOriginal sem I/O
As telas de croqui (`ViaPage`, `SetorPage`, `GrupoPage`, subpáginas de `Pico` e modais `TextNode`) MUST exibir `SeloTransparenciaTraducao` seguindo a prioridade da PEA-0023 (`exibindoOriginal` > `desatualizada` > `ia` > `originalFallback`, oculto quando 100% humano atualizado ou mesmo idioma) com alternância síncrona em memória para o idioma original.

#### Scenario: Alternância instantânea no selo de transparência
- **WHEN** o usuário toca no selo em uma via traduzida por IA
- **THEN** descrição, rack, ancoragem e enfiadas alternam imediatamente para o texto original e podem voltar à tradução em um toque sem novo I/O.

### Requirement: Corte limpo de ResumoCroqui.resumo e ResumoCroqui.descricao
O código de produção do `aresta_app` MUST remover qualquer acesso a `ResumoCroqui.resumo` ou `ResumoCroqui.descricao`, validado pelo teste arquitetural `contratos_protobuf_deprecados_test.dart`.

#### Scenario: Proteção em CI contra regressão de campos removidos
- **WHEN** `contratos_protobuf_deprecados_test.dart` analisa `frontend/lib/`
- **THEN** nenhuma referência a `ResumoCroqui.resumo` ou `ResumoCroqui.descricao` existe no cliente.
