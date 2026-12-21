///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import
// dart format off

part of 'strings.g.dart';

// Path: <root>
typedef TranslationsPt = Translations; // ignore: unused_element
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
		    locale: AppLocale.pt,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <pt>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	/// Access flat map
	dynamic operator[](String key) => _meta.getTranslation(key);

	late final Translations _root = this; // ignore: unused_field

	Translations $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => Translations(meta: meta ?? this.$meta);

	// Translations
	late final Translations$alerta$pt alerta = Translations$alerta$pt.internal(_root);
	late final Translations$auth$pt auth = Translations$auth$pt.internal(_root);
	late final Translations$caderneta$pt caderneta = Translations$caderneta$pt.internal(_root);
	late final Translations$clima$pt clima = Translations$clima$pt.internal(_root);
	late final Translations$compartilhamento$pt compartilhamento = Translations$compartilhamento$pt.internal(_root);
	late final Translations$comum$pt comum = Translations$comum$pt.internal(_root);
	late final Translations$comunidade$pt comunidade = Translations$comunidade$pt.internal(_root);
	late final Translations$configuracoes$pt configuracoes = Translations$configuracoes$pt.internal(_root);
	late final Translations$explorar$pt explorar = Translations$explorar$pt.internal(_root);
	late final Translations$feedback$pt feedback = Translations$feedback$pt.internal(_root);
	late final Translations$home$pt home = Translations$home$pt.internal(_root);
	late final Translations$legal$pt legal = Translations$legal$pt.internal(_root);
	late final Translations$meus_croquis$pt meus_croquis = Translations$meus_croquis$pt.internal(_root);
	late final Translations$modalidades$pt modalidades = Translations$modalidades$pt.internal(_root);
	late final Translations$navegacao$pt navegacao = Translations$navegacao$pt.internal(_root);
	late final Translations$perfil$pt perfil = Translations$perfil$pt.internal(_root);
	late final Translations$pico$pt pico = Translations$pico$pt.internal(_root);
	late final Translations$sistema$pt sistema = Translations$sistema$pt.internal(_root);
	late final Translations$traducao_croqui$pt traducao_croqui = Translations$traducao_croqui$pt.internal(_root);
	late final Translations$via$pt via = Translations$via$pt.internal(_root);
}

// Path: alerta
class Translations$alerta$pt {
	Translations$alerta$pt.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt: 'Alerta: {rotulo}'
	String prefixoSemantics({required Object rotulo}) => 'Alerta: ${rotulo}';

	/// pt: 'Fauna'
	String get faunaTitulo => 'Fauna';

	/// pt: 'Abelhas, marimbondos, cobras, aves em ninho ou outros animais na via.'
	String get faunaDesc => 'Abelhas, marimbondos, cobras, aves em ninho ou outros animais na via.';

	/// pt: 'Rocha ou Agarra Instável'
	String get rochaInstavelTitulo => 'Rocha ou Agarra Instável';

	/// pt: 'Bloco solto, laca perigosa ou agarra prestes a quebrar.'
	String get rochaInstavelDesc => 'Bloco solto, laca perigosa ou agarra prestes a quebrar.';

	/// pt: 'Proteção Precária'
	String get protecaoPrecariaTitulo => 'Proteção Precária';

	/// pt: 'Chapeleta solta, corrosão severa ou ancoragem danificada.'
	String get protecaoPrecariaDesc => 'Chapeleta solta, corrosão severa ou ancoragem danificada.';

	/// pt: 'Exposição E4+'
	String get exposicaoTitulo => 'Exposição E4+';

	/// pt: 'Lance exposto severo (E4+), risco de queda no chão ou proteção distante.'
	String get exposicaoDesc => 'Lance exposto severo (E4+), risco de queda no chão ou proteção distante.';

	/// pt: 'CRIADO POR VOCÊ'
	String get criadoPorVoce => 'CRIADO POR VOCÊ';

	/// pt: 'CONFIRMADO (+1)'
	String get confirmadoMaisUm => 'CONFIRMADO (+1)';

	/// pt: 'Reportado por {autor} em {data} • {n}x confirmado'
	String reportadoPorEm({required Object autor, required Object data, required Object n}) => 'Reportado por ${autor} em ${data} • ${n}x confirmado';

	/// pt: 'Entre na sua conta na aba Perfil para confirmar ou atualizar este alerta.'
	String get entreParaConfirmar => 'Entre na sua conta na aba Perfil para confirmar ou atualizar este alerta.';

	/// pt: 'Ainda está lá?'
	String get aindaEstaLa => 'Ainda está lá?';

	/// pt: 'Não, já resolveu'
	String get naoJaResolveu => 'Não, já resolveu';

	/// pt: '✓ Reportado por você'
	String get reportadoPorVoceCheck => '✓ Reportado por você';

	/// pt: '✓ Confirmado por você'
	String get confirmadoPorVoceCheck => '✓ Confirmado por você';

	/// pt: 'Sim, ainda está lá'
	String get simAindaEstaLa => 'Sim, ainda está lá';

	/// pt: 'Editar alerta'
	String get editarBtn => 'Editar alerta';

	/// pt: 'Excluir alerta'
	String get excluirBtn => 'Excluir alerta';

	/// pt: 'Alerta marcado como resolvido.'
	String get resolvidoToast => 'Alerta marcado como resolvido.';

	/// pt: 'Alerta em {nome} marcado como resolvido.'
	String resolvidoNaViaToast({required Object nome}) => 'Alerta em ${nome} marcado como resolvido.';

	/// pt: 'Alerta atualizado!'
	String get atualizadoToast => 'Alerta atualizado!';

	/// pt: 'Não foi possível atualizar este alerta.'
	String get falhaAtualizarToast => 'Não foi possível atualizar este alerta.';

	/// pt: 'Alerta excluído.'
	String get excluidoToast => 'Alerta excluído.';

	/// pt: 'Editar Alerta na Via'
	String get editarModalTitulo => 'Editar Alerta na Via';

	/// pt: 'Reportar Alerta na Via'
	String get reportarModalTitulo => 'Reportar Alerta na Via';

	/// pt: 'Atualize a categoria ou o detalhe deste alerta de segurança.'
	String get editarModalSub => 'Atualize a categoria ou o detalhe deste alerta de segurança.';

	/// pt: 'Avise outros escaladores sobre riscos imediatos nesta linha.'
	String get reportarModalSub => 'Avise outros escaladores sobre riscos imediatos nesta linha.';

	/// pt: 'Detalhe rápido (opcional)'
	String get detalheLabel => 'Detalhe rápido (opcional)';

	/// pt: 'Ex.: Colmeia próxima à 3ª costura'
	String get detalheHint => 'Ex.: Colmeia próxima à 3ª costura';

	/// pt: 'Enviar Alerta'
	String get enviarBtn => 'Enviar Alerta';

	/// pt: 'Excluir Alerta?'
	String get excluirModalTitulo => 'Excluir Alerta?';

	/// pt: 'Este alerta de segurança será removido permanentemente da via.'
	String get excluirModalCorpo => 'Este alerta de segurança será removido permanentemente da via.';

	/// pt: 'Resolvido'
	String get resolvidoStatus => 'Resolvido';

	/// pt: 'Marcar resolvido'
	String get marcarResolvido => 'Marcar resolvido';

	/// pt: '(one) {Ativo • 1 confirmação} (other) {Ativo • {n} confirmações}'
	String ativoConfirmacoes({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: 'Ativo • 1 confirmação',
		other: 'Ativo • ${n} confirmações',
	);
}

// Path: auth
class Translations$auth$pt {
	Translations$auth$pt.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt: 'Entrar na sua conta'
	String get entrarTitulo => 'Entrar na sua conta';

	/// pt: 'Entre sem senha usando sua conta social ou um código de 6 dígitos enviado por e-mail para sincronizar sua caderneta.'
	String get entrarSubtitulo => 'Entre sem senha usando sua conta social ou um código de 6 dígitos enviado por e-mail para sincronizar sua caderneta.';

	/// pt: 'Continuar com o Google'
	String get continuarGoogle => 'Continuar com o Google';

	/// pt: 'Continuar com a Apple'
	String get continuarApple => 'Continuar com a Apple';

	/// pt: 'ou receba um código por e-mail'
	String get ouCodigoEmail => 'ou receba um código por e-mail';

	/// pt: 'E-mail'
	String get emailLabel => 'E-mail';

	/// pt: 'Aguarde {s}s'
	String aguardeSegundos({required Object s}) => 'Aguarde ${s}s';

	/// pt: 'Receber código por e-mail'
	String get receberCodigoEmail => 'Receber código por e-mail';

	/// pt: 'Código de acesso'
	String get codigo6DigitosLabel => 'Código de acesso';

	/// pt: 'Confirmar código'
	String get confirmarCodigo => 'Confirmar código';

	/// pt: 'Reenviar código ({s}s)'
	String reenviarComSegundos({required Object s}) => 'Reenviar código (${s}s)';

	/// pt: 'Reenviar código'
	String get reenviarCodigo => 'Reenviar código';

	/// pt: 'Usar outro e-mail'
	String get usarOutroEmail => 'Usar outro e-mail';

	/// pt: 'Abrir configurações do app'
	String get abrirConfigApp => 'Abrir configurações do app';

	/// pt: 'Meus croquis offline'
	String get abrirCroquisOffline => 'Meus croquis offline';

	/// pt: 'Limite temporário atingido. Aguarde {s}s para solicitar outro código.'
	String limiteTemporario({required Object s}) => 'Limite temporário atingido. Aguarde ${s}s para solicitar outro código.';

	/// pt: 'Enviamos um código de acesso para {email}. Verifique sua caixa de entrada e spam.'
	String codigoEnviadoPara({required Object email}) => 'Enviamos um código de acesso para ${email}. Verifique sua caixa de entrada e spam.';

	/// pt: 'Não foi possível enviar o código de acesso. Tente novamente.'
	String get erroEnviarCodigo => 'Não foi possível enviar o código de acesso. Tente novamente.';

	/// pt: 'Não foi possível validar o código de acesso. Tente novamente.'
	String get erroValidarCodigo => 'Não foi possível validar o código de acesso. Tente novamente.';

	/// pt: 'Não foi possível entrar com o Google. Tente novamente.'
	String get erroGoogle => 'Não foi possível entrar com o Google. Tente novamente.';

	/// pt: 'Nenhuma conta Google encontrada neste aparelho. Adicione uma conta Google nas configurações do dispositivo ou entre com código por e-mail.'
	String get semContaGoogleDispositivo => 'Nenhuma conta Google encontrada neste aparelho. Adicione uma conta Google nas configurações do dispositivo ou entre com código por e-mail.';

	/// pt: 'Não foi possível entrar com a Apple. Tente novamente.'
	String get erroApple => 'Não foi possível entrar com a Apple. Tente novamente.';

	/// pt: 'Sem conexão com a internet. Verifique o sinal e tente novamente.'
	String get semConexao => 'Sem conexão com a internet. Verifique o sinal e tente novamente.';

	/// pt: 'Chave de acesso do servidor inválida. Tente novamente.'
	String get srvChaveInvalida => 'Chave de acesso do servidor inválida. Tente novamente.';

	/// pt: 'O código de acesso expirou ou é inválido.'
	String get srvCodigoExpirado => 'O código de acesso expirou ou é inválido.';

	/// pt: 'Informe um endereço de e-mail válido.'
	String get srvEmailInvalido => 'Informe um endereço de e-mail válido.';

	/// pt: 'Provedor de autenticação não está habilitado no servidor.'
	String get srvProvedorDesabilitado => 'Provedor de autenticação não está habilitado no servidor.';

	/// pt: 'Não foi possível validar a credencial nativa no servidor.'
	String get srvCredencialInvalida => 'Não foi possível validar a credencial nativa no servidor.';

	/// pt: 'Limite de envio de códigos atingido. Aguarde alguns instantes e tente novamente.'
	String get srvLimiteEnvio => 'Limite de envio de códigos atingido. Aguarde alguns instantes e tente novamente.';

	/// pt: 'Sua sessão expirou. Faça login novamente.'
	String get srvSessaoExpirada => 'Sua sessão expirou. Faça login novamente.';

	/// pt: 'Autenticação cancelada pelo escalador.'
	String get srvCancelado => 'Autenticação cancelada pelo escalador.';

	/// pt: 'Informe o código numérico de 6 a 8 dígitos enviado por e-mail.'
	String get validacaoCodigo6Digitos => 'Informe o código numérico de 6 a 8 dígitos enviado por e-mail.';

	/// pt: 'Serviço de autenticação indisponível no momento.'
	String get servicoIndisponivel => 'Serviço de autenticação indisponível no momento.';

	/// pt: '(one) {Por motivos de segurança, você só pode solicitar um novo código após 1 segundo.} (other) {Por motivos de segurança, você só pode solicitar um novo código após {n} segundos.}'
	String srvCooldownApos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: 'Por motivos de segurança, você só pode solicitar um novo código após 1 segundo.',
		other: 'Por motivos de segurança, você só pode solicitar um novo código após ${n} segundos.',
	);

	/// pt: '(one) {Por motivos de segurança, você só pode solicitar um novo código a cada 1 segundo.} (other) {Por motivos de segurança, você só pode solicitar um novo código a cada {n} segundos.}'
	String srvCooldownCada({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: 'Por motivos de segurança, você só pode solicitar um novo código a cada 1 segundo.',
		other: 'Por motivos de segurança, você só pode solicitar um novo código a cada ${n} segundos.',
	);
}

// Path: caderneta
class Translations$caderneta$pt {
	Translations$caderneta$pt.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt: 'FONTES E VALIDAÇÃO DO CLIMA'
	String get estatClimaTituloPagina => 'FONTES E VALIDAÇÃO DO CLIMA';

	/// pt: 'A precisão da camada de clima e fogo está em validação contra estações meteorológicas (INMET) e pluviômetros (CEMADEN). Só publicaremos um índice de acerto quando ele puder ser reproduzido a partir dos dados.'
	String get estatClimaSubtituloHeroi => 'A precisão da camada de clima e fogo está em validação contra estações meteorológicas (INMET) e pluviômetros (CEMADEN). Só publicaremos um índice de acerto quando ele puder ser reproduzido a partir dos dados.';

	/// pt: 'FONTES ESPECÍFICAS UTILIZADAS'
	String get estatClimaSecaoFontesTitulo => 'FONTES ESPECÍFICAS UTILIZADAS';

