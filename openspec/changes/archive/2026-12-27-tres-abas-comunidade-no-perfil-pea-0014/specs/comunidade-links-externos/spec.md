## MODIFIED Requirements

### Requirement: Abertura Nativa Direta do WhatsApp pelo App
A seção de aplicativo e comunidade integrada à aba `Perfil` DEVE (MUST) acionar os links externos oficiais da comunidade utilizando o modo padrão da plataforma (`LaunchMode.platformDefault`), permitindo a interceptação por Universal Links / App Links quando o aplicativo estiver instalado ou a abertura no navegador integrado/padrão do sistema operacional.

#### Scenario: Toque no card do Grupo do WhatsApp
- **WHEN** o usuário toca no card "GRUPO DO WHATSAPP" na seção `Aplicativo e Comunidade` da aba `Perfil` e o sistema operacional aceita a abertura da URL
- **THEN** o aplicativo dispara o lançamento da URL obtida do serviço de configuração no modo padrão da plataforma (`LaunchMode.platformDefault`) e registra telemetria sem erros
