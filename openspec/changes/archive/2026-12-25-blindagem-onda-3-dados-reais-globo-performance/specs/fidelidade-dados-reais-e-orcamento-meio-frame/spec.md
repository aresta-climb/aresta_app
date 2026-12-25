# fidelidade-dados-reais-e-orcamento-meio-frame Specification

## Purpose

Garante que o aplicativo móvel Aresta Climb jamais exiba dados sintéticos, cotas inventadas, siglas estaduais aproximadas por coordenadas ou URLs provisórias de loja em produção (Princípio XI), e que toda operação de I/O de arquivos, cálculo de hash SHA-256, desserialização Protobuf/JSON e classificação espacial terra/oceano opere sem exceder o orçamento de meio frame (`< 4 ms` a 120 fps / `< 8 ms` a 60 fps) no UI Isolate (Princípio IX).

## ADDED Requirements

### Requirement: Omissão Honesta de Altitude Não Medida nos Marcadores do Globo
O modelo `MarcadorPicoGlobo` DEVE (MUST) representar `altitudePicoMetros` e `altitudeBaseMetros` como inteiros anuláveis (`int?`), preservando `null` quando `CotaAltimetricaPico` ainda não estiver disponível no snapshot SRTM, sem fabricar valores padrão como `920` ou `640`, e o componente `PilulaExpandidaPicoGlobo` DEVE (MUST) omitir o selo de altitude acima do mar quando `altitudePicoMetros` for `null` ou `<= 0`.

#### Scenario: Pico sem cota altimétrica medida pelo SRTM
- **WHEN** `construirMarcadorGloboPico` constrói um `MarcadorPicoGlobo` com `cota == null` e a pílula expandida é renderizada em zoom próximo (`LOD >= 1.75`)
- **THEN** `altitudePicoMetros` e `altitudeBaseMetros` permanecem `null` e nenhum rótulo `"920 m"` ou ícone de altitude acima do mar é exibido ao escalador.

#### Scenario: Pico com cota altimétrica SRTM válida
- **WHEN** `construirMarcadorGloboPico` recebe `CotaAltimetricaPico` com `altitudePicoMetros > 0`
- **THEN** `MarcadorPicoGlobo` propaga os metros reais medidos e `PilulaExpandidaPicoGlobo` exibe o selo de altitude acima do mar correspondente.

### Requirement: Sigla `UF` Oficial Sem Retângulos Geográficos Aproximados
A função `extrairSiglaUfPico` DEVE (MUST) resolver a sigla da unidade federativa prioritariamente a partir do campo oficial `estado` do índice/catálogo (`ResumoCroqui.estado`), recorrendo apenas ao prefixo determinístico de slug `br_<uf>_` em `id` ou `caminhoRelativo` quando `estado` estiver vazio, e retornando string vazia (`""`) nos demais casos sem utilizar caixas aproximadas de latitude e longitude.

#### Scenario: Croqui com estado oficial cadastrado no índice
- **WHEN** um croqui possui `estado: "SC"` ou `estado: "PA"` no índice/catálogo, independentemente de suas coordenadas geográficas
- **THEN** `extrairSiglaUfPico` retorna exatamente `"SC"` ou `"PA"`, sem classificá-lo erroneamente como `"RS"` ou `"BA"` por latitude.

#### Scenario: Croqui sem campo estado e sem prefixo `br_<uf>_`
- **WHEN** um croqui internacional ou experimental não possui `estado` preenchido nem prefixo `br_<uf>_` no `id`/`caminhoRelativo`
- **THEN** `extrairSiglaUfPico` retorna `""` sem inventar uma unidade federativa brasileira a partir de coordenadas.

### Requirement: Ocultação de Ação de Loja no iOS Sem URL Oficial Configurada
O verificador de versão (`AppVersionChecker` e `AppVersionHardBlockScreen`) DEVE (MUST) retornar string vazia em `AppVersionChecker.getStoreUrl` quando `isIOS == true` e `remoteConfig.storeUrlIos.trim().isEmpty`, ocultando o botão de redirecionamento para a App Store tanto no banner de atualização recomendada quanto na tela de bloqueio obrigatório em vez de apontar para placeholders como `'https://apps.apple.com/app/idXXXXXXXXX'`.

#### Scenario: Versão obsoleta ou bloqueada no iOS antes da publicação da URL na App Store
- **WHEN** o aplicativo roda no iOS com `storeUrlIos` vazio no `RemoteConfigService` e uma atualização recomendada ou obrigatória é detectada
- **THEN** o aviso informativo de atualização é exibido, porém nenhum botão apontando para `idXXXXXXXXX` é renderizado ou acionado.

#### Scenario: Versão obsoleta no iOS com `storeUrlIos` oficial configurado
- **WHEN** `remoteConfig.storeUrlIos` contém a URL oficial da App Store no iOS
- **THEN** `getStoreUrl` retorna essa URL oficial e o botão de atualização permanece visível e funcional.

### Requirement: I/O Assíncrono, Hashing SHA-256 e Desserialização Fora do UI Isolate
Os fluxos de carregamento de imagens locais/cache (`ImagemArquivoAresta`, `ProvedorImagemAresta`), snapshots climáticos locais (`ArmazenamentoClimaLocal`) e pacotes de croquis locais (`GerenciadorArquivosLocais`) DEVEM (MUST) executar leitura/listagem/remoção de arquivos de forma assíncrona não bloqueante e delegar cálculos `sha256.convert`, decodificações JSON volumosas e `NormalizadorCroqui.deBuffer` para `Isolate.run`.

#### Scenario: Decodificação de croqui `.binarypb` e verificação SHA-256 de imagem sem bloquear o UI Isolate
- **WHEN** `GerenciadorArquivosLocais` lê um arquivo `compilado.binarypb` do disco ou `ProvedorImagemAresta` valida o checksum SHA-256 de uma mídia baixada e limpa versões antigas
- **THEN** o I/O de sistema de arquivos ocorre assincronamente e a desserialização/normalização Protobuf (`NormalizadorCroqui.deBuffer`, preservando a marcação `estaNormalizado`) e o cálculo SHA-256 executam fora do UI Isolate.

### Requirement: Bitmask Pré-Computado `O(1)` de Classificação Terra/Oceano na Malha do Globo
A estrutura `MalhaGeograficaGlobo` DEVE (MUST) pré-computar uma grade matricial compacta de classificação espacial (terra interior, oceano aberto e célula costeira de fronteira) uma única vez por instância de malha, respondendo `contemPontoTerrestre` em tempo `O(1)` para células interiores e executando raycasting poligonal exato apenas nas células costeiras de fronteira.

#### Scenario: Consulta repetida de vértices terrestres e oceânicos durante pintura contínua do terreno
- **WHEN** `PintorTerrenoVetoresGlobo` consulta `contemPontoTerrestre` para os milhares de vértices da malha visível ao longo de múltiplos quadros
- **THEN** pontos em terra interior e oceano aberto são resolvidos em `O(1)` pelo bitmask pré-computado com paridade exata de resultado em relação aos polígonos continentais e costeiros.
