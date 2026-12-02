# Spec Delta

## ADDED Requirements

### Requirement: Tratamento de Recusa do Sistema Operacional e Exceções em Links Externos
Quando o sistema operacional recusar a abertura de um link externo da Comunidade (`false`), o aplicativo DEVE (MUST) exibir aviso visual (`SnackBar`) contendo a URL de destino e registrar apenas aviso operacional (`logAviso`), reservando o registro de erro (`logError`) exclusivamente para exceções inesperadas lançadas pela plataforma.

#### Scenario: Sistema operacional recusa abertura externa por restrição do dispositivo
- **WHEN** o usuário toca em um card de canal externo e o sistema operacional retorna `false` sem lançar exceção
- **THEN** o aplicativo exibe um `SnackBar` acompanhado da URL do canal e registra `logAviso` sem abrir issue de erro no Sentry.

#### Scenario: Exceção inesperada da plataforma ao abrir link externo
- **WHEN** a invocação do canal nativo de abertura de URL lança uma exceção inesperada
- **THEN** o aplicativo registra o erro com `StackTrace` via `logError` e exibe o `SnackBar` informando a falha ao usuário.

## MODIFIED Requirements

### Requirement: Abertura Nativa Direta do WhatsApp pelo App
A tela de comunidade do aplicativo DEVE (MUST) acionar os links externos oficiais da comunidade utilizando o modo padrão da plataforma (`LaunchMode.platformDefault`), permitindo a interceptação por Universal Links / App Links quando o aplicativo estiver instalado ou a abertura no navegador integrado/padrão do sistema operacional.

#### Scenario: Toque no card do Grupo do WhatsApp
- **WHEN** o usuário clica no card "GRUPO DO WHATSAPP" e o sistema operacional aceita a abertura da URL
- **THEN** o aplicativo dispara o lançamento da URL obtida do serviço de configuração no modo padrão da plataforma (`LaunchMode.platformDefault`) e registra telemetria sem erros.
