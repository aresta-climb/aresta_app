# caderneta-filtros-busca-e-exportacao-csv Specification

## Purpose

Define o contrato comportamental de busca textual sem diacríticos, filtros combináveis (Pico, Estilo, Modalidade e Ano) com recálculo sincronizado dos cartões de resumo e da Pirâmide de Graus, e exportação pessoal 100% offline em CSV com identificadores canônicos e blindagem contra injeção de fórmulas na Caderneta do escalador.

## Requirements

### Requirement: Busca Textual Sem Diacríticos na Caderneta
O sistema DEVE (MUST) disponibilizar na tela da Caderneta um campo de busca textual 100% offline que filtre ascensões e tentativas ignorando diferenças entre maiúsculas/minúsculas e diacríticos, exigindo que todos os termos separados por espaço apareçam no nome da via, no nome do pico, no nome do setor ou nas notas privadas do registro.

#### Scenario: Busca sem acento encontra pico e nota privada acentuados
- **WHEN** o escalador digita `"cipo calcanhar"` no campo de busca da Caderneta estando sem conexão de rede
- **THEN** a Caderneta exibe apenas os registros pertencentes ao pico `"Serra do Cipó"` cujas notas privadas ou nomes contenham `"calcanhar"`, ignorando maiúsculas e acentos.

#### Scenario: Limpeza do texto de busca restaura todos os registros
- **WHEN** o escalador toca no botão de limpar o campo de busca (sem outros filtros ativos)
- **THEN** a Caderneta volta a exibir imediatamente 100% dos registros do histórico.

### Requirement: Filtros Combináveis por Pico, Estilo, Modalidade e Ano
O sistema DEVE (MUST) permitir filtrar a Caderneta combinando interseções (`AND` entre dimensões, `OR` dentro de múltiplos estilos ou modalidades) por **Pico**, **Estilo de ascensão**, **Modalidade** e **Ano**, listando nos seletores de Pico e Ano exclusivamente picos e anos existentes no histórico real do escalador, sem inventar opções vazias.

#### Scenario: Combinação de filtros de Ano e Estilo
- **WHEN** o escalador possui registros em `2025` e `2026` e seleciona o ano `2026` junto aos estilos *À Vista* e *Flash*
- **THEN** os seletores exibem apenas `2026` e `2025` como anos disponíveis, e a Caderneta restringe os resultados aos registros de `2026` cujo estilo seja *À Vista* ou *Flash*.

#### Scenario: Reinício limpo dos filtros ao reabrir a Caderneta
- **WHEN** o escalador sai da tela da Caderneta e a abre novamente pela navegação do aplicativo
- **THEN** todos os filtros e o campo de busca iniciam limpos, exibindo o histórico vitalício completo.

### Requirement: Recálculo Sincronizado do Resumo e da Pirâmide de Graus
Sempre que qualquer busca ou filtro estiver ativo na Caderneta, o sistema DEVE (MUST) recalcular atomicamente tanto a lista cronológica quanto os cartões de resumo estatístico e a Pirâmide de Graus (vias e boulders) sobre o subconjunto filtrado, exibindo um indicador *"Mostrando X de Y registros"* com ação *"Limpar filtros"* e mantendo a seção *"Meus Alertas"* inalterada.

#### Scenario: Filtro ativo recalcula pirâmide e preserva Meus Alertas
- **WHEN** o escalador com 10 registros totais (sendo 3 em `2026`) e 2 alertas ativos em *"Meus Alertas"* aplica o filtro de ano `2026`
- **THEN** os cartões do topo, a Pirâmide de Graus e a lista inferior passam a refletir exclusivamente os 3 registros de `2026`, o banner exibe `"3"` de `"10"` com botão *"Limpar filtros"*, e *"Meus Alertas"* continua exibindo os 2 alertas ativos.

#### Scenario: Filtro sem correspondências exibe estado vazio reversível
- **WHEN** a combinação de busca e filtros não corresponde a nenhum registro da caderneta
- **THEN** os cartões de resumo e a Pirâmide de Graus exibem estado zerado limpo e a lista apresenta mensagem orientando limpar os filtros, mantendo os controles visíveis.

### Requirement: Exportação Pessoal Offline em CSV com Identificadores Canônicos
O sistema DEVE (MUST) permitir exportar a Caderneta 100% offline em arquivo CSV (`UTF-8` com BOM `0xEF 0xBB 0xBF`, separador `,` e quebras `\r\n` RFC 4180) contendo as 12 colunas (`data_ascensao`, `pico`, `setor`, `via`, `grau_oficial`, `modalidade`, `estilo`, `tentativas`, `grau_sugerido`, `notas_privadas`, `escalada_uid` e `croqui_uid`), entregando o arquivo ao menu nativo de compartilhamento do sistema operacional.

#### Scenario: Exportação completa sem filtro ativo inclui UIDs e preserva campos ausentes vazios
- **WHEN** o escalador toca em exportar CSV sem filtros ativos possuindo uma cadena sem `grauSugerido` e sem nota privada em uma via vinculada a um croqui do catálogo local
- **THEN** o sistema gera `aresta_caderneta_AAAA-MM-DD.csv` com BOM UTF-8, preenche `escalada_uid` e `croqui_uid` com os NanoIDs canônicos de 14 caracteres, deixa `grau_sugerido` e `notas_privadas` vazios (nunca `"0"`) e aciona o compartilhamento nativo com `mimeType: 'text/csv'`.

#### Scenario: Escolha entre exportar tudo ou apenas o recorte filtrado
- **WHEN** o escalador toca em exportar CSV enquanto um filtro está ativo na Caderneta
- **THEN** o sistema pergunta se deseja exportar **toda a caderneta** ou **apenas o filtro atual**, gerando o CSV correspondente à opção escolhida.

### Requirement: Blindagem Contra Injeção de Fórmulas e Observabilidade na Exportação CSV
O gerador CSV DEVE (MUST) neutralizar células textuais livres iniciadas por `=`, `+`, `-`, `@`, `\t` ou `\r` prefixando apóstrofo simples `'` dentro de aspas RFC 4180, limpar exportações temporárias anteriores e reportar falhas inesperadas de I/O ou compartilhamento ao Sentry com `StackTrace` completo, exibindo feedback explícito ao usuário.

#### Scenario: Nota privada iniciada por hífen ou sinal de igual é neutralizada
- **WHEN** uma ascensão possui nota privada `"- usar calcanhar no 3º grampo"` ou `"=HYPERLINK(\"http://x\")"` e o escalador exporta o CSV
- **THEN** a célula correspondente no CSV é gravada entre aspas com prefixo `'` (`"'- usar calcanhar no 3º grampo"`), impedindo erro `#NOME?` ou execução de fórmula no Excel e no Google Planilhas.

#### Scenario: Falha no compartilhamento ou escrita reporta ao Sentry sem degradação silenciosa
- **WHEN** ocorre uma falha de sistema de arquivos ou da plataforma nativa ao exportar o CSV
- **THEN** o sistema registra o erro com `StackTrace` no logger de observabilidade (Sentry) e exibe um aviso de falha na interface.
