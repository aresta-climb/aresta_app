# Spec Delta

## ADDED Requirements

### Requirement: Declaração Explícita de Contratos Entre Processos em PEAs Aprovadas
O modelo `PEA-modelo.md`, as skills compartilhadas (`/explorar-pea` e `/propor-pea`) e o validador `validador_pea` DEVEM (MUST) exigir na Seção `5. Impacto em Contratos e Repositórios` de toda PEA com `Status: Aprovada` uma linha explícita `- **Contratos aresta_api**:` listando os schemas `.proto`, `.sql` ou `openapi/*.yaml` impactados (ou declarando explicitamente ausência de comunicação entre processos), além de proibir código de servidor fora de `aresta_backend`.

#### Scenario: Aprovação de PEA com comunicação entre processos declarada na Seção 5
- **WHEN** o validador inspeciona uma PEA com `Status: Aprovada` cuja Seção 5 inclui `- **Contratos aresta_api**:` listando os contratos criados ou alterados (ou `Nenhum`)
- **THEN** a validação estrutural da Camada 2 é aprovada com sucesso.

#### Scenario: Rejeição de PEA aprovada que omite a declaração explícita de contratos
- **WHEN** uma PEA transiciona para `Status: Aprovada` sem incluir o item `- **Contratos aresta_api**:` preenchido na Seção `5. Impacto em Contratos e Repositórios`
- **THEN** o validador automatizado falha indicando a ausência da declaração obrigatória de contratos entre processos.
