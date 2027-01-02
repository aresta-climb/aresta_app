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
class TranslationsIt extends Translations with BaseTranslations<AppLocale, Translations> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	TranslationsIt({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.it,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <it>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	/// Access flat map
	@override dynamic operator[](String key) => _meta.getTranslation(key) ?? super[key];

	late final TranslationsIt _root = this; // ignore: unused_field

	@override 
	TranslationsIt $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => TranslationsIt(meta: meta ?? this.$meta);

	// Translations
	@override late final _Translations$alerta$it alerta = _Translations$alerta$it._(_root);
	@override late final _Translations$auth$it auth = _Translations$auth$it._(_root);
	@override late final _Translations$caderneta$it caderneta = _Translations$caderneta$it._(_root);
	@override late final _Translations$clima$it clima = _Translations$clima$it._(_root);
	@override late final _Translations$compartilhamento$it compartilhamento = _Translations$compartilhamento$it._(_root);
	@override late final _Translations$comum$it comum = _Translations$comum$it._(_root);
	@override late final _Translations$comunidade$it comunidade = _Translations$comunidade$it._(_root);
	@override late final _Translations$configuracoes$it configuracoes = _Translations$configuracoes$it._(_root);
	@override late final _Translations$explorar$it explorar = _Translations$explorar$it._(_root);
	@override late final _Translations$feedback$it feedback = _Translations$feedback$it._(_root);
	@override late final _Translations$home$it home = _Translations$home$it._(_root);
	@override late final _Translations$legal$it legal = _Translations$legal$it._(_root);
	@override late final _Translations$meus_croquis$it meus_croquis = _Translations$meus_croquis$it._(_root);
	@override late final _Translations$modalidades$it modalidades = _Translations$modalidades$it._(_root);
	@override late final _Translations$navegacao$it navegacao = _Translations$navegacao$it._(_root);
	@override late final _Translations$perfil$it perfil = _Translations$perfil$it._(_root);
	@override late final _Translations$pico$it pico = _Translations$pico$it._(_root);
	@override late final _Translations$sistema$it sistema = _Translations$sistema$it._(_root);
	@override late final _Translations$traducao_croqui$it traducao_croqui = _Translations$traducao_croqui$it._(_root);
	@override late final _Translations$via$it via = _Translations$via$it._(_root);
}

// Path: alerta
class _Translations$alerta$it extends Translations$alerta$pt_BR {
	_Translations$alerta$it._(TranslationsIt root) : this._root = root, super.internal(root);

	final TranslationsIt _root; // ignore: unused_field

	// Translations
	@override String prefixoSemantics({required Object rotulo}) => 'Avviso: ${rotulo}';
	@override String get faunaTitulo => 'Fauna';
	@override String get faunaDesc => 'Api, vespe, serpenti, uccelli in nidificazione o altri animali sulla via.';
	@override String get rochaInstavelTitulo => 'Roccia o presa instabile';
	@override String get rochaInstavelDesc => 'Blocco instabile, lama pericolosa o presa sul punto di rompersi.';
	@override String get protecaoPrecariaTitulo => 'Protezione precaria';
	@override String get protecaoPrecariaDesc => 'Piastrina lenta, corrosione grave o sosta danneggiata.';
	@override String get exposicaoTitulo => 'Esposizione E4+';
	@override String get exposicaoDesc => 'Tratto molto esposto (E4+), rischio di caduta a terra o protezioni distanziate.';
	@override String get criadoPorVoce => 'SEGNALATO DA TE';
	@override String get confirmadoMaisUm => 'CONFERMATO (+1)';
	@override String reportadoPorEm({required Object autor, required Object data, required Object n}) => 'Segnalato da ${autor} il ${data} • confermato ${n}x';
	@override String get entreParaConfirmar => 'Accedi al tuo account nella scheda Profilo per confermare o aggiornare questo avviso.';
	@override String get aindaEstaLa => 'È ancora presente?';
	@override String get naoJaResolveu => 'No, è stato risolto';
	@override String get reportadoPorVoceCheck => '✓ Segnalato da te';
	@override String get confirmadoPorVoceCheck => '✓ Confermato da te';
	@override String get simAindaEstaLa => 'Sì, è ancora lì';
	@override String get editarBtn => 'Modifica avviso';
	@override String get excluirBtn => 'Elimina avviso';
	@override String get resolvidoToast => 'Avviso contrassegnato come risolto.';
	@override String resolvidoNaViaToast({required Object nome}) => 'Avviso su ${nome} contrassegnato come risolto.';
	@override String get atualizadoToast => 'Avviso aggiornato!';
	@override String get falhaAtualizarToast => 'Impossibile aggiornare questo avviso.';
	@override String get excluidoToast => 'Avviso eliminato.';
	@override String get editarModalTitulo => 'Modifica avviso sulla via';
	@override String get reportarModalTitulo => 'Segnala pericolo sulla via';
	@override String get editarModalSub => 'Aggiorna la categoria o il dettaglio di questo avviso di sicurezza.';
	@override String get reportarModalSub => 'Avvisa gli altri arrampicatori di pericoli immediati su questa linea.';
	@override String get detalheLabel => 'Nota rapida (facoltativa)';
	@override String get detalheHint => 'Es. Alveare vicino al 3° spit';
	@override String get enviarBtn => 'Invia avviso';
	@override String get excluirModalTitulo => 'Eliminare l\'avviso?';
	@override String get excluirModalCorpo => 'Questo avviso di sicurezza verrà rimosso definitivamente dalla via.';
	@override String get resolvidoStatus => 'Risolto';
	@override String get marcarResolvido => 'Segna come risolto';
	@override String ativoConfirmacoes({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n,
		one: 'Attivo • 1 conferma',
		other: 'Attivo • ${n} conferme',
	);
}

// Path: auth
class _Translations$auth$it extends Translations$auth$pt_BR {
	_Translations$auth$it._(TranslationsIt root) : this._root = root, super.internal(root);

	final TranslationsIt _root; // ignore: unused_field

	// Translations
	@override String get entrarTitulo => 'Accedi al tuo account';
	@override String get entrarSubtitulo => 'Accedi senza password con il tuo account social o con un codice di 6 cifre inviato via e-mail per sincronizzare il tuo diario.';
	@override String get continuarGoogle => 'Continua con Google';
	@override String get continuarApple => 'Continua con Apple';
	@override String get continuarEmail => 'Continua con e-mail';
	@override String get voltarOpcoesLogin => 'Altre opzioni di accesso';
	@override String get emailLabel => 'E-mail';
	@override String aguardeSegundos({required Object s}) => 'Attendi ${s}s';
	@override String get receberCodigoEmail => 'Ricevi codice via e-mail';
	@override String get codigo6DigitosLabel => 'Codice di accesso';
	@override String get confirmarCodigo => 'Verifica codice';
	@override String reenviarComSegundos({required Object s}) => 'Invia di nuovo (${s}s)';
	@override String get reenviarCodigo => 'Invia di nuovo il codice';
	@override String get usarOutroEmail => 'Usa un\'altra e-mail';
	@override String limiteTemporario({required Object s}) => 'Limite temporaneo raggiunto. Attendi ${s}s prima di richiedere un altro codice.';
	@override String codigoEnviadoPara({required Object email}) => 'Abbiamo inviato un codice di accesso a ${email}. Controlla la posta in arrivo e lo spam.';
	@override String get erroEnviarCodigo => 'Impossibile inviare il codice di accesso. Riprova.';
	@override String get erroValidarCodigo => 'Impossibile verificare il codice di accesso. Riprova.';
	@override String get erroGoogle => 'Impossibile accedere con Google. Riprova.';
	@override String get semContaGoogleDispositivo => 'Nessun account Google trovato su questo dispositivo. Aggiungi un account Google nelle impostazioni del dispositivo o accedi con un codice via e-mail.';
	@override String get erroApple => 'Impossibile accedere con Apple. Riprova.';
	@override String get semConexao => 'Nessuna connessione a internet. Controlla il segnale e riprova.';
	@override String get srvChaveInvalida => 'Chiave di accesso del server non valida. Riprova.';
	@override String get srvCodigoExpirado => 'Il codice di accesso è scaduto o non è valido.';
	@override String get srvEmailInvalido => 'Inserisci un indirizzo e-mail valido.';
	@override String get srvProvedorDesabilitado => 'Il provider di autenticazione non è abilitato sul server.';
	@override String get srvCredencialInvalida => 'Impossibile verificare le credenziali native sul server.';
	@override String get srvLimiteEnvio => 'Limite di invio codici raggiunto. Attendi qualche istante e riprova.';
	@override String get srvSessaoExpirada => 'La tua sessione è scaduta. Accedi di nuovo.';
	@override String get srvContaSuspensa => 'Questo account è stato sospeso o disattivato.';
	@override String get srvCancelado => 'Autenticazione annullata dall\'arrampicatore.';
	@override String get validacaoCodigo6Digitos => 'Inserisci il codice numerico da 6 a 8 cifre inviato via e-mail.';
	@override String get servicoIndisponivel => 'Servizio di autenticazione momentaneamente non disponibile.';
	@override String srvCooldownApos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n,
		one: 'Per motivi di sicurezza, puoi richiedere un nuovo codice dopo 1 secondo.',
		other: 'Per motivi di sicurezza, puoi richiedere un nuovo codice dopo ${n} secondi.',
	);
	@override String srvCooldownCada({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n,
		one: 'Per motivi di sicurezza, puoi richiedere un nuovo codice ogni 1 secondo.',
		other: 'Per motivi di sicurezza, puoi richiedere un nuovo codice ogni ${n} secondi.',
	);
}

// Path: caderneta
class _Translations$caderneta$it extends Translations$caderneta$pt_BR {
	_Translations$caderneta$it._(TranslationsIt root) : this._root = root, super.internal(root);

	final TranslationsIt _root; // ignore: unused_field

	// Translations
	@override String get estatClimaTituloPagina => 'FONTI E VALIDAZIONE METEO';
	@override String get estatClimaSubtituloHeroi => 'La precisione del livello meteo e incendi è in fase di validazione rispetto a stazioni meteorologiche (INMET) e pluviometri (CEMADEN). Pubblicheremo un tasso di affidabilità solo quando potrà essere riprodotto dai dati.';
	@override String get estatClimaSecaoFontesTitulo => 'FONTI SPECIFICHE UTILIZZATE';
	@override String get estatClimaGrupoFontesMeteo => '4 FONTI METEOROLOGICHE, PLUVIOMETRI, RADAR E INCENDI';
	@override String get estatClimaGrupoFontesNasa => '3 RISORSE PUBBLICHE DELLE MISSIONI NASA';
	@override String get estatClimaFonteRainViewerDesc => 'Mosaico prioritario di radar Doppler terrestri (z=7, ~1,1 km/px) e maschera ufficiale di copertura per individuare vere celle convettive di pioggia.';
	@override String get estatClimaFonteCemadenDesc => 'Rete nazionale brasiliana di pluviometri automatici a bascula al suolo con letture fisiche ogni 10 minuti, capace di rilevare anche piogge basse sotto il fascio radar.';
	@override String get estatClimaFonteInpeDesc => 'Programma BDQueimadas dell\'INPE per il monitoraggio satellitare quotidiano dei focolai di calore nei biomi brasiliani.';
	@override String get estatClimaFonteFirmsDesc => 'Sensori termici orbitali VIIRS (375 m) e MODIS (1 km) a bordo delle missioni Suomi NPP, NOAA-20 e Aqua/Terra.';
	@override String get estatClimaFonteSrtmDesc => 'Shuttle Radar Topography Mission (30 m pre-elaborato offline + Supabase) per altimetria reale, ombreggiatura dei rilievi e curve di livello.';
	@override String get estatClimaFonteBlueMarbleDesc => 'Mosaico orbitale terrestre Blue Marble Next Generation della NASA impiegato per la texture satellitare del globo.';
	@override String get estatClimaAvisoFinal => 'I microclimi di parete, le infiltrazioni nelle fessure, l\'esposizione al sole e il vento locale influenzano l\'asciugatura reale della roccia. Valuta sempre le condizioni di persona.';
	@override String get tituloPagina => 'IL MIO DIARIO';
	@override String get ascensaoAtualizadaToast => 'Salita aggiornata nel diario!';
	@override String get viaIndisponivelOffline => 'Via non disponibile offline al momento.';
	@override String get totalCadenas => 'Totale salite chiuse';
	@override String get taxaAVistaFlash => 'Percentuale A vista/Flash';
	@override String get maiorGrauVias => 'Grado massimo (Vie)';
	@override String get maiorGrauBoulders => 'Grado massimo (Boulder)';
	@override String get piramideTitulo => 'Piramide dei gradi';
	@override String get nenhumaAscensaoModalidade => 'Nessuna salita registrata in questa disciplina.';
	@override String historicoContagem({required Object n}) => 'Cronologia salite (${n})';
	@override String meusAlertasContagem({required Object n}) => 'I miei avvisi sulla roccia (${n})';
	@override String get nenhumaAscensaoAinda => 'Nessuna salita registrata finora';
	@override String get nenhumaAscensaoSub => 'Le salite registrate nelle pagine delle vie appariranno qui.';
	@override String get editarAscensaoTooltip => 'Modifica salita';
	@override String get excluirAscensaoTooltip => 'Elimina salita';
	@override String get excluirAscensaoTitulo => 'Eliminare la salita?';
	@override String get excluirAscensaoCorpo => 'Questa azione rimuoverà definitivamente questa salita dal tuo diario.';
	@override String get estiloEsportivoLabel => 'Stile di salita';
	@override String get tentativasPegasLabel => 'Tentativi';
	@override String get dataAscensaoLabel => 'Data della salita';
	@override String get notasPrivadasLabel => 'Note private (Crux / Beta)';
	@override String get notasPrivadasHint => 'Es. Tallonaggio sinistro al crux del 3° spit, portare un rinvio lungo...';
	@override String get cadenaSalvaToast => 'Salita salvata nel diario!';
	@override String get tentativaSalvaToast => 'Tentativo salvato nel diario!';
	@override String get contribuicaoPublica => 'CONTRIBUTO PUBBLICO';
	@override String get percepcaoGrau => 'Come hai percepito il grado della linea?';
	@override String get betaOpcionalLabel => 'Beta per la comunità (facoltativo)';
	@override String get betaOpcionalHint => 'Es. Allunga il 3° rinvio; buona sequenza a sinistra nel crux.';
	@override String get conecteParaContribuir => 'Accedi al tuo account nella scheda Profilo per condividere voti sul grado e beta pubblici nella guida comunitaria.';
	@override String get editarModalTitulo => 'Modifica salita';
	@override String get registrarModalTitulo => 'Registra salita';
	@override String get salvarEContribuir => 'Salva salita e contribuisci';
	@override String get salvarNaCaderneta => 'Salva nel diario';
	@override String encadenadaEm({required Object data, required Object estilo}) => 'Chiusa il ${data} (${estilo})';
	@override String tentativaEm({required Object data}) => 'Tentativo il ${data}';
	@override String get novaAscensaoBtn => 'Nuova salita / tentativo';
	@override String get registrarCadenaBtn => 'Registra salita / tentativo';
	@override String get verNaCaderneta => 'Vedi nel diario';
	@override String get votoGrauSomenteCadena => 'Registra una salita chiusa (A vista, Flash o Lavorato) per votare la difficoltà della via.';
}

// Path: clima
class _Translations$clima$it extends Translations$clima$pt_BR {
	_Translations$clima$it._(TranslationsIt root) : this._root = root, super.internal(root);

	final TranslationsIt _root; // ignore: unused_field

	// Translations
	@override String get seco => 'Asciutto';
	@override String get possivelmenteUmido => 'Possibilmente umido';
	@override String get rochaSecaSemChuva => 'Probabilmente asciutto · Nessuna pioggia recente (4 giorni)';
	@override String chuvaProximaHoje({required Object data}) => 'pioggia nei dintorni oggi (${data})';
	@override String get notaJanelaQuatroDias => 'Finestra prudenziale di 4 giorni azzerata a ogni pioggia nella zona. Verifica sempre le condizioni della roccia sul posto.';
	@override String get notaEstimativaSatelite => 'Basato su pluviometro e radar — le infiltrazioni locali possono variare.';
	@override String get semMedicao => 'Nessuna misurazione';
	@override String get notaSemMedicao => 'Nessun pluviometro o radar ha rilevato pioggia in questa falesia. Controlla la roccia sul posto.';
	@override String get historicoTitulo => 'Pioggia misurata negli ultimi 14 giorni';
	@override String historicoTotal({required Object mm, required Object medidos, required Object dias}) => '${mm} mm in ${medidos} di ${dias} giorni misurati';
	@override String historicoMaiorDia({required Object mm, required Object data}) => 'Giorno più piovoso: ${mm} mm (${data})';
	@override String historicoFonte({required Object estacao, required Object km}) => 'Pluviometro CEMADEN • ${estacao} • ${km} km';
	@override String get historicoSemPluviometro => 'Nessun pluviometro nelle vicinanze — storico non disponibile per questa falesia';
	@override String historicoEmFormacao({required Object data}) => 'Storico in raccolta dal ${data}';
	@override String get historicoAindaIndisponivel => 'Lo storico delle piogge misurate non è ancora disponibile per questa falesia.';
	@override String historicoAtualizadoEm({required Object data}) => 'Aggiornato il ${data}';
	@override String get historicoDiaSemMedicao => 'Giorni tratteggiati: nessuna misurazione';
	@override String chuva24h({required Object mm}) => 'Ultime 24 h: ${mm} mm';
	@override String historicoResumoCompacto({required Object mm}) => '${mm} mm misurati in 14 giorni';
	@override String get chuvaFraca => 'Pioggia debole';
	@override String get chuvaModerada => 'Pioggia moderata';
	@override String get chuvaForte => 'Pioggia forte';
	@override String get tempestadeSevera => 'Temporale intenso';
	@override String get focoIsolado => 'Anomalia termica isolata';
	@override String get focoQueimada => 'Focolaio d\'incendio';
	@override String get incendioAtivo => 'Incendio attivo';
	@override String get incendioSevero => 'Incendio grave';
	@override String contagemDias({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n,
		one: '1 giorno',
		other: '${n} giorni',
	);
	@override String chuvaProximaDias({required num n, required Object data}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n,
		one: 'pioggia nei dintorni 1 giorno fa (${data})',
		other: 'pioggia nei dintorni ${n} giorni fa (${data})',
	);
}

// Path: compartilhamento
class _Translations$compartilhamento$it extends Translations$compartilhamento$pt_BR {
	_Translations$compartilhamento$it._(TranslationsIt root) : this._root = root, super.internal(root);

	final TranslationsIt _root; // ignore: unused_field

	// Translations
	@override String confiraPico({required Object pico, required Object loc, required Object url}) => 'Scopri la guida di ${pico}${loc} su Aresta:\n${url}';
	@override String confiraGrupo({required Object grupo, required Object pico, required Object url}) => 'Scopri ${grupo} a ${pico} su Aresta:\n${url}';
	@override String confiraSetor({required Object setor, required Object pico, required Object url}) => 'Scopri ${setor} a ${pico} su Aresta:\n${url}';
	@override String confiraEscalada({required Object via, required Object grau, required Object setor, required Object pico, required Object url}) => 'Scopri ${via}${grau}${setor} a ${pico} su Aresta:\n${url}';
	@override String get modalTitulo => 'Condividi';
	@override String get modalSubtitulo => 'Scegli tra una card visiva per le Stories o un link cliccabile';
	@override String get btnImagemStories => 'Condividi immagine (Stories)';
	@override String get btnLinkRapido => 'Condividi link (WhatsApp)';
	@override String get linkCopiadoParaStoriesToast => 'Link copiato! Incollalo nell\'adesivo Link delle Stories se vuoi.';
	@override String get acaoToastCaderneta => 'Condividi';
	@override String get seloAscensaoTooltip => 'Condividi salita';
	@override String get cardTipoPico => 'FALESIA DI ARRAMPICATA';
	@override String get cardTipoGrupo => 'GRUPPO DI SETTORI';
	@override String get cardTipoSetor => 'SETTORE DI ARRAMPICATA';
	@override String cardFaixaGraus({required Object faixa}) => 'Gradi ${faixa}';
	@override String cardContagemSetores({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n,
		one: '1 settore',
		other: '${n} settori',
	);
	@override String cardContagemEscaladas({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n,
		one: '1 salita',
		other: '${n} salite',
	);
}

// Path: comum
class _Translations$comum$it extends Translations$comum$pt_BR {
	_Translations$comum$it._(TranslationsIt root) : this._root = root, super.internal(root);

	final TranslationsIt _root; // ignore: unused_field

	// Translations
	@override String get seletorIdiomaTitulo => 'LINGUA DELL\'APP';
	@override String get seletorIdiomaSubtitulo => 'Scegli la lingua visualizzata in tutte le schermate di Aresta Climb.';
	@override String get seletorIdiomaTooltip => 'Cambia lingua dell\'app';
	@override String get voltar => 'Indietro';
	@override String get segureParaInicio => 'Tieni premuto per tornare alla Home';
	@override String get fechar => 'Chiudi';
	@override String get cancelar => 'Annulla';
	@override String get cancelarCaixaAlta => 'ANNULLA';
	@override String get salvar => 'Salva';
	@override String get salvarAlteracoes => 'Salva modifiche';
	@override String get excluir => 'Elimina';
	@override String get excluirCaixaAlta => 'ELIMINA';
	@override String get entendi => 'HO CAPITO';
	@override String get tentarNovamente => 'Riprova';
	@override String get desfazer => 'Annulla';
	@override String get limpar => 'Pulisci';
	@override String get aplicar => 'Applica';
	@override String get semNome => 'Senza nome';
	@override String get semNomeCaixaAlta => 'SENZA NOME';
	@override String get localDesconhecido => 'LUOGO SCONOSCIUTO';
	@override String get pico => 'Falesia';
	@override String get setor => 'Settore';
	@override String get grupo => 'Area';
	@override String get offline => 'Offline';
	@override String get salvoOffline => 'Salvato offline';
	@override String get salvoOfflineCaixaAlta => 'SALVATO OFFLINE';
	@override String get catalogo => 'Catalogo';
	@override String abrindo({required Object titulo}) => 'Apertura di ${titulo}...';
	@override String baixando({required Object nome}) => 'Download di ${nome}...';
	@override String baixadoSucesso({required Object nome}) => '${nome} scaricato';
	@override String salvoOfflineToast({required Object nome}) => '${nome} salvato offline!';
	@override String falhaBaixar({required Object nome}) => 'Impossibile scaricare ${nome}';
	@override String get semConexao => 'Nessuna connessione a internet.';
	@override String get erroAbrirLink => 'Impossibile aprire il link.';
	@override String get linkCopiado => 'Link copiato!';
	@override String get abrirLink => 'APRI LINK';
	@override String get acessar => 'APRI ';
	@override String get verificandoAtualizacoes => 'Controllo aggiornamenti...';
	@override String get erroVerificarAtualizacoes => 'Errore durante il controllo degli aggiornamenti. Riprova più tardi.';
	@override String concluidoComFalhas({required Object falhas}) => 'Completato con errori: ${falhas}';
	@override String get catalogoAtualizadoSucesso => 'Catalogo aggiornato con successo!';
	@override String get catalogoJaAtualizado => 'Il catalogo è già aggiornato.';
	@override String get nenhumCroquiPrecisavaAtualizar => 'Nessuna guida necessitava di aggiornamenti.';
	@override String get croquisAtualizados => 'Le guide sono state aggiornate!';
	@override String get sincronizandoServing => 'Sincronizzazione con il serving...';
	@override String get semConexaoServing => 'Nessuna connessione con il serving.';
	@override String get erroSincronizarServing => 'Errore durante la sincronizzazione con il serving. Riprova più tardi.';
	@override String sincronizadoComFalhas({required Object falhas}) => 'Sincronizzato con errori su: ${falhas}';
	@override String get catalogoAtualizadoServing => 'Catalogo aggiornato dal serving!';
	@override String get catalogoJaRecenteServing => 'Il catalogo è già alla versione più recente del serving.';
	@override String get versaoDesatualizadaToast => 'La tua versione di Aresta non è aggiornata. Aggiornala per continuare a scaricare guide.';
	@override String guiaAtualizadoToast({required Object nome}) => 'La guida di ${nome} è stata aggiornata!';
	@override String get erroSincronizarDadosToast => 'Errore durante la sincronizzazione dei dati. Riprova più tardi.';
	@override String get croquisBaixadosAtualizadosToast => 'Le tue guide scaricate sono state aggiornate!';
	@override String get atualizadoAgora => 'aggiornato ora';
	@override String get enviarFeedbackTooltip => 'Invia feedback / segnala bug';
	@override String get feedbackIndisponivelDev => 'L\'invio di feedback non è disponibile in questo ambiente di sviluppo.';
	@override String get sincronizarServingTooltip => 'Sincronizza con il serving';
	@override String get buscarPicosHint => 'Cerca falesie per scalare...';
	@override String get mapaGeral => 'Mappa generale';
	@override String get fecharCaixaAlta => 'CHIUDI';
	@override String notifBaixandoPct({required Object pct}) => 'Download in corso... ${pct}%';
	@override String get notifCroquiSalvoOffline => '✓ Guida salvata per l\'uso offline.';
	@override String get notifFalhaBaixarCroqui => 'Impossibile scaricare la guida. Controlla la connessione.';
	@override String aplicarResultados({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n,
		one: 'Applica (1 risultato)',
		other: 'Applica (${n} risultati)',
	);
	@override String atualizadoHaAnos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n,
		one: 'aggiornato 1 anno fa',
		other: 'aggiornato ${n} anni fa',
	);
	@override String atualizadoHaMeses({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n,
		one: 'aggiornato 1 mese fa',
		other: 'aggiornato ${n} mesi fa',
	);
	@override String atualizadoHaDias({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n,
		one: 'aggiornato 1 giorno fa',
		other: 'aggiornato ${n} giorni fa',
	);
	@override String atualizadoHaHoras({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n,
		one: 'aggiornato 1 ora fa',
		other: 'aggiornato ${n} ore fa',
	);
	@override String atualizadoHaMinutos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n,
		one: 'aggiornato 1 minuto fa',
		other: 'aggiornato ${n} minuti fa',
	);
}

// Path: comunidade
class _Translations$comunidade$it extends Translations$comunidade$pt_BR {
	_Translations$comunidade$it._(TranslationsIt root) : this._root = root, super.internal(root);

	final TranslationsIt _root; // ignore: unused_field

	// Translations
	@override String get sobreTimeTitulo => 'IL TEAM';
	@override String get sobreTimeSub => 'Scopri gli sviluppatori e i collaboratori del progetto Aresta.';
	@override String get whatsappTitulo => 'GRUPPO WHATSAPP';
	@override String get whatsappSub => 'Unisciti per fare domande, condividere idee e ricevere gli aggiornamenti di Aresta.';
	@override String get instagramTitulo => 'INSTAGRAM UFFICIALE';
	@override String get instagramSub => 'Segui le ultime novità sulle falesie, gli aggiornamenti e il dietro le quinte dell\'app.';
	@override String get linkedinTitulo => 'LINKEDIN DEL PROGETTO';
	@override String get linkedinSub => 'Segui le notizie, i traguardi e gli aggiornamenti istituzionali di Aresta.';
	@override String get githubTitulo => 'GITHUB DI ARESTA';
	@override String get githubSub => 'Esplora i nostri repository open source su GitHub.';
	@override String get termosTitulo => 'Termini di utilizzo e privacy';
	@override String get termosSub => 'Assunzione volontaria dei rischi outdoor e linee guida sulla privacy offline.';
	@override String rodapeVersao({required Object versao}) => 'Aresta Climb v${versao} • Beta aperta';
	@override String get iniciativaLivre => 'Un\'iniziativa indipendente per l\'arrampicata libera all\'aperto.';
	@override String get termosModalHeader => 'TERMINI E PRIVACY';
	@override String get politicaModalHeader => 'INFORMATIVA SULLA PRIVACY';
	@override String get timeConhecaSubtitulo => 'CHI MANTIENE ARESTA';
	@override String get timeToqueFotoLinhaTempo => 'Tocca una persona per scoprire il suo contributo al progetto';
	@override String timePeriodoAtividade({required Object inicio, required Object fim}) => 'Nel progetto da ${inicio} a ${fim}';
	@override String timePeriodoAtePresente({required Object inicio}) => 'Nel progetto da ${inicio} a oggi';
	@override String get timePresente => 'oggi';
	@override String get timeFecharLinhaTempo => 'Chiudi dettagli';
	@override String get timeAreaCodigo => 'Codice';
	@override String get timeAreaDesign => 'Design';
	@override String get timeAreaMarketing => 'Marketing';
	@override String get timeAreaGrowth => 'Growth';
	@override String get timeOutrosContribuidoresTitulo => 'ALTRI COLLABORATORI';
	@override String get timeOutrosContribuidoresSubtitulo => 'Persone che hanno contribuito alle fasi precedenti della realizzazione di Aresta.';
	@override String get timeMantenedoresTitulo => 'CURATORI E AUTORI DELLE GUIDE';
	@override String get timeMantenedoresSubtitulo => 'Apritori, chiodatori, autori e associazioni locali che mappano, attrezzano e curano le falesie catalogate su Aresta.';
	@override String get timeMantenedoresReivindicar => 'Sei l\'autore di una guida? Scopri come assumere la revisione ufficiale';
	@override String timeMantenedoresVerTodos({required Object n}) => 'Vedi tutte le ${n} guide';
	@override String get timeMantenedoresMostrarMenos => 'Mostra meno';
	@override late final _Translations$comunidade$timeResumos$it timeResumos = _Translations$comunidade$timeResumos$it._(_root);
}

// Path: configuracoes
class _Translations$configuracoes$it extends Translations$configuracoes$pt_BR {
	_Translations$configuracoes$it._(TranslationsIt root) : this._root = root, super.internal(root);

	final TranslationsIt _root; // ignore: unused_field

	// Translations
	@override String get titulo => 'Impostazioni';
	@override String get idiomaTitulo => 'LINGUA';
	@override String get idiomaSubtitulo => 'Cambia istantaneamente la lingua di tutta l\'interfaccia dell\'app.';
	@override String get aparenciaTitulo => 'ASPETTO';
	@override String get aparenciaSub => 'Personalizza il tema dell\'app.';
	@override String get escolherTemaManual => 'Scegli il tema manualmente';
	@override String get temaEscuro => 'SCURO';
	@override String get perfilCadernetaTitulo => 'PROFILO E DIARIO';
	@override String get perfilCadernetaSub => 'Mostra o nascondi il tuo profilo e la registrazione delle salite sulle vie senza cancellare i dati locali.';
	@override String get exibirPerfilSwitch => 'Mostra Profilo e Diario nelle schermate';
	@override String get exploracaoClimaBetaTitulo => 'MAPPA 3D E METEO (SPERIMENTALE)';
	@override String get exploracaoClimaBetaSub => 'Sostituisce la mappa classica con la nuova mappa 3D/2D sperimentale con radar pioggia e incendi nella scheda Esplora e attiva l\'indicatore di umidità nella pagina della falesia.';
	@override String get exploracaoClimaBetaSwitch => 'Attiva il nuovo Esplora e l\'indicatore di umidità';
	@override String get conectarEditorTitulo => 'Connetti Editor';
	@override String get conectarEditorInstrucao => 'Inserisci il codice di 8 caratteri generato nell\'Editor Desktop o scansiona il QR Code.';
	@override String get conectarEditorHint => 'es. k9x2-p83a o URL completo';
	@override String get escanearQrBtn => 'SCANSIONA QR CODE';
	@override String get comoFuncionaEditor => 'Come funziona l\'Editor Desktop? Scopri di più';
	@override String get conectarBtn => 'CONNETTI';
	@override String get modoExperimentalTitulo => 'MODALITÀ SPERIMENTALE / ANTEPRIMA';
	@override String get modoExperimentalSub => 'Visualizzazione delle guide sincronizzate in tempo reale con l\'Editor Desktop.';
	@override String get voltarModoOficialBtn => 'TORNA ALLA MODALITÀ UFFICIALE';
	@override String get modoOficialTitulo => 'MODALITÀ UFFICIALE';
	@override String get modoOficialSub => 'Connesso al catalogo ufficiale di Aresta Climb. Puoi collegarti all\'Editor Desktop per testare nuove guide in tempo reale.';
	@override String get conectarEditorPreviaBtn => 'CONNETTI ALL\'EDITOR / ANTEPRIMA';
	@override String get comoFazerSaibaMais => 'Come funziona? Scopri di più';
	@override String get voltandoOficialToast => 'Ritorno al catalogo ufficiale...';
	@override String get reativandoExpToast => 'Ripristino dei dati sperimentali locali...';
	@override String get reativarExpBtn => 'RIATTIVA MODALITÀ SPERIMENTALE';
	@override String get apagarTudoTitulo => 'Cancellare tutto?';
	@override String get apagarTudoCorpo => 'Questa operazione cancellerà definitivamente l\'indice sperimentale e tutte le falesie scaricate in modalità anteprima. Vuoi continuare?';
	@override String get apagarTudoBtn => 'CANCELLA TUTTO';
	@override String get ambienteExpLimpoToast => 'Ambiente sperimentale ripulito.';
	@override String get limparExpBtn => 'CANCELLA DATI SPERIMENTALI';
	@override String get conectadoEditorToast => 'Connesso al repository dell\'editor!';
	@override String erroIndiceStatus({required Object status}) => 'Errore: impossibile accedere all\'indice (Stato ${status})';
	@override String get erroConexaoUrl => 'Errore di connessione: controlla l\'URL';
	@override String get testarObsolescenciaBtn => 'TESTA AVVISO DI OBSOLESCENZA';
	@override String get testarBloqueioBtn => 'TESTA SCHERMATA DI BLOCCO';
}

// Path: explorar
class _Translations$explorar$it extends Translations$explorar$pt_BR {
	_Translations$explorar$it._(TranslationsIt root) : this._root = root, super.internal(root);

	final TranslationsIt _root; // ignore: unused_field

	// Translations
	@override String get viagemSheetTitulo => 'Stima del viaggio';
	@override String get viagemSheetTempoMedioRotulo => 'Tempo medio (traffico normale)';
	@override String get viagemSheetDistanciaEstradaRotulo => 'Distanza su strada';
	@override String get viagemSheetNotaExplicativa => 'Calcolato offline usando le strade e i limiti di velocità di OpenStreetMap dalla tua posizione attuale. Non considera il traffico in tempo reale — nelle ore di punta il tragitto può richiedere più tempo.';
	@override String get viagemSheetVerTransitoMapsBtn => 'Vedi traffico su Google Maps';
	@override String get viagemSheetFecharBtn => 'Ho capito';
	@override String get buscaHint => 'Cerca falesia, città o via...';
	@override String get trocarServing => 'Cambia serving';
	@override String ateKm({required Object km}) => 'Entro ${km} km';
	@override String get viasBrasileiro => 'Vie (Scala BR)';
	@override String get boulderEscalaV => 'Boulder (Scala V)';
	@override String get filtrosOrdenacao => 'Filtri e ordinamento';
	@override String get ordenacaoSecao => 'ORDINAMENTO';
	@override String get maisProximos => 'Più vicine';
	@override String get alfabeticoAZ => 'Alfabetico (A-Z)';
	@override String get maisEscaladas => 'Più salite';
	@override String get modalidadesSecao => 'DISCIPLINE';
	@override String get dificuldadeSecao => 'INTERVALLO DI GRADO';
	@override String get alcanceSecao => 'DISTANZA E DISPONIBILITÀ';
	@override String get salvosOffline => 'Salvate offline';
	@override String verNPicos({required Object total}) => 'Mostra ${total} falesie';
	@override String get modoMapa => 'Mappa';
	@override String get modoDividir => 'Dividi';
	@override String get modoLista => 'Elenco';
	@override String contagemPicos({required Object n}) => '${n} FALESIE';
	@override String get verNoMapa => 'VEDI SULLA MAPPA';
	@override String get nenhumPicoEncontrado => 'Nessuna falesia trovata.';
	@override String get setorPrincipal => 'Settore principale';
	@override String acimaDoMar({required Object metros}) => '${metros} m sul livello del mare';
	@override String get botaoClimaMapa => 'Meteo e Fuoco';
	@override String get avisoClimaTitulo => 'Avviso d\'uso';
	@override String get avisoClimaCorpo => 'Aresta combina 3 fonti osservate di radar, pluviometri e focolai di calore (RainViewer, CEMADEN e INPE BDQueimadas) e 3 risorse pubbliche delle missioni NASA (FIRMS VIIRS/MODIS, SRTM 30m e Blue Marble), aggiornate ogni 10 minuti. Stiamo ancora validando la precisione di queste informazioni rispetto a stazioni indipendenti. Usa questo strumento come riferimento e non come verità assoluta.';
	@override String get avisoClimaConfirmar => 'OK, mostra sulla mappa';
	@override String get botaoVerEstatisticasClima => 'Vedi fonti';
	@override String get climaAtualizadoAgora => 'Aggiornato ora';
	@override String climaAtualizadoHaMin({required Object min}) => 'Aggiornato ${min} min fa';
	@override String climaDadosAntigosHaMin({required Object min}) => 'Dati non recenti (${min} min)';
	@override String climaRadarIndisponivelDesde({required Object hora}) => 'Radar non disponibile dalle ${hora}';
}

// Path: feedback
class _Translations$feedback$it extends Translations$feedback$pt_BR {
	_Translations$feedback$it._(TranslationsIt root) : this._root = root, super.internal(root);

	final TranslationsIt _root; // ignore: unused_field

	// Translations
	@override String get perguntaTipo => 'Di cosa tratta il tuo suggerimento?';
	@override String get sobreCroqui => 'Sulla guida';
	@override String get sobreApp => 'Sull\'app';
	@override String get hintDescricao => 'Descrivi il problema o il suggerimento...';
	@override String get avisoPublico => 'Feedback pubblico. Nessun dato personale viene esposto.';
	@override String get enviarBtn => 'Invia';
	@override String get navegar => 'Naviga';
	@override String get desenhar => 'Disegna';
	@override String get recebidoObrigado => 'Feedback ricevuto! Grazie mille per aiutare a migliorare l\'app.';
	@override String get indisponivelSemAtestacao => 'Verifica automatica non disponibile su questo sistema Android modificato. Invia la tua segnalazione tramite i nostri canali comunitari (WhatsApp o GitHub)!';
}

// Path: home
class _Translations$home$it extends Translations$home$pt_BR {
	_Translations$home$it._(TranslationsIt root) : this._root = root, super.internal(root);

	final TranslationsIt _root; // ignore: unused_field

	// Translations
	@override String get configuracoesTooltip => 'Impostazioni';
	@override String get sincronizarTooltip => 'Sincronizza catalogo e guide';
	@override String get boasVindas => 'BENVENUTO!';
	@override String get boraPraPedra => 'PRONTI A SCALARE?';
	@override String get descricaoHeroi => 'La guida definitiva per la tua arrampicata. Esplora falesie, settori, vie e boulder locali e salva le relazioni per consultarle completamente offline.';
	@override String get buscaHint => 'Cerca falesie, settori o vie...';
	@override String get erroAbrirSalvo => 'Errore nell\'apertura della guida salvata. Prova a sincronizzare di nuovo.';
	@override String get croquiNaoSalvoOffline => 'Questa guida non è ancora salvata offline. Connettiti a internet per aprirla.';
	@override String get maisProximosTitulo => 'PIÙ VICINE A TE';
	@override String get permitaLocalizacao => 'Consenti l\'accesso alla posizione per vedere le falesie più vicine a te.';
	@override String get permitirLocalizacaoBtn => 'Consenti posizione';
	@override String get aguardandoGps => 'In attesa del segnale GPS...';
	@override String get nenhumPicoLocalizado => 'Nessuna falesia con coordinate trovata.';
	@override String get verMais => 'VEDI ALTRO';
	@override String get comoFunciona => 'COME FUNZIONA';
	@override String get guiaRapidoTitulo => 'GUIDA RAPIDA DI ARESTA';
	@override String get guiaRapidoSubtitulo => 'Tutto ciò che ti serve per passare dall\'app direttamente alla parete.';
	@override String get passo1Titulo => 'TROVA LA FALESIA';
	@override String get passo1Desc => 'Controlla i tempi di viaggio nel carosello o esplora il globo 3D/2D con rilievi, GPS dal vivo, radar meteo, incendi e umidità della roccia.';
	@override String get passo2Titulo => 'SALVA OFFLINE';
	@override String get passo2Desc => 'Apri subito qualsiasi falesia online oppure scarica la guida completa per navigare al 100% senza segnale alla base della parete.';
	@override String get passo3Titulo => 'RELAZIONE INTERATTIVA';
	@override String get passo3Desc => 'Tocca le linee sulla foto della parete per consultare gradi e protezioni, e visualizza o segnala pericoli in parete (🐝, 🪨, 🔩, ⚠️).';
	@override String get passo4Titulo => 'DIARIO E COMUNITÀ';
	@override String get passo4Desc => 'Registra le tue salite, vota il consenso sul grado ed espandi video e beta della comunità solo quando vuoi (chiusi di default per evitare spoiler).';
	@override String get passo5Titulo => 'SCORCIATOIA PER LA HOME';
	@override String get passo5Desc => 'Tocca Indietro per salire di un livello oppure tieni premuto il pulsante Indietro per tornare direttamente alla Home.';
	@override String get passo6Titulo => 'CONDIVIDI';
	@override String get passo6Desc => 'Invia link diretti di vie, settori e falesie alla tua cordata per aprirli subito nell\'app o nel browser.';
	@override String get conservacaoTitulo => 'CONSERVAZIONE E ACCESSO';
	@override String get conservacaoCorpo => 'L\'accesso alle falesie dipende dalla cura, dall\'etica e dal rispetto delle comunità locali. Ogni luogo ha le sue regole, i suoi custodi e la sua storia. Arrampicare responsabilmente mantiene aperte le nostre falesie.';
	@override String get buscaTodos => 'Tutti';
	@override String get buscaPicos => 'Falesie';
	@override String get buscaSetores => 'Settori';
	@override String get buscaDica => 'Suggerimento: cerca per falesie, settori, vie o gradi (es. 7a, V4)';
	@override String get buscaNenhumResultado => 'Nessun risultato trovato.';
	@override String buscaFiltroPrefixo({required Object filtro}) => 'Filtro: ${filtro}';
	@override String salvosOfflineTitulo({required Object n}) => 'SALVATE OFFLINE (${n})';
	@override String get verTodosCroquis => 'VEDI TUTTE';
}

// Path: legal
class _Translations$legal$it extends Translations$legal$pt_BR {
	_Translations$legal$it._(TranslationsIt root) : this._root = root, super.internal(root);

	final TranslationsIt _root; // ignore: unused_field

	// Translations
	@override String get termosTitulo => 'Termini di utilizzo';
	@override String get politicaTitulo => 'Informativa sulla privacy';
	@override String get erroTermos => 'Errore nel caricamento dei termini. Riprova più tardi.';
	@override String get erroPolitica => 'Errore nel caricamento dell\'informativa sulla privacy.';
	@override String get bannerAtualizacao => '🌟 Abbiamo aggiornato i nostri documenti legali. Leggili e conferma la tua accettazione.';
	@override String dataAtualizacao({required Object data}) => 'Data di aggiornamento: ${data}';
	@override String aceitoEm({required Object data, required Object hora}) => 'Accettato il ${data} alle ${hora}';
	@override String get concordoCheckbox => 'Ho letto e accetto i Termini di utilizzo e l\'Informativa sulla privacy.';
	@override String get aceitarContinuar => 'Accetta i termini e continua';
	@override String get selecionarIdiomaTooltip => 'Cambia lingua';
}

// Path: meus_croquis
class _Translations$meus_croquis$it extends Translations$meus_croquis$pt_BR {
	_Translations$meus_croquis$it._(TranslationsIt root) : this._root = root, super.internal(root);

	final TranslationsIt _root; // ignore: unused_field

	// Translations
	@override String get croquisTitulo => 'LE MIE GUIDE';
	@override String get croquisSubtitulo => 'ARCHIVIAZIONE OFFLINE';
	@override String get croquisVazio => 'Nessuna guida salvata offline finora.';
	@override String get croquisAbrirOffline => 'APRI OFFLINE';
	@override String get croquisErroAbrir => 'Errore nell\'apertura della guida offline.';
	@override String get croquisExcluirTitulo => 'Eliminare?';
	@override String croquisExcluirPergunta({required Object nome}) => 'Vuoi eliminare la guida offline di ${nome}?';
	@override String get croquisExcluidoToast => 'Guida eliminata.';
	@override String get croquisErroExcluirToast => 'Errore durante l\'eliminazione della guida.';
	@override String get croquisGuiaRemovidoToast => 'Guida rimossa dall\'archiviazione offline.';
	@override String offlineSalvarComTamanho({required Object tamanho}) => 'Salva offline (${tamanho})';
	@override String get offlineSalvarSemTamanho => 'Salva offline';
	@override String get offlineModoOnlineTitulo => 'MODALITÀ ONLINE';
	@override String get offlineModoOnlineDesc => 'Stai navigando via internet. Salva la guida completa per usarla senza segnale in falesia.';
	@override String offlineBaixandoPct({required Object pct}) => 'DOWNLOAD (${pct}%)...';
	@override String get offlineSalvarParaPedraTitulo => 'SALVARE PER LA FALESIA?';
	@override String offlineSalvarParaPedraCorpo({required Object nome}) => 'Ricorda: sulla roccia spesso non c\'è segnale. Per consultare relazioni e gradi di ${nome} senza connessione, salva prima la guida offline.';
	@override String get offlineSairSemSalvar => 'Esci senza salvare';
	@override String get offlineSemConexaoTitulo => 'SEI OFFLINE';
	@override String offlineSemConexaoCorpo({required Object nome}) => 'Questo contenuto fa parte della guida ${nome}, che non è ancora salvata offline sul tuo dispositivo. Riconnettiti a internet e riprova per aprirlo.';
	@override String get offlineAindaSemConexao => 'Ancora nessuna connessione a internet. Controlla la rete e riprova.';
	@override String get offlineTentandoConectar => 'Tentativo di connessione...';
	@override String get croquisExplorarBtn => 'Esplora le guide';
	@override String resumoArmazenamentoComTamanho({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(qtd,
		one: '${qtd} guida salvata • ${tamanho} sul dispositivo',
		other: '${qtd} guide salvate • ${tamanho} sul dispositivo',
	);
	@override String resumoArmazenamentoSemTamanho({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(qtd,
		one: '${qtd} guida salvata sul dispositivo',
		other: '${qtd} guide salvate sul dispositivo',
	);
	@override String get ordenarRecentes => 'Aperte di recente';
	@override String get ordenarMaiorTamanho => 'Dimensione maggiore';
	@override String get ordenarAlfabetica => 'Ordine alfabetico';
	@override String get selecionarBtn => 'Seleziona';
	@override String get cancelarSelecaoBtn => 'Annulla';
	@override String get selecionarTodosBtn => 'Seleziona tutto';
	@override String get desmarcarTodosBtn => 'Deseleziona tutto';
	@override String selecionadosContagem({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(qtd,
		zero: 'Nessuna guida selezionata',
		one: '${qtd} selezionata',
		other: '${qtd} selezionate',
	);
	@override String excluirLoteComTamanhoBtn({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(qtd,
		one: 'Elimina ${qtd} guida (libera ${tamanho})',
		other: 'Elimina ${qtd} guide (libera ${tamanho})',
	);
	@override String excluirLoteSemTamanhoBtn({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(qtd,
		one: 'Elimina ${qtd} guida',
		other: 'Elimina ${qtd} guide',
	);
	@override String get excluirLoteDialogoTitulo => 'Eliminare le guide salvate?';
	@override String excluirLoteDialogoPerguntaComTamanho({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(qtd,
		one: 'Vuoi eliminare ${qtd} guida salvata e liberare ${tamanho} sul dispositivo?',
		other: 'Vuoi eliminare ${qtd} guide salvate e liberare ${tamanho} sul dispositivo?',
	);
	@override String excluirLoteDialogoPerguntaSemTamanho({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(qtd,
		one: 'Vuoi eliminare ${qtd} guida salvata dal dispositivo?',
		other: 'Vuoi eliminare ${qtd} guide salvate dal dispositivo?',
	);
	@override String excluirLoteSucessoComTamanhoToast({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(qtd,
		one: '${qtd} guida eliminata (${tamanho} liberati).',
		other: '${qtd} guide eliminate (${tamanho} liberati).',
	);
	@override String excluirLoteSucessoSemTamanhoToast({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(qtd,
		one: '${qtd} guida eliminata.',
		other: '${qtd} guide eliminate.',
	);
	@override String excluirLoteFalhaParcialToast({required Object falhas}) => 'Alcune guide non sono state eliminate (${falhas} con errore).';
	@override String get croquiEmDownloadBloqueado => 'Aggiornamento in corso';
}

// Path: modalidades
class _Translations$modalidades$it extends Translations$modalidades$pt_BR {
	_Translations$modalidades$it._(TranslationsIt root) : this._root = root, super.internal(root);

	final TranslationsIt _root; // ignore: unused_field

	// Translations
	@override String get esportiva => 'Sportiva';
	@override String get esportivas => 'Sportive';
	@override String get esportivasMinusculo => 'vie sportive';
	@override String get movel => 'Trad';
	@override String get moveis => 'Trad';
	@override String get moveisMinusculo => 'vie trad';
	@override String get movelTrad => 'Trad / Protezioni veloci';
	@override String get boulder => 'Boulder';
	@override String get boulders => 'Boulder';
	@override String get bouldersMinusculo => 'boulder';
	@override String get multienfiada => 'Via lunga';
	@override String get multienfiadas => 'Vie lunghe';
	@override String get multiplasEnfiadasMinusculo => 'vie a più tiri';
	@override String get paredao => 'Big Wall / Vie lunghe';
	@override String get highline => 'Highline';
	@override String get highlines => 'Highline';
	@override String get highlinesMinusculo => 'highline';
	@override String get mista => 'Mista';
	@override String get outro => 'Altro';
	@override String get outras => 'Altre';
	@override String get via => 'Via';
	@override String get vias => 'Vie';
	@override String get viasMinusculo => 'vie';
	@override String get escaladaMinusculo => 'salita';
	@override String get escaladasMinusculo => 'salite';
	@override String get setorMinusculo => 'settore';
	@override String get setoresMinusculo => 'settori';
	@override String get setoresCaixaAlta => 'SETTORI';
	@override String deTotal({required Object qtd, required Object total, required Object plural}) => '${qtd} di ${total} ${plural}';
	@override String get estiloAVista => 'A vista';
	@override String get estiloFlash => 'Flash';
	@override String get estiloTrabalhado => 'Lavorato';
	@override String get estiloTentativa => 'Tentativo';
	@override String get estiloGuiado => 'Da primo';
	@override String get estiloTopRope => 'Top Rope';
	@override String get estiloSolo => 'Solo';
	@override String get estiloTentativaSingular => 'tentativo';
	@override String get estiloTentativaPlural => 'tentativi';
	@override String get esportivaMinusculo => 'via sportiva';
	@override String get movelMinusculo => 'via trad';
	@override String get boulderMinusculo => 'boulder';
	@override String get multienfiadaMinusculo => 'via lunga';
	@override String get multienfiadasMinusculo => 'vie lunghe';
	@override String get highlineMinusculo => 'highline';
}

// Path: navegacao
class _Translations$navegacao$it extends Translations$navegacao$pt_BR {
	_Translations$navegacao$it._(TranslationsIt root) : this._root = root, super.internal(root);

	final TranslationsIt _root; // ignore: unused_field

	// Translations
	@override String get inicio => 'HOME';
	@override String get explorar => 'ESPLORA';
	@override String get meusCroquis => 'GUIDE';
	@override String get perfil => 'PROFILO';
	@override String get inicioCurto => 'Home';
	@override String get gps => 'GPS';
	@override String get mapaGlobalTitulo => 'Mappa globale';
	@override String get qrTituloPagina => 'Scansiona QR Code';
	@override String get qrAponteCamera => 'Inquadra con la fotocamera il QR Code\ndel repository';
	@override String get gpsDesligadoUltimaConhecida => 'GPS disattivato; centramento sull\'ultima posizione nota.';
	@override String get gpsAtiveAparelho => 'Attiva il GPS del dispositivo per centrare la mappa sulla tua posizione.';
	@override String get gpsPermissaoNegada => 'Permesso di localizzazione negato.';
	@override String get gpsSinalIndisponivel => 'Impossibile ottenere il segnale GPS al momento.';
}

// Path: perfil
class _Translations$perfil$it extends Translations$perfil$pt_BR {
	_Translations$perfil$it._(TranslationsIt root) : this._root = root, super.internal(root);

	final TranslationsIt _root; // ignore: unused_field

	// Translations
	@override String get escaladorPadrao => 'Arrampicatore';
	@override String get editarBtn => 'Modifica profilo';
	@override String get metricaCadenas => 'CHIUSE';
	@override String get metricaTentativas => 'TENTATIVI';
	@override String get metricaPicos => 'FALESIE';
	@override String get metricaVias => 'VIE';
	@override String get entrarConta => 'Accedi';
	@override String get minhaCaderneta => 'Il mio diario';
	@override String get meusCroquisOffline => 'Le mie guide offline';
	@override String get dadosPrivacidade => 'Dati e privacy';
	@override String get sair => 'Esci';
	@override String get excluirConta => 'Elimina account';
	@override String get idCopiadoToast => 'ID pubblico copiato!';
	@override String get semConexaoExcluir => 'Nessuna connessione a internet. Connettiti per eliminare il tuo account.';
	@override String get erroExcluirConta => 'Impossibile eliminare l\'account al momento.';
	@override String get dialogEditarTitulo => 'Modifica profilo';
	@override String get alterarFoto => 'Cambia foto profilo';
	@override String get tirarFoto => 'Scatta foto';
	@override String get escolherGaleria => 'Scegli dalla galleria';
	@override String get ajustarFotoTitulo => 'Regola foto';
	@override String get ajustarFotoDica => 'Trascina e fai zoom per inquadrare nel cerchio';
	@override String get confirmarFotoBtn => 'Usa foto';
	@override String get nomeAtletaLabel => 'Nome dell\'arrampicatore';
	@override String get privacidadeTitulo => 'Dati e privacy';
	@override String get privacidadeCorpo => 'Il tuo diario è privato. Voti sul grado, commenti e segnalazioni usano solo il tuo ID pubblico, senza esporre dati personali.';
	@override String get idPublicoLabel => 'ID AUTORE PUBBLICO (NANOID)';
	@override String get copiarIdTooltip => 'Copia ID pubblico';
	@override String get sairPergunta => 'Vuoi davvero uscire?';
	@override String get sairCorpo => 'Il tuo diario e la cronologia restano salvati in sicurezza nel tuo account e torneranno al prossimo accesso. I croqui salvati offline rimangono disponibili su questo dispositivo.';
	@override String get completarTitulo => 'Completa profilo';
	@override String get avisoNomePublico => 'Gli altri utenti vedranno questo nome pubblico nei tuoi contributi, commenti e voti.';
	@override String get usarAvatarPadrao => 'Usa l\'avatar predefinito di Aresta';
	@override String get clubeAssociacaoLabel => 'Club o associazione (facoltativo)';
	@override String get clubeOutroLabel => 'Nome del club o associazione';
	@override String get clubePesquisarHint => 'Filtra club o associazione...';
	@override String get nomeObrigatorioErro => 'Inserisci il tuo nome pubblico visualizzato (fino a 50 caratteri).';
	@override String get concluirCadastroBtn => 'Salva e continua';
	@override String get privacidadeZonaPerigo => 'Zona di pericolo';
	@override String get excluirIntroducaoTitulo => 'Richiedi l\'eliminazione dell\'account';
	@override String get excluirIntroducaoCorpo => 'Nulla viene cancellato subito. L\'account resta in pausa per 7 giorni e puoi annullare accedendo di nuovo. Dopo, tutto è eliminato in modo definitivo e ti avvisiamo via e-mail.';
	@override String get excluirOQueSeraApagadoTitulo => 'Cosa verrà eliminato dopo 7 giorni';
	@override String get excluirPerdaEcossistema => 'Account, profilo e foto (Aresta Climb, Fixalog e Editor) — sessioni chiuse subito.';
	@override String get excluirPerdaInteracoes => 'Voti, commenti e segnalazioni nell\'app (nascosti entro 30 min).';
	@override String get excluirPerdaCadernetaVazia => 'Il tuo diario privato nel cloud e su questo dispositivo.';
	@override String excluirPerdaCadernetaComDados({required Object cadenas, required Object tentativas, required Object vias}) => 'Diario privato (${cadenas} salite · ${tentativas} tentativi · ${vias} vie).';
	@override String get excluirOQuePermaneceTitulo => 'Cosa rimane';
	@override String get excluirPermaneceContribuicoes => 'I contributi pubblici su GitHub (ODbL 1.0 / MPL 2.0) restano lì.';
	@override String get excluirPermaneceCroquisOffline => 'Le relazioni offline restano su questo dispositivo.';
	@override String get excluirCheckboxCiencia => 'Comprendo che dopo 7 giorni l\'eliminazione è definitiva.';
	@override String get excluirInstrucaoNome => 'Digita il tuo nome profilo per confermare:';
	@override String get excluirInstrucaoPalavraChave => 'Digita la parola qui sotto per confermare:';
	@override String excluirCampoHint({required Object alvo}) => 'Digita "${alvo}"';
	@override String get excluirBtnDefinitivo => 'Programma eliminazione tra 7 giorni';
	@override String get excluirEmAndamento => 'Programmazione eliminazione account...';
	@override String excluirAgendamentoConfirmado({required Object data}) => 'Eliminazione programmata. Il tuo account verrà eliminato definitivamente a partire dal ${data}.';
	@override String get excluirSemContaAtiva => 'Nessun account autenticato attivo da eliminare.';
	@override String get excluirPerfilNaoEncontrado => 'Profilo pubblico non trovato nel cloud. Completa il profilo o riprova.';
	@override String get carenciaTitulo => 'Eliminazione account programmata';
	@override String carenciaSubtitulo({required Object data}) => 'Il tuo account verrà eliminato definitivamente a partire dal ${data}.';
	@override String get carenciaCorpo => 'Durante i 7 giorni di grazia, i tuoi contributi nell\'app restano nascosti e l\'accesso è bloccato finché non annulli l\'eliminazione o esci dall\'account. Al termine invieremo un\'e-mail di conferma.';
	@override String get carenciaCancelarBtn => 'Annulla eliminazione e torna all\'app';
	@override String get carenciaCancelando => 'Annullamento eliminazione...';
	@override String get carenciaSairBtn => 'Esci dall\'account';
	@override String get carenciaContaJaExcluida => 'Questo account è già stato eliminato definitivamente e non può più essere ripristinato. Esci per continuare a usare l\'app senza account.';
	@override String get carenciaSessaoExpirada => 'La tua sessione è scaduta. Esci e accedi di nuovo per annullare l\'eliminazione.';
	@override String get carenciaSemConexao => 'Nessuna connessione a internet. Connettiti per annullare l\'eliminazione o esci dall\'account.';
	@override String get carenciaErroTecnico => 'Impossibile annullare l\'eliminazione in questo momento. Riprova tra poco.';
	@override String get secaoContaEscaladas => 'ACCOUNT E ARRAMPICATE';
	@override String get secaoAplicativoComunidade => 'APP E COMUNITÀ';
	@override String get conviteLoginSubtitulo => 'Sincronizza il tuo diario nel cloud e partecipa con voti, segnalazioni e commenti.';
}

// Path: pico
class _Translations$pico$it extends Translations$pico$pt_BR {
	_Translations$pico$it._(TranslationsIt root) : this._root = root, super.internal(root);

	final TranslationsIt _root; // ignore: unused_field

	// Translations
	@override String get compartilharTooltip => 'Condividi falesia';
	@override String get excluirGuiaTooltip => 'Elimina guida offline';
	@override String get buscarBoulderTooltip => 'Cerca boulder';
	@override String get buscarViaTooltip => 'Cerca via';
	@override String get cardSetoresTitulo => 'Settori e Salite';
	@override String get cardSetoresSubtitulo => 'Esplora settori, vie e boulder con filtri e mappe interattive';
	@override String get cardExplorarTitulo => 'Esplora il luogo';
	@override String get cardExplorarSubtitulo => 'Avvicinamento, mappe generali, meteo e informazioni utili.';
	@override String get cardRegrasTitulo => 'Regole e raccomandazioni';
	@override String get cardRegrasSubtitulo => 'Norme ecologiche, sicurezza di base, etica e rispetto locale.';
	@override String get cardComunidadeTitulo => 'Comunità';
	@override String get cardComunidadeSubtitulo => 'Canali social, gruppo WhatsApp, sponsor e attività locali.';
	@override String get cardCreditosSubtitulo => 'Scopri gli autori, i collaboratori e i ringraziamenti.';
	@override String get voltarMapaSetor => 'Torna alla mappa del settore';
	@override String croquiPor({required Object autores}) => 'Relazione a cura di ${autores}';
	@override String get infoLocal => 'Informazioni sul luogo';
	@override String get campoNome => 'Nome';
	@override String get campoEstado => 'Stato';
	@override String get maisInfoSecao => 'Altre informazioni';
	@override String get mapasGerais => 'Mappe generali';
	@override String get nenhumElemento => 'Nessun elemento disponibile.';
	@override String get buscarBoulderHint => 'Cerca boulder (es. V4) o settore...';
	@override String get buscarEscaladaHint => 'Cerca salita (es. 7a) o settore...';
	@override String dificuldadePrefixo({required Object grau}) => 'Grado: ${grau}';
	@override String get ultimaAtualizacaoNaoInformada => 'Ultimo aggiornamento: non indicato';
	@override String ultimaAtualizacaoHoje({required Object hora}) => 'Ultimo aggiornamento: oggi alle ${hora}';
	@override String ultimaAtualizacaoOntem({required Object hora}) => 'Ultimo aggiornamento: ieri alle ${hora}';
	@override String ultimaAtualizacaoData({required Object data, required Object hora}) => 'Ultimo aggiornamento: ${data} alle ${hora}';
	@override String get subExplorarTitulo => 'ESPLORA IL LUOGO';
	@override String get subIntroSubtitulo => 'Panoramica generale e introduzione alla falesia.';
	@override String get subSobreLocal => 'Informazioni sulla falesia';
	@override String get subSobreLocalSubtitulo => 'Storia della zona, prime salite pionieristiche e curiosità locali.';
	@override String get subComoChegar => 'Come arrivare';
	@override String get subComoChegarSubtitulo => 'Indicazioni di avvicinamento e navigazione fino alla base della parete.';
	@override String get subAbrirMaps => 'Apri in Google Maps';
	@override String get subAbrirMapsSubtitulo => 'Visualizza la posizione e avvia le indicazioni per la falesia.';
	@override String get subExtrasSubtitulo => 'Informazioni aggiuntive sulla zona.';
	@override String get subComunidadeTitulo => 'COMUNITÀ';
	@override String get subInformacoes => 'Informazioni';
	@override String get subAssociacaoLocal => 'Associazione locale';
	@override String get subParceiros => 'Partner';
	@override String get subComercioLocal => 'Attività locali';
	@override String get subApoieTitulo => 'SOSTIENI LA FALESIA';
	@override String get subDoacaoPix => 'Donazione via Pix';
	@override String subDoacaoPixSubtitulo({required Object chave}) => 'Aiuta ad acquistare spit e catene inox.\nChiave Pix: ${chave}';
	@override String get subPixCopiadoToast => 'Chiave Pix copiata negli appunti!';
	@override String get subProdutos => 'Prodotti della falesia';
	@override String get subPatrocinador => 'Diventa sponsor';
	@override String get subPatrocinadorSubtitulo => 'Associa il tuo marchio in modo etico e sostenibile all\'arrampicata outdoor.';
	@override String get subEnviarInfo => 'Invia informazioni';
	@override String get subEnviarInfoSubtitulo => 'Contribuisci segnalando nuove vie o correzioni alla relazione.';
	@override String get regrasTitulo => 'REGOLE E RACCOMANDAZIONI';
	@override String get regrasVazio => 'Nessuna regola specifica registrata per questa falesia. Segui le normali norme di etica dell\'arrampicata e rispetto ambientale.';
	@override String get gpsEmBreve => 'Funzionalità GPS in arrivo';
	@override String get setorTituloPagina => 'SETTORI E SALITE';
	@override String get setorCompartilharTooltip => 'Condividi settore';
	@override String get setorCompartilharGrupoTooltip => 'Condividi area';
	@override String get setorNenhumSetorDisponivel => 'Nessun settore disponibile.';
	@override String get setorNenhumaViaDisponivel => 'Nessuna via disponibile.';
	@override String get setorNenhumBoulderDisponivel => 'Nessun boulder disponibile.';
	@override String get setorNenhumSetorCadastrado => 'Nessun settore o salita registrato al momento per questa falesia.';
	@override String get setorNenhumSetorFiltrado => 'Nessun settore corrisponde ai filtri selezionati.';
	@override String get setorNenhumaEscaladaFiltrada => 'Nessuna salita corrisponde ai filtri selezionati.';
	@override String get setorVerNoCroqui => 'Vedi sulla relazione';
	@override String setorAbrirCroquiSemantics({required Object nome}) => 'Apri la relazione del settore ${nome}';
	@override String get filtroPadrao => 'PREDEFINITO';
	@override String get filtroPadraoMisto => 'Predefinito';
	@override String get filtroGrau => 'GRADO';
	@override String get filtroGrauMisto => 'Grado';
	@override String get filtroAlfabetico => 'ALFABETICO';
	@override String get filtroLocalizacao => 'Posizione';
	@override String get filtroConquistaAutores => 'Apertura (Autori)';
	@override String get filtroApenasClassicas => 'Solo classiche (★)';
	@override String get filtroClassicas => 'Classiche (★)';
	@override String get filtroModalidadeInativa => 'Disciplina inattiva';
	@override String filtroTodosGrausFaixa({required Object min, required Object max}) => 'Tutti i gradi (da ${min} a ${max})';
	@override String get filtroTodosGraus => 'Tutti i gradi';
	@override String filtroGrauUnico({required Object grau}) => 'Grado: ${grau}';
	@override String filtroGrauFaixa({required Object min, required Object max}) => 'Grado: da ${min} a ${max}';
	@override String get filtroConectorA => 'a';
	@override String get filtroFaixaGrauVias => 'Intervallo di grado (Vie)';
	@override String get filtroFaixaGrauBoulders => 'Intervallo di grado (Boulder)';
	@override String get filtroFaixaGrau => 'Intervallo di grado';
	@override String get filtroAddSetorOuGrupo => 'Aggiungi settore o area...';
	@override String get filtroAddSetor => 'Aggiungi settore...';
	@override String get filtroTodosSetoresGruposAdd => 'Tutti i settori e le aree aggiunti';
	@override String get filtroTodosSetoresAdd => 'Tutti i settori aggiunti';
	@override String get filtroNenhumLocalAtual => 'Nessun luogo nei filtri attuali';
	@override String get filtroNenhumSetorAtual => 'Nessun settore nei filtri attuali';
	@override String get filtroAddConquistador => 'Aggiungi apritore / chiodatore...';
	@override String get filtroTodosConquistadoresAdd => 'Tutti gli apritori aggiunti';
	@override String get filtroNenhumConquistadorAtual => 'Nessun apritore nei filtri attuali';
	@override String croquiMapasInterativosContagem({required Object n}) => 'Relazioni interattive (${n})';
	@override String get croquiAbrirMapaInterativo => 'Apri relazione interattiva';
	@override String get croquiTituloPagina => 'Relazione interattiva';
	@override String get croquiMaisInfo => 'Più info';
	@override String get croquiVerMapas => 'Vedi mappe';
	@override String get croquiIrParaSetor => 'Vai al settore';
	@override String get croquiIrParaGrupo => 'Vai all\'area';
	@override String get croquiCentralizarTooltip => 'Centra immagine';
	@override String croquiPaginacaoDe({required Object atual, required Object total}) => '${atual} di ${total}';
	@override String get filtroSecaoFiltros => 'FILTRI';
	@override String get filtroModalidadesTitulo => 'Discipline';
	@override String get setorNenhumaEscaladaFiltrosAtuais => 'Nessuna salita trovata con i filtri attivi.';
	@override String filtrosAtivos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n,
		one: '1 attivo',
		other: '${n} attivi',
	);
}

// Path: sistema
class _Translations$sistema$it extends Translations$sistema$pt_BR {
	_Translations$sistema$it._(TranslationsIt root) : this._root = root, super.internal(root);

	final TranslationsIt _root; // ignore: unused_field

	// Translations
	@override String get modoExperimentalAtivo => 'MODALITÀ SPERIMENTALE ATTIVA';
	@override String get sair => 'ESCI';
	@override String get sessaoPreviaEncerradaTitulo => 'Sessione di anteprima terminata';
	@override String get sessaoPreviaEncerradaCorpo => 'La connessione con l\'Editor Desktop è terminata. Poiché la modalità anteprima è temporanea, abbiamo ripristinato automaticamente il catalogo ufficiale di Aresta Climb per permetterti di continuare a navigare.';
	@override String get faseBetaTitulo => 'Fase Beta aperta';
	@override String get faseBetaIntro => 'Aresta Climb è un\'iniziativa indipendente in sviluppo attivo insieme alla comunità di arrampicatori.';
	@override String get faseBetaItem1Titulo => 'Nuovi settori e guide in continuo aggiornamento';
	@override String get faseBetaItem1Corpo => 'Il nostro database di vie, boulder, relazioni e mappe si amplia e si aggiorna frequentemente.';
	@override String get faseBetaItem2Titulo => 'Funzionalità in costante evoluzione';
	@override String get faseBetaItem2Corpo => 'Filtri avanzati, strumenti di navigazione 3D e miglioramenti delle prestazioni sono in arrivo.';
	@override String get faseBetaItem3Titulo => 'Costruito con la comunità';
	@override String get faseBetaItem3Corpo => 'La tua esperienza sulla roccia è fondamentale per perfezionare i dettagli e dare priorità a ciò che conta.';
	@override String get instagramOficial => 'Instagram ufficiale';
	@override String get comunidadeWhatsapp => 'Comunità su WhatsApp';
	@override String get enviarSugestao => 'Invia suggerimento';
	@override String rodapeVersaoBeta({required Object versao}) => 'Aresta Climb v${versao} (Beta aperta)';
	@override String get atualizeParaBaixar => 'Aggiorna Aresta per riprendere a scaricare e sincronizzare le guide.';
	@override String get atualizacaoRecomendada => 'Aggiornamento consigliato: è disponibile una nuova versione.';
	@override String get atualizar => 'AGGIORNA';
	@override String get atualizacaoNecessaria => 'AGGIORNAMENTO\nNECESSARIO';
	@override String get versaoAntigaCorpo => 'La tua versione di Aresta è troppo vecchia e non è più supportata. Per continuare a usare l\'app ed esplorare le guide, aggiornala dallo store.';
	@override String get atualizarAgora => 'AGGIORNA ORA';
	@override String previaFalhaConectar({required Object codigo}) => 'Impossibile connettersi alla sessione di anteprima "${codigo}".';
	@override String deepLinkNaoEncontrado({required Object uid}) => 'Impossibile trovare la via o il settore corrispondente al codice "${uid}". Controlla la connessione a internet o scarica prima la falesia.';
	@override String get migracaoVerificando => 'Verifica della connessione a internet...';
	@override String get migracaoBaixando => 'Download del nuovo catalogo di guide...';
	@override String get migracaoErro => 'Impossibile aggiornare il database. Controlla la connessione a internet.';
	@override String get migracaoTitulo => 'AGGIORNAMENTO DEL DATABASE';
	@override String get migracaoCorpo => 'Questa nuova versione dell\'app include aggiornamenti strutturali al catalogo delle guide e richiede una singola sincronizzazione online.';
	@override String get migracaoTentarNovamente => 'Riprova';
	@override String get confirmarPreviaTitulo => 'Attivare la modalità sperimentale?';
	@override String confirmarPreviaCorpo({required Object alvo}) => 'Stai per connettere l’app alla sessione o al server sperimentale "${alvo}". Vuoi continuare?';
}

// Path: traducao_croqui
class _Translations$traducao_croqui$it extends Translations$traducao_croqui$pt_BR {
	_Translations$traducao_croqui$it._(TranslationsIt root) : this._root = root, super.internal(root);

	final TranslationsIt _root; // ignore: unused_field

	// Translations
	@override String get traduzidoPorIa => 'Tradotto da IA';
	@override String get traducaoDesatualizada => 'La traduzione potrebbe non essere aggiornata';
	@override String get verOriginal => 'Vedi originale';
	@override String get verTraducao => 'Vedi traduzione';
	@override String originalEm({required Object idioma}) => 'Originale (${idioma})';
	@override String get seloIaComAcao => 'Tradotto da IA · Vedi originale';
	@override String get seloDesatualizadaComAcao => 'La traduzione potrebbe non essere aggiornata · Vedi originale';
	@override String seloExibindoOriginalComAcao({required Object idioma}) => 'Originale (${idioma}) · Vedi traduzione';
}

// Path: via
class _Translations$via$it extends Translations$via$pt_BR {
	_Translations$via$it._(TranslationsIt root) : this._root = root, super.internal(root);

	final TranslationsIt _root; // ignore: unused_field

	// Translations
	@override String get classica => 'CLASSICA';
	@override String get grauMaximo => 'GRADO MASSIMO';
	@override String get grauOficial => 'GRADO UFFICIALE';
	@override String get consensoComunidade => 'CONSENSO DELLA COMUNITÀ';
	@override String get semVotos => 'Nessun voto';
	@override String nAvaliacoes({required Object n}) => '${n} valutazioni';
	@override String distribuicaoVotos({required Object n}) => 'DISTRIBUZIONE DEI VOTI (${n})';
	@override String get grauJustoCurto => 'Giusto';
	@override String get grauJustoZero => 'Grado giusto (0)';
	@override String grauJustoComNota({required Object grau}) => 'Giusto (${grau})';
	@override String get registreParaAvaliar => 'Registra la tua salita per valutare';
	@override String confirmamGrauPct({required Object pct}) => 'Il ${pct}% conferma il grado';
	@override String sugeremGrauPct({required Object pct, required Object sinal}) => 'Il ${pct}% suggerisce ${sinal}';
	@override String linhaNumero({required Object n}) => 'Linea #${n}';
	@override String get verNoCroquiInterativo => 'VEDI SULLA RELAZIONE INTERATTIVA';
	@override String get compartilharTooltip => 'Condividi salita';
	@override String get reportarAlertaTooltip => 'Segnala un pericolo';
	@override String get alertaRegistradoToast => 'Avviso di sicurezza registrato!';
	@override String get comentarioAtualizadoToast => 'Commento aggiornato!';
	@override String get comentarioExcluidoToast => 'Commento eliminato.';
	@override String ancoragemPrefixo({required Object tipo}) => 'Sosta: ${tipo}';
	@override String enfiadasContagem({required Object n}) => 'TIRI (${n})';
	@override String protecoesAbrev({required Object n}) => '${n} prot.';
	@override String movelPrefixo({required Object equip}) => 'Trad: ${equip}';
	@override String get historicoConquista => 'STORIA E APERTURA';
	@override String get conquistadores => 'APRITORI / CHIODATORI';
	@override String get abertura => 'APERTURA';
	@override String get manutencao => 'RICHIODATURA / MANUTENZIONE';
	@override String apoieManutencaoPix({required Object chave}) => 'Sostieni la manutenzione (Copia Pix: ${chave})';
	@override String get pixManutencaoCopiadoToast => 'Chiave Pix copiata negli appunti!';
	@override String videosBetasContagem({required Object n}) => 'VIDEO E BETA (${n})';
	@override String betasComunidadeContagem({required Object n}) => 'BETA DELLA COMUNITÀ (${n})';
	@override String get editarComentarioTooltip => 'Modifica commento';
	@override String get excluirComentarioTooltip => 'Elimina commento';
	@override String get editarComentarioTitulo => 'Modifica commento';
	@override String get editarComentarioSubtitulo => 'Aggiorna la tua nota pubblica o beta su questa via.';
	@override String get excluirComentarioTitulo => 'Eliminare il commento?';
	@override String get excluirComentarioCorpo => 'Il tuo commento pubblico verrà rimosso definitivamente da questa via.';
	@override String get projeto => 'Progetto';
	@override String mediaPrefixo({required Object media}) => 'Media ${media}';
	@override String artificialLivre({required Object art, required Object livre}) => 'Artificiale ${art} (${livre} in libera)';
	@override String artificialPuro({required Object art}) => 'Artificiale ${art}';
	@override String get guiaOficialConquistador => 'Guida ufficiale / Apritore';
	@override String get specExtensao => 'LUNGHEZZA';
	@override String get specParede => 'INCLINAZIONE';
	@override String get specExposicao => 'ESPOSIZIONE';
	@override String get specEnfiadas => 'TIRI';
	@override String get specComprimento => 'LUNGHEZZA TOTALE';
	@override String get specMaiorEnfiada => 'TIRO PIÙ LUNGO';
	@override String get specDuracao => 'DURATA';
	@override String get specTipo => 'STILE';
	@override String get specDistancia => 'DISTANZA';
	@override String get specAltura => 'ALTEZZA';
	@override String get specProtecoes => 'PROTEZIONI';
	@override String get secaoDescricao => 'Descrizione';
	@override String get secaoPecasMoveis => 'Protezioni veloci';
	@override String get secaoRackEquipamento => 'Materiale e attrezzatura';
	@override String get secaoDescricaoAcesso => 'Descrizione dell\'avvicinamento';
	@override String get secaoDescricaoAncoragem => 'Descrizione della sosta';
	@override String enfiadaNumero({required Object n}) => 'Tiro ${n}';
	@override String betaEmOrigem({required Object origem}) => 'Beta su ${origem}';
	@override String get assistirVideoBeta => 'Guarda video beta';
	@override String get video => 'Video';
	@override String get consensoEmFormacao => 'In formazione';
	@override String minimoVotosConsenso({required Object minimo, required Object atual}) => 'Minimo ${minimo} voti (${atual}/${minimo})';
}

// Path: comunidade.timeResumos
class _Translations$comunidade$timeResumos$it extends Translations$comunidade$timeResumos$pt_BR {
	_Translations$comunidade$timeResumos$it._(TranslationsIt root) : this._root = root, super.internal(root);

	final TranslationsIt _root; // ignore: unused_field

	// Translations
	@override String get eduardo => 'Ha sviluppato l\'esperienza dell\'app Aresta — inclusi il globo interattivo 3D/2D e le mappe offline, la navigazione di falesie, settori e relazioni, il profilo e il diario dell\'arrampicatore, gli avvisi di sicurezza della comunità, il supporto multilingue e i livelli meteo e incendi.';
	@override String get evandro => 'Ha guidato il marketing, la comunicazione e la crescita di Aresta — gestendo Instagram e LinkedIn del progetto, creando la landing page arestaclimb.com, documentando la direzione di prodotto e i profili degli arrampicatori e redigendo lo studio Aresta Intelligence sui tipi di utenti e prospettive future.';
	@override String get lorena => 'Ha dato forma all\'identità visiva e al design dell\'interfaccia di Aresta — definendo la palette di colori, creando il prototipo che ha stabilito l\'aspetto attuale dell\'app, guidando una seconda fase di prototipazione per l\'usabilità e contribuendo con suggerimenti di design costanti in tutta l\'app.';
	@override String get renato => 'Ha progettato l\'architettura tecnica end-to-end dell\'ecosistema Aresta — sviluppando il motore di sincronizzazione offline-first, i contratti dati e le API, i servizi backend, l\'editor di relazioni desktop e web e le pipeline automatizzate del catalogo di arrampicata e CI.';
}

/// The flat map containing all translations for locale <it>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on TranslationsIt {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'alerta.prefixoSemantics' => ({required Object rotulo}) => 'Avviso: ${rotulo}',
			'alerta.faunaTitulo' => 'Fauna',
			'alerta.faunaDesc' => 'Api, vespe, serpenti, uccelli in nidificazione o altri animali sulla via.',
			'alerta.rochaInstavelTitulo' => 'Roccia o presa instabile',
			'alerta.rochaInstavelDesc' => 'Blocco instabile, lama pericolosa o presa sul punto di rompersi.',
			'alerta.protecaoPrecariaTitulo' => 'Protezione precaria',
			'alerta.protecaoPrecariaDesc' => 'Piastrina lenta, corrosione grave o sosta danneggiata.',
			'alerta.exposicaoTitulo' => 'Esposizione E4+',
			'alerta.exposicaoDesc' => 'Tratto molto esposto (E4+), rischio di caduta a terra o protezioni distanziate.',
			'alerta.criadoPorVoce' => 'SEGNALATO DA TE',
			'alerta.confirmadoMaisUm' => 'CONFERMATO (+1)',
			'alerta.reportadoPorEm' => ({required Object autor, required Object data, required Object n}) => 'Segnalato da ${autor} il ${data} • confermato ${n}x',
			'alerta.entreParaConfirmar' => 'Accedi al tuo account nella scheda Profilo per confermare o aggiornare questo avviso.',
			'alerta.aindaEstaLa' => 'È ancora presente?',
			'alerta.naoJaResolveu' => 'No, è stato risolto',
			'alerta.reportadoPorVoceCheck' => '✓ Segnalato da te',
			'alerta.confirmadoPorVoceCheck' => '✓ Confermato da te',
			'alerta.simAindaEstaLa' => 'Sì, è ancora lì',
			'alerta.editarBtn' => 'Modifica avviso',
			'alerta.excluirBtn' => 'Elimina avviso',
			'alerta.resolvidoToast' => 'Avviso contrassegnato come risolto.',
			'alerta.resolvidoNaViaToast' => ({required Object nome}) => 'Avviso su ${nome} contrassegnato come risolto.',
			'alerta.atualizadoToast' => 'Avviso aggiornato!',
			'alerta.falhaAtualizarToast' => 'Impossibile aggiornare questo avviso.',
			'alerta.excluidoToast' => 'Avviso eliminato.',
			'alerta.editarModalTitulo' => 'Modifica avviso sulla via',
			'alerta.reportarModalTitulo' => 'Segnala pericolo sulla via',
			'alerta.editarModalSub' => 'Aggiorna la categoria o il dettaglio di questo avviso di sicurezza.',
			'alerta.reportarModalSub' => 'Avvisa gli altri arrampicatori di pericoli immediati su questa linea.',
			'alerta.detalheLabel' => 'Nota rapida (facoltativa)',
			'alerta.detalheHint' => 'Es. Alveare vicino al 3° spit',
			'alerta.enviarBtn' => 'Invia avviso',
			'alerta.excluirModalTitulo' => 'Eliminare l\'avviso?',
			'alerta.excluirModalCorpo' => 'Questo avviso di sicurezza verrà rimosso definitivamente dalla via.',
			'alerta.resolvidoStatus' => 'Risolto',
			'alerta.marcarResolvido' => 'Segna come risolto',
			'alerta.ativoConfirmacoes' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n, one: 'Attivo • 1 conferma', other: 'Attivo • ${n} conferme', ), 
			'auth.entrarTitulo' => 'Accedi al tuo account',
			'auth.entrarSubtitulo' => 'Accedi senza password con il tuo account social o con un codice di 6 cifre inviato via e-mail per sincronizzare il tuo diario.',
			'auth.continuarGoogle' => 'Continua con Google',
			'auth.continuarApple' => 'Continua con Apple',
			'auth.continuarEmail' => 'Continua con e-mail',
			'auth.voltarOpcoesLogin' => 'Altre opzioni di accesso',
			'auth.emailLabel' => 'E-mail',
			'auth.aguardeSegundos' => ({required Object s}) => 'Attendi ${s}s',
			'auth.receberCodigoEmail' => 'Ricevi codice via e-mail',
			'auth.codigo6DigitosLabel' => 'Codice di accesso',
			'auth.confirmarCodigo' => 'Verifica codice',
			'auth.reenviarComSegundos' => ({required Object s}) => 'Invia di nuovo (${s}s)',
			'auth.reenviarCodigo' => 'Invia di nuovo il codice',
			'auth.usarOutroEmail' => 'Usa un\'altra e-mail',
			'auth.limiteTemporario' => ({required Object s}) => 'Limite temporaneo raggiunto. Attendi ${s}s prima di richiedere un altro codice.',
			'auth.codigoEnviadoPara' => ({required Object email}) => 'Abbiamo inviato un codice di accesso a ${email}. Controlla la posta in arrivo e lo spam.',
			'auth.erroEnviarCodigo' => 'Impossibile inviare il codice di accesso. Riprova.',
			'auth.erroValidarCodigo' => 'Impossibile verificare il codice di accesso. Riprova.',
			'auth.erroGoogle' => 'Impossibile accedere con Google. Riprova.',
			'auth.semContaGoogleDispositivo' => 'Nessun account Google trovato su questo dispositivo. Aggiungi un account Google nelle impostazioni del dispositivo o accedi con un codice via e-mail.',
			'auth.erroApple' => 'Impossibile accedere con Apple. Riprova.',
			'auth.semConexao' => 'Nessuna connessione a internet. Controlla il segnale e riprova.',
			'auth.srvChaveInvalida' => 'Chiave di accesso del server non valida. Riprova.',
			'auth.srvCodigoExpirado' => 'Il codice di accesso è scaduto o non è valido.',
			'auth.srvEmailInvalido' => 'Inserisci un indirizzo e-mail valido.',
			'auth.srvProvedorDesabilitado' => 'Il provider di autenticazione non è abilitato sul server.',
			'auth.srvCredencialInvalida' => 'Impossibile verificare le credenziali native sul server.',
			'auth.srvLimiteEnvio' => 'Limite di invio codici raggiunto. Attendi qualche istante e riprova.',
			'auth.srvSessaoExpirada' => 'La tua sessione è scaduta. Accedi di nuovo.',
			'auth.srvContaSuspensa' => 'Questo account è stato sospeso o disattivato.',
			'auth.srvCancelado' => 'Autenticazione annullata dall\'arrampicatore.',
			'auth.validacaoCodigo6Digitos' => 'Inserisci il codice numerico da 6 a 8 cifre inviato via e-mail.',
			'auth.servicoIndisponivel' => 'Servizio di autenticazione momentaneamente non disponibile.',
			'auth.srvCooldownApos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n, one: 'Per motivi di sicurezza, puoi richiedere un nuovo codice dopo 1 secondo.', other: 'Per motivi di sicurezza, puoi richiedere un nuovo codice dopo ${n} secondi.', ), 
			'auth.srvCooldownCada' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n, one: 'Per motivi di sicurezza, puoi richiedere un nuovo codice ogni 1 secondo.', other: 'Per motivi di sicurezza, puoi richiedere un nuovo codice ogni ${n} secondi.', ), 
			'caderneta.estatClimaTituloPagina' => 'FONTI E VALIDAZIONE METEO',
			'caderneta.estatClimaSubtituloHeroi' => 'La precisione del livello meteo e incendi è in fase di validazione rispetto a stazioni meteorologiche (INMET) e pluviometri (CEMADEN). Pubblicheremo un tasso di affidabilità solo quando potrà essere riprodotto dai dati.',
			'caderneta.estatClimaSecaoFontesTitulo' => 'FONTI SPECIFICHE UTILIZZATE',
			'caderneta.estatClimaGrupoFontesMeteo' => '4 FONTI METEOROLOGICHE, PLUVIOMETRI, RADAR E INCENDI',
			'caderneta.estatClimaGrupoFontesNasa' => '3 RISORSE PUBBLICHE DELLE MISSIONI NASA',
			'caderneta.estatClimaFonteRainViewerDesc' => 'Mosaico prioritario di radar Doppler terrestri (z=7, ~1,1 km/px) e maschera ufficiale di copertura per individuare vere celle convettive di pioggia.',
			'caderneta.estatClimaFonteCemadenDesc' => 'Rete nazionale brasiliana di pluviometri automatici a bascula al suolo con letture fisiche ogni 10 minuti, capace di rilevare anche piogge basse sotto il fascio radar.',
			'caderneta.estatClimaFonteInpeDesc' => 'Programma BDQueimadas dell\'INPE per il monitoraggio satellitare quotidiano dei focolai di calore nei biomi brasiliani.',
			'caderneta.estatClimaFonteFirmsDesc' => 'Sensori termici orbitali VIIRS (375 m) e MODIS (1 km) a bordo delle missioni Suomi NPP, NOAA-20 e Aqua/Terra.',
			'caderneta.estatClimaFonteSrtmDesc' => 'Shuttle Radar Topography Mission (30 m pre-elaborato offline + Supabase) per altimetria reale, ombreggiatura dei rilievi e curve di livello.',
			'caderneta.estatClimaFonteBlueMarbleDesc' => 'Mosaico orbitale terrestre Blue Marble Next Generation della NASA impiegato per la texture satellitare del globo.',
			'caderneta.estatClimaAvisoFinal' => 'I microclimi di parete, le infiltrazioni nelle fessure, l\'esposizione al sole e il vento locale influenzano l\'asciugatura reale della roccia. Valuta sempre le condizioni di persona.',
			'caderneta.tituloPagina' => 'IL MIO DIARIO',
			'caderneta.ascensaoAtualizadaToast' => 'Salita aggiornata nel diario!',
			'caderneta.viaIndisponivelOffline' => 'Via non disponibile offline al momento.',
			'caderneta.totalCadenas' => 'Totale salite chiuse',
			'caderneta.taxaAVistaFlash' => 'Percentuale A vista/Flash',
			'caderneta.maiorGrauVias' => 'Grado massimo (Vie)',
			'caderneta.maiorGrauBoulders' => 'Grado massimo (Boulder)',
			'caderneta.piramideTitulo' => 'Piramide dei gradi',
			'caderneta.nenhumaAscensaoModalidade' => 'Nessuna salita registrata in questa disciplina.',
			'caderneta.historicoContagem' => ({required Object n}) => 'Cronologia salite (${n})',
			'caderneta.meusAlertasContagem' => ({required Object n}) => 'I miei avvisi sulla roccia (${n})',
			'caderneta.nenhumaAscensaoAinda' => 'Nessuna salita registrata finora',
			'caderneta.nenhumaAscensaoSub' => 'Le salite registrate nelle pagine delle vie appariranno qui.',
			'caderneta.editarAscensaoTooltip' => 'Modifica salita',
			'caderneta.excluirAscensaoTooltip' => 'Elimina salita',
			'caderneta.excluirAscensaoTitulo' => 'Eliminare la salita?',
			'caderneta.excluirAscensaoCorpo' => 'Questa azione rimuoverà definitivamente questa salita dal tuo diario.',
			'caderneta.estiloEsportivoLabel' => 'Stile di salita',
			'caderneta.tentativasPegasLabel' => 'Tentativi',
			'caderneta.dataAscensaoLabel' => 'Data della salita',
			'caderneta.notasPrivadasLabel' => 'Note private (Crux / Beta)',
			'caderneta.notasPrivadasHint' => 'Es. Tallonaggio sinistro al crux del 3° spit, portare un rinvio lungo...',
			'caderneta.cadenaSalvaToast' => 'Salita salvata nel diario!',
			'caderneta.tentativaSalvaToast' => 'Tentativo salvato nel diario!',
			'caderneta.contribuicaoPublica' => 'CONTRIBUTO PUBBLICO',
			'caderneta.percepcaoGrau' => 'Come hai percepito il grado della linea?',
			'caderneta.betaOpcionalLabel' => 'Beta per la comunità (facoltativo)',
			'caderneta.betaOpcionalHint' => 'Es. Allunga il 3° rinvio; buona sequenza a sinistra nel crux.',
			'caderneta.conecteParaContribuir' => 'Accedi al tuo account nella scheda Profilo per condividere voti sul grado e beta pubblici nella guida comunitaria.',
			'caderneta.editarModalTitulo' => 'Modifica salita',
			'caderneta.registrarModalTitulo' => 'Registra salita',
			'caderneta.salvarEContribuir' => 'Salva salita e contribuisci',
			'caderneta.salvarNaCaderneta' => 'Salva nel diario',
			'caderneta.encadenadaEm' => ({required Object data, required Object estilo}) => 'Chiusa il ${data} (${estilo})',
			'caderneta.tentativaEm' => ({required Object data}) => 'Tentativo il ${data}',
			'caderneta.novaAscensaoBtn' => 'Nuova salita / tentativo',
			'caderneta.registrarCadenaBtn' => 'Registra salita / tentativo',
			'caderneta.verNaCaderneta' => 'Vedi nel diario',
			'caderneta.votoGrauSomenteCadena' => 'Registra una salita chiusa (A vista, Flash o Lavorato) per votare la difficoltà della via.',
			'clima.seco' => 'Asciutto',
			'clima.possivelmenteUmido' => 'Possibilmente umido',
			'clima.rochaSecaSemChuva' => 'Probabilmente asciutto · Nessuna pioggia recente (4 giorni)',
			'clima.chuvaProximaHoje' => ({required Object data}) => 'pioggia nei dintorni oggi (${data})',
			'clima.notaJanelaQuatroDias' => 'Finestra prudenziale di 4 giorni azzerata a ogni pioggia nella zona. Verifica sempre le condizioni della roccia sul posto.',
			'clima.notaEstimativaSatelite' => 'Basato su pluviometro e radar — le infiltrazioni locali possono variare.',
			'clima.semMedicao' => 'Nessuna misurazione',
			'clima.notaSemMedicao' => 'Nessun pluviometro o radar ha rilevato pioggia in questa falesia. Controlla la roccia sul posto.',
			'clima.historicoTitulo' => 'Pioggia misurata negli ultimi 14 giorni',
			'clima.historicoTotal' => ({required Object mm, required Object medidos, required Object dias}) => '${mm} mm in ${medidos} di ${dias} giorni misurati',
			'clima.historicoMaiorDia' => ({required Object mm, required Object data}) => 'Giorno più piovoso: ${mm} mm (${data})',
			'clima.historicoFonte' => ({required Object estacao, required Object km}) => 'Pluviometro CEMADEN • ${estacao} • ${km} km',
			'clima.historicoSemPluviometro' => 'Nessun pluviometro nelle vicinanze — storico non disponibile per questa falesia',
			'clima.historicoEmFormacao' => ({required Object data}) => 'Storico in raccolta dal ${data}',
			'clima.historicoAindaIndisponivel' => 'Lo storico delle piogge misurate non è ancora disponibile per questa falesia.',
			'clima.historicoAtualizadoEm' => ({required Object data}) => 'Aggiornato il ${data}',
			'clima.historicoDiaSemMedicao' => 'Giorni tratteggiati: nessuna misurazione',
			'clima.chuva24h' => ({required Object mm}) => 'Ultime 24 h: ${mm} mm',
			'clima.historicoResumoCompacto' => ({required Object mm}) => '${mm} mm misurati in 14 giorni',
			'clima.chuvaFraca' => 'Pioggia debole',
			'clima.chuvaModerada' => 'Pioggia moderata',
			'clima.chuvaForte' => 'Pioggia forte',
			'clima.tempestadeSevera' => 'Temporale intenso',
			'clima.focoIsolado' => 'Anomalia termica isolata',
			'clima.focoQueimada' => 'Focolaio d\'incendio',
			'clima.incendioAtivo' => 'Incendio attivo',
			'clima.incendioSevero' => 'Incendio grave',
			'clima.contagemDias' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n, one: '1 giorno', other: '${n} giorni', ), 
			'clima.chuvaProximaDias' => ({required num n, required Object data}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n, one: 'pioggia nei dintorni 1 giorno fa (${data})', other: 'pioggia nei dintorni ${n} giorni fa (${data})', ), 
			'compartilhamento.confiraPico' => ({required Object pico, required Object loc, required Object url}) => 'Scopri la guida di ${pico}${loc} su Aresta:\n${url}',
			'compartilhamento.confiraGrupo' => ({required Object grupo, required Object pico, required Object url}) => 'Scopri ${grupo} a ${pico} su Aresta:\n${url}',
			'compartilhamento.confiraSetor' => ({required Object setor, required Object pico, required Object url}) => 'Scopri ${setor} a ${pico} su Aresta:\n${url}',
			'compartilhamento.confiraEscalada' => ({required Object via, required Object grau, required Object setor, required Object pico, required Object url}) => 'Scopri ${via}${grau}${setor} a ${pico} su Aresta:\n${url}',
			'compartilhamento.modalTitulo' => 'Condividi',
			'compartilhamento.modalSubtitulo' => 'Scegli tra una card visiva per le Stories o un link cliccabile',
			'compartilhamento.btnImagemStories' => 'Condividi immagine (Stories)',
			'compartilhamento.btnLinkRapido' => 'Condividi link (WhatsApp)',
			'compartilhamento.linkCopiadoParaStoriesToast' => 'Link copiato! Incollalo nell\'adesivo Link delle Stories se vuoi.',
			'compartilhamento.acaoToastCaderneta' => 'Condividi',
			'compartilhamento.seloAscensaoTooltip' => 'Condividi salita',
			'compartilhamento.cardTipoPico' => 'FALESIA DI ARRAMPICATA',
			'compartilhamento.cardTipoGrupo' => 'GRUPPO DI SETTORI',
			'compartilhamento.cardTipoSetor' => 'SETTORE DI ARRAMPICATA',
			'compartilhamento.cardFaixaGraus' => ({required Object faixa}) => 'Gradi ${faixa}',
			'compartilhamento.cardContagemSetores' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n, one: '1 settore', other: '${n} settori', ), 
			'compartilhamento.cardContagemEscaladas' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n, one: '1 salita', other: '${n} salite', ), 
			'comum.seletorIdiomaTitulo' => 'LINGUA DELL\'APP',
			'comum.seletorIdiomaSubtitulo' => 'Scegli la lingua visualizzata in tutte le schermate di Aresta Climb.',
			'comum.seletorIdiomaTooltip' => 'Cambia lingua dell\'app',
			'comum.voltar' => 'Indietro',
			'comum.segureParaInicio' => 'Tieni premuto per tornare alla Home',
			'comum.fechar' => 'Chiudi',
			'comum.cancelar' => 'Annulla',
			'comum.cancelarCaixaAlta' => 'ANNULLA',
			'comum.salvar' => 'Salva',
			'comum.salvarAlteracoes' => 'Salva modifiche',
			'comum.excluir' => 'Elimina',
			'comum.excluirCaixaAlta' => 'ELIMINA',
			'comum.entendi' => 'HO CAPITO',
			'comum.tentarNovamente' => 'Riprova',
			'comum.desfazer' => 'Annulla',
			'comum.limpar' => 'Pulisci',
			'comum.aplicar' => 'Applica',
			'comum.semNome' => 'Senza nome',
			'comum.semNomeCaixaAlta' => 'SENZA NOME',
			'comum.localDesconhecido' => 'LUOGO SCONOSCIUTO',
			'comum.pico' => 'Falesia',
			'comum.setor' => 'Settore',
			'comum.grupo' => 'Area',
			'comum.offline' => 'Offline',
			'comum.salvoOffline' => 'Salvato offline',
			'comum.salvoOfflineCaixaAlta' => 'SALVATO OFFLINE',
			'comum.catalogo' => 'Catalogo',
			'comum.abrindo' => ({required Object titulo}) => 'Apertura di ${titulo}...',
			'comum.baixando' => ({required Object nome}) => 'Download di ${nome}...',
			'comum.baixadoSucesso' => ({required Object nome}) => '${nome} scaricato',
			'comum.salvoOfflineToast' => ({required Object nome}) => '${nome} salvato offline!',
			'comum.falhaBaixar' => ({required Object nome}) => 'Impossibile scaricare ${nome}',
			'comum.semConexao' => 'Nessuna connessione a internet.',
			'comum.erroAbrirLink' => 'Impossibile aprire il link.',
			'comum.linkCopiado' => 'Link copiato!',
			'comum.abrirLink' => 'APRI LINK',
			'comum.acessar' => 'APRI ',
			'comum.verificandoAtualizacoes' => 'Controllo aggiornamenti...',
			'comum.erroVerificarAtualizacoes' => 'Errore durante il controllo degli aggiornamenti. Riprova più tardi.',
			'comum.concluidoComFalhas' => ({required Object falhas}) => 'Completato con errori: ${falhas}',
			'comum.catalogoAtualizadoSucesso' => 'Catalogo aggiornato con successo!',
			'comum.catalogoJaAtualizado' => 'Il catalogo è già aggiornato.',
			'comum.nenhumCroquiPrecisavaAtualizar' => 'Nessuna guida necessitava di aggiornamenti.',
			'comum.croquisAtualizados' => 'Le guide sono state aggiornate!',
			'comum.sincronizandoServing' => 'Sincronizzazione con il serving...',
			'comum.semConexaoServing' => 'Nessuna connessione con il serving.',
			'comum.erroSincronizarServing' => 'Errore durante la sincronizzazione con il serving. Riprova più tardi.',
			'comum.sincronizadoComFalhas' => ({required Object falhas}) => 'Sincronizzato con errori su: ${falhas}',
			'comum.catalogoAtualizadoServing' => 'Catalogo aggiornato dal serving!',
			'comum.catalogoJaRecenteServing' => 'Il catalogo è già alla versione più recente del serving.',
			'comum.versaoDesatualizadaToast' => 'La tua versione di Aresta non è aggiornata. Aggiornala per continuare a scaricare guide.',
			'comum.guiaAtualizadoToast' => ({required Object nome}) => 'La guida di ${nome} è stata aggiornata!',
			'comum.erroSincronizarDadosToast' => 'Errore durante la sincronizzazione dei dati. Riprova più tardi.',
			'comum.croquisBaixadosAtualizadosToast' => 'Le tue guide scaricate sono state aggiornate!',
			'comum.atualizadoAgora' => 'aggiornato ora',
			'comum.enviarFeedbackTooltip' => 'Invia feedback / segnala bug',
			'comum.feedbackIndisponivelDev' => 'L\'invio di feedback non è disponibile in questo ambiente di sviluppo.',
			'comum.sincronizarServingTooltip' => 'Sincronizza con il serving',
			'comum.buscarPicosHint' => 'Cerca falesie per scalare...',
			'comum.mapaGeral' => 'Mappa generale',
			'comum.fecharCaixaAlta' => 'CHIUDI',
			'comum.notifBaixandoPct' => ({required Object pct}) => 'Download in corso... ${pct}%',
			'comum.notifCroquiSalvoOffline' => '✓ Guida salvata per l\'uso offline.',
			'comum.notifFalhaBaixarCroqui' => 'Impossibile scaricare la guida. Controlla la connessione.',
			'comum.aplicarResultados' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n, one: 'Applica (1 risultato)', other: 'Applica (${n} risultati)', ), 
			'comum.atualizadoHaAnos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n, one: 'aggiornato 1 anno fa', other: 'aggiornato ${n} anni fa', ), 
			'comum.atualizadoHaMeses' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n, one: 'aggiornato 1 mese fa', other: 'aggiornato ${n} mesi fa', ), 
			'comum.atualizadoHaDias' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n, one: 'aggiornato 1 giorno fa', other: 'aggiornato ${n} giorni fa', ), 
			'comum.atualizadoHaHoras' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n, one: 'aggiornato 1 ora fa', other: 'aggiornato ${n} ore fa', ), 
			'comum.atualizadoHaMinutos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n, one: 'aggiornato 1 minuto fa', other: 'aggiornato ${n} minuti fa', ), 
			'comunidade.sobreTimeTitulo' => 'IL TEAM',
			'comunidade.sobreTimeSub' => 'Scopri gli sviluppatori e i collaboratori del progetto Aresta.',
			'comunidade.whatsappTitulo' => 'GRUPPO WHATSAPP',
			'comunidade.whatsappSub' => 'Unisciti per fare domande, condividere idee e ricevere gli aggiornamenti di Aresta.',
			'comunidade.instagramTitulo' => 'INSTAGRAM UFFICIALE',
			'comunidade.instagramSub' => 'Segui le ultime novità sulle falesie, gli aggiornamenti e il dietro le quinte dell\'app.',
			'comunidade.linkedinTitulo' => 'LINKEDIN DEL PROGETTO',
			'comunidade.linkedinSub' => 'Segui le notizie, i traguardi e gli aggiornamenti istituzionali di Aresta.',
			'comunidade.githubTitulo' => 'GITHUB DI ARESTA',
			'comunidade.githubSub' => 'Esplora i nostri repository open source su GitHub.',
			'comunidade.termosTitulo' => 'Termini di utilizzo e privacy',
			'comunidade.termosSub' => 'Assunzione volontaria dei rischi outdoor e linee guida sulla privacy offline.',
			'comunidade.rodapeVersao' => ({required Object versao}) => 'Aresta Climb v${versao} • Beta aperta',
			'comunidade.iniciativaLivre' => 'Un\'iniziativa indipendente per l\'arrampicata libera all\'aperto.',
			'comunidade.termosModalHeader' => 'TERMINI E PRIVACY',
			'comunidade.politicaModalHeader' => 'INFORMATIVA SULLA PRIVACY',
			'comunidade.timeConhecaSubtitulo' => 'CHI MANTIENE ARESTA',
			'comunidade.timeToqueFotoLinhaTempo' => 'Tocca una persona per scoprire il suo contributo al progetto',
			'comunidade.timePeriodoAtividade' => ({required Object inicio, required Object fim}) => 'Nel progetto da ${inicio} a ${fim}',
			'comunidade.timePeriodoAtePresente' => ({required Object inicio}) => 'Nel progetto da ${inicio} a oggi',
			'comunidade.timePresente' => 'oggi',
			'comunidade.timeFecharLinhaTempo' => 'Chiudi dettagli',
			'comunidade.timeAreaCodigo' => 'Codice',
			'comunidade.timeAreaDesign' => 'Design',
			'comunidade.timeAreaMarketing' => 'Marketing',
			'comunidade.timeAreaGrowth' => 'Growth',
			'comunidade.timeOutrosContribuidoresTitulo' => 'ALTRI COLLABORATORI',
			'comunidade.timeOutrosContribuidoresSubtitulo' => 'Persone che hanno contribuito alle fasi precedenti della realizzazione di Aresta.',
			'comunidade.timeMantenedoresTitulo' => 'CURATORI E AUTORI DELLE GUIDE',
			'comunidade.timeMantenedoresSubtitulo' => 'Apritori, chiodatori, autori e associazioni locali che mappano, attrezzano e curano le falesie catalogate su Aresta.',
			'comunidade.timeMantenedoresReivindicar' => 'Sei l\'autore di una guida? Scopri come assumere la revisione ufficiale',
			'comunidade.timeMantenedoresVerTodos' => ({required Object n}) => 'Vedi tutte le ${n} guide',
			'comunidade.timeMantenedoresMostrarMenos' => 'Mostra meno',
			'comunidade.timeResumos.eduardo' => 'Ha sviluppato l\'esperienza dell\'app Aresta — inclusi il globo interattivo 3D/2D e le mappe offline, la navigazione di falesie, settori e relazioni, il profilo e il diario dell\'arrampicatore, gli avvisi di sicurezza della comunità, il supporto multilingue e i livelli meteo e incendi.',
			'comunidade.timeResumos.evandro' => 'Ha guidato il marketing, la comunicazione e la crescita di Aresta — gestendo Instagram e LinkedIn del progetto, creando la landing page arestaclimb.com, documentando la direzione di prodotto e i profili degli arrampicatori e redigendo lo studio Aresta Intelligence sui tipi di utenti e prospettive future.',
			'comunidade.timeResumos.lorena' => 'Ha dato forma all\'identità visiva e al design dell\'interfaccia di Aresta — definendo la palette di colori, creando il prototipo che ha stabilito l\'aspetto attuale dell\'app, guidando una seconda fase di prototipazione per l\'usabilità e contribuendo con suggerimenti di design costanti in tutta l\'app.',
			'comunidade.timeResumos.renato' => 'Ha progettato l\'architettura tecnica end-to-end dell\'ecosistema Aresta — sviluppando il motore di sincronizzazione offline-first, i contratti dati e le API, i servizi backend, l\'editor di relazioni desktop e web e le pipeline automatizzate del catalogo di arrampicata e CI.',
			'configuracoes.titulo' => 'Impostazioni',
			'configuracoes.idiomaTitulo' => 'LINGUA',
			'configuracoes.idiomaSubtitulo' => 'Cambia istantaneamente la lingua di tutta l\'interfaccia dell\'app.',
			'configuracoes.aparenciaTitulo' => 'ASPETTO',
			'configuracoes.aparenciaSub' => 'Personalizza il tema dell\'app.',
			'configuracoes.escolherTemaManual' => 'Scegli il tema manualmente',
			'configuracoes.temaEscuro' => 'SCURO',
			'configuracoes.perfilCadernetaTitulo' => 'PROFILO E DIARIO',
			'configuracoes.perfilCadernetaSub' => 'Mostra o nascondi il tuo profilo e la registrazione delle salite sulle vie senza cancellare i dati locali.',
			'configuracoes.exibirPerfilSwitch' => 'Mostra Profilo e Diario nelle schermate',
			'configuracoes.exploracaoClimaBetaTitulo' => 'MAPPA 3D E METEO (SPERIMENTALE)',
			'configuracoes.exploracaoClimaBetaSub' => 'Sostituisce la mappa classica con la nuova mappa 3D/2D sperimentale con radar pioggia e incendi nella scheda Esplora e attiva l\'indicatore di umidità nella pagina della falesia.',
			'configuracoes.exploracaoClimaBetaSwitch' => 'Attiva il nuovo Esplora e l\'indicatore di umidità',
			'configuracoes.conectarEditorTitulo' => 'Connetti Editor',
			'configuracoes.conectarEditorInstrucao' => 'Inserisci il codice di 8 caratteri generato nell\'Editor Desktop o scansiona il QR Code.',
			'configuracoes.conectarEditorHint' => 'es. k9x2-p83a o URL completo',
			'configuracoes.escanearQrBtn' => 'SCANSIONA QR CODE',
			'configuracoes.comoFuncionaEditor' => 'Come funziona l\'Editor Desktop? Scopri di più',
			'configuracoes.conectarBtn' => 'CONNETTI',
			'configuracoes.modoExperimentalTitulo' => 'MODALITÀ SPERIMENTALE / ANTEPRIMA',
			'configuracoes.modoExperimentalSub' => 'Visualizzazione delle guide sincronizzate in tempo reale con l\'Editor Desktop.',
			'configuracoes.voltarModoOficialBtn' => 'TORNA ALLA MODALITÀ UFFICIALE',
			'configuracoes.modoOficialTitulo' => 'MODALITÀ UFFICIALE',
			'configuracoes.modoOficialSub' => 'Connesso al catalogo ufficiale di Aresta Climb. Puoi collegarti all\'Editor Desktop per testare nuove guide in tempo reale.',
			'configuracoes.conectarEditorPreviaBtn' => 'CONNETTI ALL\'EDITOR / ANTEPRIMA',
			'configuracoes.comoFazerSaibaMais' => 'Come funziona? Scopri di più',
			'configuracoes.voltandoOficialToast' => 'Ritorno al catalogo ufficiale...',
			'configuracoes.reativandoExpToast' => 'Ripristino dei dati sperimentali locali...',
			'configuracoes.reativarExpBtn' => 'RIATTIVA MODALITÀ SPERIMENTALE',
			'configuracoes.apagarTudoTitulo' => 'Cancellare tutto?',
			'configuracoes.apagarTudoCorpo' => 'Questa operazione cancellerà definitivamente l\'indice sperimentale e tutte le falesie scaricate in modalità anteprima. Vuoi continuare?',
			'configuracoes.apagarTudoBtn' => 'CANCELLA TUTTO',
			'configuracoes.ambienteExpLimpoToast' => 'Ambiente sperimentale ripulito.',
			'configuracoes.limparExpBtn' => 'CANCELLA DATI SPERIMENTALI',
			'configuracoes.conectadoEditorToast' => 'Connesso al repository dell\'editor!',
			'configuracoes.erroIndiceStatus' => ({required Object status}) => 'Errore: impossibile accedere all\'indice (Stato ${status})',
			'configuracoes.erroConexaoUrl' => 'Errore di connessione: controlla l\'URL',
			'configuracoes.testarObsolescenciaBtn' => 'TESTA AVVISO DI OBSOLESCENZA',
			'configuracoes.testarBloqueioBtn' => 'TESTA SCHERMATA DI BLOCCO',
			'explorar.viagemSheetTitulo' => 'Stima del viaggio',
			'explorar.viagemSheetTempoMedioRotulo' => 'Tempo medio (traffico normale)',
			'explorar.viagemSheetDistanciaEstradaRotulo' => 'Distanza su strada',
			'explorar.viagemSheetNotaExplicativa' => 'Calcolato offline usando le strade e i limiti di velocità di OpenStreetMap dalla tua posizione attuale. Non considera il traffico in tempo reale — nelle ore di punta il tragitto può richiedere più tempo.',
			'explorar.viagemSheetVerTransitoMapsBtn' => 'Vedi traffico su Google Maps',
			'explorar.viagemSheetFecharBtn' => 'Ho capito',
			'explorar.buscaHint' => 'Cerca falesia, città o via...',
			'explorar.trocarServing' => 'Cambia serving',
			'explorar.ateKm' => ({required Object km}) => 'Entro ${km} km',
			'explorar.viasBrasileiro' => 'Vie (Scala BR)',
			'explorar.boulderEscalaV' => 'Boulder (Scala V)',
			'explorar.filtrosOrdenacao' => 'Filtri e ordinamento',
			'explorar.ordenacaoSecao' => 'ORDINAMENTO',
			'explorar.maisProximos' => 'Più vicine',
			'explorar.alfabeticoAZ' => 'Alfabetico (A-Z)',
			'explorar.maisEscaladas' => 'Più salite',
			'explorar.modalidadesSecao' => 'DISCIPLINE',
			'explorar.dificuldadeSecao' => 'INTERVALLO DI GRADO',
			'explorar.alcanceSecao' => 'DISTANZA E DISPONIBILITÀ',
			'explorar.salvosOffline' => 'Salvate offline',
			'explorar.verNPicos' => ({required Object total}) => 'Mostra ${total} falesie',
			'explorar.modoMapa' => 'Mappa',
			'explorar.modoDividir' => 'Dividi',
			'explorar.modoLista' => 'Elenco',
			'explorar.contagemPicos' => ({required Object n}) => '${n} FALESIE',
			'explorar.verNoMapa' => 'VEDI SULLA MAPPA',
			'explorar.nenhumPicoEncontrado' => 'Nessuna falesia trovata.',
			'explorar.setorPrincipal' => 'Settore principale',
			'explorar.acimaDoMar' => ({required Object metros}) => '${metros} m sul livello del mare',
			'explorar.botaoClimaMapa' => 'Meteo e Fuoco',
			'explorar.avisoClimaTitulo' => 'Avviso d\'uso',
			'explorar.avisoClimaCorpo' => 'Aresta combina 3 fonti osservate di radar, pluviometri e focolai di calore (RainViewer, CEMADEN e INPE BDQueimadas) e 3 risorse pubbliche delle missioni NASA (FIRMS VIIRS/MODIS, SRTM 30m e Blue Marble), aggiornate ogni 10 minuti. Stiamo ancora validando la precisione di queste informazioni rispetto a stazioni indipendenti. Usa questo strumento come riferimento e non come verità assoluta.',
			'explorar.avisoClimaConfirmar' => 'OK, mostra sulla mappa',
			'explorar.botaoVerEstatisticasClima' => 'Vedi fonti',
			'explorar.climaAtualizadoAgora' => 'Aggiornato ora',
			'explorar.climaAtualizadoHaMin' => ({required Object min}) => 'Aggiornato ${min} min fa',
			'explorar.climaDadosAntigosHaMin' => ({required Object min}) => 'Dati non recenti (${min} min)',
			'explorar.climaRadarIndisponivelDesde' => ({required Object hora}) => 'Radar non disponibile dalle ${hora}',
			'feedback.perguntaTipo' => 'Di cosa tratta il tuo suggerimento?',
			'feedback.sobreCroqui' => 'Sulla guida',
			'feedback.sobreApp' => 'Sull\'app',
			'feedback.hintDescricao' => 'Descrivi il problema o il suggerimento...',
			'feedback.avisoPublico' => 'Feedback pubblico. Nessun dato personale viene esposto.',
			'feedback.enviarBtn' => 'Invia',
			'feedback.navegar' => 'Naviga',
			'feedback.desenhar' => 'Disegna',
			'feedback.recebidoObrigado' => 'Feedback ricevuto! Grazie mille per aiutare a migliorare l\'app.',
			'feedback.indisponivelSemAtestacao' => 'Verifica automatica non disponibile su questo sistema Android modificato. Invia la tua segnalazione tramite i nostri canali comunitari (WhatsApp o GitHub)!',
			'home.configuracoesTooltip' => 'Impostazioni',
			'home.sincronizarTooltip' => 'Sincronizza catalogo e guide',
			'home.boasVindas' => 'BENVENUTO!',
			'home.boraPraPedra' => 'PRONTI A SCALARE?',
			'home.descricaoHeroi' => 'La guida definitiva per la tua arrampicata. Esplora falesie, settori, vie e boulder locali e salva le relazioni per consultarle completamente offline.',
			'home.buscaHint' => 'Cerca falesie, settori o vie...',
			'home.erroAbrirSalvo' => 'Errore nell\'apertura della guida salvata. Prova a sincronizzare di nuovo.',
			'home.croquiNaoSalvoOffline' => 'Questa guida non è ancora salvata offline. Connettiti a internet per aprirla.',
			'home.maisProximosTitulo' => 'PIÙ VICINE A TE',
			'home.permitaLocalizacao' => 'Consenti l\'accesso alla posizione per vedere le falesie più vicine a te.',
			'home.permitirLocalizacaoBtn' => 'Consenti posizione',
			'home.aguardandoGps' => 'In attesa del segnale GPS...',
			'home.nenhumPicoLocalizado' => 'Nessuna falesia con coordinate trovata.',
			'home.verMais' => 'VEDI ALTRO',
			'home.comoFunciona' => 'COME FUNZIONA',
			'home.guiaRapidoTitulo' => 'GUIDA RAPIDA DI ARESTA',
			'home.guiaRapidoSubtitulo' => 'Tutto ciò che ti serve per passare dall\'app direttamente alla parete.',
			'home.passo1Titulo' => 'TROVA LA FALESIA',
			'home.passo1Desc' => 'Controlla i tempi di viaggio nel carosello o esplora il globo 3D/2D con rilievi, GPS dal vivo, radar meteo, incendi e umidità della roccia.',
			'home.passo2Titulo' => 'SALVA OFFLINE',
			'home.passo2Desc' => 'Apri subito qualsiasi falesia online oppure scarica la guida completa per navigare al 100% senza segnale alla base della parete.',
			'home.passo3Titulo' => 'RELAZIONE INTERATTIVA',
			'home.passo3Desc' => 'Tocca le linee sulla foto della parete per consultare gradi e protezioni, e visualizza o segnala pericoli in parete (🐝, 🪨, 🔩, ⚠️).',
			'home.passo4Titulo' => 'DIARIO E COMUNITÀ',
			'home.passo4Desc' => 'Registra le tue salite, vota il consenso sul grado ed espandi video e beta della comunità solo quando vuoi (chiusi di default per evitare spoiler).',
			'home.passo5Titulo' => 'SCORCIATOIA PER LA HOME',
			'home.passo5Desc' => 'Tocca Indietro per salire di un livello oppure tieni premuto il pulsante Indietro per tornare direttamente alla Home.',
			'home.passo6Titulo' => 'CONDIVIDI',
			'home.passo6Desc' => 'Invia link diretti di vie, settori e falesie alla tua cordata per aprirli subito nell\'app o nel browser.',
			'home.conservacaoTitulo' => 'CONSERVAZIONE E ACCESSO',
			'home.conservacaoCorpo' => 'L\'accesso alle falesie dipende dalla cura, dall\'etica e dal rispetto delle comunità locali. Ogni luogo ha le sue regole, i suoi custodi e la sua storia. Arrampicare responsabilmente mantiene aperte le nostre falesie.',
			'home.buscaTodos' => 'Tutti',
			'home.buscaPicos' => 'Falesie',
			'home.buscaSetores' => 'Settori',
			'home.buscaDica' => 'Suggerimento: cerca per falesie, settori, vie o gradi (es. 7a, V4)',
			'home.buscaNenhumResultado' => 'Nessun risultato trovato.',
			'home.buscaFiltroPrefixo' => ({required Object filtro}) => 'Filtro: ${filtro}',
			'home.salvosOfflineTitulo' => ({required Object n}) => 'SALVATE OFFLINE (${n})',
			'home.verTodosCroquis' => 'VEDI TUTTE',
			'legal.termosTitulo' => 'Termini di utilizzo',
			'legal.politicaTitulo' => 'Informativa sulla privacy',
			'legal.erroTermos' => 'Errore nel caricamento dei termini. Riprova più tardi.',
			'legal.erroPolitica' => 'Errore nel caricamento dell\'informativa sulla privacy.',
			'legal.bannerAtualizacao' => '🌟 Abbiamo aggiornato i nostri documenti legali. Leggili e conferma la tua accettazione.',
			'legal.dataAtualizacao' => ({required Object data}) => 'Data di aggiornamento: ${data}',
			'legal.aceitoEm' => ({required Object data, required Object hora}) => 'Accettato il ${data} alle ${hora}',
			'legal.concordoCheckbox' => 'Ho letto e accetto i Termini di utilizzo e l\'Informativa sulla privacy.',
			'legal.aceitarContinuar' => 'Accetta i termini e continua',
			'legal.selecionarIdiomaTooltip' => 'Cambia lingua',
			'meus_croquis.croquisTitulo' => 'LE MIE GUIDE',
			'meus_croquis.croquisSubtitulo' => 'ARCHIVIAZIONE OFFLINE',
			'meus_croquis.croquisVazio' => 'Nessuna guida salvata offline finora.',
			'meus_croquis.croquisAbrirOffline' => 'APRI OFFLINE',
			'meus_croquis.croquisErroAbrir' => 'Errore nell\'apertura della guida offline.',
			'meus_croquis.croquisExcluirTitulo' => 'Eliminare?',
			'meus_croquis.croquisExcluirPergunta' => ({required Object nome}) => 'Vuoi eliminare la guida offline di ${nome}?',
			'meus_croquis.croquisExcluidoToast' => 'Guida eliminata.',
			'meus_croquis.croquisErroExcluirToast' => 'Errore durante l\'eliminazione della guida.',
			'meus_croquis.croquisGuiaRemovidoToast' => 'Guida rimossa dall\'archiviazione offline.',
			'meus_croquis.offlineSalvarComTamanho' => ({required Object tamanho}) => 'Salva offline (${tamanho})',
			'meus_croquis.offlineSalvarSemTamanho' => 'Salva offline',
			'meus_croquis.offlineModoOnlineTitulo' => 'MODALITÀ ONLINE',
			'meus_croquis.offlineModoOnlineDesc' => 'Stai navigando via internet. Salva la guida completa per usarla senza segnale in falesia.',
			'meus_croquis.offlineBaixandoPct' => ({required Object pct}) => 'DOWNLOAD (${pct}%)...',
			'meus_croquis.offlineSalvarParaPedraTitulo' => 'SALVARE PER LA FALESIA?',
			'meus_croquis.offlineSalvarParaPedraCorpo' => ({required Object nome}) => 'Ricorda: sulla roccia spesso non c\'è segnale. Per consultare relazioni e gradi di ${nome} senza connessione, salva prima la guida offline.',
			'meus_croquis.offlineSairSemSalvar' => 'Esci senza salvare',
			'meus_croquis.offlineSemConexaoTitulo' => 'SEI OFFLINE',
			'meus_croquis.offlineSemConexaoCorpo' => ({required Object nome}) => 'Questo contenuto fa parte della guida ${nome}, che non è ancora salvata offline sul tuo dispositivo. Riconnettiti a internet e riprova per aprirlo.',
			'meus_croquis.offlineAindaSemConexao' => 'Ancora nessuna connessione a internet. Controlla la rete e riprova.',
			'meus_croquis.offlineTentandoConectar' => 'Tentativo di connessione...',
			'meus_croquis.croquisExplorarBtn' => 'Esplora le guide',
			'meus_croquis.resumoArmazenamentoComTamanho' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(qtd, one: '${qtd} guida salvata • ${tamanho} sul dispositivo', other: '${qtd} guide salvate • ${tamanho} sul dispositivo', ), 
			'meus_croquis.resumoArmazenamentoSemTamanho' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(qtd, one: '${qtd} guida salvata sul dispositivo', other: '${qtd} guide salvate sul dispositivo', ), 
			'meus_croquis.ordenarRecentes' => 'Aperte di recente',
			'meus_croquis.ordenarMaiorTamanho' => 'Dimensione maggiore',
			'meus_croquis.ordenarAlfabetica' => 'Ordine alfabetico',
			'meus_croquis.selecionarBtn' => 'Seleziona',
			'meus_croquis.cancelarSelecaoBtn' => 'Annulla',
			'meus_croquis.selecionarTodosBtn' => 'Seleziona tutto',
			'meus_croquis.desmarcarTodosBtn' => 'Deseleziona tutto',
			'meus_croquis.selecionadosContagem' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(qtd, zero: 'Nessuna guida selezionata', one: '${qtd} selezionata', other: '${qtd} selezionate', ), 
			'meus_croquis.excluirLoteComTamanhoBtn' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(qtd, one: 'Elimina ${qtd} guida (libera ${tamanho})', other: 'Elimina ${qtd} guide (libera ${tamanho})', ), 
			'meus_croquis.excluirLoteSemTamanhoBtn' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(qtd, one: 'Elimina ${qtd} guida', other: 'Elimina ${qtd} guide', ), 
			'meus_croquis.excluirLoteDialogoTitulo' => 'Eliminare le guide salvate?',
			'meus_croquis.excluirLoteDialogoPerguntaComTamanho' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(qtd, one: 'Vuoi eliminare ${qtd} guida salvata e liberare ${tamanho} sul dispositivo?', other: 'Vuoi eliminare ${qtd} guide salvate e liberare ${tamanho} sul dispositivo?', ), 
			'meus_croquis.excluirLoteDialogoPerguntaSemTamanho' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(qtd, one: 'Vuoi eliminare ${qtd} guida salvata dal dispositivo?', other: 'Vuoi eliminare ${qtd} guide salvate dal dispositivo?', ), 
			'meus_croquis.excluirLoteSucessoComTamanhoToast' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(qtd, one: '${qtd} guida eliminata (${tamanho} liberati).', other: '${qtd} guide eliminate (${tamanho} liberati).', ), 
			'meus_croquis.excluirLoteSucessoSemTamanhoToast' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(qtd, one: '${qtd} guida eliminata.', other: '${qtd} guide eliminate.', ), 
			'meus_croquis.excluirLoteFalhaParcialToast' => ({required Object falhas}) => 'Alcune guide non sono state eliminate (${falhas} con errore).',
			'meus_croquis.croquiEmDownloadBloqueado' => 'Aggiornamento in corso',
			'modalidades.esportiva' => 'Sportiva',
			'modalidades.esportivas' => 'Sportive',
			'modalidades.esportivasMinusculo' => 'vie sportive',
			'modalidades.movel' => 'Trad',
			'modalidades.moveis' => 'Trad',
			'modalidades.moveisMinusculo' => 'vie trad',
			'modalidades.movelTrad' => 'Trad / Protezioni veloci',
			'modalidades.boulder' => 'Boulder',
			'modalidades.boulders' => 'Boulder',
			'modalidades.bouldersMinusculo' => 'boulder',
			'modalidades.multienfiada' => 'Via lunga',
			'modalidades.multienfiadas' => 'Vie lunghe',
			'modalidades.multiplasEnfiadasMinusculo' => 'vie a più tiri',
			'modalidades.paredao' => 'Big Wall / Vie lunghe',
			'modalidades.highline' => 'Highline',
			'modalidades.highlines' => 'Highline',
			'modalidades.highlinesMinusculo' => 'highline',
			'modalidades.mista' => 'Mista',
			'modalidades.outro' => 'Altro',
			'modalidades.outras' => 'Altre',
			'modalidades.via' => 'Via',
			'modalidades.vias' => 'Vie',
			'modalidades.viasMinusculo' => 'vie',
			'modalidades.escaladaMinusculo' => 'salita',
			'modalidades.escaladasMinusculo' => 'salite',
			'modalidades.setorMinusculo' => 'settore',
			'modalidades.setoresMinusculo' => 'settori',
			'modalidades.setoresCaixaAlta' => 'SETTORI',
			'modalidades.deTotal' => ({required Object qtd, required Object total, required Object plural}) => '${qtd} di ${total} ${plural}',
			'modalidades.estiloAVista' => 'A vista',
			'modalidades.estiloFlash' => 'Flash',
			'modalidades.estiloTrabalhado' => 'Lavorato',
			'modalidades.estiloTentativa' => 'Tentativo',
			'modalidades.estiloGuiado' => 'Da primo',
			'modalidades.estiloTopRope' => 'Top Rope',
			'modalidades.estiloSolo' => 'Solo',
			'modalidades.estiloTentativaSingular' => 'tentativo',
			'modalidades.estiloTentativaPlural' => 'tentativi',
			'modalidades.esportivaMinusculo' => 'via sportiva',
			'modalidades.movelMinusculo' => 'via trad',
			'modalidades.boulderMinusculo' => 'boulder',
			'modalidades.multienfiadaMinusculo' => 'via lunga',
			'modalidades.multienfiadasMinusculo' => 'vie lunghe',
			'modalidades.highlineMinusculo' => 'highline',
			'navegacao.inicio' => 'HOME',
			'navegacao.explorar' => 'ESPLORA',
			'navegacao.meusCroquis' => 'GUIDE',
			'navegacao.perfil' => 'PROFILO',
			'navegacao.inicioCurto' => 'Home',
			'navegacao.gps' => 'GPS',
			'navegacao.mapaGlobalTitulo' => 'Mappa globale',
			'navegacao.qrTituloPagina' => 'Scansiona QR Code',
			'navegacao.qrAponteCamera' => 'Inquadra con la fotocamera il QR Code\ndel repository',
			'navegacao.gpsDesligadoUltimaConhecida' => 'GPS disattivato; centramento sull\'ultima posizione nota.',
			'navegacao.gpsAtiveAparelho' => 'Attiva il GPS del dispositivo per centrare la mappa sulla tua posizione.',
			'navegacao.gpsPermissaoNegada' => 'Permesso di localizzazione negato.',
			'navegacao.gpsSinalIndisponivel' => 'Impossibile ottenere il segnale GPS al momento.',
			'perfil.escaladorPadrao' => 'Arrampicatore',
			_ => null,
		} ?? switch (path) {
			'perfil.editarBtn' => 'Modifica profilo',
			'perfil.metricaCadenas' => 'CHIUSE',
			'perfil.metricaTentativas' => 'TENTATIVI',
			'perfil.metricaPicos' => 'FALESIE',
			'perfil.metricaVias' => 'VIE',
			'perfil.entrarConta' => 'Accedi',
			'perfil.minhaCaderneta' => 'Il mio diario',
			'perfil.meusCroquisOffline' => 'Le mie guide offline',
			'perfil.dadosPrivacidade' => 'Dati e privacy',
			'perfil.sair' => 'Esci',
			'perfil.excluirConta' => 'Elimina account',
			'perfil.idCopiadoToast' => 'ID pubblico copiato!',
			'perfil.semConexaoExcluir' => 'Nessuna connessione a internet. Connettiti per eliminare il tuo account.',
			'perfil.erroExcluirConta' => 'Impossibile eliminare l\'account al momento.',
			'perfil.dialogEditarTitulo' => 'Modifica profilo',
			'perfil.alterarFoto' => 'Cambia foto profilo',
			'perfil.tirarFoto' => 'Scatta foto',
			'perfil.escolherGaleria' => 'Scegli dalla galleria',
			'perfil.ajustarFotoTitulo' => 'Regola foto',
			'perfil.ajustarFotoDica' => 'Trascina e fai zoom per inquadrare nel cerchio',
			'perfil.confirmarFotoBtn' => 'Usa foto',
			'perfil.nomeAtletaLabel' => 'Nome dell\'arrampicatore',
			'perfil.privacidadeTitulo' => 'Dati e privacy',
			'perfil.privacidadeCorpo' => 'Il tuo diario è privato. Voti sul grado, commenti e segnalazioni usano solo il tuo ID pubblico, senza esporre dati personali.',
			'perfil.idPublicoLabel' => 'ID AUTORE PUBBLICO (NANOID)',
			'perfil.copiarIdTooltip' => 'Copia ID pubblico',
			'perfil.sairPergunta' => 'Vuoi davvero uscire?',
			'perfil.sairCorpo' => 'Il tuo diario e la cronologia restano salvati in sicurezza nel tuo account e torneranno al prossimo accesso. I croqui salvati offline rimangono disponibili su questo dispositivo.',
			'perfil.completarTitulo' => 'Completa profilo',
			'perfil.avisoNomePublico' => 'Gli altri utenti vedranno questo nome pubblico nei tuoi contributi, commenti e voti.',
			'perfil.usarAvatarPadrao' => 'Usa l\'avatar predefinito di Aresta',
			'perfil.clubeAssociacaoLabel' => 'Club o associazione (facoltativo)',
			'perfil.clubeOutroLabel' => 'Nome del club o associazione',
			'perfil.clubePesquisarHint' => 'Filtra club o associazione...',
			'perfil.nomeObrigatorioErro' => 'Inserisci il tuo nome pubblico visualizzato (fino a 50 caratteri).',
			'perfil.concluirCadastroBtn' => 'Salva e continua',
			'perfil.privacidadeZonaPerigo' => 'Zona di pericolo',
			'perfil.excluirIntroducaoTitulo' => 'Richiedi l\'eliminazione dell\'account',
			'perfil.excluirIntroducaoCorpo' => 'Nulla viene cancellato subito. L\'account resta in pausa per 7 giorni e puoi annullare accedendo di nuovo. Dopo, tutto è eliminato in modo definitivo e ti avvisiamo via e-mail.',
			'perfil.excluirOQueSeraApagadoTitulo' => 'Cosa verrà eliminato dopo 7 giorni',
			'perfil.excluirPerdaEcossistema' => 'Account, profilo e foto (Aresta Climb, Fixalog e Editor) — sessioni chiuse subito.',
			'perfil.excluirPerdaInteracoes' => 'Voti, commenti e segnalazioni nell\'app (nascosti entro 30 min).',
			'perfil.excluirPerdaCadernetaVazia' => 'Il tuo diario privato nel cloud e su questo dispositivo.',
			'perfil.excluirPerdaCadernetaComDados' => ({required Object cadenas, required Object tentativas, required Object vias}) => 'Diario privato (${cadenas} salite · ${tentativas} tentativi · ${vias} vie).',
			'perfil.excluirOQuePermaneceTitulo' => 'Cosa rimane',
			'perfil.excluirPermaneceContribuicoes' => 'I contributi pubblici su GitHub (ODbL 1.0 / MPL 2.0) restano lì.',
			'perfil.excluirPermaneceCroquisOffline' => 'Le relazioni offline restano su questo dispositivo.',
			'perfil.excluirCheckboxCiencia' => 'Comprendo che dopo 7 giorni l\'eliminazione è definitiva.',
			'perfil.excluirInstrucaoNome' => 'Digita il tuo nome profilo per confermare:',
			'perfil.excluirInstrucaoPalavraChave' => 'Digita la parola qui sotto per confermare:',
			'perfil.excluirCampoHint' => ({required Object alvo}) => 'Digita "${alvo}"',
			'perfil.excluirBtnDefinitivo' => 'Programma eliminazione tra 7 giorni',
			'perfil.excluirEmAndamento' => 'Programmazione eliminazione account...',
			'perfil.excluirAgendamentoConfirmado' => ({required Object data}) => 'Eliminazione programmata. Il tuo account verrà eliminato definitivamente a partire dal ${data}.',
			'perfil.excluirSemContaAtiva' => 'Nessun account autenticato attivo da eliminare.',
			'perfil.excluirPerfilNaoEncontrado' => 'Profilo pubblico non trovato nel cloud. Completa il profilo o riprova.',
			'perfil.carenciaTitulo' => 'Eliminazione account programmata',
			'perfil.carenciaSubtitulo' => ({required Object data}) => 'Il tuo account verrà eliminato definitivamente a partire dal ${data}.',
			'perfil.carenciaCorpo' => 'Durante i 7 giorni di grazia, i tuoi contributi nell\'app restano nascosti e l\'accesso è bloccato finché non annulli l\'eliminazione o esci dall\'account. Al termine invieremo un\'e-mail di conferma.',
			'perfil.carenciaCancelarBtn' => 'Annulla eliminazione e torna all\'app',
			'perfil.carenciaCancelando' => 'Annullamento eliminazione...',
			'perfil.carenciaSairBtn' => 'Esci dall\'account',
			'perfil.carenciaContaJaExcluida' => 'Questo account è già stato eliminato definitivamente e non può più essere ripristinato. Esci per continuare a usare l\'app senza account.',
			'perfil.carenciaSessaoExpirada' => 'La tua sessione è scaduta. Esci e accedi di nuovo per annullare l\'eliminazione.',
			'perfil.carenciaSemConexao' => 'Nessuna connessione a internet. Connettiti per annullare l\'eliminazione o esci dall\'account.',
			'perfil.carenciaErroTecnico' => 'Impossibile annullare l\'eliminazione in questo momento. Riprova tra poco.',
			'perfil.secaoContaEscaladas' => 'ACCOUNT E ARRAMPICATE',
			'perfil.secaoAplicativoComunidade' => 'APP E COMUNITÀ',
			'perfil.conviteLoginSubtitulo' => 'Sincronizza il tuo diario nel cloud e partecipa con voti, segnalazioni e commenti.',
			'pico.compartilharTooltip' => 'Condividi falesia',
			'pico.excluirGuiaTooltip' => 'Elimina guida offline',
			'pico.buscarBoulderTooltip' => 'Cerca boulder',
			'pico.buscarViaTooltip' => 'Cerca via',
			'pico.cardSetoresTitulo' => 'Settori e Salite',
			'pico.cardSetoresSubtitulo' => 'Esplora settori, vie e boulder con filtri e mappe interattive',
			'pico.cardExplorarTitulo' => 'Esplora il luogo',
			'pico.cardExplorarSubtitulo' => 'Avvicinamento, mappe generali, meteo e informazioni utili.',
			'pico.cardRegrasTitulo' => 'Regole e raccomandazioni',
			'pico.cardRegrasSubtitulo' => 'Norme ecologiche, sicurezza di base, etica e rispetto locale.',
			'pico.cardComunidadeTitulo' => 'Comunità',
			'pico.cardComunidadeSubtitulo' => 'Canali social, gruppo WhatsApp, sponsor e attività locali.',
			'pico.cardCreditosSubtitulo' => 'Scopri gli autori, i collaboratori e i ringraziamenti.',
			'pico.voltarMapaSetor' => 'Torna alla mappa del settore',
			'pico.croquiPor' => ({required Object autores}) => 'Relazione a cura di ${autores}',
			'pico.infoLocal' => 'Informazioni sul luogo',
			'pico.campoNome' => 'Nome',
			'pico.campoEstado' => 'Stato',
			'pico.maisInfoSecao' => 'Altre informazioni',
			'pico.mapasGerais' => 'Mappe generali',
			'pico.nenhumElemento' => 'Nessun elemento disponibile.',
			'pico.buscarBoulderHint' => 'Cerca boulder (es. V4) o settore...',
			'pico.buscarEscaladaHint' => 'Cerca salita (es. 7a) o settore...',
			'pico.dificuldadePrefixo' => ({required Object grau}) => 'Grado: ${grau}',
			'pico.ultimaAtualizacaoNaoInformada' => 'Ultimo aggiornamento: non indicato',
			'pico.ultimaAtualizacaoHoje' => ({required Object hora}) => 'Ultimo aggiornamento: oggi alle ${hora}',
			'pico.ultimaAtualizacaoOntem' => ({required Object hora}) => 'Ultimo aggiornamento: ieri alle ${hora}',
			'pico.ultimaAtualizacaoData' => ({required Object data, required Object hora}) => 'Ultimo aggiornamento: ${data} alle ${hora}',
			'pico.subExplorarTitulo' => 'ESPLORA IL LUOGO',
			'pico.subIntroSubtitulo' => 'Panoramica generale e introduzione alla falesia.',
			'pico.subSobreLocal' => 'Informazioni sulla falesia',
			'pico.subSobreLocalSubtitulo' => 'Storia della zona, prime salite pionieristiche e curiosità locali.',
			'pico.subComoChegar' => 'Come arrivare',
			'pico.subComoChegarSubtitulo' => 'Indicazioni di avvicinamento e navigazione fino alla base della parete.',
			'pico.subAbrirMaps' => 'Apri in Google Maps',
			'pico.subAbrirMapsSubtitulo' => 'Visualizza la posizione e avvia le indicazioni per la falesia.',
			'pico.subExtrasSubtitulo' => 'Informazioni aggiuntive sulla zona.',
			'pico.subComunidadeTitulo' => 'COMUNITÀ',
			'pico.subInformacoes' => 'Informazioni',
			'pico.subAssociacaoLocal' => 'Associazione locale',
			'pico.subParceiros' => 'Partner',
			'pico.subComercioLocal' => 'Attività locali',
			'pico.subApoieTitulo' => 'SOSTIENI LA FALESIA',
			'pico.subDoacaoPix' => 'Donazione via Pix',
			'pico.subDoacaoPixSubtitulo' => ({required Object chave}) => 'Aiuta ad acquistare spit e catene inox.\nChiave Pix: ${chave}',
			'pico.subPixCopiadoToast' => 'Chiave Pix copiata negli appunti!',
			'pico.subProdutos' => 'Prodotti della falesia',
			'pico.subPatrocinador' => 'Diventa sponsor',
			'pico.subPatrocinadorSubtitulo' => 'Associa il tuo marchio in modo etico e sostenibile all\'arrampicata outdoor.',
			'pico.subEnviarInfo' => 'Invia informazioni',
			'pico.subEnviarInfoSubtitulo' => 'Contribuisci segnalando nuove vie o correzioni alla relazione.',
			'pico.regrasTitulo' => 'REGOLE E RACCOMANDAZIONI',
			'pico.regrasVazio' => 'Nessuna regola specifica registrata per questa falesia. Segui le normali norme di etica dell\'arrampicata e rispetto ambientale.',
			'pico.gpsEmBreve' => 'Funzionalità GPS in arrivo',
			'pico.setorTituloPagina' => 'SETTORI E SALITE',
			'pico.setorCompartilharTooltip' => 'Condividi settore',
			'pico.setorCompartilharGrupoTooltip' => 'Condividi area',
			'pico.setorNenhumSetorDisponivel' => 'Nessun settore disponibile.',
			'pico.setorNenhumaViaDisponivel' => 'Nessuna via disponibile.',
			'pico.setorNenhumBoulderDisponivel' => 'Nessun boulder disponibile.',
			'pico.setorNenhumSetorCadastrado' => 'Nessun settore o salita registrato al momento per questa falesia.',
			'pico.setorNenhumSetorFiltrado' => 'Nessun settore corrisponde ai filtri selezionati.',
			'pico.setorNenhumaEscaladaFiltrada' => 'Nessuna salita corrisponde ai filtri selezionati.',
			'pico.setorVerNoCroqui' => 'Vedi sulla relazione',
			'pico.setorAbrirCroquiSemantics' => ({required Object nome}) => 'Apri la relazione del settore ${nome}',
			'pico.filtroPadrao' => 'PREDEFINITO',
			'pico.filtroPadraoMisto' => 'Predefinito',
			'pico.filtroGrau' => 'GRADO',
			'pico.filtroGrauMisto' => 'Grado',
			'pico.filtroAlfabetico' => 'ALFABETICO',
			'pico.filtroLocalizacao' => 'Posizione',
			'pico.filtroConquistaAutores' => 'Apertura (Autori)',
			'pico.filtroApenasClassicas' => 'Solo classiche (★)',
			'pico.filtroClassicas' => 'Classiche (★)',
			'pico.filtroModalidadeInativa' => 'Disciplina inattiva',
			'pico.filtroTodosGrausFaixa' => ({required Object min, required Object max}) => 'Tutti i gradi (da ${min} a ${max})',
			'pico.filtroTodosGraus' => 'Tutti i gradi',
			'pico.filtroGrauUnico' => ({required Object grau}) => 'Grado: ${grau}',
			'pico.filtroGrauFaixa' => ({required Object min, required Object max}) => 'Grado: da ${min} a ${max}',
			'pico.filtroConectorA' => 'a',
			'pico.filtroFaixaGrauVias' => 'Intervallo di grado (Vie)',
			'pico.filtroFaixaGrauBoulders' => 'Intervallo di grado (Boulder)',
			'pico.filtroFaixaGrau' => 'Intervallo di grado',
			'pico.filtroAddSetorOuGrupo' => 'Aggiungi settore o area...',
			'pico.filtroAddSetor' => 'Aggiungi settore...',
			'pico.filtroTodosSetoresGruposAdd' => 'Tutti i settori e le aree aggiunti',
			'pico.filtroTodosSetoresAdd' => 'Tutti i settori aggiunti',
			'pico.filtroNenhumLocalAtual' => 'Nessun luogo nei filtri attuali',
			'pico.filtroNenhumSetorAtual' => 'Nessun settore nei filtri attuali',
			'pico.filtroAddConquistador' => 'Aggiungi apritore / chiodatore...',
			'pico.filtroTodosConquistadoresAdd' => 'Tutti gli apritori aggiunti',
			'pico.filtroNenhumConquistadorAtual' => 'Nessun apritore nei filtri attuali',
			'pico.croquiMapasInterativosContagem' => ({required Object n}) => 'Relazioni interattive (${n})',
			'pico.croquiAbrirMapaInterativo' => 'Apri relazione interattiva',
			'pico.croquiTituloPagina' => 'Relazione interattiva',
			'pico.croquiMaisInfo' => 'Più info',
			'pico.croquiVerMapas' => 'Vedi mappe',
			'pico.croquiIrParaSetor' => 'Vai al settore',
			'pico.croquiIrParaGrupo' => 'Vai all\'area',
			'pico.croquiCentralizarTooltip' => 'Centra immagine',
			'pico.croquiPaginacaoDe' => ({required Object atual, required Object total}) => '${atual} di ${total}',
			'pico.filtroSecaoFiltros' => 'FILTRI',
			'pico.filtroModalidadesTitulo' => 'Discipline',
			'pico.setorNenhumaEscaladaFiltrosAtuais' => 'Nessuna salita trovata con i filtri attivi.',
			'pico.filtrosAtivos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n, one: '1 attivo', other: '${n} attivi', ), 
			'sistema.modoExperimentalAtivo' => 'MODALITÀ SPERIMENTALE ATTIVA',
			'sistema.sair' => 'ESCI',
			'sistema.sessaoPreviaEncerradaTitulo' => 'Sessione di anteprima terminata',
			'sistema.sessaoPreviaEncerradaCorpo' => 'La connessione con l\'Editor Desktop è terminata. Poiché la modalità anteprima è temporanea, abbiamo ripristinato automaticamente il catalogo ufficiale di Aresta Climb per permetterti di continuare a navigare.',
			'sistema.faseBetaTitulo' => 'Fase Beta aperta',
			'sistema.faseBetaIntro' => 'Aresta Climb è un\'iniziativa indipendente in sviluppo attivo insieme alla comunità di arrampicatori.',
			'sistema.faseBetaItem1Titulo' => 'Nuovi settori e guide in continuo aggiornamento',
			'sistema.faseBetaItem1Corpo' => 'Il nostro database di vie, boulder, relazioni e mappe si amplia e si aggiorna frequentemente.',
			'sistema.faseBetaItem2Titulo' => 'Funzionalità in costante evoluzione',
			'sistema.faseBetaItem2Corpo' => 'Filtri avanzati, strumenti di navigazione 3D e miglioramenti delle prestazioni sono in arrivo.',
			'sistema.faseBetaItem3Titulo' => 'Costruito con la comunità',
			'sistema.faseBetaItem3Corpo' => 'La tua esperienza sulla roccia è fondamentale per perfezionare i dettagli e dare priorità a ciò che conta.',
			'sistema.instagramOficial' => 'Instagram ufficiale',
			'sistema.comunidadeWhatsapp' => 'Comunità su WhatsApp',
			'sistema.enviarSugestao' => 'Invia suggerimento',
			'sistema.rodapeVersaoBeta' => ({required Object versao}) => 'Aresta Climb v${versao} (Beta aperta)',
			'sistema.atualizeParaBaixar' => 'Aggiorna Aresta per riprendere a scaricare e sincronizzare le guide.',
			'sistema.atualizacaoRecomendada' => 'Aggiornamento consigliato: è disponibile una nuova versione.',
			'sistema.atualizar' => 'AGGIORNA',
			'sistema.atualizacaoNecessaria' => 'AGGIORNAMENTO\nNECESSARIO',
			'sistema.versaoAntigaCorpo' => 'La tua versione di Aresta è troppo vecchia e non è più supportata. Per continuare a usare l\'app ed esplorare le guide, aggiornala dallo store.',
			'sistema.atualizarAgora' => 'AGGIORNA ORA',
			'sistema.previaFalhaConectar' => ({required Object codigo}) => 'Impossibile connettersi alla sessione di anteprima "${codigo}".',
			'sistema.deepLinkNaoEncontrado' => ({required Object uid}) => 'Impossibile trovare la via o il settore corrispondente al codice "${uid}". Controlla la connessione a internet o scarica prima la falesia.',
			'sistema.migracaoVerificando' => 'Verifica della connessione a internet...',
			'sistema.migracaoBaixando' => 'Download del nuovo catalogo di guide...',
			'sistema.migracaoErro' => 'Impossibile aggiornare il database. Controlla la connessione a internet.',
			'sistema.migracaoTitulo' => 'AGGIORNAMENTO DEL DATABASE',
			'sistema.migracaoCorpo' => 'Questa nuova versione dell\'app include aggiornamenti strutturali al catalogo delle guide e richiede una singola sincronizzazione online.',
			'sistema.migracaoTentarNovamente' => 'Riprova',
			'sistema.confirmarPreviaTitulo' => 'Attivare la modalità sperimentale?',
			'sistema.confirmarPreviaCorpo' => ({required Object alvo}) => 'Stai per connettere l’app alla sessione o al server sperimentale "${alvo}". Vuoi continuare?',
			'traducao_croqui.traduzidoPorIa' => 'Tradotto da IA',
			'traducao_croqui.traducaoDesatualizada' => 'La traduzione potrebbe non essere aggiornata',
			'traducao_croqui.verOriginal' => 'Vedi originale',
			'traducao_croqui.verTraducao' => 'Vedi traduzione',
			'traducao_croqui.originalEm' => ({required Object idioma}) => 'Originale (${idioma})',
			'traducao_croqui.seloIaComAcao' => 'Tradotto da IA · Vedi originale',
			'traducao_croqui.seloDesatualizadaComAcao' => 'La traduzione potrebbe non essere aggiornata · Vedi originale',
			'traducao_croqui.seloExibindoOriginalComAcao' => ({required Object idioma}) => 'Originale (${idioma}) · Vedi traduzione',
			'via.classica' => 'CLASSICA',
			'via.grauMaximo' => 'GRADO MASSIMO',
			'via.grauOficial' => 'GRADO UFFICIALE',
			'via.consensoComunidade' => 'CONSENSO DELLA COMUNITÀ',
			'via.semVotos' => 'Nessun voto',
			'via.nAvaliacoes' => ({required Object n}) => '${n} valutazioni',
			'via.distribuicaoVotos' => ({required Object n}) => 'DISTRIBUZIONE DEI VOTI (${n})',
			'via.grauJustoCurto' => 'Giusto',
			'via.grauJustoZero' => 'Grado giusto (0)',
			'via.grauJustoComNota' => ({required Object grau}) => 'Giusto (${grau})',
			'via.registreParaAvaliar' => 'Registra la tua salita per valutare',
			'via.confirmamGrauPct' => ({required Object pct}) => 'Il ${pct}% conferma il grado',
			'via.sugeremGrauPct' => ({required Object pct, required Object sinal}) => 'Il ${pct}% suggerisce ${sinal}',
			'via.linhaNumero' => ({required Object n}) => 'Linea #${n}',
			'via.verNoCroquiInterativo' => 'VEDI SULLA RELAZIONE INTERATTIVA',
			'via.compartilharTooltip' => 'Condividi salita',
			'via.reportarAlertaTooltip' => 'Segnala un pericolo',
			'via.alertaRegistradoToast' => 'Avviso di sicurezza registrato!',
			'via.comentarioAtualizadoToast' => 'Commento aggiornato!',
			'via.comentarioExcluidoToast' => 'Commento eliminato.',
			'via.ancoragemPrefixo' => ({required Object tipo}) => 'Sosta: ${tipo}',
			'via.enfiadasContagem' => ({required Object n}) => 'TIRI (${n})',
			'via.protecoesAbrev' => ({required Object n}) => '${n} prot.',
			'via.movelPrefixo' => ({required Object equip}) => 'Trad: ${equip}',
			'via.historicoConquista' => 'STORIA E APERTURA',
			'via.conquistadores' => 'APRITORI / CHIODATORI',
			'via.abertura' => 'APERTURA',
			'via.manutencao' => 'RICHIODATURA / MANUTENZIONE',
			'via.apoieManutencaoPix' => ({required Object chave}) => 'Sostieni la manutenzione (Copia Pix: ${chave})',
			'via.pixManutencaoCopiadoToast' => 'Chiave Pix copiata negli appunti!',
			'via.videosBetasContagem' => ({required Object n}) => 'VIDEO E BETA (${n})',
			'via.betasComunidadeContagem' => ({required Object n}) => 'BETA DELLA COMUNITÀ (${n})',
			'via.editarComentarioTooltip' => 'Modifica commento',
			'via.excluirComentarioTooltip' => 'Elimina commento',
			'via.editarComentarioTitulo' => 'Modifica commento',
			'via.editarComentarioSubtitulo' => 'Aggiorna la tua nota pubblica o beta su questa via.',
			'via.excluirComentarioTitulo' => 'Eliminare il commento?',
			'via.excluirComentarioCorpo' => 'Il tuo commento pubblico verrà rimosso definitivamente da questa via.',
			'via.projeto' => 'Progetto',
			'via.mediaPrefixo' => ({required Object media}) => 'Media ${media}',
			'via.artificialLivre' => ({required Object art, required Object livre}) => 'Artificiale ${art} (${livre} in libera)',
			'via.artificialPuro' => ({required Object art}) => 'Artificiale ${art}',
			'via.guiaOficialConquistador' => 'Guida ufficiale / Apritore',
			'via.specExtensao' => 'LUNGHEZZA',
			'via.specParede' => 'INCLINAZIONE',
			'via.specExposicao' => 'ESPOSIZIONE',
			'via.specEnfiadas' => 'TIRI',
			'via.specComprimento' => 'LUNGHEZZA TOTALE',
			'via.specMaiorEnfiada' => 'TIRO PIÙ LUNGO',
			'via.specDuracao' => 'DURATA',
			'via.specTipo' => 'STILE',
			'via.specDistancia' => 'DISTANZA',
			'via.specAltura' => 'ALTEZZA',
			'via.specProtecoes' => 'PROTEZIONI',
			'via.secaoDescricao' => 'Descrizione',
			'via.secaoPecasMoveis' => 'Protezioni veloci',
			'via.secaoRackEquipamento' => 'Materiale e attrezzatura',
			'via.secaoDescricaoAcesso' => 'Descrizione dell\'avvicinamento',
			'via.secaoDescricaoAncoragem' => 'Descrizione della sosta',
			'via.enfiadaNumero' => ({required Object n}) => 'Tiro ${n}',
			'via.betaEmOrigem' => ({required Object origem}) => 'Beta su ${origem}',
			'via.assistirVideoBeta' => 'Guarda video beta',
			'via.video' => 'Video',
			'via.consensoEmFormacao' => 'In formazione',
			'via.minimoVotosConsenso' => ({required Object minimo, required Object atual}) => 'Minimo ${minimo} voti (${atual}/${minimo})',
			_ => null,
		};
	}
}
