# modularidade-mvvm-e-fidelidade-testes Specification

## Purpose

Estabelece as garantias arquiteturais permanentes e auditáveis automaticamente em integração contínua para manter separação estrita entre interface declarativa e modelos de apresentação, modularidade coesa sem monólitos, espelhamento integral entre código de produção e testes comportamentais e fidelidade de produção sem bibliotecas de simulação artificial.

## Requirements

### Requirement: Desacoplamento Integral entre Interface Declarativa e Serviços
O verificador arquitetural DEVE (MUST) auditar 100% das páginas, componentes visuais e bibliotecas auxiliares de visualização sem listas parciais nem cláusulas de isenção, proibindo importações diretas da camada de serviços, estado estático mutável em componentes/pintores e dependências visuais ou de serviços dentro de modelos de domínio puros.

#### Scenario: Tentativa de acoplamento direto entre interface visual e serviço
- **WHEN** qualquer página, componente visual ou biblioteca auxiliar de visualização adiciona uma importação direta da camada de serviços ou declara estado estático mutável
- **THEN** a verificação arquitetural falha imediatamente apontando o módulo infrator e a violação encontrada.

### Requirement: Pureza Integral dos Modelos de Apresentação Sem Contexto Visual
O verificador arquitetural DEVE (MUST) auditar 100% dos modelos de apresentação sem isenções, assegurando que nenhum modelo de apresentação importe pacotes de componentes visuais ou receba contexto da árvore de elementos visuais como parâmetro.

#### Scenario: Tentativa de uso de contexto visual dentro de modelo de apresentação
- **WHEN** qualquer modelo de apresentação importa pacotes de componentes visuais ou declara parâmetros de contexto da árvore visual
- **THEN** a verificação arquitetural falha imediatamente exigindo retorno de estado ou resultado de domínio puro para a camada visual.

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

### Requirement: Proibição de Frameworks de Mock e Exigência de Fakes Determinísticos Testados
O manifesto de dependências e toda a suíte de testes DEVEM (MUST) operar sem bibliotecas de geração ou interceptação dinâmica de mocks, sem `MockClient` (`package:http/testing.dart`) e sem declarações explícitas de `noSuchMethod`, utilizando instâncias reais para componentes e serviços internos do projeto (montadas sobre fábricas determinísticas de teste quando necessário) e bibliotecas determinísticas de Fakes centralizadas exclusivamente em `test/fakes/*_fake.dart` (ou servidores locais) para fronteiras externas, onde cada biblioteca de Fake DEVE (MUST) possuir seu próprio arquivo de teste comportamental espelhado (`*_fake_test.dart`). O uso de `extends Fake` ou `MockPlatformInterfaceMixin` É PERMITIDO exclusivamente dentro de bibliotecas `test/fakes/*_fake.dart` que implementam SDKs externos volumosos ou interfaces de plataforma, sendo estritamente proibido declarar `extends Fake`, stubs ad-hoc de fronteiras externas ou subclasses/fakes de serviços internos (`lib/services/` e `lib/application_managers/`) em arquivos `*_test.dart`.

#### Scenario: Auditoria de dependências e código da suíte de testes
- **WHEN** a verificação arquitetural inspeciona o manifesto de pacotes e os arquivos da árvore de testes
- **THEN** nenhuma referência a pacotes de mocking, `package:http/testing.dart` (`MockClient`), herança de classes de mock ou `noSuchMethod` explícito é permitida, todas as bibliotecas `*_fake.dart` residem em `test/fakes/` e cada uma possui seu respectivo teste de contrato espelhado.

#### Scenario: Tentativa de declarar stub ad-hoc de fronteira externa dentro de arquivo de teste
- **WHEN** qualquer arquivo `*_test.dart` declara uma classe inline que estende ou implementa fronteiras externas (`PathProviderPlatform`, `UrlLauncherPlatform`, `AssetBundle`, `http.BaseClient`, SDKs Firebase, `Workmanager`, `AppLinks`, `FlutterSecureStoragePlatform`, `AutenticadorNativo` ou `Canvas`) ou aplica `MockPlatformInterfaceMixin` ou `extends Fake` fora de `test/fakes/*_fake.dart`
- **THEN** a verificação arquitetural falha imediatamente indicando o arquivo infrator e exigindo o uso da biblioteca determinística centralizada em `test/fakes/`.

#### Scenario: Tentativa de falsificar ou subclassear serviço interno do projeto em arquivo de teste
- **WHEN** qualquer arquivo `*_test.dart` declara uma classe inline que estende ou implementa um serviço interno (`SyncService`, `DatasetRepository`, `RemoteConfigService`, `ServicoAutenticacao`, `RepositorioInteracoesVia`, `LocalizadorGpsUsuario`, `ServicoClimaAltimetria`, `GerenciadorNotificacaoDownload`, `RepositorioCatalogo`, `EditorDeCroqui`, `SyncStorage`, `ServicoMalhaViariaOffline`, `ServicoCroquiOnline` ou `SubmitFeedbackUseCase`)
- **THEN** a verificação arquitetural falha imediatamente exigindo o uso da instância real acoplada apenas a Fakes de fronteira externa.

### Requirement: Sincronização Determinística Sem Temporizadores Arbitrários em Testes Reativos
A suíte de testes DEVE (MUST) isolar e restaurar centralmente singletons e plataformas compartilhadas entre casos de teste, eliminar blocos `catch (_) {}` e testes sem asserções observáveis, e sincronizar testes reativos aguardando conclusões determinísticas de tarefas assíncronas e relógios injetáveis sem pausas arbitrárias baseadas em tempo real de parede.

#### Scenario: Execução repetida sob carga concorrente em integração contínua
- **WHEN** a suíte de testes reativos (incluindo modelos de apresentação de exploração, busca global e orquestração em segundo plano) é executada repetidamente sob alta carga de CPU
- **THEN** todos os casos concluem de forma determinística sem falhas intermitentes por corrida de relógio, sem vazamento de estado entre testes e sem engolimento silencioso de exceções.

#### Scenario: Restauração automática de estado compartilhado entre casos de teste
- **WHEN** um caso de teste modifica plataformas ou instâncias globais compartilhadas durante sua execução
- **THEN** a configuração global da suíte restaura automaticamente as referências padrão ao término do caso, impedindo contaminação dos testes subsequentes.

### Requirement: Cobertura Comportamental Integral Sem Supressões Artificiais
Todo código de produção não gerado em `lib/` DEVE (MUST) atingir 100% de cobertura de linhas exercitada exclusivamente por testes comportamentais pela interface pública, sem diretivas `coverage:ignore`, sem blocos `catch (...) {}` vazios na suíte de testes e com verificação bloqueante em toda Pull Request.

#### Scenario: Verificação de cobertura da suíte integral após fechamento das lacunas
- **WHEN** a suíte integral de testes é executada com coleta de cobertura sobre `lib/` (excluindo artefatos gerados de `aresta_api/`, `*.g.dart` e `firebase_options.dart`)
- **THEN** 100,00% das linhas executáveis são cobertas por testes comportamentais com zero linhas descobertas, zero diretivas `coverage:ignore` em `lib/` e zero blocos vazios `catch (...) {}` em `test/`.

#### Scenario: Regressão de cobertura abaixo de 100% em Pull Request
- **WHEN** o workflow de validação de Pull Request executa a coleta de cobertura e o verificador de linha de corte mínima (`--minimo=100`) encontra qualquer linha não gerada descoberta
- **THEN** o verificador imprime os arquivos e linhas descobertas e falha o check de CI com código de saída diferente de zero, impedindo o merge até a restauração dos 100%.
