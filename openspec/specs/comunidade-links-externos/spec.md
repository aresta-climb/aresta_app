# comunidade-links-externos Specification

## Purpose
Fornecer resolução dinâmica, resiliente e segura para os links da comunidade oficial (WhatsApp) e canais externos do Aresta Climb, tanto no aplicativo móvel quanto no site institucional.

## Requirements

### Requirement: Resolução Dinâmica e Fallback do Link da Comunidade no App
O aplicativo DEVE (MUST) resolver o link da comunidade do WhatsApp através do serviço de configuração remota (`RemoteConfigService`), mantendo valor padrão offline seguro e atualizado imediatamente disponível.

#### Scenario: Uso do valor padrão offline inicial
- **QUANDO** o aplicativo é inicializado sem conectividade ou antes do primeiro fetch de rede
- **THEN** o link da comunidade retornado é o padrão oficial `https://chat.whatsapp.com/JmxWeLSmGTT66AREtrKyjA`

#### Scenario: Atualização de link via Remote Config
- **QUANDO** novos parâmetros são sincronizados do servidor remoto contendo a chave `whatsapp_community_url`
- **THEN** o aplicativo passa a fornecer a nova URL configurada para abertura imediata

### Requirement: Abertura Nativa Direta do WhatsApp pelo App
A seção de aplicativo e comunidade integrada à aba `Perfil` DEVE (MUST) acionar os links externos oficiais da comunidade utilizando o modo padrão da plataforma (`LaunchMode.platformDefault`), permitindo a interceptação por Universal Links / App Links quando o aplicativo estiver instalado ou a abertura no navegador integrado/padrão do sistema operacional.

#### Scenario: Toque no card do Grupo do WhatsApp
- **WHEN** o usuário toca no card "GRUPO DO WHATSAPP" na seção `Aplicativo e Comunidade` da aba `Perfil` e o sistema operacional aceita a abertura da URL
- **THEN** o aplicativo dispara o lançamento da URL obtida do serviço de configuração no modo padrão da plataforma (`LaunchMode.platformDefault`) e registra telemetria sem erros

### Requirement: Tratamento de Recusa do Sistema Operacional e Exceções em Links Externos
Quando o sistema operacional recusar a abertura de um link externo da Comunidade (`false`), o aplicativo DEVE (MUST) exibir aviso visual (`SnackBar`) contendo a URL de destino e registrar apenas aviso operacional (`logAviso`), reservando o registro de erro (`logError`) exclusivamente para exceções inesperadas lançadas pela plataforma.

#### Scenario: Sistema operacional recusa abertura externa por restrição do dispositivo
- **WHEN** o usuário toca em um card de canal externo e o sistema operacional retorna `false` sem lançar exceção
- **THEN** o aplicativo exibe um `SnackBar` acompanhado da URL do canal e registra `logAviso` sem abrir issue de erro no Sentry.

#### Scenario: Exceção inesperada da plataforma ao abrir link externo
- **WHEN** a invocação do canal nativo de abertura de URL lança uma exceção inesperada
- **THEN** o aplicativo registra o erro com `StackTrace` via `logError` e exibe o `SnackBar` informando a falha ao usuário.

### Requirement: Redirecionamento Web Oficial /comunidade
O site oficial `arestaclimb.com` DEVE (MUST) prover a rota `/comunidade` que redireciona de forma temporária (HTTP 302) para o link oficial de convite da comunidade no WhatsApp.

#### Scenario: Acesso web ao atalho /comunidade
- **QUANDO** um usuário ou navegador acessa a rota `/comunidade`
- **THEN** o servidor web redireciona a requisição com status 302 para `https://chat.whatsapp.com/JmxWeLSmGTT66AREtrKyjA`
