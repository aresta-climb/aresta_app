# Contribuindo com o Aresta Climb App

Obrigado pelo interesse em contribuir com o Aresta! Confira também o **portal unificado de contribuição do ecossistema em [https://arestaclimb.com/contribuir](https://arestaclimb.com/contribuir)**.

---

## 1. Governança PEA → OpenSpec → Código (Obrigatório)

Para evitar retrabalho e alinhar produto e arquitetura antes de programar, adotamos um fluxo claro conforme a natureza da contribuição:

- **Funcionalidades novas, novos fluxos de UX ou mudanças em contratos compartilhados**:
  1. Exigem uma **PEA (*Proposta de Evolução do Aresta*)** previamente discutida, aprovada e integrada na branch `main` em [`aresta_api/peas/`](https://github.com/aresta-climb/aresta_api/tree/main/peas) — sem campo `Status` redundante (antes do merge na `main` a proposta é rascunho em revisão; use `/explorar-pea` → `/grill-me` → `/propor-pea`, ou preencha a Camada 1 de `PEA-modelo.md` com `- **Status**: Rascunho`).
  2. Com a PEA aprovada, elabore o planejamento técnico local em `openspec/changes/` referenciando `PEA-NNNN`.
  3. Implemente via TDD e abra o Pull Request informando o código `PEA-NNNN` na descrição.
- **Bugfixes, issues do Sentry / Robô Caótico, otimizações de performance e refatorações internas**:
  - Seguem **via rápida direta** por Pull Request marcando **Dispensa PEA** no template do PR (o uso do OpenSpec para planejamento técnico nesses casos é opcional).

---

## 2. Princípios de Engenharia (`AGENTS.md`)

Antes de propor alterações ou escrever código, leia atentamente nossos [Princípios de Engenharia](AGENTS.md), que incluem regras inegociáveis:
- **Tudo em Português Brasileiro**: Código, documentação, variáveis, nomes de widgets, commits e comentários.
- **TDD (*Red-Green-Refactor*) e 100% de Cobertura 1:1**: Os testes devem ser escritos e vistos falhar antes da implementação, mantendo 100% de cobertura comportamental sem mocks para código interno.
- **Zero Dados Mockados em Produção**: Jamais inclua placeholders inventados ou estimativas fabricadas no código de produção.
- **Simplicidade e Documentação Contínua**: Prefira código claro e declarativo, com docstrings (`///`) explicando a intenção.

---

## 3. Developer Certificate of Origin (DCO) e Sign-off

Adotamos o **Developer Certificate of Origin (DCO v1.1)**. Ao contribuir, assine todos os seus commits com `-s` ou `--signoff` atestando o direito de submeter a contribuição sob a licença **MPL 2.0**:

```bash
git commit -s -m "feat(mapa): adiciona suporte a zoom em carrossel"
```

Isso anexará automaticamente a assinatura ao final da mensagem de commit:
```text
Signed-off-by: Seu Nome <seu.email@exemplo.com>
```

---

## 4. Identificadores SPDX nos Arquivos

Todo arquivo Dart (`.dart`) de autoria do projeto DEVE conter o cabeçalho padronizado SPDX nas duas primeiras linhas:

```dart
// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0
```

Nossa suíte (`frontend/test/legal/conformidade_spdx_test.dart`) valida automaticamente esse cabeçalho em 100% dos arquivos Dart.

---

## 5. Como Submeter um Pull Request (PR)

Não realizamos pushes diretos na branch `main`. Toda alteração entra via Pull Request:

1. Crie uma branch específica a partir da `main` atualizada (`git checkout -b feat/minha-melhoria` ou `fix/minha-correcao`).
2. Implemente seguindo TDD e valide localmente em `frontend/`:
   ```bash
   cd frontend
   flutter analyze --fatal-infos --fatal-warnings
   flutter test --coverage
   ```
3. Envie seus commits assinados com `-s` e abra o Pull Request preenchendo a seção **Governança PEA** (`PEA-NNNN` aprovada ou *Dispensa PEA*).
