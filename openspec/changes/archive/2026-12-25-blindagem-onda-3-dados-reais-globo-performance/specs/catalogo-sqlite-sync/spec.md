## ADDED Requirements

### Requirement: Consulta Relacional em Lote por Conjunto de UIDs (`obterItensPorUids`)
O `RepositorioCatalogo` DEVE (MUST) expor o método serializado `obterItensPorUids(Iterable<String> uids)` executando consulta parametrizada `WHERE e.uid IN (?, ...)` fatiada em lotes seguros abaixo do limite de variáveis do SQLite (`<= 500` UIDs por fatia), e `CatalogoViasCaderneta.atualizar` DEVE (MUST) resolver todos os UIDs ausentes do cache de memória por meio dessa consulta em lote em vez de executar chamadas `N+1` individuais a `obterItemPorUid`.

#### Scenario: Hidratação da caderneta com múltiplas ascensões inéditas no cache
- **WHEN** `CatalogoViasCaderneta.atualizar` processa uma lista de ascensões contendo múltiplos `viaId`s distintos ainda não presentes no cache em memória
- **THEN** o serviço resolve todos os UIDs faltantes via `RepositorioCatalogo.obterItensPorUids` em consulta(s) em lote `WHERE e.uid IN (...)` sem disparar uma query SQLite separada por via.
