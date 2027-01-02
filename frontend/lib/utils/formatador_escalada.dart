// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import '../aresta_api/proto/generated/croqui.pb.dart';
import '../i18n/generated/strings.g.dart';

/// Extrai o nome legível de uma [Escalada] Protobuf de acordo com a modalidade ativa.
///
/// Mantém esta regra de domínio desacoplada da camada de apresentação (`view/`) para
/// que serviços, compiladores de estatísticas e a árvore de navegação possam consultá-la
/// sem violar o fluxo unidirecional de dependências da Clean Architecture.
String obterNomeEscalada(Escalada escalada, {String padrao = 'Sem Nome'}) {
  switch (escalada.whichTipo()) {
    case Escalada_Tipo.viaEsportiva:
      return escalada.viaEsportiva.nome;
    case Escalada_Tipo.viaMovel:
      return escalada.viaMovel.nome;
    case Escalada_Tipo.boulder:
      return escalada.boulder.nome;
    case Escalada_Tipo.viaMultiplasEnfiadas:
      return escalada.viaMultiplasEnfiadas.nome;
    case Escalada_Tipo.highline:
      return escalada.highline.nome;
    case Escalada_Tipo.notSet:
      return padrao == 'Sem Nome' ? t.comum.semNome : padrao;
  }
}

/// Formata o identificador textual de um enum Protobuf de dificuldade (ex.: `BR_4`, `BR_6SUP`,
/// `BR_7A_BARRA_7B`, `V4`) para notação esportiva brasileira legível (`4º`, `6ºsup`, `7a/7b`, `v4`).
///
/// Retorna string vazia quando o grau não foi informado ou é `INDEFINIDO`.
String formatarTextoGrau(String nomeEnumGrau) {
  if (nomeEnumGrau.isEmpty || nomeEnumGrau.toUpperCase().contains('INDEFINIDO')) {
    return '';
  }
  final textoNormalizado = nomeEnumGrau
      .replaceAll('BR_', '')
      .replaceAll('_BARRA_', '/')
      .replaceAll('_', ' ')
      .toLowerCase();

  return textoNormalizado.replaceAllMapped(RegExp(r'\b([1-9])\s?(sup)?\b'), (match) {
    final numero = match.group(1) ?? '';
    final sufixoSuperior = match.group(2) != null ? 'sup' : '';
    return '$numeroº$sufixoSuperior';
  });
}

/// Extrai e formata a graduação esportiva oficial de uma [Escalada] Protobuf.
///
/// Retorna string vazia para modalidades sem graduação esportiva (como highline) ou indefinidas.
String obterTextoGrauEscalada(Escalada escalada) {
  switch (escalada.whichTipo()) {
    case Escalada_Tipo.viaEsportiva:
      return formatarTextoGrau(escalada.viaEsportiva.dificuldade.name);
    case Escalada_Tipo.viaMovel:
      return formatarTextoGrau(escalada.viaMovel.dificuldade.name);
    case Escalada_Tipo.boulder:
      return formatarTextoGrau(escalada.boulder.dificuldade.name);
    case Escalada_Tipo.viaMultiplasEnfiadas:
      return formatarTextoGrau(escalada.viaMultiplasEnfiadas.dificuldadeMaxima.name);
    case Escalada_Tipo.highline:
    case Escalada_Tipo.notSet:
      return '';
  }
}

/// Retorna o código inteiro oficial do enum Protobuf de dificuldade da [escalada]
/// (`GrauVia_GrauVia.value` ou `GrauBoulder_GrauBoulder.value`), ou `null` quando
/// a modalidade não possui grau esportivo ou quando o grau é `INDEFINIDO`/`PROJETO`.
int? obterCodigoGrauOficial(Escalada escalada) {
  switch (escalada.whichTipo()) {
    case Escalada_Tipo.viaEsportiva:
      final grau = escalada.viaEsportiva.dificuldade;
      return grau.value >= 2 ? grau.value : null;
    case Escalada_Tipo.viaMovel:
      final grau = escalada.viaMovel.dificuldade;
      return grau.value >= 2 ? grau.value : null;
    case Escalada_Tipo.viaMultiplasEnfiadas:
      final grau = escalada.viaMultiplasEnfiadas.dificuldadeMaxima;
      return grau.value >= 2 ? grau.value : null;
    case Escalada_Tipo.boulder:
      final grau = escalada.boulder.dificuldade;
      return (grau != GrauBoulder_GrauBoulder.INDEFINIDO &&
              grau != GrauBoulder_GrauBoulder.PROJETO)
          ? grau.value
          : null;
    case Escalada_Tipo.highline:
    case Escalada_Tipo.notSet:
      return null;
  }
}

