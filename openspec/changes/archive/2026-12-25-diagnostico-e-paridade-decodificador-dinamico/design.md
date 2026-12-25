# Design

## Context

Veja `proposal.md` para a motivação (`FormatException` sem contexto em `ARESTA-APP-Y`/`ARESTA-APP-Z` e assimetria de validação em `SeriePrevisaoFonte`).

Em `frontend/lib/services/clima/decodificador_indice_dinamico.dart`:
- `_validarResumoDiaPrevisao` recebe apenas `ResumoDiaPrevisao` (sem `picoId`) e lança mensagens constantes sem campo nem valor.
- `_validarSeriePrevisao` verifica apenas `isInfinite` em campos `repeated float` e faixa `-1` ou `0..99` em `codigo_wmo`, deixando passar grandezas fisicamente impossíveis (ex.: `chuva_mm: -0.02`).
- `AppLogger.gerarFingerprintFalhaSync` extrai eventual status HTTP de mensagens de exceção usando `(?:\b(?:http|status)\s*[:/]?\s*|\()([1-5]\d{2})\b`; portanto, mensagens diagnósticas não devem colocar números imediatamente após `(`.

## Goals / Non-Goals

**Goals:**
- Fornecer diagnóstico acionável imediato no Sentry (`pico`, `data`/`fonte`, `campo`, `valor`) ao rejeitar `ResumoDiaPrevisao` ou `SeriePrevisaoFonte`.
- Alinhar a validação física de `PrevisaoPicoDetalhada` (`SeriePrevisaoFonte`) às garantias do produtor no `aresta_backend`, preservando `NaN` como ausência honesta.
- Garantir estabilidade do `fingerprint` gerado por `AppLogger.gerarFingerprintFalhaSync`.

**Non-Goals:**
- Relaxar ou introduzir degradação silenciosa na validação Fail-Fast de `v1/indice.binarypb` (Princípio VIII).
- Alterar o contrato `dinamico.proto` ou a lógica de cooldown/fingerprint de `SyncDinamicoService`.

## Decisions

### 1. Extração modular e formato diagnóstico seguro para `FormatException`
- Extrair `DecodificadorPrevisaoDinamica` (`frontend/lib/services/clima/decodificador_previsao_dinamica.dart`), simétrico a `DecodificadorComunidadeDinamica`, para manter `decodificador_indice_dinamico.dart` dentro do limite arquitetural de 650 linhas e encapsular `validarResumoDiaPrevisao` e `decodificarBytes` (`PrevisaoPicoDetalhada`).
- Em `validarResumoDiaPrevisao(ResumoDiaPrevisao dia, {required String picoId})`:
  - Validar explicitamente cada par `(nomeCampo, valor)` (`chuva_min_mm`, `chuva_mediana_mm`, `chuva_max_mm`, `temp_min_c`, `temp_max_c`), emitindo formato estável como:
    `Valor de chuva inválido em ResumoDiaPrevisao [pico=$picoId, data=${dia.dataLocal}, campo=$campo, valor=$valor].`
  - Usar colchetes `[chave=valor]` (nunca `(` antes de número) para evitar falso match na regex `_padraoCodigoStatusHttp` de `AppLogger.gerarFingerprintFalhaSync`.
- Em `_validarSeriePrevisao(SeriePrevisaoFonte serie, {required String picoId})`:
  - Incluir `[pico=$picoId, fonte=${serie.fonteId}, ...]` nas mensagens de metadados, `codigo_wmo`, infinitos e violações de faixa física.

### 2. Regras físicas em `_validarSeriePrevisao`
Validar cada vetor `repeated float` conhecido via mapa de tags Protobuf (`_faixasFisicasPorTag`) e `FieldInfo.protoName` (preservando `NaN` como ausência honesta e respeitando o guarda arquitetural de campos depreciados em `lib/`):
- Não-negativos (`>= 0`): `chuva_mm`, `vento_kmh`, `rajada_kmh`, `radiacao_solar_wm2`, `indice_uv`, `indice_uv_ceu_limpo`.
- Percentuais (`0..100`): `umidade_pct`, `prob_chuva_pct`, `neblina_pct`.
- Direção angular (`0..360`): `vento_dir_graus`.
- Temperaturas (`temp_c`, `ponto_orvalho_c`): qualquer valor finito (negativos permitidos; apenas `isInfinite` rejeitado).
- Varredura genérica de `isInfinite` mantida para quaisquer campos `float` adicionais do Protobuf.

## Risks / Trade-offs

- **Sequência de deploy entre repositórios** → Como `_validarSeriePrevisao` passará a rejeitar `chuva_mm < 0` em `previsao.binarypb`, o PR do `aresta_backend` precisa ser mesclado e implantado primeiro, confirmando que todos os 32 `previsao.yaml` em `dinamico.arestaclimb.com` foram saneados antes do merge deste PR no `aresta_app`.
- **Agrupamento estável no Sentry** → Um teste dedicado com `AppLogger.gerarFingerprintFalhaSync` confirma que `FormatException` com contexto numérico (inclusive `valor=500.0` ou `data=2026-12-25`) mantém o `fingerprint` idêntico com `sem-status`.
