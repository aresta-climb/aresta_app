# Design

## Context

Veja [proposal.md](proposal.md) para motivação e escopo. Hoje `HubPerfilCadernetaPage` expõe `item_menu_excluir_conta` diretamente no menu principal ao lado de `item_menu_sair` e dispara `exibirDialogoConfirmarExclusaoConta` (um `AlertDialog` simples que fecha antes da chamada remota `excluirConta()`). O aplicativo segue arquitetura MVVM declarativa (Dumb UI), internacionalização em 5 idiomas (`pt`, `en`, `es`, `de`, `nl`), TDD com espelhamento 1:1 e validação pós-build em binários ofuscados via `ExecutorJornadaSmoke`.

## Goals / Non-Goals

**Goals:**
- Retirar o ponto de entrada de exclusão de conta do menu principal do Hub e concentrá-lo de forma discreta dentro de **Dados e Privacidade** (`ModalDadosPrivacidade`), exibido apenas quando o escalador estiver autenticado.
- Oferecer uma tela cheia dedicada (`PaginaExcluirConta`) com peso visual de *Zona de Perigo*, listando explicitamente os dados perdidos (com contagens reais da caderneta quando disponíveis) e os dados que permanecem (contribuições ODbL desidentificadas e croquis offline).
- Implementar um validador puro (`validador_confirmacao_exclusao_conta.dart`) que aceite correspondência tolerante a caixa, espaços extras, acentos/diacríticos e emojis opcionais (somente emojis do nome original, proibindo emojis novos ou excedentes), com fallback seguro para palavra-chave localizada quando o nome público não tiver texto digitável (apenas emojis ou vazio).
- Manter a tela bloqueada em carregamento (`PopScope(canPop: false)`) durante a exclusão remota (Cloudflare R2 + RPC `excluir_minha_conta`), reportando falhas inline sem perder o contexto nem fechar prematuramente.
- Garantir cobertura ponta a ponta no Smoke CI pós-build (tanto logout quanto o novo fluxo completo de exclusão).

**Non-Goals:**
- Alterar contratos OpenAPI em `aresta_api` ou a RPC `public.excluir_minha_conta` em `aresta_backend`.
- Introduzir dependências externas no `pubspec.yaml` apenas para remoção de diacríticos ou detecção de emojis.
- Alterar o comportamento de **Sair** (logout preserva a caderneta local e mantém seu diálogo simples atual).
- Registrar nó de deep link na árvore `AppNav` para a tela de exclusão (a tela depende de sessão ativa e só é aberta a partir do Hub).

## Decisions

### 1. Ponto de entrada no rodapé de `ModalDadosPrivacidade`
- **Decisão:** Remover `onConfirmarExclusaoConta` / `item_menu_excluir_conta` de `buildMenuOpcoesHub` e adicionar um parâmetro opcional `VoidCallback? aoSolicitarExclusaoConta` em `exibirModalDadosPrivacidade` / `ModalDadosPrivacidade`. Quando presente (usuário autenticado), renderizar no rodapé um divisor sutil e o botão discreto `btn_abrir_exclusao_conta` que fecha o bottom sheet retornando um resultado tipado (ou aciona callback após `Navigator.pop`), abrindo em seguida a `PaginaExcluirConta`.
- **Alternativa considerada:** Transformar *Dados e Privacidade* em uma página inteira nova na árvore `AppNav`. Rejeitada por complexidade desnecessária neste corte: o modal atual é enxuto, rápido e já concentra a identidade pública (NanoID) e privacidade.

### 2. Rota modal em tela cheia (`MaterialPageRoute<bool>(fullscreenDialog: true)`) com execução bloqueante
- **Decisão:** Abrir `PaginaExcluirConta` via `Navigator.of(context).push<bool>(MaterialPageRoute(fullscreenDialog: true, ...))` a partir de `HubPerfilCadernetaPage`. A função assíncrona de exclusão (`Future<bool> Function() aoConfirmarExclusao` + leitura da mensagem de erro em caso de falha) é executada **dentro** do `ExcluirContaViewModel`:
  - Enquanto `excluindo == true`, `PopScope(canPop: false)` bloqueia o gesto/botão Voltar, o botão fechar da AppBar fica desabilitado, o checkbox e o campo de texto ficam desabilitados e o botão destrutivo exibe indicador de progresso.
  - Em caso de sucesso, a tela faz `Navigator.of(context).pop(true)` e `HubPerfilCadernetaPage` executa `AppNav.back(context)` (mantendo o comportamento exato de retorno pós-exclusão).
  - Em caso de falha (sem internet ou erro do servidor), `excluindo` volta a `false` e um banner de erro inline exibe a mensagem descritiva retornada pelo `HubPerfilCadernetaViewModel`, permitindo nova tentativa ou cancelamento.
- **Alternativa considerada:** Criar um `ExcluirContaNode` em `AppNav`. Rejeitada porque a tela nunca deve ser destino de deep link nem persistir como nó da árvore após encerramento de sessão; o retorno booleano de `Navigator.push` mantém o ciclo de vida autossuficiente e trivialmente testável.

