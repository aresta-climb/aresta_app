# Princípios de Engenharia Aresta (`aresta_app`)

Para garantir que o nosso código, seja ele escrito por humanos ou por agentes autônomos de IA (como Google Antigravity e OPSX), se mantenha coeso, testável, sustentável e simples, adotamos treze princípios basilares e inegociáveis.

Estes princípios devem guiar toda e qualquer nova implementação, revisão ou refatoração no repositório do aplicativo.

## I. Tudo em Português
Todo o repositório deve **OBRIGATORIAMENTE** ser em português brasileiro. Isso inclui, mas não se limita a: documentação, especificações (OpenSpec), comentários de código, docstrings (`///`), mensagens de erro, nomes de bibliotecas, classes, widgets, funções, métodos e variáveis.
*Exceções:* Nomes de pacotes de terceiros, APIs nativas do Flutter/Dart, termos técnicos consolidados do ecossistema e títulos de seção exigidos em inglês pelo schema do OpenSpec.

## II. Modularidade e Desacoplamento (Library-First / Feature-First)
Toda funcionalidade DEVE começar e ser estruturada como uma biblioteca ou componente modular independente.
- Os serviços, utilitários e widgets devem ser autossuficientes, testáveis de forma isolada e claramente documentados.
- Evite criar arquivos, classes ou widgets que sirvam apenas para fins puramente organizacionais; cada módulo separado deve ter um propósito funcional claro e uma interface pública coesa.
- Não misture regras de negócios em grandes monólitos de UI. Mantenha a separação de responsabilidades (MVVM) limpa.

## III. Testes Orientados a Comportamento e Espelhamento 1:1
Os testes devem validar **o que** o código ou widget faz (comportamento), e nunca **como** ele foi implementado internamente.
- **Espelhamento 1:1 Obrigatório**: QUALQUER arquivo `.dart` de lógica ou UI em `lib/` DEVE possuir um arquivo `_test.dart` correspondente na pasta `test/` (espelhando a mesma estrutura de diretórios do `lib/`). Se decidimos separar código em um arquivo próprio, ele possui por definição uma interface pública que deve ser testada.
- **Um Teste por Comportamento (Behavior-Driven Testing)**: Cada bloco `test()` ou `testWidgets()` deve verificar um único comportamento ou fluxo observável através da API pública ou interação de UI (seguindo a estrutura *Dado/Quando/Então* ou *Preparar/Agir/Verificar*).
- **Proibição de Change-Detector Tests**: É estritamente proibido escrever testes acoplados à implementação interna (inspecionar estado privado, verificar chamadas de métodos auxiliares internos ou replicar a lógica de produção no asserto). Uma refatoração interna que preserve o comportamento observável nunca deve quebrar os testes.
- **Determinismo Sem Tempo *Wall-Clock* nem Esperas Fixas**: É proibido basear asserções em limiares de relógio real (*wall-clock*/cronômetro) ou sincronizar fluxos assíncronos em testes com esperas fixas (`Future.delayed`/`sleep`). Valide sempre invariantes comportamentais determinísticos e sincronize operações assíncronas por eventos observáveis (`Completer`, fluxos controlados ou polling sobre condição verificável).

## IV. 100% de Cobertura Comportamental e TDD (Red-Green-Refactor)
O Desenvolvimento Orientado a Testes (Test-Driven Development) e a cobertura integral são **obrigatórios** e inegociáveis.
- **Ciclo Red-Green-Refactor**: Os testes DEVEM ser escritos e vistos falhar (*Red*) antes do início de qualquer implementação de código de produção (*Green*), seguidos de refatoração (*Refactor*).
- **100% de Test Coverage via Comportamento**: Qualquer alteração submetida deve manter 100% de cobertura de testes (unitários e de widget) atingida exclusivamente exercitando comportamentos reais pela interface pública.
- **Resolução de Cobertura pelo Design**: Se uma linha ou ramificação (`if/else`, `try/catch`) não puder ser alcançada por um teste de comportamento público, **o defeito está no código de produção** (código morto, validação defensiva redundante ou acoplamento direto de I/O). A solução obrigatória é simplificar o código de produção ou remover a ramificação inalcançável — sendo proibido usar mocks internos ou expor métodos privados para forçar cobertura artificial.

