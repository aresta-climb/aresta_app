## MODIFIED Requirements

### Requirement: Sincronização Determinística Sem Temporizadores Arbitrários em Testes Reativos
A suíte de testes DEVE (MUST) isolar e restaurar centralmente singletons e plataformas compartilhadas entre casos de teste, eliminar blocos `catch (_) {}` e testes sem asserções observáveis, e sincronizar testes reativos aguardando conclusões determinísticas de tarefas assíncronas e relógios injetáveis sem pausas arbitrárias baseadas em tempo real de parede.

#### Scenario: Execução repetida sob carga concorrente em integração contínua
- **WHEN** a suíte de testes reativos (incluindo modelos de apresentação de exploração, busca global e orquestração em segundo plano) é executada repetidamente sob alta carga de CPU
- **THEN** todos os casos concluem de forma determinística sem falhas intermitentes por corrida de relógio, sem vazamento de estado entre testes e sem engolimento silencioso de exceções.

#### Scenario: Restauração automática de estado compartilhado entre casos de teste
- **WHEN** um caso de teste modifica plataformas ou instâncias globais compartilhadas durante sua execução
- **THEN** a configuração global da suíte restaura automaticamente as referências padrão ao término do caso, impedindo contaminação dos testes subsequentes.

## ADDED Requirements

### Requirement: Cobertura Comportamental Integral Sem Supressões Artificiais
Todo código de produção não gerado em `lib/` DEVE (MUST) atingir 100% de cobertura de linhas exercitada exclusivamente por testes comportamentais pela interface pública, sem diretivas `coverage:ignore` e sem código morto ou ramos defensivos inalcançáveis.

#### Scenario: Verificação de cobertura da suíte integral após fechamento das lacunas
- **WHEN** a suíte integral de testes é executada com coleta de cobertura sobre `lib/` (excluindo artefatos gerados de `aresta_api/`, `*.g.dart` e `firebase_options.dart`)
- **THEN** 100,00% das linhas executáveis são cobertas por testes comportamentais com zero linhas descobertas e zero diretivas `coverage:ignore` em `lib/`.
