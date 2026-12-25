# Spec Delta

## MODIFIED Requirements

### Requirement: Decodificação Protobuf em Segundo Plano com Validação Fail-Fast
A decodificação de `IndiceDinamico`, `PrevisaoPicoDetalhada` e `ComunidadePico` SHALL executar em `Isolate.run`, validando invariantes físicas, temporais, limites textuais (`<= 280` e `<= 100`), unicidade de chaves, presença explícita em `VotoGrauComunidade` e segurança de caminhos/hashes (`pico_id` em `^[A-Za-z0-9_-]{1,128}$`), preservando `NaN`, ignorando tipos futuros varint e emitindo `FormatException` com contexto diagnóstico.

#### Scenario: Decodificação fiel de `IndiceDinamico` completo com campos `NaN` e `resumos_picos`
- **WHEN** `DecodificadorIndiceDinamico.decodificarEmSegundoPlano` recebe `IndiceDinamico` válido contendo `bolhas_chuva`, `bolhas_incendio`, `chuva_24h_por_pico`, `picos_sob_radar`, `saude_fontes` e `resumos_picos` com artefato `PREVISAO` válido e um artefato com código de enum futuro desconhecido (armazenado exclusivamente em `varints` de `unknownFields` do campo `1`)
- **THEN** executa em `Isolate.run`, converte `NaN` em `null`, valida `atualizado_em`/`alerta_inmet_maximo`/`dias_previsao`, extrai o artefato `PREVISAO` (`caminhoRelativo` e `checksumSha256` hex 64) e ignora silenciosamente o artefato de tipo futuro desconhecido sem lançar exceção.

#### Scenario: Rejeição Fail-Fast de payload corrompido ou com enumeração `INDEFINIDO`
- **WHEN** o payload está vazio, truncado ou viola invariantes (campo `1` com `INDEFINIDO` explícito ou wire type não-varint em `unknownFields`, `pico_id` vazio/duplicado ou fora de `^[A-Za-z0-9_-]{1,128}$`, `caminho_relativo` com esquema/`\`/`..`/`?`/`#`/barra inicial/final ou segmento `.tmp`, `checksum_sha256` fora de `^[0-9a-f]{64}$`, tipo conhecido ou `nomeArquivo` duplicado no mesmo pico, ou invariante climática violada)
- **THEN** o decodificador lança `FormatException` ou `InvalidProtocolBufferException`, o serviço reporta o erro com `StackTrace` completo ao Sentry via `AppLogger` e preserva o cache local anterior intacto.

#### Scenario: Decodificação fiel de `ComunidadePico` em segundo plano distinguindo `delta_grau = 0` de ausente
- **WHEN** `DecodificadorIndiceDinamico.decodificarComunidadeEmSegundoPlano` recebe `ComunidadePico` válido contendo `VotoGrauComunidade` com `delta_grau = 0` explícito, comentários com nome/avatar hidratados e alertas ativos com `confirmadores_uids`
- **THEN** executa em `Isolate.run`, valida `pico_id`, `gerado_em` e todos os UIDs NanoID 14c, preserva `hasDeltaGrau() == true` com `deltaGrau == 0`, e devolve o `ComunidadePico` validado.

#### Scenario: Rejeição Fail-Fast de `ComunidadePico` corrompido ou com invariante violada
- **WHEN** `decodificarComunidadeEmSegundoPlano` recebe payload vazio, `pico_id` inseguro ou maior que 128 caracteres, `gerado_em` inválido, `escalada_uid` duplicado ou inválido, `autor_id_publico` duplicado em `votos_grau`, `uid` duplicado em comentários/alertas, voto sem `delta_grau` nem `grau_sugerido` ou com `delta_grau` fora de `-2..+2`, comentário vazio ou maior que 280 caracteres, ou alerta com `categoria == INDEFINIDO` ou detalhe maior que 100 caracteres
- **THEN** lança `FormatException` imediatamente dentro de `Isolate.run` sem gravar `temp_cache`, expor dados parciais ou corromper o cache anterior.

#### Scenario: Rejeição Fail-Fast com diagnóstico contextual em `ResumoDiaPrevisao` e paridade física em `PrevisaoPicoDetalhada`
- **WHEN** `ResumoDiaPrevisao` contém chuva negativa/infinita ou temperatura infinita, ou `SeriePrevisaoFonte` em `PrevisaoPicoDetalhada` contém valor finito fora da faixa física (`chuva_mm`, `vento_kmh`, `rajada_kmh`, `radiacao_solar_wm2`, `indice_uv` ou `indice_uv_ceu_limpo` `< 0`; `umidade_pct`, `prob_chuva_pct` ou `neblina_pct` fora de `0..100`; `vento_dir_graus` fora de `0..360`)
- **THEN** `DecodificadorIndiceDinamico` lança `FormatException` contendo `pico`, `data` ou `fonte`, `campo` e `valor` violado (sem padrão `(<3 dígitos>` que altere `AppLogger.gerarFingerprintFalhaSync`), preservando `NaN` como ausência válida e mantendo o cache local anterior intacto.
