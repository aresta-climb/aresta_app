# Proposal

## Why

Conforme o escalador acumula dezenas ou centenas de ascensões e tentativas na Caderneta Esportiva do Aresta Climb ao longo das temporadas, a visualização única cronológica e o painel vitalício impedem responder perguntas recorrentes de treino e histórico (*"qual foi minha pirâmide de graus em 2026?"*, *"quais vias escalei ou tentei na Serra do Cipó?"*, *"o que anotei de beta privado naquela via?"*) e não oferecem uma forma aberta e 100% offline de exportar o histórico pessoal para planilha (Excel / Google Planilhas) com identificadores canônicos para backup e futura reimportação — melhoria aprovada na **PMA-0062** (`frontend/lib/aresta_api/pmas/PMA-0062-filtros-busca-exportacao-csv-caderneta.md` e `anexos/PMA-0062-anexo-tecnico.md`).

## What Changes

- **Hidratação local enriquecida em `CatalogoViasCaderneta`:** amplia o cache reativo alimentado por `RepositorioCatalogo` (`catalogo.db`) e `DatasetRepository` para expor sincronamente `croquiUid` (NanoID 14c), `nomePico` e `nomeSetor` para cada `escaladaUid` da caderneta, sem consultas SQL extras (reaproveitando `ItemCatalogoBusca` já retornado por `obterItensPorUids`).
- **Busca sem diacríticos e 4 filtros combináveis (`FiltroCaderneta`) em `PerfilViewModel` e `CadernetaPage`:**
  - Busca textual instantânea insensível a caixa e acentos cobrindo nome da via, nome do pico, nome do setor e `notasPrivadas`;
  - Pílulas/seletores combináveis para **Pico** (apenas picos presentes no histórico real do escalador), **Estilo** (`TipoAscensao`), **Modalidade** (`TipoEscalada`) e **Ano** (apenas anos presentes no histórico real do escalador);
  - Recálculo sincronizado e atômico de `PainelResumoEstatisticasCaderneta`, `GraficoPiramideGraus` e `SecaoHistoricoCadenas` sobre o subconjunto filtrado, exibindo banner *"Mostrando X de Y registros"* com ação *"Limpar filtros"* sempre que houver filtro ativo e mantendo `SecaoMeusAlertasCaderneta` inalterada pelos filtros esportivos.
- **Exportação pessoal 100% offline em CSV (`ExportadorCsvCaderneta` + `ServicoCompartilhamento`):**
  - Geração RFC 4180 em `UTF-8` com `UTF-8 BOM` (`0xEF 0xBB 0xBF`), blindagem OWASP contra *CSV Formula Injection* (`=`, `+`, `-`, `@`, `\t`, `\r`) e **12 colunas canônicas incluindo `escalada_uid` e `croqui_uid`** para reimportação futura sem perda;
  - Escolha explícita entre exportar toda a caderneta ou apenas o recorte filtrado atual quando houver filtro ativo, delegando para `Isolate.run` acima de `200` linhas, limpando arquivos `.csv` temporários anteriores e invocando o menu nativo do SO pela fronteira existente `ServicoCompartilhamento` (`share_plus`, isolada por `ServicoCompartilhamentoFake` em testes e no Robô Caótico).
- **Internacionalização nos 9 idiomas (`slang`), RTL e integração no Smoke CI:** novas strings em `caderneta.i18n.yaml` nos 9 idiomas oficiais (sem `letterSpacing > 0` e com layouts `*Directional`) e extensão da Etapa 9 do `ExecutorJornadaSmoke` para validar busca/filtragem com recálculo vivo na `CadernetaPage`.

## Capabilities

### New Capabilities
- `caderneta-filtros-busca-e-exportacao-csv`: Busca textual sem acentos, filtros combináveis (Pico, Estilo, Modalidade e Ano) com recálculo dinâmico dos cartões de resumo e da Pirâmide de Graus, e exportação pessoal 100% offline em CSV (UTF-8 BOM, proteção contra injeção de fórmulas e colunas `escalada_uid` + `croqui_uid`) via `ServicoCompartilhamento`.

### Modified Capabilities
- `smoke-test-pos-build`: Amplia a verificação da `CadernetaPage` na Etapa 9 da jornada pós-build (`ExecutorJornadaSmoke`) para exercitar busca/filtro com recálculo e limpeza de filtros pela interface real ofuscada.

## Impact

- **Código afetado (`frontend/lib/`):**
  - `data/modelos/filtro_caderneta.dart` (novo)
  - `utils/formatador_escalada.dart` (`LocalizacaoEscaladaCroqui.picoNome` extraído de `Pico.nome` / `Croqui.nome`)
  - `services/caderneta/catalogo_vias_caderneta.dart` (validação `validarUid` em `croquiUid` sem vazar `id_slug` + `nomePico` / `nomeSetor` + atualização de `services/caderneta/README.md`)
  - `services/caderneta/exportador_csv_caderneta.dart` (novo, cabeçalho canônico fixo de 12 colunas `snake_case`)
  - `services/compartilhamento/servico_compartilhamento.dart` (provedor de diretório cache temporário base estável `getTemporaryDirectory` para `exportacoes_caderneta/`)
  - `view/view_models/perfil_view_model.dart`, `view/view_models/controlador_filtro_exportacao_caderneta.dart` (módulo auxiliar mantendo arquivos `<= 650` linhas) e `view/function_library/funcoes_caderneta.dart`
  - `pages/caderneta.dart` e `widgets/caderneta/barra_filtros_busca_caderneta.dart` (novo + atualização de `widgets/caderneta/README.md`)
  - `services/smoke_ci/executor_jornada_smoke.dart` e `services/smoke_ci/verificador_invariantes_servidor_smoke.dart` (+ atualização de `services/smoke_ci/README.md`)
  - `i18n/{pt-BR,en,es,fr,de,it,nl,ar,ja}/caderneta.i18n.yaml` (+ regeneração `slang`)
- **Submódulo:** `frontend/lib/aresta_api` mantido no ponteiro atual da `main` do `aresta_app` (`0a92a42f`), pois a `PMA-0062` (já aprovada e integrada na `main` de `aresta-climb/aresta_api`, validada via API remota por `validar-governanca-pma.yml`) não altera contratos compartilhados e evita antecipar a migração de contrato `identidade_perfil` da `PMA-0057` ainda não integrada no `aresta_app`.
- **Contratos / Backend / Dependências externas:** nenhuma alteração de contrato em `proto/`, `sql/` ou `openapi/`, zero chamadas de rede e zero novas dependências no `pubspec.yaml` (reutiliza `share_plus` já instalado via `ServicoCompartilhamento`).
