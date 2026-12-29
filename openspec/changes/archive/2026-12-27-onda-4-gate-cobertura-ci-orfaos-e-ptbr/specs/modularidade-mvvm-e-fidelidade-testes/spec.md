## MODIFIED Requirements

### Requirement: Teto Modular de Tamanho e Espelhamento Integral 1:1 de Testes
Todo módulo de código-fonte não gerado da aplicação DEVE (MUST) possuir no máximo 650 linhas e DEVE (MUST) possuir um arquivo de teste comportamental correspondente no exato caminho relativo espelhado na árvore de testes (ressalvado exclusivamente o arquivo de opções geradas de inicialização de plataforma externa), sem arquivos de teste duplicados ou órfãos fora dos diretórios transversais canônicos (`architecture`, `fakes`, `caos`, `integration`, `smoke_ci`, `tool`, `legal` e `protobuf`).

#### Scenario: Módulo de produção excede o limite modular de linhas
- **WHEN** qualquer arquivo de produção não gerado ultrapassa 650 linhas
- **THEN** a suíte de arquitetura falha identificando o arquivo e sua contagem de linhas para decomposição em submódulos coesos.

#### Scenario: Novo módulo criado sem teste espelhado correspondente
- **WHEN** um módulo de lógica ou interface é adicionado ou movido na árvore de produção sem o respectivo arquivo de teste no caminho espelhado exato
- **THEN** a suíte de arquitetura falha apontando o caminho esperado do teste espelhado.

#### Scenario: Arquivo de teste órfão adicionado fora dos diretórios transversais canônicos
- **WHEN** qualquer arquivo `*_test.dart` sem módulo correspondente em `lib/` é criado fora dos diretórios transversais canônicos (`architecture`, `fakes`, `caos`, `integration`, `smoke_ci`, `tool`, `legal` e `protobuf`)
- **THEN** a suíte de arquitetura falha apontando o arquivo órfão para consolidação no espelhamento 1:1 ou classificação em `test/integration/`.

### Requirement: Cobertura Comportamental Integral Sem Supressões Artificiais
Todo código de produção não gerado em `lib/` DEVE (MUST) atingir 100% de cobertura de linhas exercitada exclusivamente por testes comportamentais pela interface pública, sem diretivas `coverage:ignore`, sem blocos `catch (...) {}` vazios na suíte de testes e com verificação bloqueante em toda Pull Request.

#### Scenario: Verificação de cobertura da suíte integral após fechamento das lacunas
- **WHEN** a suíte integral de testes é executada com coleta de cobertura sobre `lib/` (excluindo artefatos gerados de `aresta_api/`, `*.g.dart` e `firebase_options.dart`)
- **THEN** 100,00% das linhas executáveis são cobertas por testes comportamentais com zero linhas descobertas, zero diretivas `coverage:ignore` em `lib/` e zero blocos vazios `catch (...) {}` em `test/`.

#### Scenario: Regressão de cobertura abaixo de 100% em Pull Request
- **WHEN** o workflow de validação de Pull Request executa a coleta de cobertura e o verificador de linha de corte mínima (`--minimo=100`) encontra qualquer linha não gerada descoberta
- **THEN** o verificador imprime os arquivos e linhas descobertas e falha o check de CI com código de saída diferente de zero, impedindo o merge até a restauração dos 100%.
