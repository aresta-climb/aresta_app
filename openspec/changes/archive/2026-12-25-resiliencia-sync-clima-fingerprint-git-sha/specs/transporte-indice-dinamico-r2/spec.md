# Spec Delta

## ADDED Requirements

### Requirement: Cooldown Diferenciado Pós-Falha e Agrupamento por Fingerprint na Sincronização Climática e Dinâmica
`ServicoClimaAltimetria` e `SyncDinamicoService` SHALL aplicar cooldown diferenciado pós-falha em chamadas automáticas (`30 s` para conectividade e `5 min` para erro definitivo, sempre ignorado com `forcar: true` ou `respeitarTtl: false`) e SHALL anexar `fingerprint` determinístico nos erros enviados ao Sentry por `ServicoClimaAltimetria`, `BuscadorIndiceEtag` e `SyncDinamicoService`.

#### Scenario: Falha HTTP definitiva ativa cooldown de 5 minutos em chamadas automáticas e permite bypass com `forcar: true`
- **WHEN** `ServicoClimaAltimetria.sincronizarSeNecessario()` ou `SyncDinamicoService.sincronizar()` falha por erro HTTP definitivo (ex.: `HTTP 404` ou `HTTP 500`)
- **THEN** novas chamadas automáticas (`forcar: false`) nos `5 minutos` seguintes DEVEM retornar imediatamente sem emitir nova requisição HTTP nem novo evento no Sentry
- **AND** uma chamada explícita com `forcar: true` (ou uma chamada automática após decorrerem `5 minutos`) DEVE executar nova tentativa normalmente, limpando o cooldown em caso de sucesso.

#### Scenario: Falha de conectividade ativa cooldown curto de 30 segundos preservando curto-circuito do Supabase
- **WHEN** `SyncDinamicoService.sincronizar()` ou `ServicoClimaAltimetria.sincronizarSeNecessario()` falha por queda de rede/timeout (`teveFalhaConectividade == true` / `isFalhaConexaoOuTimeout == true`)
- **THEN** chamadas automáticas nos `30 segundos` seguintes DEVEM ser suprimidas (preservando `teveFalhaConectividade == true` no resultado em cooldown para evitar consultas desnecessárias ao Supabase no modo acoplado)
- **AND** após `30 segundos`, uma nova chamada automática DEVE retomar a sincronização automaticamente caso a conectividade tenha retornado.

#### Scenario: Falha no histórico de chuva observada aplica o mesmo cooldown diferenciado sem repetir requisições em rajada
- **WHEN** `_sincronizarHistoricoSeNecessario` em `ServicoClimaAltimetria` falha por erro HTTP definitivo (`5 min`) ou por falta de conectividade (`30 s`)
- **THEN** chamadas subsequentes dentro da respectiva janela de cooldown NÃO DEVEM repetir a consulta a `historico_chuva_picos`, retomando somente após expirar o cooldown ou com `forcar: true`.

#### Scenario: Erros definitivos de sincronização registram `fingerprint` estável independente do ViewModel chamador
- **WHEN** `ServicoClimaAltimetria`, `BuscadorIndiceEtag` ou `SyncDinamicoService` reporta erro HTTP definitivo ou violação Fail-Fast via `AppLogger`
- **THEN** a chamada ao `AppLogger` DEVE incluir `fingerprint` determinístico contendo serviço, tipo de erro, host+rota (sem query string) e status HTTP quando aplicável.
