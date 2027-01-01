// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../i18n/generated/strings.g.dart';
import 'catalogo_idiomas_app.dart';

export 'catalogo_idiomas_app.dart';

/// Gerenciador reativo global do idioma selecionado pelo usuário no Aresta Climb.
///
/// Sincroniza simultaneamente [LocaleSettings] do `slang` (motor `O(1)` de tradução),
/// [notificadorIdioma] (para listeners/ViewModels e reconstrução do `MaterialApp`) e a
/// persistência offline em [SharedPreferences].
class ControladorIdiomaApp {
  /// Chave de armazenamento local em [SharedPreferences].
  static const String chavePreferenciaIdioma = 'idioma_app_selecionado';

  static final ControladorIdiomaApp instancia = ControladorIdiomaApp._interno();

  static bool _datasInicializadas = false;

  ControladorIdiomaApp._interno()
      : notificadorIdioma = ValueNotifier<IdiomaApp>(IdiomaApp.portugues) {
    LocaleSettings.setPluralResolverSync(
      language: 'pt',
      cardinalResolver: (n, {zero, one, two, few, many, other}) => n == 0
          ? (zero ?? other ?? '')
          : (n == 1 ? (one ?? other ?? '') : (other ?? '')),
    );
    notificadorIdioma.addListener(() {
      _sincronizarSlang(notificadorIdioma.value);
    });
  }

  /// Construtor isolado para testes determinísticos de detecção, persistência e reatividade.
  @visibleForTesting
  ControladorIdiomaApp.criarIsolado({
    IdiomaApp idiomaInicial = IdiomaApp.portugues,
  }) : notificadorIdioma = ValueNotifier<IdiomaApp>(idiomaInicial);

  /// Notificador reativo observado pelo `MaterialApp`, telas e ViewModels.
  final ValueNotifier<IdiomaApp> notificadorIdioma;

  bool _possuiPreferenciaExplicita = false;

  /// Idioma atualmente ativo em todo o aplicativo.
  IdiomaApp get idiomaAtual => notificadorIdioma.value;

  /// Garante a inicialização idempotente das tabelas de formatação de data do `intl`.
  static Future<void> garantirFormatacaoDatasInicializada() async {
    if (_datasInicializadas) return;
    await initializeDateFormatting();
    _datasInicializadas = true;
  }

  /// Carrega o idioma inicial no Cold Start seguindo a ordem da PEA-0023 (§3.2):
  /// 1. Preferência persistida em [SharedPreferences] (BCP 47 ou código legado);
  /// 2. Lista ordenada completa [PlatformDispatcher.instance.locales] (ou [localesSistemaInjetados]);
  /// 3. Fallback global [IdiomaApp.ingles] (`en`).
  Future<void> carregarDoDisco({
    SharedPreferences? prefsInjetado,
    List<Locale>? localesSistemaInjetados,
  }) async {
    await garantirFormatacaoDatasInicializada();
    final prefs = prefsInjetado ?? await SharedPreferences.getInstance();
    final codigoSalvo = prefs.getString(chavePreferenciaIdioma);
    _possuiPreferenciaExplicita = IdiomaApp.tentarDeCodigoIso(codigoSalvo) != null;
    final localesSistema =
        localesSistemaInjetados ?? PlatformDispatcher.instance.locales;
    final resolvido = IdiomaApp.resolverParaColdStart(
      codigoPersistido: codigoSalvo,
      localesSistema: localesSistema,
    );
    _aplicarIdiomaEmMemoria(resolvido);
  }

  /// Reage em `O(1)` (sem I/O de disco) às notificações de mudança de locale do SO
  /// (`WidgetsBindingObserver.didChangeLocales`, ex.: Preferência de Idioma por
  /// Aplicativo no Android 13+ com `FlutterEngine` viva em RAM), preservando
  /// eventual preferência manual explícita escolhida dentro do app.
  void sincronizarComLocalesSistema(List<Locale>? localesSistema) {
    if (_possuiPreferenciaExplicita) return;
    final resolvido = IdiomaApp.resolverParaColdStart(
      codigoPersistido: null,
      localesSistema: localesSistema ?? const <Locale>[],
    );
    _aplicarIdiomaEmMemoria(resolvido);
  }

