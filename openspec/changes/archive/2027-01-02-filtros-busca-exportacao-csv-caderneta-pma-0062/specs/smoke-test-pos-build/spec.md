# smoke-test-pos-build Specification

## MODIFIED Requirements

### Requirement: Ciclo Ponta a Ponta de Interações Comunitárias, Alertas Waze e Outbox Offline
O servidor local (`ServidorSmokeCi`) e a jornada pós-build (`ExecutorJornadaSmoke`) SHALL prover `/rest/v1/interacoes_comunidade` autenticado (com `pico_id` e sem `status`) e `comunidade.binarypb` em `v1/indice.binarypb`, exercitando quórum `2/3 → 3/3`, *Tentativa* sem voto, CRUD de cadena, busca/filtragem dinâmica na `CadernetaPage`, comentários, alertas Waze, falha `503` offline e ocultação em carência.

#### Scenario: Registro e edição de interação comunitária mais ciclo offline/online de alerta Waze
- **WHEN** a jornada navega até a `ViaPage` e o `MapaInterativoPage` com um alerta inicial e 2 votos de grau semeados por terceiros via `comunidade.binarypb` e dispara falhas `503` controladas
- **THEN** o app valida cartão de grau em formação (`2/3`) sem gráfico de distribuição nem pílulas diretas, registra *Tentativa* confirmando o aviso de voto exclusivo para cadena sem enviar voto de grau, registra *Cadena* com voto `+1` e beta atingindo quórum `3/3` (exibindo anel e barras de distribuição), edita e exclui comentário público, reporta alerta retendo-o offline e drenando após reconexão, confirma (`+1`) alerta de terceiro no `MapaInterativoPage`, edita o próprio alerta, testa resolução com *"Desfazer"*, exclui alerta próprio e, na `CadernetaPage`, exercita busca/filtro dinâmico com limpeza de filtros além de editar e excluir a tentativa preservando a cadena real.

#### Scenario: Leitura comunitária em borda, escrita com `pico_id`, estabilidade `HTTP 304` e validação de ocultação no pacote comunitário
- **WHEN** a jornada pós-build executa contra `ServidorSmokeCi`
- **THEN** a revalidação sem mutações de `/v1/indice.binarypb` continua retornando `HTTP 304`, `downloadCrag` persiste `previsao.binarypb` e `comunidade.binarypb` (e `deleteCrag` remove ambos), toda escrita em `/rest/v1/interacoes_comunidade` inclui `pico_id = 'serra_smoke_ci'` sem `status`, `GET /rest/v1/interacoes_comunidade` sem `Authorization` recebe `HTTP 401`, e após agendar/cancelar exclusão de conta o `ETag`/`geradoEm` avança deterministicamente e `syncDinamicoService.sincronizar(forcar: true)` + `obterComunidadePico(idCroquiSmoke)` confirma a ocultação e posterior restauração das contribuições do autor.
