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
class TranslationsNl extends Translations with BaseTranslations<AppLocale, Translations> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	TranslationsNl({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.nl,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <nl>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	/// Access flat map
	@override dynamic operator[](String key) => _meta.getTranslation(key) ?? super[key];

	late final TranslationsNl _root = this; // ignore: unused_field

	@override 
	TranslationsNl $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => TranslationsNl(meta: meta ?? this.$meta);

	// Translations
	@override late final _Translations$alerta$nl alerta = _Translations$alerta$nl._(_root);
	@override late final _Translations$auth$nl auth = _Translations$auth$nl._(_root);
	@override late final _Translations$caderneta$nl caderneta = _Translations$caderneta$nl._(_root);
	@override late final _Translations$clima$nl clima = _Translations$clima$nl._(_root);
	@override late final _Translations$compartilhamento$nl compartilhamento = _Translations$compartilhamento$nl._(_root);
	@override late final _Translations$comum$nl comum = _Translations$comum$nl._(_root);
	@override late final _Translations$comunidade$nl comunidade = _Translations$comunidade$nl._(_root);
	@override late final _Translations$configuracoes$nl configuracoes = _Translations$configuracoes$nl._(_root);
	@override late final _Translations$explorar$nl explorar = _Translations$explorar$nl._(_root);
	@override late final _Translations$feedback$nl feedback = _Translations$feedback$nl._(_root);
	@override late final _Translations$home$nl home = _Translations$home$nl._(_root);
	@override late final _Translations$legal$nl legal = _Translations$legal$nl._(_root);
	@override late final _Translations$meus_croquis$nl meus_croquis = _Translations$meus_croquis$nl._(_root);
	@override late final _Translations$modalidades$nl modalidades = _Translations$modalidades$nl._(_root);
	@override late final _Translations$navegacao$nl navegacao = _Translations$navegacao$nl._(_root);
	@override late final _Translations$perfil$nl perfil = _Translations$perfil$nl._(_root);
	@override late final _Translations$pico$nl pico = _Translations$pico$nl._(_root);
	@override late final _Translations$sistema$nl sistema = _Translations$sistema$nl._(_root);
	@override late final _Translations$traducao_croqui$nl traducao_croqui = _Translations$traducao_croqui$nl._(_root);
	@override late final _Translations$via$nl via = _Translations$via$nl._(_root);
}

// Path: alerta
class _Translations$alerta$nl extends Translations$alerta$pt_BR {
	_Translations$alerta$nl._(TranslationsNl root) : this._root = root, super.internal(root);

	final TranslationsNl _root; // ignore: unused_field

	// Translations
	@override String prefixoSemantics({required Object rotulo}) => 'Waarschuwing: ${rotulo}';
	@override String get faunaTitulo => 'Dieren / Fauna';
	@override String get faunaDesc => 'Bijen, wespen, slangen, broedende vogels of andere dieren op de route.';
	@override String get rochaInstavelTitulo => 'Losse rots of greep';
	@override String get rochaInstavelDesc => 'Los blok, gevaarlijke schilfer of greep die kan afbreken.';
	@override String get protecaoPrecariaTitulo => 'Slechte haak / zekering';
	@override String get protecaoPrecariaDesc => 'Loszittende haakplaat, zware roest of beschadigd relais.';
	@override String get exposicaoTitulo => 'Hoge expositie (E4+)';
	@override String get exposicaoDesc => 'Grote runout (E4+), kans op grondval of verre haken.';
	@override String get criadoPorVoce => 'DOOR JOU GEMELD';
	@override String get confirmadoMaisUm => 'BEVESTIGD (+1)';
	@override String reportadoPorEm({required Object autor, required Object data, required Object n}) => 'Gemeld door ${autor} op ${data} • ${n}x bevestigd';
	@override String get entreParaConfirmar => 'Log in bij Profiel om deze waarschuwing te bevestigen of bij te werken.';
	@override String get aindaEstaLa => 'Nog steeds aanwezig?';
	@override String get naoJaResolveu => 'Nee, opgelost';
	@override String get reportadoPorVoceCheck => '✓ Door jou gemeld';
	@override String get confirmadoPorVoceCheck => '✓ Door jou bevestigd';
	@override String get simAindaEstaLa => 'Ja, nog aanwezig';
	@override String get editarBtn => 'Waarschuwing bewerken';
	@override String get excluirBtn => 'Waarschuwing verwijderen';
	@override String get resolvidoToast => 'Waarschuwing gemarkeerd als opgelost.';
	@override String resolvidoNaViaToast({required Object nome}) => 'Waarschuwing op ${nome} gemarkeerd als opgelost.';
	@override String get atualizadoToast => 'Waarschuwing bijgewerkt!';
	@override String get falhaAtualizarToast => 'Kan deze waarschuwing niet bijwerken.';
	@override String get excluidoToast => 'Waarschuwing verwijderd.';
	@override String get editarModalTitulo => 'Routewaarschuwing bewerken';
	@override String get reportarModalTitulo => 'Routewaarschuwing melden';
	@override String get editarModalSub => 'Werk de categorie of details van deze veiligheidswaarschuwing bij.';
	@override String get reportarModalSub => 'Waarschuw andere klimmers voor directe risico\'s op deze lijn.';
	@override String get detalheLabel => 'Korte toelichting (optioneel)';
	@override String get detalheHint => 'Bijv.: Bijennest vlak bij het 3e setje';
	@override String get enviarBtn => 'Waarschuwing sturen';
	@override String get excluirModalTitulo => 'Waarschuwing verwijderen?';
	@override String get excluirModalCorpo => 'Deze veiligheidswaarschuwing wordt definitief van de route verwijderd.';
	@override String get resolvidoStatus => 'Opgelost';
	@override String get marcarResolvido => 'Markeer als opgelost';
	@override String ativoConfirmacoes({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(n,
		one: 'Actief • 1 bevestiging',
		other: 'Actief • ${n} bevestigingen',
	);
}

// Path: auth
class _Translations$auth$nl extends Translations$auth$pt_BR {
	_Translations$auth$nl._(TranslationsNl root) : this._root = root, super.internal(root);

	final TranslationsNl _root; // ignore: unused_field

	// Translations
	@override String get entrarTitulo => 'Inloggen op je account';
	@override String get entrarSubtitulo => 'Log wachtwoordloos in met je sociale account of een 6-cijferige e-mailcode om je klimlogboek te synchroniseren.';
	@override String get continuarGoogle => 'Doorgaan met Google';
	@override String get continuarApple => 'Doorgaan met Apple';
	@override String get continuarEmail => 'Doorgaan met e-mail';
	@override String get voltarOpcoesLogin => 'Andere inlogopties';
	@override String get emailLabel => 'E-mailadres';
	@override String aguardeSegundos({required Object s}) => 'Wacht ${s}s';
	@override String get receberCodigoEmail => 'Code per e-mail sturen';
	@override String get codigo6DigitosLabel => 'Toegangscode';
	@override String get confirmarCodigo => 'Code bevestigen';
	@override String reenviarComSegundos({required Object s}) => 'Opnieuw sturen (${s}s)';
	@override String get reenviarCodigo => 'Code opnieuw sturen';
	@override String get usarOutroEmail => 'Ander e-mailadres gebruiken';
	@override String limiteTemporario({required Object s}) => 'Tijdelijke limiet bereikt. Wacht ${s}s voordat je een nieuwe code aanvraagt.';
	@override String codigoEnviadoPara({required Object email}) => 'We hebben een toegangscode gestuurd naar ${email}. Controleer je inbox en spam.';
	@override String get erroEnviarCodigo => 'Kan toegangscode niet verzenden. Probeer het opnieuw.';
	@override String get erroValidarCodigo => 'Kan toegangscode niet verifiëren. Probeer het opnieuw.';
	@override String get erroGoogle => 'Inloggen met Google mislukt. Probeer het opnieuw.';
	@override String get semContaGoogleDispositivo => 'Geen Google-account gevonden op dit apparaat. Voeg een Google-account toe in de apparaatinstellingen of log in met een e-mailcode.';
	@override String get erroApple => 'Inloggen met Apple mislukt. Probeer het opnieuw.';
	@override String get semConexao => 'Geen internetverbinding. Controleer je bereik en probeer opnieuw.';
	@override String get srvChaveInvalida => 'Ongeldige serversleutel. Probeer het opnieuw.';
	@override String get srvCodigoExpirado => 'De toegangscode is verlopen of ongeldig.';
	@override String get srvEmailInvalido => 'Voer een geldig e-mailadres in.';
	@override String get srvProvedorDesabilitado => 'Inlogprovider is niet ingeschakeld op de server.';
	@override String get srvCredencialInvalida => 'Kan inloggegevens niet valideren op de server.';
	@override String get srvLimiteEnvio => 'Verzendlimiet bereikt. Wacht even en probeer het opnieuw.';
	@override String get srvSessaoExpirada => 'Je sessie is verlopen. Log opnieuw in.';
	@override String get srvContaSuspensa => 'Dit account is opgeschort of uitgeschakeld.';
	@override String get srvCancelado => 'Inloggen geannuleerd.';
	@override String get validacaoCodigo6Digitos => 'Voer de 6- tot 8-cijferige code in die per e-mail is verzonden.';
	@override String get servicoIndisponivel => 'Authenticatieservice is momenteel niet beschikbaar.';
	@override String srvCooldownApos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(n,
		one: 'Om veiligheidsredenen kun je na 1 seconde een nieuwe code aanvragen.',
		other: 'Om veiligheidsredenen kun je na ${n} seconden een nieuwe code aanvragen.',
	);
	@override String srvCooldownCada({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(n,
		one: 'Om veiligheidsredenen kun je elke 1 seconde een nieuwe code aanvragen.',
		other: 'Om veiligheidsredenen kun je elke ${n} seconden een nieuwe code aanvragen.',
	);
}

// Path: caderneta
class _Translations$caderneta$nl extends Translations$caderneta$pt_BR {
	_Translations$caderneta$nl._(TranslationsNl root) : this._root = root, super.internal(root);

	final TranslationsNl _root; // ignore: unused_field

	// Translations
	@override String get estatClimaTituloPagina => 'KLIMAATBRONNEN & VALIDATIE';
	@override String get estatClimaSubtituloHeroi => 'De nauwkeurigheid van de regen- en vuurlaag wordt gevalideerd met weerstations (INMET) en regenmeters (CEMADEN). We publiceren pas een slagingspercentage als het uit de data te reproduceren is.';
	@override String get estatClimaSecaoFontesTitulo => 'SPECIFIEKE DATABRONNEN';
	@override String get estatClimaGrupoFontesMeteo => '4 WEER-, REGENMETER-, RADAR- & MONITORINGBRONNEN';
	@override String get estatClimaGrupoFontesNasa => '3 OPENBARE BRONNEN VAN NASA-MISSIES';
	@override String get estatClimaFonteRainViewerDesc => 'Radar-first grond-Dopplermozaïek (z=7, ~1,1 km/px) en dekkingsmasker voor echte convectieve buien.';
	@override String get estatClimaFonteCemadenDesc => 'Braziliaans netwerk van automatische grondregenmeters met fysieke 10-minutenmetingen, ook voor lage regen onder de radarbundel.';
	@override String get estatClimaFonteInpeDesc => 'INPE BDQueimadas-satellietprogramma voor dagelijkse detectie van natuurbranden in Brazilië.';
	@override String get estatClimaFonteFirmsDesc => 'Orbitale thermische sensoren VIIRS (375 m) en MODIS (1 km) aan boord van Suomi NPP, NOAA-20 en Aqua/Terra.';
	@override String get estatClimaFonteSrtmDesc => 'Shuttle Radar Topography Mission (30 m offline + Supabase voorbewerkt) voor echte rotshoogte, reliëf en hoogtelijnen.';
	@override String get estatClimaFonteBlueMarbleDesc => 'NASA Blue Marble Next Generation satellietbeeld op de wereldbol.';
	@override String get estatClimaAvisoFinal => 'Microklimaten op de wand, sijpelwater in spleten, zonligging en lokale wind beïnvloeden het drogen van de rots. Beoordeel de condities altijd zelf ter plaatse.';
	@override String get tituloPagina => 'MIJN LOGBOEK';
	@override String get ascensaoAtualizadaToast => 'Beklimming bijgewerkt in je logboek!';
	@override String get viaIndisponivelOffline => 'Route is momenteel offline niet beschikbaar.';
	@override String get totalCadenas => 'Totaal getopt';
	@override String get taxaAVistaFlash => 'Onsight/Flash-ratio';
	@override String get maiorGrauVias => 'Hoogste graad (Routes)';
	@override String get maiorGrauBoulders => 'Hoogste graad (Boulders)';
	@override String get piramideTitulo => 'Graadpiramide';
	@override String get nenhumaAscensaoModalidade => 'Nog geen beklimmingen geregistreerd in deze discipline.';
	@override String historicoContagem({required Object n}) => 'Beklimmingshistorie (${n})';
	@override String meusAlertasContagem({required Object n}) => 'Mijn rotswaarschuwingen (${n})';
	@override String get nenhumaAscensaoAinda => 'Nog geen beklimmingen gelogd';
	@override String get nenhumaAscensaoSub => 'Je opgeslagen beklimmingen van routepagina’s verschijnen hier.';
	@override String get editarAscensaoTooltip => 'Beklimming bewerken';
	@override String get excluirAscensaoTooltip => 'Beklimming verwijderen';
	@override String get excluirAscensaoTitulo => 'Beklimming verwijderen?';
	@override String get excluirAscensaoCorpo => 'Deze beklimming wordt definitief uit je logboek verwijderd.';
	@override String get estiloEsportivoLabel => 'Klimstijl';
	@override String get tentativasPegasLabel => 'Pogingen';
	@override String get dataAscensaoLabel => 'Klimdatum';
	@override String get notasPrivadasLabel => 'Privénotities (Crux / Beta)';
	@override String get notasPrivadasHint => 'Bijv.: Linker heelhook bij 3e haak, lang setje meenemen...';
	@override String get cadenaSalvaToast => 'Beklimming opgeslagen in logboek!';
	@override String get tentativaSalvaToast => 'Poging opgeslagen in logboek!';
	@override String get contribuicaoPublica => 'OPENBARE BIJDRAGE';
	@override String get percepcaoGrau => 'Hoe voelde de moeilijkheidsgraad?';
	@override String get betaOpcionalLabel => 'Community-beta (optioneel)';
	@override String get betaOpcionalHint => 'Bijv.: Setje 3 verlengen; linksom lezen in de crux.';
	@override String get conecteParaContribuir => 'Log in bij Profiel om graadstemmen en openbare beta te delen.';
	@override String get editarModalTitulo => 'Beklimming bewerken';
	@override String get registrarModalTitulo => 'Beklimming loggen';
	@override String get salvarEContribuir => 'Opslaan & Delen';
	@override String get salvarNaCaderneta => 'Opslaan in logboek';
	@override String encadenadaEm({required Object data, required Object estilo}) => 'Getopt op ${data} (${estilo})';
	@override String tentativaEm({required Object data}) => 'Poging op ${data}';
	@override String get novaAscensaoBtn => 'Nieuwe beklimming / poging';
	@override String get registrarCadenaBtn => 'Beklimming / poging loggen';
	@override String get verNaCaderneta => 'Bekijk in logboek';
	@override String get votoGrauSomenteCadena => 'Registreer een beklimming (Onsight, Flash of Redpoint) om op de moeilijkheidsgraad te stemmen.';
}

// Path: clima
class _Translations$clima$nl extends Translations$clima$pt_BR {
	_Translations$clima$nl._(TranslationsNl root) : this._root = root, super.internal(root);

	final TranslationsNl _root; // ignore: unused_field

	// Translations
	@override String get seco => 'Droog';
	@override String get possivelmenteUmido => 'Mogelijk vochtig';
	@override String get rochaSecaSemChuva => 'Waarschijnlijk droog · Geen regen dichtbij (4 dagen)';
	@override String chuvaProximaHoje({required Object data}) => 'regen dichtbij vandaag (${data})';
	@override String get notaJanelaQuatroDias => 'Conservatief venster van 4 dagen dat bij elke regenbui in de regio opnieuw start. Controleer de rots ter plaatse.';
	@override String get notaEstimativaSatelite => 'Gebaseerd op regenmeter en radar — lokale lekkage kan variëren.';
	@override String get semMedicao => 'Geen meting';
	@override String get notaSemMedicao => 'Geen regenmeter of radar heeft hier regen gemeten. Controleer de rots ter plaatse.';
	@override String get historicoTitulo => 'Gemeten regen in de afgelopen 14 dagen';
	@override String historicoTotal({required Object mm, required Object medidos, required Object dias}) => '${mm} mm over ${medidos} van ${dias} gemeten dagen';
	@override String historicoMaiorDia({required Object mm, required Object data}) => 'Natste dag: ${mm} mm (${data})';
	@override String historicoFonte({required Object estacao, required Object km}) => 'CEMADEN-regenmeter • ${estacao} • ${km} km';
	@override String get historicoSemPluviometro => 'Geen regenmeter in de buurt — geschiedenis niet beschikbaar voor dit gebied';
	@override String historicoEmFormacao({required Object data}) => 'Geschiedenis in opbouw sinds ${data}';
	@override String get historicoAindaIndisponivel => 'De geschiedenis van gemeten regen is nog niet beschikbaar voor dit gebied.';
	@override String historicoAtualizadoEm({required Object data}) => 'Bijgewerkt op ${data}';
	@override String get historicoDiaSemMedicao => 'Gearceerde dagen: geen meting';
	@override String chuva24h({required Object mm}) => 'Laatste 24 u: ${mm} mm';
	@override String historicoResumoCompacto({required Object mm}) => '${mm} mm gemeten in 14 dagen';
	@override String get chuvaFraca => 'Lichte regen';
	@override String get chuvaModerada => 'Matige regen';
	@override String get chuvaForte => 'Zware regen';
	@override String get tempestadeSevera => 'Zware storm';
	@override String get focoIsolado => 'Geïsoleerde warmtehaard';
	@override String get focoQueimada => 'Brandhaard';
	@override String get incendioAtivo => 'Actieve bosbrand';
	@override String get incendioSevero => 'Zware bosbrand';
	@override String contagemDias({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(n,
		one: '1 dag',
		other: '${n} dagen',
	);
	@override String chuvaProximaDias({required num n, required Object data}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(n,
		one: 'regen dichtbij 1 dag geleden (${data})',
		other: 'regen dichtbij ${n} dagen geleden (${data})',
	);
}

// Path: compartilhamento
class _Translations$compartilhamento$nl extends Translations$compartilhamento$pt_BR {
	_Translations$compartilhamento$nl._(TranslationsNl root) : this._root = root, super.internal(root);

	final TranslationsNl _root; // ignore: unused_field

	// Translations
	@override String confiraPico({required Object pico, required Object loc, required Object url}) => 'Bekijk de topo van ${pico}${loc} op Aresta:\n${url}';
	@override String confiraGrupo({required Object grupo, required Object pico, required Object url}) => 'Bekijk ${grupo} bij ${pico} op Aresta:\n${url}';
	@override String confiraSetor({required Object setor, required Object pico, required Object url}) => 'Bekijk ${setor} bij ${pico} op Aresta:\n${url}';
	@override String confiraEscalada({required Object via, required Object grau, required Object setor, required Object pico, required Object url}) => 'Bekijk ${via}${grau}${setor} bij ${pico} op Aresta:\n${url}';
	@override String get modalTitulo => 'Delen';
	@override String get modalSubtitulo => 'Kies tussen een visuele kaart voor Stories of een klikbare link';
	@override String get btnImagemStories => 'Afbeelding delen (Stories)';
	@override String get btnLinkRapido => 'Link delen (WhatsApp)';
	@override String get linkCopiadoParaStoriesToast => 'Link gekopieerd! Plak hem indien gewenst in de Link-sticker in Stories.';
	@override String get acaoToastCaderneta => 'Delen';
	@override String get seloAscensaoTooltip => 'Beklimming delen';
	@override String get cardTipoPico => 'KLIMGEBIED';
	@override String get cardTipoGrupo => 'SECTORGROEP';
	@override String get cardTipoSetor => 'KLIMSECTOR';
	@override String cardFaixaGraus({required Object faixa}) => 'Graden ${faixa}';
	@override String cardContagemSetores({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(n,
		one: '1 sector',
		other: '${n} sectoren',
	);
	@override String cardContagemEscaladas({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(n,
		one: '1 beklimming',
		other: '${n} beklimmingen',
	);
}

// Path: comum
class _Translations$comum$nl extends Translations$comum$pt_BR {
	_Translations$comum$nl._(TranslationsNl root) : this._root = root, super.internal(root);

	final TranslationsNl _root; // ignore: unused_field

	// Translations
	@override String get seletorIdiomaTitulo => 'APP-TAAL';
	@override String get seletorIdiomaSubtitulo => 'Kies de taal die op alle schermen van Aresta Climb wordt weergegeven.';
	@override String get seletorIdiomaTooltip => 'App-taal wijzigen';
	@override String get voltar => 'Terug';
	@override String get segureParaInicio => 'Ingedrukt houden voor Home';
	@override String get fechar => 'Sluiten';
	@override String get cancelar => 'Annuleren';
	@override String get cancelarCaixaAlta => 'ANNULEREN';
	@override String get salvar => 'Opslaan';
	@override String get salvarAlteracoes => 'Wijzigingen opslaan';
	@override String get excluir => 'Verwijderen';
	@override String get excluirCaixaAlta => 'VERWIJDEREN';
	@override String get entendi => 'BEGREPEN';
	@override String get tentarNovamente => 'Opnieuw proberen';
	@override String get desfazer => 'Ongedaan maken';
	@override String get limpar => 'Wissen';
	@override String get aplicar => 'Toepassen';
	@override String get semNome => 'Naamloos';
	@override String get semNomeCaixaAlta => 'NAAMLOOS';
	@override String get localDesconhecido => 'ONBEKENDE LOCATIE';
	@override String get pico => 'Klimgebied';
	@override String get setor => 'Sector';
	@override String get grupo => 'Deelgebied';
	@override String get offline => 'Offline';
	@override String get salvoOffline => 'Offline opgeslagen';
	@override String get salvoOfflineCaixaAlta => 'OFFLINE OPGESLAGEN';
	@override String get catalogo => 'Catalogus';
	@override String abrindo({required Object titulo}) => '${titulo} openen...';
	@override String baixando({required Object nome}) => '${nome} downloaden...';
	@override String baixadoSucesso({required Object nome}) => '${nome} gedownload';
	@override String salvoOfflineToast({required Object nome}) => '${nome} offline opgeslagen!';
	@override String falhaBaixar({required Object nome}) => 'Downloaden van ${nome} mislukt';
	@override String get semConexao => 'Geen internetverbinding.';
	@override String get erroAbrirLink => 'Kan de link niet openen.';
	@override String get linkCopiado => 'Link gekopieerd!';
	@override String get abrirLink => 'LINK OPENEN';
	@override String get acessar => 'OPENEN ';
	@override String get verificandoAtualizacoes => 'Controleren op updates...';
	@override String get erroVerificarAtualizacoes => 'Fout bij controleren op updates. Probeer het later opnieuw.';
	@override String concluidoComFalhas({required Object falhas}) => 'Voltooid met fouten: ${falhas}';
	@override String get catalogoAtualizadoSucesso => 'Catalogus succesvol bijgewerkt!';
	@override String get catalogoJaAtualizado => 'Catalogus is al up-to-date.';
	@override String get nenhumCroquiPrecisavaAtualizar => 'Geen topo\'s hoefden te worden bijgewerkt.';
	@override String get croquisAtualizados => 'Topo\'s zijn bijgewerkt!';
	@override String get sincronizandoServing => 'Synchroniseren met server...';
	@override String get semConexaoServing => 'Geen verbinding met server.';
	@override String get erroSincronizarServing => 'Fout bij synchroniseren met server. Probeer het later opnieuw.';
	@override String sincronizadoComFalhas({required Object falhas}) => 'Gesynchroniseerd met fouten bij: ${falhas}';
	@override String get catalogoAtualizadoServing => 'Catalogus bijgewerkt vanaf server!';
	@override String get catalogoJaRecenteServing => 'Catalogus heeft al de nieuwste versie.';
	@override String get versaoDesatualizadaToast => 'Je versie van Aresta is verouderd. Werk bij om topo\'s te blijven downloaden.';
	@override String guiaAtualizadoToast({required Object nome}) => 'De gids voor ${nome} is bijgewerkt!';
	@override String get erroSincronizarDadosToast => 'Fout bij synchroniseren van gegevens. Probeer het later opnieuw.';
	@override String get croquisBaixadosAtualizadosToast => 'Je gedownloade topo\'s zijn bijgewerkt!';
	@override String get atualizadoAgora => 'zojuist bijgewerkt';
	@override String get enviarFeedbackTooltip => 'Feedback / Bug melden';
	@override String get feedbackIndisponivelDev => 'Feedback verzenden is niet beschikbaar in deze ontwikkelomgeving.';
	@override String get sincronizarServingTooltip => 'Synchroniseren met server';
	@override String get buscarPicosHint => 'Zoek klimgebieden...';
	@override String get mapaGeral => 'Overzichtskaart';
	@override String get fecharCaixaAlta => 'SLUITEN';
	@override String notifBaixandoPct({required Object pct}) => 'Downloaden... ${pct}%';
	@override String get notifCroquiSalvoOffline => '✓ Topo opgeslagen voor offline gebruik.';
	@override String get notifFalhaBaixarCroqui => 'Downloaden van topo mislukt. Controleer je verbinding.';
	@override String aplicarResultados({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(n,
		one: 'Toepassen (1 resultaat)',
		other: 'Toepassen (${n} resultaten)',
	);
	@override String atualizadoHaAnos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(n,
		one: '1 jaar geleden bijgewerkt',
		other: '${n} jaar geleden bijgewerkt',
	);
	@override String atualizadoHaMeses({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(n,
		one: '1 maand geleden bijgewerkt',
		other: '${n} maanden geleden bijgewerkt',
	);
	@override String atualizadoHaDias({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(n,
		one: '1 dag geleden bijgewerkt',
		other: '${n} dagen geleden bijgewerkt',
	);
	@override String atualizadoHaHoras({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(n,
		one: '1 uur geleden bijgewerkt',
		other: '${n} uur geleden bijgewerkt',
	);
	@override String atualizadoHaMinutos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(n,
		one: '1 minuut geleden bijgewerkt',
		other: '${n} minuten geleden bijgewerkt',
	);
}

// Path: comunidade
class _Translations$comunidade$nl extends Translations$comunidade$pt_BR {
	_Translations$comunidade$nl._(TranslationsNl root) : this._root = root, super.internal(root);

	final TranslationsNl _root; // ignore: unused_field

	// Translations
	@override String get sobreTimeTitulo => 'OVER HET TEAM';
	@override String get sobreTimeSub => 'Maak kennis met de ontwikkelaars en bijdragers achter Aresta.';
	@override String get whatsappTitulo => 'WHATSAPP-GROEP';
	@override String get whatsappSub => 'Doe mee voor vragen, ideeën en nieuws over Aresta.';
	@override String get instagramTitulo => 'OFFICIEEL INSTAGRAM';
	@override String get instagramSub => 'Volg het laatste nieuws, updates en een kijkje achter de schermen.';
	@override String get linkedinTitulo => 'PROJECT LINKEDIN';
	@override String get linkedinSub => 'Volg nieuws, groei en mijlpalen van Aresta.';
	@override String get githubTitulo => 'ARESTA GITHUB';
	@override String get githubSub => 'Bekijk onze open-source repositories op GitHub.';
	@override String get termosTitulo => 'Gebruiksvoorwaarden & Privacy';
	@override String get termosSub => 'Eigen risico bij buitenklimmen en offline-first privacyrichtlijnen.';
	@override String rodapeVersao({required Object versao}) => 'Aresta Climb v${versao} • Open Bèta';
	@override String get iniciativaLivre => 'Een onafhankelijk initiatief voor vrij buitenklimmen.';
	@override String get termosModalHeader => 'VOORWAARDEN & PRIVACY';
	@override String get politicaModalHeader => 'PRIVACYBELEID';
	@override String get timeConhecaSubtitulo => 'WIE ARESTA ONDERHOUDT';
	@override String get timeToqueFotoLinhaTempo => 'Tik op iemand om hun bijdrage en tijd in het project te zien';
	@override String timePeriodoAtividade({required Object inicio, required Object fim}) => 'In het project van ${inicio} tot ${fim}';
	@override String timePeriodoAtePresente({required Object inicio}) => 'In het project sinds ${inicio} tot heden';
	@override String get timePresente => 'heden';
	@override String get timeFecharLinhaTempo => 'Details sluiten';
	@override String get timeAreaCodigo => 'Code';
	@override String get timeAreaDesign => 'Ontwerp';
	@override String get timeAreaMarketing => 'Marketing';
	@override String get timeAreaGrowth => 'Growth';
	@override String get timeOutrosContribuidoresTitulo => 'ANDERE BIJDRAGERS';
	@override String get timeOutrosContribuidoresSubtitulo => 'Mensen die in eerdere fasen hebben bijgedragen aan de bouw van Aresta.';
	@override String get timeMantenedoresTitulo => 'TOPO-BEHEERDERS & AUTEURS';
	@override String get timeMantenedoresSubtitulo => 'Routebouwers, auteurs en lokale klimverenigingen die de gebieden in Aresta in kaart brengen, behaken en onderhouden.';
	@override String get timeMantenedoresReivindicar => 'Ben jij auteur van een topo? Lees hoe je het officiële beheer claimt';
	@override String timeMantenedoresVerTodos({required Object n}) => 'Bekijk alle ${n} topo\'s';
	@override String get timeMantenedoresMostrarMenos => 'Minder tonen';
	@override late final _Translations$comunidade$timeResumos$nl timeResumos = _Translations$comunidade$timeResumos$nl._(_root);
}

// Path: configuracoes
class _Translations$configuracoes$nl extends Translations$configuracoes$pt_BR {
	_Translations$configuracoes$nl._(TranslationsNl root) : this._root = root, super.internal(root);

	final TranslationsNl _root; // ignore: unused_field

	// Translations
	@override String get titulo => 'Instellingen';
	@override String get idiomaTitulo => 'TAAL';
	@override String get idiomaSubtitulo => 'Wijzig direct de weergavetaal van de hele app.';
	@override String get aparenciaTitulo => 'WEERGAVE';
	@override String get aparenciaSub => 'Pas het thema van de app aan.';
	@override String get escolherTemaManual => 'Thema handmatig kiezen';
	@override String get temaEscuro => 'DONKER';
	@override String get perfilCadernetaTitulo => 'PROFIEL & LOGBOEK';
	@override String get perfilCadernetaSub => 'Toon of verberg je profiel en klimlogboek zonder lokale gegevens te wissen.';
	@override String get exibirPerfilSwitch => 'Profiel & Logboek tonen';
	@override String get exploracaoClimaBetaTitulo => '3D-KAART & WEER (EXPERIMENTEEL)';
	@override String get exploracaoClimaBetaSub => 'Vervangt de klassieke kaart door de experimentele 3D/2D-kaart met regen- en vuurradar op het tabblad Ontdekken en schakelt de rotsvochtindicator in.';
	@override String get exploracaoClimaBetaSwitch => 'Nieuw Ontdekken & vochtindicator inschakelen';
	@override String get conectarEditorTitulo => 'Editor verbinden';
	@override String get conectarEditorInstrucao => 'Voer de 8-cijferige code uit de Desktop Editor in of scan de QR-code.';
	@override String get conectarEditorHint => 'bijv. k9x2-p83a of volledige URL';
	@override String get escanearQrBtn => 'QR-CODE SCANNEN';
	@override String get comoFuncionaEditor => 'Hoe werkt de Desktop Editor? Meer info';
	@override String get conectarBtn => 'VERBINDEN';
	@override String get modoExperimentalTitulo => 'EXPERIMENTELE / VOORBEELDMODUS';
	@override String get modoExperimentalSub => 'Live gesynchroniseerde topo\'s bekijken vanuit de Desktop Editor.';
	@override String get voltarModoOficialBtn => 'TERUG NAAR OFFICIËLE MODUS';
	@override String get modoOficialTitulo => 'OFFICIËLE MODUS';
	@override String get modoOficialSub => 'Verbonden met de officiële Aresta Climb-catalogus. Verbind met de Desktop Editor om nieuwe topo\'s live te testen.';
	@override String get conectarEditorPreviaBtn => 'VERBINDEN MET EDITOR / PREVIEW';
	@override String get comoFazerSaibaMais => 'Hoe werkt dit? Meer info';
	@override String get voltandoOficialToast => 'Terugkeren naar officiële catalogus...';
	@override String get reativandoExpToast => 'Lokale voorbeeldgegevens herstellen...';
	@override String get reativarExpBtn => 'VOORBEELDMODUS HERACTIVEREN';
	@override String get apagarTudoTitulo => 'Alles wissen?';
	@override String get apagarTudoCorpo => 'Hiermee worden de voorbeeldindex en alle daarin gedownloade gebieden definitief gewist. Doorgaan?';
	@override String get apagarTudoBtn => 'ALLES WISSEN';
	@override String get ambienteExpLimpoToast => 'Voorbeeldomgeving gewist.';
	@override String get limparExpBtn => 'VOORBEELDGEGEVENS WISSEN';
	@override String get conectadoEditorToast => 'Verbonden met editor-repository!';
	@override String erroIndiceStatus({required Object status}) => 'Fout: Index niet bereikbaar (Status ${status})';
	@override String get erroConexaoUrl => 'Verbindingsfout: Controleer de URL';
	@override String get testarObsolescenciaBtn => 'VEROUDERINGSWAARSCHUWING TESTEN';
	@override String get testarBloqueioBtn => 'BLOKKEERSCHERM TESTEN';
}

// Path: explorar
class _Translations$explorar$nl extends Translations$explorar$pt_BR {
	_Translations$explorar$nl._(TranslationsNl root) : this._root = root, super.internal(root);

	final TranslationsNl _root; // ignore: unused_field

	// Translations
	@override String get viagemSheetTitulo => 'Reistijdschatting';
	@override String get viagemSheetTempoMedioRotulo => 'Gemiddelde tijd (normaal verkeer)';
	@override String get viagemSheetDistanciaEstradaRotulo => 'Afstand over de weg';
	@override String get viagemSheetNotaExplicativa => 'Offline berekend via OpenStreetMap-wegen en snelheidslimieten vanaf je huidige locatie. Live verkeer is niet inbegrepen — tijdens de spits kan de rit langer duren.';
	@override String get viagemSheetVerTransitoMapsBtn => 'Verkeer bekijken in Google Maps';
	@override String get viagemSheetFecharBtn => 'Begrepen';
	@override String get buscaHint => 'Zoek gebied, stad of route...';
	@override String get trocarServing => 'Server wisselen';
	@override String ateKm({required Object km}) => 'Tot ${km} km';
	@override String get viasBrasileiro => 'Routes (BR-schaal)';
	@override String get boulderEscalaV => 'Boulder (V-schaal)';
	@override String get filtrosOrdenacao => 'Filters & Sorteren';
	@override String get ordenacaoSecao => 'SORTEREN OP';
	@override String get maisProximos => 'Dichtstbijzijnde';
	@override String get alfabeticoAZ => 'Alfabetisch (A-Z)';
	@override String get maisEscaladas => 'Meeste routes';
	@override String get modalidadesSecao => 'DISCIPLINES';
	@override String get dificuldadeSecao => 'MOEILIJKHEID IN CATALOGUS';
	@override String get alcanceSecao => 'BEREIK & BESCHIKBAARHEID';
	@override String get salvosOffline => 'Offline opgeslagen';
	@override String verNPicos({required Object total}) => '${total} gebieden bekijken';
	@override String get modoMapa => 'Kaart';
	@override String get modoDividir => 'Splitsen';
	@override String get modoLista => 'Lijst';
	@override String contagemPicos({required Object n}) => '${n} GEBIEDEN';
	@override String get verNoMapa => 'BEKIJK OP KAART';
	@override String get nenhumPicoEncontrado => 'Geen klimgebied gevonden.';
	@override String get setorPrincipal => 'Hoofdsector';
	@override String acimaDoMar({required Object metros}) => '${metros} m boven zeeniveau';
	@override String get botaoClimaMapa => 'Regen & Vuur';
	@override String get avisoClimaTitulo => 'Gebruikswaarschuwing';
	@override String get avisoClimaCorpo => 'Aresta combineert 3 waargenomen radar-, regenmeter- en brandbronnen (RainViewer, CEMADEN, INPE BDQueimadas) en 3 openbare bronnen van NASA-missies (FIRMS VIIRS/MODIS, SRTM 30m, Blue Marble), elke 10 minuten bijgewerkt. We valideren de nauwkeurigheid van deze informatie nog met onafhankelijke stations. Gebruik dit hulpmiddel als referentie in plaats van absolute waarheid.';
	@override String get avisoClimaConfirmar => 'OK, toon op kaart';
	@override String get botaoVerEstatisticasClima => 'Bronnen bekijken';
	@override String get climaAtualizadoAgora => 'Zojuist bijgewerkt';
	@override String climaAtualizadoHaMin({required Object min}) => '${min} min geleden bijgewerkt';
	@override String climaDadosAntigosHaMin({required Object min}) => 'Verouderde gegevens (${min} min)';
	@override String climaRadarIndisponivelDesde({required Object hora}) => 'Radar niet beschikbaar sinds ${hora}';
}

// Path: feedback
class _Translations$feedback$nl extends Translations$feedback$pt_BR {
	_Translations$feedback$nl._(TranslationsNl root) : this._root = root, super.internal(root);

	final TranslationsNl _root; // ignore: unused_field

	// Translations
	@override String get perguntaTipo => 'Waar gaat je suggestie over?';
	@override String get sobreCroqui => 'Over de Topo';
	@override String get sobreApp => 'Over de App';
	@override String get hintDescricao => 'Beschrijf het probleem of je idee...';
	@override String get avisoPublico => 'Openbare feedback. Er worden geen privégegevens gedeeld.';
	@override String get enviarBtn => 'Versturen';
	@override String get navegar => 'Navigeren';
	@override String get desenhar => 'Tekenen';
	@override String get recebidoObrigado => 'Feedback ontvangen! Heel erg bedankt voor het helpen verbeteren van de app.';
	@override String get indisponivelSemAtestacao => 'Automatische verificatie is niet beschikbaar op dit aangepaste Android-systeem. Stuur je melding via onze communitykanalen (WhatsApp of GitHub)!';
}

// Path: home
class _Translations$home$nl extends Translations$home$pt_BR {
	_Translations$home$nl._(TranslationsNl root) : this._root = root, super.internal(root);

	final TranslationsNl _root; // ignore: unused_field

	// Translations
	@override String get configuracoesTooltip => 'Instellingen';
	@override String get sincronizarTooltip => 'Catalogus en topo\'s synchroniseren';
	@override String get boasVindas => 'WELKOM!';
	@override String get boraPraPedra => 'KLAAR VOOR DE ROTS?';
	@override String get descricaoHeroi => 'De ultieme gids voor buitenklimmen. Ontdek lokale sectoren, routes en boulders en sla topo\'s volledig offline op.';
	@override String get buscaHint => 'Zoek klimgebieden, sectoren of routes...';
	@override String get erroAbrirSalvo => 'Fout bij openen van opgeslagen topo. Probeer opnieuw te synchroniseren.';
	@override String get croquiNaoSalvoOffline => 'Deze topo is nog niet offline opgeslagen. Maak verbinding met internet om hem te openen.';
	@override String get maisProximosTitulo => 'DICHTST BIJ JOU';
	@override String get permitaLocalizacao => 'Geef locatietoegang om de dichtstbijzijnde klimgebieden te zien.';
	@override String get permitirLocalizacaoBtn => 'Locatie toestaan';
	@override String get aguardandoGps => 'Wachten op GPS-signaal...';
	@override String get nenhumPicoLocalizado => 'Geen klimgebieden met locatie gevonden.';
	@override String get verMais => 'MEER BEKIJKEN';
	@override String get comoFunciona => 'HOE HET WERKT';
	@override String get guiaRapidoTitulo => 'ARESTA SNELGIDS';
	@override String get guiaRapidoSubtitulo => 'Alles wat je nodig hebt om direct van de app naar de rots te gaan.';
	@override String get passo1Titulo => 'VIND HET GEBIED';
	@override String get passo1Desc => 'Bekijk de reistijd of verken de 3D/2D-geoïde met reliëf, live GPS, buienradar, bosbranden en rotsvochtigheid.';
	@override String get passo2Titulo => 'OFFLINE OPSLAAN';
	@override String get passo2Desc => 'Open elk gebied direct online of download de volledige gids voor 100% offline gebruik onderaan de wand.';
	@override String get passo3Titulo => 'INTERACTIEVE TOPO';
	@override String get passo3Desc => 'Tik op routelijnen op de wandfoto voor graden en haken, en bekijk of meld waarschuwingen op de rots (🐝, 🪨, 🔩, ⚠️).';
	@override String get passo4Titulo => 'LOGBOEK & COMMUNITY';
	@override String get passo4Desc => 'Log beklimmingen, stem over de graad en klap community-video\'s en beta alleen open wanneer jij wilt (standaard spoilervrij).';
	@override String get passo5Titulo => 'SNEL NAAR HOME';
	@override String get passo5Desc => 'Tik op terug voor één stap terug of houd terug ingedrukt om direct naar Home te springen.';
	@override String get passo6Titulo => 'DELEN';
	@override String get passo6Desc => 'Stuur directe links naar routes, sectoren en klimgebieden naar je klimpartners.';
	@override String get conservacaoTitulo => 'NATUURBEHOUD & TOEGANG';
	@override String get conservacaoCorpo => 'Toegang tot klimgebieden hangt af van zorg, ethiek en respect voor lokale gemeenschappen. Verantwoord klimmen houdt onze rotsen open.';
	@override String get buscaTodos => 'Alles';
	@override String get buscaPicos => 'Gebieden';
	@override String get buscaSetores => 'Sectoren';
	@override String get buscaDica => 'Tip: zoek op gebieden, sectoren, routes of graden (bijv. 7a, V4)';
	@override String get buscaNenhumResultado => 'Geen resultaten gevonden.';
	@override String buscaFiltroPrefixo({required Object filtro}) => 'Filter: ${filtro}';
	@override String salvosOfflineTitulo({required Object n}) => 'OFFLINE OPGESLAGEN (${n})';
	@override String get verTodosCroquis => 'ALLES BEKIJKEN';
}

// Path: legal
class _Translations$legal$nl extends Translations$legal$pt_BR {
	_Translations$legal$nl._(TranslationsNl root) : this._root = root, super.internal(root);

	final TranslationsNl _root; // ignore: unused_field

	// Translations
	@override String get termosTitulo => 'Gebruiksvoorwaarden';
	@override String get politicaTitulo => 'Privacybeleid';
	@override String get erroTermos => 'Fout bij laden van voorwaarden. Probeer het later opnieuw.';
	@override String get erroPolitica => 'Fout bij laden van privacybeleid.';
	@override String get bannerAtualizacao => '🌟 Onze juridische documenten zijn bijgewerkt. Lees ze door en bevestig je akkoord.';
	@override String dataAtualizacao({required Object data}) => 'Bijgewerkt op: ${data}';
	@override String aceitoEm({required Object data, required Object hora}) => 'Geaccepteerd op ${data} om ${hora}';
	@override String get concordoCheckbox => 'Ik heb de Gebruiksvoorwaarden en het Privacybeleid gelezen en ga akkoord.';
	@override String get aceitarContinuar => 'Voorwaarden accepteren & doorgaan';
	@override String get selecionarIdiomaTooltip => 'Taal wijzigen';
}

// Path: meus_croquis
class _Translations$meus_croquis$nl extends Translations$meus_croquis$pt_BR {
	_Translations$meus_croquis$nl._(TranslationsNl root) : this._root = root, super.internal(root);

	final TranslationsNl _root; // ignore: unused_field

	// Translations
	@override String get croquisTitulo => 'MIJN TOPO\'S';
	@override String get croquisSubtitulo => 'OFFLINE OPSLAG';
	@override String get croquisVazio => 'Nog geen topo\'s offline opgeslagen.';
	@override String get croquisAbrirOffline => 'OFFLINE OPENEN';
	@override String get croquisErroAbrir => 'Fout bij openen van offline gids.';
	@override String get croquisExcluirTitulo => 'Verwijderen?';
	@override String croquisExcluirPergunta({required Object nome}) => 'Offline gids voor ${nome} verwijderen?';
	@override String get croquisExcluidoToast => 'Gids verwijderd.';
	@override String get croquisErroExcluirToast => 'Fout bij verwijderen van gids.';
	@override String get croquisGuiaRemovidoToast => 'Gids verwijderd uit offline opslag.';
	@override String offlineSalvarComTamanho({required Object tamanho}) => 'Offline opslaan (${tamanho})';
	@override String get offlineSalvarSemTamanho => 'Offline opslaan';
	@override String get offlineModoOnlineTitulo => 'ONLINE MODUS';
	@override String get offlineModoOnlineDesc => 'Je bladert nu online. Sla de volledige gids op om zonder bereik bij de rots te gebruiken.';
	@override String offlineBaixandoPct({required Object pct}) => 'DOWNLOADEN (${pct}%)...';
	@override String get offlineSalvarParaPedraTitulo => 'OPSLAAN VOOR DE ROTS?';
	@override String offlineSalvarParaPedraCorpo({required Object nome}) => 'Denk eraan: bij de rots is vaak geen bereik. Sla de gids op om de topo\'s en graden van ${nome} offline te bekijken.';
	@override String get offlineSairSemSalvar => 'Verlaten zonder opslaan';
	@override String get offlineSemConexaoTitulo => 'JE BENT OFFLINE';
	@override String offlineSemConexaoCorpo({required Object nome}) => 'Deze inhoud hoort bij ${nome} en staat nog niet offline op je toestel. Maak verbinding met internet en probeer het opnieuw.';
	@override String get offlineAindaSemConexao => 'Nog steeds geen internetverbinding. Controleer je netwerk.';
	@override String get offlineTentandoConectar => 'Verbinden...';
	@override String get croquisExplorarBtn => 'Topo\'s verkennen';
	@override String resumoArmazenamentoComTamanho({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(qtd,
		one: '${qtd} topo opgeslagen • ${tamanho} op toestel',
		other: '${qtd} topo\'s opgeslagen • ${tamanho} op toestel',
	);
	@override String resumoArmazenamentoSemTamanho({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(qtd,
		one: '${qtd} topo opgeslagen op toestel',
		other: '${qtd} topo\'s opgeslagen op toestel',
	);
	@override String get ordenarRecentes => 'Recent geopend';
	@override String get ordenarMaiorTamanho => 'Grootste omvang';
	@override String get ordenarAlfabetica => 'Alfabetisch';
	@override String get selecionarBtn => 'Selecteren';
	@override String get cancelarSelecaoBtn => 'Annuleren';
	@override String get selecionarTodosBtn => 'Alles selecteren';
	@override String get desmarcarTodosBtn => 'Selectie wissen';
	@override String selecionadosContagem({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(qtd,
		zero: 'Geen topo\'s geselecteerd',
		one: '${qtd} geselecteerd',
		other: '${qtd} geselecteerd',
	);
	@override String excluirLoteComTamanhoBtn({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(qtd,
		one: '${qtd} topo verwijderen (${tamanho} vrijmaken)',
		other: '${qtd} topo\'s verwijderen (${tamanho} vrijmaken)',
	);
	@override String excluirLoteSemTamanhoBtn({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(qtd,
		one: '${qtd} topo verwijderen',
		other: '${qtd} topo\'s verwijderen',
	);
	@override String get excluirLoteDialogoTitulo => 'Opgeslagen topo\'s verwijderen?';
	@override String excluirLoteDialogoPerguntaComTamanho({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(qtd,
		one: '${qtd} opgeslagen topo verwijderen en ${tamanho} vrijmaken op je toestel?',
		other: '${qtd} opgeslagen topo\'s verwijderen en ${tamanho} vrijmaken op je toestel?',
	);
	@override String excluirLoteDialogoPerguntaSemTamanho({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(qtd,
		one: '${qtd} opgeslagen topo van je toestel verwijderen?',
		other: '${qtd} opgeslagen topo\'s van je toestel verwijderen?',
	);
	@override String excluirLoteSucessoComTamanhoToast({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(qtd,
		one: '${qtd} topo verwijderd (${tamanho} vrijgemaakt).',
		other: '${qtd} topo\'s verwijderd (${tamanho} vrijgemaakt).',
	);
	@override String excluirLoteSucessoSemTamanhoToast({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(qtd,
		one: '${qtd} topo verwijderd.',
		other: '${qtd} topo\'s verwijderd.',
	);
	@override String excluirLoteFalhaParcialToast({required Object falhas}) => 'Sommige gidsen konden niet worden verwijderd (${falhas} mislukt).';
	@override String get croquiEmDownloadBloqueado => 'Nu bijwerken';
}

// Path: modalidades
class _Translations$modalidades$nl extends Translations$modalidades$pt_BR {
	_Translations$modalidades$nl._(TranslationsNl root) : this._root = root, super.internal(root);

	final TranslationsNl _root; // ignore: unused_field

	// Translations
	@override String get esportiva => 'Sportklimmen';
	@override String get esportivas => 'Sportroutes';
	@override String get esportivasMinusculo => 'sportroutes';
	@override String get movel => 'Trad';
	@override String get moveis => 'Trad-routes';
	@override String get moveisMinusculo => 'trad-routes';
	@override String get movelTrad => 'Trad';
	@override String get boulder => 'Boulder';
	@override String get boulders => 'Boulders';
	@override String get bouldersMinusculo => 'boulders';
	@override String get multienfiada => 'Multi-pitch';
	@override String get multienfiadas => 'Multi-pitches';
	@override String get multiplasEnfiadasMinusculo => 'multi-pitches';
	@override String get paredao => 'Big Wall / Multi-pitch';
	@override String get highline => 'Highline';
	@override String get highlines => 'Highlines';
	@override String get highlinesMinusculo => 'highlines';
	@override String get mista => 'Mixed';
	@override String get outro => 'Overig';
	@override String get outras => 'Overige';
	@override String get via => 'Route';
	@override String get vias => 'Routes';
	@override String get viasMinusculo => 'routes';
	@override String get escaladaMinusculo => 'klim';
	@override String get escaladasMinusculo => 'klimmen';
	@override String get setorMinusculo => 'sector';
	@override String get setoresMinusculo => 'sectoren';
	@override String get setoresCaixaAlta => 'SECTOREN';
	@override String deTotal({required Object qtd, required Object total, required Object plural}) => '${qtd} van ${total} ${plural}';
	@override String get estiloAVista => 'Onsight';
	@override String get estiloFlash => 'Flash';
	@override String get estiloTrabalhado => 'Redpoint';
	@override String get estiloTentativa => 'Poging';
	@override String get estiloGuiado => 'Voorklimmen';
	@override String get estiloTopRope => 'Toprope';
	@override String get estiloSolo => 'Solo';
	@override String get estiloTentativaSingular => 'poging';
	@override String get estiloTentativaPlural => 'pogingen';
	@override String get esportivaMinusculo => 'sportroute';
	@override String get movelMinusculo => 'trad-route';
	@override String get boulderMinusculo => 'boulder';
	@override String get multienfiadaMinusculo => 'multi-pitch';
	@override String get multienfiadasMinusculo => 'multi-pitches';
	@override String get highlineMinusculo => 'highline';
}

// Path: navegacao
class _Translations$navegacao$nl extends Translations$navegacao$pt_BR {
	_Translations$navegacao$nl._(TranslationsNl root) : this._root = root, super.internal(root);

	final TranslationsNl _root; // ignore: unused_field

	// Translations
	@override String get inicio => 'HOME';
	@override String get explorar => 'ONTDEKKEN';
	@override String get meusCroquis => 'TOPO\'S';
	@override String get perfil => 'PROFIEL';
	@override String get inicioCurto => 'Home';
	@override String get gps => 'GPS';
	@override String get mapaGlobalTitulo => 'Wereldkaart';
	@override String get qrTituloPagina => 'QR-code scannen';
	@override String get qrAponteCamera => 'Richt de camera op de\nQR-code van de repository';
	@override String get gpsDesligadoUltimaConhecida => 'GPS uitgeschakeld; centreren op laatst bekende locatie.';
	@override String get gpsAtiveAparelho => 'Schakel GPS in op je toestel om op je locatie te centreren.';
	@override String get gpsPermissaoNegada => 'Locatietoestemming geweigerd.';
	@override String get gpsSinalIndisponivel => 'Kon op dit moment geen GPS-signaal ontvangen.';
}

// Path: perfil
class _Translations$perfil$nl extends Translations$perfil$pt_BR {
	_Translations$perfil$nl._(TranslationsNl root) : this._root = root, super.internal(root);

	final TranslationsNl _root; // ignore: unused_field

	// Translations
	@override String get escaladorPadrao => 'Klimmer';
	@override String get editarBtn => 'Profiel bewerken';
	@override String get metricaCadenas => 'TOPS';
	@override String get metricaTentativas => 'POGINGEN';
	@override String get metricaPicos => 'GEBIEDEN';
	@override String get metricaVias => 'ROUTES';
	@override String get entrarConta => 'Inloggen';
	@override String get minhaCaderneta => 'Mijn logboek';
	@override String get meusCroquisOffline => 'Mijn offline topo\'s';
	@override String get dadosPrivacidade => 'Gegevens & privacy';
	@override String get sair => 'Uitloggen';
	@override String get excluirConta => 'Account verwijderen';
	@override String get idCopiadoToast => 'Openbare ID gekopieerd!';
	@override String get semConexaoExcluir => 'Geen internetverbinding. Maak verbinding om je account te verwijderen.';
	@override String get erroExcluirConta => 'Account kan momenteel niet worden verwijderd.';
	@override String get dialogEditarTitulo => 'Profiel bewerken';
	@override String get alterarFoto => 'Profielfoto wijzigen';
	@override String get tirarFoto => 'Foto maken';
	@override String get escolherGaleria => 'Kies uit galerij';
	@override String get ajustarFotoTitulo => 'Foto aanpassen';
	@override String get ajustarFotoDica => 'Sleep en zoom om in de cirkel te plaatsen';
	@override String get confirmarFotoBtn => 'Foto gebruiken';
	@override String get nomeAtletaLabel => 'Naam van de klimmer';
	@override String get privacidadeTitulo => 'Gegevens & Privacy';
	@override String get privacidadeCorpo => 'Je logboek is privé. Graadstemmen, opmerkingen en waarschuwingen gebruiken alleen je openbare ID, zonder persoonlijke gegevens te tonen.';
	@override String get idPublicoLabel => 'OPENBARE AUTEURS-ID (NANOID)';
	@override String get copiarIdTooltip => 'Openbare ID kopiëren';
	@override String get sairPergunta => 'Weet je zeker dat je wilt uitloggen?';
	@override String get sairCorpo => 'Je logboek en klimhistorie blijven veilig opgeslagen in je account en keren terug wanneer je opnieuw inlogt. Je offline topo\'s blijven beschikbaar op dit apparaat.';
	@override String get completarTitulo => 'Profiel voltooien';
	@override String get avisoNomePublico => 'Andere gebruikers kunnen deze naam zien bij je bijdragen, opmerkingen en stemmen.';
	@override String get usarAvatarPadrao => 'Standaard Aresta-avatar gebruiken';
	@override String get clubeAssociacaoLabel => 'Klimclub of vereniging (optioneel)';
	@override String get clubeOutroLabel => 'Naam van club of vereniging';
	@override String get clubePesquisarHint => 'Filter club of vereniging...';
	@override String get nomeObrigatorioErro => 'Voer je openbare weergavenaam in (maximaal 50 tekens).';
	@override String get concluirCadastroBtn => 'Opslaan en doorgaan';
	@override String get privacidadeZonaPerigo => 'Gevarenzone';
	@override String get excluirIntroducaoTitulo => 'Accountverwijdering aanvragen';
	@override String get excluirIntroducaoCorpo => 'Er wordt niets direct gewist. Je account pauzeert 7 dagen en je kunt annuleren door opnieuw in te loggen. Daarna is verwijdering definitief en sturen we een e-mail.';
	@override String get excluirOQueSeraApagadoTitulo => 'Wat na 7 dagen wordt gewist';
	@override String get excluirPerdaEcossistema => 'Account, profiel en foto (Aresta Climb, Fixalog en Editor) — sessies worden direct uitgelogd.';
	@override String get excluirPerdaInteracoes => 'Stemmen, opmerkingen en waarschuwingen in de app (binnen 30 min verborgen).';
	@override String get excluirPerdaCadernetaVazia => 'Je privélogboek in de cloud en op dit toestel.';
	@override String excluirPerdaCadernetaComDados({required Object cadenas, required Object tentativas, required Object vias}) => 'Privélogboek (${cadenas} beklimmingen · ${tentativas} pogingen · ${vias} routes).';
	@override String get excluirOQuePermaneceTitulo => 'Wat bewaard blijft';
	@override String get excluirPermaneceContribuicoes => 'Openbare bijdragen op GitHub (ODbL 1.0 / MPL 2.0) blijven daar staan.';
	@override String get excluirPermaneceCroquisOffline => 'Offline topo\'s blijven op dit toestel bewaard.';
	@override String get excluirCheckboxCiencia => 'Ik begrijp dat de verwijdering na 7 dagen onomkeerbaar is.';
	@override String get excluirInstrucaoNome => 'Typ je profielnaam om te bevestigen:';
	@override String get excluirInstrucaoPalavraChave => 'Typ het woord hieronder om te bevestigen:';
	@override String excluirCampoHint({required Object alvo}) => 'Typ "${alvo}"';
	@override String get excluirBtnDefinitivo => 'Verwijdering over 7 dagen plannen';
	@override String get excluirEmAndamento => 'Accountverwijdering plannen...';
	@override String excluirAgendamentoConfirmado({required Object data}) => 'Verwijdering gepland. Je account wordt definitief gewist vanaf ${data}.';
	@override String get excluirSemContaAtiva => 'Geen actief ingelogd account om te verwijderen.';
	@override String get excluirPerfilNaoEncontrado => 'Openbaar profiel niet gevonden in de cloud. Voltooi je profiel of probeer opnieuw.';
	@override String get carenciaTitulo => 'Accountverwijdering gepland';
	@override String carenciaSubtitulo({required Object data}) => 'Je account wordt definitief verwijderd vanaf ${data}.';
	@override String get carenciaCorpo => 'Tijdens de bedenktijd van 7 dagen zijn je bijdragen in de app verborgen en blijft de toegang geblokkeerd totdat je de verwijdering annuleert of uitlogt. Na voltooiing ontvang je een bevestigingsmail.';
	@override String get carenciaCancelarBtn => 'Verwijdering annuleren en terug naar de app';
	@override String get carenciaCancelando => 'Verwijdering annuleren...';
	@override String get carenciaSairBtn => 'Uitloggen';
	@override String get carenciaContaJaExcluida => 'Dit account is al definitief verwijderd en kan niet meer worden hersteld. Log uit om de app zonder account te gebruiken.';
	@override String get carenciaSessaoExpirada => 'Je sessie is verlopen. Log uit en log opnieuw in om de verwijdering te annuleren.';
	@override String get carenciaSemConexao => 'Geen internetverbinding. Maak verbinding om te annuleren of log uit.';
	@override String get carenciaErroTecnico => 'Kan verwijdering momenteel niet annuleren. Probeer het zo opnieuw.';
	@override String get secaoContaEscaladas => 'ACCOUNT & BEKLIMMINGEN';
	@override String get secaoAplicativoComunidade => 'APP & COMMUNITY';
	@override String get conviteLoginSubtitulo => 'Synchroniseer je logboek in de cloud en doe mee met graadstemmen, meldingen en opmerkingen.';
}

// Path: pico
class _Translations$pico$nl extends Translations$pico$pt_BR {
	_Translations$pico$nl._(TranslationsNl root) : this._root = root, super.internal(root);

	final TranslationsNl _root; // ignore: unused_field

	// Translations
	@override String get compartilharTooltip => 'Gebied delen';
	@override String get excluirGuiaTooltip => 'Gids verwijderen';
	@override String get buscarBoulderTooltip => 'Boulder zoeken';
	@override String get buscarViaTooltip => 'Route zoeken';
	@override String get cardSetoresTitulo => 'Sectoren & Routes';
	@override String get cardSetoresSubtitulo => 'Verken sectoren, routes en boulders met filters en kaarten';
	@override String get cardExplorarTitulo => 'Gebied verkennen';
	@override String get cardExplorarSubtitulo => 'Aanlooproute, overzichtskaarten, weer en praktische info.';
	@override String get cardRegrasTitulo => 'Regels & richtlijnen';
	@override String get cardRegrasSubtitulo => 'Natuurregels, veiligheid, klimethiek en lokale afspraken.';
	@override String get cardComunidadeTitulo => 'Community';
	@override String get cardComunidadeSubtitulo => 'Social media, WhatsApp-kanaal, sponsors en lokale ondernemers.';
	@override String get cardCreditosSubtitulo => 'Ontmoet de auteurs, bijdragers en dankbetuigingen.';
	@override String get voltarMapaSetor => 'Terug naar sectorkaart';
	@override String croquiPor({required Object autores}) => 'Topo door ${autores}';
	@override String get infoLocal => 'Gebiedsinformatie';
	@override String get campoNome => 'Naam';
	@override String get campoEstado => 'Deelstaat';
	@override String get maisInfoSecao => 'Meer informatie';
	@override String get mapasGerais => 'Overzichtskaarten';
	@override String get nenhumElemento => 'Geen items beschikbaar.';
	@override String get buscarBoulderHint => 'Zoek boulder (bijv. V4) of sector...';
	@override String get buscarEscaladaHint => 'Zoek route (bijv. 7a) of sector...';
	@override String dificuldadePrefixo({required Object grau}) => 'Graad: ${grau}';
	@override String get ultimaAtualizacaoNaoInformada => 'Laatste update: Onbekend';
	@override String ultimaAtualizacaoHoje({required Object hora}) => 'Laatste update: Vandaag om ${hora}';
	@override String ultimaAtualizacaoOntem({required Object hora}) => 'Laatste update: Gisteren om ${hora}';
	@override String ultimaAtualizacaoData({required Object data, required Object hora}) => 'Laatste update: ${data} om ${hora}';
	@override String get subExplorarTitulo => 'GEBIED VERKENNEN';
	@override String get subIntroSubtitulo => 'Algemene introductie van het gebied.';
	@override String get subSobreLocal => 'Over het gebied';
	@override String get subSobreLocalSubtitulo => 'Geschiedenis van het massief, eerste beklimmingen en weetjes.';
	@override String get subComoChegar => 'Bereikbaarheid';
	@override String get subComoChegarSubtitulo => 'Aanloopinstructies en navigatie tot onderaan de rots.';
	@override String get subAbrirMaps => 'Openen in Google Maps';
	@override String get subAbrirMapsSubtitulo => 'Bekijk locatie en plan de route naar het gebied.';
	@override String get subExtrasSubtitulo => 'Extra informatie over het gebied.';
	@override String get subComunidadeTitulo => 'COMMUNITY';
	@override String get subInformacoes => 'Informatie';
	@override String get subAssociacaoLocal => 'Lokale klimvereniging';
	@override String get subParceiros => 'Partners';
	@override String get subComercioLocal => 'Lokale horeca & winkels';
	@override String get subApoieTitulo => 'STEUN HET GEBIED';
	@override String get subDoacaoPix => 'Donatie via Pix';
	@override String subDoacaoPixSubtitulo({required Object chave}) => 'Help mee aan RVS-boorhaken en relais.\nSleutel: ${chave}';
	@override String get subPixCopiadoToast => 'Pix-sleutel gekopieerd!';
	@override String get subProdutos => 'Producten van het gebied';
	@override String get subPatrocinador => 'Word sponsor';
	@override String get subPatrocinadorSubtitulo => 'Verbind je merk duurzaam en ethisch met de klimsport.';
	@override String get subEnviarInfo => 'Informatie insturen';
	@override String get subEnviarInfoSubtitulo => 'Draag bij met nieuwe routes of correcties.';
	@override String get regrasTitulo => 'REGELS & RICHTLIJNEN';
	@override String get regrasVazio => 'Geen specifieke regels geregistreerd voor deze plek. Volg de algemene natuur- en klimethiek.';
	@override String get gpsEmBreve => 'GPS-functies binnenkort beschikbaar';
	@override String get setorTituloPagina => 'SECTOREN & ROUTES';
	@override String get setorCompartilharTooltip => 'Sector delen';
	@override String get setorCompartilharGrupoTooltip => 'Deelgebied delen';
	@override String get setorNenhumSetorDisponivel => 'Geen sector beschikbaar.';
	@override String get setorNenhumaViaDisponivel => 'Geen route beschikbaar.';
	@override String get setorNenhumBoulderDisponivel => 'Geen boulder beschikbaar.';
	@override String get setorNenhumSetorCadastrado => 'Er zijn nog geen sectoren of routes geregistreerd voor dit gebied.';
	@override String get setorNenhumSetorFiltrado => 'Geen sectoren gevonden met de geselecteerde filters.';
	@override String get setorNenhumaEscaladaFiltrada => 'Geen klimmen gevonden met de geselecteerde filters.';
	@override String get setorVerNoCroqui => 'Bekijk op topo';
	@override String setorAbrirCroquiSemantics({required Object nome}) => 'Open topo van sector ${nome}';
	@override String get filtroPadrao => 'STANDAARD';
	@override String get filtroPadraoMisto => 'Standaard';
	@override String get filtroGrau => 'GRAAD';
	@override String get filtroGrauMisto => 'Graad';
	@override String get filtroAlfabetico => 'ALFABETISCH';
	@override String get filtroLocalizacao => 'Locatie';
	@override String get filtroConquistaAutores => 'Eerste beklimming (Behakers)';
	@override String get filtroApenasClassicas => 'Alleen klassiekers (★)';
	@override String get filtroClassicas => 'Klassiekers (★)';
	@override String get filtroModalidadeInativa => 'Discipline inactief';
	@override String filtroTodosGrausFaixa({required Object min, required Object max}) => 'Alle graden (${min} t/m ${max})';
	@override String get filtroTodosGraus => 'Alle graden';
	@override String filtroGrauUnico({required Object grau}) => 'Graad: ${grau}';
	@override String filtroGrauFaixa({required Object min, required Object max}) => 'Graad: ${min} t/m ${max}';
	@override String get filtroConectorA => 't/m';
	@override String get filtroFaixaGrauVias => 'Graadbereik (Routes)';
	@override String get filtroFaixaGrauBoulders => 'Graadbereik (Boulders)';
	@override String get filtroFaixaGrau => 'Graadbereik';
	@override String get filtroAddSetorOuGrupo => 'Sector of deelgebied toevoegen...';
	@override String get filtroAddSetor => 'Sector toevoegen...';
	@override String get filtroTodosSetoresGruposAdd => 'Alle sectoren en deelgebieden toegevoegd';
	@override String get filtroTodosSetoresAdd => 'Alle sectoren toegevoegd';
	@override String get filtroNenhumLocalAtual => 'Geen locaties in huidige filters';
	@override String get filtroNenhumSetorAtual => 'Geen sectoren in huidige filters';
	@override String get filtroAddConquistador => 'Behaker toevoegen...';
	@override String get filtroTodosConquistadoresAdd => 'Alle behakers toegevoegd';
	@override String get filtroNenhumConquistadorAtual => 'Geen behakers in huidige filters';
	@override String croquiMapasInterativosContagem({required Object n}) => 'Interactieve Topo\'s (${n})';
	@override String get croquiAbrirMapaInterativo => 'Interactieve Topo openen';
	@override String get croquiTituloPagina => 'Interactieve Topo';
	@override String get croquiMaisInfo => 'Meer info';
	@override String get croquiVerMapas => 'Kaarten';
	@override String get croquiIrParaSetor => 'Naar sector';
	@override String get croquiIrParaGrupo => 'Naar deelgebied';
	@override String get croquiCentralizarTooltip => 'Afbeelding centreren';
	@override String croquiPaginacaoDe({required Object atual, required Object total}) => '${atual} van ${total}';
	@override String get filtroSecaoFiltros => 'FILTERS';
	@override String get filtroModalidadesTitulo => 'Disciplines';
	@override String get setorNenhumaEscaladaFiltrosAtuais => 'Geen klimmen gevonden met de huidige filters.';
	@override String filtrosAtivos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(n,
		one: '1 actief',
		other: '${n} actief',
	);
}

// Path: sistema
class _Translations$sistema$nl extends Translations$sistema$pt_BR {
	_Translations$sistema$nl._(TranslationsNl root) : this._root = root, super.internal(root);

	final TranslationsNl _root; // ignore: unused_field

	// Translations
	@override String get modoExperimentalAtivo => 'EXPERIMENTELE MODUS ACTIEF';
	@override String get sair => 'SLUITEN';
	@override String get sessaoPreviaEncerradaTitulo => 'Voorbeeldsessie beëindigd';
	@override String get sessaoPreviaEncerradaCorpo => 'De verbinding met de Desktop Editor is verbroken. Omdat de voorbeeldmodus tijdelijk is, hebben we automatisch de officiële Aresta Climb-catalogus hersteld.';
	@override String get faseBetaTitulo => 'Open Bètafase';
	@override String get faseBetaIntro => 'Aresta Climb is een onafhankelijk initiatief dat actief samen met de klimgemeenschap wordt ontwikkeld.';
	@override String get faseBetaItem1Titulo => 'Doorlopend nieuwe sectoren & topo\'s';
	@override String get faseBetaItem1Corpo => 'Onze database met routes, boulders, topo\'s en kaarten wordt continu uitgebreid.';
	@override String get faseBetaItem2Titulo => 'Functies in ontwikkeling';
	@override String get faseBetaItem2Corpo => 'Geavanceerde filters, 3D-navigatie en prestatieverbeteringen zijn onderweg.';
	@override String get faseBetaItem3Titulo => 'Gebouwd met klimmers';
	@override String get faseBetaItem3Corpo => 'Jouw ervaring op de rots helpt ons details te verfijnen en prioriteiten te stellen.';
	@override String get instagramOficial => 'Officieel Instagram';
	@override String get comunidadeWhatsapp => 'WhatsApp-community';
	@override String get enviarSugestao => 'Suggestie sturen';
	@override String rodapeVersaoBeta({required Object versao}) => 'Aresta Climb v${versao} (Open Bèta)';
	@override String get atualizeParaBaixar => 'Werk Aresta bij om weer topo\'s te downloaden en synchroniseren.';
	@override String get atualizacaoRecomendada => 'Aanbevolen update: er is een nieuwe versie beschikbaar.';
	@override String get atualizar => 'BIJWERKEN';
	@override String get atualizacaoNecessaria => 'UPDATE\nVEREIST';
	@override String get versaoAntigaCorpo => 'Je versie van Aresta is verouderd en wordt niet meer ondersteund. Werk de app bij in de store om verder te gaan.';
	@override String get atualizarAgora => 'NU BIJWERKEN';
	@override String previaFalhaConectar({required Object codigo}) => 'Kan niet verbinden met voorbeeldsessie "${codigo}".';
	@override String deepLinkNaoEncontrado({required Object uid}) => 'Route of sector voor code "${uid}" niet gevonden. Controleer je internetverbinding of download eerst het klimgebied.';
	@override String get migracaoVerificando => 'Internetverbinding controleren...';
	@override String get migracaoBaixando => 'Nieuwe topocatalogus downloaden...';
	@override String get migracaoErro => 'Database bijwerken mislukt. Controleer je internetverbinding.';
	@override String get migracaoTitulo => 'DATABASE-UPDATE';
	@override String get migracaoCorpo => 'Deze nieuwe versie bevat structurele verbeteringen aan de topocatalogus en moet eenmalig online synchroniseren.';
	@override String get migracaoTentarNovamente => 'Opnieuw proberen';
	@override String get confirmarPreviaTitulo => 'Experimentele modus openen?';
	@override String confirmarPreviaCorpo({required Object alvo}) => 'Je staat op het punt de app te verbinden met de experimentele sessie of server "${alvo}". Wil je doorgaan?';
}

// Path: traducao_croqui
class _Translations$traducao_croqui$nl extends Translations$traducao_croqui$pt_BR {
	_Translations$traducao_croqui$nl._(TranslationsNl root) : this._root = root, super.internal(root);

	final TranslationsNl _root; // ignore: unused_field

	// Translations
	@override String get traduzidoPorIa => 'Vertaald door AI';
	@override String get traducaoDesatualizada => 'Vertaling is mogelijk verouderd';
	@override String get verOriginal => 'Origineel bekijken';
	@override String get verTraducao => 'Vertaling bekijken';
	@override String originalEm({required Object idioma}) => 'Origineel (${idioma})';
	@override String get seloIaComAcao => 'Vertaald door AI · Origineel bekijken';
	@override String get seloDesatualizadaComAcao => 'Vertaling is mogelijk verouderd · Origineel bekijken';
	@override String seloExibindoOriginalComAcao({required Object idioma}) => 'Origineel (${idioma}) · Vertaling bekijken';
}

// Path: via
class _Translations$via$nl extends Translations$via$pt_BR {
	_Translations$via$nl._(TranslationsNl root) : this._root = root, super.internal(root);

	final TranslationsNl _root; // ignore: unused_field

	// Translations
	@override String get classica => 'KLASSIEKER';
	@override String get grauMaximo => 'MAXIMALE GRAAD';
	@override String get grauOficial => 'OFFICIËLE GRAAD';
	@override String get consensoComunidade => 'COMMUNITY-CONSENSUS';
	@override String get semVotos => 'Geen stemmen';
	@override String nAvaliacoes({required Object n}) => '${n} beoordelingen';
	@override String distribuicaoVotos({required Object n}) => 'STEMVERDELING (${n})';
	@override String get grauJustoCurto => 'Juist';
	@override String get grauJustoZero => 'Juiste graad (0)';
	@override String grauJustoComNota({required Object grau}) => 'Juist (${grau})';
	@override String get registreParaAvaliar => 'Log je beklimming om te stemmen';
	@override String confirmamGrauPct({required Object pct}) => '${pct}% bevestigt de graad';
	@override String sugeremGrauPct({required Object pct, required Object sinal}) => '${pct}% stelt ${sinal} voor';
	@override String linhaNumero({required Object n}) => 'Lijn #${n}';
	@override String get verNoCroquiInterativo => 'BEKIJK OP INTERACTIEVE TOPO';
	@override String get compartilharTooltip => 'Route delen';
	@override String get reportarAlertaTooltip => 'Veiligheidswaarschuwing melden';
	@override String get alertaRegistradoToast => 'Veiligheidswaarschuwing opgeslagen!';
	@override String get comentarioAtualizadoToast => 'Opmerking bijgewerkt!';
	@override String get comentarioExcluidoToast => 'Opmerking verwijderd.';
	@override String ancoragemPrefixo({required Object tipo}) => 'Relais: ${tipo}';
	@override String enfiadasContagem({required Object n}) => 'TOUWLENGTES (${n})';
	@override String protecoesAbrev({required Object n}) => '${n} haken';
	@override String movelPrefixo({required Object equip}) => 'Trad: ${equip}';
	@override String get historicoConquista => 'HISTORIE & EERSTE BEKLIMMING';
	@override String get conquistadores => 'EERSTBEKLIMMERS / BEHAKERS';
	@override String get abertura => 'GEOPEND';
	@override String get manutencao => 'ONDERHOUD';
	@override String apoieManutencaoPix({required Object chave}) => 'Steun herbehaking (Pix: ${chave})';
	@override String get pixManutencaoCopiadoToast => 'Pix-sleutel gekopieerd!';
	@override String videosBetasContagem({required Object n}) => 'VIDEO\'S & BETA (${n})';
	@override String betasComunidadeContagem({required Object n}) => 'COMMUNITY-BETA (${n})';
	@override String get editarComentarioTooltip => 'Opmerking bewerken';
	@override String get excluirComentarioTooltip => 'Opmerking verwijderen';
	@override String get editarComentarioTitulo => 'Opmerking bewerken';
	@override String get editarComentarioSubtitulo => 'Werk je openbare notitie of beta voor deze route bij.';
	@override String get excluirComentarioTitulo => 'Opmerking verwijderen?';
	@override String get excluirComentarioCorpo => 'Je openbare opmerking wordt definitief verwijderd van deze route.';
	@override String get projeto => 'Project';
	@override String mediaPrefixo({required Object media}) => 'Gem. ${media}';
	@override String artificialLivre({required Object art, required Object livre}) => 'Artificieel ${art} (${livre} vrij)';
	@override String artificialPuro({required Object art}) => 'Artificieel ${art}';
	@override String get guiaOficialConquistador => 'Officiële gids / Behaker';
	@override String get specExtensao => 'LENGTE';
	@override String get specParede => 'WANDHOEK';
	@override String get specExposicao => 'EXPOSITIE';
	@override String get specEnfiadas => 'LENGTES';
	@override String get specComprimento => 'TOTAAL';
	@override String get specMaiorEnfiada => 'LANGSTE TL';
	@override String get specDuracao => 'DUUR';
	@override String get specTipo => 'STIJL';
	@override String get specDistancia => 'AFSTAND';
	@override String get specAltura => 'HOOGTE';
	@override String get specProtecoes => 'ZEKERINGEN';
	@override String get secaoDescricao => 'Beschrijving';
	@override String get secaoPecasMoveis => 'Mobiele zekeringen';
	@override String get secaoRackEquipamento => 'Rack & Materiaal';
	@override String get secaoDescricaoAcesso => 'Aanloopbeschrijving';
	@override String get secaoDescricaoAncoragem => 'Relaisbeschrijving';
	@override String enfiadaNumero({required Object n}) => 'Touwlengte ${n}';
	@override String betaEmOrigem({required Object origem}) => 'Beta op ${origem}';
	@override String get assistirVideoBeta => 'Bekijk Beta-video';
	@override String get video => 'Video';
	@override String get consensoEmFormacao => 'In opbouw';
	@override String minimoVotosConsenso({required Object minimo, required Object atual}) => 'Minimaal ${minimo} stemmen (${atual}/${minimo})';
}

// Path: comunidade.timeResumos
class _Translations$comunidade$timeResumos$nl extends Translations$comunidade$timeResumos$pt_BR {
	_Translations$comunidade$timeResumos$nl._(TranslationsNl root) : this._root = root, super.internal(root);

	final TranslationsNl _root; // ignore: unused_field

	// Translations
	@override String get eduardo => 'Bouwde de Aresta-appervaring — waaronder de interactieve 3D/2D-wereldbol en offline kaarten, navigatie door gebieden, sectoren en topo\'s, het klimmersprofiel en logboek, veiligheidswaarschuwingen van de community, meertalige ondersteuning en de weer- en vuurlagen.';
	@override String get evandro => 'Leidde de marketing, publiciteit en growth-richting van Aresta — beheerde het Instagram- en LinkedIn-kanaal van het project, maakte de landingspagina op arestaclimb.com, documenteerde de productrichting en klimmersprofielen en schreef de Aresta Intelligence-studie over gebruikerstypen en toekomstperspectieven.';
	@override String get lorena => 'Gaf vorm aan de visuele identiteit en het interface-ontwerp van Aresta — bepaalde het kleurenpalet, ontwierp het prototype dat het huidige uiterlijk van de app vastlegde, leidde een tweede prototyperonde met gebruiksvriendelijkheidsverbeteringen en droeg doorlopend ontwerpsuggesties bij voor de hele app.';
	@override String get renato => 'Ontwierp het end-to-end technische fundament van het Aresta-ecosysteem — bouwde de offline-first synchronisatie-engine, datacontracten en API\'s, backendservices, de desktop- en web-topo-editor en de geautomatiseerde klimcatalogus- en CI-pijplijnen.';
}

/// The flat map containing all translations for locale <nl>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on TranslationsNl {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'alerta.prefixoSemantics' => ({required Object rotulo}) => 'Waarschuwing: ${rotulo}',
			'alerta.faunaTitulo' => 'Dieren / Fauna',
			'alerta.faunaDesc' => 'Bijen, wespen, slangen, broedende vogels of andere dieren op de route.',
			'alerta.rochaInstavelTitulo' => 'Losse rots of greep',
			'alerta.rochaInstavelDesc' => 'Los blok, gevaarlijke schilfer of greep die kan afbreken.',
			'alerta.protecaoPrecariaTitulo' => 'Slechte haak / zekering',
			'alerta.protecaoPrecariaDesc' => 'Loszittende haakplaat, zware roest of beschadigd relais.',
			'alerta.exposicaoTitulo' => 'Hoge expositie (E4+)',
			'alerta.exposicaoDesc' => 'Grote runout (E4+), kans op grondval of verre haken.',
			'alerta.criadoPorVoce' => 'DOOR JOU GEMELD',
			'alerta.confirmadoMaisUm' => 'BEVESTIGD (+1)',
			'alerta.reportadoPorEm' => ({required Object autor, required Object data, required Object n}) => 'Gemeld door ${autor} op ${data} • ${n}x bevestigd',
			'alerta.entreParaConfirmar' => 'Log in bij Profiel om deze waarschuwing te bevestigen of bij te werken.',
			'alerta.aindaEstaLa' => 'Nog steeds aanwezig?',
			'alerta.naoJaResolveu' => 'Nee, opgelost',
			'alerta.reportadoPorVoceCheck' => '✓ Door jou gemeld',
			'alerta.confirmadoPorVoceCheck' => '✓ Door jou bevestigd',
			'alerta.simAindaEstaLa' => 'Ja, nog aanwezig',
			'alerta.editarBtn' => 'Waarschuwing bewerken',
			'alerta.excluirBtn' => 'Waarschuwing verwijderen',
			'alerta.resolvidoToast' => 'Waarschuwing gemarkeerd als opgelost.',
			'alerta.resolvidoNaViaToast' => ({required Object nome}) => 'Waarschuwing op ${nome} gemarkeerd als opgelost.',
			'alerta.atualizadoToast' => 'Waarschuwing bijgewerkt!',
			'alerta.falhaAtualizarToast' => 'Kan deze waarschuwing niet bijwerken.',
			'alerta.excluidoToast' => 'Waarschuwing verwijderd.',
			'alerta.editarModalTitulo' => 'Routewaarschuwing bewerken',
			'alerta.reportarModalTitulo' => 'Routewaarschuwing melden',
			'alerta.editarModalSub' => 'Werk de categorie of details van deze veiligheidswaarschuwing bij.',
			'alerta.reportarModalSub' => 'Waarschuw andere klimmers voor directe risico\'s op deze lijn.',
			'alerta.detalheLabel' => 'Korte toelichting (optioneel)',
			'alerta.detalheHint' => 'Bijv.: Bijennest vlak bij het 3e setje',
			'alerta.enviarBtn' => 'Waarschuwing sturen',
			'alerta.excluirModalTitulo' => 'Waarschuwing verwijderen?',
			'alerta.excluirModalCorpo' => 'Deze veiligheidswaarschuwing wordt definitief van de route verwijderd.',
			'alerta.resolvidoStatus' => 'Opgelost',
			'alerta.marcarResolvido' => 'Markeer als opgelost',
			'alerta.ativoConfirmacoes' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(n, one: 'Actief • 1 bevestiging', other: 'Actief • ${n} bevestigingen', ), 
			'auth.entrarTitulo' => 'Inloggen op je account',
			'auth.entrarSubtitulo' => 'Log wachtwoordloos in met je sociale account of een 6-cijferige e-mailcode om je klimlogboek te synchroniseren.',
			'auth.continuarGoogle' => 'Doorgaan met Google',
			'auth.continuarApple' => 'Doorgaan met Apple',
			'auth.continuarEmail' => 'Doorgaan met e-mail',
			'auth.voltarOpcoesLogin' => 'Andere inlogopties',
			'auth.emailLabel' => 'E-mailadres',
			'auth.aguardeSegundos' => ({required Object s}) => 'Wacht ${s}s',
			'auth.receberCodigoEmail' => 'Code per e-mail sturen',
			'auth.codigo6DigitosLabel' => 'Toegangscode',
			'auth.confirmarCodigo' => 'Code bevestigen',
			'auth.reenviarComSegundos' => ({required Object s}) => 'Opnieuw sturen (${s}s)',
			'auth.reenviarCodigo' => 'Code opnieuw sturen',
			'auth.usarOutroEmail' => 'Ander e-mailadres gebruiken',
			'auth.limiteTemporario' => ({required Object s}) => 'Tijdelijke limiet bereikt. Wacht ${s}s voordat je een nieuwe code aanvraagt.',
			'auth.codigoEnviadoPara' => ({required Object email}) => 'We hebben een toegangscode gestuurd naar ${email}. Controleer je inbox en spam.',
			'auth.erroEnviarCodigo' => 'Kan toegangscode niet verzenden. Probeer het opnieuw.',
			'auth.erroValidarCodigo' => 'Kan toegangscode niet verifiëren. Probeer het opnieuw.',
			'auth.erroGoogle' => 'Inloggen met Google mislukt. Probeer het opnieuw.',
			'auth.semContaGoogleDispositivo' => 'Geen Google-account gevonden op dit apparaat. Voeg een Google-account toe in de apparaatinstellingen of log in met een e-mailcode.',
			'auth.erroApple' => 'Inloggen met Apple mislukt. Probeer het opnieuw.',
			'auth.semConexao' => 'Geen internetverbinding. Controleer je bereik en probeer opnieuw.',
			'auth.srvChaveInvalida' => 'Ongeldige serversleutel. Probeer het opnieuw.',
			'auth.srvCodigoExpirado' => 'De toegangscode is verlopen of ongeldig.',
			'auth.srvEmailInvalido' => 'Voer een geldig e-mailadres in.',
			'auth.srvProvedorDesabilitado' => 'Inlogprovider is niet ingeschakeld op de server.',
			'auth.srvCredencialInvalida' => 'Kan inloggegevens niet valideren op de server.',
			'auth.srvLimiteEnvio' => 'Verzendlimiet bereikt. Wacht even en probeer het opnieuw.',
			'auth.srvSessaoExpirada' => 'Je sessie is verlopen. Log opnieuw in.',
			'auth.srvContaSuspensa' => 'Dit account is opgeschort of uitgeschakeld.',
			'auth.srvCancelado' => 'Inloggen geannuleerd.',
			'auth.validacaoCodigo6Digitos' => 'Voer de 6- tot 8-cijferige code in die per e-mail is verzonden.',
			'auth.servicoIndisponivel' => 'Authenticatieservice is momenteel niet beschikbaar.',
			'auth.srvCooldownApos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(n, one: 'Om veiligheidsredenen kun je na 1 seconde een nieuwe code aanvragen.', other: 'Om veiligheidsredenen kun je na ${n} seconden een nieuwe code aanvragen.', ), 
			'auth.srvCooldownCada' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(n, one: 'Om veiligheidsredenen kun je elke 1 seconde een nieuwe code aanvragen.', other: 'Om veiligheidsredenen kun je elke ${n} seconden een nieuwe code aanvragen.', ), 
			'caderneta.estatClimaTituloPagina' => 'KLIMAATBRONNEN & VALIDATIE',
			'caderneta.estatClimaSubtituloHeroi' => 'De nauwkeurigheid van de regen- en vuurlaag wordt gevalideerd met weerstations (INMET) en regenmeters (CEMADEN). We publiceren pas een slagingspercentage als het uit de data te reproduceren is.',
			'caderneta.estatClimaSecaoFontesTitulo' => 'SPECIFIEKE DATABRONNEN',
			'caderneta.estatClimaGrupoFontesMeteo' => '4 WEER-, REGENMETER-, RADAR- & MONITORINGBRONNEN',
			'caderneta.estatClimaGrupoFontesNasa' => '3 OPENBARE BRONNEN VAN NASA-MISSIES',
			'caderneta.estatClimaFonteRainViewerDesc' => 'Radar-first grond-Dopplermozaïek (z=7, ~1,1 km/px) en dekkingsmasker voor echte convectieve buien.',
			'caderneta.estatClimaFonteCemadenDesc' => 'Braziliaans netwerk van automatische grondregenmeters met fysieke 10-minutenmetingen, ook voor lage regen onder de radarbundel.',
			'caderneta.estatClimaFonteInpeDesc' => 'INPE BDQueimadas-satellietprogramma voor dagelijkse detectie van natuurbranden in Brazilië.',
			'caderneta.estatClimaFonteFirmsDesc' => 'Orbitale thermische sensoren VIIRS (375 m) en MODIS (1 km) aan boord van Suomi NPP, NOAA-20 en Aqua/Terra.',
			'caderneta.estatClimaFonteSrtmDesc' => 'Shuttle Radar Topography Mission (30 m offline + Supabase voorbewerkt) voor echte rotshoogte, reliëf en hoogtelijnen.',
			'caderneta.estatClimaFonteBlueMarbleDesc' => 'NASA Blue Marble Next Generation satellietbeeld op de wereldbol.',
			'caderneta.estatClimaAvisoFinal' => 'Microklimaten op de wand, sijpelwater in spleten, zonligging en lokale wind beïnvloeden het drogen van de rots. Beoordeel de condities altijd zelf ter plaatse.',
			'caderneta.tituloPagina' => 'MIJN LOGBOEK',
			'caderneta.ascensaoAtualizadaToast' => 'Beklimming bijgewerkt in je logboek!',
			'caderneta.viaIndisponivelOffline' => 'Route is momenteel offline niet beschikbaar.',
			'caderneta.totalCadenas' => 'Totaal getopt',
			'caderneta.taxaAVistaFlash' => 'Onsight/Flash-ratio',
			'caderneta.maiorGrauVias' => 'Hoogste graad (Routes)',
			'caderneta.maiorGrauBoulders' => 'Hoogste graad (Boulders)',
			'caderneta.piramideTitulo' => 'Graadpiramide',
			'caderneta.nenhumaAscensaoModalidade' => 'Nog geen beklimmingen geregistreerd in deze discipline.',
			'caderneta.historicoContagem' => ({required Object n}) => 'Beklimmingshistorie (${n})',
			'caderneta.meusAlertasContagem' => ({required Object n}) => 'Mijn rotswaarschuwingen (${n})',
			'caderneta.nenhumaAscensaoAinda' => 'Nog geen beklimmingen gelogd',
			'caderneta.nenhumaAscensaoSub' => 'Je opgeslagen beklimmingen van routepagina’s verschijnen hier.',
			'caderneta.editarAscensaoTooltip' => 'Beklimming bewerken',
			'caderneta.excluirAscensaoTooltip' => 'Beklimming verwijderen',
			'caderneta.excluirAscensaoTitulo' => 'Beklimming verwijderen?',
			'caderneta.excluirAscensaoCorpo' => 'Deze beklimming wordt definitief uit je logboek verwijderd.',
			'caderneta.estiloEsportivoLabel' => 'Klimstijl',
			'caderneta.tentativasPegasLabel' => 'Pogingen',
			'caderneta.dataAscensaoLabel' => 'Klimdatum',
			'caderneta.notasPrivadasLabel' => 'Privénotities (Crux / Beta)',
			'caderneta.notasPrivadasHint' => 'Bijv.: Linker heelhook bij 3e haak, lang setje meenemen...',
			'caderneta.cadenaSalvaToast' => 'Beklimming opgeslagen in logboek!',
			'caderneta.tentativaSalvaToast' => 'Poging opgeslagen in logboek!',
			'caderneta.contribuicaoPublica' => 'OPENBARE BIJDRAGE',
			'caderneta.percepcaoGrau' => 'Hoe voelde de moeilijkheidsgraad?',
			'caderneta.betaOpcionalLabel' => 'Community-beta (optioneel)',
			'caderneta.betaOpcionalHint' => 'Bijv.: Setje 3 verlengen; linksom lezen in de crux.',
			'caderneta.conecteParaContribuir' => 'Log in bij Profiel om graadstemmen en openbare beta te delen.',
			'caderneta.editarModalTitulo' => 'Beklimming bewerken',
			'caderneta.registrarModalTitulo' => 'Beklimming loggen',
			'caderneta.salvarEContribuir' => 'Opslaan & Delen',
			'caderneta.salvarNaCaderneta' => 'Opslaan in logboek',
			'caderneta.encadenadaEm' => ({required Object data, required Object estilo}) => 'Getopt op ${data} (${estilo})',
			'caderneta.tentativaEm' => ({required Object data}) => 'Poging op ${data}',
			'caderneta.novaAscensaoBtn' => 'Nieuwe beklimming / poging',
			'caderneta.registrarCadenaBtn' => 'Beklimming / poging loggen',
			'caderneta.verNaCaderneta' => 'Bekijk in logboek',
			'caderneta.votoGrauSomenteCadena' => 'Registreer een beklimming (Onsight, Flash of Redpoint) om op de moeilijkheidsgraad te stemmen.',
			'clima.seco' => 'Droog',
			'clima.possivelmenteUmido' => 'Mogelijk vochtig',
			'clima.rochaSecaSemChuva' => 'Waarschijnlijk droog · Geen regen dichtbij (4 dagen)',
			'clima.chuvaProximaHoje' => ({required Object data}) => 'regen dichtbij vandaag (${data})',
			'clima.notaJanelaQuatroDias' => 'Conservatief venster van 4 dagen dat bij elke regenbui in de regio opnieuw start. Controleer de rots ter plaatse.',
			'clima.notaEstimativaSatelite' => 'Gebaseerd op regenmeter en radar — lokale lekkage kan variëren.',
			'clima.semMedicao' => 'Geen meting',
			'clima.notaSemMedicao' => 'Geen regenmeter of radar heeft hier regen gemeten. Controleer de rots ter plaatse.',
			'clima.historicoTitulo' => 'Gemeten regen in de afgelopen 14 dagen',
			'clima.historicoTotal' => ({required Object mm, required Object medidos, required Object dias}) => '${mm} mm over ${medidos} van ${dias} gemeten dagen',
			'clima.historicoMaiorDia' => ({required Object mm, required Object data}) => 'Natste dag: ${mm} mm (${data})',
			'clima.historicoFonte' => ({required Object estacao, required Object km}) => 'CEMADEN-regenmeter • ${estacao} • ${km} km',
			'clima.historicoSemPluviometro' => 'Geen regenmeter in de buurt — geschiedenis niet beschikbaar voor dit gebied',
			'clima.historicoEmFormacao' => ({required Object data}) => 'Geschiedenis in opbouw sinds ${data}',
			'clima.historicoAindaIndisponivel' => 'De geschiedenis van gemeten regen is nog niet beschikbaar voor dit gebied.',
			'clima.historicoAtualizadoEm' => ({required Object data}) => 'Bijgewerkt op ${data}',
			'clima.historicoDiaSemMedicao' => 'Gearceerde dagen: geen meting',
			'clima.chuva24h' => ({required Object mm}) => 'Laatste 24 u: ${mm} mm',
			'clima.historicoResumoCompacto' => ({required Object mm}) => '${mm} mm gemeten in 14 dagen',
			'clima.chuvaFraca' => 'Lichte regen',
			'clima.chuvaModerada' => 'Matige regen',
			'clima.chuvaForte' => 'Zware regen',
			'clima.tempestadeSevera' => 'Zware storm',
			'clima.focoIsolado' => 'Geïsoleerde warmtehaard',
			'clima.focoQueimada' => 'Brandhaard',
			'clima.incendioAtivo' => 'Actieve bosbrand',
			'clima.incendioSevero' => 'Zware bosbrand',
			'clima.contagemDias' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(n, one: '1 dag', other: '${n} dagen', ), 
			'clima.chuvaProximaDias' => ({required num n, required Object data}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(n, one: 'regen dichtbij 1 dag geleden (${data})', other: 'regen dichtbij ${n} dagen geleden (${data})', ), 
			'compartilhamento.confiraPico' => ({required Object pico, required Object loc, required Object url}) => 'Bekijk de topo van ${pico}${loc} op Aresta:\n${url}',
			'compartilhamento.confiraGrupo' => ({required Object grupo, required Object pico, required Object url}) => 'Bekijk ${grupo} bij ${pico} op Aresta:\n${url}',
			'compartilhamento.confiraSetor' => ({required Object setor, required Object pico, required Object url}) => 'Bekijk ${setor} bij ${pico} op Aresta:\n${url}',
			'compartilhamento.confiraEscalada' => ({required Object via, required Object grau, required Object setor, required Object pico, required Object url}) => 'Bekijk ${via}${grau}${setor} bij ${pico} op Aresta:\n${url}',
			'compartilhamento.modalTitulo' => 'Delen',
			'compartilhamento.modalSubtitulo' => 'Kies tussen een visuele kaart voor Stories of een klikbare link',
			'compartilhamento.btnImagemStories' => 'Afbeelding delen (Stories)',
			'compartilhamento.btnLinkRapido' => 'Link delen (WhatsApp)',
			'compartilhamento.linkCopiadoParaStoriesToast' => 'Link gekopieerd! Plak hem indien gewenst in de Link-sticker in Stories.',
			'compartilhamento.acaoToastCaderneta' => 'Delen',
			'compartilhamento.seloAscensaoTooltip' => 'Beklimming delen',
			'compartilhamento.cardTipoPico' => 'KLIMGEBIED',
			'compartilhamento.cardTipoGrupo' => 'SECTORGROEP',
			'compartilhamento.cardTipoSetor' => 'KLIMSECTOR',
			'compartilhamento.cardFaixaGraus' => ({required Object faixa}) => 'Graden ${faixa}',
			'compartilhamento.cardContagemSetores' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(n, one: '1 sector', other: '${n} sectoren', ), 
			'compartilhamento.cardContagemEscaladas' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(n, one: '1 beklimming', other: '${n} beklimmingen', ), 
			'comum.seletorIdiomaTitulo' => 'APP-TAAL',
			'comum.seletorIdiomaSubtitulo' => 'Kies de taal die op alle schermen van Aresta Climb wordt weergegeven.',
			'comum.seletorIdiomaTooltip' => 'App-taal wijzigen',
			'comum.voltar' => 'Terug',
			'comum.segureParaInicio' => 'Ingedrukt houden voor Home',
			'comum.fechar' => 'Sluiten',
			'comum.cancelar' => 'Annuleren',
			'comum.cancelarCaixaAlta' => 'ANNULEREN',
			'comum.salvar' => 'Opslaan',
			'comum.salvarAlteracoes' => 'Wijzigingen opslaan',
			'comum.excluir' => 'Verwijderen',
			'comum.excluirCaixaAlta' => 'VERWIJDEREN',
			'comum.entendi' => 'BEGREPEN',
			'comum.tentarNovamente' => 'Opnieuw proberen',
			'comum.desfazer' => 'Ongedaan maken',
			'comum.limpar' => 'Wissen',
			'comum.aplicar' => 'Toepassen',
			'comum.semNome' => 'Naamloos',
			'comum.semNomeCaixaAlta' => 'NAAMLOOS',
			'comum.localDesconhecido' => 'ONBEKENDE LOCATIE',
			'comum.pico' => 'Klimgebied',
			'comum.setor' => 'Sector',
			'comum.grupo' => 'Deelgebied',
			'comum.offline' => 'Offline',
			'comum.salvoOffline' => 'Offline opgeslagen',
			'comum.salvoOfflineCaixaAlta' => 'OFFLINE OPGESLAGEN',
			'comum.catalogo' => 'Catalogus',
			'comum.abrindo' => ({required Object titulo}) => '${titulo} openen...',
			'comum.baixando' => ({required Object nome}) => '${nome} downloaden...',
			'comum.baixadoSucesso' => ({required Object nome}) => '${nome} gedownload',
			'comum.salvoOfflineToast' => ({required Object nome}) => '${nome} offline opgeslagen!',
			'comum.falhaBaixar' => ({required Object nome}) => 'Downloaden van ${nome} mislukt',
			'comum.semConexao' => 'Geen internetverbinding.',
			'comum.erroAbrirLink' => 'Kan de link niet openen.',
			'comum.linkCopiado' => 'Link gekopieerd!',
			'comum.abrirLink' => 'LINK OPENEN',
			'comum.acessar' => 'OPENEN ',
			'comum.verificandoAtualizacoes' => 'Controleren op updates...',
			'comum.erroVerificarAtualizacoes' => 'Fout bij controleren op updates. Probeer het later opnieuw.',
			'comum.concluidoComFalhas' => ({required Object falhas}) => 'Voltooid met fouten: ${falhas}',
			'comum.catalogoAtualizadoSucesso' => 'Catalogus succesvol bijgewerkt!',
			'comum.catalogoJaAtualizado' => 'Catalogus is al up-to-date.',
			'comum.nenhumCroquiPrecisavaAtualizar' => 'Geen topo\'s hoefden te worden bijgewerkt.',
			'comum.croquisAtualizados' => 'Topo\'s zijn bijgewerkt!',
			'comum.sincronizandoServing' => 'Synchroniseren met server...',
			'comum.semConexaoServing' => 'Geen verbinding met server.',
			'comum.erroSincronizarServing' => 'Fout bij synchroniseren met server. Probeer het later opnieuw.',
			'comum.sincronizadoComFalhas' => ({required Object falhas}) => 'Gesynchroniseerd met fouten bij: ${falhas}',
			'comum.catalogoAtualizadoServing' => 'Catalogus bijgewerkt vanaf server!',
			'comum.catalogoJaRecenteServing' => 'Catalogus heeft al de nieuwste versie.',
			'comum.versaoDesatualizadaToast' => 'Je versie van Aresta is verouderd. Werk bij om topo\'s te blijven downloaden.',
			'comum.guiaAtualizadoToast' => ({required Object nome}) => 'De gids voor ${nome} is bijgewerkt!',
			'comum.erroSincronizarDadosToast' => 'Fout bij synchroniseren van gegevens. Probeer het later opnieuw.',
			'comum.croquisBaixadosAtualizadosToast' => 'Je gedownloade topo\'s zijn bijgewerkt!',
			'comum.atualizadoAgora' => 'zojuist bijgewerkt',
			'comum.enviarFeedbackTooltip' => 'Feedback / Bug melden',
			'comum.feedbackIndisponivelDev' => 'Feedback verzenden is niet beschikbaar in deze ontwikkelomgeving.',
			'comum.sincronizarServingTooltip' => 'Synchroniseren met server',
			'comum.buscarPicosHint' => 'Zoek klimgebieden...',
			'comum.mapaGeral' => 'Overzichtskaart',
			'comum.fecharCaixaAlta' => 'SLUITEN',
			'comum.notifBaixandoPct' => ({required Object pct}) => 'Downloaden... ${pct}%',
			'comum.notifCroquiSalvoOffline' => '✓ Topo opgeslagen voor offline gebruik.',
			'comum.notifFalhaBaixarCroqui' => 'Downloaden van topo mislukt. Controleer je verbinding.',
			'comum.aplicarResultados' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(n, one: 'Toepassen (1 resultaat)', other: 'Toepassen (${n} resultaten)', ), 
			'comum.atualizadoHaAnos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(n, one: '1 jaar geleden bijgewerkt', other: '${n} jaar geleden bijgewerkt', ), 
			'comum.atualizadoHaMeses' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(n, one: '1 maand geleden bijgewerkt', other: '${n} maanden geleden bijgewerkt', ), 
			'comum.atualizadoHaDias' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(n, one: '1 dag geleden bijgewerkt', other: '${n} dagen geleden bijgewerkt', ), 
			'comum.atualizadoHaHoras' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(n, one: '1 uur geleden bijgewerkt', other: '${n} uur geleden bijgewerkt', ), 
			'comum.atualizadoHaMinutos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(n, one: '1 minuut geleden bijgewerkt', other: '${n} minuten geleden bijgewerkt', ), 
			'comunidade.sobreTimeTitulo' => 'OVER HET TEAM',
			'comunidade.sobreTimeSub' => 'Maak kennis met de ontwikkelaars en bijdragers achter Aresta.',
			'comunidade.whatsappTitulo' => 'WHATSAPP-GROEP',
			'comunidade.whatsappSub' => 'Doe mee voor vragen, ideeën en nieuws over Aresta.',
			'comunidade.instagramTitulo' => 'OFFICIEEL INSTAGRAM',
			'comunidade.instagramSub' => 'Volg het laatste nieuws, updates en een kijkje achter de schermen.',
			'comunidade.linkedinTitulo' => 'PROJECT LINKEDIN',
			'comunidade.linkedinSub' => 'Volg nieuws, groei en mijlpalen van Aresta.',
			'comunidade.githubTitulo' => 'ARESTA GITHUB',
			'comunidade.githubSub' => 'Bekijk onze open-source repositories op GitHub.',
			'comunidade.termosTitulo' => 'Gebruiksvoorwaarden & Privacy',
			'comunidade.termosSub' => 'Eigen risico bij buitenklimmen en offline-first privacyrichtlijnen.',
			'comunidade.rodapeVersao' => ({required Object versao}) => 'Aresta Climb v${versao} • Open Bèta',
			'comunidade.iniciativaLivre' => 'Een onafhankelijk initiatief voor vrij buitenklimmen.',
			'comunidade.termosModalHeader' => 'VOORWAARDEN & PRIVACY',
			'comunidade.politicaModalHeader' => 'PRIVACYBELEID',
			'comunidade.timeConhecaSubtitulo' => 'WIE ARESTA ONDERHOUDT',
			'comunidade.timeToqueFotoLinhaTempo' => 'Tik op iemand om hun bijdrage en tijd in het project te zien',
			'comunidade.timePeriodoAtividade' => ({required Object inicio, required Object fim}) => 'In het project van ${inicio} tot ${fim}',
			'comunidade.timePeriodoAtePresente' => ({required Object inicio}) => 'In het project sinds ${inicio} tot heden',
			'comunidade.timePresente' => 'heden',
			'comunidade.timeFecharLinhaTempo' => 'Details sluiten',
			'comunidade.timeAreaCodigo' => 'Code',
			'comunidade.timeAreaDesign' => 'Ontwerp',
			'comunidade.timeAreaMarketing' => 'Marketing',
			'comunidade.timeAreaGrowth' => 'Growth',
			'comunidade.timeOutrosContribuidoresTitulo' => 'ANDERE BIJDRAGERS',
			'comunidade.timeOutrosContribuidoresSubtitulo' => 'Mensen die in eerdere fasen hebben bijgedragen aan de bouw van Aresta.',
			'comunidade.timeMantenedoresTitulo' => 'TOPO-BEHEERDERS & AUTEURS',
			'comunidade.timeMantenedoresSubtitulo' => 'Routebouwers, auteurs en lokale klimverenigingen die de gebieden in Aresta in kaart brengen, behaken en onderhouden.',
			'comunidade.timeMantenedoresReivindicar' => 'Ben jij auteur van een topo? Lees hoe je het officiële beheer claimt',
			'comunidade.timeMantenedoresVerTodos' => ({required Object n}) => 'Bekijk alle ${n} topo\'s',
			'comunidade.timeMantenedoresMostrarMenos' => 'Minder tonen',
			'comunidade.timeResumos.eduardo' => 'Bouwde de Aresta-appervaring — waaronder de interactieve 3D/2D-wereldbol en offline kaarten, navigatie door gebieden, sectoren en topo\'s, het klimmersprofiel en logboek, veiligheidswaarschuwingen van de community, meertalige ondersteuning en de weer- en vuurlagen.',
			'comunidade.timeResumos.evandro' => 'Leidde de marketing, publiciteit en growth-richting van Aresta — beheerde het Instagram- en LinkedIn-kanaal van het project, maakte de landingspagina op arestaclimb.com, documenteerde de productrichting en klimmersprofielen en schreef de Aresta Intelligence-studie over gebruikerstypen en toekomstperspectieven.',
			'comunidade.timeResumos.lorena' => 'Gaf vorm aan de visuele identiteit en het interface-ontwerp van Aresta — bepaalde het kleurenpalet, ontwierp het prototype dat het huidige uiterlijk van de app vastlegde, leidde een tweede prototyperonde met gebruiksvriendelijkheidsverbeteringen en droeg doorlopend ontwerpsuggesties bij voor de hele app.',
			'comunidade.timeResumos.renato' => 'Ontwierp het end-to-end technische fundament van het Aresta-ecosysteem — bouwde de offline-first synchronisatie-engine, datacontracten en API\'s, backendservices, de desktop- en web-topo-editor en de geautomatiseerde klimcatalogus- en CI-pijplijnen.',
			'configuracoes.titulo' => 'Instellingen',
			'configuracoes.idiomaTitulo' => 'TAAL',
			'configuracoes.idiomaSubtitulo' => 'Wijzig direct de weergavetaal van de hele app.',
			'configuracoes.aparenciaTitulo' => 'WEERGAVE',
			'configuracoes.aparenciaSub' => 'Pas het thema van de app aan.',
			'configuracoes.escolherTemaManual' => 'Thema handmatig kiezen',
			'configuracoes.temaEscuro' => 'DONKER',
			'configuracoes.perfilCadernetaTitulo' => 'PROFIEL & LOGBOEK',
			'configuracoes.perfilCadernetaSub' => 'Toon of verberg je profiel en klimlogboek zonder lokale gegevens te wissen.',
			'configuracoes.exibirPerfilSwitch' => 'Profiel & Logboek tonen',
			'configuracoes.exploracaoClimaBetaTitulo' => '3D-KAART & WEER (EXPERIMENTEEL)',
			'configuracoes.exploracaoClimaBetaSub' => 'Vervangt de klassieke kaart door de experimentele 3D/2D-kaart met regen- en vuurradar op het tabblad Ontdekken en schakelt de rotsvochtindicator in.',
			'configuracoes.exploracaoClimaBetaSwitch' => 'Nieuw Ontdekken & vochtindicator inschakelen',
			'configuracoes.conectarEditorTitulo' => 'Editor verbinden',
			'configuracoes.conectarEditorInstrucao' => 'Voer de 8-cijferige code uit de Desktop Editor in of scan de QR-code.',
			'configuracoes.conectarEditorHint' => 'bijv. k9x2-p83a of volledige URL',
			'configuracoes.escanearQrBtn' => 'QR-CODE SCANNEN',
			'configuracoes.comoFuncionaEditor' => 'Hoe werkt de Desktop Editor? Meer info',
			'configuracoes.conectarBtn' => 'VERBINDEN',
			'configuracoes.modoExperimentalTitulo' => 'EXPERIMENTELE / VOORBEELDMODUS',
			'configuracoes.modoExperimentalSub' => 'Live gesynchroniseerde topo\'s bekijken vanuit de Desktop Editor.',
			'configuracoes.voltarModoOficialBtn' => 'TERUG NAAR OFFICIËLE MODUS',
			'configuracoes.modoOficialTitulo' => 'OFFICIËLE MODUS',
			'configuracoes.modoOficialSub' => 'Verbonden met de officiële Aresta Climb-catalogus. Verbind met de Desktop Editor om nieuwe topo\'s live te testen.',
			'configuracoes.conectarEditorPreviaBtn' => 'VERBINDEN MET EDITOR / PREVIEW',
			'configuracoes.comoFazerSaibaMais' => 'Hoe werkt dit? Meer info',
			'configuracoes.voltandoOficialToast' => 'Terugkeren naar officiële catalogus...',
			'configuracoes.reativandoExpToast' => 'Lokale voorbeeldgegevens herstellen...',
			'configuracoes.reativarExpBtn' => 'VOORBEELDMODUS HERACTIVEREN',
			'configuracoes.apagarTudoTitulo' => 'Alles wissen?',
			'configuracoes.apagarTudoCorpo' => 'Hiermee worden de voorbeeldindex en alle daarin gedownloade gebieden definitief gewist. Doorgaan?',
			'configuracoes.apagarTudoBtn' => 'ALLES WISSEN',
			'configuracoes.ambienteExpLimpoToast' => 'Voorbeeldomgeving gewist.',
			'configuracoes.limparExpBtn' => 'VOORBEELDGEGEVENS WISSEN',
			'configuracoes.conectadoEditorToast' => 'Verbonden met editor-repository!',
			'configuracoes.erroIndiceStatus' => ({required Object status}) => 'Fout: Index niet bereikbaar (Status ${status})',
			'configuracoes.erroConexaoUrl' => 'Verbindingsfout: Controleer de URL',
			'configuracoes.testarObsolescenciaBtn' => 'VEROUDERINGSWAARSCHUWING TESTEN',
			'configuracoes.testarBloqueioBtn' => 'BLOKKEERSCHERM TESTEN',
			'explorar.viagemSheetTitulo' => 'Reistijdschatting',
			'explorar.viagemSheetTempoMedioRotulo' => 'Gemiddelde tijd (normaal verkeer)',
			'explorar.viagemSheetDistanciaEstradaRotulo' => 'Afstand over de weg',
			'explorar.viagemSheetNotaExplicativa' => 'Offline berekend via OpenStreetMap-wegen en snelheidslimieten vanaf je huidige locatie. Live verkeer is niet inbegrepen — tijdens de spits kan de rit langer duren.',
			'explorar.viagemSheetVerTransitoMapsBtn' => 'Verkeer bekijken in Google Maps',
			'explorar.viagemSheetFecharBtn' => 'Begrepen',
			'explorar.buscaHint' => 'Zoek gebied, stad of route...',
			'explorar.trocarServing' => 'Server wisselen',
			'explorar.ateKm' => ({required Object km}) => 'Tot ${km} km',
			'explorar.viasBrasileiro' => 'Routes (BR-schaal)',
			'explorar.boulderEscalaV' => 'Boulder (V-schaal)',
			'explorar.filtrosOrdenacao' => 'Filters & Sorteren',
			'explorar.ordenacaoSecao' => 'SORTEREN OP',
			'explorar.maisProximos' => 'Dichtstbijzijnde',
			'explorar.alfabeticoAZ' => 'Alfabetisch (A-Z)',
			'explorar.maisEscaladas' => 'Meeste routes',
			'explorar.modalidadesSecao' => 'DISCIPLINES',
			'explorar.dificuldadeSecao' => 'MOEILIJKHEID IN CATALOGUS',
			'explorar.alcanceSecao' => 'BEREIK & BESCHIKBAARHEID',
			'explorar.salvosOffline' => 'Offline opgeslagen',
			'explorar.verNPicos' => ({required Object total}) => '${total} gebieden bekijken',
			'explorar.modoMapa' => 'Kaart',
			'explorar.modoDividir' => 'Splitsen',
			'explorar.modoLista' => 'Lijst',
			'explorar.contagemPicos' => ({required Object n}) => '${n} GEBIEDEN',
			'explorar.verNoMapa' => 'BEKIJK OP KAART',
			'explorar.nenhumPicoEncontrado' => 'Geen klimgebied gevonden.',
			'explorar.setorPrincipal' => 'Hoofdsector',
			'explorar.acimaDoMar' => ({required Object metros}) => '${metros} m boven zeeniveau',
			'explorar.botaoClimaMapa' => 'Regen & Vuur',
			'explorar.avisoClimaTitulo' => 'Gebruikswaarschuwing',
			'explorar.avisoClimaCorpo' => 'Aresta combineert 3 waargenomen radar-, regenmeter- en brandbronnen (RainViewer, CEMADEN, INPE BDQueimadas) en 3 openbare bronnen van NASA-missies (FIRMS VIIRS/MODIS, SRTM 30m, Blue Marble), elke 10 minuten bijgewerkt. We valideren de nauwkeurigheid van deze informatie nog met onafhankelijke stations. Gebruik dit hulpmiddel als referentie in plaats van absolute waarheid.',
			'explorar.avisoClimaConfirmar' => 'OK, toon op kaart',
			'explorar.botaoVerEstatisticasClima' => 'Bronnen bekijken',
			'explorar.climaAtualizadoAgora' => 'Zojuist bijgewerkt',
			'explorar.climaAtualizadoHaMin' => ({required Object min}) => '${min} min geleden bijgewerkt',
			'explorar.climaDadosAntigosHaMin' => ({required Object min}) => 'Verouderde gegevens (${min} min)',
			'explorar.climaRadarIndisponivelDesde' => ({required Object hora}) => 'Radar niet beschikbaar sinds ${hora}',
			'feedback.perguntaTipo' => 'Waar gaat je suggestie over?',
			'feedback.sobreCroqui' => 'Over de Topo',
			'feedback.sobreApp' => 'Over de App',
			'feedback.hintDescricao' => 'Beschrijf het probleem of je idee...',
			'feedback.avisoPublico' => 'Openbare feedback. Er worden geen privégegevens gedeeld.',
			'feedback.enviarBtn' => 'Versturen',
			'feedback.navegar' => 'Navigeren',
			'feedback.desenhar' => 'Tekenen',
			'feedback.recebidoObrigado' => 'Feedback ontvangen! Heel erg bedankt voor het helpen verbeteren van de app.',
			'feedback.indisponivelSemAtestacao' => 'Automatische verificatie is niet beschikbaar op dit aangepaste Android-systeem. Stuur je melding via onze communitykanalen (WhatsApp of GitHub)!',
			'home.configuracoesTooltip' => 'Instellingen',
			'home.sincronizarTooltip' => 'Catalogus en topo\'s synchroniseren',
			'home.boasVindas' => 'WELKOM!',
			'home.boraPraPedra' => 'KLAAR VOOR DE ROTS?',
			'home.descricaoHeroi' => 'De ultieme gids voor buitenklimmen. Ontdek lokale sectoren, routes en boulders en sla topo\'s volledig offline op.',
			'home.buscaHint' => 'Zoek klimgebieden, sectoren of routes...',
			'home.erroAbrirSalvo' => 'Fout bij openen van opgeslagen topo. Probeer opnieuw te synchroniseren.',
			'home.croquiNaoSalvoOffline' => 'Deze topo is nog niet offline opgeslagen. Maak verbinding met internet om hem te openen.',
			'home.maisProximosTitulo' => 'DICHTST BIJ JOU',
			'home.permitaLocalizacao' => 'Geef locatietoegang om de dichtstbijzijnde klimgebieden te zien.',
			'home.permitirLocalizacaoBtn' => 'Locatie toestaan',
			'home.aguardandoGps' => 'Wachten op GPS-signaal...',
			'home.nenhumPicoLocalizado' => 'Geen klimgebieden met locatie gevonden.',
			'home.verMais' => 'MEER BEKIJKEN',
			'home.comoFunciona' => 'HOE HET WERKT',
			'home.guiaRapidoTitulo' => 'ARESTA SNELGIDS',
			'home.guiaRapidoSubtitulo' => 'Alles wat je nodig hebt om direct van de app naar de rots te gaan.',
			'home.passo1Titulo' => 'VIND HET GEBIED',
			'home.passo1Desc' => 'Bekijk de reistijd of verken de 3D/2D-geoïde met reliëf, live GPS, buienradar, bosbranden en rotsvochtigheid.',
			'home.passo2Titulo' => 'OFFLINE OPSLAAN',
			'home.passo2Desc' => 'Open elk gebied direct online of download de volledige gids voor 100% offline gebruik onderaan de wand.',
			'home.passo3Titulo' => 'INTERACTIEVE TOPO',
			'home.passo3Desc' => 'Tik op routelijnen op de wandfoto voor graden en haken, en bekijk of meld waarschuwingen op de rots (🐝, 🪨, 🔩, ⚠️).',
			'home.passo4Titulo' => 'LOGBOEK & COMMUNITY',
			'home.passo4Desc' => 'Log beklimmingen, stem over de graad en klap community-video\'s en beta alleen open wanneer jij wilt (standaard spoilervrij).',
			'home.passo5Titulo' => 'SNEL NAAR HOME',
			'home.passo5Desc' => 'Tik op terug voor één stap terug of houd terug ingedrukt om direct naar Home te springen.',
			'home.passo6Titulo' => 'DELEN',
			'home.passo6Desc' => 'Stuur directe links naar routes, sectoren en klimgebieden naar je klimpartners.',
			'home.conservacaoTitulo' => 'NATUURBEHOUD & TOEGANG',
			'home.conservacaoCorpo' => 'Toegang tot klimgebieden hangt af van zorg, ethiek en respect voor lokale gemeenschappen. Verantwoord klimmen houdt onze rotsen open.',
			'home.buscaTodos' => 'Alles',
			'home.buscaPicos' => 'Gebieden',
			'home.buscaSetores' => 'Sectoren',
			'home.buscaDica' => 'Tip: zoek op gebieden, sectoren, routes of graden (bijv. 7a, V4)',
			'home.buscaNenhumResultado' => 'Geen resultaten gevonden.',
			'home.buscaFiltroPrefixo' => ({required Object filtro}) => 'Filter: ${filtro}',
			'home.salvosOfflineTitulo' => ({required Object n}) => 'OFFLINE OPGESLAGEN (${n})',
			'home.verTodosCroquis' => 'ALLES BEKIJKEN',
			'legal.termosTitulo' => 'Gebruiksvoorwaarden',
			'legal.politicaTitulo' => 'Privacybeleid',
			'legal.erroTermos' => 'Fout bij laden van voorwaarden. Probeer het later opnieuw.',
			'legal.erroPolitica' => 'Fout bij laden van privacybeleid.',
			'legal.bannerAtualizacao' => '🌟 Onze juridische documenten zijn bijgewerkt. Lees ze door en bevestig je akkoord.',
			'legal.dataAtualizacao' => ({required Object data}) => 'Bijgewerkt op: ${data}',
			'legal.aceitoEm' => ({required Object data, required Object hora}) => 'Geaccepteerd op ${data} om ${hora}',
			'legal.concordoCheckbox' => 'Ik heb de Gebruiksvoorwaarden en het Privacybeleid gelezen en ga akkoord.',
			'legal.aceitarContinuar' => 'Voorwaarden accepteren & doorgaan',
			'legal.selecionarIdiomaTooltip' => 'Taal wijzigen',
			'meus_croquis.croquisTitulo' => 'MIJN TOPO\'S',
			'meus_croquis.croquisSubtitulo' => 'OFFLINE OPSLAG',
			'meus_croquis.croquisVazio' => 'Nog geen topo\'s offline opgeslagen.',
			'meus_croquis.croquisAbrirOffline' => 'OFFLINE OPENEN',
			'meus_croquis.croquisErroAbrir' => 'Fout bij openen van offline gids.',
			'meus_croquis.croquisExcluirTitulo' => 'Verwijderen?',
			'meus_croquis.croquisExcluirPergunta' => ({required Object nome}) => 'Offline gids voor ${nome} verwijderen?',
			'meus_croquis.croquisExcluidoToast' => 'Gids verwijderd.',
			'meus_croquis.croquisErroExcluirToast' => 'Fout bij verwijderen van gids.',
			'meus_croquis.croquisGuiaRemovidoToast' => 'Gids verwijderd uit offline opslag.',
			'meus_croquis.offlineSalvarComTamanho' => ({required Object tamanho}) => 'Offline opslaan (${tamanho})',
			'meus_croquis.offlineSalvarSemTamanho' => 'Offline opslaan',
			'meus_croquis.offlineModoOnlineTitulo' => 'ONLINE MODUS',
			'meus_croquis.offlineModoOnlineDesc' => 'Je bladert nu online. Sla de volledige gids op om zonder bereik bij de rots te gebruiken.',
			'meus_croquis.offlineBaixandoPct' => ({required Object pct}) => 'DOWNLOADEN (${pct}%)...',
			'meus_croquis.offlineSalvarParaPedraTitulo' => 'OPSLAAN VOOR DE ROTS?',
			'meus_croquis.offlineSalvarParaPedraCorpo' => ({required Object nome}) => 'Denk eraan: bij de rots is vaak geen bereik. Sla de gids op om de topo\'s en graden van ${nome} offline te bekijken.',
			'meus_croquis.offlineSairSemSalvar' => 'Verlaten zonder opslaan',
			'meus_croquis.offlineSemConexaoTitulo' => 'JE BENT OFFLINE',
			'meus_croquis.offlineSemConexaoCorpo' => ({required Object nome}) => 'Deze inhoud hoort bij ${nome} en staat nog niet offline op je toestel. Maak verbinding met internet en probeer het opnieuw.',
			'meus_croquis.offlineAindaSemConexao' => 'Nog steeds geen internetverbinding. Controleer je netwerk.',
			'meus_croquis.offlineTentandoConectar' => 'Verbinden...',
			'meus_croquis.croquisExplorarBtn' => 'Topo\'s verkennen',
			'meus_croquis.resumoArmazenamentoComTamanho' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(qtd, one: '${qtd} topo opgeslagen • ${tamanho} op toestel', other: '${qtd} topo\'s opgeslagen • ${tamanho} op toestel', ), 
			'meus_croquis.resumoArmazenamentoSemTamanho' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(qtd, one: '${qtd} topo opgeslagen op toestel', other: '${qtd} topo\'s opgeslagen op toestel', ), 
			'meus_croquis.ordenarRecentes' => 'Recent geopend',
			'meus_croquis.ordenarMaiorTamanho' => 'Grootste omvang',
			'meus_croquis.ordenarAlfabetica' => 'Alfabetisch',
			'meus_croquis.selecionarBtn' => 'Selecteren',
			'meus_croquis.cancelarSelecaoBtn' => 'Annuleren',
			'meus_croquis.selecionarTodosBtn' => 'Alles selecteren',
			'meus_croquis.desmarcarTodosBtn' => 'Selectie wissen',
			'meus_croquis.selecionadosContagem' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(qtd, zero: 'Geen topo\'s geselecteerd', one: '${qtd} geselecteerd', other: '${qtd} geselecteerd', ), 
			'meus_croquis.excluirLoteComTamanhoBtn' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(qtd, one: '${qtd} topo verwijderen (${tamanho} vrijmaken)', other: '${qtd} topo\'s verwijderen (${tamanho} vrijmaken)', ), 
			'meus_croquis.excluirLoteSemTamanhoBtn' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(qtd, one: '${qtd} topo verwijderen', other: '${qtd} topo\'s verwijderen', ), 
			'meus_croquis.excluirLoteDialogoTitulo' => 'Opgeslagen topo\'s verwijderen?',
			'meus_croquis.excluirLoteDialogoPerguntaComTamanho' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(qtd, one: '${qtd} opgeslagen topo verwijderen en ${tamanho} vrijmaken op je toestel?', other: '${qtd} opgeslagen topo\'s verwijderen en ${tamanho} vrijmaken op je toestel?', ), 
			'meus_croquis.excluirLoteDialogoPerguntaSemTamanho' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(qtd, one: '${qtd} opgeslagen topo van je toestel verwijderen?', other: '${qtd} opgeslagen topo\'s van je toestel verwijderen?', ), 
			'meus_croquis.excluirLoteSucessoComTamanhoToast' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(qtd, one: '${qtd} topo verwijderd (${tamanho} vrijgemaakt).', other: '${qtd} topo\'s verwijderd (${tamanho} vrijgemaakt).', ), 
			'meus_croquis.excluirLoteSucessoSemTamanhoToast' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(qtd, one: '${qtd} topo verwijderd.', other: '${qtd} topo\'s verwijderd.', ), 
			'meus_croquis.excluirLoteFalhaParcialToast' => ({required Object falhas}) => 'Sommige gidsen konden niet worden verwijderd (${falhas} mislukt).',
			'meus_croquis.croquiEmDownloadBloqueado' => 'Nu bijwerken',
			'modalidades.esportiva' => 'Sportklimmen',
			'modalidades.esportivas' => 'Sportroutes',
			'modalidades.esportivasMinusculo' => 'sportroutes',
			'modalidades.movel' => 'Trad',
			'modalidades.moveis' => 'Trad-routes',
			'modalidades.moveisMinusculo' => 'trad-routes',
			'modalidades.movelTrad' => 'Trad',
			'modalidades.boulder' => 'Boulder',
			'modalidades.boulders' => 'Boulders',
			'modalidades.bouldersMinusculo' => 'boulders',
			'modalidades.multienfiada' => 'Multi-pitch',
			'modalidades.multienfiadas' => 'Multi-pitches',
			'modalidades.multiplasEnfiadasMinusculo' => 'multi-pitches',
			'modalidades.paredao' => 'Big Wall / Multi-pitch',
			'modalidades.highline' => 'Highline',
			'modalidades.highlines' => 'Highlines',
			'modalidades.highlinesMinusculo' => 'highlines',
			'modalidades.mista' => 'Mixed',
			'modalidades.outro' => 'Overig',
			'modalidades.outras' => 'Overige',
			'modalidades.via' => 'Route',
			'modalidades.vias' => 'Routes',
			'modalidades.viasMinusculo' => 'routes',
			'modalidades.escaladaMinusculo' => 'klim',
			'modalidades.escaladasMinusculo' => 'klimmen',
			'modalidades.setorMinusculo' => 'sector',
			'modalidades.setoresMinusculo' => 'sectoren',
			'modalidades.setoresCaixaAlta' => 'SECTOREN',
			'modalidades.deTotal' => ({required Object qtd, required Object total, required Object plural}) => '${qtd} van ${total} ${plural}',
			'modalidades.estiloAVista' => 'Onsight',
			'modalidades.estiloFlash' => 'Flash',
			'modalidades.estiloTrabalhado' => 'Redpoint',
			'modalidades.estiloTentativa' => 'Poging',
			'modalidades.estiloGuiado' => 'Voorklimmen',
			'modalidades.estiloTopRope' => 'Toprope',
			'modalidades.estiloSolo' => 'Solo',
			'modalidades.estiloTentativaSingular' => 'poging',
			'modalidades.estiloTentativaPlural' => 'pogingen',
			'modalidades.esportivaMinusculo' => 'sportroute',
			'modalidades.movelMinusculo' => 'trad-route',
			'modalidades.boulderMinusculo' => 'boulder',
			'modalidades.multienfiadaMinusculo' => 'multi-pitch',
			'modalidades.multienfiadasMinusculo' => 'multi-pitches',
			'modalidades.highlineMinusculo' => 'highline',
			'navegacao.inicio' => 'HOME',
			'navegacao.explorar' => 'ONTDEKKEN',
			'navegacao.meusCroquis' => 'TOPO\'S',
			'navegacao.perfil' => 'PROFIEL',
			'navegacao.inicioCurto' => 'Home',
			'navegacao.gps' => 'GPS',
			'navegacao.mapaGlobalTitulo' => 'Wereldkaart',
			'navegacao.qrTituloPagina' => 'QR-code scannen',
			'navegacao.qrAponteCamera' => 'Richt de camera op de\nQR-code van de repository',
			'navegacao.gpsDesligadoUltimaConhecida' => 'GPS uitgeschakeld; centreren op laatst bekende locatie.',
			'navegacao.gpsAtiveAparelho' => 'Schakel GPS in op je toestel om op je locatie te centreren.',
			'navegacao.gpsPermissaoNegada' => 'Locatietoestemming geweigerd.',
			'navegacao.gpsSinalIndisponivel' => 'Kon op dit moment geen GPS-signaal ontvangen.',
			'perfil.escaladorPadrao' => 'Klimmer',
			_ => null,
		} ?? switch (path) {
			'perfil.editarBtn' => 'Profiel bewerken',
			'perfil.metricaCadenas' => 'TOPS',
			'perfil.metricaTentativas' => 'POGINGEN',
			'perfil.metricaPicos' => 'GEBIEDEN',
			'perfil.metricaVias' => 'ROUTES',
			'perfil.entrarConta' => 'Inloggen',
			'perfil.minhaCaderneta' => 'Mijn logboek',
			'perfil.meusCroquisOffline' => 'Mijn offline topo\'s',
			'perfil.dadosPrivacidade' => 'Gegevens & privacy',
			'perfil.sair' => 'Uitloggen',
			'perfil.excluirConta' => 'Account verwijderen',
			'perfil.idCopiadoToast' => 'Openbare ID gekopieerd!',
			'perfil.semConexaoExcluir' => 'Geen internetverbinding. Maak verbinding om je account te verwijderen.',
			'perfil.erroExcluirConta' => 'Account kan momenteel niet worden verwijderd.',
			'perfil.dialogEditarTitulo' => 'Profiel bewerken',
			'perfil.alterarFoto' => 'Profielfoto wijzigen',
			'perfil.tirarFoto' => 'Foto maken',
			'perfil.escolherGaleria' => 'Kies uit galerij',
			'perfil.ajustarFotoTitulo' => 'Foto aanpassen',
			'perfil.ajustarFotoDica' => 'Sleep en zoom om in de cirkel te plaatsen',
			'perfil.confirmarFotoBtn' => 'Foto gebruiken',
			'perfil.nomeAtletaLabel' => 'Naam van de klimmer',
			'perfil.privacidadeTitulo' => 'Gegevens & Privacy',
			'perfil.privacidadeCorpo' => 'Je logboek is privé. Graadstemmen, opmerkingen en waarschuwingen gebruiken alleen je openbare ID, zonder persoonlijke gegevens te tonen.',
			'perfil.idPublicoLabel' => 'OPENBARE AUTEURS-ID (NANOID)',
			'perfil.copiarIdTooltip' => 'Openbare ID kopiëren',
			'perfil.sairPergunta' => 'Weet je zeker dat je wilt uitloggen?',
			'perfil.sairCorpo' => 'Je logboek en klimhistorie blijven veilig opgeslagen in je account en keren terug wanneer je opnieuw inlogt. Je offline topo\'s blijven beschikbaar op dit apparaat.',
			'perfil.completarTitulo' => 'Profiel voltooien',
			'perfil.avisoNomePublico' => 'Andere gebruikers kunnen deze naam zien bij je bijdragen, opmerkingen en stemmen.',
			'perfil.usarAvatarPadrao' => 'Standaard Aresta-avatar gebruiken',
			'perfil.clubeAssociacaoLabel' => 'Klimclub of vereniging (optioneel)',
			'perfil.clubeOutroLabel' => 'Naam van club of vereniging',
			'perfil.clubePesquisarHint' => 'Filter club of vereniging...',
			'perfil.nomeObrigatorioErro' => 'Voer je openbare weergavenaam in (maximaal 50 tekens).',
			'perfil.concluirCadastroBtn' => 'Opslaan en doorgaan',
			'perfil.privacidadeZonaPerigo' => 'Gevarenzone',
			'perfil.excluirIntroducaoTitulo' => 'Accountverwijdering aanvragen',
			'perfil.excluirIntroducaoCorpo' => 'Er wordt niets direct gewist. Je account pauzeert 7 dagen en je kunt annuleren door opnieuw in te loggen. Daarna is verwijdering definitief en sturen we een e-mail.',
			'perfil.excluirOQueSeraApagadoTitulo' => 'Wat na 7 dagen wordt gewist',
			'perfil.excluirPerdaEcossistema' => 'Account, profiel en foto (Aresta Climb, Fixalog en Editor) — sessies worden direct uitgelogd.',
			'perfil.excluirPerdaInteracoes' => 'Stemmen, opmerkingen en waarschuwingen in de app (binnen 30 min verborgen).',
			'perfil.excluirPerdaCadernetaVazia' => 'Je privélogboek in de cloud en op dit toestel.',
			'perfil.excluirPerdaCadernetaComDados' => ({required Object cadenas, required Object tentativas, required Object vias}) => 'Privélogboek (${cadenas} beklimmingen · ${tentativas} pogingen · ${vias} routes).',
			'perfil.excluirOQuePermaneceTitulo' => 'Wat bewaard blijft',
			'perfil.excluirPermaneceContribuicoes' => 'Openbare bijdragen op GitHub (ODbL 1.0 / MPL 2.0) blijven daar staan.',
			'perfil.excluirPermaneceCroquisOffline' => 'Offline topo\'s blijven op dit toestel bewaard.',
			'perfil.excluirCheckboxCiencia' => 'Ik begrijp dat de verwijdering na 7 dagen onomkeerbaar is.',
			'perfil.excluirInstrucaoNome' => 'Typ je profielnaam om te bevestigen:',
			'perfil.excluirInstrucaoPalavraChave' => 'Typ het woord hieronder om te bevestigen:',
			'perfil.excluirCampoHint' => ({required Object alvo}) => 'Typ "${alvo}"',
			'perfil.excluirBtnDefinitivo' => 'Verwijdering over 7 dagen plannen',
			'perfil.excluirEmAndamento' => 'Accountverwijdering plannen...',
			'perfil.excluirAgendamentoConfirmado' => ({required Object data}) => 'Verwijdering gepland. Je account wordt definitief gewist vanaf ${data}.',
			'perfil.excluirSemContaAtiva' => 'Geen actief ingelogd account om te verwijderen.',
			'perfil.excluirPerfilNaoEncontrado' => 'Openbaar profiel niet gevonden in de cloud. Voltooi je profiel of probeer opnieuw.',
			'perfil.carenciaTitulo' => 'Accountverwijdering gepland',
			'perfil.carenciaSubtitulo' => ({required Object data}) => 'Je account wordt definitief verwijderd vanaf ${data}.',
			'perfil.carenciaCorpo' => 'Tijdens de bedenktijd van 7 dagen zijn je bijdragen in de app verborgen en blijft de toegang geblokkeerd totdat je de verwijdering annuleert of uitlogt. Na voltooiing ontvang je een bevestigingsmail.',
			'perfil.carenciaCancelarBtn' => 'Verwijdering annuleren en terug naar de app',
			'perfil.carenciaCancelando' => 'Verwijdering annuleren...',
			'perfil.carenciaSairBtn' => 'Uitloggen',
			'perfil.carenciaContaJaExcluida' => 'Dit account is al definitief verwijderd en kan niet meer worden hersteld. Log uit om de app zonder account te gebruiken.',
			'perfil.carenciaSessaoExpirada' => 'Je sessie is verlopen. Log uit en log opnieuw in om de verwijdering te annuleren.',
			'perfil.carenciaSemConexao' => 'Geen internetverbinding. Maak verbinding om te annuleren of log uit.',
			'perfil.carenciaErroTecnico' => 'Kan verwijdering momenteel niet annuleren. Probeer het zo opnieuw.',
			'perfil.secaoContaEscaladas' => 'ACCOUNT & BEKLIMMINGEN',
			'perfil.secaoAplicativoComunidade' => 'APP & COMMUNITY',
			'perfil.conviteLoginSubtitulo' => 'Synchroniseer je logboek in de cloud en doe mee met graadstemmen, meldingen en opmerkingen.',
			'pico.compartilharTooltip' => 'Gebied delen',
			'pico.excluirGuiaTooltip' => 'Gids verwijderen',
			'pico.buscarBoulderTooltip' => 'Boulder zoeken',
			'pico.buscarViaTooltip' => 'Route zoeken',
			'pico.cardSetoresTitulo' => 'Sectoren & Routes',
			'pico.cardSetoresSubtitulo' => 'Verken sectoren, routes en boulders met filters en kaarten',
			'pico.cardExplorarTitulo' => 'Gebied verkennen',
			'pico.cardExplorarSubtitulo' => 'Aanlooproute, overzichtskaarten, weer en praktische info.',
			'pico.cardRegrasTitulo' => 'Regels & richtlijnen',
			'pico.cardRegrasSubtitulo' => 'Natuurregels, veiligheid, klimethiek en lokale afspraken.',
			'pico.cardComunidadeTitulo' => 'Community',
			'pico.cardComunidadeSubtitulo' => 'Social media, WhatsApp-kanaal, sponsors en lokale ondernemers.',
			'pico.cardCreditosSubtitulo' => 'Ontmoet de auteurs, bijdragers en dankbetuigingen.',
			'pico.voltarMapaSetor' => 'Terug naar sectorkaart',
			'pico.croquiPor' => ({required Object autores}) => 'Topo door ${autores}',
			'pico.infoLocal' => 'Gebiedsinformatie',
			'pico.campoNome' => 'Naam',
			'pico.campoEstado' => 'Deelstaat',
			'pico.maisInfoSecao' => 'Meer informatie',
			'pico.mapasGerais' => 'Overzichtskaarten',
			'pico.nenhumElemento' => 'Geen items beschikbaar.',
			'pico.buscarBoulderHint' => 'Zoek boulder (bijv. V4) of sector...',
			'pico.buscarEscaladaHint' => 'Zoek route (bijv. 7a) of sector...',
			'pico.dificuldadePrefixo' => ({required Object grau}) => 'Graad: ${grau}',
			'pico.ultimaAtualizacaoNaoInformada' => 'Laatste update: Onbekend',
			'pico.ultimaAtualizacaoHoje' => ({required Object hora}) => 'Laatste update: Vandaag om ${hora}',
			'pico.ultimaAtualizacaoOntem' => ({required Object hora}) => 'Laatste update: Gisteren om ${hora}',
			'pico.ultimaAtualizacaoData' => ({required Object data, required Object hora}) => 'Laatste update: ${data} om ${hora}',
			'pico.subExplorarTitulo' => 'GEBIED VERKENNEN',
			'pico.subIntroSubtitulo' => 'Algemene introductie van het gebied.',
			'pico.subSobreLocal' => 'Over het gebied',
			'pico.subSobreLocalSubtitulo' => 'Geschiedenis van het massief, eerste beklimmingen en weetjes.',
			'pico.subComoChegar' => 'Bereikbaarheid',
			'pico.subComoChegarSubtitulo' => 'Aanloopinstructies en navigatie tot onderaan de rots.',
			'pico.subAbrirMaps' => 'Openen in Google Maps',
			'pico.subAbrirMapsSubtitulo' => 'Bekijk locatie en plan de route naar het gebied.',
			'pico.subExtrasSubtitulo' => 'Extra informatie over het gebied.',
			'pico.subComunidadeTitulo' => 'COMMUNITY',
			'pico.subInformacoes' => 'Informatie',
			'pico.subAssociacaoLocal' => 'Lokale klimvereniging',
			'pico.subParceiros' => 'Partners',
			'pico.subComercioLocal' => 'Lokale horeca & winkels',
			'pico.subApoieTitulo' => 'STEUN HET GEBIED',
			'pico.subDoacaoPix' => 'Donatie via Pix',
			'pico.subDoacaoPixSubtitulo' => ({required Object chave}) => 'Help mee aan RVS-boorhaken en relais.\nSleutel: ${chave}',
			'pico.subPixCopiadoToast' => 'Pix-sleutel gekopieerd!',
			'pico.subProdutos' => 'Producten van het gebied',
			'pico.subPatrocinador' => 'Word sponsor',
			'pico.subPatrocinadorSubtitulo' => 'Verbind je merk duurzaam en ethisch met de klimsport.',
			'pico.subEnviarInfo' => 'Informatie insturen',
			'pico.subEnviarInfoSubtitulo' => 'Draag bij met nieuwe routes of correcties.',
			'pico.regrasTitulo' => 'REGELS & RICHTLIJNEN',
			'pico.regrasVazio' => 'Geen specifieke regels geregistreerd voor deze plek. Volg de algemene natuur- en klimethiek.',
			'pico.gpsEmBreve' => 'GPS-functies binnenkort beschikbaar',
			'pico.setorTituloPagina' => 'SECTOREN & ROUTES',
			'pico.setorCompartilharTooltip' => 'Sector delen',
			'pico.setorCompartilharGrupoTooltip' => 'Deelgebied delen',
			'pico.setorNenhumSetorDisponivel' => 'Geen sector beschikbaar.',
			'pico.setorNenhumaViaDisponivel' => 'Geen route beschikbaar.',
			'pico.setorNenhumBoulderDisponivel' => 'Geen boulder beschikbaar.',
			'pico.setorNenhumSetorCadastrado' => 'Er zijn nog geen sectoren of routes geregistreerd voor dit gebied.',
			'pico.setorNenhumSetorFiltrado' => 'Geen sectoren gevonden met de geselecteerde filters.',
			'pico.setorNenhumaEscaladaFiltrada' => 'Geen klimmen gevonden met de geselecteerde filters.',
			'pico.setorVerNoCroqui' => 'Bekijk op topo',
			'pico.setorAbrirCroquiSemantics' => ({required Object nome}) => 'Open topo van sector ${nome}',
			'pico.filtroPadrao' => 'STANDAARD',
			'pico.filtroPadraoMisto' => 'Standaard',
			'pico.filtroGrau' => 'GRAAD',
			'pico.filtroGrauMisto' => 'Graad',
			'pico.filtroAlfabetico' => 'ALFABETISCH',
			'pico.filtroLocalizacao' => 'Locatie',
			'pico.filtroConquistaAutores' => 'Eerste beklimming (Behakers)',
			'pico.filtroApenasClassicas' => 'Alleen klassiekers (★)',
			'pico.filtroClassicas' => 'Klassiekers (★)',
			'pico.filtroModalidadeInativa' => 'Discipline inactief',
			'pico.filtroTodosGrausFaixa' => ({required Object min, required Object max}) => 'Alle graden (${min} t/m ${max})',
			'pico.filtroTodosGraus' => 'Alle graden',
			'pico.filtroGrauUnico' => ({required Object grau}) => 'Graad: ${grau}',
			'pico.filtroGrauFaixa' => ({required Object min, required Object max}) => 'Graad: ${min} t/m ${max}',
			'pico.filtroConectorA' => 't/m',
			'pico.filtroFaixaGrauVias' => 'Graadbereik (Routes)',
			'pico.filtroFaixaGrauBoulders' => 'Graadbereik (Boulders)',
			'pico.filtroFaixaGrau' => 'Graadbereik',
			'pico.filtroAddSetorOuGrupo' => 'Sector of deelgebied toevoegen...',
			'pico.filtroAddSetor' => 'Sector toevoegen...',
			'pico.filtroTodosSetoresGruposAdd' => 'Alle sectoren en deelgebieden toegevoegd',
			'pico.filtroTodosSetoresAdd' => 'Alle sectoren toegevoegd',
			'pico.filtroNenhumLocalAtual' => 'Geen locaties in huidige filters',
			'pico.filtroNenhumSetorAtual' => 'Geen sectoren in huidige filters',
			'pico.filtroAddConquistador' => 'Behaker toevoegen...',
			'pico.filtroTodosConquistadoresAdd' => 'Alle behakers toegevoegd',
			'pico.filtroNenhumConquistadorAtual' => 'Geen behakers in huidige filters',
			'pico.croquiMapasInterativosContagem' => ({required Object n}) => 'Interactieve Topo\'s (${n})',
			'pico.croquiAbrirMapaInterativo' => 'Interactieve Topo openen',
			'pico.croquiTituloPagina' => 'Interactieve Topo',
			'pico.croquiMaisInfo' => 'Meer info',
			'pico.croquiVerMapas' => 'Kaarten',
			'pico.croquiIrParaSetor' => 'Naar sector',
			'pico.croquiIrParaGrupo' => 'Naar deelgebied',
			'pico.croquiCentralizarTooltip' => 'Afbeelding centreren',
			'pico.croquiPaginacaoDe' => ({required Object atual, required Object total}) => '${atual} van ${total}',
			'pico.filtroSecaoFiltros' => 'FILTERS',
			'pico.filtroModalidadesTitulo' => 'Disciplines',
			'pico.setorNenhumaEscaladaFiltrosAtuais' => 'Geen klimmen gevonden met de huidige filters.',
			'pico.filtrosAtivos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('nl'))(n, one: '1 actief', other: '${n} actief', ), 
			'sistema.modoExperimentalAtivo' => 'EXPERIMENTELE MODUS ACTIEF',
			'sistema.sair' => 'SLUITEN',
			'sistema.sessaoPreviaEncerradaTitulo' => 'Voorbeeldsessie beëindigd',
			'sistema.sessaoPreviaEncerradaCorpo' => 'De verbinding met de Desktop Editor is verbroken. Omdat de voorbeeldmodus tijdelijk is, hebben we automatisch de officiële Aresta Climb-catalogus hersteld.',
			'sistema.faseBetaTitulo' => 'Open Bètafase',
			'sistema.faseBetaIntro' => 'Aresta Climb is een onafhankelijk initiatief dat actief samen met de klimgemeenschap wordt ontwikkeld.',
			'sistema.faseBetaItem1Titulo' => 'Doorlopend nieuwe sectoren & topo\'s',
			'sistema.faseBetaItem1Corpo' => 'Onze database met routes, boulders, topo\'s en kaarten wordt continu uitgebreid.',
			'sistema.faseBetaItem2Titulo' => 'Functies in ontwikkeling',
			'sistema.faseBetaItem2Corpo' => 'Geavanceerde filters, 3D-navigatie en prestatieverbeteringen zijn onderweg.',
			'sistema.faseBetaItem3Titulo' => 'Gebouwd met klimmers',
			'sistema.faseBetaItem3Corpo' => 'Jouw ervaring op de rots helpt ons details te verfijnen en prioriteiten te stellen.',
			'sistema.instagramOficial' => 'Officieel Instagram',
			'sistema.comunidadeWhatsapp' => 'WhatsApp-community',
			'sistema.enviarSugestao' => 'Suggestie sturen',
			'sistema.rodapeVersaoBeta' => ({required Object versao}) => 'Aresta Climb v${versao} (Open Bèta)',
			'sistema.atualizeParaBaixar' => 'Werk Aresta bij om weer topo\'s te downloaden en synchroniseren.',
			'sistema.atualizacaoRecomendada' => 'Aanbevolen update: er is een nieuwe versie beschikbaar.',
			'sistema.atualizar' => 'BIJWERKEN',
			'sistema.atualizacaoNecessaria' => 'UPDATE\nVEREIST',
			'sistema.versaoAntigaCorpo' => 'Je versie van Aresta is verouderd en wordt niet meer ondersteund. Werk de app bij in de store om verder te gaan.',
			'sistema.atualizarAgora' => 'NU BIJWERKEN',
			'sistema.previaFalhaConectar' => ({required Object codigo}) => 'Kan niet verbinden met voorbeeldsessie "${codigo}".',
			'sistema.deepLinkNaoEncontrado' => ({required Object uid}) => 'Route of sector voor code "${uid}" niet gevonden. Controleer je internetverbinding of download eerst het klimgebied.',
			'sistema.migracaoVerificando' => 'Internetverbinding controleren...',
			'sistema.migracaoBaixando' => 'Nieuwe topocatalogus downloaden...',
			'sistema.migracaoErro' => 'Database bijwerken mislukt. Controleer je internetverbinding.',
			'sistema.migracaoTitulo' => 'DATABASE-UPDATE',
			'sistema.migracaoCorpo' => 'Deze nieuwe versie bevat structurele verbeteringen aan de topocatalogus en moet eenmalig online synchroniseren.',
			'sistema.migracaoTentarNovamente' => 'Opnieuw proberen',
			'sistema.confirmarPreviaTitulo' => 'Experimentele modus openen?',
			'sistema.confirmarPreviaCorpo' => ({required Object alvo}) => 'Je staat op het punt de app te verbinden met de experimentele sessie of server "${alvo}". Wil je doorgaan?',
			'traducao_croqui.traduzidoPorIa' => 'Vertaald door AI',
			'traducao_croqui.traducaoDesatualizada' => 'Vertaling is mogelijk verouderd',
			'traducao_croqui.verOriginal' => 'Origineel bekijken',
			'traducao_croqui.verTraducao' => 'Vertaling bekijken',
			'traducao_croqui.originalEm' => ({required Object idioma}) => 'Origineel (${idioma})',
			'traducao_croqui.seloIaComAcao' => 'Vertaald door AI · Origineel bekijken',
			'traducao_croqui.seloDesatualizadaComAcao' => 'Vertaling is mogelijk verouderd · Origineel bekijken',
			'traducao_croqui.seloExibindoOriginalComAcao' => ({required Object idioma}) => 'Origineel (${idioma}) · Vertaling bekijken',
			'via.classica' => 'KLASSIEKER',
			'via.grauMaximo' => 'MAXIMALE GRAAD',
			'via.grauOficial' => 'OFFICIËLE GRAAD',
			'via.consensoComunidade' => 'COMMUNITY-CONSENSUS',
			'via.semVotos' => 'Geen stemmen',
			'via.nAvaliacoes' => ({required Object n}) => '${n} beoordelingen',
			'via.distribuicaoVotos' => ({required Object n}) => 'STEMVERDELING (${n})',
			'via.grauJustoCurto' => 'Juist',
			'via.grauJustoZero' => 'Juiste graad (0)',
			'via.grauJustoComNota' => ({required Object grau}) => 'Juist (${grau})',
			'via.registreParaAvaliar' => 'Log je beklimming om te stemmen',
			'via.confirmamGrauPct' => ({required Object pct}) => '${pct}% bevestigt de graad',
			'via.sugeremGrauPct' => ({required Object pct, required Object sinal}) => '${pct}% stelt ${sinal} voor',
			'via.linhaNumero' => ({required Object n}) => 'Lijn #${n}',
			'via.verNoCroquiInterativo' => 'BEKIJK OP INTERACTIEVE TOPO',
			'via.compartilharTooltip' => 'Route delen',
			'via.reportarAlertaTooltip' => 'Veiligheidswaarschuwing melden',
			'via.alertaRegistradoToast' => 'Veiligheidswaarschuwing opgeslagen!',
			'via.comentarioAtualizadoToast' => 'Opmerking bijgewerkt!',
			'via.comentarioExcluidoToast' => 'Opmerking verwijderd.',
			'via.ancoragemPrefixo' => ({required Object tipo}) => 'Relais: ${tipo}',
			'via.enfiadasContagem' => ({required Object n}) => 'TOUWLENGTES (${n})',
			'via.protecoesAbrev' => ({required Object n}) => '${n} haken',
			'via.movelPrefixo' => ({required Object equip}) => 'Trad: ${equip}',
			'via.historicoConquista' => 'HISTORIE & EERSTE BEKLIMMING',
			'via.conquistadores' => 'EERSTBEKLIMMERS / BEHAKERS',
			'via.abertura' => 'GEOPEND',
			'via.manutencao' => 'ONDERHOUD',
			'via.apoieManutencaoPix' => ({required Object chave}) => 'Steun herbehaking (Pix: ${chave})',
			'via.pixManutencaoCopiadoToast' => 'Pix-sleutel gekopieerd!',
			'via.videosBetasContagem' => ({required Object n}) => 'VIDEO\'S & BETA (${n})',
			'via.betasComunidadeContagem' => ({required Object n}) => 'COMMUNITY-BETA (${n})',
			'via.editarComentarioTooltip' => 'Opmerking bewerken',
			'via.excluirComentarioTooltip' => 'Opmerking verwijderen',
			'via.editarComentarioTitulo' => 'Opmerking bewerken',
			'via.editarComentarioSubtitulo' => 'Werk je openbare notitie of beta voor deze route bij.',
			'via.excluirComentarioTitulo' => 'Opmerking verwijderen?',
			'via.excluirComentarioCorpo' => 'Je openbare opmerking wordt definitief verwijderd van deze route.',
			'via.projeto' => 'Project',
			'via.mediaPrefixo' => ({required Object media}) => 'Gem. ${media}',
			'via.artificialLivre' => ({required Object art, required Object livre}) => 'Artificieel ${art} (${livre} vrij)',
			'via.artificialPuro' => ({required Object art}) => 'Artificieel ${art}',
			'via.guiaOficialConquistador' => 'Officiële gids / Behaker',
			'via.specExtensao' => 'LENGTE',
			'via.specParede' => 'WANDHOEK',
			'via.specExposicao' => 'EXPOSITIE',
			'via.specEnfiadas' => 'LENGTES',
			'via.specComprimento' => 'TOTAAL',
			'via.specMaiorEnfiada' => 'LANGSTE TL',
			'via.specDuracao' => 'DUUR',
			'via.specTipo' => 'STIJL',
			'via.specDistancia' => 'AFSTAND',
			'via.specAltura' => 'HOOGTE',
			'via.specProtecoes' => 'ZEKERINGEN',
			'via.secaoDescricao' => 'Beschrijving',
			'via.secaoPecasMoveis' => 'Mobiele zekeringen',
			'via.secaoRackEquipamento' => 'Rack & Materiaal',
			'via.secaoDescricaoAcesso' => 'Aanloopbeschrijving',
			'via.secaoDescricaoAncoragem' => 'Relaisbeschrijving',
			'via.enfiadaNumero' => ({required Object n}) => 'Touwlengte ${n}',
			'via.betaEmOrigem' => ({required Object origem}) => 'Beta op ${origem}',
			'via.assistirVideoBeta' => 'Bekijk Beta-video',
			'via.video' => 'Video',
			'via.consensoEmFormacao' => 'In opbouw',
			'via.minimoVotosConsenso' => ({required Object minimo, required Object atual}) => 'Minimaal ${minimo} stemmen (${atual}/${minimo})',
			_ => null,
		};
	}
}
