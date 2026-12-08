# Proposal

## Why

Na tela de detalhes da via (`ViaPage`), as 5 pílulas interativas de votação rápida (`SeletorPilulasVotoGrauVia`) permitem que qualquer escalador autenticado vote na dificuldade em 1 toque sem declarar uma ascensão encadenada, além de o formulário `ModalRegistroCadena` permitir enviar voto de grau mesmo ao registrar apenas uma `Tentativa` (`TipoAscensao.tentativa`). Adicionalmente, exibir o grau sugerido pela comunidade a partir de apenas 1 ou 2 votos gera distorções estatísticas por amostras unitárias não representativas.

> **Governança PEA**: Dispensa PEA (ajuste de integridade estatística e restrição de regra de negócio existente no cartão de grau e registro de ascensão sem alteração de contratos `.proto`/`.sql`, conforme orientação explícita do mantenedor).

## What Changes

- **Cartão de Grau Estático na `ViaPage` (Remoção dos Botões de Voto Direto)**:
  - Remover `SeletorPilulasVotoGrauVia`, `OpcaoPilulaVotoGrauVia`, `pilulasVoto`, `aoVotarGrau`, `_votarGrauDireto`, `ViaViewModel.votarGrauComunidade` e `ResultadoVotoGrauVia` (corte limpo conforme Princípios IV e VIII do `AGENTS.md`).
  - Manter `CartaoGrauVia` estritamente estático e informativo: coluna `GRAU OFICIAL` à esquerda e coluna `CONSENSO DA COMUNIDADE` à direita (com `AnelConsensoGrauVia` e `BarrasDistribuicaoGrauVia` somente leitura quando o quórum mínimo for atingido).
- **Votação de Dificuldade Restrita a Cadenas (`TipoAscensao.isCadena == true`)**:
  - Em `RegistroCadenaViewModel` e `SecaoContribuicaoPublicaAscensao`: permitir seleção e envio de percepção de grau (`deltaGrau` / `grauSugerido`) exclusivamente quando o estilo declarado for uma cadena real (`À Vista`, `Flash` ou `Trabalhado`). Quando o escalador selecionar `Tentativa` (`TipoAscensao.tentativa`), ocultar os chips de votação de grau, exibindo aviso claro de que a avaliação de grau exige cadena, e não persistir voto de dificuldade (permitindo ainda notas privadas na caderneta e comentário opcional de beta quando autenticado).
  - Em `RepositorioInteracoesViaMemoria` e `consolidarItensFilaEmDadosComunidade`: reforçar a invariante de domínio ignorando votos de grau associados a `TipoAscensao.tentativa` e suportando publicação isolada de comentário público sem `ItemFilaInteracao.votoGrau` em registros de tentativa.
- **Quórum Mínimo de 3 Votos Comunitários para Exibir o Grau da Comunidade**:
  - Definir `ConsensoGrauVia.minimoVotosParaExibicao = 3`.
  - Enquanto `totalVotos == 0`, manter `"Sem votos"` e `"Registre sua ascensão para avaliar"`.
  - Quando `1 <= totalVotos < 3` (`1` ou `2` votos), ocultar `grauSugerido`, `AnelConsensoGrauVia` e `BarrasDistribuicaoGrauVia`, exibindo estado estático transparente de formação de consenso (ex.: `"Em formação"` + `"Mínimo de 3 votos (N/3)"` traduzido nos 5 idiomas).
  - Somente quando `totalVotos >= 3`, exibir o grau comunitário consolidado, o anel vetorial de proporções e o gráfico de distribuição de votos.

## Capabilities

### New Capabilities
<!-- Nenhuma nova capability necessária -->

### Modified Capabilities
- `detalhes-via`: Remove os botões de votação direta na `ViaPage`, restringe votos de dificuldade a ascensões encadenadas (`isCadena == true`) e exige ao menos 3 votos comunitários válidos antes de exibir o grau sugerido pela comunidade.

## Impact

- **Código Frontend Afetado**:
  - `frontend/lib/data/modelos/interacao_via.dart` e `frontend/lib/data/modelos/item_fila_interacao.dart`
  - `frontend/lib/services/comunidade/repositorio_interacoes_via.dart`
  - `frontend/lib/utils/modelos_apresentacao_via.dart` e `frontend/lib/utils/extrator_detalhes_tecnicos_via.dart`
  - `frontend/lib/view/view_models/via_view_model.dart` e `frontend/lib/view/view_models/registro_cadena_view_model.dart`
  - `frontend/lib/view/function_library/via_functions.dart`
  - `frontend/lib/widgets/via/cabecalho_e_heroi_via.dart` e `frontend/lib/widgets/via/grafico_consenso_grau_via.dart`
  - `frontend/lib/widgets/caderneta/modal_registro_cadena.dart` e `frontend/lib/widgets/caderneta/secao_contribuicao_publica_cadena.dart`
  - `frontend/lib/idioma/modelo_idioma_app.dart` e dicionários (`pt`, `en`, `es`, `de`, `nl`)
  - `frontend/lib/services/smoke_ci/executor_jornada_smoke.dart`
- **Suíte de Testes (`frontend/test/`)**: Atualização 1:1 via TDD com 100% de cobertura comportamental em todos os modelos, ViewModels e widgets afetados.
