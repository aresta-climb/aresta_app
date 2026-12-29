## ADDED Requirements

### Requirement: Execução Recorrente Condicional do Smoke Test Pós-Build
O repositório SHALL manter `.github/workflows/smoke-pos-build-recorrente.yml` sob cadência diária condicional (executa quando `HEAD` da `main` difere do `head_sha` da última execução concluída — sem re-executar no mesmo SHA mesmo após falha — ou após piso mínimo de 7 dias), reutilizando `build_android.yml` e `build_ios.yml` em `etapa: build_e_smoke` com `salvar_artefatos_staging: false`.

#### Scenario: Smoke recorrente valida builds oficiais Android e iOS sem reter staging de 90 dias
- **WHEN** há novo commit na `main` (ou transcorreram 7 dias desde a última execução real) e `smoke-pos-build-recorrente.yml` dispara
- **THEN** o workflow prepara o pacote candidato e executa `build_e_smoke` em Android KVM e iOS `xcode-27` (incluindo AAB/IPA oficiais, auditoria de pureza e jornada completa) sem efetuar upload de staging de 90 dias nem publicar nas lojas