  /// Altera imediatamente o idioma ativo em toda a interface (`slang` + `MaterialApp`)
  /// e persiste a tag BCP 47 localmente em [SharedPreferences].
  Future<void> definirIdioma(
    IdiomaApp novoIdioma, {
    SharedPreferences? prefsInjetado,
  }) async {
    _possuiPreferenciaExplicita = true;
    _aplicarIdiomaEmMemoria(novoIdioma);
    final prefs = prefsInjetado ?? await SharedPreferences.getInstance();
    await prefs.setString(chavePreferenciaIdioma, novoIdioma.codigoBcp47);
  }

  /// Aplica sincronamente [idioma] em memória e no `slang` (sem I/O de disco),
  /// útil em `tearDown` de testes unitários e de widget.
  void definirIdiomaEmMemoria(IdiomaApp idioma) {
    _aplicarIdiomaEmMemoria(idioma);
  }

  /// Restaura sincronamente para Português em `tearDown` de testes sem exigir I/O assíncrono.
  void restaurarPadraoEmMemoria() {
    _possuiPreferenciaExplicita = false;
    _aplicarIdiomaEmMemoria(IdiomaApp.portugues);
  }

  void _sincronizarSlang(IdiomaApp idioma) {
    if (LocaleSettings.currentLocale != idioma.appLocale) {
      LocaleSettings.setLocaleSync(idioma.appLocale);
    }
  }

  void _aplicarIdiomaEmMemoria(IdiomaApp novoIdioma) {
    if (identical(this, instancia)) {
      _sincronizarSlang(novoIdioma);
    }
    if (notificadorIdioma.value != novoIdioma) {
      notificadorIdioma.value = novoIdioma;
    }
  }

  /// Formata uma data ISO (`YYYY-MM-DD`) por extenso no idioma ativo usando `DateFormat.yMMMMd`.
  static String formatarDataExtensoLegal(
    String dataIsoCurta, {
    IdiomaApp? idioma,
  }) {
    final partes = dataIsoCurta.split('-');
    if (partes.length != 3) return dataIsoCurta;
    final ano = int.tryParse(partes[0]);
    final mes = int.tryParse(partes[1]);
    final dia = int.tryParse(partes[2]);
    if (ano == null || mes == null || dia == null || mes < 1 || mes > 12 || dia < 1 || dia > 31) {
      return dataIsoCurta;
    }
    final alvo = idioma ?? instancia.idiomaAtual;
    final data = DateTime(ano, mes, dia);
    return DateFormat.yMMMMd(alvo.locale.toLanguageTag()).format(data);
  }
}

/// Extensões reativas sobre [BuildContext] integradas ao [TranslationProvider] do `slang`.
extension ExtensaoTraducaoContexto on BuildContext {
  /// Obtém a árvore tipada de traduções [Translations] do `slang`, inscrevendo este
  /// [BuildContext] em [TranslationProvider] quando presente na árvore e recorrendo a
  /// [LocaleSettings.instance.currentTranslations] em testes isolados de widgets.
  Translations get textos {
    final herdado = dependOnInheritedWidgetOfExactType<
        InheritedLocaleData<AppLocale, Translations>>();
    return herdado?.translations ?? LocaleSettings.instance.currentTranslations;
  }

  /// Idioma atualmente ativo observado reativamente neste [BuildContext].
  IdiomaApp get idiomaApp {
    final herdado = dependOnInheritedWidgetOfExactType<
        InheritedLocaleData<AppLocale, Translations>>();
    final tag = herdado?.locale.flutterLocale.toLanguageTag() ??
        ControladorIdiomaApp.instancia.idiomaAtual.codigoBcp47;
    return IdiomaApp.tentarDeCodigoIso(tag) ?? IdiomaApp.portugues;
  }
}
