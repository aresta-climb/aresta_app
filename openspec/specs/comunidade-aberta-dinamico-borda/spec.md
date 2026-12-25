# comunidade-aberta-dinamico-borda Specification

## Purpose

Define a arquitetura de leitura pública 100% em borda (`dinamico.arestaclimb.com/v1/picos/{pico_id}/comunidade.binarypb`, licença ODbL 1.0) e escrita/consulta autenticada em `public.interacoes_comunidade` no `aresta_app` (PEA-0037), com `pico_id` obrigatório, remoção de `status` e de leituras anônimas no PostgREST, isolamento de erros no armazenamento local sem `catch (_) {}`, precedência estrutural `outbox > overlayOtimista > base ComunidadePico` imune a *clock skew* e hidratação de alertas de terceiros via `LeitorComunidadeDinamica`.

## Requirements

### Requirement: Corte Limpo da Escrita e Leitura Autenticada em `interacoes_comunidade` com `pico_id` Obrigatório
O aplicativo SHALL serializar toda interação (`ItemFilaInteracao`) e mutação (`MutacaoFilaInteracao`) com `pico_id` obrigatório (`^[A-Za-z0-9_-]{1,128}$`) e sem `status`, enviando escritas exclusivamente pelas rotas canônicas de `interacoes_comunidade.dart` via `ClienteInteracoesComunidadeSupabase`, SHALL remover qualquer leitura anônima no PostgREST e SHALL isolar falhas de desserialização em `ArmazenamentoFilaInteracoes` com `AppLogger` sem `catch (_) {}`.

#### Scenario: Envio autenticado de voto, comentário ou alerta inclui `pico_id` e omite `status`
- **WHEN** `ClienteInteracoesComunidadeSupabase.inserirInteracao` envia um `ItemFilaInteracao` para o Supabase
- **THEN** envia `POST /rest/v1/interacoes_comunidade` com `Authorization: Bearer <accessToken>`, payload JSON contendo `pico_id` válido (`id_slug`) e sem a chave `status`
- **AND** edições/exclusões (`PATCH`/`DELETE`) operam em `/rest/v1/interacoes_comunidade` sem filtro `status=eq.PENDENTE`, sendo que mutações sobre itens já enviados (`itensOtimistasConfirmados`) sempre executam `PATCH`/`DELETE` no PostgREST e permanecem em `mutacoesOtimistasConfirmadas` com seu próprio `enviadoEm`.

#### Scenario: Leitura no PostgREST é restrita ao próprio autor autenticado para *"Meus Alertas"* e aborta em carência
- **WHEN** `ClienteInteracoesComunidadeSupabase.buscarInteracoesRelacionadasAoAutor` é invocado
- **THEN** exige `accessToken` não vazio (lançando `ExcecaoHttpInteracoesComunidade(401)` se ausente), envia `GET /rest/v1/interacoes_comunidade?order=criado_em.asc&select=*` com `Authorization: Bearer <accessToken>` e não expõe métodos de leitura pública por `escalada_uid`
- **AND** `SincronizadorLeituraInteracoes.sincronizarMeusAlertasContribuidos` aborta sem disparar requisição HTTP quando o perfil está em carência de exclusão (`estaEmCarenciaExclusao == true`).

#### Scenario: Isolamento item a item de entradas legadas ou corrompidas em `ArmazenamentoFilaInteracoes`
- **WHEN** `ArmazenamentoFilaInteracoes` carrega uma lista persistida contendo um item legado sem `pico_id` ao lado de itens válidos, ou JSON corrompido
- **THEN** descarta apenas o item legado registrando `AppLogger.instance.logAviso` sem perder os itens válidos (e registra `AppLogger.instance.logError` com `StackTrace` em caso de JSON corrompido), sem nunca usar `catch (_) {}` silencioso.

### Requirement: Leitura Pública 100% via Borda Mesclada com Outbox e Overlay Otimista
`RepositorioInteracoesVia` e `SincronizadorLeituraInteracoes` SHALL obter votos, comentários e alertas ativos exclusivamente de `LeitorComunidadeDinamica.obterComunidadePico(picoId)` com precedência estrutural `outbox > overlayOtimista > base ComunidadePico`, expirando cada entrada otimista por `picoId` quando `geradoEm >= enviadoEm`, limpando o estado em memória quando um pico zera no índice carregado e retendo `(picoId, codigoGrauOficial, ehBoulder)` para re-projeção reativa.

#### Scenario: Ação recém-enviada permanece visível até o próximo ciclo de 10 minutos e expira ao ser refletida no R2
- **WHEN** o usuário publica ou edita um comentário, voto ou alerta às `10:02:00Z` (drenado com sucesso para `/rest/v1/interacoes_comunidade`) enquanto `comunidade.binarypb` do pico ainda possui `gerado_em = 10:00:00Z`
- **THEN** a projeção aplica precedência `outbox > overlayOtimista > base ComunidadePico` (imune a *clock skew*, substituindo voto anterior no overlay otimista e preservando `confirmadoresUids` de terceiros) sem duplicação
- **AND** quando uma nova sincronização entrega `ComunidadePico` com `gerado_em = 10:10:00Z` (`>= enviadoEm`) — ou índice carregado com `gerado_em >= enviadoEm` omitindo `COMUNIDADE` para o pico — o overlay otimista (itens e mutações) daquele `picoId` é expurgado automaticamente e `_dadosPorEscalada`/`_votosLocaisPorAutor` refletem exatamente o snapshot oficial da borda.

#### Scenario: Hidratação de alertas de terceiros confirmados (`+1`) na Caderneta *"Meus Alertas"* e propagação de `picoId`
- **WHEN** `sincronizarMeusAlertasContribuidos` recebe do PostgREST autenticado uma linha `CONFIRMACAO_ALERTA` do usuário apontando para `alerta_alvo_uid` criado por terceiro em `pico_id`
- **THEN** consulta `LeitorComunidadeDinamica.obterComunidadePico(pico_id)` para hidratar categoria, autor, detalhe, `picoId` e todos os `confirmadoresUids` de terceiros do alerta ativo correspondente sem requerer leitura de linhas de terceiros no Supabase
- **AND** `CatalogoViasCaderneta.obterPicoIdDaVia` resolve o `id_slug` canônico (`idCroqui`/`idSlug` via `RepositorioCatalogo`, nunca `croquiUid` NanoID), garantindo `picoId` em todas as ações da `CadernetaPage` inclusive nas resoluções pendentes drenadas no `dispose()` de `PerfilViewModel`.
