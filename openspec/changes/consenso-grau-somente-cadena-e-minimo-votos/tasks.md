# Tasks

## 1. Domínio, Quórum Mínimo de 3 Votos e Restrição de Voto a Cadenas

- [x] 1.1 Adicionar chaves de tradução para consenso em formação (`1/3`, `2/3`) e aviso de voto exclusivo para cadenas nos 5 dicionários (`pt`, `en`, `es`, `de`, `nl`) e remover chaves órfãs de voto direto se não utilizadas, validando `frontend/test/idioma/`
- [x] 1.2 Implementar via TDD em `ConsensoGrauVia` (`interacao_via.dart`), `consolidarItensFilaEmDadosComunidade` (`item_fila_interacao.dart`) e `RepositorioInteracoesViaMemoria` (`repositorio_interacoes_via.dart`) o quórum `minimoVotosParaExibicao = 3` e o bloqueio de voto de grau para `TipoAscensao.tentativa` (permitindo comentário público isolado), validando seus testes espelhados 1:1
- [x] 1.3 Implementar via TDD em `ApresentacaoConsensoGrauVia` (`modelos_apresentacao_via.dart`) a ocultação do grau comunitário abaixo de 3 votos e a remoção de `OpcaoPilulaVotoGrauVia` / `pilulasVoto`, validando `modelos_apresentacao_via_test.dart`

## 2. ViewModels e Dumb UI Estática na `ViaPage` e `ModalRegistroCadena`

- [x] 2.1 Remover via TDD `votarGrauComunidade` e `ResultadoVotoGrauVia` de `ViaViewModel`, `SeletorPilulasVotoGrauVia` de `grafico_consenso_grau_via.dart` e `aoVotarGrau` de `CartaoGrauVia` / `AreaHeroiTopoGrauVia` / `CorpoDetalhesVia`, mantendo a exibição estática com suporte a `tituloSemConsenso`, validando `via_view_model_test.dart`, `grafico_consenso_grau_via_test.dart`, `cabecalho_e_heroi_via_test.dart` e `via_test.dart`
- [x] 2.2 Implementar via TDD `permiteVotarGrau` em `RegistroCadenaViewModel` e ocultar os chips de percepção de grau em `SecaoContribuicaoPublicaAscensao` / `ModalRegistroCadena` quando `tipoAscensao == TipoAscensao.tentativa`, atualizando `executor_jornada_smoke.dart` e validando `registro_cadena_view_model_test.dart`, `secao_contribuicao_publica_cadena_test.dart` e `modal_registro_cadena_test.dart`
