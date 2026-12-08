# Spec Delta

## MODIFIED Requirements

### Requirement: Exibição Estática do Consenso Comunitário de Grau com Quórum Mínimo
O cartão comparativo de dificuldade (`CartaoGrauVia`) na `ViaPage` DEVE (MUST) operar exclusivamente como um painel informativo estático — sem botões ou pílulas interativas de votação direta — e SÓ DEVE revelar o grau sugerido pela comunidade, o anel de proporção e o gráfico de distribuição quando a escalada acumular ao menos **3 votos válidos** (`ConsensoGrauVia.minimoVotosParaExibicao == 3`).

#### Scenario: Escalada sem nenhum voto registrado
- **WHEN** a `ViaPage` renderiza `CartaoGrauVia` para uma escalada com `0` votos comunitários
- **THEN** o cartão DEVE exibir o Grau Oficial à esquerda e o texto estático `"Sem votos"` com `"Registre sua ascensão para avaliar"` à direita, sem renderizar botões ou pílulas de voto.

#### Scenario: Escalada com 1 ou 2 votos (abaixo do quórum mínimo de 3)
- **WHEN** a `ViaPage` renderiza `CartaoGrauVia` para uma escalada com `1` ou `2` votos comunitários
- **THEN** o cartão NÃO DEVE exibir o grau sugerido pela comunidade, o anel de consenso nem o gráfico de barras
- **AND** DEVE exibir o indicador estático de consenso em formação informando o progresso real rumo ao mínimo de 3 votos (`1/3` ou `2/3`).

#### Scenario: Escalada com 3 ou mais votos válidos
- **WHEN** a `ViaPage` renderiza `CartaoGrauVia` para uma escalada com `3` ou mais votos comunitários
- **THEN** o cartão DEVE exibir o grau sugerido consolidado acompanhado do `AnelConsensoGrauVia`, do resumo percentual de tendência e do `BarrasDistribuicaoGrauVia` em modo estático (somente leitura).

### Requirement: Votação de Dificuldade Restrita a Ascensões Encadenadas
O sistema DEVE (MUST) permitir a votação na dificuldade de uma escalada exclusivamente durante o registro de uma ascensão efetivamente encadenada (`TipoAscensao.aVista`, `TipoAscensao.flash` ou `TipoAscensao.trabalhado`, onde `isCadena == true`), bloqueando votos de grau em registros de `TipoAscensao.tentativa`.

#### Scenario: Escalador registra uma cadena completa no modal
- **WHEN** o escalador seleciona `À Vista`, `Flash` ou `Trabalhado` no `ModalRegistroCadena`
- **THEN** o bloco de contribuição pública DEVE exibir os chips de percepção de grau (`-2` a `+2`) e contabilizar o voto comunitário ao salvar (quando autenticado).

#### Scenario: Escalador seleciona Tentativa no modal
- **WHEN** o escalador seleciona `Tentativa` (`TipoAscensao.tentativa`) no `ModalRegistroCadena`
- **THEN** o formulário DEVE ocultar os chips de votação de grau, informar que a avaliação de dificuldade requer cadena e salvar o registro sem computar nem enfileirar voto de grau na comunidade.
