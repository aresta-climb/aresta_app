# Proposal: Tradução Offline-First de Croquis e Limpeza de `ResumoCroqui` (PEA-0023 — Fase 2)

## Why

Após a migração global da UI para `slang` em BCP 47 (Fase 1, PR `#92`), o conteúdo editorial dos croquis (descrições de vias, setores, grupos, enfiadas, páginas de Regras/Explorar/Comunidade e prévia no mapa interativo) ainda era exibido exclusivamente no idioma original, e o índice (`ResumoCroqui`) carregava os campos obsoletos `resumo`/`descricao` já substituídos pelo carregamento de croquis completos.

## What Changes

Conforme a **PEA-0023 (Fase 2)** aprovada em `aresta_api#34`:

1. **Contrato Protobuf (`aresta_api` em `23103d0`) e Corte Limpo de `ResumoCroqui`**:
   - Remoção definitiva de `ResumoCroqui.descricao`/`resumo` em `MetadadosIndice`, `ResumoPico`, `CardCroquiViewModel`, `MapaPicoViewModel` e testes, protegida pelo guarda AST `contratos_protobuf_deprecados_test.dart`.
2. **Camada de Sobreposição Offline-First / Online Sob Demanda (BCP 47 + `Isolate.run`)**:
   - `CamposTraducaoCroqui` (chaves canônicas tipadas eliminando strings mágicas), `ResolvedorTraducaoCroqui` `O(1)` (decodificação via `Isolate.run`, negociação hierárquica BCP 47 `pt-PT` ↔ `pt-BR` / `en-US` ↔ `en`), `GerenciadorTraducaoCroqui` (SHA-256 em Isolate + reporte ao Sentry via `AppLogger` + toggle `exibirOriginal`) e `ServicoCroquiOnline.carregarPacoteTraducaoRemoto`.
   - Correção da recuperação de `SyncIsolate` garantindo sincronização íntegra dos pacotes `traducoes/<tagBcp47>.binarypb` em `Croqui.arquivosExternos`.
3. **Selo de Transparência Editorial e Integração em Todas as Telas de Croqui**:
   - `SeloTransparenciaTraducao` (`traducao_croqui.i18n.yaml` nos 9 locales) integrado em `ViaPage`/`ViaViewModel`, `SetorPage`, `GrupoPage`, `MapaInterativoPage`, `RegrasPicoPage`, `ExplorarLocalPage`, `ComunidadePicoPage`, `PicoViewModel` e modais `TextNode`.
