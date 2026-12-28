## ADDED Requirements

### Requirement: Flush Determinístico do Sentry e Modo de Campanha Contínua Diária
O motor do Robô Caótico SHALL aguardar a conclusão real dos envios pendentes ao Sentry (`aguardarEnviosSentryPendentes`) em modo Fail-Fast durante campanhas com report habilitado, e o workflow `.github/workflows/robo-caotico-diario.yml` SHALL executar diariamente por 15 minutos (`900s`) em modo contínuo, falhando o job de CI somente em erro de infraestrutura, falha no envio ao Sentry ou descumprimento das metas mínimas de cobertura funcional.

#### Scenario: Crash encontrado no modo contínuo diário é enviado ao Sentry com flush sem falhar o CI
- **WHEN** a campanha diária de 15 minutos executa com `MODO_CAMPANHA_CONTINUA_CAOS=true` e `REPORTAR_SENTRY_CAOS=true`, encontra um crash inédito e conclui o envio ao Sentry com todas as metas de cobertura atingidas
- **THEN** o motor aguarda o flush determinístico do envio ao Sentry, persiste a receita `.json` e encerra o teste sem falhar o job de CI (enquanto o modo de release de 5 minutos continua falhando e bloqueando o corte)

#### Scenario: Meta de cobertura não atingida ou modo contínuo sem Sentry falha o CI imediatamente
- **WHEN** a campanha contínua não atinge as metas mínimas de cobertura funcional ou é acionada com `REPORTAR_SENTRY_CAOS=false`
- **THEN** o teste falha explicitamente (`exit != 0`) para disparar alerta de CI pré-produção
