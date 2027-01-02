///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import
// dart format off

part of 'strings.g.dart';

// Path: <root>
typedef TranslationsPtBr = Translations; // ignore: unused_element
class Translations with BaseTranslations<AppLocale, Translations> {
	/// Returns the current translations of the given [context].
	///
	/// Usage:
	/// final t = Translations.of(context);
	static Translations of(BuildContext context) => InheritedLocaleData.of<AppLocale, Translations>(context).translations;

	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	Translations({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.ptBr,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <pt-BR>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	/// Access flat map
	dynamic operator[](String key) => _meta.getTranslation(key);

	late final Translations _root = this; // ignore: unused_field

	Translations $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => Translations(meta: meta ?? this.$meta);

	// Translations
	late final Translations$alerta$pt_BR alerta = Translations$alerta$pt_BR.internal(_root);
	late final Translations$auth$pt_BR auth = Translations$auth$pt_BR.internal(_root);
	late final Translations$caderneta$pt_BR caderneta = Translations$caderneta$pt_BR.internal(_root);
	late final Translations$clima$pt_BR clima = Translations$clima$pt_BR.internal(_root);
	late final Translations$compartilhamento$pt_BR compartilhamento = Translations$compartilhamento$pt_BR.internal(_root);
	late final Translations$comum$pt_BR comum = Translations$comum$pt_BR.internal(_root);
	late final Translations$comunidade$pt_BR comunidade = Translations$comunidade$pt_BR.internal(_root);
	late final Translations$configuracoes$pt_BR configuracoes = Translations$configuracoes$pt_BR.internal(_root);
	late final Translations$explorar$pt_BR explorar = Translations$explorar$pt_BR.internal(_root);
	late final Translations$feedback$pt_BR feedback = Translations$feedback$pt_BR.internal(_root);
	late final Translations$home$pt_BR home = Translations$home$pt_BR.internal(_root);
	late final Translations$legal$pt_BR legal = Translations$legal$pt_BR.internal(_root);
	late final Translations$meus_croquis$pt_BR meus_croquis = Translations$meus_croquis$pt_BR.internal(_root);
	late final Translations$modalidades$pt_BR modalidades = Translations$modalidades$pt_BR.internal(_root);
	late final Translations$navegacao$pt_BR navegacao = Translations$navegacao$pt_BR.internal(_root);
	late final Translations$perfil$pt_BR perfil = Translations$perfil$pt_BR.internal(_root);
	late final Translations$pico$pt_BR pico = Translations$pico$pt_BR.internal(_root);
	late final Translations$sistema$pt_BR sistema = Translations$sistema$pt_BR.internal(_root);
	late final Translations$traducao_croqui$pt_BR traducao_croqui = Translations$traducao_croqui$pt_BR.internal(_root);
	late final Translations$via$pt_BR via = Translations$via$pt_BR.internal(_root);
}

// Path: alerta
class Translations$alerta$pt_BR {
	Translations$alerta$pt_BR.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt-BR: 'Alerta: {rotulo}'
	String prefixoSemantics({required Object rotulo}) => 'Alerta: ${rotulo}';

	/// pt-BR: 'Fauna'
	String get faunaTitulo => 'Fauna';

	/// pt-BR: 'Abelhas, marimbondos, cobras, aves em ninho ou outros animais na via.'
	String get faunaDesc => 'Abelhas, marimbondos, cobras, aves em ninho ou outros animais na via.';

	/// pt-BR: 'Rocha ou Agarra Instável'
	String get rochaInstavelTitulo => 'Rocha ou Agarra Instável';

	/// pt-BR: 'Bloco solto, laca perigosa ou agarra prestes a quebrar.'
	String get rochaInstavelDesc => 'Bloco solto, laca perigosa ou agarra prestes a quebrar.';

	/// pt-BR: 'Proteção Precária'
	String get protecaoPrecariaTitulo => 'Proteção Precária';

	/// pt-BR: 'Chapeleta solta, corrosão severa ou ancoragem danificada.'
	String get protecaoPrecariaDesc => 'Chapeleta solta, corrosão severa ou ancoragem danificada.';

	/// pt-BR: 'Exposição E4+'
	String get exposicaoTitulo => 'Exposição E4+';

	/// pt-BR: 'Lance exposto severo (E4+), risco de queda no chão ou proteção distante.'
	String get exposicaoDesc => 'Lance exposto severo (E4+), risco de queda no chão ou proteção distante.';

	/// pt-BR: 'CRIADO POR VOCÊ'
	String get criadoPorVoce => 'CRIADO POR VOCÊ';

	/// pt-BR: 'CONFIRMADO (+1)'
	String get confirmadoMaisUm => 'CONFIRMADO (+1)';

	/// pt-BR: 'Reportado por {autor} em {data} • {n}x confirmado'
	String reportadoPorEm({required Object autor, required Object data, required Object n}) => 'Reportado por ${autor} em ${data} • ${n}x confirmado';

	/// pt-BR: 'Entre na sua conta na aba Perfil para confirmar ou atualizar este alerta.'
	String get entreParaConfirmar => 'Entre na sua conta na aba Perfil para confirmar ou atualizar este alerta.';

	/// pt-BR: 'Ainda está lá?'
	String get aindaEstaLa => 'Ainda está lá?';

	/// pt-BR: 'Não, já resolveu'
	String get naoJaResolveu => 'Não, já resolveu';

	/// pt-BR: '✓ Reportado por você'
	String get reportadoPorVoceCheck => '✓ Reportado por você';

	/// pt-BR: '✓ Confirmado por você'
	String get confirmadoPorVoceCheck => '✓ Confirmado por você';

	/// pt-BR: 'Sim, ainda está lá'
	String get simAindaEstaLa => 'Sim, ainda está lá';

	/// pt-BR: 'Editar alerta'
	String get editarBtn => 'Editar alerta';

	/// pt-BR: 'Excluir alerta'
	String get excluirBtn => 'Excluir alerta';

	/// pt-BR: 'Alerta marcado como resolvido.'
	String get resolvidoToast => 'Alerta marcado como resolvido.';

	/// pt-BR: 'Alerta em {nome} marcado como resolvido.'
	String resolvidoNaViaToast({required Object nome}) => 'Alerta em ${nome} marcado como resolvido.';

	/// pt-BR: 'Alerta atualizado!'
	String get atualizadoToast => 'Alerta atualizado!';

	/// pt-BR: 'Não foi possível atualizar este alerta.'
	String get falhaAtualizarToast => 'Não foi possível atualizar este alerta.';

	/// pt-BR: 'Alerta excluído.'
	String get excluidoToast => 'Alerta excluído.';

	/// pt-BR: 'Editar Alerta na Via'
	String get editarModalTitulo => 'Editar Alerta na Via';

	/// pt-BR: 'Reportar Alerta na Via'
	String get reportarModalTitulo => 'Reportar Alerta na Via';

	/// pt-BR: 'Atualize a categoria ou o detalhe deste alerta de segurança.'
	String get editarModalSub => 'Atualize a categoria ou o detalhe deste alerta de segurança.';

	/// pt-BR: 'Avise outros escaladores sobre riscos imediatos nesta linha.'
	String get reportarModalSub => 'Avise outros escaladores sobre riscos imediatos nesta linha.';

	/// pt-BR: 'Detalhe rápido (opcional)'
	String get detalheLabel => 'Detalhe rápido (opcional)';

	/// pt-BR: 'Ex.: Colmeia próxima à 3ª costura'
	String get detalheHint => 'Ex.: Colmeia próxima à 3ª costura';

	/// pt-BR: 'Enviar Alerta'
	String get enviarBtn => 'Enviar Alerta';

	/// pt-BR: 'Excluir Alerta?'
	String get excluirModalTitulo => 'Excluir Alerta?';

	/// pt-BR: 'Este alerta de segurança será removido permanentemente da via.'
	String get excluirModalCorpo => 'Este alerta de segurança será removido permanentemente da via.';

	/// pt-BR: 'Resolvido'
	String get resolvidoStatus => 'Resolvido';

	/// pt-BR: 'Marcar resolvido'
	String get marcarResolvido => 'Marcar resolvido';

	/// pt-BR: '(one) {Ativo • 1 confirmação} (other) {Ativo • {n} confirmações}'
	String ativoConfirmacoes({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: 'Ativo • 1 confirmação',
		other: 'Ativo • ${n} confirmações',
	);
}

// Path: auth
class Translations$auth$pt_BR {
	Translations$auth$pt_BR.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt-BR: 'Entrar na sua conta'
	String get entrarTitulo => 'Entrar na sua conta';

	/// pt-BR: 'Entre sem senha usando sua conta social ou um código de 6 dígitos enviado por e-mail para sincronizar sua caderneta.'
	String get entrarSubtitulo => 'Entre sem senha usando sua conta social ou um código de 6 dígitos enviado por e-mail para sincronizar sua caderneta.';

	/// pt-BR: 'Continuar com o Google'
	String get continuarGoogle => 'Continuar com o Google';

	/// pt-BR: 'Continuar com a Apple'
	String get continuarApple => 'Continuar com a Apple';

	/// pt-BR: 'Continuar com e-mail'
	String get continuarEmail => 'Continuar com e-mail';

	/// pt-BR: 'Outras opções de entrada'
	String get voltarOpcoesLogin => 'Outras opções de entrada';

	/// pt-BR: 'E-mail'
	String get emailLabel => 'E-mail';

	/// pt-BR: 'Aguarde {s}s'
	String aguardeSegundos({required Object s}) => 'Aguarde ${s}s';

	/// pt-BR: 'Receber código por e-mail'
	String get receberCodigoEmail => 'Receber código por e-mail';

	/// pt-BR: 'Código de acesso'
	String get codigo6DigitosLabel => 'Código de acesso';

	/// pt-BR: 'Confirmar código'
	String get confirmarCodigo => 'Confirmar código';

	/// pt-BR: 'Reenviar código ({s}s)'
	String reenviarComSegundos({required Object s}) => 'Reenviar código (${s}s)';

	/// pt-BR: 'Reenviar código'
	String get reenviarCodigo => 'Reenviar código';

	/// pt-BR: 'Usar outro e-mail'
	String get usarOutroEmail => 'Usar outro e-mail';

	/// pt-BR: 'Limite temporário atingido. Aguarde {s}s para solicitar outro código.'
	String limiteTemporario({required Object s}) => 'Limite temporário atingido. Aguarde ${s}s para solicitar outro código.';

	/// pt-BR: 'Enviamos um código de acesso para {email}. Verifique sua caixa de entrada e spam.'
	String codigoEnviadoPara({required Object email}) => 'Enviamos um código de acesso para ${email}. Verifique sua caixa de entrada e spam.';

	/// pt-BR: 'Não foi possível enviar o código de acesso. Tente novamente.'
	String get erroEnviarCodigo => 'Não foi possível enviar o código de acesso. Tente novamente.';

	/// pt-BR: 'Não foi possível validar o código de acesso. Tente novamente.'
	String get erroValidarCodigo => 'Não foi possível validar o código de acesso. Tente novamente.';

	/// pt-BR: 'Não foi possível entrar com o Google. Tente novamente.'
	String get erroGoogle => 'Não foi possível entrar com o Google. Tente novamente.';

	/// pt-BR: 'Nenhuma conta Google encontrada neste aparelho. Adicione uma conta Google nas configurações do dispositivo ou entre com código por e-mail.'
	String get semContaGoogleDispositivo => 'Nenhuma conta Google encontrada neste aparelho. Adicione uma conta Google nas configurações do dispositivo ou entre com código por e-mail.';

	/// pt-BR: 'Não foi possível entrar com a Apple. Tente novamente.'
	String get erroApple => 'Não foi possível entrar com a Apple. Tente novamente.';

	/// pt-BR: 'Sem conexão com a internet. Verifique o sinal e tente novamente.'
	String get semConexao => 'Sem conexão com a internet. Verifique o sinal e tente novamente.';

	/// pt-BR: 'Chave de acesso do servidor inválida. Tente novamente.'
	String get srvChaveInvalida => 'Chave de acesso do servidor inválida. Tente novamente.';

	/// pt-BR: 'O código de acesso expirou ou é inválido.'
	String get srvCodigoExpirado => 'O código de acesso expirou ou é inválido.';

	/// pt-BR: 'Informe um endereço de e-mail válido.'
	String get srvEmailInvalido => 'Informe um endereço de e-mail válido.';

	/// pt-BR: 'Provedor de autenticação não está habilitado no servidor.'
	String get srvProvedorDesabilitado => 'Provedor de autenticação não está habilitado no servidor.';

	/// pt-BR: 'Não foi possível validar a credencial nativa no servidor.'
	String get srvCredencialInvalida => 'Não foi possível validar a credencial nativa no servidor.';

	/// pt-BR: 'Limite de envio de códigos atingido. Aguarde alguns instantes e tente novamente.'
	String get srvLimiteEnvio => 'Limite de envio de códigos atingido. Aguarde alguns instantes e tente novamente.';

	/// pt-BR: 'Sua sessão expirou. Faça login novamente.'
	String get srvSessaoExpirada => 'Sua sessão expirou. Faça login novamente.';

	/// pt-BR: 'Esta conta foi suspensa ou desativada.'
	String get srvContaSuspensa => 'Esta conta foi suspensa ou desativada.';

	/// pt-BR: 'Autenticação cancelada pelo escalador.'
	String get srvCancelado => 'Autenticação cancelada pelo escalador.';

	/// pt-BR: 'Informe o código numérico de 6 a 8 dígitos enviado por e-mail.'
	String get validacaoCodigo6Digitos => 'Informe o código numérico de 6 a 8 dígitos enviado por e-mail.';

	/// pt-BR: 'Serviço de autenticação indisponível no momento.'
	String get servicoIndisponivel => 'Serviço de autenticação indisponível no momento.';

	/// pt-BR: '(one) {Por motivos de segurança, você só pode solicitar um novo código após 1 segundo.} (other) {Por motivos de segurança, você só pode solicitar um novo código após {n} segundos.}'
	String srvCooldownApos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: 'Por motivos de segurança, você só pode solicitar um novo código após 1 segundo.',
		other: 'Por motivos de segurança, você só pode solicitar um novo código após ${n} segundos.',
	);

	/// pt-BR: '(one) {Por motivos de segurança, você só pode solicitar um novo código a cada 1 segundo.} (other) {Por motivos de segurança, você só pode solicitar um novo código a cada {n} segundos.}'
	String srvCooldownCada({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: 'Por motivos de segurança, você só pode solicitar um novo código a cada 1 segundo.',
		other: 'Por motivos de segurança, você só pode solicitar um novo código a cada ${n} segundos.',
	);
}

// Path: caderneta
class Translations$caderneta$pt_BR {
	Translations$caderneta$pt_BR.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt-BR: 'FONTES E VALIDAÇÃO DO CLIMA'
	String get estatClimaTituloPagina => 'FONTES E VALIDAÇÃO DO CLIMA';

	/// pt-BR: 'A precisão da camada de clima e fogo está em validação contra estações meteorológicas (INMET) e pluviômetros (CEMADEN). Só publicaremos um índice de acerto quando ele puder ser reproduzido a partir dos dados.'
	String get estatClimaSubtituloHeroi => 'A precisão da camada de clima e fogo está em validação contra estações meteorológicas (INMET) e pluviômetros (CEMADEN). Só publicaremos um índice de acerto quando ele puder ser reproduzido a partir dos dados.';

	/// pt-BR: 'FONTES ESPECÍFICAS UTILIZADAS'
	String get estatClimaSecaoFontesTitulo => 'FONTES ESPECÍFICAS UTILIZADAS';

	/// pt-BR: '4 FONTES METEOROLÓGICAS, PLUVIÔMETROS, RADAR E FOGO'
	String get estatClimaGrupoFontesMeteo => '4 FONTES METEOROLÓGICAS, PLUVIÔMETROS, RADAR E FOGO';

	/// pt-BR: '3 RECURSOS PÚBLICOS DE MISSÕES DA NASA'
	String get estatClimaGrupoFontesNasa => '3 RECURSOS PÚBLICOS DE MISSÕES DA NASA';

	/// pt-BR: 'Mosaico prioritário de radares Doppler terrestres (z=7, ~1,1 km/px) e máscara oficial de alcance para células convectivas reais.'
	String get estatClimaFonteRainViewerDesc => 'Mosaico prioritário de radares Doppler terrestres (z=7, ~1,1 km/px) e máscara oficial de alcance para células convectivas reais.';

	/// pt-BR: 'Rede nacional de pluviômetros automáticos de báscula em solo com leituras físicas a cada 10 minutos, cobrindo inclusive chuva rasa sob o feixe do radar.'
	String get estatClimaFonteCemadenDesc => 'Rede nacional de pluviômetros automáticos de báscula em solo com leituras físicas a cada 10 minutos, cobrindo inclusive chuva rasa sob o feixe do radar.';

	/// pt-BR: 'Programa BDQueimadas do INPE para monitoramento diário de focos de calor nos biomas brasileiros.'
	String get estatClimaFonteInpeDesc => 'Programa BDQueimadas do INPE para monitoramento diário de focos de calor nos biomas brasileiros.';

	/// pt-BR: 'Sensores termais orbitais VIIRS (375 m) e MODIS (1 km) das missões Suomi NPP, NOAA-20 e Aqua/Terra.'
	String get estatClimaFonteFirmsDesc => 'Sensores termais orbitais VIIRS (375 m) e MODIS (1 km) das missões Suomi NPP, NOAA-20 e Aqua/Terra.';

	/// pt-BR: 'Shuttle Radar Topography Mission (30 m pré-processado offline + Supabase) para altimetria real, sombreamento e curvas de nível.'
	String get estatClimaFonteSrtmDesc => 'Shuttle Radar Topography Mission (30 m pré-processado offline + Supabase) para altimetria real, sombreamento e curvas de nível.';

	/// pt-BR: 'Mosaico orbital terrestre Next Generation da NASA empregado na textura satelital do globo.'
	String get estatClimaFonteBlueMarbleDesc => 'Mosaico orbital terrestre Next Generation da NASA empregado na textura satelital do globo.';

	/// pt-BR: 'Microclimas de parede, infiltração em fissuras, orientação solar e vento local alteram a secagem real da rocha. Sempre avalie as condições presencialmente.'
	String get estatClimaAvisoFinal => 'Microclimas de parede, infiltração em fissuras, orientação solar e vento local alteram a secagem real da rocha. Sempre avalie as condições presencialmente.';

	/// pt-BR: 'MINHA CADERNETA'
	String get tituloPagina => 'MINHA CADERNETA';

	/// pt-BR: 'Ascensão atualizada na caderneta!'
	String get ascensaoAtualizadaToast => 'Ascensão atualizada na caderneta!';

	/// pt-BR: 'Via não disponível offline no momento.'
	String get viaIndisponivelOffline => 'Via não disponível offline no momento.';

	/// pt-BR: 'Total de Cadenas'
	String get totalCadenas => 'Total de Cadenas';

	/// pt-BR: 'Taxa À Vista/Flash'
	String get taxaAVistaFlash => 'Taxa À Vista/Flash';

	/// pt-BR: 'Maior Grau (Vias)'
	String get maiorGrauVias => 'Maior Grau (Vias)';

	/// pt-BR: 'Maior Grau (Boulders)'
	String get maiorGrauBoulders => 'Maior Grau (Boulders)';

	/// pt-BR: 'Pirâmide de Graduação'
	String get piramideTitulo => 'Pirâmide de Graduação';

	/// pt-BR: 'Nenhuma ascensão registrada nesta modalidade.'
	String get nenhumaAscensaoModalidade => 'Nenhuma ascensão registrada nesta modalidade.';

	/// pt-BR: 'Histórico de Ascensões ({n})'
	String historicoContagem({required Object n}) => 'Histórico de Ascensões (${n})';

	/// pt-BR: 'Meus Alertas na Rocha ({n})'
	String meusAlertasContagem({required Object n}) => 'Meus Alertas na Rocha (${n})';

	/// pt-BR: 'Nenhuma ascensão registrada ainda'
	String get nenhumaAscensaoAinda => 'Nenhuma ascensão registrada ainda';

	/// pt-BR: 'Suas cadenas salvas nas páginas das vias aparecerão aqui.'
	String get nenhumaAscensaoSub => 'Suas cadenas salvas nas páginas das vias aparecerão aqui.';

	/// pt-BR: 'Editar ascensão'
	String get editarAscensaoTooltip => 'Editar ascensão';

	/// pt-BR: 'Excluir ascensão'
	String get excluirAscensaoTooltip => 'Excluir ascensão';

	/// pt-BR: 'Excluir Ascensão?'
	String get excluirAscensaoTitulo => 'Excluir Ascensão?';

	/// pt-BR: 'Esta ação removerá este registro esportivo permanentemente da sua caderneta.'
	String get excluirAscensaoCorpo => 'Esta ação removerá este registro esportivo permanentemente da sua caderneta.';

	/// pt-BR: 'Estilo Esportivo'
	String get estiloEsportivoLabel => 'Estilo Esportivo';

	/// pt-BR: 'Tentativas / Pegas'
	String get tentativasPegasLabel => 'Tentativas / Pegas';

	/// pt-BR: 'Data da Ascensão'
	String get dataAscensaoLabel => 'Data da Ascensão';

	/// pt-BR: 'Notas Privadas (Crux / Métodos)'
	String get notasPrivadasLabel => 'Notas Privadas (Crux / Métodos)';

	/// pt-BR: 'Ex: Crux no 3º grampo com calcanhar esquerdo, levar costura longa...'
	String get notasPrivadasHint => 'Ex: Crux no 3º grampo com calcanhar esquerdo, levar costura longa...';

	/// pt-BR: 'Cadena salva na caderneta!'
	String get cadenaSalvaToast => 'Cadena salva na caderneta!';

	/// pt-BR: 'Tentativa salva na caderneta!'
	String get tentativaSalvaToast => 'Tentativa salva na caderneta!';

	/// pt-BR: 'CONTRIBUIÇÃO PÚBLICA'
	String get contribuicaoPublica => 'CONTRIBUIÇÃO PÚBLICA';

	/// pt-BR: 'Percepção do grau técnico da linha:'
	String get percepcaoGrau => 'Percepção do grau técnico da linha:';

	/// pt-BR: 'Beta da Comunidade (opcional)'
	String get betaOpcionalLabel => 'Beta da Comunidade (opcional)';

	/// pt-BR: 'Ex.: Costura 3 longa; boa leitura pela esquerda no crux.'
	String get betaOpcionalHint => 'Ex.: Costura 3 longa; boa leitura pela esquerda no crux.';

	/// pt-BR: 'Conecte sua conta na aba Perfil para enviar votos e dicas públicas ao guia comunitário.'
	String get conecteParaContribuir => 'Conecte sua conta na aba Perfil para enviar votos e dicas públicas ao guia comunitário.';

	/// pt-BR: 'Editar Ascensão'
	String get editarModalTitulo => 'Editar Ascensão';

	/// pt-BR: 'Registrar Ascensão'
	String get registrarModalTitulo => 'Registrar Ascensão';

	/// pt-BR: 'Salvar Cadena & Contribuir'
	String get salvarEContribuir => 'Salvar Cadena & Contribuir';

	/// pt-BR: 'Salvar na Caderneta'
	String get salvarNaCaderneta => 'Salvar na Caderneta';

	/// pt-BR: 'Encadenada em {data} ({estilo})'
	String encadenadaEm({required Object data, required Object estilo}) => 'Encadenada em ${data} (${estilo})';

	/// pt-BR: 'Tentativa em {data}'
	String tentativaEm({required Object data}) => 'Tentativa em ${data}';

	/// pt-BR: 'Nova Ascensão / Tentativa'
	String get novaAscensaoBtn => 'Nova Ascensão / Tentativa';

	/// pt-BR: 'Registrar Cadena / Tentativa'
	String get registrarCadenaBtn => 'Registrar Cadena / Tentativa';

	/// pt-BR: 'Ver na caderneta'
	String get verNaCaderneta => 'Ver na caderneta';

	/// pt-BR: 'Registre uma cadena (À Vista, Flash ou Trabalhado) para votar na dificuldade da via.'
	String get votoGrauSomenteCadena => 'Registre uma cadena (À Vista, Flash ou Trabalhado) para votar na dificuldade da via.';
}

// Path: clima
class Translations$clima$pt_BR {
	Translations$clima$pt_BR.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt-BR: 'Seco'
	String get seco => 'Seco';

	/// pt-BR: 'Possivelmente úmido'
	String get possivelmenteUmido => 'Possivelmente úmido';

	/// pt-BR: 'Provavelmente seco · Sem chuva próxima (4 dias)'
	String get rochaSecaSemChuva => 'Provavelmente seco · Sem chuva próxima (4 dias)';

	/// pt-BR: 'chuva próxima hoje ({data})'
	String chuvaProximaHoje({required Object data}) => 'chuva próxima hoje (${data})';

	/// pt-BR: 'Janela conservadora de 4 dias reiniciada a cada chuva na região. Confira a rocha no local.'
	String get notaJanelaQuatroDias => 'Janela conservadora de 4 dias reiniciada a cada chuva na região. Confira a rocha no local.';

	/// pt-BR: 'Baseado em pluviômetro e radar — infiltrações locais podem variar.'
	String get notaEstimativaSatelite => 'Baseado em pluviômetro e radar — infiltrações locais podem variar.';

	/// pt-BR: 'Sem medição'
	String get semMedicao => 'Sem medição';

	/// pt-BR: 'Nenhum pluviômetro ou radar mediu chuva neste pico. Confira a rocha no local.'
	String get notaSemMedicao => 'Nenhum pluviômetro ou radar mediu chuva neste pico. Confira a rocha no local.';

	/// pt-BR: 'Chuva medida nos últimos 14 dias'
	String get historicoTitulo => 'Chuva medida nos últimos 14 dias';

	/// pt-BR: '{mm} mm em {medidos} de {dias} dias medidos'
	String historicoTotal({required Object mm, required Object medidos, required Object dias}) => '${mm} mm em ${medidos} de ${dias} dias medidos';

	/// pt-BR: 'Maior dia: {mm} mm ({data})'
	String historicoMaiorDia({required Object mm, required Object data}) => 'Maior dia: ${mm} mm (${data})';

	/// pt-BR: 'Pluviômetro CEMADEN • {estacao} • {km} km'
	String historicoFonte({required Object estacao, required Object km}) => 'Pluviômetro CEMADEN • ${estacao} • ${km} km';

	/// pt-BR: 'Sem pluviômetro próximo — histórico indisponível para este pico'
	String get historicoSemPluviometro => 'Sem pluviômetro próximo — histórico indisponível para este pico';

	/// pt-BR: 'Histórico em formação desde {data}'
	String historicoEmFormacao({required Object data}) => 'Histórico em formação desde ${data}';

	/// pt-BR: 'O histórico de chuva medida ainda não está disponível para este pico.'
	String get historicoAindaIndisponivel => 'O histórico de chuva medida ainda não está disponível para este pico.';

	/// pt-BR: 'Atualizado em {data}'
	String historicoAtualizadoEm({required Object data}) => 'Atualizado em ${data}';

	/// pt-BR: 'Dias hachurados: sem medição'
	String get historicoDiaSemMedicao => 'Dias hachurados: sem medição';

	/// pt-BR: 'Últimas 24 h: {mm} mm'
	String chuva24h({required Object mm}) => 'Últimas 24 h: ${mm} mm';

	/// pt-BR: '{mm} mm medidos em 14 dias'
	String historicoResumoCompacto({required Object mm}) => '${mm} mm medidos em 14 dias';

	/// pt-BR: 'Chuva fraca'
	String get chuvaFraca => 'Chuva fraca';

	/// pt-BR: 'Chuva moderada'
	String get chuvaModerada => 'Chuva moderada';

	/// pt-BR: 'Chuva forte'
	String get chuvaForte => 'Chuva forte';

	/// pt-BR: 'Tempestade severa'
	String get tempestadeSevera => 'Tempestade severa';

	/// pt-BR: 'Foco térmico isolado'
	String get focoIsolado => 'Foco térmico isolado';

	/// pt-BR: 'Foco de queimada'
	String get focoQueimada => 'Foco de queimada';

	/// pt-BR: 'Incêndio ativo'
	String get incendioAtivo => 'Incêndio ativo';

	/// pt-BR: 'Incêndio severo'
	String get incendioSevero => 'Incêndio severo';

	/// pt-BR: '(one) {1 dia} (other) {{n} dias}'
	String contagemDias({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: '1 dia',
		other: '${n} dias',
	);

	/// pt-BR: '(one) {chuva próxima há 1 dia ({data})} (other) {chuva próxima há {n} dias ({data})}'
	String chuvaProximaDias({required num n, required Object data}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: 'chuva próxima há 1 dia (${data})',
		other: 'chuva próxima há ${n} dias (${data})',
	);
}

// Path: compartilhamento
class Translations$compartilhamento$pt_BR {
	Translations$compartilhamento$pt_BR.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt-BR: 'Confira o croqui de {pico}{loc} no Aresta: {url}'
	String confiraPico({required Object pico, required Object loc, required Object url}) => 'Confira o croqui de ${pico}${loc} no Aresta:\n${url}';

	/// pt-BR: 'Confira {grupo}, em {pico}, no Aresta: {url}'
	String confiraGrupo({required Object grupo, required Object pico, required Object url}) => 'Confira ${grupo}, em ${pico}, no Aresta:\n${url}';

	/// pt-BR: 'Confira {setor}, em {pico}, no Aresta: {url}'
	String confiraSetor({required Object setor, required Object pico, required Object url}) => 'Confira ${setor}, em ${pico}, no Aresta:\n${url}';

	/// pt-BR: 'Confira {via}{grau}{setor}, em {pico}, no Aresta: {url}'
	String confiraEscalada({required Object via, required Object grau, required Object setor, required Object pico, required Object url}) => 'Confira ${via}${grau}${setor}, em ${pico}, no Aresta:\n${url}';

	/// pt-BR: 'Compartilhar'
	String get modalTitulo => 'Compartilhar';

	/// pt-BR: 'Escolha entre card visual para Stories ou link clicável'
	String get modalSubtitulo => 'Escolha entre card visual para Stories ou link clicável';

	/// pt-BR: 'Compartilhar Imagem (Stories)'
	String get btnImagemStories => 'Compartilhar Imagem (Stories)';

	/// pt-BR: 'Compartilhar Link (WhatsApp)'
	String get btnLinkRapido => 'Compartilhar Link (WhatsApp)';

	/// pt-BR: 'Link copiado! Cole na figurinha de Link nos Stories se quiser.'
	String get linkCopiadoParaStoriesToast => 'Link copiado! Cole na figurinha de Link nos Stories se quiser.';

	/// pt-BR: 'Compartilhar'
	String get acaoToastCaderneta => 'Compartilhar';

	/// pt-BR: 'Compartilhar conquista'
	String get seloAscensaoTooltip => 'Compartilhar conquista';

	/// pt-BR: 'PICO DE ESCALADA'
	String get cardTipoPico => 'PICO DE ESCALADA';

	/// pt-BR: 'GRUPO DE SETORES'
	String get cardTipoGrupo => 'GRUPO DE SETORES';

	/// pt-BR: 'SETOR DE ESCALADA'
	String get cardTipoSetor => 'SETOR DE ESCALADA';

	/// pt-BR: 'Graus {faixa}'
	String cardFaixaGraus({required Object faixa}) => 'Graus ${faixa}';

	/// pt-BR: '(one) {1 setor} (other) {{n} setores}'
	String cardContagemSetores({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: '1 setor',
		other: '${n} setores',
	);

	/// pt-BR: '(one) {1 escalada} (other) {{n} escaladas}'
	String cardContagemEscaladas({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: '1 escalada',
		other: '${n} escaladas',
	);
}

// Path: comum
class Translations$comum$pt_BR {
	Translations$comum$pt_BR.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt-BR: 'IDIOMA DO APLICATIVO'
	String get seletorIdiomaTitulo => 'IDIOMA DO APLICATIVO';

	/// pt-BR: 'Escolha o idioma exibido em todas as telas do Aresta Climb.'
	String get seletorIdiomaSubtitulo => 'Escolha o idioma exibido em todas as telas do Aresta Climb.';

	/// pt-BR: 'Alternar idioma do aplicativo'
	String get seletorIdiomaTooltip => 'Alternar idioma do aplicativo';

	/// pt-BR: 'Voltar'
	String get voltar => 'Voltar';

	/// pt-BR: 'Segure para ir ao início'
	String get segureParaInicio => 'Segure para ir ao início';

	/// pt-BR: 'Fechar'
	String get fechar => 'Fechar';

	/// pt-BR: 'Cancelar'
	String get cancelar => 'Cancelar';

	/// pt-BR: 'CANCELAR'
	String get cancelarCaixaAlta => 'CANCELAR';

	/// pt-BR: 'Salvar'
	String get salvar => 'Salvar';

	/// pt-BR: 'Salvar Alterações'
	String get salvarAlteracoes => 'Salvar Alterações';

	/// pt-BR: 'Excluir'
	String get excluir => 'Excluir';

	/// pt-BR: 'EXCLUIR'
	String get excluirCaixaAlta => 'EXCLUIR';

	/// pt-BR: 'ENTENDI'
	String get entendi => 'ENTENDI';

	/// pt-BR: 'Tentar novamente'
	String get tentarNovamente => 'Tentar novamente';

	/// pt-BR: 'Desfazer'
	String get desfazer => 'Desfazer';

	/// pt-BR: 'Limpar'
	String get limpar => 'Limpar';

	/// pt-BR: 'Aplicar'
	String get aplicar => 'Aplicar';

	/// pt-BR: 'Sem Nome'
	String get semNome => 'Sem Nome';

	/// pt-BR: 'SEM NOME'
	String get semNomeCaixaAlta => 'SEM NOME';

	/// pt-BR: 'LOCAL DESCONHECIDO'
	String get localDesconhecido => 'LOCAL DESCONHECIDO';

	/// pt-BR: 'Pico'
	String get pico => 'Pico';

	/// pt-BR: 'Setor'
	String get setor => 'Setor';

	/// pt-BR: 'Grupo'
	String get grupo => 'Grupo';

	/// pt-BR: 'Offline'
	String get offline => 'Offline';

	/// pt-BR: 'Salvo offline'
	String get salvoOffline => 'Salvo offline';

	/// pt-BR: 'SALVO OFFLINE'
	String get salvoOfflineCaixaAlta => 'SALVO OFFLINE';

	/// pt-BR: 'Catálogo'
	String get catalogo => 'Catálogo';

	/// pt-BR: 'Abrindo {titulo}...'
	String abrindo({required Object titulo}) => 'Abrindo ${titulo}...';

	/// pt-BR: 'Baixando {nome}...'
	String baixando({required Object nome}) => 'Baixando ${nome}...';

	/// pt-BR: '{nome} baixado'
	String baixadoSucesso({required Object nome}) => '${nome} baixado';

	/// pt-BR: '{nome} salvo offline!'
	String salvoOfflineToast({required Object nome}) => '${nome} salvo offline!';

	/// pt-BR: 'Falha ao baixar {nome}'
	String falhaBaixar({required Object nome}) => 'Falha ao baixar ${nome}';

	/// pt-BR: 'Sem conexão com a internet.'
	String get semConexao => 'Sem conexão com a internet.';

	/// pt-BR: 'Erro ao abrir o link.'
	String get erroAbrirLink => 'Erro ao abrir o link.';

	/// pt-BR: 'Link copiado!'
	String get linkCopiado => 'Link copiado!';

	/// pt-BR: 'ABRIR LINK'
	String get abrirLink => 'ABRIR LINK';

	/// pt-BR: 'ACESSAR '
	String get acessar => 'ACESSAR ';

	/// pt-BR: 'Verificando atualizações...'
	String get verificandoAtualizacoes => 'Verificando atualizações...';

	/// pt-BR: 'Erro ao verificar atualizações. Tente novamente mais tarde.'
	String get erroVerificarAtualizacoes => 'Erro ao verificar atualizações. Tente novamente mais tarde.';

	/// pt-BR: 'Concluído com falhas: {falhas}'
	String concluidoComFalhas({required Object falhas}) => 'Concluído com falhas: ${falhas}';

	/// pt-BR: 'Catálogo atualizado com sucesso!'
	String get catalogoAtualizadoSucesso => 'Catálogo atualizado com sucesso!';

	/// pt-BR: 'Catálogo já está atualizado.'
	String get catalogoJaAtualizado => 'Catálogo já está atualizado.';

	/// pt-BR: 'Nenhum croqui precisava ser atualizado.'
	String get nenhumCroquiPrecisavaAtualizar => 'Nenhum croqui precisava ser atualizado.';

	/// pt-BR: 'Croquis foram atualizados!'
	String get croquisAtualizados => 'Croquis foram atualizados!';

	/// pt-BR: 'Sincronizando com o serving...'
	String get sincronizandoServing => 'Sincronizando com o serving...';

	/// pt-BR: 'Sem conexão com o serving.'
	String get semConexaoServing => 'Sem conexão com o serving.';

	/// pt-BR: 'Erro ao sincronizar com o serving. Tente novamente mais tarde.'
	String get erroSincronizarServing => 'Erro ao sincronizar com o serving. Tente novamente mais tarde.';

	/// pt-BR: 'Sincronizado com falhas em: {falhas}'
	String sincronizadoComFalhas({required Object falhas}) => 'Sincronizado com falhas em: ${falhas}';

	/// pt-BR: 'Catálogo atualizado com o serving!'
	String get catalogoAtualizadoServing => 'Catálogo atualizado com o serving!';

	/// pt-BR: 'Catálogo já está na versão mais recente do serving.'
	String get catalogoJaRecenteServing => 'Catálogo já está na versão mais recente do serving.';

	/// pt-BR: 'Sua versão do Aresta está desatualizada. Atualize para continuar baixando croquis.'
	String get versaoDesatualizadaToast => 'Sua versão do Aresta está desatualizada. Atualize para continuar baixando croquis.';

	/// pt-BR: 'O guia de {nome} foi atualizado!'
	String guiaAtualizadoToast({required Object nome}) => 'O guia de ${nome} foi atualizado!';

	/// pt-BR: 'Erro ao sincronizar os dados. Tente novamente mais tarde.'
	String get erroSincronizarDadosToast => 'Erro ao sincronizar os dados. Tente novamente mais tarde.';

	/// pt-BR: 'Seus croquis baixados foram atualizados!'
	String get croquisBaixadosAtualizadosToast => 'Seus croquis baixados foram atualizados!';

	/// pt-BR: 'atualizado agora'
	String get atualizadoAgora => 'atualizado agora';

	/// pt-BR: 'Enviar Feedback/Bug'
	String get enviarFeedbackTooltip => 'Enviar Feedback/Bug';

	/// pt-BR: 'Envio de feedback indisponível neste ambiente de desenvolvimento.'
	String get feedbackIndisponivelDev => 'Envio de feedback indisponível neste ambiente de desenvolvimento.';

	/// pt-BR: 'Sincronizar com serving'
	String get sincronizarServingTooltip => 'Sincronizar com serving';

	/// pt-BR: 'Buscar picos para escalar...'
	String get buscarPicosHint => 'Buscar picos para escalar...';

	/// pt-BR: 'Mapa Geral'
	String get mapaGeral => 'Mapa Geral';

	/// pt-BR: 'FECHAR'
	String get fecharCaixaAlta => 'FECHAR';

	/// pt-BR: 'Baixando... {pct}%'
	String notifBaixandoPct({required Object pct}) => 'Baixando... ${pct}%';

	/// pt-BR: '✓ Croqui salvo para uso offline.'
	String get notifCroquiSalvoOffline => '✓ Croqui salvo para uso offline.';

	/// pt-BR: 'Falha ao baixar croqui. Verifique sua conexão.'
	String get notifFalhaBaixarCroqui => 'Falha ao baixar croqui. Verifique sua conexão.';

	/// pt-BR: '(one) {Aplicar (1 resultado)} (other) {Aplicar ({n} resultados)}'
	String aplicarResultados({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: 'Aplicar (1 resultado)',
		other: 'Aplicar (${n} resultados)',
	);

	/// pt-BR: '(one) {atualizado há 1 ano} (other) {atualizado há {n} anos}'
	String atualizadoHaAnos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: 'atualizado há 1 ano',
		other: 'atualizado há ${n} anos',
	);

	/// pt-BR: '(one) {atualizado há 1 mês} (other) {atualizado há {n} meses}'
	String atualizadoHaMeses({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: 'atualizado há 1 mês',
		other: 'atualizado há ${n} meses',
	);

	/// pt-BR: '(one) {atualizado há 1 dia} (other) {atualizado há {n} dias}'
	String atualizadoHaDias({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: 'atualizado há 1 dia',
		other: 'atualizado há ${n} dias',
	);

	/// pt-BR: '(one) {atualizado há 1 hora} (other) {atualizado há {n} horas}'
	String atualizadoHaHoras({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: 'atualizado há 1 hora',
		other: 'atualizado há ${n} horas',
	);

	/// pt-BR: '(one) {atualizado há 1 minuto} (other) {atualizado há {n} minutos}'
	String atualizadoHaMinutos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: 'atualizado há 1 minuto',
		other: 'atualizado há ${n} minutos',
	);
}

// Path: comunidade
class Translations$comunidade$pt_BR {
	Translations$comunidade$pt_BR.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt-BR: 'SOBRE O TIME'
	String get sobreTimeTitulo => 'SOBRE O TIME';

	/// pt-BR: 'Conheça os desenvolvedores e colaboradores do projeto Aresta.'
	String get sobreTimeSub => 'Conheça os desenvolvedores e colaboradores do projeto Aresta.';

	/// pt-BR: 'GRUPO DO WHATSAPP'
	String get whatsappTitulo => 'GRUPO DO WHATSAPP';

	/// pt-BR: 'Participe para tirar dúvidas, dar ideias e receber avisos do Aresta.'
	String get whatsappSub => 'Participe para tirar dúvidas, dar ideias e receber avisos do Aresta.';

	/// pt-BR: 'INSTAGRAM OFICIAL'
	String get instagramTitulo => 'INSTAGRAM OFICIAL';

	/// pt-BR: 'Acompanhe as últimas novidades, atualizações e bastidores do aplicativo.'
	String get instagramSub => 'Acompanhe as últimas novidades, atualizações e bastidores do aplicativo.';

	/// pt-BR: 'LINKEDIN DO PROJETO'
	String get linkedinTitulo => 'LINKEDIN DO PROJETO';

	/// pt-BR: 'Acompanhe novidades, nosso crescimento e o lado corporativo do Aresta.'
	String get linkedinSub => 'Acompanhe novidades, nosso crescimento e o lado corporativo do Aresta.';

	/// pt-BR: 'GITHUB DO ARESTA'
	String get githubTitulo => 'GITHUB DO ARESTA';

	/// pt-BR: 'Acesse o perfil com os repositórios do github.'
	String get githubSub => 'Acesse o perfil com os repositórios do github.';

	/// pt-BR: 'Termos de Uso e Privacidade'
	String get termosTitulo => 'Termos de Uso e Privacidade';

	/// pt-BR: 'Controle voluntário de riscos e diretrizes de privacidade offline.'
	String get termosSub => 'Controle voluntário de riscos e diretrizes de privacidade offline.';

	/// pt-BR: 'Aresta Climb v{versao} • Beta Aberto'
	String rodapeVersao({required Object versao}) => 'Aresta Climb v${versao} • Beta Aberto';

	/// pt-BR: 'Uma iniciativa independente pelo montanhismo livre do Brasil.'
	String get iniciativaLivre => 'Uma iniciativa independente pelo montanhismo livre do Brasil.';

	/// pt-BR: 'TERMOS E PRIVACIDADE'
	String get termosModalHeader => 'TERMOS E PRIVACIDADE';

	/// pt-BR: 'POLÍTICA DE PRIVACIDADE'
	String get politicaModalHeader => 'POLÍTICA DE PRIVACIDADE';

	/// pt-BR: 'QUEM MANTÉM O ARESTA'
	String get timeConhecaSubtitulo => 'QUEM MANTÉM O ARESTA';

	/// pt-BR: 'Toque em uma pessoa para conhecer sua participação no projeto'
	String get timeToqueFotoLinhaTempo => 'Toque em uma pessoa para conhecer sua participação no projeto';

	/// pt-BR: 'No projeto de {inicio} a {fim}'
	String timePeriodoAtividade({required Object inicio, required Object fim}) => 'No projeto de ${inicio} a ${fim}';

	/// pt-BR: 'No projeto desde {inicio} até o presente'
	String timePeriodoAtePresente({required Object inicio}) => 'No projeto desde ${inicio} até o presente';

	/// pt-BR: 'presente'
	String get timePresente => 'presente';

	/// pt-BR: 'Fechar detalhes'
	String get timeFecharLinhaTempo => 'Fechar detalhes';

	/// pt-BR: 'Código'
	String get timeAreaCodigo => 'Código';

	/// pt-BR: 'Design'
	String get timeAreaDesign => 'Design';

	/// pt-BR: 'Marketing'
	String get timeAreaMarketing => 'Marketing';

	/// pt-BR: 'Growth'
	String get timeAreaGrowth => 'Growth';

	/// pt-BR: 'OUTROS CONTRIBUIDORES'
	String get timeOutrosContribuidoresTitulo => 'OUTROS CONTRIBUIDORES';

	/// pt-BR: 'Pessoas que contribuíram em fases anteriores da construção do Aresta.'
	String get timeOutrosContribuidoresSubtitulo => 'Pessoas que contribuíram em fases anteriores da construção do Aresta.';

	/// pt-BR: 'MANTENEDORES E AUTORES DE CROQUIS'
	String get timeMantenedoresTitulo => 'MANTENEDORES E AUTORES DE CROQUIS';

	/// pt-BR: 'Conquistadores, autores e associações locais que mapeiam, equipam e cuidam dos picos catalogados no Aresta.'
	String get timeMantenedoresSubtitulo => 'Conquistadores, autores e associações locais que mapeiam, equipam e cuidam dos picos catalogados no Aresta.';

	/// pt-BR: 'É autor de um croqui? Saiba como assumir a revisão oficial'
	String get timeMantenedoresReivindicar => 'É autor de um croqui? Saiba como assumir a revisão oficial';

	/// pt-BR: 'Ver todos os {n} croquis'
	String timeMantenedoresVerTodos({required Object n}) => 'Ver todos os ${n} croquis';

	/// pt-BR: 'Mostrar menos'
	String get timeMantenedoresMostrarMenos => 'Mostrar menos';

	late final Translations$comunidade$timeResumos$pt_BR timeResumos = Translations$comunidade$timeResumos$pt_BR.internal(_root);
}

// Path: configuracoes
class Translations$configuracoes$pt_BR {
	Translations$configuracoes$pt_BR.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt-BR: 'Configurações'
	String get titulo => 'Configurações';

	/// pt-BR: 'IDIOMA'
	String get idiomaTitulo => 'IDIOMA';

	/// pt-BR: 'Altere instantaneamente o idioma de toda a interface do aplicativo.'
	String get idiomaSubtitulo => 'Altere instantaneamente o idioma de toda a interface do aplicativo.';

	/// pt-BR: 'APARÊNCIA'
	String get aparenciaTitulo => 'APARÊNCIA';

	/// pt-BR: 'Personalize o tema do aplicativo.'
	String get aparenciaSub => 'Personalize o tema do aplicativo.';

	/// pt-BR: 'Escolher tema manualmente'
	String get escolherTemaManual => 'Escolher tema manualmente';

	/// pt-BR: 'ESCURO'
	String get temaEscuro => 'ESCURO';

	/// pt-BR: 'PERFIL E CADERNETA'
	String get perfilCadernetaTitulo => 'PERFIL E CADERNETA';

	/// pt-BR: 'Exiba ou oculte seu perfil e o registro de cadenas nas vias sem apagar seus dados locais.'
	String get perfilCadernetaSub => 'Exiba ou oculte seu perfil e o registro de cadenas nas vias sem apagar seus dados locais.';

	/// pt-BR: 'Exibir Perfil e Caderneta nas telas'
	String get exibirPerfilSwitch => 'Exibir Perfil e Caderneta nas telas';

	/// pt-BR: 'MAPA 3D E CLIMA (EXPERIMENTAL)'
	String get exploracaoClimaBetaTitulo => 'MAPA 3D E CLIMA (EXPERIMENTAL)';

	/// pt-BR: 'Substitui o mapa clássico pelo novo mapa 3D/2D experimental com radar de clima e fogo na aba Explorar e ativa o indicador de umidade na tela do pico.'
	String get exploracaoClimaBetaSub => 'Substitui o mapa clássico pelo novo mapa 3D/2D experimental com radar de clima e fogo na aba Explorar e ativa o indicador de umidade na tela do pico.';

	/// pt-BR: 'Ativar novo Explorar e indicador de umidade'
	String get exploracaoClimaBetaSwitch => 'Ativar novo Explorar e indicador de umidade';

	/// pt-BR: 'Conectar Editor'
	String get conectarEditorTitulo => 'Conectar Editor';

	/// pt-BR: 'Digite o código de 8 caracteres gerado no Editor ou escaneie o QR Code.'
	String get conectarEditorInstrucao => 'Digite o código de 8 caracteres gerado no Editor ou escaneie o QR Code.';

	/// pt-BR: 'ex: k9x2-p83a ou URL completa'
	String get conectarEditorHint => 'ex: k9x2-p83a ou URL completa';

	/// pt-BR: 'ESCANEAR QR CODE'
	String get escanearQrBtn => 'ESCANEAR QR CODE';

	/// pt-BR: 'Como funciona o Editor Desktop? Saiba mais'
	String get comoFuncionaEditor => 'Como funciona o Editor Desktop? Saiba mais';

	/// pt-BR: 'CONECTAR'
	String get conectarBtn => 'CONECTAR';

	/// pt-BR: 'MODO EXPERIMENTAL / PRÉVIA'
	String get modoExperimentalTitulo => 'MODO EXPERIMENTAL / PRÉVIA';

	/// pt-BR: 'Visualizando croquis sincronizados em tempo real com o Editor Desktop.'
	String get modoExperimentalSub => 'Visualizando croquis sincronizados em tempo real com o Editor Desktop.';

	/// pt-BR: 'VOLTAR PARA MODO OFICIAL'
	String get voltarModoOficialBtn => 'VOLTAR PARA MODO OFICIAL';

	/// pt-BR: 'MODO OFICIAL'
	String get modoOficialTitulo => 'MODO OFICIAL';

	/// pt-BR: 'Conectado à base oficial do Aresta Climb. Você pode conectar ao Editor Desktop para testar novos croquis em tempo real.'
	String get modoOficialSub => 'Conectado à base oficial do Aresta Climb. Você pode conectar ao Editor Desktop para testar novos croquis em tempo real.';

	/// pt-BR: 'CONECTAR AO EDITOR / PRÉVIA'
	String get conectarEditorPreviaBtn => 'CONECTAR AO EDITOR / PRÉVIA';

	/// pt-BR: 'Como fazer? Saiba mais'
	String get comoFazerSaibaMais => 'Como fazer? Saiba mais';

	/// pt-BR: 'Voltando ao repositório oficial...'
	String get voltandoOficialToast => 'Voltando ao repositório oficial...';

	/// pt-BR: 'Reativando dados experimentais locais...'
	String get reativandoExpToast => 'Reativando dados experimentais locais...';

	/// pt-BR: 'REATIVAR MODO EXPERIMENTAL'
	String get reativarExpBtn => 'REATIVAR MODO EXPERIMENTAL';

	/// pt-BR: 'Apagar Tudo?'
	String get apagarTudoTitulo => 'Apagar Tudo?';

	/// pt-BR: 'Isso apagará permanentemente todo o índice experimental e todos os picos baixados nesse modo. Deseja continuar?'
	String get apagarTudoCorpo => 'Isso apagará permanentemente todo o índice experimental e todos os picos baixados nesse modo. Deseja continuar?';

	/// pt-BR: 'APAGAR TUDO'
	String get apagarTudoBtn => 'APAGAR TUDO';

	/// pt-BR: 'Ambiente experimental limpo.'
	String get ambienteExpLimpoToast => 'Ambiente experimental limpo.';

	/// pt-BR: 'LIMPAR DADOS EXPERIMENTAIS'
	String get limparExpBtn => 'LIMPAR DADOS EXPERIMENTAIS';

	/// pt-BR: 'Conectado ao repositório editor!'
	String get conectadoEditorToast => 'Conectado ao repositório editor!';

	/// pt-BR: 'Erro: Não foi possível acessar o índice (Status {status})'
	String erroIndiceStatus({required Object status}) => 'Erro: Não foi possível acessar o índice (Status ${status})';

	/// pt-BR: 'Erro de conexão: Verifique a URL'
	String get erroConexaoUrl => 'Erro de conexão: Verifique a URL';

	/// pt-BR: 'TESTAR ALERTA DE OBSOLESCÊNCIA'
	String get testarObsolescenciaBtn => 'TESTAR ALERTA DE OBSOLESCÊNCIA';

	/// pt-BR: 'TESTAR TELA DE BLOQUEIO'
	String get testarBloqueioBtn => 'TESTAR TELA DE BLOQUEIO';
}

// Path: explorar
class Translations$explorar$pt_BR {
	Translations$explorar$pt_BR.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt-BR: 'Estimativa de viagem'
	String get viagemSheetTitulo => 'Estimativa de viagem';

	/// pt-BR: 'Tempo médio (fluxo normal)'
	String get viagemSheetTempoMedioRotulo => 'Tempo médio (fluxo normal)';

	/// pt-BR: 'Distância por estrada'
	String get viagemSheetDistanciaEstradaRotulo => 'Distância por estrada';

	/// pt-BR: 'Calculado offline pelas vias e limites do OpenStreetMap a partir da sua localização atual. Não considera trânsito em tempo real — em horários de pico o trajeto pode levar mais tempo.'
	String get viagemSheetNotaExplicativa => 'Calculado offline pelas vias e limites do OpenStreetMap a partir da sua localização atual. Não considera trânsito em tempo real — em horários de pico o trajeto pode levar mais tempo.';

	/// pt-BR: 'Ver trânsito no Google Maps'
	String get viagemSheetVerTransitoMapsBtn => 'Ver trânsito no Google Maps';

	/// pt-BR: 'Entendi'
	String get viagemSheetFecharBtn => 'Entendi';

	/// pt-BR: 'Buscar pico, cidade ou via...'
	String get buscaHint => 'Buscar pico, cidade ou via...';

	/// pt-BR: 'Trocar serving'
	String get trocarServing => 'Trocar serving';

	/// pt-BR: 'Até {km} km'
	String ateKm({required Object km}) => 'Até ${km} km';

	/// pt-BR: 'Vias (Brasileiro)'
	String get viasBrasileiro => 'Vias (Brasileiro)';

	/// pt-BR: 'Boulder (Escala V)'
	String get boulderEscalaV => 'Boulder (Escala V)';

	/// pt-BR: 'Filtros e Ordenação'
	String get filtrosOrdenacao => 'Filtros e Ordenação';

	/// pt-BR: 'ORDENAÇÃO'
	String get ordenacaoSecao => 'ORDENAÇÃO';

	/// pt-BR: 'Mais próximos'
	String get maisProximos => 'Mais próximos';

	/// pt-BR: 'Alfabético (A-Z)'
	String get alfabeticoAZ => 'Alfabético (A-Z)';

	/// pt-BR: 'Mais escaladas'
	String get maisEscaladas => 'Mais escaladas';

	/// pt-BR: 'MODALIDADES'
	String get modalidadesSecao => 'MODALIDADES';

	/// pt-BR: 'DIFICULDADE NO CATÁLOGO'
	String get dificuldadeSecao => 'DIFICULDADE NO CATÁLOGO';

	/// pt-BR: 'ALCANCE E DISPONIBILIDADE'
	String get alcanceSecao => 'ALCANCE E DISPONIBILIDADE';

	/// pt-BR: 'Salvos Offline'
	String get salvosOffline => 'Salvos Offline';

	/// pt-BR: 'Ver {total} picos'
	String verNPicos({required Object total}) => 'Ver ${total} picos';

	/// pt-BR: 'Mapa'
	String get modoMapa => 'Mapa';

	/// pt-BR: 'Dividir'
	String get modoDividir => 'Dividir';

	/// pt-BR: 'Lista'
	String get modoLista => 'Lista';

	/// pt-BR: '{n} PICOS'
	String contagemPicos({required Object n}) => '${n} PICOS';

	/// pt-BR: 'VER NO MAPA'
	String get verNoMapa => 'VER NO MAPA';

	/// pt-BR: 'Nenhum pico encontrado.'
	String get nenhumPicoEncontrado => 'Nenhum pico encontrado.';

	/// pt-BR: 'Setor Principal'
	String get setorPrincipal => 'Setor Principal';

	/// pt-BR: '{metros} m acima do mar'
	String acimaDoMar({required Object metros}) => '${metros} m acima do mar';

	/// pt-BR: 'Clima e Fogo'
	String get botaoClimaMapa => 'Clima e Fogo';

	/// pt-BR: 'Aviso de uso'
	String get avisoClimaTitulo => 'Aviso de uso';

	/// pt-BR: 'O Aresta combina 3 fontes observadas de radar, pluviômetros e focos de calor (RainViewer, CEMADEN e INPE BDQueimadas) e 3 recursos públicos de missões da NASA (FIRMS VIIRS/MODIS, SRTM 30m e Blue Marble), atualizados a cada 10 minutos. Ainda estamos validando a precisão dessas informações contra estações independentes. Use esta ferramenta como referência, e não como verdade absoluta.'
	String get avisoClimaCorpo => 'O Aresta combina 3 fontes observadas de radar, pluviômetros e focos de calor (RainViewer, CEMADEN e INPE BDQueimadas) e 3 recursos públicos de missões da NASA (FIRMS VIIRS/MODIS, SRTM 30m e Blue Marble), atualizados a cada 10 minutos. Ainda estamos validando a precisão dessas informações contra estações independentes. Use esta ferramenta como referência, e não como verdade absoluta.';

	/// pt-BR: 'OK, exibir no mapa'
	String get avisoClimaConfirmar => 'OK, exibir no mapa';

	/// pt-BR: 'Ver fontes'
	String get botaoVerEstatisticasClima => 'Ver fontes';

	/// pt-BR: 'Atualizado agora'
	String get climaAtualizadoAgora => 'Atualizado agora';

	/// pt-BR: 'Atualizado há {min} min'
	String climaAtualizadoHaMin({required Object min}) => 'Atualizado há ${min} min';

	/// pt-BR: 'Dados defasados ({min} min)'
	String climaDadosAntigosHaMin({required Object min}) => 'Dados defasados (${min} min)';

	/// pt-BR: 'Radar indisponível desde {hora}'
	String climaRadarIndisponivelDesde({required Object hora}) => 'Radar indisponível desde ${hora}';
}

// Path: feedback
class Translations$feedback$pt_BR {
	Translations$feedback$pt_BR.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt-BR: 'Sobre o que é a sugestão?'
	String get perguntaTipo => 'Sobre o que é a sugestão?';

	/// pt-BR: 'Sobre o Croqui'
	String get sobreCroqui => 'Sobre o Croqui';

	/// pt-BR: 'Sobre o App'
	String get sobreApp => 'Sobre o App';

	/// pt-BR: 'Descreva o problema ou sugestão...'
	String get hintDescricao => 'Descreva o problema ou sugestão...';

	/// pt-BR: 'Feedback público. Nenhum dado pessoal é exposto.'
	String get avisoPublico => 'Feedback público. Nenhum dado pessoal é exposto.';

	/// pt-BR: 'Enviar'
	String get enviarBtn => 'Enviar';

	/// pt-BR: 'Navegar'
	String get navegar => 'Navegar';

	/// pt-BR: 'Desenhar'
	String get desenhar => 'Desenhar';

	/// pt-BR: 'Feedback recebido! Muito obrigado por ajudar a melhorar o app.'
	String get recebidoObrigado => 'Feedback recebido! Muito obrigado por ajudar a melhorar o app.';

	/// pt-BR: 'Verificação automática indisponível neste sistema Android modificado. Envie seu relato pelos canais da nossa comunidade (WhatsApp ou GitHub)!'
	String get indisponivelSemAtestacao => 'Verificação automática indisponível neste sistema Android modificado. Envie seu relato pelos canais da nossa comunidade (WhatsApp ou GitHub)!';
}

// Path: home
class Translations$home$pt_BR {
	Translations$home$pt_BR.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt-BR: 'Configurações'
	String get configuracoesTooltip => 'Configurações';

	/// pt-BR: 'Sincronizar catálogo e croquis'
	String get sincronizarTooltip => 'Sincronizar catálogo e croquis';

	/// pt-BR: 'BEM VINDO!'
	String get boasVindas => 'BEM VINDO!';

	/// pt-BR: 'BORA PRA PEDRA?'
	String get boraPraPedra => 'BORA PRA PEDRA?';

	/// pt-BR: 'O guia definitivo para facilitar a sua escalada. Explore setores, vias e boulders locais e salve os croquis para acessar totalmente offline.'
	String get descricaoHeroi => 'O guia definitivo para facilitar a sua escalada. Explore setores, vias e boulders locais e salve os croquis para acessar totalmente offline.';

	/// pt-BR: 'Buscar picos, setores ou vias...'
	String get buscaHint => 'Buscar picos, setores ou vias...';

	/// pt-BR: 'Erro ao abrir o croqui salvo. Tente sincronizar novamente.'
	String get erroAbrirSalvo => 'Erro ao abrir o croqui salvo. Tente sincronizar novamente.';

	/// pt-BR: 'Este croqui ainda não está salvo offline. Conecte-se à internet para abri-lo.'
	String get croquiNaoSalvoOffline => 'Este croqui ainda não está salvo offline. Conecte-se à internet para abri-lo.';

	/// pt-BR: 'MAIS PRÓXIMOS DE VOCÊ'
	String get maisProximosTitulo => 'MAIS PRÓXIMOS DE VOCÊ';

	/// pt-BR: 'Permita o acesso à localização para ver os picos mais próximos de você.'
	String get permitaLocalizacao => 'Permita o acesso à localização para ver os picos mais próximos de você.';

	/// pt-BR: 'Permitir Localização'
	String get permitirLocalizacaoBtn => 'Permitir Localização';

	/// pt-BR: 'Aguardando sinal de GPS...'
	String get aguardandoGps => 'Aguardando sinal de GPS...';

	/// pt-BR: 'Nenhum pico com localização encontrada.'
	String get nenhumPicoLocalizado => 'Nenhum pico com localização encontrada.';

	/// pt-BR: 'VER MAIS'
	String get verMais => 'VER MAIS';

	/// pt-BR: 'COMO FUNCIONA'
	String get comoFunciona => 'COMO FUNCIONA';

	/// pt-BR: 'GUIA RÁPIDO DO ARESTA'
	String get guiaRapidoTitulo => 'GUIA RÁPIDO DO ARESTA';

	/// pt-BR: 'Tudo o que você precisa pra sair do app direto pro paredão.'
	String get guiaRapidoSubtitulo => 'Tudo o que você precisa pra sair do app direto pro paredão.';

	/// pt-BR: 'ENCONTRE O PICO'
	String get passo1Titulo => 'ENCONTRE O PICO';

	/// pt-BR: 'Veja o tempo de viagem no carrossel ou explore o Globo 3D/2D com relevo, seu GPS ao vivo, radar de chuva e nível de umidade da rocha.'
	String get passo1Desc => 'Veja o tempo de viagem no carrossel ou explore o Globo 3D/2D com relevo, seu GPS ao vivo, radar de chuva e nível de umidade da rocha.';

	/// pt-BR: 'SALVE OFFLINE'
	String get passo2Titulo => 'SALVE OFFLINE';

	/// pt-BR: 'Abra qualquer pico na hora estando online ou baixe o guia completo para navegar 100% sem sinal na base da falésia.'
	String get passo2Desc => 'Abra qualquer pico na hora estando online ou baixe o guia completo para navegar 100% sem sinal na base da falésia.';

	/// pt-BR: 'CROQUI INTERATIVO'
	String get passo3Titulo => 'CROQUI INTERATIVO';

	/// pt-BR: 'Toque nas linhas do paredão para consultar graus e proteções, e confira ou reporte alertas rápidos na rocha (🐝, 🪨, 🔩, ⚠️).'
	String get passo3Desc => 'Toque nas linhas do paredão para consultar graus e proteções, e confira ou reporte alertas rápidos na rocha (🐝, 🪨, 🔩, ⚠️).';

	/// pt-BR: 'CADERNETA & COMUNIDADE'
	String get passo4Titulo => 'CADERNETA & COMUNIDADE';

	/// pt-BR: 'Registre cadenas, vote no consenso de grau e expanda vídeos e betas da comunidade só quando quiser (fechados por padrão contra spoilers).'
	String get passo4Desc => 'Registre cadenas, vote no consenso de grau e expanda vídeos e betas da comunidade só quando quiser (fechados por padrão contra spoilers).';

	/// pt-BR: 'ATALHO PARA O INÍCIO'
	String get passo5Titulo => 'ATALHO PARA O INÍCIO';

	/// pt-BR: 'Toque em voltar para subir um nível ou mantenha o botão voltar pressionado para saltar direto de volta ao Início.'
	String get passo5Desc => 'Toque em voltar para subir um nível ou mantenha o botão voltar pressionado para saltar direto de volta ao Início.';

	/// pt-BR: 'COMPARTILHE'
	String get passo6Titulo => 'COMPARTILHE';

	/// pt-BR: 'Envie links de vias, setores e picos para sua cordada abrir direto no app ou navegador.'
	String get passo6Desc => 'Envie links de vias, setores e picos para sua cordada abrir direto no app ou navegador.';

	/// pt-BR: 'CONSERVAÇÃO E ACESSO'
	String get conservacaoTitulo => 'CONSERVAÇÃO E ACESSO';

	/// pt-BR: 'O acesso aos picos depende de cuidado, ética e envolvimento com as comunidades locais. Cada local tem suas regras, seus guardiões e sua história. Escalar com responsabilidade é garantir que os picos continuem abertos.'
	String get conservacaoCorpo => 'O acesso aos picos depende de cuidado, ética e envolvimento com as comunidades locais. Cada local tem suas regras, seus guardiões e sua história. Escalar com responsabilidade é garantir que os picos continuem abertos.';

	/// pt-BR: 'Todos'
	String get buscaTodos => 'Todos';

	/// pt-BR: 'Picos'
	String get buscaPicos => 'Picos';

	/// pt-BR: 'Setores'
	String get buscaSetores => 'Setores';

	/// pt-BR: 'Dica: pesquise por picos, setores, vias ou graus (ex: 7a, V4)'
	String get buscaDica => 'Dica: pesquise por picos, setores, vias ou graus (ex: 7a, V4)';

	/// pt-BR: 'Nenhum resultado encontrado.'
	String get buscaNenhumResultado => 'Nenhum resultado encontrado.';

	/// pt-BR: 'Filtro: {filtro}'
	String buscaFiltroPrefixo({required Object filtro}) => 'Filtro: ${filtro}';

	/// pt-BR: 'SALVOS OFFLINE ({n})'
	String salvosOfflineTitulo({required Object n}) => 'SALVOS OFFLINE (${n})';

	/// pt-BR: 'VER TODOS'
	String get verTodosCroquis => 'VER TODOS';
}

// Path: legal
class Translations$legal$pt_BR {
	Translations$legal$pt_BR.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt-BR: 'Termos de Uso'
	String get termosTitulo => 'Termos de Uso';

	/// pt-BR: 'Política de Privacidade'
	String get politicaTitulo => 'Política de Privacidade';

	/// pt-BR: 'Erro ao carregar os termos. Por favor, tente novamente mais tarde.'
	String get erroTermos => 'Erro ao carregar os termos. Por favor, tente novamente mais tarde.';

	/// pt-BR: 'Erro ao carregar a política.'
	String get erroPolitica => 'Erro ao carregar a política.';

	/// pt-BR: '🌟 Atualizamos nossos documentos legais. Por favor, revise-os e confirme seu aceite.'
	String get bannerAtualizacao => '🌟 Atualizamos nossos documentos legais. Por favor, revise-os e confirme seu aceite.';

	/// pt-BR: 'Data da atualização: {data}'
	String dataAtualizacao({required Object data}) => 'Data da atualização: ${data}';

	/// pt-BR: 'Aceito em {data} às {hora}'
	String aceitoEm({required Object data, required Object hora}) => 'Aceito em ${data} às ${hora}';

	/// pt-BR: 'Li e concordo com os Termos de Uso e a Política de Privacidade.'
	String get concordoCheckbox => 'Li e concordo com os Termos de Uso e a Política de Privacidade.';

	/// pt-BR: 'Aceitar Termos e Continuar'
	String get aceitarContinuar => 'Aceitar Termos e Continuar';

	/// pt-BR: 'Alterar idioma'
	String get selecionarIdiomaTooltip => 'Alterar idioma';
}

// Path: meus_croquis
class Translations$meus_croquis$pt_BR {
	Translations$meus_croquis$pt_BR.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt-BR: 'MEUS CROQUIS'
	String get croquisTitulo => 'MEUS CROQUIS';

	/// pt-BR: 'ARMAZENAMENTO OFFLINE'
	String get croquisSubtitulo => 'ARMAZENAMENTO OFFLINE';

	/// pt-BR: 'Nenhum croqui salvo offline ainda.'
	String get croquisVazio => 'Nenhum croqui salvo offline ainda.';

	/// pt-BR: 'ABRIR OFFLINE'
	String get croquisAbrirOffline => 'ABRIR OFFLINE';

	/// pt-BR: 'Erro ao abrir o guia offline.'
	String get croquisErroAbrir => 'Erro ao abrir o guia offline.';

	/// pt-BR: 'Excluir?'
	String get croquisExcluirTitulo => 'Excluir?';

	/// pt-BR: 'Deseja excluir o guia de {nome}?'
	String croquisExcluirPergunta({required Object nome}) => 'Deseja excluir o guia de ${nome}?';

	/// pt-BR: 'Guia excluído.'
	String get croquisExcluidoToast => 'Guia excluído.';

	/// pt-BR: 'Erro ao excluir guia.'
	String get croquisErroExcluirToast => 'Erro ao excluir guia.';

	/// pt-BR: 'Guia removido do armazenamento offline.'
	String get croquisGuiaRemovidoToast => 'Guia removido do armazenamento offline.';

	/// pt-BR: 'Salvar Offline ({tamanho})'
	String offlineSalvarComTamanho({required Object tamanho}) => 'Salvar Offline (${tamanho})';

	/// pt-BR: 'Salvar Offline'
	String get offlineSalvarSemTamanho => 'Salvar Offline';

	/// pt-BR: 'MODO ONLINE'
	String get offlineModoOnlineTitulo => 'MODO ONLINE';

	/// pt-BR: 'Você está navegando via internet. Salve o guia completo para usar sem sinal na pedra.'
	String get offlineModoOnlineDesc => 'Você está navegando via internet. Salve o guia completo para usar sem sinal na pedra.';

	/// pt-BR: 'BAIXANDO ({pct}%)...'
	String offlineBaixandoPct({required Object pct}) => 'BAIXANDO (${pct}%)...';

	/// pt-BR: 'SALVAR PARA A PEDRA?'
	String get offlineSalvarParaPedraTitulo => 'SALVAR PARA A PEDRA?';

	/// pt-BR: 'Lembre-se: na rocha não há sinal de internet. Para consultar os croquis e graus de {nome} sem conexão, salve o guia offline.'
	String offlineSalvarParaPedraCorpo({required Object nome}) => 'Lembre-se: na rocha não há sinal de internet. Para consultar os croquis e graus de ${nome} sem conexão, salve o guia offline.';

	/// pt-BR: 'Sair sem Salvar'
	String get offlineSairSemSalvar => 'Sair sem Salvar';

	/// pt-BR: 'VOCÊ ESTÁ SEM CONEXÃO'
	String get offlineSemConexaoTitulo => 'VOCÊ ESTÁ SEM CONEXÃO';

	/// pt-BR: 'Este conteúdo faz parte do croqui {nome}, que ainda não está salvo offline no seu aparelho. Quando voltar a ter conexão com a internet, tente novamente para abri-lo.'
	String offlineSemConexaoCorpo({required Object nome}) => 'Este conteúdo faz parte do croqui ${nome}, que ainda não está salvo offline no seu aparelho. Quando voltar a ter conexão com a internet, tente novamente para abri-lo.';

	/// pt-BR: 'Ainda sem conexão com a internet. Verifique sua rede e tente novamente.'
	String get offlineAindaSemConexao => 'Ainda sem conexão com a internet. Verifique sua rede e tente novamente.';

	/// pt-BR: 'Tentando conectar...'
	String get offlineTentandoConectar => 'Tentando conectar...';

	/// pt-BR: 'Explorar croquis'
	String get croquisExplorarBtn => 'Explorar croquis';

	/// pt-BR: '(one) {{qtd} croqui salvo • {tamanho} no aparelho} (other) {{qtd} croquis salvos • {tamanho} no aparelho}'
	String resumoArmazenamentoComTamanho({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(qtd,
		one: '${qtd} croqui salvo • ${tamanho} no aparelho',
		other: '${qtd} croquis salvos • ${tamanho} no aparelho',
	);

	/// pt-BR: '(one) {{qtd} croqui salvo no aparelho} (other) {{qtd} croquis salvos no aparelho}'
	String resumoArmazenamentoSemTamanho({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(qtd,
		one: '${qtd} croqui salvo no aparelho',
		other: '${qtd} croquis salvos no aparelho',
	);

	/// pt-BR: 'Abertos recentemente'
	String get ordenarRecentes => 'Abertos recentemente';

	/// pt-BR: 'Maior tamanho'
	String get ordenarMaiorTamanho => 'Maior tamanho';

	/// pt-BR: 'Ordem alfabética'
	String get ordenarAlfabetica => 'Ordem alfabética';

	/// pt-BR: 'Selecionar'
	String get selecionarBtn => 'Selecionar';

	/// pt-BR: 'Cancelar'
	String get cancelarSelecaoBtn => 'Cancelar';

	/// pt-BR: 'Selecionar todos'
	String get selecionarTodosBtn => 'Selecionar todos';

	/// pt-BR: 'Desmarcar todos'
	String get desmarcarTodosBtn => 'Desmarcar todos';

	/// pt-BR: '(zero) {Nenhum croqui selecionado} (one) {{qtd} selecionado} (other) {{qtd} selecionados}'
	String selecionadosContagem({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(qtd,
		zero: 'Nenhum croqui selecionado',
		one: '${qtd} selecionado',
		other: '${qtd} selecionados',
	);

	/// pt-BR: '(one) {Excluir {qtd} croqui (liberar {tamanho})} (other) {Excluir {qtd} croquis (liberar {tamanho})}'
	String excluirLoteComTamanhoBtn({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(qtd,
		one: 'Excluir ${qtd} croqui (liberar ${tamanho})',
		other: 'Excluir ${qtd} croquis (liberar ${tamanho})',
	);

	/// pt-BR: '(one) {Excluir {qtd} croqui} (other) {Excluir {qtd} croquis}'
	String excluirLoteSemTamanhoBtn({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(qtd,
		one: 'Excluir ${qtd} croqui',
		other: 'Excluir ${qtd} croquis',
	);

	/// pt-BR: 'Excluir croquis salvos?'
	String get excluirLoteDialogoTitulo => 'Excluir croquis salvos?';

	/// pt-BR: '(one) {Deseja excluir {qtd} croqui salvo e liberar {tamanho} no aparelho?} (other) {Deseja excluir {qtd} croquis salvos e liberar {tamanho} no aparelho?}'
	String excluirLoteDialogoPerguntaComTamanho({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(qtd,
		one: 'Deseja excluir ${qtd} croqui salvo e liberar ${tamanho} no aparelho?',
		other: 'Deseja excluir ${qtd} croquis salvos e liberar ${tamanho} no aparelho?',
	);

	/// pt-BR: '(one) {Deseja excluir {qtd} croqui salvo do aparelho?} (other) {Deseja excluir {qtd} croquis salvos do aparelho?}'
	String excluirLoteDialogoPerguntaSemTamanho({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(qtd,
		one: 'Deseja excluir ${qtd} croqui salvo do aparelho?',
		other: 'Deseja excluir ${qtd} croquis salvos do aparelho?',
	);

	/// pt-BR: '(one) {{qtd} croqui excluído ({tamanho} liberados).} (other) {{qtd} croquis excluídos ({tamanho} liberados).}'
	String excluirLoteSucessoComTamanhoToast({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(qtd,
		one: '${qtd} croqui excluído (${tamanho} liberados).',
		other: '${qtd} croquis excluídos (${tamanho} liberados).',
	);

	/// pt-BR: '(one) {{qtd} croqui excluído.} (other) {{qtd} croquis excluídos.}'
	String excluirLoteSucessoSemTamanhoToast({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(qtd,
		one: '${qtd} croqui excluído.',
		other: '${qtd} croquis excluídos.',
	);

	/// pt-BR: 'Alguns guias não puderam ser excluídos ({falhas} com falha).'
	String excluirLoteFalhaParcialToast({required Object falhas}) => 'Alguns guias não puderam ser excluídos (${falhas} com falha).';

	/// pt-BR: 'Atualizando agora'
	String get croquiEmDownloadBloqueado => 'Atualizando agora';
}

// Path: modalidades
class Translations$modalidades$pt_BR {
	Translations$modalidades$pt_BR.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt-BR: 'Esportiva'
	String get esportiva => 'Esportiva';

	/// pt-BR: 'Esportivas'
	String get esportivas => 'Esportivas';

	/// pt-BR: 'esportivas'
	String get esportivasMinusculo => 'esportivas';

	/// pt-BR: 'Móvel'
	String get movel => 'Móvel';

	/// pt-BR: 'Móveis'
	String get moveis => 'Móveis';

	/// pt-BR: 'móveis'
	String get moveisMinusculo => 'móveis';

	/// pt-BR: 'Móvel / Trad'
	String get movelTrad => 'Móvel / Trad';

	/// pt-BR: 'Boulder'
	String get boulder => 'Boulder';

	/// pt-BR: 'Boulders'
	String get boulders => 'Boulders';

	/// pt-BR: 'boulders'
	String get bouldersMinusculo => 'boulders';

	/// pt-BR: 'Multienfiada'
	String get multienfiada => 'Multienfiada';

	/// pt-BR: 'Multienfiadas'
	String get multienfiadas => 'Multienfiadas';

	/// pt-BR: 'múltiplas enfiadas'
	String get multiplasEnfiadasMinusculo => 'múltiplas enfiadas';

	/// pt-BR: 'Paredão'
	String get paredao => 'Paredão';

	/// pt-BR: 'Highline'
	String get highline => 'Highline';

	/// pt-BR: 'Highlines'
	String get highlines => 'Highlines';

	/// pt-BR: 'highlines'
	String get highlinesMinusculo => 'highlines';

	/// pt-BR: 'Mista'
	String get mista => 'Mista';

	/// pt-BR: 'Outro'
	String get outro => 'Outro';

	/// pt-BR: 'Outras'
	String get outras => 'Outras';

	/// pt-BR: 'Via'
	String get via => 'Via';

	/// pt-BR: 'Vias'
	String get vias => 'Vias';

	/// pt-BR: 'vias'
	String get viasMinusculo => 'vias';

	/// pt-BR: 'escalada'
	String get escaladaMinusculo => 'escalada';

	/// pt-BR: 'escaladas'
	String get escaladasMinusculo => 'escaladas';

	/// pt-BR: 'setor'
	String get setorMinusculo => 'setor';

	/// pt-BR: 'setores'
	String get setoresMinusculo => 'setores';

	/// pt-BR: 'SETORES'
	String get setoresCaixaAlta => 'SETORES';

	/// pt-BR: '{qtd} de {total} {plural}'
	String deTotal({required Object qtd, required Object total, required Object plural}) => '${qtd} de ${total} ${plural}';

	/// pt-BR: 'À Vista'
	String get estiloAVista => 'À Vista';

	/// pt-BR: 'Flash'
	String get estiloFlash => 'Flash';

	/// pt-BR: 'Trabalhado'
	String get estiloTrabalhado => 'Trabalhado';

	/// pt-BR: 'Tentativa'
	String get estiloTentativa => 'Tentativa';

	/// pt-BR: 'Guiado'
	String get estiloGuiado => 'Guiado';

	/// pt-BR: 'Top Rope'
	String get estiloTopRope => 'Top Rope';

	/// pt-BR: 'Solo'
	String get estiloSolo => 'Solo';

	/// pt-BR: 'tentativa'
	String get estiloTentativaSingular => 'tentativa';

	/// pt-BR: 'tentativas'
	String get estiloTentativaPlural => 'tentativas';

	/// pt-BR: 'esportiva'
	String get esportivaMinusculo => 'esportiva';

	/// pt-BR: 'móvel'
	String get movelMinusculo => 'móvel';

	/// pt-BR: 'boulder'
	String get boulderMinusculo => 'boulder';

	/// pt-BR: 'multienfiada'
	String get multienfiadaMinusculo => 'multienfiada';

	/// pt-BR: 'multienfiadas'
	String get multienfiadasMinusculo => 'multienfiadas';

	/// pt-BR: 'highline'
	String get highlineMinusculo => 'highline';
}

// Path: navegacao
class Translations$navegacao$pt_BR {
	Translations$navegacao$pt_BR.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt-BR: 'INÍCIO'
	String get inicio => 'INÍCIO';

	/// pt-BR: 'EXPLORAR'
	String get explorar => 'EXPLORAR';

	/// pt-BR: 'CROQUIS'
	String get meusCroquis => 'CROQUIS';

	/// pt-BR: 'PERFIL'
	String get perfil => 'PERFIL';

	/// pt-BR: 'Início'
	String get inicioCurto => 'Início';

	/// pt-BR: 'GPS'
	String get gps => 'GPS';

	/// pt-BR: 'Mapa Global'
	String get mapaGlobalTitulo => 'Mapa Global';

	/// pt-BR: 'Escanear QR Code'
	String get qrTituloPagina => 'Escanear QR Code';

	/// pt-BR: 'Aponte a câmera para o QR Code do repositório'
	String get qrAponteCamera => 'Aponte a câmera para o QR Code\ndo repositório';

	/// pt-BR: 'GPS desligado; centralizando na última localização conhecida.'
	String get gpsDesligadoUltimaConhecida => 'GPS desligado; centralizando na última localização conhecida.';

	/// pt-BR: 'Ative o GPS do aparelho para centralizar na sua localização.'
	String get gpsAtiveAparelho => 'Ative o GPS do aparelho para centralizar na sua localização.';

	/// pt-BR: 'Permissão de localização negada.'
	String get gpsPermissaoNegada => 'Permissão de localização negada.';

	/// pt-BR: 'Não foi possível obter o sinal de GPS no momento.'
	String get gpsSinalIndisponivel => 'Não foi possível obter o sinal de GPS no momento.';
}

// Path: perfil
class Translations$perfil$pt_BR {
	Translations$perfil$pt_BR.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt-BR: 'Escalador'
	String get escaladorPadrao => 'Escalador';

	/// pt-BR: 'Editar perfil'
	String get editarBtn => 'Editar perfil';

	/// pt-BR: 'CADENAS'
	String get metricaCadenas => 'CADENAS';

	/// pt-BR: 'TENTATIVAS'
	String get metricaTentativas => 'TENTATIVAS';

	/// pt-BR: 'PICOS'
	String get metricaPicos => 'PICOS';

	/// pt-BR: 'VIAS'
	String get metricaVias => 'VIAS';

	/// pt-BR: 'Entrar na conta'
	String get entrarConta => 'Entrar na conta';

	/// pt-BR: 'Minha caderneta'
	String get minhaCaderneta => 'Minha caderneta';

	/// pt-BR: 'Meus croquis offline'
	String get meusCroquisOffline => 'Meus croquis offline';

	/// pt-BR: 'Dados e privacidade'
	String get dadosPrivacidade => 'Dados e privacidade';

	/// pt-BR: 'Sair'
	String get sair => 'Sair';

	/// pt-BR: 'Excluir conta'
	String get excluirConta => 'Excluir conta';

	/// pt-BR: 'ID público copiado!'
	String get idCopiadoToast => 'ID público copiado!';

	/// pt-BR: 'Sem conexão com a internet. Conecte-se para excluir sua conta.'
	String get semConexaoExcluir => 'Sem conexão com a internet. Conecte-se para excluir sua conta.';

	/// pt-BR: 'Não foi possível excluir a conta neste momento.'
	String get erroExcluirConta => 'Não foi possível excluir a conta neste momento.';

	/// pt-BR: 'Editar Perfil'
	String get dialogEditarTitulo => 'Editar Perfil';

	/// pt-BR: 'Alterar foto de perfil'
	String get alterarFoto => 'Alterar foto de perfil';

	/// pt-BR: 'Tirar foto'
	String get tirarFoto => 'Tirar foto';

	/// pt-BR: 'Escolher da galeria'
	String get escolherGaleria => 'Escolher da galeria';

	/// pt-BR: 'Ajustar foto'
	String get ajustarFotoTitulo => 'Ajustar foto';

	/// pt-BR: 'Arraste e dê zoom para enquadrar no círculo'
	String get ajustarFotoDica => 'Arraste e dê zoom para enquadrar no círculo';

	/// pt-BR: 'Usar foto'
	String get confirmarFotoBtn => 'Usar foto';

	/// pt-BR: 'Nome do atleta'
	String get nomeAtletaLabel => 'Nome do atleta';

	/// pt-BR: 'Dados e Privacidade'
	String get privacidadeTitulo => 'Dados e Privacidade';

	/// pt-BR: 'Sua caderneta é privada. Votos de grau, comentários e alertas usam apenas seu ID público, sem expor dados pessoais.'
	String get privacidadeCorpo => 'Sua caderneta é privada. Votos de grau, comentários e alertas usam apenas seu ID público, sem expor dados pessoais.';

	/// pt-BR: 'ID DE AUTOR PÚBLICO (NANOID)'
	String get idPublicoLabel => 'ID DE AUTOR PÚBLICO (NANOID)';

	/// pt-BR: 'Copiar ID público'
	String get copiarIdTooltip => 'Copiar ID público';

	/// pt-BR: 'Deseja realmente sair?'
	String get sairPergunta => 'Deseja realmente sair?';

	/// pt-BR: 'Sua caderneta e histórico permanecem salvos com segurança na sua conta e voltam ao entrar novamente. Os croquis salvos offline continuam disponíveis neste dispositivo.'
	String get sairCorpo => 'Sua caderneta e histórico permanecem salvos com segurança na sua conta e voltam ao entrar novamente. Os croquis salvos offline continuam disponíveis neste dispositivo.';

	/// pt-BR: 'Completar Perfil'
	String get completarTitulo => 'Completar Perfil';

	/// pt-BR: 'Outros usuários poderão ver este nome nas suas contribuições, comentários e votos.'
	String get avisoNomePublico => 'Outros usuários poderão ver este nome nas suas contribuições, comentários e votos.';

	/// pt-BR: 'Usar avatar padrão do Aresta'
	String get usarAvatarPadrao => 'Usar avatar padrão do Aresta';

	/// pt-BR: 'Clube ou associação (opcional)'
	String get clubeAssociacaoLabel => 'Clube ou associação (opcional)';

	/// pt-BR: 'Nome do clube ou associação'
	String get clubeOutroLabel => 'Nome do clube ou associação';

	/// pt-BR: 'Filtrar clube ou associação...'
	String get clubePesquisarHint => 'Filtrar clube ou associação...';

	/// pt-BR: 'Informe seu nome público de exibição (até 50 caracteres).'
	String get nomeObrigatorioErro => 'Informe seu nome público de exibição (até 50 caracteres).';

	/// pt-BR: 'Salvar e continuar'
	String get concluirCadastroBtn => 'Salvar e continuar';

	/// pt-BR: 'Zona de perigo'
	String get privacidadeZonaPerigo => 'Zona de perigo';

	/// pt-BR: 'Solicitar exclusão da conta'
	String get excluirIntroducaoTitulo => 'Solicitar exclusão da conta';

	/// pt-BR: 'Nada é apagado na hora. Sua conta entra em pausa por 7 dias e você pode cancelar entrando de novo. Depois disso, tudo é apagado sem volta e avisamos por e-mail.'
	String get excluirIntroducaoCorpo => 'Nada é apagado na hora. Sua conta entra em pausa por 7 dias e você pode cancelar entrando de novo. Depois disso, tudo é apagado sem volta e avisamos por e-mail.';

	/// pt-BR: 'O que será apagado após 7 dias'
	String get excluirOQueSeraApagadoTitulo => 'O que será apagado após 7 dias';

	/// pt-BR: 'Conta, perfil e foto (Aresta Climb, Fixalog e Editor) — sessões saem na hora.'
	String get excluirPerdaEcossistema => 'Conta, perfil e foto (Aresta Climb, Fixalog e Editor) — sessões saem na hora.';

	/// pt-BR: 'Votos, comentários e alertas do app (ocultos em até 30 min).'
	String get excluirPerdaInteracoes => 'Votos, comentários e alertas do app (ocultos em até 30 min).';

	/// pt-BR: 'Sua caderneta privada na nuvem e neste aparelho.'
	String get excluirPerdaCadernetaVazia => 'Sua caderneta privada na nuvem e neste aparelho.';

	/// pt-BR: 'Caderneta privada ({cadenas} cadenas · {tentativas} tentativas · {vias} vias).'
	String excluirPerdaCadernetaComDados({required Object cadenas, required Object tentativas, required Object vias}) => 'Caderneta privada (${cadenas} cadenas · ${tentativas} tentativas · ${vias} vias).';

	/// pt-BR: 'O que continua'
	String get excluirOQuePermaneceTitulo => 'O que continua';

	/// pt-BR: 'Contribuições públicas no GitHub (ODbL 1.0 / MPL 2.0) continuam lá.'
	String get excluirPermaneceContribuicoes => 'Contribuições públicas no GitHub (ODbL 1.0 / MPL 2.0) continuam lá.';

	/// pt-BR: 'Croquis offline continuam neste aparelho.'
	String get excluirPermaneceCroquisOffline => 'Croquis offline continuam neste aparelho.';

	/// pt-BR: 'Entendo que após 7 dias a exclusão não pode ser desfeita.'
	String get excluirCheckboxCiencia => 'Entendo que após 7 dias a exclusão não pode ser desfeita.';

	/// pt-BR: 'Digite seu nome de perfil para confirmar:'
	String get excluirInstrucaoNome => 'Digite seu nome de perfil para confirmar:';

	/// pt-BR: 'Digite a palavra abaixo para confirmar:'
	String get excluirInstrucaoPalavraChave => 'Digite a palavra abaixo para confirmar:';

	/// pt-BR: 'Digite "{alvo}"'
	String excluirCampoHint({required Object alvo}) => 'Digite "${alvo}"';

	/// pt-BR: 'Agendar exclusão em 7 dias'
	String get excluirBtnDefinitivo => 'Agendar exclusão em 7 dias';

	/// pt-BR: 'Agendando exclusão da conta...'
	String get excluirEmAndamento => 'Agendando exclusão da conta...';

	/// pt-BR: 'Exclusão agendada. Sua conta será excluída definitivamente a partir de {data}.'
	String excluirAgendamentoConfirmado({required Object data}) => 'Exclusão agendada. Sua conta será excluída definitivamente a partir de ${data}.';

	/// pt-BR: 'Nenhuma conta autenticada ativa para excluir.'
	String get excluirSemContaAtiva => 'Nenhuma conta autenticada ativa para excluir.';

	/// pt-BR: 'Não encontramos seu perfil público na nuvem. Conclua seu perfil ou tente novamente.'
	String get excluirPerfilNaoEncontrado => 'Não encontramos seu perfil público na nuvem. Conclua seu perfil ou tente novamente.';

	/// pt-BR: 'Exclusão da conta agendada'
	String get carenciaTitulo => 'Exclusão da conta agendada';

	/// pt-BR: 'Sua conta será excluída definitivamente a partir de {data}.'
	String carenciaSubtitulo({required Object data}) => 'Sua conta será excluída definitivamente a partir de ${data}.';

	/// pt-BR: 'Durante a carência de 7 dias, suas contribuições no app ficam ocultas e o acesso permanece bloqueado até você cancelar a exclusão ou sair da conta. Quando a exclusão for concluída, enviaremos um e-mail de confirmação.'
	String get carenciaCorpo => 'Durante a carência de 7 dias, suas contribuições no app ficam ocultas e o acesso permanece bloqueado até você cancelar a exclusão ou sair da conta. Quando a exclusão for concluída, enviaremos um e-mail de confirmação.';

	/// pt-BR: 'Cancelar exclusão e voltar ao app'
	String get carenciaCancelarBtn => 'Cancelar exclusão e voltar ao app';

	/// pt-BR: 'Cancelando exclusão...'
	String get carenciaCancelando => 'Cancelando exclusão...';

	/// pt-BR: 'Sair da conta'
	String get carenciaSairBtn => 'Sair da conta';

	/// pt-BR: 'Esta conta já foi excluída definitivamente e não pode mais ser recuperada. Saia para continuar usando o app sem conta.'
	String get carenciaContaJaExcluida => 'Esta conta já foi excluída definitivamente e não pode mais ser recuperada. Saia para continuar usando o app sem conta.';

	/// pt-BR: 'Sua sessão expirou. Saia da conta e entre novamente para cancelar a exclusão.'
	String get carenciaSessaoExpirada => 'Sua sessão expirou. Saia da conta e entre novamente para cancelar a exclusão.';

	/// pt-BR: 'Sem conexão com a internet. Conecte-se para cancelar a exclusão ou saia da conta.'
	String get carenciaSemConexao => 'Sem conexão com a internet. Conecte-se para cancelar a exclusão ou saia da conta.';

	/// pt-BR: 'Não foi possível cancelar a exclusão neste momento. Tente novamente em instantes.'
	String get carenciaErroTecnico => 'Não foi possível cancelar a exclusão neste momento. Tente novamente em instantes.';

	/// pt-BR: 'CONTA E ESCALADAS'
	String get secaoContaEscaladas => 'CONTA E ESCALADAS';

	/// pt-BR: 'APLICATIVO E COMUNIDADE'
	String get secaoAplicativoComunidade => 'APLICATIVO E COMUNIDADE';

	/// pt-BR: 'Sincronize sua caderneta na nuvem e participe com votos, alertas e comentários.'
	String get conviteLoginSubtitulo => 'Sincronize sua caderneta na nuvem e participe com votos, alertas e comentários.';
}

// Path: pico
class Translations$pico$pt_BR {
	Translations$pico$pt_BR.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt-BR: 'Compartilhar pico'
	String get compartilharTooltip => 'Compartilhar pico';

	/// pt-BR: 'Excluir guia'
	String get excluirGuiaTooltip => 'Excluir guia';

	/// pt-BR: 'Buscar boulder'
	String get buscarBoulderTooltip => 'Buscar boulder';

	/// pt-BR: 'Buscar via'
	String get buscarViaTooltip => 'Buscar via';

	/// pt-BR: 'Setores & Escaladas'
	String get cardSetoresTitulo => 'Setores & Escaladas';

	/// pt-BR: 'Explore setores, vias e boulders com filtros e mapas integrados'
	String get cardSetoresSubtitulo => 'Explore setores, vias e boulders com filtros e mapas integrados';

	/// pt-BR: 'Explorar Local'
	String get cardExplorarTitulo => 'Explorar Local';

	/// pt-BR: 'Como chegar, mapas gerais do croqui, clima e informações úteis.'
	String get cardExplorarSubtitulo => 'Como chegar, mapas gerais do croqui, clima e informações úteis.';

	/// pt-BR: 'Regras e recomendações'
	String get cardRegrasTitulo => 'Regras e recomendações';

	/// pt-BR: 'Normas de conduta ecológica, segurança básica, ética e boa convivência.'
	String get cardRegrasSubtitulo => 'Normas de conduta ecológica, segurança básica, ética e boa convivência.';

	/// pt-BR: 'Comunidade'
	String get cardComunidadeTitulo => 'Comunidade';

	/// pt-BR: 'Redes sociais, canal de Whatsapp, patrocinadores e comércio local.'
	String get cardComunidadeSubtitulo => 'Redes sociais, canal de Whatsapp, patrocinadores e comércio local.';

	/// pt-BR: 'Conheça os autores, colaboradores e agradecimentos.'
	String get cardCreditosSubtitulo => 'Conheça os autores, colaboradores e agradecimentos.';

	/// pt-BR: 'Voltar para o Mapa do Setor'
	String get voltarMapaSetor => 'Voltar para o Mapa do Setor';

	/// pt-BR: 'Croqui por {autores}'
	String croquiPor({required Object autores}) => 'Croqui por ${autores}';

	/// pt-BR: 'Informações do Local'
	String get infoLocal => 'Informações do Local';

	/// pt-BR: 'Nome'
	String get campoNome => 'Nome';

	/// pt-BR: 'Estado'
	String get campoEstado => 'Estado';

	/// pt-BR: 'Mais Informações'
	String get maisInfoSecao => 'Mais Informações';

	/// pt-BR: 'Mapas Gerais'
	String get mapasGerais => 'Mapas Gerais';

	/// pt-BR: 'Nenhum elemento disponível.'
	String get nenhumElemento => 'Nenhum elemento disponível.';

	/// pt-BR: 'Buscar boulder (ex: V4) ou setor...'
	String get buscarBoulderHint => 'Buscar boulder (ex: V4) ou setor...';

	/// pt-BR: 'Buscar escalada (ex: 7a) ou setor...'
	String get buscarEscaladaHint => 'Buscar escalada (ex: 7a) ou setor...';

	/// pt-BR: 'Dificuldade: {grau}'
	String dificuldadePrefixo({required Object grau}) => 'Dificuldade: ${grau}';

	/// pt-BR: 'Última atualização: Não informada'
	String get ultimaAtualizacaoNaoInformada => 'Última atualização: Não informada';

	/// pt-BR: 'Última atualização: Hoje às {hora}'
	String ultimaAtualizacaoHoje({required Object hora}) => 'Última atualização: Hoje às ${hora}';

	/// pt-BR: 'Última atualização: Ontem às {hora}'
	String ultimaAtualizacaoOntem({required Object hora}) => 'Última atualização: Ontem às ${hora}';

	/// pt-BR: 'Última atualização: {data} às {hora}'
	String ultimaAtualizacaoData({required Object data, required Object hora}) => 'Última atualização: ${data} às ${hora}';

	/// pt-BR: 'EXPLORAR O LOCAL'
	String get subExplorarTitulo => 'EXPLORAR O LOCAL';

	/// pt-BR: 'Apresentação geral e introdução ao local.'
	String get subIntroSubtitulo => 'Apresentação geral e introdução ao local.';

	/// pt-BR: 'Sobre o local'
	String get subSobreLocal => 'Sobre o local';

	/// pt-BR: 'História do complexo de montanha, conquistas pioneiras e curiosidades locais.'
	String get subSobreLocalSubtitulo => 'História do complexo de montanha, conquistas pioneiras e curiosidades locais.';

	/// pt-BR: 'Como chegar'
	String get subComoChegar => 'Como chegar';

	/// pt-BR: 'Instruções de acesso e navegação até a base da montanha.'
	String get subComoChegarSubtitulo => 'Instruções de acesso e navegação até a base da montanha.';

	/// pt-BR: 'Abrir no Google Maps'
	String get subAbrirMaps => 'Abrir no Google Maps';

	/// pt-BR: 'Ver localização e traçar rota até o pico.'
	String get subAbrirMapsSubtitulo => 'Ver localização e traçar rota até o pico.';

	/// pt-BR: 'Informações extras sobre o local.'
	String get subExtrasSubtitulo => 'Informações extras sobre o local.';

	/// pt-BR: 'COMUNIDADE'
	String get subComunidadeTitulo => 'COMUNIDADE';

	/// pt-BR: 'Informações'
	String get subInformacoes => 'Informações';

	/// pt-BR: 'Associação Local'
	String get subAssociacaoLocal => 'Associação Local';

	/// pt-BR: 'Parceiros'
	String get subParceiros => 'Parceiros';

	/// pt-BR: 'Comércio local'
	String get subComercioLocal => 'Comércio local';

	/// pt-BR: 'APOIE O PICO'
	String get subApoieTitulo => 'APOIE O PICO';

	/// pt-BR: 'Doação via Pix'
	String get subDoacaoPix => 'Doação via Pix';

	/// pt-BR: 'Ajude a comprar chapeletas e correntes de inox. Chave: {chave}'
	String subDoacaoPixSubtitulo({required Object chave}) => 'Ajude a comprar chapeletas e correntes de inox.\nChave: ${chave}';

	/// pt-BR: 'Chave PIX copiada para a área de transferência!'
	String get subPixCopiadoToast => 'Chave PIX copiada para a área de transferência!';

	/// pt-BR: 'Produtos do pico'
	String get subProdutos => 'Produtos do pico';

	/// pt-BR: 'Seja um patrocinador'
	String get subPatrocinador => 'Seja um patrocinador';

	/// pt-BR: 'Sua marca associada ética e ecologicamente à rocha.'
	String get subPatrocinadorSubtitulo => 'Sua marca associada ética e ecologicamente à rocha.';

	/// pt-BR: 'Envie uma informação'
	String get subEnviarInfo => 'Envie uma informação';

	/// pt-BR: 'Contribuir sugerindo novas vias ou correções.'
	String get subEnviarInfoSubtitulo => 'Contribuir sugerindo novas vias ou correções.';

	/// pt-BR: 'REGRAS E RECOMENDAÇÕES'
	String get regrasTitulo => 'REGRAS E RECOMENDAÇÕES';

	/// pt-BR: 'Nenhuma regra específica cadastrada para este local. Por favor, siga as normas de conduta ética e ambiental padrão.'
	String get regrasVazio => 'Nenhuma regra específica cadastrada para este local. Por favor, siga as normas de conduta ética e ambiental padrão.';

	/// pt-BR: 'Funcionalidades GPS em breve'
	String get gpsEmBreve => 'Funcionalidades GPS em breve';

	/// pt-BR: 'SETORES & ESCALADAS'
	String get setorTituloPagina => 'SETORES & ESCALADAS';

	/// pt-BR: 'Compartilhar setor'
	String get setorCompartilharTooltip => 'Compartilhar setor';

	/// pt-BR: 'Compartilhar grupo'
	String get setorCompartilharGrupoTooltip => 'Compartilhar grupo';

	/// pt-BR: 'Nenhum setor disponível.'
	String get setorNenhumSetorDisponivel => 'Nenhum setor disponível.';

	/// pt-BR: 'Nenhuma via disponível.'
	String get setorNenhumaViaDisponivel => 'Nenhuma via disponível.';

	/// pt-BR: 'Nenhum boulder disponível.'
	String get setorNenhumBoulderDisponivel => 'Nenhum boulder disponível.';

	/// pt-BR: 'Nenhum setor ou escalada cadastrado para este local no momento.'
	String get setorNenhumSetorCadastrado => 'Nenhum setor ou escalada cadastrado para este local no momento.';

	/// pt-BR: 'Nenhum setor encontrado com os filtros selecionados.'
	String get setorNenhumSetorFiltrado => 'Nenhum setor encontrado com os filtros selecionados.';

	/// pt-BR: 'Nenhuma escalada encontrada com os filtros selecionados.'
	String get setorNenhumaEscaladaFiltrada => 'Nenhuma escalada encontrada com os filtros selecionados.';

	/// pt-BR: 'Ver no croqui'
	String get setorVerNoCroqui => 'Ver no croqui';

	/// pt-BR: 'Abrir croqui do setor {nome}'
	String setorAbrirCroquiSemantics({required Object nome}) => 'Abrir croqui do setor ${nome}';

	/// pt-BR: 'PADRÃO'
	String get filtroPadrao => 'PADRÃO';

	/// pt-BR: 'Padrão'
	String get filtroPadraoMisto => 'Padrão';

	/// pt-BR: 'GRAU'
	String get filtroGrau => 'GRAU';

	/// pt-BR: 'Grau'
	String get filtroGrauMisto => 'Grau';

	/// pt-BR: 'ALFABÉTICO'
	String get filtroAlfabetico => 'ALFABÉTICO';

	/// pt-BR: 'Localização'
	String get filtroLocalizacao => 'Localização';

	/// pt-BR: 'Conquista (Autores)'
	String get filtroConquistaAutores => 'Conquista (Autores)';

	/// pt-BR: 'Apenas Clássicas (★)'
	String get filtroApenasClassicas => 'Apenas Clássicas (★)';

	/// pt-BR: 'Clássicas (★)'
	String get filtroClassicas => 'Clássicas (★)';

	/// pt-BR: 'Modalidade inativa'
	String get filtroModalidadeInativa => 'Modalidade inativa';

	/// pt-BR: 'Todos os graus ({min} a {max})'
	String filtroTodosGrausFaixa({required Object min, required Object max}) => 'Todos os graus (${min} a ${max})';

	/// pt-BR: 'Todos os graus'
	String get filtroTodosGraus => 'Todos os graus';

	/// pt-BR: 'Grau: {grau}'
	String filtroGrauUnico({required Object grau}) => 'Grau: ${grau}';

	/// pt-BR: 'Grau: {min} a {max}'
	String filtroGrauFaixa({required Object min, required Object max}) => 'Grau: ${min} a ${max}';

	/// pt-BR: 'a'
	String get filtroConectorA => 'a';

	/// pt-BR: 'Faixa de Grau (Vias)'
	String get filtroFaixaGrauVias => 'Faixa de Grau (Vias)';

	/// pt-BR: 'Faixa de Grau (Boulders)'
	String get filtroFaixaGrauBoulders => 'Faixa de Grau (Boulders)';

	/// pt-BR: 'Faixa de Grau'
	String get filtroFaixaGrau => 'Faixa de Grau';

	/// pt-BR: 'Adicionar setor ou grupo...'
	String get filtroAddSetorOuGrupo => 'Adicionar setor ou grupo...';

	/// pt-BR: 'Adicionar setor...'
	String get filtroAddSetor => 'Adicionar setor...';

	/// pt-BR: 'Todos os setores ou grupos adicionados'
	String get filtroTodosSetoresGruposAdd => 'Todos os setores ou grupos adicionados';

	/// pt-BR: 'Todos os setores adicionados'
	String get filtroTodosSetoresAdd => 'Todos os setores adicionados';

	/// pt-BR: 'Nenhum local nos filtros atuais'
	String get filtroNenhumLocalAtual => 'Nenhum local nos filtros atuais';

	/// pt-BR: 'Nenhum setor nos filtros atuais'
	String get filtroNenhumSetorAtual => 'Nenhum setor nos filtros atuais';

	/// pt-BR: 'Adicionar conquistador...'
	String get filtroAddConquistador => 'Adicionar conquistador...';

	/// pt-BR: 'Todos os conquistadores adicionados'
	String get filtroTodosConquistadoresAdd => 'Todos os conquistadores adicionados';

	/// pt-BR: 'Nenhum conquistador nos filtros atuais'
	String get filtroNenhumConquistadorAtual => 'Nenhum conquistador nos filtros atuais';

	/// pt-BR: 'Mapas Interativos ({n})'
	String croquiMapasInterativosContagem({required Object n}) => 'Mapas Interativos (${n})';

	/// pt-BR: 'Abrir Mapa Interativo'
	String get croquiAbrirMapaInterativo => 'Abrir Mapa Interativo';

	/// pt-BR: 'Croqui Interativo'
	String get croquiTituloPagina => 'Croqui Interativo';

	/// pt-BR: 'Mais Info'
	String get croquiMaisInfo => 'Mais Info';

	/// pt-BR: 'Ver mapas'
	String get croquiVerMapas => 'Ver mapas';

	/// pt-BR: 'Ir para Setor'
	String get croquiIrParaSetor => 'Ir para Setor';

	/// pt-BR: 'Ir para Grupo'
	String get croquiIrParaGrupo => 'Ir para Grupo';

	/// pt-BR: 'Centralizar imagem'
	String get croquiCentralizarTooltip => 'Centralizar imagem';

	/// pt-BR: '{atual} de {total}'
	String croquiPaginacaoDe({required Object atual, required Object total}) => '${atual} de ${total}';

	/// pt-BR: 'FILTROS'
	String get filtroSecaoFiltros => 'FILTROS';

	/// pt-BR: 'Modalidades'
	String get filtroModalidadesTitulo => 'Modalidades';

	/// pt-BR: 'Nenhuma escalada encontrada nos filtros atuais.'
	String get setorNenhumaEscaladaFiltrosAtuais => 'Nenhuma escalada encontrada nos filtros atuais.';

	/// pt-BR: '(one) {1 ativo} (other) {{n} ativos}'
	String filtrosAtivos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: '1 ativo',
		other: '${n} ativos',
	);
}

// Path: sistema
class Translations$sistema$pt_BR {
	Translations$sistema$pt_BR.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt-BR: 'MODO EXPERIMENTAL ATIVO'
	String get modoExperimentalAtivo => 'MODO EXPERIMENTAL ATIVO';

	/// pt-BR: 'SAIR'
	String get sair => 'SAIR';

	/// pt-BR: 'Sessão de Prévia Encerrada'
	String get sessaoPreviaEncerradaTitulo => 'Sessão de Prévia Encerrada';

	/// pt-BR: 'A conexão com o Editor Desktop foi finalizada. Como o modo de prévia é temporário, restauramos automaticamente o catálogo oficial do Aresta Climb para você continuar navegando.'
	String get sessaoPreviaEncerradaCorpo => 'A conexão com o Editor Desktop foi finalizada. Como o modo de prévia é temporário, restauramos automaticamente o catálogo oficial do Aresta Climb para você continuar navegando.';

	/// pt-BR: 'Fase Beta Aberta'
	String get faseBetaTitulo => 'Fase Beta Aberta';

	/// pt-BR: 'O Aresta Climb é uma iniciativa independente e está em desenvolvimento ativo com a comunidade de escaladores.'
	String get faseBetaIntro => 'O Aresta Climb é uma iniciativa independente e está em desenvolvimento ativo com a comunidade de escaladores.';

	/// pt-BR: 'Novos setores e croquis contínuos'
	String get faseBetaItem1Titulo => 'Novos setores e croquis contínuos';

	/// pt-BR: 'Nossa base de vias, croquis e mapas é expandida e atualizada frequentemente.'
	String get faseBetaItem1Corpo => 'Nossa base de vias, croquis e mapas é expandida e atualizada frequentemente.';

	/// pt-BR: 'Recursos em constante evolução'
	String get faseBetaItem2Titulo => 'Recursos em constante evolução';

	/// pt-BR: 'Filtros avançados, ferramentas de navegação e melhorias de performance estão a caminho.'
	String get faseBetaItem2Corpo => 'Filtros avançados, ferramentas de navegação e melhorias de performance estão a caminho.';

	/// pt-BR: 'Construção comunitária'
	String get faseBetaItem3Titulo => 'Construção comunitária';

	/// pt-BR: 'Sua experiência na rocha é essencial para identificarmos ajustes e priorizarmos o que importa.'
	String get faseBetaItem3Corpo => 'Sua experiência na rocha é essencial para identificarmos ajustes e priorizarmos o que importa.';

	/// pt-BR: 'Instagram Oficial'
	String get instagramOficial => 'Instagram Oficial';

	/// pt-BR: 'Comunidade no WhatsApp'
	String get comunidadeWhatsapp => 'Comunidade no WhatsApp';

	/// pt-BR: 'Enviar Sugestão'
	String get enviarSugestao => 'Enviar Sugestão';

	/// pt-BR: 'Aresta Climb v{versao} (Beta Aberto)'
	String rodapeVersaoBeta({required Object versao}) => 'Aresta Climb v${versao} (Beta Aberto)';

	/// pt-BR: 'Atualize o Aresta para voltar a baixar e sincronizar croquis.'
	String get atualizeParaBaixar => 'Atualize o Aresta para voltar a baixar e sincronizar croquis.';

	/// pt-BR: 'Atualização Recomendada: uma nova versão está disponível.'
	String get atualizacaoRecomendada => 'Atualização Recomendada: uma nova versão está disponível.';

	/// pt-BR: 'ATUALIZAR'
	String get atualizar => 'ATUALIZAR';

	/// pt-BR: 'ATUALIZAÇÃO NECESSÁRIA'
	String get atualizacaoNecessaria => 'ATUALIZAÇÃO\nNECESSÁRIA';

	/// pt-BR: 'Sua versão do Aresta é muito antiga e não é mais suportada. Para continuar usando o app e explorando croquis, por favor, atualize-o na loja.'
	String get versaoAntigaCorpo => 'Sua versão do Aresta é muito antiga e não é mais suportada. Para continuar usando o app e explorando croquis, por favor, atualize-o na loja.';

	/// pt-BR: 'ATUALIZAR AGORA'
	String get atualizarAgora => 'ATUALIZAR AGORA';

	/// pt-BR: 'Não foi possível conectar à sessão de prévia "{codigo}".'
	String previaFalhaConectar({required Object codigo}) => 'Não foi possível conectar à sessão de prévia "${codigo}".';

	/// pt-BR: 'Não foi possível encontrar a via ou setor correspondente ao código "{uid}". Verifique sua conexão à internet ou baixe o pico previamente.'
	String deepLinkNaoEncontrado({required Object uid}) => 'Não foi possível encontrar a via ou setor correspondente ao código "${uid}". Verifique sua conexão à internet ou baixe o pico previamente.';

	/// pt-BR: 'Verificando conexão com a internet...'
	String get migracaoVerificando => 'Verificando conexão com a internet...';

	/// pt-BR: 'Baixando novo catálogo de croquis...'
	String get migracaoBaixando => 'Baixando novo catálogo de croquis...';

	/// pt-BR: 'Não foi possível atualizar o banco de dados. Verifique sua conexão com a internet.'
	String get migracaoErro => 'Não foi possível atualizar o banco de dados. Verifique sua conexão com a internet.';

	/// pt-BR: 'ATUALIZAÇÃO DE BASE DE DADOS'
	String get migracaoTitulo => 'ATUALIZAÇÃO DE BASE DE DADOS';

	/// pt-BR: 'Esta nova versão do aplicativo inclui atualizações estruturais no catálogo de croquis e precisa sincronizar pela internet uma única vez.'
	String get migracaoCorpo => 'Esta nova versão do aplicativo inclui atualizações estruturais no catálogo de croquis e precisa sincronizar pela internet uma única vez.';

	/// pt-BR: 'Tentar Novamente'
	String get migracaoTentarNovamente => 'Tentar Novamente';

	/// pt-BR: 'Entrar no Modo Experimental?'
	String get confirmarPreviaTitulo => 'Entrar no Modo Experimental?';

	/// pt-BR: 'Você está prestes a conectar o aplicativo à sessão ou servidor experimental "{alvo}". Deseja continuar?'
	String confirmarPreviaCorpo({required Object alvo}) => 'Você está prestes a conectar o aplicativo à sessão ou servidor experimental "${alvo}". Deseja continuar?';
}

// Path: traducao_croqui
class Translations$traducao_croqui$pt_BR {
	Translations$traducao_croqui$pt_BR.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt-BR: 'Traduzido por IA'
	String get traduzidoPorIa => 'Traduzido por IA';

	/// pt-BR: 'Tradução pode estar desatualizada'
	String get traducaoDesatualizada => 'Tradução pode estar desatualizada';

	/// pt-BR: 'Ver original'
	String get verOriginal => 'Ver original';

	/// pt-BR: 'Ver tradução'
	String get verTraducao => 'Ver tradução';

	/// pt-BR: 'Original ({idioma})'
	String originalEm({required Object idioma}) => 'Original (${idioma})';

	/// pt-BR: 'Traduzido por IA · Ver original'
	String get seloIaComAcao => 'Traduzido por IA · Ver original';

	/// pt-BR: 'Tradução pode estar desatualizada · Ver original'
	String get seloDesatualizadaComAcao => 'Tradução pode estar desatualizada · Ver original';

	/// pt-BR: 'Original ({idioma}) · Ver tradução'
	String seloExibindoOriginalComAcao({required Object idioma}) => 'Original (${idioma}) · Ver tradução';
}

// Path: via
class Translations$via$pt_BR {
	Translations$via$pt_BR.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt-BR: 'CLÁSSICA'
	String get classica => 'CLÁSSICA';

	/// pt-BR: 'GRAU MÁXIMO'
	String get grauMaximo => 'GRAU MÁXIMO';

	/// pt-BR: 'GRAU OFICIAL'
	String get grauOficial => 'GRAU OFICIAL';

	/// pt-BR: 'CONSENSO DA COMUNIDADE'
	String get consensoComunidade => 'CONSENSO DA COMUNIDADE';

	/// pt-BR: 'Sem votos'
	String get semVotos => 'Sem votos';

	/// pt-BR: '{n} avaliações'
	String nAvaliacoes({required Object n}) => '${n} avaliações';

	/// pt-BR: 'DISTRIBUIÇÃO DE VOTOS ({n})'
	String distribuicaoVotos({required Object n}) => 'DISTRIBUIÇÃO DE VOTOS (${n})';

	/// pt-BR: 'Justo'
	String get grauJustoCurto => 'Justo';

	/// pt-BR: 'Grau Justo (0)'
	String get grauJustoZero => 'Grau Justo (0)';

	/// pt-BR: 'Justo ({grau})'
	String grauJustoComNota({required Object grau}) => 'Justo (${grau})';

	/// pt-BR: 'Registre sua ascensão para avaliar'
	String get registreParaAvaliar => 'Registre sua ascensão para avaliar';

	/// pt-BR: '{pct}% confirmam o grau'
	String confirmamGrauPct({required Object pct}) => '${pct}% confirmam o grau';

	/// pt-BR: '{pct}% sugerem {sinal}'
	String sugeremGrauPct({required Object pct, required Object sinal}) => '${pct}% sugerem ${sinal}';

	/// pt-BR: 'Linha #{n}'
	String linhaNumero({required Object n}) => 'Linha #${n}';

	/// pt-BR: 'VER NO CROQUI INTERATIVO'
	String get verNoCroquiInterativo => 'VER NO CROQUI INTERATIVO';

	/// pt-BR: 'Compartilhar escalada'
	String get compartilharTooltip => 'Compartilhar escalada';

	/// pt-BR: 'Reportar alerta de segurança'
	String get reportarAlertaTooltip => 'Reportar alerta de segurança';

	/// pt-BR: 'Alerta de segurança registrado!'
	String get alertaRegistradoToast => 'Alerta de segurança registrado!';

	/// pt-BR: 'Comentário atualizado!'
	String get comentarioAtualizadoToast => 'Comentário atualizado!';

	/// pt-BR: 'Comentário excluído.'
	String get comentarioExcluidoToast => 'Comentário excluído.';

	/// pt-BR: 'Ancoragem: {tipo}'
	String ancoragemPrefixo({required Object tipo}) => 'Ancoragem: ${tipo}';

	/// pt-BR: 'ENFIADAS ({n})'
	String enfiadasContagem({required Object n}) => 'ENFIADAS (${n})';

	/// pt-BR: '{n} prot.'
	String protecoesAbrev({required Object n}) => '${n} prot.';

	/// pt-BR: 'Móvel: {equip}'
	String movelPrefixo({required Object equip}) => 'Móvel: ${equip}';

	/// pt-BR: 'HISTÓRICO & CONQUISTA'
	String get historicoConquista => 'HISTÓRICO & CONQUISTA';

	/// pt-BR: 'CONQUISTADORES'
	String get conquistadores => 'CONQUISTADORES';

	/// pt-BR: 'ABERTURA'
	String get abertura => 'ABERTURA';

	/// pt-BR: 'MANUTENÇÃO'
	String get manutencao => 'MANUTENÇÃO';

	/// pt-BR: 'Apoie a Manutenção (Copiar Pix: {chave})'
	String apoieManutencaoPix({required Object chave}) => 'Apoie a Manutenção (Copiar Pix: ${chave})';

	/// pt-BR: 'Chave Pix copiada para a área de transferência!'
	String get pixManutencaoCopiadoToast => 'Chave Pix copiada para a área de transferência!';

	/// pt-BR: 'VÍDEOS & BETAS ({n})'
	String videosBetasContagem({required Object n}) => 'VÍDEOS & BETAS (${n})';

	/// pt-BR: 'BETAS DA COMUNIDADE ({n})'
	String betasComunidadeContagem({required Object n}) => 'BETAS DA COMUNIDADE (${n})';

	/// pt-BR: 'Editar comentário'
	String get editarComentarioTooltip => 'Editar comentário';

	/// pt-BR: 'Excluir comentário'
	String get excluirComentarioTooltip => 'Excluir comentário';

	/// pt-BR: 'Editar Comentário'
	String get editarComentarioTitulo => 'Editar Comentário';

	/// pt-BR: 'Atualize sua nota ou beta público nesta via.'
	String get editarComentarioSubtitulo => 'Atualize sua nota ou beta público nesta via.';

	/// pt-BR: 'Excluir Comentário?'
	String get excluirComentarioTitulo => 'Excluir Comentário?';

	/// pt-BR: 'Seu comentário público será removido permanentemente desta via.'
	String get excluirComentarioCorpo => 'Seu comentário público será removido permanentemente desta via.';

	/// pt-BR: 'Projeto'
	String get projeto => 'Projeto';

	/// pt-BR: 'Média {media}'
	String mediaPrefixo({required Object media}) => 'Média ${media}';

	/// pt-BR: 'Artificial {art} ({livre} em livre)'
	String artificialLivre({required Object art, required Object livre}) => 'Artificial ${art} (${livre} em livre)';

	/// pt-BR: 'Artificial {art}'
	String artificialPuro({required Object art}) => 'Artificial ${art}';

	/// pt-BR: 'Guia Oficial / Conquistador'
	String get guiaOficialConquistador => 'Guia Oficial / Conquistador';

	/// pt-BR: 'EXTENSÃO'
	String get specExtensao => 'EXTENSÃO';

	/// pt-BR: 'PAREDE'
	String get specParede => 'PAREDE';

	/// pt-BR: 'EXPOSIÇÃO'
	String get specExposicao => 'EXPOSIÇÃO';

	/// pt-BR: 'ENFIADAS'
	String get specEnfiadas => 'ENFIADAS';

	/// pt-BR: 'COMPRIMENTO'
	String get specComprimento => 'COMPRIMENTO';

	/// pt-BR: 'MAIOR ENFIADA'
	String get specMaiorEnfiada => 'MAIOR ENFIADA';

	/// pt-BR: 'DURAÇÃO'
	String get specDuracao => 'DURAÇÃO';

	/// pt-BR: 'TIPO'
	String get specTipo => 'TIPO';

	/// pt-BR: 'DISTÂNCIA'
	String get specDistancia => 'DISTÂNCIA';

	/// pt-BR: 'ALTURA'
	String get specAltura => 'ALTURA';

	/// pt-BR: 'PROTEÇÕES'
	String get specProtecoes => 'PROTEÇÕES';

	/// pt-BR: 'Descrição'
	String get secaoDescricao => 'Descrição';

	/// pt-BR: 'Peças Móveis'
	String get secaoPecasMoveis => 'Peças Móveis';

	/// pt-BR: 'Rack & Equipamento'
	String get secaoRackEquipamento => 'Rack & Equipamento';

	/// pt-BR: 'Descrição do Acesso'
	String get secaoDescricaoAcesso => 'Descrição do Acesso';

	/// pt-BR: 'Descrição da Ancoragem'
	String get secaoDescricaoAncoragem => 'Descrição da Ancoragem';

	/// pt-BR: 'Enfiada {n}'
	String enfiadaNumero({required Object n}) => 'Enfiada ${n}';

	/// pt-BR: 'Beta em {origem}'
	String betaEmOrigem({required Object origem}) => 'Beta em ${origem}';

	/// pt-BR: 'Assistir Vídeo Beta'
	String get assistirVideoBeta => 'Assistir Vídeo Beta';

	/// pt-BR: 'Vídeo'
	String get video => 'Vídeo';

	/// pt-BR: 'Em formação'
	String get consensoEmFormacao => 'Em formação';

	/// pt-BR: 'Mínimo de {minimo} votos ({atual}/{minimo})'
	String minimoVotosConsenso({required Object minimo, required Object atual}) => 'Mínimo de ${minimo} votos (${atual}/${minimo})';
}

// Path: comunidade.timeResumos
class Translations$comunidade$timeResumos$pt_BR {
	Translations$comunidade$timeResumos$pt_BR.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt-BR: 'Desenvolveu a experiência do aplicativo Aresta — incluindo o globo interativo 3D/2D e mapas offline de exploração, a navegação por picos, setores e croquis, o perfil e a caderneta do escalador, os alertas comunitários de segurança, o suporte multilíngue e as camadas de clima e fogo.'
	String get eduardo => 'Desenvolveu a experiência do aplicativo Aresta — incluindo o globo interativo 3D/2D e mapas offline de exploração, a navegação por picos, setores e croquis, o perfil e a caderneta do escalador, os alertas comunitários de segurança, o suporte multilíngue e as camadas de clima e fogo.';

	/// pt-BR: 'Conduziu o marketing, a divulgação e a frente de growth do Aresta — gerenciando o Instagram e o LinkedIn do projeto, criando a landing page em arestaclimb.com, documentando o direcionamento de produto e perfis de escaladores e escrevendo o estudo Aresta Intelligence sobre tipos de usuário e perspectivas futuras.'
	String get evandro => 'Conduziu o marketing, a divulgação e a frente de growth do Aresta — gerenciando o Instagram e o LinkedIn do projeto, criando a landing page em arestaclimb.com, documentando o direcionamento de produto e perfis de escaladores e escrevendo o estudo Aresta Intelligence sobre tipos de usuário e perspectivas futuras.';

	/// pt-BR: 'Deu forma à identidade visual e ao design de interface do Aresta — definindo a paleta de cores, criando o protótipo que estabeleceu o visual atual do aplicativo, conduzindo uma segunda rodada de prototipação com refinamentos de usabilidade e contribuindo com sugestões constantes de design por todo o app.'
	String get lorena => 'Deu forma à identidade visual e ao design de interface do Aresta — definindo a paleta de cores, criando o protótipo que estabeleceu o visual atual do aplicativo, conduzindo uma segunda rodada de prototipação com refinamentos de usabilidade e contribuindo com sugestões constantes de design por todo o app.';

	/// pt-BR: 'Arquitetou a base técnica ponta a ponta do ecossistema Aresta — desenvolvendo o motor de sincronização offline-first, os contratos de dados e APIs, os serviços de backend, o editor de croquis para desktop e web e as esteiras automatizadas do catálogo de escaladas e de integração contínua.'
	String get renato => 'Arquitetou a base técnica ponta a ponta do ecossistema Aresta — desenvolvendo o motor de sincronização offline-first, os contratos de dados e APIs, os serviços de backend, o editor de croquis para desktop e web e as esteiras automatizadas do catálogo de escaladas e de integração contínua.';
}

/// The flat map containing all translations for locale <pt-BR>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on Translations {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'alerta.prefixoSemantics' => ({required Object rotulo}) => 'Alerta: ${rotulo}',
			'alerta.faunaTitulo' => 'Fauna',
			'alerta.faunaDesc' => 'Abelhas, marimbondos, cobras, aves em ninho ou outros animais na via.',
			'alerta.rochaInstavelTitulo' => 'Rocha ou Agarra Instável',
			'alerta.rochaInstavelDesc' => 'Bloco solto, laca perigosa ou agarra prestes a quebrar.',
			'alerta.protecaoPrecariaTitulo' => 'Proteção Precária',
			'alerta.protecaoPrecariaDesc' => 'Chapeleta solta, corrosão severa ou ancoragem danificada.',
			'alerta.exposicaoTitulo' => 'Exposição E4+',
			'alerta.exposicaoDesc' => 'Lance exposto severo (E4+), risco de queda no chão ou proteção distante.',
			'alerta.criadoPorVoce' => 'CRIADO POR VOCÊ',
			'alerta.confirmadoMaisUm' => 'CONFIRMADO (+1)',
			'alerta.reportadoPorEm' => ({required Object autor, required Object data, required Object n}) => 'Reportado por ${autor} em ${data} • ${n}x confirmado',
			'alerta.entreParaConfirmar' => 'Entre na sua conta na aba Perfil para confirmar ou atualizar este alerta.',
			'alerta.aindaEstaLa' => 'Ainda está lá?',
			'alerta.naoJaResolveu' => 'Não, já resolveu',
			'alerta.reportadoPorVoceCheck' => '✓ Reportado por você',
			'alerta.confirmadoPorVoceCheck' => '✓ Confirmado por você',
			'alerta.simAindaEstaLa' => 'Sim, ainda está lá',
			'alerta.editarBtn' => 'Editar alerta',
			'alerta.excluirBtn' => 'Excluir alerta',
			'alerta.resolvidoToast' => 'Alerta marcado como resolvido.',
			'alerta.resolvidoNaViaToast' => ({required Object nome}) => 'Alerta em ${nome} marcado como resolvido.',
			'alerta.atualizadoToast' => 'Alerta atualizado!',
			'alerta.falhaAtualizarToast' => 'Não foi possível atualizar este alerta.',
			'alerta.excluidoToast' => 'Alerta excluído.',
			'alerta.editarModalTitulo' => 'Editar Alerta na Via',
			'alerta.reportarModalTitulo' => 'Reportar Alerta na Via',
			'alerta.editarModalSub' => 'Atualize a categoria ou o detalhe deste alerta de segurança.',
			'alerta.reportarModalSub' => 'Avise outros escaladores sobre riscos imediatos nesta linha.',
			'alerta.detalheLabel' => 'Detalhe rápido (opcional)',
			'alerta.detalheHint' => 'Ex.: Colmeia próxima à 3ª costura',
			'alerta.enviarBtn' => 'Enviar Alerta',
			'alerta.excluirModalTitulo' => 'Excluir Alerta?',
			'alerta.excluirModalCorpo' => 'Este alerta de segurança será removido permanentemente da via.',
			'alerta.resolvidoStatus' => 'Resolvido',
			'alerta.marcarResolvido' => 'Marcar resolvido',
			'alerta.ativoConfirmacoes' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n, one: 'Ativo • 1 confirmação', other: 'Ativo • ${n} confirmações', ), 
			'auth.entrarTitulo' => 'Entrar na sua conta',
			'auth.entrarSubtitulo' => 'Entre sem senha usando sua conta social ou um código de 6 dígitos enviado por e-mail para sincronizar sua caderneta.',
			'auth.continuarGoogle' => 'Continuar com o Google',
			'auth.continuarApple' => 'Continuar com a Apple',
			'auth.continuarEmail' => 'Continuar com e-mail',
			'auth.voltarOpcoesLogin' => 'Outras opções de entrada',
			'auth.emailLabel' => 'E-mail',
			'auth.aguardeSegundos' => ({required Object s}) => 'Aguarde ${s}s',
			'auth.receberCodigoEmail' => 'Receber código por e-mail',
			'auth.codigo6DigitosLabel' => 'Código de acesso',
			'auth.confirmarCodigo' => 'Confirmar código',
			'auth.reenviarComSegundos' => ({required Object s}) => 'Reenviar código (${s}s)',
			'auth.reenviarCodigo' => 'Reenviar código',
			'auth.usarOutroEmail' => 'Usar outro e-mail',
			'auth.limiteTemporario' => ({required Object s}) => 'Limite temporário atingido. Aguarde ${s}s para solicitar outro código.',
			'auth.codigoEnviadoPara' => ({required Object email}) => 'Enviamos um código de acesso para ${email}. Verifique sua caixa de entrada e spam.',
			'auth.erroEnviarCodigo' => 'Não foi possível enviar o código de acesso. Tente novamente.',
			'auth.erroValidarCodigo' => 'Não foi possível validar o código de acesso. Tente novamente.',
			'auth.erroGoogle' => 'Não foi possível entrar com o Google. Tente novamente.',
			'auth.semContaGoogleDispositivo' => 'Nenhuma conta Google encontrada neste aparelho. Adicione uma conta Google nas configurações do dispositivo ou entre com código por e-mail.',
			'auth.erroApple' => 'Não foi possível entrar com a Apple. Tente novamente.',
			'auth.semConexao' => 'Sem conexão com a internet. Verifique o sinal e tente novamente.',
			'auth.srvChaveInvalida' => 'Chave de acesso do servidor inválida. Tente novamente.',
			'auth.srvCodigoExpirado' => 'O código de acesso expirou ou é inválido.',
			'auth.srvEmailInvalido' => 'Informe um endereço de e-mail válido.',
			'auth.srvProvedorDesabilitado' => 'Provedor de autenticação não está habilitado no servidor.',
			'auth.srvCredencialInvalida' => 'Não foi possível validar a credencial nativa no servidor.',
			'auth.srvLimiteEnvio' => 'Limite de envio de códigos atingido. Aguarde alguns instantes e tente novamente.',
			'auth.srvSessaoExpirada' => 'Sua sessão expirou. Faça login novamente.',
			'auth.srvContaSuspensa' => 'Esta conta foi suspensa ou desativada.',
			'auth.srvCancelado' => 'Autenticação cancelada pelo escalador.',
			'auth.validacaoCodigo6Digitos' => 'Informe o código numérico de 6 a 8 dígitos enviado por e-mail.',
			'auth.servicoIndisponivel' => 'Serviço de autenticação indisponível no momento.',
			'auth.srvCooldownApos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n, one: 'Por motivos de segurança, você só pode solicitar um novo código após 1 segundo.', other: 'Por motivos de segurança, você só pode solicitar um novo código após ${n} segundos.', ), 
			'auth.srvCooldownCada' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n, one: 'Por motivos de segurança, você só pode solicitar um novo código a cada 1 segundo.', other: 'Por motivos de segurança, você só pode solicitar um novo código a cada ${n} segundos.', ), 
			'caderneta.estatClimaTituloPagina' => 'FONTES E VALIDAÇÃO DO CLIMA',
			'caderneta.estatClimaSubtituloHeroi' => 'A precisão da camada de clima e fogo está em validação contra estações meteorológicas (INMET) e pluviômetros (CEMADEN). Só publicaremos um índice de acerto quando ele puder ser reproduzido a partir dos dados.',
			'caderneta.estatClimaSecaoFontesTitulo' => 'FONTES ESPECÍFICAS UTILIZADAS',
			'caderneta.estatClimaGrupoFontesMeteo' => '4 FONTES METEOROLÓGICAS, PLUVIÔMETROS, RADAR E FOGO',
			'caderneta.estatClimaGrupoFontesNasa' => '3 RECURSOS PÚBLICOS DE MISSÕES DA NASA',
			'caderneta.estatClimaFonteRainViewerDesc' => 'Mosaico prioritário de radares Doppler terrestres (z=7, ~1,1 km/px) e máscara oficial de alcance para células convectivas reais.',
			'caderneta.estatClimaFonteCemadenDesc' => 'Rede nacional de pluviômetros automáticos de báscula em solo com leituras físicas a cada 10 minutos, cobrindo inclusive chuva rasa sob o feixe do radar.',
			'caderneta.estatClimaFonteInpeDesc' => 'Programa BDQueimadas do INPE para monitoramento diário de focos de calor nos biomas brasileiros.',
			'caderneta.estatClimaFonteFirmsDesc' => 'Sensores termais orbitais VIIRS (375 m) e MODIS (1 km) das missões Suomi NPP, NOAA-20 e Aqua/Terra.',
			'caderneta.estatClimaFonteSrtmDesc' => 'Shuttle Radar Topography Mission (30 m pré-processado offline + Supabase) para altimetria real, sombreamento e curvas de nível.',
			'caderneta.estatClimaFonteBlueMarbleDesc' => 'Mosaico orbital terrestre Next Generation da NASA empregado na textura satelital do globo.',
			'caderneta.estatClimaAvisoFinal' => 'Microclimas de parede, infiltração em fissuras, orientação solar e vento local alteram a secagem real da rocha. Sempre avalie as condições presencialmente.',
			'caderneta.tituloPagina' => 'MINHA CADERNETA',
			'caderneta.ascensaoAtualizadaToast' => 'Ascensão atualizada na caderneta!',
			'caderneta.viaIndisponivelOffline' => 'Via não disponível offline no momento.',
			'caderneta.totalCadenas' => 'Total de Cadenas',
			'caderneta.taxaAVistaFlash' => 'Taxa À Vista/Flash',
			'caderneta.maiorGrauVias' => 'Maior Grau (Vias)',
			'caderneta.maiorGrauBoulders' => 'Maior Grau (Boulders)',
			'caderneta.piramideTitulo' => 'Pirâmide de Graduação',
			'caderneta.nenhumaAscensaoModalidade' => 'Nenhuma ascensão registrada nesta modalidade.',
			'caderneta.historicoContagem' => ({required Object n}) => 'Histórico de Ascensões (${n})',
			'caderneta.meusAlertasContagem' => ({required Object n}) => 'Meus Alertas na Rocha (${n})',
			'caderneta.nenhumaAscensaoAinda' => 'Nenhuma ascensão registrada ainda',
			'caderneta.nenhumaAscensaoSub' => 'Suas cadenas salvas nas páginas das vias aparecerão aqui.',
			'caderneta.editarAscensaoTooltip' => 'Editar ascensão',
			'caderneta.excluirAscensaoTooltip' => 'Excluir ascensão',
			'caderneta.excluirAscensaoTitulo' => 'Excluir Ascensão?',
			'caderneta.excluirAscensaoCorpo' => 'Esta ação removerá este registro esportivo permanentemente da sua caderneta.',
			'caderneta.estiloEsportivoLabel' => 'Estilo Esportivo',
			'caderneta.tentativasPegasLabel' => 'Tentativas / Pegas',
			'caderneta.dataAscensaoLabel' => 'Data da Ascensão',
			'caderneta.notasPrivadasLabel' => 'Notas Privadas (Crux / Métodos)',
			'caderneta.notasPrivadasHint' => 'Ex: Crux no 3º grampo com calcanhar esquerdo, levar costura longa...',
			'caderneta.cadenaSalvaToast' => 'Cadena salva na caderneta!',
			'caderneta.tentativaSalvaToast' => 'Tentativa salva na caderneta!',
			'caderneta.contribuicaoPublica' => 'CONTRIBUIÇÃO PÚBLICA',
			'caderneta.percepcaoGrau' => 'Percepção do grau técnico da linha:',
			'caderneta.betaOpcionalLabel' => 'Beta da Comunidade (opcional)',
			'caderneta.betaOpcionalHint' => 'Ex.: Costura 3 longa; boa leitura pela esquerda no crux.',
			'caderneta.conecteParaContribuir' => 'Conecte sua conta na aba Perfil para enviar votos e dicas públicas ao guia comunitário.',
			'caderneta.editarModalTitulo' => 'Editar Ascensão',
			'caderneta.registrarModalTitulo' => 'Registrar Ascensão',
			'caderneta.salvarEContribuir' => 'Salvar Cadena & Contribuir',
			'caderneta.salvarNaCaderneta' => 'Salvar na Caderneta',
			'caderneta.encadenadaEm' => ({required Object data, required Object estilo}) => 'Encadenada em ${data} (${estilo})',
			'caderneta.tentativaEm' => ({required Object data}) => 'Tentativa em ${data}',
			'caderneta.novaAscensaoBtn' => 'Nova Ascensão / Tentativa',
			'caderneta.registrarCadenaBtn' => 'Registrar Cadena / Tentativa',
			'caderneta.verNaCaderneta' => 'Ver na caderneta',
			'caderneta.votoGrauSomenteCadena' => 'Registre uma cadena (À Vista, Flash ou Trabalhado) para votar na dificuldade da via.',
			'clima.seco' => 'Seco',
			'clima.possivelmenteUmido' => 'Possivelmente úmido',
			'clima.rochaSecaSemChuva' => 'Provavelmente seco · Sem chuva próxima (4 dias)',
			'clima.chuvaProximaHoje' => ({required Object data}) => 'chuva próxima hoje (${data})',
			'clima.notaJanelaQuatroDias' => 'Janela conservadora de 4 dias reiniciada a cada chuva na região. Confira a rocha no local.',
			'clima.notaEstimativaSatelite' => 'Baseado em pluviômetro e radar — infiltrações locais podem variar.',
			'clima.semMedicao' => 'Sem medição',
			'clima.notaSemMedicao' => 'Nenhum pluviômetro ou radar mediu chuva neste pico. Confira a rocha no local.',
			'clima.historicoTitulo' => 'Chuva medida nos últimos 14 dias',
			'clima.historicoTotal' => ({required Object mm, required Object medidos, required Object dias}) => '${mm} mm em ${medidos} de ${dias} dias medidos',
			'clima.historicoMaiorDia' => ({required Object mm, required Object data}) => 'Maior dia: ${mm} mm (${data})',
			'clima.historicoFonte' => ({required Object estacao, required Object km}) => 'Pluviômetro CEMADEN • ${estacao} • ${km} km',
			'clima.historicoSemPluviometro' => 'Sem pluviômetro próximo — histórico indisponível para este pico',
			'clima.historicoEmFormacao' => ({required Object data}) => 'Histórico em formação desde ${data}',
			'clima.historicoAindaIndisponivel' => 'O histórico de chuva medida ainda não está disponível para este pico.',
			'clima.historicoAtualizadoEm' => ({required Object data}) => 'Atualizado em ${data}',
			'clima.historicoDiaSemMedicao' => 'Dias hachurados: sem medição',
			'clima.chuva24h' => ({required Object mm}) => 'Últimas 24 h: ${mm} mm',
			'clima.historicoResumoCompacto' => ({required Object mm}) => '${mm} mm medidos em 14 dias',
			'clima.chuvaFraca' => 'Chuva fraca',
			'clima.chuvaModerada' => 'Chuva moderada',
			'clima.chuvaForte' => 'Chuva forte',
			'clima.tempestadeSevera' => 'Tempestade severa',
			'clima.focoIsolado' => 'Foco térmico isolado',
			'clima.focoQueimada' => 'Foco de queimada',
			'clima.incendioAtivo' => 'Incêndio ativo',
			'clima.incendioSevero' => 'Incêndio severo',
			'clima.contagemDias' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n, one: '1 dia', other: '${n} dias', ), 
			'clima.chuvaProximaDias' => ({required num n, required Object data}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n, one: 'chuva próxima há 1 dia (${data})', other: 'chuva próxima há ${n} dias (${data})', ), 
			'compartilhamento.confiraPico' => ({required Object pico, required Object loc, required Object url}) => 'Confira o croqui de ${pico}${loc} no Aresta:\n${url}',
			'compartilhamento.confiraGrupo' => ({required Object grupo, required Object pico, required Object url}) => 'Confira ${grupo}, em ${pico}, no Aresta:\n${url}',
			'compartilhamento.confiraSetor' => ({required Object setor, required Object pico, required Object url}) => 'Confira ${setor}, em ${pico}, no Aresta:\n${url}',
			'compartilhamento.confiraEscalada' => ({required Object via, required Object grau, required Object setor, required Object pico, required Object url}) => 'Confira ${via}${grau}${setor}, em ${pico}, no Aresta:\n${url}',
			'compartilhamento.modalTitulo' => 'Compartilhar',
			'compartilhamento.modalSubtitulo' => 'Escolha entre card visual para Stories ou link clicável',
			'compartilhamento.btnImagemStories' => 'Compartilhar Imagem (Stories)',
			'compartilhamento.btnLinkRapido' => 'Compartilhar Link (WhatsApp)',
			'compartilhamento.linkCopiadoParaStoriesToast' => 'Link copiado! Cole na figurinha de Link nos Stories se quiser.',
			'compartilhamento.acaoToastCaderneta' => 'Compartilhar',
			'compartilhamento.seloAscensaoTooltip' => 'Compartilhar conquista',
			'compartilhamento.cardTipoPico' => 'PICO DE ESCALADA',
			'compartilhamento.cardTipoGrupo' => 'GRUPO DE SETORES',
			'compartilhamento.cardTipoSetor' => 'SETOR DE ESCALADA',
			'compartilhamento.cardFaixaGraus' => ({required Object faixa}) => 'Graus ${faixa}',
			'compartilhamento.cardContagemSetores' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n, one: '1 setor', other: '${n} setores', ), 
			'compartilhamento.cardContagemEscaladas' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n, one: '1 escalada', other: '${n} escaladas', ), 
			'comum.seletorIdiomaTitulo' => 'IDIOMA DO APLICATIVO',
			'comum.seletorIdiomaSubtitulo' => 'Escolha o idioma exibido em todas as telas do Aresta Climb.',
			'comum.seletorIdiomaTooltip' => 'Alternar idioma do aplicativo',
			'comum.voltar' => 'Voltar',
			'comum.segureParaInicio' => 'Segure para ir ao início',
			'comum.fechar' => 'Fechar',
			'comum.cancelar' => 'Cancelar',
			'comum.cancelarCaixaAlta' => 'CANCELAR',
			'comum.salvar' => 'Salvar',
			'comum.salvarAlteracoes' => 'Salvar Alterações',
			'comum.excluir' => 'Excluir',
			'comum.excluirCaixaAlta' => 'EXCLUIR',
			'comum.entendi' => 'ENTENDI',
			'comum.tentarNovamente' => 'Tentar novamente',
			'comum.desfazer' => 'Desfazer',
			'comum.limpar' => 'Limpar',
			'comum.aplicar' => 'Aplicar',
			'comum.semNome' => 'Sem Nome',
			'comum.semNomeCaixaAlta' => 'SEM NOME',
			'comum.localDesconhecido' => 'LOCAL DESCONHECIDO',
			'comum.pico' => 'Pico',
			'comum.setor' => 'Setor',
			'comum.grupo' => 'Grupo',
			'comum.offline' => 'Offline',
			'comum.salvoOffline' => 'Salvo offline',
			'comum.salvoOfflineCaixaAlta' => 'SALVO OFFLINE',
			'comum.catalogo' => 'Catálogo',
			'comum.abrindo' => ({required Object titulo}) => 'Abrindo ${titulo}...',
			'comum.baixando' => ({required Object nome}) => 'Baixando ${nome}...',
			'comum.baixadoSucesso' => ({required Object nome}) => '${nome} baixado',
			'comum.salvoOfflineToast' => ({required Object nome}) => '${nome} salvo offline!',
			'comum.falhaBaixar' => ({required Object nome}) => 'Falha ao baixar ${nome}',
			'comum.semConexao' => 'Sem conexão com a internet.',
			'comum.erroAbrirLink' => 'Erro ao abrir o link.',
			'comum.linkCopiado' => 'Link copiado!',
			'comum.abrirLink' => 'ABRIR LINK',
			'comum.acessar' => 'ACESSAR ',
			'comum.verificandoAtualizacoes' => 'Verificando atualizações...',
			'comum.erroVerificarAtualizacoes' => 'Erro ao verificar atualizações. Tente novamente mais tarde.',
			'comum.concluidoComFalhas' => ({required Object falhas}) => 'Concluído com falhas: ${falhas}',
			'comum.catalogoAtualizadoSucesso' => 'Catálogo atualizado com sucesso!',
			'comum.catalogoJaAtualizado' => 'Catálogo já está atualizado.',
			'comum.nenhumCroquiPrecisavaAtualizar' => 'Nenhum croqui precisava ser atualizado.',
			'comum.croquisAtualizados' => 'Croquis foram atualizados!',
			'comum.sincronizandoServing' => 'Sincronizando com o serving...',
			'comum.semConexaoServing' => 'Sem conexão com o serving.',
			'comum.erroSincronizarServing' => 'Erro ao sincronizar com o serving. Tente novamente mais tarde.',
			'comum.sincronizadoComFalhas' => ({required Object falhas}) => 'Sincronizado com falhas em: ${falhas}',
			'comum.catalogoAtualizadoServing' => 'Catálogo atualizado com o serving!',
			'comum.catalogoJaRecenteServing' => 'Catálogo já está na versão mais recente do serving.',
			'comum.versaoDesatualizadaToast' => 'Sua versão do Aresta está desatualizada. Atualize para continuar baixando croquis.',
			'comum.guiaAtualizadoToast' => ({required Object nome}) => 'O guia de ${nome} foi atualizado!',
			'comum.erroSincronizarDadosToast' => 'Erro ao sincronizar os dados. Tente novamente mais tarde.',
			'comum.croquisBaixadosAtualizadosToast' => 'Seus croquis baixados foram atualizados!',
			'comum.atualizadoAgora' => 'atualizado agora',
			'comum.enviarFeedbackTooltip' => 'Enviar Feedback/Bug',
			'comum.feedbackIndisponivelDev' => 'Envio de feedback indisponível neste ambiente de desenvolvimento.',
			'comum.sincronizarServingTooltip' => 'Sincronizar com serving',
			'comum.buscarPicosHint' => 'Buscar picos para escalar...',
			'comum.mapaGeral' => 'Mapa Geral',
			'comum.fecharCaixaAlta' => 'FECHAR',
			'comum.notifBaixandoPct' => ({required Object pct}) => 'Baixando... ${pct}%',
			'comum.notifCroquiSalvoOffline' => '✓ Croqui salvo para uso offline.',
			'comum.notifFalhaBaixarCroqui' => 'Falha ao baixar croqui. Verifique sua conexão.',
			'comum.aplicarResultados' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n, one: 'Aplicar (1 resultado)', other: 'Aplicar (${n} resultados)', ), 
			'comum.atualizadoHaAnos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n, one: 'atualizado há 1 ano', other: 'atualizado há ${n} anos', ), 
			'comum.atualizadoHaMeses' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n, one: 'atualizado há 1 mês', other: 'atualizado há ${n} meses', ), 
			'comum.atualizadoHaDias' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n, one: 'atualizado há 1 dia', other: 'atualizado há ${n} dias', ), 
			'comum.atualizadoHaHoras' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n, one: 'atualizado há 1 hora', other: 'atualizado há ${n} horas', ), 
			'comum.atualizadoHaMinutos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n, one: 'atualizado há 1 minuto', other: 'atualizado há ${n} minutos', ), 
			'comunidade.sobreTimeTitulo' => 'SOBRE O TIME',
			'comunidade.sobreTimeSub' => 'Conheça os desenvolvedores e colaboradores do projeto Aresta.',
			'comunidade.whatsappTitulo' => 'GRUPO DO WHATSAPP',
			'comunidade.whatsappSub' => 'Participe para tirar dúvidas, dar ideias e receber avisos do Aresta.',
			'comunidade.instagramTitulo' => 'INSTAGRAM OFICIAL',
			'comunidade.instagramSub' => 'Acompanhe as últimas novidades, atualizações e bastidores do aplicativo.',
			'comunidade.linkedinTitulo' => 'LINKEDIN DO PROJETO',
			'comunidade.linkedinSub' => 'Acompanhe novidades, nosso crescimento e o lado corporativo do Aresta.',
			'comunidade.githubTitulo' => 'GITHUB DO ARESTA',
			'comunidade.githubSub' => 'Acesse o perfil com os repositórios do github.',
			'comunidade.termosTitulo' => 'Termos de Uso e Privacidade',
			'comunidade.termosSub' => 'Controle voluntário de riscos e diretrizes de privacidade offline.',
			'comunidade.rodapeVersao' => ({required Object versao}) => 'Aresta Climb v${versao} • Beta Aberto',
			'comunidade.iniciativaLivre' => 'Uma iniciativa independente pelo montanhismo livre do Brasil.',
			'comunidade.termosModalHeader' => 'TERMOS E PRIVACIDADE',
			'comunidade.politicaModalHeader' => 'POLÍTICA DE PRIVACIDADE',
			'comunidade.timeConhecaSubtitulo' => 'QUEM MANTÉM O ARESTA',
			'comunidade.timeToqueFotoLinhaTempo' => 'Toque em uma pessoa para conhecer sua participação no projeto',
			'comunidade.timePeriodoAtividade' => ({required Object inicio, required Object fim}) => 'No projeto de ${inicio} a ${fim}',
			'comunidade.timePeriodoAtePresente' => ({required Object inicio}) => 'No projeto desde ${inicio} até o presente',
			'comunidade.timePresente' => 'presente',
			'comunidade.timeFecharLinhaTempo' => 'Fechar detalhes',
			'comunidade.timeAreaCodigo' => 'Código',
			'comunidade.timeAreaDesign' => 'Design',
			'comunidade.timeAreaMarketing' => 'Marketing',
			'comunidade.timeAreaGrowth' => 'Growth',
			'comunidade.timeOutrosContribuidoresTitulo' => 'OUTROS CONTRIBUIDORES',
			'comunidade.timeOutrosContribuidoresSubtitulo' => 'Pessoas que contribuíram em fases anteriores da construção do Aresta.',
			'comunidade.timeMantenedoresTitulo' => 'MANTENEDORES E AUTORES DE CROQUIS',
			'comunidade.timeMantenedoresSubtitulo' => 'Conquistadores, autores e associações locais que mapeiam, equipam e cuidam dos picos catalogados no Aresta.',
			'comunidade.timeMantenedoresReivindicar' => 'É autor de um croqui? Saiba como assumir a revisão oficial',
			'comunidade.timeMantenedoresVerTodos' => ({required Object n}) => 'Ver todos os ${n} croquis',
			'comunidade.timeMantenedoresMostrarMenos' => 'Mostrar menos',
			'comunidade.timeResumos.eduardo' => 'Desenvolveu a experiência do aplicativo Aresta — incluindo o globo interativo 3D/2D e mapas offline de exploração, a navegação por picos, setores e croquis, o perfil e a caderneta do escalador, os alertas comunitários de segurança, o suporte multilíngue e as camadas de clima e fogo.',
			'comunidade.timeResumos.evandro' => 'Conduziu o marketing, a divulgação e a frente de growth do Aresta — gerenciando o Instagram e o LinkedIn do projeto, criando a landing page em arestaclimb.com, documentando o direcionamento de produto e perfis de escaladores e escrevendo o estudo Aresta Intelligence sobre tipos de usuário e perspectivas futuras.',
			'comunidade.timeResumos.lorena' => 'Deu forma à identidade visual e ao design de interface do Aresta — definindo a paleta de cores, criando o protótipo que estabeleceu o visual atual do aplicativo, conduzindo uma segunda rodada de prototipação com refinamentos de usabilidade e contribuindo com sugestões constantes de design por todo o app.',
			'comunidade.timeResumos.renato' => 'Arquitetou a base técnica ponta a ponta do ecossistema Aresta — desenvolvendo o motor de sincronização offline-first, os contratos de dados e APIs, os serviços de backend, o editor de croquis para desktop e web e as esteiras automatizadas do catálogo de escaladas e de integração contínua.',
			'configuracoes.titulo' => 'Configurações',
			'configuracoes.idiomaTitulo' => 'IDIOMA',
			'configuracoes.idiomaSubtitulo' => 'Altere instantaneamente o idioma de toda a interface do aplicativo.',
			'configuracoes.aparenciaTitulo' => 'APARÊNCIA',
			'configuracoes.aparenciaSub' => 'Personalize o tema do aplicativo.',
			'configuracoes.escolherTemaManual' => 'Escolher tema manualmente',
			'configuracoes.temaEscuro' => 'ESCURO',
			'configuracoes.perfilCadernetaTitulo' => 'PERFIL E CADERNETA',
			'configuracoes.perfilCadernetaSub' => 'Exiba ou oculte seu perfil e o registro de cadenas nas vias sem apagar seus dados locais.',
			'configuracoes.exibirPerfilSwitch' => 'Exibir Perfil e Caderneta nas telas',
			'configuracoes.exploracaoClimaBetaTitulo' => 'MAPA 3D E CLIMA (EXPERIMENTAL)',
			'configuracoes.exploracaoClimaBetaSub' => 'Substitui o mapa clássico pelo novo mapa 3D/2D experimental com radar de clima e fogo na aba Explorar e ativa o indicador de umidade na tela do pico.',
			'configuracoes.exploracaoClimaBetaSwitch' => 'Ativar novo Explorar e indicador de umidade',
			'configuracoes.conectarEditorTitulo' => 'Conectar Editor',
			'configuracoes.conectarEditorInstrucao' => 'Digite o código de 8 caracteres gerado no Editor ou escaneie o QR Code.',
			'configuracoes.conectarEditorHint' => 'ex: k9x2-p83a ou URL completa',
			'configuracoes.escanearQrBtn' => 'ESCANEAR QR CODE',
			'configuracoes.comoFuncionaEditor' => 'Como funciona o Editor Desktop? Saiba mais',
			'configuracoes.conectarBtn' => 'CONECTAR',
			'configuracoes.modoExperimentalTitulo' => 'MODO EXPERIMENTAL / PRÉVIA',
			'configuracoes.modoExperimentalSub' => 'Visualizando croquis sincronizados em tempo real com o Editor Desktop.',
			'configuracoes.voltarModoOficialBtn' => 'VOLTAR PARA MODO OFICIAL',
			'configuracoes.modoOficialTitulo' => 'MODO OFICIAL',
			'configuracoes.modoOficialSub' => 'Conectado à base oficial do Aresta Climb. Você pode conectar ao Editor Desktop para testar novos croquis em tempo real.',
			'configuracoes.conectarEditorPreviaBtn' => 'CONECTAR AO EDITOR / PRÉVIA',
			'configuracoes.comoFazerSaibaMais' => 'Como fazer? Saiba mais',
			'configuracoes.voltandoOficialToast' => 'Voltando ao repositório oficial...',
			'configuracoes.reativandoExpToast' => 'Reativando dados experimentais locais...',
			'configuracoes.reativarExpBtn' => 'REATIVAR MODO EXPERIMENTAL',
			'configuracoes.apagarTudoTitulo' => 'Apagar Tudo?',
			'configuracoes.apagarTudoCorpo' => 'Isso apagará permanentemente todo o índice experimental e todos os picos baixados nesse modo. Deseja continuar?',
			'configuracoes.apagarTudoBtn' => 'APAGAR TUDO',
			'configuracoes.ambienteExpLimpoToast' => 'Ambiente experimental limpo.',
			'configuracoes.limparExpBtn' => 'LIMPAR DADOS EXPERIMENTAIS',
			'configuracoes.conectadoEditorToast' => 'Conectado ao repositório editor!',
			'configuracoes.erroIndiceStatus' => ({required Object status}) => 'Erro: Não foi possível acessar o índice (Status ${status})',
			'configuracoes.erroConexaoUrl' => 'Erro de conexão: Verifique a URL',
			'configuracoes.testarObsolescenciaBtn' => 'TESTAR ALERTA DE OBSOLESCÊNCIA',
			'configuracoes.testarBloqueioBtn' => 'TESTAR TELA DE BLOQUEIO',
			'explorar.viagemSheetTitulo' => 'Estimativa de viagem',
			'explorar.viagemSheetTempoMedioRotulo' => 'Tempo médio (fluxo normal)',
			'explorar.viagemSheetDistanciaEstradaRotulo' => 'Distância por estrada',
			'explorar.viagemSheetNotaExplicativa' => 'Calculado offline pelas vias e limites do OpenStreetMap a partir da sua localização atual. Não considera trânsito em tempo real — em horários de pico o trajeto pode levar mais tempo.',
			'explorar.viagemSheetVerTransitoMapsBtn' => 'Ver trânsito no Google Maps',
			'explorar.viagemSheetFecharBtn' => 'Entendi',
			'explorar.buscaHint' => 'Buscar pico, cidade ou via...',
			'explorar.trocarServing' => 'Trocar serving',
			'explorar.ateKm' => ({required Object km}) => 'Até ${km} km',
			'explorar.viasBrasileiro' => 'Vias (Brasileiro)',
			'explorar.boulderEscalaV' => 'Boulder (Escala V)',
			'explorar.filtrosOrdenacao' => 'Filtros e Ordenação',
			'explorar.ordenacaoSecao' => 'ORDENAÇÃO',
			'explorar.maisProximos' => 'Mais próximos',
			'explorar.alfabeticoAZ' => 'Alfabético (A-Z)',
			'explorar.maisEscaladas' => 'Mais escaladas',
			'explorar.modalidadesSecao' => 'MODALIDADES',
			'explorar.dificuldadeSecao' => 'DIFICULDADE NO CATÁLOGO',
			'explorar.alcanceSecao' => 'ALCANCE E DISPONIBILIDADE',
			'explorar.salvosOffline' => 'Salvos Offline',
			'explorar.verNPicos' => ({required Object total}) => 'Ver ${total} picos',
			'explorar.modoMapa' => 'Mapa',
			'explorar.modoDividir' => 'Dividir',
			'explorar.modoLista' => 'Lista',
			'explorar.contagemPicos' => ({required Object n}) => '${n} PICOS',
			'explorar.verNoMapa' => 'VER NO MAPA',
			'explorar.nenhumPicoEncontrado' => 'Nenhum pico encontrado.',
			'explorar.setorPrincipal' => 'Setor Principal',
			'explorar.acimaDoMar' => ({required Object metros}) => '${metros} m acima do mar',
			'explorar.botaoClimaMapa' => 'Clima e Fogo',
			'explorar.avisoClimaTitulo' => 'Aviso de uso',
			'explorar.avisoClimaCorpo' => 'O Aresta combina 3 fontes observadas de radar, pluviômetros e focos de calor (RainViewer, CEMADEN e INPE BDQueimadas) e 3 recursos públicos de missões da NASA (FIRMS VIIRS/MODIS, SRTM 30m e Blue Marble), atualizados a cada 10 minutos. Ainda estamos validando a precisão dessas informações contra estações independentes. Use esta ferramenta como referência, e não como verdade absoluta.',
			'explorar.avisoClimaConfirmar' => 'OK, exibir no mapa',
			'explorar.botaoVerEstatisticasClima' => 'Ver fontes',
			'explorar.climaAtualizadoAgora' => 'Atualizado agora',
			'explorar.climaAtualizadoHaMin' => ({required Object min}) => 'Atualizado há ${min} min',
			'explorar.climaDadosAntigosHaMin' => ({required Object min}) => 'Dados defasados (${min} min)',
			'explorar.climaRadarIndisponivelDesde' => ({required Object hora}) => 'Radar indisponível desde ${hora}',
			'feedback.perguntaTipo' => 'Sobre o que é a sugestão?',
			'feedback.sobreCroqui' => 'Sobre o Croqui',
			'feedback.sobreApp' => 'Sobre o App',
			'feedback.hintDescricao' => 'Descreva o problema ou sugestão...',
			'feedback.avisoPublico' => 'Feedback público. Nenhum dado pessoal é exposto.',
			'feedback.enviarBtn' => 'Enviar',
			'feedback.navegar' => 'Navegar',
			'feedback.desenhar' => 'Desenhar',
			'feedback.recebidoObrigado' => 'Feedback recebido! Muito obrigado por ajudar a melhorar o app.',
			'feedback.indisponivelSemAtestacao' => 'Verificação automática indisponível neste sistema Android modificado. Envie seu relato pelos canais da nossa comunidade (WhatsApp ou GitHub)!',
			'home.configuracoesTooltip' => 'Configurações',
			'home.sincronizarTooltip' => 'Sincronizar catálogo e croquis',
			'home.boasVindas' => 'BEM VINDO!',
			'home.boraPraPedra' => 'BORA PRA PEDRA?',
			'home.descricaoHeroi' => 'O guia definitivo para facilitar a sua escalada. Explore setores, vias e boulders locais e salve os croquis para acessar totalmente offline.',
			'home.buscaHint' => 'Buscar picos, setores ou vias...',
			'home.erroAbrirSalvo' => 'Erro ao abrir o croqui salvo. Tente sincronizar novamente.',
			'home.croquiNaoSalvoOffline' => 'Este croqui ainda não está salvo offline. Conecte-se à internet para abri-lo.',
			'home.maisProximosTitulo' => 'MAIS PRÓXIMOS DE VOCÊ',
			'home.permitaLocalizacao' => 'Permita o acesso à localização para ver os picos mais próximos de você.',
			'home.permitirLocalizacaoBtn' => 'Permitir Localização',
			'home.aguardandoGps' => 'Aguardando sinal de GPS...',
			'home.nenhumPicoLocalizado' => 'Nenhum pico com localização encontrada.',
			'home.verMais' => 'VER MAIS',
			'home.comoFunciona' => 'COMO FUNCIONA',
			'home.guiaRapidoTitulo' => 'GUIA RÁPIDO DO ARESTA',
			'home.guiaRapidoSubtitulo' => 'Tudo o que você precisa pra sair do app direto pro paredão.',
			'home.passo1Titulo' => 'ENCONTRE O PICO',
			'home.passo1Desc' => 'Veja o tempo de viagem no carrossel ou explore o Globo 3D/2D com relevo, seu GPS ao vivo, radar de chuva e nível de umidade da rocha.',
			'home.passo2Titulo' => 'SALVE OFFLINE',
			'home.passo2Desc' => 'Abra qualquer pico na hora estando online ou baixe o guia completo para navegar 100% sem sinal na base da falésia.',
			'home.passo3Titulo' => 'CROQUI INTERATIVO',
			'home.passo3Desc' => 'Toque nas linhas do paredão para consultar graus e proteções, e confira ou reporte alertas rápidos na rocha (🐝, 🪨, 🔩, ⚠️).',
			'home.passo4Titulo' => 'CADERNETA & COMUNIDADE',
			'home.passo4Desc' => 'Registre cadenas, vote no consenso de grau e expanda vídeos e betas da comunidade só quando quiser (fechados por padrão contra spoilers).',
			'home.passo5Titulo' => 'ATALHO PARA O INÍCIO',
			'home.passo5Desc' => 'Toque em voltar para subir um nível ou mantenha o botão voltar pressionado para saltar direto de volta ao Início.',
			'home.passo6Titulo' => 'COMPARTILHE',
			'home.passo6Desc' => 'Envie links de vias, setores e picos para sua cordada abrir direto no app ou navegador.',
			'home.conservacaoTitulo' => 'CONSERVAÇÃO E ACESSO',
			'home.conservacaoCorpo' => 'O acesso aos picos depende de cuidado, ética e envolvimento com as comunidades locais. Cada local tem suas regras, seus guardiões e sua história. Escalar com responsabilidade é garantir que os picos continuem abertos.',
			'home.buscaTodos' => 'Todos',
			'home.buscaPicos' => 'Picos',
			'home.buscaSetores' => 'Setores',
			'home.buscaDica' => 'Dica: pesquise por picos, setores, vias ou graus (ex: 7a, V4)',
			'home.buscaNenhumResultado' => 'Nenhum resultado encontrado.',
			'home.buscaFiltroPrefixo' => ({required Object filtro}) => 'Filtro: ${filtro}',
			'home.salvosOfflineTitulo' => ({required Object n}) => 'SALVOS OFFLINE (${n})',
			'home.verTodosCroquis' => 'VER TODOS',
			'legal.termosTitulo' => 'Termos de Uso',
			'legal.politicaTitulo' => 'Política de Privacidade',
			'legal.erroTermos' => 'Erro ao carregar os termos. Por favor, tente novamente mais tarde.',
			'legal.erroPolitica' => 'Erro ao carregar a política.',
			'legal.bannerAtualizacao' => '🌟 Atualizamos nossos documentos legais. Por favor, revise-os e confirme seu aceite.',
			'legal.dataAtualizacao' => ({required Object data}) => 'Data da atualização: ${data}',
			'legal.aceitoEm' => ({required Object data, required Object hora}) => 'Aceito em ${data} às ${hora}',
			'legal.concordoCheckbox' => 'Li e concordo com os Termos de Uso e a Política de Privacidade.',
			'legal.aceitarContinuar' => 'Aceitar Termos e Continuar',
			'legal.selecionarIdiomaTooltip' => 'Alterar idioma',
			'meus_croquis.croquisTitulo' => 'MEUS CROQUIS',
			'meus_croquis.croquisSubtitulo' => 'ARMAZENAMENTO OFFLINE',
			'meus_croquis.croquisVazio' => 'Nenhum croqui salvo offline ainda.',
			'meus_croquis.croquisAbrirOffline' => 'ABRIR OFFLINE',
			'meus_croquis.croquisErroAbrir' => 'Erro ao abrir o guia offline.',
			'meus_croquis.croquisExcluirTitulo' => 'Excluir?',
			'meus_croquis.croquisExcluirPergunta' => ({required Object nome}) => 'Deseja excluir o guia de ${nome}?',
			'meus_croquis.croquisExcluidoToast' => 'Guia excluído.',
			'meus_croquis.croquisErroExcluirToast' => 'Erro ao excluir guia.',
			'meus_croquis.croquisGuiaRemovidoToast' => 'Guia removido do armazenamento offline.',
			'meus_croquis.offlineSalvarComTamanho' => ({required Object tamanho}) => 'Salvar Offline (${tamanho})',
			'meus_croquis.offlineSalvarSemTamanho' => 'Salvar Offline',
			'meus_croquis.offlineModoOnlineTitulo' => 'MODO ONLINE',
			'meus_croquis.offlineModoOnlineDesc' => 'Você está navegando via internet. Salve o guia completo para usar sem sinal na pedra.',
			'meus_croquis.offlineBaixandoPct' => ({required Object pct}) => 'BAIXANDO (${pct}%)...',
			'meus_croquis.offlineSalvarParaPedraTitulo' => 'SALVAR PARA A PEDRA?',
			'meus_croquis.offlineSalvarParaPedraCorpo' => ({required Object nome}) => 'Lembre-se: na rocha não há sinal de internet. Para consultar os croquis e graus de ${nome} sem conexão, salve o guia offline.',
			'meus_croquis.offlineSairSemSalvar' => 'Sair sem Salvar',
			'meus_croquis.offlineSemConexaoTitulo' => 'VOCÊ ESTÁ SEM CONEXÃO',
			'meus_croquis.offlineSemConexaoCorpo' => ({required Object nome}) => 'Este conteúdo faz parte do croqui ${nome}, que ainda não está salvo offline no seu aparelho. Quando voltar a ter conexão com a internet, tente novamente para abri-lo.',
			'meus_croquis.offlineAindaSemConexao' => 'Ainda sem conexão com a internet. Verifique sua rede e tente novamente.',
			'meus_croquis.offlineTentandoConectar' => 'Tentando conectar...',
			'meus_croquis.croquisExplorarBtn' => 'Explorar croquis',
			'meus_croquis.resumoArmazenamentoComTamanho' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(qtd, one: '${qtd} croqui salvo • ${tamanho} no aparelho', other: '${qtd} croquis salvos • ${tamanho} no aparelho', ), 
			'meus_croquis.resumoArmazenamentoSemTamanho' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(qtd, one: '${qtd} croqui salvo no aparelho', other: '${qtd} croquis salvos no aparelho', ), 
			'meus_croquis.ordenarRecentes' => 'Abertos recentemente',
			'meus_croquis.ordenarMaiorTamanho' => 'Maior tamanho',
			'meus_croquis.ordenarAlfabetica' => 'Ordem alfabética',
			'meus_croquis.selecionarBtn' => 'Selecionar',
			'meus_croquis.cancelarSelecaoBtn' => 'Cancelar',
			'meus_croquis.selecionarTodosBtn' => 'Selecionar todos',
			'meus_croquis.desmarcarTodosBtn' => 'Desmarcar todos',
			'meus_croquis.selecionadosContagem' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(qtd, zero: 'Nenhum croqui selecionado', one: '${qtd} selecionado', other: '${qtd} selecionados', ), 
			'meus_croquis.excluirLoteComTamanhoBtn' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(qtd, one: 'Excluir ${qtd} croqui (liberar ${tamanho})', other: 'Excluir ${qtd} croquis (liberar ${tamanho})', ), 
			'meus_croquis.excluirLoteSemTamanhoBtn' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(qtd, one: 'Excluir ${qtd} croqui', other: 'Excluir ${qtd} croquis', ), 
			'meus_croquis.excluirLoteDialogoTitulo' => 'Excluir croquis salvos?',
			'meus_croquis.excluirLoteDialogoPerguntaComTamanho' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(qtd, one: 'Deseja excluir ${qtd} croqui salvo e liberar ${tamanho} no aparelho?', other: 'Deseja excluir ${qtd} croquis salvos e liberar ${tamanho} no aparelho?', ), 
			'meus_croquis.excluirLoteDialogoPerguntaSemTamanho' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(qtd, one: 'Deseja excluir ${qtd} croqui salvo do aparelho?', other: 'Deseja excluir ${qtd} croquis salvos do aparelho?', ), 
			'meus_croquis.excluirLoteSucessoComTamanhoToast' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(qtd, one: '${qtd} croqui excluído (${tamanho} liberados).', other: '${qtd} croquis excluídos (${tamanho} liberados).', ), 
			'meus_croquis.excluirLoteSucessoSemTamanhoToast' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(qtd, one: '${qtd} croqui excluído.', other: '${qtd} croquis excluídos.', ), 
			'meus_croquis.excluirLoteFalhaParcialToast' => ({required Object falhas}) => 'Alguns guias não puderam ser excluídos (${falhas} com falha).',
			'meus_croquis.croquiEmDownloadBloqueado' => 'Atualizando agora',
			'modalidades.esportiva' => 'Esportiva',
			'modalidades.esportivas' => 'Esportivas',
			'modalidades.esportivasMinusculo' => 'esportivas',
			'modalidades.movel' => 'Móvel',
			'modalidades.moveis' => 'Móveis',
			'modalidades.moveisMinusculo' => 'móveis',
			'modalidades.movelTrad' => 'Móvel / Trad',
			'modalidades.boulder' => 'Boulder',
			'modalidades.boulders' => 'Boulders',
			'modalidades.bouldersMinusculo' => 'boulders',
			'modalidades.multienfiada' => 'Multienfiada',
			'modalidades.multienfiadas' => 'Multienfiadas',
			'modalidades.multiplasEnfiadasMinusculo' => 'múltiplas enfiadas',
			'modalidades.paredao' => 'Paredão',
			'modalidades.highline' => 'Highline',
			'modalidades.highlines' => 'Highlines',
			'modalidades.highlinesMinusculo' => 'highlines',
			'modalidades.mista' => 'Mista',
			'modalidades.outro' => 'Outro',
			'modalidades.outras' => 'Outras',
			'modalidades.via' => 'Via',
			'modalidades.vias' => 'Vias',
			'modalidades.viasMinusculo' => 'vias',
			'modalidades.escaladaMinusculo' => 'escalada',
			'modalidades.escaladasMinusculo' => 'escaladas',
			'modalidades.setorMinusculo' => 'setor',
			'modalidades.setoresMinusculo' => 'setores',
			'modalidades.setoresCaixaAlta' => 'SETORES',
			'modalidades.deTotal' => ({required Object qtd, required Object total, required Object plural}) => '${qtd} de ${total} ${plural}',
			'modalidades.estiloAVista' => 'À Vista',
			'modalidades.estiloFlash' => 'Flash',
			'modalidades.estiloTrabalhado' => 'Trabalhado',
			'modalidades.estiloTentativa' => 'Tentativa',
			'modalidades.estiloGuiado' => 'Guiado',
			'modalidades.estiloTopRope' => 'Top Rope',
			'modalidades.estiloSolo' => 'Solo',
			'modalidades.estiloTentativaSingular' => 'tentativa',
			'modalidades.estiloTentativaPlural' => 'tentativas',
			'modalidades.esportivaMinusculo' => 'esportiva',
			'modalidades.movelMinusculo' => 'móvel',
			'modalidades.boulderMinusculo' => 'boulder',
			'modalidades.multienfiadaMinusculo' => 'multienfiada',
			'modalidades.multienfiadasMinusculo' => 'multienfiadas',
			'modalidades.highlineMinusculo' => 'highline',
			'navegacao.inicio' => 'INÍCIO',
			'navegacao.explorar' => 'EXPLORAR',
			'navegacao.meusCroquis' => 'CROQUIS',
			'navegacao.perfil' => 'PERFIL',
			'navegacao.inicioCurto' => 'Início',
			'navegacao.gps' => 'GPS',
			'navegacao.mapaGlobalTitulo' => 'Mapa Global',
			'navegacao.qrTituloPagina' => 'Escanear QR Code',
			'navegacao.qrAponteCamera' => 'Aponte a câmera para o QR Code\ndo repositório',
			'navegacao.gpsDesligadoUltimaConhecida' => 'GPS desligado; centralizando na última localização conhecida.',
			'navegacao.gpsAtiveAparelho' => 'Ative o GPS do aparelho para centralizar na sua localização.',
			'navegacao.gpsPermissaoNegada' => 'Permissão de localização negada.',
			'navegacao.gpsSinalIndisponivel' => 'Não foi possível obter o sinal de GPS no momento.',
			'perfil.escaladorPadrao' => 'Escalador',
			_ => null,
		} ?? switch (path) {
			'perfil.editarBtn' => 'Editar perfil',
			'perfil.metricaCadenas' => 'CADENAS',
			'perfil.metricaTentativas' => 'TENTATIVAS',
			'perfil.metricaPicos' => 'PICOS',
			'perfil.metricaVias' => 'VIAS',
			'perfil.entrarConta' => 'Entrar na conta',
			'perfil.minhaCaderneta' => 'Minha caderneta',
			'perfil.meusCroquisOffline' => 'Meus croquis offline',
			'perfil.dadosPrivacidade' => 'Dados e privacidade',
			'perfil.sair' => 'Sair',
			'perfil.excluirConta' => 'Excluir conta',
			'perfil.idCopiadoToast' => 'ID público copiado!',
			'perfil.semConexaoExcluir' => 'Sem conexão com a internet. Conecte-se para excluir sua conta.',
			'perfil.erroExcluirConta' => 'Não foi possível excluir a conta neste momento.',
			'perfil.dialogEditarTitulo' => 'Editar Perfil',
			'perfil.alterarFoto' => 'Alterar foto de perfil',
			'perfil.tirarFoto' => 'Tirar foto',
			'perfil.escolherGaleria' => 'Escolher da galeria',
			'perfil.ajustarFotoTitulo' => 'Ajustar foto',
			'perfil.ajustarFotoDica' => 'Arraste e dê zoom para enquadrar no círculo',
			'perfil.confirmarFotoBtn' => 'Usar foto',
			'perfil.nomeAtletaLabel' => 'Nome do atleta',
			'perfil.privacidadeTitulo' => 'Dados e Privacidade',
			'perfil.privacidadeCorpo' => 'Sua caderneta é privada. Votos de grau, comentários e alertas usam apenas seu ID público, sem expor dados pessoais.',
			'perfil.idPublicoLabel' => 'ID DE AUTOR PÚBLICO (NANOID)',
			'perfil.copiarIdTooltip' => 'Copiar ID público',
			'perfil.sairPergunta' => 'Deseja realmente sair?',
			'perfil.sairCorpo' => 'Sua caderneta e histórico permanecem salvos com segurança na sua conta e voltam ao entrar novamente. Os croquis salvos offline continuam disponíveis neste dispositivo.',
			'perfil.completarTitulo' => 'Completar Perfil',
			'perfil.avisoNomePublico' => 'Outros usuários poderão ver este nome nas suas contribuições, comentários e votos.',
			'perfil.usarAvatarPadrao' => 'Usar avatar padrão do Aresta',
			'perfil.clubeAssociacaoLabel' => 'Clube ou associação (opcional)',
			'perfil.clubeOutroLabel' => 'Nome do clube ou associação',
			'perfil.clubePesquisarHint' => 'Filtrar clube ou associação...',
			'perfil.nomeObrigatorioErro' => 'Informe seu nome público de exibição (até 50 caracteres).',
			'perfil.concluirCadastroBtn' => 'Salvar e continuar',
			'perfil.privacidadeZonaPerigo' => 'Zona de perigo',
			'perfil.excluirIntroducaoTitulo' => 'Solicitar exclusão da conta',
			'perfil.excluirIntroducaoCorpo' => 'Nada é apagado na hora. Sua conta entra em pausa por 7 dias e você pode cancelar entrando de novo. Depois disso, tudo é apagado sem volta e avisamos por e-mail.',
			'perfil.excluirOQueSeraApagadoTitulo' => 'O que será apagado após 7 dias',
			'perfil.excluirPerdaEcossistema' => 'Conta, perfil e foto (Aresta Climb, Fixalog e Editor) — sessões saem na hora.',
			'perfil.excluirPerdaInteracoes' => 'Votos, comentários e alertas do app (ocultos em até 30 min).',
			'perfil.excluirPerdaCadernetaVazia' => 'Sua caderneta privada na nuvem e neste aparelho.',
			'perfil.excluirPerdaCadernetaComDados' => ({required Object cadenas, required Object tentativas, required Object vias}) => 'Caderneta privada (${cadenas} cadenas · ${tentativas} tentativas · ${vias} vias).',
			'perfil.excluirOQuePermaneceTitulo' => 'O que continua',
			'perfil.excluirPermaneceContribuicoes' => 'Contribuições públicas no GitHub (ODbL 1.0 / MPL 2.0) continuam lá.',
			'perfil.excluirPermaneceCroquisOffline' => 'Croquis offline continuam neste aparelho.',
			'perfil.excluirCheckboxCiencia' => 'Entendo que após 7 dias a exclusão não pode ser desfeita.',
			'perfil.excluirInstrucaoNome' => 'Digite seu nome de perfil para confirmar:',
			'perfil.excluirInstrucaoPalavraChave' => 'Digite a palavra abaixo para confirmar:',
			'perfil.excluirCampoHint' => ({required Object alvo}) => 'Digite "${alvo}"',
			'perfil.excluirBtnDefinitivo' => 'Agendar exclusão em 7 dias',
			'perfil.excluirEmAndamento' => 'Agendando exclusão da conta...',
			'perfil.excluirAgendamentoConfirmado' => ({required Object data}) => 'Exclusão agendada. Sua conta será excluída definitivamente a partir de ${data}.',
			'perfil.excluirSemContaAtiva' => 'Nenhuma conta autenticada ativa para excluir.',
			'perfil.excluirPerfilNaoEncontrado' => 'Não encontramos seu perfil público na nuvem. Conclua seu perfil ou tente novamente.',
			'perfil.carenciaTitulo' => 'Exclusão da conta agendada',
			'perfil.carenciaSubtitulo' => ({required Object data}) => 'Sua conta será excluída definitivamente a partir de ${data}.',
			'perfil.carenciaCorpo' => 'Durante a carência de 7 dias, suas contribuições no app ficam ocultas e o acesso permanece bloqueado até você cancelar a exclusão ou sair da conta. Quando a exclusão for concluída, enviaremos um e-mail de confirmação.',
			'perfil.carenciaCancelarBtn' => 'Cancelar exclusão e voltar ao app',
			'perfil.carenciaCancelando' => 'Cancelando exclusão...',
			'perfil.carenciaSairBtn' => 'Sair da conta',
			'perfil.carenciaContaJaExcluida' => 'Esta conta já foi excluída definitivamente e não pode mais ser recuperada. Saia para continuar usando o app sem conta.',
			'perfil.carenciaSessaoExpirada' => 'Sua sessão expirou. Saia da conta e entre novamente para cancelar a exclusão.',
			'perfil.carenciaSemConexao' => 'Sem conexão com a internet. Conecte-se para cancelar a exclusão ou saia da conta.',
			'perfil.carenciaErroTecnico' => 'Não foi possível cancelar a exclusão neste momento. Tente novamente em instantes.',
			'perfil.secaoContaEscaladas' => 'CONTA E ESCALADAS',
			'perfil.secaoAplicativoComunidade' => 'APLICATIVO E COMUNIDADE',
			'perfil.conviteLoginSubtitulo' => 'Sincronize sua caderneta na nuvem e participe com votos, alertas e comentários.',
			'pico.compartilharTooltip' => 'Compartilhar pico',
			'pico.excluirGuiaTooltip' => 'Excluir guia',
			'pico.buscarBoulderTooltip' => 'Buscar boulder',
			'pico.buscarViaTooltip' => 'Buscar via',
			'pico.cardSetoresTitulo' => 'Setores & Escaladas',
			'pico.cardSetoresSubtitulo' => 'Explore setores, vias e boulders com filtros e mapas integrados',
			'pico.cardExplorarTitulo' => 'Explorar Local',
			'pico.cardExplorarSubtitulo' => 'Como chegar, mapas gerais do croqui, clima e informações úteis.',
			'pico.cardRegrasTitulo' => 'Regras e recomendações',
			'pico.cardRegrasSubtitulo' => 'Normas de conduta ecológica, segurança básica, ética e boa convivência.',
			'pico.cardComunidadeTitulo' => 'Comunidade',
			'pico.cardComunidadeSubtitulo' => 'Redes sociais, canal de Whatsapp, patrocinadores e comércio local.',
			'pico.cardCreditosSubtitulo' => 'Conheça os autores, colaboradores e agradecimentos.',
			'pico.voltarMapaSetor' => 'Voltar para o Mapa do Setor',
			'pico.croquiPor' => ({required Object autores}) => 'Croqui por ${autores}',
			'pico.infoLocal' => 'Informações do Local',
			'pico.campoNome' => 'Nome',
			'pico.campoEstado' => 'Estado',
			'pico.maisInfoSecao' => 'Mais Informações',
			'pico.mapasGerais' => 'Mapas Gerais',
			'pico.nenhumElemento' => 'Nenhum elemento disponível.',
			'pico.buscarBoulderHint' => 'Buscar boulder (ex: V4) ou setor...',
			'pico.buscarEscaladaHint' => 'Buscar escalada (ex: 7a) ou setor...',
			'pico.dificuldadePrefixo' => ({required Object grau}) => 'Dificuldade: ${grau}',
			'pico.ultimaAtualizacaoNaoInformada' => 'Última atualização: Não informada',
			'pico.ultimaAtualizacaoHoje' => ({required Object hora}) => 'Última atualização: Hoje às ${hora}',
			'pico.ultimaAtualizacaoOntem' => ({required Object hora}) => 'Última atualização: Ontem às ${hora}',
			'pico.ultimaAtualizacaoData' => ({required Object data, required Object hora}) => 'Última atualização: ${data} às ${hora}',
			'pico.subExplorarTitulo' => 'EXPLORAR O LOCAL',
			'pico.subIntroSubtitulo' => 'Apresentação geral e introdução ao local.',
			'pico.subSobreLocal' => 'Sobre o local',
			'pico.subSobreLocalSubtitulo' => 'História do complexo de montanha, conquistas pioneiras e curiosidades locais.',
			'pico.subComoChegar' => 'Como chegar',
			'pico.subComoChegarSubtitulo' => 'Instruções de acesso e navegação até a base da montanha.',
			'pico.subAbrirMaps' => 'Abrir no Google Maps',
			'pico.subAbrirMapsSubtitulo' => 'Ver localização e traçar rota até o pico.',
			'pico.subExtrasSubtitulo' => 'Informações extras sobre o local.',
			'pico.subComunidadeTitulo' => 'COMUNIDADE',
			'pico.subInformacoes' => 'Informações',
			'pico.subAssociacaoLocal' => 'Associação Local',
			'pico.subParceiros' => 'Parceiros',
			'pico.subComercioLocal' => 'Comércio local',
			'pico.subApoieTitulo' => 'APOIE O PICO',
			'pico.subDoacaoPix' => 'Doação via Pix',
			'pico.subDoacaoPixSubtitulo' => ({required Object chave}) => 'Ajude a comprar chapeletas e correntes de inox.\nChave: ${chave}',
			'pico.subPixCopiadoToast' => 'Chave PIX copiada para a área de transferência!',
			'pico.subProdutos' => 'Produtos do pico',
			'pico.subPatrocinador' => 'Seja um patrocinador',
			'pico.subPatrocinadorSubtitulo' => 'Sua marca associada ética e ecologicamente à rocha.',
			'pico.subEnviarInfo' => 'Envie uma informação',
			'pico.subEnviarInfoSubtitulo' => 'Contribuir sugerindo novas vias ou correções.',
			'pico.regrasTitulo' => 'REGRAS E RECOMENDAÇÕES',
			'pico.regrasVazio' => 'Nenhuma regra específica cadastrada para este local. Por favor, siga as normas de conduta ética e ambiental padrão.',
			'pico.gpsEmBreve' => 'Funcionalidades GPS em breve',
			'pico.setorTituloPagina' => 'SETORES & ESCALADAS',
			'pico.setorCompartilharTooltip' => 'Compartilhar setor',
			'pico.setorCompartilharGrupoTooltip' => 'Compartilhar grupo',
			'pico.setorNenhumSetorDisponivel' => 'Nenhum setor disponível.',
			'pico.setorNenhumaViaDisponivel' => 'Nenhuma via disponível.',
			'pico.setorNenhumBoulderDisponivel' => 'Nenhum boulder disponível.',
			'pico.setorNenhumSetorCadastrado' => 'Nenhum setor ou escalada cadastrado para este local no momento.',
			'pico.setorNenhumSetorFiltrado' => 'Nenhum setor encontrado com os filtros selecionados.',
			'pico.setorNenhumaEscaladaFiltrada' => 'Nenhuma escalada encontrada com os filtros selecionados.',
			'pico.setorVerNoCroqui' => 'Ver no croqui',
			'pico.setorAbrirCroquiSemantics' => ({required Object nome}) => 'Abrir croqui do setor ${nome}',
			'pico.filtroPadrao' => 'PADRÃO',
			'pico.filtroPadraoMisto' => 'Padrão',
			'pico.filtroGrau' => 'GRAU',
			'pico.filtroGrauMisto' => 'Grau',
			'pico.filtroAlfabetico' => 'ALFABÉTICO',
			'pico.filtroLocalizacao' => 'Localização',
			'pico.filtroConquistaAutores' => 'Conquista (Autores)',
			'pico.filtroApenasClassicas' => 'Apenas Clássicas (★)',
			'pico.filtroClassicas' => 'Clássicas (★)',
			'pico.filtroModalidadeInativa' => 'Modalidade inativa',
			'pico.filtroTodosGrausFaixa' => ({required Object min, required Object max}) => 'Todos os graus (${min} a ${max})',
			'pico.filtroTodosGraus' => 'Todos os graus',
			'pico.filtroGrauUnico' => ({required Object grau}) => 'Grau: ${grau}',
			'pico.filtroGrauFaixa' => ({required Object min, required Object max}) => 'Grau: ${min} a ${max}',
			'pico.filtroConectorA' => 'a',
			'pico.filtroFaixaGrauVias' => 'Faixa de Grau (Vias)',
			'pico.filtroFaixaGrauBoulders' => 'Faixa de Grau (Boulders)',
			'pico.filtroFaixaGrau' => 'Faixa de Grau',
			'pico.filtroAddSetorOuGrupo' => 'Adicionar setor ou grupo...',
			'pico.filtroAddSetor' => 'Adicionar setor...',
			'pico.filtroTodosSetoresGruposAdd' => 'Todos os setores ou grupos adicionados',
			'pico.filtroTodosSetoresAdd' => 'Todos os setores adicionados',
			'pico.filtroNenhumLocalAtual' => 'Nenhum local nos filtros atuais',
			'pico.filtroNenhumSetorAtual' => 'Nenhum setor nos filtros atuais',
			'pico.filtroAddConquistador' => 'Adicionar conquistador...',
			'pico.filtroTodosConquistadoresAdd' => 'Todos os conquistadores adicionados',
			'pico.filtroNenhumConquistadorAtual' => 'Nenhum conquistador nos filtros atuais',
			'pico.croquiMapasInterativosContagem' => ({required Object n}) => 'Mapas Interativos (${n})',
			'pico.croquiAbrirMapaInterativo' => 'Abrir Mapa Interativo',
			'pico.croquiTituloPagina' => 'Croqui Interativo',
			'pico.croquiMaisInfo' => 'Mais Info',
			'pico.croquiVerMapas' => 'Ver mapas',
			'pico.croquiIrParaSetor' => 'Ir para Setor',
			'pico.croquiIrParaGrupo' => 'Ir para Grupo',
			'pico.croquiCentralizarTooltip' => 'Centralizar imagem',
			'pico.croquiPaginacaoDe' => ({required Object atual, required Object total}) => '${atual} de ${total}',
			'pico.filtroSecaoFiltros' => 'FILTROS',
			'pico.filtroModalidadesTitulo' => 'Modalidades',
			'pico.setorNenhumaEscaladaFiltrosAtuais' => 'Nenhuma escalada encontrada nos filtros atuais.',
			'pico.filtrosAtivos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n, one: '1 ativo', other: '${n} ativos', ), 
			'sistema.modoExperimentalAtivo' => 'MODO EXPERIMENTAL ATIVO',
			'sistema.sair' => 'SAIR',
			'sistema.sessaoPreviaEncerradaTitulo' => 'Sessão de Prévia Encerrada',
			'sistema.sessaoPreviaEncerradaCorpo' => 'A conexão com o Editor Desktop foi finalizada. Como o modo de prévia é temporário, restauramos automaticamente o catálogo oficial do Aresta Climb para você continuar navegando.',
			'sistema.faseBetaTitulo' => 'Fase Beta Aberta',
			'sistema.faseBetaIntro' => 'O Aresta Climb é uma iniciativa independente e está em desenvolvimento ativo com a comunidade de escaladores.',
			'sistema.faseBetaItem1Titulo' => 'Novos setores e croquis contínuos',
			'sistema.faseBetaItem1Corpo' => 'Nossa base de vias, croquis e mapas é expandida e atualizada frequentemente.',
			'sistema.faseBetaItem2Titulo' => 'Recursos em constante evolução',
			'sistema.faseBetaItem2Corpo' => 'Filtros avançados, ferramentas de navegação e melhorias de performance estão a caminho.',
			'sistema.faseBetaItem3Titulo' => 'Construção comunitária',
			'sistema.faseBetaItem3Corpo' => 'Sua experiência na rocha é essencial para identificarmos ajustes e priorizarmos o que importa.',
			'sistema.instagramOficial' => 'Instagram Oficial',
			'sistema.comunidadeWhatsapp' => 'Comunidade no WhatsApp',
			'sistema.enviarSugestao' => 'Enviar Sugestão',
			'sistema.rodapeVersaoBeta' => ({required Object versao}) => 'Aresta Climb v${versao} (Beta Aberto)',
			'sistema.atualizeParaBaixar' => 'Atualize o Aresta para voltar a baixar e sincronizar croquis.',
			'sistema.atualizacaoRecomendada' => 'Atualização Recomendada: uma nova versão está disponível.',
			'sistema.atualizar' => 'ATUALIZAR',
			'sistema.atualizacaoNecessaria' => 'ATUALIZAÇÃO\nNECESSÁRIA',
			'sistema.versaoAntigaCorpo' => 'Sua versão do Aresta é muito antiga e não é mais suportada. Para continuar usando o app e explorando croquis, por favor, atualize-o na loja.',
			'sistema.atualizarAgora' => 'ATUALIZAR AGORA',
			'sistema.previaFalhaConectar' => ({required Object codigo}) => 'Não foi possível conectar à sessão de prévia "${codigo}".',
			'sistema.deepLinkNaoEncontrado' => ({required Object uid}) => 'Não foi possível encontrar a via ou setor correspondente ao código "${uid}". Verifique sua conexão à internet ou baixe o pico previamente.',
			'sistema.migracaoVerificando' => 'Verificando conexão com a internet...',
			'sistema.migracaoBaixando' => 'Baixando novo catálogo de croquis...',
			'sistema.migracaoErro' => 'Não foi possível atualizar o banco de dados. Verifique sua conexão com a internet.',
			'sistema.migracaoTitulo' => 'ATUALIZAÇÃO DE BASE DE DADOS',
			'sistema.migracaoCorpo' => 'Esta nova versão do aplicativo inclui atualizações estruturais no catálogo de croquis e precisa sincronizar pela internet uma única vez.',
			'sistema.migracaoTentarNovamente' => 'Tentar Novamente',
			'sistema.confirmarPreviaTitulo' => 'Entrar no Modo Experimental?',
			'sistema.confirmarPreviaCorpo' => ({required Object alvo}) => 'Você está prestes a conectar o aplicativo à sessão ou servidor experimental "${alvo}". Deseja continuar?',
			'traducao_croqui.traduzidoPorIa' => 'Traduzido por IA',
			'traducao_croqui.traducaoDesatualizada' => 'Tradução pode estar desatualizada',
			'traducao_croqui.verOriginal' => 'Ver original',
			'traducao_croqui.verTraducao' => 'Ver tradução',
			'traducao_croqui.originalEm' => ({required Object idioma}) => 'Original (${idioma})',
			'traducao_croqui.seloIaComAcao' => 'Traduzido por IA · Ver original',
			'traducao_croqui.seloDesatualizadaComAcao' => 'Tradução pode estar desatualizada · Ver original',
			'traducao_croqui.seloExibindoOriginalComAcao' => ({required Object idioma}) => 'Original (${idioma}) · Ver tradução',
			'via.classica' => 'CLÁSSICA',
			'via.grauMaximo' => 'GRAU MÁXIMO',
			'via.grauOficial' => 'GRAU OFICIAL',
			'via.consensoComunidade' => 'CONSENSO DA COMUNIDADE',
			'via.semVotos' => 'Sem votos',
			'via.nAvaliacoes' => ({required Object n}) => '${n} avaliações',
			'via.distribuicaoVotos' => ({required Object n}) => 'DISTRIBUIÇÃO DE VOTOS (${n})',
			'via.grauJustoCurto' => 'Justo',
			'via.grauJustoZero' => 'Grau Justo (0)',
			'via.grauJustoComNota' => ({required Object grau}) => 'Justo (${grau})',
			'via.registreParaAvaliar' => 'Registre sua ascensão para avaliar',
			'via.confirmamGrauPct' => ({required Object pct}) => '${pct}% confirmam o grau',
			'via.sugeremGrauPct' => ({required Object pct, required Object sinal}) => '${pct}% sugerem ${sinal}',
			'via.linhaNumero' => ({required Object n}) => 'Linha #${n}',
			'via.verNoCroquiInterativo' => 'VER NO CROQUI INTERATIVO',
			'via.compartilharTooltip' => 'Compartilhar escalada',
			'via.reportarAlertaTooltip' => 'Reportar alerta de segurança',
			'via.alertaRegistradoToast' => 'Alerta de segurança registrado!',
			'via.comentarioAtualizadoToast' => 'Comentário atualizado!',
			'via.comentarioExcluidoToast' => 'Comentário excluído.',
			'via.ancoragemPrefixo' => ({required Object tipo}) => 'Ancoragem: ${tipo}',
			'via.enfiadasContagem' => ({required Object n}) => 'ENFIADAS (${n})',
			'via.protecoesAbrev' => ({required Object n}) => '${n} prot.',
			'via.movelPrefixo' => ({required Object equip}) => 'Móvel: ${equip}',
			'via.historicoConquista' => 'HISTÓRICO & CONQUISTA',
			'via.conquistadores' => 'CONQUISTADORES',
			'via.abertura' => 'ABERTURA',
			'via.manutencao' => 'MANUTENÇÃO',
			'via.apoieManutencaoPix' => ({required Object chave}) => 'Apoie a Manutenção (Copiar Pix: ${chave})',
			'via.pixManutencaoCopiadoToast' => 'Chave Pix copiada para a área de transferência!',
			'via.videosBetasContagem' => ({required Object n}) => 'VÍDEOS & BETAS (${n})',
			'via.betasComunidadeContagem' => ({required Object n}) => 'BETAS DA COMUNIDADE (${n})',
			'via.editarComentarioTooltip' => 'Editar comentário',
			'via.excluirComentarioTooltip' => 'Excluir comentário',
			'via.editarComentarioTitulo' => 'Editar Comentário',
			'via.editarComentarioSubtitulo' => 'Atualize sua nota ou beta público nesta via.',
			'via.excluirComentarioTitulo' => 'Excluir Comentário?',
			'via.excluirComentarioCorpo' => 'Seu comentário público será removido permanentemente desta via.',
			'via.projeto' => 'Projeto',
			'via.mediaPrefixo' => ({required Object media}) => 'Média ${media}',
			'via.artificialLivre' => ({required Object art, required Object livre}) => 'Artificial ${art} (${livre} em livre)',
			'via.artificialPuro' => ({required Object art}) => 'Artificial ${art}',
			'via.guiaOficialConquistador' => 'Guia Oficial / Conquistador',
			'via.specExtensao' => 'EXTENSÃO',
			'via.specParede' => 'PAREDE',
			'via.specExposicao' => 'EXPOSIÇÃO',
			'via.specEnfiadas' => 'ENFIADAS',
			'via.specComprimento' => 'COMPRIMENTO',
			'via.specMaiorEnfiada' => 'MAIOR ENFIADA',
			'via.specDuracao' => 'DURAÇÃO',
			'via.specTipo' => 'TIPO',
			'via.specDistancia' => 'DISTÂNCIA',
			'via.specAltura' => 'ALTURA',
			'via.specProtecoes' => 'PROTEÇÕES',
			'via.secaoDescricao' => 'Descrição',
			'via.secaoPecasMoveis' => 'Peças Móveis',
			'via.secaoRackEquipamento' => 'Rack & Equipamento',
			'via.secaoDescricaoAcesso' => 'Descrição do Acesso',
			'via.secaoDescricaoAncoragem' => 'Descrição da Ancoragem',
			'via.enfiadaNumero' => ({required Object n}) => 'Enfiada ${n}',
			'via.betaEmOrigem' => ({required Object origem}) => 'Beta em ${origem}',
			'via.assistirVideoBeta' => 'Assistir Vídeo Beta',
			'via.video' => 'Vídeo',
			'via.consensoEmFormacao' => 'Em formação',
			'via.minimoVotosConsenso' => ({required Object minimo, required Object atual}) => 'Mínimo de ${minimo} votos (${atual}/${minimo})',
			_ => null,
		};
	}
}
