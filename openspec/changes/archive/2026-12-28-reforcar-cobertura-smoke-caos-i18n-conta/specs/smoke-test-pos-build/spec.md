## MODIFIED Requirements

### Requirement: Jornada Ponta a Ponta Pós-Build com Login OIDC e Abertura de Croqui
Antes da aprovação de um lançamento, o pacote descartável compilado com minificação/ofuscação no Android e para o iOS Simulator DEVE (MUST) concluir com sucesso a jornada principal do escalador envolvendo idiomas, modo padrão clássico vs. experimental, clima e comunidade em borda, sem mockar SQLite, Protobuf, caderneta, interações, avatares, modais ou canais nativos.

#### Scenario: Execução completa da jornada de smoke em Android e iOS
- **WHEN** o orquestrador inicia o servidor local de smoke e lança o aplicativo no emulador Android ou no iOS Simulator
- **THEN** o aplicativo conclui o aceite real de `TermsOfUsePage` (com troca de idioma no seletor compacto a partir de `kLegalVersion - 1`), sincroniza catálogo Protobuf e snapshots dinâmicos (`previsao.binarypb` e `comunidade.binarypb`), valida o modo padrão (*Explorar clássico*, *Mapa Global clássico* e ausência de umidade no pico) antes de ligar o switch experimental, valida OTP (cancelamento de onboarding + seleção de clube), isolamento de outbox offline ao trocar da conta OTP para Google, Apple OIDC no iOS, retorno contextual pós-login da `ViaPage`, upload + `DELETE` de avatar no R2, edição de perfil, *Tentativa* sem voto + transição do quórum `2/3 → 3/3` na `ViaPage`, CRUD de cadena e comentário, alertas Waze (`+1` no mapa, retenção offline `503`, edição, resolução com *"Desfazer"* e exclusão em *Meus Alertas*), `refresh_token`, agendamento de exclusão, ocultação em `comunidade.binarypb`, portão bloqueante offline + *Sair da conta* offline preservando croquis e cancelamento online restaurando o estado completo.

#### Scenario: Falha imediata ao capturar erro de framework ou plataforma durante o smoke
- **WHEN** ocorre qualquer exceção não tratada no framework ou na plataforma nativa, ou alguma etapa falha durante a jornada de smoke
- **THEN** o aplicativo reporta a falha detalhada ao orquestrador local e o pipeline encerra com erro antes do corte de versão

### Requirement: Validação Multiplataforma de Autenticação Sem Senha em Loopback
O servidor local e a jornada pós-build SHALL validar em loopback os fluxos de termos, autenticação sem senha, onboarding com clube, isolamento de contas offline, avatares no R2 (`PUT`/`DELETE`), `refresh_token` e o ciclo de carência de exclusão (incluindo saída offline no portão e cancelamento).

#### Scenario: Ciclo de Magic Code OTP, logout e login social específico por plataforma
- **WHEN** a jornada pós-build executa a sequência inicial de termos e autenticação pela UI real
- **THEN** o app conclui a atualização em `TermsOfUsePage` com troca de idioma, valida *Explorar clássico*, *Mapa Global clássico* e pico sem umidade antes de abrir Configurações, valida cancelamento de onboarding OTP sem perfil órfão e conclusão com seleção de clube, confirma que um item offline (`503`) da conta OTP é expurgado no logout sem vazar para a conta Google subsequente, valida ausência ou presença do botão Apple conforme a plataforma (concluindo Apple OIDC no iOS Simulator), conclui login Google nativo a partir da `ViaPage` confirmando retorno contextual e valida upload + remoção (`DELETE` R2) + novo upload de avatar e edição de nome no `DialogoEditarPerfil`.

#### Scenario: Renovação de token e exclusão definitiva de conta pela interface
- **WHEN** a jornada conclui as verificações de caderneta, executa `refresh_token`, agenda a exclusão via **Dados e Privacidade** → `PaginaExcluirConta` e exercita o portão offline e online
- **THEN** o servidor local valida `POST /auth/v1/token?grant_type=refresh_token`, `POST /rest/v1/rpc/agendar_exclusao_minha_conta` e `POST /auth/v1/logout?scope=global`, retorna `HTTP 401` em `GET /rest/v1/interacoes_comunidade` sem Bearer e oculta as interações do autor em `comunidade.binarypb`, o app limpa sessão/caderneta/outbox locais preservando o croqui baixado, o re-login exibe `PaginaContaExclusaoAgendada`, a reinicialização offline mantém o portão ativo com zero escritas remotas, acionar **Sair da conta** ainda offline libera o modo desautenticado preservando o croqui, e relogar online e tocar em **Cancelar exclusão** envia `POST /rest/v1/rpc/cancelar_exclusao_minha_conta` restaurando acesso, caderneta e contribuições em `comunidade.binarypb`.

### Requirement: Ciclo Ponta a Ponta de Interações Comunitárias, Alertas Waze e Outbox Offline
O servidor local (`ServidorSmokeCi`) e a jornada pós-build (`ExecutorJornadaSmoke`) SHALL prover `/rest/v1/interacoes_comunidade` autenticado (com `pico_id` e sem `status`) e `comunidade.binarypb` em `v1/indice.binarypb`, exercitando quórum `2/3 → 3/3`, *Tentativa* sem voto, CRUD de cadena, comentários, alertas Waze, falha `503` offline e ocultação em carência.

#### Scenario: Registro e edição de interação comunitária mais ciclo offline/online de alerta Waze
- **WHEN** a jornada navega até a `ViaPage` e o `MapaInterativoPage` com um alerta inicial e 2 votos de grau semeados por terceiros via `comunidade.binarypb` e dispara falhas `503` controladas
- **THEN** o app valida cartão de grau em formação (`2/3`) sem gráfico de distribuição nem pílulas diretas, registra *Tentativa* confirmando o aviso de voto exclusivo para cadena sem enviar voto de grau, registra *Cadena* com voto `+1` e beta atingindo quórum `3/3` (exibindo anel e barras de distribuição), edita e exclui comentário público, reporta alerta retendo-o offline e drenando após reconexão, confirma (`+1`) alerta de terceiro no `MapaInterativoPage`, edita o próprio alerta, testa resolução com *"Desfazer"*, exclui alerta próprio e edita/exclui a tentativa na `CadernetaPage`.

#### Scenario: Leitura comunitária em borda, escrita com `pico_id`, estabilidade `HTTP 304` e validação de ocultação no pacote comunitário
- **WHEN** a jornada pós-build executa contra `ServidorSmokeCi`
- **THEN** a revalidação sem mutações de `/v1/indice.binarypb` continua retornando `HTTP 304`, `downloadCrag` persiste `previsao.binarypb` e `comunidade.binarypb` (e `deleteCrag` remove ambos), toda escrita em `/rest/v1/interacoes_comunidade` inclui `pico_id = 'serra_smoke_ci'` sem `status`, `GET /rest/v1/interacoes_comunidade` sem `Authorization` recebe `HTTP 401`, e após agendar/cancelar exclusão de conta o `ETag`/`geradoEm` avança deterministicamente e `syncDinamicoService.sincronizar(forcar: true)` + `obterComunidadePico(idCroquiSmoke)` confirma a ocultação e posterior restauração das contribuições do autor.
