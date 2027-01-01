# Spec Delta — padronizacao-logging-applogger

## ADDED Requirements

### Requirement: Detecção de Ambientes Automatizados de Loja no Android para Classificação no Sentry
O aplicativo Android SHALL identificar execuções automatizadas de loja tanto pela propriedade de sistema `firebase.test.lab == "true"` quanto pela assinatura da sandbox virtualizada de análise dinâmica da Google Play (kernel interno Google `android-build@*.mtv.corp.google.com` combinado com ABI `x86_64`), classificando eventos do Sentry em `environment: pre_launch_report` com tag `robo_loja: "true"` sem gerar falsos positivos em dispositivos físicos reais.

#### Scenario: Execução em Firebase Test Lab ou Smoke CI marca ambiente como pre_launch_report
- **WHEN** o sistema Android reporta `Settings.System("firebase.test.lab")` igual a `"true"`
- **THEN** a detecção nativa retorna `true` (`emRoboLoja == true`) e o Sentry configura `environment: 'pre_launch_report'` com tag `robo_loja: 'true'`.

#### Scenario: Execução na sandbox virtualizada de revisão da Google Play marca ambiente como pre_launch_report
- **WHEN** `Settings.System("firebase.test.lab")` não é `"true"`, mas o ambiente Android apresenta kernel compilado na infraestrutura interna do Google (`android-build@` e `.mtv.corp.google.com`) aliado a ABI `x86_64`
- **THEN** a detecção nativa retorna `true` (`emRoboLoja == true`), classificando o Sentry como `pre_launch_report` com tag `robo_loja: 'true'` e impedindo que falhas exclusivas dessa VM disparem alertas de produção.

#### Scenario: Dispositivo físico real ou Chromebook comercial não é classificado como robô de loja
- **WHEN** o aplicativo executa em um aparelho Android físico (ARM64 com kernel de fabricante) ou ambiente x86_64 comercial sem assinatura de kernel interno do Google (`android-build@*.mtv.corp.google.com`) e sem `firebase.test.lab == "true"`
- **THEN** a detecção nativa retorna `false` (`emRoboLoja == false`), mantendo `environment: 'production'` em compilações de release oficial.
