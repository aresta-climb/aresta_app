# Proposal

## Why

Atualmente, a opção **Excluir conta** aparece diretamente no menu principal do Hub do Perfil logo abaixo de **Sair** com o mesmo estilo visual vermelho, e aciona um `AlertDialog` genérico de um único clique que fecha antes mesmo da exclusão terminar no servidor. Isso cria risco real de exclusão acidental e irreversível da conta unificada e de toda a caderneta do escalador; precisamos resguardar o ponto de entrada dentro de **Dados e Privacidade** e exigir confirmação reforçada com tela dedicada de aviso crítico, ciência explícita e digitação do nome de perfil.

> **Governança PEA:** **Dispensa explícita de PEA** — endurecimento de segurança e UX em funcionalidade existente de exclusão de conta (LGPD / Apple 5.1.1(v)), 100% restrito ao cliente `aresta_app`, sem alteração de contratos compartilhados no `aresta_api` nem mudanças em `aresta_backend`.

## What Changes

- **Movimentação do ponto de entrada**: remover o item **Excluir conta** do menu principal do `HubPerfilCadernetaPage` e posicioná-lo de forma discreta no rodapé do modal **Dados e Privacidade** (`ModalDadosPrivacidade`), visível apenas quando o escalador estiver autenticado.
- **Tela dedicada de exclusão de conta (`PaginaExcluirConta`)**: substituir o `AlertDialog` simples (`DialogoConfirmarExclusaoConta`) por uma tela cheia dedicada de Zona de Perigo que exibe:
  - Aviso proeminente de que a ação **NÃO pode ser desfeita**;
  - Lista explícita de tudo o que será apagado permanentemente (conta unificada no Aresta Climb, Fixalog e Aresta Editor, foto de perfil no Cloudflare R2 e toda a caderneta privada na nuvem e no dispositivo, exibindo os números reais de cadenas/tentativas/vias do escalador quando houver registros);
  - Nota transparente sobre o que permanece (contribuições comunitárias anteriores desidentificadas sob licença ODbL 1.0 e croquis baixados offline);
  - **Trava dupla obrigatória** para habilitar o botão destrutivo: checkbox de ciência da irreversibilidade + campo de digitação do nome público de perfil (`autorNomePublico`).
- **Validador determinístico de confirmação do nome**: criar biblioteca utilitária pura para comparar o nome digitado contra o nome público do perfil ignorando caixa alta/baixa, espaços extras nas pontas/múltiplos, acentos/diacríticos e emojis opcionais — permitindo omitir ou repetir os emojis presentes no nome original, mas rejeitando qualquer emoji extra ou diferente; quando o nome público não possuir nenhum caractere textual além de emojis (ou estiver vazio), exigir a palavra-chave fixa localizada (`ChaveTexto.comumExcluirCaixaAlta`, ex.: `EXCLUIR`).
- **Execução bloqueante na própria tela**: executar a exclusão remota (R2 + RPC `excluir_minha_conta`) dentro da `PaginaExcluirConta` com indicador de carregamento bloqueante (`PopScope(canPop: false)`), mantendo o usuário na tela com banner de erro inline em caso de falha ou ausência de internet, e retornando ao fechamento do Hub somente após sucesso.
- **Traduções completas**: adicionar e manter todas as novas chaves de texto nos 5 idiomas suportados (`pt`, `en`, `es`, `de`, `nl`).
- **Atualização do Smoke CI pós-build**: atualizar `ExecutorJornadaSmoke` para percorrer o novo caminho real completo (`item_menu_dados_privacidade` → `btn_abrir_exclusao_conta` → checkbox de ciência → digitação do nome → `btn_confirmar_exclusao_conta`) e continuar exercitando logout e exclusão de ponta a ponta.

## Capabilities

### New Capabilities

### Modified Capabilities
- `autenticacao-escalador`: adiciona requisito de proteção contra exclusão acidental de conta (ponto de entrada movido para *Dados e Privacidade*, tela dedicada de Zona de Perigo com lista de impactos reais, trava dupla de checkbox + digitação tolerante do nome/fallback, e execução bloqueante com tratamento inline de erros).
- `smoke-test-pos-build`: atualiza o cenário de exclusão definitiva de conta pela interface para refletir a navegação por *Dados e Privacidade* e o preenchimento real da trava dupla na tela dedicada de exclusão.

## Impact

- **UI e ViewModels (`frontend/lib/`)**:
  - `utils/validador_confirmacao_exclusao_conta.dart` (novo módulo puro de validação);
  - `view/view_models/excluir_conta_view_model.dart` (novo ViewModel de estado da tela de exclusão);
  - `pages/excluir_conta.dart` (nova tela dedicada `PaginaExcluirConta`);
  - `widgets/perfil/dialogos_hub_perfil.dart` (remoção de `DialogoConfirmarExclusaoConta` e adição da ação discreta em `ModalDadosPrivacidade`);
  - `view/function_library/funcoes_hub_perfil_caderneta.dart` e `pages/hub_perfil_caderneta.dart` (remoção do botão do menu principal e encadeamento *Dados e Privacidade* → `PaginaExcluirConta`).
- **Internacionalização (`frontend/lib/idioma/`)**: `tradutor_app.dart` e dicionários `pt`, `en`, `es`, `de`, `nl`.
- **Smoke CI e Testes (`frontend/lib/services/smoke_ci/`, `frontend/test/`)**: `executor_jornada_smoke.dart` e suíte TDD espelhada 1:1 com 100% de cobertura comportamental.
- **Contratos / Backend**: sem impacto em `aresta_api` nem `aresta_backend`.
