# telemetria-sentry-backend-e-web Specification

## Purpose

Garantir captura, formatação e envio assíncrono de exceções não tratadas e erros operacionais nos serviços serverless do `aresta_backend` (Cloudflare Workers e Supabase Edge Functions) e no portal web `arestaclimb.com` para o Sentry utilizando o protocolo HTTP Envelope leve e bibliotecas de fake determinísticas.

## Requirements

### Requirement: Cliente Nativo Sentry Envelope para Ambientes Serverless
O módulo compartilhado `relator_sentry.ts` SHALL converter objetos `Error` (incluindo `stack`, tags de serviço, ambiente e contexto da requisição HTTP) no formato oficial de envelope do Sentry e enviá-los via `fetch` para o endpoint `/api/<project_id>/envelope/` extraído do `SENTRY_DSN`, sem bloquear a resposta ao cliente quando um contexto `waitUntil` for fornecido.

#### Scenario: Envio assíncrono de exceção com stack trace estruturado
- **WHEN** `relatarErroSentry` for invocado com um `Error`, `SENTRY_DSN` válido, nome do serviço e contexto de execução (`waitUntil`)
- **THEN** o cliente DEVE agendar em `waitUntil` uma requisição `POST` para a URL de envelope do Sentry contendo os frames de pilha extraídos e metadados do serviço.

#### Scenario: Desativação silenciosa quando SENTRY_DSN não estiver configurado
- **WHEN** `relatarErroSentry` for invocado com `SENTRY_DSN` vazio ou indefinido (como em desenvolvimento local sem chave)
- **THEN** o cliente NÃO DEVE realizar chamadas de rede nem lançar exceções secundárias.

### Requirement: Instrumentação Padronizada em Cloudflare Workers e Supabase Edge Functions
Todos os Cloudflare Workers (`alertas`, `app-links`, `catalogo`, `feedback`, `fixalog`, `previa`) e Supabase Edge Functions (`git-proxy`, `create-pr`, `app-feedback`, `discord-feedback`, `sincronizar-clima-picos`) SHALL interceptar falhas críticas de execução e reportá-las ao Sentry via `relator_sentry.ts` antes de retornar erro HTTP (`500`/`502`), omitindo credenciais sensíveis dos cabeçalhos.

#### Scenario: Exceção não tratada em Worker ou Edge Function é reportada ao Sentry
- **WHEN** ocorrer uma exceção inesperada durante o processamento de uma requisição em qualquer Worker ou Edge Function instrumentado
- **THEN** o manipulador DEVE registrar o erro via `relatarErroSentry` com a tag `servico` correspondente, omitir cabeçalhos sensíveis (`Authorization`, `Cookie`, `x-api-key`) e retornar a resposta de erro padronizada.

#### Scenario: Aborto seguro de rotação em sincronizar-clima-picos reporta erro ao Sentry
- **WHEN** `sincronizar-clima-picos` abortar a rotação dos slots com `HTTP 502` por falha crítica (como catálogo de picos indisponível ou falha simultânea sem estado anterior)
- **THEN** a Edge Function DEVE enviar imediatamente o evento `level: "error"` ao Sentry com `servico: "supabase-sincronizar-clima-picos"` antes de responder.

### Requirement: Biblioteca Fake Determinística para Testes do Relator Sentry
O backend SHALL disponibilizar uma biblioteca fake determinística (`relator_sentry_fake.ts`), acompanhada de sua suíte de testes espelhada (`relator_sentry_fake.test.ts`), que captura em memória os envelopes enviados e permite simular falhas de rede sem realizar conexões externas durante os testes automatizados.

#### Scenario: Inspeção de erro capturado pelo Fake em teste de fronteira
- **WHEN** um Worker ou Edge Function for executado em ambiente de teste injetando o `RelatorSentryFake` e sofrer uma exceção interna
- **THEN** o `RelatorSentryFake` DEVE armazenar o evento com mensagem, pilha de execução e tags para verificação comportamental pelo teste.

### Requirement: Captura de Exceções Não Tratadas no Portal Web e Editor Online
O portal `arestaclimb.com` (incluindo a página principal e `editor.html`) SHALL inicializar o módulo `src/telemetria.js` para escutar eventos globais `error` e `unhandledrejection` do navegador e encaminhá-los ao projeto `aresta-web` no Sentry quando `VITE_SENTRY_DSN` estiver definido, ignorando erros transitórios de queda de conexão do usuário.

#### Scenario: Captura de erro de runtime no navegador em produção
- **WHEN** ocorrer um erro JavaScript não tratado ou `unhandledrejection` no navegador com `VITE_SENTRY_DSN` configurado
- **THEN** o módulo `telemetria.js` DEVE enviar o relatório de exceção para o Sentry com a URL da página e o User-Agent.

#### Scenario: Ignorar falha de fetch por desconexão offline do navegador
- **WHEN** ocorrer uma rejeição de Promise causada exclusivamente por ausência de rede do cliente (`Failed to fetch` / `NetworkError` com `navigator.onLine === false`)
- **THEN** o módulo `telemetria.js` NÃO DEVE reportar o evento como bug da aplicação no Sentry.

### Requirement: Reporte Deduplicado de Subfontes Degradadas em Coletores Periódicos
Quando uma execução periódica concluir com `HTTP 200` mas registrar subfontes externas em estado `falha` ou `parcial` em `saude_fontes`, o coletor SHALL reportar a anomalia ao Sentry imediatamente na transição de queda (`ok` ou ausente para degradado) e reemitir alerta apenas em batimentos espaçados de `6 horas` caso a degradação persista.

#### Scenario: Alerta imediato no Sentry na transição de queda de subfonte externa
- **WHEN** uma subfonte externa que estava `ok` (ou ausente no snapshot anterior) passar para `falha` ou `parcial` durante uma execução de `sincronizar-clima-picos`
- **THEN** o coletor DEVE enviar um alerta `level: "warning"` ao Sentry contendo a tag da subfonte e o detalhe completo do erro HTTP, sem aguardar ciclos futuros.

#### Scenario: Supressão de ruído durante falha persistente e reemissão após 6 horas
- **WHEN** a mesma subfonte permanecer degradada em ciclos subsequentes de 10 minutos após já ter sido alertada no Sentry
- **THEN** o coletor NÃO DEVE reenviar alertas duplicados antes de decorridas `6 horas` do último alerta daquela subfonte, reemitindo um batimento de persistência ao atingir `6 horas` de indisponibilidade contínua.
