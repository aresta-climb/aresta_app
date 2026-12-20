## Context

Quando o catálogo passou a conter `15+` picos na Região Metropolitana de Belo Horizonte, a consulta `ArvoreKdNosEstrada.buscarMaisProximos(limite: 6, raioMaximoMetros: 25000)` passou a preencher `5` das `6` vagas com nós locais de Anel 1/2 (`< 4,3 km`), privando todos os picos do Anel 3 (`60–200 km`) de avaliarem nós na direção favorável de saída da cidade (e arriscando fazê-los perder completamente a estimativa de tempo caso haja 6 nós de Anel 1 em volta do usuário). Por outro lado, remover o limite de `6` vizinhos por pico permitiria que picos locais de Anel 1/2 "saltassem" `25 km` em linha reta por cima de serras quando a estrada real é mais lenta que o fator de acesso.

## Goals / Non-Goals

**Goals:**
- Garantir que picos do Anel 3 nunca sejam expulsos por nós densos de Anel 1/2 de outros picos próximos ao usuário.
- Preservar o teto de `6` vizinhos mais próximos **por pico**, evitando atalhos geodésicos de `25 km` sobre barreiras geográficas para picos que já possuem nós locais próximos.
- Manter o orçamento de meio frame da UI (`< 0.1 ms` para ~50–100 nós num raio de `25 km`).

**Non-Goals:**
- Alterar o schema do banco `catalogo.db` ou o raio máximo de `25 km`.

## Decisions

### 1. `ArvoreKdNosEstrada.buscarNoRaio` + Limite `quantidadeVizinhos = 6` por Pico
- Em `ArvoreKdNosEstrada`, `buscarNoRaio({required double latitude, required double longitude, double raioMaximoMetros = 25000.0})` percorre a KD-Tree podando subárvores cuja distância ao plano exceda `raioMaximoMetros`, coletando todos os nós dentro do raio e ordenando-os por distância crescente ao usuário.
- `CalculadoraDistanciaEstrada.buscarNosProximos` delega para `buscarNoRaio`, permitindo reutilizar a mesma lista ordenada na avaliação em lote de todos os picos.
- Em `CalculadoraDistanciaEstrada.calcularEstimativaViagem`, um contador `nosAvaliadosDoCroqui` limita a avaliação a no máximo `quantidadeVizinhos = 6` nós pertencentes a `identificadorCroqui`, encerrando o laço (`break`) assim que os 6 nós mais próximos daquele pico são avaliados.

## Risks / Trade-offs

- **[Risco] Regiões com muitos picos locais aumentarem `M` dentro do raio de `25 km`** → **Mitigação**: Como a grade global `0.02°`/`0.06°`/`0.18°` deduplica nós entre picos (reuso de 93%–100%), o número máximo teórico de nós únicos num círculo de `25 km` com sobreposição completa de Anel 1 é limitado pela própria grade, mantendo a consulta abaixo de `1 ms`.
