# Tasks

## 1. Extração da Data de Vigência e Normalização EOL (TDD)

- [x] 1.1 Escrever testes comportamentais em `frontend/tool/legal_updater/test/update_legal_version_test.dart` cobrindo extração da data ISO dos documentos canônicos `pt-BR`, erro *Fail-Fast* para data ausente/inválida (`FormatException`), erro *Fail-Fast* para datas divergentes (`StateError`), equivalência de hashes CRLF vs LF e atualização exclusiva de data sem incrementar `kLegalVersion`; confirmar falha inicial (*Red*) com `dart test` em `frontend/tool/legal_updater`.
- [x] 1.2 Implementar extração/validação da data de vigência em português e normalização `\r\n` → `\n` no cálculo SHA-256 em `frontend/tool/legal_updater/bin/update_legal_version.dart` (com docstrings em português e 100% de cobertura comportamental), verificando aprovação de `dart test` e `dart analyze --fatal-infos --fatal-warnings` em `frontend/tool/legal_updater`.

## 2. Validação do Repositório

- [x] 2.1 Executar `flutter analyze --fatal-infos --fatal-warnings` e `flutter test` em `frontend/`, confirmando zero avisos, zero regressões e conformidade SPDX.

## Workflow follow-up

- Arquivar a mudança OpenSpec (`openspec-archive-change`), sincronizando a spec `atualizador-versao-legal`.
- Abrir Pull Request com DCO (`-s`) e seção `## Governança PEA` (`Dispensa PEA`), aguardar CI verde e mesclar na `main` antes do PR de `arestaclimb.com`.
