# catalogo-sqlite-sync Specification

## MODIFIED Requirements

### Requirement: Fallback para Download Completo (`full_download`)
Em downloads integrais de `$baseUrl/catalogo.db` (`full_download`, `versao_local` vazia, falha de deltas ou prévia experimental), o sistema MUST baixar para `.tmp` e validar em background o cabeçalho SQLite (`"SQLite format 3\x00"`) e `PRAGMA quick_check == "ok"` antes da substituição atômica.

#### Scenario: Histórico de versão desconhecido no servidor (`full_download`)
- **WHEN** o endpoint `/sync` responde com `acao: "full_download"` e os bytes baixados possuem cabeçalho SQLite válido e `PRAGMA quick_check == "ok"`
- **THEN** o sincronizador valida o `.tmp` fora da thread principal, fecha a conexão ativa, substitui `catalogo.db` atomicamente e reabre a conexão na nova versão

#### Scenario: Payload truncado ou HTML de portal cativo recebido no lugar de `catalogo.db`
- **WHEN** o download de `$baseUrl/catalogo.db` retorna bytes sem o cabeçalho `"SQLite format 3\x00"` ou reprovados no `PRAGMA quick_check`
- **THEN** o sistema MUST remover o arquivo `.tmp`, preservar o `catalogo.db` anterior intacto e registrar a falha de integridade na observabilidade
