# Serviço de Caderneta (`lib/services/caderneta/`)

Este diretório gerencia o armazenamento local, a sincronização remota e o cálculo de estatísticas da caderneta de ascensões e do perfil do escalador.

---

## 1. Funcionamento

- **Armazenamento Local Primário**: Ascensões (`Cadena`, identificadas por UUID v4 e vinculadas a `escaladaUid` NanoID 14c) e perfil (`PerfilEscalador`) são gravados localmente em `SharedPreferences` e expostos por `ValueListenable` (`cadenasNotifier` e `perfilNotifier`).
- **Sincronização com Supabase**:
  - Perfil e avatar sincronizam com `public.perfis` e com o bucket `avatars` via `ServicoAutenticacaoLocal`.
  - Ascensões e `notasPrivadas` sincronizam com `public.cadenas` via `ClienteCadenasSupabase` (`/rest/v1/cadenas?on_conflict=id`), mantendo conjuntos locais de upserts e exclusões pendentes quando sem rede e renovando o JWT em respostas `HTTP 401`.

---

## 2. Componentes

### `RepositorioCaderneta`, `RepositorioCadernetaLocal` e `ArmazenamentoLocalCaderneta`
- `ArmazenamentoLocalCaderneta`: Lê e grava `aresta_cadenas_v1` e `aresta_perfil_escalador_v1` em `SharedPreferences` (sem tokens nem sobrescrita destrutiva em JSON corrompido) e hidrata/migra `access_token` e `refresh_token` no cofre criptografado (`ArmazenamentoSeguroSessao`).
- `salvarCadena(Cadena)` / `excluirCadena(String id)` / `sincronizarComNuvem()`: Opera sob exclusão mútua (`_sincronizacaoEmAndamento`), preservando todos os registros presentes em `_idsUpsertPendentes` e filtrando `_idsExclusaoPendentes` durante a mesclagem com `listarCadenasDoUsuario`, com filtros PostgREST codificados via `Uri.replace(queryParameters: ...)`.
- `obterCadenasPorEscalada(String escaladaUid)`: Lista registros da via ordenados do mais recente ao mais antigo.
- `obterMelhorAscensao(String escaladaUid)`: Retorna o registro de maior prioridade (`À Vista > Flash > Trabalhado > Tentativa`).
- `obterEstatisticas()`: Retorna `EstatisticasCaderneta` compilada.

### `CompiladorEstatisticasCaderneta` (`compilador_estatisticas.dart`)
- Agrupa ascensões e tentativas em `piramideVias` e `piramideBoulders`.
- Quando o grau textual ainda não consta no catálogo carregado, utiliza o código numérico do enum Protobuf salvo em `Cadena.grauSugerido`.
- Calcula maior grau encadenado de via e de boulder e contagens por estilo (`aVista`, `flash`, `trabalhado`, `tentativas`).

### `CatalogoViasCaderneta` (`catalogo_vias_caderneta.dart`)
- Escuta `cadenasNotifier`, `RepositorioCatalogo.versaoNotificador` (`catalogo.db`) e `DatasetRepository.activeDataset`.
- Resolve nomes de vias (`obterNomeDaVia`), graus (`obterGrauDaVia`), identificador NanoID 14c validado do croqui (`obterCroquiUidDaVia`), nome do pico (`obterNomePicoDaVia`), nome do setor (`obterNomeSetorDaVia`), pacote consolidado (`obterMetadadosDaVia`) e total de picos distintos (`obterTotalPicosDistintos`) hidratando em lote todos os UIDs inéditos via `RepositorioCatalogo.obterItensPorUids` (sem laços `N+1`) e usando os croquis em memória (`lib/utils/formatador_escalada.dart`, `Pico.nome` → `Croqui.nome`) como fallback síncrono.

### `ExportadorCsvCaderneta` (`exportador_csv_caderneta.dart`)
- Serializa a caderneta 100% offline em CSV RFC 4180 precedido por `UTF-8 BOM` (`0xEF 0xBB 0xBF`), com cabeçalho canônico fixo de 12 colunas `snake_case` (`data_ascensao` a `escalada_uid,croqui_uid`), blindagem OWASP contra *CSV Formula Injection* (`=`, `+`, `-`, `@`, `\t`, `\r`) e delegação via `Isolate.run` acima de `200` linhas, compartilhado por `ServicoCompartilhamento.compartilharArquivoCsvCaderneta` com limpeza prévia de `.csv` anteriores em `<tempDir>/exportacoes_caderneta/`.

---

## 3. Testes Relacionados

- `test/services/caderneta/armazenamento_local_caderneta_test.dart`
- `test/services/caderneta/repositorio_caderneta_test.dart`
- `test/services/caderneta/cliente_cadenas_supabase_test.dart`
- `test/services/caderneta/compilador_estatisticas_test.dart`
- `test/services/caderneta/catalogo_vias_caderneta_test.dart`
- `test/services/caderneta/exportador_csv_caderneta_test.dart`
- `test/data/modelos/estatisticas_caderneta_test.dart`
- `test/data/modelos/filtro_caderneta_test.dart`
