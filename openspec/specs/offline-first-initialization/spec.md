## Purpose

Garantir o funcionamento offline instantâneo do aplicativo desde o primeiro acesso.

## Requirements

### Requirement: Inicialização Local Instantânea
O sistema MUST (DEVE) inicializar o app usando o `indice.binarypb` cacheado localmente ou pré-embutido antes de iniciar qualquer requisição de rede.

#### Scenario: App aberto com rede lenta
- **WHEN** o usuário abre o aplicativo em uma conexão lenta
- **THEN** a tela inicial renderiza instantaneamente com os dados locais enquanto a sincronização de rede roda silenciosamente em background

### Requirement: Descompactação de Primeiro Acesso
O sistema MUST (DEVE) empacotar no script de preload (`tool/sync_preload.dart`) e descompactar no primeiro acesso (`ExtratorAssetsPreload`) o banco SQLite `catalogo.db` juntamente com o `indice.binarypb` e as thumbnails pré-baixadas para o diretório de documentos local do dispositivo.

#### Scenario: Instalação nova sem internet
- **WHEN** o usuário instala e abre o app pela primeira vez sem internet
- **THEN** o app copia `assets/preload/indice.binarypb`, `assets/preload/catalogo.db` e `assets/preload/thumbnails/*.webp` para o diretório de documentos local, permitindo tanto a visualização do mapa inicial quanto a Busca Global em todo o catálogo offline imediatamente.

### Requirement: Checagem de Versão Não-Bloqueante
O sistema MUST (DEVE) renderizar a interface gráfica imediatamente na inicialização da aplicação, sem bloquear o primeiro frame por requisições de rede do Firebase Remote Config, degradando silenciosamente para os padrões locais (`defaults`) e cache quando o dispositivo estiver sem conectividade.

#### Scenario: Abertura do app em rede lenta ou instável
- **WHEN** o usuário abre o aplicativo com conexão de rede instável, captive portal ou ausente sem modo avião
- **THEN** a interface da aplicação (Home ou Termos de Uso) é renderizada imediatamente sem exibir uma tela preta/cinza bloqueante

#### Scenario: Atualização de versão em segundo plano
- **WHEN** uma nova versão mínima (hard block) ou recomendada (soft banner) for recebida pelo Firebase Remote Config em segundo plano
- **THEN** o widget AppVersionChecker atualiza o estado reativamente para apresentar o banner ou tela de bloqueio correspondente

#### Scenario: Falha do Firebase Remote Config ou Installations sem internet na inicialização
- **WHEN** `RemoteConfigService.instance.initialize()` executar `fetchAndActivate()` sem conexão com a internet e o SDK nativo lançar erro de obtenção de token do Firebase Installations ou falha de comunicação com o backend
- **THEN** o `RemoteConfigService` DEVE manter os valores padrão configurados em `setDefaults`, registrar apenas um aviso contextual (`logAviso`) sem enviar erro não-fatal ao Crashlytics e limpar a referência da tentativa falha (`_initFuture`) para permitir nova sincronização futura na sessão.

### Requirement: Geolocalização de Picos 100% Local e Offline
O sistema MUST (DEVE) obter coordenadas geográficas exclusivamente através do GPS local e cache persistido em disco (`SharedPreferences`), sem realizar requisições HTTP externas para resolução de localização por IP.

#### Scenario: Falha de GPS em área sem cobertura
- **WHEN** o sinal de satélite GPS demorar para responder ou estiver indisponível
- **THEN** o carrossel de picos próximos utiliza a última coordenada conhecida persistida em disco sem realizar chamadas de rede externas

#### Scenario: Coordenadas salvas em disco
- **WHEN** uma nova leitura de GPS for obtida com sucesso
- **THEN** as coordenadas de latitude e longitude são salvas no armazenamento local para uso futuro imediato

### Requirement: Migração Estrutural de Dados com Auto-Retry e Fases Claras
O sistema MUST (DEVE) exibir etapas visuais de progresso e diagnóstico contextual na tela de migração de banco de dados, retomando automaticamente a sincronização quando a conectividade com a internet for restabelecida.

#### Scenario: Exibição de etapas de progresso e diagnóstico
- **WHEN** a tela de migração de dados for exibida
- **THEN** o usuário visualiza mensagem contextual explicando a atualização e a indicação da etapa atual de download/processamento

#### Scenario: Retomada automática ao restabelecer conectividade
- **WHEN** o dispositivo estiver sem internet na tela de migração e a conectividade de rede for restabelecida
- **THEN** o processo de sincronização é iniciado automaticamente via listener reativo sem exigir clique manual no botão de repetição

### Requirement: Migração em Segundo Plano Pós-Atualização de Pacote no Android
O sistema MUST (DEVE) escutar o evento de atualização de pacote no Android (`ACTION_MY_PACKAGE_REPLACED`) e enfileirar uma tarefa em segundo plano via `WorkManager` para sincronizar o catálogo de dados e migrar os croquis salvos de forma silenciosa.