## V. Fidelidade de Produção, Anti-Mocking e Testes de Integração em Primeiro Lugar
A suíte de testes deve ser representativa do comportamento real do aplicativo em produção.
- **Testes de Integração e Fronteira em Primeiro Lugar**: Priorize testar as fronteiras, contratos e interações de componentes antes de descer para detalhes isolados.
- **Proibição de Mocks para Código Interno**: É proibido usar `mocktail`, `mockito` ou classes `extends Mock` para isolar classes, modelos Protobuf, `ValueNotifier`, árvore de navegação ou serviços internos do próprio projeto. Use sempre instâncias reais, Protobufs reais e diretórios temporários reais (`Directory.systemTemp`).
- **Bibliotecas `test-only` de Fakes Determinísticos**: Para fronteiras externas (rede HTTP, Firebase, armazenamento seguro, banco local ou plugins nativos), devem ser utilizadas **bibliotecas `test-only` de Fakes determinísticos** em memória ou micro-servidores locais (configuráveis inclusive para simular falhas determinísticas de I/O), evitando reimplementar stubs ad-hoc em cada arquivo de teste.
- **Fakes Também São Bibliotecas Testadas**: Toda biblioteca de Fake (`*_fake.dart`) é uma biblioteca de primeira classe e DEVE obrigatoriamente possuir seu próprio arquivo de teste espelhado (`*_fake_test.dart`) garantindo que o Fake cumpre fielmente o contrato real.