	/// pt: '4 FONTES METEOROLÓGICAS, PLUVIÔMETROS, RADAR E FOGO'
	String get estatClimaGrupoFontesMeteo => '4 FONTES METEOROLÓGICAS, PLUVIÔMETROS, RADAR E FOGO';

	/// pt: '3 RECURSOS PÚBLICOS DE MISSÕES DA NASA'
	String get estatClimaGrupoFontesNasa => '3 RECURSOS PÚBLICOS DE MISSÕES DA NASA';

	/// pt: 'Mosaico prioritário de radares Doppler terrestres (z=7, ~1,1 km/px) e máscara oficial de alcance para células convectivas reais.'
	String get estatClimaFonteRainViewerDesc => 'Mosaico prioritário de radares Doppler terrestres (z=7, ~1,1 km/px) e máscara oficial de alcance para células convectivas reais.';

	/// pt: 'Rede nacional de pluviômetros automáticos de báscula em solo com leituras físicas a cada 10 minutos, cobrindo inclusive chuva rasa sob o feixe do radar.'
	String get estatClimaFonteCemadenDesc => 'Rede nacional de pluviômetros automáticos de báscula em solo com leituras físicas a cada 10 minutos, cobrindo inclusive chuva rasa sob o feixe do radar.';

	/// pt: 'Programa BDQueimadas do INPE para monitoramento diário de focos de calor nos biomas brasileiros.'
	String get estatClimaFonteInpeDesc => 'Programa BDQueimadas do INPE para monitoramento diário de focos de calor nos biomas brasileiros.';

	/// pt: 'Sensores termais orbitais VIIRS (375 m) e MODIS (1 km) das missões Suomi NPP, NOAA-20 e Aqua/Terra.'
	String get estatClimaFonteFirmsDesc => 'Sensores termais orbitais VIIRS (375 m) e MODIS (1 km) das missões Suomi NPP, NOAA-20 e Aqua/Terra.';

	/// pt: 'Shuttle Radar Topography Mission (30 m pré-processado offline + Supabase) para altimetria real, sombreamento e curvas de nível.'
	String get estatClimaFonteSrtmDesc => 'Shuttle Radar Topography Mission (30 m pré-processado offline + Supabase) para altimetria real, sombreamento e curvas de nível.';

	/// pt: 'Mosaico orbital terrestre Next Generation da NASA empregado na textura satelital do globo.'
	String get estatClimaFonteBlueMarbleDesc => 'Mosaico orbital terrestre Next Generation da NASA empregado na textura satelital do globo.';

	/// pt: 'Microclimas de parede, infiltração em fissuras, orientação solar e vento local alteram a secagem real da rocha. Sempre avalie as condições presencialmente.'
	String get estatClimaAvisoFinal => 'Microclimas de parede, infiltração em fissuras, orientação solar e vento local alteram a secagem real da rocha. Sempre avalie as condições presencialmente.';

	/// pt: 'MINHA CADERNETA'
	String get tituloPagina => 'MINHA CADERNETA';

	/// pt: 'Ascensão atualizada na caderneta!'
	String get ascensaoAtualizadaToast => 'Ascensão atualizada na caderneta!';

	/// pt: 'Via não disponível offline no momento.'
	String get viaIndisponivelOffline => 'Via não disponível offline no momento.';

	/// pt: 'Total de Cadenas'
	String get totalCadenas => 'Total de Cadenas';

	/// pt: 'Taxa À Vista/Flash'
	String get taxaAVistaFlash => 'Taxa À Vista/Flash';

	/// pt: 'Maior Grau (Vias)'
	String get maiorGrauVias => 'Maior Grau (Vias)';

	/// pt: 'Maior Grau (Boulders)'
	String get maiorGrauBoulders => 'Maior Grau (Boulders)';

	/// pt: 'Pirâmide de Graduação'
	String get piramideTitulo => 'Pirâmide de Graduação';

	/// pt: 'Nenhuma ascensão registrada nesta modalidade.'
	String get nenhumaAscensaoModalidade => 'Nenhuma ascensão registrada nesta modalidade.';

	/// pt: 'Histórico de Ascensões ({n})'
	String historicoContagem({required Object n}) => 'Histórico de Ascensões (${n})';

	/// pt: 'Meus Alertas na Rocha ({n})'
	String meusAlertasContagem({required Object n}) => 'Meus Alertas na Rocha (${n})';

	/// pt: 'Nenhuma ascensão registrada ainda'
	String get nenhumaAscensaoAinda => 'Nenhuma ascensão registrada ainda';

	/// pt: 'Suas cadenas salvas nas páginas das vias aparecerão aqui.'
	String get nenhumaAscensaoSub => 'Suas cadenas salvas nas páginas das vias aparecerão aqui.';

	/// pt: 'Editar ascensão'
	String get editarAscensaoTooltip => 'Editar ascensão';

	/// pt: 'Excluir ascensão'
	String get excluirAscensaoTooltip => 'Excluir ascensão';

	/// pt: 'Excluir Ascensão?'
	String get excluirAscensaoTitulo => 'Excluir Ascensão?';

	/// pt: 'Esta ação removerá este registro esportivo permanentemente da sua caderneta.'
	String get excluirAscensaoCorpo => 'Esta ação removerá este registro esportivo permanentemente da sua caderneta.';

	/// pt: 'Estilo Esportivo'
	String get estiloEsportivoLabel => 'Estilo Esportivo';

	/// pt: 'Tentativas / Pegas'
	String get tentativasPegasLabel => 'Tentativas / Pegas';

	/// pt: 'Data da Ascensão'
	String get dataAscensaoLabel => 'Data da Ascensão';

	/// pt: 'Notas Privadas (Crux / Métodos)'
	String get notasPrivadasLabel => 'Notas Privadas (Crux / Métodos)';

	/// pt: 'Ex: Crux no 3º grampo com calcanhar esquerdo, levar costura longa...'
	String get notasPrivadasHint => 'Ex: Crux no 3º grampo com calcanhar esquerdo, levar costura longa...';

	/// pt: 'Cadena salva na caderneta!'
	String get cadenaSalvaToast => 'Cadena salva na caderneta!';

	/// pt: 'Tentativa salva na caderneta!'
	String get tentativaSalvaToast => 'Tentativa salva na caderneta!';

	/// pt: 'CONTRIBUIÇÃO PÚBLICA'
	String get contribuicaoPublica => 'CONTRIBUIÇÃO PÚBLICA';

	/// pt: 'Percepção do grau técnico da linha:'
	String get percepcaoGrau => 'Percepção do grau técnico da linha:';

	/// pt: 'Beta da Comunidade (opcional)'
	String get betaOpcionalLabel => 'Beta da Comunidade (opcional)';

	/// pt: 'Ex.: Costura 3 longa; boa leitura pela esquerda no crux.'
	String get betaOpcionalHint => 'Ex.: Costura 3 longa; boa leitura pela esquerda no crux.';

	/// pt: 'Conecte sua conta na aba Perfil para enviar votos e dicas públicas ao guia comunitário.'
	String get conecteParaContribuir => 'Conecte sua conta na aba Perfil para enviar votos e dicas públicas ao guia comunitário.';

	/// pt: 'Editar Ascensão'
	String get editarModalTitulo => 'Editar Ascensão';

	/// pt: 'Registrar Ascensão'
	String get registrarModalTitulo => 'Registrar Ascensão';

	/// pt: 'Salvar Cadena & Contribuir'
	String get salvarEContribuir => 'Salvar Cadena & Contribuir';

	/// pt: 'Salvar na Caderneta'
	String get salvarNaCaderneta => 'Salvar na Caderneta';

	/// pt: 'Encadenada em {data} ({estilo})'
	String encadenadaEm({required Object data, required Object estilo}) => 'Encadenada em ${data} (${estilo})';

	/// pt: 'Tentativa em {data}'
	String tentativaEm({required Object data}) => 'Tentativa em ${data}';

	/// pt: 'Nova Ascensão / Tentativa'
	String get novaAscensaoBtn => 'Nova Ascensão / Tentativa';

	/// pt: 'Registrar Cadena / Tentativa'
	String get registrarCadenaBtn => 'Registrar Cadena / Tentativa';

	/// pt: 'Ver na caderneta'
	String get verNaCaderneta => 'Ver na caderneta';

	/// pt: 'Registre uma cadena (À Vista, Flash ou Trabalhado) para votar na dificuldade da via.'
	String get votoGrauSomenteCadena => 'Registre uma cadena (À Vista, Flash ou Trabalhado) para votar na dificuldade da via.';
}

// Path: clima
class Translations$clima$pt {
	Translations$clima$pt.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt: 'Seco'
	String get seco => 'Seco';

	/// pt: 'Possivelmente úmido'
	String get possivelmenteUmido => 'Possivelmente úmido';

	/// pt: 'Provavelmente seco · Sem chuva próxima (4 dias)'
	String get rochaSecaSemChuva => 'Provavelmente seco · Sem chuva próxima (4 dias)';

	/// pt: 'chuva próxima hoje ({data})'
	String chuvaProximaHoje({required Object data}) => 'chuva próxima hoje (${data})';

	/// pt: 'Janela conservadora de 4 dias reiniciada a cada chuva na região. Confira a rocha no local.'
	String get notaJanelaQuatroDias => 'Janela conservadora de 4 dias reiniciada a cada chuva na região. Confira a rocha no local.';

	/// pt: 'Baseado em pluviômetro e radar — infiltrações locais podem variar.'
	String get notaEstimativaSatelite => 'Baseado em pluviômetro e radar — infiltrações locais podem variar.';

	/// pt: 'Sem medição'
	String get semMedicao => 'Sem medição';

	/// pt: 'Nenhum pluviômetro ou radar mediu chuva neste pico. Confira a rocha no local.'
	String get notaSemMedicao => 'Nenhum pluviômetro ou radar mediu chuva neste pico. Confira a rocha no local.';

	/// pt: 'Chuva medida nos últimos 14 dias'
	String get historicoTitulo => 'Chuva medida nos últimos 14 dias';

	/// pt: '{mm} mm em {medidos} de {dias} dias medidos'
	String historicoTotal({required Object mm, required Object medidos, required Object dias}) => '${mm} mm em ${medidos} de ${dias} dias medidos';

	/// pt: 'Maior dia: {mm} mm ({data})'
	String historicoMaiorDia({required Object mm, required Object data}) => 'Maior dia: ${mm} mm (${data})';

	/// pt: 'Pluviômetro CEMADEN • {estacao} • {km} km'
	String historicoFonte({required Object estacao, required Object km}) => 'Pluviômetro CEMADEN • ${estacao} • ${km} km';

	/// pt: 'Sem pluviômetro próximo — histórico indisponível para este pico'
	String get historicoSemPluviometro => 'Sem pluviômetro próximo — histórico indisponível para este pico';

	/// pt: 'Histórico em formação desde {data}'
	String historicoEmFormacao({required Object data}) => 'Histórico em formação desde ${data}';

	/// pt: 'O histórico de chuva medida ainda não está disponível para este pico.'
	String get historicoAindaIndisponivel => 'O histórico de chuva medida ainda não está disponível para este pico.';

	/// pt: 'Atualizado em {data}'
	String historicoAtualizadoEm({required Object data}) => 'Atualizado em ${data}';

	/// pt: 'Dias hachurados: sem medição'
	String get historicoDiaSemMedicao => 'Dias hachurados: sem medição';

	/// pt: 'Últimas 24 h: {mm} mm'
	String chuva24h({required Object mm}) => 'Últimas 24 h: ${mm} mm';

	/// pt: '{mm} mm medidos em 14 dias'
	String historicoResumoCompacto({required Object mm}) => '${mm} mm medidos em 14 dias';

	/// pt: 'Chuva fraca'
	String get chuvaFraca => 'Chuva fraca';

	/// pt: 'Chuva moderada'
	String get chuvaModerada => 'Chuva moderada';

	/// pt: 'Chuva forte'
	String get chuvaForte => 'Chuva forte';

	/// pt: 'Tempestade severa'
	String get tempestadeSevera => 'Tempestade severa';

	/// pt: 'Foco térmico isolado'
	String get focoIsolado => 'Foco térmico isolado';

	/// pt: 'Foco de queimada'
	String get focoQueimada => 'Foco de queimada';

	/// pt: 'Incêndio ativo'
	String get incendioAtivo => 'Incêndio ativo';

	/// pt: 'Incêndio severo'
	String get incendioSevero => 'Incêndio severo';

	/// pt: '(one) {1 dia} (other) {{n} dias}'
	String contagemDias({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: '1 dia',
		other: '${n} dias',
	);

	/// pt: '(one) {chuva próxima há 1 dia ({data})} (other) {chuva próxima há {n} dias ({data})}'
	String chuvaProximaDias({required num n, required Object data}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: 'chuva próxima há 1 dia (${data})',
		other: 'chuva próxima há ${n} dias (${data})',
	);
}

// Path: compartilhamento
class Translations$compartilhamento$pt {
	Translations$compartilhamento$pt.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt: 'Confira o croqui de {pico}{loc} no Aresta: {url}'
	String confiraPico({required Object pico, required Object loc, required Object url}) => 'Confira o croqui de ${pico}${loc} no Aresta:\n${url}';

	/// pt: 'Confira {grupo}, em {pico}, no Aresta: {url}'
	String confiraGrupo({required Object grupo, required Object pico, required Object url}) => 'Confira ${grupo}, em ${pico}, no Aresta:\n${url}';

	/// pt: 'Confira {setor}, em {pico}, no Aresta: {url}'
	String confiraSetor({required Object setor, required Object pico, required Object url}) => 'Confira ${setor}, em ${pico}, no Aresta:\n${url}';

	/// pt: 'Confira {via}{grau}{setor}, em {pico}, no Aresta: {url}'
	String confiraEscalada({required Object via, required Object grau, required Object setor, required Object pico, required Object url}) => 'Confira ${via}${grau}${setor}, em ${pico}, no Aresta:\n${url}';

	/// pt: 'Compartilhar'
	String get modalTitulo => 'Compartilhar';

	/// pt: 'Escolha entre card visual para Stories ou link clicável'
	String get modalSubtitulo => 'Escolha entre card visual para Stories ou link clicável';

	/// pt: 'Compartilhar Imagem (Stories)'
	String get btnImagemStories => 'Compartilhar Imagem (Stories)';