/// Normaliza strings brutas de graduação vindas do catálogo SQLite ou de Protobufs
/// para os rótulos canônicos esperados pela pirâmide esportiva (ex.: `'6sup'` -> `'6ºsup'`,
/// `'5'` -> `'5º'`, `'v4'` -> `'V4'`), descartando metragens de `'highline'`.
String? normalizarGrauEscalada(
  String? grauBruto, {
  String? tipoEscalada,
}) {
  if (tipoEscalada == 'highline' || grauBruto == null) {
    return null;
  }
  final texto = grauBruto.trim();
  if (texto.isEmpty) {
    return null;
  }

  final ehBoulder =
      tipoEscalada == 'boulder' ||
      RegExp(r'^[vV]([bB]|\d+)').hasMatch(texto);
  if (ehBoulder) {
    return texto.toUpperCase();
  }

  return texto
      .split('/')
      .map((parte) {
        final limpa = parte.trim();
        final match = RegExp(
          r'^([1-9])\s*(sup)?$',
          caseSensitive: false,
        ).firstMatch(limpa);
        if (match != null) {
          final numero = match.group(1)!;
          final sufixo = match.group(2) != null ? 'sup' : '';
          return '$numeroº$sufixo';
        }
        return limpa;
      })
      .join('/');
}

/// Percorre de forma preguiçosa todas as [Escalada]s contidas nos setores diretos
/// e grupos aninhados de um [Croqui].
Iterable<Escalada> iterarEscaladasDoCroqui(Croqui croqui) sync* {
  for (final pico in croqui.picos) {
    for (final item in pico.setoresOuGrupos) {
      if (item.hasSetor()) {
        yield* item.setor.conteudo.escaladas;
      } else if (item.hasGrupo()) {
        for (final arquivoSetor in item.grupo.conteudo.setores) {
          yield* arquivoSetor.conteudo.escaladas;
        }
      }
    }
  }
}

/// Metadados estruturais de localização de uma [Escalada] dentro de um [Croqui].
///
/// Permite que serviços de catálogo e a árvore de navegação resolvam de forma pura
/// e síncrona o contexto hierárquico (`idCroqui`, `setorNome`, `grupoNome`) de uma
/// via a partir de seu identificador único (`uid`).
class LocalizacaoEscaladaCroqui {
  /// Identificador de rota do croqui (`croqui.id` ou fallback para `croqui.uid`).
  final String idCroqui;

  /// Identificador único estável do croqui (`croqui.uid` ou fallback para `croqui.id`).
  final String croquiUid;

  /// Nome legível da via ou bloco resolvido pela modalidade.
  final String escaladaNome;

  /// Nome legível do pico hospedeiro (`Pico.nome`, com fallback em `Croqui.nome`).
  final String? picoNome;

  /// Nome do setor imediato ao qual a escalada pertence.
  final String? setorNome;

  /// Nome do grupo pai caso o setor esteja aninhado em um [Grupo].
  final String? grupoNome;

  /// Instância Protobuf da [Escalada] localizada.
  final Escalada escalada;

  const LocalizacaoEscaladaCroqui({
    required this.idCroqui,
    required this.croquiUid,
    required this.escaladaNome,
    this.picoNome,
    required this.setorNome,
    required this.grupoNome,
    required this.escalada,
  });
}

/// Busca uma [Escalada] pelo seu [escaladaUid] em uma coleção de [croquis],
/// retornando sua [LocalizacaoEscaladaCroqui] completa ou `null` se ausente.
LocalizacaoEscaladaCroqui? localizarEscaladaPorUidEmCroquis(
  String escaladaUid,
  Iterable<Croqui> croquis,
) {
  if (escaladaUid.isEmpty) return null;

  for (final croqui in croquis) {
    final idCroqui = croqui.id.isNotEmpty ? croqui.id : croqui.uid;
    final croquiUid = croqui.uid.isNotEmpty ? croqui.uid : croqui.id;
    final nomeCroquiLimpo = croqui.nome.trim();

    for (final pico in croqui.picos) {
      final nomePicoLimpo = pico.nome.trim();
      final picoNome = nomePicoLimpo.isNotEmpty
          ? nomePicoLimpo
          : (nomeCroquiLimpo.isNotEmpty ? nomeCroquiLimpo : null);
      for (final item in pico.setoresOuGrupos) {
        if (item.hasSetor()) {
          final setor = item.setor.conteudo;
          for (final escalada in setor.escaladas) {
            if (escalada.uid == escaladaUid) {
              return LocalizacaoEscaladaCroqui(
                idCroqui: idCroqui,
                croquiUid: croquiUid,
                escaladaNome: obterNomeEscalada(escalada, padrao: ''),
                picoNome: picoNome,
                setorNome: setor.nome,
                grupoNome: null,
                escalada: escalada,
              );
            }
          }
        } else if (item.hasGrupo()) {
          final grupo = item.grupo.conteudo;
          for (final arquivoSetor in grupo.setores) {
            final setor = arquivoSetor.conteudo;
            for (final escalada in setor.escaladas) {
              if (escalada.uid == escaladaUid) {
                return LocalizacaoEscaladaCroqui(
                  idCroqui: idCroqui,
                  croquiUid: croquiUid,
                  escaladaNome: obterNomeEscalada(escalada, padrao: ''),
                  picoNome: picoNome,
                  setorNome: setor.nome,
                  grupoNome: grupo.nome,
                  escalada: escalada,
                );
              }
            }
          }
        }
      }
    }
  }
  return null;
}

