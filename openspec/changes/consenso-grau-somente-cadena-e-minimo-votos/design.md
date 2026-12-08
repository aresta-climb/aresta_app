# Design

## Context

O consenso comunitário de dificuldade só tem valor técnico para outros escaladores quando reflete percepções de quem efetivamente encadenou a linha da base ao topo sem quedas (`À Vista`, `Flash` ou `Trabalhado`) e quando atinge uma amostra mínima que impeça um único voto atípico de sobrescrever visualmente a percepção geral ao lado do Grau Oficial do conquistador.

## Goals / Non-Goals

**Goals:**
- Tornar `CartaoGrauVia` na `ViaPage` um visor puramente estático, removendo todo o código e estado de votação rápida por pílulas na página da via.
- Garantir na UI (`ModalRegistroCadena`) e no domínio (`RegistroCadenaViewModel`, `RepositorioInteracoesViaMemoria`, `consolidarItensFilaEmDadosComunidade`) que votos de grau só existam quando `TipoAscensao.isCadena == true`.
- Exigir `ConsensoGrauVia.minimoVotosParaExibicao = 3` votos válidos antes de revelar `grauSugerido`, `AnelConsensoGrauVia` e `BarrasDistribuicaoGrauVia`.

**Non-Goals:**
- Impedir escaladores que registraram uma `Tentativa` de salvar notas privadas na caderneta ou publicar dicas/betas textuais opcionais para a comunidade.
- Fabricar ou inventar votos sintéticos para completar o quórum mínimo (respeito absoluto ao Princípio XI do `AGENTS.md`).

## Decisions

### 1. Quórum Mínimo de 3 Votos (`ConsensoGrauVia.minimoVotosParaExibicao = 3`)
- **Decisão**:
  | `totalVotos` válidos | `exibirConsenso` (`possuiVotos` visual) | Destaque na coluna `CONSENSO DA COMUNIDADE` | Subtítulo | Gráfico de Barras |
  | :--- | :---: | :--- | :--- | :---: |
  | `0` | `false` | `"Sem votos"` | `"Registre sua ascensão para avaliar"` | Oculto |
  | `1` ou `2` | `false` | `"Em formação"` | `"Mínimo de 3 votos (N/3)"` | Oculto |
  | `>= 3` | `true` | Anel vetorial + `grauSugerido` | Resumo percentual de tendência | Visível |
- **Racional**: Informa de forma honesta quantos votos reais já foram acumulados (`1/3`, `2/3`) sem expor precocemente um grau sugerido nem barras enviesadas por 1 ou 2 opiniões.

### 2. Restrição Estrita de Voto a `TipoAscensao.isCadena`
- **Decisão**:
  ```mermaid
  flowchart TD
      Modal["ModalRegistroCadena"] --> Estilo{"estilo.isCadena?"}
      Estilo -->|"Sim (À Vista / Flash / Trabalhado)"| Chips["Exibe chips de grau (-2..+2) e envia voto + beta opcional"]
      Estilo -->|"Não (Tentativa)"| SemVoto["Oculta chips de grau, limpa grauSugerido pessoal e envia apenas beta opcional (se preenchido)"]
  ```
- **Racional**: Alinha a interface do modal com a regra de domínio em `RepositorioInteracoesVia.registrarAvaliacaoAscensao` (onde `deltaGrau` passa a ser opcional `int? deltaGrau` ou omitido quando `estiloAscensao == TipoAscensao.tentativa`), evitando código defensivo inalcançável.

### 3. Corte Limpo das Pílulas de Voto Direto na `ViaPage`
- **Decisão**: Remover `SeletorPilulasVotoGrauVia`, `OpcaoPilulaVotoGrauVia`, `ViaViewModel.votarGrauComunidade`, `ResultadoVotoGrauVia` e as chaves de tradução exclusivas de toast de voto rápido se não possuírem outros consumidores (ou mantê-las apenas onde utilizadas).
- **Racional**: Evita código morto e garante 100% de cobertura LCOV real conforme Princípios IV e VIII do `AGENTS.md`.

## Risks / Trade-offs

- **[Risco] Jornada `SmokeCI` validava apenas 1 voto do usuário atual e clicava em `pilula_voto_grau_-1`** → Mitigação: Atualizar a etapa 6 de `executor_jornada_smoke.dart` para validar que o voto registrado via `ModalRegistroCadena` incrementa `consensoGrau.totalVotos` (mantendo o grau oculto abaixo de 3 votos) e que nenhuma pílula de voto direto é renderizada na `ViaPage`.
