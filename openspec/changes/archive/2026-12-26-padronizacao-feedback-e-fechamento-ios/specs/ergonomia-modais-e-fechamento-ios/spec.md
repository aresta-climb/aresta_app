# ergonomia-modais-e-fechamento-ios Specification

## Purpose

Garante saída explícita, acessível com uma só mão e independente de botão físico do sistema operacional em todos os painéis deslizantes do aplicativo, aliada ao recolhimento ergonômico do teclado virtual no iOS sem perda de rascunho e à auditoria arquitetural contínua em integração contínua.

## ADDED Requirements

### Requirement: Cabeçalho Fixo com Controle Explícito de Fechamento em Painéis Modais
Todo painel modal deslizante do aplicativo — tanto painéis imperativos quanto páginas modais declarativas da árvore — DEVE (MUST) apresentar um controle explícito e visível de voltar ou fechar com área mínima de toque de 48 por 48 pontos lógicos e dica localizada, posicionado fora da área interna de rolagem para permanecer acessível mesmo com conteúdo extenso ou teclado virtual aberto.

#### Scenario: Fechamento de formulário modal com teclado aberto no iOS
- **WHEN** o usuário abre o formulário de registro de ascensão, reporte/edição de alerta, edição de comentário, seleção de clube ou filtros e o teclado virtual sobe ocupando parte da tela
- **THEN** o cabeçalho superior com o botão explícito de voltar/fechar permanece fixo e visível acima da área rolável
- **AND** tocar nesse botão encerra apenas o painel modal ativo preservando intacta a página subjacente na árvore de navegação.

#### Scenario: Fechamento explícito em modais textuais da árvore, informativos e de leitura
- **WHEN** o usuário abre um modal textual da árvore declarativa (regras, avisos ou como chegar), inspeção de alerta de segurança, dados e privacidade, documento legal, resumo de pico no mapa ou guardião de saída em um dispositivo iOS
- **THEN** o painel exibe um controle explícito de fechamento fixo no topo imediatamente acessível sem exigir rolagem até o final do documento.

### Requirement: Recolhimento Natural do Teclado Virtual ao Tocar Fora dos Campos Editáveis
Todos os campos de entrada de texto do aplicativo DEVEM (MUST) recolher o foco do teclado virtual quando o usuário tocar em uma área livre fora dos campos editáveis, preservando integralmente o texto já digitado e sem bloquear gestos verticais de rolagem do formulário.

#### Scenario: Toque fora do campo de texto recolhe teclado preservando rascunho
- **WHEN** o usuário digita em qualquer campo editável de formulário, busca, autenticação ou feedback e toca em uma área livre fora do campo de texto
- **THEN** o teclado virtual perde o foco imediatamente
- **AND** todo o conteúdo digitado permanece preenchido no campo correspondente.

### Requirement: Auditoria Arquitetural por Invocação de Painéis Deslizantes
A suíte de testes arquiteturais em integração contínua DEVE (MUST) inspecionar cada invocação individual de abertura de painel modal inferior e cada construtor de página modal deslizante da árvore, exigindo empilhamento no navegador raiz e controle explícito de fechamento no topo sem aceitar fechamentos genéricos de botões de submissão.

#### Scenario: Novo painel modal criado sem navegador raiz ou sem controle explícito de saída
- **WHEN** um módulo de produção adiciona uma chamada de painel modal inferior sem navegador raiz ou sem cabeçalho/botão explícito de fechamento (mesmo em arquivo que já contenha outro modal válido)
- **THEN** a verificação arquitetural falha identificando a invocação infratora para impedir bloqueio de navegação no iOS.
