# Design

## Context

Veja `proposal.md` para a motivação. O utilitário `frontend/tool/legal_updater/bin/update_legal_version.dart` é executado pelo workflow `.github/workflows/update_legal_terms.yml` sempre que `arestaclimb.com` dispara `repository_dispatch`. Hoje ele calcula SHA-256 de `readAsBytes()` (sensível a CRLF/LF) e grava `DateTime.now().toIso8601String().split('T')[0]`.

## Goals / Non-Goals

**Goals:**
- Garantir que `kLegalLastUpdatedDate` reflita sempre a data de vigência declarada nos documentos canônicos `pt-BR`.
- Falhar de forma explícita (*Fail-Fast*) diante de datas ausentes, inválidas ou divergentes entre Termos e Política.
- Garantir que os hashes SHA-256 sejam idênticos entre Windows (CRLF) e Linux (LF), preservando compatibilidade exata com os hashes LF já registrados em produção.

**Non-Goals:**
- Alterar a interface de exibição de `TermsOfUsePage` ou o conteúdo dos arquivos no submódulo `frontend/legal/repo` (gerenciados por `arestaclimb.com`).
- Reexigir aceite de usuários sem alteração nos documentos canônicos.

## Decisions

1. **Extração determinística da data em português (`extrairDataVigenciaIso`)**:
   - Decisão: Interpretar a cláusula de vigência em `pt-BR` (`entra(m) em vigor a partir de <dia> de <mês> de <ano>` ou `entra(m) em vigor em ...`) via expressão regular com validação real de calendário via `DateTime.utc(ano, mes, dia)`.
   - Alternativa descartada: Ler a data de `git log` do submódulo. Descartada porque `git checkout` em CI frequentemente usa clones rasos (*shallow*) e commits de formatação ou tradução não representam a data jurídica de vigência.
   - Alternativa descartada: Manter fallback para `DateTime.now()`. Descartada pelo Princípio VIII (*Fail-Fast*): mascararia regressão nos documentos canônicos.

2. **Normalização `\r\n` → `\n` antes do SHA-256**:
   - Decisão: Ler o texto UTF-8, aplicar `.replaceAll('\r\n', '\n')` e calcular `sha256.convert(utf8.encode(...))`.
   - Motivo: Os hashes já gravados pelo bot no Linux correspondem exatamente ao texto LF, portanto a normalização não gera hash novo nem bump falso em `legal_version.g.dart`.

3. **Detecção de divergência exclusiva de data (`oldDate != dataVigencia`)**:
   - Decisão: Quando os hashes canônicos não mudaram mas `kLegalLastUpdatedDate` diverge da data canônica, regenerar o arquivo mantendo `kLegalVersion` intacto.

## Risks / Trade-offs

- **[Risco] Alteração futura no fraseado da cláusula de vigência em `pt-BR`** → Mitigação: falha imediata (*Fail-Fast*) com `FormatException` no CI em vez de gravar data silenciosamente incorreta, alinhado aos testes de `arestaclimb.com`.
- **[Risco] Ordem de merge entre `aresta_app` e `arestaclimb.com`** → Mitigação: mesclar este PR em `aresta_app` (e o equivalente em `fixalog`) **antes** do PR de `arestaclimb.com`, para que o disparo automático já execute a nova versão do script.
