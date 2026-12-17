# Relatório Executivo: Auditoria de Código, Estabilidade e Vulnerabilidades (`aresta_app`)

- **Status**: Diagnóstico Concluído (Somente Leitura — Nenhum Código Alterado)
- **Base Auditada**: Branch `main` (`3c01fbb4`, pós-merge dos PRs #65 / `PEA-0014` e #66 / `PEA-0015`)
- **Data**: Dezembro de 2026
- **Proposta Vinculada**: `PEA-0018` (`aresta_api/peas/PEA-0018-blindagem-seguranca-estabilidade-arquitetura-app.md`)
- **Escopo**: Todos os `300` arquivos Dart de produção em `frontend/lib/` (excluindo o submódulo gerado `aresta_api`), configurações nativas Android/iOS e suíte de testes (`frontend/test/`)
- **Referência Arquitetural**: `AGENTS.md` (Princípios I a XIII)

---

## 1. Sobre Este Documento (Visão Geral)

Realizamos uma auditoria profunda e **100% em modo leitura** em todo o código-fonte do aplicativo móvel Aresta Climb. Nenhum arquivo de código foi modificado durante a inspeção.

O objetivo foi submeter o aplicativo a um pente-fino preventivo antes da próxima fase de crescimento de usuários, respondendo a quatro perguntas centrais:
1. **O aplicativo possui brechas de segurança ou privacidade ("hacks")?** (Armazenamento de sessão, links externos, QR Codes, servidores de prévia experimental, download de arquivos e chamadas ao Supabase.)
2. **O que pode causar travamentos (crashes), congelamentos ou perda de dados do escalador?** (Condições de corrida entre modo offline e online, falhas matemáticas de layout, bloqueios na thread principal de UI e erros invisíveis no Sentry.)
3. **A nossa Árvore Declarativa de Navegação (`ArvoreNavegacao`) é à prova de falhas?** (Comportamento do botão Voltar do Android/iOS, modais, spinners de carregamento e deep links `aresta.cc` / `arestaclimb.com`.)
4. **Estamos seguindo Clean Code, MVVM ("Dumb UI") e as regras de testes?** (Modularidade abaixo de 650 linhas, separação entre interface e regra de negócio, proibição de dados inventados e confiabilidade da suíte de testes.)

> **Panorama Atual da Base:** A fundação principal do aplicativo é sólida — **2.545 testes automatizados passam** com **96,5% de cobertura de linhas** e **zero alertas do compilador/analyzer**. Os fluxos normais do dia a dia funcionam bem. As vulnerabilidades encontradas concentram-se em **fronteiras de segurança, entradas externas não confiáveis (links de prévia/QR), condições de corrida sob internet instável e casos-limite de navegação e tela**.

```
┌────────────────────────────────────────────────────────────────────────────┐
│            RAIO-X DA AUDITORIA: 300 ARQUIVOS DART INSPECIONADOS            │
└────────────────────────────────────────────────────────────────────────────┘
                                      │
       ┌──────────────────────┬───────┴──────────────┬───────────────────────┐
       ▼                      ▼                      ▼                       ▼
 1. SEGURANÇA E        2. CRASHES, PERDA      3. ÁRVORE DE            4. PERFORMANCE,
    PRIVACIDADE           DE DADOS E SENTRY      NAVEGAÇÃO               DADOS REAIS E MVVM
 • 15 vulnerabilidades • ~22% dos erros de    • 14 falhas de ciclo    • Elevação falsa (920m)
   (1 Crítica, 5 Altas)  sync ocultos           de vida e botão Voltar  e relevo sintético
 • Tokens em texto     • Corrida que apaga    • Tela preta ou spinner • 13 monólitos > 650L e
   puro + Backup nuvem   cadenas recém-salvas   travado na busca        ~1.450L de código morto
```

---

## 2. Vulnerabilidades de Segurança e Privacidade Encontradas

Estas são brechas pelas quais um agente mal-intencionado (via link adulterado, QR Code falso, rede Wi-Fi/servidor de prévia hostil ou acesso a backup do aparelho) poderia comprometer contas, arquivos internos ou a privacidade do usuário.

### 2.1 Tokens de Login sem Criptografia e Backup Automático em Nuvem Ativo (`Crítica`)
- **O que acontece:** Quando o escalador faz login, o token de acesso (`access_token`) e o token de renovação de longa duração (`refresh_token`) são salvos em texto puro no `SharedPreferences` comum (`frontend/lib/data/modelos/perfil_escalador.dart` e `armazenamento_local_caderneta.dart`), em vez do cofre criptografado por hardware do sistema (Android Keystore / iOS Keychain). Ao mesmo tempo, o `AndroidManifest.xml` mantém o backup automático do Android habilitado por padrão (`allowBackup`).
- **Por que importa:** Qualquer pessoa ou software que obtenha um backup do aparelho (Google Drive, transferência entre dispositivos ou ADB/root) pode extrair o `refresh_token` e as anotações privadas da caderneta (`notas_privadas`), assumindo a conta do escalador.
- **Como corrigir:** Migrar `accessToken` e `refreshToken` exclusivamente para armazenamento seguro criptografado (`flutter_secure_storage`) e desativar o backup automático de credenciais no `AndroidManifest.xml`.

### 2.2 Troca Silenciosa de Servidor via Link/QR + Escapada de Pasta ("Path Traversal") (`Alta`)
- **O que acontece:**
  1. **Ativação sem confirmação ("Zero-Click"):** Abrir um link de prévia (`https://previa.arestaclimb.com/<codigo>` ou `aresta://previa/<codigo>`) ou escanear um QR Code nas Configurações tira o aplicativo imediatamente do Modo Oficial e o conecta a um servidor externo "Experimental" **sem pedir confirmação ao usuário** (inclusive antes do aceite dos Termos de Uso no primeiro boot).
  2. **Escapada da pasta de downloads ("Path Traversal"):** Ao baixar pacotes de croquis (`SyncIsolate`, `SyncService`, `ServicoCroquiOnline`) ou exibir imagens em textos Markdown (`OfflineMarkdown`), o app concatena nomes de pastas/arquivos vindos do servidor sem bloquear saltos `../` para pastas superiores.
  3. **Varredura da rede local ("SSRF"):** Ao conectar a uma prévia, o app lê o campo `local_url` retornado pelo servidor remoto e dispara requisições HTTP/WebSocket a cada 4 segundos para aquele endereço sem validar se ele realmente pertence a uma faixa privada de rede local (LAN).
- **Por que importa:** Um único link de prévia ou QR Code malicioso pode apontar o app silenciosamente para um servidor hostil, sondar portas na rede Wi-Fi doméstica do usuário e sobrescrever ou apagar arquivos internos fora da pasta `downloads/` do aplicativo.
- **Como corrigir:** Exigir modal explícito de confirmação antes de ativar o Modo Experimental; confinar todos os caminhos de download e Markdown estritamente dentro de `downloads/`; e restringir `local_url` a IPs privados de rede local (RFC-1918).

### 2.3 Banco `catalogo.db` e Cache de Imagens Online sem Verificação de Hash SHA-256 (`Alta` / `Média`)
- **O que acontece:** Embora os pacotes `.binarypb` offline validem a assinatura digital SHA-256, dois fluxos pulam essa checagem:
  - O banco SQLite global de busca (`catalogo.db`) é baixado e entregue diretamente ao motor nativo em C (`sqlite3`) sem validar um hash SHA-256 nem o cabeçalho binário do SQLite.
  - As imagens carregadas sob demanda no modo online (`ProvedorImagemAresta`) são salvas no cache local usando o hash esperado no nome do arquivo, **mas sem calcular nem comparar o SHA-256 dos bytes recebidos**.
- **Por que importa:** Downloads corrompidos, portais cativos de Wi-Fi (aeroportos/hotéis) ou servidores de prévia maliciosos podem injetar binários inválidos no SQLite ou envenenar permanentemente o cache de imagens offline.
- **Como corrigir:** Calcular e validar o SHA-256 de toda imagem antes de gravá-la em disco, validar cabeçalho + `PRAGMA quick_check` no `catalogo.db` em background e adicionar o hash SHA-256 do catálogo ao contrato `Indice` no `aresta_api`.

### 2.4 Mistura de Contas em Aparelho Compartilhado e Falhas de Logout / Renovação de Sessão (`Média`)
- **O que acontece:**
  1. **Publicação em nome de outro usuário:** Fazer logout ou excluir a conta não limpa a fila local de interações comunitárias pendentes (`fila_interacoes_comunidade_v1`). Se o Usuário A escrever um comentário ou voto offline, fizer logout e o Usuário B entrar no mesmo celular, o app reescreve o `autorId` da fila e **publica os comentários do Usuário A usando a conta do Usuário B**.
  2. **Logout apenas local:** `encerrarSessao()` apaga os dados locais sem chamar o endpoint `/auth/v1/logout` do Supabase para invalidar o token no servidor.
  3. **Bloqueio por corrida na renovação do token:** Se a sincronização da caderneta e a fila comunitária receberem erro `401` no mesmo instante, ambas enviam o mesmo `refresh_token` de uso único simultaneamente, o que aciona a proteção antifraude do Supabase e derruba a sessão inteira do escalador.
- **Como corrigir:** Revogar o token no servidor durante o logout, limpar/isolar a fila offline por `autorId` e serializar a renovação de token com uma trava única (mutex).

### 2.5 Filtros de URL sem Codificação, Remote Config, Vazamento em Logs e Permissões Nativas (`Média` / `Baixa`)
- **Filtros PostgREST e `mailto:` concatenados manualmente:** Consultas ao Supabase (`cliente_fila_interacoes_supabase.dart`, `cliente_cadenas_supabase.dart`) concatenam IDs diretamente na URL em vez de codificar parâmetros; caracteres como `&`, `#` ou `%` em UIDs sintéticos do modo experimental podem quebrar ou alterar filtros da API.
- **`supabase_url` via Remote Config sem validação de domínio:** O app aceita qualquer URL não vazia vinda do Firebase Remote Config sem verificar se usa `https://` sob domínio oficial antes de enviar tokens de autenticação.
- **Excesso de dados brutos em logs e links Markdown livres:** Erros HTTP, códigos secretos de prévia e parâmetros arbitrários de deep links são enviados sem filtro ao Sentry/Analytics, e links Markdown não restringem esquemas externos (`tel:`, `sms:`).
- **Configuração nativa iOS/Android:** O `Info.plist` do iOS declara permissões não utilizadas de Microfone e Localização Contínua ("Always"), o que pode gerar reprovação na revisão da App Store; e o `build.gradle.kts` do Android faz fallback silencioso para assinatura `debug` em builds `release` caso `key.properties` não exista.

---

## 3. Vulnerabilidades de Travamento (Crash), Perda de Dados e Congelamento de Tela

Além de segurança contra ataques, identificamos falhas de confiabilidade que podem apagar ascensões registradas, travar o app em tela preta ou esconder erros graves de produção.

### 3.1 O "Ponto Cego Silencioso" do Sentry (`Crítica`)
- **~22% dos erros reais de sincronização nunca chegam ao Sentry:** Em `frontend/lib/services/firebase/app_logger.dart`, o filtro que ignora quedas normais de internet verifica se o texto do erro contém `'502'`, `'503'`, `'504'` ou `'429'`. Como quase todas as URLs de download incluem um hash hexadecimal SHA-256 de 64 caracteres (`?v=<hash>`), **cerca de 1 em cada 5 hashes contém aleatoriamente uma dessas sequências de 3 dígitos**. Quando isso ocorre, corrupções reais de arquivo e erros graves de servidor são classificados como "oscilação normal de rede" e **descartados silenciosamente sem envio ao Sentry**.
- **Inicialização tardia do Sentry:** No `main.dart`, o `SentryFlutter.init` só roda *depois* da abertura do banco local, inicialização da caderneta e processamento do deep link inicial, perdendo qualquer crash ocorrido na partida a frio (cold start).

### 3.2 Perda de Dados por Condição de Corrida entre Offline e Nuvem (`Crítica`)
- **Sumiço de cadenas recém-registradas:** Em `RepositorioCadernetaLocal.sincronizarComNuvem`, não há trava de concorrência. Se o escalador registrar uma nova ascensão exatamente enquanto o download da lista antiga da nuvem estiver em andamento em segundo plano, a resposta da rede sobrescreve a lista em memória e **apaga permanentemente a cadena que o usuário acabou de salvar**.
- **Duplicação ou perda de edições na fila comunitária:** Sem trava em `DespachanteFilaInteracoes.drenar()`, dois gatilhos simultâneos enviam o mesmo comentário duas vezes, e editar/excluir um comentário enquanto ele está sendo enviado descarta a edição.

### 3.3 Armadilhas na Árvore de Navegação (`ArvoreNavegacao`) e no Botão Voltar (`Crítica` / `Alta`)
- **Tela preta permanente ou spinner infinito ao abrir um pico:**
  - Em `handlePicoSelection` (`funcoes_home.dart`), o diálogo de carregamento não bloqueia o botão físico Voltar do Android. Se o usuário apertar Voltar durante o download do croqui, o spinner fecha cedo; quando o download termina, o código executa `.pop()` novamente e **remove a rota raiz `'/'` do aplicativo, deixando uma tela preta morta**.
  - Na **Busca Global** (`busca_global.dart`), tocar em um pico não baixado fecha a tela de busca primeiro e passa o `BuildContext` que está morrendo para `handlePicoSelection`; assim que a animação de 300ms termina, o carregamento aborta antes de fechar o diálogo e **deixa o spinner travado para sempre na tela**.
- **Guardião "Salvar offline antes de sair?" desativa a si mesmo:** Ao abrir um pico online não baixado, entrar em *qualquer* subpágina (setor, via, mapa ou filtro) e voltar para a tela do pico apaga acidentalmente o `onBackInterceptor` (`pico.dart`). Ao apertar Voltar novamente para sair do pico, o modal de confirmação não aparece mais.
- **Crash de chave duplicada no Carrossel de Mapas e perda de histórico:** Dois mapas em pastas diferentes com o mesmo nome de arquivo (ex.: `setor_a/mapa.webp` e `setor_b/mapa.webp`) geram a mesma `ValueKey` no `Navigator`, causando crash imediato no Flutter; além disso, navegar `Via A -> Mapa -> Via B -> Mapa` poda a `Via B` da pilha do botão Voltar.
- **Conflitos entre Modais, Deep Links e Feedback:** Abrir um link `aresta.cc` com o app já aberto navega *por trás* da Busca Global ou de modais abertos sem fechá-los; apertar Voltar com a ferramenta de desenho de Feedback aberta sobre um modal fecha o modal de baixo em vez do Feedback; e abrir um link novo estando sem internet exibe `"Link não encontrado"` em vez do aviso de modo offline.

### 3.4 Crashes Matemáticos de Layout e Travamentos na Thread de UI (`Alta`)
- **Crash de `.clamp()` e `NaN` em telas menores ou gaveta expandida:** Puxar a gaveta da aba Explorar até o topo em telas compactas/divididas inverte os limites `min > max` de `.clamp()` (`camada_marcadores_globo_explorar.dart` e `gaveta_deslizante_explorar.dart`), lançando `ArgumentError` durante a renderização; gestos de pinça com escala `0` e valores `NaN` também podem quebrar chamadas `.round()` nos pintores do globo.
- **Engasgos de animação (violação do orçamento de 8ms por quadro):** Leitura síncrona e cálculo de SHA-256 de arquivos grandes na thread principal ao enviar Feedback, extração síncrona de curvas de nível (Marching Squares) dentro do `build()` do Globo 3D e 1.564 testes geométricos de polígono por quadro causam quedas de FPS em celulares intermediários.

---

## 4. Dados Inventados de Fallback e Dívida Técnica de Clean Code / MVVM

- **Dados sintéticos ou placeholders em produção (violação do Princípio XI do `AGENTS.md`):**
  - Picos que ainda não possuem dados reais de altimetria SRTM exibem uma altitude fixa fabricada de **`"920 m"`** (`640 m` na base) em `funcoes_explorar.dart` e desenham montanhas gaussianas sintéticas rotuladas com curvas de `"400 m"` / `"600 m"` no Globo 3D como se fossem topografia real.
  - As caixas geográficas aproximadas de fallback para sigla de estado (`UF`) rotulam picos de Santa Catarina e sul do Paraná como `RS` e picos do Norte/Nordeste como `BA`.
  - O verificador de atualização no iOS possui fallback fixo para `'https://apps.apple.com/app/idXXXXXXXXX'`.
- **Modularidade, MVVM ("Dumb UI") e Suíte de Testes:**
  - **13 monólitos** ultrapassam o teto de 650 linhas (liderados por `mapa_interativo.dart` com 2.636 linhas, `painel_filtros_indice.dart` com 1.736 linhas e `sync_service.dart` com 1.651 linhas), e o teste arquitetural `isolamento_mvvm_modulos_test.dart` hoje audita apenas 7 das 27 páginas.
  - **~1.450+ linhas de código morto** podem ser removidas imediatamente (`grupo_functions.dart`, `baixador_atualizacoes.dart`, `gps.dart`, `sobreposicao_link.dart` e o modo legado duplicado dentro de `painel_filtros_indice.dart`).
  - **1 teste intermitente (flaky)** em `explorar_view_model_test.dart` falha sob carga de CPU por usar um `Future.delayed(25ms)` fixo disputando corrida contra leituras reais de disco, e **9 arquivos de teste legados** ainda utilizam `mocktail` em vez de Fakes determinísticos.

---

## 5. Plano de Ação Recomendado por Prioridade

| Fase | Foco Principal | Por Que Fazer Nesta Ordem? | Exige PEA? |
| :---: | :--- | :--- | :---: |
| **Fase 1 (Imediata)** | Cofre seguro para tokens, bloqueio de auto-backup Android, trava contra `../` em downloads/Markdown, confirmação de prévia, limpeza da fila no logout, travas de concorrência na caderneta/comunidade e correção do ponto cego de SHA-256 no Sentry. | Elimina as brechas críticas de conta e sistema de arquivos, impede perda silenciosa de cadenas e restaura 100% da visibilidade de erros no Sentry. | **Não** (Via Rápida — PR de correção/segurança) |
| **Fase 2 (Alta)** | Correções da Árvore de Navegação, spinners e botão Voltar, proteções contra `.clamp()` e `NaN`, remoção da altitude falsa de `920 m` e relevo sintético, e eliminação da intermitência do teste do Explorar. | Acaba com armadilhas de tela preta/spinner infinito, crashes de layout em telas compactas e números topográficos inventados. | **Não** (Via Rápida — PR de bugfix) |
| **Fase 3 (Escala e Limpeza)** | Remoção das ~1.450 linhas de código morto, migração de I/O e curvas de nível do Globo para `Isolate` em background, quebra dos 13 monólitos em ViewModels MVVM puros e adição de hash SHA-256 ao `catalogo.db`. | Garante fluidez constante a 60/120fps e consolida 100% de padronização MVVM e testes sem mocks internos. | **Apenas** para incluir o hash do `catalogo.db` no `aresta_api` |