### 3. Algoritmo puro de validação do texto de confirmação (`validador_confirmacao_exclusao_conta.dart`)
- **Decisão:** Criar funções puras em `frontend/lib/utils/validador_confirmacao_exclusao_conta.dart` usando `package:flutter/widgets.dart` (`Characters` já exportado por Flutter via `characters` ou agrupamento explícito de clusters Unicode sem nova dependência direta em `pubspec.yaml`; para respeitar `depend_on_referenced_packages` sem mexer em `pubspec.yaml`, agrupamos clusters de emojis/ZWJ/VS16/bandeiras/keycaps/modificadores de pele diretamente sobre `String.runes`, mantendo o arquivo em Dart puro sem depender nem de `flutter`!).
- **Regras exatas do algoritmo:**
  1. **Separação em texto + lista de emojis**: percorrer os *code points* (`runes`) reagrupando sequências de emoji completas (blocos Pictográficos/Dingbats/Símbolos Emoji + Variation Selector `\uFE0F` + Modificadores Fitzpatrick `U+1F3FB..U+1F3FF` + sequências ligadas por ZWJ `\u200D` + pares de bandeiras regionais `U+1F1E6..U+1F1FF` + keycaps `[0-9#*]\uFE0F?\u20E3`).
  2. **Normalização da parte textual**:
     - Remover marcas diacríticas combinantes Unicode (`U+0300..U+036F`);
     - Converter letras acentuadas latinas pré-compostas (tabela completa PT/ES/DE/FR/NL/EN, incluindo `áàâãäåçéèêëíìîïñóòôõöøúùûüýÿ` e `ß` -> `ss` / maiúsculas equivalentes) para base ASCII;
     - Aplicar `.toLowerCase()`, colapsar qualquer sequência de espaços (`\s+`) para um único espaço `' '` e aplicar `.trim()`.
  3. **Normalização de cada emoji extraído**: remover Variation Selectors invisíveis (`\uFE0F`, `\uFE0E`) para que variações de teclado (ex.: `⛰` vs `⛰️`) sejam reconhecidas como equivalentes.
  4. **Detecção do alvo esperado (`AlvoConfirmacaoExclusao`)**:
     - Se a parte textual normalizada de `autorNomePublico` for **não vazia** → modo `nomePublico` (o texto exibido ao usuário é `autorNomePublico.trim()`).
     - Se a parte textual normalizada de `autorNomePublico` for **vazia** (nome composto apenas por emojis ou vazio) → modo `palavraChaveFallback` (usa a palavra localizada `ChaveTexto.comumExcluirCaixaAlta`, ex.: `EXCLUIR`, validada igualmente sem sensibilidade a caixa/acentos e sem aceitar emojis extras).
  5. **Critério de aprovação**:
     - A parte textual normalizada do texto digitado DEVE ser exatamente igual à parte textual normalizada do alvo esperado; **E**
     - A lista ordenada de emojis normalizados digitados DEVE ser uma **subsequência ordenada** da lista de emojis normalizados do alvo esperado (aceita omitir 0, alguns ou todos os emojis originais; aceita digitar os mesmos emojis na mesma ordem; rejeita qualquer emoji inexistente no original e qualquer repetição excedente).
- **Alternativa considerada:** Exigir comparação literal exata (`==`). Rejeitada por causar fricção severa em teclados móveis (autocapitalização, espaços finais, acentos e variação de emojis ZWJ/VS16).

### 4. Corte limpo de código legado (`DialogoConfirmarExclusaoConta`)
- **Decisão:** Remover integralmente `exibirDialogoConfirmarExclusaoConta` e `DialogoConfirmarExclusaoConta` de `dialogos_hub_perfil.dart` (Princípio VIII — sem caminhos legados duplicados) e atualizar todos os pontos de chamada e testes para o novo fluxo unificado.

### 5. Chaves de UI estáveis para Smoke CI e testes de widget
- `item_menu_dados_privacidade` (já existente no Hub)
- `btn_abrir_exclusao_conta` (novo botão discreto no rodapé de `ModalDadosPrivacidade`)
- `pagina_excluir_conta` (raiz da nova tela)
- `checkbox_ciencia_exclusao_conta` (trava 1)
- `campo_confirmacao_exclusao_conta` (trava 2)
- `btn_confirmar_exclusao_conta` (mantém a mesma `Key` para o botão destrutivo final)
- `banner_erro_exclusao_conta` (banner inline de erro)

## Risks / Trade-offs

- **[Variação de emojis entre teclados Android/iOS (ex.: `⛰` vs `⛰️` ou tom de pele)]** → Normalização de `\uFE0F`/`\uFE0E` cobre variação de apresentação; caso o usuário prefira não caçar o emoji exato no teclado, pode simplesmente omitir o emoji e digitar apenas o texto do nome.
- **[Teclado virtual sobrepondo o campo de confirmação em telas pequenas]** → Uso de `Scaffold` com `SingleChildScrollView` e padding adequado garante rolagem fluida com o teclado aberto.
- **[Quebra da jornada de Smoke CI pós-build]** → `ExecutorJornadaSmoke` será atualizado na mesma alteração para abrir `item_menu_dados_privacidade` → tocar `btn_abrir_exclusao_conta` → marcar `checkbox_ciencia_exclusao_conta` → digitar o nome do perfil (sem acento, exercitando a normalização real em binário ofuscado) → tocar `btn_confirmar_exclusao_conta`.
- **[Traduções incompletas em algum dos 5 idiomas]** → Os testes existentes de integridade de dicionários (`tradutor_app_test.dart`) verificam automaticamente que todas as entradas de `ChaveTexto` existem em `pt`, `en`, `es`, `de` e `nl`.
