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
class TranslationsFr extends Translations with BaseTranslations<AppLocale, Translations> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	TranslationsFr({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.fr,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <fr>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	/// Access flat map
	@override dynamic operator[](String key) => _meta.getTranslation(key) ?? super[key];

	late final TranslationsFr _root = this; // ignore: unused_field

	@override 
	TranslationsFr $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => TranslationsFr(meta: meta ?? this.$meta);

	// Translations
	@override late final _Translations$alerta$fr alerta = _Translations$alerta$fr._(_root);
	@override late final _Translations$auth$fr auth = _Translations$auth$fr._(_root);
	@override late final _Translations$caderneta$fr caderneta = _Translations$caderneta$fr._(_root);
	@override late final _Translations$clima$fr clima = _Translations$clima$fr._(_root);
	@override late final _Translations$compartilhamento$fr compartilhamento = _Translations$compartilhamento$fr._(_root);
	@override late final _Translations$comum$fr comum = _Translations$comum$fr._(_root);
	@override late final _Translations$comunidade$fr comunidade = _Translations$comunidade$fr._(_root);
	@override late final _Translations$configuracoes$fr configuracoes = _Translations$configuracoes$fr._(_root);
	@override late final _Translations$explorar$fr explorar = _Translations$explorar$fr._(_root);
	@override late final _Translations$feedback$fr feedback = _Translations$feedback$fr._(_root);
	@override late final _Translations$home$fr home = _Translations$home$fr._(_root);
	@override late final _Translations$legal$fr legal = _Translations$legal$fr._(_root);
	@override late final _Translations$meus_croquis$fr meus_croquis = _Translations$meus_croquis$fr._(_root);
	@override late final _Translations$modalidades$fr modalidades = _Translations$modalidades$fr._(_root);
	@override late final _Translations$navegacao$fr navegacao = _Translations$navegacao$fr._(_root);
	@override late final _Translations$perfil$fr perfil = _Translations$perfil$fr._(_root);
	@override late final _Translations$pico$fr pico = _Translations$pico$fr._(_root);
	@override late final _Translations$sistema$fr sistema = _Translations$sistema$fr._(_root);
	@override late final _Translations$traducao_croqui$fr traducao_croqui = _Translations$traducao_croqui$fr._(_root);
	@override late final _Translations$via$fr via = _Translations$via$fr._(_root);
}

// Path: alerta
class _Translations$alerta$fr extends Translations$alerta$pt_BR {
	_Translations$alerta$fr._(TranslationsFr root) : this._root = root, super.internal(root);

	final TranslationsFr _root; // ignore: unused_field

	// Translations
	@override String prefixoSemantics({required Object rotulo}) => 'Alerte : ${rotulo}';
	@override String get faunaTitulo => 'Faune';
	@override String get faunaDesc => 'Abeilles, guêpes, serpents, oiseaux nicheurs ou autres animaux dans la voie.';
	@override String get rochaInstavelTitulo => 'Rocher ou prise instable';
	@override String get rochaInstavelDesc => 'Bloc instable, écaille fragile ou prise sur le point de casser.';
	@override String get protecaoPrecariaTitulo => 'Équipement défectueux';
	@override String get protecaoPrecariaDesc => 'Plaquette qui tourne, corrosion sévère ou relais endommagé.';
	@override String get exposicaoTitulo => 'Exposition E4+';
	@override String get exposicaoDesc => 'Passage très engagé (E4+), risque de retour au sol ou points espacés.';
	@override String get criadoPorVoce => 'SIGNALÉ PAR VOUS';
	@override String get confirmadoMaisUm => 'CONFIRMÉ (+1)';
	@override String reportadoPorEm({required Object autor, required Object data, required Object n}) => 'Signalé par ${autor} le ${data} • confirmé ${n}x';
	@override String get entreParaConfirmar => 'Connectez-vous depuis l\'onglet Profil pour confirmer ou mettre à jour cette alerte.';
	@override String get aindaEstaLa => 'Toujours présent ?';
	@override String get naoJaResolveu => 'Non, c\'est résolu';
	@override String get reportadoPorVoceCheck => '✓ Signalé par vous';
	@override String get confirmadoPorVoceCheck => '✓ Confirmé par vous';
	@override String get simAindaEstaLa => 'Oui, toujours là';
	@override String get editarBtn => 'Modifier l\'alerte';
	@override String get excluirBtn => 'Supprimer l\'alerte';
	@override String get resolvidoToast => 'Alerte marquée comme résolue.';
	@override String resolvidoNaViaToast({required Object nome}) => 'Alerte sur ${nome} marquée comme résolue.';
	@override String get atualizadoToast => 'Alerte mise à jour !';
	@override String get falhaAtualizarToast => 'Impossible de mettre à jour cette alerte.';
	@override String get excluidoToast => 'Alerte supprimée.';
	@override String get editarModalTitulo => 'Modifier l\'alerte sur la voie';
	@override String get reportarModalTitulo => 'Signaler une alerte sur la voie';
	@override String get editarModalSub => 'Mettez à jour la catégorie ou les détails de cette alerte de sécurité.';
	@override String get reportarModalSub => 'Prévenez les autres grimpeurs des dangers immédiats sur cette ligne.';
	@override String get detalheLabel => 'Détail rapide (facultatif)';
	@override String get detalheHint => 'Ex. : Ruche près de la 3e dégaine';
	@override String get enviarBtn => 'Envoyer l\'alerte';
	@override String get excluirModalTitulo => 'Supprimer l\'alerte ?';
	@override String get excluirModalCorpo => 'Cette alerte de sécurité sera définitivement supprimée de la ligne.';
	@override String get resolvidoStatus => 'Résolue';
	@override String get marcarResolvido => 'Marquer comme résolue';
	@override String ativoConfirmacoes({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(n,
		one: 'Active • 1 confirmation',
		other: 'Active • ${n} confirmations',
	);
}

// Path: auth
class _Translations$auth$fr extends Translations$auth$pt_BR {
	_Translations$auth$fr._(TranslationsFr root) : this._root = root, super.internal(root);

	final TranslationsFr _root; // ignore: unused_field

	// Translations
	@override String get entrarTitulo => 'Se connecter à votre compte';
	@override String get entrarSubtitulo => 'Connectez-vous sans mot de passe avec votre compte social ou un code à 6 chiffres envoyé par e-mail pour synchroniser votre carnet de croix.';
	@override String get continuarGoogle => 'Continuer avec Google';
	@override String get continuarApple => 'Continuer avec Apple';
	@override String get continuarEmail => 'Continuer avec un e-mail';
	@override String get voltarOpcoesLogin => 'Autres options de connexion';
	@override String get emailLabel => 'E-mail';
	@override String aguardeSegundos({required Object s}) => 'Patientez ${s} s';
	@override String get receberCodigoEmail => 'Recevoir un code par e-mail';
	@override String get codigo6DigitosLabel => 'Code d\'accès';
	@override String get confirmarCodigo => 'Valider le code';
	@override String reenviarComSegundos({required Object s}) => 'Renvoyer le code (${s} s)';
	@override String get reenviarCodigo => 'Renvoyer le code';
	@override String get usarOutroEmail => 'Utiliser un autre e-mail';
	@override String limiteTemporario({required Object s}) => 'Limite temporaire atteinte. Patientez ${s} s avant de demander un autre code.';
	@override String codigoEnviadoPara({required Object email}) => 'Nous avons envoyé un code d\'accès à ${email}. Vérifiez votre boîte de réception et vos spams.';
	@override String get erroEnviarCodigo => 'Impossible d\'envoyer le code d\'accès. Veuillez réessayer.';
	@override String get erroValidarCodigo => 'Impossible de valider le code d\'accès. Veuillez réessayer.';
	@override String get erroGoogle => 'Impossible de se connecter avec Google. Veuillez réessayer.';
	@override String get semContaGoogleDispositivo => 'Aucun compte Google trouvé sur cet appareil. Ajoutez un compte Google dans les paramètres de votre appareil ou connectez-vous avec un code par e-mail.';
	@override String get erroApple => 'Impossible de se connecter avec Apple. Veuillez réessayer.';
	@override String get semConexao => 'Aucune connexion Internet. Vérifiez votre réseau et réessayez.';
	@override String get srvChaveInvalida => 'Clé d\'accès du serveur invalide. Veuillez réessayer.';
	@override String get srvCodigoExpirado => 'Le code d\'accès a expiré ou est invalide.';
	@override String get srvEmailInvalido => 'Veuillez saisir une adresse e-mail valide.';
	@override String get srvProvedorDesabilitado => 'Ce fournisseur d\'authentification n\'est pas activé sur le serveur.';
	@override String get srvCredencialInvalida => 'Impossible de valider les identifiants natifs sur le serveur.';
	@override String get srvLimiteEnvio => 'Limite d\'envoi de codes atteinte. Patientez quelques instants et réessayez.';
	@override String get srvSessaoExpirada => 'Votre session a expiré. Veuillez vous reconnecter.';
	@override String get srvContaSuspensa => 'Ce compte a été suspendu ou désactivé.';
	@override String get srvCancelado => 'Connexion annulée par le grimpeur.';
	@override String get validacaoCodigo6Digitos => 'Saisissez le code numérique de 6 à 8 chiffres envoyé par e-mail.';
	@override String get servicoIndisponivel => 'Service d\'authentification indisponible pour le moment.';
	@override String srvCooldownApos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(n,
		one: 'Pour des raisons de sécurité, vous ne pouvez demander un nouveau code qu\'après 1 seconde.',
		other: 'Pour des raisons de sécurité, vous ne pouvez demander un nouveau code qu\'après ${n} secondes.',
	);
	@override String srvCooldownCada({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(n,
		one: 'Pour des raisons de sécurité, vous ne pouvez demander un nouveau code qu\'une fois par seconde.',
		other: 'Pour des raisons de sécurité, vous ne pouvez demander un nouveau code que toutes les ${n} secondes.',
	);
}

// Path: caderneta
class _Translations$caderneta$fr extends Translations$caderneta$pt_BR {
	_Translations$caderneta$fr._(TranslationsFr root) : this._root = root, super.internal(root);

	final TranslationsFr _root; // ignore: unused_field

	// Translations
	@override String get estatClimaTituloPagina => 'SOURCES ET VALIDATION MÉTÉO';
	@override String get estatClimaSubtituloHeroi => 'La précision de la couche météo et incendies est en cours de validation face aux stations météorologiques (INMET) et aux pluviomètres (CEMADEN). Nous ne publierons un taux de fiabilité que lorsqu\'il pourra être reproduit à partir des données.';
	@override String get estatClimaSecaoFontesTitulo => 'SOURCES DE DONNÉES UTILISÉES';
	@override String get estatClimaGrupoFontesMeteo => '4 SOURCES MÉTÉO, PLUVIOMÈTRES, RADAR ET INCENDIES';
	@override String get estatClimaGrupoFontesNasa => '3 RESSOURCES PUBLIQUES DE MISSIONS DE LA NASA';
	@override String get estatClimaFonteRainViewerDesc => 'Mosaïque prioritaire de radars Doppler terrestres (z=7, ~1,1 km/px) et masque officiel de portée pour les cellules convectives réelles.';
	@override String get estatClimaFonteCemadenDesc => 'Réseau national brésilien de pluviomètres automatiques à augets basculeurs au sol avec relevés physiques toutes les 10 minutes, captant même les pluies basses sous le faisceau radar.';
	@override String get estatClimaFonteInpeDesc => 'Programme BDQueimadas de l\'INPE pour le suivi quotidien des foyers de chaleur dans les biomes brésiliens.';
	@override String get estatClimaFonteFirmsDesc => 'Capteurs thermiques orbitaux VIIRS (375 m) et MODIS (1 km) des missions Suomi NPP, NOAA-20 et Aqua/Terra.';
	@override String get estatClimaFonteSrtmDesc => 'Shuttle Radar Topography Mission (30 m prétraité hors ligne + Supabase) pour l\'altitude réelle, l\'ombrage du relief et les courbes de niveau.';
	@override String get estatClimaFonteBlueMarbleDesc => 'Mosaïque satellitaire terrestre Next Generation de la NASA utilisée pour la texture du globe.';
	@override String get estatClimaAvisoFinal => 'Les microclimats de paroi, les infiltrations dans les fissures, l\'orientation au soleil et le vent local influencent le séchage réel du rocher. Évaluez toujours les conditions sur place.';
	@override String get tituloPagina => 'MON CARNET DE CROIX';
	@override String get ascensaoAtualizadaToast => 'Ascension mise à jour dans le carnet !';
	@override String get viaIndisponivelOffline => 'Ligne indisponible hors ligne pour le moment.';
	@override String get totalCadenas => 'Total d\'enchaînements';
	@override String get taxaAVistaFlash => 'Taux À vue / Flash';
	@override String get maiorGrauVias => 'Plus dure (Voies)';
	@override String get maiorGrauBoulders => 'Plus dur (Blocs)';
	@override String get piramideTitulo => 'Pyramide de cotations';
	@override String get nenhumaAscensaoModalidade => 'Aucune ascension enregistrée dans cette discipline.';
	@override String historicoContagem({required Object n}) => 'Historique des ascensions (${n})';
	@override String meusAlertasContagem({required Object n}) => 'Mes alertes sur le rocher (${n})';
	@override String get nenhumaAscensaoAinda => 'Aucune ascension enregistrée';
	@override String get nenhumaAscensaoSub => 'Les enchaînements enregistrés sur les fiches de voies apparaîtront ici.';
	@override String get editarAscensaoTooltip => 'Modifier l\'ascension';
	@override String get excluirAscensaoTooltip => 'Supprimer l\'ascension';
	@override String get excluirAscensaoTitulo => 'Supprimer l\'ascension ?';
	@override String get excluirAscensaoCorpo => 'Cette action supprimera définitivement cette ascension de votre carnet.';
	@override String get estiloEsportivoLabel => 'Style d\'ascension';
	@override String get tentativasPegasLabel => 'Essais';
	@override String get dataAscensaoLabel => 'Date de l\'ascension';
	@override String get notasPrivadasLabel => 'Notes privées (Crux / Méthodes)';
	@override String get notasPrivadasHint => 'Ex. : Crux au 3e point avec talon gauche, prévoir une dégaine longue...';
	@override String get cadenaSalvaToast => 'Enchaînement enregistré dans le carnet !';
	@override String get tentativaSalvaToast => 'Essai enregistré dans le carnet !';
	@override String get contribuicaoPublica => 'CONTRIBUTION PUBLIQUE';
	@override String get percepcaoGrau => 'Ressenti sur la cotation de la ligne :';
	@override String get betaOpcionalLabel => 'Méthode communautaire (facultatif)';
	@override String get betaOpcionalHint => 'Ex. : Rallonger la 3e dégaine ; belle méthode par la gauche au crux.';
	@override String get conecteParaContribuir => 'Connectez-vous depuis l\'onglet Profil pour partager vos votes et méthodes publiques avec la communauté.';
	@override String get editarModalTitulo => 'Modifier l\'ascension';
	@override String get registrarModalTitulo => 'Enregistrer une ascension';
	@override String get salvarEContribuir => 'Enregistrer et partager';
	@override String get salvarNaCaderneta => 'Enregistrer dans le carnet';
	@override String encadenadaEm({required Object data, required Object estilo}) => 'Enchaînement le ${data} (${estilo})';
	@override String tentativaEm({required Object data}) => 'Essai le ${data}';
	@override String get novaAscensaoBtn => 'Nouvelle ascension / Essai';
	@override String get registrarCadenaBtn => 'Enregistrer un enchaînement / Essai';
	@override String get verNaCaderneta => 'Voir dans le carnet';
	@override String get votoGrauSomenteCadena => 'Enregistrez un enchaînement (À vue, Flash ou Après travail) pour voter sur la cotation de la voie.';
}

// Path: clima
class _Translations$clima$fr extends Translations$clima$pt_BR {
	_Translations$clima$fr._(TranslationsFr root) : this._root = root, super.internal(root);

	final TranslationsFr _root; // ignore: unused_field

	// Translations
	@override String get seco => 'Sec';
	@override String get possivelmenteUmido => 'Possiblement humide';
	@override String get rochaSecaSemChuva => 'Probablement sec · Pas de pluie à proximité (4 jours)';
	@override String chuvaProximaHoje({required Object data}) => 'pluie à proximité aujourd\'hui (${data})';
	@override String get notaJanelaQuatroDias => 'Fenêtre prudente de 4 jours réinitialisée à chaque pluie dans la région. Vérifiez l\'état du rocher sur place.';
	@override String get notaEstimativaSatelite => 'Basé sur le pluviomètre et le radar — les résurgences locales peuvent varier.';
	@override String get semMedicao => 'Aucune mesure';
	@override String get notaSemMedicao => 'Aucun pluviomètre ni radar n\'a mesuré de pluie sur ce site. Vérifiez le rocher sur place.';
	@override String get historicoTitulo => 'Pluie mesurée ces 14 derniers jours';
	@override String historicoTotal({required Object mm, required Object medidos, required Object dias}) => '${mm} mm sur ${medidos} des ${dias} jours mesurés';
	@override String historicoMaiorDia({required Object mm, required Object data}) => 'Jour le plus pluvieux : ${mm} mm (${data})';
	@override String historicoFonte({required Object estacao, required Object km}) => 'Pluviomètre CEMADEN • ${estacao} • ${km} km';
	@override String get historicoSemPluviometro => 'Aucun pluviomètre à proximité — historique indisponible pour ce site';
	@override String historicoEmFormacao({required Object data}) => 'Historique en cours de constitution depuis le ${data}';
	@override String get historicoAindaIndisponivel => 'L\'historique des précipitations mesurées n\'est pas encore disponible pour ce site.';
	@override String historicoAtualizadoEm({required Object data}) => 'Mis à jour le ${data}';
	@override String get historicoDiaSemMedicao => 'Jours hachurés : aucune mesure';
	@override String chuva24h({required Object mm}) => 'Dernières 24 h : ${mm} mm';
	@override String historicoResumoCompacto({required Object mm}) => '${mm} mm mesurés sur 14 jours';
	@override String get chuvaFraca => 'Pluie faible';
	@override String get chuvaModerada => 'Pluie modérée';
	@override String get chuvaForte => 'Forte pluie';
	@override String get tempestadeSevera => 'Orage violent';
	@override String get focoIsolado => 'Point chaud isolé';
	@override String get focoQueimada => 'Foyer de feu de brousse';
	@override String get incendioAtivo => 'Incendie actif';
	@override String get incendioSevero => 'Incendie sévère';
	@override String contagemDias({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(n,
		one: '1 jour',
		other: '${n} jours',
	);
	@override String chuvaProximaDias({required num n, required Object data}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(n,
		one: 'pluie à proximité il y a 1 jour (${data})',
		other: 'pluie à proximité il y a ${n} jours (${data})',
	);
}

// Path: compartilhamento
class _Translations$compartilhamento$fr extends Translations$compartilhamento$pt_BR {
	_Translations$compartilhamento$fr._(TranslationsFr root) : this._root = root, super.internal(root);

	final TranslationsFr _root; // ignore: unused_field

	// Translations
	@override String confiraPico({required Object pico, required Object loc, required Object url}) => 'Découvrez le topo de ${pico}${loc} sur Aresta :\n${url}';
	@override String confiraGrupo({required Object grupo, required Object pico, required Object url}) => 'Découvrez ${grupo} à ${pico} sur Aresta :\n${url}';
	@override String confiraSetor({required Object setor, required Object pico, required Object url}) => 'Découvrez ${setor} à ${pico} sur Aresta :\n${url}';
	@override String confiraEscalada({required Object via, required Object grau, required Object setor, required Object pico, required Object url}) => 'Découvrez ${via}${grau}${setor} à ${pico} sur Aresta :\n${url}';
	@override String get modalTitulo => 'Partager';
	@override String get modalSubtitulo => 'Choisissez entre une carte visuelle pour Stories ou un lien cliquable';
	@override String get btnImagemStories => 'Partager une image (Stories)';
	@override String get btnLinkRapido => 'Partager le lien (WhatsApp)';
	@override String get linkCopiadoParaStoriesToast => 'Lien copié ! Collez-le dans le sticker Lien en Stories si vous le souhaitez.';
	@override String get acaoToastCaderneta => 'Partager';
	@override String get seloAscensaoTooltip => 'Partager l\'ascension';
	@override String get cardTipoPico => 'SITE D\'ESCALADE';
	@override String get cardTipoGrupo => 'GROUPE DE SECTEURS';
	@override String get cardTipoSetor => 'SECTEUR D\'ESCALADE';
	@override String cardFaixaGraus({required Object faixa}) => 'Cotations ${faixa}';
	@override String cardContagemSetores({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(n,
		one: '1 secteur',
		other: '${n} secteurs',
	);
	@override String cardContagemEscaladas({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(n,
		one: '1 ligne',
		other: '${n} lignes',
	);
}

// Path: comum
class _Translations$comum$fr extends Translations$comum$pt_BR {
	_Translations$comum$fr._(TranslationsFr root) : this._root = root, super.internal(root);

	final TranslationsFr _root; // ignore: unused_field

	// Translations
	@override String get seletorIdiomaTitulo => 'LANGUE DE L\'APPLICATION';
	@override String get seletorIdiomaSubtitulo => 'Choisissez la langue affichée sur tous les écrans d\'Aresta Climb.';
	@override String get seletorIdiomaTooltip => 'Changer la langue de l\'application';
	@override String get voltar => 'Retour';
	@override String get segureParaInicio => 'Maintenir pour revenir à l\'Accueil';
	@override String get fechar => 'Fermer';
	@override String get cancelar => 'Annuler';
	@override String get cancelarCaixaAlta => 'ANNULER';
	@override String get salvar => 'Enregistrer';
	@override String get salvarAlteracoes => 'Enregistrer les modifications';
	@override String get excluir => 'Supprimer';
	@override String get excluirCaixaAlta => 'SUPPRIMER';
	@override String get entendi => 'COMPRIS';
	@override String get tentarNovamente => 'Réessayer';
	@override String get desfazer => 'Annuler';
	@override String get limpar => 'Effacer';
	@override String get aplicar => 'Appliquer';
	@override String get semNome => 'Sans nom';
	@override String get semNomeCaixaAlta => 'SANS NOM';
	@override String get localDesconhecido => 'LIEU INCONNU';
	@override String get pico => 'Site';
	@override String get setor => 'Secteur';
	@override String get grupo => 'Zone';
	@override String get offline => 'Hors ligne';
	@override String get salvoOffline => 'Enregistré hors ligne';
	@override String get salvoOfflineCaixaAlta => 'ENREGISTRÉ HORS LIGNE';
	@override String get catalogo => 'Catalogue';
	@override String abrindo({required Object titulo}) => 'Ouverture de ${titulo}...';
	@override String baixando({required Object nome}) => 'Téléchargement de ${nome}...';
	@override String baixadoSucesso({required Object nome}) => '${nome} téléchargé';
	@override String salvoOfflineToast({required Object nome}) => '${nome} enregistré hors ligne !';
	@override String falhaBaixar({required Object nome}) => 'Échec du téléchargement de ${nome}';
	@override String get semConexao => 'Aucune connexion Internet.';
	@override String get erroAbrirLink => 'Impossible d\'ouvrir le lien.';
	@override String get linkCopiado => 'Lien copié !';
	@override String get abrirLink => 'OUVRIR LE LIEN';
	@override String get acessar => 'OUVRIR ';
	@override String get verificandoAtualizacoes => 'Recherche de mises à jour...';
	@override String get erroVerificarAtualizacoes => 'Erreur lors de la recherche de mises à jour. Veuillez réessayer plus tard.';
	@override String concluidoComFalhas({required Object falhas}) => 'Terminé avec des erreurs : ${falhas}';
	@override String get catalogoAtualizadoSucesso => 'Catalogue mis à jour avec succès !';
	@override String get catalogoJaAtualizado => 'Le catalogue est déjà à jour.';
	@override String get nenhumCroquiPrecisavaAtualizar => 'Aucun topo n\'avait besoin d\'être mis à jour.';
	@override String get croquisAtualizados => 'Les topos ont été mis à jour !';
	@override String get sincronizandoServing => 'Synchronisation avec le serving...';
	@override String get semConexaoServing => 'Aucune connexion au serving.';
	@override String get erroSincronizarServing => 'Erreur lors de la synchronisation avec le serving. Veuillez réessayer plus tard.';
	@override String sincronizadoComFalhas({required Object falhas}) => 'Synchronisé avec des erreurs sur : ${falhas}';
	@override String get catalogoAtualizadoServing => 'Catalogue mis à jour depuis le serving !';
	@override String get catalogoJaRecenteServing => 'Le catalogue est déjà sur la dernière version du serving.';
	@override String get versaoDesatualizadaToast => 'Votre version d\'Aresta est obsolète. Mettez-la à jour pour continuer à télécharger des topos.';
	@override String guiaAtualizadoToast({required Object nome}) => 'Le topo de ${nome} a été mis à jour !';
	@override String get erroSincronizarDadosToast => 'Erreur lors de la synchronisation des données. Veuillez réessayer plus tard.';
	@override String get croquisBaixadosAtualizadosToast => 'Vos topos téléchargés ont été mis à jour !';
	@override String get atualizadoAgora => 'mis à jour à l\'instant';
	@override String get enviarFeedbackTooltip => 'Envoyer un avis / signaler un bug';
	@override String get feedbackIndisponivelDev => 'L\'envoi d\'avis est indisponible dans cet environnement de développement.';
	@override String get sincronizarServingTooltip => 'Synchroniser avec le serving';
	@override String get buscarPicosHint => 'Rechercher un site d\'escalade...';
	@override String get mapaGeral => 'Carte générale';
	@override String get fecharCaixaAlta => 'FERMER';
	@override String notifBaixandoPct({required Object pct}) => 'Téléchargement... ${pct} %';
	@override String get notifCroquiSalvoOffline => '✓ Topo enregistré pour une utilisation hors ligne.';
	@override String get notifFalhaBaixarCroqui => 'Échec du téléchargement du topo. Vérifiez votre connexion.';
	@override String aplicarResultados({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(n,
		one: 'Appliquer (1 résultat)',
		other: 'Appliquer (${n} résultats)',
	);
	@override String atualizadoHaAnos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(n,
		one: 'mis à jour il y a 1 an',
		other: 'mis à jour il y a ${n} ans',
	);
	@override String atualizadoHaMeses({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(n,
		one: 'mis à jour il y a 1 mois',
		other: 'mis à jour il y a ${n} mois',
	);
	@override String atualizadoHaDias({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(n,
		one: 'mis à jour il y a 1 jour',
		other: 'mis à jour il y a ${n} jours',
	);
	@override String atualizadoHaHoras({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(n,
		one: 'mis à jour il y a 1 heure',
		other: 'mis à jour il y a ${n} heures',
	);
	@override String atualizadoHaMinutos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(n,
		one: 'mis à jour il y a 1 minute',
		other: 'mis à jour il y a ${n} minutes',
	);
}

// Path: comunidade
class _Translations$comunidade$fr extends Translations$comunidade$pt_BR {
	_Translations$comunidade$fr._(TranslationsFr root) : this._root = root, super.internal(root);

	final TranslationsFr _root; // ignore: unused_field

	// Translations
	@override String get sobreTimeTitulo => 'À PROPOS DE L\'ÉQUIPE';
	@override String get sobreTimeSub => 'Découvrez les développeurs et contributeurs du projet Aresta.';
	@override String get whatsappTitulo => 'GROUPE WHATSAPP';
	@override String get whatsappSub => 'Rejoignez-nous pour poser vos questions, partager vos idées et recevoir les actualités d\'Aresta.';
	@override String get instagramTitulo => 'INSTAGRAM OFFICIEL';
	@override String get instagramSub => 'Suivez les derniers topos publiés, les mises à jour et les coulisses de l\'application.';
	@override String get linkedinTitulo => 'LINKEDIN DU PROJET';
	@override String get linkedinSub => 'Suivez nos actualités, notre évolution et le côté institutionnel d\'Aresta.';
	@override String get githubTitulo => 'GITHUB D\'ARESTA';
	@override String get githubSub => 'Parcourez nos dépôts open source sur GitHub.';
	@override String get termosTitulo => 'Conditions d\'utilisation et confidentialité';
	@override String get termosSub => 'Acceptation des risques en plein air et directives de confidentialité hors ligne.';
	@override String rodapeVersao({required Object versao}) => 'Aresta Climb v${versao} • Bêta ouverte';
	@override String get iniciativaLivre => 'Une initiative indépendante pour l\'escalade libre en plein air.';
	@override String get termosModalHeader => 'CONDITIONS ET CONFIDENTIALITÉ';
	@override String get politicaModalHeader => 'POLITIQUE DE CONFIDENTIALITÉ';
	@override String get timeConhecaSubtitulo => 'QUI MAINTIENT ARESTA';
	@override String get timeToqueFotoLinhaTempo => 'Touchez une personne pour découvrir sa contribution au projet';
	@override String timePeriodoAtividade({required Object inicio, required Object fim}) => 'Dans le projet de ${inicio} à ${fim}';
	@override String timePeriodoAtePresente({required Object inicio}) => 'Dans le projet depuis ${inicio} jusqu\'à aujourd\'hui';
	@override String get timePresente => 'aujourd\'hui';
	@override String get timeFecharLinhaTempo => 'Fermer les détails';
	@override String get timeAreaCodigo => 'Code';
	@override String get timeAreaDesign => 'Design';
	@override String get timeAreaMarketing => 'Marketing';
	@override String get timeAreaGrowth => 'Growth';
	@override String get timeOutrosContribuidoresTitulo => 'AUTRES CONTRIBUTEURS';
	@override String get timeOutrosContribuidoresSubtitulo => 'Personnes ayant contribué aux étapes précédentes de la construction d\'Aresta.';
	@override String get timeMantenedoresTitulo => 'MAINTENEURS ET AUTEURS DE TOPOS';
	@override String get timeMantenedoresSubtitulo => 'Ouvreurs, auteurs et associations locales qui cartographient, équipent et entretiennent les sites référencés sur Aresta.';
	@override String get timeMantenedoresReivindicar => 'Vous êtes auteur d\'un topo ? Découvrez comment prendre en charge sa révision officielle';
	@override String timeMantenedoresVerTodos({required Object n}) => 'Voir les ${n} topos';
	@override String get timeMantenedoresMostrarMenos => 'Afficher moins';
	@override late final _Translations$comunidade$timeResumos$fr timeResumos = _Translations$comunidade$timeResumos$fr._(_root);
}

// Path: configuracoes
class _Translations$configuracoes$fr extends Translations$configuracoes$pt_BR {
	_Translations$configuracoes$fr._(TranslationsFr root) : this._root = root, super.internal(root);

	final TranslationsFr _root; // ignore: unused_field

	// Translations
	@override String get titulo => 'Paramètres';
	@override String get idiomaTitulo => 'LANGUE';
	@override String get idiomaSubtitulo => 'Changez instantanément la langue de toute l\'interface de l\'application.';
	@override String get aparenciaTitulo => 'APPARENCE';
	@override String get aparenciaSub => 'Personnalisez le thème de l\'application.';
	@override String get escolherTemaManual => 'Choisir le thème manuellement';
	@override String get temaEscuro => 'SOMBRE';
	@override String get perfilCadernetaTitulo => 'PROFIL ET CARNET';
	@override String get perfilCadernetaSub => 'Affichez ou masquez votre profil et l\'enregistrement des enchaînements sur les voies sans effacer vos données locales.';
	@override String get exibirPerfilSwitch => 'Afficher le Profil et le Carnet sur les écrans';
	@override String get exploracaoClimaBetaTitulo => 'CARTE 3D ET MÉTÉO (EXPÉRIMENTAL)';
	@override String get exploracaoClimaBetaSub => 'Remplace la carte classique par la nouvelle carte 3D/2D expérimentale avec radar de pluie et d\'incendies dans l\'onglet Explorer, et active l\'indicateur d\'humidité sur la fiche du site.';
	@override String get exploracaoClimaBetaSwitch => 'Activer le nouvel Explorer et l\'indicateur d\'humidité';
	@override String get conectarEditorTitulo => 'Connecter l\'Éditeur';
	@override String get conectarEditorInstrucao => 'Saisissez le code à 8 caractères généré dans l\'Éditeur ou scannez le QR Code.';
	@override String get conectarEditorHint => 'ex. : k9x2-p83a ou URL complète';
	@override String get escanearQrBtn => 'SCANNER UN QR CODE';
	@override String get comoFuncionaEditor => 'Comment fonctionne l\'Éditeur Desktop ? En savoir plus';
	@override String get conectarBtn => 'CONNECTER';
	@override String get modoExperimentalTitulo => 'MODE EXPÉRIMENTAL / APERÇU';
	@override String get modoExperimentalSub => 'Affichage des topos synchronisés en temps réel avec l\'Éditeur Desktop.';
	@override String get voltarModoOficialBtn => 'REVENIR AU MODE OFFICIEL';
	@override String get modoOficialTitulo => 'MODE OFFICIEL';
	@override String get modoOficialSub => 'Connecté au catalogue officiel d\'Aresta Climb. Vous pouvez vous connecter à l\'Éditeur Desktop pour tester de nouveaux topos en temps réel.';
	@override String get conectarEditorPreviaBtn => 'CONNECTER À L\'ÉDITEUR / APERÇU';
	@override String get comoFazerSaibaMais => 'Comment faire ? En savoir plus';
	@override String get voltandoOficialToast => 'Retour au catalogue officiel...';
	@override String get reativandoExpToast => 'Réactivation des données expérimentales locales...';
	@override String get reativarExpBtn => 'RÉACTIVER LE MODE EXPÉRIMENTAL';
	@override String get apagarTudoTitulo => 'Tout effacer ?';
	@override String get apagarTudoCorpo => 'Cela supprimera définitivement tout l\'index expérimental ainsi que tous les sites téléchargés dans ce mode. Voulez-vous continuer ?';
	@override String get apagarTudoBtn => 'TOUT EFFACER';
	@override String get ambienteExpLimpoToast => 'Environnement expérimental nettoyé.';
	@override String get limparExpBtn => 'EFFACER LES DONNÉES EXPÉRIMENTALES';
	@override String get conectadoEditorToast => 'Connecté au dépôt de l\'éditeur !';
	@override String erroIndiceStatus({required Object status}) => 'Erreur : impossible d\'accéder à l\'index (Statut ${status})';
	@override String get erroConexaoUrl => 'Erreur de connexion : vérifiez l\'URL';
	@override String get testarObsolescenciaBtn => 'TESTER L\'ALERTE D\'OBSOLESCENCE';
	@override String get testarBloqueioBtn => 'TESTER L\'ÉCRAN DE BLOCAGE';
}

// Path: explorar
class _Translations$explorar$fr extends Translations$explorar$pt_BR {
	_Translations$explorar$fr._(TranslationsFr root) : this._root = root, super.internal(root);

	final TranslationsFr _root; // ignore: unused_field

	// Translations
	@override String get viagemSheetTitulo => 'Estimation du trajet';
	@override String get viagemSheetTempoMedioRotulo => 'Temps moyen (trafic normal)';
	@override String get viagemSheetDistanciaEstradaRotulo => 'Distance par la route';
	@override String get viagemSheetNotaExplicativa => 'Calculé hors ligne à partir des routes et limitations de vitesse d\'OpenStreetMap depuis votre position actuelle. Ne tient pas compte du trafic en temps réel — aux heures de pointe, le trajet peut être plus long.';
	@override String get viagemSheetVerTransitoMapsBtn => 'Voir le trafic sur Google Maps';
	@override String get viagemSheetFecharBtn => 'Compris';
	@override String get buscaHint => 'Rechercher un site, une ville ou une voie...';
	@override String get trocarServing => 'Changer de serving';
	@override String ateKm({required Object km}) => 'Jusqu\'à ${km} km';
	@override String get viasBrasileiro => 'Voies (échelle brésilienne)';
	@override String get boulderEscalaV => 'Bloc (échelle V)';
	@override String get filtrosOrdenacao => 'Filtres et tri';
	@override String get ordenacaoSecao => 'TRIER PAR';
	@override String get maisProximos => 'Plus proches';
	@override String get alfabeticoAZ => 'Alphabétique (A-Z)';
	@override String get maisEscaladas => 'Plus de lignes';
	@override String get modalidadesSecao => 'DISCIPLINES';
	@override String get dificuldadeSecao => 'PLAGE DE COTATIONS';
	@override String get alcanceSecao => 'DISTANCE ET DISPONIBILITÉ';
	@override String get salvosOffline => 'Enregistrés hors ligne';
	@override String verNPicos({required Object total}) => 'Voir ${total} sites';
	@override String get modoMapa => 'Carte';
	@override String get modoDividir => 'Partagé';
	@override String get modoLista => 'Liste';
	@override String contagemPicos({required Object n}) => '${n} SITES';
	@override String get verNoMapa => 'VOIR SUR LA CARTE';
	@override String get nenhumPicoEncontrado => 'Aucun site trouvé.';
	@override String get setorPrincipal => 'Secteur principal';
	@override String acimaDoMar({required Object metros}) => '${metros} m d\'altitude';
	@override String get botaoClimaMapa => 'Météo et Feu';
	@override String get avisoClimaTitulo => 'Avis d\'utilisation';
	@override String get avisoClimaCorpo => 'Aresta combine 3 sources observées de radar, pluviomètres et foyers de chaleur (RainViewer, CEMADEN et INPE BDQueimadas) ainsi que 3 ressources publiques de missions de la NASA (FIRMS VIIRS/MODIS, SRTM 30 m et Blue Marble), actualisées toutes les 10 minutes. Nous validons encore la précision de ces données face à des stations indépendantes. Utilisez cet outil comme référence, et non comme vérité absolue.';
	@override String get avisoClimaConfirmar => 'OK, afficher sur la carte';
	@override String get botaoVerEstatisticasClima => 'Voir les sources';
	@override String get climaAtualizadoAgora => 'Mis à jour à l\'instant';
	@override String climaAtualizadoHaMin({required Object min}) => 'Mis à jour il y a ${min} min';
	@override String climaDadosAntigosHaMin({required Object min}) => 'Données anciennes (${min} min)';
	@override String climaRadarIndisponivelDesde({required Object hora}) => 'Radar indisponible depuis ${hora}';
}

// Path: feedback
class _Translations$feedback$fr extends Translations$feedback$pt_BR {
	_Translations$feedback$fr._(TranslationsFr root) : this._root = root, super.internal(root);

	final TranslationsFr _root; // ignore: unused_field

	// Translations
	@override String get perguntaTipo => 'Quel est le sujet de votre suggestion ?';
	@override String get sobreCroqui => 'À propos du topo';
	@override String get sobreApp => 'À propos de l\'app';
	@override String get hintDescricao => 'Décrivez le problème ou votre suggestion...';
	@override String get avisoPublico => 'Retour public. Aucune donnée personnelle n\'est exposée.';
	@override String get enviarBtn => 'Envoyer';
	@override String get navegar => 'Naviguer';
	@override String get desenhar => 'Dessiner';
	@override String get recebidoObrigado => 'Avis bien reçu ! Merci beaucoup de nous aider à améliorer l\'application.';
	@override String get indisponivelSemAtestacao => 'La vérification automatique est indisponible sur ce système Android modifié. Envoyez votre retour via nos canaux communautaires (WhatsApp ou GitHub) !';
}

// Path: home
class _Translations$home$fr extends Translations$home$pt_BR {
	_Translations$home$fr._(TranslationsFr root) : this._root = root, super.internal(root);

	final TranslationsFr _root; // ignore: unused_field

	// Translations
	@override String get configuracoesTooltip => 'Paramètres';
	@override String get sincronizarTooltip => 'Synchroniser le catalogue et les topos';
	@override String get boasVindas => 'BIENVENUE !';
	@override String get boraPraPedra => 'ON PART GRIMPER ?';
	@override String get descricaoHeroi => 'Le guide de référence pour vos sorties d\'escalade. Explorez les sites, voies et blocs locaux et enregistrez les topos pour les consulter 100 % hors ligne.';
	@override String get buscaHint => 'Rechercher un site, un secteur ou une voie...';
	@override String get erroAbrirSalvo => 'Erreur lors de l\'ouverture du topo enregistré. Essayez de synchroniser à nouveau.';
	@override String get croquiNaoSalvoOffline => 'Ce topo n\'est pas encore enregistré hors ligne. Connectez-vous à Internet pour l\'ouvrir.';
	@override String get maisProximosTitulo => 'LES PLUS PROCHES DE VOUS';
	@override String get permitaLocalizacao => 'Autorisez l\'accès à la localisation pour voir les sites les plus proches de vous.';
	@override String get permitirLocalizacaoBtn => 'Autoriser la localisation';
	@override String get aguardandoGps => 'En attente du signal GPS...';
	@override String get nenhumPicoLocalizado => 'Aucun site géolocalisé trouvé.';
	@override String get verMais => 'VOIR PLUS';
	@override String get comoFunciona => 'COMMENT ÇA MARCHE';
	@override String get guiaRapidoTitulo => 'GUIDE RAPIDE D\'ARESTA';
	@override String get guiaRapidoSubtitulo => 'Tout ce qu\'il vous faut pour passer de l\'application directement à la falaise.';
	@override String get passo1Titulo => 'TROUVEZ LE SITE';
	@override String get passo1Desc => 'Consultez le temps de trajet dans le carrousel ou explorez le globe 3D/2D avec relief, votre GPS en direct, le radar de pluie et le niveau d\'humidité du rocher.';
	@override String get passo2Titulo => 'ENREGISTREZ HORS LIGNE';
	@override String get passo2Desc => 'Ouvrez n\'importe quel site instantanément en ligne ou téléchargez le topo complet pour naviguer 100 % sans réseau au pied de la falaise.';
	@override String get passo3Titulo => 'TOPO INTERACTIF';
	@override String get passo3Desc => 'Touchez les lignes sur la photo de la paroi pour consulter les cotations et les points, et vérifiez ou signalez des alertes sur le rocher (🐝, 🪨, 🔩, ⚠️).';
	@override String get passo4Titulo => 'CARNET & COMMUNAUTÉ';
	@override String get passo4Desc => 'Enregistrez vos enchaînements, votez pour le consensus de cotation et dépliez les vidéos et méthodes de la communauté uniquement quand vous le souhaitez (masquées par défaut contre les spoilers).';
	@override String get passo5Titulo => 'RACCOURCI VERS L\'ACCUEIL';
	@override String get passo5Desc => 'Appuyez sur le bouton retour pour remonter d\'un niveau, ou maintenez-le enfoncé pour revenir directement à l\'Accueil.';
	@override String get passo6Titulo => 'PARTAGEZ';
	@override String get passo6Desc => 'Envoyez des liens directs de voies, secteurs et sites à votre cordée pour qu\'elle les ouvre dans l\'application ou le navigateur.';
	@override String get conservacaoTitulo => 'PRÉSERVATION ET ACCÈS';
	@override String get conservacaoCorpo => 'L\'accès aux sites dépend du respect, de l\'éthique et de l\'engagement envers les communautés locales. Chaque lieu a ses règles, ses gardiens et son histoire. Grimper de manière responsable permet de garder nos sites ouverts.';
	@override String get buscaTodos => 'Tous';
	@override String get buscaPicos => 'Sites';
	@override String get buscaSetores => 'Secteurs';
	@override String get buscaDica => 'Astuce : recherchez par sites, secteurs, voies ou cotations (ex. 7a, V4)';
	@override String get buscaNenhumResultado => 'Aucun résultat trouvé.';
	@override String buscaFiltroPrefixo({required Object filtro}) => 'Filtre : ${filtro}';
	@override String salvosOfflineTitulo({required Object n}) => 'ENREGISTRÉS HORS LIGNE (${n})';
	@override String get verTodosCroquis => 'VOIR TOUT';
}

// Path: legal
class _Translations$legal$fr extends Translations$legal$pt_BR {
	_Translations$legal$fr._(TranslationsFr root) : this._root = root, super.internal(root);

	final TranslationsFr _root; // ignore: unused_field

	// Translations
	@override String get termosTitulo => 'Conditions d\'utilisation';
	@override String get politicaTitulo => 'Politique de confidentialité';
	@override String get erroTermos => 'Erreur lors du chargement des conditions. Veuillez réessayer plus tard.';
	@override String get erroPolitica => 'Erreur lors du chargement de la politique de confidentialité.';
	@override String get bannerAtualizacao => '🌟 Nous avons mis à jour nos documents juridiques. Veuillez les consulter et confirmer votre acceptation.';
	@override String dataAtualizacao({required Object data}) => 'Date de mise à jour : ${data}';
	@override String aceitoEm({required Object data, required Object hora}) => 'Accepté le ${data} à ${hora}';
	@override String get concordoCheckbox => 'J\'ai lu et j\'accepte les Conditions d\'utilisation et la Politique de confidentialité.';
	@override String get aceitarContinuar => 'Accepter et continuer';
	@override String get selecionarIdiomaTooltip => 'Changer de langue';
}

// Path: meus_croquis
class _Translations$meus_croquis$fr extends Translations$meus_croquis$pt_BR {
	_Translations$meus_croquis$fr._(TranslationsFr root) : this._root = root, super.internal(root);

	final TranslationsFr _root; // ignore: unused_field

	// Translations
	@override String get croquisTitulo => 'MES TOPOS';
	@override String get croquisSubtitulo => 'STOCKAGE HORS LIGNE';
	@override String get croquisVazio => 'Aucun topo enregistré hors ligne pour le moment.';
	@override String get croquisAbrirOffline => 'OUVRIR HORS LIGNE';
	@override String get croquisErroAbrir => 'Erreur lors de l\'ouverture du topo hors ligne.';
	@override String get croquisExcluirTitulo => 'Supprimer ?';
	@override String croquisExcluirPergunta({required Object nome}) => 'Voulez-vous supprimer le topo hors ligne de ${nome} ?';
	@override String get croquisExcluidoToast => 'Topo supprimé.';
	@override String get croquisErroExcluirToast => 'Erreur lors de la suppression du topo.';
	@override String get croquisGuiaRemovidoToast => 'Topo retiré du stockage hors ligne.';
	@override String offlineSalvarComTamanho({required Object tamanho}) => 'Enregistrer hors ligne (${tamanho})';
	@override String get offlineSalvarSemTamanho => 'Enregistrer hors ligne';
	@override String get offlineModoOnlineTitulo => 'MODE EN LIGNE';
	@override String get offlineModoOnlineDesc => 'Vous naviguez via Internet. Enregistrez le topo complet pour l\'utiliser sans réseau au pied de la falaise.';
	@override String offlineBaixandoPct({required Object pct}) => 'TÉLÉCHARGEMENT (${pct} %)...';
	@override String get offlineSalvarParaPedraTitulo => 'ENREGISTRER POUR LA FALAISE ?';
	@override String offlineSalvarParaPedraCorpo({required Object nome}) => 'N\'oubliez pas : il n\'y a souvent pas de réseau au pied des parois. Pour consulter les topos et cotations de ${nome} hors ligne, enregistrez d\'abord le guide.';
	@override String get offlineSairSemSalvar => 'Quitter sans enregistrer';
	@override String get offlineSemConexaoTitulo => 'VOUS ÊTES HORS LIGNE';
	@override String offlineSemConexaoCorpo({required Object nome}) => 'Ce contenu fait partie du topo ${nome}, qui n\'est pas encore enregistré hors ligne sur votre appareil. Reconnectez-vous à Internet et réessayez pour l\'ouvrir.';
	@override String get offlineAindaSemConexao => 'Toujours hors ligne. Vérifiez votre connexion réseau et réessayez.';
	@override String get offlineTentandoConectar => 'Tentative de reconnexion...';
	@override String get croquisExplorarBtn => 'Explorer les topos';
	@override String resumoArmazenamentoComTamanho({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(qtd,
		one: '${qtd} topo enregistré • ${tamanho} sur l\'appareil',
		other: '${qtd} topos enregistrés • ${tamanho} sur l\'appareil',
	);
	@override String resumoArmazenamentoSemTamanho({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(qtd,
		one: '${qtd} topo enregistré sur l\'appareil',
		other: '${qtd} topos enregistrés sur l\'appareil',
	);
	@override String get ordenarRecentes => 'Ouverts récemment';
	@override String get ordenarMaiorTamanho => 'Plus volumineux';
	@override String get ordenarAlfabetica => 'Ordre alphabétique';
	@override String get selecionarBtn => 'Sélectionner';
	@override String get cancelarSelecaoBtn => 'Annuler';
	@override String get selecionarTodosBtn => 'Tout sélectionner';
	@override String get desmarcarTodosBtn => 'Tout désélectionner';
	@override String selecionadosContagem({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(qtd,
		zero: 'Aucun topo sélectionné',
		one: '${qtd} sélectionné',
		other: '${qtd} sélectionnés',
	);
	@override String excluirLoteComTamanhoBtn({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(qtd,
		one: 'Supprimer ${qtd} topo (libérer ${tamanho})',
		other: 'Supprimer ${qtd} topos (libérer ${tamanho})',
	);
	@override String excluirLoteSemTamanhoBtn({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(qtd,
		one: 'Supprimer ${qtd} topo',
		other: 'Supprimer ${qtd} topos',
	);
	@override String get excluirLoteDialogoTitulo => 'Supprimer les topos enregistrés ?';
	@override String excluirLoteDialogoPerguntaComTamanho({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(qtd,
		one: 'Voulez-vous supprimer ${qtd} topo enregistré et libérer ${tamanho} sur l\'appareil ?',
		other: 'Voulez-vous supprimer ${qtd} topos enregistrés et libérer ${tamanho} sur l\'appareil ?',
	);
	@override String excluirLoteDialogoPerguntaSemTamanho({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(qtd,
		one: 'Voulez-vous supprimer ${qtd} topo enregistré de l\'appareil ?',
		other: 'Voulez-vous supprimer ${qtd} topos enregistrés de l\'appareil ?',
	);
	@override String excluirLoteSucessoComTamanhoToast({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(qtd,
		one: '${qtd} topo supprimé (${tamanho} libérés).',
		other: '${qtd} topos supprimés (${tamanho} libérés).',
	);
	@override String excluirLoteSucessoSemTamanhoToast({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(qtd,
		one: '${qtd} topo supprimé.',
		other: '${qtd} topos supprimés.',
	);
	@override String excluirLoteFalhaParcialToast({required Object falhas}) => 'Certains topos n\'ont pas pu être supprimés (${falhas} en échec).';
	@override String get croquiEmDownloadBloqueado => 'Mise à jour en cours';
}

// Path: modalidades
class _Translations$modalidades$fr extends Translations$modalidades$pt_BR {
	_Translations$modalidades$fr._(TranslationsFr root) : this._root = root, super.internal(root);

	final TranslationsFr _root; // ignore: unused_field

	// Translations
	@override String get esportiva => 'Sportive';
	@override String get esportivas => 'Sportives';
	@override String get esportivasMinusculo => 'voies sportives';
	@override String get movel => 'Trad';
	@override String get moveis => 'Trad';
	@override String get moveisMinusculo => 'voies trad';
	@override String get movelTrad => 'Trad / Terrain d\'aventure';
	@override String get boulder => 'Bloc';
	@override String get boulders => 'Blocs';
	@override String get bouldersMinusculo => 'blocs';
	@override String get multienfiada => 'Grande voie';
	@override String get multienfiadas => 'Grandes voies';
	@override String get multiplasEnfiadasMinusculo => 'grandes voies';
	@override String get paredao => 'Big Wall / Grande voie';
	@override String get highline => 'Highline';
	@override String get highlines => 'Highlines';
	@override String get highlinesMinusculo => 'highlines';
	@override String get mista => 'Mixte';
	@override String get outro => 'Autre';
	@override String get outras => 'Autres';
	@override String get via => 'Voie';
	@override String get vias => 'Voies';
	@override String get viasMinusculo => 'voies';
	@override String get escaladaMinusculo => 'ligne';
	@override String get escaladasMinusculo => 'lignes';
	@override String get setorMinusculo => 'secteur';
	@override String get setoresMinusculo => 'secteurs';
	@override String get setoresCaixaAlta => 'SECTEURS';
	@override String deTotal({required Object qtd, required Object total, required Object plural}) => '${qtd} sur ${total} ${plural}';
	@override String get estiloAVista => 'À vue';
	@override String get estiloFlash => 'Flash';
	@override String get estiloTrabalhado => 'Après travail';
	@override String get estiloTentativa => 'Essai';
	@override String get estiloGuiado => 'En tête';
	@override String get estiloTopRope => 'Moulinette';
	@override String get estiloSolo => 'Solo';
	@override String get estiloTentativaSingular => 'essai';
	@override String get estiloTentativaPlural => 'essais';
	@override String get esportivaMinusculo => 'voie sportive';
	@override String get movelMinusculo => 'voie trad';
	@override String get boulderMinusculo => 'bloc';
	@override String get multienfiadaMinusculo => 'grande voie';
	@override String get multienfiadasMinusculo => 'grandes voies';
	@override String get highlineMinusculo => 'highline';
}

// Path: navegacao
class _Translations$navegacao$fr extends Translations$navegacao$pt_BR {
	_Translations$navegacao$fr._(TranslationsFr root) : this._root = root, super.internal(root);

	final TranslationsFr _root; // ignore: unused_field

	// Translations
	@override String get inicio => 'ACCUEIL';
	@override String get explorar => 'EXPLORER';
	@override String get meusCroquis => 'TOPOS';
	@override String get perfil => 'PROFIL';
	@override String get inicioCurto => 'Accueil';
	@override String get gps => 'GPS';
	@override String get mapaGlobalTitulo => 'Carte globale';
	@override String get qrTituloPagina => 'Scanner un QR Code';
	@override String get qrAponteCamera => 'Pointez la caméra vers le QR Code\ndu dépôt';
	@override String get gpsDesligadoUltimaConhecida => 'GPS désactivé ; centrage sur votre dernière position connue.';
	@override String get gpsAtiveAparelho => 'Activez le GPS de votre appareil pour centrer sur votre position.';
	@override String get gpsPermissaoNegada => 'Autorisation de localisation refusée.';
	@override String get gpsSinalIndisponivel => 'Impossible d\'obtenir un signal GPS pour le moment.';
}

// Path: perfil
class _Translations$perfil$fr extends Translations$perfil$pt_BR {
	_Translations$perfil$fr._(TranslationsFr root) : this._root = root, super.internal(root);

	final TranslationsFr _root; // ignore: unused_field

	// Translations
	@override String get escaladorPadrao => 'Grimpeur';
	@override String get editarBtn => 'Modifier le profil';
	@override String get metricaCadenas => 'CROIX';
	@override String get metricaTentativas => 'ESSAIS';
	@override String get metricaPicos => 'SITES';
	@override String get metricaVias => 'VOIES';
	@override String get entrarConta => 'Se connecter';
	@override String get minhaCaderneta => 'Mon carnet de croix';
	@override String get meusCroquisOffline => 'Mes topos hors ligne';
	@override String get dadosPrivacidade => 'Données et confidentialité';
	@override String get sair => 'Se déconnecter';
	@override String get excluirConta => 'Supprimer le compte';
	@override String get idCopiadoToast => 'ID public copié !';
	@override String get semConexaoExcluir => 'Aucune connexion Internet. Connectez-vous pour supprimer votre compte.';
	@override String get erroExcluirConta => 'Impossible de supprimer le compte pour le moment.';
	@override String get dialogEditarTitulo => 'Modifier le profil';
	@override String get alterarFoto => 'Changer la photo de profil';
	@override String get tirarFoto => 'Prendre une photo';
	@override String get escolherGaleria => 'Choisir dans la galerie';
	@override String get ajustarFotoTitulo => 'Ajuster la photo';
	@override String get ajustarFotoDica => 'Faites glisser et zoomez pour cadrer dans le cercle';
	@override String get confirmarFotoBtn => 'Utiliser la photo';
	@override String get nomeAtletaLabel => 'Nom du grimpeur';
	@override String get privacidadeTitulo => 'Données et confidentialité';
	@override String get privacidadeCorpo => 'Votre carnet est privé. Votes de cotation, commentaires et alertes utilisent uniquement votre ID public, sans exposer vos données personnelles.';
	@override String get idPublicoLabel => 'ID D\'AUTEUR PUBLIC (NANOID)';
	@override String get copiarIdTooltip => 'Copier l\'ID public';
	@override String get sairPergunta => 'Voulez-vous vraiment vous déconnecter ?';
	@override String get sairCorpo => 'Votre carnet et votre historique restent enregistrés en toute sécurité sur votre compte et reviendront à votre prochaine connexion. Vos topos hors ligne restent disponibles sur cet appareil.';
	@override String get completarTitulo => 'Compléter le profil';
	@override String get avisoNomePublico => 'Les autres utilisateurs pourront voir ce nom sur vos contributions, commentaires et votes.';
	@override String get usarAvatarPadrao => 'Utiliser l\'avatar Aresta par défaut';
	@override String get clubeAssociacaoLabel => 'Club ou association (facultatif)';
	@override String get clubeOutroLabel => 'Nom du club ou de l\'association';
	@override String get clubePesquisarHint => 'Filtrer un club ou une association...';
	@override String get nomeObrigatorioErro => 'Saisissez votre nom public d\'affichage (jusqu\'à 50 caractères).';
	@override String get concluirCadastroBtn => 'Enregistrer et continuer';
	@override String get privacidadeZonaPerigo => 'Zone de danger';
	@override String get excluirIntroducaoTitulo => 'Demander la suppression du compte';
	@override String get excluirIntroducaoCorpo => 'Rien n\'est effacé immédiatement. Votre compte est mis en pause 7 jours et vous pouvez annuler en vous reconnectant. Ensuite, tout est supprimé définitivement avec un e-mail de confirmation.';
	@override String get excluirOQueSeraApagadoTitulo => 'Ce qui sera supprimé après 7 jours';
	@override String get excluirPerdaEcossistema => 'Compte, profil et photo (Aresta Climb, Fixalog et Editor) — sessions déconnectées immédiatement.';
	@override String get excluirPerdaInteracoes => 'Votes, commentaires et alertes dans l\'app (masqués sous 30 min).';
	@override String get excluirPerdaCadernetaVazia => 'Votre carnet privé dans le cloud et sur cet appareil.';
	@override String excluirPerdaCadernetaComDados({required Object cadenas, required Object tentativas, required Object vias}) => 'Carnet privé (${cadenas} enchaînements · ${tentativas} essais · ${vias} voies).';
	@override String get excluirOQuePermaneceTitulo => 'Ce qui est conservé';
	@override String get excluirPermaneceContribuicoes => 'Les contributions publiques sur GitHub (ODbL 1.0 / MPL 2.0) y restent.';
	@override String get excluirPermaneceCroquisOffline => 'Les topos hors ligne restent sur cet appareil.';
	@override String get excluirCheckboxCiencia => 'Je comprends qu\'après 7 jours la suppression est irréversible.';
	@override String get excluirInstrucaoNome => 'Saisissez votre nom de profil pour confirmer :';
	@override String get excluirInstrucaoPalavraChave => 'Saisissez le mot ci-dessous pour confirmer :';
	@override String excluirCampoHint({required Object alvo}) => 'Saisissez « ${alvo} »';
	@override String get excluirBtnDefinitivo => 'Planifier la suppression sous 7 jours';
	@override String get excluirEmAndamento => 'Planification de la suppression...';
	@override String excluirAgendamentoConfirmado({required Object data}) => 'Suppression planifiée. Votre compte sera supprimé définitivement à partir du ${data}.';
	@override String get excluirSemContaAtiva => 'Aucun compte connecté actif à supprimer.';
	@override String get excluirPerfilNaoEncontrado => 'Profil public introuvable dans le cloud. Complétez votre profil ou réessayez.';
	@override String get carenciaTitulo => 'Suppression du compte planifiée';
	@override String carenciaSubtitulo({required Object data}) => 'Votre compte sera supprimé définitivement à partir du ${data}.';
	@override String get carenciaCorpo => 'Pendant le délai de grâce de 7 jours, vos contributions dans l\'app restent masquées et l\'accès est bloqué jusqu\'à l\'annulation ou la déconnexion. Un e-mail de confirmation sera envoyé une fois la suppression terminée.';
	@override String get carenciaCancelarBtn => 'Annuler la suppression et revenir à l\'app';
	@override String get carenciaCancelando => 'Annulation de la suppression...';
	@override String get carenciaSairBtn => 'Se déconnecter';
	@override String get carenciaContaJaExcluida => 'Ce compte a déjà été supprimé définitivement et ne peut plus être restauré. Déconnectez-vous pour continuer sans compte.';
	@override String get carenciaSessaoExpirada => 'Votre session a expiré. Déconnectez-vous puis reconnectez-vous pour annuler la suppression.';
	@override String get carenciaSemConexao => 'Aucune connexion Internet. Connectez-vous pour annuler la suppression ou déconnectez-vous.';
	@override String get carenciaErroTecnico => 'Impossible d\'annuler la suppression pour le moment. Réessayez dans quelques instants.';
	@override String get secaoContaEscaladas => 'COMPTE ET ESCALADES';
	@override String get secaoAplicativoComunidade => 'APPLICATION ET COMMUNAUTÉ';
	@override String get conviteLoginSubtitulo => 'Synchronisez votre carnet dans le cloud et participez avec vos votes, alertes et commentaires.';
}

// Path: pico
class _Translations$pico$fr extends Translations$pico$pt_BR {
	_Translations$pico$fr._(TranslationsFr root) : this._root = root, super.internal(root);

	final TranslationsFr _root; // ignore: unused_field

	// Translations
	@override String get compartilharTooltip => 'Partager le site';
	@override String get excluirGuiaTooltip => 'Supprimer le topo hors ligne';
	@override String get buscarBoulderTooltip => 'Rechercher un bloc';
	@override String get buscarViaTooltip => 'Rechercher une voie';
	@override String get cardSetoresTitulo => 'Secteurs & Lignes';
	@override String get cardSetoresSubtitulo => 'Explorez les secteurs, voies et blocs avec filtres et cartes intégrées';
	@override String get cardExplorarTitulo => 'Découvrir le site';
	@override String get cardExplorarSubtitulo => 'Accès, cartes générales du topo, météo et informations pratiques.';
	@override String get cardRegrasTitulo => 'Règles et recommandations';
	@override String get cardRegrasSubtitulo => 'Règles de préservation écologique, sécurité de base, éthique et bon voisinage.';
	@override String get cardComunidadeTitulo => 'Communauté';
	@override String get cardComunidadeSubtitulo => 'Réseaux sociaux, groupe WhatsApp, sponsors et commerces locaux.';
	@override String get cardCreditosSubtitulo => 'Découvrez les auteurs, contributeurs et remerciements.';
	@override String get voltarMapaSetor => 'Retour à la carte du secteur';
	@override String croquiPor({required Object autores}) => 'Topo par ${autores}';
	@override String get infoLocal => 'Informations sur le site';
	@override String get campoNome => 'Nom';
	@override String get campoEstado => 'État / Région';
	@override String get maisInfoSecao => 'Plus d\'informations';
	@override String get mapasGerais => 'Cartes générales';
	@override String get nenhumElemento => 'Aucun élément disponible.';
	@override String get buscarBoulderHint => 'Rechercher un bloc (ex. V4) ou un secteur...';
	@override String get buscarEscaladaHint => 'Rechercher une ligne (ex. 7a) ou un secteur...';
	@override String dificuldadePrefixo({required Object grau}) => 'Cotation : ${grau}';
	@override String get ultimaAtualizacaoNaoInformada => 'Dernière mise à jour : inconnue';
	@override String ultimaAtualizacaoHoje({required Object hora}) => 'Dernière mise à jour : aujourd\'hui à ${hora}';
	@override String ultimaAtualizacaoOntem({required Object hora}) => 'Dernière mise à jour : hier à ${hora}';
	@override String ultimaAtualizacaoData({required Object data, required Object hora}) => 'Dernière mise à jour : le ${data} à ${hora}';
	@override String get subExplorarTitulo => 'DÉCOUVRIR LE SITE';
	@override String get subIntroSubtitulo => 'Présentation générale et introduction au site.';
	@override String get subSobreLocal => 'À propos du site';
	@override String get subSobreLocalSubtitulo => 'Histoire du massif, ouvertures pionnières et particularités locales.';
	@override String get subComoChegar => 'Comment s\'y rendre';
	@override String get subComoChegarSubtitulo => 'Instructions d\'accès et marche d\'approche jusqu\'au pied de la paroi.';
	@override String get subAbrirMaps => 'Ouvrir dans Google Maps';
	@override String get subAbrirMapsSubtitulo => 'Voir la position et lancer l\'itinéraire jusqu\'au site.';
	@override String get subExtrasSubtitulo => 'Informations complémentaires sur le site.';
	@override String get subComunidadeTitulo => 'COMMUNAUTÉ';
	@override String get subInformacoes => 'Informations';
	@override String get subAssociacaoLocal => 'Association locale';
	@override String get subParceiros => 'Partenaires';
	@override String get subComercioLocal => 'Commerces locaux';
	@override String get subApoieTitulo => 'SOUTENIR LE SITE';
	@override String get subDoacaoPix => 'Faire un don via Pix';
	@override String subDoacaoPixSubtitulo({required Object chave}) => 'Aidez à financer des plaquettes et relais en inox.\nClé Pix : ${chave}';
	@override String get subPixCopiadoToast => 'Clé Pix copiée dans le presse-papiers !';
	@override String get subProdutos => 'Produits du site';
	@override String get subPatrocinador => 'Devenir sponsor';
	@override String get subPatrocinadorSubtitulo => 'Associez votre marque de façon éthique et écologique à l\'escalade.';
	@override String get subEnviarInfo => 'Envoyer une information';
	@override String get subEnviarInfoSubtitulo => 'Contribuez en proposant de nouvelles voies ou des corrections.';
	@override String get regrasTitulo => 'RÈGLES ET RECOMMANDATIONS';
	@override String get regrasVazio => 'Aucune règle spécifique enregistrée pour ce site pour le moment. Merci de respecter les règles habituelles d\'éthique et de préservation de la nature.';
	@override String get gpsEmBreve => 'Fonctionnalités GPS bientôt disponibles';
	@override String get setorTituloPagina => 'SECTEURS & LIGNES';
	@override String get setorCompartilharTooltip => 'Partager le secteur';
	@override String get setorCompartilharGrupoTooltip => 'Partager la zone';
	@override String get setorNenhumSetorDisponivel => 'Aucun secteur disponible.';
	@override String get setorNenhumaViaDisponivel => 'Aucune voie disponible.';
	@override String get setorNenhumBoulderDisponivel => 'Aucun bloc disponible.';
	@override String get setorNenhumSetorCadastrado => 'Aucun secteur ni ligne enregistré pour ce site pour le moment.';
	@override String get setorNenhumSetorFiltrado => 'Aucun secteur trouvé avec les filtres sélectionnés.';
	@override String get setorNenhumaEscaladaFiltrada => 'Aucune ligne trouvée avec les filtres sélectionnés.';
	@override String get setorVerNoCroqui => 'Voir sur le topo';
	@override String setorAbrirCroquiSemantics({required Object nome}) => 'Ouvrir le topo du secteur ${nome}';
	@override String get filtroPadrao => 'PAR DÉFAUT';
	@override String get filtroPadraoMisto => 'Par défaut';
	@override String get filtroGrau => 'COTATION';
	@override String get filtroGrauMisto => 'Cotation';
	@override String get filtroAlfabetico => 'ALPHABÉTIQUE';
	@override String get filtroLocalizacao => 'Localisation';
	@override String get filtroConquistaAutores => 'Ouverture (Ouvreurs)';
	@override String get filtroApenasClassicas => 'Classiques uniquement (★)';
	@override String get filtroClassicas => 'Classiques (★)';
	@override String get filtroModalidadeInativa => 'Discipline inactive';
	@override String filtroTodosGrausFaixa({required Object min, required Object max}) => 'Toutes les cotations (${min} à ${max})';
	@override String get filtroTodosGraus => 'Toutes les cotations';
	@override String filtroGrauUnico({required Object grau}) => 'Cotation : ${grau}';
	@override String filtroGrauFaixa({required Object min, required Object max}) => 'Cotation : ${min} à ${max}';
	@override String get filtroConectorA => 'à';
	@override String get filtroFaixaGrauVias => 'Plage de cotations (Voies)';
	@override String get filtroFaixaGrauBoulders => 'Plage de cotations (Blocs)';
	@override String get filtroFaixaGrau => 'Plage de cotations';
	@override String get filtroAddSetorOuGrupo => 'Ajouter un secteur ou une zone...';
	@override String get filtroAddSetor => 'Ajouter un secteur...';
	@override String get filtroTodosSetoresGruposAdd => 'Tous les secteurs et zones ont été ajoutés';
	@override String get filtroTodosSetoresAdd => 'Tous les secteurs ont été ajoutés';
	@override String get filtroNenhumLocalAtual => 'Aucun lieu dans les filtres actuels';
	@override String get filtroNenhumSetorAtual => 'Aucun secteur dans les filtres actuels';
	@override String get filtroAddConquistador => 'Ajouter un ouvreur...';
	@override String get filtroTodosConquistadoresAdd => 'Tous les ouvreurs ont été ajoutés';
	@override String get filtroNenhumConquistadorAtual => 'Aucun ouvreur dans les filtres actuels';
	@override String croquiMapasInterativosContagem({required Object n}) => 'Topos interactifs (${n})';
	@override String get croquiAbrirMapaInterativo => 'Ouvrir le topo interactif';
	@override String get croquiTituloPagina => 'Topo interactif';
	@override String get croquiMaisInfo => 'Plus d\'infos';
	@override String get croquiVerMapas => 'Voir les cartes';
	@override String get croquiIrParaSetor => 'Aller au secteur';
	@override String get croquiIrParaGrupo => 'Aller à la zone';
	@override String get croquiCentralizarTooltip => 'Centrer l\'image';
	@override String croquiPaginacaoDe({required Object atual, required Object total}) => '${atual} sur ${total}';
	@override String get filtroSecaoFiltros => 'FILTRES';
	@override String get filtroModalidadesTitulo => 'Disciplines';
	@override String get setorNenhumaEscaladaFiltrosAtuais => 'Aucune ligne trouvée avec les filtres actuels.';
	@override String filtrosAtivos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(n,
		one: '1 actif',
		other: '${n} actifs',
	);
}

// Path: sistema
class _Translations$sistema$fr extends Translations$sistema$pt_BR {
	_Translations$sistema$fr._(TranslationsFr root) : this._root = root, super.internal(root);

	final TranslationsFr _root; // ignore: unused_field

	// Translations
	@override String get modoExperimentalAtivo => 'MODE EXPÉRIMENTAL ACTIF';
	@override String get sair => 'QUITTER';
	@override String get sessaoPreviaEncerradaTitulo => 'Session d\'aperçu terminée';
	@override String get sessaoPreviaEncerradaCorpo => 'La connexion avec l\'Éditeur Desktop a pris fin. Comme le mode aperçu est temporaire, nous avons automatiquement restauré le catalogue officiel d\'Aresta Climb pour que vous puissiez continuer à naviguer.';
	@override String get faseBetaTitulo => 'Phase bêta ouverte';
	@override String get faseBetaIntro => 'Aresta Climb est une initiative indépendante en développement actif avec la communauté des grimpeurs.';
	@override String get faseBetaItem1Titulo => 'Nouveaux secteurs et topos en continu';
	@override String get faseBetaItem1Corpo => 'Notre base de voies, blocs, topos et cartes s\'enrichit et se met à jour régulièrement.';
	@override String get faseBetaItem2Titulo => 'Fonctionnalités en évolution constante';
	@override String get faseBetaItem2Corpo => 'Des filtres avancés, des outils de navigation et des améliorations de performances sont en préparation.';
	@override String get faseBetaItem3Titulo => 'Construction communautaire';
	@override String get faseBetaItem3Corpo => 'Votre expérience sur le rocher est essentielle pour affiner les détails et prioriser ce qui compte vraiment.';
	@override String get instagramOficial => 'Instagram officiel';
	@override String get comunidadeWhatsapp => 'Communauté sur WhatsApp';
	@override String get enviarSugestao => 'Envoyer une suggestion';
	@override String rodapeVersaoBeta({required Object versao}) => 'Aresta Climb v${versao} (Bêta ouverte)';
	@override String get atualizeParaBaixar => 'Mettez à jour Aresta pour recommencer à télécharger et synchroniser les topos.';
	@override String get atualizacaoRecomendada => 'Mise à jour recommandée : une nouvelle version est disponible.';
	@override String get atualizar => 'METTRE À JOUR';
	@override String get atualizacaoNecessaria => 'MISE À JOUR\nREQUISE';
	@override String get versaoAntigaCorpo => 'Votre version d\'Aresta est trop ancienne et n\'est plus prise en charge. Pour continuer à utiliser l\'application et explorer les topos, veuillez la mettre à jour depuis la boutique.';
	@override String get atualizarAgora => 'METTRE À JOUR MAINTENANT';
	@override String previaFalhaConectar({required Object codigo}) => 'Impossible de se connecter à la session d\'aperçu « ${codigo} ».';
	@override String deepLinkNaoEncontrado({required Object uid}) => 'Impossible de trouver la voie ou le secteur correspondant au code « ${uid} ». Vérifiez votre connexion Internet ou téléchargez d\'abord le site.';
	@override String get migracaoVerificando => 'Vérification de la connexion Internet...';
	@override String get migracaoBaixando => 'Téléchargement du nouveau catalogue de topos...';
	@override String get migracaoErro => 'Impossible de mettre à jour la base de données. Vérifiez votre connexion Internet.';
	@override String get migracaoTitulo => 'MISE À JOUR DE LA BASE DE DONNÉES';
	@override String get migracaoCorpo => 'Cette nouvelle version de l\'application inclut des mises à jour structurelles du catalogue de topos et nécessite une synchronisation unique par Internet.';
	@override String get migracaoTentarNovamente => 'Réessayer';
	@override String get confirmarPreviaTitulo => 'Passer en mode expérimental ?';
	@override String confirmarPreviaCorpo({required Object alvo}) => 'Vous êtes sur le point de connecter l’application à la session ou au serveur expérimental « ${alvo} ». Voulez-vous continuer ?';
}

// Path: traducao_croqui
class _Translations$traducao_croqui$fr extends Translations$traducao_croqui$pt_BR {
	_Translations$traducao_croqui$fr._(TranslationsFr root) : this._root = root, super.internal(root);

	final TranslationsFr _root; // ignore: unused_field

	// Translations
	@override String get traduzidoPorIa => 'Traduit par IA';
	@override String get traducaoDesatualizada => 'La traduction peut être obsolète';
	@override String get verOriginal => 'Voir l\'original';
	@override String get verTraducao => 'Voir la traduction';
	@override String originalEm({required Object idioma}) => 'Original (${idioma})';
	@override String get seloIaComAcao => 'Traduit par IA · Voir l\'original';
	@override String get seloDesatualizadaComAcao => 'Traduction peut-être obsolète · Voir l\'original';
	@override String seloExibindoOriginalComAcao({required Object idioma}) => 'Original (${idioma}) · Voir la traduction';
}

// Path: via
class _Translations$via$fr extends Translations$via$pt_BR {
	_Translations$via$fr._(TranslationsFr root) : this._root = root, super.internal(root);

	final TranslationsFr _root; // ignore: unused_field

	// Translations
	@override String get classica => 'CLASSIQUE';
	@override String get grauMaximo => 'COTATION MAX';
	@override String get grauOficial => 'COTATION OFFICIELLE';
	@override String get consensoComunidade => 'CONSENSUS COMMUNAUTAIRE';
	@override String get semVotos => 'Aucun vote';
	@override String nAvaliacoes({required Object n}) => '${n} évaluations';
	@override String distribuicaoVotos({required Object n}) => 'RÉPARTITION DES VOTES (${n})';
	@override String get grauJustoCurto => 'Juste';
	@override String get grauJustoZero => 'Cotation juste (0)';
	@override String grauJustoComNota({required Object grau}) => 'Juste (${grau})';
	@override String get registreParaAvaliar => 'Enregistrez votre ascension pour évaluer';
	@override String confirmamGrauPct({required Object pct}) => '${pct} % confirment la cotation';
	@override String sugeremGrauPct({required Object pct, required Object sinal}) => '${pct} % suggèrent ${sinal}';
	@override String linhaNumero({required Object n}) => 'Ligne n° ${n}';
	@override String get verNoCroquiInterativo => 'VOIR SUR LE TOPO INTERACTIF';
	@override String get compartilharTooltip => 'Partager la ligne';
	@override String get reportarAlertaTooltip => 'Signaler une alerte de sécurité';
	@override String get alertaRegistradoToast => 'Alerte de sécurité enregistrée !';
	@override String get comentarioAtualizadoToast => 'Commentaire mis à jour !';
	@override String get comentarioExcluidoToast => 'Commentaire supprimé.';
	@override String ancoragemPrefixo({required Object tipo}) => 'Relais : ${tipo}';
	@override String enfiadasContagem({required Object n}) => 'LONGUEURS (${n})';
	@override String protecoesAbrev({required Object n}) => '${n} points';
	@override String movelPrefixo({required Object equip}) => 'Trad : ${equip}';
	@override String get historicoConquista => 'HISTORIQUE & OUVERTURE';
	@override String get conquistadores => 'OUVREURS / ÉQUIPEURS';
	@override String get abertura => 'OUVERTURE';
	@override String get manutencao => 'RÉÉQUIPEMENT / ENTRETIEN';
	@override String apoieManutencaoPix({required Object chave}) => 'Soutenir le rééquipement (Copier Pix : ${chave})';
	@override String get pixManutencaoCopiadoToast => 'Clé Pix copiée dans le presse-papiers !';
	@override String videosBetasContagem({required Object n}) => 'VIDÉOS & MÉTHODES (${n})';
	@override String betasComunidadeContagem({required Object n}) => 'MÉTHODES DE LA COMMUNAUTÉ (${n})';
	@override String get editarComentarioTooltip => 'Modifier le commentaire';
	@override String get excluirComentarioTooltip => 'Supprimer le commentaire';
	@override String get editarComentarioTitulo => 'Modifier le commentaire';
	@override String get editarComentarioSubtitulo => 'Mettez à jour votre note ou méthode publique sur cette ligne.';
	@override String get excluirComentarioTitulo => 'Supprimer le commentaire ?';
	@override String get excluirComentarioCorpo => 'Votre commentaire public sera définitivement supprimé de cette ligne.';
	@override String get projeto => 'Projet';
	@override String mediaPrefixo({required Object media}) => 'Moy. ${media}';
	@override String artificialLivre({required Object art, required Object livre}) => 'Artificiel ${art} (${livre} en libre)';
	@override String artificialPuro({required Object art}) => 'Artificiel ${art}';
	@override String get guiaOficialConquistador => 'Topo officiel / Ouvreur';
	@override String get specExtensao => 'LONGUEUR';
	@override String get specParede => 'PAROI';
	@override String get specExposicao => 'EXPOSITION';
	@override String get specEnfiadas => 'LONGUEURS';
	@override String get specComprimento => 'LONGUEUR TOTALE';
	@override String get specMaiorEnfiada => 'PLUS GRANDE LONGUEUR';
	@override String get specDuracao => 'DURÉE';
	@override String get specTipo => 'TYPE';
	@override String get specDistancia => 'DISTANCE';
	@override String get specAltura => 'HAUTEUR';
	@override String get specProtecoes => 'POINTS';
	@override String get secaoDescricao => 'Description';
	@override String get secaoPecasMoveis => 'Matériel trad';
	@override String get secaoRackEquipamento => 'Matériel & Rack';
	@override String get secaoDescricaoAcesso => 'Description de l\'approche';
	@override String get secaoDescricaoAncoragem => 'Description du relais';
	@override String enfiadaNumero({required Object n}) => 'Longueur ${n}';
	@override String betaEmOrigem({required Object origem}) => 'Méthode sur ${origem}';
	@override String get assistirVideoBeta => 'Regarder la vidéo de méthode';
	@override String get video => 'Vidéo';
	@override String get consensoEmFormacao => 'En formation';
	@override String minimoVotosConsenso({required Object minimo, required Object atual}) => 'Minimum ${minimo} votes (${atual}/${minimo})';
}

// Path: comunidade.timeResumos
class _Translations$comunidade$timeResumos$fr extends Translations$comunidade$timeResumos$pt_BR {
	_Translations$comunidade$timeResumos$fr._(TranslationsFr root) : this._root = root, super.internal(root);

	final TranslationsFr _root; // ignore: unused_field

	// Translations
	@override String get eduardo => 'A développé l\'expérience de l\'application Aresta — incluant le globe interactif 3D/2D et les cartes hors ligne, la navigation par sites, secteurs et topos, le profil et le carnet du grimpeur, les alertes communautaires de sécurité, le support multilingue ainsi que les couches météo et incendies.';
	@override String get evandro => 'A dirigé le marketing, la communication et la croissance d\'Aresta — gérant les comptes Instagram et LinkedIn du projet, créant la page d\'accueil arestaclimb.com, documentant l\'orientation produit et les profils de grimpeurs, et rédigeant l\'étude Aresta Intelligence sur les profils d\'utilisateurs et perspectives futures.';
	@override String get lorena => 'A façonné l\'identité visuelle et le design d\'interface d\'Aresta — définissant la palette de couleurs, créant le prototype qui a établi l\'apparence actuelle de l\'application, menant une seconde phase de prototypage dédiée à l\'ergonomie et apportant des propositions de design continues dans toute l\'app.';
	@override String get renato => 'A conçu l\'architecture technique de bout en bout de l\'écosystème Aresta — développant le moteur de synchronisation hors ligne, les contrats de données et API, les services backend, l\'éditeur de topos desktop et web ainsi que les pipelines automatisés du catalogue d\'escalade et d\'intégration continue.';
}

/// The flat map containing all translations for locale <fr>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on TranslationsFr {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'alerta.prefixoSemantics' => ({required Object rotulo}) => 'Alerte : ${rotulo}',
			'alerta.faunaTitulo' => 'Faune',
			'alerta.faunaDesc' => 'Abeilles, guêpes, serpents, oiseaux nicheurs ou autres animaux dans la voie.',
			'alerta.rochaInstavelTitulo' => 'Rocher ou prise instable',
			'alerta.rochaInstavelDesc' => 'Bloc instable, écaille fragile ou prise sur le point de casser.',
			'alerta.protecaoPrecariaTitulo' => 'Équipement défectueux',
			'alerta.protecaoPrecariaDesc' => 'Plaquette qui tourne, corrosion sévère ou relais endommagé.',
			'alerta.exposicaoTitulo' => 'Exposition E4+',
			'alerta.exposicaoDesc' => 'Passage très engagé (E4+), risque de retour au sol ou points espacés.',
			'alerta.criadoPorVoce' => 'SIGNALÉ PAR VOUS',
			'alerta.confirmadoMaisUm' => 'CONFIRMÉ (+1)',
			'alerta.reportadoPorEm' => ({required Object autor, required Object data, required Object n}) => 'Signalé par ${autor} le ${data} • confirmé ${n}x',
			'alerta.entreParaConfirmar' => 'Connectez-vous depuis l\'onglet Profil pour confirmer ou mettre à jour cette alerte.',
			'alerta.aindaEstaLa' => 'Toujours présent ?',
			'alerta.naoJaResolveu' => 'Non, c\'est résolu',
			'alerta.reportadoPorVoceCheck' => '✓ Signalé par vous',
			'alerta.confirmadoPorVoceCheck' => '✓ Confirmé par vous',
			'alerta.simAindaEstaLa' => 'Oui, toujours là',
			'alerta.editarBtn' => 'Modifier l\'alerte',
			'alerta.excluirBtn' => 'Supprimer l\'alerte',
			'alerta.resolvidoToast' => 'Alerte marquée comme résolue.',
			'alerta.resolvidoNaViaToast' => ({required Object nome}) => 'Alerte sur ${nome} marquée comme résolue.',
			'alerta.atualizadoToast' => 'Alerte mise à jour !',
			'alerta.falhaAtualizarToast' => 'Impossible de mettre à jour cette alerte.',
			'alerta.excluidoToast' => 'Alerte supprimée.',
			'alerta.editarModalTitulo' => 'Modifier l\'alerte sur la voie',
			'alerta.reportarModalTitulo' => 'Signaler une alerte sur la voie',
			'alerta.editarModalSub' => 'Mettez à jour la catégorie ou les détails de cette alerte de sécurité.',
			'alerta.reportarModalSub' => 'Prévenez les autres grimpeurs des dangers immédiats sur cette ligne.',
			'alerta.detalheLabel' => 'Détail rapide (facultatif)',
			'alerta.detalheHint' => 'Ex. : Ruche près de la 3e dégaine',
			'alerta.enviarBtn' => 'Envoyer l\'alerte',
			'alerta.excluirModalTitulo' => 'Supprimer l\'alerte ?',
			'alerta.excluirModalCorpo' => 'Cette alerte de sécurité sera définitivement supprimée de la ligne.',
			'alerta.resolvidoStatus' => 'Résolue',
			'alerta.marcarResolvido' => 'Marquer comme résolue',
			'alerta.ativoConfirmacoes' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(n, one: 'Active • 1 confirmation', other: 'Active • ${n} confirmations', ), 
			'auth.entrarTitulo' => 'Se connecter à votre compte',
			'auth.entrarSubtitulo' => 'Connectez-vous sans mot de passe avec votre compte social ou un code à 6 chiffres envoyé par e-mail pour synchroniser votre carnet de croix.',
			'auth.continuarGoogle' => 'Continuer avec Google',
			'auth.continuarApple' => 'Continuer avec Apple',
			'auth.continuarEmail' => 'Continuer avec un e-mail',
			'auth.voltarOpcoesLogin' => 'Autres options de connexion',
			'auth.emailLabel' => 'E-mail',
			'auth.aguardeSegundos' => ({required Object s}) => 'Patientez ${s} s',
			'auth.receberCodigoEmail' => 'Recevoir un code par e-mail',
			'auth.codigo6DigitosLabel' => 'Code d\'accès',
			'auth.confirmarCodigo' => 'Valider le code',
			'auth.reenviarComSegundos' => ({required Object s}) => 'Renvoyer le code (${s} s)',
			'auth.reenviarCodigo' => 'Renvoyer le code',
			'auth.usarOutroEmail' => 'Utiliser un autre e-mail',
			'auth.limiteTemporario' => ({required Object s}) => 'Limite temporaire atteinte. Patientez ${s} s avant de demander un autre code.',
			'auth.codigoEnviadoPara' => ({required Object email}) => 'Nous avons envoyé un code d\'accès à ${email}. Vérifiez votre boîte de réception et vos spams.',
			'auth.erroEnviarCodigo' => 'Impossible d\'envoyer le code d\'accès. Veuillez réessayer.',
			'auth.erroValidarCodigo' => 'Impossible de valider le code d\'accès. Veuillez réessayer.',
			'auth.erroGoogle' => 'Impossible de se connecter avec Google. Veuillez réessayer.',
			'auth.semContaGoogleDispositivo' => 'Aucun compte Google trouvé sur cet appareil. Ajoutez un compte Google dans les paramètres de votre appareil ou connectez-vous avec un code par e-mail.',
			'auth.erroApple' => 'Impossible de se connecter avec Apple. Veuillez réessayer.',
			'auth.semConexao' => 'Aucune connexion Internet. Vérifiez votre réseau et réessayez.',
			'auth.srvChaveInvalida' => 'Clé d\'accès du serveur invalide. Veuillez réessayer.',
			'auth.srvCodigoExpirado' => 'Le code d\'accès a expiré ou est invalide.',
			'auth.srvEmailInvalido' => 'Veuillez saisir une adresse e-mail valide.',
			'auth.srvProvedorDesabilitado' => 'Ce fournisseur d\'authentification n\'est pas activé sur le serveur.',
			'auth.srvCredencialInvalida' => 'Impossible de valider les identifiants natifs sur le serveur.',
			'auth.srvLimiteEnvio' => 'Limite d\'envoi de codes atteinte. Patientez quelques instants et réessayez.',
			'auth.srvSessaoExpirada' => 'Votre session a expiré. Veuillez vous reconnecter.',
			'auth.srvContaSuspensa' => 'Ce compte a été suspendu ou désactivé.',
			'auth.srvCancelado' => 'Connexion annulée par le grimpeur.',
			'auth.validacaoCodigo6Digitos' => 'Saisissez le code numérique de 6 à 8 chiffres envoyé par e-mail.',
			'auth.servicoIndisponivel' => 'Service d\'authentification indisponible pour le moment.',
			'auth.srvCooldownApos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(n, one: 'Pour des raisons de sécurité, vous ne pouvez demander un nouveau code qu\'après 1 seconde.', other: 'Pour des raisons de sécurité, vous ne pouvez demander un nouveau code qu\'après ${n} secondes.', ), 
			'auth.srvCooldownCada' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(n, one: 'Pour des raisons de sécurité, vous ne pouvez demander un nouveau code qu\'une fois par seconde.', other: 'Pour des raisons de sécurité, vous ne pouvez demander un nouveau code que toutes les ${n} secondes.', ), 
			'caderneta.estatClimaTituloPagina' => 'SOURCES ET VALIDATION MÉTÉO',
			'caderneta.estatClimaSubtituloHeroi' => 'La précision de la couche météo et incendies est en cours de validation face aux stations météorologiques (INMET) et aux pluviomètres (CEMADEN). Nous ne publierons un taux de fiabilité que lorsqu\'il pourra être reproduit à partir des données.',
			'caderneta.estatClimaSecaoFontesTitulo' => 'SOURCES DE DONNÉES UTILISÉES',
			'caderneta.estatClimaGrupoFontesMeteo' => '4 SOURCES MÉTÉO, PLUVIOMÈTRES, RADAR ET INCENDIES',
			'caderneta.estatClimaGrupoFontesNasa' => '3 RESSOURCES PUBLIQUES DE MISSIONS DE LA NASA',
			'caderneta.estatClimaFonteRainViewerDesc' => 'Mosaïque prioritaire de radars Doppler terrestres (z=7, ~1,1 km/px) et masque officiel de portée pour les cellules convectives réelles.',
			'caderneta.estatClimaFonteCemadenDesc' => 'Réseau national brésilien de pluviomètres automatiques à augets basculeurs au sol avec relevés physiques toutes les 10 minutes, captant même les pluies basses sous le faisceau radar.',
			'caderneta.estatClimaFonteInpeDesc' => 'Programme BDQueimadas de l\'INPE pour le suivi quotidien des foyers de chaleur dans les biomes brésiliens.',
			'caderneta.estatClimaFonteFirmsDesc' => 'Capteurs thermiques orbitaux VIIRS (375 m) et MODIS (1 km) des missions Suomi NPP, NOAA-20 et Aqua/Terra.',
			'caderneta.estatClimaFonteSrtmDesc' => 'Shuttle Radar Topography Mission (30 m prétraité hors ligne + Supabase) pour l\'altitude réelle, l\'ombrage du relief et les courbes de niveau.',
			'caderneta.estatClimaFonteBlueMarbleDesc' => 'Mosaïque satellitaire terrestre Next Generation de la NASA utilisée pour la texture du globe.',
			'caderneta.estatClimaAvisoFinal' => 'Les microclimats de paroi, les infiltrations dans les fissures, l\'orientation au soleil et le vent local influencent le séchage réel du rocher. Évaluez toujours les conditions sur place.',
			'caderneta.tituloPagina' => 'MON CARNET DE CROIX',
			'caderneta.ascensaoAtualizadaToast' => 'Ascension mise à jour dans le carnet !',
			'caderneta.viaIndisponivelOffline' => 'Ligne indisponible hors ligne pour le moment.',
			'caderneta.totalCadenas' => 'Total d\'enchaînements',
			'caderneta.taxaAVistaFlash' => 'Taux À vue / Flash',
			'caderneta.maiorGrauVias' => 'Plus dure (Voies)',
			'caderneta.maiorGrauBoulders' => 'Plus dur (Blocs)',
			'caderneta.piramideTitulo' => 'Pyramide de cotations',
			'caderneta.nenhumaAscensaoModalidade' => 'Aucune ascension enregistrée dans cette discipline.',
			'caderneta.historicoContagem' => ({required Object n}) => 'Historique des ascensions (${n})',
			'caderneta.meusAlertasContagem' => ({required Object n}) => 'Mes alertes sur le rocher (${n})',
			'caderneta.nenhumaAscensaoAinda' => 'Aucune ascension enregistrée',
			'caderneta.nenhumaAscensaoSub' => 'Les enchaînements enregistrés sur les fiches de voies apparaîtront ici.',
			'caderneta.editarAscensaoTooltip' => 'Modifier l\'ascension',
			'caderneta.excluirAscensaoTooltip' => 'Supprimer l\'ascension',
			'caderneta.excluirAscensaoTitulo' => 'Supprimer l\'ascension ?',
			'caderneta.excluirAscensaoCorpo' => 'Cette action supprimera définitivement cette ascension de votre carnet.',
			'caderneta.estiloEsportivoLabel' => 'Style d\'ascension',
			'caderneta.tentativasPegasLabel' => 'Essais',
			'caderneta.dataAscensaoLabel' => 'Date de l\'ascension',
			'caderneta.notasPrivadasLabel' => 'Notes privées (Crux / Méthodes)',
			'caderneta.notasPrivadasHint' => 'Ex. : Crux au 3e point avec talon gauche, prévoir une dégaine longue...',
			'caderneta.cadenaSalvaToast' => 'Enchaînement enregistré dans le carnet !',
			'caderneta.tentativaSalvaToast' => 'Essai enregistré dans le carnet !',
			'caderneta.contribuicaoPublica' => 'CONTRIBUTION PUBLIQUE',
			'caderneta.percepcaoGrau' => 'Ressenti sur la cotation de la ligne :',
			'caderneta.betaOpcionalLabel' => 'Méthode communautaire (facultatif)',
			'caderneta.betaOpcionalHint' => 'Ex. : Rallonger la 3e dégaine ; belle méthode par la gauche au crux.',
			'caderneta.conecteParaContribuir' => 'Connectez-vous depuis l\'onglet Profil pour partager vos votes et méthodes publiques avec la communauté.',
			'caderneta.editarModalTitulo' => 'Modifier l\'ascension',
			'caderneta.registrarModalTitulo' => 'Enregistrer une ascension',
			'caderneta.salvarEContribuir' => 'Enregistrer et partager',
			'caderneta.salvarNaCaderneta' => 'Enregistrer dans le carnet',
			'caderneta.encadenadaEm' => ({required Object data, required Object estilo}) => 'Enchaînement le ${data} (${estilo})',
			'caderneta.tentativaEm' => ({required Object data}) => 'Essai le ${data}',
			'caderneta.novaAscensaoBtn' => 'Nouvelle ascension / Essai',
			'caderneta.registrarCadenaBtn' => 'Enregistrer un enchaînement / Essai',
			'caderneta.verNaCaderneta' => 'Voir dans le carnet',
			'caderneta.votoGrauSomenteCadena' => 'Enregistrez un enchaînement (À vue, Flash ou Après travail) pour voter sur la cotation de la voie.',
			'clima.seco' => 'Sec',
			'clima.possivelmenteUmido' => 'Possiblement humide',
			'clima.rochaSecaSemChuva' => 'Probablement sec · Pas de pluie à proximité (4 jours)',
			'clima.chuvaProximaHoje' => ({required Object data}) => 'pluie à proximité aujourd\'hui (${data})',
			'clima.notaJanelaQuatroDias' => 'Fenêtre prudente de 4 jours réinitialisée à chaque pluie dans la région. Vérifiez l\'état du rocher sur place.',
			'clima.notaEstimativaSatelite' => 'Basé sur le pluviomètre et le radar — les résurgences locales peuvent varier.',
			'clima.semMedicao' => 'Aucune mesure',
			'clima.notaSemMedicao' => 'Aucun pluviomètre ni radar n\'a mesuré de pluie sur ce site. Vérifiez le rocher sur place.',
			'clima.historicoTitulo' => 'Pluie mesurée ces 14 derniers jours',
			'clima.historicoTotal' => ({required Object mm, required Object medidos, required Object dias}) => '${mm} mm sur ${medidos} des ${dias} jours mesurés',
			'clima.historicoMaiorDia' => ({required Object mm, required Object data}) => 'Jour le plus pluvieux : ${mm} mm (${data})',
			'clima.historicoFonte' => ({required Object estacao, required Object km}) => 'Pluviomètre CEMADEN • ${estacao} • ${km} km',
			'clima.historicoSemPluviometro' => 'Aucun pluviomètre à proximité — historique indisponible pour ce site',
			'clima.historicoEmFormacao' => ({required Object data}) => 'Historique en cours de constitution depuis le ${data}',
			'clima.historicoAindaIndisponivel' => 'L\'historique des précipitations mesurées n\'est pas encore disponible pour ce site.',
			'clima.historicoAtualizadoEm' => ({required Object data}) => 'Mis à jour le ${data}',
			'clima.historicoDiaSemMedicao' => 'Jours hachurés : aucune mesure',
			'clima.chuva24h' => ({required Object mm}) => 'Dernières 24 h : ${mm} mm',
			'clima.historicoResumoCompacto' => ({required Object mm}) => '${mm} mm mesurés sur 14 jours',
			'clima.chuvaFraca' => 'Pluie faible',
			'clima.chuvaModerada' => 'Pluie modérée',
			'clima.chuvaForte' => 'Forte pluie',
			'clima.tempestadeSevera' => 'Orage violent',
			'clima.focoIsolado' => 'Point chaud isolé',
			'clima.focoQueimada' => 'Foyer de feu de brousse',
			'clima.incendioAtivo' => 'Incendie actif',
			'clima.incendioSevero' => 'Incendie sévère',
			'clima.contagemDias' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(n, one: '1 jour', other: '${n} jours', ), 
			'clima.chuvaProximaDias' => ({required num n, required Object data}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(n, one: 'pluie à proximité il y a 1 jour (${data})', other: 'pluie à proximité il y a ${n} jours (${data})', ), 
			'compartilhamento.confiraPico' => ({required Object pico, required Object loc, required Object url}) => 'Découvrez le topo de ${pico}${loc} sur Aresta :\n${url}',
			'compartilhamento.confiraGrupo' => ({required Object grupo, required Object pico, required Object url}) => 'Découvrez ${grupo} à ${pico} sur Aresta :\n${url}',
			'compartilhamento.confiraSetor' => ({required Object setor, required Object pico, required Object url}) => 'Découvrez ${setor} à ${pico} sur Aresta :\n${url}',
			'compartilhamento.confiraEscalada' => ({required Object via, required Object grau, required Object setor, required Object pico, required Object url}) => 'Découvrez ${via}${grau}${setor} à ${pico} sur Aresta :\n${url}',
			'compartilhamento.modalTitulo' => 'Partager',
			'compartilhamento.modalSubtitulo' => 'Choisissez entre une carte visuelle pour Stories ou un lien cliquable',
			'compartilhamento.btnImagemStories' => 'Partager une image (Stories)',
			'compartilhamento.btnLinkRapido' => 'Partager le lien (WhatsApp)',
			'compartilhamento.linkCopiadoParaStoriesToast' => 'Lien copié ! Collez-le dans le sticker Lien en Stories si vous le souhaitez.',
			'compartilhamento.acaoToastCaderneta' => 'Partager',
			'compartilhamento.seloAscensaoTooltip' => 'Partager l\'ascension',
			'compartilhamento.cardTipoPico' => 'SITE D\'ESCALADE',
			'compartilhamento.cardTipoGrupo' => 'GROUPE DE SECTEURS',
			'compartilhamento.cardTipoSetor' => 'SECTEUR D\'ESCALADE',
			'compartilhamento.cardFaixaGraus' => ({required Object faixa}) => 'Cotations ${faixa}',
			'compartilhamento.cardContagemSetores' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(n, one: '1 secteur', other: '${n} secteurs', ), 
			'compartilhamento.cardContagemEscaladas' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(n, one: '1 ligne', other: '${n} lignes', ), 
			'comum.seletorIdiomaTitulo' => 'LANGUE DE L\'APPLICATION',
			'comum.seletorIdiomaSubtitulo' => 'Choisissez la langue affichée sur tous les écrans d\'Aresta Climb.',
			'comum.seletorIdiomaTooltip' => 'Changer la langue de l\'application',
			'comum.voltar' => 'Retour',
			'comum.segureParaInicio' => 'Maintenir pour revenir à l\'Accueil',
			'comum.fechar' => 'Fermer',
			'comum.cancelar' => 'Annuler',
			'comum.cancelarCaixaAlta' => 'ANNULER',
			'comum.salvar' => 'Enregistrer',
			'comum.salvarAlteracoes' => 'Enregistrer les modifications',
			'comum.excluir' => 'Supprimer',
			'comum.excluirCaixaAlta' => 'SUPPRIMER',
			'comum.entendi' => 'COMPRIS',
			'comum.tentarNovamente' => 'Réessayer',
			'comum.desfazer' => 'Annuler',
			'comum.limpar' => 'Effacer',
			'comum.aplicar' => 'Appliquer',
			'comum.semNome' => 'Sans nom',
			'comum.semNomeCaixaAlta' => 'SANS NOM',
			'comum.localDesconhecido' => 'LIEU INCONNU',
			'comum.pico' => 'Site',
			'comum.setor' => 'Secteur',
			'comum.grupo' => 'Zone',
			'comum.offline' => 'Hors ligne',
			'comum.salvoOffline' => 'Enregistré hors ligne',
			'comum.salvoOfflineCaixaAlta' => 'ENREGISTRÉ HORS LIGNE',
			'comum.catalogo' => 'Catalogue',
			'comum.abrindo' => ({required Object titulo}) => 'Ouverture de ${titulo}...',
			'comum.baixando' => ({required Object nome}) => 'Téléchargement de ${nome}...',
			'comum.baixadoSucesso' => ({required Object nome}) => '${nome} téléchargé',
			'comum.salvoOfflineToast' => ({required Object nome}) => '${nome} enregistré hors ligne !',
			'comum.falhaBaixar' => ({required Object nome}) => 'Échec du téléchargement de ${nome}',
			'comum.semConexao' => 'Aucune connexion Internet.',
			'comum.erroAbrirLink' => 'Impossible d\'ouvrir le lien.',
			'comum.linkCopiado' => 'Lien copié !',
			'comum.abrirLink' => 'OUVRIR LE LIEN',
			'comum.acessar' => 'OUVRIR ',
			'comum.verificandoAtualizacoes' => 'Recherche de mises à jour...',
			'comum.erroVerificarAtualizacoes' => 'Erreur lors de la recherche de mises à jour. Veuillez réessayer plus tard.',
			'comum.concluidoComFalhas' => ({required Object falhas}) => 'Terminé avec des erreurs : ${falhas}',
			'comum.catalogoAtualizadoSucesso' => 'Catalogue mis à jour avec succès !',
			'comum.catalogoJaAtualizado' => 'Le catalogue est déjà à jour.',
			'comum.nenhumCroquiPrecisavaAtualizar' => 'Aucun topo n\'avait besoin d\'être mis à jour.',
			'comum.croquisAtualizados' => 'Les topos ont été mis à jour !',
			'comum.sincronizandoServing' => 'Synchronisation avec le serving...',
			'comum.semConexaoServing' => 'Aucune connexion au serving.',
			'comum.erroSincronizarServing' => 'Erreur lors de la synchronisation avec le serving. Veuillez réessayer plus tard.',
			'comum.sincronizadoComFalhas' => ({required Object falhas}) => 'Synchronisé avec des erreurs sur : ${falhas}',
			'comum.catalogoAtualizadoServing' => 'Catalogue mis à jour depuis le serving !',
			'comum.catalogoJaRecenteServing' => 'Le catalogue est déjà sur la dernière version du serving.',
			'comum.versaoDesatualizadaToast' => 'Votre version d\'Aresta est obsolète. Mettez-la à jour pour continuer à télécharger des topos.',
			'comum.guiaAtualizadoToast' => ({required Object nome}) => 'Le topo de ${nome} a été mis à jour !',
			'comum.erroSincronizarDadosToast' => 'Erreur lors de la synchronisation des données. Veuillez réessayer plus tard.',
			'comum.croquisBaixadosAtualizadosToast' => 'Vos topos téléchargés ont été mis à jour !',
			'comum.atualizadoAgora' => 'mis à jour à l\'instant',
			'comum.enviarFeedbackTooltip' => 'Envoyer un avis / signaler un bug',
			'comum.feedbackIndisponivelDev' => 'L\'envoi d\'avis est indisponible dans cet environnement de développement.',
			'comum.sincronizarServingTooltip' => 'Synchroniser avec le serving',
			'comum.buscarPicosHint' => 'Rechercher un site d\'escalade...',
			'comum.mapaGeral' => 'Carte générale',
			'comum.fecharCaixaAlta' => 'FERMER',
			'comum.notifBaixandoPct' => ({required Object pct}) => 'Téléchargement... ${pct} %',
			'comum.notifCroquiSalvoOffline' => '✓ Topo enregistré pour une utilisation hors ligne.',
			'comum.notifFalhaBaixarCroqui' => 'Échec du téléchargement du topo. Vérifiez votre connexion.',
			'comum.aplicarResultados' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(n, one: 'Appliquer (1 résultat)', other: 'Appliquer (${n} résultats)', ), 
			'comum.atualizadoHaAnos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(n, one: 'mis à jour il y a 1 an', other: 'mis à jour il y a ${n} ans', ), 
			'comum.atualizadoHaMeses' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(n, one: 'mis à jour il y a 1 mois', other: 'mis à jour il y a ${n} mois', ), 
			'comum.atualizadoHaDias' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(n, one: 'mis à jour il y a 1 jour', other: 'mis à jour il y a ${n} jours', ), 
			'comum.atualizadoHaHoras' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(n, one: 'mis à jour il y a 1 heure', other: 'mis à jour il y a ${n} heures', ), 
			'comum.atualizadoHaMinutos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(n, one: 'mis à jour il y a 1 minute', other: 'mis à jour il y a ${n} minutes', ), 
			'comunidade.sobreTimeTitulo' => 'À PROPOS DE L\'ÉQUIPE',
			'comunidade.sobreTimeSub' => 'Découvrez les développeurs et contributeurs du projet Aresta.',
			'comunidade.whatsappTitulo' => 'GROUPE WHATSAPP',
			'comunidade.whatsappSub' => 'Rejoignez-nous pour poser vos questions, partager vos idées et recevoir les actualités d\'Aresta.',
			'comunidade.instagramTitulo' => 'INSTAGRAM OFFICIEL',
			'comunidade.instagramSub' => 'Suivez les derniers topos publiés, les mises à jour et les coulisses de l\'application.',
			'comunidade.linkedinTitulo' => 'LINKEDIN DU PROJET',
			'comunidade.linkedinSub' => 'Suivez nos actualités, notre évolution et le côté institutionnel d\'Aresta.',
			'comunidade.githubTitulo' => 'GITHUB D\'ARESTA',
			'comunidade.githubSub' => 'Parcourez nos dépôts open source sur GitHub.',
			'comunidade.termosTitulo' => 'Conditions d\'utilisation et confidentialité',
			'comunidade.termosSub' => 'Acceptation des risques en plein air et directives de confidentialité hors ligne.',
			'comunidade.rodapeVersao' => ({required Object versao}) => 'Aresta Climb v${versao} • Bêta ouverte',
			'comunidade.iniciativaLivre' => 'Une initiative indépendante pour l\'escalade libre en plein air.',
			'comunidade.termosModalHeader' => 'CONDITIONS ET CONFIDENTIALITÉ',
			'comunidade.politicaModalHeader' => 'POLITIQUE DE CONFIDENTIALITÉ',
			'comunidade.timeConhecaSubtitulo' => 'QUI MAINTIENT ARESTA',
			'comunidade.timeToqueFotoLinhaTempo' => 'Touchez une personne pour découvrir sa contribution au projet',
			'comunidade.timePeriodoAtividade' => ({required Object inicio, required Object fim}) => 'Dans le projet de ${inicio} à ${fim}',
			'comunidade.timePeriodoAtePresente' => ({required Object inicio}) => 'Dans le projet depuis ${inicio} jusqu\'à aujourd\'hui',
			'comunidade.timePresente' => 'aujourd\'hui',
			'comunidade.timeFecharLinhaTempo' => 'Fermer les détails',
			'comunidade.timeAreaCodigo' => 'Code',
			'comunidade.timeAreaDesign' => 'Design',
			'comunidade.timeAreaMarketing' => 'Marketing',
			'comunidade.timeAreaGrowth' => 'Growth',
			'comunidade.timeOutrosContribuidoresTitulo' => 'AUTRES CONTRIBUTEURS',
			'comunidade.timeOutrosContribuidoresSubtitulo' => 'Personnes ayant contribué aux étapes précédentes de la construction d\'Aresta.',
			'comunidade.timeMantenedoresTitulo' => 'MAINTENEURS ET AUTEURS DE TOPOS',
			'comunidade.timeMantenedoresSubtitulo' => 'Ouvreurs, auteurs et associations locales qui cartographient, équipent et entretiennent les sites référencés sur Aresta.',
			'comunidade.timeMantenedoresReivindicar' => 'Vous êtes auteur d\'un topo ? Découvrez comment prendre en charge sa révision officielle',
			'comunidade.timeMantenedoresVerTodos' => ({required Object n}) => 'Voir les ${n} topos',
			'comunidade.timeMantenedoresMostrarMenos' => 'Afficher moins',
			'comunidade.timeResumos.eduardo' => 'A développé l\'expérience de l\'application Aresta — incluant le globe interactif 3D/2D et les cartes hors ligne, la navigation par sites, secteurs et topos, le profil et le carnet du grimpeur, les alertes communautaires de sécurité, le support multilingue ainsi que les couches météo et incendies.',
			'comunidade.timeResumos.evandro' => 'A dirigé le marketing, la communication et la croissance d\'Aresta — gérant les comptes Instagram et LinkedIn du projet, créant la page d\'accueil arestaclimb.com, documentant l\'orientation produit et les profils de grimpeurs, et rédigeant l\'étude Aresta Intelligence sur les profils d\'utilisateurs et perspectives futures.',
			'comunidade.timeResumos.lorena' => 'A façonné l\'identité visuelle et le design d\'interface d\'Aresta — définissant la palette de couleurs, créant le prototype qui a établi l\'apparence actuelle de l\'application, menant une seconde phase de prototypage dédiée à l\'ergonomie et apportant des propositions de design continues dans toute l\'app.',
			'comunidade.timeResumos.renato' => 'A conçu l\'architecture technique de bout en bout de l\'écosystème Aresta — développant le moteur de synchronisation hors ligne, les contrats de données et API, les services backend, l\'éditeur de topos desktop et web ainsi que les pipelines automatisés du catalogue d\'escalade et d\'intégration continue.',
			'configuracoes.titulo' => 'Paramètres',
			'configuracoes.idiomaTitulo' => 'LANGUE',
			'configuracoes.idiomaSubtitulo' => 'Changez instantanément la langue de toute l\'interface de l\'application.',
			'configuracoes.aparenciaTitulo' => 'APPARENCE',
			'configuracoes.aparenciaSub' => 'Personnalisez le thème de l\'application.',
			'configuracoes.escolherTemaManual' => 'Choisir le thème manuellement',
			'configuracoes.temaEscuro' => 'SOMBRE',
			'configuracoes.perfilCadernetaTitulo' => 'PROFIL ET CARNET',
			'configuracoes.perfilCadernetaSub' => 'Affichez ou masquez votre profil et l\'enregistrement des enchaînements sur les voies sans effacer vos données locales.',
			'configuracoes.exibirPerfilSwitch' => 'Afficher le Profil et le Carnet sur les écrans',
			'configuracoes.exploracaoClimaBetaTitulo' => 'CARTE 3D ET MÉTÉO (EXPÉRIMENTAL)',
			'configuracoes.exploracaoClimaBetaSub' => 'Remplace la carte classique par la nouvelle carte 3D/2D expérimentale avec radar de pluie et d\'incendies dans l\'onglet Explorer, et active l\'indicateur d\'humidité sur la fiche du site.',
			'configuracoes.exploracaoClimaBetaSwitch' => 'Activer le nouvel Explorer et l\'indicateur d\'humidité',
			'configuracoes.conectarEditorTitulo' => 'Connecter l\'Éditeur',
			'configuracoes.conectarEditorInstrucao' => 'Saisissez le code à 8 caractères généré dans l\'Éditeur ou scannez le QR Code.',
			'configuracoes.conectarEditorHint' => 'ex. : k9x2-p83a ou URL complète',
			'configuracoes.escanearQrBtn' => 'SCANNER UN QR CODE',
			'configuracoes.comoFuncionaEditor' => 'Comment fonctionne l\'Éditeur Desktop ? En savoir plus',
			'configuracoes.conectarBtn' => 'CONNECTER',
			'configuracoes.modoExperimentalTitulo' => 'MODE EXPÉRIMENTAL / APERÇU',
			'configuracoes.modoExperimentalSub' => 'Affichage des topos synchronisés en temps réel avec l\'Éditeur Desktop.',
			'configuracoes.voltarModoOficialBtn' => 'REVENIR AU MODE OFFICIEL',
			'configuracoes.modoOficialTitulo' => 'MODE OFFICIEL',
			'configuracoes.modoOficialSub' => 'Connecté au catalogue officiel d\'Aresta Climb. Vous pouvez vous connecter à l\'Éditeur Desktop pour tester de nouveaux topos en temps réel.',
			'configuracoes.conectarEditorPreviaBtn' => 'CONNECTER À L\'ÉDITEUR / APERÇU',
			'configuracoes.comoFazerSaibaMais' => 'Comment faire ? En savoir plus',
			'configuracoes.voltandoOficialToast' => 'Retour au catalogue officiel...',
			'configuracoes.reativandoExpToast' => 'Réactivation des données expérimentales locales...',
			'configuracoes.reativarExpBtn' => 'RÉACTIVER LE MODE EXPÉRIMENTAL',
			'configuracoes.apagarTudoTitulo' => 'Tout effacer ?',
			'configuracoes.apagarTudoCorpo' => 'Cela supprimera définitivement tout l\'index expérimental ainsi que tous les sites téléchargés dans ce mode. Voulez-vous continuer ?',
			'configuracoes.apagarTudoBtn' => 'TOUT EFFACER',
			'configuracoes.ambienteExpLimpoToast' => 'Environnement expérimental nettoyé.',
			'configuracoes.limparExpBtn' => 'EFFACER LES DONNÉES EXPÉRIMENTALES',
			'configuracoes.conectadoEditorToast' => 'Connecté au dépôt de l\'éditeur !',
			'configuracoes.erroIndiceStatus' => ({required Object status}) => 'Erreur : impossible d\'accéder à l\'index (Statut ${status})',
			'configuracoes.erroConexaoUrl' => 'Erreur de connexion : vérifiez l\'URL',
			'configuracoes.testarObsolescenciaBtn' => 'TESTER L\'ALERTE D\'OBSOLESCENCE',
			'configuracoes.testarBloqueioBtn' => 'TESTER L\'ÉCRAN DE BLOCAGE',
			'explorar.viagemSheetTitulo' => 'Estimation du trajet',
			'explorar.viagemSheetTempoMedioRotulo' => 'Temps moyen (trafic normal)',
			'explorar.viagemSheetDistanciaEstradaRotulo' => 'Distance par la route',
			'explorar.viagemSheetNotaExplicativa' => 'Calculé hors ligne à partir des routes et limitations de vitesse d\'OpenStreetMap depuis votre position actuelle. Ne tient pas compte du trafic en temps réel — aux heures de pointe, le trajet peut être plus long.',
			'explorar.viagemSheetVerTransitoMapsBtn' => 'Voir le trafic sur Google Maps',
			'explorar.viagemSheetFecharBtn' => 'Compris',
			'explorar.buscaHint' => 'Rechercher un site, une ville ou une voie...',
			'explorar.trocarServing' => 'Changer de serving',
			'explorar.ateKm' => ({required Object km}) => 'Jusqu\'à ${km} km',
			'explorar.viasBrasileiro' => 'Voies (échelle brésilienne)',
			'explorar.boulderEscalaV' => 'Bloc (échelle V)',
			'explorar.filtrosOrdenacao' => 'Filtres et tri',
			'explorar.ordenacaoSecao' => 'TRIER PAR',
			'explorar.maisProximos' => 'Plus proches',
			'explorar.alfabeticoAZ' => 'Alphabétique (A-Z)',
			'explorar.maisEscaladas' => 'Plus de lignes',
			'explorar.modalidadesSecao' => 'DISCIPLINES',
			'explorar.dificuldadeSecao' => 'PLAGE DE COTATIONS',
			'explorar.alcanceSecao' => 'DISTANCE ET DISPONIBILITÉ',
			'explorar.salvosOffline' => 'Enregistrés hors ligne',
			'explorar.verNPicos' => ({required Object total}) => 'Voir ${total} sites',
			'explorar.modoMapa' => 'Carte',
			'explorar.modoDividir' => 'Partagé',
			'explorar.modoLista' => 'Liste',
			'explorar.contagemPicos' => ({required Object n}) => '${n} SITES',
			'explorar.verNoMapa' => 'VOIR SUR LA CARTE',
			'explorar.nenhumPicoEncontrado' => 'Aucun site trouvé.',
			'explorar.setorPrincipal' => 'Secteur principal',
			'explorar.acimaDoMar' => ({required Object metros}) => '${metros} m d\'altitude',
			'explorar.botaoClimaMapa' => 'Météo et Feu',
			'explorar.avisoClimaTitulo' => 'Avis d\'utilisation',
			'explorar.avisoClimaCorpo' => 'Aresta combine 3 sources observées de radar, pluviomètres et foyers de chaleur (RainViewer, CEMADEN et INPE BDQueimadas) ainsi que 3 ressources publiques de missions de la NASA (FIRMS VIIRS/MODIS, SRTM 30 m et Blue Marble), actualisées toutes les 10 minutes. Nous validons encore la précision de ces données face à des stations indépendantes. Utilisez cet outil comme référence, et non comme vérité absolue.',
			'explorar.avisoClimaConfirmar' => 'OK, afficher sur la carte',
			'explorar.botaoVerEstatisticasClima' => 'Voir les sources',
			'explorar.climaAtualizadoAgora' => 'Mis à jour à l\'instant',
			'explorar.climaAtualizadoHaMin' => ({required Object min}) => 'Mis à jour il y a ${min} min',
			'explorar.climaDadosAntigosHaMin' => ({required Object min}) => 'Données anciennes (${min} min)',
			'explorar.climaRadarIndisponivelDesde' => ({required Object hora}) => 'Radar indisponible depuis ${hora}',
			'feedback.perguntaTipo' => 'Quel est le sujet de votre suggestion ?',
			'feedback.sobreCroqui' => 'À propos du topo',
			'feedback.sobreApp' => 'À propos de l\'app',
			'feedback.hintDescricao' => 'Décrivez le problème ou votre suggestion...',
			'feedback.avisoPublico' => 'Retour public. Aucune donnée personnelle n\'est exposée.',
			'feedback.enviarBtn' => 'Envoyer',
			'feedback.navegar' => 'Naviguer',
			'feedback.desenhar' => 'Dessiner',
			'feedback.recebidoObrigado' => 'Avis bien reçu ! Merci beaucoup de nous aider à améliorer l\'application.',
			'feedback.indisponivelSemAtestacao' => 'La vérification automatique est indisponible sur ce système Android modifié. Envoyez votre retour via nos canaux communautaires (WhatsApp ou GitHub) !',
			'home.configuracoesTooltip' => 'Paramètres',
			'home.sincronizarTooltip' => 'Synchroniser le catalogue et les topos',
			'home.boasVindas' => 'BIENVENUE !',
			'home.boraPraPedra' => 'ON PART GRIMPER ?',
			'home.descricaoHeroi' => 'Le guide de référence pour vos sorties d\'escalade. Explorez les sites, voies et blocs locaux et enregistrez les topos pour les consulter 100 % hors ligne.',
			'home.buscaHint' => 'Rechercher un site, un secteur ou une voie...',
			'home.erroAbrirSalvo' => 'Erreur lors de l\'ouverture du topo enregistré. Essayez de synchroniser à nouveau.',
			'home.croquiNaoSalvoOffline' => 'Ce topo n\'est pas encore enregistré hors ligne. Connectez-vous à Internet pour l\'ouvrir.',
			'home.maisProximosTitulo' => 'LES PLUS PROCHES DE VOUS',
			'home.permitaLocalizacao' => 'Autorisez l\'accès à la localisation pour voir les sites les plus proches de vous.',
			'home.permitirLocalizacaoBtn' => 'Autoriser la localisation',
			'home.aguardandoGps' => 'En attente du signal GPS...',
			'home.nenhumPicoLocalizado' => 'Aucun site géolocalisé trouvé.',
			'home.verMais' => 'VOIR PLUS',
			'home.comoFunciona' => 'COMMENT ÇA MARCHE',
			'home.guiaRapidoTitulo' => 'GUIDE RAPIDE D\'ARESTA',
			'home.guiaRapidoSubtitulo' => 'Tout ce qu\'il vous faut pour passer de l\'application directement à la falaise.',
			'home.passo1Titulo' => 'TROUVEZ LE SITE',
			'home.passo1Desc' => 'Consultez le temps de trajet dans le carrousel ou explorez le globe 3D/2D avec relief, votre GPS en direct, le radar de pluie et le niveau d\'humidité du rocher.',
			'home.passo2Titulo' => 'ENREGISTREZ HORS LIGNE',
			'home.passo2Desc' => 'Ouvrez n\'importe quel site instantanément en ligne ou téléchargez le topo complet pour naviguer 100 % sans réseau au pied de la falaise.',
			'home.passo3Titulo' => 'TOPO INTERACTIF',
			'home.passo3Desc' => 'Touchez les lignes sur la photo de la paroi pour consulter les cotations et les points, et vérifiez ou signalez des alertes sur le rocher (🐝, 🪨, 🔩, ⚠️).',
			'home.passo4Titulo' => 'CARNET & COMMUNAUTÉ',
			'home.passo4Desc' => 'Enregistrez vos enchaînements, votez pour le consensus de cotation et dépliez les vidéos et méthodes de la communauté uniquement quand vous le souhaitez (masquées par défaut contre les spoilers).',
			'home.passo5Titulo' => 'RACCOURCI VERS L\'ACCUEIL',
			'home.passo5Desc' => 'Appuyez sur le bouton retour pour remonter d\'un niveau, ou maintenez-le enfoncé pour revenir directement à l\'Accueil.',
			'home.passo6Titulo' => 'PARTAGEZ',
			'home.passo6Desc' => 'Envoyez des liens directs de voies, secteurs et sites à votre cordée pour qu\'elle les ouvre dans l\'application ou le navigateur.',
			'home.conservacaoTitulo' => 'PRÉSERVATION ET ACCÈS',
			'home.conservacaoCorpo' => 'L\'accès aux sites dépend du respect, de l\'éthique et de l\'engagement envers les communautés locales. Chaque lieu a ses règles, ses gardiens et son histoire. Grimper de manière responsable permet de garder nos sites ouverts.',
			'home.buscaTodos' => 'Tous',
			'home.buscaPicos' => 'Sites',
			'home.buscaSetores' => 'Secteurs',
			'home.buscaDica' => 'Astuce : recherchez par sites, secteurs, voies ou cotations (ex. 7a, V4)',
			'home.buscaNenhumResultado' => 'Aucun résultat trouvé.',
			'home.buscaFiltroPrefixo' => ({required Object filtro}) => 'Filtre : ${filtro}',
			'home.salvosOfflineTitulo' => ({required Object n}) => 'ENREGISTRÉS HORS LIGNE (${n})',
			'home.verTodosCroquis' => 'VOIR TOUT',
			'legal.termosTitulo' => 'Conditions d\'utilisation',
			'legal.politicaTitulo' => 'Politique de confidentialité',
			'legal.erroTermos' => 'Erreur lors du chargement des conditions. Veuillez réessayer plus tard.',
			'legal.erroPolitica' => 'Erreur lors du chargement de la politique de confidentialité.',
			'legal.bannerAtualizacao' => '🌟 Nous avons mis à jour nos documents juridiques. Veuillez les consulter et confirmer votre acceptation.',
			'legal.dataAtualizacao' => ({required Object data}) => 'Date de mise à jour : ${data}',
			'legal.aceitoEm' => ({required Object data, required Object hora}) => 'Accepté le ${data} à ${hora}',
			'legal.concordoCheckbox' => 'J\'ai lu et j\'accepte les Conditions d\'utilisation et la Politique de confidentialité.',
			'legal.aceitarContinuar' => 'Accepter et continuer',
			'legal.selecionarIdiomaTooltip' => 'Changer de langue',
			'meus_croquis.croquisTitulo' => 'MES TOPOS',
			'meus_croquis.croquisSubtitulo' => 'STOCKAGE HORS LIGNE',
			'meus_croquis.croquisVazio' => 'Aucun topo enregistré hors ligne pour le moment.',
			'meus_croquis.croquisAbrirOffline' => 'OUVRIR HORS LIGNE',
			'meus_croquis.croquisErroAbrir' => 'Erreur lors de l\'ouverture du topo hors ligne.',
			'meus_croquis.croquisExcluirTitulo' => 'Supprimer ?',
			'meus_croquis.croquisExcluirPergunta' => ({required Object nome}) => 'Voulez-vous supprimer le topo hors ligne de ${nome} ?',
			'meus_croquis.croquisExcluidoToast' => 'Topo supprimé.',
			'meus_croquis.croquisErroExcluirToast' => 'Erreur lors de la suppression du topo.',
			'meus_croquis.croquisGuiaRemovidoToast' => 'Topo retiré du stockage hors ligne.',
			'meus_croquis.offlineSalvarComTamanho' => ({required Object tamanho}) => 'Enregistrer hors ligne (${tamanho})',
			'meus_croquis.offlineSalvarSemTamanho' => 'Enregistrer hors ligne',
			'meus_croquis.offlineModoOnlineTitulo' => 'MODE EN LIGNE',
			'meus_croquis.offlineModoOnlineDesc' => 'Vous naviguez via Internet. Enregistrez le topo complet pour l\'utiliser sans réseau au pied de la falaise.',
			'meus_croquis.offlineBaixandoPct' => ({required Object pct}) => 'TÉLÉCHARGEMENT (${pct} %)...',
			'meus_croquis.offlineSalvarParaPedraTitulo' => 'ENREGISTRER POUR LA FALAISE ?',
			'meus_croquis.offlineSalvarParaPedraCorpo' => ({required Object nome}) => 'N\'oubliez pas : il n\'y a souvent pas de réseau au pied des parois. Pour consulter les topos et cotations de ${nome} hors ligne, enregistrez d\'abord le guide.',
			'meus_croquis.offlineSairSemSalvar' => 'Quitter sans enregistrer',
			'meus_croquis.offlineSemConexaoTitulo' => 'VOUS ÊTES HORS LIGNE',
			'meus_croquis.offlineSemConexaoCorpo' => ({required Object nome}) => 'Ce contenu fait partie du topo ${nome}, qui n\'est pas encore enregistré hors ligne sur votre appareil. Reconnectez-vous à Internet et réessayez pour l\'ouvrir.',
			'meus_croquis.offlineAindaSemConexao' => 'Toujours hors ligne. Vérifiez votre connexion réseau et réessayez.',
			'meus_croquis.offlineTentandoConectar' => 'Tentative de reconnexion...',
			'meus_croquis.croquisExplorarBtn' => 'Explorer les topos',
			'meus_croquis.resumoArmazenamentoComTamanho' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(qtd, one: '${qtd} topo enregistré • ${tamanho} sur l\'appareil', other: '${qtd} topos enregistrés • ${tamanho} sur l\'appareil', ), 
			'meus_croquis.resumoArmazenamentoSemTamanho' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(qtd, one: '${qtd} topo enregistré sur l\'appareil', other: '${qtd} topos enregistrés sur l\'appareil', ), 
			'meus_croquis.ordenarRecentes' => 'Ouverts récemment',
			'meus_croquis.ordenarMaiorTamanho' => 'Plus volumineux',
			'meus_croquis.ordenarAlfabetica' => 'Ordre alphabétique',
			'meus_croquis.selecionarBtn' => 'Sélectionner',
			'meus_croquis.cancelarSelecaoBtn' => 'Annuler',
			'meus_croquis.selecionarTodosBtn' => 'Tout sélectionner',
			'meus_croquis.desmarcarTodosBtn' => 'Tout désélectionner',
			'meus_croquis.selecionadosContagem' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(qtd, zero: 'Aucun topo sélectionné', one: '${qtd} sélectionné', other: '${qtd} sélectionnés', ), 
			'meus_croquis.excluirLoteComTamanhoBtn' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(qtd, one: 'Supprimer ${qtd} topo (libérer ${tamanho})', other: 'Supprimer ${qtd} topos (libérer ${tamanho})', ), 
			'meus_croquis.excluirLoteSemTamanhoBtn' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(qtd, one: 'Supprimer ${qtd} topo', other: 'Supprimer ${qtd} topos', ), 
			'meus_croquis.excluirLoteDialogoTitulo' => 'Supprimer les topos enregistrés ?',
			'meus_croquis.excluirLoteDialogoPerguntaComTamanho' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(qtd, one: 'Voulez-vous supprimer ${qtd} topo enregistré et libérer ${tamanho} sur l\'appareil ?', other: 'Voulez-vous supprimer ${qtd} topos enregistrés et libérer ${tamanho} sur l\'appareil ?', ), 
			'meus_croquis.excluirLoteDialogoPerguntaSemTamanho' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(qtd, one: 'Voulez-vous supprimer ${qtd} topo enregistré de l\'appareil ?', other: 'Voulez-vous supprimer ${qtd} topos enregistrés de l\'appareil ?', ), 
			'meus_croquis.excluirLoteSucessoComTamanhoToast' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(qtd, one: '${qtd} topo supprimé (${tamanho} libérés).', other: '${qtd} topos supprimés (${tamanho} libérés).', ), 
			'meus_croquis.excluirLoteSucessoSemTamanhoToast' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(qtd, one: '${qtd} topo supprimé.', other: '${qtd} topos supprimés.', ), 
			'meus_croquis.excluirLoteFalhaParcialToast' => ({required Object falhas}) => 'Certains topos n\'ont pas pu être supprimés (${falhas} en échec).',
			'meus_croquis.croquiEmDownloadBloqueado' => 'Mise à jour en cours',
			'modalidades.esportiva' => 'Sportive',
			'modalidades.esportivas' => 'Sportives',
			'modalidades.esportivasMinusculo' => 'voies sportives',
			'modalidades.movel' => 'Trad',
			'modalidades.moveis' => 'Trad',
			'modalidades.moveisMinusculo' => 'voies trad',
			'modalidades.movelTrad' => 'Trad / Terrain d\'aventure',
			'modalidades.boulder' => 'Bloc',
			'modalidades.boulders' => 'Blocs',
			'modalidades.bouldersMinusculo' => 'blocs',
			'modalidades.multienfiada' => 'Grande voie',
			'modalidades.multienfiadas' => 'Grandes voies',
			'modalidades.multiplasEnfiadasMinusculo' => 'grandes voies',
			'modalidades.paredao' => 'Big Wall / Grande voie',
			'modalidades.highline' => 'Highline',
			'modalidades.highlines' => 'Highlines',
			'modalidades.highlinesMinusculo' => 'highlines',
			'modalidades.mista' => 'Mixte',
			'modalidades.outro' => 'Autre',
			'modalidades.outras' => 'Autres',
			'modalidades.via' => 'Voie',
			'modalidades.vias' => 'Voies',
			'modalidades.viasMinusculo' => 'voies',
			'modalidades.escaladaMinusculo' => 'ligne',
			'modalidades.escaladasMinusculo' => 'lignes',
			'modalidades.setorMinusculo' => 'secteur',
			'modalidades.setoresMinusculo' => 'secteurs',
			'modalidades.setoresCaixaAlta' => 'SECTEURS',
			'modalidades.deTotal' => ({required Object qtd, required Object total, required Object plural}) => '${qtd} sur ${total} ${plural}',
			'modalidades.estiloAVista' => 'À vue',
			'modalidades.estiloFlash' => 'Flash',
			'modalidades.estiloTrabalhado' => 'Après travail',
			'modalidades.estiloTentativa' => 'Essai',
			'modalidades.estiloGuiado' => 'En tête',
			'modalidades.estiloTopRope' => 'Moulinette',
			'modalidades.estiloSolo' => 'Solo',
			'modalidades.estiloTentativaSingular' => 'essai',
			'modalidades.estiloTentativaPlural' => 'essais',
			'modalidades.esportivaMinusculo' => 'voie sportive',
			'modalidades.movelMinusculo' => 'voie trad',
			'modalidades.boulderMinusculo' => 'bloc',
			'modalidades.multienfiadaMinusculo' => 'grande voie',
			'modalidades.multienfiadasMinusculo' => 'grandes voies',
			'modalidades.highlineMinusculo' => 'highline',
			'navegacao.inicio' => 'ACCUEIL',
			'navegacao.explorar' => 'EXPLORER',
			'navegacao.meusCroquis' => 'TOPOS',
			'navegacao.perfil' => 'PROFIL',
			'navegacao.inicioCurto' => 'Accueil',
			'navegacao.gps' => 'GPS',
			'navegacao.mapaGlobalTitulo' => 'Carte globale',
			'navegacao.qrTituloPagina' => 'Scanner un QR Code',
			'navegacao.qrAponteCamera' => 'Pointez la caméra vers le QR Code\ndu dépôt',
			'navegacao.gpsDesligadoUltimaConhecida' => 'GPS désactivé ; centrage sur votre dernière position connue.',
			'navegacao.gpsAtiveAparelho' => 'Activez le GPS de votre appareil pour centrer sur votre position.',
			'navegacao.gpsPermissaoNegada' => 'Autorisation de localisation refusée.',
			'navegacao.gpsSinalIndisponivel' => 'Impossible d\'obtenir un signal GPS pour le moment.',
			'perfil.escaladorPadrao' => 'Grimpeur',
			_ => null,
		} ?? switch (path) {
			'perfil.editarBtn' => 'Modifier le profil',
			'perfil.metricaCadenas' => 'CROIX',
			'perfil.metricaTentativas' => 'ESSAIS',
			'perfil.metricaPicos' => 'SITES',
			'perfil.metricaVias' => 'VOIES',
			'perfil.entrarConta' => 'Se connecter',
			'perfil.minhaCaderneta' => 'Mon carnet de croix',
			'perfil.meusCroquisOffline' => 'Mes topos hors ligne',
			'perfil.dadosPrivacidade' => 'Données et confidentialité',
			'perfil.sair' => 'Se déconnecter',
			'perfil.excluirConta' => 'Supprimer le compte',
			'perfil.idCopiadoToast' => 'ID public copié !',
			'perfil.semConexaoExcluir' => 'Aucune connexion Internet. Connectez-vous pour supprimer votre compte.',
			'perfil.erroExcluirConta' => 'Impossible de supprimer le compte pour le moment.',
			'perfil.dialogEditarTitulo' => 'Modifier le profil',
			'perfil.alterarFoto' => 'Changer la photo de profil',
			'perfil.tirarFoto' => 'Prendre une photo',
			'perfil.escolherGaleria' => 'Choisir dans la galerie',
			'perfil.ajustarFotoTitulo' => 'Ajuster la photo',
			'perfil.ajustarFotoDica' => 'Faites glisser et zoomez pour cadrer dans le cercle',
			'perfil.confirmarFotoBtn' => 'Utiliser la photo',
			'perfil.nomeAtletaLabel' => 'Nom du grimpeur',
			'perfil.privacidadeTitulo' => 'Données et confidentialité',
			'perfil.privacidadeCorpo' => 'Votre carnet est privé. Votes de cotation, commentaires et alertes utilisent uniquement votre ID public, sans exposer vos données personnelles.',
			'perfil.idPublicoLabel' => 'ID D\'AUTEUR PUBLIC (NANOID)',
			'perfil.copiarIdTooltip' => 'Copier l\'ID public',
			'perfil.sairPergunta' => 'Voulez-vous vraiment vous déconnecter ?',
			'perfil.sairCorpo' => 'Votre carnet et votre historique restent enregistrés en toute sécurité sur votre compte et reviendront à votre prochaine connexion. Vos topos hors ligne restent disponibles sur cet appareil.',
			'perfil.completarTitulo' => 'Compléter le profil',
			'perfil.avisoNomePublico' => 'Les autres utilisateurs pourront voir ce nom sur vos contributions, commentaires et votes.',
			'perfil.usarAvatarPadrao' => 'Utiliser l\'avatar Aresta par défaut',
			'perfil.clubeAssociacaoLabel' => 'Club ou association (facultatif)',
			'perfil.clubeOutroLabel' => 'Nom du club ou de l\'association',
			'perfil.clubePesquisarHint' => 'Filtrer un club ou une association...',
			'perfil.nomeObrigatorioErro' => 'Saisissez votre nom public d\'affichage (jusqu\'à 50 caractères).',
			'perfil.concluirCadastroBtn' => 'Enregistrer et continuer',
			'perfil.privacidadeZonaPerigo' => 'Zone de danger',
			'perfil.excluirIntroducaoTitulo' => 'Demander la suppression du compte',
			'perfil.excluirIntroducaoCorpo' => 'Rien n\'est effacé immédiatement. Votre compte est mis en pause 7 jours et vous pouvez annuler en vous reconnectant. Ensuite, tout est supprimé définitivement avec un e-mail de confirmation.',
			'perfil.excluirOQueSeraApagadoTitulo' => 'Ce qui sera supprimé après 7 jours',
			'perfil.excluirPerdaEcossistema' => 'Compte, profil et photo (Aresta Climb, Fixalog et Editor) — sessions déconnectées immédiatement.',
			'perfil.excluirPerdaInteracoes' => 'Votes, commentaires et alertes dans l\'app (masqués sous 30 min).',
			'perfil.excluirPerdaCadernetaVazia' => 'Votre carnet privé dans le cloud et sur cet appareil.',
			'perfil.excluirPerdaCadernetaComDados' => ({required Object cadenas, required Object tentativas, required Object vias}) => 'Carnet privé (${cadenas} enchaînements · ${tentativas} essais · ${vias} voies).',
			'perfil.excluirOQuePermaneceTitulo' => 'Ce qui est conservé',
			'perfil.excluirPermaneceContribuicoes' => 'Les contributions publiques sur GitHub (ODbL 1.0 / MPL 2.0) y restent.',
			'perfil.excluirPermaneceCroquisOffline' => 'Les topos hors ligne restent sur cet appareil.',
			'perfil.excluirCheckboxCiencia' => 'Je comprends qu\'après 7 jours la suppression est irréversible.',
			'perfil.excluirInstrucaoNome' => 'Saisissez votre nom de profil pour confirmer :',
			'perfil.excluirInstrucaoPalavraChave' => 'Saisissez le mot ci-dessous pour confirmer :',
			'perfil.excluirCampoHint' => ({required Object alvo}) => 'Saisissez « ${alvo} »',
			'perfil.excluirBtnDefinitivo' => 'Planifier la suppression sous 7 jours',
			'perfil.excluirEmAndamento' => 'Planification de la suppression...',
			'perfil.excluirAgendamentoConfirmado' => ({required Object data}) => 'Suppression planifiée. Votre compte sera supprimé définitivement à partir du ${data}.',
			'perfil.excluirSemContaAtiva' => 'Aucun compte connecté actif à supprimer.',
			'perfil.excluirPerfilNaoEncontrado' => 'Profil public introuvable dans le cloud. Complétez votre profil ou réessayez.',
			'perfil.carenciaTitulo' => 'Suppression du compte planifiée',
			'perfil.carenciaSubtitulo' => ({required Object data}) => 'Votre compte sera supprimé définitivement à partir du ${data}.',
			'perfil.carenciaCorpo' => 'Pendant le délai de grâce de 7 jours, vos contributions dans l\'app restent masquées et l\'accès est bloqué jusqu\'à l\'annulation ou la déconnexion. Un e-mail de confirmation sera envoyé une fois la suppression terminée.',
			'perfil.carenciaCancelarBtn' => 'Annuler la suppression et revenir à l\'app',
			'perfil.carenciaCancelando' => 'Annulation de la suppression...',
			'perfil.carenciaSairBtn' => 'Se déconnecter',
			'perfil.carenciaContaJaExcluida' => 'Ce compte a déjà été supprimé définitivement et ne peut plus être restauré. Déconnectez-vous pour continuer sans compte.',
			'perfil.carenciaSessaoExpirada' => 'Votre session a expiré. Déconnectez-vous puis reconnectez-vous pour annuler la suppression.',
			'perfil.carenciaSemConexao' => 'Aucune connexion Internet. Connectez-vous pour annuler la suppression ou déconnectez-vous.',
			'perfil.carenciaErroTecnico' => 'Impossible d\'annuler la suppression pour le moment. Réessayez dans quelques instants.',
			'perfil.secaoContaEscaladas' => 'COMPTE ET ESCALADES',
			'perfil.secaoAplicativoComunidade' => 'APPLICATION ET COMMUNAUTÉ',
			'perfil.conviteLoginSubtitulo' => 'Synchronisez votre carnet dans le cloud et participez avec vos votes, alertes et commentaires.',
			'pico.compartilharTooltip' => 'Partager le site',
			'pico.excluirGuiaTooltip' => 'Supprimer le topo hors ligne',
			'pico.buscarBoulderTooltip' => 'Rechercher un bloc',
			'pico.buscarViaTooltip' => 'Rechercher une voie',
			'pico.cardSetoresTitulo' => 'Secteurs & Lignes',
			'pico.cardSetoresSubtitulo' => 'Explorez les secteurs, voies et blocs avec filtres et cartes intégrées',
			'pico.cardExplorarTitulo' => 'Découvrir le site',
			'pico.cardExplorarSubtitulo' => 'Accès, cartes générales du topo, météo et informations pratiques.',
			'pico.cardRegrasTitulo' => 'Règles et recommandations',
			'pico.cardRegrasSubtitulo' => 'Règles de préservation écologique, sécurité de base, éthique et bon voisinage.',
			'pico.cardComunidadeTitulo' => 'Communauté',
			'pico.cardComunidadeSubtitulo' => 'Réseaux sociaux, groupe WhatsApp, sponsors et commerces locaux.',
			'pico.cardCreditosSubtitulo' => 'Découvrez les auteurs, contributeurs et remerciements.',
			'pico.voltarMapaSetor' => 'Retour à la carte du secteur',
			'pico.croquiPor' => ({required Object autores}) => 'Topo par ${autores}',
			'pico.infoLocal' => 'Informations sur le site',
			'pico.campoNome' => 'Nom',
			'pico.campoEstado' => 'État / Région',
			'pico.maisInfoSecao' => 'Plus d\'informations',
			'pico.mapasGerais' => 'Cartes générales',
			'pico.nenhumElemento' => 'Aucun élément disponible.',
			'pico.buscarBoulderHint' => 'Rechercher un bloc (ex. V4) ou un secteur...',
			'pico.buscarEscaladaHint' => 'Rechercher une ligne (ex. 7a) ou un secteur...',
			'pico.dificuldadePrefixo' => ({required Object grau}) => 'Cotation : ${grau}',
			'pico.ultimaAtualizacaoNaoInformada' => 'Dernière mise à jour : inconnue',
			'pico.ultimaAtualizacaoHoje' => ({required Object hora}) => 'Dernière mise à jour : aujourd\'hui à ${hora}',
			'pico.ultimaAtualizacaoOntem' => ({required Object hora}) => 'Dernière mise à jour : hier à ${hora}',
			'pico.ultimaAtualizacaoData' => ({required Object data, required Object hora}) => 'Dernière mise à jour : le ${data} à ${hora}',
			'pico.subExplorarTitulo' => 'DÉCOUVRIR LE SITE',
			'pico.subIntroSubtitulo' => 'Présentation générale et introduction au site.',
			'pico.subSobreLocal' => 'À propos du site',
			'pico.subSobreLocalSubtitulo' => 'Histoire du massif, ouvertures pionnières et particularités locales.',
			'pico.subComoChegar' => 'Comment s\'y rendre',
			'pico.subComoChegarSubtitulo' => 'Instructions d\'accès et marche d\'approche jusqu\'au pied de la paroi.',
			'pico.subAbrirMaps' => 'Ouvrir dans Google Maps',
			'pico.subAbrirMapsSubtitulo' => 'Voir la position et lancer l\'itinéraire jusqu\'au site.',
			'pico.subExtrasSubtitulo' => 'Informations complémentaires sur le site.',
			'pico.subComunidadeTitulo' => 'COMMUNAUTÉ',
			'pico.subInformacoes' => 'Informations',
			'pico.subAssociacaoLocal' => 'Association locale',
			'pico.subParceiros' => 'Partenaires',
			'pico.subComercioLocal' => 'Commerces locaux',
			'pico.subApoieTitulo' => 'SOUTENIR LE SITE',
			'pico.subDoacaoPix' => 'Faire un don via Pix',
			'pico.subDoacaoPixSubtitulo' => ({required Object chave}) => 'Aidez à financer des plaquettes et relais en inox.\nClé Pix : ${chave}',
			'pico.subPixCopiadoToast' => 'Clé Pix copiée dans le presse-papiers !',
			'pico.subProdutos' => 'Produits du site',
			'pico.subPatrocinador' => 'Devenir sponsor',
			'pico.subPatrocinadorSubtitulo' => 'Associez votre marque de façon éthique et écologique à l\'escalade.',
			'pico.subEnviarInfo' => 'Envoyer une information',
			'pico.subEnviarInfoSubtitulo' => 'Contribuez en proposant de nouvelles voies ou des corrections.',
			'pico.regrasTitulo' => 'RÈGLES ET RECOMMANDATIONS',
			'pico.regrasVazio' => 'Aucune règle spécifique enregistrée pour ce site pour le moment. Merci de respecter les règles habituelles d\'éthique et de préservation de la nature.',
			'pico.gpsEmBreve' => 'Fonctionnalités GPS bientôt disponibles',
			'pico.setorTituloPagina' => 'SECTEURS & LIGNES',
			'pico.setorCompartilharTooltip' => 'Partager le secteur',
			'pico.setorCompartilharGrupoTooltip' => 'Partager la zone',
			'pico.setorNenhumSetorDisponivel' => 'Aucun secteur disponible.',
			'pico.setorNenhumaViaDisponivel' => 'Aucune voie disponible.',
			'pico.setorNenhumBoulderDisponivel' => 'Aucun bloc disponible.',
			'pico.setorNenhumSetorCadastrado' => 'Aucun secteur ni ligne enregistré pour ce site pour le moment.',
			'pico.setorNenhumSetorFiltrado' => 'Aucun secteur trouvé avec les filtres sélectionnés.',
			'pico.setorNenhumaEscaladaFiltrada' => 'Aucune ligne trouvée avec les filtres sélectionnés.',
			'pico.setorVerNoCroqui' => 'Voir sur le topo',
			'pico.setorAbrirCroquiSemantics' => ({required Object nome}) => 'Ouvrir le topo du secteur ${nome}',
			'pico.filtroPadrao' => 'PAR DÉFAUT',
			'pico.filtroPadraoMisto' => 'Par défaut',
			'pico.filtroGrau' => 'COTATION',
			'pico.filtroGrauMisto' => 'Cotation',
			'pico.filtroAlfabetico' => 'ALPHABÉTIQUE',
			'pico.filtroLocalizacao' => 'Localisation',
			'pico.filtroConquistaAutores' => 'Ouverture (Ouvreurs)',
			'pico.filtroApenasClassicas' => 'Classiques uniquement (★)',
			'pico.filtroClassicas' => 'Classiques (★)',
			'pico.filtroModalidadeInativa' => 'Discipline inactive',
			'pico.filtroTodosGrausFaixa' => ({required Object min, required Object max}) => 'Toutes les cotations (${min} à ${max})',
			'pico.filtroTodosGraus' => 'Toutes les cotations',
			'pico.filtroGrauUnico' => ({required Object grau}) => 'Cotation : ${grau}',
			'pico.filtroGrauFaixa' => ({required Object min, required Object max}) => 'Cotation : ${min} à ${max}',
			'pico.filtroConectorA' => 'à',
			'pico.filtroFaixaGrauVias' => 'Plage de cotations (Voies)',
			'pico.filtroFaixaGrauBoulders' => 'Plage de cotations (Blocs)',
			'pico.filtroFaixaGrau' => 'Plage de cotations',
			'pico.filtroAddSetorOuGrupo' => 'Ajouter un secteur ou une zone...',
			'pico.filtroAddSetor' => 'Ajouter un secteur...',
			'pico.filtroTodosSetoresGruposAdd' => 'Tous les secteurs et zones ont été ajoutés',
			'pico.filtroTodosSetoresAdd' => 'Tous les secteurs ont été ajoutés',
			'pico.filtroNenhumLocalAtual' => 'Aucun lieu dans les filtres actuels',
			'pico.filtroNenhumSetorAtual' => 'Aucun secteur dans les filtres actuels',
			'pico.filtroAddConquistador' => 'Ajouter un ouvreur...',
			'pico.filtroTodosConquistadoresAdd' => 'Tous les ouvreurs ont été ajoutés',
			'pico.filtroNenhumConquistadorAtual' => 'Aucun ouvreur dans les filtres actuels',
			'pico.croquiMapasInterativosContagem' => ({required Object n}) => 'Topos interactifs (${n})',
			'pico.croquiAbrirMapaInterativo' => 'Ouvrir le topo interactif',
			'pico.croquiTituloPagina' => 'Topo interactif',
			'pico.croquiMaisInfo' => 'Plus d\'infos',
			'pico.croquiVerMapas' => 'Voir les cartes',
			'pico.croquiIrParaSetor' => 'Aller au secteur',
			'pico.croquiIrParaGrupo' => 'Aller à la zone',
			'pico.croquiCentralizarTooltip' => 'Centrer l\'image',
			'pico.croquiPaginacaoDe' => ({required Object atual, required Object total}) => '${atual} sur ${total}',
			'pico.filtroSecaoFiltros' => 'FILTRES',
			'pico.filtroModalidadesTitulo' => 'Disciplines',
			'pico.setorNenhumaEscaladaFiltrosAtuais' => 'Aucune ligne trouvée avec les filtres actuels.',
			'pico.filtrosAtivos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('fr'))(n, one: '1 actif', other: '${n} actifs', ), 
			'sistema.modoExperimentalAtivo' => 'MODE EXPÉRIMENTAL ACTIF',
			'sistema.sair' => 'QUITTER',
			'sistema.sessaoPreviaEncerradaTitulo' => 'Session d\'aperçu terminée',
			'sistema.sessaoPreviaEncerradaCorpo' => 'La connexion avec l\'Éditeur Desktop a pris fin. Comme le mode aperçu est temporaire, nous avons automatiquement restauré le catalogue officiel d\'Aresta Climb pour que vous puissiez continuer à naviguer.',
			'sistema.faseBetaTitulo' => 'Phase bêta ouverte',
			'sistema.faseBetaIntro' => 'Aresta Climb est une initiative indépendante en développement actif avec la communauté des grimpeurs.',
			'sistema.faseBetaItem1Titulo' => 'Nouveaux secteurs et topos en continu',
			'sistema.faseBetaItem1Corpo' => 'Notre base de voies, blocs, topos et cartes s\'enrichit et se met à jour régulièrement.',
			'sistema.faseBetaItem2Titulo' => 'Fonctionnalités en évolution constante',
			'sistema.faseBetaItem2Corpo' => 'Des filtres avancés, des outils de navigation et des améliorations de performances sont en préparation.',
			'sistema.faseBetaItem3Titulo' => 'Construction communautaire',
			'sistema.faseBetaItem3Corpo' => 'Votre expérience sur le rocher est essentielle pour affiner les détails et prioriser ce qui compte vraiment.',
			'sistema.instagramOficial' => 'Instagram officiel',
			'sistema.comunidadeWhatsapp' => 'Communauté sur WhatsApp',
			'sistema.enviarSugestao' => 'Envoyer une suggestion',
			'sistema.rodapeVersaoBeta' => ({required Object versao}) => 'Aresta Climb v${versao} (Bêta ouverte)',
			'sistema.atualizeParaBaixar' => 'Mettez à jour Aresta pour recommencer à télécharger et synchroniser les topos.',
			'sistema.atualizacaoRecomendada' => 'Mise à jour recommandée : une nouvelle version est disponible.',
			'sistema.atualizar' => 'METTRE À JOUR',
			'sistema.atualizacaoNecessaria' => 'MISE À JOUR\nREQUISE',
			'sistema.versaoAntigaCorpo' => 'Votre version d\'Aresta est trop ancienne et n\'est plus prise en charge. Pour continuer à utiliser l\'application et explorer les topos, veuillez la mettre à jour depuis la boutique.',
			'sistema.atualizarAgora' => 'METTRE À JOUR MAINTENANT',
			'sistema.previaFalhaConectar' => ({required Object codigo}) => 'Impossible de se connecter à la session d\'aperçu « ${codigo} ».',
			'sistema.deepLinkNaoEncontrado' => ({required Object uid}) => 'Impossible de trouver la voie ou le secteur correspondant au code « ${uid} ». Vérifiez votre connexion Internet ou téléchargez d\'abord le site.',
			'sistema.migracaoVerificando' => 'Vérification de la connexion Internet...',
			'sistema.migracaoBaixando' => 'Téléchargement du nouveau catalogue de topos...',
			'sistema.migracaoErro' => 'Impossible de mettre à jour la base de données. Vérifiez votre connexion Internet.',
			'sistema.migracaoTitulo' => 'MISE À JOUR DE LA BASE DE DONNÉES',
			'sistema.migracaoCorpo' => 'Cette nouvelle version de l\'application inclut des mises à jour structurelles du catalogue de topos et nécessite une synchronisation unique par Internet.',
			'sistema.migracaoTentarNovamente' => 'Réessayer',
			'sistema.confirmarPreviaTitulo' => 'Passer en mode expérimental ?',
			'sistema.confirmarPreviaCorpo' => ({required Object alvo}) => 'Vous êtes sur le point de connecter l’application à la session ou au serveur expérimental « ${alvo} ». Voulez-vous continuer ?',
			'traducao_croqui.traduzidoPorIa' => 'Traduit par IA',
			'traducao_croqui.traducaoDesatualizada' => 'La traduction peut être obsolète',
			'traducao_croqui.verOriginal' => 'Voir l\'original',
			'traducao_croqui.verTraducao' => 'Voir la traduction',
			'traducao_croqui.originalEm' => ({required Object idioma}) => 'Original (${idioma})',
			'traducao_croqui.seloIaComAcao' => 'Traduit par IA · Voir l\'original',
			'traducao_croqui.seloDesatualizadaComAcao' => 'Traduction peut-être obsolète · Voir l\'original',
			'traducao_croqui.seloExibindoOriginalComAcao' => ({required Object idioma}) => 'Original (${idioma}) · Voir la traduction',
			'via.classica' => 'CLASSIQUE',
			'via.grauMaximo' => 'COTATION MAX',
			'via.grauOficial' => 'COTATION OFFICIELLE',
			'via.consensoComunidade' => 'CONSENSUS COMMUNAUTAIRE',
			'via.semVotos' => 'Aucun vote',
			'via.nAvaliacoes' => ({required Object n}) => '${n} évaluations',
			'via.distribuicaoVotos' => ({required Object n}) => 'RÉPARTITION DES VOTES (${n})',
			'via.grauJustoCurto' => 'Juste',
			'via.grauJustoZero' => 'Cotation juste (0)',
			'via.grauJustoComNota' => ({required Object grau}) => 'Juste (${grau})',
			'via.registreParaAvaliar' => 'Enregistrez votre ascension pour évaluer',
			'via.confirmamGrauPct' => ({required Object pct}) => '${pct} % confirment la cotation',
			'via.sugeremGrauPct' => ({required Object pct, required Object sinal}) => '${pct} % suggèrent ${sinal}',
			'via.linhaNumero' => ({required Object n}) => 'Ligne n° ${n}',
			'via.verNoCroquiInterativo' => 'VOIR SUR LE TOPO INTERACTIF',
			'via.compartilharTooltip' => 'Partager la ligne',
			'via.reportarAlertaTooltip' => 'Signaler une alerte de sécurité',
			'via.alertaRegistradoToast' => 'Alerte de sécurité enregistrée !',
			'via.comentarioAtualizadoToast' => 'Commentaire mis à jour !',
			'via.comentarioExcluidoToast' => 'Commentaire supprimé.',
			'via.ancoragemPrefixo' => ({required Object tipo}) => 'Relais : ${tipo}',
			'via.enfiadasContagem' => ({required Object n}) => 'LONGUEURS (${n})',
			'via.protecoesAbrev' => ({required Object n}) => '${n} points',
			'via.movelPrefixo' => ({required Object equip}) => 'Trad : ${equip}',
			'via.historicoConquista' => 'HISTORIQUE & OUVERTURE',
			'via.conquistadores' => 'OUVREURS / ÉQUIPEURS',
			'via.abertura' => 'OUVERTURE',
			'via.manutencao' => 'RÉÉQUIPEMENT / ENTRETIEN',
			'via.apoieManutencaoPix' => ({required Object chave}) => 'Soutenir le rééquipement (Copier Pix : ${chave})',
			'via.pixManutencaoCopiadoToast' => 'Clé Pix copiée dans le presse-papiers !',
			'via.videosBetasContagem' => ({required Object n}) => 'VIDÉOS & MÉTHODES (${n})',
			'via.betasComunidadeContagem' => ({required Object n}) => 'MÉTHODES DE LA COMMUNAUTÉ (${n})',
			'via.editarComentarioTooltip' => 'Modifier le commentaire',
			'via.excluirComentarioTooltip' => 'Supprimer le commentaire',
			'via.editarComentarioTitulo' => 'Modifier le commentaire',
			'via.editarComentarioSubtitulo' => 'Mettez à jour votre note ou méthode publique sur cette ligne.',
			'via.excluirComentarioTitulo' => 'Supprimer le commentaire ?',
			'via.excluirComentarioCorpo' => 'Votre commentaire public sera définitivement supprimé de cette ligne.',
			'via.projeto' => 'Projet',
			'via.mediaPrefixo' => ({required Object media}) => 'Moy. ${media}',
			'via.artificialLivre' => ({required Object art, required Object livre}) => 'Artificiel ${art} (${livre} en libre)',
			'via.artificialPuro' => ({required Object art}) => 'Artificiel ${art}',
			'via.guiaOficialConquistador' => 'Topo officiel / Ouvreur',
			'via.specExtensao' => 'LONGUEUR',
			'via.specParede' => 'PAROI',
			'via.specExposicao' => 'EXPOSITION',
			'via.specEnfiadas' => 'LONGUEURS',
			'via.specComprimento' => 'LONGUEUR TOTALE',
			'via.specMaiorEnfiada' => 'PLUS GRANDE LONGUEUR',
			'via.specDuracao' => 'DURÉE',
			'via.specTipo' => 'TYPE',
			'via.specDistancia' => 'DISTANCE',
			'via.specAltura' => 'HAUTEUR',
			'via.specProtecoes' => 'POINTS',
			'via.secaoDescricao' => 'Description',
			'via.secaoPecasMoveis' => 'Matériel trad',
			'via.secaoRackEquipamento' => 'Matériel & Rack',
			'via.secaoDescricaoAcesso' => 'Description de l\'approche',
			'via.secaoDescricaoAncoragem' => 'Description du relais',
			'via.enfiadaNumero' => ({required Object n}) => 'Longueur ${n}',
			'via.betaEmOrigem' => ({required Object origem}) => 'Méthode sur ${origem}',
			'via.assistirVideoBeta' => 'Regarder la vidéo de méthode',
			'via.video' => 'Vidéo',
			'via.consensoEmFormacao' => 'En formation',
			'via.minimoVotosConsenso' => ({required Object minimo, required Object atual}) => 'Minimum ${minimo} votes (${atual}/${minimo})',
			_ => null,
		};
	}
}
