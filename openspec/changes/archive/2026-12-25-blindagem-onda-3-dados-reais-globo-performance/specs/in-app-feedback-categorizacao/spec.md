## ADDED Requirements

### Requirement: Coleta de Hashes e Auditoria de Artefatos do Feedback Fora do UI Isolate
O `FeedbackMetadataCollector.collect` DEVE (MUST) executar a leitura de bytes, o cálculo de hashes SHA-256 e a desserialização `Indice.fromBuffer` dos arquivos locais (`indice.binarypb`, `compilado.binarypb` e miniaturas) fora do UI Isolate por meio de `Isolate.run`, evitando bloqueios síncronos na thread principal durante o envio de feedback.

#### Scenario: Envio de feedback com croqui grande e índice local presentes em disco
- **WHEN** o usuário confirma o envio de um feedback e `FeedbackMetadataCollector.collect` audita a integridade dos artefatos locais do pico ativo e do `indice.binarypb`
- **THEN** a leitura dos arquivos, os hashes SHA-256 e a inspeção do `Indice` Protobuf são processados em `Isolate.run` sem executar `readAsBytesSync` no UI Isolate, retornando o mesmo diagnóstico completo de integridade.