#### Scenario: Atualização automática da Google Play com Wi-Fi
- **WHEN** a Google Play Store atualizar o aplicativo e o dispositivo possuir conexão com a internet
- **THEN** o `WorkManager` executa a tarefa `tarefa_migracao_pos_atualizacao` em segundo plano, baixando o novo índice e os croquis salvos antes do primeiro acesso do usuário

### Requirement: Prioridade de Primeiro Plano (Foreground Takeover)
O sistema MUST (DEVE) cancelar qualquer execução em andamento da tarefa de migração em segundo plano ao iniciar a aplicação em primeiro plano, assumindo o controle do processo e aproveitando os arquivos temporários já baixados.

#### Scenario: Abertura do app durante a migração em segundo plano
- **WHEN** o usuário abrir o aplicativo enquanto a tarefa de migração do `WorkManager` estiver em execução
- **THEN** o aplicativo cancela a tarefa em segundo plano, retoma o download a partir dos arquivos `.tmp` existentes e conclui a migração na interface com o usuário

### Requirement: Exibição de Splash Screen com Logo em Aberturas Normais e por Deep Link
O sistema DEVE (MUST) apresentar a splash screen com a logo da marca desde a abertura nativa da atividade (incluindo intents `ACTION_VIEW` no Android 13+ via `windowSplashScreenBehavior="icon_preferred"`) e transicionar imediatamente no `runApp` para uma tela de splash reativa do Flutter (`#ffffff` com a logo centralizada nas mesmas dimensões de `288x288 dp` da splash nativa) enquanto o bootstrap local e a resolução de deep links iniciais são processados, encerrando a splash screen com uma transição suave de opacidade (*fade*) para a árvore de navegação principal.

#### Scenario: Abertura a frio via Deep Link no Android 13+
- **WHEN** o usuário toca em um link externo com o aplicativo fechado em um dispositivo Android 13+
- **THEN** a janela nativa exibe o ícone da splash screen sobre fundo `#ffffff` e transiciona sem tela em branco nem mudança de escala do ícone para a splash do Flutter até o destino estar pronto

#### Scenario: Indicador de progresso durante resolução de link online na splash
- **WHEN** a abertura a frio ocorre a partir de um deep link cujo croqui precisa ser sincronizado ou baixado da rede
- **THEN** a tela de splash mantém a logo centralizada na posição exata e exibe um indicador discreto de carregamento abaixo dela até a transição para a tela de destino

#### Scenario: Transição suave de saída da splash screen no Cold Start
- **WHEN** o bootstrap inicial e a resolução da rota inicial terminam e `exibindoSplashInicial` muda para `false`
- **THEN** o aplicativo realiza uma transição suave de fade (~250ms) entre a `TelaSplashInicial` e a tela de destino sem corte visual abrupto

#### Scenario: Preservação do bloqueio de migração estrutural após a splash
- **WHEN** o bootstrap inicial concluir e detectar que a versão estrutural de dados exige migração (`needsMigration == true`) e os termos legais já foram aceitos
- **THEN** o sistema DEVE apresentar a tela bloqueante de migração de banco de dados antes de liberar a navegação principal

### Requirement: Prevenção de Flash Branco em Retomadas de Segundo Plano (Warm Start)
O sistema DEVE (MUST) manter o fundo branco (`#FFFFFF`) na janela nativa exclusivamente durante a primeira abertura a frio (*Cold Start*) e alterar o fundo da janela nativa da atividade para a cor escura do tema (`#181312` `deepBasalt`) assim que a atividade for enviada para segundo plano (`onStop`), garantindo que qualquer retomada subsequente (*Warm Start* ou *Hot Start*) ocorra sobre fundo escuro sem exibir piscadas brancas durante a restauração da superfície gráfica do Flutter.

#### Scenario: Primeira abertura a frio preserva fundo branco da splash
- **WHEN** o aplicativo é iniciado do zero (*Cold Start*) antes de qualquer ida para segundo plano
- **THEN** a janela nativa mantém o fundo `#FFFFFF` alinhado à splash screen até a renderização do Flutter

#### Scenario: Retomada do aplicativo em segundo plano sem piscada branca
- **WHEN** o aplicativo já foi aberto, vai para segundo plano (`onStop`) e posteriormente é retomado pelo usuário ou por um link externo (*Warm Start*)
- **THEN** a janela nativa possui fundo `#181312` (`deepBasalt`) e a superfície do Flutter é restaurada sem qualquer flash branco na tela

### Requirement: Carregamento Sob Demanda de Croquis Baixados na Inicialização
O sistema DEVE (MUST) inicializar o catálogo de picos disponíveis e baixados utilizando exclusivamente os metadados leves do `indice.binarypb` e `catalogo.db`, sem ler do disco nem desserializar arquivos `compilado.binarypb` durante o bootstrap ou atualização do índice. A leitura e desserialização de um `compilado.binarypb` DEVE ocorrer sob demanda apenas quando o croqui específico for requisitado para visualização.

#### Scenario: Inicialização com múltiplos croquis baixados localmente
- **WHEN** o usuário abre o aplicativo possuindo múltiplos croquis salvos em `/downloads/<picoId>/compilado.binarypb`
- **THEN** o sistema verifica a existência física dos diretórios/arquivos e popula `picosBaixados` com os metadados do índice sem desserializar os binários `compilado.binarypb` no bootstrap
- **AND** o `compilado.binarypb` de um pico só é lido e desserializado quando o usuário navega para o pico correspondente

