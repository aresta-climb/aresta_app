# catalogo-sqlite-sync Specification

## Purpose

Gerencia o armazenamento relacional local do catálogo de escaladas em SQLite (`catalogo.db`) via `sqflite`, inferindo sua versão a partir da tabela `catalogo_meta` e mantendo-o sincronizado de forma assíncrona e não-bloqueante através de deltas condensados (`catalogo.arestaclimb.com/sync`) ou download integral.

## Requirements

### Requirement: Inferência de Versão Diretamente do `catalogo.db`
O sistema DEVE (MUST) ler e persistir o identificador de versão do catálogo (`versao_catalogo`, hash SHA-256 curto de 16 caracteres hexadecimais) diretamente na tabela `catalogo_meta` (`chave = 'versao_catalogo'`) dentro do próprio arquivo `catalogo.db`, sem depender de arquivos externos ou chaves separadas em `SharedPreferences`.

#### Scenario: Leitura da versão em banco recém-descompactado do preload
- **WHEN** o `RepositorioCatalogo` abre o arquivo `catalogo.db` extraído do preload
- **THEN** o sistema consulta `SELECT valor FROM catalogo_meta WHERE chave = 'versao_catalogo'` e retorna o hash de 16 caracteres correspondente à versão embutida.

#### Scenario: Banco de catálogo ausente ou tabela vazia
- **WHEN** o arquivo `catalogo.db` ainda não existir no disco ou não possuir o registro `versao_catalogo` em `catalogo_meta`
- **THEN** a consulta de versão local retorna uma string vazia (`""`), sinalizando necessidade de sincronização ou download completo.

### Requirement: Sincronização Assíncrona e Não-Bloqueante Pós-Índice
O `SyncService` DEVE (MUST) verificar e disparar a sincronização do `catalogo.db` de forma assíncrona e não-bloqueante logo após obter ou validar o `indice.binarypb` (tanto quando o índice é atualizado via `IndiceUpdated` quanto quando retorna `304 Not Modified` via `IndiceUnchanged`), rodando concorrentemente com a verificação e download de croquis e thumbnails.

#### Scenario: Versão local do catálogo coincide com `indice.versaoCatalogo`
- **WHEN** o `SyncService` verifica o catálogo e a `versao_catalogo` lida de `catalogo_meta` é idêntica a `indice.versaoCatalogo`
- **THEN** nenhuma requisição HTTP para `/sync` é disparada e o catálogo é considerado atualizado.

#### Scenario: Autocorreção do catálogo mesmo quando o índice retorna 304 Not Modified
- **WHEN** a requisição de `indice.binarypb` retorna `304 Not Modified` (`IndiceUnchanged`), mas a `versao_catalogo` do `catalogo.db` local diverge de `indiceLocal.versaoCatalogo` devido a uma falha de rede anterior
- **THEN** o `SyncService` dispara a sincronização do `catalogo.db` para convergir com `indiceLocal.versaoCatalogo`.

### Requirement: Aplicação Transacional de Deltas (`apply_delta`) via Batch SQLite
Quando `versao_local` divergir de `versao_destino`, o sincronizador DEVE (MUST) consultar `GET https://catalogo.arestaclimb.com/sync?versao_local=<local>&versao_destino=<destino>` — onde o Worker condensa `croquis` (incluindo `latitude_e7`, `longitude_e7` e `url_google_maps`), `entidades`, `nos_estrada` e `distancias_estrada` (`upserts` e `deletes`) — e, ao receber `acao: "apply_delta"`, aplicar todas as remoções (`deletes`), inserções/atualizações (`upserts`, incluindo `latitude_e7`, `longitude_e7`, `url_google_maps` e `duracao_minutos`) e a atualização de `catalogo_meta` (`versao_catalogo = versao_atual`) dentro de uma única transação/batch atômico do `sqflite`.

