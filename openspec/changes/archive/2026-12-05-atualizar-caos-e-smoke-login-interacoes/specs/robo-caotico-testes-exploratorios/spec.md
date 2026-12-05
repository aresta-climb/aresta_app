# Spec Delta

## MODIFIED Requirements

### Requirement: Exploração Caótica Determinística Guiada por Semente
O motor de testes exploratórios SHALL executar sequências de interações sobre o aplicativo completo utilizando um gerador pseudo-aleatório inicializado por uma semente (`seed`) explícita, garantindo que duas execuções sob a mesma `seed` e mesmo dataset inicial selecionem exatamente a mesma sequência de ações e tempos de avanço de quadro.

#### Scenario: Reprodução determinística da mesma semente
- **WHEN** o robô caótico é executado duas vezes consecutivas com a mesma `seed` e o mesmo dataset inicial em `flutter_test`
- **THEN** ambas as execuções DEVEM produzir a mesma lista ordenada de passos (`PassoRobo`) e atingir o mesmo estado final na árvore de navegação.

#### Scenario: Descoberta e sorteio de ações interativas e assíncronas
- **WHEN** o robô caótico executa um passo da caminhada exploratória
- **THEN** o motor DEVE inspecionar os widgets visíveis e atingíveis (`hitTestable`) na tela atual — incluindo botões padrão, ações de barra de aviso (`SnackBarAction` como *"Desfazer"*), menus (`PopupMenuButton`), bolhas de alerta (`BolhaEmojiAlertaVia`) e controles `GestureDetector` com `ValueKey<String>` e `onTap` ativo — e sortear entre toque, rolagem vertical, arrastos bidimensionais (`dx, dy`) em mapas/globo, digitação de texto fuzz, retorno (`AppNav.back` ou sistema) e eventos externos simulados.

#### Scenario: Entradas de fuzzing para travessia de Magic Code OTP
- **WHEN** o robô caótico encontra o formulário de autenticação sem senha visível e sorteia exercitar o fluxo de Magic Code OTP
- **THEN** o motor DEVE emitir passos elementares individuais (`PassoRobo` de digitação e toque) usando tanto credenciais válidas (e-mail válido + código OTP numérico de 6 dígitos aceito pelo fake) quanto códigos inválidos de 6 dígitos, preservando compatibilidade integral com o encolhedor `ddmin` e alcançando efetivamente a sessão autenticada sem acionar `AppLogger.logError`.

### Requirement: Alimentação por Dataset Normal e Dataset Tóxico de Estresse
A infraestrutura de caos SHALL disponibilizar dois perfis determinísticos de dados iniciais (`normal` e `toxico`) com identificadores NanoID Base62 de 14 caracteres válidos, mapas topográficos com pontos de interesse e referências vinculadas às vias, avatares de perfil e injeção inicial de `cadenasIniciais` e `interacoesIniciais`.

#### Scenario: Execução exploratória sob Dataset Tóxico
- **WHEN** o robô é inicializado com o perfil `TipoDatasetCaos.toxico`
- **THEN** o estado inicial DEVE incluir picos sem setores, setores sem escaladas ou sem imagens, textos longos (300+ caracteres) com emojis e sintaxe Markdown limite, graus de escalada exóticos ou vazios, mapas topográficos com polígonos/traçados vetoriais e alertas ativos, picos com alto volume de vias e registros de cadenas órfãs na Caderneta.

#### Scenario: Injeção real de cadenas e interações comunitárias iniciais na montagem do cenário
- **WHEN** o ambiente do robô monta o cenário inicial de qualquer perfil (`normal` ou `toxico`)
- **THEN** as imagens sintéticas dos croquis topográficos DEVEM existir no diretório temporário isolado permitindo abrir o mapa interativo com bolhas flutuantes de alerta, as cadenas de `cadenasIniciais` DEVEM estar persistidas na caderneta e os alertas de segurança, votos de grau e comentários com avatar de `interacoesIniciais` DEVEM estar sincronizados no repositório de interações desde o primeiro quadro.