### Requirement: Montagem Sob Demanda de Abas Secundárias na Navegação Principal
O sistema DEVE (MUST) construir no primeiro frame da aplicação apenas a aba inicialmente ativa da navegação principal (`HomePage`), postergando a instanciação dos widgets das demais abas do `IndexedStack` (`ExplorarPage` e `HubPerfilCadernetaPage`) até que o usuário selecione a respectiva aba pela primeira vez.

#### Scenario: Primeiro frame no Cold Start direcionado à Home
- **WHEN** o aplicativo conclui o bootstrap e monta o `TreeNavigationWrapper` na aba inicial (`HomeNode`)
- **THEN** apenas a `HomePage` é construída no primeiro frame, mantendo placeholders leves nas abas secundárias (`Explorar` e `Perfil`) ainda não visitadas
- **AND** quando o usuário toca em uma aba secundária pela primeira vez (autenticado ou desautenticado), seu widget é construído e passa a ser preservado no `IndexedStack`

### Requirement: Inicialização Determinística e Paralelizada de Serviços Locais no Pré-Boot
O sistema DEVE (MUST) aguardar até a conclusão todas as inicializações de plugins nativos locais e cancelamento preventivo de tarefas em segundo plano antes de iniciar os serviços de aplicação e o `runApp`, sem aplicar limites de tempo artificiais em operações 100% locais. Adicionalmente, após a conclusão da inicialização do núcleo do Firebase, o sistema DEVE (MUST) executar em paralelo as ativações independentes de App Check, Crashlytics, Analytics e Performance.

#### Scenario: Conclusão garantida da inicialização do Firebase antes do runApp em dispositivo sob carga de I/O
- **WHEN** o aplicativo inicia a frio (*Cold Start*) em um dispositivo ou emulador cujo canal nativo local leva vários segundos para responder
- **THEN** o pré-boot aguarda a conclusão integral da inicialização do Firebase, das notificações locais e do cancelamento de tarefas em segundo plano antes de prosseguir para a sincronização inicial e montagem da interface gráfica

#### Scenario: Ativação paralela dos módulos locais do Firebase após o núcleo
- **WHEN** a inicialização do núcleo do Firebase (`Firebase.initializeApp`) é concluída com sucesso durante o pré-boot
- **THEN** os módulos locais de App Check, Crashlytics, Analytics e Performance são ativados concorrentemente em paralelo antes da liberação do pré-boot

### Requirement: Guarda Defensiva contra Ausência de Inicialização nos Serviços Firebase
Os serviços de configuração remota, telemetria de uso e telemetria de performance DEVEM (MUST) verificar se o núcleo do Firebase está inicializado antes de acessar instâncias globais do SDK quando nenhuma instância de teste tiver sido injetada, degradando silenciosamente sem lançar exceções de ausência de aplicativo padrão (`[core/no-app]`) nem reportar falsos erros ao monitoramento.

#### Scenario: Tentativa de uso de serviços Firebase quando o núcleo não está inicializado
- **WHEN** os serviços de configuração remota, performance ou telemetria de eventos forem acionados em um ambiente onde o núcleo do Firebase não foi inicializado e nenhuma instância de teste foi fornecida
- **THEN** os serviços retornam de forma segura mantendo valores padrão locais sem lançar `[core/no-app]` e sem emitir eventos de erro não-fatal para o Sentry ou Crashlytics

### Requirement: Garantia de Saída da Splash Reativa com Tratamento de Erros e Diagnóstico Contextual
O sistema DEVE (MUST) garantir a saída da tela de splash reativa através do tratamento de exceções no ciclo de vida de inicialização, preservando o diagnóstico enriquecido de entidades sem conexão (`itemSemConexaoInicial`) para apresentação do diálogo contextual na interface principal sem abortar prematuramente a resolução de rede por limites de tempo redundantes, mantendo inalterado o bloqueio obrigatório da tela de migração estrutural de dados (`needsMigration == true`) e dos Termos de Uso.

#### Scenario: Falha de rede ao resolver Deep Link no Cold Start preserva diagnóstico para o modal
- **WHEN** a abertura a frio via Deep Link falha por ausência de conexão ou timeout da camada HTTP ao obter o croqui
- **THEN** o sistema encerra a splash screen reativa (`_aguardandoColdStart = false`) preservando o `itemSemConexaoInicial` para que o diálogo contextual de croqui sem conexão seja apresentado sobre a navegação principal

#### Scenario: Invariância do bloqueio da tela de migração de versão de dados
- **WHEN** o aplicativo iniciar com `needsMigration == true` (atualização estrutural de `kDataVersion` pendente) e os termos legais já estiverem aceitos
- **THEN** a garantia de saída da splash screen NÃO libera o acesso à `HomeNode`, mantendo a `DatabaseMigrationScreen` bloqueante em tela até que a migração estrutural seja concluída com sucesso