#### Scenario: Aplicação atômica de lote de upserts e deletes
- **WHEN** o endpoint `/sync` retorna `acao: "apply_delta"` contendo croquis (com `latitude_e7`, `longitude_e7` e `url_google_maps`) e entidades em `deletes` e `upserts`
- **THEN** o `RepositorioCatalogo` executa em uma única transação SQLite os `DELETE` em `catalogo_aresta`, `catalogo_croquis` e `catalogo_distancias_estrada`, seguidos dos `INSERT OR REPLACE` em `catalogo_croquis` (persistindo `latitude_e7`, `longitude_e7` e `url_google_maps`) e `catalogo_aresta`, e grava `versao_atual` em `catalogo_meta`.

#### Scenario: Aplicação atômica de lote de upserts e deletes incluindo malha rodoviária
- **WHEN** o endpoint `/sync` retorna `acao: "apply_delta"` contendo nós de estrada e distâncias de estrada (com `distancia_metros`, `na_borda` e `duracao_minutos`) em `upserts` e `deletes`
- **THEN** o `RepositorioCatalogo` executa na mesma transação SQLite a remoção de `deletes.distancias_estrada` e os `INSERT OR REPLACE` em `catalogo_nos_estrada` e `catalogo_distancias_estrada` antes de atualizar `versao_catalogo`.

#### Scenario: Preservação de integridade em caso de falha durante o batch
- **WHEN** ocorre um erro inesperado durante a aplicação do batch SQLite
- **THEN** a transação sofre rollback automático, preservando os dados e a `versao_catalogo` anteriores sem corromper o banco local.

#### Scenario: Migração transparente de banco local sem a coluna duracao_minutos
- **WHEN** o `RepositorioCatalogo` abre um `catalogo.db` existente cuja tabela `catalogo_distancias_estrada` ainda não possui a coluna `duracao_minutos`
- **THEN** o repositório migra a tabela `catalogo_distancias_estrada` (`WITHOUT ROWID`) incluindo `duracao_minutos INTEGER NOT NULL DEFAULT 0` sem perda dos registros existentes.

#### Scenario: Migração transparente de banco local sem colunas geográficas em `catalogo_croquis`
- **WHEN** o `RepositorioCatalogo` abre um `catalogo.db` existente cuja tabela `catalogo_croquis` ainda não possui `latitude_e7`, `longitude_e7` ou `url_google_maps`
- **THEN** o repositório adiciona automaticamente as colunas ausentes via `ALTER TABLE catalogo_croquis ADD COLUMN` preservando integralmente os registros já armazenados.

### Requirement: Fallback para Download Completo (`full_download`)
Em downloads integrais de `$baseUrl/catalogo.db` (`full_download`, `versao_local` vazia, falha de deltas ou prévia experimental), o sistema MUST baixar para `.tmp` e validar em background o cabeçalho SQLite (`"SQLite format 3\x00"`) e `PRAGMA quick_check == "ok"` antes da substituição atômica.

#### Scenario: Histórico de versão desconhecido no servidor (`full_download`)
- **WHEN** o endpoint `/sync` responde com `acao: "full_download"` e os bytes baixados possuem cabeçalho SQLite válido e `PRAGMA quick_check == "ok"`
- **THEN** o sincronizador valida o `.tmp` fora da thread principal, fecha a conexão ativa, substitui `catalogo.db` atomicamente e reabre a conexão na nova versão

#### Scenario: Payload truncado ou HTML de portal cativo recebido no lugar de `catalogo.db`
- **WHEN** o download de `$baseUrl/catalogo.db` retorna bytes sem o cabeçalho `"SQLite format 3\x00"` ou reprovados no `PRAGMA quick_check`
- **THEN** o sistema MUST remover o arquivo `.tmp`, preservar o `catalogo.db` anterior intacto e registrar a falha de integridade na observabilidade

### Requirement: Isolamento e Sincronização Direta do `catalogo.db` no Modo Experimental
No Modo Experimental, o `RepositorioCatalogo` DEVE (MUST) usar o arquivo isolado `<docs>/editor/experimental/catalogo.db` e o `SyncService` DEVE (MUST) sincronizá-lo baixando diretamente `$baseUrl/catalogo.db?v=<versaoCatalogo>` do servidor do Editor Desktop (LAN ou Cloudflare Relay) sempre que o arquivo experimental local não existir ou sua `versao_catalogo` divergir de `indice.versaoCatalogo`, sem consultar o endpoint de deltas de produção e sem extrair o preload oficial.