### Requirement: Campanha Exploratória por Orçamento de Tempo com Deduplicação e Gate de Release
O executor de campanha caótica SHALL suportar execução contínua por orçamento de tempo (`DURACAO_CAMPANHA_CAOS_SEGUNDOS`, 300s no release) com semente `Random.secure()` por padrão, deduplicando falhas por assinatura, encolhendo/reportando ao Sentry apenas falhas inéditas, rastreando marcos funcionais e interrompendo o release em caso de falhas ou metas de cobertura não cumpridas.

#### Scenario: Campanha de 5 minutos encontra múltiplas falhas durante o job de release
- **WHEN** a campanha do robô caótico roda no job `prepare_release` por 5 minutos e encontra falhas em múltiplas sementes
- **THEN** o executor DEVE continuar explorando até completar o orçamento de tempo, encolher e salvar a receita JSON de cada falha única, reportar cada falha inédita ao Sentry e, ao final, emitir o resumo consolidado de todas as falhas e falhar o job impedindo a criação da tag de release e o deploy nas lojas.

#### Scenario: Verificação de metas mínimas de cobertura funcional em campanhas longas
- **WHEN** uma campanha exploratória é executada com orçamento igual ou superior a 60 segundos sem encontrar crashes
- **THEN** o relatório consolidado DEVE comprovar que os marcos críticos (`loginOtpConcluido`, `viaVisitada`, `mapaInterativoVisitado`, `cadernetaVisitada` e `interacoesMutadas`) foram exercitados ao menos uma vez, falhando explicitamente caso qualquer módulo crítico tenha permanecido inalcançado.

### Requirement: Isolamento de Estado e Alternância Multiplataforma por Semente
O ambiente do robô caótico SHALL reiniciar a sessão autenticada, caderneta, fila comunitária, seletor de foto, clima, idioma e preferências a cada sessão, alternando deterministicamente plataforma (`Android`/`iOS`), idioma inicial (entre os 5 suportados) e autenticação conforme a `seed`, sem tráfego HTTP externo.

#### Scenario: Alternância determinística entre Android e iOS por semente
- **WHEN** o robô caótico monta o cenário para sementes distintas
- **THEN** o ambiente DEVE envolver a árvore no escopo reativo de idioma sorteando entre `pt`, `es`, `en`, `de` e `nl` e alternar a plataforma do tema entre Android e iOS conforme a `seed`, tornando o botão de login com a Apple visível nas sessões iOS e oculto nas sessões Android sem vazar estado da sessão anterior.

#### Scenario: Simulação de cancelamento OAuth e falhas de rede na fila comunitária
- **WHEN** a sessão aciona troca de foto de perfil, consulta clima/altimetria, sorteia cancelamento voluntário OAuth ou alterna conectividade para offline
- **THEN** os fakes determinísticos de fronteira DEVEM responder localmente em memória (incluindo retorno de avatar `256x256` WebP ou cancelamento por `seed`), o fake de autenticação DEVE simular cancelamento silencioso uma única vez e a fila comunitária DEVE reter mutações offline sem tráfego externo e sem gerar falsos positivos de crash.

## ADDED Requirements

### Requirement: Variação Determinística de Ponto de Partida Profundo por Semente
O ambiente do robô caótico SHALL variar deterministicamente a tela inicial de cada sessão com base na `seed`, distribuindo as sessões entre a tela inicial (`HomePage`), tela de autenticação (`LoginPage`), página de detalhes da escalada (`ViaPage`), mapa topográfico interativo (`MapaInterativoPage`), caderneta esportiva (`CadernetaPage`) e aba de exploração geográfica (`Explorar`).

#### Scenario: Sessões iniciadas diretamente em telas profundas de escalada, mapa, login e caderneta
- **WHEN** um conjunto consecutivo de sementes é executado pelo ambiente do robô caótico
- **THEN** as sessões DEVEM posicionar deterministicamente a árvore de navegação inicial nas respectivas telas profundas antes do primeiro passo sorteado, mantendo replay 100% reproduzível pela mesma `seed` durante o shrinking `ddmin`.
