///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import
// dart format off

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:slang/generated.dart';
import 'strings.g.dart';

// Path: <root>
class TranslationsDe extends Translations with BaseTranslations<AppLocale, Translations> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	TranslationsDe({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.de,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <de>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	/// Access flat map
	@override dynamic operator[](String key) => _meta.getTranslation(key) ?? super[key];

	late final TranslationsDe _root = this; // ignore: unused_field

	@override 
	TranslationsDe $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => TranslationsDe(meta: meta ?? this.$meta);

	// Translations
	@override late final _Translations$alerta$de alerta = _Translations$alerta$de._(_root);
	@override late final _Translations$auth$de auth = _Translations$auth$de._(_root);
	@override late final _Translations$caderneta$de caderneta = _Translations$caderneta$de._(_root);
	@override late final _Translations$clima$de clima = _Translations$clima$de._(_root);
	@override late final _Translations$compartilhamento$de compartilhamento = _Translations$compartilhamento$de._(_root);
	@override late final _Translations$comum$de comum = _Translations$comum$de._(_root);
	@override late final _Translations$comunidade$de comunidade = _Translations$comunidade$de._(_root);
	@override late final _Translations$configuracoes$de configuracoes = _Translations$configuracoes$de._(_root);
	@override late final _Translations$explorar$de explorar = _Translations$explorar$de._(_root);
	@override late final _Translations$feedback$de feedback = _Translations$feedback$de._(_root);
	@override late final _Translations$home$de home = _Translations$home$de._(_root);
	@override late final _Translations$legal$de legal = _Translations$legal$de._(_root);
	@override late final _Translations$meus_croquis$de meus_croquis = _Translations$meus_croquis$de._(_root);
	@override late final _Translations$modalidades$de modalidades = _Translations$modalidades$de._(_root);
	@override late final _Translations$navegacao$de navegacao = _Translations$navegacao$de._(_root);
	@override late final _Translations$perfil$de perfil = _Translations$perfil$de._(_root);
	@override late final _Translations$pico$de pico = _Translations$pico$de._(_root);
	@override late final _Translations$sistema$de sistema = _Translations$sistema$de._(_root);
	@override late final _Translations$traducao_croqui$de traducao_croqui = _Translations$traducao_croqui$de._(_root);
	@override late final _Translations$via$de via = _Translations$via$de._(_root);
}

// Path: alerta
class _Translations$alerta$de extends Translations$alerta$pt_BR {
	_Translations$alerta$de._(TranslationsDe root) : this._root = root, super.internal(root);

	final TranslationsDe _root; // ignore: unused_field

	// Translations
	@override String prefixoSemantics({required Object rotulo}) => 'Warnung: ${rotulo}';
	@override String get faunaTitulo => 'Wildtiere';
	@override String get faunaDesc => 'Bienen, Wespen, Schlangen, brütende Vögel oder andere Tiere in der Wand.';
	@override String get rochaInstavelTitulo => 'Loser Fels / Griffausbruch';
	@override String get rochaInstavelDesc => 'Loser Block, hohle Schuppe oder ausbruchsgefährdeter Griff.';
	@override String get protecaoPrecariaTitulo => 'Fragwürdige Sicherung';
	@override String get protecaoPrecariaDesc => 'Lockere Lasche, starke Korrosion oder beschädigter Umlenker.';
	@override String get exposicaoTitulo => 'Hohe Exposition (E4+)';
	@override String get exposicaoDesc => 'Weiter Hakenabstand (E4+), Bodensturzgefahr oder ernste Passage.';
	@override String get criadoPorVoce => 'VON DIR GEMELDET';
	@override String get confirmadoMaisUm => 'BESTÄTIGT (+1)';
	@override String reportadoPorEm({required Object autor, required Object data, required Object n}) => 'Gemeldet von ${autor} am ${data} • ${n}x bestätigt';
	@override String get entreParaConfirmar => 'Melde dich im Profil an, um diese Warnung zu bestätigen oder zu ändern.';
	@override String get aindaEstaLa => 'Noch aktuell?';
	@override String get naoJaResolveu => 'Nein, behoben';
	@override String get reportadoPorVoceCheck => '✓ Von dir gemeldet';
	@override String get confirmadoPorVoceCheck => '✓ Von dir bestätigt';
	@override String get simAindaEstaLa => 'Ja, noch aktuell';
	@override String get editarBtn => 'Warnung bearbeiten';
	@override String get excluirBtn => 'Warnung löschen';
	@override String get resolvidoToast => 'Warnung als behoben markiert.';
	@override String resolvidoNaViaToast({required Object nome}) => 'Warnung in ${nome} als behoben markiert.';
	@override String get atualizadoToast => 'Warnung aktualisiert!';
	@override String get falhaAtualizarToast => 'Warnung konnte nicht aktualisiert werden.';
	@override String get excluidoToast => 'Warnung gelöscht.';
	@override String get editarModalTitulo => 'Routenwarnung bearbeiten';
	@override String get reportarModalTitulo => 'Routenwarnung melden';
	@override String get editarModalSub => 'Aktualisiere Kategorie oder Details dieser Sicherheitswarnung.';
	@override String get reportarModalSub => 'Warne andere Kletterer vor akuten Gefahren in dieser Linie.';
	@override String get detalheLabel => 'Kurzer Hinweis (optional)';
	@override String get detalheHint => 'z. B. Bienennest am 3. Bohrhaken';
	@override String get enviarBtn => 'Warnung senden';
	@override String get excluirModalTitulo => 'Warnung löschen?';
	@override String get excluirModalCorpo => 'Diese Sicherheitswarnung wird dauerhaft von der Route entfernt.';
	@override String get resolvidoStatus => 'Behoben';
	@override String get marcarResolvido => 'Als behoben markieren';
	@override String ativoConfirmacoes({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(n,
		one: 'Aktiv • 1 Bestätigung',
		other: 'Aktiv • ${n} Bestätigungen',
	);
}

// Path: auth
class _Translations$auth$de extends Translations$auth$pt_BR {
	_Translations$auth$de._(TranslationsDe root) : this._root = root, super.internal(root);

	final TranslationsDe _root; // ignore: unused_field

	// Translations
	@override String get entrarTitulo => 'Anmelden';
	@override String get entrarSubtitulo => 'Melde dich passwortlos per Konto oder 6-stelligem E-Mail-Code an, um dein Tourenbuch zu synchronisieren.';
	@override String get continuarGoogle => 'Weiter mit Google';
	@override String get continuarApple => 'Weiter mit Apple';
	@override String get continuarEmail => 'Weiter mit E-Mail';
	@override String get voltarOpcoesLogin => 'Andere Anmeldeoptionen';
	@override String get emailLabel => 'E-Mail';
	@override String aguardeSegundos({required Object s}) => 'Warte ${s}s';
	@override String get receberCodigoEmail => 'Code per E-Mail senden';
	@override String get codigo6DigitosLabel => 'Zugangscode';
	@override String get confirmarCodigo => 'Code bestätigen';
	@override String reenviarComSegundos({required Object s}) => 'Erneut senden (${s}s)';
	@override String get reenviarCodigo => 'Code erneut senden';
	@override String get usarOutroEmail => 'Andere E-Mail verwenden';
	@override String limiteTemporario({required Object s}) => 'Zeitlimit erreicht. Bitte warte ${s}s für einen neuen Code.';
	@override String codigoEnviadoPara({required Object email}) => 'Wir haben einen Zugangscode an ${email} gesendet. Prüfe Posteingang und Spam.';
	@override String get erroEnviarCodigo => 'Zugangscode konnte nicht gesendet werden. Bitte erneut versuchen.';
	@override String get erroValidarCodigo => 'Zugangscode konnte nicht geprüft werden. Bitte erneut versuchen.';
	@override String get erroGoogle => 'Google-Anmeldung fehlgeschlagen. Bitte erneut versuchen.';
	@override String get semContaGoogleDispositivo => 'Kein Google-Konto auf diesem Gerät gefunden. Füge in den Geräteeinstellungen ein Google-Konto hinzu oder melde dich per E-Mail-Code an.';
	@override String get erroApple => 'Apple-Anmeldung fehlgeschlagen. Bitte erneut versuchen.';
	@override String get semConexao => 'Keine Internetverbindung. Prüfe deinen Empfang und versuche es erneut.';
	@override String get srvChaveInvalida => 'Ungültiger Serverschlüssel. Bitte erneut versuchen.';
	@override String get srvCodigoExpirado => 'Der Zugangscode ist abgelaufen oder ungültig.';
	@override String get srvEmailInvalido => 'Bitte gib eine gültige E-Mail-Adresse ein.';
	@override String get srvProvedorDesabilitado => 'Anmeldeanbieter ist auf dem Server deaktiviert.';
	@override String get srvCredencialInvalida => 'Anmeldedaten konnten nicht bestätigt werden.';
	@override String get srvLimiteEnvio => 'Sendelimit erreicht. Bitte kurz warten und erneut versuchen.';
	@override String get srvSessaoExpirada => 'Deine Sitzung ist abgelaufen. Bitte neu anmelden.';
	@override String get srvContaSuspensa => 'Dieses Konto wurde gesperrt oder deaktiviert.';
	@override String get srvCancelado => 'Anmeldung abgebrochen.';
	@override String get validacaoCodigo6Digitos => 'Gib den per E-Mail gesendeten 6- bis 8-stelligen Zahlencode ein.';
	@override String get servicoIndisponivel => 'Authentifizierungsdienst ist derzeit nicht verfügbar.';
	@override String srvCooldownApos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(n,
		one: 'Aus Sicherheitsgründen kannst du erst nach 1 Sekunde einen neuen Code anfordern.',
		other: 'Aus Sicherheitsgründen kannst du erst nach ${n} Sekunden einen neuen Code anfordern.',
	);
	@override String srvCooldownCada({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(n,
		one: 'Aus Sicherheitsgründen ist nur alle 1 Sekunde ein neuer Code möglich.',
		other: 'Aus Sicherheitsgründen ist nur alle ${n} Sekunden ein neuer Code möglich.',
	);
}

// Path: caderneta
class _Translations$caderneta$de extends Translations$caderneta$pt_BR {
	_Translations$caderneta$de._(TranslationsDe root) : this._root = root, super.internal(root);

	final TranslationsDe _root; // ignore: unused_field

	// Translations
	@override String get estatClimaTituloPagina => 'KLIMAQUELLEN & VALIDIERUNG';
	@override String get estatClimaSubtituloHeroi => 'Die Genauigkeit der Regen- und Feuerebene wird mit Wetterstationen (INMET) und Regenmessern (CEMADEN) überprüft. Eine Trefferquote veröffentlichen wir erst, wenn sie aus den Daten reproduzierbar ist.';
	@override String get estatClimaSecaoFontesTitulo => 'VERWENDETE DATENQUELLEN';
	@override String get estatClimaGrupoFontesMeteo => '4 WETTER-, REGENMESSER-, RADAR- & UMWELTQUELLEN';
	@override String get estatClimaGrupoFontesNasa => '3 ÖFFENTLICHE RESSOURCEN AUS NASA-MISSIONEN';
	@override String get estatClimaFonteRainViewerDesc => 'Priorisiertes Bodendopplerradar-Mosaik (z=7, ~1,1 km/px) und Abdeckungsmaske für reale Regenzellen.';
	@override String get estatClimaFonteCemadenDesc => 'Brasilianisches Bodenregenmesser-Messnetz mit physischen 10-Minuten-Messwerten, auch für flachen Regen unterhalb des Radarstrahls.';
	@override String get estatClimaFonteInpeDesc => 'INPE-BDQueimadas-Programm zur täglichen Überwachung von Hitzepunkten in Brasilien.';
	@override String get estatClimaFonteFirmsDesc => 'Orbitale Thermalsensoren VIIRS (375 m) und MODIS (1 km) der Missionen Suomi NPP, NOAA-20 und Aqua/Terra.';
	@override String get estatClimaFonteSrtmDesc => 'Shuttle Radar Topography Mission (30 m offline + Supabase vorverarbeitet) für reale Geländehöhen und Höhenlinien.';
	@override String get estatClimaFonteBlueMarbleDesc => 'NASA Blue Marble Next Generation Satellitenmosaik für die Globus-Basiskarte.';
	@override String get estatClimaAvisoFinal => 'Mikroklima, Sickerwasser in Rissen, Sonnenausrichtung und lokaler Wind beeinflussen die Felstrocknung. Prüfe die Bedingungen immer vor Ort.';
	@override String get tituloPagina => 'MEIN TOURENBUCH';
	@override String get ascensaoAtualizadaToast => 'Begehung im Tourenbuch aktualisiert!';
	@override String get viaIndisponivelOffline => 'Route ist derzeit offline nicht verfügbar.';
	@override String get totalCadenas => 'Begehungen gesamt';
	@override String get taxaAVistaFlash => 'Onsight-/Flash-Quote';
	@override String get maiorGrauVias => 'Schwerste Route';
	@override String get maiorGrauBoulders => 'Schwerster Boulder';
	@override String get piramideTitulo => 'Gradpyramide';
	@override String get nenhumaAscensaoModalidade => 'Noch keine Begehungen in dieser Disziplin.';
	@override String historicoContagem({required Object n}) => 'Begehungsverlauf (${n})';
	@override String meusAlertasContagem({required Object n}) => 'Meine Felswarnungen (${n})';
	@override String get nenhumaAscensaoAinda => 'Noch keine Begehungen eingetragen';
	@override String get nenhumaAscensaoSub => 'Deine gespeicherten Begehungen erscheinen hier.';
	@override String get editarAscensaoTooltip => 'Begehung bearbeiten';
	@override String get excluirAscensaoTooltip => 'Begehung löschen';
	@override String get excluirAscensaoTitulo => 'Begehung löschen?';
	@override String get excluirAscensaoCorpo => 'Dieser Eintrag wird dauerhaft aus deinem Tourenbuch entfernt.';
	@override String get estiloEsportivoLabel => 'Kletterstil';
	@override String get tentativasPegasLabel => 'Versuche';
	@override String get dataAscensaoLabel => 'Datum der Begehung';
	@override String get notasPrivadasLabel => 'Private Notizen (Crux / Beta)';
	@override String get notasPrivadasHint => 'z. B. Linker Heelhook an der 3. Exe, lange Schlinge mitnehmen...';
	@override String get cadenaSalvaToast => 'Begehung im Tourenbuch gespeichert!';
	@override String get tentativaSalvaToast => 'Versuch im Tourenbuch gespeichert!';
	@override String get contribuicaoPublica => 'ÖFFENTLICHER BEITRAG';
	@override String get percepcaoGrau => 'Wie hat sich der Grad angefühlt?';
	@override String get betaOpcionalLabel => 'Community-Beta (optional)';
	@override String get betaOpcionalHint => 'z. B. 3. Exe verlängern; links herum in der Schlüsselstelle.';
	@override String get conecteParaContribuir => 'Melde dich im Profil an, um Gradstimmen und öffentliche Beta beizutragen.';
	@override String get editarModalTitulo => 'Begehung bearbeiten';
	@override String get registrarModalTitulo => 'Begehung eintragen';
	@override String get salvarEContribuir => 'Speichern & Beitragen';
	@override String get salvarNaCaderneta => 'Im Tourenbuch speichern';
	@override String encadenadaEm({required Object data, required Object estilo}) => 'Durchstieg am ${data} (${estilo})';
	@override String tentativaEm({required Object data}) => 'Versuch am ${data}';
	@override String get novaAscensaoBtn => 'Neue Begehung / Versuch';
	@override String get registrarCadenaBtn => 'Durchstieg / Versuch loggen';
	@override String get verNaCaderneta => 'Im Routenbuch ansehen';
	@override String get votoGrauSomenteCadena => 'Trage eine Begehung (Onsight, Flash oder Rotpunkt) ein, um den Schwierigkeitsgrad zu bewerten.';
}

// Path: clima
class _Translations$clima$de extends Translations$clima$pt_BR {
	_Translations$clima$de._(TranslationsDe root) : this._root = root, super.internal(root);

	final TranslationsDe _root; // ignore: unused_field

	// Translations
	@override String get seco => 'Trocken';
	@override String get possivelmenteUmido => 'Eventuell feucht';
	@override String get rochaSecaSemChuva => 'Wahrscheinlich trocken · Kein Regen (4 Tage)';
	@override String chuvaProximaHoje({required Object data}) => 'Regen in der Nähe heute (${data})';
	@override String get notaJanelaQuatroDias => 'Konservatives 4-Tage-Fenster, das bei jedem Regen in der Region neu startet. Fels vor Ort prüfen.';
	@override String get notaEstimativaSatelite => 'Basierend auf Regenmesser und Radar — lokale Nässe kann abweichen.';
	@override String get semMedicao => 'Keine Messung';
	@override String get notaSemMedicao => 'Kein Regenmesser oder Radar hat hier Regen gemessen. Prüfe den Fels vor Ort.';
	@override String get historicoTitulo => 'Gemessener Regen der letzten 14 Tage';
	@override String historicoTotal({required Object mm, required Object medidos, required Object dias}) => '${mm} mm an ${medidos} von ${dias} gemessenen Tagen';
	@override String historicoMaiorDia({required Object mm, required Object data}) => 'Nassester Tag: ${mm} mm (${data})';
	@override String historicoFonte({required Object estacao, required Object km}) => 'CEMADEN-Regenmesser • ${estacao} • ${km} km';
	@override String get historicoSemPluviometro => 'Kein Regenmesser in der Nähe — Verlauf für dieses Gebiet nicht verfügbar';
	@override String historicoEmFormacao({required Object data}) => 'Verlauf im Aufbau seit ${data}';
	@override String get historicoAindaIndisponivel => 'Der Verlauf des gemessenen Regens ist für dieses Gebiet noch nicht verfügbar.';
	@override String historicoAtualizadoEm({required Object data}) => 'Aktualisiert am ${data}';
	@override String get historicoDiaSemMedicao => 'Schraffierte Tage: keine Messung';
	@override String chuva24h({required Object mm}) => 'Letzte 24 h: ${mm} mm';
	@override String historicoResumoCompacto({required Object mm}) => '${mm} mm in 14 Tagen gemessen';
	@override String get chuvaFraca => 'Leichter Regen';
	@override String get chuvaModerada => 'Mäßiger Regen';
	@override String get chuvaForte => 'Starkregen';
	@override String get tempestadeSevera => 'Schweres Gewitter';
	@override String get focoIsolado => 'Isolierter Wärmeherd';
	@override String get focoQueimada => 'Brandherd';
	@override String get incendioAtivo => 'Aktiver Waldbrand';
	@override String get incendioSevero => 'Schwerer Waldbrand';
	@override String contagemDias({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(n,
		one: '1 Tag',
		other: '${n} Tage',
	);
	@override String chuvaProximaDias({required num n, required Object data}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(n,
		one: 'Regen in der Nähe vor 1 Tag (${data})',
		other: 'Regen in der Nähe vor ${n} Tagen (${data})',
	);
}

// Path: compartilhamento
class _Translations$compartilhamento$de extends Translations$compartilhamento$pt_BR {
	_Translations$compartilhamento$de._(TranslationsDe root) : this._root = root, super.internal(root);

	final TranslationsDe _root; // ignore: unused_field

	// Translations
	@override String confiraPico({required Object pico, required Object loc, required Object url}) => 'Schau dir das Topo von ${pico}${loc} in Aresta an:\n${url}';
	@override String confiraGrupo({required Object grupo, required Object pico, required Object url}) => 'Schau dir ${grupo} (${pico}) in Aresta an:\n${url}';
	@override String confiraSetor({required Object setor, required Object pico, required Object url}) => 'Schau dir ${setor} (${pico}) in Aresta an:\n${url}';
	@override String confiraEscalada({required Object via, required Object grau, required Object setor, required Object pico, required Object url}) => 'Schau dir ${via}${grau}${setor} (${pico}) in Aresta an:\n${url}';
	@override String get modalTitulo => 'Teilen';
	@override String get modalSubtitulo => 'Wähle zwischen visueller Story-Karte oder klickbarem Link';
	@override String get btnImagemStories => 'Bild teilen (Stories)';
	@override String get btnLinkRapido => 'Link teilen (WhatsApp)';
	@override String get linkCopiadoParaStoriesToast => 'Link kopiert! Füge ihn bei Bedarf in den Link-Sticker in den Stories ein.';
	@override String get acaoToastCaderneta => 'Teilen';
	@override String get seloAscensaoTooltip => 'Begehung teilen';
	@override String get cardTipoPico => 'KLETTERGEBIET';
	@override String get cardTipoGrupo => 'SEKTORENGRUPPE';
	@override String get cardTipoSetor => 'KLETTERSEKTOR';
	@override String cardFaixaGraus({required Object faixa}) => 'Grade ${faixa}';
	@override String cardContagemSetores({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(n,
		one: '1 Sektor',
		other: '${n} Sektoren',
	);
	@override String cardContagemEscaladas({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(n,
		one: '1 Route',
		other: '${n} Routen',
	);
}

// Path: comum
class _Translations$comum$de extends Translations$comum$pt_BR {
	_Translations$comum$de._(TranslationsDe root) : this._root = root, super.internal(root);

	final TranslationsDe _root; // ignore: unused_field

	// Translations
	@override String get seletorIdiomaTitulo => 'APP-SPRACHE';
	@override String get seletorIdiomaSubtitulo => 'Wähle die Sprache für alle Ansichten in Aresta Climb.';
	@override String get seletorIdiomaTooltip => 'App-Sprache wechseln';
	@override String get voltar => 'Zurück';
	@override String get segureParaInicio => 'Gedrückt halten für Startseite';
	@override String get fechar => 'Schließen';
	@override String get cancelar => 'Abbrechen';
	@override String get cancelarCaixaAlta => 'ABBRECHEN';
	@override String get salvar => 'Speichern';
	@override String get salvarAlteracoes => 'Änderungen speichern';
	@override String get excluir => 'Löschen';
	@override String get excluirCaixaAlta => 'LÖSCHEN';
	@override String get entendi => 'VERSTANDEN';
	@override String get tentarNovamente => 'Erneut versuchen';
	@override String get desfazer => 'Rückgängig';
	@override String get limpar => 'Zurücksetzen';
	@override String get aplicar => 'Anwenden';
	@override String get semNome => 'Unbenannt';
	@override String get semNomeCaixaAlta => 'UNBENANNT';
	@override String get localDesconhecido => 'ORT UNBEKANNT';
	@override String get pico => 'Felsgebiet';
	@override String get setor => 'Sektor';
	@override String get grupo => 'Teilgebiet';
	@override String get offline => 'Offline';
	@override String get salvoOffline => 'Offline gespeichert';
	@override String get salvoOfflineCaixaAlta => 'OFFLINE VERFÜGBAR';
	@override String get catalogo => 'Katalog';
	@override String abrindo({required Object titulo}) => 'Öffne ${titulo}...';
	@override String baixando({required Object nome}) => 'Lade ${nome} herunter...';
	@override String baixadoSucesso({required Object nome}) => '${nome} heruntergeladen';
	@override String salvoOfflineToast({required Object nome}) => '${nome} offline gespeichert!';
	@override String falhaBaixar({required Object nome}) => 'Fehler beim Laden von ${nome}';
	@override String get semConexao => 'Keine Internetverbindung.';
	@override String get erroAbrirLink => 'Link konnte nicht geöffnet werden.';
	@override String get linkCopiado => 'Link kopiert!';
	@override String get abrirLink => 'LINK ÖFFNEN';
	@override String get acessar => 'ÖFFNEN ';
	@override String get verificandoAtualizacoes => 'Suche nach Updates...';
	@override String get erroVerificarAtualizacoes => 'Fehler beim Prüfen auf Updates. Bitte später erneut versuchen.';
	@override String concluidoComFalhas({required Object falhas}) => 'Mit Fehlern abgeschlossen: ${falhas}';
	@override String get catalogoAtualizadoSucesso => 'Katalog erfolgreich aktualisiert!';
	@override String get catalogoJaAtualizado => 'Katalog ist bereits aktuell.';
	@override String get nenhumCroquiPrecisavaAtualizar => 'Keine Topos mussten aktualisiert werden.';
	@override String get croquisAtualizados => 'Topos wurden aktualisiert!';
	@override String get sincronizandoServing => 'Synchronisiere mit Server...';
	@override String get semConexaoServing => 'Keine Verbindung zum Server.';
	@override String get erroSincronizarServing => 'Synchronisierung fehlgeschlagen. Bitte später erneut versuchen.';
	@override String sincronizadoComFalhas({required Object falhas}) => 'Synchronisiert mit Fehlern bei: ${falhas}';
	@override String get catalogoAtualizadoServing => 'Katalog vom Server aktualisiert!';
	@override String get catalogoJaRecenteServing => 'Katalog ist bereits auf dem neuesten Stand.';
	@override String get versaoDesatualizadaToast => 'Deine Aresta-Version ist veraltet. Bitte aktualisiere die App, um weiterhin Topos zu laden.';
	@override String guiaAtualizadoToast({required Object nome}) => 'Der Führer für ${nome} wurde aktualisiert!';
	@override String get erroSincronizarDadosToast => 'Fehler beim Synchronisieren. Bitte später erneut versuchen.';
	@override String get croquisBaixadosAtualizadosToast => 'Deine gespeicherten Topos wurden aktualisiert!';
	@override String get atualizadoAgora => 'gerade aktualisiert';
	@override String get enviarFeedbackTooltip => 'Feedback / Fehler melden';
	@override String get feedbackIndisponivelDev => 'Feedback ist in dieser Entwicklungsumgebung nicht verfügbar.';
	@override String get sincronizarServingTooltip => 'Mit Server synchronisieren';
	@override String get buscarPicosHint => 'Klettergebiete suchen...';
	@override String get mapaGeral => 'Übersichtskarte';
	@override String get fecharCaixaAlta => 'SCHLIESSEN';
	@override String notifBaixandoPct({required Object pct}) => 'Wird geladen... ${pct}%';
	@override String get notifCroquiSalvoOffline => '✓ Topo für die Offline-Nutzung gespeichert.';
	@override String get notifFalhaBaixarCroqui => 'Topo-Download fehlgeschlagen. Verbindung prüfen.';
	@override String aplicarResultados({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(n,
		one: 'Anwenden (1 Treffer)',
		other: 'Anwenden (${n} Treffer)',
	);
	@override String atualizadoHaAnos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(n,
		one: 'vor 1 Jahr aktualisiert',
		other: 'vor ${n} Jahren aktualisiert',
	);
	@override String atualizadoHaMeses({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(n,
		one: 'vor 1 Monat aktualisiert',
		other: 'vor ${n} Monaten aktualisiert',
	);
	@override String atualizadoHaDias({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(n,
		one: 'vor 1 Tag aktualisiert',
		other: 'vor ${n} Tagen aktualisiert',
	);
	@override String atualizadoHaHoras({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(n,
		one: 'vor 1 Stunde aktualisiert',
		other: 'vor ${n} Stunden aktualisiert',
	);
	@override String atualizadoHaMinutos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(n,
		one: 'vor 1 Minute aktualisiert',
		other: 'vor ${n} Minuten aktualisiert',
	);
}

// Path: comunidade
class _Translations$comunidade$de extends Translations$comunidade$pt_BR {
	_Translations$comunidade$de._(TranslationsDe root) : this._root = root, super.internal(root);

	final TranslationsDe _root; // ignore: unused_field

	// Translations
	@override String get sobreTimeTitulo => 'ÜBER DAS TEAM';
	@override String get sobreTimeSub => 'Lerne die Entwickler und Mitwirkenden hinter Aresta kennen.';
	@override String get whatsappTitulo => 'WHATSAPP-GRUPPE';
	@override String get whatsappSub => 'Fragen stellen, Ideen teilen und Neuigkeiten erhalten.';
	@override String get instagramTitulo => 'OFFIZIELLES INSTAGRAM';
	@override String get instagramSub => 'Neuigkeiten, Updates und Blicke hinter die Kulissen.';
	@override String get linkedinTitulo => 'PROJEKT-LINKEDIN';
	@override String get linkedinSub => 'Meilensteine und Projektneuigkeiten von Aresta.';
	@override String get githubTitulo => 'ARESTA AUF GITHUB';
	@override String get githubSub => 'Entdecke unsere Open-Source-Repositories auf GitHub.';
	@override String get termosTitulo => 'Nutzungsbedingungen & Datenschutz';
	@override String get termosSub => 'Eigenverantwortung beim Klettern und Offline-Datenschutz.';
	@override String rodapeVersao({required Object versao}) => 'Aresta Climb v${versao} • Open Beta';
	@override String get iniciativaLivre => 'Eine unabhängige Initiative für freies Klettern.';
	@override String get termosModalHeader => 'BEDINGUNGEN & DATENSCHUTZ';
	@override String get politicaModalHeader => 'DATENSCHUTZERKLÄRUNG';
	@override String get timeConhecaSubtitulo => 'WER ARESTA PFLEGT';
	@override String get timeToqueFotoLinhaTempo => 'Tippe auf eine Person, um Beitrag und Zeitraum im Projekt zu sehen';
	@override String timePeriodoAtividade({required Object inicio, required Object fim}) => 'Im Projekt von ${inicio} bis ${fim}';
	@override String timePeriodoAtePresente({required Object inicio}) => 'Im Projekt seit ${inicio} bis heute';
	@override String get timePresente => 'heute';
	@override String get timeFecharLinhaTempo => 'Details schließen';
	@override String get timeAreaCodigo => 'Code';
	@override String get timeAreaDesign => 'Design';
	@override String get timeAreaMarketing => 'Marketing';
	@override String get timeAreaGrowth => 'Growth';
	@override String get timeOutrosContribuidoresTitulo => 'WEITERE MITWIRKENDE';
	@override String get timeOutrosContribuidoresSubtitulo => 'Menschen, die in früheren Phasen zum Aufbau von Aresta beigetragen haben.';
	@override String get timeMantenedoresTitulo => 'TOPO-PFLEGER & AUTOREN';
	@override String get timeMantenedoresSubtitulo => 'Erschließer, Autoren und lokale Klettervereine, die die in Aresta erfassten Gebiete kartieren, einrichten und pflegen.';
	@override String get timeMantenedoresReivindicar => 'Bist du Autor eines Topos? So übernimmst du die offizielle Freigabe';
	@override String timeMantenedoresVerTodos({required Object n}) => 'Alle ${n} Topos anzeigen';
	@override String get timeMantenedoresMostrarMenos => 'Weniger anzeigen';
	@override late final _Translations$comunidade$timeResumos$de timeResumos = _Translations$comunidade$timeResumos$de._(_root);
}

// Path: configuracoes
class _Translations$configuracoes$de extends Translations$configuracoes$pt_BR {
	_Translations$configuracoes$de._(TranslationsDe root) : this._root = root, super.internal(root);

	final TranslationsDe _root; // ignore: unused_field

	// Translations
	@override String get titulo => 'Einstellungen';
	@override String get idiomaTitulo => 'SPRACHE';
	@override String get idiomaSubtitulo => 'Wechsle sofort die Anzeigesprache der gesamten App.';
	@override String get aparenciaTitulo => 'DARSTELLUNG';
	@override String get aparenciaSub => 'App-Design anpassen.';
	@override String get escolherTemaManual => 'Design manuell wählen';
	@override String get temaEscuro => 'DUNKEL';
	@override String get perfilCadernetaTitulo => 'PROFIL & TOURENBUCH';
	@override String get perfilCadernetaSub => 'Profil und Tourenbuch ein- oder ausblenden, ohne lokale Daten zu löschen.';
	@override String get exibirPerfilSwitch => 'Profil & Tourenbuch anzeigen';
	@override String get exploracaoClimaBetaTitulo => '3D-KARTE & WETTER (EXPERIMENTELL)';
	@override String get exploracaoClimaBetaSub => 'Ersetzt die klassische Karte durch die experimentelle 3D/2D-Karte mit Regen- und Feuerradar im Entdecken-Tab und aktiviert die Felsfeuchte-Anzeige auf Gebietsseiten.';
	@override String get exploracaoClimaBetaSwitch => 'Neues Entdecken & Feuchteanzeige aktivieren';
	@override String get conectarEditorTitulo => 'Editor verbinden';
	@override String get conectarEditorInstrucao => 'Gib den 8-stelligen Code aus dem Desktop-Editor ein oder scanne den QR-Code.';
	@override String get conectarEditorHint => 'z. B. k9x2-p83a oder vollständige URL';
	@override String get escanearQrBtn => 'QR-CODE SCANNEN';
	@override String get comoFuncionaEditor => 'Wie funktioniert der Desktop-Editor? Mehr erfahren';
	@override String get conectarBtn => 'VERBINDEN';
	@override String get modoExperimentalTitulo => 'EXPERIMENTELLER / VORSCHAU-MODUS';
	@override String get modoExperimentalSub => 'Live-Synchronisierung mit dem Desktop-Editor aktiv.';
	@override String get voltarModoOficialBtn => 'ZURÜCK ZUM OFFIZIELLEN MODUS';
	@override String get modoOficialTitulo => 'OFFIZIELLER MODUS';
	@override String get modoOficialSub => 'Verbunden mit dem offiziellen Aresta-Climb-Katalog. Verbinde den Desktop-Editor für Live-Vorschauen.';
	@override String get conectarEditorPreviaBtn => 'MIT EDITOR / VORSCHAU VERBINDEN';
	@override String get comoFazerSaibaMais => 'Wie geht das? Mehr erfahren';
	@override String get voltandoOficialToast => 'Wechsle zum offiziellen Katalog...';
	@override String get reativandoExpToast => 'Stelle lokale Vorschau-Daten wieder her...';
	@override String get reativarExpBtn => 'VORSCHAU-MODUS REAKTIVIEREN';
	@override String get apagarTudoTitulo => 'Alles löschen?';
	@override String get apagarTudoCorpo => 'Dadurch werden der Vorschau-Index und alle darin geladenen Gebiete dauerhaft gelöscht. Fortfahren?';
	@override String get apagarTudoBtn => 'ALLES LÖSCHEN';
	@override String get ambienteExpLimpoToast => 'Vorschau-Daten gelöscht.';
	@override String get limparExpBtn => 'VORSCHAU-DATEN LÖSCHEN';
	@override String get conectadoEditorToast => 'Mit Editor-Repository verbunden!';
	@override String erroIndiceStatus({required Object status}) => 'Fehler: Index nicht erreichbar (Status ${status})';
	@override String get erroConexaoUrl => 'Verbindungsfehler: URL prüfen';
	@override String get testarObsolescenciaBtn => 'VERALTUNGSHINWEIS TESTEN';
	@override String get testarBloqueioBtn => 'SPERRBILDSCHIRM TESTEN';
}

// Path: explorar
class _Translations$explorar$de extends Translations$explorar$pt_BR {
	_Translations$explorar$de._(TranslationsDe root) : this._root = root, super.internal(root);

	final TranslationsDe _root; // ignore: unused_field

	// Translations
	@override String get viagemSheetTitulo => 'Reisezeitschätzung';
	@override String get viagemSheetTempoMedioRotulo => 'Durchschnittszeit (normaler Verkehr)';
	@override String get viagemSheetDistanciaEstradaRotulo => 'Straßenentfernung';
	@override String get viagemSheetNotaExplicativa => 'Offline anhand der Straßen und Tempolimits von OpenStreetMap ab deinem aktuellen Standort berechnet. Echtzeitverkehr ist nicht enthalten — zu Stoßzeiten kann es länger dauern.';
	@override String get viagemSheetVerTransitoMapsBtn => 'Verkehr in Google Maps ansehen';
	@override String get viagemSheetFecharBtn => 'Verstanden';
	@override String get buscaHint => 'Gebiet, Stadt oder Route suchen...';
	@override String get trocarServing => 'Server wechseln';
	@override String ateKm({required Object km}) => 'Bis ${km} km';
	@override String get viasBrasileiro => 'Routen (BR-Skala)';
	@override String get boulderEscalaV => 'Boulder (V-Skala)';
	@override String get filtrosOrdenacao => 'Filter & Sortierung';
	@override String get ordenacaoSecao => 'SORTIERUNG';
	@override String get maisProximos => 'Nächstgelegene';
	@override String get alfabeticoAZ => 'Alphabetisch (A-Z)';
	@override String get maisEscaladas => 'Meiste Routen';
	@override String get modalidadesSecao => 'DISZIPLINEN';
	@override String get dificuldadeSecao => 'SCHWIERIGKEIT IM KATALOG';
	@override String get alcanceSecao => 'UMKREIS & VERFÜGBARKEIT';
	@override String get salvosOffline => 'Offline gespeichert';
	@override String verNPicos({required Object total}) => '${total} Gebiete anzeigen';
	@override String get modoMapa => 'Karte';
	@override String get modoDividir => 'Geteilt';
	@override String get modoLista => 'Liste';
	@override String contagemPicos({required Object n}) => '${n} GEBIETE';
	@override String get verNoMapa => 'AUF KARTE ANSEHEN';
	@override String get nenhumPicoEncontrado => 'Kein Felsgebiet gefunden.';
	@override String get setorPrincipal => 'Hauptsektor';
	@override String acimaDoMar({required Object metros}) => '${metros} m ü. d. Meer';
	@override String get botaoClimaMapa => 'Regen & Feuer';
	@override String get avisoClimaTitulo => 'Nutzungshinweis';
	@override String get avisoClimaCorpo => 'Aresta kombiniert 3 beobachtete Radar-, Regenmesser- und Brandquellen (RainViewer, CEMADEN, INPE BDQueimadas) und 3 öffentliche Ressourcen aus NASA-Missionen (FIRMS VIIRS/MODIS, SRTM 30m, Blue Marble), aktualisiert alle 10 Minuten. Die Genauigkeit dieser Daten wird noch mit unabhängigen Stationen überprüft. Nutze dieses Werkzeug als Orientierungshilfe statt als absolute Wahrheit.';
	@override String get avisoClimaConfirmar => 'OK, auf Karte zeigen';
	@override String get botaoVerEstatisticasClima => 'Quellen ansehen';
	@override String get climaAtualizadoAgora => 'Gerade aktualisiert';
	@override String climaAtualizadoHaMin({required Object min}) => 'Vor ${min} Min. aktualisiert';
	@override String climaDadosAntigosHaMin({required Object min}) => 'Veraltete Daten (${min} Min.)';
	@override String climaRadarIndisponivelDesde({required Object hora}) => 'Radar nicht verfügbar seit ${hora}';
}

// Path: feedback
class _Translations$feedback$de extends Translations$feedback$pt_BR {
	_Translations$feedback$de._(TranslationsDe root) : this._root = root, super.internal(root);

	final TranslationsDe _root; // ignore: unused_field

	// Translations
	@override String get perguntaTipo => 'Worum geht es bei deinem Feedback?';
	@override String get sobreCroqui => 'Zum Topo';
	@override String get sobreApp => 'Zur App';
	@override String get hintDescricao => 'Problem oder Vorschlag beschreiben...';
	@override String get avisoPublico => 'Öffentliches Feedback. Es werden keine persönlichen Daten veröffentlicht.';
	@override String get enviarBtn => 'Senden';
	@override String get navegar => 'Navigieren';
	@override String get desenhar => 'Zeichnen';
	@override String get recebidoObrigado => 'Feedback erhalten! Vielen Dank für deine Hilfe zur Verbesserung der App.';
	@override String get indisponivelSemAtestacao => 'Automatische Überprüfung auf diesem angepassten Android-System nicht verfügbar. Bitte sende deinen Bericht über unsere Community-Kanäle (WhatsApp oder GitHub)!';
}

// Path: home
class _Translations$home$de extends Translations$home$pt_BR {
	_Translations$home$de._(TranslationsDe root) : this._root = root, super.internal(root);

	final TranslationsDe _root; // ignore: unused_field

	// Translations
	@override String get configuracoesTooltip => 'Einstellungen';
	@override String get sincronizarTooltip => 'Katalog und Topos synchronisieren';
	@override String get boasVindas => 'WILLKOMMEN!';
	@override String get boraPraPedra => 'AB AN DEN FELS?';
	@override String get descricaoHeroi => 'Der digitale Kletterführer für draußen. Entdecke lokale Sektoren, Routen und Boulder und speichere Topos komplett offline.';
	@override String get buscaHint => 'Gebiete, Sektoren oder Routen suchen...';
	@override String get erroAbrirSalvo => 'Fehler beim Öffnen des gespeicherten Topos. Bitte erneut synchronisieren.';
	@override String get croquiNaoSalvoOffline => 'Dieses Topo ist noch nicht offline gespeichert. Verbinde dich mit dem Internet, um es zu öffnen.';
	@override String get maisProximosTitulo => 'IN DEINER NÄHE';
	@override String get permitaLocalizacao => 'Erlaube den Standortzugriff, um die nächstgelegenen Klettergebiete zu sehen.';
	@override String get permitirLocalizacaoBtn => 'Standort freigeben';
	@override String get aguardandoGps => 'Warte auf GPS-Signal...';
	@override String get nenhumPicoLocalizado => 'Keine Gebiete mit Koordinaten gefunden.';
	@override String get verMais => 'MEHR ANSEHEN';
	@override String get comoFunciona => 'SO FUNKTIONIERT ES';
	@override String get guiaRapidoTitulo => 'ARESTA-SCHNELLSTART';
	@override String get guiaRapidoSubtitulo => 'Alles, was du brauchst – direkt von der App an die Wand.';
	@override String get passo1Titulo => 'GEBIET FINDEN';
	@override String get passo1Desc => 'Sieh dir die Fahrzeit an oder erkunde das 3D/2D-Geoid mit Relief, Live-GPS, Regenradar, Waldbränden und Felsfeuchte.';
	@override String get passo2Titulo => 'OFFLINE SPEICHERN';
	@override String get passo2Desc => 'Öffne jedes Gebiet sofort online oder lade den kompletten Führer herunter – für 100 % Offline-Nutzung am Wandfuß.';
	@override String get passo3Titulo => 'INTERAKTIVES TOPO';
	@override String get passo3Desc => 'Tippe auf Routenlinien im Wandfoto für Grade und Haken und prüfe oder melde Gefahrenhinweise am Fels (🐝, 🪨, 🔩, ⚠️).';
	@override String get passo4Titulo => 'TOURENBUCH & COMMUNITY';
	@override String get passo4Desc => 'Logge Begehungen, stimme über Grade ab und klappe Beta-Videos & Kommentare nur bei Bedarf auf (standardmäßig spoilerfrei).';
	@override String get passo5Titulo => 'DIREKT ZUM START';
	@override String get passo5Desc => 'Tippe auf Zurück für eine Ebene höher oder halte Zurück gedrückt, um direkt zur Startseite zu springen.';
	@override String get passo6Titulo => 'TEILEN';
	@override String get passo6Desc => 'Teile Direktlinks zu Routen, Sektoren und Gebieten mit deiner Seilschaft.';
	@override String get conservacaoTitulo => 'NATURSCHUTZ & ZUGANG';
	@override String get conservacaoCorpo => 'Der Zugang zu den Felsen hängt von Rücksicht, Ethik und Respekt gegenüber Anwohnern und Natur ab. Verantwortungsvolles Klettern hält unsere Gebiete offen.';
	@override String get buscaTodos => 'Alle';
	@override String get buscaPicos => 'Gebiete';
	@override String get buscaSetores => 'Sektoren';
	@override String get buscaDica => 'Tipp: Suche nach Gebieten, Sektoren, Routen oder Graden (z. B. 7a, V4)';
	@override String get buscaNenhumResultado => 'Keine Ergebnisse gefunden.';
	@override String buscaFiltroPrefixo({required Object filtro}) => 'Filter: ${filtro}';
	@override String salvosOfflineTitulo({required Object n}) => 'OFFLINE GESPEICHERT (${n})';
	@override String get verTodosCroquis => 'ALLE ANSEHEN';
}

// Path: legal
class _Translations$legal$de extends Translations$legal$pt_BR {
	_Translations$legal$de._(TranslationsDe root) : this._root = root, super.internal(root);

	final TranslationsDe _root; // ignore: unused_field

	// Translations
	@override String get termosTitulo => 'Nutzungsbedingungen';
	@override String get politicaTitulo => 'Datenschutzerklärung';
	@override String get erroTermos => 'Bedingungen konnten nicht geladen werden. Bitte später erneut versuchen.';
	@override String get erroPolitica => 'Datenschutzerklärung konnte nicht geladen werden.';
	@override String get bannerAtualizacao => '🌟 Wir haben unsere Rechtstexte aktualisiert. Bitte lies sie durch und bestätige.';
	@override String dataAtualizacao({required Object data}) => 'Stand: ${data}';
	@override String aceitoEm({required Object data, required Object hora}) => 'Akzeptiert am ${data} um ${hora}';
	@override String get concordoCheckbox => 'Ich habe die Nutzungsbedingungen und die Datenschutzerklärung gelesen und stimme zu.';
	@override String get aceitarContinuar => 'Akzeptieren & Weiter';
	@override String get selecionarIdiomaTooltip => 'Sprache ändern';
}

// Path: meus_croquis
class _Translations$meus_croquis$de extends Translations$meus_croquis$pt_BR {
	_Translations$meus_croquis$de._(TranslationsDe root) : this._root = root, super.internal(root);

	final TranslationsDe _root; // ignore: unused_field

	// Translations
	@override String get croquisTitulo => 'MEINE TOPOS';
	@override String get croquisSubtitulo => 'OFFLINE-SPEICHER';
	@override String get croquisVazio => 'Noch keine Topos offline gespeichert.';
	@override String get croquisAbrirOffline => 'OFFLINE ÖFFNEN';
	@override String get croquisErroAbrir => 'Fehler beim Öffnen des Offline-Führers.';
	@override String get croquisExcluirTitulo => 'Löschen?';
	@override String croquisExcluirPergunta({required Object nome}) => 'Offline-Führer für ${nome} wirklich löschen?';
	@override String get croquisExcluidoToast => 'Führer gelöscht.';
	@override String get croquisErroExcluirToast => 'Fehler beim Löschen des Führers.';
	@override String get croquisGuiaRemovidoToast => 'Führer aus dem Offline-Speicher entfernt.';
	@override String offlineSalvarComTamanho({required Object tamanho}) => 'Offline speichern (${tamanho})';
	@override String get offlineSalvarSemTamanho => 'Offline speichern';
	@override String get offlineModoOnlineTitulo => 'ONLINE-MODUS';
	@override String get offlineModoOnlineDesc => 'Du surfst gerade online. Speichere den kompletten Führer für den Einsatz ohne Empfang am Fels.';
	@override String offlineBaixandoPct({required Object pct}) => 'LÄDT HERUNTER (${pct}%)...';
	@override String get offlineSalvarParaPedraTitulo => 'FÜR DEN FELS SPEICHERN?';
	@override String offlineSalvarParaPedraCorpo({required Object nome}) => 'Denk daran: Am Fels gibt es oft keinen Empfang. Speichere ${nome} offline, um Topos und Grade jederzeit abzurufen.';
	@override String get offlineSairSemSalvar => 'Ohne Speichern verlassen';
	@override String get offlineSemConexaoTitulo => 'DU BIST OFFLINE';
	@override String offlineSemConexaoCorpo({required Object nome}) => 'Dieser Inhalt gehört zu ${nome} und ist noch nicht offline auf deinem Gerät gespeichert. Verbinde dich mit dem Internet und versuche es erneut.';
	@override String get offlineAindaSemConexao => 'Weiterhin keine Verbindung. Prüfe dein Netz und versuche es erneut.';
	@override String get offlineTentandoConectar => 'Verbinde...';
	@override String get croquisExplorarBtn => 'Topos entdecken';
	@override String resumoArmazenamentoComTamanho({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(qtd,
		one: '${qtd} Topo gespeichert • ${tamanho} auf dem Gerät',
		other: '${qtd} Topos gespeichert • ${tamanho} auf dem Gerät',
	);
	@override String resumoArmazenamentoSemTamanho({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(qtd,
		one: '${qtd} Topo auf dem Gerät gespeichert',
		other: '${qtd} Topos auf dem Gerät gespeichert',
	);
	@override String get ordenarRecentes => 'Zuletzt geöffnet';
	@override String get ordenarMaiorTamanho => 'Größte zuerst';
	@override String get ordenarAlfabetica => 'Alphabetisch';
	@override String get selecionarBtn => 'Auswählen';
	@override String get cancelarSelecaoBtn => 'Abbrechen';
	@override String get selecionarTodosBtn => 'Alle auswählen';
	@override String get desmarcarTodosBtn => 'Auswahl aufheben';
	@override String selecionadosContagem({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(qtd,
		zero: 'Kein Topo ausgewählt',
		one: '${qtd} ausgewählt',
		other: '${qtd} ausgewählt',
	);
	@override String excluirLoteComTamanhoBtn({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(qtd,
		one: '${qtd} Topo löschen (${tamanho} freigeben)',
		other: '${qtd} Topos löschen (${tamanho} freigeben)',
	);
	@override String excluirLoteSemTamanhoBtn({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(qtd,
		one: '${qtd} Topo löschen',
		other: '${qtd} Topos löschen',
	);
	@override String get excluirLoteDialogoTitulo => 'Gespeicherte Topos löschen?';
	@override String excluirLoteDialogoPerguntaComTamanho({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(qtd,
		one: '${qtd} gespeichertes Topo löschen und ${tamanho} auf dem Gerät freigeben?',
		other: '${qtd} gespeicherte Topos löschen und ${tamanho} auf dem Gerät freigeben?',
	);
	@override String excluirLoteDialogoPerguntaSemTamanho({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(qtd,
		one: '${qtd} gespeichertes Topo vom Gerät löschen?',
		other: '${qtd} gespeicherte Topos vom Gerät löschen?',
	);
	@override String excluirLoteSucessoComTamanhoToast({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(qtd,
		one: '${qtd} Topo gelöscht (${tamanho} freigegeben).',
		other: '${qtd} Topos gelöscht (${tamanho} freigegeben).',
	);
	@override String excluirLoteSucessoSemTamanhoToast({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(qtd,
		one: '${qtd} Topo gelöscht.',
		other: '${qtd} Topos gelöscht.',
	);
	@override String excluirLoteFalhaParcialToast({required Object falhas}) => 'Einige Führer konnten nicht gelöscht werden (${falhas} fehlgeschlagen).';
	@override String get croquiEmDownloadBloqueado => 'Wird aktualisiert';
}

// Path: modalidades
class _Translations$modalidades$de extends Translations$modalidades$pt_BR {
	_Translations$modalidades$de._(TranslationsDe root) : this._root = root, super.internal(root);

	final TranslationsDe _root; // ignore: unused_field

	// Translations
	@override String get esportiva => 'Sportklettern';
	@override String get esportivas => 'Sportrouten';
	@override String get esportivasMinusculo => 'Sportrouten';
	@override String get movel => 'Trad';
	@override String get moveis => 'Trad-Routen';
	@override String get moveisMinusculo => 'Trad-Routen';
	@override String get movelTrad => 'Trad / Clean';
	@override String get boulder => 'Boulder';
	@override String get boulders => 'Boulder';
	@override String get bouldersMinusculo => 'Boulder';
	@override String get multienfiada => 'Mehrseillänge';
	@override String get multienfiadas => 'Mehrseillängen';
	@override String get multiplasEnfiadasMinusculo => 'Mehrseillängen';
	@override String get paredao => 'Bigwall / Mehrseillänge';
	@override String get highline => 'Highline';
	@override String get highlines => 'Highlines';
	@override String get highlinesMinusculo => 'Highlines';
	@override String get mista => 'Mixed';
	@override String get outro => 'Sonstige';
	@override String get outras => 'Sonstige';
	@override String get via => 'Route';
	@override String get vias => 'Routen';
	@override String get viasMinusculo => 'Routen';
	@override String get escaladaMinusculo => 'Linie';
	@override String get escaladasMinusculo => 'Linien';
	@override String get setorMinusculo => 'Sektor';
	@override String get setoresMinusculo => 'Sektoren';
	@override String get setoresCaixaAlta => 'SEKTOREN';
	@override String deTotal({required Object qtd, required Object total, required Object plural}) => '${qtd} von ${total} ${plural}';
	@override String get estiloAVista => 'Onsight';
	@override String get estiloFlash => 'Flash';
	@override String get estiloTrabalhado => 'Rotpunkt';
	@override String get estiloTentativa => 'Versuch';
	@override String get estiloGuiado => 'Vorstieg';
	@override String get estiloTopRope => 'Toprope';
	@override String get estiloSolo => 'Solo';
	@override String get estiloTentativaSingular => 'Versuch';
	@override String get estiloTentativaPlural => 'Versuche';
	@override String get esportivaMinusculo => 'Sportroute';
	@override String get movelMinusculo => 'Trad-Route';
	@override String get boulderMinusculo => 'Boulder';
	@override String get multienfiadaMinusculo => 'Mehrseillänge';
	@override String get multienfiadasMinusculo => 'Mehrseillängen';
	@override String get highlineMinusculo => 'Highline';
}

// Path: navegacao
class _Translations$navegacao$de extends Translations$navegacao$pt_BR {
	_Translations$navegacao$de._(TranslationsDe root) : this._root = root, super.internal(root);

	final TranslationsDe _root; // ignore: unused_field

	// Translations
	@override String get inicio => 'START';
	@override String get explorar => 'ENTDECKEN';
	@override String get meusCroquis => 'TOPOS';
	@override String get perfil => 'PROFIL';
	@override String get inicioCurto => 'Start';
	@override String get gps => 'GPS';
	@override String get mapaGlobalTitulo => 'Weltkarte';
	@override String get qrTituloPagina => 'QR-Code scannen';
	@override String get qrAponteCamera => 'Richte die Kamera auf den\nRepository-QR-Code';
	@override String get gpsDesligadoUltimaConhecida => 'GPS ausgeschaltet; zentriere auf letzten bekannten Standort.';
	@override String get gpsAtiveAparelho => 'Aktiviere das Geräte-GPS, um auf deinen Standort zu zentrieren.';
	@override String get gpsPermissaoNegada => 'Standortberechtigung verweigert.';
	@override String get gpsSinalIndisponivel => 'Derzeit konnte kein GPS-Signal empfangen werden.';
}

// Path: perfil
class _Translations$perfil$de extends Translations$perfil$pt_BR {
	_Translations$perfil$de._(TranslationsDe root) : this._root = root, super.internal(root);

	final TranslationsDe _root; // ignore: unused_field

	// Translations
	@override String get escaladorPadrao => 'Kletterer';
	@override String get editarBtn => 'Profil bearbeiten';
	@override String get metricaCadenas => 'BEGEHUNGEN';
	@override String get metricaTentativas => 'VERSUCHE';
	@override String get metricaPicos => 'GEBIETE';
	@override String get metricaVias => 'ROUTEN';
	@override String get entrarConta => 'Anmelden';
	@override String get minhaCaderneta => 'Mein Tourenbuch';
	@override String get meusCroquisOffline => 'Meine Offline-Topos';
	@override String get dadosPrivacidade => 'Daten & Datenschutz';
	@override String get sair => 'Abmelden';
	@override String get excluirConta => 'Konto löschen';
	@override String get idCopiadoToast => 'Öffentliche ID kopiert!';
	@override String get semConexaoExcluir => 'Keine Internetverbindung. Verbinde dich, um dein Konto zu löschen.';
	@override String get erroExcluirConta => 'Konto konnte momentan nicht gelöscht werden.';
	@override String get dialogEditarTitulo => 'Profil bearbeiten';
	@override String get alterarFoto => 'Profilbild ändern';
	@override String get tirarFoto => 'Foto aufnehmen';
	@override String get escolherGaleria => 'Aus Galerie wählen';
	@override String get ajustarFotoTitulo => 'Foto anpassen';
	@override String get ajustarFotoDica => 'Ziehen und zoomen, um im Kreis auszurichten';
	@override String get confirmarFotoBtn => 'Foto verwenden';
	@override String get nomeAtletaLabel => 'Name des Kletterers';
	@override String get privacidadeTitulo => 'Daten & Datenschutz';
	@override String get privacidadeCorpo => 'Dein Tourenbuch bleibt privat. Gradstimmen, Kommentare und Warnungen nutzen nur deine öffentliche ID, ohne persönliche Daten offenzulegen.';
	@override String get idPublicoLabel => 'ÖFFENTLICHE AUTOR-ID (NANOID)';
	@override String get copiarIdTooltip => 'Öffentliche ID kopieren';
	@override String get sairPergunta => 'Wirklich abmelden?';
	@override String get sairCorpo => 'Dein Tourenbuch und Verlauf bleiben sicher in deinem Konto gespeichert und stehen beim nächsten Anmelden wieder bereit. Offline gespeicherte Topos bleiben auf diesem Gerät verfügbar.';
	@override String get completarTitulo => 'Profil vervollständigen';
	@override String get avisoNomePublico => 'Andere Nutzer können diesen Namen bei deinen Beiträgen, Kommentaren und Bewertungen sehen.';
	@override String get usarAvatarPadrao => 'Standard-Aresta-Avatar verwenden';
	@override String get clubeAssociacaoLabel => 'Verein oder Verband (optional)';
	@override String get clubeOutroLabel => 'Name des Vereins oder Verbands';
	@override String get clubePesquisarHint => 'Verein oder Verband filtern...';
	@override String get nomeObrigatorioErro => 'Gib deinen öffentlichen Anzeigenamen ein (bis zu 50 Zeichen).';
	@override String get concluirCadastroBtn => 'Speichern und weiter';
	@override String get privacidadeZonaPerigo => 'Gefahrenzone';
	@override String get excluirIntroducaoTitulo => 'Kontolöschung anfragen';
	@override String get excluirIntroducaoCorpo => 'Nichts wird sofort gelöscht. Dein Konto pausiert 7 Tage und du kannst dich jederzeit wieder anmelden, um abzubrechen. Danach ist die Löschung endgültig und wir senden eine Bestätigungs-E-Mail.';
	@override String get excluirOQueSeraApagadoTitulo => 'Was nach 7 Tagen gelöscht wird';
	@override String get excluirPerdaEcossistema => 'Konto, Profil und Foto (Aresta Climb, Fixalog und Editor) — Sitzungen werden sofort beendet.';
	@override String get excluirPerdaInteracoes => 'Stimmen, Kommentare und Warnungen in der App (innerhalb von 30 Min. ausgeblendet).';
	@override String get excluirPerdaCadernetaVazia => 'Dein privates Tourenbuch in der Cloud und auf diesem Gerät.';
	@override String excluirPerdaCadernetaComDados({required Object cadenas, required Object tentativas, required Object vias}) => 'Privates Tourenbuch (${cadenas} Begehungen · ${tentativas} Versuche · ${vias} Routen).';
	@override String get excluirOQuePermaneceTitulo => 'Was erhalten bleibt';
	@override String get excluirPermaneceContribuicoes => 'Öffentliche Beiträge auf GitHub (ODbL 1.0 / MPL 2.0) bleiben dort erhalten.';
	@override String get excluirPermaneceCroquisOffline => 'Offline-Topos bleiben auf diesem Gerät.';
	@override String get excluirCheckboxCiencia => 'Ich verstehe, dass die Löschung nach 7 Tagen endgültig ist.';
	@override String get excluirInstrucaoNome => 'Gib deinen Profilnamen zur Bestätigung ein:';
	@override String get excluirInstrucaoPalavraChave => 'Gib das Wort unten zur Bestätigung ein:';
	@override String excluirCampoHint({required Object alvo}) => 'Gib „${alvo}“ ein';
	@override String get excluirBtnDefinitivo => 'Löschung in 7 Tagen planen';
	@override String get excluirEmAndamento => 'Kontolöschung wird geplant...';
	@override String excluirAgendamentoConfirmado({required Object data}) => 'Löschung geplant. Dein Konto wird ab dem ${data} endgültig gelöscht.';
	@override String get excluirSemContaAtiva => 'Kein aktives angemeldetes Konto zum Löschen.';
	@override String get excluirPerfilNaoEncontrado => 'Öffentliches Profil in der Cloud nicht gefunden. Vervollständige dein Profil oder versuche es erneut.';
	@override String get carenciaTitulo => 'Kontolöschung geplant';
	@override String carenciaSubtitulo({required Object data}) => 'Dein Konto wird ab dem ${data} endgültig gelöscht.';
	@override String get carenciaCorpo => 'Während der 7-tägigen Karenzzeit bleiben deine App-Beiträge ausgeblendet und der Zugriff gesperrt, bis du die Löschung abbrichst oder dich abmeldest. Nach Abschluss senden wir eine Bestätigungs-E-Mail.';
	@override String get carenciaCancelarBtn => 'Löschung abbrechen und zur App';
	@override String get carenciaCancelando => 'Löschung wird abgebrochen...';
	@override String get carenciaSairBtn => 'Abmelden';
	@override String get carenciaContaJaExcluida => 'Dieses Konto wurde bereits endgültig gelöscht und kann nicht wiederhergestellt werden. Melde dich ab, um die App ohne Konto zu nutzen.';
	@override String get carenciaSessaoExpirada => 'Deine Sitzung ist abgelaufen. Melde dich ab und erneut an, um die Löschung abzubrechen.';
	@override String get carenciaSemConexao => 'Keine Internetverbindung. Verbinde dich, um die Löschung abzubrechen, oder melde dich ab.';
	@override String get carenciaErroTecnico => 'Die Löschung konnte momentan nicht abgebrochen werden. Bitte versuche es gleich erneut.';
	@override String get secaoContaEscaladas => 'KONTO & KLETTEREIEN';
	@override String get secaoAplicativoComunidade => 'APP & COMMUNITY';
	@override String get conviteLoginSubtitulo => 'Synchronisiere dein Tourenbuch in der Cloud und beteilige dich mit Bewertungen, Warnungen und Kommentaren.';
}

// Path: pico
class _Translations$pico$de extends Translations$pico$pt_BR {
	_Translations$pico$de._(TranslationsDe root) : this._root = root, super.internal(root);

	final TranslationsDe _root; // ignore: unused_field

	// Translations
	@override String get compartilharTooltip => 'Gebiet teilen';
	@override String get excluirGuiaTooltip => 'Führer löschen';
	@override String get buscarBoulderTooltip => 'Boulder suchen';
	@override String get buscarViaTooltip => 'Route suchen';
	@override String get cardSetoresTitulo => 'Sektoren & Routen';
	@override String get cardSetoresSubtitulo => 'Sektoren, Routen und Boulder mit Filtern und Karten erkunden';
	@override String get cardExplorarTitulo => 'Gebiet erkunden';
	@override String get cardExplorarSubtitulo => 'Zustieg, Übersichtskarten, Wetter und nützliche Infos.';
	@override String get cardRegrasTitulo => 'Regeln & Hinweise';
	@override String get cardRegrasSubtitulo => 'Naturschutzregeln, Sicherheitshinweise und Kletterethik vor Ort.';
	@override String get cardComunidadeTitulo => 'Community';
	@override String get cardComunidadeSubtitulo => 'Social Media, WhatsApp-Gruppe, Partner und lokale Angebote.';
	@override String get cardCreditosSubtitulo => 'Autoren, Mitwirkende und Danksagungen.';
	@override String get voltarMapaSetor => 'Zurück zur Sektorkarte';
	@override String croquiPor({required Object autores}) => 'Topo von ${autores}';
	@override String get infoLocal => 'Gebietsinformationen';
	@override String get campoNome => 'Name';
	@override String get campoEstado => 'Bundesstaat';
	@override String get maisInfoSecao => 'Weitere Informationen';
	@override String get mapasGerais => 'Übersichtskarten';
	@override String get nenhumElemento => 'Keine Einträge verfügbar.';
	@override String get buscarBoulderHint => 'Boulder (z. B. V4) oder Sektor suchen...';
	@override String get buscarEscaladaHint => 'Route (z. B. 7a) oder Sektor suchen...';
	@override String dificuldadePrefixo({required Object grau}) => 'Grad: ${grau}';
	@override String get ultimaAtualizacaoNaoInformada => 'Letztes Update: Unbekannt';
	@override String ultimaAtualizacaoHoje({required Object hora}) => 'Letztes Update: Heute um ${hora}';
	@override String ultimaAtualizacaoOntem({required Object hora}) => 'Letztes Update: Gestern um ${hora}';
	@override String ultimaAtualizacaoData({required Object data, required Object hora}) => 'Letztes Update: ${data} um ${hora}';
	@override String get subExplorarTitulo => 'GEBIET ERKUNDEN';
	@override String get subIntroSubtitulo => 'Überblick und Einführung zum Gebiet.';
	@override String get subSobreLocal => 'Über das Gebiet';
	@override String get subSobreLocalSubtitulo => 'Geschichte des Felsmassivs, Erstbegehungen und Besonderheiten.';
	@override String get subComoChegar => 'Zustieg & Anfahrt';
	@override String get subComoChegarSubtitulo => 'Wegbeschreibung und Navigation bis zum Wandfuß.';
	@override String get subAbrirMaps => 'In Google Maps öffnen';
	@override String get subAbrirMapsSubtitulo => 'Standort anzeigen und Route zum Gebiet berechnen.';
	@override String get subExtrasSubtitulo => 'Zusätzliche Infos zum Gebiet.';
	@override String get subComunidadeTitulo => 'COMMUNITY';
	@override String get subInformacoes => 'Informationen';
	@override String get subAssociacaoLocal => 'Lokaler Kletterverein';
	@override String get subParceiros => 'Partner';
	@override String get subComercioLocal => 'Lokales Gewerbe';
	@override String get subApoieTitulo => 'GEBIET UNTERSTÜTZEN';
	@override String get subDoacaoPix => 'Spende per Pix';
	@override String subDoacaoPixSubtitulo({required Object chave}) => 'Unterstütze Edelstahl-Bohrhaken und Umlenker.\nSchlüssel: ${chave}';
	@override String get subPixCopiadoToast => 'Pix-Schlüssel kopiert!';
	@override String get subProdutos => 'Gebiets-Produkte';
	@override String get subPatrocinador => 'Sponsor werden';
	@override String get subPatrocinadorSubtitulo => 'Verbinde deine Marke nachhaltig mit dem Klettersport.';
	@override String get subEnviarInfo => 'Information einsenden';
	@override String get subEnviarInfoSubtitulo => 'Neue Routen oder Korrekturen vorschlagen.';
	@override String get regrasTitulo => 'REGELN & HINWEISE';
	@override String get regrasVazio => 'Keine speziellen Regeln hinterlegt. Bitte beachte die allgemeinen Naturschutz- und Kletterregeln.';
	@override String get gpsEmBreve => 'GPS-Funktionen folgen in Kürze';
	@override String get setorTituloPagina => 'SEKTOREN & ROUTEN';
	@override String get setorCompartilharTooltip => 'Sektor teilen';
	@override String get setorCompartilharGrupoTooltip => 'Teilgebiet teilen';
	@override String get setorNenhumSetorDisponivel => 'Kein Sektor verfügbar.';
	@override String get setorNenhumaViaDisponivel => 'Keine Route verfügbar.';
	@override String get setorNenhumBoulderDisponivel => 'Kein Boulder verfügbar.';
	@override String get setorNenhumSetorCadastrado => 'Derzeit sind keine Sektoren oder Routen eingetragen.';
	@override String get setorNenhumSetorFiltrado => 'Kein Sektor entspricht den gewählten Filtern.';
	@override String get setorNenhumaEscaladaFiltrada => 'Keine Linie entspricht den gewählten Filtern.';
	@override String get setorVerNoCroqui => 'Im Topo zeigen';
	@override String setorAbrirCroquiSemantics({required Object nome}) => 'Topo für Sektor ${nome} öffnen';
	@override String get filtroPadrao => 'STANDARD';
	@override String get filtroPadraoMisto => 'Standard';
	@override String get filtroGrau => 'GRAD';
	@override String get filtroGrauMisto => 'Grad';
	@override String get filtroAlfabetico => 'ALPHABETISCH';
	@override String get filtroLocalizacao => 'Standort';
	@override String get filtroConquistaAutores => 'Erstbegehung (Erschließer)';
	@override String get filtroApenasClassicas => 'Nur Klassiker (★)';
	@override String get filtroClassicas => 'Klassiker (★)';
	@override String get filtroModalidadeInativa => 'Disziplin inaktiv';
	@override String filtroTodosGrausFaixa({required Object min, required Object max}) => 'Alle Grade (${min} bis ${max})';
	@override String get filtroTodosGraus => 'Alle Grade';
	@override String filtroGrauUnico({required Object grau}) => 'Grad: ${grau}';
	@override String filtroGrauFaixa({required Object min, required Object max}) => 'Grad: ${min} bis ${max}';
	@override String get filtroConectorA => 'bis';
	@override String get filtroFaixaGrauVias => 'Gradbereich (Routen)';
	@override String get filtroFaixaGrauBoulders => 'Gradbereich (Boulder)';
	@override String get filtroFaixaGrau => 'Gradbereich';
	@override String get filtroAddSetorOuGrupo => 'Sektor oder Teilgebiet hinzufügen...';
	@override String get filtroAddSetor => 'Sektor hinzufügen...';
	@override String get filtroTodosSetoresGruposAdd => 'Alle Sektoren und Teilgebiete ausgewählt';
	@override String get filtroTodosSetoresAdd => 'Alle Sektoren ausgewählt';
	@override String get filtroNenhumLocalAtual => 'Kein Ort in aktuellen Filtern';
	@override String get filtroNenhumSetorAtual => 'Kein Sektor in aktuellen Filtern';
	@override String get filtroAddConquistador => 'Erstbegeher hinzufügen...';
	@override String get filtroTodosConquistadoresAdd => 'Alle Erstbegeher ausgewählt';
	@override String get filtroNenhumConquistadorAtual => 'Kein Erstbegeher in aktuellen Filtern';
	@override String croquiMapasInterativosContagem({required Object n}) => 'Interaktive Topos (${n})';
	@override String get croquiAbrirMapaInterativo => 'Interaktives Topo öffnen';
	@override String get croquiTituloPagina => 'Interaktives Topo';
	@override String get croquiMaisInfo => 'Details';
	@override String get croquiVerMapas => 'Karten';
	@override String get croquiIrParaSetor => 'Zum Sektor';
	@override String get croquiIrParaGrupo => 'Zum Teilgebiet';
	@override String get croquiCentralizarTooltip => 'Bild zentrieren';
	@override String croquiPaginacaoDe({required Object atual, required Object total}) => '${atual} von ${total}';
	@override String get filtroSecaoFiltros => 'FILTER';
	@override String get filtroModalidadesTitulo => 'Disziplinen';
	@override String get setorNenhumaEscaladaFiltrosAtuais => 'Keine Routen entsprechen den aktiven Filtern.';
	@override String filtrosAtivos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(n,
		one: '1 aktiv',
		other: '${n} aktiv',
	);
}

// Path: sistema
class _Translations$sistema$de extends Translations$sistema$pt_BR {
	_Translations$sistema$de._(TranslationsDe root) : this._root = root, super.internal(root);

	final TranslationsDe _root; // ignore: unused_field

	// Translations
	@override String get modoExperimentalAtivo => 'EXPERIMENTELLER MODUS AKTIV';
	@override String get sair => 'BEENDEN';
	@override String get sessaoPreviaEncerradaTitulo => 'Vorschau-Sitzung beendet';
	@override String get sessaoPreviaEncerradaCorpo => 'Die Verbindung zum Desktop-Editor wurde getrennt. Wir haben automatisch den offiziellen Aresta-Climb-Katalog wiederhergestellt.';
	@override String get faseBetaTitulo => 'Offene Beta-Phase';
	@override String get faseBetaIntro => 'Aresta Climb ist eine unabhängige Initiative und wird aktiv gemeinsam mit der Kletter-Community entwickelt.';
	@override String get faseBetaItem1Titulo => 'Laufend neue Sektoren & Topos';
	@override String get faseBetaItem1Corpo => 'Unsere Datenbank mit Routen, Bouldern, Topos und Karten wächst ständig.';
	@override String get faseBetaItem2Titulo => 'Stetige Weiterentwicklung';
	@override String get faseBetaItem2Corpo => 'Erweiterte Filter, 3D-Navigation und Performance-Verbesserungen folgen laufend.';
	@override String get faseBetaItem3Titulo => 'Gemeinsam mit Kletterern gebaut';
	@override String get faseBetaItem3Corpo => 'Dein Feedback direkt vom Fels hilft uns, das Wichtigste zuerst umzusetzen.';
	@override String get instagramOficial => 'Offizielles Instagram';
	@override String get comunidadeWhatsapp => 'WhatsApp-Community';
	@override String get enviarSugestao => 'Vorschlag senden';
	@override String rodapeVersaoBeta({required Object versao}) => 'Aresta Climb v${versao} (Open Beta)';
	@override String get atualizeParaBaixar => 'Aktualisiere Aresta, um wieder Topos herunterzuladen und zu synchronisieren.';
	@override String get atualizacaoRecomendada => 'Update empfohlen: Eine neue Version ist verfügbar.';
	@override String get atualizar => 'AKTUALISIEREN';
	@override String get atualizacaoNecessaria => 'UPDATE\nERFORDERLICH';
	@override String get versaoAntigaCorpo => 'Deine Aresta-Version ist veraltet und wird nicht mehr unterstützt. Bitte aktualisiere die App im Store.';
	@override String get atualizarAgora => 'JETZT AKTUALISIEREN';
	@override String previaFalhaConectar({required Object codigo}) => 'Verbindung zur Vorschau-Sitzung „${codigo}“ fehlgeschlagen.';
	@override String deepLinkNaoEncontrado({required Object uid}) => 'Route oder Sektor für Code „${uid}“ nicht gefunden. Prüfe deine Verbindung oder lade das Gebiet zuerst herunter.';
	@override String get migracaoVerificando => 'Prüfe Internetverbindung...';
	@override String get migracaoBaixando => 'Lade neuen Topo-Katalog herunter...';
	@override String get migracaoErro => 'Datenbank konnte nicht aktualisiert werden. Bitte prüfe deine Internetverbindung.';
	@override String get migracaoTitulo => 'DATENBANK-UPDATE';
	@override String get migracaoCorpo => 'Diese neue Version enthält strukturelle Verbesserungen am Topo-Katalog und muss einmalig online synchronisiert werden.';
	@override String get migracaoTentarNovamente => 'Erneut versuchen';
	@override String get confirmarPreviaTitulo => 'Experimentellen Modus aktivieren?';
	@override String confirmarPreviaCorpo({required Object alvo}) => 'Du bist dabei, die App mit der experimentellen Sitzung oder dem Server „${alvo}“ zu verbinden. Möchtest du fortfahren?';
}

// Path: traducao_croqui
class _Translations$traducao_croqui$de extends Translations$traducao_croqui$pt_BR {
	_Translations$traducao_croqui$de._(TranslationsDe root) : this._root = root, super.internal(root);

	final TranslationsDe _root; // ignore: unused_field

	// Translations
	@override String get traduzidoPorIa => 'KI-übersetzt';
	@override String get traducaoDesatualizada => 'Übersetzung möglicherweise veraltet';
	@override String get verOriginal => 'Original anzeigen';
	@override String get verTraducao => 'Übersetzung anzeigen';
	@override String originalEm({required Object idioma}) => 'Original (${idioma})';
	@override String get seloIaComAcao => 'KI-übersetzt · Original anzeigen';
	@override String get seloDesatualizadaComAcao => 'Übersetzung möglicherweise veraltet · Original anzeigen';
	@override String seloExibindoOriginalComAcao({required Object idioma}) => 'Original (${idioma}) · Übersetzung anzeigen';
}

// Path: via
class _Translations$via$de extends Translations$via$pt_BR {
	_Translations$via$de._(TranslationsDe root) : this._root = root, super.internal(root);

	final TranslationsDe _root; // ignore: unused_field

	// Translations
	@override String get classica => 'KLASSIKER';
	@override String get grauMaximo => 'MAXIMALGRAD';
	@override String get grauOficial => 'OFFIZIELLER GRAD';
	@override String get consensoComunidade => 'COMMUNITY-KONSENS';
	@override String get semVotos => 'Keine Stimmen';
	@override String nAvaliacoes({required Object n}) => '${n} Bewertungen';
	@override String distribuicaoVotos({required Object n}) => 'STIMMENVERTEILUNG (${n})';
	@override String get grauJustoCurto => 'Passend';
	@override String get grauJustoZero => 'Passender Grad (0)';
	@override String grauJustoComNota({required Object grau}) => 'Passend (${grau})';
	@override String get registreParaAvaliar => 'Begehung eintragen, um abzustimmen';
	@override String confirmamGrauPct({required Object pct}) => '${pct}% bestätigen den Grad';
	@override String sugeremGrauPct({required Object pct, required Object sinal}) => '${pct}% schlagen ${sinal} vor';
	@override String linhaNumero({required Object n}) => 'Linie #${n}';
	@override String get verNoCroquiInterativo => 'IM INTERAKTIVEN TOPO ZEIGEN';
	@override String get compartilharTooltip => 'Route teilen';
	@override String get reportarAlertaTooltip => 'Sicherheitswarnung melden';
	@override String get alertaRegistradoToast => 'Sicherheitswarnung gespeichert!';
	@override String get comentarioAtualizadoToast => 'Kommentar aktualisiert!';
	@override String get comentarioExcluidoToast => 'Kommentar gelöscht.';
	@override String ancoragemPrefixo({required Object tipo}) => 'Umlenkung: ${tipo}';
	@override String enfiadasContagem({required Object n}) => 'SEILLÄNGEN (${n})';
	@override String protecoesAbrev({required Object n}) => '${n} Haken';
	@override String movelPrefixo({required Object equip}) => 'Trad: ${equip}';
	@override String get historicoConquista => 'HISTORIE & ERSTBEGEHUNG';
	@override String get conquistadores => 'ERSTBEGEHER';
	@override String get abertura => 'ERSCHLIESSUNG';
	@override String get manutencao => 'SANIERUNG';
	@override String apoieManutencaoPix({required Object chave}) => 'Sanierung unterstützen (Pix: ${chave})';
	@override String get pixManutencaoCopiadoToast => 'Pix-Schlüssel kopiert!';
	@override String videosBetasContagem({required Object n}) => 'VIDEOS & BETA (${n})';
	@override String betasComunidadeContagem({required Object n}) => 'COMMUNITY-BETA (${n})';
	@override String get editarComentarioTooltip => 'Kommentar bearbeiten';
	@override String get excluirComentarioTooltip => 'Kommentar löschen';
	@override String get editarComentarioTitulo => 'Kommentar bearbeiten';
	@override String get editarComentarioSubtitulo => 'Aktualisiere deinen öffentlichen Hinweis oder Beta zu dieser Route.';
	@override String get excluirComentarioTitulo => 'Kommentar löschen?';
	@override String get excluirComentarioCorpo => 'Dein öffentlicher Kommentar wird dauerhaft von dieser Route entfernt.';
	@override String get projeto => 'Projekt';
	@override String mediaPrefixo({required Object media}) => 'Ø ${media}';
	@override String artificialLivre({required Object art, required Object livre}) => 'Techno ${art} (${livre} frei)';
	@override String artificialPuro({required Object art}) => 'Techno ${art}';
	@override String get guiaOficialConquistador => 'Offizieller Führer / Erstbegeher';
	@override String get specExtensao => 'LÄNGE';
	@override String get specParede => 'WANDNEIGUNG';
	@override String get specExposicao => 'ERNSTHAFTIGKEIT';
	@override String get specEnfiadas => 'SEILLÄNGEN';
	@override String get specComprimento => 'GESAMTLÄNGE';
	@override String get specMaiorEnfiada => 'LÄNGSTE SL';
	@override String get specDuracao => 'DAUER';
	@override String get specTipo => 'TYP';
	@override String get specDistancia => 'DISTANZ';
	@override String get specAltura => 'HÖHE';
	@override String get specProtecoes => 'SICHERUNGEN';
	@override String get secaoDescricao => 'Beschreibung';
	@override String get secaoPecasMoveis => 'Mobile Sicherungen';
	@override String get secaoRackEquipamento => 'Rack & Material';
	@override String get secaoDescricaoAcesso => 'Zustiegsbeschreibung';
	@override String get secaoDescricaoAncoragem => 'Umlenkung / Standplatz';
	@override String enfiadaNumero({required Object n}) => '${n}. Seillänge';
	@override String betaEmOrigem({required Object origem}) => 'Beta auf ${origem}';
	@override String get assistirVideoBeta => 'Beta-Video ansehen';
	@override String get video => 'Video';
	@override String get consensoEmFormacao => 'Im Aufbau';
	@override String minimoVotosConsenso({required Object minimo, required Object atual}) => 'Mindestens ${minimo} Stimmen (${atual}/${minimo})';
}

// Path: comunidade.timeResumos
class _Translations$comunidade$timeResumos$de extends Translations$comunidade$timeResumos$pt_BR {
	_Translations$comunidade$timeResumos$de._(TranslationsDe root) : this._root = root, super.internal(root);

	final TranslationsDe _root; // ignore: unused_field

	// Translations
	@override String get eduardo => 'Entwickelte das App-Erlebnis von Aresta — darunter den interaktiven 3D/2D-Globus und Offline-Karten, die Navigation durch Gebiete, Sektoren und Topos, Kletterprofil und Tourenbuch, Sicherheitswarnungen der Community, Mehrsprachigkeit sowie die Wetter- und Feuer-Ebenen.';
	@override String get evandro => 'Leitete Marketing, Öffentlichkeitsarbeit und Growth von Aresta — betreute Instagram und LinkedIn des Projekts, erstellte die Landingpage unter arestaclimb.com, dokumentierte Produktausrichtung und Kletterprofile und verfasste die Studie Aresta Intelligence über Nutzertypen und Zukunftsperspektiven.';
	@override String get lorena => 'Prägte das visuelle Erscheinungsbild und das Interface-Design von Aresta — legte die Farbpalette fest, entwarf den Prototyp für das aktuelle Aussehen der App, leitete eine zweite Prototyping-Runde mit Usability-Verbesserungen und brachte laufend Designvorschläge für die gesamte App ein.';
	@override String get renato => 'Entwarf das durchgängige technische Fundament des Aresta-Ökosystems — entwickelte die Offline-First-Synchronisations-Engine, Datenverträge und APIs, Backend-Dienste, den Topo-Editor für Desktop und Web sowie die automatisierten Katalog- und CI-Pipelines.';
}

/// The flat map containing all translations for locale <de>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on TranslationsDe {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'alerta.prefixoSemantics' => ({required Object rotulo}) => 'Warnung: ${rotulo}',
			'alerta.faunaTitulo' => 'Wildtiere',
			'alerta.faunaDesc' => 'Bienen, Wespen, Schlangen, brütende Vögel oder andere Tiere in der Wand.',
			'alerta.rochaInstavelTitulo' => 'Loser Fels / Griffausbruch',
			'alerta.rochaInstavelDesc' => 'Loser Block, hohle Schuppe oder ausbruchsgefährdeter Griff.',
			'alerta.protecaoPrecariaTitulo' => 'Fragwürdige Sicherung',
			'alerta.protecaoPrecariaDesc' => 'Lockere Lasche, starke Korrosion oder beschädigter Umlenker.',
			'alerta.exposicaoTitulo' => 'Hohe Exposition (E4+)',
			'alerta.exposicaoDesc' => 'Weiter Hakenabstand (E4+), Bodensturzgefahr oder ernste Passage.',
			'alerta.criadoPorVoce' => 'VON DIR GEMELDET',
			'alerta.confirmadoMaisUm' => 'BESTÄTIGT (+1)',
			'alerta.reportadoPorEm' => ({required Object autor, required Object data, required Object n}) => 'Gemeldet von ${autor} am ${data} • ${n}x bestätigt',
			'alerta.entreParaConfirmar' => 'Melde dich im Profil an, um diese Warnung zu bestätigen oder zu ändern.',
			'alerta.aindaEstaLa' => 'Noch aktuell?',
			'alerta.naoJaResolveu' => 'Nein, behoben',
			'alerta.reportadoPorVoceCheck' => '✓ Von dir gemeldet',
			'alerta.confirmadoPorVoceCheck' => '✓ Von dir bestätigt',
			'alerta.simAindaEstaLa' => 'Ja, noch aktuell',
			'alerta.editarBtn' => 'Warnung bearbeiten',
			'alerta.excluirBtn' => 'Warnung löschen',
			'alerta.resolvidoToast' => 'Warnung als behoben markiert.',
			'alerta.resolvidoNaViaToast' => ({required Object nome}) => 'Warnung in ${nome} als behoben markiert.',
			'alerta.atualizadoToast' => 'Warnung aktualisiert!',
			'alerta.falhaAtualizarToast' => 'Warnung konnte nicht aktualisiert werden.',
			'alerta.excluidoToast' => 'Warnung gelöscht.',
			'alerta.editarModalTitulo' => 'Routenwarnung bearbeiten',
			'alerta.reportarModalTitulo' => 'Routenwarnung melden',
			'alerta.editarModalSub' => 'Aktualisiere Kategorie oder Details dieser Sicherheitswarnung.',
			'alerta.reportarModalSub' => 'Warne andere Kletterer vor akuten Gefahren in dieser Linie.',
			'alerta.detalheLabel' => 'Kurzer Hinweis (optional)',
			'alerta.detalheHint' => 'z. B. Bienennest am 3. Bohrhaken',
			'alerta.enviarBtn' => 'Warnung senden',
			'alerta.excluirModalTitulo' => 'Warnung löschen?',
			'alerta.excluirModalCorpo' => 'Diese Sicherheitswarnung wird dauerhaft von der Route entfernt.',
			'alerta.resolvidoStatus' => 'Behoben',
			'alerta.marcarResolvido' => 'Als behoben markieren',
			'alerta.ativoConfirmacoes' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(n, one: 'Aktiv • 1 Bestätigung', other: 'Aktiv • ${n} Bestätigungen', ), 
			'auth.entrarTitulo' => 'Anmelden',
			'auth.entrarSubtitulo' => 'Melde dich passwortlos per Konto oder 6-stelligem E-Mail-Code an, um dein Tourenbuch zu synchronisieren.',
			'auth.continuarGoogle' => 'Weiter mit Google',
			'auth.continuarApple' => 'Weiter mit Apple',
			'auth.continuarEmail' => 'Weiter mit E-Mail',
			'auth.voltarOpcoesLogin' => 'Andere Anmeldeoptionen',
			'auth.emailLabel' => 'E-Mail',
			'auth.aguardeSegundos' => ({required Object s}) => 'Warte ${s}s',
			'auth.receberCodigoEmail' => 'Code per E-Mail senden',
			'auth.codigo6DigitosLabel' => 'Zugangscode',
			'auth.confirmarCodigo' => 'Code bestätigen',
			'auth.reenviarComSegundos' => ({required Object s}) => 'Erneut senden (${s}s)',
			'auth.reenviarCodigo' => 'Code erneut senden',
			'auth.usarOutroEmail' => 'Andere E-Mail verwenden',
			'auth.limiteTemporario' => ({required Object s}) => 'Zeitlimit erreicht. Bitte warte ${s}s für einen neuen Code.',
			'auth.codigoEnviadoPara' => ({required Object email}) => 'Wir haben einen Zugangscode an ${email} gesendet. Prüfe Posteingang und Spam.',
			'auth.erroEnviarCodigo' => 'Zugangscode konnte nicht gesendet werden. Bitte erneut versuchen.',
			'auth.erroValidarCodigo' => 'Zugangscode konnte nicht geprüft werden. Bitte erneut versuchen.',
			'auth.erroGoogle' => 'Google-Anmeldung fehlgeschlagen. Bitte erneut versuchen.',
			'auth.semContaGoogleDispositivo' => 'Kein Google-Konto auf diesem Gerät gefunden. Füge in den Geräteeinstellungen ein Google-Konto hinzu oder melde dich per E-Mail-Code an.',
			'auth.erroApple' => 'Apple-Anmeldung fehlgeschlagen. Bitte erneut versuchen.',
			'auth.semConexao' => 'Keine Internetverbindung. Prüfe deinen Empfang und versuche es erneut.',
			'auth.srvChaveInvalida' => 'Ungültiger Serverschlüssel. Bitte erneut versuchen.',
			'auth.srvCodigoExpirado' => 'Der Zugangscode ist abgelaufen oder ungültig.',
			'auth.srvEmailInvalido' => 'Bitte gib eine gültige E-Mail-Adresse ein.',
			'auth.srvProvedorDesabilitado' => 'Anmeldeanbieter ist auf dem Server deaktiviert.',
			'auth.srvCredencialInvalida' => 'Anmeldedaten konnten nicht bestätigt werden.',
			'auth.srvLimiteEnvio' => 'Sendelimit erreicht. Bitte kurz warten und erneut versuchen.',
			'auth.srvSessaoExpirada' => 'Deine Sitzung ist abgelaufen. Bitte neu anmelden.',
			'auth.srvContaSuspensa' => 'Dieses Konto wurde gesperrt oder deaktiviert.',
			'auth.srvCancelado' => 'Anmeldung abgebrochen.',
			'auth.validacaoCodigo6Digitos' => 'Gib den per E-Mail gesendeten 6- bis 8-stelligen Zahlencode ein.',
			'auth.servicoIndisponivel' => 'Authentifizierungsdienst ist derzeit nicht verfügbar.',
			'auth.srvCooldownApos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(n, one: 'Aus Sicherheitsgründen kannst du erst nach 1 Sekunde einen neuen Code anfordern.', other: 'Aus Sicherheitsgründen kannst du erst nach ${n} Sekunden einen neuen Code anfordern.', ), 
			'auth.srvCooldownCada' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(n, one: 'Aus Sicherheitsgründen ist nur alle 1 Sekunde ein neuer Code möglich.', other: 'Aus Sicherheitsgründen ist nur alle ${n} Sekunden ein neuer Code möglich.', ), 
			'caderneta.estatClimaTituloPagina' => 'KLIMAQUELLEN & VALIDIERUNG',
			'caderneta.estatClimaSubtituloHeroi' => 'Die Genauigkeit der Regen- und Feuerebene wird mit Wetterstationen (INMET) und Regenmessern (CEMADEN) überprüft. Eine Trefferquote veröffentlichen wir erst, wenn sie aus den Daten reproduzierbar ist.',
			'caderneta.estatClimaSecaoFontesTitulo' => 'VERWENDETE DATENQUELLEN',
			'caderneta.estatClimaGrupoFontesMeteo' => '4 WETTER-, REGENMESSER-, RADAR- & UMWELTQUELLEN',
			'caderneta.estatClimaGrupoFontesNasa' => '3 ÖFFENTLICHE RESSOURCEN AUS NASA-MISSIONEN',
			'caderneta.estatClimaFonteRainViewerDesc' => 'Priorisiertes Bodendopplerradar-Mosaik (z=7, ~1,1 km/px) und Abdeckungsmaske für reale Regenzellen.',
			'caderneta.estatClimaFonteCemadenDesc' => 'Brasilianisches Bodenregenmesser-Messnetz mit physischen 10-Minuten-Messwerten, auch für flachen Regen unterhalb des Radarstrahls.',
			'caderneta.estatClimaFonteInpeDesc' => 'INPE-BDQueimadas-Programm zur täglichen Überwachung von Hitzepunkten in Brasilien.',
			'caderneta.estatClimaFonteFirmsDesc' => 'Orbitale Thermalsensoren VIIRS (375 m) und MODIS (1 km) der Missionen Suomi NPP, NOAA-20 und Aqua/Terra.',
			'caderneta.estatClimaFonteSrtmDesc' => 'Shuttle Radar Topography Mission (30 m offline + Supabase vorverarbeitet) für reale Geländehöhen und Höhenlinien.',
			'caderneta.estatClimaFonteBlueMarbleDesc' => 'NASA Blue Marble Next Generation Satellitenmosaik für die Globus-Basiskarte.',
			'caderneta.estatClimaAvisoFinal' => 'Mikroklima, Sickerwasser in Rissen, Sonnenausrichtung und lokaler Wind beeinflussen die Felstrocknung. Prüfe die Bedingungen immer vor Ort.',
			'caderneta.tituloPagina' => 'MEIN TOURENBUCH',
			'caderneta.ascensaoAtualizadaToast' => 'Begehung im Tourenbuch aktualisiert!',
			'caderneta.viaIndisponivelOffline' => 'Route ist derzeit offline nicht verfügbar.',
			'caderneta.totalCadenas' => 'Begehungen gesamt',
			'caderneta.taxaAVistaFlash' => 'Onsight-/Flash-Quote',
			'caderneta.maiorGrauVias' => 'Schwerste Route',
			'caderneta.maiorGrauBoulders' => 'Schwerster Boulder',
			'caderneta.piramideTitulo' => 'Gradpyramide',
			'caderneta.nenhumaAscensaoModalidade' => 'Noch keine Begehungen in dieser Disziplin.',
			'caderneta.historicoContagem' => ({required Object n}) => 'Begehungsverlauf (${n})',
			'caderneta.meusAlertasContagem' => ({required Object n}) => 'Meine Felswarnungen (${n})',
			'caderneta.nenhumaAscensaoAinda' => 'Noch keine Begehungen eingetragen',
			'caderneta.nenhumaAscensaoSub' => 'Deine gespeicherten Begehungen erscheinen hier.',
			'caderneta.editarAscensaoTooltip' => 'Begehung bearbeiten',
			'caderneta.excluirAscensaoTooltip' => 'Begehung löschen',
			'caderneta.excluirAscensaoTitulo' => 'Begehung löschen?',
			'caderneta.excluirAscensaoCorpo' => 'Dieser Eintrag wird dauerhaft aus deinem Tourenbuch entfernt.',
			'caderneta.estiloEsportivoLabel' => 'Kletterstil',
			'caderneta.tentativasPegasLabel' => 'Versuche',
			'caderneta.dataAscensaoLabel' => 'Datum der Begehung',
			'caderneta.notasPrivadasLabel' => 'Private Notizen (Crux / Beta)',
			'caderneta.notasPrivadasHint' => 'z. B. Linker Heelhook an der 3. Exe, lange Schlinge mitnehmen...',
			'caderneta.cadenaSalvaToast' => 'Begehung im Tourenbuch gespeichert!',
			'caderneta.tentativaSalvaToast' => 'Versuch im Tourenbuch gespeichert!',
			'caderneta.contribuicaoPublica' => 'ÖFFENTLICHER BEITRAG',
			'caderneta.percepcaoGrau' => 'Wie hat sich der Grad angefühlt?',
			'caderneta.betaOpcionalLabel' => 'Community-Beta (optional)',
			'caderneta.betaOpcionalHint' => 'z. B. 3. Exe verlängern; links herum in der Schlüsselstelle.',
			'caderneta.conecteParaContribuir' => 'Melde dich im Profil an, um Gradstimmen und öffentliche Beta beizutragen.',
			'caderneta.editarModalTitulo' => 'Begehung bearbeiten',
			'caderneta.registrarModalTitulo' => 'Begehung eintragen',
			'caderneta.salvarEContribuir' => 'Speichern & Beitragen',
			'caderneta.salvarNaCaderneta' => 'Im Tourenbuch speichern',
			'caderneta.encadenadaEm' => ({required Object data, required Object estilo}) => 'Durchstieg am ${data} (${estilo})',
			'caderneta.tentativaEm' => ({required Object data}) => 'Versuch am ${data}',
			'caderneta.novaAscensaoBtn' => 'Neue Begehung / Versuch',
			'caderneta.registrarCadenaBtn' => 'Durchstieg / Versuch loggen',
			'caderneta.verNaCaderneta' => 'Im Routenbuch ansehen',
			'caderneta.votoGrauSomenteCadena' => 'Trage eine Begehung (Onsight, Flash oder Rotpunkt) ein, um den Schwierigkeitsgrad zu bewerten.',
			'clima.seco' => 'Trocken',
			'clima.possivelmenteUmido' => 'Eventuell feucht',
			'clima.rochaSecaSemChuva' => 'Wahrscheinlich trocken · Kein Regen (4 Tage)',
			'clima.chuvaProximaHoje' => ({required Object data}) => 'Regen in der Nähe heute (${data})',
			'clima.notaJanelaQuatroDias' => 'Konservatives 4-Tage-Fenster, das bei jedem Regen in der Region neu startet. Fels vor Ort prüfen.',
			'clima.notaEstimativaSatelite' => 'Basierend auf Regenmesser und Radar — lokale Nässe kann abweichen.',
			'clima.semMedicao' => 'Keine Messung',
			'clima.notaSemMedicao' => 'Kein Regenmesser oder Radar hat hier Regen gemessen. Prüfe den Fels vor Ort.',
			'clima.historicoTitulo' => 'Gemessener Regen der letzten 14 Tage',
			'clima.historicoTotal' => ({required Object mm, required Object medidos, required Object dias}) => '${mm} mm an ${medidos} von ${dias} gemessenen Tagen',
			'clima.historicoMaiorDia' => ({required Object mm, required Object data}) => 'Nassester Tag: ${mm} mm (${data})',
			'clima.historicoFonte' => ({required Object estacao, required Object km}) => 'CEMADEN-Regenmesser • ${estacao} • ${km} km',
			'clima.historicoSemPluviometro' => 'Kein Regenmesser in der Nähe — Verlauf für dieses Gebiet nicht verfügbar',
			'clima.historicoEmFormacao' => ({required Object data}) => 'Verlauf im Aufbau seit ${data}',
			'clima.historicoAindaIndisponivel' => 'Der Verlauf des gemessenen Regens ist für dieses Gebiet noch nicht verfügbar.',
			'clima.historicoAtualizadoEm' => ({required Object data}) => 'Aktualisiert am ${data}',
			'clima.historicoDiaSemMedicao' => 'Schraffierte Tage: keine Messung',
			'clima.chuva24h' => ({required Object mm}) => 'Letzte 24 h: ${mm} mm',
			'clima.historicoResumoCompacto' => ({required Object mm}) => '${mm} mm in 14 Tagen gemessen',
			'clima.chuvaFraca' => 'Leichter Regen',
			'clima.chuvaModerada' => 'Mäßiger Regen',
			'clima.chuvaForte' => 'Starkregen',
			'clima.tempestadeSevera' => 'Schweres Gewitter',
			'clima.focoIsolado' => 'Isolierter Wärmeherd',
			'clima.focoQueimada' => 'Brandherd',
			'clima.incendioAtivo' => 'Aktiver Waldbrand',
			'clima.incendioSevero' => 'Schwerer Waldbrand',
			'clima.contagemDias' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(n, one: '1 Tag', other: '${n} Tage', ), 
			'clima.chuvaProximaDias' => ({required num n, required Object data}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(n, one: 'Regen in der Nähe vor 1 Tag (${data})', other: 'Regen in der Nähe vor ${n} Tagen (${data})', ), 
			'compartilhamento.confiraPico' => ({required Object pico, required Object loc, required Object url}) => 'Schau dir das Topo von ${pico}${loc} in Aresta an:\n${url}',
			'compartilhamento.confiraGrupo' => ({required Object grupo, required Object pico, required Object url}) => 'Schau dir ${grupo} (${pico}) in Aresta an:\n${url}',
			'compartilhamento.confiraSetor' => ({required Object setor, required Object pico, required Object url}) => 'Schau dir ${setor} (${pico}) in Aresta an:\n${url}',
			'compartilhamento.confiraEscalada' => ({required Object via, required Object grau, required Object setor, required Object pico, required Object url}) => 'Schau dir ${via}${grau}${setor} (${pico}) in Aresta an:\n${url}',
			'compartilhamento.modalTitulo' => 'Teilen',
			'compartilhamento.modalSubtitulo' => 'Wähle zwischen visueller Story-Karte oder klickbarem Link',
			'compartilhamento.btnImagemStories' => 'Bild teilen (Stories)',
			'compartilhamento.btnLinkRapido' => 'Link teilen (WhatsApp)',
			'compartilhamento.linkCopiadoParaStoriesToast' => 'Link kopiert! Füge ihn bei Bedarf in den Link-Sticker in den Stories ein.',
			'compartilhamento.acaoToastCaderneta' => 'Teilen',
			'compartilhamento.seloAscensaoTooltip' => 'Begehung teilen',
			'compartilhamento.cardTipoPico' => 'KLETTERGEBIET',
			'compartilhamento.cardTipoGrupo' => 'SEKTORENGRUPPE',
			'compartilhamento.cardTipoSetor' => 'KLETTERSEKTOR',
			'compartilhamento.cardFaixaGraus' => ({required Object faixa}) => 'Grade ${faixa}',
			'compartilhamento.cardContagemSetores' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(n, one: '1 Sektor', other: '${n} Sektoren', ), 
			'compartilhamento.cardContagemEscaladas' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(n, one: '1 Route', other: '${n} Routen', ), 
			'comum.seletorIdiomaTitulo' => 'APP-SPRACHE',
			'comum.seletorIdiomaSubtitulo' => 'Wähle die Sprache für alle Ansichten in Aresta Climb.',
			'comum.seletorIdiomaTooltip' => 'App-Sprache wechseln',
			'comum.voltar' => 'Zurück',
			'comum.segureParaInicio' => 'Gedrückt halten für Startseite',
			'comum.fechar' => 'Schließen',
			'comum.cancelar' => 'Abbrechen',
			'comum.cancelarCaixaAlta' => 'ABBRECHEN',
			'comum.salvar' => 'Speichern',
			'comum.salvarAlteracoes' => 'Änderungen speichern',
			'comum.excluir' => 'Löschen',
			'comum.excluirCaixaAlta' => 'LÖSCHEN',
			'comum.entendi' => 'VERSTANDEN',
			'comum.tentarNovamente' => 'Erneut versuchen',
			'comum.desfazer' => 'Rückgängig',
			'comum.limpar' => 'Zurücksetzen',
			'comum.aplicar' => 'Anwenden',
			'comum.semNome' => 'Unbenannt',
			'comum.semNomeCaixaAlta' => 'UNBENANNT',
			'comum.localDesconhecido' => 'ORT UNBEKANNT',
			'comum.pico' => 'Felsgebiet',
			'comum.setor' => 'Sektor',
			'comum.grupo' => 'Teilgebiet',
			'comum.offline' => 'Offline',
			'comum.salvoOffline' => 'Offline gespeichert',
			'comum.salvoOfflineCaixaAlta' => 'OFFLINE VERFÜGBAR',
			'comum.catalogo' => 'Katalog',
			'comum.abrindo' => ({required Object titulo}) => 'Öffne ${titulo}...',
			'comum.baixando' => ({required Object nome}) => 'Lade ${nome} herunter...',
			'comum.baixadoSucesso' => ({required Object nome}) => '${nome} heruntergeladen',
			'comum.salvoOfflineToast' => ({required Object nome}) => '${nome} offline gespeichert!',
			'comum.falhaBaixar' => ({required Object nome}) => 'Fehler beim Laden von ${nome}',
			'comum.semConexao' => 'Keine Internetverbindung.',
			'comum.erroAbrirLink' => 'Link konnte nicht geöffnet werden.',
			'comum.linkCopiado' => 'Link kopiert!',
			'comum.abrirLink' => 'LINK ÖFFNEN',
			'comum.acessar' => 'ÖFFNEN ',
			'comum.verificandoAtualizacoes' => 'Suche nach Updates...',
			'comum.erroVerificarAtualizacoes' => 'Fehler beim Prüfen auf Updates. Bitte später erneut versuchen.',
			'comum.concluidoComFalhas' => ({required Object falhas}) => 'Mit Fehlern abgeschlossen: ${falhas}',
			'comum.catalogoAtualizadoSucesso' => 'Katalog erfolgreich aktualisiert!',
			'comum.catalogoJaAtualizado' => 'Katalog ist bereits aktuell.',
			'comum.nenhumCroquiPrecisavaAtualizar' => 'Keine Topos mussten aktualisiert werden.',
			'comum.croquisAtualizados' => 'Topos wurden aktualisiert!',
			'comum.sincronizandoServing' => 'Synchronisiere mit Server...',
			'comum.semConexaoServing' => 'Keine Verbindung zum Server.',
			'comum.erroSincronizarServing' => 'Synchronisierung fehlgeschlagen. Bitte später erneut versuchen.',
			'comum.sincronizadoComFalhas' => ({required Object falhas}) => 'Synchronisiert mit Fehlern bei: ${falhas}',
			'comum.catalogoAtualizadoServing' => 'Katalog vom Server aktualisiert!',
			'comum.catalogoJaRecenteServing' => 'Katalog ist bereits auf dem neuesten Stand.',
			'comum.versaoDesatualizadaToast' => 'Deine Aresta-Version ist veraltet. Bitte aktualisiere die App, um weiterhin Topos zu laden.',
			'comum.guiaAtualizadoToast' => ({required Object nome}) => 'Der Führer für ${nome} wurde aktualisiert!',
			'comum.erroSincronizarDadosToast' => 'Fehler beim Synchronisieren. Bitte später erneut versuchen.',
			'comum.croquisBaixadosAtualizadosToast' => 'Deine gespeicherten Topos wurden aktualisiert!',
			'comum.atualizadoAgora' => 'gerade aktualisiert',
			'comum.enviarFeedbackTooltip' => 'Feedback / Fehler melden',
			'comum.feedbackIndisponivelDev' => 'Feedback ist in dieser Entwicklungsumgebung nicht verfügbar.',
			'comum.sincronizarServingTooltip' => 'Mit Server synchronisieren',
			'comum.buscarPicosHint' => 'Klettergebiete suchen...',
			'comum.mapaGeral' => 'Übersichtskarte',
			'comum.fecharCaixaAlta' => 'SCHLIESSEN',
			'comum.notifBaixandoPct' => ({required Object pct}) => 'Wird geladen... ${pct}%',
			'comum.notifCroquiSalvoOffline' => '✓ Topo für die Offline-Nutzung gespeichert.',
			'comum.notifFalhaBaixarCroqui' => 'Topo-Download fehlgeschlagen. Verbindung prüfen.',
			'comum.aplicarResultados' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(n, one: 'Anwenden (1 Treffer)', other: 'Anwenden (${n} Treffer)', ), 
			'comum.atualizadoHaAnos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(n, one: 'vor 1 Jahr aktualisiert', other: 'vor ${n} Jahren aktualisiert', ), 
			'comum.atualizadoHaMeses' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(n, one: 'vor 1 Monat aktualisiert', other: 'vor ${n} Monaten aktualisiert', ), 
			'comum.atualizadoHaDias' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(n, one: 'vor 1 Tag aktualisiert', other: 'vor ${n} Tagen aktualisiert', ), 
			'comum.atualizadoHaHoras' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(n, one: 'vor 1 Stunde aktualisiert', other: 'vor ${n} Stunden aktualisiert', ), 
			'comum.atualizadoHaMinutos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(n, one: 'vor 1 Minute aktualisiert', other: 'vor ${n} Minuten aktualisiert', ), 
			'comunidade.sobreTimeTitulo' => 'ÜBER DAS TEAM',
			'comunidade.sobreTimeSub' => 'Lerne die Entwickler und Mitwirkenden hinter Aresta kennen.',
			'comunidade.whatsappTitulo' => 'WHATSAPP-GRUPPE',
			'comunidade.whatsappSub' => 'Fragen stellen, Ideen teilen und Neuigkeiten erhalten.',
			'comunidade.instagramTitulo' => 'OFFIZIELLES INSTAGRAM',
			'comunidade.instagramSub' => 'Neuigkeiten, Updates und Blicke hinter die Kulissen.',
			'comunidade.linkedinTitulo' => 'PROJEKT-LINKEDIN',
			'comunidade.linkedinSub' => 'Meilensteine und Projektneuigkeiten von Aresta.',
			'comunidade.githubTitulo' => 'ARESTA AUF GITHUB',
			'comunidade.githubSub' => 'Entdecke unsere Open-Source-Repositories auf GitHub.',
			'comunidade.termosTitulo' => 'Nutzungsbedingungen & Datenschutz',
			'comunidade.termosSub' => 'Eigenverantwortung beim Klettern und Offline-Datenschutz.',
			'comunidade.rodapeVersao' => ({required Object versao}) => 'Aresta Climb v${versao} • Open Beta',
			'comunidade.iniciativaLivre' => 'Eine unabhängige Initiative für freies Klettern.',
			'comunidade.termosModalHeader' => 'BEDINGUNGEN & DATENSCHUTZ',
			'comunidade.politicaModalHeader' => 'DATENSCHUTZERKLÄRUNG',
			'comunidade.timeConhecaSubtitulo' => 'WER ARESTA PFLEGT',
			'comunidade.timeToqueFotoLinhaTempo' => 'Tippe auf eine Person, um Beitrag und Zeitraum im Projekt zu sehen',
			'comunidade.timePeriodoAtividade' => ({required Object inicio, required Object fim}) => 'Im Projekt von ${inicio} bis ${fim}',
			'comunidade.timePeriodoAtePresente' => ({required Object inicio}) => 'Im Projekt seit ${inicio} bis heute',
			'comunidade.timePresente' => 'heute',
			'comunidade.timeFecharLinhaTempo' => 'Details schließen',
			'comunidade.timeAreaCodigo' => 'Code',
			'comunidade.timeAreaDesign' => 'Design',
			'comunidade.timeAreaMarketing' => 'Marketing',
			'comunidade.timeAreaGrowth' => 'Growth',
			'comunidade.timeOutrosContribuidoresTitulo' => 'WEITERE MITWIRKENDE',
			'comunidade.timeOutrosContribuidoresSubtitulo' => 'Menschen, die in früheren Phasen zum Aufbau von Aresta beigetragen haben.',
			'comunidade.timeMantenedoresTitulo' => 'TOPO-PFLEGER & AUTOREN',
			'comunidade.timeMantenedoresSubtitulo' => 'Erschließer, Autoren und lokale Klettervereine, die die in Aresta erfassten Gebiete kartieren, einrichten und pflegen.',
			'comunidade.timeMantenedoresReivindicar' => 'Bist du Autor eines Topos? So übernimmst du die offizielle Freigabe',
			'comunidade.timeMantenedoresVerTodos' => ({required Object n}) => 'Alle ${n} Topos anzeigen',
			'comunidade.timeMantenedoresMostrarMenos' => 'Weniger anzeigen',
			'comunidade.timeResumos.eduardo' => 'Entwickelte das App-Erlebnis von Aresta — darunter den interaktiven 3D/2D-Globus und Offline-Karten, die Navigation durch Gebiete, Sektoren und Topos, Kletterprofil und Tourenbuch, Sicherheitswarnungen der Community, Mehrsprachigkeit sowie die Wetter- und Feuer-Ebenen.',
			'comunidade.timeResumos.evandro' => 'Leitete Marketing, Öffentlichkeitsarbeit und Growth von Aresta — betreute Instagram und LinkedIn des Projekts, erstellte die Landingpage unter arestaclimb.com, dokumentierte Produktausrichtung und Kletterprofile und verfasste die Studie Aresta Intelligence über Nutzertypen und Zukunftsperspektiven.',
			'comunidade.timeResumos.lorena' => 'Prägte das visuelle Erscheinungsbild und das Interface-Design von Aresta — legte die Farbpalette fest, entwarf den Prototyp für das aktuelle Aussehen der App, leitete eine zweite Prototyping-Runde mit Usability-Verbesserungen und brachte laufend Designvorschläge für die gesamte App ein.',
			'comunidade.timeResumos.renato' => 'Entwarf das durchgängige technische Fundament des Aresta-Ökosystems — entwickelte die Offline-First-Synchronisations-Engine, Datenverträge und APIs, Backend-Dienste, den Topo-Editor für Desktop und Web sowie die automatisierten Katalog- und CI-Pipelines.',
			'configuracoes.titulo' => 'Einstellungen',
			'configuracoes.idiomaTitulo' => 'SPRACHE',
			'configuracoes.idiomaSubtitulo' => 'Wechsle sofort die Anzeigesprache der gesamten App.',
			'configuracoes.aparenciaTitulo' => 'DARSTELLUNG',
			'configuracoes.aparenciaSub' => 'App-Design anpassen.',
			'configuracoes.escolherTemaManual' => 'Design manuell wählen',
			'configuracoes.temaEscuro' => 'DUNKEL',
			'configuracoes.perfilCadernetaTitulo' => 'PROFIL & TOURENBUCH',
			'configuracoes.perfilCadernetaSub' => 'Profil und Tourenbuch ein- oder ausblenden, ohne lokale Daten zu löschen.',
			'configuracoes.exibirPerfilSwitch' => 'Profil & Tourenbuch anzeigen',
			'configuracoes.exploracaoClimaBetaTitulo' => '3D-KARTE & WETTER (EXPERIMENTELL)',
			'configuracoes.exploracaoClimaBetaSub' => 'Ersetzt die klassische Karte durch die experimentelle 3D/2D-Karte mit Regen- und Feuerradar im Entdecken-Tab und aktiviert die Felsfeuchte-Anzeige auf Gebietsseiten.',
			'configuracoes.exploracaoClimaBetaSwitch' => 'Neues Entdecken & Feuchteanzeige aktivieren',
			'configuracoes.conectarEditorTitulo' => 'Editor verbinden',
			'configuracoes.conectarEditorInstrucao' => 'Gib den 8-stelligen Code aus dem Desktop-Editor ein oder scanne den QR-Code.',
			'configuracoes.conectarEditorHint' => 'z. B. k9x2-p83a oder vollständige URL',
			'configuracoes.escanearQrBtn' => 'QR-CODE SCANNEN',
			'configuracoes.comoFuncionaEditor' => 'Wie funktioniert der Desktop-Editor? Mehr erfahren',
			'configuracoes.conectarBtn' => 'VERBINDEN',
			'configuracoes.modoExperimentalTitulo' => 'EXPERIMENTELLER / VORSCHAU-MODUS',
			'configuracoes.modoExperimentalSub' => 'Live-Synchronisierung mit dem Desktop-Editor aktiv.',
			'configuracoes.voltarModoOficialBtn' => 'ZURÜCK ZUM OFFIZIELLEN MODUS',
			'configuracoes.modoOficialTitulo' => 'OFFIZIELLER MODUS',
			'configuracoes.modoOficialSub' => 'Verbunden mit dem offiziellen Aresta-Climb-Katalog. Verbinde den Desktop-Editor für Live-Vorschauen.',
			'configuracoes.conectarEditorPreviaBtn' => 'MIT EDITOR / VORSCHAU VERBINDEN',
			'configuracoes.comoFazerSaibaMais' => 'Wie geht das? Mehr erfahren',
			'configuracoes.voltandoOficialToast' => 'Wechsle zum offiziellen Katalog...',
			'configuracoes.reativandoExpToast' => 'Stelle lokale Vorschau-Daten wieder her...',
			'configuracoes.reativarExpBtn' => 'VORSCHAU-MODUS REAKTIVIEREN',
			'configuracoes.apagarTudoTitulo' => 'Alles löschen?',
			'configuracoes.apagarTudoCorpo' => 'Dadurch werden der Vorschau-Index und alle darin geladenen Gebiete dauerhaft gelöscht. Fortfahren?',
			'configuracoes.apagarTudoBtn' => 'ALLES LÖSCHEN',
			'configuracoes.ambienteExpLimpoToast' => 'Vorschau-Daten gelöscht.',
			'configuracoes.limparExpBtn' => 'VORSCHAU-DATEN LÖSCHEN',
			'configuracoes.conectadoEditorToast' => 'Mit Editor-Repository verbunden!',
			'configuracoes.erroIndiceStatus' => ({required Object status}) => 'Fehler: Index nicht erreichbar (Status ${status})',
			'configuracoes.erroConexaoUrl' => 'Verbindungsfehler: URL prüfen',
			'configuracoes.testarObsolescenciaBtn' => 'VERALTUNGSHINWEIS TESTEN',
			'configuracoes.testarBloqueioBtn' => 'SPERRBILDSCHIRM TESTEN',
			'explorar.viagemSheetTitulo' => 'Reisezeitschätzung',
			'explorar.viagemSheetTempoMedioRotulo' => 'Durchschnittszeit (normaler Verkehr)',
			'explorar.viagemSheetDistanciaEstradaRotulo' => 'Straßenentfernung',
			'explorar.viagemSheetNotaExplicativa' => 'Offline anhand der Straßen und Tempolimits von OpenStreetMap ab deinem aktuellen Standort berechnet. Echtzeitverkehr ist nicht enthalten — zu Stoßzeiten kann es länger dauern.',
			'explorar.viagemSheetVerTransitoMapsBtn' => 'Verkehr in Google Maps ansehen',
			'explorar.viagemSheetFecharBtn' => 'Verstanden',
			'explorar.buscaHint' => 'Gebiet, Stadt oder Route suchen...',
			'explorar.trocarServing' => 'Server wechseln',
			'explorar.ateKm' => ({required Object km}) => 'Bis ${km} km',
			'explorar.viasBrasileiro' => 'Routen (BR-Skala)',
			'explorar.boulderEscalaV' => 'Boulder (V-Skala)',
			'explorar.filtrosOrdenacao' => 'Filter & Sortierung',
			'explorar.ordenacaoSecao' => 'SORTIERUNG',
			'explorar.maisProximos' => 'Nächstgelegene',
			'explorar.alfabeticoAZ' => 'Alphabetisch (A-Z)',
			'explorar.maisEscaladas' => 'Meiste Routen',
			'explorar.modalidadesSecao' => 'DISZIPLINEN',
			'explorar.dificuldadeSecao' => 'SCHWIERIGKEIT IM KATALOG',
			'explorar.alcanceSecao' => 'UMKREIS & VERFÜGBARKEIT',
			'explorar.salvosOffline' => 'Offline gespeichert',
			'explorar.verNPicos' => ({required Object total}) => '${total} Gebiete anzeigen',
			'explorar.modoMapa' => 'Karte',
			'explorar.modoDividir' => 'Geteilt',
			'explorar.modoLista' => 'Liste',
			'explorar.contagemPicos' => ({required Object n}) => '${n} GEBIETE',
			'explorar.verNoMapa' => 'AUF KARTE ANSEHEN',
			'explorar.nenhumPicoEncontrado' => 'Kein Felsgebiet gefunden.',
			'explorar.setorPrincipal' => 'Hauptsektor',
			'explorar.acimaDoMar' => ({required Object metros}) => '${metros} m ü. d. Meer',
			'explorar.botaoClimaMapa' => 'Regen & Feuer',
			'explorar.avisoClimaTitulo' => 'Nutzungshinweis',
			'explorar.avisoClimaCorpo' => 'Aresta kombiniert 3 beobachtete Radar-, Regenmesser- und Brandquellen (RainViewer, CEMADEN, INPE BDQueimadas) und 3 öffentliche Ressourcen aus NASA-Missionen (FIRMS VIIRS/MODIS, SRTM 30m, Blue Marble), aktualisiert alle 10 Minuten. Die Genauigkeit dieser Daten wird noch mit unabhängigen Stationen überprüft. Nutze dieses Werkzeug als Orientierungshilfe statt als absolute Wahrheit.',
			'explorar.avisoClimaConfirmar' => 'OK, auf Karte zeigen',
			'explorar.botaoVerEstatisticasClima' => 'Quellen ansehen',
			'explorar.climaAtualizadoAgora' => 'Gerade aktualisiert',
			'explorar.climaAtualizadoHaMin' => ({required Object min}) => 'Vor ${min} Min. aktualisiert',
			'explorar.climaDadosAntigosHaMin' => ({required Object min}) => 'Veraltete Daten (${min} Min.)',
			'explorar.climaRadarIndisponivelDesde' => ({required Object hora}) => 'Radar nicht verfügbar seit ${hora}',
			'feedback.perguntaTipo' => 'Worum geht es bei deinem Feedback?',
			'feedback.sobreCroqui' => 'Zum Topo',
			'feedback.sobreApp' => 'Zur App',
			'feedback.hintDescricao' => 'Problem oder Vorschlag beschreiben...',
			'feedback.avisoPublico' => 'Öffentliches Feedback. Es werden keine persönlichen Daten veröffentlicht.',
			'feedback.enviarBtn' => 'Senden',
			'feedback.navegar' => 'Navigieren',
			'feedback.desenhar' => 'Zeichnen',
			'feedback.recebidoObrigado' => 'Feedback erhalten! Vielen Dank für deine Hilfe zur Verbesserung der App.',
			'feedback.indisponivelSemAtestacao' => 'Automatische Überprüfung auf diesem angepassten Android-System nicht verfügbar. Bitte sende deinen Bericht über unsere Community-Kanäle (WhatsApp oder GitHub)!',
			'home.configuracoesTooltip' => 'Einstellungen',
			'home.sincronizarTooltip' => 'Katalog und Topos synchronisieren',
			'home.boasVindas' => 'WILLKOMMEN!',
			'home.boraPraPedra' => 'AB AN DEN FELS?',
			'home.descricaoHeroi' => 'Der digitale Kletterführer für draußen. Entdecke lokale Sektoren, Routen und Boulder und speichere Topos komplett offline.',
			'home.buscaHint' => 'Gebiete, Sektoren oder Routen suchen...',
			'home.erroAbrirSalvo' => 'Fehler beim Öffnen des gespeicherten Topos. Bitte erneut synchronisieren.',
			'home.croquiNaoSalvoOffline' => 'Dieses Topo ist noch nicht offline gespeichert. Verbinde dich mit dem Internet, um es zu öffnen.',
			'home.maisProximosTitulo' => 'IN DEINER NÄHE',
			'home.permitaLocalizacao' => 'Erlaube den Standortzugriff, um die nächstgelegenen Klettergebiete zu sehen.',
			'home.permitirLocalizacaoBtn' => 'Standort freigeben',
			'home.aguardandoGps' => 'Warte auf GPS-Signal...',
			'home.nenhumPicoLocalizado' => 'Keine Gebiete mit Koordinaten gefunden.',
			'home.verMais' => 'MEHR ANSEHEN',
			'home.comoFunciona' => 'SO FUNKTIONIERT ES',
			'home.guiaRapidoTitulo' => 'ARESTA-SCHNELLSTART',
			'home.guiaRapidoSubtitulo' => 'Alles, was du brauchst – direkt von der App an die Wand.',
			'home.passo1Titulo' => 'GEBIET FINDEN',
			'home.passo1Desc' => 'Sieh dir die Fahrzeit an oder erkunde das 3D/2D-Geoid mit Relief, Live-GPS, Regenradar, Waldbränden und Felsfeuchte.',
			'home.passo2Titulo' => 'OFFLINE SPEICHERN',
			'home.passo2Desc' => 'Öffne jedes Gebiet sofort online oder lade den kompletten Führer herunter – für 100 % Offline-Nutzung am Wandfuß.',
			'home.passo3Titulo' => 'INTERAKTIVES TOPO',
			'home.passo3Desc' => 'Tippe auf Routenlinien im Wandfoto für Grade und Haken und prüfe oder melde Gefahrenhinweise am Fels (🐝, 🪨, 🔩, ⚠️).',
			'home.passo4Titulo' => 'TOURENBUCH & COMMUNITY',
			'home.passo4Desc' => 'Logge Begehungen, stimme über Grade ab und klappe Beta-Videos & Kommentare nur bei Bedarf auf (standardmäßig spoilerfrei).',
			'home.passo5Titulo' => 'DIREKT ZUM START',
			'home.passo5Desc' => 'Tippe auf Zurück für eine Ebene höher oder halte Zurück gedrückt, um direkt zur Startseite zu springen.',
			'home.passo6Titulo' => 'TEILEN',
			'home.passo6Desc' => 'Teile Direktlinks zu Routen, Sektoren und Gebieten mit deiner Seilschaft.',
			'home.conservacaoTitulo' => 'NATURSCHUTZ & ZUGANG',
			'home.conservacaoCorpo' => 'Der Zugang zu den Felsen hängt von Rücksicht, Ethik und Respekt gegenüber Anwohnern und Natur ab. Verantwortungsvolles Klettern hält unsere Gebiete offen.',
			'home.buscaTodos' => 'Alle',
			'home.buscaPicos' => 'Gebiete',
			'home.buscaSetores' => 'Sektoren',
			'home.buscaDica' => 'Tipp: Suche nach Gebieten, Sektoren, Routen oder Graden (z. B. 7a, V4)',
			'home.buscaNenhumResultado' => 'Keine Ergebnisse gefunden.',
			'home.buscaFiltroPrefixo' => ({required Object filtro}) => 'Filter: ${filtro}',
			'home.salvosOfflineTitulo' => ({required Object n}) => 'OFFLINE GESPEICHERT (${n})',
			'home.verTodosCroquis' => 'ALLE ANSEHEN',
			'legal.termosTitulo' => 'Nutzungsbedingungen',
			'legal.politicaTitulo' => 'Datenschutzerklärung',
			'legal.erroTermos' => 'Bedingungen konnten nicht geladen werden. Bitte später erneut versuchen.',
			'legal.erroPolitica' => 'Datenschutzerklärung konnte nicht geladen werden.',
			'legal.bannerAtualizacao' => '🌟 Wir haben unsere Rechtstexte aktualisiert. Bitte lies sie durch und bestätige.',
			'legal.dataAtualizacao' => ({required Object data}) => 'Stand: ${data}',
			'legal.aceitoEm' => ({required Object data, required Object hora}) => 'Akzeptiert am ${data} um ${hora}',
			'legal.concordoCheckbox' => 'Ich habe die Nutzungsbedingungen und die Datenschutzerklärung gelesen und stimme zu.',
			'legal.aceitarContinuar' => 'Akzeptieren & Weiter',
			'legal.selecionarIdiomaTooltip' => 'Sprache ändern',
			'meus_croquis.croquisTitulo' => 'MEINE TOPOS',
			'meus_croquis.croquisSubtitulo' => 'OFFLINE-SPEICHER',
			'meus_croquis.croquisVazio' => 'Noch keine Topos offline gespeichert.',
			'meus_croquis.croquisAbrirOffline' => 'OFFLINE ÖFFNEN',
			'meus_croquis.croquisErroAbrir' => 'Fehler beim Öffnen des Offline-Führers.',
			'meus_croquis.croquisExcluirTitulo' => 'Löschen?',
			'meus_croquis.croquisExcluirPergunta' => ({required Object nome}) => 'Offline-Führer für ${nome} wirklich löschen?',
			'meus_croquis.croquisExcluidoToast' => 'Führer gelöscht.',
			'meus_croquis.croquisErroExcluirToast' => 'Fehler beim Löschen des Führers.',
			'meus_croquis.croquisGuiaRemovidoToast' => 'Führer aus dem Offline-Speicher entfernt.',
			'meus_croquis.offlineSalvarComTamanho' => ({required Object tamanho}) => 'Offline speichern (${tamanho})',
			'meus_croquis.offlineSalvarSemTamanho' => 'Offline speichern',
			'meus_croquis.offlineModoOnlineTitulo' => 'ONLINE-MODUS',
			'meus_croquis.offlineModoOnlineDesc' => 'Du surfst gerade online. Speichere den kompletten Führer für den Einsatz ohne Empfang am Fels.',
			'meus_croquis.offlineBaixandoPct' => ({required Object pct}) => 'LÄDT HERUNTER (${pct}%)...',
			'meus_croquis.offlineSalvarParaPedraTitulo' => 'FÜR DEN FELS SPEICHERN?',
			'meus_croquis.offlineSalvarParaPedraCorpo' => ({required Object nome}) => 'Denk daran: Am Fels gibt es oft keinen Empfang. Speichere ${nome} offline, um Topos und Grade jederzeit abzurufen.',
			'meus_croquis.offlineSairSemSalvar' => 'Ohne Speichern verlassen',
			'meus_croquis.offlineSemConexaoTitulo' => 'DU BIST OFFLINE',
			'meus_croquis.offlineSemConexaoCorpo' => ({required Object nome}) => 'Dieser Inhalt gehört zu ${nome} und ist noch nicht offline auf deinem Gerät gespeichert. Verbinde dich mit dem Internet und versuche es erneut.',
			'meus_croquis.offlineAindaSemConexao' => 'Weiterhin keine Verbindung. Prüfe dein Netz und versuche es erneut.',
			'meus_croquis.offlineTentandoConectar' => 'Verbinde...',
			'meus_croquis.croquisExplorarBtn' => 'Topos entdecken',
			'meus_croquis.resumoArmazenamentoComTamanho' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(qtd, one: '${qtd} Topo gespeichert • ${tamanho} auf dem Gerät', other: '${qtd} Topos gespeichert • ${tamanho} auf dem Gerät', ), 
			'meus_croquis.resumoArmazenamentoSemTamanho' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(qtd, one: '${qtd} Topo auf dem Gerät gespeichert', other: '${qtd} Topos auf dem Gerät gespeichert', ), 
			'meus_croquis.ordenarRecentes' => 'Zuletzt geöffnet',
			'meus_croquis.ordenarMaiorTamanho' => 'Größte zuerst',
			'meus_croquis.ordenarAlfabetica' => 'Alphabetisch',
			'meus_croquis.selecionarBtn' => 'Auswählen',
			'meus_croquis.cancelarSelecaoBtn' => 'Abbrechen',
			'meus_croquis.selecionarTodosBtn' => 'Alle auswählen',
			'meus_croquis.desmarcarTodosBtn' => 'Auswahl aufheben',
			'meus_croquis.selecionadosContagem' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(qtd, zero: 'Kein Topo ausgewählt', one: '${qtd} ausgewählt', other: '${qtd} ausgewählt', ), 
			'meus_croquis.excluirLoteComTamanhoBtn' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(qtd, one: '${qtd} Topo löschen (${tamanho} freigeben)', other: '${qtd} Topos löschen (${tamanho} freigeben)', ), 
			'meus_croquis.excluirLoteSemTamanhoBtn' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(qtd, one: '${qtd} Topo löschen', other: '${qtd} Topos löschen', ), 
			'meus_croquis.excluirLoteDialogoTitulo' => 'Gespeicherte Topos löschen?',
			'meus_croquis.excluirLoteDialogoPerguntaComTamanho' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(qtd, one: '${qtd} gespeichertes Topo löschen und ${tamanho} auf dem Gerät freigeben?', other: '${qtd} gespeicherte Topos löschen und ${tamanho} auf dem Gerät freigeben?', ), 
			'meus_croquis.excluirLoteDialogoPerguntaSemTamanho' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(qtd, one: '${qtd} gespeichertes Topo vom Gerät löschen?', other: '${qtd} gespeicherte Topos vom Gerät löschen?', ), 
			'meus_croquis.excluirLoteSucessoComTamanhoToast' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(qtd, one: '${qtd} Topo gelöscht (${tamanho} freigegeben).', other: '${qtd} Topos gelöscht (${tamanho} freigegeben).', ), 
			'meus_croquis.excluirLoteSucessoSemTamanhoToast' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(qtd, one: '${qtd} Topo gelöscht.', other: '${qtd} Topos gelöscht.', ), 
			'meus_croquis.excluirLoteFalhaParcialToast' => ({required Object falhas}) => 'Einige Führer konnten nicht gelöscht werden (${falhas} fehlgeschlagen).',
			'meus_croquis.croquiEmDownloadBloqueado' => 'Wird aktualisiert',
			'modalidades.esportiva' => 'Sportklettern',
			'modalidades.esportivas' => 'Sportrouten',
			'modalidades.esportivasMinusculo' => 'Sportrouten',
			'modalidades.movel' => 'Trad',
			'modalidades.moveis' => 'Trad-Routen',
			'modalidades.moveisMinusculo' => 'Trad-Routen',
			'modalidades.movelTrad' => 'Trad / Clean',
			'modalidades.boulder' => 'Boulder',
			'modalidades.boulders' => 'Boulder',
			'modalidades.bouldersMinusculo' => 'Boulder',
			'modalidades.multienfiada' => 'Mehrseillänge',
			'modalidades.multienfiadas' => 'Mehrseillängen',
			'modalidades.multiplasEnfiadasMinusculo' => 'Mehrseillängen',
			'modalidades.paredao' => 'Bigwall / Mehrseillänge',
			'modalidades.highline' => 'Highline',
			'modalidades.highlines' => 'Highlines',
			'modalidades.highlinesMinusculo' => 'Highlines',
			'modalidades.mista' => 'Mixed',
			'modalidades.outro' => 'Sonstige',
			'modalidades.outras' => 'Sonstige',
			'modalidades.via' => 'Route',
			'modalidades.vias' => 'Routen',
			'modalidades.viasMinusculo' => 'Routen',
			'modalidades.escaladaMinusculo' => 'Linie',
			'modalidades.escaladasMinusculo' => 'Linien',
			'modalidades.setorMinusculo' => 'Sektor',
			'modalidades.setoresMinusculo' => 'Sektoren',
			'modalidades.setoresCaixaAlta' => 'SEKTOREN',
			'modalidades.deTotal' => ({required Object qtd, required Object total, required Object plural}) => '${qtd} von ${total} ${plural}',
			'modalidades.estiloAVista' => 'Onsight',
			'modalidades.estiloFlash' => 'Flash',
			'modalidades.estiloTrabalhado' => 'Rotpunkt',
			'modalidades.estiloTentativa' => 'Versuch',
			'modalidades.estiloGuiado' => 'Vorstieg',
			'modalidades.estiloTopRope' => 'Toprope',
			'modalidades.estiloSolo' => 'Solo',
			'modalidades.estiloTentativaSingular' => 'Versuch',
			'modalidades.estiloTentativaPlural' => 'Versuche',
			'modalidades.esportivaMinusculo' => 'Sportroute',
			'modalidades.movelMinusculo' => 'Trad-Route',
			'modalidades.boulderMinusculo' => 'Boulder',
			'modalidades.multienfiadaMinusculo' => 'Mehrseillänge',
			'modalidades.multienfiadasMinusculo' => 'Mehrseillängen',
			'modalidades.highlineMinusculo' => 'Highline',
			'navegacao.inicio' => 'START',
			'navegacao.explorar' => 'ENTDECKEN',
			'navegacao.meusCroquis' => 'TOPOS',
			'navegacao.perfil' => 'PROFIL',
			'navegacao.inicioCurto' => 'Start',
			'navegacao.gps' => 'GPS',
			'navegacao.mapaGlobalTitulo' => 'Weltkarte',
			'navegacao.qrTituloPagina' => 'QR-Code scannen',
			'navegacao.qrAponteCamera' => 'Richte die Kamera auf den\nRepository-QR-Code',
			'navegacao.gpsDesligadoUltimaConhecida' => 'GPS ausgeschaltet; zentriere auf letzten bekannten Standort.',
			'navegacao.gpsAtiveAparelho' => 'Aktiviere das Geräte-GPS, um auf deinen Standort zu zentrieren.',
			'navegacao.gpsPermissaoNegada' => 'Standortberechtigung verweigert.',
			'navegacao.gpsSinalIndisponivel' => 'Derzeit konnte kein GPS-Signal empfangen werden.',
			'perfil.escaladorPadrao' => 'Kletterer',
			_ => null,
		} ?? switch (path) {
			'perfil.editarBtn' => 'Profil bearbeiten',
			'perfil.metricaCadenas' => 'BEGEHUNGEN',
			'perfil.metricaTentativas' => 'VERSUCHE',
			'perfil.metricaPicos' => 'GEBIETE',
			'perfil.metricaVias' => 'ROUTEN',
			'perfil.entrarConta' => 'Anmelden',
			'perfil.minhaCaderneta' => 'Mein Tourenbuch',
			'perfil.meusCroquisOffline' => 'Meine Offline-Topos',
			'perfil.dadosPrivacidade' => 'Daten & Datenschutz',
			'perfil.sair' => 'Abmelden',
			'perfil.excluirConta' => 'Konto löschen',
			'perfil.idCopiadoToast' => 'Öffentliche ID kopiert!',
			'perfil.semConexaoExcluir' => 'Keine Internetverbindung. Verbinde dich, um dein Konto zu löschen.',
			'perfil.erroExcluirConta' => 'Konto konnte momentan nicht gelöscht werden.',
			'perfil.dialogEditarTitulo' => 'Profil bearbeiten',
			'perfil.alterarFoto' => 'Profilbild ändern',
			'perfil.tirarFoto' => 'Foto aufnehmen',
			'perfil.escolherGaleria' => 'Aus Galerie wählen',
			'perfil.ajustarFotoTitulo' => 'Foto anpassen',
			'perfil.ajustarFotoDica' => 'Ziehen und zoomen, um im Kreis auszurichten',
			'perfil.confirmarFotoBtn' => 'Foto verwenden',
			'perfil.nomeAtletaLabel' => 'Name des Kletterers',
			'perfil.privacidadeTitulo' => 'Daten & Datenschutz',
			'perfil.privacidadeCorpo' => 'Dein Tourenbuch bleibt privat. Gradstimmen, Kommentare und Warnungen nutzen nur deine öffentliche ID, ohne persönliche Daten offenzulegen.',
			'perfil.idPublicoLabel' => 'ÖFFENTLICHE AUTOR-ID (NANOID)',
			'perfil.copiarIdTooltip' => 'Öffentliche ID kopieren',
			'perfil.sairPergunta' => 'Wirklich abmelden?',
			'perfil.sairCorpo' => 'Dein Tourenbuch und Verlauf bleiben sicher in deinem Konto gespeichert und stehen beim nächsten Anmelden wieder bereit. Offline gespeicherte Topos bleiben auf diesem Gerät verfügbar.',
			'perfil.completarTitulo' => 'Profil vervollständigen',
			'perfil.avisoNomePublico' => 'Andere Nutzer können diesen Namen bei deinen Beiträgen, Kommentaren und Bewertungen sehen.',
			'perfil.usarAvatarPadrao' => 'Standard-Aresta-Avatar verwenden',
			'perfil.clubeAssociacaoLabel' => 'Verein oder Verband (optional)',
			'perfil.clubeOutroLabel' => 'Name des Vereins oder Verbands',
			'perfil.clubePesquisarHint' => 'Verein oder Verband filtern...',
			'perfil.nomeObrigatorioErro' => 'Gib deinen öffentlichen Anzeigenamen ein (bis zu 50 Zeichen).',
			'perfil.concluirCadastroBtn' => 'Speichern und weiter',
			'perfil.privacidadeZonaPerigo' => 'Gefahrenzone',
			'perfil.excluirIntroducaoTitulo' => 'Kontolöschung anfragen',
			'perfil.excluirIntroducaoCorpo' => 'Nichts wird sofort gelöscht. Dein Konto pausiert 7 Tage und du kannst dich jederzeit wieder anmelden, um abzubrechen. Danach ist die Löschung endgültig und wir senden eine Bestätigungs-E-Mail.',
			'perfil.excluirOQueSeraApagadoTitulo' => 'Was nach 7 Tagen gelöscht wird',
			'perfil.excluirPerdaEcossistema' => 'Konto, Profil und Foto (Aresta Climb, Fixalog und Editor) — Sitzungen werden sofort beendet.',
			'perfil.excluirPerdaInteracoes' => 'Stimmen, Kommentare und Warnungen in der App (innerhalb von 30 Min. ausgeblendet).',
			'perfil.excluirPerdaCadernetaVazia' => 'Dein privates Tourenbuch in der Cloud und auf diesem Gerät.',
			'perfil.excluirPerdaCadernetaComDados' => ({required Object cadenas, required Object tentativas, required Object vias}) => 'Privates Tourenbuch (${cadenas} Begehungen · ${tentativas} Versuche · ${vias} Routen).',
			'perfil.excluirOQuePermaneceTitulo' => 'Was erhalten bleibt',
			'perfil.excluirPermaneceContribuicoes' => 'Öffentliche Beiträge auf GitHub (ODbL 1.0 / MPL 2.0) bleiben dort erhalten.',
			'perfil.excluirPermaneceCroquisOffline' => 'Offline-Topos bleiben auf diesem Gerät.',
			'perfil.excluirCheckboxCiencia' => 'Ich verstehe, dass die Löschung nach 7 Tagen endgültig ist.',
			'perfil.excluirInstrucaoNome' => 'Gib deinen Profilnamen zur Bestätigung ein:',
			'perfil.excluirInstrucaoPalavraChave' => 'Gib das Wort unten zur Bestätigung ein:',
			'perfil.excluirCampoHint' => ({required Object alvo}) => 'Gib „${alvo}“ ein',
			'perfil.excluirBtnDefinitivo' => 'Löschung in 7 Tagen planen',
			'perfil.excluirEmAndamento' => 'Kontolöschung wird geplant...',
			'perfil.excluirAgendamentoConfirmado' => ({required Object data}) => 'Löschung geplant. Dein Konto wird ab dem ${data} endgültig gelöscht.',
			'perfil.excluirSemContaAtiva' => 'Kein aktives angemeldetes Konto zum Löschen.',
			'perfil.excluirPerfilNaoEncontrado' => 'Öffentliches Profil in der Cloud nicht gefunden. Vervollständige dein Profil oder versuche es erneut.',
			'perfil.carenciaTitulo' => 'Kontolöschung geplant',
			'perfil.carenciaSubtitulo' => ({required Object data}) => 'Dein Konto wird ab dem ${data} endgültig gelöscht.',
			'perfil.carenciaCorpo' => 'Während der 7-tägigen Karenzzeit bleiben deine App-Beiträge ausgeblendet und der Zugriff gesperrt, bis du die Löschung abbrichst oder dich abmeldest. Nach Abschluss senden wir eine Bestätigungs-E-Mail.',
			'perfil.carenciaCancelarBtn' => 'Löschung abbrechen und zur App',
			'perfil.carenciaCancelando' => 'Löschung wird abgebrochen...',
			'perfil.carenciaSairBtn' => 'Abmelden',
			'perfil.carenciaContaJaExcluida' => 'Dieses Konto wurde bereits endgültig gelöscht und kann nicht wiederhergestellt werden. Melde dich ab, um die App ohne Konto zu nutzen.',
			'perfil.carenciaSessaoExpirada' => 'Deine Sitzung ist abgelaufen. Melde dich ab und erneut an, um die Löschung abzubrechen.',
			'perfil.carenciaSemConexao' => 'Keine Internetverbindung. Verbinde dich, um die Löschung abzubrechen, oder melde dich ab.',
			'perfil.carenciaErroTecnico' => 'Die Löschung konnte momentan nicht abgebrochen werden. Bitte versuche es gleich erneut.',
			'perfil.secaoContaEscaladas' => 'KONTO & KLETTEREIEN',
			'perfil.secaoAplicativoComunidade' => 'APP & COMMUNITY',
			'perfil.conviteLoginSubtitulo' => 'Synchronisiere dein Tourenbuch in der Cloud und beteilige dich mit Bewertungen, Warnungen und Kommentaren.',
			'pico.compartilharTooltip' => 'Gebiet teilen',
			'pico.excluirGuiaTooltip' => 'Führer löschen',
			'pico.buscarBoulderTooltip' => 'Boulder suchen',
			'pico.buscarViaTooltip' => 'Route suchen',
			'pico.cardSetoresTitulo' => 'Sektoren & Routen',
			'pico.cardSetoresSubtitulo' => 'Sektoren, Routen und Boulder mit Filtern und Karten erkunden',
			'pico.cardExplorarTitulo' => 'Gebiet erkunden',
			'pico.cardExplorarSubtitulo' => 'Zustieg, Übersichtskarten, Wetter und nützliche Infos.',
			'pico.cardRegrasTitulo' => 'Regeln & Hinweise',
			'pico.cardRegrasSubtitulo' => 'Naturschutzregeln, Sicherheitshinweise und Kletterethik vor Ort.',
			'pico.cardComunidadeTitulo' => 'Community',
			'pico.cardComunidadeSubtitulo' => 'Social Media, WhatsApp-Gruppe, Partner und lokale Angebote.',
			'pico.cardCreditosSubtitulo' => 'Autoren, Mitwirkende und Danksagungen.',
			'pico.voltarMapaSetor' => 'Zurück zur Sektorkarte',
			'pico.croquiPor' => ({required Object autores}) => 'Topo von ${autores}',
			'pico.infoLocal' => 'Gebietsinformationen',
			'pico.campoNome' => 'Name',
			'pico.campoEstado' => 'Bundesstaat',
			'pico.maisInfoSecao' => 'Weitere Informationen',
			'pico.mapasGerais' => 'Übersichtskarten',
			'pico.nenhumElemento' => 'Keine Einträge verfügbar.',
			'pico.buscarBoulderHint' => 'Boulder (z. B. V4) oder Sektor suchen...',
			'pico.buscarEscaladaHint' => 'Route (z. B. 7a) oder Sektor suchen...',
			'pico.dificuldadePrefixo' => ({required Object grau}) => 'Grad: ${grau}',
			'pico.ultimaAtualizacaoNaoInformada' => 'Letztes Update: Unbekannt',
			'pico.ultimaAtualizacaoHoje' => ({required Object hora}) => 'Letztes Update: Heute um ${hora}',
			'pico.ultimaAtualizacaoOntem' => ({required Object hora}) => 'Letztes Update: Gestern um ${hora}',
			'pico.ultimaAtualizacaoData' => ({required Object data, required Object hora}) => 'Letztes Update: ${data} um ${hora}',
			'pico.subExplorarTitulo' => 'GEBIET ERKUNDEN',
			'pico.subIntroSubtitulo' => 'Überblick und Einführung zum Gebiet.',
			'pico.subSobreLocal' => 'Über das Gebiet',
			'pico.subSobreLocalSubtitulo' => 'Geschichte des Felsmassivs, Erstbegehungen und Besonderheiten.',
			'pico.subComoChegar' => 'Zustieg & Anfahrt',
			'pico.subComoChegarSubtitulo' => 'Wegbeschreibung und Navigation bis zum Wandfuß.',
			'pico.subAbrirMaps' => 'In Google Maps öffnen',
			'pico.subAbrirMapsSubtitulo' => 'Standort anzeigen und Route zum Gebiet berechnen.',
			'pico.subExtrasSubtitulo' => 'Zusätzliche Infos zum Gebiet.',
			'pico.subComunidadeTitulo' => 'COMMUNITY',
			'pico.subInformacoes' => 'Informationen',
			'pico.subAssociacaoLocal' => 'Lokaler Kletterverein',
			'pico.subParceiros' => 'Partner',
			'pico.subComercioLocal' => 'Lokales Gewerbe',
			'pico.subApoieTitulo' => 'GEBIET UNTERSTÜTZEN',
			'pico.subDoacaoPix' => 'Spende per Pix',
			'pico.subDoacaoPixSubtitulo' => ({required Object chave}) => 'Unterstütze Edelstahl-Bohrhaken und Umlenker.\nSchlüssel: ${chave}',
			'pico.subPixCopiadoToast' => 'Pix-Schlüssel kopiert!',
			'pico.subProdutos' => 'Gebiets-Produkte',
			'pico.subPatrocinador' => 'Sponsor werden',
			'pico.subPatrocinadorSubtitulo' => 'Verbinde deine Marke nachhaltig mit dem Klettersport.',
			'pico.subEnviarInfo' => 'Information einsenden',
			'pico.subEnviarInfoSubtitulo' => 'Neue Routen oder Korrekturen vorschlagen.',
			'pico.regrasTitulo' => 'REGELN & HINWEISE',
			'pico.regrasVazio' => 'Keine speziellen Regeln hinterlegt. Bitte beachte die allgemeinen Naturschutz- und Kletterregeln.',
			'pico.gpsEmBreve' => 'GPS-Funktionen folgen in Kürze',
			'pico.setorTituloPagina' => 'SEKTOREN & ROUTEN',
			'pico.setorCompartilharTooltip' => 'Sektor teilen',
			'pico.setorCompartilharGrupoTooltip' => 'Teilgebiet teilen',
			'pico.setorNenhumSetorDisponivel' => 'Kein Sektor verfügbar.',
			'pico.setorNenhumaViaDisponivel' => 'Keine Route verfügbar.',
			'pico.setorNenhumBoulderDisponivel' => 'Kein Boulder verfügbar.',
			'pico.setorNenhumSetorCadastrado' => 'Derzeit sind keine Sektoren oder Routen eingetragen.',
			'pico.setorNenhumSetorFiltrado' => 'Kein Sektor entspricht den gewählten Filtern.',
			'pico.setorNenhumaEscaladaFiltrada' => 'Keine Linie entspricht den gewählten Filtern.',
			'pico.setorVerNoCroqui' => 'Im Topo zeigen',
			'pico.setorAbrirCroquiSemantics' => ({required Object nome}) => 'Topo für Sektor ${nome} öffnen',
			'pico.filtroPadrao' => 'STANDARD',
			'pico.filtroPadraoMisto' => 'Standard',
			'pico.filtroGrau' => 'GRAD',
			'pico.filtroGrauMisto' => 'Grad',
			'pico.filtroAlfabetico' => 'ALPHABETISCH',
			'pico.filtroLocalizacao' => 'Standort',
			'pico.filtroConquistaAutores' => 'Erstbegehung (Erschließer)',
			'pico.filtroApenasClassicas' => 'Nur Klassiker (★)',
			'pico.filtroClassicas' => 'Klassiker (★)',
			'pico.filtroModalidadeInativa' => 'Disziplin inaktiv',
			'pico.filtroTodosGrausFaixa' => ({required Object min, required Object max}) => 'Alle Grade (${min} bis ${max})',
			'pico.filtroTodosGraus' => 'Alle Grade',
			'pico.filtroGrauUnico' => ({required Object grau}) => 'Grad: ${grau}',
			'pico.filtroGrauFaixa' => ({required Object min, required Object max}) => 'Grad: ${min} bis ${max}',
			'pico.filtroConectorA' => 'bis',
			'pico.filtroFaixaGrauVias' => 'Gradbereich (Routen)',
			'pico.filtroFaixaGrauBoulders' => 'Gradbereich (Boulder)',
			'pico.filtroFaixaGrau' => 'Gradbereich',
			'pico.filtroAddSetorOuGrupo' => 'Sektor oder Teilgebiet hinzufügen...',
			'pico.filtroAddSetor' => 'Sektor hinzufügen...',
			'pico.filtroTodosSetoresGruposAdd' => 'Alle Sektoren und Teilgebiete ausgewählt',
			'pico.filtroTodosSetoresAdd' => 'Alle Sektoren ausgewählt',
			'pico.filtroNenhumLocalAtual' => 'Kein Ort in aktuellen Filtern',
			'pico.filtroNenhumSetorAtual' => 'Kein Sektor in aktuellen Filtern',
			'pico.filtroAddConquistador' => 'Erstbegeher hinzufügen...',
			'pico.filtroTodosConquistadoresAdd' => 'Alle Erstbegeher ausgewählt',
			'pico.filtroNenhumConquistadorAtual' => 'Kein Erstbegeher in aktuellen Filtern',
			'pico.croquiMapasInterativosContagem' => ({required Object n}) => 'Interaktive Topos (${n})',
			'pico.croquiAbrirMapaInterativo' => 'Interaktives Topo öffnen',
			'pico.croquiTituloPagina' => 'Interaktives Topo',
			'pico.croquiMaisInfo' => 'Details',
			'pico.croquiVerMapas' => 'Karten',
			'pico.croquiIrParaSetor' => 'Zum Sektor',
			'pico.croquiIrParaGrupo' => 'Zum Teilgebiet',
			'pico.croquiCentralizarTooltip' => 'Bild zentrieren',
			'pico.croquiPaginacaoDe' => ({required Object atual, required Object total}) => '${atual} von ${total}',
			'pico.filtroSecaoFiltros' => 'FILTER',
			'pico.filtroModalidadesTitulo' => 'Disziplinen',
			'pico.setorNenhumaEscaladaFiltrosAtuais' => 'Keine Routen entsprechen den aktiven Filtern.',
			'pico.filtrosAtivos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(n, one: '1 aktiv', other: '${n} aktiv', ), 
			'sistema.modoExperimentalAtivo' => 'EXPERIMENTELLER MODUS AKTIV',
			'sistema.sair' => 'BEENDEN',
			'sistema.sessaoPreviaEncerradaTitulo' => 'Vorschau-Sitzung beendet',
			'sistema.sessaoPreviaEncerradaCorpo' => 'Die Verbindung zum Desktop-Editor wurde getrennt. Wir haben automatisch den offiziellen Aresta-Climb-Katalog wiederhergestellt.',
			'sistema.faseBetaTitulo' => 'Offene Beta-Phase',
			'sistema.faseBetaIntro' => 'Aresta Climb ist eine unabhängige Initiative und wird aktiv gemeinsam mit der Kletter-Community entwickelt.',
			'sistema.faseBetaItem1Titulo' => 'Laufend neue Sektoren & Topos',
			'sistema.faseBetaItem1Corpo' => 'Unsere Datenbank mit Routen, Bouldern, Topos und Karten wächst ständig.',
			'sistema.faseBetaItem2Titulo' => 'Stetige Weiterentwicklung',
			'sistema.faseBetaItem2Corpo' => 'Erweiterte Filter, 3D-Navigation und Performance-Verbesserungen folgen laufend.',
			'sistema.faseBetaItem3Titulo' => 'Gemeinsam mit Kletterern gebaut',
			'sistema.faseBetaItem3Corpo' => 'Dein Feedback direkt vom Fels hilft uns, das Wichtigste zuerst umzusetzen.',
			'sistema.instagramOficial' => 'Offizielles Instagram',
			'sistema.comunidadeWhatsapp' => 'WhatsApp-Community',
			'sistema.enviarSugestao' => 'Vorschlag senden',
			'sistema.rodapeVersaoBeta' => ({required Object versao}) => 'Aresta Climb v${versao} (Open Beta)',
			'sistema.atualizeParaBaixar' => 'Aktualisiere Aresta, um wieder Topos herunterzuladen und zu synchronisieren.',
			'sistema.atualizacaoRecomendada' => 'Update empfohlen: Eine neue Version ist verfügbar.',
			'sistema.atualizar' => 'AKTUALISIEREN',
			'sistema.atualizacaoNecessaria' => 'UPDATE\nERFORDERLICH',
			'sistema.versaoAntigaCorpo' => 'Deine Aresta-Version ist veraltet und wird nicht mehr unterstützt. Bitte aktualisiere die App im Store.',
			'sistema.atualizarAgora' => 'JETZT AKTUALISIEREN',
			'sistema.previaFalhaConectar' => ({required Object codigo}) => 'Verbindung zur Vorschau-Sitzung „${codigo}“ fehlgeschlagen.',
			'sistema.deepLinkNaoEncontrado' => ({required Object uid}) => 'Route oder Sektor für Code „${uid}“ nicht gefunden. Prüfe deine Verbindung oder lade das Gebiet zuerst herunter.',
			'sistema.migracaoVerificando' => 'Prüfe Internetverbindung...',
			'sistema.migracaoBaixando' => 'Lade neuen Topo-Katalog herunter...',
			'sistema.migracaoErro' => 'Datenbank konnte nicht aktualisiert werden. Bitte prüfe deine Internetverbindung.',
			'sistema.migracaoTitulo' => 'DATENBANK-UPDATE',
			'sistema.migracaoCorpo' => 'Diese neue Version enthält strukturelle Verbesserungen am Topo-Katalog und muss einmalig online synchronisiert werden.',
			'sistema.migracaoTentarNovamente' => 'Erneut versuchen',
			'sistema.confirmarPreviaTitulo' => 'Experimentellen Modus aktivieren?',
			'sistema.confirmarPreviaCorpo' => ({required Object alvo}) => 'Du bist dabei, die App mit der experimentellen Sitzung oder dem Server „${alvo}“ zu verbinden. Möchtest du fortfahren?',
			'traducao_croqui.traduzidoPorIa' => 'KI-übersetzt',
			'traducao_croqui.traducaoDesatualizada' => 'Übersetzung möglicherweise veraltet',
			'traducao_croqui.verOriginal' => 'Original anzeigen',
			'traducao_croqui.verTraducao' => 'Übersetzung anzeigen',
			'traducao_croqui.originalEm' => ({required Object idioma}) => 'Original (${idioma})',
			'traducao_croqui.seloIaComAcao' => 'KI-übersetzt · Original anzeigen',
			'traducao_croqui.seloDesatualizadaComAcao' => 'Übersetzung möglicherweise veraltet · Original anzeigen',
			'traducao_croqui.seloExibindoOriginalComAcao' => ({required Object idioma}) => 'Original (${idioma}) · Übersetzung anzeigen',
			'via.classica' => 'KLASSIKER',
			'via.grauMaximo' => 'MAXIMALGRAD',
			'via.grauOficial' => 'OFFIZIELLER GRAD',
			'via.consensoComunidade' => 'COMMUNITY-KONSENS',
			'via.semVotos' => 'Keine Stimmen',
			'via.nAvaliacoes' => ({required Object n}) => '${n} Bewertungen',
			'via.distribuicaoVotos' => ({required Object n}) => 'STIMMENVERTEILUNG (${n})',
			'via.grauJustoCurto' => 'Passend',
			'via.grauJustoZero' => 'Passender Grad (0)',
			'via.grauJustoComNota' => ({required Object grau}) => 'Passend (${grau})',
			'via.registreParaAvaliar' => 'Begehung eintragen, um abzustimmen',
			'via.confirmamGrauPct' => ({required Object pct}) => '${pct}% bestätigen den Grad',
			'via.sugeremGrauPct' => ({required Object pct, required Object sinal}) => '${pct}% schlagen ${sinal} vor',
			'via.linhaNumero' => ({required Object n}) => 'Linie #${n}',
			'via.verNoCroquiInterativo' => 'IM INTERAKTIVEN TOPO ZEIGEN',
			'via.compartilharTooltip' => 'Route teilen',
			'via.reportarAlertaTooltip' => 'Sicherheitswarnung melden',
			'via.alertaRegistradoToast' => 'Sicherheitswarnung gespeichert!',
			'via.comentarioAtualizadoToast' => 'Kommentar aktualisiert!',
			'via.comentarioExcluidoToast' => 'Kommentar gelöscht.',
			'via.ancoragemPrefixo' => ({required Object tipo}) => 'Umlenkung: ${tipo}',
			'via.enfiadasContagem' => ({required Object n}) => 'SEILLÄNGEN (${n})',
			'via.protecoesAbrev' => ({required Object n}) => '${n} Haken',
			'via.movelPrefixo' => ({required Object equip}) => 'Trad: ${equip}',
			'via.historicoConquista' => 'HISTORIE & ERSTBEGEHUNG',
			'via.conquistadores' => 'ERSTBEGEHER',
			'via.abertura' => 'ERSCHLIESSUNG',
			'via.manutencao' => 'SANIERUNG',
			'via.apoieManutencaoPix' => ({required Object chave}) => 'Sanierung unterstützen (Pix: ${chave})',
			'via.pixManutencaoCopiadoToast' => 'Pix-Schlüssel kopiert!',
			'via.videosBetasContagem' => ({required Object n}) => 'VIDEOS & BETA (${n})',
			'via.betasComunidadeContagem' => ({required Object n}) => 'COMMUNITY-BETA (${n})',
			'via.editarComentarioTooltip' => 'Kommentar bearbeiten',
			'via.excluirComentarioTooltip' => 'Kommentar löschen',
			'via.editarComentarioTitulo' => 'Kommentar bearbeiten',
			'via.editarComentarioSubtitulo' => 'Aktualisiere deinen öffentlichen Hinweis oder Beta zu dieser Route.',
			'via.excluirComentarioTitulo' => 'Kommentar löschen?',
			'via.excluirComentarioCorpo' => 'Dein öffentlicher Kommentar wird dauerhaft von dieser Route entfernt.',
			'via.projeto' => 'Projekt',
			'via.mediaPrefixo' => ({required Object media}) => 'Ø ${media}',
			'via.artificialLivre' => ({required Object art, required Object livre}) => 'Techno ${art} (${livre} frei)',
			'via.artificialPuro' => ({required Object art}) => 'Techno ${art}',
			'via.guiaOficialConquistador' => 'Offizieller Führer / Erstbegeher',
			'via.specExtensao' => 'LÄNGE',
			'via.specParede' => 'WANDNEIGUNG',
			'via.specExposicao' => 'ERNSTHAFTIGKEIT',
			'via.specEnfiadas' => 'SEILLÄNGEN',
			'via.specComprimento' => 'GESAMTLÄNGE',
			'via.specMaiorEnfiada' => 'LÄNGSTE SL',
			'via.specDuracao' => 'DAUER',
			'via.specTipo' => 'TYP',
			'via.specDistancia' => 'DISTANZ',
			'via.specAltura' => 'HÖHE',
			'via.specProtecoes' => 'SICHERUNGEN',
			'via.secaoDescricao' => 'Beschreibung',
			'via.secaoPecasMoveis' => 'Mobile Sicherungen',
			'via.secaoRackEquipamento' => 'Rack & Material',
			'via.secaoDescricaoAcesso' => 'Zustiegsbeschreibung',
			'via.secaoDescricaoAncoragem' => 'Umlenkung / Standplatz',
			'via.enfiadaNumero' => ({required Object n}) => '${n}. Seillänge',
			'via.betaEmOrigem' => ({required Object origem}) => 'Beta auf ${origem}',
			'via.assistirVideoBeta' => 'Beta-Video ansehen',
			'via.video' => 'Video',
			'via.consensoEmFormacao' => 'Im Aufbau',
			'via.minimoVotosConsenso' => ({required Object minimo, required Object atual}) => 'Mindestens ${minimo} Stimmen (${atual}/${minimo})',
			_ => null,
		};
	}
}