	/// pt: 'Compartilhar Link (WhatsApp)'
	String get btnLinkRapido => 'Compartilhar Link (WhatsApp)';

	/// pt: 'Link copiado! Cole na figurinha de Link nos Stories se quiser.'
	String get linkCopiadoParaStoriesToast => 'Link copiado! Cole na figurinha de Link nos Stories se quiser.';

	/// pt: 'Compartilhar'
	String get acaoToastCaderneta => 'Compartilhar';

	/// pt: 'Compartilhar conquista'
	String get seloAscensaoTooltip => 'Compartilhar conquista';

	/// pt: 'PICO DE ESCALADA'
	String get cardTipoPico => 'PICO DE ESCALADA';

	/// pt: 'GRUPO DE SETORES'
	String get cardTipoGrupo => 'GRUPO DE SETORES';

	/// pt: 'SETOR DE ESCALADA'
	String get cardTipoSetor => 'SETOR DE ESCALADA';

	/// pt: 'Graus {faixa}'
	String cardFaixaGraus({required Object faixa}) => 'Graus ${faixa}';

	/// pt: '(one) {1 setor} (other) {{n} setores}'
	String cardContagemSetores({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: '1 setor',
		other: '${n} setores',
	);

	/// pt: '(one) {1 escalada} (other) {{n} escaladas}'
	String cardContagemEscaladas({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: '1 escalada',
		other: '${n} escaladas',
	);
}

// Path: comum
class Translations$comum$pt {
	Translations$comum$pt.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt: 'IDIOMA DO APLICATIVO'
	String get seletorIdiomaTitulo => 'IDIOMA DO APLICATIVO';

	/// pt: 'Escolha o idioma exibido em todas as telas do Aresta Climb.'
	String get seletorIdiomaSubtitulo => 'Escolha o idioma exibido em todas as telas do Aresta Climb.';

	/// pt: 'Alternar idioma do aplicativo'
	String get seletorIdiomaTooltip => 'Alternar idioma do aplicativo';

	/// pt: 'Voltar'
	String get voltar => 'Voltar';

	/// pt: 'Segure para ir ao início'
	String get segureParaInicio => 'Segure para ir ao início';

	/// pt: 'Fechar'
	String get fechar => 'Fechar';

	/// pt: 'Cancelar'
	String get cancelar => 'Cancelar';

	/// pt: 'CANCELAR'
	String get cancelarCaixaAlta => 'CANCELAR';

	/// pt: 'Salvar'
	String get salvar => 'Salvar';

	/// pt: 'Salvar Alterações'
	String get salvarAlteracoes => 'Salvar Alterações';

	/// pt: 'Excluir'
	String get excluir => 'Excluir';

	/// pt: 'EXCLUIR'
	String get excluirCaixaAlta => 'EXCLUIR';

	/// pt: 'ENTENDI'
	String get entendi => 'ENTENDI';

	/// pt: 'Tentar novamente'
	String get tentarNovamente => 'Tentar novamente';

	/// pt: 'Desfazer'
	String get desfazer => 'Desfazer';

	/// pt: 'Limpar'
	String get limpar => 'Limpar';

	/// pt: 'Aplicar'
	String get aplicar => 'Aplicar';

	/// pt: 'Sem Nome'
	String get semNome => 'Sem Nome';

	/// pt: 'SEM NOME'
	String get semNomeCaixaAlta => 'SEM NOME';

	/// pt: 'LOCAL DESCONHECIDO'
	String get localDesconhecido => 'LOCAL DESCONHECIDO';

	/// pt: 'Pico'
	String get pico => 'Pico';

	/// pt: 'Setor'
	String get setor => 'Setor';

	/// pt: 'Grupo'
	String get grupo => 'Grupo';

	/// pt: 'Offline'
	String get offline => 'Offline';

	/// pt: 'Salvo offline'
	String get salvoOffline => 'Salvo offline';

	/// pt: 'SALVO OFFLINE'
	String get salvoOfflineCaixaAlta => 'SALVO OFFLINE';

	/// pt: 'Catálogo'
	String get catalogo => 'Catálogo';

	/// pt: 'Abrindo {titulo}...'
	String abrindo({required Object titulo}) => 'Abrindo ${titulo}...';

	/// pt: 'Baixando {nome}...'
	String baixando({required Object nome}) => 'Baixando ${nome}...';

	/// pt: '{nome} baixado'
	String baixadoSucesso({required Object nome}) => '${nome} baixado';

	/// pt: '{nome} salvo offline!'
	String salvoOfflineToast({required Object nome}) => '${nome} salvo offline!';

	/// pt: 'Falha ao baixar {nome}'
	String falhaBaixar({required Object nome}) => 'Falha ao baixar ${nome}';

	/// pt: 'Sem conexão com a internet.'
	String get semConexao => 'Sem conexão com a internet.';

	/// pt: 'Erro ao abrir o link.'
	String get erroAbrirLink => 'Erro ao abrir o link.';

	/// pt: 'Link copiado!'
	String get linkCopiado => 'Link copiado!';

	/// pt: 'ABRIR LINK'
	String get abrirLink => 'ABRIR LINK';

	/// pt: 'ACESSAR '
	String get acessar => 'ACESSAR ';

	/// pt: 'Verificando atualizações...'
	String get verificandoAtualizacoes => 'Verificando atualizações...';

	/// pt: 'Erro ao verificar atualizações. Tente novamente mais tarde.'
	String get erroVerificarAtualizacoes => 'Erro ao verificar atualizações. Tente novamente mais tarde.';

	/// pt: 'Concluído com falhas: {falhas}'
	String concluidoComFalhas({required Object falhas}) => 'Concluído com falhas: ${falhas}';

	/// pt: 'Catálogo atualizado com sucesso!'
	String get catalogoAtualizadoSucesso => 'Catálogo atualizado com sucesso!';

	/// pt: 'Catálogo já está atualizado.'
	String get catalogoJaAtualizado => 'Catálogo já está atualizado.';

	/// pt: 'Nenhum croqui precisava ser atualizado.'
	String get nenhumCroquiPrecisavaAtualizar => 'Nenhum croqui precisava ser atualizado.';

	/// pt: 'Croquis foram atualizados!'
	String get croquisAtualizados => 'Croquis foram atualizados!';

	/// pt: 'Sincronizando com o serving...'
	String get sincronizandoServing => 'Sincronizando com o serving...';

	/// pt: 'Sem conexão com o serving.'
	String get semConexaoServing => 'Sem conexão com o serving.';

	/// pt: 'Erro ao sincronizar com o serving. Tente novamente mais tarde.'
	String get erroSincronizarServing => 'Erro ao sincronizar com o serving. Tente novamente mais tarde.';

	/// pt: 'Sincronizado com falhas em: {falhas}'
	String sincronizadoComFalhas({required Object falhas}) => 'Sincronizado com falhas em: ${falhas}';

	/// pt: 'Catálogo atualizado com o serving!'
	String get catalogoAtualizadoServing => 'Catálogo atualizado com o serving!';

	/// pt: 'Catálogo já está na versão mais recente do serving.'
	String get catalogoJaRecenteServing => 'Catálogo já está na versão mais recente do serving.';

	/// pt: 'Sua versão do Aresta está desatualizada. Atualize para continuar baixando croquis.'
	String get versaoDesatualizadaToast => 'Sua versão do Aresta está desatualizada. Atualize para continuar baixando croquis.';

	/// pt: 'O guia de {nome} foi atualizado!'
	String guiaAtualizadoToast({required Object nome}) => 'O guia de ${nome} foi atualizado!';

	/// pt: 'Erro ao sincronizar os dados. Tente novamente mais tarde.'
	String get erroSincronizarDadosToast => 'Erro ao sincronizar os dados. Tente novamente mais tarde.';

	/// pt: 'Seus croquis baixados foram atualizados!'
	String get croquisBaixadosAtualizadosToast => 'Seus croquis baixados foram atualizados!';

	/// pt: 'atualizado agora'
	String get atualizadoAgora => 'atualizado agora';

	/// pt: 'Enviar Feedback/Bug'
	String get enviarFeedbackTooltip => 'Enviar Feedback/Bug';

	/// pt: 'Envio de feedback indisponível neste ambiente de desenvolvimento.'
	String get feedbackIndisponivelDev => 'Envio de feedback indisponível neste ambiente de desenvolvimento.';

	/// pt: 'Sincronizar com serving'
	String get sincronizarServingTooltip => 'Sincronizar com serving';

	/// pt: 'Buscar picos para escalar...'
	String get buscarPicosHint => 'Buscar picos para escalar...';

	/// pt: 'Mapa Geral'
	String get mapaGeral => 'Mapa Geral';

	/// pt: 'FECHAR'
	String get fecharCaixaAlta => 'FECHAR';

	/// pt: 'Baixando... {pct}%'
	String notifBaixandoPct({required Object pct}) => 'Baixando... ${pct}%';

	/// pt: '✓ Croqui salvo para uso offline.'
	String get notifCroquiSalvoOffline => '✓ Croqui salvo para uso offline.';

	/// pt: 'Falha ao baixar croqui. Verifique sua conexão.'
	String get notifFalhaBaixarCroqui => 'Falha ao baixar croqui. Verifique sua conexão.';

	/// pt: '(one) {Aplicar (1 resultado)} (other) {Aplicar ({n} resultados)}'
	String aplicarResultados({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: 'Aplicar (1 resultado)',
		other: 'Aplicar (${n} resultados)',
	);

	/// pt: '(one) {atualizado há 1 ano} (other) {atualizado há {n} anos}'
	String atualizadoHaAnos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: 'atualizado há 1 ano',
		other: 'atualizado há ${n} anos',
	);

	/// pt: '(one) {atualizado há 1 mês} (other) {atualizado há {n} meses}'
	String atualizadoHaMeses({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: 'atualizado há 1 mês',
		other: 'atualizado há ${n} meses',
	);

	/// pt: '(one) {atualizado há 1 dia} (other) {atualizado há {n} dias}'
	String atualizadoHaDias({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: 'atualizado há 1 dia',
		other: 'atualizado há ${n} dias',
	);

	/// pt: '(one) {atualizado há 1 hora} (other) {atualizado há {n} horas}'
	String atualizadoHaHoras({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: 'atualizado há 1 hora',
		other: 'atualizado há ${n} horas',
	);

	/// pt: '(one) {atualizado há 1 minuto} (other) {atualizado há {n} minutos}'
	String atualizadoHaMinutos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: 'atualizado há 1 minuto',
		other: 'atualizado há ${n} minutos',
	);
}

// Path: comunidade
class Translations$comunidade$pt {
	Translations$comunidade$pt.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt: 'MÍDIAS, APOIOS E INTERATIVIDADES'
	String get header => 'MÍDIAS, APOIOS E INTERATIVIDADES';

	/// pt: 'SOBRE O TIME'
	String get sobreTimeTitulo => 'SOBRE O TIME';

	/// pt: 'Conheça os desenvolvedores e colaboradores do projeto Aresta.'
	String get sobreTimeSub => 'Conheça os desenvolvedores e colaboradores do projeto Aresta.';

	/// pt: 'GRUPO DO WHATSAPP'
	String get whatsappTitulo => 'GRUPO DO WHATSAPP';

	/// pt: 'Participe para tirar dúvidas, dar ideias e receber avisos do Aresta.'
	String get whatsappSub => 'Participe para tirar dúvidas, dar ideias e receber avisos do Aresta.';

	/// pt: 'INSTAGRAM OFICIAL'
	String get instagramTitulo => 'INSTAGRAM OFICIAL';

	/// pt: 'Acompanhe as últimas novidades, atualizações e bastidores do aplicativo.'
	String get instagramSub => 'Acompanhe as últimas novidades, atualizações e bastidores do aplicativo.';

	/// pt: 'LINKEDIN DO PROJETO'
	String get linkedinTitulo => 'LINKEDIN DO PROJETO';

	/// pt: 'Acompanhe novidades, nosso crescimento e o lado corporativo do Aresta.'
	String get linkedinSub => 'Acompanhe novidades, nosso crescimento e o lado corporativo do Aresta.';

	/// pt: 'DISCORD DOS DESENVOLVEDORES'
	String get discordTitulo => 'DISCORD DOS DESENVOLVEDORES';

	/// pt: 'Converse com a equipe, acompanhe o código e colabore com o futuro do Aresta.'
	String get discordSub => 'Converse com a equipe, acompanhe o código e colabore com o futuro do Aresta.';

	/// pt: 'GITHUB DO ARESTA'
	String get githubTitulo => 'GITHUB DO ARESTA';

	/// pt: 'Acesse o perfil com os repositórios do github.'
	String get githubSub => 'Acesse o perfil com os repositórios do github.';

	/// pt: 'Termos de Uso e Privacidade'
	String get termosTitulo => 'Termos de Uso e Privacidade';

	/// pt: 'Controle voluntário de riscos e diretrizes de privacidade offline.'
	String get termosSub => 'Controle voluntário de riscos e diretrizes de privacidade offline.';

	/// pt: 'Aresta Climb v{versao} • Beta Aberto'
	String rodapeVersao({required Object versao}) => 'Aresta Climb v${versao} • Beta Aberto';

	/// pt: 'Uma iniciativa independente pelo montanhismo livre do Brasil.'
	String get iniciativaLivre => 'Uma iniciativa independente pelo montanhismo livre do Brasil.';

	/// pt: 'TERMOS E PRIVACIDADE'
	String get termosModalHeader => 'TERMOS E PRIVACIDADE';

	/// pt: 'POLÍTICA DE PRIVACIDADE'
	String get politicaModalHeader => 'POLÍTICA DE PRIVACIDADE';

	/// pt: 'TODAS AS PESSOAS QUE CONSTRUÍRAM O ARESTA'
	String get timeConhecaSubtitulo => 'TODAS AS PESSOAS QUE CONSTRUÍRAM O ARESTA';

	/// pt: 'Toque em uma foto para conhecer sua participação no projeto'
	String get timeToqueFotoLinhaTempo => 'Toque em uma foto para conhecer sua participação no projeto';

	/// pt: 'No projeto de {inicio} a {fim}'
	String timePeriodoAtividade({required Object inicio, required Object fim}) => 'No projeto de ${inicio} a ${fim}';

	/// pt: 'No projeto desde {inicio} até o presente'
	String timePeriodoAtePresente({required Object inicio}) => 'No projeto desde ${inicio} até o presente';

	/// pt: 'presente'
	String get timePresente => 'presente';

	/// pt: 'Fechar detalhes'
	String get timeFecharLinhaTempo => 'Fechar detalhes';

	/// pt: 'Código'
	String get timeAreaCodigo => 'Código';

	/// pt: 'Design'
	String get timeAreaDesign => 'Design';

	/// pt: 'Marketing'
	String get timeAreaMarketing => 'Marketing';

	/// pt: 'Growth'
	String get timeAreaGrowth => 'Growth';

	/// pt: 'O ARESTA É OPEN SOURCE'
	String get timeOpenSourceTitulo => 'O ARESTA É OPEN SOURCE';

	/// pt: 'Tem interesse em contribuir? Entre no nosso Discord e nos envie uma mensagem!'
	String get timeOpenSourceCorpo => 'Tem interesse em contribuir? Entre no nosso Discord e nos envie uma mensagem!';

	/// pt: 'MANTENEDORES E AUTORES DE CROQUIS'
	String get timeMantenedoresTitulo => 'MANTENEDORES E AUTORES DE CROQUIS';

	/// pt: 'Conquistadores, autores e associações locais que mapeiam, equipam e cuidam dos picos catalogados no Aresta.'
	String get timeMantenedoresSubtitulo => 'Conquistadores, autores e associações locais que mapeiam, equipam e cuidam dos picos catalogados no Aresta.';

	/// pt: 'É autor de um croqui? Saiba como assumir a revisão oficial'
	String get timeMantenedoresReivindicar => 'É autor de um croqui? Saiba como assumir a revisão oficial';

	/// pt: 'Ver todos os {n} croquis'
	String timeMantenedoresVerTodos({required Object n}) => 'Ver todos os ${n} croquis';

	/// pt: 'Mostrar menos'
	String get timeMantenedoresMostrarMenos => 'Mostrar menos';
}

// Path: configuracoes
class Translations$configuracoes$pt {
	Translations$configuracoes$pt.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt: 'Configurações'
	String get titulo => 'Configurações';

	/// pt: 'IDIOMA'
	String get idiomaTitulo => 'IDIOMA';

	/// pt: 'Altere instantaneamente o idioma de toda a interface do aplicativo.'
	String get idiomaSubtitulo => 'Altere instantaneamente o idioma de toda a interface do aplicativo.';

	/// pt: 'APARÊNCIA'
	String get aparenciaTitulo => 'APARÊNCIA';

	/// pt: 'Personalize o tema do aplicativo.'
	String get aparenciaSub => 'Personalize o tema do aplicativo.';

	/// pt: 'Escolher tema manualmente'
	String get escolherTemaManual => 'Escolher tema manualmente';

	/// pt: 'ESCURO'
	String get temaEscuro => 'ESCURO';

	/// pt: 'PERFIL E CADERNETA'
	String get perfilCadernetaTitulo => 'PERFIL E CADERNETA';

	/// pt: 'Exiba ou oculte seu perfil e o registro de cadenas nas vias sem apagar seus dados locais.'
	String get perfilCadernetaSub => 'Exiba ou oculte seu perfil e o registro de cadenas nas vias sem apagar seus dados locais.';

	/// pt: 'Exibir Perfil e Caderneta nas telas'
	String get exibirPerfilSwitch => 'Exibir Perfil e Caderneta nas telas';

	/// pt: 'MAPA 3D E CLIMA (EXPERIMENTAL)'
	String get exploracaoClimaBetaTitulo => 'MAPA 3D E CLIMA (EXPERIMENTAL)';

	/// pt: 'Substitui o mapa clássico pelo novo mapa 3D/2D experimental com radar de clima e fogo na aba Explorar e ativa o indicador de umidade na tela do pico.'
	String get exploracaoClimaBetaSub => 'Substitui o mapa clássico pelo novo mapa 3D/2D experimental com radar de clima e fogo na aba Explorar e ativa o indicador de umidade na tela do pico.';

	/// pt: 'Ativar novo Explorar e indicador de umidade'
	String get exploracaoClimaBetaSwitch => 'Ativar novo Explorar e indicador de umidade';

	/// pt: 'Conectar Editor'
	String get conectarEditorTitulo => 'Conectar Editor';

	/// pt: 'Digite o código de 8 caracteres gerado no Editor ou escaneie o QR Code.'
	String get conectarEditorInstrucao => 'Digite o código de 8 caracteres gerado no Editor ou escaneie o QR Code.';

	/// pt: 'ex: k9x2-p83a ou URL completa'
	String get conectarEditorHint => 'ex: k9x2-p83a ou URL completa';

	/// pt: 'ESCANEAR QR CODE'
	String get escanearQrBtn => 'ESCANEAR QR CODE';

	/// pt: 'Como funciona o Editor Desktop? Saiba mais'
	String get comoFuncionaEditor => 'Como funciona o Editor Desktop? Saiba mais';

	/// pt: 'CONECTAR'
	String get conectarBtn => 'CONECTAR';

	/// pt: 'MODO EXPERIMENTAL / PRÉVIA'
	String get modoExperimentalTitulo => 'MODO EXPERIMENTAL / PRÉVIA';

	/// pt: 'Visualizando croquis sincronizados em tempo real com o Editor Desktop.'
	String get modoExperimentalSub => 'Visualizando croquis sincronizados em tempo real com o Editor Desktop.';

	/// pt: 'VOLTAR PARA MODO OFICIAL'
	String get voltarModoOficialBtn => 'VOLTAR PARA MODO OFICIAL';

	/// pt: 'MODO OFICIAL'
	String get modoOficialTitulo => 'MODO OFICIAL';

	/// pt: 'Conectado à base oficial do Aresta Climb. Você pode conectar ao Editor Desktop para testar novos croquis em tempo real.'
	String get modoOficialSub => 'Conectado à base oficial do Aresta Climb. Você pode conectar ao Editor Desktop para testar novos croquis em tempo real.';

	/// pt: 'CONECTAR AO EDITOR / PRÉVIA'
	String get conectarEditorPreviaBtn => 'CONECTAR AO EDITOR / PRÉVIA';

	/// pt: 'Como fazer? Saiba mais'
	String get comoFazerSaibaMais => 'Como fazer? Saiba mais';

	/// pt: 'Voltando ao repositório oficial...'
	String get voltandoOficialToast => 'Voltando ao repositório oficial...';

	/// pt: 'Reativando dados experimentais locais...'
	String get reativandoExpToast => 'Reativando dados experimentais locais...';

	/// pt: 'REATIVAR MODO EXPERIMENTAL'
	String get reativarExpBtn => 'REATIVAR MODO EXPERIMENTAL';

	/// pt: 'Apagar Tudo?'
	String get apagarTudoTitulo => 'Apagar Tudo?';

	/// pt: 'Isso apagará permanentemente todo o índice experimental e todos os picos baixados nesse modo. Deseja continuar?'
	String get apagarTudoCorpo => 'Isso apagará permanentemente todo o índice experimental e todos os picos baixados nesse modo. Deseja continuar?';

	/// pt: 'APAGAR TUDO'
	String get apagarTudoBtn => 'APAGAR TUDO';

	/// pt: 'Ambiente experimental limpo.'
	String get ambienteExpLimpoToast => 'Ambiente experimental limpo.';

	/// pt: 'LIMPAR DADOS EXPERIMENTAIS'
	String get limparExpBtn => 'LIMPAR DADOS EXPERIMENTAIS';

	/// pt: 'Conectado ao repositório editor!'
	String get conectadoEditorToast => 'Conectado ao repositório editor!';

	/// pt: 'Erro: Não foi possível acessar o índice (Status {status})'
	String erroIndiceStatus({required Object status}) => 'Erro: Não foi possível acessar o índice (Status ${status})';

	/// pt: 'Erro de conexão: Verifique a URL'
	String get erroConexaoUrl => 'Erro de conexão: Verifique a URL';

	/// pt: 'TESTAR ALERTA DE OBSOLESCÊNCIA'
	String get testarObsolescenciaBtn => 'TESTAR ALERTA DE OBSOLESCÊNCIA';

	/// pt: 'TESTAR TELA DE BLOQUEIO'
	String get testarBloqueioBtn => 'TESTAR TELA DE BLOQUEIO';
}

// Path: explorar
class Translations$explorar$pt {
	Translations$explorar$pt.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt: 'Estimativa de viagem'
	String get viagemSheetTitulo => 'Estimativa de viagem';

	/// pt: 'Tempo médio (fluxo normal)'
	String get viagemSheetTempoMedioRotulo => 'Tempo médio (fluxo normal)';

	/// pt: 'Distância por estrada'
	String get viagemSheetDistanciaEstradaRotulo => 'Distância por estrada';

	/// pt: 'Calculado offline pelas vias e limites do OpenStreetMap a partir da sua localização atual. Não considera trânsito em tempo real — em horários de pico o trajeto pode levar mais tempo.'
	String get viagemSheetNotaExplicativa => 'Calculado offline pelas vias e limites do OpenStreetMap a partir da sua localização atual. Não considera trânsito em tempo real — em horários de pico o trajeto pode levar mais tempo.';

	/// pt: 'Ver trânsito no Google Maps'
	String get viagemSheetVerTransitoMapsBtn => 'Ver trânsito no Google Maps';

	/// pt: 'Entendi'
	String get viagemSheetFecharBtn => 'Entendi';

	/// pt: 'Buscar pico, cidade ou via...'
	String get buscaHint => 'Buscar pico, cidade ou via...';

	/// pt: 'Trocar serving'
	String get trocarServing => 'Trocar serving';

	/// pt: 'Até {km} km'
	String ateKm({required Object km}) => 'Até ${km} km';

	/// pt: 'Vias (Brasileiro)'
	String get viasBrasileiro => 'Vias (Brasileiro)';

	/// pt: 'Boulder (Escala V)'
	String get boulderEscalaV => 'Boulder (Escala V)';

	/// pt: 'Filtros e Ordenação'
	String get filtrosOrdenacao => 'Filtros e Ordenação';

	/// pt: 'ORDENAÇÃO'
	String get ordenacaoSecao => 'ORDENAÇÃO';

	/// pt: 'Mais próximos'
	String get maisProximos => 'Mais próximos';

	/// pt: 'Alfabético (A-Z)'
	String get alfabeticoAZ => 'Alfabético (A-Z)';

	/// pt: 'Mais escaladas'
	String get maisEscaladas => 'Mais escaladas';

	/// pt: 'MODALIDADES'
	String get modalidadesSecao => 'MODALIDADES';

	/// pt: 'DIFICULDADE NO CATÁLOGO'
	String get dificuldadeSecao => 'DIFICULDADE NO CATÁLOGO';

	/// pt: 'ALCANCE E DISPONIBILIDADE'
	String get alcanceSecao => 'ALCANCE E DISPONIBILIDADE';

	/// pt: 'Salvos Offline'
	String get salvosOffline => 'Salvos Offline';

	/// pt: 'Ver {total} picos'
	String verNPicos({required Object total}) => 'Ver ${total} picos';

	/// pt: 'Mapa'
	String get modoMapa => 'Mapa';

	/// pt: 'Dividir'
	String get modoDividir => 'Dividir';

	/// pt: 'Lista'
	String get modoLista => 'Lista';

	/// pt: '{n} PICOS'
	String contagemPicos({required Object n}) => '${n} PICOS';

	/// pt: 'VER NO MAPA'
	String get verNoMapa => 'VER NO MAPA';

	/// pt: 'Nenhum pico encontrado.'
	String get nenhumPicoEncontrado => 'Nenhum pico encontrado.';

	/// pt: 'Setor Principal'
	String get setorPrincipal => 'Setor Principal';

	/// pt: '{metros} m acima do mar'
	String acimaDoMar({required Object metros}) => '${metros} m acima do mar';

	/// pt: 'Clima e Fogo'
	String get botaoClimaMapa => 'Clima e Fogo';

	/// pt: 'Aviso de uso'
	String get avisoClimaTitulo => 'Aviso de uso';

	/// pt: 'O Aresta combina 3 fontes observadas de radar, pluviômetros e focos de calor (RainViewer, CEMADEN e INPE BDQueimadas) e 3 recursos públicos de missões da NASA (FIRMS VIIRS/MODIS, SRTM 30m e Blue Marble), atualizados a cada 10 minutos. Ainda estamos validando a precisão dessas informações contra estações independentes. Use esta ferramenta como referência, e não como verdade absoluta.'
	String get avisoClimaCorpo => 'O Aresta combina 3 fontes observadas de radar, pluviômetros e focos de calor (RainViewer, CEMADEN e INPE BDQueimadas) e 3 recursos públicos de missões da NASA (FIRMS VIIRS/MODIS, SRTM 30m e Blue Marble), atualizados a cada 10 minutos. Ainda estamos validando a precisão dessas informações contra estações independentes. Use esta ferramenta como referência, e não como verdade absoluta.';

	/// pt: 'OK, exibir no mapa'
	String get avisoClimaConfirmar => 'OK, exibir no mapa';

	/// pt: 'Ver fontes'
	String get botaoVerEstatisticasClima => 'Ver fontes';

	/// pt: 'Atualizado agora'
	String get climaAtualizadoAgora => 'Atualizado agora';

	/// pt: 'Atualizado há {min} min'
	String climaAtualizadoHaMin({required Object min}) => 'Atualizado há ${min} min';

	/// pt: 'Dados defasados ({min} min)'
	String climaDadosAntigosHaMin({required Object min}) => 'Dados defasados (${min} min)';

	/// pt: 'Radar indisponível desde {hora}'
	String climaRadarIndisponivelDesde({required Object hora}) => 'Radar indisponível desde ${hora}';
}

// Path: feedback
class Translations$feedback$pt {
	Translations$feedback$pt.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt: 'Sobre o que é a sugestão?'
	String get perguntaTipo => 'Sobre o que é a sugestão?';

	/// pt: 'Sobre o Croqui'
	String get sobreCroqui => 'Sobre o Croqui';

	/// pt: 'Sobre o App'
	String get sobreApp => 'Sobre o App';

	/// pt: 'Descreva o problema ou sugestão...'
	String get hintDescricao => 'Descreva o problema ou sugestão...';

	/// pt: 'Feedback público. Nenhum dado pessoal é exposto.'
	String get avisoPublico => 'Feedback público. Nenhum dado pessoal é exposto.';

	/// pt: 'Enviar'
	String get enviarBtn => 'Enviar';

	/// pt: 'Feedback recebido! Muito obrigado por ajudar a melhorar o app.'
	String get recebidoObrigado => 'Feedback recebido! Muito obrigado por ajudar a melhorar o app.';

	/// pt: 'Verificação automática indisponível neste sistema Android modificado. Envie seu relato pelos canais da nossa comunidade (WhatsApp ou GitHub)!'
	String get indisponivelSemAtestacao => 'Verificação automática indisponível neste sistema Android modificado. Envie seu relato pelos canais da nossa comunidade (WhatsApp ou GitHub)!';
}

// Path: home
class Translations$home$pt {
	Translations$home$pt.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt: 'Configurações'
	String get configuracoesTooltip => 'Configurações';

	/// pt: 'Sincronizar catálogo e croquis'
	String get sincronizarTooltip => 'Sincronizar catálogo e croquis';

	/// pt: 'BEM VINDO!'
	String get boasVindas => 'BEM VINDO!';

	/// pt: 'BORA PRA PEDRA?'
	String get boraPraPedra => 'BORA PRA PEDRA?';

	/// pt: 'O guia definitivo para facilitar a sua escalada. Explore setores, vias e boulders locais e salve os croquis para acessar totalmente offline.'
	String get descricaoHeroi => 'O guia definitivo para facilitar a sua escalada. Explore setores, vias e boulders locais e salve os croquis para acessar totalmente offline.';

	/// pt: 'Buscar picos, setores ou vias...'
	String get buscaHint => 'Buscar picos, setores ou vias...';

	/// pt: 'Erro ao abrir o croqui salvo. Tente sincronizar novamente.'
	String get erroAbrirSalvo => 'Erro ao abrir o croqui salvo. Tente sincronizar novamente.';

	/// pt: 'Este croqui ainda não está salvo offline. Conecte-se à internet para abri-lo.'
	String get croquiNaoSalvoOffline => 'Este croqui ainda não está salvo offline. Conecte-se à internet para abri-lo.';

	/// pt: 'MAIS PRÓXIMOS DE VOCÊ'
	String get maisProximosTitulo => 'MAIS PRÓXIMOS DE VOCÊ';

	/// pt: 'Permita o acesso à localização para ver os picos mais próximos de você.'
	String get permitaLocalizacao => 'Permita o acesso à localização para ver os picos mais próximos de você.';

	/// pt: 'Permitir Localização'
	String get permitirLocalizacaoBtn => 'Permitir Localização';

	/// pt: 'Aguardando sinal de GPS...'
	String get aguardandoGps => 'Aguardando sinal de GPS...';

	/// pt: 'Nenhum pico com localização encontrada.'
	String get nenhumPicoLocalizado => 'Nenhum pico com localização encontrada.';

	/// pt: 'VER MAIS'
	String get verMais => 'VER MAIS';

	/// pt: 'COMO FUNCIONA'
	String get comoFunciona => 'COMO FUNCIONA';

	/// pt: 'GUIA RÁPIDO DO ARESTA'
	String get guiaRapidoTitulo => 'GUIA RÁPIDO DO ARESTA';

	/// pt: 'Tudo o que você precisa pra sair do app direto pro paredão.'
	String get guiaRapidoSubtitulo => 'Tudo o que você precisa pra sair do app direto pro paredão.';

	/// pt: 'ENCONTRE O PICO'
	String get passo1Titulo => 'ENCONTRE O PICO';

	/// pt: 'Veja o tempo de viagem no carrossel ou explore o Globo 3D/2D com relevo, seu GPS ao vivo, radar de chuva e nível de umidade da rocha.'
	String get passo1Desc => 'Veja o tempo de viagem no carrossel ou explore o Globo 3D/2D com relevo, seu GPS ao vivo, radar de chuva e nível de umidade da rocha.';

	/// pt: 'SALVE OFFLINE'
	String get passo2Titulo => 'SALVE OFFLINE';

	/// pt: 'Abra qualquer pico na hora estando online ou baixe o guia completo para navegar 100% sem sinal na base da falésia.'
	String get passo2Desc => 'Abra qualquer pico na hora estando online ou baixe o guia completo para navegar 100% sem sinal na base da falésia.';

	/// pt: 'CROQUI INTERATIVO'
	String get passo3Titulo => 'CROQUI INTERATIVO';

	/// pt: 'Toque nas linhas do paredão para consultar graus e proteções, e confira ou reporte alertas rápidos na rocha (🐝, 🪨, 🔩, ⚠️).'
	String get passo3Desc => 'Toque nas linhas do paredão para consultar graus e proteções, e confira ou reporte alertas rápidos na rocha (🐝, 🪨, 🔩, ⚠️).';

	/// pt: 'CADERNETA & COMUNIDADE'
	String get passo4Titulo => 'CADERNETA & COMUNIDADE';

	/// pt: 'Registre cadenas, vote no consenso de grau e expanda vídeos e betas da comunidade só quando quiser (fechados por padrão contra spoilers).'
	String get passo4Desc => 'Registre cadenas, vote no consenso de grau e expanda vídeos e betas da comunidade só quando quiser (fechados por padrão contra spoilers).';

	/// pt: 'ATALHO PARA O INÍCIO'
	String get passo5Titulo => 'ATALHO PARA O INÍCIO';

	/// pt: 'Toque em voltar para subir um nível ou mantenha o botão voltar pressionado para saltar direto de volta ao Início.'
	String get passo5Desc => 'Toque em voltar para subir um nível ou mantenha o botão voltar pressionado para saltar direto de volta ao Início.';

	/// pt: 'COMPARTILHE'
	String get passo6Titulo => 'COMPARTILHE';

	/// pt: 'Envie links de vias, setores e picos para sua cordada abrir direto no app ou navegador.'
	String get passo6Desc => 'Envie links de vias, setores e picos para sua cordada abrir direto no app ou navegador.';

	/// pt: 'CONSERVAÇÃO E ACESSO'
	String get conservacaoTitulo => 'CONSERVAÇÃO E ACESSO';

	/// pt: 'O acesso aos picos depende de cuidado, ética e envolvimento com as comunidades locais. Cada local tem suas regras, seus guardiões e sua história. Escalar com responsabilidade é garantir que os picos continuem abertos.'
	String get conservacaoCorpo => 'O acesso aos picos depende de cuidado, ética e envolvimento com as comunidades locais. Cada local tem suas regras, seus guardiões e sua história. Escalar com responsabilidade é garantir que os picos continuem abertos.';

	/// pt: 'Todos'
	String get buscaTodos => 'Todos';

	/// pt: 'Picos'
	String get buscaPicos => 'Picos';

	/// pt: 'Setores'
	String get buscaSetores => 'Setores';

	/// pt: 'Dica: pesquise por picos, setores, vias ou graus (ex: 7a, V4)'
	String get buscaDica => 'Dica: pesquise por picos, setores, vias ou graus (ex: 7a, V4)';

	/// pt: 'Nenhum resultado encontrado.'
	String get buscaNenhumResultado => 'Nenhum resultado encontrado.';

	/// pt: 'Filtro: {filtro}'
	String buscaFiltroPrefixo({required Object filtro}) => 'Filtro: ${filtro}';

	/// pt: 'SALVOS OFFLINE ({n})'
	String salvosOfflineTitulo({required Object n}) => 'SALVOS OFFLINE (${n})';

	/// pt: 'VER TODOS'
	String get verTodosCroquis => 'VER TODOS';
}

// Path: legal
class Translations$legal$pt {
	Translations$legal$pt.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt: 'Termos de Uso'
	String get termosTitulo => 'Termos de Uso';

	/// pt: 'Política de Privacidade'
	String get politicaTitulo => 'Política de Privacidade';

	/// pt: 'Erro ao carregar os termos. Por favor, tente novamente mais tarde.'
	String get erroTermos => 'Erro ao carregar os termos. Por favor, tente novamente mais tarde.';

	/// pt: 'Erro ao carregar a política.'
	String get erroPolitica => 'Erro ao carregar a política.';

	/// pt: '🌟 Atualizamos nossos documentos legais. Por favor, revise-os e confirme seu aceite.'
	String get bannerAtualizacao => '🌟 Atualizamos nossos documentos legais. Por favor, revise-os e confirme seu aceite.';

	/// pt: 'Data da atualização: {data}'
	String dataAtualizacao({required Object data}) => 'Data da atualização: ${data}';

	/// pt: 'Aceito em {data} às {hora}'
	String aceitoEm({required Object data, required Object hora}) => 'Aceito em ${data} às ${hora}';

	/// pt: 'Li e concordo com os Termos de Uso e a Política de Privacidade.'
	String get concordoCheckbox => 'Li e concordo com os Termos de Uso e a Política de Privacidade.';

	/// pt: 'Aceitar Termos e Continuar'
	String get aceitarContinuar => 'Aceitar Termos e Continuar';

	/// pt: 'Alterar idioma'
	String get selecionarIdiomaTooltip => 'Alterar idioma';
}

// Path: meus_croquis
class Translations$meus_croquis$pt {
	Translations$meus_croquis$pt.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt: 'MEUS CROQUIS'
	String get croquisTitulo => 'MEUS CROQUIS';

	/// pt: 'ARMAZENAMENTO OFFLINE'
	String get croquisSubtitulo => 'ARMAZENAMENTO OFFLINE';

	/// pt: 'Nenhum croqui salvo offline ainda.'
	String get croquisVazio => 'Nenhum croqui salvo offline ainda.';

	/// pt: 'ABRIR OFFLINE'
	String get croquisAbrirOffline => 'ABRIR OFFLINE';

	/// pt: 'Erro ao abrir o guia offline.'
	String get croquisErroAbrir => 'Erro ao abrir o guia offline.';

	/// pt: 'Excluir?'
	String get croquisExcluirTitulo => 'Excluir?';

	/// pt: 'Deseja excluir o guia de {nome}?'
	String croquisExcluirPergunta({required Object nome}) => 'Deseja excluir o guia de ${nome}?';

	/// pt: 'Guia excluído.'
	String get croquisExcluidoToast => 'Guia excluído.';

	/// pt: 'Erro ao excluir guia.'
	String get croquisErroExcluirToast => 'Erro ao excluir guia.';

	/// pt: 'Guia removido do armazenamento offline.'
	String get croquisGuiaRemovidoToast => 'Guia removido do armazenamento offline.';

	/// pt: 'Salvar Offline ({tamanho})'
	String offlineSalvarComTamanho({required Object tamanho}) => 'Salvar Offline (${tamanho})';

	/// pt: 'Salvar Offline'
	String get offlineSalvarSemTamanho => 'Salvar Offline';

	/// pt: 'MODO ONLINE'
	String get offlineModoOnlineTitulo => 'MODO ONLINE';

	/// pt: 'Você está navegando via internet. Salve o guia completo para usar sem sinal na pedra.'
	String get offlineModoOnlineDesc => 'Você está navegando via internet. Salve o guia completo para usar sem sinal na pedra.';

	/// pt: 'BAIXANDO ({pct}%)...'
	String offlineBaixandoPct({required Object pct}) => 'BAIXANDO (${pct}%)...';

	/// pt: 'SALVAR PARA A PEDRA?'
	String get offlineSalvarParaPedraTitulo => 'SALVAR PARA A PEDRA?';

	/// pt: 'Lembre-se: na rocha não há sinal de internet. Para consultar os croquis e graus de {nome} sem conexão, salve o guia offline.'
	String offlineSalvarParaPedraCorpo({required Object nome}) => 'Lembre-se: na rocha não há sinal de internet. Para consultar os croquis e graus de ${nome} sem conexão, salve o guia offline.';

	/// pt: 'Sair sem Salvar'
	String get offlineSairSemSalvar => 'Sair sem Salvar';

	/// pt: 'VOCÊ ESTÁ SEM CONEXÃO'
	String get offlineSemConexaoTitulo => 'VOCÊ ESTÁ SEM CONEXÃO';

	/// pt: 'Este conteúdo faz parte do croqui {nome}, que ainda não está salvo offline no seu aparelho. Quando voltar a ter conexão com a internet, tente novamente para abri-lo.'
	String offlineSemConexaoCorpo({required Object nome}) => 'Este conteúdo faz parte do croqui ${nome}, que ainda não está salvo offline no seu aparelho. Quando voltar a ter conexão com a internet, tente novamente para abri-lo.';

	/// pt: 'Ainda sem conexão com a internet. Verifique sua rede e tente novamente.'
	String get offlineAindaSemConexao => 'Ainda sem conexão com a internet. Verifique sua rede e tente novamente.';

	/// pt: 'Tentando conectar...'
	String get offlineTentandoConectar => 'Tentando conectar...';

	/// pt: 'Explorar croquis'
	String get croquisExplorarBtn => 'Explorar croquis';
}

// Path: modalidades
class Translations$modalidades$pt {
	Translations$modalidades$pt.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt: 'Esportiva'
	String get esportiva => 'Esportiva';

	/// pt: 'Esportivas'
	String get esportivas => 'Esportivas';

	/// pt: 'esportivas'
	String get esportivasMinusculo => 'esportivas';

	/// pt: 'Móvel'
	String get movel => 'Móvel';

	/// pt: 'Móveis'
	String get moveis => 'Móveis';

	/// pt: 'móveis'
	String get moveisMinusculo => 'móveis';

	/// pt: 'Móvel / Trad'
	String get movelTrad => 'Móvel / Trad';

	/// pt: 'Boulder'
	String get boulder => 'Boulder';

	/// pt: 'Boulders'
	String get boulders => 'Boulders';

	/// pt: 'boulders'
	String get bouldersMinusculo => 'boulders';

	/// pt: 'Multienfiada'
	String get multienfiada => 'Multienfiada';

	/// pt: 'Multienfiadas'
	String get multienfiadas => 'Multienfiadas';

	/// pt: 'múltiplas enfiadas'
	String get multiplasEnfiadasMinusculo => 'múltiplas enfiadas';

	/// pt: 'Paredão'
	String get paredao => 'Paredão';

	/// pt: 'Highline'
	String get highline => 'Highline';

	/// pt: 'Highlines'
	String get highlines => 'Highlines';

	/// pt: 'highlines'
	String get highlinesMinusculo => 'highlines';

	/// pt: 'Mista'
	String get mista => 'Mista';

	/// pt: 'Outro'
	String get outro => 'Outro';

	/// pt: 'Outras'
	String get outras => 'Outras';

	/// pt: 'Via'
	String get via => 'Via';

	/// pt: 'Vias'
	String get vias => 'Vias';

	/// pt: 'vias'
	String get viasMinusculo => 'vias';

	/// pt: 'escalada'
	String get escaladaMinusculo => 'escalada';

	/// pt: 'escaladas'
	String get escaladasMinusculo => 'escaladas';

	/// pt: 'setor'
	String get setorMinusculo => 'setor';

	/// pt: 'setores'
	String get setoresMinusculo => 'setores';

	/// pt: 'SETORES'
	String get setoresCaixaAlta => 'SETORES';

	/// pt: '{qtd} de {total} {plural}'
	String deTotal({required Object qtd, required Object total, required Object plural}) => '${qtd} de ${total} ${plural}';

	/// pt: 'À Vista'
	String get estiloAVista => 'À Vista';

	/// pt: 'Flash'
	String get estiloFlash => 'Flash';

	/// pt: 'Trabalhado'
	String get estiloTrabalhado => 'Trabalhado';

	/// pt: 'Tentativa'
	String get estiloTentativa => 'Tentativa';

	/// pt: 'Guiado'
	String get estiloGuiado => 'Guiado';

	/// pt: 'Top Rope'
	String get estiloTopRope => 'Top Rope';

	/// pt: 'Solo'
	String get estiloSolo => 'Solo';

	/// pt: 'tentativa'
	String get estiloTentativaSingular => 'tentativa';

	/// pt: 'tentativas'
	String get estiloTentativaPlural => 'tentativas';

	/// pt: 'esportiva'
	String get esportivaMinusculo => 'esportiva';

	/// pt: 'móvel'
	String get movelMinusculo => 'móvel';

	/// pt: 'boulder'
	String get boulderMinusculo => 'boulder';

	/// pt: 'multienfiada'
	String get multienfiadaMinusculo => 'multienfiada';

	/// pt: 'multienfiadas'
	String get multienfiadasMinusculo => 'multienfiadas';

	/// pt: 'highline'
	String get highlineMinusculo => 'highline';
}

// Path: navegacao
class Translations$navegacao$pt {
	Translations$navegacao$pt.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt: 'INÍCIO'
	String get inicio => 'INÍCIO';

	/// pt: 'EXPLORAR'
	String get explorar => 'EXPLORAR';

	/// pt: 'CROQUIS'
	String get meusCroquis => 'CROQUIS';

	/// pt: 'COMUNIDADE'
	String get comunidade => 'COMUNIDADE';

	/// pt: 'PERFIL'
	String get perfil => 'PERFIL';

	/// pt: 'Início'
	String get inicioCurto => 'Início';

	/// pt: 'GPS'
	String get gps => 'GPS';

	/// pt: 'Mapa Global'
	String get mapaGlobalTitulo => 'Mapa Global';

	/// pt: 'Escanear QR Code'
	String get qrTituloPagina => 'Escanear QR Code';

	/// pt: 'Aponte a câmera para o QR Code do repositório'
	String get qrAponteCamera => 'Aponte a câmera para o QR Code\ndo repositório';

	/// pt: 'GPS desligado; centralizando na última localização conhecida.'
	String get gpsDesligadoUltimaConhecida => 'GPS desligado; centralizando na última localização conhecida.';

	/// pt: 'Ative o GPS do aparelho para centralizar na sua localização.'
	String get gpsAtiveAparelho => 'Ative o GPS do aparelho para centralizar na sua localização.';

	/// pt: 'Permissão de localização negada.'
	String get gpsPermissaoNegada => 'Permissão de localização negada.';

	/// pt: 'Não foi possível obter o sinal de GPS no momento.'
	String get gpsSinalIndisponivel => 'Não foi possível obter o sinal de GPS no momento.';
}

// Path: perfil
class Translations$perfil$pt {
	Translations$perfil$pt.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt: 'Escalador'
	String get escaladorPadrao => 'Escalador';

	/// pt: 'Editar perfil'
	String get editarBtn => 'Editar perfil';

	/// pt: 'CADENAS'
	String get metricaCadenas => 'CADENAS';

	/// pt: 'TENTATIVAS'
	String get metricaTentativas => 'TENTATIVAS';

	/// pt: 'PICOS'
	String get metricaPicos => 'PICOS';

	/// pt: 'VIAS'
	String get metricaVias => 'VIAS';

	/// pt: 'Entrar na conta'
	String get entrarConta => 'Entrar na conta';

	/// pt: 'Minha caderneta'
	String get minhaCaderneta => 'Minha caderneta';

	/// pt: 'Meus croquis offline'
	String get meusCroquisOffline => 'Meus croquis offline';

	/// pt: 'Dados e privacidade'
	String get dadosPrivacidade => 'Dados e privacidade';

	/// pt: 'Sair'
	String get sair => 'Sair';

	/// pt: 'Excluir conta'
	String get excluirConta => 'Excluir conta';

	/// pt: 'ID público copiado!'
	String get idCopiadoToast => 'ID público copiado!';

	/// pt: 'Sem conexão com a internet. Conecte-se para excluir sua conta.'
	String get semConexaoExcluir => 'Sem conexão com a internet. Conecte-se para excluir sua conta.';

	/// pt: 'Não foi possível excluir a conta neste momento.'
	String get erroExcluirConta => 'Não foi possível excluir a conta neste momento.';

	/// pt: 'Editar Perfil'
	String get dialogEditarTitulo => 'Editar Perfil';

	/// pt: 'Alterar foto de perfil'
	String get alterarFoto => 'Alterar foto de perfil';

	/// pt: 'Nome do atleta'
	String get nomeAtletaLabel => 'Nome do atleta';

	/// pt: 'Dados e Privacidade'
	String get privacidadeTitulo => 'Dados e Privacidade';

	/// pt: 'O Aresta Climb respeita a soberania e a privacidade dos seus dados. Sua caderneta é estritamente privada. Contribuições públicas de graduação e alertas utilizam exclusivamente seu ID de Autor público, sem expor dados pessoais.'
	String get privacidadeCorpo => 'O Aresta Climb respeita a soberania e a privacidade dos seus dados. Sua caderneta é estritamente privada. Contribuições públicas de graduação e alertas utilizam exclusivamente seu ID de Autor público, sem expor dados pessoais.';

	/// pt: 'ID DE AUTOR PÚBLICO (NANOID)'
	String get idPublicoLabel => 'ID DE AUTOR PÚBLICO (NANOID)';

	/// pt: 'Copiar ID público'
	String get copiarIdTooltip => 'Copiar ID público';

	/// pt: 'Deseja realmente sair?'
	String get sairPergunta => 'Deseja realmente sair?';

	/// pt: 'Sua caderneta pessoal e histórico permanecem preservados com segurança no dispositivo.'
	String get sairCorpo => 'Sua caderneta pessoal e histórico permanecem preservados com segurança no dispositivo.';

	/// pt: 'Excluir conta permanentemente?'
	String get excluirPergunta => 'Excluir conta permanentemente?';

	/// pt: 'Esta ação é irreversível. Sua conta, foto de perfil e todas as cadenas sincronizadas serão apagadas permanentemente da nuvem e deste dispositivo.'
	String get excluirCorpo => 'Esta ação é irreversível. Sua conta, foto de perfil e todas as cadenas sincronizadas serão apagadas permanentemente da nuvem e deste dispositivo.';

	/// pt: 'Completar Perfil'
	String get completarTitulo => 'Completar Perfil';

	/// pt: 'Outros usuários poderão ver este nome nas suas contribuições, comentários e votos.'
	String get avisoNomePublico => 'Outros usuários poderão ver este nome nas suas contribuições, comentários e votos.';

	/// pt: 'Usar avatar padrão do Aresta'
	String get usarAvatarPadrao => 'Usar avatar padrão do Aresta';

	/// pt: 'Clube ou associação (opcional)'
	String get clubeAssociacaoLabel => 'Clube ou associação (opcional)';

	/// pt: 'Nome do clube ou associação'
	String get clubeOutroLabel => 'Nome do clube ou associação';

	/// pt: 'Filtrar clube ou associação...'
	String get clubePesquisarHint => 'Filtrar clube ou associação...';

	/// pt: 'Informe seu nome público de exibição (até 50 caracteres).'
	String get nomeObrigatorioErro => 'Informe seu nome público de exibição (até 50 caracteres).';

	/// pt: 'Salvar e continuar'
	String get concluirCadastroBtn => 'Salvar e continuar';
}

// Path: pico
class Translations$pico$pt {
	Translations$pico$pt.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt: 'Compartilhar pico'
	String get compartilharTooltip => 'Compartilhar pico';

	/// pt: 'Excluir guia'
	String get excluirGuiaTooltip => 'Excluir guia';

	/// pt: 'Buscar boulder'
	String get buscarBoulderTooltip => 'Buscar boulder';

	/// pt: 'Buscar via'
	String get buscarViaTooltip => 'Buscar via';

	/// pt: 'Setores & Escaladas'
	String get cardSetoresTitulo => 'Setores & Escaladas';

	/// pt: 'Explore setores, vias e boulders com filtros e mapas integrados'
	String get cardSetoresSubtitulo => 'Explore setores, vias e boulders com filtros e mapas integrados';

	/// pt: 'Explorar Local'
	String get cardExplorarTitulo => 'Explorar Local';

	/// pt: 'Como chegar, mapas gerais do croqui, clima e informações úteis.'
	String get cardExplorarSubtitulo => 'Como chegar, mapas gerais do croqui, clima e informações úteis.';

	/// pt: 'Regras e recomendações'
	String get cardRegrasTitulo => 'Regras e recomendações';

	/// pt: 'Normas de conduta ecológica, segurança básica, ética e boa convivência.'
	String get cardRegrasSubtitulo => 'Normas de conduta ecológica, segurança básica, ética e boa convivência.';

	/// pt: 'Comunidade'
	String get cardComunidadeTitulo => 'Comunidade';

	/// pt: 'Redes sociais, canal de Whatsapp, patrocinadores e comércio local.'
	String get cardComunidadeSubtitulo => 'Redes sociais, canal de Whatsapp, patrocinadores e comércio local.';

	/// pt: 'Conheça os autores, colaboradores e agradecimentos.'
	String get cardCreditosSubtitulo => 'Conheça os autores, colaboradores e agradecimentos.';

	/// pt: 'Voltar para o Mapa do Setor'
	String get voltarMapaSetor => 'Voltar para o Mapa do Setor';

	/// pt: 'Croqui por {autores}'
	String croquiPor({required Object autores}) => 'Croqui por ${autores}';

	/// pt: 'Informações do Local'
	String get infoLocal => 'Informações do Local';

	/// pt: 'Nome'
	String get campoNome => 'Nome';

	/// pt: 'Estado'
	String get campoEstado => 'Estado';

	/// pt: 'Mais Informações'
	String get maisInfoSecao => 'Mais Informações';

	/// pt: 'Mapas Gerais'
	String get mapasGerais => 'Mapas Gerais';

	/// pt: 'Nenhum elemento disponível.'
	String get nenhumElemento => 'Nenhum elemento disponível.';

	/// pt: 'Buscar boulder (ex: V4) ou setor...'
	String get buscarBoulderHint => 'Buscar boulder (ex: V4) ou setor...';

	/// pt: 'Buscar escalada (ex: 7a) ou setor...'
	String get buscarEscaladaHint => 'Buscar escalada (ex: 7a) ou setor...';

	/// pt: 'Dificuldade: {grau}'
	String dificuldadePrefixo({required Object grau}) => 'Dificuldade: ${grau}';

	/// pt: 'Última atualização: Não informada'
	String get ultimaAtualizacaoNaoInformada => 'Última atualização: Não informada';

	/// pt: 'Última atualização: Hoje às {hora}'
	String ultimaAtualizacaoHoje({required Object hora}) => 'Última atualização: Hoje às ${hora}';

	/// pt: 'Última atualização: Ontem às {hora}'
	String ultimaAtualizacaoOntem({required Object hora}) => 'Última atualização: Ontem às ${hora}';

	/// pt: 'Última atualização: {data} às {hora}'
	String ultimaAtualizacaoData({required Object data, required Object hora}) => 'Última atualização: ${data} às ${hora}';

	/// pt: 'EXPLORAR O LOCAL'
	String get subExplorarTitulo => 'EXPLORAR O LOCAL';

	/// pt: 'Apresentação geral e introdução ao local.'
	String get subIntroSubtitulo => 'Apresentação geral e introdução ao local.';

	/// pt: 'Sobre o local'
	String get subSobreLocal => 'Sobre o local';

	/// pt: 'História do complexo de montanha, conquistas pioneiras e curiosidades locais.'
	String get subSobreLocalSubtitulo => 'História do complexo de montanha, conquistas pioneiras e curiosidades locais.';

	/// pt: 'Como chegar'
	String get subComoChegar => 'Como chegar';

	/// pt: 'Instruções de acesso e navegação até a base da montanha.'
	String get subComoChegarSubtitulo => 'Instruções de acesso e navegação até a base da montanha.';

	/// pt: 'Abrir no Google Maps'
	String get subAbrirMaps => 'Abrir no Google Maps';

	/// pt: 'Ver localização e traçar rota até o pico.'
	String get subAbrirMapsSubtitulo => 'Ver localização e traçar rota até o pico.';

	/// pt: 'Informações extras sobre o local.'
	String get subExtrasSubtitulo => 'Informações extras sobre o local.';

	/// pt: 'COMUNIDADE'
	String get subComunidadeTitulo => 'COMUNIDADE';

	/// pt: 'Informações'
	String get subInformacoes => 'Informações';

	/// pt: 'Associação Local'
	String get subAssociacaoLocal => 'Associação Local';

	/// pt: 'Parceiros'
	String get subParceiros => 'Parceiros';

	/// pt: 'Comércio local'
	String get subComercioLocal => 'Comércio local';

	/// pt: 'APOIE O PICO'
	String get subApoieTitulo => 'APOIE O PICO';

	/// pt: 'Doação via Pix'
	String get subDoacaoPix => 'Doação via Pix';

	/// pt: 'Ajude a comprar chapeletas e correntes de inox. Chave: {chave}'
	String subDoacaoPixSubtitulo({required Object chave}) => 'Ajude a comprar chapeletas e correntes de inox.\nChave: ${chave}';

	/// pt: 'Chave PIX copiada para a área de transferência!'
	String get subPixCopiadoToast => 'Chave PIX copiada para a área de transferência!';

	/// pt: 'Produtos do pico'
	String get subProdutos => 'Produtos do pico';

	/// pt: 'Seja um patrocinador'
	String get subPatrocinador => 'Seja um patrocinador';

	/// pt: 'Sua marca associada ética e ecologicamente à rocha.'
	String get subPatrocinadorSubtitulo => 'Sua marca associada ética e ecologicamente à rocha.';

	/// pt: 'Envie uma informação'
	String get subEnviarInfo => 'Envie uma informação';

	/// pt: 'Contribuir sugerindo novas vias ou correções.'
	String get subEnviarInfoSubtitulo => 'Contribuir sugerindo novas vias ou correções.';

	/// pt: 'REGRAS E RECOMENDAÇÕES'
	String get regrasTitulo => 'REGRAS E RECOMENDAÇÕES';

	/// pt: 'Nenhuma regra específica cadastrada para este local. Por favor, siga as normas de conduta ética e ambiental padrão.'
	String get regrasVazio => 'Nenhuma regra específica cadastrada para este local. Por favor, siga as normas de conduta ética e ambiental padrão.';

	/// pt: 'Funcionalidades GPS em breve'
	String get gpsEmBreve => 'Funcionalidades GPS em breve';

	/// pt: 'SETORES & ESCALADAS'
	String get setorTituloPagina => 'SETORES & ESCALADAS';

	/// pt: 'Compartilhar setor'
	String get setorCompartilharTooltip => 'Compartilhar setor';

	/// pt: 'Compartilhar grupo'
	String get setorCompartilharGrupoTooltip => 'Compartilhar grupo';

	/// pt: 'Nenhum setor disponível.'
	String get setorNenhumSetorDisponivel => 'Nenhum setor disponível.';

	/// pt: 'Nenhuma via disponível.'
	String get setorNenhumaViaDisponivel => 'Nenhuma via disponível.';

	/// pt: 'Nenhum boulder disponível.'
	String get setorNenhumBoulderDisponivel => 'Nenhum boulder disponível.';

	/// pt: 'Nenhum setor ou escalada cadastrado para este local no momento.'
	String get setorNenhumSetorCadastrado => 'Nenhum setor ou escalada cadastrado para este local no momento.';

	/// pt: 'Nenhum setor encontrado com os filtros selecionados.'
	String get setorNenhumSetorFiltrado => 'Nenhum setor encontrado com os filtros selecionados.';

	/// pt: 'Nenhuma escalada encontrada com os filtros selecionados.'
	String get setorNenhumaEscaladaFiltrada => 'Nenhuma escalada encontrada com os filtros selecionados.';

	/// pt: 'Ver no croqui'
	String get setorVerNoCroqui => 'Ver no croqui';

	/// pt: 'Abrir croqui do setor {nome}'
	String setorAbrirCroquiSemantics({required Object nome}) => 'Abrir croqui do setor ${nome}';

	/// pt: 'PADRÃO'
	String get filtroPadrao => 'PADRÃO';

	/// pt: 'Padrão'
	String get filtroPadraoMisto => 'Padrão';

	/// pt: 'GRAU'
	String get filtroGrau => 'GRAU';

	/// pt: 'Grau'
	String get filtroGrauMisto => 'Grau';

	/// pt: 'ALFABÉTICO'
	String get filtroAlfabetico => 'ALFABÉTICO';

	/// pt: 'Localização'
	String get filtroLocalizacao => 'Localização';

	/// pt: 'Conquista (Autores)'
	String get filtroConquistaAutores => 'Conquista (Autores)';

	/// pt: 'Apenas Clássicas (★)'
	String get filtroApenasClassicas => 'Apenas Clássicas (★)';

	/// pt: 'Clássicas (★)'
	String get filtroClassicas => 'Clássicas (★)';

	/// pt: 'Modalidade inativa'
	String get filtroModalidadeInativa => 'Modalidade inativa';

	/// pt: 'Todos os graus ({min} a {max})'
	String filtroTodosGrausFaixa({required Object min, required Object max}) => 'Todos os graus (${min} a ${max})';

	/// pt: 'Todos os graus'
	String get filtroTodosGraus => 'Todos os graus';

	/// pt: 'Grau: {grau}'
	String filtroGrauUnico({required Object grau}) => 'Grau: ${grau}';

	/// pt: 'Grau: {min} a {max}'
	String filtroGrauFaixa({required Object min, required Object max}) => 'Grau: ${min} a ${max}';

	/// pt: 'a'
	String get filtroConectorA => 'a';

	/// pt: 'Faixa de Grau (Vias)'
	String get filtroFaixaGrauVias => 'Faixa de Grau (Vias)';

	/// pt: 'Faixa de Grau (Boulders)'
	String get filtroFaixaGrauBoulders => 'Faixa de Grau (Boulders)';

	/// pt: 'Faixa de Grau'
	String get filtroFaixaGrau => 'Faixa de Grau';

	/// pt: 'Adicionar setor ou grupo...'
	String get filtroAddSetorOuGrupo => 'Adicionar setor ou grupo...';

	/// pt: 'Adicionar setor...'
	String get filtroAddSetor => 'Adicionar setor...';

	/// pt: 'Todos os setores ou grupos adicionados'
	String get filtroTodosSetoresGruposAdd => 'Todos os setores ou grupos adicionados';

	/// pt: 'Todos os setores adicionados'
	String get filtroTodosSetoresAdd => 'Todos os setores adicionados';

	/// pt: 'Nenhum local nos filtros atuais'
	String get filtroNenhumLocalAtual => 'Nenhum local nos filtros atuais';

	/// pt: 'Nenhum setor nos filtros atuais'
	String get filtroNenhumSetorAtual => 'Nenhum setor nos filtros atuais';

	/// pt: 'Adicionar conquistador...'
	String get filtroAddConquistador => 'Adicionar conquistador...';

	/// pt: 'Todos os conquistadores adicionados'
	String get filtroTodosConquistadoresAdd => 'Todos os conquistadores adicionados';

	/// pt: 'Nenhum conquistador nos filtros atuais'
	String get filtroNenhumConquistadorAtual => 'Nenhum conquistador nos filtros atuais';

	/// pt: 'Mapas Interativos ({n})'
	String croquiMapasInterativosContagem({required Object n}) => 'Mapas Interativos (${n})';

	/// pt: 'Abrir Mapa Interativo'
	String get croquiAbrirMapaInterativo => 'Abrir Mapa Interativo';

	/// pt: 'Croqui Interativo'
	String get croquiTituloPagina => 'Croqui Interativo';

	/// pt: 'Mais Info'
	String get croquiMaisInfo => 'Mais Info';

	/// pt: 'Ver mapas'
	String get croquiVerMapas => 'Ver mapas';

	/// pt: 'Ir para Setor'
	String get croquiIrParaSetor => 'Ir para Setor';

	/// pt: 'Ir para Grupo'
	String get croquiIrParaGrupo => 'Ir para Grupo';

	/// pt: 'Centralizar imagem'
	String get croquiCentralizarTooltip => 'Centralizar imagem';

	/// pt: '{atual} de {total}'
	String croquiPaginacaoDe({required Object atual, required Object total}) => '${atual} de ${total}';

	/// pt: 'FILTROS'
	String get filtroSecaoFiltros => 'FILTROS';

	/// pt: 'Modalidades'
	String get filtroModalidadesTitulo => 'Modalidades';

	/// pt: 'Nenhuma escalada encontrada nos filtros atuais.'
	String get setorNenhumaEscaladaFiltrosAtuais => 'Nenhuma escalada encontrada nos filtros atuais.';

	/// pt: '(one) {1 ativo} (other) {{n} ativos}'
	String filtrosAtivos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: '1 ativo',
		other: '${n} ativos',
	);
}

// Path: sistema
class Translations$sistema$pt {
	Translations$sistema$pt.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt: 'MODO EXPERIMENTAL ATIVO'
	String get modoExperimentalAtivo => 'MODO EXPERIMENTAL ATIVO';

	/// pt: 'SAIR'
	String get sair => 'SAIR';

	/// pt: 'Sessão de Prévia Encerrada'
	String get sessaoPreviaEncerradaTitulo => 'Sessão de Prévia Encerrada';

	/// pt: 'A conexão com o Editor Desktop foi finalizada. Como o modo de prévia é temporário, restauramos automaticamente o catálogo oficial do Aresta Climb para você continuar navegando.'
	String get sessaoPreviaEncerradaCorpo => 'A conexão com o Editor Desktop foi finalizada. Como o modo de prévia é temporário, restauramos automaticamente o catálogo oficial do Aresta Climb para você continuar navegando.';

	/// pt: 'Fase Beta Aberta'
	String get faseBetaTitulo => 'Fase Beta Aberta';

	/// pt: 'O Aresta Climb é uma iniciativa independente e está em desenvolvimento ativo com a comunidade de escaladores.'
	String get faseBetaIntro => 'O Aresta Climb é uma iniciativa independente e está em desenvolvimento ativo com a comunidade de escaladores.';

	/// pt: 'Novos setores e croquis contínuos'
	String get faseBetaItem1Titulo => 'Novos setores e croquis contínuos';

	/// pt: 'Nossa base de vias, croquis e mapas é expandida e atualizada frequentemente.'
	String get faseBetaItem1Corpo => 'Nossa base de vias, croquis e mapas é expandida e atualizada frequentemente.';

	/// pt: 'Recursos em constante evolução'
	String get faseBetaItem2Titulo => 'Recursos em constante evolução';

	/// pt: 'Filtros avançados, ferramentas de navegação e melhorias de performance estão a caminho.'
	String get faseBetaItem2Corpo => 'Filtros avançados, ferramentas de navegação e melhorias de performance estão a caminho.';

	/// pt: 'Construção comunitária'
	String get faseBetaItem3Titulo => 'Construção comunitária';

	/// pt: 'Sua experiência na rocha é essencial para identificarmos ajustes e priorizarmos o que importa.'
	String get faseBetaItem3Corpo => 'Sua experiência na rocha é essencial para identificarmos ajustes e priorizarmos o que importa.';

	/// pt: 'Instagram Oficial'
	String get instagramOficial => 'Instagram Oficial';

	/// pt: 'Comunidade no WhatsApp'
	String get comunidadeWhatsapp => 'Comunidade no WhatsApp';

	/// pt: 'Enviar Sugestão'
	String get enviarSugestao => 'Enviar Sugestão';

	/// pt: 'Aresta Climb v{versao} (Beta Aberto)'
	String rodapeVersaoBeta({required Object versao}) => 'Aresta Climb v${versao} (Beta Aberto)';

	/// pt: 'Atualize o Aresta para voltar a baixar e sincronizar croquis.'
	String get atualizeParaBaixar => 'Atualize o Aresta para voltar a baixar e sincronizar croquis.';

	/// pt: 'Atualização Recomendada: uma nova versão está disponível.'
	String get atualizacaoRecomendada => 'Atualização Recomendada: uma nova versão está disponível.';

	/// pt: 'ATUALIZAR'
	String get atualizar => 'ATUALIZAR';

	/// pt: 'ATUALIZAÇÃO NECESSÁRIA'
	String get atualizacaoNecessaria => 'ATUALIZAÇÃO\nNECESSÁRIA';

	/// pt: 'Sua versão do Aresta é muito antiga e não é mais suportada. Para continuar usando o app e explorando croquis, por favor, atualize-o na loja.'
	String get versaoAntigaCorpo => 'Sua versão do Aresta é muito antiga e não é mais suportada. Para continuar usando o app e explorando croquis, por favor, atualize-o na loja.';

	/// pt: 'ATUALIZAR AGORA'
	String get atualizarAgora => 'ATUALIZAR AGORA';

	/// pt: 'Não foi possível conectar à sessão de prévia "{codigo}".'
	String previaFalhaConectar({required Object codigo}) => 'Não foi possível conectar à sessão de prévia "${codigo}".';

	/// pt: 'Não foi possível encontrar a via ou setor correspondente ao código "{uid}". Verifique sua conexão à internet ou baixe o pico previamente.'
	String deepLinkNaoEncontrado({required Object uid}) => 'Não foi possível encontrar a via ou setor correspondente ao código "${uid}". Verifique sua conexão à internet ou baixe o pico previamente.';

	/// pt: 'Verificando conexão com a internet...'
	String get migracaoVerificando => 'Verificando conexão com a internet...';

	/// pt: 'Baixando novo catálogo de croquis...'
	String get migracaoBaixando => 'Baixando novo catálogo de croquis...';

	/// pt: 'Não foi possível atualizar o banco de dados. Verifique sua conexão com a internet.'
	String get migracaoErro => 'Não foi possível atualizar o banco de dados. Verifique sua conexão com a internet.';

	/// pt: 'ATUALIZAÇÃO DE BASE DE DADOS'
	String get migracaoTitulo => 'ATUALIZAÇÃO DE BASE DE DADOS';

	/// pt: 'Esta nova versão do aplicativo inclui atualizações estruturais no catálogo de croquis e precisa sincronizar pela internet uma única vez.'
	String get migracaoCorpo => 'Esta nova versão do aplicativo inclui atualizações estruturais no catálogo de croquis e precisa sincronizar pela internet uma única vez.';

	/// pt: 'Tentar Novamente'
	String get migracaoTentarNovamente => 'Tentar Novamente';
}

// Path: traducao_croqui
class Translations$traducao_croqui$pt {
	Translations$traducao_croqui$pt.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt: 'Traduzido por IA'
	String get traduzidoPorIa => 'Traduzido por IA';

	/// pt: 'Tradução pode estar desatualizada'
	String get traducaoDesatualizada => 'Tradução pode estar desatualizada';

	/// pt: 'Ver original'
	String get verOriginal => 'Ver original';

	/// pt: 'Ver tradução'
	String get verTraducao => 'Ver tradução';

	/// pt: 'Original ({idioma})'
	String originalEm({required Object idioma}) => 'Original (${idioma})';

	/// pt: 'Traduzido por IA · Ver original'
	String get seloIaComAcao => 'Traduzido por IA · Ver original';

	/// pt: 'Tradução pode estar desatualizada · Ver original'
	String get seloDesatualizadaComAcao => 'Tradução pode estar desatualizada · Ver original';

	/// pt: 'Original ({idioma}) · Ver tradução'
	String seloExibindoOriginalComAcao({required Object idioma}) => 'Original (${idioma}) · Ver tradução';
}

// Path: via
class Translations$via$pt {
	Translations$via$pt.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// pt: 'CLÁSSICA'
	String get classica => 'CLÁSSICA';

	/// pt: 'GRAU MÁXIMO'
	String get grauMaximo => 'GRAU MÁXIMO';

	/// pt: 'GRAU OFICIAL'
	String get grauOficial => 'GRAU OFICIAL';

	/// pt: 'CONSENSO DA COMUNIDADE'
	String get consensoComunidade => 'CONSENSO DA COMUNIDADE';

	/// pt: 'Sem votos'
	String get semVotos => 'Sem votos';

	/// pt: '{n} avaliações'
	String nAvaliacoes({required Object n}) => '${n} avaliações';

	/// pt: 'DISTRIBUIÇÃO DE VOTOS ({n})'
	String distribuicaoVotos({required Object n}) => 'DISTRIBUIÇÃO DE VOTOS (${n})';

	/// pt: 'Justo'
	String get grauJustoCurto => 'Justo';

	/// pt: 'Grau Justo (0)'
	String get grauJustoZero => 'Grau Justo (0)';

	/// pt: 'Justo ({grau})'
	String grauJustoComNota({required Object grau}) => 'Justo (${grau})';

	/// pt: 'Registre sua ascensão para avaliar'
	String get registreParaAvaliar => 'Registre sua ascensão para avaliar';

	/// pt: '{pct}% confirmam o grau'
	String confirmamGrauPct({required Object pct}) => '${pct}% confirmam o grau';

	/// pt: '{pct}% sugerem {sinal}'
	String sugeremGrauPct({required Object pct, required Object sinal}) => '${pct}% sugerem ${sinal}';

	/// pt: 'Linha #{n}'
	String linhaNumero({required Object n}) => 'Linha #${n}';

	/// pt: 'VER NO CROQUI INTERATIVO'
	String get verNoCroquiInterativo => 'VER NO CROQUI INTERATIVO';

	/// pt: 'Compartilhar escalada'
	String get compartilharTooltip => 'Compartilhar escalada';

	/// pt: 'Reportar alerta de segurança'
	String get reportarAlertaTooltip => 'Reportar alerta de segurança';

	/// pt: 'Entre na sua conta na aba Perfil para reportar alertas de segurança.'
	String get entreParaReportarToast => 'Entre na sua conta na aba Perfil para reportar alertas de segurança.';

	/// pt: 'Alerta de segurança registrado!'
	String get alertaRegistradoToast => 'Alerta de segurança registrado!';

	/// pt: 'Comentário atualizado!'
	String get comentarioAtualizadoToast => 'Comentário atualizado!';

	/// pt: 'Comentário excluído.'
	String get comentarioExcluidoToast => 'Comentário excluído.';

	/// pt: 'Ancoragem: {tipo}'
	String ancoragemPrefixo({required Object tipo}) => 'Ancoragem: ${tipo}';

	/// pt: 'ENFIADAS ({n})'
	String enfiadasContagem({required Object n}) => 'ENFIADAS (${n})';

	/// pt: '{n} prot.'
	String protecoesAbrev({required Object n}) => '${n} prot.';

	/// pt: 'Móvel: {equip}'
	String movelPrefixo({required Object equip}) => 'Móvel: ${equip}';

	/// pt: 'HISTÓRICO & CONQUISTA'
	String get historicoConquista => 'HISTÓRICO & CONQUISTA';

	/// pt: 'CONQUISTADORES'
	String get conquistadores => 'CONQUISTADORES';

	/// pt: 'ABERTURA'
	String get abertura => 'ABERTURA';

	/// pt: 'MANUTENÇÃO'
	String get manutencao => 'MANUTENÇÃO';

	/// pt: 'Apoie a Manutenção (Copiar Pix: {chave})'
	String apoieManutencaoPix({required Object chave}) => 'Apoie a Manutenção (Copiar Pix: ${chave})';

	/// pt: 'Chave Pix copiada para a área de transferência!'
	String get pixManutencaoCopiadoToast => 'Chave Pix copiada para a área de transferência!';

	/// pt: 'VÍDEOS & BETAS ({n})'
	String videosBetasContagem({required Object n}) => 'VÍDEOS & BETAS (${n})';

	/// pt: 'BETAS DA COMUNIDADE ({n})'
	String betasComunidadeContagem({required Object n}) => 'BETAS DA COMUNIDADE (${n})';

	/// pt: 'Editar comentário'
	String get editarComentarioTooltip => 'Editar comentário';

	/// pt: 'Excluir comentário'
	String get excluirComentarioTooltip => 'Excluir comentário';

	/// pt: 'Editar Comentário'
	String get editarComentarioTitulo => 'Editar Comentário';

	/// pt: 'Atualize sua nota ou beta público nesta via.'
	String get editarComentarioSubtitulo => 'Atualize sua nota ou beta público nesta via.';

	/// pt: 'Excluir Comentário?'
	String get excluirComentarioTitulo => 'Excluir Comentário?';

	/// pt: 'Seu comentário público será removido permanentemente desta via.'
	String get excluirComentarioCorpo => 'Seu comentário público será removido permanentemente desta via.';

	/// pt: 'Projeto'
	String get projeto => 'Projeto';

	/// pt: 'Média {media}'
	String mediaPrefixo({required Object media}) => 'Média ${media}';

	/// pt: 'Artificial {art} ({livre} em livre)'
	String artificialLivre({required Object art, required Object livre}) => 'Artificial ${art} (${livre} em livre)';

	/// pt: 'Artificial {art}'
	String artificialPuro({required Object art}) => 'Artificial ${art}';

	/// pt: 'Guia Oficial / Conquistador'
	String get guiaOficialConquistador => 'Guia Oficial / Conquistador';

	/// pt: 'EXTENSÃO'
	String get specExtensao => 'EXTENSÃO';

	/// pt: 'PAREDE'
	String get specParede => 'PAREDE';

	/// pt: 'EXPOSIÇÃO'
	String get specExposicao => 'EXPOSIÇÃO';

	/// pt: 'ENFIADAS'
	String get specEnfiadas => 'ENFIADAS';

	/// pt: 'COMPRIMENTO'
	String get specComprimento => 'COMPRIMENTO';

	/// pt: 'MAIOR ENFIADA'
	String get specMaiorEnfiada => 'MAIOR ENFIADA';

	/// pt: 'DURAÇÃO'
	String get specDuracao => 'DURAÇÃO';

	/// pt: 'TIPO'
	String get specTipo => 'TIPO';

	/// pt: 'DISTÂNCIA'
	String get specDistancia => 'DISTÂNCIA';

	/// pt: 'ALTURA'
	String get specAltura => 'ALTURA';

	/// pt: 'PROTEÇÕES'
	String get specProtecoes => 'PROTEÇÕES';

	/// pt: 'Descrição'
	String get secaoDescricao => 'Descrição';

	/// pt: 'Peças Móveis'
	String get secaoPecasMoveis => 'Peças Móveis';

	/// pt: 'Rack & Equipamento'
	String get secaoRackEquipamento => 'Rack & Equipamento';

	/// pt: 'Descrição do Acesso'
	String get secaoDescricaoAcesso => 'Descrição do Acesso';

	/// pt: 'Descrição da Ancoragem'
	String get secaoDescricaoAncoragem => 'Descrição da Ancoragem';

	/// pt: 'Enfiada {n}'
	String enfiadaNumero({required Object n}) => 'Enfiada ${n}';

	/// pt: 'Beta em {origem}'
	String betaEmOrigem({required Object origem}) => 'Beta em ${origem}';

	/// pt: 'Assistir Vídeo Beta'
	String get assistirVideoBeta => 'Assistir Vídeo Beta';

	/// pt: 'Vídeo'
	String get video => 'Vídeo';

	/// pt: 'Em formação'
	String get consensoEmFormacao => 'Em formação';

	/// pt: 'Mínimo de {minimo} votos ({atual}/{minimo})'
	String minimoVotosConsenso({required Object minimo, required Object atual}) => 'Mínimo de ${minimo} votos (${atual}/${minimo})';
}

/// The flat map containing all translations for locale <pt>.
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
			'auth.ouCodigoEmail' => 'ou receba um código por e-mail',
			'auth.emailLabel' => 'E-mail',
			'auth.aguardeSegundos' => ({required Object s}) => 'Aguarde ${s}s',
			'auth.receberCodigoEmail' => 'Receber código por e-mail',
			'auth.codigo6DigitosLabel' => 'Código de acesso',
			'auth.confirmarCodigo' => 'Confirmar código',
			'auth.reenviarComSegundos' => ({required Object s}) => 'Reenviar código (${s}s)',
			'auth.reenviarCodigo' => 'Reenviar código',
			'auth.usarOutroEmail' => 'Usar outro e-mail',
			'auth.abrirConfigApp' => 'Abrir configurações do app',
			'auth.abrirCroquisOffline' => 'Meus croquis offline',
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
			'comunidade.header' => 'MÍDIAS, APOIOS E INTERATIVIDADES',
			'comunidade.sobreTimeTitulo' => 'SOBRE O TIME',
			'comunidade.sobreTimeSub' => 'Conheça os desenvolvedores e colaboradores do projeto Aresta.',
			'comunidade.whatsappTitulo' => 'GRUPO DO WHATSAPP',
			'comunidade.whatsappSub' => 'Participe para tirar dúvidas, dar ideias e receber avisos do Aresta.',
			'comunidade.instagramTitulo' => 'INSTAGRAM OFICIAL',
			'comunidade.instagramSub' => 'Acompanhe as últimas novidades, atualizações e bastidores do aplicativo.',
			'comunidade.linkedinTitulo' => 'LINKEDIN DO PROJETO',
			'comunidade.linkedinSub' => 'Acompanhe novidades, nosso crescimento e o lado corporativo do Aresta.',
			'comunidade.discordTitulo' => 'DISCORD DOS DESENVOLVEDORES',
			'comunidade.discordSub' => 'Converse com a equipe, acompanhe o código e colabore com o futuro do Aresta.',
			'comunidade.githubTitulo' => 'GITHUB DO ARESTA',
			'comunidade.githubSub' => 'Acesse o perfil com os repositórios do github.',
			'comunidade.termosTitulo' => 'Termos de Uso e Privacidade',
			'comunidade.termosSub' => 'Controle voluntário de riscos e diretrizes de privacidade offline.',
			'comunidade.rodapeVersao' => ({required Object versao}) => 'Aresta Climb v${versao} • Beta Aberto',
			'comunidade.iniciativaLivre' => 'Uma iniciativa independente pelo montanhismo livre do Brasil.',
			'comunidade.termosModalHeader' => 'TERMOS E PRIVACIDADE',
			'comunidade.politicaModalHeader' => 'POLÍTICA DE PRIVACIDADE',
			'comunidade.timeConhecaSubtitulo' => 'TODAS AS PESSOAS QUE CONSTRUÍRAM O ARESTA',
			'comunidade.timeToqueFotoLinhaTempo' => 'Toque em uma foto para conhecer sua participação no projeto',
			'comunidade.timePeriodoAtividade' => ({required Object inicio, required Object fim}) => 'No projeto de ${inicio} a ${fim}',
			'comunidade.timePeriodoAtePresente' => ({required Object inicio}) => 'No projeto desde ${inicio} até o presente',
			'comunidade.timePresente' => 'presente',
			'comunidade.timeFecharLinhaTempo' => 'Fechar detalhes',
			'comunidade.timeAreaCodigo' => 'Código',
			'comunidade.timeAreaDesign' => 'Design',
			'comunidade.timeAreaMarketing' => 'Marketing',
			'comunidade.timeAreaGrowth' => 'Growth',
			'comunidade.timeOpenSourceTitulo' => 'O ARESTA É OPEN SOURCE',
			'comunidade.timeOpenSourceCorpo' => 'Tem interesse em contribuir? Entre no nosso Discord e nos envie uma mensagem!',
			'comunidade.timeMantenedoresTitulo' => 'MANTENEDORES E AUTORES DE CROQUIS',
			'comunidade.timeMantenedoresSubtitulo' => 'Conquistadores, autores e associações locais que mapeiam, equipam e cuidam dos picos catalogados no Aresta.',
			'comunidade.timeMantenedoresReivindicar' => 'É autor de um croqui? Saiba como assumir a revisão oficial',
			'comunidade.timeMantenedoresVerTodos' => ({required Object n}) => 'Ver todos os ${n} croquis',
			'comunidade.timeMantenedoresMostrarMenos' => 'Mostrar menos',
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
			'navegacao.comunidade' => 'COMUNIDADE',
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
			'perfil.nomeAtletaLabel' => 'Nome do atleta',
			'perfil.privacidadeTitulo' => 'Dados e Privacidade',
			'perfil.privacidadeCorpo' => 'O Aresta Climb respeita a soberania e a privacidade dos seus dados. Sua caderneta é estritamente privada. Contribuições públicas de graduação e alertas utilizam exclusivamente seu ID de Autor público, sem expor dados pessoais.',
			'perfil.idPublicoLabel' => 'ID DE AUTOR PÚBLICO (NANOID)',
			'perfil.copiarIdTooltip' => 'Copiar ID público',
			_ => null,
		} ?? switch (path) {
			'perfil.sairPergunta' => 'Deseja realmente sair?',
			'perfil.sairCorpo' => 'Sua caderneta pessoal e histórico permanecem preservados com segurança no dispositivo.',
			'perfil.excluirPergunta' => 'Excluir conta permanentemente?',
			'perfil.excluirCorpo' => 'Esta ação é irreversível. Sua conta, foto de perfil e todas as cadenas sincronizadas serão apagadas permanentemente da nuvem e deste dispositivo.',
			'perfil.completarTitulo' => 'Completar Perfil',
			'perfil.avisoNomePublico' => 'Outros usuários poderão ver este nome nas suas contribuições, comentários e votos.',
			'perfil.usarAvatarPadrao' => 'Usar avatar padrão do Aresta',
			'perfil.clubeAssociacaoLabel' => 'Clube ou associação (opcional)',
			'perfil.clubeOutroLabel' => 'Nome do clube ou associação',
			'perfil.clubePesquisarHint' => 'Filtrar clube ou associação...',
			'perfil.nomeObrigatorioErro' => 'Informe seu nome público de exibição (até 50 caracteres).',
			'perfil.concluirCadastroBtn' => 'Salvar e continuar',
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
			'via.entreParaReportarToast' => 'Entre na sua conta na aba Perfil para reportar alertas de segurança.',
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
