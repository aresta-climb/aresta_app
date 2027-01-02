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
class TranslationsEs extends Translations with BaseTranslations<AppLocale, Translations> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	TranslationsEs({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.es,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <es>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	/// Access flat map
	@override dynamic operator[](String key) => _meta.getTranslation(key) ?? super[key];

	late final TranslationsEs _root = this; // ignore: unused_field

	@override 
	TranslationsEs $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => TranslationsEs(meta: meta ?? this.$meta);

	// Translations
	@override late final _Translations$alerta$es alerta = _Translations$alerta$es._(_root);
	@override late final _Translations$auth$es auth = _Translations$auth$es._(_root);
	@override late final _Translations$caderneta$es caderneta = _Translations$caderneta$es._(_root);
	@override late final _Translations$clima$es clima = _Translations$clima$es._(_root);
	@override late final _Translations$compartilhamento$es compartilhamento = _Translations$compartilhamento$es._(_root);
	@override late final _Translations$comum$es comum = _Translations$comum$es._(_root);
	@override late final _Translations$comunidade$es comunidade = _Translations$comunidade$es._(_root);
	@override late final _Translations$configuracoes$es configuracoes = _Translations$configuracoes$es._(_root);
	@override late final _Translations$explorar$es explorar = _Translations$explorar$es._(_root);
	@override late final _Translations$feedback$es feedback = _Translations$feedback$es._(_root);
	@override late final _Translations$home$es home = _Translations$home$es._(_root);
	@override late final _Translations$legal$es legal = _Translations$legal$es._(_root);
	@override late final _Translations$meus_croquis$es meus_croquis = _Translations$meus_croquis$es._(_root);
	@override late final _Translations$modalidades$es modalidades = _Translations$modalidades$es._(_root);
	@override late final _Translations$navegacao$es navegacao = _Translations$navegacao$es._(_root);
	@override late final _Translations$perfil$es perfil = _Translations$perfil$es._(_root);
	@override late final _Translations$pico$es pico = _Translations$pico$es._(_root);
	@override late final _Translations$sistema$es sistema = _Translations$sistema$es._(_root);
	@override late final _Translations$traducao_croqui$es traducao_croqui = _Translations$traducao_croqui$es._(_root);
	@override late final _Translations$via$es via = _Translations$via$es._(_root);
}

// Path: alerta
class _Translations$alerta$es extends Translations$alerta$pt_BR {
	_Translations$alerta$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String prefixoSemantics({required Object rotulo}) => 'Alerta: ${rotulo}';
	@override String get faunaTitulo => 'Fauna';
	@override String get faunaDesc => 'Abejas, avispas, serpientes, aves anidando u otros animales en la vía.';
	@override String get rochaInstavelTitulo => 'Roca o Agarre Inestable';
	@override String get rochaInstavelDesc => 'Bloque suelto, laja peligrosa o canto a punto de romperse.';
	@override String get protecaoPrecariaTitulo => 'Seguro Precario';
	@override String get protecaoPrecariaDesc => 'Chapa suelta, corrosión severa o reunión dañada.';
	@override String get exposicaoTitulo => 'Exposición E4+';
	@override String get exposicaoDesc => 'Aleje severo (E4+), riesgo de caída al suelo o seguros distantes.';
	@override String get criadoPorVoce => 'CREADO POR TI';
	@override String get confirmadoMaisUm => 'CONFIRMADO (+1)';
	@override String reportadoPorEm({required Object autor, required Object data, required Object n}) => 'Reportado por ${autor} el ${data} • ${n}x confirmado';
	@override String get entreParaConfirmar => 'Inicia sesión en Perfil para confirmar o actualizar esta alerta.';
	@override String get aindaEstaLa => '¿Sigue ahí?';
	@override String get naoJaResolveu => 'No, ya se resolvió';
	@override String get reportadoPorVoceCheck => '✓ Reportado por ti';
	@override String get confirmadoPorVoceCheck => '✓ Confirmado por ti';
	@override String get simAindaEstaLa => 'Sí, sigue ahí';
	@override String get editarBtn => 'Editar alerta';
	@override String get excluirBtn => 'Eliminar alerta';
	@override String get resolvidoToast => 'Alerta marcada como resuelta.';
	@override String resolvidoNaViaToast({required Object nome}) => 'Alerta en ${nome} marcada como resuelta.';
	@override String get atualizadoToast => '¡Alerta actualizada!';
	@override String get falhaAtualizarToast => 'No se pudo actualizar esta alerta.';
	@override String get excluidoToast => 'Alerta eliminada.';
	@override String get editarModalTitulo => 'Editar Alerta en la Vía';
	@override String get reportarModalTitulo => 'Reportar Alerta en la Vía';
	@override String get editarModalSub => 'Actualiza la categoría o el detalle de esta alerta de seguridad.';
	@override String get reportarModalSub => 'Avisa a otros escaladores sobre riesgos inmediatos en esta línea.';
	@override String get detalheLabel => 'Detalle rápido (opcional)';
	@override String get detalheHint => 'Ej.: Panal cerca de la 3ª chapa';
	@override String get enviarBtn => 'Enviar Alerta';
	@override String get excluirModalTitulo => '¿Eliminar Alerta?';
	@override String get excluirModalCorpo => 'Esta alerta de seguridad se eliminará permanentemente de la vía.';
	@override String get resolvidoStatus => 'Resuelta';
	@override String get marcarResolvido => 'Marcar resuelta';
	@override String ativoConfirmacoes({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(n,
		one: 'Activa • 1 confirmación',
		other: 'Activa • ${n} confirmaciones',
	);
}

// Path: auth
class _Translations$auth$es extends Translations$auth$pt_BR {
	_Translations$auth$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get entrarTitulo => 'Inicia sesión en tu cuenta';
	@override String get entrarSubtitulo => 'Entra sin contraseña usando tu cuenta social o un código de 6 dígitos enviado por correo para sincronizar tu libreta.';
	@override String get continuarGoogle => 'Continuar con Google';
	@override String get continuarApple => 'Continuar con Apple';
	@override String get continuarEmail => 'Continuar con correo';
	@override String get voltarOpcoesLogin => 'Otras opciones de acceso';
	@override String get emailLabel => 'Correo electrónico';
	@override String aguardeSegundos({required Object s}) => 'Espera ${s}s';
	@override String get receberCodigoEmail => 'Recibir código por correo';
	@override String get codigo6DigitosLabel => 'Código de acceso';
	@override String get confirmarCodigo => 'Confirmar código';
	@override String reenviarComSegundos({required Object s}) => 'Reenviar código (${s}s)';
	@override String get reenviarCodigo => 'Reenviar código';
	@override String get usarOutroEmail => 'Usar otro correo';
	@override String limiteTemporario({required Object s}) => 'Límite temporal alcanzado. Espera ${s}s para solicitar otro código.';
	@override String codigoEnviadoPara({required Object email}) => 'Enviamos un código de acceso a ${email}. Revisa tu bandeja de entrada y spam.';
	@override String get erroEnviarCodigo => 'No se pudo enviar el código de acceso. Inténtalo de nuevo.';
	@override String get erroValidarCodigo => 'No se pudo validar el código de acceso. Inténtalo de nuevo.';
	@override String get erroGoogle => 'No se pudo iniciar sesión con Google. Inténtalo de nuevo.';
	@override String get semContaGoogleDispositivo => 'No se encontró ninguna cuenta de Google en este dispositivo. Agrega una cuenta de Google en los ajustes del dispositivo o inicia sesión con código por correo.';
	@override String get erroApple => 'No se pudo iniciar sesión con Apple. Inténtalo de nuevo.';
	@override String get semConexao => 'Sin conexión a internet. Verifica tu señal e inténtalo de nuevo.';
	@override String get srvChaveInvalida => 'Clave de servidor inválida. Inténtalo de nuevo.';
	@override String get srvCodigoExpirado => 'El código de acceso expiró o no es válido.';
	@override String get srvEmailInvalido => 'Ingresa un correo electrónico válido.';
	@override String get srvProvedorDesabilitado => 'El proveedor de autenticación no está habilitado.';
	@override String get srvCredencialInvalida => 'No se pudo validar la credencial nativa en el servidor.';
	@override String get srvLimiteEnvio => 'Límite de envío alcanzado. Espera unos instantes e inténtalo de nuevo.';
	@override String get srvSessaoExpirada => 'Tu sesión expiró. Inicia sesión nuevamente.';
	@override String get srvContaSuspensa => 'Esta cuenta ha sido suspendida o desactivada.';
	@override String get srvCancelado => 'Autenticación cancelada por el escalador.';
	@override String get validacaoCodigo6Digitos => 'Ingresa el código numérico de 6 a 8 dígitos enviado por correo.';
	@override String get servicoIndisponivel => 'Servicio de autenticación no disponible en este momento.';
	@override String srvCooldownApos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(n,
		one: 'Por seguridad, solo puedes solicitar un nuevo código tras 1 segundo.',
		other: 'Por seguridad, solo puedes solicitar un nuevo código tras ${n} segundos.',
	);
	@override String srvCooldownCada({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(n,
		one: 'Por seguridad, solo puedes solicitar un nuevo código cada 1 segundo.',
		other: 'Por seguridad, solo puedes solicitar un nuevo código cada ${n} segundos.',
	);
}

// Path: caderneta
class _Translations$caderneta$es extends Translations$caderneta$pt_BR {
	_Translations$caderneta$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get estatClimaTituloPagina => 'FUENTES Y VALIDACIÓN DEL CLIMA';
	@override String get estatClimaSubtituloHeroi => 'La precisión de la capa de lluvia y fuego se está validando con estaciones meteorológicas (INMET) y pluviómetros (CEMADEN). Solo publicaremos un índice de acierto cuando pueda reproducirse a partir de los datos.';
	@override String get estatClimaSecaoFontesTitulo => 'FUENTES ESPECÍFICAS UTILIZADAS';
	@override String get estatClimaGrupoFontesMeteo => '4 FUENTES METEOROLÓGICAS, PLUVIÓMETROS, RADAR Y MONITOREO';
	@override String get estatClimaGrupoFontesNasa => '3 RECURSOS PÚBLICOS DE MISIONES DE LA NASA';
	@override String get estatClimaFonteRainViewerDesc => 'Mosaico prioritario de radares Doppler terrestres (z=7, ~1,1 km/px) y máscara de alcance para ubicar células convectivas reales.';
	@override String get estatClimaFonteCemadenDesc => 'Red nacional de pluviómetros automáticos en tierra con lecturas físicas cada 10 minutos, cubriendo lluvia baja bajo el haz del radar.';
	@override String get estatClimaFonteInpeDesc => 'Programa BDQueimadas del INPE para monitoreo diario de focos de calor en biomas brasileños.';
	@override String get estatClimaFonteFirmsDesc => 'Sensores térmicos orbitales VIIRS (375 m) y MODIS (1 km) de las misiones Suomi NPP, NOAA-20 y Aqua/Terra.';
	@override String get estatClimaFonteSrtmDesc => 'Shuttle Radar Topography Mission (30 m preprocesado offline + Supabase) para altimetría real, sombreado y curvas de nivel.';
	@override String get estatClimaFonteBlueMarbleDesc => 'Mosaico satelital terrestre Next Generation de la NASA empleado en el globo.';
	@override String get estatClimaAvisoFinal => 'Los microclimas de pared, filtraciones, orientación solar y viento local alteran el secado real de la roca. Evalúa siempre las condiciones en persona.';
	@override String get tituloPagina => 'MI LIBRETA';
	@override String get ascensaoAtualizadaToast => '¡Ascensión actualizada en tu libreta!';
	@override String get viaIndisponivelOffline => 'Vía no disponible offline en este momento.';
	@override String get totalCadenas => 'Total de Encadenes';
	@override String get taxaAVistaFlash => 'Tasa A Vista/Flash';
	@override String get maiorGrauVias => 'Máximo Grado (Vías)';
	@override String get maiorGrauBoulders => 'Máximo Grado (Bloques)';
	@override String get piramideTitulo => 'Pirámide de Grados';
	@override String get nenhumaAscensaoModalidade => 'Ninguna ascensión registrada en esta modalidad.';
	@override String historicoContagem({required Object n}) => 'Historial de Ascensiones (${n})';
	@override String meusAlertasContagem({required Object n}) => 'Mis Alertas en la Roca (${n})';
	@override String get nenhumaAscensaoAinda => 'Ninguna ascensión registrada aún';
	@override String get nenhumaAscensaoSub => 'Tus encadenes guardados en las páginas de las vías aparecerán aquí.';
	@override String get editarAscensaoTooltip => 'Editar ascensión';
	@override String get excluirAscensaoTooltip => 'Eliminar ascensión';
	@override String get excluirAscensaoTitulo => '¿Eliminar Ascensión?';
	@override String get excluirAscensaoCorpo => 'Esto eliminará este registro permanentemente de tu libreta.';
	@override String get estiloEsportivoLabel => 'Estilo de Escalada';
	@override String get tentativasPegasLabel => 'Intentos / Pegues';
	@override String get dataAscensaoLabel => 'Fecha de Ascensión';
	@override String get notasPrivadasLabel => 'Notas Privadas (Crux / Beta)';
	@override String get notasPrivadasHint => 'Ej: Talón izquierdo en la 3ª chapa, llevar cinta larga...';
	@override String get cadenaSalvaToast => '¡Encadene guardado en la libreta!';
	@override String get tentativaSalvaToast => '¡Intento guardado en la libreta!';
	@override String get contribuicaoPublica => 'CONTRIBUCIÓN PÚBLICA';
	@override String get percepcaoGrau => 'Percepción del grado de la línea:';
	@override String get betaOpcionalLabel => 'Beta de la Comunidad (opcional)';
	@override String get betaOpcionalHint => 'Ej.: Cinta 3 larga; buena lectura por la izquierda en el crux.';
	@override String get conecteParaContribuir => 'Conecta tu cuenta en Perfil para enviar votos y betas públicos a la guía comunitaria.';
	@override String get editarModalTitulo => 'Editar Ascensión';
	@override String get registrarModalTitulo => 'Registrar Ascensión';
	@override String get salvarEContribuir => 'Guardar Encadene y Contribuir';
	@override String get salvarNaCaderneta => 'Guardar en la Libreta';
	@override String encadenadaEm({required Object data, required Object estilo}) => 'Encadenada el ${data} (${estilo})';
	@override String tentativaEm({required Object data}) => 'Intento el ${data}';
	@override String get novaAscensaoBtn => 'Nueva Ascensión / Intento';
	@override String get registrarCadenaBtn => 'Registrar Encadene / Intento';
	@override String get verNaCaderneta => 'Ver en libreta';
	@override String get votoGrauSomenteCadena => 'Registra un encadene (A Vista, Flash o Ensayado) para votar la dificultad de la vía.';
}

// Path: clima
class _Translations$clima$es extends Translations$clima$pt_BR {
	_Translations$clima$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get seco => 'Seco';
	@override String get possivelmenteUmido => 'Posiblemente húmedo';
	@override String get rochaSecaSemChuva => 'Probablemente seco · Sin lluvia cercana (4 días)';
	@override String chuvaProximaHoje({required Object data}) => 'lluvia cercana hoy (${data})';
	@override String get notaJanelaQuatroDias => 'Ventana conservadora de 4 días reiniciada con cada lluvia regional. Verifica siempre la roca en el lugar.';
	@override String get notaEstimativaSatelite => 'Basado en pluviómetro y radar — las filtraciones locales pueden variar.';
	@override String get semMedicao => 'Sin medición';
	@override String get notaSemMedicao => 'Ningún pluviómetro ni radar midió lluvia en esta zona. Revisa la roca en el lugar.';
	@override String get historicoTitulo => 'Lluvia medida en los últimos 14 días';
	@override String historicoTotal({required Object mm, required Object medidos, required Object dias}) => '${mm} mm en ${medidos} de ${dias} días medidos';
	@override String historicoMaiorDia({required Object mm, required Object data}) => 'Día más lluvioso: ${mm} mm (${data})';
	@override String historicoFonte({required Object estacao, required Object km}) => 'Pluviómetro CEMADEN • ${estacao} • ${km} km';
	@override String get historicoSemPluviometro => 'Sin pluviómetro cercano — historial no disponible para esta zona';
	@override String historicoEmFormacao({required Object data}) => 'Historial en formación desde ${data}';
	@override String get historicoAindaIndisponivel => 'El historial de lluvia medida aún no está disponible para esta zona.';
	@override String historicoAtualizadoEm({required Object data}) => 'Actualizado el ${data}';
	@override String get historicoDiaSemMedicao => 'Días rayados: sin medición';
	@override String chuva24h({required Object mm}) => 'Últimas 24 h: ${mm} mm';
	@override String historicoResumoCompacto({required Object mm}) => '${mm} mm medidos en 14 días';
	@override String get chuvaFraca => 'Lluvia débil';
	@override String get chuvaModerada => 'Lluvia moderada';
	@override String get chuvaForte => 'Lluvia fuerte';
	@override String get tempestadeSevera => 'Tormenta severa';
	@override String get focoIsolado => 'Foco térmico aislado';
	@override String get focoQueimada => 'Foco de quema';
	@override String get incendioAtivo => 'Incendio activo';
	@override String get incendioSevero => 'Incendio severo';
	@override String contagemDias({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(n,
		one: '1 día',
		other: '${n} días',
	);
	@override String chuvaProximaDias({required num n, required Object data}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(n,
		one: 'lluvia cercana hace 1 día (${data})',
		other: 'lluvia cercana hace ${n} días (${data})',
	);
}

// Path: compartilhamento
class _Translations$compartilhamento$es extends Translations$compartilhamento$pt_BR {
	_Translations$compartilhamento$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String confiraPico({required Object pico, required Object loc, required Object url}) => 'Mira el croquis de ${pico}${loc} en Aresta:\n${url}';
	@override String confiraGrupo({required Object grupo, required Object pico, required Object url}) => 'Mira ${grupo} en ${pico} en Aresta:\n${url}';
	@override String confiraSetor({required Object setor, required Object pico, required Object url}) => 'Mira ${setor} en ${pico} en Aresta:\n${url}';
	@override String confiraEscalada({required Object via, required Object grau, required Object setor, required Object pico, required Object url}) => 'Mira ${via}${grau}${setor} en ${pico} en Aresta:\n${url}';
	@override String get modalTitulo => 'Compartir';
	@override String get modalSubtitulo => 'Elige entre tarjeta visual para Stories o enlace clicable';
	@override String get btnImagemStories => 'Compartir Imagen (Stories)';
	@override String get btnLinkRapido => 'Compartir Enlace (WhatsApp)';
	@override String get linkCopiadoParaStoriesToast => '¡Enlace copiado! Pégalo en el sticker de Enlace en Stories si quieres.';
	@override String get acaoToastCaderneta => 'Compartir';
	@override String get seloAscensaoTooltip => 'Compartir ascensión';
	@override String get cardTipoPico => 'ZONA DE ESCALADA';
	@override String get cardTipoGrupo => 'GRUPO DE SECTORES';
	@override String get cardTipoSetor => 'SECTOR DE ESCALADA';
	@override String cardFaixaGraus({required Object faixa}) => 'Grados ${faixa}';
	@override String cardContagemSetores({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(n,
		one: '1 sector',
		other: '${n} sectores',
	);
	@override String cardContagemEscaladas({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(n,
		one: '1 escalada',
		other: '${n} escaladas',
	);
}

// Path: comum
class _Translations$comum$es extends Translations$comum$pt_BR {
	_Translations$comum$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get seletorIdiomaTitulo => 'IDIOMA DE LA APLICACIÓN';
	@override String get seletorIdiomaSubtitulo => 'Elige el idioma mostrado en todas las pantallas de Aresta Climb.';
	@override String get seletorIdiomaTooltip => 'Cambiar idioma de la aplicación';
	@override String get voltar => 'Volver';
	@override String get segureParaInicio => 'Mantén pulsado para ir a Inicio';
	@override String get fechar => 'Cerrar';
	@override String get cancelar => 'Cancelar';
	@override String get cancelarCaixaAlta => 'CANCELAR';
	@override String get salvar => 'Guardar';
	@override String get salvarAlteracoes => 'Guardar Cambios';
	@override String get excluir => 'Eliminar';
	@override String get excluirCaixaAlta => 'ELIMINAR';
	@override String get entendi => 'ENTENDIDO';
	@override String get tentarNovamente => 'Intentar de nuevo';
	@override String get desfazer => 'Deshacer';
	@override String get limpar => 'Limpiar';
	@override String get aplicar => 'Aplicar';
	@override String get semNome => 'Sin Nombre';
	@override String get semNomeCaixaAlta => 'SIN NOMBRE';
	@override String get localDesconhecido => 'LUGAR DESCONOCIDO';
	@override String get pico => 'Zona';
	@override String get setor => 'Sector';
	@override String get grupo => 'Grupo';
	@override String get offline => 'Sin conexión';
	@override String get salvoOffline => 'Guardado offline';
	@override String get salvoOfflineCaixaAlta => 'GUARDADO OFFLINE';
	@override String get catalogo => 'Catálogo';
	@override String abrindo({required Object titulo}) => 'Abriendo ${titulo}...';
	@override String baixando({required Object nome}) => 'Descargando ${nome}...';
	@override String baixadoSucesso({required Object nome}) => '${nome} descargado';
	@override String salvoOfflineToast({required Object nome}) => '¡${nome} guardado offline!';
	@override String falhaBaixar({required Object nome}) => 'Error al descargar ${nome}';
	@override String get semConexao => 'Sin conexión a internet.';
	@override String get erroAbrirLink => 'Error al abrir el enlace.';
	@override String get linkCopiado => '¡Enlace copiado!';
	@override String get abrirLink => 'ABRIR ENLACE';
	@override String get acessar => 'ABRIR ';
	@override String get verificandoAtualizacoes => 'Buscando actualizaciones...';
	@override String get erroVerificarAtualizacoes => 'Error al buscar actualizaciones. Inténtalo más tarde.';
	@override String concluidoComFalhas({required Object falhas}) => 'Completado con errores: ${falhas}';
	@override String get catalogoAtualizadoSucesso => '¡Catálogo actualizado con éxito!';
	@override String get catalogoJaAtualizado => 'El catálogo ya está actualizado.';
	@override String get nenhumCroquiPrecisavaAtualizar => 'Ningún croquis necesitaba actualizarse.';
	@override String get croquisAtualizados => '¡Los croquis fueron actualizados!';
	@override String get sincronizandoServing => 'Sincronizando con el servidor...';
	@override String get semConexaoServing => 'Sin conexión con el servidor.';
	@override String get erroSincronizarServing => 'Error al sincronizar con el servidor. Inténtalo más tarde.';
	@override String sincronizadoComFalhas({required Object falhas}) => 'Sincronizado con errores en: ${falhas}';
	@override String get catalogoAtualizadoServing => '¡Catálogo actualizado desde el servidor!';
	@override String get catalogoJaRecenteServing => 'El catálogo ya está en la última versión.';
	@override String get versaoDesatualizadaToast => 'Tu versión de Aresta está desactualizada. Actualízala para seguir descargando croquis.';
	@override String guiaAtualizadoToast({required Object nome}) => '¡La guía de ${nome} fue actualizada!';
	@override String get erroSincronizarDadosToast => 'Error al sincronizar los datos. Inténtalo más tarde.';
	@override String get croquisBaixadosAtualizadosToast => '¡Tus croquis descargados han sido actualizados!';
	@override String get atualizadoAgora => 'actualizado ahora';
	@override String get enviarFeedbackTooltip => 'Enviar Sugerencia / Error';
	@override String get feedbackIndisponivelDev => 'El envío de comentarios no está disponible en este entorno de desarrollo.';
	@override String get sincronizarServingTooltip => 'Sincronizar con servidor';
	@override String get buscarPicosHint => 'Buscar zonas para escalar...';
	@override String get mapaGeral => 'Mapa General';
	@override String get fecharCaixaAlta => 'CERRAR';
	@override String notifBaixandoPct({required Object pct}) => 'Descargando... ${pct}%';
	@override String get notifCroquiSalvoOffline => '✓ Croquis guardado para uso offline.';
	@override String get notifFalhaBaixarCroqui => 'Error al descargar el croquis. Verifica tu conexión.';
	@override String aplicarResultados({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(n,
		one: 'Aplicar (1 resultado)',
		other: 'Aplicar (${n} resultados)',
	);
	@override String atualizadoHaAnos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(n,
		one: 'actualizado hace 1 año',
		other: 'actualizado hace ${n} años',
	);
	@override String atualizadoHaMeses({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(n,
		one: 'actualizado hace 1 mes',
		other: 'actualizado hace ${n} meses',
	);
	@override String atualizadoHaDias({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(n,
		one: 'actualizado hace 1 día',
		other: 'actualizado hace ${n} días',
	);
	@override String atualizadoHaHoras({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(n,
		one: 'actualizado hace 1 hora',
		other: 'actualizado hace ${n} horas',
	);
	@override String atualizadoHaMinutos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(n,
		one: 'actualizado hace 1 minuto',
		other: 'actualizado hace ${n} minutos',
	);
}

// Path: comunidade
class _Translations$comunidade$es extends Translations$comunidade$pt_BR {
	_Translations$comunidade$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get sobreTimeTitulo => 'SOBRE EL EQUIPO';
	@override String get sobreTimeSub => 'Conoce a los desarrolladores y colaboradores del proyecto Aresta.';
	@override String get whatsappTitulo => 'GRUPO DE WHATSAPP';
	@override String get whatsappSub => 'Participa para resolver dudas, dar ideas y recibir avisos de Aresta.';
	@override String get instagramTitulo => 'INSTAGRAM OFICIAL';
	@override String get instagramSub => 'Sigue las últimas novedades, actualizaciones y detrás de escena.';
	@override String get linkedinTitulo => 'LINKEDIN DEL PROYECTO';
	@override String get linkedinSub => 'Sigue novedades, crecimiento y el lado institucional de Aresta.';
	@override String get githubTitulo => 'GITHUB DE ARESTA';
	@override String get githubSub => 'Accede al perfil con los repositorios abiertos en GitHub.';
	@override String get termosTitulo => 'Términos de Uso y Privacidad';
	@override String get termosSub => 'Asunción voluntaria de riesgos y directrices de privacidad offline.';
	@override String rodapeVersao({required Object versao}) => 'Aresta Climb v${versao} • Beta Abierta';
	@override String get iniciativaLivre => 'Una iniciativa independiente por el montañismo libre.';
	@override String get termosModalHeader => 'TÉRMINOS Y PRIVACIDAD';
	@override String get politicaModalHeader => 'POLÍTICA DE PRIVACIDAD';
	@override String get timeConhecaSubtitulo => 'QUIÉNES MANTIENEN ARESTA';
	@override String get timeToqueFotoLinhaTempo => 'Toca una persona para conocer su participación en el proyecto';
	@override String timePeriodoAtividade({required Object inicio, required Object fim}) => 'En el proyecto de ${inicio} a ${fim}';
	@override String timePeriodoAtePresente({required Object inicio}) => 'En el proyecto desde ${inicio} hasta el presente';
	@override String get timePresente => 'presente';
	@override String get timeFecharLinhaTempo => 'Cerrar detalles';
	@override String get timeAreaCodigo => 'Código';
	@override String get timeAreaDesign => 'Diseño';
	@override String get timeAreaMarketing => 'Marketing';
	@override String get timeAreaGrowth => 'Growth';
	@override String get timeOutrosContribuidoresTitulo => 'OTROS COLABORADORES';
	@override String get timeOutrosContribuidoresSubtitulo => 'Personas que colaboraron en etapas anteriores de la construcción de Aresta.';
	@override String get timeMantenedoresTitulo => 'MANTENEDORES Y AUTORES DE CROQUIS';
	@override String get timeMantenedoresSubtitulo => 'Equipadores, autores y asociaciones locales que mapean, equipan y cuidan las zonas catalogadas en Aresta.';
	@override String get timeMantenedoresReivindicar => '¿Eres autor de un croquis? Descubre cómo asumir la revisión oficial';
	@override String timeMantenedoresVerTodos({required Object n}) => 'Ver los ${n} croquis';
	@override String get timeMantenedoresMostrarMenos => 'Mostrar menos';
	@override late final _Translations$comunidade$timeResumos$es timeResumos = _Translations$comunidade$timeResumos$es._(_root);
}

// Path: configuracoes
class _Translations$configuracoes$es extends Translations$configuracoes$pt_BR {
	_Translations$configuracoes$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get titulo => 'Ajustes';
	@override String get idiomaTitulo => 'IDIOMA';
	@override String get idiomaSubtitulo => 'Cambia al instante el idioma de toda la aplicación.';
	@override String get aparenciaTitulo => 'APARIENCIA';
	@override String get aparenciaSub => 'Personaliza el tema de la aplicación.';
	@override String get escolherTemaManual => 'Elegir tema manualmente';
	@override String get temaEscuro => 'OSCURO';
	@override String get perfilCadernetaTitulo => 'PERFIL Y LIBRETA';
	@override String get perfilCadernetaSub => 'Muestra u oculta tu perfil y registro de encadenes sin borrar tus datos locales.';
	@override String get exibirPerfilSwitch => 'Mostrar Perfil y Libreta en pantallas';
	@override String get exploracaoClimaBetaTitulo => 'MAPA 3D Y CLIMA (EXPERIMENTAL)';
	@override String get exploracaoClimaBetaSub => 'Sustituye el mapa clásico por el mapa 3D/2D experimental con radar de lluvia y fuego en Explorar y activa el indicador de humedad en la página del sector.';
	@override String get exploracaoClimaBetaSwitch => 'Activar nuevo Explorar e indicador de humedad';
	@override String get conectarEditorTitulo => 'Conectar Editor';
	@override String get conectarEditorInstrucao => 'Ingresa el código de 8 caracteres del Editor o escanea el código QR.';
	@override String get conectarEditorHint => 'ej: k9x2-p83a o URL completa';
	@override String get escanearQrBtn => 'ESCANEAR CÓDIGO QR';
	@override String get comoFuncionaEditor => '¿Cómo funciona el Editor de Escritorio? Saber más';
	@override String get conectarBtn => 'CONECTAR';
	@override String get modoExperimentalTitulo => 'MODO EXPERIMENTAL / VISTA PREVIA';
	@override String get modoExperimentalSub => 'Visualizando croquis sincronizados en tiempo real con el Editor.';
	@override String get voltarModoOficialBtn => 'VOLVER AL MODO OFICIAL';
	@override String get modoOficialTitulo => 'MODO OFICIAL';
	@override String get modoOficialSub => 'Conectado a la base oficial de Aresta Climb. Puedes conectar el Editor de Escritorio para probar nuevos croquis en vivo.';
	@override String get conectarEditorPreviaBtn => 'CONECTAR AL EDITOR / PREVIA';
	@override String get comoFazerSaibaMais => '¿Cómo hacerlo? Saber más';
	@override String get voltandoOficialToast => 'Volviendo al catálogo oficial...';
	@override String get reativandoExpToast => 'Reactivando datos experimentales locales...';
	@override String get reativarExpBtn => 'REACTIVAR MODO EXPERIMENTAL';
	@override String get apagarTudoTitulo => '¿Borrar Todo?';
	@override String get apagarTudoCorpo => 'Esto borrará permanentemente el índice experimental y todas las zonas descargadas en modo previo. ¿Continuar?';
	@override String get apagarTudoBtn => 'BORRAR TODO';
	@override String get ambienteExpLimpoToast => 'Entorno experimental limpio.';
	@override String get limparExpBtn => 'LIMPIAR DATOS EXPERIMENTALES';
	@override String get conectadoEditorToast => '¡Conectado al repositorio del editor!';
	@override String erroIndiceStatus({required Object status}) => 'Error: No se pudo acceder al índice (Estado ${status})';
	@override String get erroConexaoUrl => 'Error de conexión: Verifica la URL';
	@override String get testarObsolescenciaBtn => 'PROBAR AVISO DE OBSOLESCENCIA';
	@override String get testarBloqueioBtn => 'PROBAR PANTALLA DE BLOQUEO';
}

// Path: explorar
class _Translations$explorar$es extends Translations$explorar$pt_BR {
	_Translations$explorar$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get viagemSheetTitulo => 'Estimación de viaje';
	@override String get viagemSheetTempoMedioRotulo => 'Tiempo medio (flujo normal)';
	@override String get viagemSheetDistanciaEstradaRotulo => 'Distancia por carretera';
	@override String get viagemSheetNotaExplicativa => 'Calculado sin conexión con las vías y límites de OpenStreetMap desde tu ubicación actual. No incluye tráfico en tiempo real — en horas punta puede tardar más.';
	@override String get viagemSheetVerTransitoMapsBtn => 'Ver tráfico en Google Maps';
	@override String get viagemSheetFecharBtn => 'Entendido';
	@override String get buscaHint => 'Buscar zona, ciudad o vía...';
	@override String get trocarServing => 'Cambiar servidor';
	@override String ateKm({required Object km}) => 'Hasta ${km} km';
	@override String get viasBrasileiro => 'Vías (Escala BR)';
	@override String get boulderEscalaV => 'Bloque (Escala V)';
	@override String get filtrosOrdenacao => 'Filtros y Orden';
	@override String get ordenacaoSecao => 'ORDENAR POR';
	@override String get maisProximos => 'Más cercanos';
	@override String get alfabeticoAZ => 'Alfabético (A-Z)';
	@override String get maisEscaladas => 'Más vías';
	@override String get modalidadesSecao => 'MODALIDADES';
	@override String get dificuldadeSecao => 'DIFICULTAD EN CATÁLOGO';
	@override String get alcanceSecao => 'ALCANCE Y DISPONIBILIDAD';
	@override String get salvosOffline => 'Guardados Offline';
	@override String verNPicos({required Object total}) => 'Ver ${total} zonas';
	@override String get modoMapa => 'Mapa';
	@override String get modoDividir => 'Dividir';
	@override String get modoLista => 'Lista';
	@override String contagemPicos({required Object n}) => '${n} ZONAS';
	@override String get verNoMapa => 'VER EN EL MAPA';
	@override String get nenhumPicoEncontrado => 'No se encontraron zonas.';
	@override String get setorPrincipal => 'Sector Principal';
	@override String acimaDoMar({required Object metros}) => '${metros} m sobre el mar';
	@override String get botaoClimaMapa => 'Lluvia y Fuego';
	@override String get avisoClimaTitulo => 'Aviso de uso';
	@override String get avisoClimaCorpo => 'Aresta combina 3 fuentes observadas de radar, pluviómetros y focos de calor (RainViewer, CEMADEN e INPE BDQueimadas) y 3 recursos públicos de misiones de la NASA (FIRMS VIIRS/MODIS, SRTM 30m y Blue Marble), actualizados cada 10 minutos. Todavía estamos validando la precisión de esta información con estaciones independientes. Usa esta herramienta como referencia y no como verdad absoluta.';
	@override String get avisoClimaConfirmar => 'OK, mostrar en el mapa';
	@override String get botaoVerEstatisticasClima => 'Ver fuentes';
	@override String get climaAtualizadoAgora => 'Actualizado ahora';
	@override String climaAtualizadoHaMin({required Object min}) => 'Actualizado hace ${min} min';
	@override String climaDadosAntigosHaMin({required Object min}) => 'Datos desfasados (${min} min)';
	@override String climaRadarIndisponivelDesde({required Object hora}) => 'Radar no disponible desde ${hora}';
}

// Path: feedback
class _Translations$feedback$es extends Translations$feedback$pt_BR {
	_Translations$feedback$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get perguntaTipo => '¿Sobre qué es tu sugerencia?';
	@override String get sobreCroqui => 'Sobre el Croquis';
	@override String get sobreApp => 'Sobre la App';
	@override String get hintDescricao => 'Describe el problema o sugerencia...';
	@override String get avisoPublico => 'Comentario público. No se exponen datos personales.';
	@override String get enviarBtn => 'Enviar';
	@override String get navegar => 'Navegar';
	@override String get desenhar => 'Dibujar';
	@override String get recebidoObrigado => '¡Comentarios recibidos! Muchas gracias por ayudar a mejorar la app.';
	@override String get indisponivelSemAtestacao => 'La verificación automática no está disponible en este sistema Android modificado. ¡Envía tu reporte por los canales de nuestra comunidad (WhatsApp o GitHub)!';
}

// Path: home
class _Translations$home$es extends Translations$home$pt_BR {
	_Translations$home$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get configuracoesTooltip => 'Ajustes';
	@override String get sincronizarTooltip => 'Sincronizar catálogo y croquis';
	@override String get boasVindas => '¡BIENVENIDO!';
	@override String get boraPraPedra => '¿VAMOS A LA ROCA?';
	@override String get descricaoHeroi => 'La guía definitiva para tu escalada. Explora sectores, vías y bloques locales y guarda los croquis para acceder 100% sin conexión.';
	@override String get buscaHint => 'Buscar zonas, sectores o vías...';
	@override String get erroAbrirSalvo => 'Error al abrir el croquis guardado. Intenta sincronizar de nuevo.';
	@override String get croquiNaoSalvoOffline => 'Este croquis aún no está guardado offline. Conéctate a internet para abrirlo.';
	@override String get maisProximosTitulo => 'MÁS CERCANOS A TI';
	@override String get permitaLocalizacao => 'Permite el acceso a tu ubicación para ver las zonas más cercanas.';
	@override String get permitirLocalizacaoBtn => 'Permitir Ubicación';
	@override String get aguardandoGps => 'Esperando señal GPS...';
	@override String get nenhumPicoLocalizado => 'No se encontraron zonas con ubicación.';
	@override String get verMais => 'VER MÁS';
	@override String get comoFunciona => 'CÓMO FUNCIONA';
	@override String get guiaRapidoTitulo => 'GUÍA RÁPIDA DE ARESTA';
	@override String get guiaRapidoSubtitulo => 'Todo lo que necesitas para ir directo de la app a la pared.';
	@override String get passo1Titulo => 'ENCUENTRA LA ZONA';
	@override String get passo1Desc => 'Consulta el tiempo de viaje o explora el Geoide 3D/2D con relieve, GPS en vivo, radar de lluvia, incendios y humedad de la roca.';
	@override String get passo2Titulo => 'GUARDA OFFLINE';
	@override String get passo2Desc => 'Abre cualquier zona al instante estando online o descarga la guía completa para usarla 100% sin señal al pie de vía.';
	@override String get passo3Titulo => 'CROQUIS INTERACTIVO';
	@override String get passo3Desc => 'Toca las líneas en la pared para ver grados y seguros, y revisa o reporta alertas rápidas en la roca (🐝, 🪨, 🔩, ⚠️).';
	@override String get passo4Titulo => 'LIBRETA Y COMUNIDAD';
	@override String get passo4Desc => 'Registra encadenes, vota el grado y despliega videos y betas de la comunidad solo cuando quieras (ocultos por defecto contra spoilers).';
	@override String get passo5Titulo => 'ATAJO AL INICIO';
	@override String get passo5Desc => 'Toca volver para subir un nivel o mantén pulsado el botón volver para saltar directo al Inicio.';
	@override String get passo6Titulo => 'COMPARTE';
	@override String get passo6Desc => 'Envía enlaces de vías, sectores y zonas a tu cordada para abrirlos directo en la app o navegador.';
	@override String get conservacaoTitulo => 'CONSERVACIÓN Y ACCESO';
	@override String get conservacaoCorpo => 'El acceso a las zonas de escalada depende del cuidado, la ética y el respeto a las comunidades locales. Escalar con responsabilidad mantiene las rocas abiertas.';
	@override String get buscaTodos => 'Todos';
	@override String get buscaPicos => 'Zonas';
	@override String get buscaSetores => 'Sectores';
	@override String get buscaDica => 'Consejo: busca por zonas, sectores, vías o grados (ej: 7a, V4)';
	@override String get buscaNenhumResultado => 'No se encontraron resultados.';
	@override String buscaFiltroPrefixo({required Object filtro}) => 'Filtro: ${filtro}';
	@override String salvosOfflineTitulo({required Object n}) => 'GUARDADOS OFFLINE (${n})';
	@override String get verTodosCroquis => 'VER TODOS';
}

// Path: legal
class _Translations$legal$es extends Translations$legal$pt_BR {
	_Translations$legal$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get termosTitulo => 'Términos de Uso';
	@override String get politicaTitulo => 'Política de Privacidad';
	@override String get erroTermos => 'Error al cargar los términos. Inténtalo más tarde.';
	@override String get erroPolitica => 'Error al cargar la política.';
	@override String get bannerAtualizacao => '🌟 Actualizamos nuestros documentos legales. Por favor revísalos y confirma tu aceptación.';
	@override String dataAtualizacao({required Object data}) => 'Fecha de actualización: ${data}';
	@override String aceitoEm({required Object data, required Object hora}) => 'Aceptado el ${data} a las ${hora}';
	@override String get concordoCheckbox => 'He leído y acepto los Términos de Uso y la Política de Privacidad.';
	@override String get aceitarContinuar => 'Aceptar Términos y Continuar';
	@override String get selecionarIdiomaTooltip => 'Cambiar idioma';
}

// Path: meus_croquis
class _Translations$meus_croquis$es extends Translations$meus_croquis$pt_BR {
	_Translations$meus_croquis$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get croquisTitulo => 'MIS CROQUIS';
	@override String get croquisSubtitulo => 'ALMACENAMIENTO OFFLINE';
	@override String get croquisVazio => 'Aún no tienes croquis guardados offline.';
	@override String get croquisAbrirOffline => 'ABRIR OFFLINE';
	@override String get croquisErroAbrir => 'Error al abrir la guía offline.';
	@override String get croquisExcluirTitulo => '¿Eliminar?';
	@override String croquisExcluirPergunta({required Object nome}) => '¿Deseas eliminar la guía de ${nome}?';
	@override String get croquisExcluidoToast => 'Guía eliminada.';
	@override String get croquisErroExcluirToast => 'Error al eliminar la guía.';
	@override String get croquisGuiaRemovidoToast => 'Guía eliminada del almacenamiento offline.';
	@override String offlineSalvarComTamanho({required Object tamanho}) => 'Guardar Offline (${tamanho})';
	@override String get offlineSalvarSemTamanho => 'Guardar Offline';
	@override String get offlineModoOnlineTitulo => 'MODO ONLINE';
	@override String get offlineModoOnlineDesc => 'Estás navegando con internet. Guarda la guía completa para usarla sin señal en la roca.';
	@override String offlineBaixandoPct({required Object pct}) => 'DESCARGANDO (${pct}%)...';
	@override String get offlineSalvarParaPedraTitulo => '¿GUARDAR PARA LA ROCA?';
	@override String offlineSalvarParaPedraCorpo({required Object nome}) => 'Recuerda: en la roca suele no haber señal. Para consultar los croquis y grados de ${nome} sin conexión, guarda la guía offline.';
	@override String get offlineSairSemSalvar => 'Salir sin Guardar';
	@override String get offlineSemConexaoTitulo => 'ESTÁS SIN CONEXIÓN';
	@override String offlineSemConexaoCorpo({required Object nome}) => 'Este contenido pertenece al croquis ${nome}, que aún no está guardado offline en tu dispositivo. Conéctate a internet e inténtalo de nuevo.';
	@override String get offlineAindaSemConexao => 'Sigues sin conexión a internet. Verifica tu red e inténtalo de nuevo.';
	@override String get offlineTentandoConectar => 'Intentando conectar...';
	@override String get croquisExplorarBtn => 'Explorar croquis';
	@override String resumoArmazenamentoComTamanho({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(qtd,
		one: '${qtd} croquis guardado • ${tamanho} en el dispositivo',
		other: '${qtd} croquis guardados • ${tamanho} en el dispositivo',
	);
	@override String resumoArmazenamentoSemTamanho({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(qtd,
		one: '${qtd} croquis guardado en el dispositivo',
		other: '${qtd} croquis guardados en el dispositivo',
	);
	@override String get ordenarRecentes => 'Abiertos recientemente';
	@override String get ordenarMaiorTamanho => 'Mayor tamaño';
	@override String get ordenarAlfabetica => 'Orden alfabético';
	@override String get selecionarBtn => 'Seleccionar';
	@override String get cancelarSelecaoBtn => 'Cancelar';
	@override String get selecionarTodosBtn => 'Seleccionar todos';
	@override String get desmarcarTodosBtn => 'Desmarcar todos';
	@override String selecionadosContagem({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(qtd,
		zero: 'Ningún croquis seleccionado',
		one: '${qtd} seleccionado',
		other: '${qtd} seleccionados',
	);
	@override String excluirLoteComTamanhoBtn({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(qtd,
		one: 'Eliminar ${qtd} croquis (liberar ${tamanho})',
		other: 'Eliminar ${qtd} croquis (liberar ${tamanho})',
	);
	@override String excluirLoteSemTamanhoBtn({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(qtd,
		one: 'Eliminar ${qtd} croquis',
		other: 'Eliminar ${qtd} croquis',
	);
	@override String get excluirLoteDialogoTitulo => '¿Eliminar croquis guardados?';
	@override String excluirLoteDialogoPerguntaComTamanho({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(qtd,
		one: '¿Deseas eliminar ${qtd} croquis guardado y liberar ${tamanho} en el dispositivo?',
		other: '¿Deseas eliminar ${qtd} croquis guardados y liberar ${tamanho} en el dispositivo?',
	);
	@override String excluirLoteDialogoPerguntaSemTamanho({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(qtd,
		one: '¿Deseas eliminar ${qtd} croquis guardado del dispositivo?',
		other: '¿Deseas eliminar ${qtd} croquis guardados del dispositivo?',
	);
	@override String excluirLoteSucessoComTamanhoToast({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(qtd,
		one: '${qtd} croquis eliminado (${tamanho} liberados).',
		other: '${qtd} croquis eliminados (${tamanho} liberados).',
	);
	@override String excluirLoteSucessoSemTamanhoToast({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(qtd,
		one: '${qtd} croquis eliminado.',
		other: '${qtd} croquis eliminados.',
	);
	@override String excluirLoteFalhaParcialToast({required Object falhas}) => 'Algunas guías no se pudieron eliminar (${falhas} con error).';
	@override String get croquiEmDownloadBloqueado => 'Actualizando ahora';
}

// Path: modalidades
class _Translations$modalidades$es extends Translations$modalidades$pt_BR {
	_Translations$modalidades$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get esportiva => 'Deportiva';
	@override String get esportivas => 'Deportivas';
	@override String get esportivasMinusculo => 'deportivas';
	@override String get movel => 'Clásica / Trad';
	@override String get moveis => 'Trad';
	@override String get moveisMinusculo => 'trad';
	@override String get movelTrad => 'Clásica / Trad';
	@override String get boulder => 'Bloque';
	@override String get boulders => 'Bloques';
	@override String get bouldersMinusculo => 'bloques';
	@override String get multienfiada => 'Multilargo';
	@override String get multienfiadas => 'Multilargos';
	@override String get multiplasEnfiadasMinusculo => 'multilargos';
	@override String get paredao => 'Pared / Multilargo';
	@override String get highline => 'Highline';
	@override String get highlines => 'Highlines';
	@override String get highlinesMinusculo => 'highlines';
	@override String get mista => 'Mixta';
	@override String get outro => 'Otro';
	@override String get outras => 'Otras';
	@override String get via => 'Vía';
	@override String get vias => 'Vías';
	@override String get viasMinusculo => 'vías';
	@override String get escaladaMinusculo => 'escalada';
	@override String get escaladasMinusculo => 'escaladas';
	@override String get setorMinusculo => 'sector';
	@override String get setoresMinusculo => 'sectores';
	@override String get setoresCaixaAlta => 'SECTORES';
	@override String deTotal({required Object qtd, required Object total, required Object plural}) => '${qtd} de ${total} ${plural}';
	@override String get estiloAVista => 'A Vista';
	@override String get estiloFlash => 'Flash';
	@override String get estiloTrabalhado => 'Encadenado';
	@override String get estiloTentativa => 'Intento';
	@override String get estiloGuiado => 'De primero';
	@override String get estiloTopRope => 'Top Rope';
	@override String get estiloSolo => 'Solo';
	@override String get estiloTentativaSingular => 'pegue';
	@override String get estiloTentativaPlural => 'pegues';
	@override String get esportivaMinusculo => 'deportiva';
	@override String get movelMinusculo => 'clásica';
	@override String get boulderMinusculo => 'bloque';
	@override String get multienfiadaMinusculo => 'multilargo';
	@override String get multienfiadasMinusculo => 'multilargos';
	@override String get highlineMinusculo => 'highline';
}

// Path: navegacao
class _Translations$navegacao$es extends Translations$navegacao$pt_BR {
	_Translations$navegacao$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get inicio => 'INICIO';
	@override String get explorar => 'EXPLORAR';
	@override String get meusCroquis => 'CROQUIS';
	@override String get perfil => 'PERFIL';
	@override String get inicioCurto => 'Inicio';
	@override String get gps => 'GPS';
	@override String get mapaGlobalTitulo => 'Mapa Global';
	@override String get qrTituloPagina => 'Escanear Código QR';
	@override String get qrAponteCamera => 'Apunta la cámara al código QR\ndel repositorio';
	@override String get gpsDesligadoUltimaConhecida => 'GPS apagado; centrando en tu última ubicación conocida.';
	@override String get gpsAtiveAparelho => 'Activa el GPS del dispositivo para centrar en tu ubicación.';
	@override String get gpsPermissaoNegada => 'Permiso de ubicación denegado.';
	@override String get gpsSinalIndisponivel => 'No se pudo obtener señal de GPS en este momento.';
}

// Path: perfil
class _Translations$perfil$es extends Translations$perfil$pt_BR {
	_Translations$perfil$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get escaladorPadrao => 'Escalador';
	@override String get editarBtn => 'Editar perfil';
	@override String get metricaCadenas => 'ENCADENES';
	@override String get metricaTentativas => 'PEGUES';
	@override String get metricaPicos => 'ZONAS';
	@override String get metricaVias => 'VÍAS';
	@override String get entrarConta => 'Iniciar sesión';
	@override String get minhaCaderneta => 'Mi libreta';
	@override String get meusCroquisOffline => 'Mis croquis offline';
	@override String get dadosPrivacidade => 'Datos y privacidad';
	@override String get sair => 'Cerrar sesión';
	@override String get excluirConta => 'Eliminar cuenta';
	@override String get idCopiadoToast => '¡ID público copiado!';
	@override String get semConexaoExcluir => 'Sin conexión a internet. Conéctate para eliminar tu cuenta.';
	@override String get erroExcluirConta => 'No se pudo eliminar la cuenta en este momento.';
	@override String get dialogEditarTitulo => 'Editar Perfil';
	@override String get alterarFoto => 'Cambiar foto de perfil';
	@override String get tirarFoto => 'Tomar foto';
	@override String get escolherGaleria => 'Elegir de la galería';
	@override String get ajustarFotoTitulo => 'Ajustar foto';
	@override String get ajustarFotoDica => 'Arrastra y haz zoom para encuadrar en el círculo';
	@override String get confirmarFotoBtn => 'Usar foto';
	@override String get nomeAtletaLabel => 'Nombre del escalador';
	@override String get privacidadeTitulo => 'Datos y Privacidad';
	@override String get privacidadeCorpo => 'Tu libreta es privada. Tus votos de grado, comentarios y alertas usan solo tu ID público, sin exponer datos personales.';
	@override String get idPublicoLabel => 'ID DE AUTOR PÚBLICO (NANOID)';
	@override String get copiarIdTooltip => 'Copiar ID público';
	@override String get sairPergunta => '¿Seguro que deseas salir?';
	@override String get sairCorpo => 'Tu libreta e historial permanecen guardados de forma segura en tu cuenta y volverán cuando inicies sesión de nuevo. Los croquis guardados sin conexión siguen disponibles en este dispositivo.';
	@override String get completarTitulo => 'Completar Perfil';
	@override String get avisoNomePublico => 'Otros usuarios podrán ver este nombre en tus contribuciones, comentarios y votos.';
	@override String get usarAvatarPadrao => 'Usar avatar predeterminado de Aresta';
	@override String get clubeAssociacaoLabel => 'Club o asociación (opcional)';
	@override String get clubeOutroLabel => 'Nombre del club o asociación';
	@override String get clubePesquisarHint => 'Filtrar club o asociación...';
	@override String get nomeObrigatorioErro => 'Ingresa tu nombre público para mostrar (hasta 50 caracteres).';
	@override String get concluirCadastroBtn => 'Guardar y continuar';
	@override String get privacidadeZonaPerigo => 'Zona de peligro';
	@override String get excluirIntroducaoTitulo => 'Solicitar eliminación de cuenta';
	@override String get excluirIntroducaoCorpo => 'Nada se borra al instante. Tu cuenta queda en pausa 7 días y puedes cancelar iniciando sesión de nuevo. Después se borra sin vuelta atrás y te avisamos por correo.';
	@override String get excluirOQueSeraApagadoTitulo => 'Qué se borrará tras 7 días';
	@override String get excluirPerdaEcossistema => 'Cuenta, perfil y foto (Aresta Climb, Fixalog y Editor) — las sesiones se cierran al instante.';
	@override String get excluirPerdaInteracoes => 'Votos, comentarios y alertas de la app (ocultos en hasta 30 min).';
	@override String get excluirPerdaCadernetaVazia => 'Tu libreta privada en la nube y en este dispositivo.';
	@override String excluirPerdaCadernetaComDados({required Object cadenas, required Object tentativas, required Object vias}) => 'Libreta privada (${cadenas} encadenes · ${tentativas} pegues · ${vias} vías).';
	@override String get excluirOQuePermaneceTitulo => 'Qué permanece';
	@override String get excluirPermaneceContribuicoes => 'Las contribuciones públicas en GitHub (ODbL 1.0 / MPL 2.0) siguen allí.';
	@override String get excluirPermaneceCroquisOffline => 'Los croquis offline siguen en este dispositivo.';
	@override String get excluirCheckboxCiencia => 'Entiendo que tras 7 días la eliminación no se puede deshacer.';
	@override String get excluirInstrucaoNome => 'Escribe tu nombre de perfil para confirmar:';
	@override String get excluirInstrucaoPalavraChave => 'Escribe la palabra de abajo para confirmar:';
	@override String excluirCampoHint({required Object alvo}) => 'Escribe "${alvo}"';
	@override String get excluirBtnDefinitivo => 'Programar eliminación en 7 días';
	@override String get excluirEmAndamento => 'Programando eliminación de cuenta...';
	@override String excluirAgendamentoConfirmado({required Object data}) => 'Eliminación programada. Tu cuenta se borrará definitivamente a partir de ${data}.';
	@override String get excluirSemContaAtiva => 'No hay ninguna cuenta autenticada activa para eliminar.';
	@override String get excluirPerfilNaoEncontrado => 'No encontramos tu perfil público en la nube. Completa tu perfil o inténtalo de nuevo.';
	@override String get carenciaTitulo => 'Eliminación de cuenta programada';
	@override String carenciaSubtitulo({required Object data}) => 'Tu cuenta se eliminará definitivamente a partir de ${data}.';
	@override String get carenciaCorpo => 'Durante los 7 días de gracia, tus contribuciones en la app permanecen ocultas y el acceso queda bloqueado hasta que canceles la eliminación o cierres sesión. Al completarse la eliminación, enviaremos un correo de confirmación.';
	@override String get carenciaCancelarBtn => 'Cancelar eliminación y volver a la app';
	@override String get carenciaCancelando => 'Cancelando eliminación...';
	@override String get carenciaSairBtn => 'Cerrar sesión';
	@override String get carenciaContaJaExcluida => 'Esta cuenta ya fue eliminada definitivamente y no se puede recuperar. Cierra sesión para seguir usando la app sin cuenta.';
	@override String get carenciaSessaoExpirada => 'Tu sesión ha expirado. Cierra sesión e inicia sesión nuevamente para cancelar la eliminación.';
	@override String get carenciaSemConexao => 'Sin conexión a internet. Conéctate para cancelar la eliminación o cierra sesión.';
	@override String get carenciaErroTecnico => 'No se pudo cancelar la eliminación en este momento. Inténtalo de nuevo en unos instantes.';
	@override String get secaoContaEscaladas => 'CUENTA Y ESCALADAS';
	@override String get secaoAplicativoComunidade => 'APLICACIÓN Y COMUNIDAD';
	@override String get conviteLoginSubtitulo => 'Sincroniza tu libreta en la nube y participa con votos, alertas y comentarios.';
}

// Path: pico
class _Translations$pico$es extends Translations$pico$pt_BR {
	_Translations$pico$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get compartilharTooltip => 'Compartir zona';
	@override String get excluirGuiaTooltip => 'Eliminar guía';
	@override String get buscarBoulderTooltip => 'Buscar bloque';
	@override String get buscarViaTooltip => 'Buscar vía';
	@override String get cardSetoresTitulo => 'Sectores y Vías';
	@override String get cardSetoresSubtitulo => 'Explora sectores, vías y bloques con filtros y mapas integrados';
	@override String get cardExplorarTitulo => 'Explorar Zona';
	@override String get cardExplorarSubtitulo => 'Cómo llegar, mapas generales, clima e información útil.';
	@override String get cardRegrasTitulo => 'Reglas y recomendaciones';
	@override String get cardRegrasSubtitulo => 'Normas ambientales, seguridad básica, ética y buena convivencia.';
	@override String get cardComunidadeTitulo => 'Comunidad';
	@override String get cardComunidadeSubtitulo => 'Redes sociales, grupo de WhatsApp, patrocinadores y comercio local.';
	@override String get cardCreditosSubtitulo => 'Conoce a los autores, colaboradores y agradecimientos.';
	@override String get voltarMapaSetor => 'Volver al Mapa del Sector';
	@override String croquiPor({required Object autores}) => 'Croquis por ${autores}';
	@override String get infoLocal => 'Información del Lugar';
	@override String get campoNome => 'Nombre';
	@override String get campoEstado => 'Estado';
	@override String get maisInfoSecao => 'Más Información';
	@override String get mapasGerais => 'Mapas Generales';
	@override String get nenhumElemento => 'Ningún elemento disponible.';
	@override String get buscarBoulderHint => 'Buscar bloque (ej: V4) o sector...';
	@override String get buscarEscaladaHint => 'Buscar vía (ej: 7a) o sector...';
	@override String dificuldadePrefixo({required Object grau}) => 'Dificultad: ${grau}';
	@override String get ultimaAtualizacaoNaoInformada => 'Última actualización: No informada';
	@override String ultimaAtualizacaoHoje({required Object hora}) => 'Última actualización: Hoy a las ${hora}';
	@override String ultimaAtualizacaoOntem({required Object hora}) => 'Última actualización: Ayer a las ${hora}';
	@override String ultimaAtualizacaoData({required Object data, required Object hora}) => 'Última actualización: ${data} a las ${hora}';
	@override String get subExplorarTitulo => 'EXPLORAR EL LUGAR';
	@override String get subIntroSubtitulo => 'Presentación general e introducción.';
	@override String get subSobreLocal => 'Sobre el lugar';
	@override String get subSobreLocalSubtitulo => 'Historia de la montaña, primeras ascensiones y curiosidades locales.';
	@override String get subComoChegar => 'Cómo llegar';
	@override String get subComoChegarSubtitulo => 'Instrucciones de aproximación y acceso a la base de la pared.';
	@override String get subAbrirMaps => 'Abrir en Google Maps';
	@override String get subAbrirMapsSubtitulo => 'Ver ubicación y trazar ruta hacia la zona.';
	@override String get subExtrasSubtitulo => 'Información adicional del lugar.';
	@override String get subComunidadeTitulo => 'COMUNIDAD';
	@override String get subInformacoes => 'Información';
	@override String get subAssociacaoLocal => 'Asociación Local';
	@override String get subParceiros => 'Aliados';
	@override String get subComercioLocal => 'Comercio local';
	@override String get subApoieTitulo => 'APOYA LA ZONA';
	@override String get subDoacaoPix => 'Donación vía Pix';
	@override String subDoacaoPixSubtitulo({required Object chave}) => 'Ayuda a financiar chapas y descuelgues de acero inoxidable.\nClave: ${chave}';
	@override String get subPixCopiadoToast => '¡Clave Pix copiada al portapapeles!';
	@override String get subProdutos => 'Productos de la zona';
	@override String get subPatrocinador => 'Sé un patrocinador';
	@override String get subPatrocinadorSubtitulo => 'Asocia tu marca de forma ética y ecológica con la roca.';
	@override String get subEnviarInfo => 'Enviar información';
	@override String get subEnviarInfoSubtitulo => 'Colabora sugiriendo nuevas vías o correcciones.';
	@override String get regrasTitulo => 'REGLAS Y RECOMENDACIONES';
	@override String get regrasVazio => 'No hay reglas específicas registradas para este lugar. Sigue las normas éticas y ambientales habituales.';
	@override String get gpsEmBreve => 'Funciones GPS próximamente';
	@override String get setorTituloPagina => 'SECTORES Y VÍAS';
	@override String get setorCompartilharTooltip => 'Compartir sector';
	@override String get setorCompartilharGrupoTooltip => 'Compartir grupo';
	@override String get setorNenhumSetorDisponivel => 'Ningún sector disponible.';
	@override String get setorNenhumaViaDisponivel => 'Ninguna vía disponible.';
	@override String get setorNenhumBoulderDisponivel => 'Ningún bloque disponible.';
	@override String get setorNenhumSetorCadastrado => 'Aún no hay sectores ni vías registrados para este lugar.';
	@override String get setorNenhumSetorFiltrado => 'Ningún sector coincide con los filtros seleccionados.';
	@override String get setorNenhumaEscaladaFiltrada => 'Ninguna vía coincide con los filtros seleccionados.';
	@override String get setorVerNoCroqui => 'Ver en croquis';
	@override String setorAbrirCroquiSemantics({required Object nome}) => 'Abrir croquis del sector ${nome}';
	@override String get filtroPadrao => 'ESTÁNDAR';
	@override String get filtroPadraoMisto => 'Estándar';
	@override String get filtroGrau => 'GRADO';
	@override String get filtroGrauMisto => 'Grado';
	@override String get filtroAlfabetico => 'ALFABÉTICO';
	@override String get filtroLocalizacao => 'Ubicación';
	@override String get filtroConquistaAutores => 'Apertura (Equipadores)';
	@override String get filtroApenasClassicas => 'Solo Clásicas (★)';
	@override String get filtroClassicas => 'Clásicas (★)';
	@override String get filtroModalidadeInativa => 'Modalidad inactiva';
	@override String filtroTodosGrausFaixa({required Object min, required Object max}) => 'Todos los grados (${min} a ${max})';
	@override String get filtroTodosGraus => 'Todos los grados';
	@override String filtroGrauUnico({required Object grau}) => 'Grado: ${grau}';
	@override String filtroGrauFaixa({required Object min, required Object max}) => 'Grado: ${min} a ${max}';
	@override String get filtroConectorA => 'a';
	@override String get filtroFaixaGrauVias => 'Rango de Grado (Vías)';
	@override String get filtroFaixaGrauBoulders => 'Rango de Grado (Bloques)';
	@override String get filtroFaixaGrau => 'Rango de Grado';
	@override String get filtroAddSetorOuGrupo => 'Añadir sector o grupo...';
	@override String get filtroAddSetor => 'Añadir sector...';
	@override String get filtroTodosSetoresGruposAdd => 'Todos los sectores o grupos añadidos';
	@override String get filtroTodosSetoresAdd => 'Todos los sectores añadidos';
	@override String get filtroNenhumLocalAtual => 'Ningún lugar en los filtros actuales';
	@override String get filtroNenhumSetorAtual => 'Ningún sector en los filtros actuales';
	@override String get filtroAddConquistador => 'Añadir equipador...';
	@override String get filtroTodosConquistadoresAdd => 'Todos los equipadores añadidos';
	@override String get filtroNenhumConquistadorAtual => 'Ningún equipador en los filtros actuales';
	@override String croquiMapasInterativosContagem({required Object n}) => 'Croquis Interactivos (${n})';
	@override String get croquiAbrirMapaInterativo => 'Abrir Croquis Interactivo';
	@override String get croquiTituloPagina => 'Croquis Interactivo';
	@override String get croquiMaisInfo => 'Más Info';
	@override String get croquiVerMapas => 'Ver mapas';
	@override String get croquiIrParaSetor => 'Ir al Sector';
	@override String get croquiIrParaGrupo => 'Ir al Grupo';
	@override String get croquiCentralizarTooltip => 'Centrar imagen';
	@override String croquiPaginacaoDe({required Object atual, required Object total}) => '${atual} de ${total}';
	@override String get filtroSecaoFiltros => 'FILTROS';
	@override String get filtroModalidadesTitulo => 'Modalidades';
	@override String get setorNenhumaEscaladaFiltrosAtuais => 'Ninguna escalada coincide con los filtros actuales.';
	@override String filtrosAtivos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(n,
		one: '1 activo',
		other: '${n} activos',
	);
}

// Path: sistema
class _Translations$sistema$es extends Translations$sistema$pt_BR {
	_Translations$sistema$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get modoExperimentalAtivo => 'MODO EXPERIMENTAL ACTIVO';
	@override String get sair => 'SALIR';
	@override String get sessaoPreviaEncerradaTitulo => 'Sesión de Vista Previa Cerrada';
	@override String get sessaoPreviaEncerradaCorpo => 'La conexión con el Editor de Escritorio ha finalizado. Como la vista previa es temporal, restauramos automáticamente el catálogo oficial de Aresta Climb.';
	@override String get faseBetaTitulo => 'Fase Beta Abierta';
	@override String get faseBetaIntro => 'Aresta Climb es una iniciativa independiente en desarrollo activo junto a la comunidad escaladora.';
	@override String get faseBetaItem1Titulo => 'Nuevos sectores y croquis continuos';
	@override String get faseBetaItem1Corpo => 'Nuestra base de vías, bloques, croquis y mapas crece y se actualiza constantemente.';
	@override String get faseBetaItem2Titulo => 'Funciones en constante evolución';
	@override String get faseBetaItem2Corpo => 'Filtros avanzados, navegación 3D y mejoras de rendimiento están en camino.';
	@override String get faseBetaItem3Titulo => 'Construcción comunitaria';
	@override String get faseBetaItem3Corpo => 'Tu experiencia en la roca es clave para pulir detalles y priorizar lo importante.';
	@override String get instagramOficial => 'Instagram Oficial';
	@override String get comunidadeWhatsapp => 'Comunidad en WhatsApp';
	@override String get enviarSugestao => 'Enviar Sugerencia';
	@override String rodapeVersaoBeta({required Object versao}) => 'Aresta Climb v${versao} (Beta Abierta)';
	@override String get atualizeParaBaixar => 'Actualiza Aresta para volver a descargar y sincronizar croquis.';
	@override String get atualizacaoRecomendada => 'Actualización Recomendada: hay una nueva versión disponible.';
	@override String get atualizar => 'ACTUALIZAR';
	@override String get atualizacaoNecessaria => 'ACTUALIZACIÓN\nNECESARIA';
	@override String get versaoAntigaCorpo => 'Tu versión de Aresta es muy antigua y ya no tiene soporte. Actualízala en la tienda para seguir explorando croquis.';
	@override String get atualizarAgora => 'ACTUALIZAR AHORA';
	@override String previaFalhaConectar({required Object codigo}) => 'No se pudo conectar a la sesión de vista previa "${codigo}".';
	@override String deepLinkNaoEncontrado({required Object uid}) => 'No se encontró la vía o sector para el código "${uid}". Verifica tu conexión o descarga la zona primero.';
	@override String get migracaoVerificando => 'Verificando conexión a internet...';
	@override String get migracaoBaixando => 'Descargando nuevo catálogo de croquis...';
	@override String get migracaoErro => 'No se pudo actualizar la base de datos. Verifica tu conexión a internet.';
	@override String get migracaoTitulo => 'ACTUALIZACIÓN DE BASE DE DATOS';
	@override String get migracaoCorpo => 'Esta nueva versión incluye mejoras estructurales en el catálogo y necesita sincronizar por internet una sola vez.';
	@override String get migracaoTentarNovamente => 'Reintentar';
	@override String get confirmarPreviaTitulo => '¿Entrar en Modo Experimental?';
	@override String confirmarPreviaCorpo({required Object alvo}) => 'Estás a punto de conectar la aplicación a la sesión o servidor experimental "${alvo}". ¿Deseas continuar?';
}

// Path: traducao_croqui
class _Translations$traducao_croqui$es extends Translations$traducao_croqui$pt_BR {
	_Translations$traducao_croqui$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get traduzidoPorIa => 'Traducido por IA';
	@override String get traducaoDesatualizada => 'La traducción puede estar desactualizada';
	@override String get verOriginal => 'Ver original';
	@override String get verTraducao => 'Ver traducción';
	@override String originalEm({required Object idioma}) => 'Original (${idioma})';
	@override String get seloIaComAcao => 'Traducido por IA · Ver original';
	@override String get seloDesatualizadaComAcao => 'La traducción puede estar desactualizada · Ver original';
	@override String seloExibindoOriginalComAcao({required Object idioma}) => 'Original (${idioma}) · Ver traducción';
}

// Path: via
class _Translations$via$es extends Translations$via$pt_BR {
	_Translations$via$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get classica => 'CLÁSICA';
	@override String get grauMaximo => 'GRADO MÁXIMO';
	@override String get grauOficial => 'GRADO OFICIAL';
	@override String get consensoComunidade => 'CONSENSO DE LA COMUNIDAD';
	@override String get semVotos => 'Sin votos';
	@override String nAvaliacoes({required Object n}) => '${n} valoraciones';
	@override String distribuicaoVotos({required Object n}) => 'DISTRIBUCIÓN DE VOTOS (${n})';
	@override String get grauJustoCurto => 'Justo';
	@override String get grauJustoZero => 'Grado Justo (0)';
	@override String grauJustoComNota({required Object grau}) => 'Justo (${grau})';
	@override String get registreParaAvaliar => 'Registra tu ascensión para valorar';
	@override String confirmamGrauPct({required Object pct}) => '${pct}% confirman el grado';
	@override String sugeremGrauPct({required Object pct, required Object sinal}) => '${pct}% sugieren ${sinal}';
	@override String linhaNumero({required Object n}) => 'Línea #${n}';
	@override String get verNoCroquiInterativo => 'VER EN CROQUIS INTERACTIVO';
	@override String get compartilharTooltip => 'Compartir vía';
	@override String get reportarAlertaTooltip => 'Reportar alerta de seguridad';
	@override String get alertaRegistradoToast => '¡Alerta de seguridad registrada!';
	@override String get comentarioAtualizadoToast => '¡Comentario actualizado!';
	@override String get comentarioExcluidoToast => 'Comentario eliminado.';
	@override String ancoragemPrefixo({required Object tipo}) => 'Descuelgue: ${tipo}';
	@override String enfiadasContagem({required Object n}) => 'LARGOS (${n})';
	@override String protecoesAbrev({required Object n}) => '${n} seg.';
	@override String movelPrefixo({required Object equip}) => 'Móvil: ${equip}';
	@override String get historicoConquista => 'HISTORIA Y APERTURA';
	@override String get conquistadores => 'EQUIPADORES / APERTURISTAS';
	@override String get abertura => 'APERTURA';
	@override String get manutencao => 'MANTENIMIENTO';
	@override String apoieManutencaoPix({required Object chave}) => 'Apoya el Reequipamiento (Pix: ${chave})';
	@override String get pixManutencaoCopiadoToast => '¡Clave Pix copiada al portapapeles!';
	@override String videosBetasContagem({required Object n}) => 'VIDEOS Y BETAS (${n})';
	@override String betasComunidadeContagem({required Object n}) => 'BETAS DE LA COMUNIDAD (${n})';
	@override String get editarComentarioTooltip => 'Editar comentario';
	@override String get excluirComentarioTooltip => 'Eliminar comentario';
	@override String get editarComentarioTitulo => 'Editar Comentario';
	@override String get editarComentarioSubtitulo => 'Actualiza tu nota o beta público en esta vía.';
	@override String get excluirComentarioTitulo => '¿Eliminar Comentario?';
	@override String get excluirComentarioCorpo => 'Tu comentario público se eliminará permanentemente de esta vía.';
	@override String get projeto => 'Proyecto';
	@override String mediaPrefixo({required Object media}) => 'Media ${media}';
	@override String artificialLivre({required Object art, required Object livre}) => 'Artificial ${art} (${livre} en libre)';
	@override String artificialPuro({required Object art}) => 'Artificial ${art}';
	@override String get guiaOficialConquistador => 'Guía Oficial / Aperturista';
	@override String get specExtensao => 'LONGITUD';
	@override String get specParede => 'INCLINACIÓN';
	@override String get specExposicao => 'EXPOSICIÓN';
	@override String get specEnfiadas => 'LARGOS';
	@override String get specComprimento => 'RECORRIDO';
	@override String get specMaiorEnfiada => 'LARGO MAYOR';
	@override String get specDuracao => 'DURACIÓN';
	@override String get specTipo => 'TIPO';
	@override String get specDistancia => 'DISTANCIA';
	@override String get specAltura => 'ALTURA';
	@override String get specProtecoes => 'SEGUROS';
	@override String get secaoDescricao => 'Descripción';
	@override String get secaoPecasMoveis => 'Material Móvil';
	@override String get secaoRackEquipamento => 'Rack y Equipo';
	@override String get secaoDescricaoAcesso => 'Descripción de Acceso';
	@override String get secaoDescricaoAncoragem => 'Descripción del Descuelgue';
	@override String enfiadaNumero({required Object n}) => 'Largo ${n}';
	@override String betaEmOrigem({required Object origem}) => 'Beta en ${origem}';
	@override String get assistirVideoBeta => 'Ver Video Beta';
	@override String get video => 'Video';
	@override String get consensoEmFormacao => 'En formación';
	@override String minimoVotosConsenso({required Object minimo, required Object atual}) => 'Mínimo de ${minimo} votos (${atual}/${minimo})';
}

// Path: comunidade.timeResumos
class _Translations$comunidade$timeResumos$es extends Translations$comunidade$timeResumos$pt_BR {
	_Translations$comunidade$timeResumos$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get eduardo => 'Desarrolló la experiencia de la aplicación Aresta — incluyendo el globo interactivo 3D/2D y mapas offline de exploración, la navegación por zonas, sectores y croquis, el perfil y la libreta del escalador, las alertas comunitarias de seguridad, el soporte multilingüe y las capas de clima y fuego.';
	@override String get evandro => 'Lideró el marketing, la difusión y el área de growth de Aresta — gestionando el Instagram y el LinkedIn del proyecto, creando la landing page en arestaclimb.com, documentando la dirección del producto y los perfiles de escaladores y redactando el estudio Aresta Intelligence sobre tipos de usuario y perspectivas futuras.';
	@override String get lorena => 'Dio forma a la identidad visual y al diseño de interfaz de Aresta — definiendo la paleta de colores, creando el prototipo que estableció el aspecto actual de la aplicación, liderando una segunda ronda de prototipado con mejoras de usabilidad y aportando sugerencias constantes de diseño en toda la app.';
	@override String get renato => 'Arquitectó la base técnica de extremo a extremo del ecosistema Aresta — desarrollando el motor de sincronización offline-first, los contratos de datos y APIs, los servicios de backend, el editor de croquis para escritorio y web y los flujos automatizados del catálogo de escalada e integración continua.';
}

/// The flat map containing all translations for locale <es>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on TranslationsEs {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'alerta.prefixoSemantics' => ({required Object rotulo}) => 'Alerta: ${rotulo}',
			'alerta.faunaTitulo' => 'Fauna',
			'alerta.faunaDesc' => 'Abejas, avispas, serpientes, aves anidando u otros animales en la vía.',
			'alerta.rochaInstavelTitulo' => 'Roca o Agarre Inestable',
			'alerta.rochaInstavelDesc' => 'Bloque suelto, laja peligrosa o canto a punto de romperse.',
			'alerta.protecaoPrecariaTitulo' => 'Seguro Precario',
			'alerta.protecaoPrecariaDesc' => 'Chapa suelta, corrosión severa o reunión dañada.',
			'alerta.exposicaoTitulo' => 'Exposición E4+',
			'alerta.exposicaoDesc' => 'Aleje severo (E4+), riesgo de caída al suelo o seguros distantes.',
			'alerta.criadoPorVoce' => 'CREADO POR TI',
			'alerta.confirmadoMaisUm' => 'CONFIRMADO (+1)',
			'alerta.reportadoPorEm' => ({required Object autor, required Object data, required Object n}) => 'Reportado por ${autor} el ${data} • ${n}x confirmado',
			'alerta.entreParaConfirmar' => 'Inicia sesión en Perfil para confirmar o actualizar esta alerta.',
			'alerta.aindaEstaLa' => '¿Sigue ahí?',
			'alerta.naoJaResolveu' => 'No, ya se resolvió',
			'alerta.reportadoPorVoceCheck' => '✓ Reportado por ti',
			'alerta.confirmadoPorVoceCheck' => '✓ Confirmado por ti',
			'alerta.simAindaEstaLa' => 'Sí, sigue ahí',
			'alerta.editarBtn' => 'Editar alerta',
			'alerta.excluirBtn' => 'Eliminar alerta',
			'alerta.resolvidoToast' => 'Alerta marcada como resuelta.',
			'alerta.resolvidoNaViaToast' => ({required Object nome}) => 'Alerta en ${nome} marcada como resuelta.',
			'alerta.atualizadoToast' => '¡Alerta actualizada!',
			'alerta.falhaAtualizarToast' => 'No se pudo actualizar esta alerta.',
			'alerta.excluidoToast' => 'Alerta eliminada.',
			'alerta.editarModalTitulo' => 'Editar Alerta en la Vía',
			'alerta.reportarModalTitulo' => 'Reportar Alerta en la Vía',
			'alerta.editarModalSub' => 'Actualiza la categoría o el detalle de esta alerta de seguridad.',
			'alerta.reportarModalSub' => 'Avisa a otros escaladores sobre riesgos inmediatos en esta línea.',
			'alerta.detalheLabel' => 'Detalle rápido (opcional)',
			'alerta.detalheHint' => 'Ej.: Panal cerca de la 3ª chapa',
			'alerta.enviarBtn' => 'Enviar Alerta',
			'alerta.excluirModalTitulo' => '¿Eliminar Alerta?',
			'alerta.excluirModalCorpo' => 'Esta alerta de seguridad se eliminará permanentemente de la vía.',
			'alerta.resolvidoStatus' => 'Resuelta',
			'alerta.marcarResolvido' => 'Marcar resuelta',
			'alerta.ativoConfirmacoes' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(n, one: 'Activa • 1 confirmación', other: 'Activa • ${n} confirmaciones', ), 
			'auth.entrarTitulo' => 'Inicia sesión en tu cuenta',
			'auth.entrarSubtitulo' => 'Entra sin contraseña usando tu cuenta social o un código de 6 dígitos enviado por correo para sincronizar tu libreta.',
			'auth.continuarGoogle' => 'Continuar con Google',
			'auth.continuarApple' => 'Continuar con Apple',
			'auth.continuarEmail' => 'Continuar con correo',
			'auth.voltarOpcoesLogin' => 'Otras opciones de acceso',
			'auth.emailLabel' => 'Correo electrónico',
			'auth.aguardeSegundos' => ({required Object s}) => 'Espera ${s}s',
			'auth.receberCodigoEmail' => 'Recibir código por correo',
			'auth.codigo6DigitosLabel' => 'Código de acceso',
			'auth.confirmarCodigo' => 'Confirmar código',
			'auth.reenviarComSegundos' => ({required Object s}) => 'Reenviar código (${s}s)',
			'auth.reenviarCodigo' => 'Reenviar código',
			'auth.usarOutroEmail' => 'Usar otro correo',
			'auth.limiteTemporario' => ({required Object s}) => 'Límite temporal alcanzado. Espera ${s}s para solicitar otro código.',
			'auth.codigoEnviadoPara' => ({required Object email}) => 'Enviamos un código de acceso a ${email}. Revisa tu bandeja de entrada y spam.',
			'auth.erroEnviarCodigo' => 'No se pudo enviar el código de acceso. Inténtalo de nuevo.',
			'auth.erroValidarCodigo' => 'No se pudo validar el código de acceso. Inténtalo de nuevo.',
			'auth.erroGoogle' => 'No se pudo iniciar sesión con Google. Inténtalo de nuevo.',
			'auth.semContaGoogleDispositivo' => 'No se encontró ninguna cuenta de Google en este dispositivo. Agrega una cuenta de Google en los ajustes del dispositivo o inicia sesión con código por correo.',
			'auth.erroApple' => 'No se pudo iniciar sesión con Apple. Inténtalo de nuevo.',
			'auth.semConexao' => 'Sin conexión a internet. Verifica tu señal e inténtalo de nuevo.',
			'auth.srvChaveInvalida' => 'Clave de servidor inválida. Inténtalo de nuevo.',
			'auth.srvCodigoExpirado' => 'El código de acceso expiró o no es válido.',
			'auth.srvEmailInvalido' => 'Ingresa un correo electrónico válido.',
			'auth.srvProvedorDesabilitado' => 'El proveedor de autenticación no está habilitado.',
			'auth.srvCredencialInvalida' => 'No se pudo validar la credencial nativa en el servidor.',
			'auth.srvLimiteEnvio' => 'Límite de envío alcanzado. Espera unos instantes e inténtalo de nuevo.',
			'auth.srvSessaoExpirada' => 'Tu sesión expiró. Inicia sesión nuevamente.',
			'auth.srvContaSuspensa' => 'Esta cuenta ha sido suspendida o desactivada.',
			'auth.srvCancelado' => 'Autenticación cancelada por el escalador.',
			'auth.validacaoCodigo6Digitos' => 'Ingresa el código numérico de 6 a 8 dígitos enviado por correo.',
			'auth.servicoIndisponivel' => 'Servicio de autenticación no disponible en este momento.',
			'auth.srvCooldownApos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(n, one: 'Por seguridad, solo puedes solicitar un nuevo código tras 1 segundo.', other: 'Por seguridad, solo puedes solicitar un nuevo código tras ${n} segundos.', ), 
			'auth.srvCooldownCada' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(n, one: 'Por seguridad, solo puedes solicitar un nuevo código cada 1 segundo.', other: 'Por seguridad, solo puedes solicitar un nuevo código cada ${n} segundos.', ), 
			'caderneta.estatClimaTituloPagina' => 'FUENTES Y VALIDACIÓN DEL CLIMA',
			'caderneta.estatClimaSubtituloHeroi' => 'La precisión de la capa de lluvia y fuego se está validando con estaciones meteorológicas (INMET) y pluviómetros (CEMADEN). Solo publicaremos un índice de acierto cuando pueda reproducirse a partir de los datos.',
			'caderneta.estatClimaSecaoFontesTitulo' => 'FUENTES ESPECÍFICAS UTILIZADAS',
			'caderneta.estatClimaGrupoFontesMeteo' => '4 FUENTES METEOROLÓGICAS, PLUVIÓMETROS, RADAR Y MONITOREO',
			'caderneta.estatClimaGrupoFontesNasa' => '3 RECURSOS PÚBLICOS DE MISIONES DE LA NASA',
			'caderneta.estatClimaFonteRainViewerDesc' => 'Mosaico prioritario de radares Doppler terrestres (z=7, ~1,1 km/px) y máscara de alcance para ubicar células convectivas reales.',
			'caderneta.estatClimaFonteCemadenDesc' => 'Red nacional de pluviómetros automáticos en tierra con lecturas físicas cada 10 minutos, cubriendo lluvia baja bajo el haz del radar.',
			'caderneta.estatClimaFonteInpeDesc' => 'Programa BDQueimadas del INPE para monitoreo diario de focos de calor en biomas brasileños.',
			'caderneta.estatClimaFonteFirmsDesc' => 'Sensores térmicos orbitales VIIRS (375 m) y MODIS (1 km) de las misiones Suomi NPP, NOAA-20 y Aqua/Terra.',
			'caderneta.estatClimaFonteSrtmDesc' => 'Shuttle Radar Topography Mission (30 m preprocesado offline + Supabase) para altimetría real, sombreado y curvas de nivel.',
			'caderneta.estatClimaFonteBlueMarbleDesc' => 'Mosaico satelital terrestre Next Generation de la NASA empleado en el globo.',
			'caderneta.estatClimaAvisoFinal' => 'Los microclimas de pared, filtraciones, orientación solar y viento local alteran el secado real de la roca. Evalúa siempre las condiciones en persona.',
			'caderneta.tituloPagina' => 'MI LIBRETA',
			'caderneta.ascensaoAtualizadaToast' => '¡Ascensión actualizada en tu libreta!',
			'caderneta.viaIndisponivelOffline' => 'Vía no disponible offline en este momento.',
			'caderneta.totalCadenas' => 'Total de Encadenes',
			'caderneta.taxaAVistaFlash' => 'Tasa A Vista/Flash',
			'caderneta.maiorGrauVias' => 'Máximo Grado (Vías)',
			'caderneta.maiorGrauBoulders' => 'Máximo Grado (Bloques)',
			'caderneta.piramideTitulo' => 'Pirámide de Grados',
			'caderneta.nenhumaAscensaoModalidade' => 'Ninguna ascensión registrada en esta modalidad.',
			'caderneta.historicoContagem' => ({required Object n}) => 'Historial de Ascensiones (${n})',
			'caderneta.meusAlertasContagem' => ({required Object n}) => 'Mis Alertas en la Roca (${n})',
			'caderneta.nenhumaAscensaoAinda' => 'Ninguna ascensión registrada aún',
			'caderneta.nenhumaAscensaoSub' => 'Tus encadenes guardados en las páginas de las vías aparecerán aquí.',
			'caderneta.editarAscensaoTooltip' => 'Editar ascensión',
			'caderneta.excluirAscensaoTooltip' => 'Eliminar ascensión',
			'caderneta.excluirAscensaoTitulo' => '¿Eliminar Ascensión?',
			'caderneta.excluirAscensaoCorpo' => 'Esto eliminará este registro permanentemente de tu libreta.',
			'caderneta.estiloEsportivoLabel' => 'Estilo de Escalada',
			'caderneta.tentativasPegasLabel' => 'Intentos / Pegues',
			'caderneta.dataAscensaoLabel' => 'Fecha de Ascensión',
			'caderneta.notasPrivadasLabel' => 'Notas Privadas (Crux / Beta)',
			'caderneta.notasPrivadasHint' => 'Ej: Talón izquierdo en la 3ª chapa, llevar cinta larga...',
			'caderneta.cadenaSalvaToast' => '¡Encadene guardado en la libreta!',
			'caderneta.tentativaSalvaToast' => '¡Intento guardado en la libreta!',
			'caderneta.contribuicaoPublica' => 'CONTRIBUCIÓN PÚBLICA',
			'caderneta.percepcaoGrau' => 'Percepción del grado de la línea:',
			'caderneta.betaOpcionalLabel' => 'Beta de la Comunidad (opcional)',
			'caderneta.betaOpcionalHint' => 'Ej.: Cinta 3 larga; buena lectura por la izquierda en el crux.',
			'caderneta.conecteParaContribuir' => 'Conecta tu cuenta en Perfil para enviar votos y betas públicos a la guía comunitaria.',
			'caderneta.editarModalTitulo' => 'Editar Ascensión',
			'caderneta.registrarModalTitulo' => 'Registrar Ascensión',
			'caderneta.salvarEContribuir' => 'Guardar Encadene y Contribuir',
			'caderneta.salvarNaCaderneta' => 'Guardar en la Libreta',
			'caderneta.encadenadaEm' => ({required Object data, required Object estilo}) => 'Encadenada el ${data} (${estilo})',
			'caderneta.tentativaEm' => ({required Object data}) => 'Intento el ${data}',
			'caderneta.novaAscensaoBtn' => 'Nueva Ascensión / Intento',
			'caderneta.registrarCadenaBtn' => 'Registrar Encadene / Intento',
			'caderneta.verNaCaderneta' => 'Ver en libreta',
			'caderneta.votoGrauSomenteCadena' => 'Registra un encadene (A Vista, Flash o Ensayado) para votar la dificultad de la vía.',
			'clima.seco' => 'Seco',
			'clima.possivelmenteUmido' => 'Posiblemente húmedo',
			'clima.rochaSecaSemChuva' => 'Probablemente seco · Sin lluvia cercana (4 días)',
			'clima.chuvaProximaHoje' => ({required Object data}) => 'lluvia cercana hoy (${data})',
			'clima.notaJanelaQuatroDias' => 'Ventana conservadora de 4 días reiniciada con cada lluvia regional. Verifica siempre la roca en el lugar.',
			'clima.notaEstimativaSatelite' => 'Basado en pluviómetro y radar — las filtraciones locales pueden variar.',
			'clima.semMedicao' => 'Sin medición',
			'clima.notaSemMedicao' => 'Ningún pluviómetro ni radar midió lluvia en esta zona. Revisa la roca en el lugar.',
			'clima.historicoTitulo' => 'Lluvia medida en los últimos 14 días',
			'clima.historicoTotal' => ({required Object mm, required Object medidos, required Object dias}) => '${mm} mm en ${medidos} de ${dias} días medidos',
			'clima.historicoMaiorDia' => ({required Object mm, required Object data}) => 'Día más lluvioso: ${mm} mm (${data})',
			'clima.historicoFonte' => ({required Object estacao, required Object km}) => 'Pluviómetro CEMADEN • ${estacao} • ${km} km',
			'clima.historicoSemPluviometro' => 'Sin pluviómetro cercano — historial no disponible para esta zona',
			'clima.historicoEmFormacao' => ({required Object data}) => 'Historial en formación desde ${data}',
			'clima.historicoAindaIndisponivel' => 'El historial de lluvia medida aún no está disponible para esta zona.',
			'clima.historicoAtualizadoEm' => ({required Object data}) => 'Actualizado el ${data}',
			'clima.historicoDiaSemMedicao' => 'Días rayados: sin medición',
			'clima.chuva24h' => ({required Object mm}) => 'Últimas 24 h: ${mm} mm',
			'clima.historicoResumoCompacto' => ({required Object mm}) => '${mm} mm medidos en 14 días',
			'clima.chuvaFraca' => 'Lluvia débil',
			'clima.chuvaModerada' => 'Lluvia moderada',
			'clima.chuvaForte' => 'Lluvia fuerte',
			'clima.tempestadeSevera' => 'Tormenta severa',
			'clima.focoIsolado' => 'Foco térmico aislado',
			'clima.focoQueimada' => 'Foco de quema',
			'clima.incendioAtivo' => 'Incendio activo',
			'clima.incendioSevero' => 'Incendio severo',
			'clima.contagemDias' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(n, one: '1 día', other: '${n} días', ), 
			'clima.chuvaProximaDias' => ({required num n, required Object data}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(n, one: 'lluvia cercana hace 1 día (${data})', other: 'lluvia cercana hace ${n} días (${data})', ), 
			'compartilhamento.confiraPico' => ({required Object pico, required Object loc, required Object url}) => 'Mira el croquis de ${pico}${loc} en Aresta:\n${url}',
			'compartilhamento.confiraGrupo' => ({required Object grupo, required Object pico, required Object url}) => 'Mira ${grupo} en ${pico} en Aresta:\n${url}',
			'compartilhamento.confiraSetor' => ({required Object setor, required Object pico, required Object url}) => 'Mira ${setor} en ${pico} en Aresta:\n${url}',
			'compartilhamento.confiraEscalada' => ({required Object via, required Object grau, required Object setor, required Object pico, required Object url}) => 'Mira ${via}${grau}${setor} en ${pico} en Aresta:\n${url}',
			'compartilhamento.modalTitulo' => 'Compartir',
			'compartilhamento.modalSubtitulo' => 'Elige entre tarjeta visual para Stories o enlace clicable',
			'compartilhamento.btnImagemStories' => 'Compartir Imagen (Stories)',
			'compartilhamento.btnLinkRapido' => 'Compartir Enlace (WhatsApp)',
			'compartilhamento.linkCopiadoParaStoriesToast' => '¡Enlace copiado! Pégalo en el sticker de Enlace en Stories si quieres.',
			'compartilhamento.acaoToastCaderneta' => 'Compartir',
			'compartilhamento.seloAscensaoTooltip' => 'Compartir ascensión',
			'compartilhamento.cardTipoPico' => 'ZONA DE ESCALADA',
			'compartilhamento.cardTipoGrupo' => 'GRUPO DE SECTORES',
			'compartilhamento.cardTipoSetor' => 'SECTOR DE ESCALADA',
			'compartilhamento.cardFaixaGraus' => ({required Object faixa}) => 'Grados ${faixa}',
			'compartilhamento.cardContagemSetores' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(n, one: '1 sector', other: '${n} sectores', ), 
			'compartilhamento.cardContagemEscaladas' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(n, one: '1 escalada', other: '${n} escaladas', ), 
			'comum.seletorIdiomaTitulo' => 'IDIOMA DE LA APLICACIÓN',
			'comum.seletorIdiomaSubtitulo' => 'Elige el idioma mostrado en todas las pantallas de Aresta Climb.',
			'comum.seletorIdiomaTooltip' => 'Cambiar idioma de la aplicación',
			'comum.voltar' => 'Volver',
			'comum.segureParaInicio' => 'Mantén pulsado para ir a Inicio',
			'comum.fechar' => 'Cerrar',
			'comum.cancelar' => 'Cancelar',
			'comum.cancelarCaixaAlta' => 'CANCELAR',
			'comum.salvar' => 'Guardar',
			'comum.salvarAlteracoes' => 'Guardar Cambios',
			'comum.excluir' => 'Eliminar',
			'comum.excluirCaixaAlta' => 'ELIMINAR',
			'comum.entendi' => 'ENTENDIDO',
			'comum.tentarNovamente' => 'Intentar de nuevo',
			'comum.desfazer' => 'Deshacer',
			'comum.limpar' => 'Limpiar',
			'comum.aplicar' => 'Aplicar',
			'comum.semNome' => 'Sin Nombre',
			'comum.semNomeCaixaAlta' => 'SIN NOMBRE',
			'comum.localDesconhecido' => 'LUGAR DESCONOCIDO',
			'comum.pico' => 'Zona',
			'comum.setor' => 'Sector',
			'comum.grupo' => 'Grupo',
			'comum.offline' => 'Sin conexión',
			'comum.salvoOffline' => 'Guardado offline',
			'comum.salvoOfflineCaixaAlta' => 'GUARDADO OFFLINE',
			'comum.catalogo' => 'Catálogo',
			'comum.abrindo' => ({required Object titulo}) => 'Abriendo ${titulo}...',
			'comum.baixando' => ({required Object nome}) => 'Descargando ${nome}...',
			'comum.baixadoSucesso' => ({required Object nome}) => '${nome} descargado',
			'comum.salvoOfflineToast' => ({required Object nome}) => '¡${nome} guardado offline!',
			'comum.falhaBaixar' => ({required Object nome}) => 'Error al descargar ${nome}',
			'comum.semConexao' => 'Sin conexión a internet.',
			'comum.erroAbrirLink' => 'Error al abrir el enlace.',
			'comum.linkCopiado' => '¡Enlace copiado!',
			'comum.abrirLink' => 'ABRIR ENLACE',
			'comum.acessar' => 'ABRIR ',
			'comum.verificandoAtualizacoes' => 'Buscando actualizaciones...',
			'comum.erroVerificarAtualizacoes' => 'Error al buscar actualizaciones. Inténtalo más tarde.',
			'comum.concluidoComFalhas' => ({required Object falhas}) => 'Completado con errores: ${falhas}',
			'comum.catalogoAtualizadoSucesso' => '¡Catálogo actualizado con éxito!',
			'comum.catalogoJaAtualizado' => 'El catálogo ya está actualizado.',
			'comum.nenhumCroquiPrecisavaAtualizar' => 'Ningún croquis necesitaba actualizarse.',
			'comum.croquisAtualizados' => '¡Los croquis fueron actualizados!',
			'comum.sincronizandoServing' => 'Sincronizando con el servidor...',
			'comum.semConexaoServing' => 'Sin conexión con el servidor.',
			'comum.erroSincronizarServing' => 'Error al sincronizar con el servidor. Inténtalo más tarde.',
			'comum.sincronizadoComFalhas' => ({required Object falhas}) => 'Sincronizado con errores en: ${falhas}',
			'comum.catalogoAtualizadoServing' => '¡Catálogo actualizado desde el servidor!',
			'comum.catalogoJaRecenteServing' => 'El catálogo ya está en la última versión.',
			'comum.versaoDesatualizadaToast' => 'Tu versión de Aresta está desactualizada. Actualízala para seguir descargando croquis.',
			'comum.guiaAtualizadoToast' => ({required Object nome}) => '¡La guía de ${nome} fue actualizada!',
			'comum.erroSincronizarDadosToast' => 'Error al sincronizar los datos. Inténtalo más tarde.',
			'comum.croquisBaixadosAtualizadosToast' => '¡Tus croquis descargados han sido actualizados!',
			'comum.atualizadoAgora' => 'actualizado ahora',
			'comum.enviarFeedbackTooltip' => 'Enviar Sugerencia / Error',
			'comum.feedbackIndisponivelDev' => 'El envío de comentarios no está disponible en este entorno de desarrollo.',
			'comum.sincronizarServingTooltip' => 'Sincronizar con servidor',
			'comum.buscarPicosHint' => 'Buscar zonas para escalar...',
			'comum.mapaGeral' => 'Mapa General',
			'comum.fecharCaixaAlta' => 'CERRAR',
			'comum.notifBaixandoPct' => ({required Object pct}) => 'Descargando... ${pct}%',
			'comum.notifCroquiSalvoOffline' => '✓ Croquis guardado para uso offline.',
			'comum.notifFalhaBaixarCroqui' => 'Error al descargar el croquis. Verifica tu conexión.',
			'comum.aplicarResultados' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(n, one: 'Aplicar (1 resultado)', other: 'Aplicar (${n} resultados)', ), 
			'comum.atualizadoHaAnos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(n, one: 'actualizado hace 1 año', other: 'actualizado hace ${n} años', ), 
			'comum.atualizadoHaMeses' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(n, one: 'actualizado hace 1 mes', other: 'actualizado hace ${n} meses', ), 
			'comum.atualizadoHaDias' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(n, one: 'actualizado hace 1 día', other: 'actualizado hace ${n} días', ), 
			'comum.atualizadoHaHoras' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(n, one: 'actualizado hace 1 hora', other: 'actualizado hace ${n} horas', ), 
			'comum.atualizadoHaMinutos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(n, one: 'actualizado hace 1 minuto', other: 'actualizado hace ${n} minutos', ), 
			'comunidade.sobreTimeTitulo' => 'SOBRE EL EQUIPO',
			'comunidade.sobreTimeSub' => 'Conoce a los desarrolladores y colaboradores del proyecto Aresta.',
			'comunidade.whatsappTitulo' => 'GRUPO DE WHATSAPP',
			'comunidade.whatsappSub' => 'Participa para resolver dudas, dar ideas y recibir avisos de Aresta.',
			'comunidade.instagramTitulo' => 'INSTAGRAM OFICIAL',
			'comunidade.instagramSub' => 'Sigue las últimas novedades, actualizaciones y detrás de escena.',
			'comunidade.linkedinTitulo' => 'LINKEDIN DEL PROYECTO',
			'comunidade.linkedinSub' => 'Sigue novedades, crecimiento y el lado institucional de Aresta.',
			'comunidade.githubTitulo' => 'GITHUB DE ARESTA',
			'comunidade.githubSub' => 'Accede al perfil con los repositorios abiertos en GitHub.',
			'comunidade.termosTitulo' => 'Términos de Uso y Privacidad',
			'comunidade.termosSub' => 'Asunción voluntaria de riesgos y directrices de privacidad offline.',
			'comunidade.rodapeVersao' => ({required Object versao}) => 'Aresta Climb v${versao} • Beta Abierta',
			'comunidade.iniciativaLivre' => 'Una iniciativa independiente por el montañismo libre.',
			'comunidade.termosModalHeader' => 'TÉRMINOS Y PRIVACIDAD',
			'comunidade.politicaModalHeader' => 'POLÍTICA DE PRIVACIDAD',
			'comunidade.timeConhecaSubtitulo' => 'QUIÉNES MANTIENEN ARESTA',
			'comunidade.timeToqueFotoLinhaTempo' => 'Toca una persona para conocer su participación en el proyecto',
			'comunidade.timePeriodoAtividade' => ({required Object inicio, required Object fim}) => 'En el proyecto de ${inicio} a ${fim}',
			'comunidade.timePeriodoAtePresente' => ({required Object inicio}) => 'En el proyecto desde ${inicio} hasta el presente',
			'comunidade.timePresente' => 'presente',
			'comunidade.timeFecharLinhaTempo' => 'Cerrar detalles',
			'comunidade.timeAreaCodigo' => 'Código',
			'comunidade.timeAreaDesign' => 'Diseño',
			'comunidade.timeAreaMarketing' => 'Marketing',
			'comunidade.timeAreaGrowth' => 'Growth',
			'comunidade.timeOutrosContribuidoresTitulo' => 'OTROS COLABORADORES',
			'comunidade.timeOutrosContribuidoresSubtitulo' => 'Personas que colaboraron en etapas anteriores de la construcción de Aresta.',
			'comunidade.timeMantenedoresTitulo' => 'MANTENEDORES Y AUTORES DE CROQUIS',
			'comunidade.timeMantenedoresSubtitulo' => 'Equipadores, autores y asociaciones locales que mapean, equipan y cuidan las zonas catalogadas en Aresta.',
			'comunidade.timeMantenedoresReivindicar' => '¿Eres autor de un croquis? Descubre cómo asumir la revisión oficial',
			'comunidade.timeMantenedoresVerTodos' => ({required Object n}) => 'Ver los ${n} croquis',
			'comunidade.timeMantenedoresMostrarMenos' => 'Mostrar menos',
			'comunidade.timeResumos.eduardo' => 'Desarrolló la experiencia de la aplicación Aresta — incluyendo el globo interactivo 3D/2D y mapas offline de exploración, la navegación por zonas, sectores y croquis, el perfil y la libreta del escalador, las alertas comunitarias de seguridad, el soporte multilingüe y las capas de clima y fuego.',
			'comunidade.timeResumos.evandro' => 'Lideró el marketing, la difusión y el área de growth de Aresta — gestionando el Instagram y el LinkedIn del proyecto, creando la landing page en arestaclimb.com, documentando la dirección del producto y los perfiles de escaladores y redactando el estudio Aresta Intelligence sobre tipos de usuario y perspectivas futuras.',
			'comunidade.timeResumos.lorena' => 'Dio forma a la identidad visual y al diseño de interfaz de Aresta — definiendo la paleta de colores, creando el prototipo que estableció el aspecto actual de la aplicación, liderando una segunda ronda de prototipado con mejoras de usabilidad y aportando sugerencias constantes de diseño en toda la app.',
			'comunidade.timeResumos.renato' => 'Arquitectó la base técnica de extremo a extremo del ecosistema Aresta — desarrollando el motor de sincronización offline-first, los contratos de datos y APIs, los servicios de backend, el editor de croquis para escritorio y web y los flujos automatizados del catálogo de escalada e integración continua.',
			'configuracoes.titulo' => 'Ajustes',
			'configuracoes.idiomaTitulo' => 'IDIOMA',
			'configuracoes.idiomaSubtitulo' => 'Cambia al instante el idioma de toda la aplicación.',
			'configuracoes.aparenciaTitulo' => 'APARIENCIA',
			'configuracoes.aparenciaSub' => 'Personaliza el tema de la aplicación.',
			'configuracoes.escolherTemaManual' => 'Elegir tema manualmente',
			'configuracoes.temaEscuro' => 'OSCURO',
			'configuracoes.perfilCadernetaTitulo' => 'PERFIL Y LIBRETA',
			'configuracoes.perfilCadernetaSub' => 'Muestra u oculta tu perfil y registro de encadenes sin borrar tus datos locales.',
			'configuracoes.exibirPerfilSwitch' => 'Mostrar Perfil y Libreta en pantallas',
			'configuracoes.exploracaoClimaBetaTitulo' => 'MAPA 3D Y CLIMA (EXPERIMENTAL)',
			'configuracoes.exploracaoClimaBetaSub' => 'Sustituye el mapa clásico por el mapa 3D/2D experimental con radar de lluvia y fuego en Explorar y activa el indicador de humedad en la página del sector.',
			'configuracoes.exploracaoClimaBetaSwitch' => 'Activar nuevo Explorar e indicador de humedad',
			'configuracoes.conectarEditorTitulo' => 'Conectar Editor',
			'configuracoes.conectarEditorInstrucao' => 'Ingresa el código de 8 caracteres del Editor o escanea el código QR.',
			'configuracoes.conectarEditorHint' => 'ej: k9x2-p83a o URL completa',
			'configuracoes.escanearQrBtn' => 'ESCANEAR CÓDIGO QR',
			'configuracoes.comoFuncionaEditor' => '¿Cómo funciona el Editor de Escritorio? Saber más',
			'configuracoes.conectarBtn' => 'CONECTAR',
			'configuracoes.modoExperimentalTitulo' => 'MODO EXPERIMENTAL / VISTA PREVIA',
			'configuracoes.modoExperimentalSub' => 'Visualizando croquis sincronizados en tiempo real con el Editor.',
			'configuracoes.voltarModoOficialBtn' => 'VOLVER AL MODO OFICIAL',
			'configuracoes.modoOficialTitulo' => 'MODO OFICIAL',
			'configuracoes.modoOficialSub' => 'Conectado a la base oficial de Aresta Climb. Puedes conectar el Editor de Escritorio para probar nuevos croquis en vivo.',
			'configuracoes.conectarEditorPreviaBtn' => 'CONECTAR AL EDITOR / PREVIA',
			'configuracoes.comoFazerSaibaMais' => '¿Cómo hacerlo? Saber más',
			'configuracoes.voltandoOficialToast' => 'Volviendo al catálogo oficial...',
			'configuracoes.reativandoExpToast' => 'Reactivando datos experimentales locales...',
			'configuracoes.reativarExpBtn' => 'REACTIVAR MODO EXPERIMENTAL',
			'configuracoes.apagarTudoTitulo' => '¿Borrar Todo?',
			'configuracoes.apagarTudoCorpo' => 'Esto borrará permanentemente el índice experimental y todas las zonas descargadas en modo previo. ¿Continuar?',
			'configuracoes.apagarTudoBtn' => 'BORRAR TODO',
			'configuracoes.ambienteExpLimpoToast' => 'Entorno experimental limpio.',
			'configuracoes.limparExpBtn' => 'LIMPIAR DATOS EXPERIMENTALES',
			'configuracoes.conectadoEditorToast' => '¡Conectado al repositorio del editor!',
			'configuracoes.erroIndiceStatus' => ({required Object status}) => 'Error: No se pudo acceder al índice (Estado ${status})',
			'configuracoes.erroConexaoUrl' => 'Error de conexión: Verifica la URL',
			'configuracoes.testarObsolescenciaBtn' => 'PROBAR AVISO DE OBSOLESCENCIA',
			'configuracoes.testarBloqueioBtn' => 'PROBAR PANTALLA DE BLOQUEO',
			'explorar.viagemSheetTitulo' => 'Estimación de viaje',
			'explorar.viagemSheetTempoMedioRotulo' => 'Tiempo medio (flujo normal)',
			'explorar.viagemSheetDistanciaEstradaRotulo' => 'Distancia por carretera',
			'explorar.viagemSheetNotaExplicativa' => 'Calculado sin conexión con las vías y límites de OpenStreetMap desde tu ubicación actual. No incluye tráfico en tiempo real — en horas punta puede tardar más.',
			'explorar.viagemSheetVerTransitoMapsBtn' => 'Ver tráfico en Google Maps',
			'explorar.viagemSheetFecharBtn' => 'Entendido',
			'explorar.buscaHint' => 'Buscar zona, ciudad o vía...',
			'explorar.trocarServing' => 'Cambiar servidor',
			'explorar.ateKm' => ({required Object km}) => 'Hasta ${km} km',
			'explorar.viasBrasileiro' => 'Vías (Escala BR)',
			'explorar.boulderEscalaV' => 'Bloque (Escala V)',
			'explorar.filtrosOrdenacao' => 'Filtros y Orden',
			'explorar.ordenacaoSecao' => 'ORDENAR POR',
			'explorar.maisProximos' => 'Más cercanos',
			'explorar.alfabeticoAZ' => 'Alfabético (A-Z)',
			'explorar.maisEscaladas' => 'Más vías',
			'explorar.modalidadesSecao' => 'MODALIDADES',
			'explorar.dificuldadeSecao' => 'DIFICULTAD EN CATÁLOGO',
			'explorar.alcanceSecao' => 'ALCANCE Y DISPONIBILIDAD',
			'explorar.salvosOffline' => 'Guardados Offline',
			'explorar.verNPicos' => ({required Object total}) => 'Ver ${total} zonas',
			'explorar.modoMapa' => 'Mapa',
			'explorar.modoDividir' => 'Dividir',
			'explorar.modoLista' => 'Lista',
			'explorar.contagemPicos' => ({required Object n}) => '${n} ZONAS',
			'explorar.verNoMapa' => 'VER EN EL MAPA',
			'explorar.nenhumPicoEncontrado' => 'No se encontraron zonas.',
			'explorar.setorPrincipal' => 'Sector Principal',
			'explorar.acimaDoMar' => ({required Object metros}) => '${metros} m sobre el mar',
			'explorar.botaoClimaMapa' => 'Lluvia y Fuego',
			'explorar.avisoClimaTitulo' => 'Aviso de uso',
			'explorar.avisoClimaCorpo' => 'Aresta combina 3 fuentes observadas de radar, pluviómetros y focos de calor (RainViewer, CEMADEN e INPE BDQueimadas) y 3 recursos públicos de misiones de la NASA (FIRMS VIIRS/MODIS, SRTM 30m y Blue Marble), actualizados cada 10 minutos. Todavía estamos validando la precisión de esta información con estaciones independientes. Usa esta herramienta como referencia y no como verdad absoluta.',
			'explorar.avisoClimaConfirmar' => 'OK, mostrar en el mapa',
			'explorar.botaoVerEstatisticasClima' => 'Ver fuentes',
			'explorar.climaAtualizadoAgora' => 'Actualizado ahora',
			'explorar.climaAtualizadoHaMin' => ({required Object min}) => 'Actualizado hace ${min} min',
			'explorar.climaDadosAntigosHaMin' => ({required Object min}) => 'Datos desfasados (${min} min)',
			'explorar.climaRadarIndisponivelDesde' => ({required Object hora}) => 'Radar no disponible desde ${hora}',
			'feedback.perguntaTipo' => '¿Sobre qué es tu sugerencia?',
			'feedback.sobreCroqui' => 'Sobre el Croquis',
			'feedback.sobreApp' => 'Sobre la App',
			'feedback.hintDescricao' => 'Describe el problema o sugerencia...',
			'feedback.avisoPublico' => 'Comentario público. No se exponen datos personales.',
			'feedback.enviarBtn' => 'Enviar',
			'feedback.navegar' => 'Navegar',
			'feedback.desenhar' => 'Dibujar',
			'feedback.recebidoObrigado' => '¡Comentarios recibidos! Muchas gracias por ayudar a mejorar la app.',
			'feedback.indisponivelSemAtestacao' => 'La verificación automática no está disponible en este sistema Android modificado. ¡Envía tu reporte por los canales de nuestra comunidad (WhatsApp o GitHub)!',
			'home.configuracoesTooltip' => 'Ajustes',
			'home.sincronizarTooltip' => 'Sincronizar catálogo y croquis',
			'home.boasVindas' => '¡BIENVENIDO!',
			'home.boraPraPedra' => '¿VAMOS A LA ROCA?',
			'home.descricaoHeroi' => 'La guía definitiva para tu escalada. Explora sectores, vías y bloques locales y guarda los croquis para acceder 100% sin conexión.',
			'home.buscaHint' => 'Buscar zonas, sectores o vías...',
			'home.erroAbrirSalvo' => 'Error al abrir el croquis guardado. Intenta sincronizar de nuevo.',
			'home.croquiNaoSalvoOffline' => 'Este croquis aún no está guardado offline. Conéctate a internet para abrirlo.',
			'home.maisProximosTitulo' => 'MÁS CERCANOS A TI',
			'home.permitaLocalizacao' => 'Permite el acceso a tu ubicación para ver las zonas más cercanas.',
			'home.permitirLocalizacaoBtn' => 'Permitir Ubicación',
			'home.aguardandoGps' => 'Esperando señal GPS...',
			'home.nenhumPicoLocalizado' => 'No se encontraron zonas con ubicación.',
			'home.verMais' => 'VER MÁS',
			'home.comoFunciona' => 'CÓMO FUNCIONA',
			'home.guiaRapidoTitulo' => 'GUÍA RÁPIDA DE ARESTA',
			'home.guiaRapidoSubtitulo' => 'Todo lo que necesitas para ir directo de la app a la pared.',
			'home.passo1Titulo' => 'ENCUENTRA LA ZONA',
			'home.passo1Desc' => 'Consulta el tiempo de viaje o explora el Geoide 3D/2D con relieve, GPS en vivo, radar de lluvia, incendios y humedad de la roca.',
			'home.passo2Titulo' => 'GUARDA OFFLINE',
			'home.passo2Desc' => 'Abre cualquier zona al instante estando online o descarga la guía completa para usarla 100% sin señal al pie de vía.',
			'home.passo3Titulo' => 'CROQUIS INTERACTIVO',
			'home.passo3Desc' => 'Toca las líneas en la pared para ver grados y seguros, y revisa o reporta alertas rápidas en la roca (🐝, 🪨, 🔩, ⚠️).',
			'home.passo4Titulo' => 'LIBRETA Y COMUNIDAD',
			'home.passo4Desc' => 'Registra encadenes, vota el grado y despliega videos y betas de la comunidad solo cuando quieras (ocultos por defecto contra spoilers).',
			'home.passo5Titulo' => 'ATAJO AL INICIO',
			'home.passo5Desc' => 'Toca volver para subir un nivel o mantén pulsado el botón volver para saltar directo al Inicio.',
			'home.passo6Titulo' => 'COMPARTE',
			'home.passo6Desc' => 'Envía enlaces de vías, sectores y zonas a tu cordada para abrirlos directo en la app o navegador.',
			'home.conservacaoTitulo' => 'CONSERVACIÓN Y ACCESO',
			'home.conservacaoCorpo' => 'El acceso a las zonas de escalada depende del cuidado, la ética y el respeto a las comunidades locales. Escalar con responsabilidad mantiene las rocas abiertas.',
			'home.buscaTodos' => 'Todos',
			'home.buscaPicos' => 'Zonas',
			'home.buscaSetores' => 'Sectores',
			'home.buscaDica' => 'Consejo: busca por zonas, sectores, vías o grados (ej: 7a, V4)',
			'home.buscaNenhumResultado' => 'No se encontraron resultados.',
			'home.buscaFiltroPrefixo' => ({required Object filtro}) => 'Filtro: ${filtro}',
			'home.salvosOfflineTitulo' => ({required Object n}) => 'GUARDADOS OFFLINE (${n})',
			'home.verTodosCroquis' => 'VER TODOS',
			'legal.termosTitulo' => 'Términos de Uso',
			'legal.politicaTitulo' => 'Política de Privacidad',
			'legal.erroTermos' => 'Error al cargar los términos. Inténtalo más tarde.',
			'legal.erroPolitica' => 'Error al cargar la política.',
			'legal.bannerAtualizacao' => '🌟 Actualizamos nuestros documentos legales. Por favor revísalos y confirma tu aceptación.',
			'legal.dataAtualizacao' => ({required Object data}) => 'Fecha de actualización: ${data}',
			'legal.aceitoEm' => ({required Object data, required Object hora}) => 'Aceptado el ${data} a las ${hora}',
			'legal.concordoCheckbox' => 'He leído y acepto los Términos de Uso y la Política de Privacidad.',
			'legal.aceitarContinuar' => 'Aceptar Términos y Continuar',
			'legal.selecionarIdiomaTooltip' => 'Cambiar idioma',
			'meus_croquis.croquisTitulo' => 'MIS CROQUIS',
			'meus_croquis.croquisSubtitulo' => 'ALMACENAMIENTO OFFLINE',
			'meus_croquis.croquisVazio' => 'Aún no tienes croquis guardados offline.',
			'meus_croquis.croquisAbrirOffline' => 'ABRIR OFFLINE',
			'meus_croquis.croquisErroAbrir' => 'Error al abrir la guía offline.',
			'meus_croquis.croquisExcluirTitulo' => '¿Eliminar?',
			'meus_croquis.croquisExcluirPergunta' => ({required Object nome}) => '¿Deseas eliminar la guía de ${nome}?',
			'meus_croquis.croquisExcluidoToast' => 'Guía eliminada.',
			'meus_croquis.croquisErroExcluirToast' => 'Error al eliminar la guía.',
			'meus_croquis.croquisGuiaRemovidoToast' => 'Guía eliminada del almacenamiento offline.',
			'meus_croquis.offlineSalvarComTamanho' => ({required Object tamanho}) => 'Guardar Offline (${tamanho})',
			'meus_croquis.offlineSalvarSemTamanho' => 'Guardar Offline',
			'meus_croquis.offlineModoOnlineTitulo' => 'MODO ONLINE',
			'meus_croquis.offlineModoOnlineDesc' => 'Estás navegando con internet. Guarda la guía completa para usarla sin señal en la roca.',
			'meus_croquis.offlineBaixandoPct' => ({required Object pct}) => 'DESCARGANDO (${pct}%)...',
			'meus_croquis.offlineSalvarParaPedraTitulo' => '¿GUARDAR PARA LA ROCA?',
			'meus_croquis.offlineSalvarParaPedraCorpo' => ({required Object nome}) => 'Recuerda: en la roca suele no haber señal. Para consultar los croquis y grados de ${nome} sin conexión, guarda la guía offline.',
			'meus_croquis.offlineSairSemSalvar' => 'Salir sin Guardar',
			'meus_croquis.offlineSemConexaoTitulo' => 'ESTÁS SIN CONEXIÓN',
			'meus_croquis.offlineSemConexaoCorpo' => ({required Object nome}) => 'Este contenido pertenece al croquis ${nome}, que aún no está guardado offline en tu dispositivo. Conéctate a internet e inténtalo de nuevo.',
			'meus_croquis.offlineAindaSemConexao' => 'Sigues sin conexión a internet. Verifica tu red e inténtalo de nuevo.',
			'meus_croquis.offlineTentandoConectar' => 'Intentando conectar...',
			'meus_croquis.croquisExplorarBtn' => 'Explorar croquis',
			'meus_croquis.resumoArmazenamentoComTamanho' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(qtd, one: '${qtd} croquis guardado • ${tamanho} en el dispositivo', other: '${qtd} croquis guardados • ${tamanho} en el dispositivo', ), 
			'meus_croquis.resumoArmazenamentoSemTamanho' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(qtd, one: '${qtd} croquis guardado en el dispositivo', other: '${qtd} croquis guardados en el dispositivo', ), 
			'meus_croquis.ordenarRecentes' => 'Abiertos recientemente',
			'meus_croquis.ordenarMaiorTamanho' => 'Mayor tamaño',
			'meus_croquis.ordenarAlfabetica' => 'Orden alfabético',
			'meus_croquis.selecionarBtn' => 'Seleccionar',
			'meus_croquis.cancelarSelecaoBtn' => 'Cancelar',
			'meus_croquis.selecionarTodosBtn' => 'Seleccionar todos',
			'meus_croquis.desmarcarTodosBtn' => 'Desmarcar todos',
			'meus_croquis.selecionadosContagem' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(qtd, zero: 'Ningún croquis seleccionado', one: '${qtd} seleccionado', other: '${qtd} seleccionados', ), 
			'meus_croquis.excluirLoteComTamanhoBtn' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(qtd, one: 'Eliminar ${qtd} croquis (liberar ${tamanho})', other: 'Eliminar ${qtd} croquis (liberar ${tamanho})', ), 
			'meus_croquis.excluirLoteSemTamanhoBtn' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(qtd, one: 'Eliminar ${qtd} croquis', other: 'Eliminar ${qtd} croquis', ), 
			'meus_croquis.excluirLoteDialogoTitulo' => '¿Eliminar croquis guardados?',
			'meus_croquis.excluirLoteDialogoPerguntaComTamanho' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(qtd, one: '¿Deseas eliminar ${qtd} croquis guardado y liberar ${tamanho} en el dispositivo?', other: '¿Deseas eliminar ${qtd} croquis guardados y liberar ${tamanho} en el dispositivo?', ), 
			'meus_croquis.excluirLoteDialogoPerguntaSemTamanho' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(qtd, one: '¿Deseas eliminar ${qtd} croquis guardado del dispositivo?', other: '¿Deseas eliminar ${qtd} croquis guardados del dispositivo?', ), 
			'meus_croquis.excluirLoteSucessoComTamanhoToast' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(qtd, one: '${qtd} croquis eliminado (${tamanho} liberados).', other: '${qtd} croquis eliminados (${tamanho} liberados).', ), 
			'meus_croquis.excluirLoteSucessoSemTamanhoToast' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(qtd, one: '${qtd} croquis eliminado.', other: '${qtd} croquis eliminados.', ), 
			'meus_croquis.excluirLoteFalhaParcialToast' => ({required Object falhas}) => 'Algunas guías no se pudieron eliminar (${falhas} con error).',
			'meus_croquis.croquiEmDownloadBloqueado' => 'Actualizando ahora',
			'modalidades.esportiva' => 'Deportiva',
			'modalidades.esportivas' => 'Deportivas',
			'modalidades.esportivasMinusculo' => 'deportivas',
			'modalidades.movel' => 'Clásica / Trad',
			'modalidades.moveis' => 'Trad',
			'modalidades.moveisMinusculo' => 'trad',
			'modalidades.movelTrad' => 'Clásica / Trad',
			'modalidades.boulder' => 'Bloque',
			'modalidades.boulders' => 'Bloques',
			'modalidades.bouldersMinusculo' => 'bloques',
			'modalidades.multienfiada' => 'Multilargo',
			'modalidades.multienfiadas' => 'Multilargos',
			'modalidades.multiplasEnfiadasMinusculo' => 'multilargos',
			'modalidades.paredao' => 'Pared / Multilargo',
			'modalidades.highline' => 'Highline',
			'modalidades.highlines' => 'Highlines',
			'modalidades.highlinesMinusculo' => 'highlines',
			'modalidades.mista' => 'Mixta',
			'modalidades.outro' => 'Otro',
			'modalidades.outras' => 'Otras',
			'modalidades.via' => 'Vía',
			'modalidades.vias' => 'Vías',
			'modalidades.viasMinusculo' => 'vías',
			'modalidades.escaladaMinusculo' => 'escalada',
			'modalidades.escaladasMinusculo' => 'escaladas',
			'modalidades.setorMinusculo' => 'sector',
			'modalidades.setoresMinusculo' => 'sectores',
			'modalidades.setoresCaixaAlta' => 'SECTORES',
			'modalidades.deTotal' => ({required Object qtd, required Object total, required Object plural}) => '${qtd} de ${total} ${plural}',
			'modalidades.estiloAVista' => 'A Vista',
			'modalidades.estiloFlash' => 'Flash',
			'modalidades.estiloTrabalhado' => 'Encadenado',
			'modalidades.estiloTentativa' => 'Intento',
			'modalidades.estiloGuiado' => 'De primero',
			'modalidades.estiloTopRope' => 'Top Rope',
			'modalidades.estiloSolo' => 'Solo',
			'modalidades.estiloTentativaSingular' => 'pegue',
			'modalidades.estiloTentativaPlural' => 'pegues',
			'modalidades.esportivaMinusculo' => 'deportiva',
			'modalidades.movelMinusculo' => 'clásica',
			'modalidades.boulderMinusculo' => 'bloque',
			'modalidades.multienfiadaMinusculo' => 'multilargo',
			'modalidades.multienfiadasMinusculo' => 'multilargos',
			'modalidades.highlineMinusculo' => 'highline',
			'navegacao.inicio' => 'INICIO',
			'navegacao.explorar' => 'EXPLORAR',
			'navegacao.meusCroquis' => 'CROQUIS',
			'navegacao.perfil' => 'PERFIL',
			'navegacao.inicioCurto' => 'Inicio',
			'navegacao.gps' => 'GPS',
			'navegacao.mapaGlobalTitulo' => 'Mapa Global',
			'navegacao.qrTituloPagina' => 'Escanear Código QR',
			'navegacao.qrAponteCamera' => 'Apunta la cámara al código QR\ndel repositorio',
			'navegacao.gpsDesligadoUltimaConhecida' => 'GPS apagado; centrando en tu última ubicación conocida.',
			'navegacao.gpsAtiveAparelho' => 'Activa el GPS del dispositivo para centrar en tu ubicación.',
			'navegacao.gpsPermissaoNegada' => 'Permiso de ubicación denegado.',
			'navegacao.gpsSinalIndisponivel' => 'No se pudo obtener señal de GPS en este momento.',
			'perfil.escaladorPadrao' => 'Escalador',
			_ => null,
		} ?? switch (path) {
			'perfil.editarBtn' => 'Editar perfil',
			'perfil.metricaCadenas' => 'ENCADENES',
			'perfil.metricaTentativas' => 'PEGUES',
			'perfil.metricaPicos' => 'ZONAS',
			'perfil.metricaVias' => 'VÍAS',
			'perfil.entrarConta' => 'Iniciar sesión',
			'perfil.minhaCaderneta' => 'Mi libreta',
			'perfil.meusCroquisOffline' => 'Mis croquis offline',
			'perfil.dadosPrivacidade' => 'Datos y privacidad',
			'perfil.sair' => 'Cerrar sesión',
			'perfil.excluirConta' => 'Eliminar cuenta',
			'perfil.idCopiadoToast' => '¡ID público copiado!',
			'perfil.semConexaoExcluir' => 'Sin conexión a internet. Conéctate para eliminar tu cuenta.',
			'perfil.erroExcluirConta' => 'No se pudo eliminar la cuenta en este momento.',
			'perfil.dialogEditarTitulo' => 'Editar Perfil',
			'perfil.alterarFoto' => 'Cambiar foto de perfil',
			'perfil.tirarFoto' => 'Tomar foto',
			'perfil.escolherGaleria' => 'Elegir de la galería',
			'perfil.ajustarFotoTitulo' => 'Ajustar foto',
			'perfil.ajustarFotoDica' => 'Arrastra y haz zoom para encuadrar en el círculo',
			'perfil.confirmarFotoBtn' => 'Usar foto',
			'perfil.nomeAtletaLabel' => 'Nombre del escalador',
			'perfil.privacidadeTitulo' => 'Datos y Privacidad',
			'perfil.privacidadeCorpo' => 'Tu libreta es privada. Tus votos de grado, comentarios y alertas usan solo tu ID público, sin exponer datos personales.',
			'perfil.idPublicoLabel' => 'ID DE AUTOR PÚBLICO (NANOID)',
			'perfil.copiarIdTooltip' => 'Copiar ID público',
			'perfil.sairPergunta' => '¿Seguro que deseas salir?',
			'perfil.sairCorpo' => 'Tu libreta e historial permanecen guardados de forma segura en tu cuenta y volverán cuando inicies sesión de nuevo. Los croquis guardados sin conexión siguen disponibles en este dispositivo.',
			'perfil.completarTitulo' => 'Completar Perfil',
			'perfil.avisoNomePublico' => 'Otros usuarios podrán ver este nombre en tus contribuciones, comentarios y votos.',
			'perfil.usarAvatarPadrao' => 'Usar avatar predeterminado de Aresta',
			'perfil.clubeAssociacaoLabel' => 'Club o asociación (opcional)',
			'perfil.clubeOutroLabel' => 'Nombre del club o asociación',
			'perfil.clubePesquisarHint' => 'Filtrar club o asociación...',
			'perfil.nomeObrigatorioErro' => 'Ingresa tu nombre público para mostrar (hasta 50 caracteres).',
			'perfil.concluirCadastroBtn' => 'Guardar y continuar',
			'perfil.privacidadeZonaPerigo' => 'Zona de peligro',
			'perfil.excluirIntroducaoTitulo' => 'Solicitar eliminación de cuenta',
			'perfil.excluirIntroducaoCorpo' => 'Nada se borra al instante. Tu cuenta queda en pausa 7 días y puedes cancelar iniciando sesión de nuevo. Después se borra sin vuelta atrás y te avisamos por correo.',
			'perfil.excluirOQueSeraApagadoTitulo' => 'Qué se borrará tras 7 días',
			'perfil.excluirPerdaEcossistema' => 'Cuenta, perfil y foto (Aresta Climb, Fixalog y Editor) — las sesiones se cierran al instante.',
			'perfil.excluirPerdaInteracoes' => 'Votos, comentarios y alertas de la app (ocultos en hasta 30 min).',
			'perfil.excluirPerdaCadernetaVazia' => 'Tu libreta privada en la nube y en este dispositivo.',
			'perfil.excluirPerdaCadernetaComDados' => ({required Object cadenas, required Object tentativas, required Object vias}) => 'Libreta privada (${cadenas} encadenes · ${tentativas} pegues · ${vias} vías).',
			'perfil.excluirOQuePermaneceTitulo' => 'Qué permanece',
			'perfil.excluirPermaneceContribuicoes' => 'Las contribuciones públicas en GitHub (ODbL 1.0 / MPL 2.0) siguen allí.',
			'perfil.excluirPermaneceCroquisOffline' => 'Los croquis offline siguen en este dispositivo.',
			'perfil.excluirCheckboxCiencia' => 'Entiendo que tras 7 días la eliminación no se puede deshacer.',
			'perfil.excluirInstrucaoNome' => 'Escribe tu nombre de perfil para confirmar:',
			'perfil.excluirInstrucaoPalavraChave' => 'Escribe la palabra de abajo para confirmar:',
			'perfil.excluirCampoHint' => ({required Object alvo}) => 'Escribe "${alvo}"',
			'perfil.excluirBtnDefinitivo' => 'Programar eliminación en 7 días',
			'perfil.excluirEmAndamento' => 'Programando eliminación de cuenta...',
			'perfil.excluirAgendamentoConfirmado' => ({required Object data}) => 'Eliminación programada. Tu cuenta se borrará definitivamente a partir de ${data}.',
			'perfil.excluirSemContaAtiva' => 'No hay ninguna cuenta autenticada activa para eliminar.',
			'perfil.excluirPerfilNaoEncontrado' => 'No encontramos tu perfil público en la nube. Completa tu perfil o inténtalo de nuevo.',
			'perfil.carenciaTitulo' => 'Eliminación de cuenta programada',
			'perfil.carenciaSubtitulo' => ({required Object data}) => 'Tu cuenta se eliminará definitivamente a partir de ${data}.',
			'perfil.carenciaCorpo' => 'Durante los 7 días de gracia, tus contribuciones en la app permanecen ocultas y el acceso queda bloqueado hasta que canceles la eliminación o cierres sesión. Al completarse la eliminación, enviaremos un correo de confirmación.',
			'perfil.carenciaCancelarBtn' => 'Cancelar eliminación y volver a la app',
			'perfil.carenciaCancelando' => 'Cancelando eliminación...',
			'perfil.carenciaSairBtn' => 'Cerrar sesión',
			'perfil.carenciaContaJaExcluida' => 'Esta cuenta ya fue eliminada definitivamente y no se puede recuperar. Cierra sesión para seguir usando la app sin cuenta.',
			'perfil.carenciaSessaoExpirada' => 'Tu sesión ha expirado. Cierra sesión e inicia sesión nuevamente para cancelar la eliminación.',
			'perfil.carenciaSemConexao' => 'Sin conexión a internet. Conéctate para cancelar la eliminación o cierra sesión.',
			'perfil.carenciaErroTecnico' => 'No se pudo cancelar la eliminación en este momento. Inténtalo de nuevo en unos instantes.',
			'perfil.secaoContaEscaladas' => 'CUENTA Y ESCALADAS',
			'perfil.secaoAplicativoComunidade' => 'APLICACIÓN Y COMUNIDAD',
			'perfil.conviteLoginSubtitulo' => 'Sincroniza tu libreta en la nube y participa con votos, alertas y comentarios.',
			'pico.compartilharTooltip' => 'Compartir zona',
			'pico.excluirGuiaTooltip' => 'Eliminar guía',
			'pico.buscarBoulderTooltip' => 'Buscar bloque',
			'pico.buscarViaTooltip' => 'Buscar vía',
			'pico.cardSetoresTitulo' => 'Sectores y Vías',
			'pico.cardSetoresSubtitulo' => 'Explora sectores, vías y bloques con filtros y mapas integrados',
			'pico.cardExplorarTitulo' => 'Explorar Zona',
			'pico.cardExplorarSubtitulo' => 'Cómo llegar, mapas generales, clima e información útil.',
			'pico.cardRegrasTitulo' => 'Reglas y recomendaciones',
			'pico.cardRegrasSubtitulo' => 'Normas ambientales, seguridad básica, ética y buena convivencia.',
			'pico.cardComunidadeTitulo' => 'Comunidad',
			'pico.cardComunidadeSubtitulo' => 'Redes sociales, grupo de WhatsApp, patrocinadores y comercio local.',
			'pico.cardCreditosSubtitulo' => 'Conoce a los autores, colaboradores y agradecimientos.',
			'pico.voltarMapaSetor' => 'Volver al Mapa del Sector',
			'pico.croquiPor' => ({required Object autores}) => 'Croquis por ${autores}',
			'pico.infoLocal' => 'Información del Lugar',
			'pico.campoNome' => 'Nombre',
			'pico.campoEstado' => 'Estado',
			'pico.maisInfoSecao' => 'Más Información',
			'pico.mapasGerais' => 'Mapas Generales',
			'pico.nenhumElemento' => 'Ningún elemento disponible.',
			'pico.buscarBoulderHint' => 'Buscar bloque (ej: V4) o sector...',
			'pico.buscarEscaladaHint' => 'Buscar vía (ej: 7a) o sector...',
			'pico.dificuldadePrefixo' => ({required Object grau}) => 'Dificultad: ${grau}',
			'pico.ultimaAtualizacaoNaoInformada' => 'Última actualización: No informada',
			'pico.ultimaAtualizacaoHoje' => ({required Object hora}) => 'Última actualización: Hoy a las ${hora}',
			'pico.ultimaAtualizacaoOntem' => ({required Object hora}) => 'Última actualización: Ayer a las ${hora}',
			'pico.ultimaAtualizacaoData' => ({required Object data, required Object hora}) => 'Última actualización: ${data} a las ${hora}',
			'pico.subExplorarTitulo' => 'EXPLORAR EL LUGAR',
			'pico.subIntroSubtitulo' => 'Presentación general e introducción.',
			'pico.subSobreLocal' => 'Sobre el lugar',
			'pico.subSobreLocalSubtitulo' => 'Historia de la montaña, primeras ascensiones y curiosidades locales.',
			'pico.subComoChegar' => 'Cómo llegar',
			'pico.subComoChegarSubtitulo' => 'Instrucciones de aproximación y acceso a la base de la pared.',
			'pico.subAbrirMaps' => 'Abrir en Google Maps',
			'pico.subAbrirMapsSubtitulo' => 'Ver ubicación y trazar ruta hacia la zona.',
			'pico.subExtrasSubtitulo' => 'Información adicional del lugar.',
			'pico.subComunidadeTitulo' => 'COMUNIDAD',
			'pico.subInformacoes' => 'Información',
			'pico.subAssociacaoLocal' => 'Asociación Local',
			'pico.subParceiros' => 'Aliados',
			'pico.subComercioLocal' => 'Comercio local',
			'pico.subApoieTitulo' => 'APOYA LA ZONA',
			'pico.subDoacaoPix' => 'Donación vía Pix',
			'pico.subDoacaoPixSubtitulo' => ({required Object chave}) => 'Ayuda a financiar chapas y descuelgues de acero inoxidable.\nClave: ${chave}',
			'pico.subPixCopiadoToast' => '¡Clave Pix copiada al portapapeles!',
			'pico.subProdutos' => 'Productos de la zona',
			'pico.subPatrocinador' => 'Sé un patrocinador',
			'pico.subPatrocinadorSubtitulo' => 'Asocia tu marca de forma ética y ecológica con la roca.',
			'pico.subEnviarInfo' => 'Enviar información',
			'pico.subEnviarInfoSubtitulo' => 'Colabora sugiriendo nuevas vías o correcciones.',
			'pico.regrasTitulo' => 'REGLAS Y RECOMENDACIONES',
			'pico.regrasVazio' => 'No hay reglas específicas registradas para este lugar. Sigue las normas éticas y ambientales habituales.',
			'pico.gpsEmBreve' => 'Funciones GPS próximamente',
			'pico.setorTituloPagina' => 'SECTORES Y VÍAS',
			'pico.setorCompartilharTooltip' => 'Compartir sector',
			'pico.setorCompartilharGrupoTooltip' => 'Compartir grupo',
			'pico.setorNenhumSetorDisponivel' => 'Ningún sector disponible.',
			'pico.setorNenhumaViaDisponivel' => 'Ninguna vía disponible.',
			'pico.setorNenhumBoulderDisponivel' => 'Ningún bloque disponible.',
			'pico.setorNenhumSetorCadastrado' => 'Aún no hay sectores ni vías registrados para este lugar.',
			'pico.setorNenhumSetorFiltrado' => 'Ningún sector coincide con los filtros seleccionados.',
			'pico.setorNenhumaEscaladaFiltrada' => 'Ninguna vía coincide con los filtros seleccionados.',
			'pico.setorVerNoCroqui' => 'Ver en croquis',
			'pico.setorAbrirCroquiSemantics' => ({required Object nome}) => 'Abrir croquis del sector ${nome}',
			'pico.filtroPadrao' => 'ESTÁNDAR',
			'pico.filtroPadraoMisto' => 'Estándar',
			'pico.filtroGrau' => 'GRADO',
			'pico.filtroGrauMisto' => 'Grado',
			'pico.filtroAlfabetico' => 'ALFABÉTICO',
			'pico.filtroLocalizacao' => 'Ubicación',
			'pico.filtroConquistaAutores' => 'Apertura (Equipadores)',
			'pico.filtroApenasClassicas' => 'Solo Clásicas (★)',
			'pico.filtroClassicas' => 'Clásicas (★)',
			'pico.filtroModalidadeInativa' => 'Modalidad inactiva',
			'pico.filtroTodosGrausFaixa' => ({required Object min, required Object max}) => 'Todos los grados (${min} a ${max})',
			'pico.filtroTodosGraus' => 'Todos los grados',
			'pico.filtroGrauUnico' => ({required Object grau}) => 'Grado: ${grau}',
			'pico.filtroGrauFaixa' => ({required Object min, required Object max}) => 'Grado: ${min} a ${max}',
			'pico.filtroConectorA' => 'a',
			'pico.filtroFaixaGrauVias' => 'Rango de Grado (Vías)',
			'pico.filtroFaixaGrauBoulders' => 'Rango de Grado (Bloques)',
			'pico.filtroFaixaGrau' => 'Rango de Grado',
			'pico.filtroAddSetorOuGrupo' => 'Añadir sector o grupo...',
			'pico.filtroAddSetor' => 'Añadir sector...',
			'pico.filtroTodosSetoresGruposAdd' => 'Todos los sectores o grupos añadidos',
			'pico.filtroTodosSetoresAdd' => 'Todos los sectores añadidos',
			'pico.filtroNenhumLocalAtual' => 'Ningún lugar en los filtros actuales',
			'pico.filtroNenhumSetorAtual' => 'Ningún sector en los filtros actuales',
			'pico.filtroAddConquistador' => 'Añadir equipador...',
			'pico.filtroTodosConquistadoresAdd' => 'Todos los equipadores añadidos',
			'pico.filtroNenhumConquistadorAtual' => 'Ningún equipador en los filtros actuales',
			'pico.croquiMapasInterativosContagem' => ({required Object n}) => 'Croquis Interactivos (${n})',
			'pico.croquiAbrirMapaInterativo' => 'Abrir Croquis Interactivo',
			'pico.croquiTituloPagina' => 'Croquis Interactivo',
			'pico.croquiMaisInfo' => 'Más Info',
			'pico.croquiVerMapas' => 'Ver mapas',
			'pico.croquiIrParaSetor' => 'Ir al Sector',
			'pico.croquiIrParaGrupo' => 'Ir al Grupo',
			'pico.croquiCentralizarTooltip' => 'Centrar imagen',
			'pico.croquiPaginacaoDe' => ({required Object atual, required Object total}) => '${atual} de ${total}',
			'pico.filtroSecaoFiltros' => 'FILTROS',
			'pico.filtroModalidadesTitulo' => 'Modalidades',
			'pico.setorNenhumaEscaladaFiltrosAtuais' => 'Ninguna escalada coincide con los filtros actuales.',
			'pico.filtrosAtivos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(n, one: '1 activo', other: '${n} activos', ), 
			'sistema.modoExperimentalAtivo' => 'MODO EXPERIMENTAL ACTIVO',
			'sistema.sair' => 'SALIR',
			'sistema.sessaoPreviaEncerradaTitulo' => 'Sesión de Vista Previa Cerrada',
			'sistema.sessaoPreviaEncerradaCorpo' => 'La conexión con el Editor de Escritorio ha finalizado. Como la vista previa es temporal, restauramos automáticamente el catálogo oficial de Aresta Climb.',
			'sistema.faseBetaTitulo' => 'Fase Beta Abierta',
			'sistema.faseBetaIntro' => 'Aresta Climb es una iniciativa independiente en desarrollo activo junto a la comunidad escaladora.',
			'sistema.faseBetaItem1Titulo' => 'Nuevos sectores y croquis continuos',
			'sistema.faseBetaItem1Corpo' => 'Nuestra base de vías, bloques, croquis y mapas crece y se actualiza constantemente.',
			'sistema.faseBetaItem2Titulo' => 'Funciones en constante evolución',
			'sistema.faseBetaItem2Corpo' => 'Filtros avanzados, navegación 3D y mejoras de rendimiento están en camino.',
			'sistema.faseBetaItem3Titulo' => 'Construcción comunitaria',
			'sistema.faseBetaItem3Corpo' => 'Tu experiencia en la roca es clave para pulir detalles y priorizar lo importante.',
			'sistema.instagramOficial' => 'Instagram Oficial',
			'sistema.comunidadeWhatsapp' => 'Comunidad en WhatsApp',
			'sistema.enviarSugestao' => 'Enviar Sugerencia',
			'sistema.rodapeVersaoBeta' => ({required Object versao}) => 'Aresta Climb v${versao} (Beta Abierta)',
			'sistema.atualizeParaBaixar' => 'Actualiza Aresta para volver a descargar y sincronizar croquis.',
			'sistema.atualizacaoRecomendada' => 'Actualización Recomendada: hay una nueva versión disponible.',
			'sistema.atualizar' => 'ACTUALIZAR',
			'sistema.atualizacaoNecessaria' => 'ACTUALIZACIÓN\nNECESARIA',
			'sistema.versaoAntigaCorpo' => 'Tu versión de Aresta es muy antigua y ya no tiene soporte. Actualízala en la tienda para seguir explorando croquis.',
			'sistema.atualizarAgora' => 'ACTUALIZAR AHORA',
			'sistema.previaFalhaConectar' => ({required Object codigo}) => 'No se pudo conectar a la sesión de vista previa "${codigo}".',
			'sistema.deepLinkNaoEncontrado' => ({required Object uid}) => 'No se encontró la vía o sector para el código "${uid}". Verifica tu conexión o descarga la zona primero.',
			'sistema.migracaoVerificando' => 'Verificando conexión a internet...',
			'sistema.migracaoBaixando' => 'Descargando nuevo catálogo de croquis...',
			'sistema.migracaoErro' => 'No se pudo actualizar la base de datos. Verifica tu conexión a internet.',
			'sistema.migracaoTitulo' => 'ACTUALIZACIÓN DE BASE DE DATOS',
			'sistema.migracaoCorpo' => 'Esta nueva versión incluye mejoras estructurales en el catálogo y necesita sincronizar por internet una sola vez.',
			'sistema.migracaoTentarNovamente' => 'Reintentar',
			'sistema.confirmarPreviaTitulo' => '¿Entrar en Modo Experimental?',
			'sistema.confirmarPreviaCorpo' => ({required Object alvo}) => 'Estás a punto de conectar la aplicación a la sesión o servidor experimental "${alvo}". ¿Deseas continuar?',
			'traducao_croqui.traduzidoPorIa' => 'Traducido por IA',
			'traducao_croqui.traducaoDesatualizada' => 'La traducción puede estar desactualizada',
			'traducao_croqui.verOriginal' => 'Ver original',
			'traducao_croqui.verTraducao' => 'Ver traducción',
			'traducao_croqui.originalEm' => ({required Object idioma}) => 'Original (${idioma})',
			'traducao_croqui.seloIaComAcao' => 'Traducido por IA · Ver original',
			'traducao_croqui.seloDesatualizadaComAcao' => 'La traducción puede estar desactualizada · Ver original',
			'traducao_croqui.seloExibindoOriginalComAcao' => ({required Object idioma}) => 'Original (${idioma}) · Ver traducción',
			'via.classica' => 'CLÁSICA',
			'via.grauMaximo' => 'GRADO MÁXIMO',
			'via.grauOficial' => 'GRADO OFICIAL',
			'via.consensoComunidade' => 'CONSENSO DE LA COMUNIDAD',
			'via.semVotos' => 'Sin votos',
			'via.nAvaliacoes' => ({required Object n}) => '${n} valoraciones',
			'via.distribuicaoVotos' => ({required Object n}) => 'DISTRIBUCIÓN DE VOTOS (${n})',
			'via.grauJustoCurto' => 'Justo',
			'via.grauJustoZero' => 'Grado Justo (0)',
			'via.grauJustoComNota' => ({required Object grau}) => 'Justo (${grau})',
			'via.registreParaAvaliar' => 'Registra tu ascensión para valorar',
			'via.confirmamGrauPct' => ({required Object pct}) => '${pct}% confirman el grado',
			'via.sugeremGrauPct' => ({required Object pct, required Object sinal}) => '${pct}% sugieren ${sinal}',
			'via.linhaNumero' => ({required Object n}) => 'Línea #${n}',
			'via.verNoCroquiInterativo' => 'VER EN CROQUIS INTERACTIVO',
			'via.compartilharTooltip' => 'Compartir vía',
			'via.reportarAlertaTooltip' => 'Reportar alerta de seguridad',
			'via.alertaRegistradoToast' => '¡Alerta de seguridad registrada!',
			'via.comentarioAtualizadoToast' => '¡Comentario actualizado!',
			'via.comentarioExcluidoToast' => 'Comentario eliminado.',
			'via.ancoragemPrefixo' => ({required Object tipo}) => 'Descuelgue: ${tipo}',
			'via.enfiadasContagem' => ({required Object n}) => 'LARGOS (${n})',
			'via.protecoesAbrev' => ({required Object n}) => '${n} seg.',
			'via.movelPrefixo' => ({required Object equip}) => 'Móvil: ${equip}',
			'via.historicoConquista' => 'HISTORIA Y APERTURA',
			'via.conquistadores' => 'EQUIPADORES / APERTURISTAS',
			'via.abertura' => 'APERTURA',
			'via.manutencao' => 'MANTENIMIENTO',
			'via.apoieManutencaoPix' => ({required Object chave}) => 'Apoya el Reequipamiento (Pix: ${chave})',
			'via.pixManutencaoCopiadoToast' => '¡Clave Pix copiada al portapapeles!',
			'via.videosBetasContagem' => ({required Object n}) => 'VIDEOS Y BETAS (${n})',
			'via.betasComunidadeContagem' => ({required Object n}) => 'BETAS DE LA COMUNIDAD (${n})',
			'via.editarComentarioTooltip' => 'Editar comentario',
			'via.excluirComentarioTooltip' => 'Eliminar comentario',
			'via.editarComentarioTitulo' => 'Editar Comentario',
			'via.editarComentarioSubtitulo' => 'Actualiza tu nota o beta público en esta vía.',
			'via.excluirComentarioTitulo' => '¿Eliminar Comentario?',
			'via.excluirComentarioCorpo' => 'Tu comentario público se eliminará permanentemente de esta vía.',
			'via.projeto' => 'Proyecto',
			'via.mediaPrefixo' => ({required Object media}) => 'Media ${media}',
			'via.artificialLivre' => ({required Object art, required Object livre}) => 'Artificial ${art} (${livre} en libre)',
			'via.artificialPuro' => ({required Object art}) => 'Artificial ${art}',
			'via.guiaOficialConquistador' => 'Guía Oficial / Aperturista',
			'via.specExtensao' => 'LONGITUD',
			'via.specParede' => 'INCLINACIÓN',
			'via.specExposicao' => 'EXPOSICIÓN',
			'via.specEnfiadas' => 'LARGOS',
			'via.specComprimento' => 'RECORRIDO',
			'via.specMaiorEnfiada' => 'LARGO MAYOR',
			'via.specDuracao' => 'DURACIÓN',
			'via.specTipo' => 'TIPO',
			'via.specDistancia' => 'DISTANCIA',
			'via.specAltura' => 'ALTURA',
			'via.specProtecoes' => 'SEGUROS',
			'via.secaoDescricao' => 'Descripción',
			'via.secaoPecasMoveis' => 'Material Móvil',
			'via.secaoRackEquipamento' => 'Rack y Equipo',
			'via.secaoDescricaoAcesso' => 'Descripción de Acceso',
			'via.secaoDescricaoAncoragem' => 'Descripción del Descuelgue',
			'via.enfiadaNumero' => ({required Object n}) => 'Largo ${n}',
			'via.betaEmOrigem' => ({required Object origem}) => 'Beta en ${origem}',
			'via.assistirVideoBeta' => 'Ver Video Beta',
			'via.video' => 'Video',
			'via.consensoEmFormacao' => 'En formación',
			'via.minimoVotosConsenso' => ({required Object minimo, required Object atual}) => 'Mínimo de ${minimo} votos (${atual}/${minimo})',
			_ => null,
		};
	}
}
