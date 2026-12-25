# atualizador-versao-legal Specification

## Purpose

Define o versionamento criptográfico determinístico e a extração validada da data de vigência dos documentos legais canônicos em `pt-BR` para geração automática de `frontend/lib/constants/legal_version.g.dart`.

## Requirements

### Requirement: Extração Validada da Data de Vigência Canônica
O utilitário de atualização legal MUST extrair a data de vigência em formato ISO (`YYYY-MM-DD`) diretamente dos documentos canônicos `termos-de-uso.md` e `politica-de-privacidade.md` em `pt-BR`, rejeitando datas ausentes, inválidas ou divergentes entre si, em vez de usar a data do relógio do sistema.

#### Scenario: Datas idênticas nos documentos canônicos geram `kLegalLastUpdatedDate`
- **WHEN** `termos-de-uso.md` e `politica-de-privacidade.md` declaram a mesma data de vigência válida em português (por exemplo, `24 de Dezembro de 2026`) e há alteração a gravar
- **THEN** o utilitário grava `kLegalLastUpdatedDate = '2026-12-24'` no arquivo gerado, independentemente da data ou fuso horário da máquina em execução

#### Scenario: Falha rápida quando a data está ausente ou inválida
- **WHEN** `termos-de-uso.md` ou `politica-de-privacidade.md` não contém data de vigência reconhecível ou declara uma data inexistente no calendário (como `31 de Fevereiro de 2026`)
- **THEN** o utilitário lança uma exceção clara (`FormatException`) e não sobrescreve `legal_version.g.dart`

#### Scenario: Falha rápida quando Termos e Política têm datas divergentes
- **WHEN** `termos-de-uso.md` e `politica-de-privacidade.md` declaram datas de vigência válidas, porém distintas entre si
- **THEN** o utilitário lança uma exceção clara (`StateError`) indicando ambas as datas e não sobrescreve `legal_version.g.dart`

### Requirement: Hashing Determinístico Independente de Quebra de Linha e Controle de Versão
O utilitário MUST normalizar quebras de linha (`\r\n` para `\n`) antes de calcular o SHA-256 de todos os documentos legais monitorados e MUST incrementar `kLegalVersion` apenas quando algum documento canônico `pt-BR` mudar.

#### Scenario: Quebras de linha CRLF e LF produzem o mesmo hash sem incrementar versão
- **WHEN** os arquivos legais possuem o mesmo conteúdo textual com quebras de linha `\r\n` no Windows e `\n` no Linux
- **THEN** o utilitário calcula o mesmo SHA-256 para ambos e retorna `false` sem alterar `kLegalVersion`

#### Scenario: Mudança exclusiva em traduções ou correção de data preserva `kLegalVersion`
- **WHEN** os documentos canônicos `pt-BR` mantêm o mesmo hash normalizado, mas uma tradução muda ou `kLegalLastUpdatedDate` registrada diverge da data de vigência canônica
- **THEN** o utilitário atualiza `kLegalHashes` e `kLegalLastUpdatedDate` para a data canônica mantendo `kLegalVersion` inalterado