#### Scenario: Download inicial do catálogo experimental ao conectar ao Editor Desktop
- **WHEN** o aplicativo ativa o Modo Experimental e sincroniza um `indice.binarypb` contendo `versaoCatalogo` não vazia
- **THEN** o `SyncService` baixa `$baseUrl/catalogo.db?v=<versaoCatalogo>` e grava atomicamente em `<docs>/editor/experimental/catalogo.db` sem tocar em `<docs>/catalogo.db`.

#### Scenario: Atualização do catálogo experimental via Live Reload
- **WHEN** o autor salva alterações de catálogo (ex: cria ou renomeia via/setor/grupo) no Editor Desktop e o aplicativo recebe o evento de Live Reload
- **THEN** o `SyncService` detecta a nova `versaoCatalogo` no `indice.binarypb` experimental, baixa o novo `catalogo.db` do Editor Desktop, substitui `<docs>/editor/experimental/catalogo.db` e incrementa `RepositorioCatalogo.versaoNotificador`.

### Requirement: Serialização de Acesso SQLite e Fechamento Seguro Antes de Limpeza Experimental
O `RepositorioCatalogo` DEVE (MUST) serializar as operações de abertura, leitura, escrita, substituição de arquivo (`substituirBancoCompleto`) e fechamento (`fechar`), removendo arquivos auxiliares do SQLite (`-wal`, `-shm`, `-journal`) durante a substituição, e o sistema DEVE (MUST) fechar e aguardar (`await`) o encerramento da conexão SQLite antes de excluir o diretório `<docs>/editor/experimental/` em `nukeExperimentalData()` ou alternar entre os modos Oficial e Experimental.

#### Scenario: Exclusão segura do diretório experimental sem bloqueio de arquivo SQLite
- **WHEN** `nukeExperimentalData()` é invocado enquanto o `RepositorioCatalogo` possui conexão aberta com `<docs>/editor/experimental/catalogo.db`
- **THEN** a conexão SQLite é fechada e aguardada antes da exclusão recursiva do diretório `<docs>/editor/experimental/`, sem lançar `FileSystemException` e restaurando o caminho para `<docs>/catalogo.db`.

#### Scenario: Substituição atômica de banco sem colisão com leituras concorrentes
- **WHEN** `substituirBancoCompleto` é executado concorrentemente com chamadas de leitura (`listarCroquis`, `listarEntidadesDetalhadas` ou `obterIdSlugPorUid`)
- **THEN** o `RepositorioCatalogo` serializa o fechamento, a limpeza de resíduos `-wal`/`-shm`/`-journal` e a renomeação do `.tmp` antes de permitir que novas leituras abram a conexão SQLite.

### Requirement: Consulta Relacional em Lote por Conjunto de UIDs (`obterItensPorUids`)
O `RepositorioCatalogo` DEVE (MUST) expor o método serializado `obterItensPorUids(Iterable<String> uids)` executando consulta parametrizada `WHERE e.uid IN (?, ...)` fatiada em lotes seguros abaixo do limite de variáveis do SQLite (`<= 500` UIDs por fatia), e `CatalogoViasCaderneta.atualizar` DEVE (MUST) resolver todos os UIDs ausentes do cache de memória por meio dessa consulta em lote em vez de executar chamadas `N+1` individuais a `obterItemPorUid`.

#### Scenario: Hidratação da caderneta com múltiplas ascensões inéditas no cache
- **WHEN** `CatalogoViasCaderneta.atualizar` processa uma lista de ascensões contendo múltiplos `viaId`s distintos ainda não presentes no cache em memória
- **THEN** o serviço resolve todos os UIDs faltantes via `RepositorioCatalogo.obterItensPorUids` em consulta(s) em lote `WHERE e.uid IN (...)` sem disparar uma query SQLite separada por via.
