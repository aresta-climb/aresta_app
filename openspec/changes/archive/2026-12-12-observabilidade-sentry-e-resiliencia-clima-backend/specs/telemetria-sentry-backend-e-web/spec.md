# Spec Delta

## MODIFIED Requirements

### Requirement: Instrumentação Padronizada em Cloudflare Workers e Supabase Edge Functions
Todos os Cloudflare Workers (`alertas`, `app-links`, `catalogo`, `feedback`, `fixalog`, `previa`) e Supabase Edge Functions (`git-proxy`, `create-pr`, `app-feedback`, `discord-feedback`, `sincronizar-clima-picos`) SHALL interceptar falhas críticas de execução e reportá-las ao Sentry via `relator_sentry.ts` antes de retornar erro HTTP (`500`/`502`), omitindo credenciais sensíveis dos cabeçalhos.

#### Scenario: Exceção não tratada em Worker ou Edge Function é reportada ao Sentry
- **WHEN** ocorrer uma exceção inesperada durante o processamento de uma requisição em qualquer Worker ou Edge Function instrumentado
- **THEN** o manipulador DEVE registrar o erro via `relatarErroSentry` com a tag `servico` correspondente, omitir cabeçalhos sensíveis (`Authorization`, `Cookie`, `x-api-key`) e retornar a resposta de erro padronizada.

#### Scenario: Aborto seguro de rotação em sincronizar-clima-picos reporta erro ao Sentry
- **WHEN** `sincronizar-clima-picos` abortar a rotação dos slots com `HTTP 502` por falha crítica (como catálogo de picos indisponível ou falha simultânea sem estado anterior)
- **THEN** a Edge Function DEVE enviar imediatamente o evento `level: "error"` ao Sentry com `servico: "supabase-sincronizar-clima-picos"` antes de responder.

## ADDED Requirements

### Requirement: Reporte Deduplicado de Subfontes Degradadas em Coletores Periódicos
Quando uma execução periódica concluir com `HTTP 200` mas registrar subfontes externas em estado `falha` ou `parcial` em `saude_fontes`, o coletor SHALL reportar a anomalia ao Sentry imediatamente na transição de queda (`ok` ou ausente para degradado) e reemitir alerta apenas em batimentos espaçados de `6 horas` caso a degradação persista.

#### Scenario: Alerta imediato no Sentry na transição de queda de subfonte externa
- **WHEN** uma subfonte externa que estava `ok` (ou ausente no snapshot anterior) passar para `falha` ou `parcial` durante uma execução de `sincronizar-clima-picos`
- **THEN** o coletor DEVE enviar um alerta `level: "warning"` ao Sentry contendo a tag da subfonte e o detalhe completo do erro HTTP, sem aguardar ciclos futuros.

#### Scenario: Supressão de ruído durante falha persistente e reemissão após 6 horas
- **WHEN** a mesma subfonte permanecer degradada em ciclos subsequentes de 10 minutos após já ter sido alertada no Sentry
- **THEN** o coletor NÃO DEVE reenviar alertas duplicados antes de decorridas `6 horas` do último alerta daquela subfonte, reemitindo um batimento de persistência ao atingir `6 horas` de indisponibilidade contínua.
