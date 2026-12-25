# Proposal

## Why

O utilitário `frontend/tool/legal_updater/bin/update_legal_version.dart` grava `kLegalLastUpdatedDate` usando `DateTime.now()` em UTC no momento da execução do CI, em vez de ler a data real de vigência registrada nos documentos canônicos em `pt-BR`. Isso causa divergência entre o banner de atualização exibido no aplicativo e o texto dos documentos legais sempre que o merge ocorre em dia distinto ou após virada de fuso UTC, além de o cálculo de SHA-256 sobre bytes brutos sem normalização de fim de linha (`\r\n` vs `\n`) já ter produzido incrementos falsos de `kLegalVersion` entre Windows e Linux.

**Governança PEA (Dispensa PEA):** Correção técnica interna no utilitário CLI de sincronização de documentos legais, sem criação de funcionalidade nova nem alteração de contrato em `aresta_api`.

## What Changes

- Extrair a data de vigência em formato ISO (`YYYY-MM-DD`) diretamente dos documentos canônicos `public/docs/termos-de-uso.md` e `public/docs/politica-de-privacidade.md` em `pt-BR`.
- Aplicar comportamento *Fail-Fast*: lançar exceção explícita se a data de vigência estiver ausente/inválida em qualquer um dos dois documentos canônicos ou se as datas de Termos de Uso e Política de Privacidade divergirem entre si.
- Normalizar quebras de linha (`\r\n` → `\n`) antes do cálculo SHA-256 em todos os arquivos monitorados, garantindo hashes idênticos entre Windows e Linux.
- Atualizar `kLegalLastUpdatedDate` sempre que divergir da data de vigência canônica (sem incrementar `kLegalVersion` quando os hashes canônicos não mudaram).

## Capabilities

### New Capabilities
- `atualizador-versao-legal`: Versionamento criptográfico determinístico (com normalização EOL) e extração validada da data de vigência dos documentos legais canônicos em `pt-BR` para geração de `legal_version.g.dart`.

### Modified Capabilities

## Impact

- `frontend/tool/legal_updater/bin/update_legal_version.dart`
- `frontend/tool/legal_updater/test/update_legal_version_test.dart`
- Workflow `.github/workflows/update_legal_terms.yml` (executa o utilitário automaticamente após merges em `arestaclimb.com`)
