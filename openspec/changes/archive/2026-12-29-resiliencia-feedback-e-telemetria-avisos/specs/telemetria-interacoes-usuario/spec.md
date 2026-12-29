# Spec Delta — telemetria-interacoes-usuario

## ADDED Requirements

### Requirement: Telemetria de Avisos Operacionais e Diagnóstico Unificado de Feedback
O serviço de telemetria DEVE (MUST) emitir o evento `aviso_operacional` para avisos operacionais registrados em produção (reaproveitando as dimensões personalizadas `origem`, `acao` e `detalhe` higienizado com no máximo 100 caracteres) e DEVE padronizar os parâmetros de falha e retenção do evento `acao_feedback` usando a chave `motivo_erro` (em substituição à chave `erro`) e o evento `fila_pendente_retida` apenas quando houver feedbacks pendentes.

#### Scenario: Emissão do evento aviso_operacional a partir do gancho do AppLogger
- **WHEN** a telemetria é inicializada em modo de release oficial e um serviço registra um `logAviso` estruturado
- **THEN** o `TelemetryService` DEVE enviar o evento `aviso_operacional` ao Firebase Analytics com `origem`, `acao` e `detalhe` higienizado (≤100 caracteres), sem duplicar `logInfo` nem `GravadorBreadcrumbs`.

#### Scenario: Evento acao_feedback utiliza motivo_erro higienizado e reporta fila retida
- **WHEN** ocorre erro no despacho de feedback ou restam 1 ou mais itens pendentes ao final do processamento da fila
- **THEN** o construtor de parâmetros de `acao_feedback` DEVE preencher `motivo_erro` (higienizado e limitado a 100 caracteres, sem emitir a chave obsoleta `erro`) e, quando houver pendências retidas, emitir `acao: 'fila_pendente_retida'` com `detalhe` e `qtd_pendentes` informando a contagem retida.