## VI. Simplicidade, Anti-Abstração e Documentação Contínua
O código DEVE ser simples, declarativo, bem documentado e fácil de compreender.
- Evite abstrações prematuras e códigos "espertos" (complexidade desnecessária). Siga a regra de ouro: *"Melhor um pouco de duplicação do que a abstração errada."*
- Pratique o DRY (Don't Repeat Yourself) de forma prudente: extraia apenas o que for óbvio e simples para reutilização clara.
- Toda implementação DEVE ser documentada através de **docstrings** (`///` no Dart) explicando *o porquê* (intenção) e não apenas *o quê* (ação), e toda nova funcionalidade ou mudança arquitetural DEVE atualizar os arquivos `README.md` pertinentes.

## VII. Inegociabilidade Perante Código Legado (Regra do Escoteiro)
A existência de código ou testes legados no repositório que ainda não sigam integralmente estes padrões **NÃO é desculpa nem precedente** para violá-los.
- Agentes autônomos e desenvolvedores estão proibidos de imitar antipadrões presentes em arquivos vizinhos (como uso de `mocktail`/`mockito`, *change-detector tests* ou identificadores em inglês).
- Sempre que tocar em um arquivo ou módulo existente que viole este `AGENTS.md`, você DEVE refatorar o trecho e os testes afetados para que passem a seguir integralmente estes princípios.

## VIII. Fail-Fast, Proibição de Fallbacks Silenciosos e Observabilidade Obrigatória no Sentry
O código DEVE operar por padrão sob a filosofia **Fail-Fast** (falhar cedo, de forma ruidosa e explícita), realizar **cortes limpos** ao evoluir contratos, schemas e arquiteturas e reportar anomalias ao **Sentry**.
- **Proibição de Fallbacks Legados por Padrão**: Quando um contrato, schema, formato de arquivo ou fluxo arquitetural for substituído, o caminho antigo DEVE ser integralmente removido na mesma alteração (migrando os dados existentes de uma só vez quando necessário). Por padrão, é proibido manter parâmetros opcionais legados, leitura dupla (*dual-read*) de formatos obsoletos ou ramificações de retrocompatibilidade. **Exceção de Feature Flag em Beta**: enquanto uma nova experiência permanecer atrás de uma feature flag desligada por padrão, o fluxo legado correspondente NÃO deve ser removido prematuramente — deve permanecer isolado sob `!flag` até o corte definitivo com a remoção da flag.
- **Proibição de Degradação Silenciosa e Engolimento de Erros**: É proibido usar blocos `try/catch` genéricos que engulam exceções (blocos vazios, retorno de valores vazios/padrão mágicos) para mascarar pré-condições violadas ou acoplamento indevido entre módulos. Se uma pré-condição, dependência ou invariante falhar, o sistema DEVE lançar uma exceção clara imediatamente para que a falha seja capturada nos testes, no CI ou no Sentry.
- **Observabilidade Obrigatória no Sentry**: Toda funcionalidade nova ou refatorada no aplicativo (serviços de sincronização/rede, Isolates, fluxos de autenticação/perfil, renderizadores de mapa/croqui e ViewModels) DEVE integrar o `AppLogger` (`logError`, `logCrash` ou `logFalhaSyncOuDownload` com `StackTrace` completo) para reportar imediatamente ao Sentry e ao Crashlytics comportamentos inesperados, quebras de contrato/invariante e erros HTTP definitivos, sendo proibido usar `print`/`debugPrint` ou `catch (_) {}`. Mesmo quando uma contingência explícita (*escape hatch*) for autorizada, seu acionamento por falha não-offline DEVE ser reportado ao Sentry.
- **Padronização Obrigatória de `logAviso` para GA4**: Toda chamada a `AppLogger.instance.logAviso` DEVE informar os parâmetros nomeados obrigatórios `origem` e `acao` como strings literais constantes em `snake_case` (2 a 40 caracteres, sem interpolação `$`) para garantir baixa cardinalidade no evento `aviso_operacional` enviado ao Google Analytics 4 (`detalhe` é higienizado contra PII e truncado em 100 caracteres automaticamente), sendo proibido interpolar `stackTrace` em `logAviso` (validado em CI por `padrao_log_aviso_arquitetura_test.dart`).
- **Exceção Explícita (*Escape Hatch*)**: Fallbacks (sejam de compatibilidade ou dentro da lógica de negócios) e degradações graciosas **SÓ** podem ser implementados quando **explicitamente solicitados pelo usuário** para um caso específico. Agentes autônomos jamais devem introduzir fallbacks por iniciativa própria; na dúvida se um cenário exige fallback ou erro explícito, o padrão é falhar explicitamente ou perguntar ao usuário.

## IX. Responsividade Inegociável da UI e Execução Pesada em Background (Orçamento de Meio Frame)
O Isolate principal de interface gráfica (UI Isolate do Flutter) **JAMAIS** deve executar trabalho síncrono que exceda o orçamento de **meio frame (`~8ms` a 60fps / `~4ms` a 120fps)**, mantendo margem folgada abaixo do limite de um frame para evitar *jank* ou congelamento de animações e gestos.
- **Execução Pesada Fora do UI Isolate**: Qualquer operação computacionalmente intensiva ou de I/O pesado — como desserialização/serialização de grandes árvores Protobuf, descompressão de pacotes, indexação de busca textual, decodificação/processamento de imagens ou sincronização de deltas — DEVE obrigatoriamente ser delegada para `Isolate.run` / `SyncIsolate` ou fluxos assíncronos não bloqueantes em background.
- **Coalescência de Notificações**: Atualizações de estado provenientes de operações em lote em background devem notificar os `ValueNotifier`s / listeners de UI de forma atômica e coalescida, evitando múltiplos rebuilds consecutivos no mesmo ciclo de quadros.

## X. Testes de Widget, Isolates Reais e Arquitetura Reativa
- **Testes de Widget em Primeiro Lugar na UI**: Priorize `testWidgets` para validar os fluxos visuais e interações reais do usuário de ponta a ponta na interface.
- **Fidelidade em Isolates e Sincronização**: Testes de sincronização em background (`SyncService` / `SyncIsolate`) devem utilizar micro-servidores HTTP locais em `localhost` e arquivos temporários reais para atravessar fronteiras de memória de `Isolate` com fidelidade de produção.
- **Navegação em Árvore e Estado Reativo**: Respeite a arquitetura de navegação baseada em árvore de nós (`AppNav` / `PageListenableBuilder`) e modelos Protobuf imutáveis/reativos sem introduzir estado global acoplado:
  - Todo modal, bottom sheet ou rota imperativa sobreposta à árvore DEVE usar `rootNavigator: true` / `useRootNavigator: true` para empilhar acima do `PopScope` raiz do `TreeNavigationWrapper` e permitir fechamento pelo botão Voltar do SO;
  - Páginas preservadas em `_paginasDaPilhaCache` não remontam ao voltar de subpáginas internas (não zerar `onBackInterceptor` quando `staysInSameCroqui == true`), e no Android `MainActivity.moveTaskToBack(true)` mantém a `FlutterEngine` viva em RAM entre dias (estados "por sessão/dia" devem ancorar na data local com relógio injetável, nunca em `static bool` simples);
  - **Ciclo de vida de `State.mounted` e `BuildContext` em modais**: dentro de subclasses de `State<T>`, verifique sempre `mounted` diretamente — é proibido usar `context.mounted` (o getter `State.context` lança null-check quando desmontado). Ações em modais que chamam `pop()` antes de abrir overlays ou callbacks assíncronos (como `BetterFeedback`) DEVEM capturar `navigator.context` antes do `pop()` e proteger o consumidor com fallback `appNavigatorKey.currentContext`.
- **Centralização de Mídia e Datasets**: Widgets, extratores e serviços em `frontend/lib/` NÃO devem ler `File('$downloadsPath/...')` nem usar `NetworkImage` diretamente; toda leitura de `.binarypb` deve passar por `DatasetRepository.getCroqui` e toda resolução/pré-carregamento de imagens por `ProvedorImagemAresta` (preservando cache em 4 camadas e funcionamento offline).
- **Integridade de Internacionalização (i18n) e RTL**: É proibido usar `letterSpacing > 0` em estilos de texto (quebra ligaduras cursivas do árabe), `EdgeInsets`/`Alignment` fixos não direcionais em lugar de `*Directional`, ou desvios inline por idioma (`ehPt` / `locale.languageCode ==`) fora do `slang` (validado em CI por `proibicao_letter_spacing_test.dart`, `rtl_direcionalidade_test.dart` e `paridade_i18n_test.dart`).

## XI. Proibição Absoluta de Dados Mockados ou Inventados em Produção
É **terminantemente proibido** incluir dados mockados, sintéticos, simulados, estimativas inventadas à mão ou *placeholders* disfarçados de dados reais em qualquer código de produção (`frontend/lib/`, pipelines, assets ou banco de dados).
- **Zero Mock Data fora de Testes**: Nenhum percentual, métrica estatística, coordenada, leitura meteorológica, vetor físico (ex.: direção/velocidade de vento padrão quando a fonte falha), lista de exemplo ou estado de UI em produção pode ser fabricado, *hardcoded* ou simulado. Se o dado real ainda não foi medido por uma fonte auditável ou se a coleta falhou, o código de produção DEVE omitir o valor ou exibir explicitamente o estado real de indisponibilidade/pendência (em conjunto com o Princípio VIII — *Fail-Fast*).
- **Restrição Estrita a Ambientes de Teste**: Dados simulados, *fixtures* sintéticas e bibliotecas de Fakes determinísticos (`*_fake.dart`) são permitidos **exclusivamente** dentro de diretórios e ambientes isolados de teste (`frontend/test/`, `*_test.ts`), jamais podendo ser importados, embarcados ou referenciados pelo código de produção.

## XII. Governança de Propostas de Melhoria do Aresta (PMAs) e Pull Requests
- **PMA Aprovada antes de Funcionalidades Novas**: é proibido iniciar mudanças OpenSpec ou código de funcionalidades novas ou alterações de contratos sem uma `PMA-NNNN` aprovada e integrada na branch `main` em `frontend/lib/aresta_api/pmas/` (sem campo `Status` de exceção como `Rascunho` ou `Rejeitada`). Caso não exista PMA aprovada, interrompa imediatamente e conduza `/explorar-pma` (seguido de `/grill-me` e `/propor-pma`).
- **OpenSpec antes de Código de Funcionalidades Novas**: após a aprovação da PMA, é obrigatório detalhar a mudança no `openspec/` local deste repositório antes de escrever código de produção.
- **Via Rápida para Correções**: bugfixes, issues do Sentry / Robô Caótico, otimizações internas e refatorações sem alterar produto dispensam PMA (sendo o OpenSpec técnico opcional), mas exigem TDD e envio via Pull Request (sem `git push` direto na `main`).
- **Higiene de Submódulos e DCO**: Mantenha os submódulos (`frontend/lib/aresta_api`, `frontend/legal/repo`) sempre sincronizados na branch `main` (sem *detached HEAD*) e garanta assinatura DCO (`git commit -s`) em todos os commits, inclusive atualizações de submódulo.

## XIII. Fronteiras de Repositório e Contratos Canônicos Obrigatórios em `aresta_api`
- **Mapa Canônico do Ecossistema**:
  - `aresta_app`: Aplicativo móvel Flutter (`frontend/`), documentação do cliente (`docs/`) e especificações locais (`openspec/`).
  - `aresta_backend`: Único repositório de infraestrutura de servidor — Supabase Edge Functions (`supabase/functions/`, incluindo `sincronizar-clima-picos`, `app-feedback`, `git-proxy` e `create-pr`), migrations PostgreSQL (`supabase/migrations/`), regras PowerSync (`supabase/powersync_sync_rules.yaml`) e Cloudflare Workers (`cloudflare/`).
  - `aresta_api` (submódulo em `frontend/lib/aresta_api/`): Fonte única de verdade dos contratos entre processos — especificações OpenAPI 3.1 (`openapi/`), esquemas binários Protobuf (`proto/`), schemas SQLite/D1 compartilhados (`sql/`), Propostas de Melhoria (`pmas/`) e bindings gerados automaticamente (`generated/`).
  - `aresta_db`: Base aberta de croquis e interações comunitárias (`database/`, `interacoes/`), Aresta Editor Desktop (`editor/`) e compilador de `.binarypb` / `catalogo.db`.
  - `arestaclimb.com` (submódulo em `frontend/legal/repo/`): Portal institucional, vitrine web e documentos jurídicos versionados.
- **Proibição de Backend em `aresta_app`**: É estritamente proibido manter diretórios `supabase/`, `cloudflare/` ou `docs/arquitetura/sql/` (migrations PostgreSQL, Edge Functions, Cloudflare Workers ou regras PowerSync) neste repositório. Toda infraestrutura de backend reside exclusivamente em `aresta_backend`.
- **Fonte Única de Contratos em `aresta_api`**: Toda comunicação entre processos ou servidores próprios do ecossistema (REST/OpenAPI 3.1 em `aresta_api/openapi/`, esquemas binários `.proto` em `aresta_api/proto/` e schemas SQLite/D1 compartilhados entre processos em `aresta_api/sql/`, ressalvadas tabelas SQLite estritamente internas de estado local do dispositivo) DEVE estar registrada e compilada no submódulo `frontend/lib/aresta_api`.
- **Zero Duplicação Manual de Transporte**: Clientes de rede em `frontend/lib/` DEVEM importar URLs de servidores, rotas REST e DTOs/Protobufs gerados diretamente de `frontend/lib/aresta_api/openapi/generated/dart/` e `frontend/lib/aresta_api/proto/generated/`, sendo proibido codificar strings literais de hosts ou rotas próprias (`*.supabase.co`, `catalogo.arestaclimb.com`, `previa.arestaclimb.com`, `feedback.arestaclimb.com`, `/rest/v1/`, `/functions/v1/`, `/auth/v1/`, `/storage/v1/`) fora dos artefatos compilados (validado em CI por `fronteiras_contratos_aresta_api_test.dart`).

---
> **Nota para Agentes Autônomos**: Vocês estão estritamente obrigados a considerar este documento como diretriz de mais alta prioridade ao planejar arquitetura, sugerir refatorações, ou implementar novas rotinas (incluindo o uso do OpenSpec).