/// Calcula um peso inteiro monotônico para ordenação numérica de graus brasileiros e escala V.
int calcularPesoOrdenacaoGrau(String nomeGrau) {
  if (nomeGrau.contains('INDEFINIDO')) return 9998;
  if (nomeGrau.contains('PROJETO')) return 9999;

  final limpo = nomeGrau.replaceAll('BR_', '').replaceAll('V', '');
  final partes = limpo.split('_BARRA_');
  final primeiro = partes[0];

  if (primeiro == 'B') {
    return 10 + (partes.length > 1 ? 2 : 0);
  }

  final numero =
      int.tryParse(primeiro.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
  var pesoLetra = 0;
  if (primeiro.endsWith('A')) {
    pesoLetra = 10;
  } else if (primeiro.endsWith('B')) {
    pesoLetra = 20;
  } else if (primeiro.endsWith('C')) {
    pesoLetra = 30;
  } else if (primeiro.endsWith('SUP')) {
    pesoLetra = 5;
  }

  final pesoBarra = partes.length > 1 ? 2 : 0;
  return (numero + 1) * 100 + pesoLetra + pesoBarra;
}

/// Retorna um valor numérico representando a dificuldade da [escalada] para ordenação em listas.
int obterValorOrdenacaoGrau(Escalada escalada) {
  switch (escalada.whichTipo()) {
    case Escalada_Tipo.viaEsportiva:
      return calcularPesoOrdenacaoGrau(escalada.viaEsportiva.dificuldade.name);
    case Escalada_Tipo.viaMovel:
      return calcularPesoOrdenacaoGrau(escalada.viaMovel.dificuldade.name);
    case Escalada_Tipo.boulder:
      return calcularPesoOrdenacaoGrau(escalada.boulder.dificuldade.name);
    case Escalada_Tipo.viaMultiplasEnfiadas:
      return calcularPesoOrdenacaoGrau(
        escalada.viaMultiplasEnfiadas.dificuldadeMaxima.name,
      );
    default:
      return 9998;
  }
}

/// Retorna a string formatada de proteções na notação `X+Y` (`<intermediárias>+<parada>`).
String obterTextoProtecoesEscalada(Escalada escalada) {
  var intermediarias = 0;
  var parada = 0;

  switch (escalada.whichTipo()) {
    case Escalada_Tipo.viaEsportiva:
      intermediarias = escalada.viaEsportiva.quantidadeProtecoesIntermediarias;
      parada = escalada.viaEsportiva.quantidadeProtecoesParada;
    case Escalada_Tipo.viaMovel:
      intermediarias = escalada.viaMovel.quantidadeProtecoesIntermediarias;
      parada = escalada.viaMovel.quantidadeProtecoesParada;
    case Escalada_Tipo.viaMultiplasEnfiadas:
      intermediarias =
          escalada.viaMultiplasEnfiadas.quantidadeCosturasIntermediarias;
      parada = escalada.viaMultiplasEnfiadas.quantidadeEquipamentosParada;
    default:
      return '';
  }

  if (intermediarias > 0 || parada > 0) {
    return '$intermediarias+$parada';
  }
  return '';
}

/// Retorna a soma de proteções fixas intermediárias e de parada para ordenação.
int obterTotalProtecoesOrdenacao(Escalada escalada) {
  switch (escalada.whichTipo()) {
    case Escalada_Tipo.viaEsportiva:
      return escalada.viaEsportiva.quantidadeProtecoesIntermediarias +
          escalada.viaEsportiva.quantidadeProtecoesParada;
    case Escalada_Tipo.viaMovel:
      return escalada.viaMovel.quantidadeProtecoesIntermediarias +
          escalada.viaMovel.quantidadeProtecoesParada;
    default:
      return 0;
  }
}

/// Alias compatível para extração do nome legível da [escalada].
String getEscaladaNome(Escalada escalada) => obterNomeEscalada(escalada);

/// Alias compatível para formatação de proteções `X+Y` da [escalada].
String getProtecoesString(Escalada escalada) =>
    obterTextoProtecoesEscalada(escalada);

/// Alias compatível para formatação do grau oficial da [escalada].
String getGrauString(Escalada escalada) => obterTextoGrauEscalada(escalada);

/// Alias compatível para formatação textual de enums de dificuldade (`BR_4`, `V4`).
String formatGradeString(String name) => formatarTextoGrau(name);

/// Alias compatível para peso numérico de ordenação de dificuldade.
int getGradeSortWeight(String gradeName) =>
    calcularPesoOrdenacaoGrau(gradeName);

/// Alias compatível para valor de ordenação de dificuldade de uma [escalada].
int getGrauValue(Escalada escalada) => obterValorOrdenacaoGrau(escalada);

/// Alias compatível para contagem total de proteções de uma [escalada].
int getProtecoesValue(Escalada escalada) =>
    obterTotalProtecoesOrdenacao(escalada);
