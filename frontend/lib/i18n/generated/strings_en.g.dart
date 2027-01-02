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
class TranslationsEn extends Translations with BaseTranslations<AppLocale, Translations> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	TranslationsEn({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.en,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <en>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	/// Access flat map
	@override dynamic operator[](String key) => _meta.getTranslation(key) ?? super[key];

	late final TranslationsEn _root = this; // ignore: unused_field

	@override 
	TranslationsEn $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => TranslationsEn(meta: meta ?? this.$meta);

	// Translations
	@override late final _Translations$alerta$en alerta = _Translations$alerta$en._(_root);
	@override late final _Translations$auth$en auth = _Translations$auth$en._(_root);
	@override late final _Translations$caderneta$en caderneta = _Translations$caderneta$en._(_root);
	@override late final _Translations$clima$en clima = _Translations$clima$en._(_root);
	@override late final _Translations$compartilhamento$en compartilhamento = _Translations$compartilhamento$en._(_root);
	@override late final _Translations$comum$en comum = _Translations$comum$en._(_root);
	@override late final _Translations$comunidade$en comunidade = _Translations$comunidade$en._(_root);
	@override late final _Translations$configuracoes$en configuracoes = _Translations$configuracoes$en._(_root);
	@override late final _Translations$explorar$en explorar = _Translations$explorar$en._(_root);
	@override late final _Translations$feedback$en feedback = _Translations$feedback$en._(_root);
	@override late final _Translations$home$en home = _Translations$home$en._(_root);
	@override late final _Translations$legal$en legal = _Translations$legal$en._(_root);
	@override late final _Translations$meus_croquis$en meus_croquis = _Translations$meus_croquis$en._(_root);
	@override late final _Translations$modalidades$en modalidades = _Translations$modalidades$en._(_root);
	@override late final _Translations$navegacao$en navegacao = _Translations$navegacao$en._(_root);
	@override late final _Translations$perfil$en perfil = _Translations$perfil$en._(_root);
	@override late final _Translations$pico$en pico = _Translations$pico$en._(_root);
	@override late final _Translations$sistema$en sistema = _Translations$sistema$en._(_root);
	@override late final _Translations$traducao_croqui$en traducao_croqui = _Translations$traducao_croqui$en._(_root);
	@override late final _Translations$via$en via = _Translations$via$en._(_root);
}

// Path: alerta
class _Translations$alerta$en extends Translations$alerta$pt_BR {
	_Translations$alerta$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String prefixoSemantics({required Object rotulo}) => 'Hazard: ${rotulo}';
	@override String get faunaTitulo => 'Wildlife';
	@override String get faunaDesc => 'Bees, wasps, snakes, nesting birds, or other wildlife on the route.';
	@override String get rochaInstavelTitulo => 'Loose Rock or Hold';
	@override String get rochaInstavelDesc => 'Loose block, hollow flake, or hold about to break.';
	@override String get protecaoPrecariaTitulo => 'Bad Bolt / Gear';
	@override String get protecaoPrecariaDesc => 'Spinning hanger, severe corrosion, or damaged anchor.';
	@override String get exposicaoTitulo => 'High Exposure (E4+)';
	@override String get exposicaoDesc => 'Serious runout (E4+), ground-fall potential, or spaced bolts.';
	@override String get criadoPorVoce => 'REPORTED BY YOU';
	@override String get confirmadoMaisUm => 'CONFIRMED (+1)';
	@override String reportadoPorEm({required Object autor, required Object data, required Object n}) => 'Reported by ${autor} on ${data} • ${n}x confirmed';
	@override String get entreParaConfirmar => 'Sign in on the Profile tab to confirm or update this hazard.';
	@override String get aindaEstaLa => 'Still there?';
	@override String get naoJaResolveu => 'No, resolved';
	@override String get reportadoPorVoceCheck => '✓ Reported by you';
	@override String get confirmadoPorVoceCheck => '✓ Confirmed by you';
	@override String get simAindaEstaLa => 'Yes, still there';
	@override String get editarBtn => 'Edit hazard';
	@override String get excluirBtn => 'Delete hazard';
	@override String get resolvidoToast => 'Hazard marked as resolved.';
	@override String resolvidoNaViaToast({required Object nome}) => 'Hazard on ${nome} marked as resolved.';
	@override String get atualizadoToast => 'Hazard updated!';
	@override String get falhaAtualizarToast => 'Could not update this hazard.';
	@override String get excluidoToast => 'Hazard deleted.';
	@override String get editarModalTitulo => 'Edit Route Hazard';
	@override String get reportarModalTitulo => 'Report Route Hazard';
	@override String get editarModalSub => 'Update the category or note for this safety warning.';
	@override String get reportarModalSub => 'Warn fellow climbers about immediate safety hazards on this line.';
	@override String get detalheLabel => 'Quick note (optional)';
	@override String get detalheHint => 'e.g. Beehive right by the 3rd bolt';
	@override String get enviarBtn => 'Submit Hazard';
	@override String get excluirModalTitulo => 'Delete Hazard?';
	@override String get excluirModalCorpo => 'This safety warning will be permanently removed from the climb.';
	@override String get resolvidoStatus => 'Resolved';
	@override String get marcarResolvido => 'Mark resolved';
	@override String ativoConfirmacoes({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: 'Active • 1 confirmation',
		other: 'Active • ${n} confirmations',
	);
}

// Path: auth
class _Translations$auth$en extends Translations$auth$pt_BR {
	_Translations$auth$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get entrarTitulo => 'Sign in to your account';
	@override String get entrarSubtitulo => 'Sign in password-free using your social account or a 6-digit email code to sync your climbing logbook.';
	@override String get continuarGoogle => 'Continue with Google';
	@override String get continuarApple => 'Continue with Apple';
	@override String get continuarEmail => 'Continue with Email';
	@override String get voltarOpcoesLogin => 'Other sign-in options';
	@override String get emailLabel => 'Email';
	@override String aguardeSegundos({required Object s}) => 'Wait ${s}s';
	@override String get receberCodigoEmail => 'Send email code';
	@override String get codigo6DigitosLabel => 'Access code';
	@override String get confirmarCodigo => 'Verify code';
	@override String reenviarComSegundos({required Object s}) => 'Resend code (${s}s)';
	@override String get reenviarCodigo => 'Resend code';
	@override String get usarOutroEmail => 'Use a different email';
	@override String limiteTemporario({required Object s}) => 'Temporary rate limit reached. Wait ${s}s before requesting another code.';
	@override String codigoEnviadoPara({required Object email}) => 'We sent an access code to ${email}. Check your inbox and spam folder.';
	@override String get erroEnviarCodigo => 'Could not send the login code. Please try again.';
	@override String get erroValidarCodigo => 'Could not verify the login code. Please try again.';
	@override String get erroGoogle => 'Could not sign in with Google. Please try again.';
	@override String get semContaGoogleDispositivo => 'No Google account found on this device. Add a Google account in your device settings or sign in with an email code.';
	@override String get erroApple => 'Could not sign in with Apple. Please try again.';
	@override String get semConexao => 'No internet connection. Check your signal and try again.';
	@override String get srvChaveInvalida => 'Invalid server API key. Please try again.';
	@override String get srvCodigoExpirado => 'The access code has expired or is invalid.';
	@override String get srvEmailInvalido => 'Please enter a valid email address.';
	@override String get srvProvedorDesabilitado => 'Authentication provider is not enabled on the server.';
	@override String get srvCredencialInvalida => 'Could not validate native credentials on the server.';
	@override String get srvLimiteEnvio => 'Code send limit reached. Please wait a moment and try again.';
	@override String get srvSessaoExpirada => 'Your session has expired. Please sign in again.';
	@override String get srvContaSuspensa => 'This account has been suspended or disabled.';
	@override String get srvCancelado => 'Sign-in cancelled by climber.';
	@override String get validacaoCodigo6Digitos => 'Enter the 6 to 8-digit numeric code sent by email.';
	@override String get servicoIndisponivel => 'Authentication service is currently unavailable.';
	@override String srvCooldownApos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: 'For security purposes, you can request a new code after 1 second.',
		other: 'For security purposes, you can request a new code after ${n} seconds.',
	);
	@override String srvCooldownCada({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: 'For security purposes, you can request a new code once every 1 second.',
		other: 'For security purposes, you can request a new code once every ${n} seconds.',
	);
}

// Path: caderneta
class _Translations$caderneta$en extends Translations$caderneta$pt_BR {
	_Translations$caderneta$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get estatClimaTituloPagina => 'CLIMATE SOURCES & VALIDATION';
	@override String get estatClimaSubtituloHeroi => 'The accuracy of the rain & fire layer is being validated against weather stations (INMET) and rain gauges (CEMADEN). We will only publish a hit rate once it can be reproduced from the data.';
	@override String get estatClimaSecaoFontesTitulo => 'SPECIFIC DATA SOURCES USED';
	@override String get estatClimaGrupoFontesMeteo => '4 WEATHER, RAIN-GAUGE, RADAR & MONITORING SOURCES';
	@override String get estatClimaGrupoFontesNasa => '3 PUBLIC NASA MISSION RESOURCES';
	@override String get estatClimaFonteRainViewerDesc => 'Radar-first ground Doppler weather mosaic (z=7, ~1.1 km/px) and station coverage mask pinpointing real convective rain cells.';
	@override String get estatClimaFonteCemadenDesc => 'Brazilian national network of ground tipping-bucket rain gauges reporting physical 10-minute rainfall, capturing shallow rain beneath high radar beams.';
	@override String get estatClimaFonteInpeDesc => 'INPE BDQueimadas satellite monitoring program tracking daily wildfire hotspots across Brazilian biomes.';
	@override String get estatClimaFonteFirmsDesc => 'VIIRS (375 m) and MODIS (1 km) orbital thermal sensors aboard Suomi NPP, NOAA-20, and Aqua/Terra missions.';
	@override String get estatClimaFonteSrtmDesc => 'Shuttle Radar Topography Mission (30 m preprocessed offline + Supabase) powering real crag elevation, hillshading, and contours.';
	@override String get estatClimaFonteBlueMarbleDesc => 'NASA Blue Marble Next Generation Earth observation imagery powering the orbital satellite globe.';
	@override String get estatClimaAvisoFinal => 'Cliff-face microclimates, crack seepage, sun aspect, and local wind affect actual rock drying. Always inspect conditions in person.';
	@override String get tituloPagina => 'MY LOGBOOK';
	@override String get ascensaoAtualizadaToast => 'Ascent updated in your logbook!';
	@override String get viaIndisponivelOffline => 'Climb is not available offline right now.';
	@override String get totalCadenas => 'Total Sends';
	@override String get taxaAVistaFlash => 'Onsight/Flash Rate';
	@override String get maiorGrauVias => 'Hardest Route';
	@override String get maiorGrauBoulders => 'Hardest Boulder';
	@override String get piramideTitulo => 'Grade Pyramid';
	@override String get nenhumaAscensaoModalidade => 'No ascents logged in this discipline yet.';
	@override String historicoContagem({required Object n}) => 'Ascent History (${n})';
	@override String meusAlertasContagem({required Object n}) => 'My Rock Hazards (${n})';
	@override String get nenhumaAscensaoAinda => 'No ascents logged yet';
	@override String get nenhumaAscensaoSub => 'Your sends logged on route pages will show up here.';
	@override String get editarAscensaoTooltip => 'Edit ascent';
	@override String get excluirAscensaoTooltip => 'Delete ascent';
	@override String get excluirAscensaoTitulo => 'Delete Ascent?';
	@override String get excluirAscensaoCorpo => 'This will permanently remove this ascent from your logbook.';
	@override String get estiloEsportivoLabel => 'Climbing Style';
	@override String get tentativasPegasLabel => 'Attempts / Burns';
	@override String get dataAscensaoLabel => 'Ascent Date';
	@override String get notasPrivadasLabel => 'Private Notes (Crux / Beta)';
	@override String get notasPrivadasHint => 'e.g. Left heel hook at 3rd bolt crux, bring a long runner...';
	@override String get cadenaSalvaToast => 'Send saved to logbook!';
	@override String get tentativaSalvaToast => 'Attempt saved to logbook!';
	@override String get contribuicaoPublica => 'PUBLIC CONTRIBUTION';
	@override String get percepcaoGrau => 'How did the grade feel?';
	@override String get betaOpcionalLabel => 'Community Beta (optional)';
	@override String get betaOpcionalHint => 'e.g. Extend draw #3; good sequence out left at the crux.';
	@override String get conecteParaContribuir => 'Sign in on the Profile tab to share grade votes and public beta with the community guide.';
	@override String get editarModalTitulo => 'Edit Ascent';
	@override String get registrarModalTitulo => 'Log Ascent';
	@override String get salvarEContribuir => 'Save Send & Share Beta';
	@override String get salvarNaCaderneta => 'Save to Logbook';
	@override String encadenadaEm({required Object data, required Object estilo}) => 'Sent on ${data} (${estilo})';
	@override String tentativaEm({required Object data}) => 'Attempt on ${data}';
	@override String get novaAscensaoBtn => 'Log New Ascent / Attempt';
	@override String get registrarCadenaBtn => 'Log Send / Attempt';
	@override String get verNaCaderneta => 'View in logbook';
	@override String get votoGrauSomenteCadena => 'Log a proper send (Onsight, Flash, or Redpoint) to vote on route difficulty.';
}

// Path: clima
class _Translations$clima$en extends Translations$clima$pt_BR {
	_Translations$clima$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get seco => 'Dry';
	@override String get possivelmenteUmido => 'Possibly wet';
	@override String get rochaSecaSemChuva => 'Likely dry · No nearby rain (4 days)';
	@override String chuvaProximaHoje({required Object data}) => 'rain nearby today (${data})';
	@override String get notaJanelaQuatroDias => 'Conservative 4-day window reset whenever rain falls over the region. Always check rock conditions on site.';
	@override String get notaEstimativaSatelite => 'Based on rain gauge and radar — local seepage may vary.';
	@override String get semMedicao => 'No measurement';
	@override String get notaSemMedicao => 'No rain gauge or radar measured rain at this crag. Check the rock on site.';
	@override String get historicoTitulo => 'Rain measured in the last 14 days';
	@override String historicoTotal({required Object mm, required Object medidos, required Object dias}) => '${mm} mm over ${medidos} of ${dias} measured days';
	@override String historicoMaiorDia({required Object mm, required Object data}) => 'Wettest day: ${mm} mm (${data})';
	@override String historicoFonte({required Object estacao, required Object km}) => 'CEMADEN rain gauge • ${estacao} • ${km} km';
	@override String get historicoSemPluviometro => 'No nearby rain gauge — history unavailable for this crag';
	@override String historicoEmFormacao({required Object data}) => 'History being built since ${data}';
	@override String get historicoAindaIndisponivel => 'Measured rain history is not available for this crag yet.';
	@override String historicoAtualizadoEm({required Object data}) => 'Updated on ${data}';
	@override String get historicoDiaSemMedicao => 'Hatched days: no measurement';
	@override String chuva24h({required Object mm}) => 'Last 24 h: ${mm} mm';
	@override String historicoResumoCompacto({required Object mm}) => '${mm} mm measured over 14 days';
	@override String get chuvaFraca => 'Light rain';
	@override String get chuvaModerada => 'Moderate rain';
	@override String get chuvaForte => 'Heavy rain';
	@override String get tempestadeSevera => 'Severe storm';
	@override String get focoIsolado => 'Isolated thermal hotspot';
	@override String get focoQueimada => 'Brushfire hotspot';
	@override String get incendioAtivo => 'Active wildfire';
	@override String get incendioSevero => 'Severe wildfire';
	@override String contagemDias({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '1 day',
		other: '${n} days',
	);
	@override String chuvaProximaDias({required num n, required Object data}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: 'rain nearby 1 day ago (${data})',
		other: 'rain nearby ${n} days ago (${data})',
	);
}

// Path: compartilhamento
class _Translations$compartilhamento$en extends Translations$compartilhamento$pt_BR {
	_Translations$compartilhamento$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String confiraPico({required Object pico, required Object loc, required Object url}) => 'Check out the topo for ${pico}${loc} on Aresta:\n${url}';
	@override String confiraGrupo({required Object grupo, required Object pico, required Object url}) => 'Check out ${grupo} at ${pico} on Aresta:\n${url}';
	@override String confiraSetor({required Object setor, required Object pico, required Object url}) => 'Check out ${setor} at ${pico} on Aresta:\n${url}';
	@override String confiraEscalada({required Object via, required Object grau, required Object setor, required Object pico, required Object url}) => 'Check out ${via}${grau}${setor} at ${pico} on Aresta:\n${url}';
	@override String get modalTitulo => 'Share';
	@override String get modalSubtitulo => 'Choose between a visual card for Stories or a clickable link';
	@override String get btnImagemStories => 'Share Image (Stories)';
	@override String get btnLinkRapido => 'Share Link (WhatsApp)';
	@override String get linkCopiadoParaStoriesToast => 'Link copied! Paste it into the Link sticker on Stories if you like.';
	@override String get acaoToastCaderneta => 'Share';
	@override String get seloAscensaoTooltip => 'Share ascent';
	@override String get cardTipoPico => 'CLIMBING CRAG';
	@override String get cardTipoGrupo => 'SECTOR GROUP';
	@override String get cardTipoSetor => 'CLIMBING SECTOR';
	@override String cardFaixaGraus({required Object faixa}) => 'Grades ${faixa}';
	@override String cardContagemSetores({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '1 sector',
		other: '${n} sectors',
	);
	@override String cardContagemEscaladas({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '1 climb',
		other: '${n} climbs',
	);
}

// Path: comum
class _Translations$comum$en extends Translations$comum$pt_BR {
	_Translations$comum$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get seletorIdiomaTitulo => 'APP LANGUAGE';
	@override String get seletorIdiomaSubtitulo => 'Choose the language displayed across all Aresta Climb screens.';
	@override String get seletorIdiomaTooltip => 'Switch app language';
	@override String get voltar => 'Back';
	@override String get segureParaInicio => 'Hold to jump to Home';
	@override String get fechar => 'Close';
	@override String get cancelar => 'Cancel';
	@override String get cancelarCaixaAlta => 'CANCEL';
	@override String get salvar => 'Save';
	@override String get salvarAlteracoes => 'Save Changes';
	@override String get excluir => 'Delete';
	@override String get excluirCaixaAlta => 'DELETE';
	@override String get entendi => 'GOT IT';
	@override String get tentarNovamente => 'Try again';
	@override String get desfazer => 'Undo';
	@override String get limpar => 'Clear';
	@override String get aplicar => 'Apply';
	@override String get semNome => 'Unnamed';
	@override String get semNomeCaixaAlta => 'UNNAMED';
	@override String get localDesconhecido => 'UNKNOWN LOCATION';
	@override String get pico => 'Crag';
	@override String get setor => 'Sector';
	@override String get grupo => 'Area';
	@override String get offline => 'Offline';
	@override String get salvoOffline => 'Saved offline';
	@override String get salvoOfflineCaixaAlta => 'SAVED OFFLINE';
	@override String get catalogo => 'Catalog';
	@override String abrindo({required Object titulo}) => 'Opening ${titulo}...';
	@override String baixando({required Object nome}) => 'Downloading ${nome}...';
	@override String baixadoSucesso({required Object nome}) => '${nome} downloaded';
	@override String salvoOfflineToast({required Object nome}) => '${nome} saved offline!';
	@override String falhaBaixar({required Object nome}) => 'Failed to download ${nome}';
	@override String get semConexao => 'No internet connection.';
	@override String get erroAbrirLink => 'Could not open link.';
	@override String get linkCopiado => 'Link copied!';
	@override String get abrirLink => 'OPEN LINK';
	@override String get acessar => 'OPEN ';
	@override String get verificandoAtualizacoes => 'Checking for updates...';
	@override String get erroVerificarAtualizacoes => 'Error checking for updates. Please try again later.';
	@override String concluidoComFalhas({required Object falhas}) => 'Completed with errors: ${falhas}';
	@override String get catalogoAtualizadoSucesso => 'Catalog updated successfully!';
	@override String get catalogoJaAtualizado => 'Catalog is already up to date.';
	@override String get nenhumCroquiPrecisavaAtualizar => 'No topos needed updating.';
	@override String get croquisAtualizados => 'Topos have been updated!';
	@override String get sincronizandoServing => 'Syncing with serving...';
	@override String get semConexaoServing => 'No connection to serving.';
	@override String get erroSincronizarServing => 'Error syncing with serving. Please try again later.';
	@override String sincronizadoComFalhas({required Object falhas}) => 'Synced with errors on: ${falhas}';
	@override String get catalogoAtualizadoServing => 'Catalog updated from serving!';
	@override String get catalogoJaRecenteServing => 'Catalog is already on the latest serving version.';
	@override String get versaoDesatualizadaToast => 'Your Aresta version is outdated. Update to keep downloading topos.';
	@override String guiaAtualizadoToast({required Object nome}) => 'The guide for ${nome} was updated!';
	@override String get erroSincronizarDadosToast => 'Error syncing data. Please try again later.';
	@override String get croquisBaixadosAtualizadosToast => 'Your downloaded topos have been updated!';
	@override String get atualizadoAgora => 'updated just now';
	@override String get enviarFeedbackTooltip => 'Send Feedback / Report Bug';
	@override String get feedbackIndisponivelDev => 'Feedback submission is unavailable in this development environment.';
	@override String get sincronizarServingTooltip => 'Sync with serving';
	@override String get buscarPicosHint => 'Search crags to climb...';
	@override String get mapaGeral => 'Overview Map';
	@override String get fecharCaixaAlta => 'CLOSE';
	@override String notifBaixandoPct({required Object pct}) => 'Downloading... ${pct}%';
	@override String get notifCroquiSalvoOffline => '✓ Topo saved for offline use.';
	@override String get notifFalhaBaixarCroqui => 'Failed to download topo. Check your connection.';
	@override String aplicarResultados({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: 'Apply (1 result)',
		other: 'Apply (${n} results)',
	);
	@override String atualizadoHaAnos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: 'updated 1 year ago',
		other: 'updated ${n} years ago',
	);
	@override String atualizadoHaMeses({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: 'updated 1 month ago',
		other: 'updated ${n} months ago',
	);
	@override String atualizadoHaDias({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: 'updated 1 day ago',
		other: 'updated ${n} days ago',
	);
	@override String atualizadoHaHoras({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: 'updated 1 hour ago',
		other: 'updated ${n} hours ago',
	);
	@override String atualizadoHaMinutos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: 'updated 1 minute ago',
		other: 'updated ${n} minutes ago',
	);
}

// Path: comunidade
class _Translations$comunidade$en extends Translations$comunidade$pt_BR {
	_Translations$comunidade$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get sobreTimeTitulo => 'ABOUT THE TEAM';
	@override String get sobreTimeSub => 'Meet the developers and contributors behind Aresta.';
	@override String get whatsappTitulo => 'WHATSAPP GROUP';
	@override String get whatsappSub => 'Join to ask questions, share ideas, and get Aresta updates.';
	@override String get instagramTitulo => 'OFFICIAL INSTAGRAM';
	@override String get instagramSub => 'Follow the latest crag releases, updates, and behind-the-scenes.';
	@override String get linkedinTitulo => 'PROJECT LINKEDIN';
	@override String get linkedinSub => 'Follow news, milestones, and institutional updates from Aresta.';
	@override String get githubTitulo => 'ARESTA GITHUB';
	@override String get githubSub => 'Browse our open-source GitHub repositories.';
	@override String get termosTitulo => 'Terms of Use & Privacy';
	@override String get termosSub => 'Outdoor risk assumption and offline-first privacy guidelines.';
	@override String rodapeVersao({required Object versao}) => 'Aresta Climb v${versao} • Open Beta';
	@override String get iniciativaLivre => 'An independent initiative for free outdoor climbing.';
	@override String get termosModalHeader => 'TERMS & PRIVACY';
	@override String get politicaModalHeader => 'PRIVACY POLICY';
	@override String get timeConhecaSubtitulo => 'WHO MAINTAINS ARESTA';
	@override String get timeToqueFotoLinhaTempo => 'Tap a person to see their work and time in the project';
	@override String timePeriodoAtividade({required Object inicio, required Object fim}) => 'In the project from ${inicio} to ${fim}';
	@override String timePeriodoAtePresente({required Object inicio}) => 'In the project from ${inicio} to present';
	@override String get timePresente => 'present';
	@override String get timeFecharLinhaTempo => 'Close details';
	@override String get timeAreaCodigo => 'Code';
	@override String get timeAreaDesign => 'Design';
	@override String get timeAreaMarketing => 'Marketing';
	@override String get timeAreaGrowth => 'Growth';
	@override String get timeOutrosContribuidoresTitulo => 'OTHER CONTRIBUTORS';
	@override String get timeOutrosContribuidoresSubtitulo => 'People who contributed in earlier stages of building Aresta.';
	@override String get timeMantenedoresTitulo => 'TOPO MAINTAINERS & AUTHORS';
	@override String get timeMantenedoresSubtitulo => 'Route-setters, authors, and local climbing associations who map, bolt, and care for the crags cataloged on Aresta.';
	@override String get timeMantenedoresReivindicar => 'Are you a topo author? Learn how to claim official review';
	@override String timeMantenedoresVerTodos({required Object n}) => 'See all ${n} topos';
	@override String get timeMantenedoresMostrarMenos => 'Show less';
	@override late final _Translations$comunidade$timeResumos$en timeResumos = _Translations$comunidade$timeResumos$en._(_root);
}

// Path: configuracoes
class _Translations$configuracoes$en extends Translations$configuracoes$pt_BR {
	_Translations$configuracoes$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get titulo => 'Settings';
	@override String get idiomaTitulo => 'LANGUAGE';
	@override String get idiomaSubtitulo => 'Instantly switch the display language across the entire app.';
	@override String get aparenciaTitulo => 'APPEARANCE';
	@override String get aparenciaSub => 'Customize the app theme.';
	@override String get escolherTemaManual => 'Choose theme manually';
	@override String get temaEscuro => 'DARK';
	@override String get perfilCadernetaTitulo => 'PROFILE & LOGBOOK';
	@override String get perfilCadernetaSub => 'Show or hide your profile and ascent logging on routes without erasing local data.';
	@override String get exibirPerfilSwitch => 'Show Profile & Logbook on screens';
	@override String get exploracaoClimaBetaTitulo => '3D MAP & WEATHER (EXPERIMENTAL)';
	@override String get exploracaoClimaBetaSub => 'Replaces the classic map with the experimental 3D/2D map with rain & fire radar on the Explore tab and enables the rock wetness indicator on crag pages.';
	@override String get exploracaoClimaBetaSwitch => 'Enable new Explore & wetness indicator';
	@override String get conectarEditorTitulo => 'Connect Editor';
	@override String get conectarEditorInstrucao => 'Enter the 8-character code from Desktop Editor or scan the QR Code.';
	@override String get conectarEditorHint => 'e.g. k9x2-p83a or full URL';
	@override String get escanearQrBtn => 'SCAN QR CODE';
	@override String get comoFuncionaEditor => 'How does Desktop Editor work? Learn more';
	@override String get conectarBtn => 'CONNECT';
	@override String get modoExperimentalTitulo => 'EXPERIMENTAL / PREVIEW MODE';
	@override String get modoExperimentalSub => 'Viewing live-synced topos from Desktop Editor.';
	@override String get voltarModoOficialBtn => 'RETURN TO OFFICIAL MODE';
	@override String get modoOficialTitulo => 'OFFICIAL MODE';
	@override String get modoOficialSub => 'Connected to the official Aresta Climb catalog. You can pair with Desktop Editor to preview new topos live.';
	@override String get conectarEditorPreviaBtn => 'CONNECT TO EDITOR / PREVIEW';
	@override String get comoFazerSaibaMais => 'How does it work? Learn more';
	@override String get voltandoOficialToast => 'Returning to official catalog...';
	@override String get reativandoExpToast => 'Restoring local experimental data...';
	@override String get reativarExpBtn => 'REACTIVATE EXPERIMENTAL MODE';
	@override String get apagarTudoTitulo => 'Erase Everything?';
	@override String get apagarTudoCorpo => 'This will permanently erase the experimental index and all topos downloaded in preview mode. Continue?';
	@override String get apagarTudoBtn => 'ERASE ALL';
	@override String get ambienteExpLimpoToast => 'Experimental environment cleared.';
	@override String get limparExpBtn => 'CLEAR EXPERIMENTAL DATA';
	@override String get conectadoEditorToast => 'Connected to editor repository!';
	@override String erroIndiceStatus({required Object status}) => 'Error: Could not reach index (Status ${status})';
	@override String get erroConexaoUrl => 'Connection error: Check the URL';
	@override String get testarObsolescenciaBtn => 'TEST DEPRECATION NOTICE';
	@override String get testarBloqueioBtn => 'TEST HARD-BLOCK SCREEN';
}

// Path: explorar
class _Translations$explorar$en extends Translations$explorar$pt_BR {
	_Translations$explorar$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get viagemSheetTitulo => 'Travel estimate';
	@override String get viagemSheetTempoMedioRotulo => 'Average time (normal flow)';
	@override String get viagemSheetDistanciaEstradaRotulo => 'Road distance';
	@override String get viagemSheetNotaExplicativa => 'Calculated offline using OpenStreetMap roads and speed limits from your current location. Live traffic is not included — peak hours may take longer.';
	@override String get viagemSheetVerTransitoMapsBtn => 'View traffic on Google Maps';
	@override String get viagemSheetFecharBtn => 'Got it';
	@override String get buscaHint => 'Search crag, town, or route...';
	@override String get trocarServing => 'Switch serving';
	@override String ateKm({required Object km}) => 'Within ${km} km';
	@override String get viasBrasileiro => 'Routes (BR Scale)';
	@override String get boulderEscalaV => 'Boulder (V Scale)';
	@override String get filtrosOrdenacao => 'Filters & Sorting';
	@override String get ordenacaoSecao => 'SORT BY';
	@override String get maisProximos => 'Closest first';
	@override String get alfabeticoAZ => 'Alphabetical (A-Z)';
	@override String get maisEscaladas => 'Most climbs';
	@override String get modalidadesSecao => 'DISCIPLINES';
	@override String get dificuldadeSecao => 'GRADE RANGE';
	@override String get alcanceSecao => 'RANGE & AVAILABILITY';
	@override String get salvosOffline => 'Saved Offline';
	@override String verNPicos({required Object total}) => 'Show ${total} crags';
	@override String get modoMapa => 'Map';
	@override String get modoDividir => 'Split';
	@override String get modoLista => 'List';
	@override String contagemPicos({required Object n}) => '${n} CRAGS';
	@override String get verNoMapa => 'VIEW ON MAP';
	@override String get nenhumPicoEncontrado => 'No crags found.';
	@override String get setorPrincipal => 'Main Sector';
	@override String acimaDoMar({required Object metros}) => '${metros} m above sea level';
	@override String get botaoClimaMapa => 'Rain & Fire';
	@override String get avisoClimaTitulo => 'Usage notice';
	@override String get avisoClimaCorpo => 'Aresta combines 3 observed radar, rain-gauge & fire sources (RainViewer, CEMADEN, INPE BDQueimadas) and 3 public NASA mission resources (FIRMS VIIRS/MODIS, SRTM 30m, Blue Marble), refreshed every 10 minutes. We are still validating the accuracy of this information against independent stations. Take this as a reference tool instead of absolute truth.';
	@override String get avisoClimaConfirmar => 'OK, show on map';
	@override String get botaoVerEstatisticasClima => 'View sources';
	@override String get climaAtualizadoAgora => 'Updated just now';
	@override String climaAtualizadoHaMin({required Object min}) => 'Updated ${min} min ago';
	@override String climaDadosAntigosHaMin({required Object min}) => 'Stale data (${min} min)';
	@override String climaRadarIndisponivelDesde({required Object hora}) => 'Radar unavailable since ${hora}';
}

// Path: feedback
class _Translations$feedback$en extends Translations$feedback$pt_BR {
	_Translations$feedback$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get perguntaTipo => 'What is your feedback about?';
	@override String get sobreCroqui => 'About the Topo';
	@override String get sobreApp => 'About the App';
	@override String get hintDescricao => 'Describe the issue or suggestion...';
	@override String get avisoPublico => 'Public feedback. No personal data is exposed.';
	@override String get enviarBtn => 'Send';
	@override String get navegar => 'Navigate';
	@override String get desenhar => 'Draw';
	@override String get recebidoObrigado => 'Feedback received! Thank you so much for helping improve the app.';
	@override String get indisponivelSemAtestacao => 'Automatic verification is unavailable on this custom Android system. Please share your report through our community channels (WhatsApp or GitHub)!';
}

// Path: home
class _Translations$home$en extends Translations$home$pt_BR {
	_Translations$home$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get configuracoesTooltip => 'Settings';
	@override String get sincronizarTooltip => 'Sync catalog and topos';
	@override String get boasVindas => 'WELCOME!';
	@override String get boraPraPedra => 'READY TO CLIMB?';
	@override String get descricaoHeroi => 'The definitive outdoor climbing guide. Explore local crags, routes, and boulders, and save full topos for 100% offline access.';
	@override String get buscaHint => 'Search crags, sectors, or routes...';
	@override String get erroAbrirSalvo => 'Error opening saved topo. Please try syncing again.';
	@override String get croquiNaoSalvoOffline => 'This topo is not saved offline yet. Connect to the internet to open it.';
	@override String get maisProximosTitulo => 'CLOSEST TO YOU';
	@override String get permitaLocalizacao => 'Allow location access to see the crags closest to you.';
	@override String get permitirLocalizacaoBtn => 'Allow Location';
	@override String get aguardandoGps => 'Waiting for GPS signal...';
	@override String get nenhumPicoLocalizado => 'No crags with coordinates found.';
	@override String get verMais => 'SEE MORE';
	@override String get comoFunciona => 'HOW IT WORKS';
	@override String get guiaRapidoTitulo => 'ARESTA QUICK GUIDE';
	@override String get guiaRapidoSubtitulo => 'Everything you need to go straight from the app to the rock.';
	@override String get passo1Titulo => 'FIND THE CRAG';
	@override String get passo1Desc => 'Check drive time in the carousel or explore the 3D/2D Geoid with terrain, live GPS, storm radar, wildfire tracking, and rock wetness.';
	@override String get passo2Titulo => 'SAVE OFFLINE';
	@override String get passo2Desc => 'Open any crag instantly while online or download the full guide to navigate 100% offline at the cliff base.';
	@override String get passo3Titulo => 'INTERACTIVE TOPO';
	@override String get passo3Desc => 'Tap route lines on the wall photo to check grades and bolts, and view or report live rock hazards (🐝, 🪨, 🔩, ⚠️).';
	@override String get passo4Titulo => 'LOGBOOK & COMMUNITY';
	@override String get passo4Desc => 'Log sends, vote on grade consensus, and expand community beta videos & notes only when you want (collapsed by default against spoilers).';
	@override String get passo5Titulo => 'FAST JUMP TO HOME';
	@override String get passo5Desc => 'Tap back to go up one level, or press and hold the back button to jump straight back to Home.';
	@override String get passo6Titulo => 'SHARE';
	@override String get passo6Desc => 'Send direct links for routes, sectors, and crags so your climbing partners open them right in the app or browser.';
	@override String get conservacaoTitulo => 'CONSERVATION & ACCESS';
	@override String get conservacaoCorpo => 'Crag access depends on care, ethics, and respect for local communities. Every area has its rules, stewards, and history. Climbing responsibly keeps our crags open.';
	@override String get buscaTodos => 'All';
	@override String get buscaPicos => 'Crags';
	@override String get buscaSetores => 'Sectors';
	@override String get buscaDica => 'Tip: search by crags, sectors, routes, or grades (e.g. 7a, V4)';
	@override String get buscaNenhumResultado => 'No results found.';
	@override String buscaFiltroPrefixo({required Object filtro}) => 'Filter: ${filtro}';
	@override String salvosOfflineTitulo({required Object n}) => 'SAVED OFFLINE (${n})';
	@override String get verTodosCroquis => 'SEE ALL';
}

// Path: legal
class _Translations$legal$en extends Translations$legal$pt_BR {
	_Translations$legal$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get termosTitulo => 'Terms of Use';
	@override String get politicaTitulo => 'Privacy Policy';
	@override String get erroTermos => 'Error loading terms. Please try again later.';
	@override String get erroPolitica => 'Error loading privacy policy.';
	@override String get bannerAtualizacao => '🌟 We updated our legal documents. Please review and confirm your acceptance.';
	@override String dataAtualizacao({required Object data}) => 'Updated on: ${data}';
	@override String aceitoEm({required Object data, required Object hora}) => 'Accepted on ${data} at ${hora}';
	@override String get concordoCheckbox => 'I have read and agree to the Terms of Use and Privacy Policy.';
	@override String get aceitarContinuar => 'Accept Terms & Continue';
	@override String get selecionarIdiomaTooltip => 'Change language';
}

// Path: meus_croquis
class _Translations$meus_croquis$en extends Translations$meus_croquis$pt_BR {
	_Translations$meus_croquis$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get croquisTitulo => 'MY TOPOS';
	@override String get croquisSubtitulo => 'OFFLINE STORAGE';
	@override String get croquisVazio => 'No topos saved offline yet.';
	@override String get croquisAbrirOffline => 'OPEN OFFLINE';
	@override String get croquisErroAbrir => 'Error opening offline guide.';
	@override String get croquisExcluirTitulo => 'Delete?';
	@override String croquisExcluirPergunta({required Object nome}) => 'Delete the offline guide for ${nome}?';
	@override String get croquisExcluidoToast => 'Guide deleted.';
	@override String get croquisErroExcluirToast => 'Error deleting guide.';
	@override String get croquisGuiaRemovidoToast => 'Guide removed from offline storage.';
	@override String offlineSalvarComTamanho({required Object tamanho}) => 'Save Offline (${tamanho})';
	@override String get offlineSalvarSemTamanho => 'Save Offline';
	@override String get offlineModoOnlineTitulo => 'ONLINE MODE';
	@override String get offlineModoOnlineDesc => 'You are browsing online. Save the complete guide to use without cell signal at the crag.';
	@override String offlineBaixandoPct({required Object pct}) => 'DOWNLOADING (${pct}%)...';
	@override String get offlineSalvarParaPedraTitulo => 'SAVE FOR THE CRAG?';
	@override String offlineSalvarParaPedraCorpo({required Object nome}) => 'Remember: there is often no cell service at the cliff. To view ${nome} topos and grades offline, save the guide first.';
	@override String get offlineSairSemSalvar => 'Leave Without Saving';
	@override String get offlineSemConexaoTitulo => 'YOU ARE OFFLINE';
	@override String offlineSemConexaoCorpo({required Object nome}) => 'This content belongs to ${nome}, which is not saved offline on your device yet. Reconnect to the internet and try again.';
	@override String get offlineAindaSemConexao => 'Still offline. Check your connection and try again.';
	@override String get offlineTentandoConectar => 'Reconnecting...';
	@override String get croquisExplorarBtn => 'Explore topos';
	@override String resumoArmazenamentoComTamanho({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(qtd,
		one: '${qtd} topo saved • ${tamanho} on device',
		other: '${qtd} topos saved • ${tamanho} on device',
	);
	@override String resumoArmazenamentoSemTamanho({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(qtd,
		one: '${qtd} topo saved on device',
		other: '${qtd} topos saved on device',
	);
	@override String get ordenarRecentes => 'Recently opened';
	@override String get ordenarMaiorTamanho => 'Largest size';
	@override String get ordenarAlfabetica => 'Alphabetical';
	@override String get selecionarBtn => 'Select';
	@override String get cancelarSelecaoBtn => 'Cancel';
	@override String get selecionarTodosBtn => 'Select all';
	@override String get desmarcarTodosBtn => 'Clear selection';
	@override String selecionadosContagem({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(qtd,
		zero: 'No topos selected',
		one: '${qtd} selected',
		other: '${qtd} selected',
	);
	@override String excluirLoteComTamanhoBtn({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(qtd,
		one: 'Delete ${qtd} topo (free ${tamanho})',
		other: 'Delete ${qtd} topos (free ${tamanho})',
	);
	@override String excluirLoteSemTamanhoBtn({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(qtd,
		one: 'Delete ${qtd} topo',
		other: 'Delete ${qtd} topos',
	);
	@override String get excluirLoteDialogoTitulo => 'Delete saved topos?';
	@override String excluirLoteDialogoPerguntaComTamanho({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(qtd,
		one: 'Delete ${qtd} saved topo and free ${tamanho} on your device?',
		other: 'Delete ${qtd} saved topos and free ${tamanho} on your device?',
	);
	@override String excluirLoteDialogoPerguntaSemTamanho({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(qtd,
		one: 'Delete ${qtd} saved topo from your device?',
		other: 'Delete ${qtd} saved topos from your device?',
	);
	@override String excluirLoteSucessoComTamanhoToast({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(qtd,
		one: '${qtd} topo deleted (${tamanho} freed).',
		other: '${qtd} topos deleted (${tamanho} freed).',
	);
	@override String excluirLoteSucessoSemTamanhoToast({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(qtd,
		one: '${qtd} topo deleted.',
		other: '${qtd} topos deleted.',
	);
	@override String excluirLoteFalhaParcialToast({required Object falhas}) => 'Some guides could not be deleted (${falhas} failed).';
	@override String get croquiEmDownloadBloqueado => 'Updating now';
}

// Path: modalidades
class _Translations$modalidades$en extends Translations$modalidades$pt_BR {
	_Translations$modalidades$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get esportiva => 'Sport';
	@override String get esportivas => 'Sport';
	@override String get esportivasMinusculo => 'sport';
	@override String get movel => 'Trad';
	@override String get moveis => 'Trad';
	@override String get moveisMinusculo => 'trad';
	@override String get movelTrad => 'Trad';
	@override String get boulder => 'Boulder';
	@override String get boulders => 'Boulders';
	@override String get bouldersMinusculo => 'boulders';
	@override String get multienfiada => 'Multi-pitch';
	@override String get multienfiadas => 'Multi-pitch';
	@override String get multiplasEnfiadasMinusculo => 'multi-pitch';
	@override String get paredao => 'Big Wall / Multi-pitch';
	@override String get highline => 'Highline';
	@override String get highlines => 'Highlines';
	@override String get highlinesMinusculo => 'highlines';
	@override String get mista => 'Mixed';
	@override String get outro => 'Other';
	@override String get outras => 'Other';
	@override String get via => 'Route';
	@override String get vias => 'Routes';
	@override String get viasMinusculo => 'routes';
	@override String get escaladaMinusculo => 'climb';
	@override String get escaladasMinusculo => 'climbs';
	@override String get setorMinusculo => 'sector';
	@override String get setoresMinusculo => 'sectors';
	@override String get setoresCaixaAlta => 'SECTORS';
	@override String deTotal({required Object qtd, required Object total, required Object plural}) => '${qtd} of ${total} ${plural}';
	@override String get estiloAVista => 'Onsight';
	@override String get estiloFlash => 'Flash';
	@override String get estiloTrabalhado => 'Redpoint';
	@override String get estiloTentativa => 'Attempt';
	@override String get estiloGuiado => 'Lead';
	@override String get estiloTopRope => 'Top Rope';
	@override String get estiloSolo => 'Solo';
	@override String get estiloTentativaSingular => 'attempt';
	@override String get estiloTentativaPlural => 'attempts';
	@override String get esportivaMinusculo => 'sport route';
	@override String get movelMinusculo => 'trad route';
	@override String get boulderMinusculo => 'boulder';
	@override String get multienfiadaMinusculo => 'multi-pitch';
	@override String get multienfiadasMinusculo => 'multi-pitches';
	@override String get highlineMinusculo => 'highline';
}

// Path: navegacao
class _Translations$navegacao$en extends Translations$navegacao$pt_BR {
	_Translations$navegacao$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get inicio => 'HOME';
	@override String get explorar => 'EXPLORE';
	@override String get meusCroquis => 'TOPOS';
	@override String get perfil => 'PROFILE';
	@override String get inicioCurto => 'Home';
	@override String get gps => 'GPS';
	@override String get mapaGlobalTitulo => 'Global Map';
	@override String get qrTituloPagina => 'Scan QR Code';
	@override String get qrAponteCamera => 'Point your camera at the\nrepository QR Code';
	@override String get gpsDesligadoUltimaConhecida => 'GPS is off; centering on your last known location.';
	@override String get gpsAtiveAparelho => 'Turn on device GPS to center on your location.';
	@override String get gpsPermissaoNegada => 'Location permission denied.';
	@override String get gpsSinalIndisponivel => 'Could not get a GPS signal right now.';
}

// Path: perfil
class _Translations$perfil$en extends Translations$perfil$pt_BR {
	_Translations$perfil$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get escaladorPadrao => 'Climber';
	@override String get editarBtn => 'Edit profile';
	@override String get metricaCadenas => 'SENDS';
	@override String get metricaTentativas => 'ATTEMPTS';
	@override String get metricaPicos => 'CRAGS';
	@override String get metricaVias => 'ROUTES';
	@override String get entrarConta => 'Sign in';
	@override String get minhaCaderneta => 'My logbook';
	@override String get meusCroquisOffline => 'My offline topos';
	@override String get dadosPrivacidade => 'Data & privacy';
	@override String get sair => 'Sign out';
	@override String get excluirConta => 'Delete account';
	@override String get idCopiadoToast => 'Public ID copied!';
	@override String get semConexaoExcluir => 'No internet connection. Connect online to delete your account.';
	@override String get erroExcluirConta => 'Could not delete account right now.';
	@override String get dialogEditarTitulo => 'Edit Profile';
	@override String get alterarFoto => 'Change profile photo';
	@override String get tirarFoto => 'Take photo';
	@override String get escolherGaleria => 'Choose from gallery';
	@override String get ajustarFotoTitulo => 'Adjust photo';
	@override String get ajustarFotoDica => 'Drag and pinch to frame inside the circle';
	@override String get confirmarFotoBtn => 'Use photo';
	@override String get nomeAtletaLabel => 'Climber name';
	@override String get privacidadeTitulo => 'Data & Privacy';
	@override String get privacidadeCorpo => 'Your logbook is private. Grade votes, comments, and safety alerts use only your public ID without exposing personal data.';
	@override String get idPublicoLabel => 'PUBLIC AUTHOR ID (NANOID)';
	@override String get copiarIdTooltip => 'Copy public ID';
	@override String get sairPergunta => 'Sign out of your account?';
	@override String get sairCorpo => 'Your logbook and ascent history remain safely saved in your account and return when you sign in again. Your offline topos stay available on this device.';
	@override String get completarTitulo => 'Complete Profile';
	@override String get avisoNomePublico => 'Other users will see this display name on your contributions, comments, and votes.';
	@override String get usarAvatarPadrao => 'Use default Aresta avatar';
	@override String get clubeAssociacaoLabel => 'Climbing club or association (optional)';
	@override String get clubeOutroLabel => 'Club or association name';
	@override String get clubePesquisarHint => 'Filter club or association...';
	@override String get nomeObrigatorioErro => 'Enter your public display name (up to 50 characters).';
	@override String get concluirCadastroBtn => 'Save and continue';
	@override String get privacidadeZonaPerigo => 'Danger zone';
	@override String get excluirIntroducaoTitulo => 'Request account deletion';
	@override String get excluirIntroducaoCorpo => 'Nothing is erased right away. Your account pauses for 7 days and you can cancel by signing in again. After that, everything is permanently deleted and we email you.';
	@override String get excluirOQueSeraApagadoTitulo => 'What will be deleted after 7 days';
	@override String get excluirPerdaEcossistema => 'Account, profile, and photo (Aresta Climb, Fixalog, and Editor) — sessions sign out now.';
	@override String get excluirPerdaInteracoes => 'In-app votes, comments, and alerts (hidden within 30 min).';
	@override String get excluirPerdaCadernetaVazia => 'Your private logbook in the cloud and on this device.';
	@override String excluirPerdaCadernetaComDados({required Object cadenas, required Object tentativas, required Object vias}) => 'Private logbook (${cadenas} sends · ${tentativas} attempts · ${vias} routes).';
	@override String get excluirOQuePermaneceTitulo => 'What remains';
	@override String get excluirPermaneceContribuicoes => 'Public GitHub contributions (ODbL 1.0 / MPL 2.0) stay there.';
	@override String get excluirPermaneceCroquisOffline => 'Offline topos stay saved on this device.';
	@override String get excluirCheckboxCiencia => 'I understand that after 7 days deletion cannot be undone.';
	@override String get excluirInstrucaoNome => 'Type your profile name to confirm:';
	@override String get excluirInstrucaoPalavraChave => 'Type the word below to confirm:';
	@override String excluirCampoHint({required Object alvo}) => 'Type "${alvo}"';
	@override String get excluirBtnDefinitivo => 'Schedule deletion in 7 days';
	@override String get excluirEmAndamento => 'Scheduling account deletion...';
	@override String excluirAgendamentoConfirmado({required Object data}) => 'Deletion scheduled. Your account will be permanently deleted starting on ${data}.';
	@override String get excluirSemContaAtiva => 'No active signed-in account to delete.';
	@override String get excluirPerfilNaoEncontrado => 'We could not find your public profile in the cloud. Complete your profile or try again.';
	@override String get carenciaTitulo => 'Account deletion scheduled';
	@override String carenciaSubtitulo({required Object data}) => 'Your account will be permanently deleted starting on ${data}.';
	@override String get carenciaCorpo => 'During the 7-day grace period, your in-app contributions stay hidden and access remains locked until you cancel deletion or sign out. Once deletion completes, we will send a confirmation email.';
	@override String get carenciaCancelarBtn => 'Cancel deletion and return to app';
	@override String get carenciaCancelando => 'Cancelling deletion...';
	@override String get carenciaSairBtn => 'Sign out';
	@override String get carenciaContaJaExcluida => 'This account has already been permanently deleted and can no longer be restored. Sign out to continue using the app without an account.';
	@override String get carenciaSessaoExpirada => 'Your session expired. Sign out and sign in again to cancel deletion.';
	@override String get carenciaSemConexao => 'No internet connection. Go online to cancel deletion or sign out.';
	@override String get carenciaErroTecnico => 'Could not cancel deletion right now. Please try again shortly.';
	@override String get secaoContaEscaladas => 'ACCOUNT & CLIMBS';
	@override String get secaoAplicativoComunidade => 'APP & COMMUNITY';
	@override String get conviteLoginSubtitulo => 'Sync your logbook in the cloud and contribute grade votes, alerts, and beta.';
}

// Path: pico
class _Translations$pico$en extends Translations$pico$pt_BR {
	_Translations$pico$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get compartilharTooltip => 'Share crag';
	@override String get excluirGuiaTooltip => 'Delete offline guide';
	@override String get buscarBoulderTooltip => 'Search boulder';
	@override String get buscarViaTooltip => 'Search route';
	@override String get cardSetoresTitulo => 'Sectors & Climbs';
	@override String get cardSetoresSubtitulo => 'Browse sectors, routes, and boulders with filters and interactive maps';
	@override String get cardExplorarTitulo => 'Explore Area';
	@override String get cardExplorarSubtitulo => 'Approach directions, overview maps, weather, and local details.';
	@override String get cardRegrasTitulo => 'Rules & Ethics';
	@override String get cardRegrasSubtitulo => 'Environmental guidelines, safety essentials, and local access ethics.';
	@override String get cardComunidadeTitulo => 'Community';
	@override String get cardComunidadeSubtitulo => 'Social channels, WhatsApp group, sponsors, and local businesses.';
	@override String get cardCreditosSubtitulo => 'Meet the authors, contributors, and acknowledgments.';
	@override String get voltarMapaSetor => 'Back to Sector Map';
	@override String croquiPor({required Object autores}) => 'Topo by ${autores}';
	@override String get infoLocal => 'Area Information';
	@override String get campoNome => 'Name';
	@override String get campoEstado => 'State';
	@override String get maisInfoSecao => 'More Information';
	@override String get mapasGerais => 'Overview Maps';
	@override String get nenhumElemento => 'No items available.';
	@override String get buscarBoulderHint => 'Search boulder (e.g. V4) or sector...';
	@override String get buscarEscaladaHint => 'Search climb (e.g. 7a) or sector...';
	@override String dificuldadePrefixo({required Object grau}) => 'Grade: ${grau}';
	@override String get ultimaAtualizacaoNaoInformada => 'Last updated: Unknown';
	@override String ultimaAtualizacaoHoje({required Object hora}) => 'Last updated: Today at ${hora}';
	@override String ultimaAtualizacaoOntem({required Object hora}) => 'Last updated: Yesterday at ${hora}';
	@override String ultimaAtualizacaoData({required Object data, required Object hora}) => 'Last updated: ${data} at ${hora}';
	@override String get subExplorarTitulo => 'EXPLORE THE AREA';
	@override String get subIntroSubtitulo => 'General overview and introduction.';
	@override String get subSobreLocal => 'About the crag';
	@override String get subSobreLocalSubtitulo => 'Crag history, pioneering first ascents, and local geology.';
	@override String get subComoChegar => 'How to get there';
	@override String get subComoChegarSubtitulo => 'Approach directions and navigation to the cliff base.';
	@override String get subAbrirMaps => 'Open in Google Maps';
	@override String get subAbrirMapsSubtitulo => 'View location and get driving directions to the crag.';
	@override String get subExtrasSubtitulo => 'Additional area information.';
	@override String get subComunidadeTitulo => 'COMMUNITY';
	@override String get subInformacoes => 'Information';
	@override String get subAssociacaoLocal => 'Local Climbing Association';
	@override String get subParceiros => 'Partners';
	@override String get subComercioLocal => 'Local Businesses';
	@override String get subApoieTitulo => 'SUPPORT THE CRAG';
	@override String get subDoacaoPix => 'Donate via Pix';
	@override String subDoacaoPixSubtitulo({required Object chave}) => 'Help fund stainless-steel bolts and anchors.\nPix key: ${chave}';
	@override String get subPixCopiadoToast => 'Pix key copied to clipboard!';
	@override String get subProdutos => 'Crag Gear & Merch';
	@override String get subPatrocinador => 'Become a Sponsor';
	@override String get subPatrocinadorSubtitulo => 'Partner your brand ethically and sustainably with outdoor climbing.';
	@override String get subEnviarInfo => 'Submit Information';
	@override String get subEnviarInfoSubtitulo => 'Contribute new route info or topo corrections.';
	@override String get regrasTitulo => 'RULES & ETHICS';
	@override String get regrasVazio => 'No specific rules listed for this crag yet. Please follow Leave No Trace and standard climbing ethics.';
	@override String get gpsEmBreve => 'GPS features coming soon';
	@override String get setorTituloPagina => 'SECTORS & CLIMBS';
	@override String get setorCompartilharTooltip => 'Share sector';
	@override String get setorCompartilharGrupoTooltip => 'Share area';
	@override String get setorNenhumSetorDisponivel => 'No sectors available.';
	@override String get setorNenhumaViaDisponivel => 'No routes available.';
	@override String get setorNenhumBoulderDisponivel => 'No boulders available.';
	@override String get setorNenhumSetorCadastrado => 'No sectors or climbs registered for this crag yet.';
	@override String get setorNenhumSetorFiltrado => 'No sectors match the selected filters.';
	@override String get setorNenhumaEscaladaFiltrada => 'No climbs match the selected filters.';
	@override String get setorVerNoCroqui => 'View on topo';
	@override String setorAbrirCroquiSemantics({required Object nome}) => 'Open topo for sector ${nome}';
	@override String get filtroPadrao => 'DEFAULT';
	@override String get filtroPadraoMisto => 'Default';
	@override String get filtroGrau => 'GRADE';
	@override String get filtroGrauMisto => 'Grade';
	@override String get filtroAlfabetico => 'ALPHABETICAL';
	@override String get filtroLocalizacao => 'Location';
	@override String get filtroConquistaAutores => 'First Ascent (Bolters)';
	@override String get filtroApenasClassicas => 'Classics Only (★)';
	@override String get filtroClassicas => 'Classics (★)';
	@override String get filtroModalidadeInativa => 'Discipline inactive';
	@override String filtroTodosGrausFaixa({required Object min, required Object max}) => 'All grades (${min} to ${max})';
	@override String get filtroTodosGraus => 'All grades';
	@override String filtroGrauUnico({required Object grau}) => 'Grade: ${grau}';
	@override String filtroGrauFaixa({required Object min, required Object max}) => 'Grade: ${min} to ${max}';
	@override String get filtroConectorA => 'to';
	@override String get filtroFaixaGrauVias => 'Grade Range (Routes)';
	@override String get filtroFaixaGrauBoulders => 'Grade Range (Boulders)';
	@override String get filtroFaixaGrau => 'Grade Range';
	@override String get filtroAddSetorOuGrupo => 'Add sector or area...';
	@override String get filtroAddSetor => 'Add sector...';
	@override String get filtroTodosSetoresGruposAdd => 'All sectors and areas added';
	@override String get filtroTodosSetoresAdd => 'All sectors added';
	@override String get filtroNenhumLocalAtual => 'No locations in current filters';
	@override String get filtroNenhumSetorAtual => 'No sectors in current filters';
	@override String get filtroAddConquistador => 'Add route setter / bolter...';
	@override String get filtroTodosConquistadoresAdd => 'All bolters added';
	@override String get filtroNenhumConquistadorAtual => 'No bolters in current filters';
	@override String croquiMapasInterativosContagem({required Object n}) => 'Interactive Topos (${n})';
	@override String get croquiAbrirMapaInterativo => 'Open Interactive Topo';
	@override String get croquiTituloPagina => 'Interactive Topo';
	@override String get croquiMaisInfo => 'More Info';
	@override String get croquiVerMapas => 'View maps';
	@override String get croquiIrParaSetor => 'Go to Sector';
	@override String get croquiIrParaGrupo => 'Go to Area';
	@override String get croquiCentralizarTooltip => 'Center image';
	@override String croquiPaginacaoDe({required Object atual, required Object total}) => '${atual} of ${total}';
	@override String get filtroSecaoFiltros => 'FILTERS';
	@override String get filtroModalidadesTitulo => 'Disciplines';
	@override String get setorNenhumaEscaladaFiltrosAtuais => 'No climbs match the active filters.';
	@override String filtrosAtivos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '1 active',
		other: '${n} active',
	);
}

// Path: sistema
class _Translations$sistema$en extends Translations$sistema$pt_BR {
	_Translations$sistema$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get modoExperimentalAtivo => 'EXPERIMENTAL MODE ACTIVE';
	@override String get sair => 'EXIT';
	@override String get sessaoPreviaEncerradaTitulo => 'Preview Session Ended';
	@override String get sessaoPreviaEncerradaCorpo => 'The connection with Desktop Editor has ended. Since preview mode is temporary, we automatically restored the official Aresta Climb catalog for you.';
	@override String get faseBetaTitulo => 'Open Beta Phase';
	@override String get faseBetaIntro => 'Aresta Climb is an independent initiative in active development alongside the climbing community.';
	@override String get faseBetaItem1Titulo => 'Continuous new sectors & topos';
	@override String get faseBetaItem1Corpo => 'Our database of routes, boulders, topos, and maps grows and updates frequently.';
	@override String get faseBetaItem2Titulo => 'Constantly evolving features';
	@override String get faseBetaItem2Corpo => 'Advanced filters, 3D navigation tools, and performance upgrades are on the way.';
	@override String get faseBetaItem3Titulo => 'Community-driven build';
	@override String get faseBetaItem3Corpo => 'Your real-world feedback at the crag helps us refine details and prioritize what matters.';
	@override String get instagramOficial => 'Official Instagram';
	@override String get comunidadeWhatsapp => 'WhatsApp Community';
	@override String get enviarSugestao => 'Send Suggestion';
	@override String rodapeVersaoBeta({required Object versao}) => 'Aresta Climb v${versao} (Open Beta)';
	@override String get atualizeParaBaixar => 'Update Aresta to resume downloading and syncing topos.';
	@override String get atualizacaoRecomendada => 'Recommended Update: a new version is available.';
	@override String get atualizar => 'UPDATE';
	@override String get atualizacaoNecessaria => 'UPDATE\nREQUIRED';
	@override String get versaoAntigaCorpo => 'Your version of Aresta is outdated and no longer supported. To keep using the app and exploring topos, please update from the store.';
	@override String get atualizarAgora => 'UPDATE NOW';
	@override String previaFalhaConectar({required Object codigo}) => 'Could not connect to preview session "${codigo}".';
	@override String deepLinkNaoEncontrado({required Object uid}) => 'Could not find the route or sector for code "${uid}". Check your internet connection or download the crag first.';
	@override String get migracaoVerificando => 'Checking internet connection...';
	@override String get migracaoBaixando => 'Downloading updated topo catalog...';
	@override String get migracaoErro => 'Could not update the database. Please check your internet connection.';
	@override String get migracaoTitulo => 'DATABASE UPDATE';
	@override String get migracaoCorpo => 'This new app version includes structural updates to the topo catalog and needs to sync online once.';
	@override String get migracaoTentarNovamente => 'Try Again';
	@override String get confirmarPreviaTitulo => 'Enter Experimental Mode?';
	@override String confirmarPreviaCorpo({required Object alvo}) => 'You are about to connect the app to the experimental session or server "${alvo}". Do you want to continue?';
}

// Path: traducao_croqui
class _Translations$traducao_croqui$en extends Translations$traducao_croqui$pt_BR {
	_Translations$traducao_croqui$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get traduzidoPorIa => 'Translated by AI';
	@override String get traducaoDesatualizada => 'Translation may be outdated';
	@override String get verOriginal => 'View original';
	@override String get verTraducao => 'View translation';
	@override String originalEm({required Object idioma}) => 'Original (${idioma})';
	@override String get seloIaComAcao => 'Translated by AI · View original';
	@override String get seloDesatualizadaComAcao => 'Translation may be outdated · View original';
	@override String seloExibindoOriginalComAcao({required Object idioma}) => 'Original (${idioma}) · View translation';
}

// Path: via
class _Translations$via$en extends Translations$via$pt_BR {
	_Translations$via$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get classica => 'CLASSIC';
	@override String get grauMaximo => 'MAX GRADE';
	@override String get grauOficial => 'OFFICIAL GRADE';
	@override String get consensoComunidade => 'COMMUNITY CONSENSUS';
	@override String get semVotos => 'No votes yet';
	@override String nAvaliacoes({required Object n}) => '${n} ratings';
	@override String distribuicaoVotos({required Object n}) => 'VOTE DISTRIBUTION (${n})';
	@override String get grauJustoCurto => 'Fair';
	@override String get grauJustoZero => 'Fair Grade (0)';
	@override String grauJustoComNota({required Object grau}) => 'Fair (${grau})';
	@override String get registreParaAvaliar => 'Log your ascent to rate this climb';
	@override String confirmamGrauPct({required Object pct}) => '${pct}% confirm the grade';
	@override String sugeremGrauPct({required Object pct, required Object sinal}) => '${pct}% suggest ${sinal}';
	@override String linhaNumero({required Object n}) => 'Line #${n}';
	@override String get verNoCroquiInterativo => 'VIEW ON INTERACTIVE TOPO';
	@override String get compartilharTooltip => 'Share climb';
	@override String get reportarAlertaTooltip => 'Report safety hazard';
	@override String get alertaRegistradoToast => 'Safety hazard reported!';
	@override String get comentarioAtualizadoToast => 'Comment updated!';
	@override String get comentarioExcluidoToast => 'Comment deleted.';
	@override String ancoragemPrefixo({required Object tipo}) => 'Anchor: ${tipo}';
	@override String enfiadasContagem({required Object n}) => 'PITCHES (${n})';
	@override String protecoesAbrev({required Object n}) => '${n} bolts';
	@override String movelPrefixo({required Object equip}) => 'Trad gear: ${equip}';
	@override String get historicoConquista => 'HISTORY & FIRST ASCENT';
	@override String get conquistadores => 'FIRST ASCENT / BOLTERS';
	@override String get abertura => 'ESTABLISHED';
	@override String get manutencao => 'REBOLTING / MAINTENANCE';
	@override String apoieManutencaoPix({required Object chave}) => 'Support Rebolting (Copy Pix: ${chave})';
	@override String get pixManutencaoCopiadoToast => 'Pix key copied to clipboard!';
	@override String videosBetasContagem({required Object n}) => 'VIDEOS & BETA (${n})';
	@override String betasComunidadeContagem({required Object n}) => 'COMMUNITY BETA (${n})';
	@override String get editarComentarioTooltip => 'Edit comment';
	@override String get excluirComentarioTooltip => 'Delete comment';
	@override String get editarComentarioTitulo => 'Edit Comment';
	@override String get editarComentarioSubtitulo => 'Update your public note or beta on this climb.';
	@override String get excluirComentarioTitulo => 'Delete Comment?';
	@override String get excluirComentarioCorpo => 'Your public comment will be permanently removed from this climb.';
	@override String get projeto => 'Project';
	@override String mediaPrefixo({required Object media}) => 'Avg. ${media}';
	@override String artificialLivre({required Object art, required Object livre}) => 'Aid ${art} (${livre} free)';
	@override String artificialPuro({required Object art}) => 'Aid ${art}';
	@override String get guiaOficialConquistador => 'Official Guide / First Ascent';
	@override String get specExtensao => 'LENGTH';
	@override String get specParede => 'WALL ANGLE';
	@override String get specExposicao => 'EXPOSURE';
	@override String get specEnfiadas => 'PITCHES';
	@override String get specComprimento => 'TOTAL LENGTH';
	@override String get specMaiorEnfiada => 'LONGEST PITCH';
	@override String get specDuracao => 'DURATION';
	@override String get specTipo => 'STYLE';
	@override String get specDistancia => 'SPAN';
	@override String get specAltura => 'HEIGHT';
	@override String get specProtecoes => 'BOLTS';
	@override String get secaoDescricao => 'Description';
	@override String get secaoPecasMoveis => 'Trad Gear';
	@override String get secaoRackEquipamento => 'Rack & Gear';
	@override String get secaoDescricaoAcesso => 'Approach Description';
	@override String get secaoDescricaoAncoragem => 'Anchor Description';
	@override String enfiadaNumero({required Object n}) => 'Pitch ${n}';
	@override String betaEmOrigem({required Object origem}) => 'Beta on ${origem}';
	@override String get assistirVideoBeta => 'Watch Beta Video';
	@override String get video => 'Video';
	@override String get consensoEmFormacao => 'Forming';
	@override String minimoVotosConsenso({required Object minimo, required Object atual}) => 'Minimum ${minimo} votes (${atual}/${minimo})';
}

// Path: comunidade.timeResumos
class _Translations$comunidade$timeResumos$en extends Translations$comunidade$timeResumos$pt_BR {
	_Translations$comunidade$timeResumos$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get eduardo => 'Built the Aresta mobile app experience — including the interactive 3D/2D exploration globe and offline maps, crag, sector, and topo navigation, the climber profile and logbook, community safety alerts, multi-language support, and the weather and fire layers.';
	@override String get evandro => 'Led Aresta\'s marketing, publicity, and growth direction — managing the project\'s Instagram and LinkedIn, creating the arestaclimb.com landing page, documenting product direction and climber profiles, and authoring the Aresta Intelligence study on user types and future prospects.';
	@override String get lorena => 'Shaped Aresta\'s visual identity and interface design — defining the color palette, creating the prototype that established the app\'s current look and feel, leading a second prototyping round of usability refinements, and contributing ongoing design suggestions across the whole app.';
	@override String get renato => 'Architected the end-to-end technical foundation of the Aresta ecosystem — building the offline-first sync engine, data contracts and APIs, backend services, the desktop and web topo editor, and the automated climbing catalog and continuous integration pipelines.';
}

/// The flat map containing all translations for locale <en>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on TranslationsEn {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'alerta.prefixoSemantics' => ({required Object rotulo}) => 'Hazard: ${rotulo}',
			'alerta.faunaTitulo' => 'Wildlife',
			'alerta.faunaDesc' => 'Bees, wasps, snakes, nesting birds, or other wildlife on the route.',
			'alerta.rochaInstavelTitulo' => 'Loose Rock or Hold',
			'alerta.rochaInstavelDesc' => 'Loose block, hollow flake, or hold about to break.',
			'alerta.protecaoPrecariaTitulo' => 'Bad Bolt / Gear',
			'alerta.protecaoPrecariaDesc' => 'Spinning hanger, severe corrosion, or damaged anchor.',
			'alerta.exposicaoTitulo' => 'High Exposure (E4+)',
			'alerta.exposicaoDesc' => 'Serious runout (E4+), ground-fall potential, or spaced bolts.',
			'alerta.criadoPorVoce' => 'REPORTED BY YOU',
			'alerta.confirmadoMaisUm' => 'CONFIRMED (+1)',
			'alerta.reportadoPorEm' => ({required Object autor, required Object data, required Object n}) => 'Reported by ${autor} on ${data} • ${n}x confirmed',
			'alerta.entreParaConfirmar' => 'Sign in on the Profile tab to confirm or update this hazard.',
			'alerta.aindaEstaLa' => 'Still there?',
			'alerta.naoJaResolveu' => 'No, resolved',
			'alerta.reportadoPorVoceCheck' => '✓ Reported by you',
			'alerta.confirmadoPorVoceCheck' => '✓ Confirmed by you',
			'alerta.simAindaEstaLa' => 'Yes, still there',
			'alerta.editarBtn' => 'Edit hazard',
			'alerta.excluirBtn' => 'Delete hazard',
			'alerta.resolvidoToast' => 'Hazard marked as resolved.',
			'alerta.resolvidoNaViaToast' => ({required Object nome}) => 'Hazard on ${nome} marked as resolved.',
			'alerta.atualizadoToast' => 'Hazard updated!',
			'alerta.falhaAtualizarToast' => 'Could not update this hazard.',
			'alerta.excluidoToast' => 'Hazard deleted.',
			'alerta.editarModalTitulo' => 'Edit Route Hazard',
			'alerta.reportarModalTitulo' => 'Report Route Hazard',
			'alerta.editarModalSub' => 'Update the category or note for this safety warning.',
			'alerta.reportarModalSub' => 'Warn fellow climbers about immediate safety hazards on this line.',
			'alerta.detalheLabel' => 'Quick note (optional)',
			'alerta.detalheHint' => 'e.g. Beehive right by the 3rd bolt',
			'alerta.enviarBtn' => 'Submit Hazard',
			'alerta.excluirModalTitulo' => 'Delete Hazard?',
			'alerta.excluirModalCorpo' => 'This safety warning will be permanently removed from the climb.',
			'alerta.resolvidoStatus' => 'Resolved',
			'alerta.marcarResolvido' => 'Mark resolved',
			'alerta.ativoConfirmacoes' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: 'Active • 1 confirmation', other: 'Active • ${n} confirmations', ), 
			'auth.entrarTitulo' => 'Sign in to your account',
			'auth.entrarSubtitulo' => 'Sign in password-free using your social account or a 6-digit email code to sync your climbing logbook.',
			'auth.continuarGoogle' => 'Continue with Google',
			'auth.continuarApple' => 'Continue with Apple',
			'auth.continuarEmail' => 'Continue with Email',
			'auth.voltarOpcoesLogin' => 'Other sign-in options',
			'auth.emailLabel' => 'Email',
			'auth.aguardeSegundos' => ({required Object s}) => 'Wait ${s}s',
			'auth.receberCodigoEmail' => 'Send email code',
			'auth.codigo6DigitosLabel' => 'Access code',
			'auth.confirmarCodigo' => 'Verify code',
			'auth.reenviarComSegundos' => ({required Object s}) => 'Resend code (${s}s)',
			'auth.reenviarCodigo' => 'Resend code',
			'auth.usarOutroEmail' => 'Use a different email',
			'auth.limiteTemporario' => ({required Object s}) => 'Temporary rate limit reached. Wait ${s}s before requesting another code.',
			'auth.codigoEnviadoPara' => ({required Object email}) => 'We sent an access code to ${email}. Check your inbox and spam folder.',
			'auth.erroEnviarCodigo' => 'Could not send the login code. Please try again.',
			'auth.erroValidarCodigo' => 'Could not verify the login code. Please try again.',
			'auth.erroGoogle' => 'Could not sign in with Google. Please try again.',
			'auth.semContaGoogleDispositivo' => 'No Google account found on this device. Add a Google account in your device settings or sign in with an email code.',
			'auth.erroApple' => 'Could not sign in with Apple. Please try again.',
			'auth.semConexao' => 'No internet connection. Check your signal and try again.',
			'auth.srvChaveInvalida' => 'Invalid server API key. Please try again.',
			'auth.srvCodigoExpirado' => 'The access code has expired or is invalid.',
			'auth.srvEmailInvalido' => 'Please enter a valid email address.',
			'auth.srvProvedorDesabilitado' => 'Authentication provider is not enabled on the server.',
			'auth.srvCredencialInvalida' => 'Could not validate native credentials on the server.',
			'auth.srvLimiteEnvio' => 'Code send limit reached. Please wait a moment and try again.',
			'auth.srvSessaoExpirada' => 'Your session has expired. Please sign in again.',
			'auth.srvContaSuspensa' => 'This account has been suspended or disabled.',
			'auth.srvCancelado' => 'Sign-in cancelled by climber.',
			'auth.validacaoCodigo6Digitos' => 'Enter the 6 to 8-digit numeric code sent by email.',
			'auth.servicoIndisponivel' => 'Authentication service is currently unavailable.',
			'auth.srvCooldownApos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: 'For security purposes, you can request a new code after 1 second.', other: 'For security purposes, you can request a new code after ${n} seconds.', ), 
			'auth.srvCooldownCada' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: 'For security purposes, you can request a new code once every 1 second.', other: 'For security purposes, you can request a new code once every ${n} seconds.', ), 
			'caderneta.estatClimaTituloPagina' => 'CLIMATE SOURCES & VALIDATION',
			'caderneta.estatClimaSubtituloHeroi' => 'The accuracy of the rain & fire layer is being validated against weather stations (INMET) and rain gauges (CEMADEN). We will only publish a hit rate once it can be reproduced from the data.',
			'caderneta.estatClimaSecaoFontesTitulo' => 'SPECIFIC DATA SOURCES USED',
			'caderneta.estatClimaGrupoFontesMeteo' => '4 WEATHER, RAIN-GAUGE, RADAR & MONITORING SOURCES',
			'caderneta.estatClimaGrupoFontesNasa' => '3 PUBLIC NASA MISSION RESOURCES',
			'caderneta.estatClimaFonteRainViewerDesc' => 'Radar-first ground Doppler weather mosaic (z=7, ~1.1 km/px) and station coverage mask pinpointing real convective rain cells.',
			'caderneta.estatClimaFonteCemadenDesc' => 'Brazilian national network of ground tipping-bucket rain gauges reporting physical 10-minute rainfall, capturing shallow rain beneath high radar beams.',
			'caderneta.estatClimaFonteInpeDesc' => 'INPE BDQueimadas satellite monitoring program tracking daily wildfire hotspots across Brazilian biomes.',
			'caderneta.estatClimaFonteFirmsDesc' => 'VIIRS (375 m) and MODIS (1 km) orbital thermal sensors aboard Suomi NPP, NOAA-20, and Aqua/Terra missions.',
			'caderneta.estatClimaFonteSrtmDesc' => 'Shuttle Radar Topography Mission (30 m preprocessed offline + Supabase) powering real crag elevation, hillshading, and contours.',
			'caderneta.estatClimaFonteBlueMarbleDesc' => 'NASA Blue Marble Next Generation Earth observation imagery powering the orbital satellite globe.',
			'caderneta.estatClimaAvisoFinal' => 'Cliff-face microclimates, crack seepage, sun aspect, and local wind affect actual rock drying. Always inspect conditions in person.',
			'caderneta.tituloPagina' => 'MY LOGBOOK',
			'caderneta.ascensaoAtualizadaToast' => 'Ascent updated in your logbook!',
			'caderneta.viaIndisponivelOffline' => 'Climb is not available offline right now.',
			'caderneta.totalCadenas' => 'Total Sends',
			'caderneta.taxaAVistaFlash' => 'Onsight/Flash Rate',
			'caderneta.maiorGrauVias' => 'Hardest Route',
			'caderneta.maiorGrauBoulders' => 'Hardest Boulder',
			'caderneta.piramideTitulo' => 'Grade Pyramid',
			'caderneta.nenhumaAscensaoModalidade' => 'No ascents logged in this discipline yet.',
			'caderneta.historicoContagem' => ({required Object n}) => 'Ascent History (${n})',
			'caderneta.meusAlertasContagem' => ({required Object n}) => 'My Rock Hazards (${n})',
			'caderneta.nenhumaAscensaoAinda' => 'No ascents logged yet',
			'caderneta.nenhumaAscensaoSub' => 'Your sends logged on route pages will show up here.',
			'caderneta.editarAscensaoTooltip' => 'Edit ascent',
			'caderneta.excluirAscensaoTooltip' => 'Delete ascent',
			'caderneta.excluirAscensaoTitulo' => 'Delete Ascent?',
			'caderneta.excluirAscensaoCorpo' => 'This will permanently remove this ascent from your logbook.',
			'caderneta.estiloEsportivoLabel' => 'Climbing Style',
			'caderneta.tentativasPegasLabel' => 'Attempts / Burns',
			'caderneta.dataAscensaoLabel' => 'Ascent Date',
			'caderneta.notasPrivadasLabel' => 'Private Notes (Crux / Beta)',
			'caderneta.notasPrivadasHint' => 'e.g. Left heel hook at 3rd bolt crux, bring a long runner...',
			'caderneta.cadenaSalvaToast' => 'Send saved to logbook!',
			'caderneta.tentativaSalvaToast' => 'Attempt saved to logbook!',
			'caderneta.contribuicaoPublica' => 'PUBLIC CONTRIBUTION',
			'caderneta.percepcaoGrau' => 'How did the grade feel?',
			'caderneta.betaOpcionalLabel' => 'Community Beta (optional)',
			'caderneta.betaOpcionalHint' => 'e.g. Extend draw #3; good sequence out left at the crux.',
			'caderneta.conecteParaContribuir' => 'Sign in on the Profile tab to share grade votes and public beta with the community guide.',
			'caderneta.editarModalTitulo' => 'Edit Ascent',
			'caderneta.registrarModalTitulo' => 'Log Ascent',
			'caderneta.salvarEContribuir' => 'Save Send & Share Beta',
			'caderneta.salvarNaCaderneta' => 'Save to Logbook',
			'caderneta.encadenadaEm' => ({required Object data, required Object estilo}) => 'Sent on ${data} (${estilo})',
			'caderneta.tentativaEm' => ({required Object data}) => 'Attempt on ${data}',
			'caderneta.novaAscensaoBtn' => 'Log New Ascent / Attempt',
			'caderneta.registrarCadenaBtn' => 'Log Send / Attempt',
			'caderneta.verNaCaderneta' => 'View in logbook',
			'caderneta.votoGrauSomenteCadena' => 'Log a proper send (Onsight, Flash, or Redpoint) to vote on route difficulty.',
			'clima.seco' => 'Dry',
			'clima.possivelmenteUmido' => 'Possibly wet',
			'clima.rochaSecaSemChuva' => 'Likely dry · No nearby rain (4 days)',
			'clima.chuvaProximaHoje' => ({required Object data}) => 'rain nearby today (${data})',
			'clima.notaJanelaQuatroDias' => 'Conservative 4-day window reset whenever rain falls over the region. Always check rock conditions on site.',
			'clima.notaEstimativaSatelite' => 'Based on rain gauge and radar — local seepage may vary.',
			'clima.semMedicao' => 'No measurement',
			'clima.notaSemMedicao' => 'No rain gauge or radar measured rain at this crag. Check the rock on site.',
			'clima.historicoTitulo' => 'Rain measured in the last 14 days',
			'clima.historicoTotal' => ({required Object mm, required Object medidos, required Object dias}) => '${mm} mm over ${medidos} of ${dias} measured days',
			'clima.historicoMaiorDia' => ({required Object mm, required Object data}) => 'Wettest day: ${mm} mm (${data})',
			'clima.historicoFonte' => ({required Object estacao, required Object km}) => 'CEMADEN rain gauge • ${estacao} • ${km} km',
			'clima.historicoSemPluviometro' => 'No nearby rain gauge — history unavailable for this crag',
			'clima.historicoEmFormacao' => ({required Object data}) => 'History being built since ${data}',
			'clima.historicoAindaIndisponivel' => 'Measured rain history is not available for this crag yet.',
			'clima.historicoAtualizadoEm' => ({required Object data}) => 'Updated on ${data}',
			'clima.historicoDiaSemMedicao' => 'Hatched days: no measurement',
			'clima.chuva24h' => ({required Object mm}) => 'Last 24 h: ${mm} mm',
			'clima.historicoResumoCompacto' => ({required Object mm}) => '${mm} mm measured over 14 days',
			'clima.chuvaFraca' => 'Light rain',
			'clima.chuvaModerada' => 'Moderate rain',
			'clima.chuvaForte' => 'Heavy rain',
			'clima.tempestadeSevera' => 'Severe storm',
			'clima.focoIsolado' => 'Isolated thermal hotspot',
			'clima.focoQueimada' => 'Brushfire hotspot',
			'clima.incendioAtivo' => 'Active wildfire',
			'clima.incendioSevero' => 'Severe wildfire',
			'clima.contagemDias' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '1 day', other: '${n} days', ), 
			'clima.chuvaProximaDias' => ({required num n, required Object data}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: 'rain nearby 1 day ago (${data})', other: 'rain nearby ${n} days ago (${data})', ), 
			'compartilhamento.confiraPico' => ({required Object pico, required Object loc, required Object url}) => 'Check out the topo for ${pico}${loc} on Aresta:\n${url}',
			'compartilhamento.confiraGrupo' => ({required Object grupo, required Object pico, required Object url}) => 'Check out ${grupo} at ${pico} on Aresta:\n${url}',
			'compartilhamento.confiraSetor' => ({required Object setor, required Object pico, required Object url}) => 'Check out ${setor} at ${pico} on Aresta:\n${url}',
			'compartilhamento.confiraEscalada' => ({required Object via, required Object grau, required Object setor, required Object pico, required Object url}) => 'Check out ${via}${grau}${setor} at ${pico} on Aresta:\n${url}',
			'compartilhamento.modalTitulo' => 'Share',
			'compartilhamento.modalSubtitulo' => 'Choose between a visual card for Stories or a clickable link',
			'compartilhamento.btnImagemStories' => 'Share Image (Stories)',
			'compartilhamento.btnLinkRapido' => 'Share Link (WhatsApp)',
			'compartilhamento.linkCopiadoParaStoriesToast' => 'Link copied! Paste it into the Link sticker on Stories if you like.',
			'compartilhamento.acaoToastCaderneta' => 'Share',
			'compartilhamento.seloAscensaoTooltip' => 'Share ascent',
			'compartilhamento.cardTipoPico' => 'CLIMBING CRAG',
			'compartilhamento.cardTipoGrupo' => 'SECTOR GROUP',
			'compartilhamento.cardTipoSetor' => 'CLIMBING SECTOR',
			'compartilhamento.cardFaixaGraus' => ({required Object faixa}) => 'Grades ${faixa}',
			'compartilhamento.cardContagemSetores' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '1 sector', other: '${n} sectors', ), 
			'compartilhamento.cardContagemEscaladas' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '1 climb', other: '${n} climbs', ), 
			'comum.seletorIdiomaTitulo' => 'APP LANGUAGE',
			'comum.seletorIdiomaSubtitulo' => 'Choose the language displayed across all Aresta Climb screens.',
			'comum.seletorIdiomaTooltip' => 'Switch app language',
			'comum.voltar' => 'Back',
			'comum.segureParaInicio' => 'Hold to jump to Home',
			'comum.fechar' => 'Close',
			'comum.cancelar' => 'Cancel',
			'comum.cancelarCaixaAlta' => 'CANCEL',
			'comum.salvar' => 'Save',
			'comum.salvarAlteracoes' => 'Save Changes',
			'comum.excluir' => 'Delete',
			'comum.excluirCaixaAlta' => 'DELETE',
			'comum.entendi' => 'GOT IT',
			'comum.tentarNovamente' => 'Try again',
			'comum.desfazer' => 'Undo',
			'comum.limpar' => 'Clear',
			'comum.aplicar' => 'Apply',
			'comum.semNome' => 'Unnamed',
			'comum.semNomeCaixaAlta' => 'UNNAMED',
			'comum.localDesconhecido' => 'UNKNOWN LOCATION',
			'comum.pico' => 'Crag',
			'comum.setor' => 'Sector',
			'comum.grupo' => 'Area',
			'comum.offline' => 'Offline',
			'comum.salvoOffline' => 'Saved offline',
			'comum.salvoOfflineCaixaAlta' => 'SAVED OFFLINE',
			'comum.catalogo' => 'Catalog',
			'comum.abrindo' => ({required Object titulo}) => 'Opening ${titulo}...',
			'comum.baixando' => ({required Object nome}) => 'Downloading ${nome}...',
			'comum.baixadoSucesso' => ({required Object nome}) => '${nome} downloaded',
			'comum.salvoOfflineToast' => ({required Object nome}) => '${nome} saved offline!',
			'comum.falhaBaixar' => ({required Object nome}) => 'Failed to download ${nome}',
			'comum.semConexao' => 'No internet connection.',
			'comum.erroAbrirLink' => 'Could not open link.',
			'comum.linkCopiado' => 'Link copied!',
			'comum.abrirLink' => 'OPEN LINK',
			'comum.acessar' => 'OPEN ',
			'comum.verificandoAtualizacoes' => 'Checking for updates...',
			'comum.erroVerificarAtualizacoes' => 'Error checking for updates. Please try again later.',
			'comum.concluidoComFalhas' => ({required Object falhas}) => 'Completed with errors: ${falhas}',
			'comum.catalogoAtualizadoSucesso' => 'Catalog updated successfully!',
			'comum.catalogoJaAtualizado' => 'Catalog is already up to date.',
			'comum.nenhumCroquiPrecisavaAtualizar' => 'No topos needed updating.',
			'comum.croquisAtualizados' => 'Topos have been updated!',
			'comum.sincronizandoServing' => 'Syncing with serving...',
			'comum.semConexaoServing' => 'No connection to serving.',
			'comum.erroSincronizarServing' => 'Error syncing with serving. Please try again later.',
			'comum.sincronizadoComFalhas' => ({required Object falhas}) => 'Synced with errors on: ${falhas}',
			'comum.catalogoAtualizadoServing' => 'Catalog updated from serving!',
			'comum.catalogoJaRecenteServing' => 'Catalog is already on the latest serving version.',
			'comum.versaoDesatualizadaToast' => 'Your Aresta version is outdated. Update to keep downloading topos.',
			'comum.guiaAtualizadoToast' => ({required Object nome}) => 'The guide for ${nome} was updated!',
			'comum.erroSincronizarDadosToast' => 'Error syncing data. Please try again later.',
			'comum.croquisBaixadosAtualizadosToast' => 'Your downloaded topos have been updated!',
			'comum.atualizadoAgora' => 'updated just now',
			'comum.enviarFeedbackTooltip' => 'Send Feedback / Report Bug',
			'comum.feedbackIndisponivelDev' => 'Feedback submission is unavailable in this development environment.',
			'comum.sincronizarServingTooltip' => 'Sync with serving',
			'comum.buscarPicosHint' => 'Search crags to climb...',
			'comum.mapaGeral' => 'Overview Map',
			'comum.fecharCaixaAlta' => 'CLOSE',
			'comum.notifBaixandoPct' => ({required Object pct}) => 'Downloading... ${pct}%',
			'comum.notifCroquiSalvoOffline' => '✓ Topo saved for offline use.',
			'comum.notifFalhaBaixarCroqui' => 'Failed to download topo. Check your connection.',
			'comum.aplicarResultados' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: 'Apply (1 result)', other: 'Apply (${n} results)', ), 
			'comum.atualizadoHaAnos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: 'updated 1 year ago', other: 'updated ${n} years ago', ), 
			'comum.atualizadoHaMeses' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: 'updated 1 month ago', other: 'updated ${n} months ago', ), 
			'comum.atualizadoHaDias' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: 'updated 1 day ago', other: 'updated ${n} days ago', ), 
			'comum.atualizadoHaHoras' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: 'updated 1 hour ago', other: 'updated ${n} hours ago', ), 
			'comum.atualizadoHaMinutos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: 'updated 1 minute ago', other: 'updated ${n} minutes ago', ), 
			'comunidade.sobreTimeTitulo' => 'ABOUT THE TEAM',
			'comunidade.sobreTimeSub' => 'Meet the developers and contributors behind Aresta.',
			'comunidade.whatsappTitulo' => 'WHATSAPP GROUP',
			'comunidade.whatsappSub' => 'Join to ask questions, share ideas, and get Aresta updates.',
			'comunidade.instagramTitulo' => 'OFFICIAL INSTAGRAM',
			'comunidade.instagramSub' => 'Follow the latest crag releases, updates, and behind-the-scenes.',
			'comunidade.linkedinTitulo' => 'PROJECT LINKEDIN',
			'comunidade.linkedinSub' => 'Follow news, milestones, and institutional updates from Aresta.',
			'comunidade.githubTitulo' => 'ARESTA GITHUB',
			'comunidade.githubSub' => 'Browse our open-source GitHub repositories.',
			'comunidade.termosTitulo' => 'Terms of Use & Privacy',
			'comunidade.termosSub' => 'Outdoor risk assumption and offline-first privacy guidelines.',
			'comunidade.rodapeVersao' => ({required Object versao}) => 'Aresta Climb v${versao} • Open Beta',
			'comunidade.iniciativaLivre' => 'An independent initiative for free outdoor climbing.',
			'comunidade.termosModalHeader' => 'TERMS & PRIVACY',
			'comunidade.politicaModalHeader' => 'PRIVACY POLICY',
			'comunidade.timeConhecaSubtitulo' => 'WHO MAINTAINS ARESTA',
			'comunidade.timeToqueFotoLinhaTempo' => 'Tap a person to see their work and time in the project',
			'comunidade.timePeriodoAtividade' => ({required Object inicio, required Object fim}) => 'In the project from ${inicio} to ${fim}',
			'comunidade.timePeriodoAtePresente' => ({required Object inicio}) => 'In the project from ${inicio} to present',
			'comunidade.timePresente' => 'present',
			'comunidade.timeFecharLinhaTempo' => 'Close details',
			'comunidade.timeAreaCodigo' => 'Code',
			'comunidade.timeAreaDesign' => 'Design',
			'comunidade.timeAreaMarketing' => 'Marketing',
			'comunidade.timeAreaGrowth' => 'Growth',
			'comunidade.timeOutrosContribuidoresTitulo' => 'OTHER CONTRIBUTORS',
			'comunidade.timeOutrosContribuidoresSubtitulo' => 'People who contributed in earlier stages of building Aresta.',
			'comunidade.timeMantenedoresTitulo' => 'TOPO MAINTAINERS & AUTHORS',
			'comunidade.timeMantenedoresSubtitulo' => 'Route-setters, authors, and local climbing associations who map, bolt, and care for the crags cataloged on Aresta.',
			'comunidade.timeMantenedoresReivindicar' => 'Are you a topo author? Learn how to claim official review',
			'comunidade.timeMantenedoresVerTodos' => ({required Object n}) => 'See all ${n} topos',
			'comunidade.timeMantenedoresMostrarMenos' => 'Show less',
			'comunidade.timeResumos.eduardo' => 'Built the Aresta mobile app experience — including the interactive 3D/2D exploration globe and offline maps, crag, sector, and topo navigation, the climber profile and logbook, community safety alerts, multi-language support, and the weather and fire layers.',
			'comunidade.timeResumos.evandro' => 'Led Aresta\'s marketing, publicity, and growth direction — managing the project\'s Instagram and LinkedIn, creating the arestaclimb.com landing page, documenting product direction and climber profiles, and authoring the Aresta Intelligence study on user types and future prospects.',
			'comunidade.timeResumos.lorena' => 'Shaped Aresta\'s visual identity and interface design — defining the color palette, creating the prototype that established the app\'s current look and feel, leading a second prototyping round of usability refinements, and contributing ongoing design suggestions across the whole app.',
			'comunidade.timeResumos.renato' => 'Architected the end-to-end technical foundation of the Aresta ecosystem — building the offline-first sync engine, data contracts and APIs, backend services, the desktop and web topo editor, and the automated climbing catalog and continuous integration pipelines.',
			'configuracoes.titulo' => 'Settings',
			'configuracoes.idiomaTitulo' => 'LANGUAGE',
			'configuracoes.idiomaSubtitulo' => 'Instantly switch the display language across the entire app.',
			'configuracoes.aparenciaTitulo' => 'APPEARANCE',
			'configuracoes.aparenciaSub' => 'Customize the app theme.',
			'configuracoes.escolherTemaManual' => 'Choose theme manually',
			'configuracoes.temaEscuro' => 'DARK',
			'configuracoes.perfilCadernetaTitulo' => 'PROFILE & LOGBOOK',
			'configuracoes.perfilCadernetaSub' => 'Show or hide your profile and ascent logging on routes without erasing local data.',
			'configuracoes.exibirPerfilSwitch' => 'Show Profile & Logbook on screens',
			'configuracoes.exploracaoClimaBetaTitulo' => '3D MAP & WEATHER (EXPERIMENTAL)',
			'configuracoes.exploracaoClimaBetaSub' => 'Replaces the classic map with the experimental 3D/2D map with rain & fire radar on the Explore tab and enables the rock wetness indicator on crag pages.',
			'configuracoes.exploracaoClimaBetaSwitch' => 'Enable new Explore & wetness indicator',
			'configuracoes.conectarEditorTitulo' => 'Connect Editor',
			'configuracoes.conectarEditorInstrucao' => 'Enter the 8-character code from Desktop Editor or scan the QR Code.',
			'configuracoes.conectarEditorHint' => 'e.g. k9x2-p83a or full URL',
			'configuracoes.escanearQrBtn' => 'SCAN QR CODE',
			'configuracoes.comoFuncionaEditor' => 'How does Desktop Editor work? Learn more',
			'configuracoes.conectarBtn' => 'CONNECT',
			'configuracoes.modoExperimentalTitulo' => 'EXPERIMENTAL / PREVIEW MODE',
			'configuracoes.modoExperimentalSub' => 'Viewing live-synced topos from Desktop Editor.',
			'configuracoes.voltarModoOficialBtn' => 'RETURN TO OFFICIAL MODE',
			'configuracoes.modoOficialTitulo' => 'OFFICIAL MODE',
			'configuracoes.modoOficialSub' => 'Connected to the official Aresta Climb catalog. You can pair with Desktop Editor to preview new topos live.',
			'configuracoes.conectarEditorPreviaBtn' => 'CONNECT TO EDITOR / PREVIEW',
			'configuracoes.comoFazerSaibaMais' => 'How does it work? Learn more',
			'configuracoes.voltandoOficialToast' => 'Returning to official catalog...',
			'configuracoes.reativandoExpToast' => 'Restoring local experimental data...',
			'configuracoes.reativarExpBtn' => 'REACTIVATE EXPERIMENTAL MODE',
			'configuracoes.apagarTudoTitulo' => 'Erase Everything?',
			'configuracoes.apagarTudoCorpo' => 'This will permanently erase the experimental index and all topos downloaded in preview mode. Continue?',
			'configuracoes.apagarTudoBtn' => 'ERASE ALL',
			'configuracoes.ambienteExpLimpoToast' => 'Experimental environment cleared.',
			'configuracoes.limparExpBtn' => 'CLEAR EXPERIMENTAL DATA',
			'configuracoes.conectadoEditorToast' => 'Connected to editor repository!',
			'configuracoes.erroIndiceStatus' => ({required Object status}) => 'Error: Could not reach index (Status ${status})',
			'configuracoes.erroConexaoUrl' => 'Connection error: Check the URL',
			'configuracoes.testarObsolescenciaBtn' => 'TEST DEPRECATION NOTICE',
			'configuracoes.testarBloqueioBtn' => 'TEST HARD-BLOCK SCREEN',
			'explorar.viagemSheetTitulo' => 'Travel estimate',
			'explorar.viagemSheetTempoMedioRotulo' => 'Average time (normal flow)',
			'explorar.viagemSheetDistanciaEstradaRotulo' => 'Road distance',
			'explorar.viagemSheetNotaExplicativa' => 'Calculated offline using OpenStreetMap roads and speed limits from your current location. Live traffic is not included — peak hours may take longer.',
			'explorar.viagemSheetVerTransitoMapsBtn' => 'View traffic on Google Maps',
			'explorar.viagemSheetFecharBtn' => 'Got it',
			'explorar.buscaHint' => 'Search crag, town, or route...',
			'explorar.trocarServing' => 'Switch serving',
			'explorar.ateKm' => ({required Object km}) => 'Within ${km} km',
			'explorar.viasBrasileiro' => 'Routes (BR Scale)',
			'explorar.boulderEscalaV' => 'Boulder (V Scale)',
			'explorar.filtrosOrdenacao' => 'Filters & Sorting',
			'explorar.ordenacaoSecao' => 'SORT BY',
			'explorar.maisProximos' => 'Closest first',
			'explorar.alfabeticoAZ' => 'Alphabetical (A-Z)',
			'explorar.maisEscaladas' => 'Most climbs',
			'explorar.modalidadesSecao' => 'DISCIPLINES',
			'explorar.dificuldadeSecao' => 'GRADE RANGE',
			'explorar.alcanceSecao' => 'RANGE & AVAILABILITY',
			'explorar.salvosOffline' => 'Saved Offline',
			'explorar.verNPicos' => ({required Object total}) => 'Show ${total} crags',
			'explorar.modoMapa' => 'Map',
			'explorar.modoDividir' => 'Split',
			'explorar.modoLista' => 'List',
			'explorar.contagemPicos' => ({required Object n}) => '${n} CRAGS',
			'explorar.verNoMapa' => 'VIEW ON MAP',
			'explorar.nenhumPicoEncontrado' => 'No crags found.',
			'explorar.setorPrincipal' => 'Main Sector',
			'explorar.acimaDoMar' => ({required Object metros}) => '${metros} m above sea level',
			'explorar.botaoClimaMapa' => 'Rain & Fire',
			'explorar.avisoClimaTitulo' => 'Usage notice',
			'explorar.avisoClimaCorpo' => 'Aresta combines 3 observed radar, rain-gauge & fire sources (RainViewer, CEMADEN, INPE BDQueimadas) and 3 public NASA mission resources (FIRMS VIIRS/MODIS, SRTM 30m, Blue Marble), refreshed every 10 minutes. We are still validating the accuracy of this information against independent stations. Take this as a reference tool instead of absolute truth.',
			'explorar.avisoClimaConfirmar' => 'OK, show on map',
			'explorar.botaoVerEstatisticasClima' => 'View sources',
			'explorar.climaAtualizadoAgora' => 'Updated just now',
			'explorar.climaAtualizadoHaMin' => ({required Object min}) => 'Updated ${min} min ago',
			'explorar.climaDadosAntigosHaMin' => ({required Object min}) => 'Stale data (${min} min)',
			'explorar.climaRadarIndisponivelDesde' => ({required Object hora}) => 'Radar unavailable since ${hora}',
			'feedback.perguntaTipo' => 'What is your feedback about?',
			'feedback.sobreCroqui' => 'About the Topo',
			'feedback.sobreApp' => 'About the App',
			'feedback.hintDescricao' => 'Describe the issue or suggestion...',
			'feedback.avisoPublico' => 'Public feedback. No personal data is exposed.',
			'feedback.enviarBtn' => 'Send',
			'feedback.navegar' => 'Navigate',
			'feedback.desenhar' => 'Draw',
			'feedback.recebidoObrigado' => 'Feedback received! Thank you so much for helping improve the app.',
			'feedback.indisponivelSemAtestacao' => 'Automatic verification is unavailable on this custom Android system. Please share your report through our community channels (WhatsApp or GitHub)!',
			'home.configuracoesTooltip' => 'Settings',
			'home.sincronizarTooltip' => 'Sync catalog and topos',
			'home.boasVindas' => 'WELCOME!',
			'home.boraPraPedra' => 'READY TO CLIMB?',
			'home.descricaoHeroi' => 'The definitive outdoor climbing guide. Explore local crags, routes, and boulders, and save full topos for 100% offline access.',
			'home.buscaHint' => 'Search crags, sectors, or routes...',
			'home.erroAbrirSalvo' => 'Error opening saved topo. Please try syncing again.',
			'home.croquiNaoSalvoOffline' => 'This topo is not saved offline yet. Connect to the internet to open it.',
			'home.maisProximosTitulo' => 'CLOSEST TO YOU',
			'home.permitaLocalizacao' => 'Allow location access to see the crags closest to you.',
			'home.permitirLocalizacaoBtn' => 'Allow Location',
			'home.aguardandoGps' => 'Waiting for GPS signal...',
			'home.nenhumPicoLocalizado' => 'No crags with coordinates found.',
			'home.verMais' => 'SEE MORE',
			'home.comoFunciona' => 'HOW IT WORKS',
			'home.guiaRapidoTitulo' => 'ARESTA QUICK GUIDE',
			'home.guiaRapidoSubtitulo' => 'Everything you need to go straight from the app to the rock.',
			'home.passo1Titulo' => 'FIND THE CRAG',
			'home.passo1Desc' => 'Check drive time in the carousel or explore the 3D/2D Geoid with terrain, live GPS, storm radar, wildfire tracking, and rock wetness.',
			'home.passo2Titulo' => 'SAVE OFFLINE',
			'home.passo2Desc' => 'Open any crag instantly while online or download the full guide to navigate 100% offline at the cliff base.',
			'home.passo3Titulo' => 'INTERACTIVE TOPO',
			'home.passo3Desc' => 'Tap route lines on the wall photo to check grades and bolts, and view or report live rock hazards (🐝, 🪨, 🔩, ⚠️).',
			'home.passo4Titulo' => 'LOGBOOK & COMMUNITY',
			'home.passo4Desc' => 'Log sends, vote on grade consensus, and expand community beta videos & notes only when you want (collapsed by default against spoilers).',
			'home.passo5Titulo' => 'FAST JUMP TO HOME',
			'home.passo5Desc' => 'Tap back to go up one level, or press and hold the back button to jump straight back to Home.',
			'home.passo6Titulo' => 'SHARE',
			'home.passo6Desc' => 'Send direct links for routes, sectors, and crags so your climbing partners open them right in the app or browser.',
			'home.conservacaoTitulo' => 'CONSERVATION & ACCESS',
			'home.conservacaoCorpo' => 'Crag access depends on care, ethics, and respect for local communities. Every area has its rules, stewards, and history. Climbing responsibly keeps our crags open.',
			'home.buscaTodos' => 'All',
			'home.buscaPicos' => 'Crags',
			'home.buscaSetores' => 'Sectors',
			'home.buscaDica' => 'Tip: search by crags, sectors, routes, or grades (e.g. 7a, V4)',
			'home.buscaNenhumResultado' => 'No results found.',
			'home.buscaFiltroPrefixo' => ({required Object filtro}) => 'Filter: ${filtro}',
			'home.salvosOfflineTitulo' => ({required Object n}) => 'SAVED OFFLINE (${n})',
			'home.verTodosCroquis' => 'SEE ALL',
			'legal.termosTitulo' => 'Terms of Use',
			'legal.politicaTitulo' => 'Privacy Policy',
			'legal.erroTermos' => 'Error loading terms. Please try again later.',
			'legal.erroPolitica' => 'Error loading privacy policy.',
			'legal.bannerAtualizacao' => '🌟 We updated our legal documents. Please review and confirm your acceptance.',
			'legal.dataAtualizacao' => ({required Object data}) => 'Updated on: ${data}',
			'legal.aceitoEm' => ({required Object data, required Object hora}) => 'Accepted on ${data} at ${hora}',
			'legal.concordoCheckbox' => 'I have read and agree to the Terms of Use and Privacy Policy.',
			'legal.aceitarContinuar' => 'Accept Terms & Continue',
			'legal.selecionarIdiomaTooltip' => 'Change language',
			'meus_croquis.croquisTitulo' => 'MY TOPOS',
			'meus_croquis.croquisSubtitulo' => 'OFFLINE STORAGE',
			'meus_croquis.croquisVazio' => 'No topos saved offline yet.',
			'meus_croquis.croquisAbrirOffline' => 'OPEN OFFLINE',
			'meus_croquis.croquisErroAbrir' => 'Error opening offline guide.',
			'meus_croquis.croquisExcluirTitulo' => 'Delete?',
			'meus_croquis.croquisExcluirPergunta' => ({required Object nome}) => 'Delete the offline guide for ${nome}?',
			'meus_croquis.croquisExcluidoToast' => 'Guide deleted.',
			'meus_croquis.croquisErroExcluirToast' => 'Error deleting guide.',
			'meus_croquis.croquisGuiaRemovidoToast' => 'Guide removed from offline storage.',
			'meus_croquis.offlineSalvarComTamanho' => ({required Object tamanho}) => 'Save Offline (${tamanho})',
			'meus_croquis.offlineSalvarSemTamanho' => 'Save Offline',
			'meus_croquis.offlineModoOnlineTitulo' => 'ONLINE MODE',
			'meus_croquis.offlineModoOnlineDesc' => 'You are browsing online. Save the complete guide to use without cell signal at the crag.',
			'meus_croquis.offlineBaixandoPct' => ({required Object pct}) => 'DOWNLOADING (${pct}%)...',
			'meus_croquis.offlineSalvarParaPedraTitulo' => 'SAVE FOR THE CRAG?',
			'meus_croquis.offlineSalvarParaPedraCorpo' => ({required Object nome}) => 'Remember: there is often no cell service at the cliff. To view ${nome} topos and grades offline, save the guide first.',
			'meus_croquis.offlineSairSemSalvar' => 'Leave Without Saving',
			'meus_croquis.offlineSemConexaoTitulo' => 'YOU ARE OFFLINE',
			'meus_croquis.offlineSemConexaoCorpo' => ({required Object nome}) => 'This content belongs to ${nome}, which is not saved offline on your device yet. Reconnect to the internet and try again.',
			'meus_croquis.offlineAindaSemConexao' => 'Still offline. Check your connection and try again.',
			'meus_croquis.offlineTentandoConectar' => 'Reconnecting...',
			'meus_croquis.croquisExplorarBtn' => 'Explore topos',
			'meus_croquis.resumoArmazenamentoComTamanho' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(qtd, one: '${qtd} topo saved • ${tamanho} on device', other: '${qtd} topos saved • ${tamanho} on device', ), 
			'meus_croquis.resumoArmazenamentoSemTamanho' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(qtd, one: '${qtd} topo saved on device', other: '${qtd} topos saved on device', ), 
			'meus_croquis.ordenarRecentes' => 'Recently opened',
			'meus_croquis.ordenarMaiorTamanho' => 'Largest size',
			'meus_croquis.ordenarAlfabetica' => 'Alphabetical',
			'meus_croquis.selecionarBtn' => 'Select',
			'meus_croquis.cancelarSelecaoBtn' => 'Cancel',
			'meus_croquis.selecionarTodosBtn' => 'Select all',
			'meus_croquis.desmarcarTodosBtn' => 'Clear selection',
			'meus_croquis.selecionadosContagem' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(qtd, zero: 'No topos selected', one: '${qtd} selected', other: '${qtd} selected', ), 
			'meus_croquis.excluirLoteComTamanhoBtn' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(qtd, one: 'Delete ${qtd} topo (free ${tamanho})', other: 'Delete ${qtd} topos (free ${tamanho})', ), 
			'meus_croquis.excluirLoteSemTamanhoBtn' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(qtd, one: 'Delete ${qtd} topo', other: 'Delete ${qtd} topos', ), 
			'meus_croquis.excluirLoteDialogoTitulo' => 'Delete saved topos?',
			'meus_croquis.excluirLoteDialogoPerguntaComTamanho' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(qtd, one: 'Delete ${qtd} saved topo and free ${tamanho} on your device?', other: 'Delete ${qtd} saved topos and free ${tamanho} on your device?', ), 
			'meus_croquis.excluirLoteDialogoPerguntaSemTamanho' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(qtd, one: 'Delete ${qtd} saved topo from your device?', other: 'Delete ${qtd} saved topos from your device?', ), 
			'meus_croquis.excluirLoteSucessoComTamanhoToast' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(qtd, one: '${qtd} topo deleted (${tamanho} freed).', other: '${qtd} topos deleted (${tamanho} freed).', ), 
			'meus_croquis.excluirLoteSucessoSemTamanhoToast' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(qtd, one: '${qtd} topo deleted.', other: '${qtd} topos deleted.', ), 
			'meus_croquis.excluirLoteFalhaParcialToast' => ({required Object falhas}) => 'Some guides could not be deleted (${falhas} failed).',
			'meus_croquis.croquiEmDownloadBloqueado' => 'Updating now',
			'modalidades.esportiva' => 'Sport',
			'modalidades.esportivas' => 'Sport',
			'modalidades.esportivasMinusculo' => 'sport',
			'modalidades.movel' => 'Trad',
			'modalidades.moveis' => 'Trad',
			'modalidades.moveisMinusculo' => 'trad',
			'modalidades.movelTrad' => 'Trad',
			'modalidades.boulder' => 'Boulder',
			'modalidades.boulders' => 'Boulders',
			'modalidades.bouldersMinusculo' => 'boulders',
			'modalidades.multienfiada' => 'Multi-pitch',
			'modalidades.multienfiadas' => 'Multi-pitch',
			'modalidades.multiplasEnfiadasMinusculo' => 'multi-pitch',
			'modalidades.paredao' => 'Big Wall / Multi-pitch',
			'modalidades.highline' => 'Highline',
			'modalidades.highlines' => 'Highlines',
			'modalidades.highlinesMinusculo' => 'highlines',
			'modalidades.mista' => 'Mixed',
			'modalidades.outro' => 'Other',
			'modalidades.outras' => 'Other',
			'modalidades.via' => 'Route',
			'modalidades.vias' => 'Routes',
			'modalidades.viasMinusculo' => 'routes',
			'modalidades.escaladaMinusculo' => 'climb',
			'modalidades.escaladasMinusculo' => 'climbs',
			'modalidades.setorMinusculo' => 'sector',
			'modalidades.setoresMinusculo' => 'sectors',
			'modalidades.setoresCaixaAlta' => 'SECTORS',
			'modalidades.deTotal' => ({required Object qtd, required Object total, required Object plural}) => '${qtd} of ${total} ${plural}',
			'modalidades.estiloAVista' => 'Onsight',
			'modalidades.estiloFlash' => 'Flash',
			'modalidades.estiloTrabalhado' => 'Redpoint',
			'modalidades.estiloTentativa' => 'Attempt',
			'modalidades.estiloGuiado' => 'Lead',
			'modalidades.estiloTopRope' => 'Top Rope',
			'modalidades.estiloSolo' => 'Solo',
			'modalidades.estiloTentativaSingular' => 'attempt',
			'modalidades.estiloTentativaPlural' => 'attempts',
			'modalidades.esportivaMinusculo' => 'sport route',
			'modalidades.movelMinusculo' => 'trad route',
			'modalidades.boulderMinusculo' => 'boulder',
			'modalidades.multienfiadaMinusculo' => 'multi-pitch',
			'modalidades.multienfiadasMinusculo' => 'multi-pitches',
			'modalidades.highlineMinusculo' => 'highline',
			'navegacao.inicio' => 'HOME',
			'navegacao.explorar' => 'EXPLORE',
			'navegacao.meusCroquis' => 'TOPOS',
			'navegacao.perfil' => 'PROFILE',
			'navegacao.inicioCurto' => 'Home',
			'navegacao.gps' => 'GPS',
			'navegacao.mapaGlobalTitulo' => 'Global Map',
			'navegacao.qrTituloPagina' => 'Scan QR Code',
			'navegacao.qrAponteCamera' => 'Point your camera at the\nrepository QR Code',
			'navegacao.gpsDesligadoUltimaConhecida' => 'GPS is off; centering on your last known location.',
			'navegacao.gpsAtiveAparelho' => 'Turn on device GPS to center on your location.',
			'navegacao.gpsPermissaoNegada' => 'Location permission denied.',
			'navegacao.gpsSinalIndisponivel' => 'Could not get a GPS signal right now.',
			'perfil.escaladorPadrao' => 'Climber',
			_ => null,
		} ?? switch (path) {
			'perfil.editarBtn' => 'Edit profile',
			'perfil.metricaCadenas' => 'SENDS',
			'perfil.metricaTentativas' => 'ATTEMPTS',
			'perfil.metricaPicos' => 'CRAGS',
			'perfil.metricaVias' => 'ROUTES',
			'perfil.entrarConta' => 'Sign in',
			'perfil.minhaCaderneta' => 'My logbook',
			'perfil.meusCroquisOffline' => 'My offline topos',
			'perfil.dadosPrivacidade' => 'Data & privacy',
			'perfil.sair' => 'Sign out',
			'perfil.excluirConta' => 'Delete account',
			'perfil.idCopiadoToast' => 'Public ID copied!',
			'perfil.semConexaoExcluir' => 'No internet connection. Connect online to delete your account.',
			'perfil.erroExcluirConta' => 'Could not delete account right now.',
			'perfil.dialogEditarTitulo' => 'Edit Profile',
			'perfil.alterarFoto' => 'Change profile photo',
			'perfil.tirarFoto' => 'Take photo',
			'perfil.escolherGaleria' => 'Choose from gallery',
			'perfil.ajustarFotoTitulo' => 'Adjust photo',
			'perfil.ajustarFotoDica' => 'Drag and pinch to frame inside the circle',
			'perfil.confirmarFotoBtn' => 'Use photo',
			'perfil.nomeAtletaLabel' => 'Climber name',
			'perfil.privacidadeTitulo' => 'Data & Privacy',
			'perfil.privacidadeCorpo' => 'Your logbook is private. Grade votes, comments, and safety alerts use only your public ID without exposing personal data.',
			'perfil.idPublicoLabel' => 'PUBLIC AUTHOR ID (NANOID)',
			'perfil.copiarIdTooltip' => 'Copy public ID',
			'perfil.sairPergunta' => 'Sign out of your account?',
			'perfil.sairCorpo' => 'Your logbook and ascent history remain safely saved in your account and return when you sign in again. Your offline topos stay available on this device.',
			'perfil.completarTitulo' => 'Complete Profile',
			'perfil.avisoNomePublico' => 'Other users will see this display name on your contributions, comments, and votes.',
			'perfil.usarAvatarPadrao' => 'Use default Aresta avatar',
			'perfil.clubeAssociacaoLabel' => 'Climbing club or association (optional)',
			'perfil.clubeOutroLabel' => 'Club or association name',
			'perfil.clubePesquisarHint' => 'Filter club or association...',
			'perfil.nomeObrigatorioErro' => 'Enter your public display name (up to 50 characters).',
			'perfil.concluirCadastroBtn' => 'Save and continue',
			'perfil.privacidadeZonaPerigo' => 'Danger zone',
			'perfil.excluirIntroducaoTitulo' => 'Request account deletion',
			'perfil.excluirIntroducaoCorpo' => 'Nothing is erased right away. Your account pauses for 7 days and you can cancel by signing in again. After that, everything is permanently deleted and we email you.',
			'perfil.excluirOQueSeraApagadoTitulo' => 'What will be deleted after 7 days',
			'perfil.excluirPerdaEcossistema' => 'Account, profile, and photo (Aresta Climb, Fixalog, and Editor) — sessions sign out now.',
			'perfil.excluirPerdaInteracoes' => 'In-app votes, comments, and alerts (hidden within 30 min).',
			'perfil.excluirPerdaCadernetaVazia' => 'Your private logbook in the cloud and on this device.',
			'perfil.excluirPerdaCadernetaComDados' => ({required Object cadenas, required Object tentativas, required Object vias}) => 'Private logbook (${cadenas} sends · ${tentativas} attempts · ${vias} routes).',
			'perfil.excluirOQuePermaneceTitulo' => 'What remains',
			'perfil.excluirPermaneceContribuicoes' => 'Public GitHub contributions (ODbL 1.0 / MPL 2.0) stay there.',
			'perfil.excluirPermaneceCroquisOffline' => 'Offline topos stay saved on this device.',
			'perfil.excluirCheckboxCiencia' => 'I understand that after 7 days deletion cannot be undone.',
			'perfil.excluirInstrucaoNome' => 'Type your profile name to confirm:',
			'perfil.excluirInstrucaoPalavraChave' => 'Type the word below to confirm:',
			'perfil.excluirCampoHint' => ({required Object alvo}) => 'Type "${alvo}"',
			'perfil.excluirBtnDefinitivo' => 'Schedule deletion in 7 days',
			'perfil.excluirEmAndamento' => 'Scheduling account deletion...',
			'perfil.excluirAgendamentoConfirmado' => ({required Object data}) => 'Deletion scheduled. Your account will be permanently deleted starting on ${data}.',
			'perfil.excluirSemContaAtiva' => 'No active signed-in account to delete.',
			'perfil.excluirPerfilNaoEncontrado' => 'We could not find your public profile in the cloud. Complete your profile or try again.',
			'perfil.carenciaTitulo' => 'Account deletion scheduled',
			'perfil.carenciaSubtitulo' => ({required Object data}) => 'Your account will be permanently deleted starting on ${data}.',
			'perfil.carenciaCorpo' => 'During the 7-day grace period, your in-app contributions stay hidden and access remains locked until you cancel deletion or sign out. Once deletion completes, we will send a confirmation email.',
			'perfil.carenciaCancelarBtn' => 'Cancel deletion and return to app',
			'perfil.carenciaCancelando' => 'Cancelling deletion...',
			'perfil.carenciaSairBtn' => 'Sign out',
			'perfil.carenciaContaJaExcluida' => 'This account has already been permanently deleted and can no longer be restored. Sign out to continue using the app without an account.',
			'perfil.carenciaSessaoExpirada' => 'Your session expired. Sign out and sign in again to cancel deletion.',
			'perfil.carenciaSemConexao' => 'No internet connection. Go online to cancel deletion or sign out.',
			'perfil.carenciaErroTecnico' => 'Could not cancel deletion right now. Please try again shortly.',
			'perfil.secaoContaEscaladas' => 'ACCOUNT & CLIMBS',
			'perfil.secaoAplicativoComunidade' => 'APP & COMMUNITY',
			'perfil.conviteLoginSubtitulo' => 'Sync your logbook in the cloud and contribute grade votes, alerts, and beta.',
			'pico.compartilharTooltip' => 'Share crag',
			'pico.excluirGuiaTooltip' => 'Delete offline guide',
			'pico.buscarBoulderTooltip' => 'Search boulder',
			'pico.buscarViaTooltip' => 'Search route',
			'pico.cardSetoresTitulo' => 'Sectors & Climbs',
			'pico.cardSetoresSubtitulo' => 'Browse sectors, routes, and boulders with filters and interactive maps',
			'pico.cardExplorarTitulo' => 'Explore Area',
			'pico.cardExplorarSubtitulo' => 'Approach directions, overview maps, weather, and local details.',
			'pico.cardRegrasTitulo' => 'Rules & Ethics',
			'pico.cardRegrasSubtitulo' => 'Environmental guidelines, safety essentials, and local access ethics.',
			'pico.cardComunidadeTitulo' => 'Community',
			'pico.cardComunidadeSubtitulo' => 'Social channels, WhatsApp group, sponsors, and local businesses.',
			'pico.cardCreditosSubtitulo' => 'Meet the authors, contributors, and acknowledgments.',
			'pico.voltarMapaSetor' => 'Back to Sector Map',
			'pico.croquiPor' => ({required Object autores}) => 'Topo by ${autores}',
			'pico.infoLocal' => 'Area Information',
			'pico.campoNome' => 'Name',
			'pico.campoEstado' => 'State',
			'pico.maisInfoSecao' => 'More Information',
			'pico.mapasGerais' => 'Overview Maps',
			'pico.nenhumElemento' => 'No items available.',
			'pico.buscarBoulderHint' => 'Search boulder (e.g. V4) or sector...',
			'pico.buscarEscaladaHint' => 'Search climb (e.g. 7a) or sector...',
			'pico.dificuldadePrefixo' => ({required Object grau}) => 'Grade: ${grau}',
			'pico.ultimaAtualizacaoNaoInformada' => 'Last updated: Unknown',
			'pico.ultimaAtualizacaoHoje' => ({required Object hora}) => 'Last updated: Today at ${hora}',
			'pico.ultimaAtualizacaoOntem' => ({required Object hora}) => 'Last updated: Yesterday at ${hora}',
			'pico.ultimaAtualizacaoData' => ({required Object data, required Object hora}) => 'Last updated: ${data} at ${hora}',
			'pico.subExplorarTitulo' => 'EXPLORE THE AREA',
			'pico.subIntroSubtitulo' => 'General overview and introduction.',
			'pico.subSobreLocal' => 'About the crag',
			'pico.subSobreLocalSubtitulo' => 'Crag history, pioneering first ascents, and local geology.',
			'pico.subComoChegar' => 'How to get there',
			'pico.subComoChegarSubtitulo' => 'Approach directions and navigation to the cliff base.',
			'pico.subAbrirMaps' => 'Open in Google Maps',
			'pico.subAbrirMapsSubtitulo' => 'View location and get driving directions to the crag.',
			'pico.subExtrasSubtitulo' => 'Additional area information.',
			'pico.subComunidadeTitulo' => 'COMMUNITY',
			'pico.subInformacoes' => 'Information',
			'pico.subAssociacaoLocal' => 'Local Climbing Association',
			'pico.subParceiros' => 'Partners',
			'pico.subComercioLocal' => 'Local Businesses',
			'pico.subApoieTitulo' => 'SUPPORT THE CRAG',
			'pico.subDoacaoPix' => 'Donate via Pix',
			'pico.subDoacaoPixSubtitulo' => ({required Object chave}) => 'Help fund stainless-steel bolts and anchors.\nPix key: ${chave}',
			'pico.subPixCopiadoToast' => 'Pix key copied to clipboard!',
			'pico.subProdutos' => 'Crag Gear & Merch',
			'pico.subPatrocinador' => 'Become a Sponsor',
			'pico.subPatrocinadorSubtitulo' => 'Partner your brand ethically and sustainably with outdoor climbing.',
			'pico.subEnviarInfo' => 'Submit Information',
			'pico.subEnviarInfoSubtitulo' => 'Contribute new route info or topo corrections.',
			'pico.regrasTitulo' => 'RULES & ETHICS',
			'pico.regrasVazio' => 'No specific rules listed for this crag yet. Please follow Leave No Trace and standard climbing ethics.',
			'pico.gpsEmBreve' => 'GPS features coming soon',
			'pico.setorTituloPagina' => 'SECTORS & CLIMBS',
			'pico.setorCompartilharTooltip' => 'Share sector',
			'pico.setorCompartilharGrupoTooltip' => 'Share area',
			'pico.setorNenhumSetorDisponivel' => 'No sectors available.',
			'pico.setorNenhumaViaDisponivel' => 'No routes available.',
			'pico.setorNenhumBoulderDisponivel' => 'No boulders available.',
			'pico.setorNenhumSetorCadastrado' => 'No sectors or climbs registered for this crag yet.',
			'pico.setorNenhumSetorFiltrado' => 'No sectors match the selected filters.',
			'pico.setorNenhumaEscaladaFiltrada' => 'No climbs match the selected filters.',
			'pico.setorVerNoCroqui' => 'View on topo',
			'pico.setorAbrirCroquiSemantics' => ({required Object nome}) => 'Open topo for sector ${nome}',
			'pico.filtroPadrao' => 'DEFAULT',
			'pico.filtroPadraoMisto' => 'Default',
			'pico.filtroGrau' => 'GRADE',
			'pico.filtroGrauMisto' => 'Grade',
			'pico.filtroAlfabetico' => 'ALPHABETICAL',
			'pico.filtroLocalizacao' => 'Location',
			'pico.filtroConquistaAutores' => 'First Ascent (Bolters)',
			'pico.filtroApenasClassicas' => 'Classics Only (★)',
			'pico.filtroClassicas' => 'Classics (★)',
			'pico.filtroModalidadeInativa' => 'Discipline inactive',
			'pico.filtroTodosGrausFaixa' => ({required Object min, required Object max}) => 'All grades (${min} to ${max})',
			'pico.filtroTodosGraus' => 'All grades',
			'pico.filtroGrauUnico' => ({required Object grau}) => 'Grade: ${grau}',
			'pico.filtroGrauFaixa' => ({required Object min, required Object max}) => 'Grade: ${min} to ${max}',
			'pico.filtroConectorA' => 'to',
			'pico.filtroFaixaGrauVias' => 'Grade Range (Routes)',
			'pico.filtroFaixaGrauBoulders' => 'Grade Range (Boulders)',
			'pico.filtroFaixaGrau' => 'Grade Range',
			'pico.filtroAddSetorOuGrupo' => 'Add sector or area...',
			'pico.filtroAddSetor' => 'Add sector...',
			'pico.filtroTodosSetoresGruposAdd' => 'All sectors and areas added',
			'pico.filtroTodosSetoresAdd' => 'All sectors added',
			'pico.filtroNenhumLocalAtual' => 'No locations in current filters',
			'pico.filtroNenhumSetorAtual' => 'No sectors in current filters',
			'pico.filtroAddConquistador' => 'Add route setter / bolter...',
			'pico.filtroTodosConquistadoresAdd' => 'All bolters added',
			'pico.filtroNenhumConquistadorAtual' => 'No bolters in current filters',
			'pico.croquiMapasInterativosContagem' => ({required Object n}) => 'Interactive Topos (${n})',
			'pico.croquiAbrirMapaInterativo' => 'Open Interactive Topo',
			'pico.croquiTituloPagina' => 'Interactive Topo',
			'pico.croquiMaisInfo' => 'More Info',
			'pico.croquiVerMapas' => 'View maps',
			'pico.croquiIrParaSetor' => 'Go to Sector',
			'pico.croquiIrParaGrupo' => 'Go to Area',
			'pico.croquiCentralizarTooltip' => 'Center image',
			'pico.croquiPaginacaoDe' => ({required Object atual, required Object total}) => '${atual} of ${total}',
			'pico.filtroSecaoFiltros' => 'FILTERS',
			'pico.filtroModalidadesTitulo' => 'Disciplines',
			'pico.setorNenhumaEscaladaFiltrosAtuais' => 'No climbs match the active filters.',
			'pico.filtrosAtivos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '1 active', other: '${n} active', ), 
			'sistema.modoExperimentalAtivo' => 'EXPERIMENTAL MODE ACTIVE',
			'sistema.sair' => 'EXIT',
			'sistema.sessaoPreviaEncerradaTitulo' => 'Preview Session Ended',
			'sistema.sessaoPreviaEncerradaCorpo' => 'The connection with Desktop Editor has ended. Since preview mode is temporary, we automatically restored the official Aresta Climb catalog for you.',
			'sistema.faseBetaTitulo' => 'Open Beta Phase',
			'sistema.faseBetaIntro' => 'Aresta Climb is an independent initiative in active development alongside the climbing community.',
			'sistema.faseBetaItem1Titulo' => 'Continuous new sectors & topos',
			'sistema.faseBetaItem1Corpo' => 'Our database of routes, boulders, topos, and maps grows and updates frequently.',
			'sistema.faseBetaItem2Titulo' => 'Constantly evolving features',
			'sistema.faseBetaItem2Corpo' => 'Advanced filters, 3D navigation tools, and performance upgrades are on the way.',
			'sistema.faseBetaItem3Titulo' => 'Community-driven build',
			'sistema.faseBetaItem3Corpo' => 'Your real-world feedback at the crag helps us refine details and prioritize what matters.',
			'sistema.instagramOficial' => 'Official Instagram',
			'sistema.comunidadeWhatsapp' => 'WhatsApp Community',
			'sistema.enviarSugestao' => 'Send Suggestion',
			'sistema.rodapeVersaoBeta' => ({required Object versao}) => 'Aresta Climb v${versao} (Open Beta)',
			'sistema.atualizeParaBaixar' => 'Update Aresta to resume downloading and syncing topos.',
			'sistema.atualizacaoRecomendada' => 'Recommended Update: a new version is available.',
			'sistema.atualizar' => 'UPDATE',
			'sistema.atualizacaoNecessaria' => 'UPDATE\nREQUIRED',
			'sistema.versaoAntigaCorpo' => 'Your version of Aresta is outdated and no longer supported. To keep using the app and exploring topos, please update from the store.',
			'sistema.atualizarAgora' => 'UPDATE NOW',
			'sistema.previaFalhaConectar' => ({required Object codigo}) => 'Could not connect to preview session "${codigo}".',
			'sistema.deepLinkNaoEncontrado' => ({required Object uid}) => 'Could not find the route or sector for code "${uid}". Check your internet connection or download the crag first.',
			'sistema.migracaoVerificando' => 'Checking internet connection...',
			'sistema.migracaoBaixando' => 'Downloading updated topo catalog...',
			'sistema.migracaoErro' => 'Could not update the database. Please check your internet connection.',
			'sistema.migracaoTitulo' => 'DATABASE UPDATE',
			'sistema.migracaoCorpo' => 'This new app version includes structural updates to the topo catalog and needs to sync online once.',
			'sistema.migracaoTentarNovamente' => 'Try Again',
			'sistema.confirmarPreviaTitulo' => 'Enter Experimental Mode?',
			'sistema.confirmarPreviaCorpo' => ({required Object alvo}) => 'You are about to connect the app to the experimental session or server "${alvo}". Do you want to continue?',
			'traducao_croqui.traduzidoPorIa' => 'Translated by AI',
			'traducao_croqui.traducaoDesatualizada' => 'Translation may be outdated',
			'traducao_croqui.verOriginal' => 'View original',
			'traducao_croqui.verTraducao' => 'View translation',
			'traducao_croqui.originalEm' => ({required Object idioma}) => 'Original (${idioma})',
			'traducao_croqui.seloIaComAcao' => 'Translated by AI · View original',
			'traducao_croqui.seloDesatualizadaComAcao' => 'Translation may be outdated · View original',
			'traducao_croqui.seloExibindoOriginalComAcao' => ({required Object idioma}) => 'Original (${idioma}) · View translation',
			'via.classica' => 'CLASSIC',
			'via.grauMaximo' => 'MAX GRADE',
			'via.grauOficial' => 'OFFICIAL GRADE',
			'via.consensoComunidade' => 'COMMUNITY CONSENSUS',
			'via.semVotos' => 'No votes yet',
			'via.nAvaliacoes' => ({required Object n}) => '${n} ratings',
			'via.distribuicaoVotos' => ({required Object n}) => 'VOTE DISTRIBUTION (${n})',
			'via.grauJustoCurto' => 'Fair',
			'via.grauJustoZero' => 'Fair Grade (0)',
			'via.grauJustoComNota' => ({required Object grau}) => 'Fair (${grau})',
			'via.registreParaAvaliar' => 'Log your ascent to rate this climb',
			'via.confirmamGrauPct' => ({required Object pct}) => '${pct}% confirm the grade',
			'via.sugeremGrauPct' => ({required Object pct, required Object sinal}) => '${pct}% suggest ${sinal}',
			'via.linhaNumero' => ({required Object n}) => 'Line #${n}',
			'via.verNoCroquiInterativo' => 'VIEW ON INTERACTIVE TOPO',
			'via.compartilharTooltip' => 'Share climb',
			'via.reportarAlertaTooltip' => 'Report safety hazard',
			'via.alertaRegistradoToast' => 'Safety hazard reported!',
			'via.comentarioAtualizadoToast' => 'Comment updated!',
			'via.comentarioExcluidoToast' => 'Comment deleted.',
			'via.ancoragemPrefixo' => ({required Object tipo}) => 'Anchor: ${tipo}',
			'via.enfiadasContagem' => ({required Object n}) => 'PITCHES (${n})',
			'via.protecoesAbrev' => ({required Object n}) => '${n} bolts',
			'via.movelPrefixo' => ({required Object equip}) => 'Trad gear: ${equip}',
			'via.historicoConquista' => 'HISTORY & FIRST ASCENT',
			'via.conquistadores' => 'FIRST ASCENT / BOLTERS',
			'via.abertura' => 'ESTABLISHED',
			'via.manutencao' => 'REBOLTING / MAINTENANCE',
			'via.apoieManutencaoPix' => ({required Object chave}) => 'Support Rebolting (Copy Pix: ${chave})',
			'via.pixManutencaoCopiadoToast' => 'Pix key copied to clipboard!',
			'via.videosBetasContagem' => ({required Object n}) => 'VIDEOS & BETA (${n})',
			'via.betasComunidadeContagem' => ({required Object n}) => 'COMMUNITY BETA (${n})',
			'via.editarComentarioTooltip' => 'Edit comment',
			'via.excluirComentarioTooltip' => 'Delete comment',
			'via.editarComentarioTitulo' => 'Edit Comment',
			'via.editarComentarioSubtitulo' => 'Update your public note or beta on this climb.',
			'via.excluirComentarioTitulo' => 'Delete Comment?',
			'via.excluirComentarioCorpo' => 'Your public comment will be permanently removed from this climb.',
			'via.projeto' => 'Project',
			'via.mediaPrefixo' => ({required Object media}) => 'Avg. ${media}',
			'via.artificialLivre' => ({required Object art, required Object livre}) => 'Aid ${art} (${livre} free)',
			'via.artificialPuro' => ({required Object art}) => 'Aid ${art}',
			'via.guiaOficialConquistador' => 'Official Guide / First Ascent',
			'via.specExtensao' => 'LENGTH',
			'via.specParede' => 'WALL ANGLE',
			'via.specExposicao' => 'EXPOSURE',
			'via.specEnfiadas' => 'PITCHES',
			'via.specComprimento' => 'TOTAL LENGTH',
			'via.specMaiorEnfiada' => 'LONGEST PITCH',
			'via.specDuracao' => 'DURATION',
			'via.specTipo' => 'STYLE',
			'via.specDistancia' => 'SPAN',
			'via.specAltura' => 'HEIGHT',
			'via.specProtecoes' => 'BOLTS',
			'via.secaoDescricao' => 'Description',
			'via.secaoPecasMoveis' => 'Trad Gear',
			'via.secaoRackEquipamento' => 'Rack & Gear',
			'via.secaoDescricaoAcesso' => 'Approach Description',
			'via.secaoDescricaoAncoragem' => 'Anchor Description',
			'via.enfiadaNumero' => ({required Object n}) => 'Pitch ${n}',
			'via.betaEmOrigem' => ({required Object origem}) => 'Beta on ${origem}',
			'via.assistirVideoBeta' => 'Watch Beta Video',
			'via.video' => 'Video',
			'via.consensoEmFormacao' => 'Forming',
			'via.minimoVotosConsenso' => ({required Object minimo, required Object atual}) => 'Minimum ${minimo} votes (${atual}/${minimo})',
			_ => null,
		};
	}
}
