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
class TranslationsJa extends Translations with BaseTranslations<AppLocale, Translations> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	TranslationsJa({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.ja,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <ja>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	/// Access flat map
	@override dynamic operator[](String key) => _meta.getTranslation(key) ?? super[key];

	late final TranslationsJa _root = this; // ignore: unused_field

	@override 
	TranslationsJa $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => TranslationsJa(meta: meta ?? this.$meta);

	// Translations
	@override late final _Translations$alerta$ja alerta = _Translations$alerta$ja._(_root);
	@override late final _Translations$auth$ja auth = _Translations$auth$ja._(_root);
	@override late final _Translations$caderneta$ja caderneta = _Translations$caderneta$ja._(_root);
	@override late final _Translations$clima$ja clima = _Translations$clima$ja._(_root);
	@override late final _Translations$compartilhamento$ja compartilhamento = _Translations$compartilhamento$ja._(_root);
	@override late final _Translations$comum$ja comum = _Translations$comum$ja._(_root);
	@override late final _Translations$comunidade$ja comunidade = _Translations$comunidade$ja._(_root);
	@override late final _Translations$configuracoes$ja configuracoes = _Translations$configuracoes$ja._(_root);
	@override late final _Translations$explorar$ja explorar = _Translations$explorar$ja._(_root);
	@override late final _Translations$feedback$ja feedback = _Translations$feedback$ja._(_root);
	@override late final _Translations$home$ja home = _Translations$home$ja._(_root);
	@override late final _Translations$legal$ja legal = _Translations$legal$ja._(_root);
	@override late final _Translations$meus_croquis$ja meus_croquis = _Translations$meus_croquis$ja._(_root);
	@override late final _Translations$modalidades$ja modalidades = _Translations$modalidades$ja._(_root);
	@override late final _Translations$navegacao$ja navegacao = _Translations$navegacao$ja._(_root);
	@override late final _Translations$perfil$ja perfil = _Translations$perfil$ja._(_root);
	@override late final _Translations$pico$ja pico = _Translations$pico$ja._(_root);
	@override late final _Translations$sistema$ja sistema = _Translations$sistema$ja._(_root);
	@override late final _Translations$traducao_croqui$ja traducao_croqui = _Translations$traducao_croqui$ja._(_root);
	@override late final _Translations$via$ja via = _Translations$via$ja._(_root);
}

// Path: alerta
class _Translations$alerta$ja extends Translations$alerta$pt_BR {
	_Translations$alerta$ja._(TranslationsJa root) : this._root = root, super.internal(root);

	final TranslationsJa _root; // ignore: unused_field

	// Translations
	@override String prefixoSemantics({required Object rotulo}) => 'アラート：${rotulo}';
	@override String get faunaTitulo => '野生動物';
	@override String get faunaDesc => 'ハチ、スズメバチ、ヘビ、営巣中の鳥など、ルート上の野生動物。';
	@override String get rochaInstavelTitulo => '浮石・不安定なホールド';
	@override String get rochaInstavelDesc => '浮石、剥がれそうなフレーク、欠けそうなホールド。';
	@override String get protecaoPrecariaTitulo => 'ボルト・支点の劣化';
	@override String get protecaoPrecariaDesc => '緩んだハンガー、激しい腐食、破損した終了点。';
	@override String get exposicaoTitulo => '高危険度（E4+）';
	@override String get exposicaoDesc => '深刻なランナウト（E4+）、グラウンドフォールの危険、または遠いボルト間隔。';
	@override String get criadoPorVoce => 'あなたが報告';
	@override String get confirmadoMaisUm => '確認済み (+1)';
	@override String reportadoPorEm({required Object autor, required Object data, required Object n}) => '${autor}が${data}に報告 • ${n}件の確認';
	@override String get entreParaConfirmar => 'このアラートを確認・更新するには、プロフィールタブからログインしてください。';
	@override String get aindaEstaLa => '現在も残っていますか？';
	@override String get naoJaResolveu => 'いいえ、解消済み';
	@override String get reportadoPorVoceCheck => '✓ あなたが報告済み';
	@override String get confirmadoPorVoceCheck => '✓ あなたが確認済み';
	@override String get simAindaEstaLa => 'はい、まだあります';
	@override String get editarBtn => 'アラートを編集';
	@override String get excluirBtn => 'アラートを削除';
	@override String get resolvidoToast => 'アラートを解消済みにしました。';
	@override String resolvidoNaViaToast({required Object nome}) => '${nome}のアラートを解消済みにしました。';
	@override String get atualizadoToast => 'アラートを更新しました！';
	@override String get falhaAtualizarToast => 'このアラートを更新できませんでした。';
	@override String get excluidoToast => 'アラートを削除しました。';
	@override String get editarModalTitulo => 'ルートアラートを編集';
	@override String get reportarModalTitulo => 'ルートアラートを報告';
	@override String get editarModalSub => 'この安全アラートのカテゴリや詳細を更新します。';
	@override String get reportarModalSub => 'このライン上の差し迫った危険を他のクライマーに知らせます。';
	@override String get detalheLabel => 'ひとことメモ（任意）';
	@override String get detalheHint => '例：3本目ボルトのすぐ横にハチの巣あり';
	@override String get enviarBtn => 'アラートを送信';
	@override String get excluirModalTitulo => 'アラートを削除しますか？';
	@override String get excluirModalCorpo => 'この安全アラートはルートから完全に削除されます。';
	@override String get resolvidoStatus => '解消済み';
	@override String get marcarResolvido => '解消済みにする';
	@override String ativoConfirmacoes({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(n,
		one: '有効 • 1件の確認',
		other: '有効 • ${n}件の確認',
	);
}

// Path: auth
class _Translations$auth$ja extends Translations$auth$pt_BR {
	_Translations$auth$ja._(TranslationsJa root) : this._root = root, super.internal(root);

	final TranslationsJa _root; // ignore: unused_field

	// Translations
	@override String get entrarTitulo => 'アカウントにログイン';
	@override String get entrarSubtitulo => 'ソーシャルアカウント、またはメールで届く6桁の確認コードを使ってパスワード不要でログインし、ログブックを同期できます。';
	@override String get continuarGoogle => 'Googleで続ける';
	@override String get continuarApple => 'Appleで続ける';
	@override String get continuarEmail => 'メールで続ける';
	@override String get voltarOpcoesLogin => 'その他のログイン方法';
	@override String get emailLabel => 'メールアドレス';
	@override String aguardeSegundos({required Object s}) => '${s}秒お待ちください';
	@override String get receberCodigoEmail => 'メールでコードを受け取る';
	@override String get codigo6DigitosLabel => '認証コード';
	@override String get confirmarCodigo => 'コードを確認';
	@override String reenviarComSegundos({required Object s}) => 'コードを再送信（${s}秒）';
	@override String get reenviarCodigo => 'コードを再送信';
	@override String get usarOutroEmail => '別のメールアドレスを使う';
	@override String limiteTemporario({required Object s}) => '一時的な上限に達しました。次のコードをリクエストするには${s}秒お待ちください。';
	@override String codigoEnviadoPara({required Object email}) => '${email}宛に認証コードを送信しました。受信トレイと迷惑メールフォルダをご確認ください。';
	@override String get erroEnviarCodigo => '認証コードを送信できませんでした。もう一度お試しください。';
	@override String get erroValidarCodigo => '認証コードを確認できませんでした。もう一度お試しください。';
	@override String get erroGoogle => 'Googleでログインできませんでした。もう一度お試しください。';
	@override String get semContaGoogleDispositivo => 'この端末にGoogleアカウントが見つかりませんでした。端末の設定でGoogleアカウントを追加するか、メールコードでログインしてください。';
	@override String get erroApple => 'Appleでログインできませんでした。もう一度お試しください。';
	@override String get semConexao => 'インターネットに接続されていません。通信状況を確認して再試行してください。';
	@override String get srvChaveInvalida => 'サーバーのアクセスキーが無効です。もう一度お試しください。';
	@override String get srvCodigoExpirado => '認証コードの有効期限が切れているか、無効です。';
	@override String get srvEmailInvalido => '有効なメールアドレスを入力してください。';
	@override String get srvProvedorDesabilitado => 'サーバー側でこの認証プロバイダーが無効になっています。';
	@override String get srvCredencialInvalida => 'サーバーで端末の認証情報を検証できませんでした。';
	@override String get srvLimiteEnvio => 'コード送信の上限に達しました。しばらく待ってから再試行してください。';
	@override String get srvSessaoExpirada => 'セッションの有効期限が切れました。再度ログインしてください。';
	@override String get srvContaSuspensa => 'このアカウントは停止または無効化されています。';
	@override String get srvCancelado => 'ログインがキャンセルされました。';
	@override String get validacaoCodigo6Digitos => 'メールで届いた6〜8桁の数字コードを入力してください。';
	@override String get servicoIndisponivel => '現在認証サービスを利用できません。';
	@override String srvCooldownApos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(n,
		one: 'セキュリティのため、新しいコードは1秒後に再リクエストできます。',
		other: 'セキュリティのため、新しいコードは${n}秒後に再リクエストできます。',
	);
	@override String srvCooldownCada({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(n,
		one: 'セキュリティのため、新しいコードは1秒に1回のみリクエストできます。',
		other: 'セキュリティのため、新しいコードは${n}秒に1回のみリクエストできます。',
	);
}

// Path: caderneta
class _Translations$caderneta$ja extends Translations$caderneta$pt_BR {
	_Translations$caderneta$ja._(TranslationsJa root) : this._root = root, super.internal(root);

	final TranslationsJa _root; // ignore: unused_field

	// Translations
	@override String get estatClimaTituloPagina => '気象データソースと検証';
	@override String get estatClimaSubtituloHeroi => '雨雲・火災レイヤーの精度は、気象観測所（INMET）および雨量計（CEMADEN）のデータと照合して検証中です。データから再現可能な検証結果が整い次第、的中率を公開します。';
	@override String get estatClimaSecaoFontesTitulo => '使用しているデータソース';
	@override String get estatClimaGrupoFontesMeteo => '4つの気象・雨量計・レーダー・火災監視ソース';
	@override String get estatClimaGrupoFontesNasa => '3つのNASA公開ミッションリソース';
	@override String get estatClimaFonteRainViewerDesc => '地上ドップラー気象レーダー優先モザイク（z=7、約1.1 km/px）および公式観測範囲マスクにより、実際の対流性雨雲を特定します。';
	@override String get estatClimaFonteCemadenDesc => '10分ごとに実測値を報告するブラジル全国の自動転倒ます型雨量計ネットワーク。レーダービームの下を通る低い雨雲の降雨も捉えます。';
	@override String get estatClimaFonteInpeDesc => 'ブラジル各地の火災熱源（ホットスポット）を毎日監視するINPEのBDQueimadasプログラム。';
	@override String get estatClimaFonteFirmsDesc => 'Suomi NPP、NOAA-20、Aqua/Terraミッションに搭載された軌道上熱赤外センサーVIIRS（375 m）およびMODIS（1 km）。';
	@override String get estatClimaFonteSrtmDesc => 'オフライン前処理済みデータとSupabase連携のShuttle Radar Topography Mission（30 m）により、岩場の標高・陰影起伏・等高線を表示します。';
	@override String get estatClimaFonteBlueMarbleDesc => '3D地球儀の衛星テクスチャに採用しているNASA Next Generation地球観測モザイク画像。';
	@override String get estatClimaAvisoFinal => '岩壁の微気候、クラックからの染み出し、日当たり、局地風によって岩の乾き具合は変わります。必ず現地で状態を確認してください。';
	@override String get tituloPagina => 'マイログブック';
	@override String get ascensaoAtualizadaToast => 'ログブックの登攀記録を更新しました！';
	@override String get viaIndisponivelOffline => 'このルートは現在オフラインでは閲覧できません。';
	@override String get totalCadenas => '総完登数';
	@override String get taxaAVistaFlash => 'オンサイト・フラッシュ率';
	@override String get maiorGrauVias => '最高グレード（ルート）';
	@override String get maiorGrauBoulders => '最高グレード（ボルダー）';
	@override String get piramideTitulo => 'グレードピラミッド';
	@override String get nenhumaAscensaoModalidade => 'この種目の登攀記録はまだありません。';
	@override String historicoContagem({required Object n}) => '登攀履歴（${n}）';
	@override String meusAlertasContagem({required Object n}) => '自分の岩場アラート（${n}）';
	@override String get nenhumaAscensaoAinda => 'まだ登攀記録がありません';
	@override String get nenhumaAscensaoSub => 'ルートページで記録した完登がここに表示されます。';
	@override String get editarAscensaoTooltip => '登攀記録を編集';
	@override String get excluirAscensaoTooltip => '登攀記録を削除';
	@override String get excluirAscensaoTitulo => '登攀記録を削除しますか？';
	@override String get excluirAscensaoCorpo => 'この登攀記録はログブックから完全に削除されます。';
	@override String get estiloEsportivoLabel => '登攀スタイル';
	@override String get tentativasPegasLabel => 'トライ数';
	@override String get dataAscensaoLabel => '登攀日';
	@override String get notasPrivadasLabel => '非公開メモ（核心・ムーブ）';
	@override String get notasPrivadasHint => '例：3本目ボルトの核心は左ヒールフック、長めのヌンチャク持参...';
	@override String get cadenaSalvaToast => '完登をログブックに保存しました！';
	@override String get tentativaSalvaToast => 'トライをログブックに保存しました！';
	@override String get contribuicaoPublica => 'コミュニティへの貢献';
	@override String get percepcaoGrau => 'このラインの体感グレード：';
	@override String get betaOpcionalLabel => 'コミュニティベータ（任意）';
	@override String get betaOpcionalHint => '例：3本目はロングドロー推奨。核心は左から抜けると安定。';
	@override String get conecteParaContribuir => 'プロフィールタブでログインすると、体感グレード投票や公開ベータをコミュニティガイドに共有できます。';
	@override String get editarModalTitulo => '登攀記録を編集';
	@override String get registrarModalTitulo => '登攀を記録';
	@override String get salvarEContribuir => '完登を保存して共有';
	@override String get salvarNaCaderneta => 'ログブックに保存';
	@override String encadenadaEm({required Object data, required Object estilo}) => '${data}に完登（${estilo}）';
	@override String tentativaEm({required Object data}) => '${data}にトライ';
	@override String get novaAscensaoBtn => '新規登攀・トライを記録';
	@override String get registrarCadenaBtn => '完登・トライを記録';
	@override String get verNaCaderneta => 'ログブックで見る';
	@override String get votoGrauSomenteCadena => '体感グレードに投票するには、完登（オンサイト・フラッシュ・レッドポイント）を記録してください。';
}

// Path: clima
class _Translations$clima$ja extends Translations$clima$pt_BR {
	_Translations$clima$ja._(TranslationsJa root) : this._root = root, super.internal(root);

	final TranslationsJa _root; // ignore: unused_field

	// Translations
	@override String get seco => '乾燥';
	@override String get possivelmenteUmido => '湿っている可能性あり';
	@override String get rochaSecaSemChuva => 'おおむね乾燥 · 直近4日間付近で降雨なし';
	@override String chuvaProximaHoje({required Object data}) => '本日付近で降雨（${data}）';
	@override String get notaJanelaQuatroDias => '周辺で降雨があるたびにリセットされる安全側の4日間基準です。必ず現地で岩の状態を確認してください。';
	@override String get notaEstimativaSatelite => '雨量計とレーダーに基づく推定です。局所的な染み出しは異なる場合があります。';
	@override String get semMedicao => '観測データなし';
	@override String get notaSemMedicao => 'この岩場では雨量計やレーダーによる降雨観測がありません。現地で岩の状態を確認してください。';
	@override String get historicoTitulo => '過去14日間の観測降水量';
	@override String historicoTotal({required Object medidos, required Object dias, required Object mm}) => '観測${medidos}/${dias}日間で合計 ${mm} mm';
	@override String historicoMaiorDia({required Object mm, required Object data}) => '最大降雨日：${mm} mm（${data}）';
	@override String historicoFonte({required Object estacao, required Object km}) => 'CEMADEN雨量計 • ${estacao} • ${km} km';
	@override String get historicoSemPluviometro => '近くに雨量計がないため、この岩場の降雨履歴は利用できません';
	@override String historicoEmFormacao({required Object data}) => '${data}より履歴を蓄積中';
	@override String get historicoAindaIndisponivel => 'この岩場の観測降水量履歴はまだ利用できません。';
	@override String historicoAtualizadoEm({required Object data}) => '${data}更新';
	@override String get historicoDiaSemMedicao => '斜線の日：観測データなし';
	@override String chuva24h({required Object mm}) => '直近24時間：${mm} mm';
	@override String historicoResumoCompacto({required Object mm}) => '14日間の観測降水量 ${mm} mm';
	@override String get chuvaFraca => '弱い雨';
	@override String get chuvaModerada => '並の雨';
	@override String get chuvaForte => '強い雨';
	@override String get tempestadeSevera => '激しい嵐';
	@override String get focoIsolado => '単独の熱源反応';
	@override String get focoQueimada => '野焼き・火災熱源';
	@override String get incendioAtivo => '発生中の山火事';
	@override String get incendioSevero => '大規模な山火事';
	@override String contagemDias({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(n,
		one: '1日',
		other: '${n}日',
	);
	@override String chuvaProximaDias({required num n, required Object data}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(n,
		one: '1日前に付近で降雨（${data}）',
		other: '${n}日前に付近で降雨（${data}）',
	);
}

// Path: compartilhamento
class _Translations$compartilhamento$ja extends Translations$compartilhamento$pt_BR {
	_Translations$compartilhamento$ja._(TranslationsJa root) : this._root = root, super.internal(root);

	final TranslationsJa _root; // ignore: unused_field

	// Translations
	@override String confiraPico({required Object pico, required Object loc, required Object url}) => 'Arestaで${pico}${loc}のトポをチェック：\n${url}';
	@override String confiraGrupo({required Object pico, required Object grupo, required Object url}) => 'Arestaで${pico}の${grupo}をチェック：\n${url}';
	@override String confiraSetor({required Object pico, required Object setor, required Object url}) => 'Arestaで${pico}の${setor}をチェック：\n${url}';
	@override String confiraEscalada({required Object pico, required Object via, required Object grau, required Object setor, required Object url}) => 'Arestaで${pico}の${via}${grau}${setor}をチェック：\n${url}';
	@override String get modalTitulo => 'シェア';
	@override String get modalSubtitulo => 'ストーリーズ用ビジュアルカードかクリック可能なリンクを選択';
	@override String get btnImagemStories => '画像をシェア（ストーリーズ）';
	@override String get btnLinkRapido => 'リンクをシェア（WhatsApp）';
	@override String get linkCopiadoParaStoriesToast => 'リンクをコピーしました！必要ならストーリーズのリンクスタンプに貼り付けてください。';
	@override String get acaoToastCaderneta => 'シェア';
	@override String get seloAscensaoTooltip => '完登をシェア';
	@override String get cardTipoPico => 'クライミング岩場';
	@override String get cardTipoGrupo => 'セクターグループ';
	@override String get cardTipoSetor => 'クライミングセクター';
	@override String cardFaixaGraus({required Object faixa}) => 'グレード ${faixa}';
	@override String cardContagemSetores({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(n,
		one: '1セクター',
		other: '${n}セクター',
	);
	@override String cardContagemEscaladas({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(n,
		one: 'クライミング 1本',
		other: 'クライミング ${n}本',
	);
}

// Path: comum
class _Translations$comum$ja extends Translations$comum$pt_BR {
	_Translations$comum$ja._(TranslationsJa root) : this._root = root, super.internal(root);

	final TranslationsJa _root; // ignore: unused_field

	// Translations
	@override String get seletorIdiomaTitulo => 'アプリの言語';
	@override String get seletorIdiomaSubtitulo => 'Aresta Climbの全画面で表示する言語を選択します。';
	@override String get seletorIdiomaTooltip => 'アプリの言語を切り替え';
	@override String get voltar => '戻る';
	@override String get segureParaInicio => '長押しでホームへ戻る';
	@override String get fechar => '閉じる';
	@override String get cancelar => 'キャンセル';
	@override String get cancelarCaixaAlta => 'キャンセル';
	@override String get salvar => '保存';
	@override String get salvarAlteracoes => '変更を保存';
	@override String get excluir => '削除';
	@override String get excluirCaixaAlta => '削除';
	@override String get entendi => '了解';
	@override String get tentarNovamente => '再試行';
	@override String get desfazer => '元に戻す';
	@override String get limpar => 'クリア';
	@override String get aplicar => '適用';
	@override String get semNome => '名称未設定';
	@override String get semNomeCaixaAlta => '名称未設定';
	@override String get localDesconhecido => '場所不明';
	@override String get pico => '岩場';
	@override String get setor => 'セクター';
	@override String get grupo => 'エリア';
	@override String get offline => 'オフライン';
	@override String get salvoOffline => 'オフライン保存済み';
	@override String get salvoOfflineCaixaAlta => 'オフライン保存済み';
	@override String get catalogo => 'カタログ';
	@override String abrindo({required Object titulo}) => '${titulo}を開いています...';
	@override String baixando({required Object nome}) => '${nome}をダウンロード中...';
	@override String baixadoSucesso({required Object nome}) => '${nome}をダウンロードしました';
	@override String salvoOfflineToast({required Object nome}) => '${nome}をオフライン保存しました！';
	@override String falhaBaixar({required Object nome}) => '${nome}のダウンロードに失敗しました';
	@override String get semConexao => 'インターネットに接続されていません。';
	@override String get erroAbrirLink => 'リンクを開けませんでした。';
	@override String get linkCopiado => 'リンクをコピーしました！';
	@override String get abrirLink => 'リンクを開く';
	@override String get acessar => '開く ';
	@override String get verificandoAtualizacoes => '更新を確認中...';
	@override String get erroVerificarAtualizacoes => '更新の確認中にエラーが発生しました。しばらくしてから再試行してください。';
	@override String concluidoComFalhas({required Object falhas}) => '一部のエラーありで完了：${falhas}';
	@override String get catalogoAtualizadoSucesso => 'カタログを更新しました！';
	@override String get catalogoJaAtualizado => 'カタログはすでに最新です。';
	@override String get nenhumCroquiPrecisavaAtualizar => '更新が必要なトポはありませんでした。';
	@override String get croquisAtualizados => 'トポが更新されました！';
	@override String get sincronizandoServing => 'servingと同期中...';
	@override String get semConexaoServing => 'servingに接続できません。';
	@override String get erroSincronizarServing => 'servingとの同期中にエラーが発生しました。しばらくしてから再試行してください。';
	@override String sincronizadoComFalhas({required Object falhas}) => '同期完了（一部エラー）：${falhas}';
	@override String get catalogoAtualizadoServing => 'servingからカタログを更新しました！';
	@override String get catalogoJaRecenteServing => 'カタログはすでにservingの最新バージョンです。';
	@override String get versaoDesatualizadaToast => 'お使いのArestaのバージョンが古くなっています。トポのダウンロードを続けるにはアップデートしてください。';
	@override String guiaAtualizadoToast({required Object nome}) => '${nome}のガイドが更新されました！';
	@override String get erroSincronizarDadosToast => 'データの同期中にエラーが発生しました。しばらくしてから再試行してください。';
	@override String get croquisBaixadosAtualizadosToast => 'ダウンロード済みのトポが更新されました！';
	@override String get atualizadoAgora => 'たった今更新';
	@override String get enviarFeedbackTooltip => 'フィードバック・バグ報告を送信';
	@override String get feedbackIndisponivelDev => 'この開発環境ではフィードバック送信を利用できません。';
	@override String get sincronizarServingTooltip => 'servingと同期';
	@override String get buscarPicosHint => '登る岩場を検索...';
	@override String get mapaGeral => '全体マップ';
	@override String get fecharCaixaAlta => '閉じる';
	@override String notifBaixandoPct({required Object pct}) => 'ダウンロード中... ${pct}%';
	@override String get notifCroquiSalvoOffline => '✓ トポをオフライン用に保存しました。';
	@override String get notifFalhaBaixarCroqui => 'トポのダウンロードに失敗しました。通信状況をご確認ください。';
	@override String aplicarResultados({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(n,
		one: '適用（1件）',
		other: '適用（${n}件）',
	);
	@override String atualizadoHaAnos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(n,
		one: '1年前に更新',
		other: '${n}年前に更新',
	);
	@override String atualizadoHaMeses({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(n,
		one: '1か月前に更新',
		other: '${n}か月前に更新',
	);
	@override String atualizadoHaDias({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(n,
		one: '1日前に更新',
		other: '${n}日前に更新',
	);
	@override String atualizadoHaHoras({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(n,
		one: '1時間前に更新',
		other: '${n}時間前に更新',
	);
	@override String atualizadoHaMinutos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(n,
		one: '1分前に更新',
		other: '${n}分前に更新',
	);
}

// Path: comunidade
class _Translations$comunidade$ja extends Translations$comunidade$pt_BR {
	_Translations$comunidade$ja._(TranslationsJa root) : this._root = root, super.internal(root);

	final TranslationsJa _root; // ignore: unused_field

	// Translations
	@override String get sobreTimeTitulo => 'チームについて';
	@override String get sobreTimeSub => 'Arestaプロジェクトの開発者と協力者をご紹介します。';
	@override String get whatsappTitulo => 'WhatsAppグループ';
	@override String get whatsappSub => '質問やアイデア共有、Arestaの最新お知らせの受け取りにご参加ください。';
	@override String get instagramTitulo => '公式Instagram';
	@override String get instagramSub => '新しい岩場トポの公開、アップデート、開発の裏側をお届けします。';
	@override String get linkedinTitulo => '公式LinkedIn';
	@override String get linkedinSub => 'プロジェクトの最新ニュースや歩み、公式発表をフォローできます。';
	@override String get githubTitulo => 'Aresta GitHub';
	@override String get githubSub => 'オープンソースのGitHubリポジトリ一覧を見る。';
	@override String get termosTitulo => '利用規約とプライバシー';
	@override String get termosSub => 'クライミングにおける自己責任とオフライン重視のプライバシー方針。';
	@override String rodapeVersao({required Object versao}) => 'Aresta Climb v${versao} • オープンベータ';
	@override String get iniciativaLivre => '自由な外岩クライミングを支える独立プロジェクト。';
	@override String get termosModalHeader => '利用規約とプライバシー';
	@override String get politicaModalHeader => 'プライバシーポリシー';
	@override String get timeConhecaSubtitulo => 'Arestaの運営メンバー';
	@override String get timeToqueFotoLinhaTempo => 'メンバーをタップするとプロジェクトでの担当と活動期間が見られます';
	@override String timePeriodoAtividade({required Object inicio, required Object fim}) => '参加期間：${inicio} 〜 ${fim}';
	@override String timePeriodoAtePresente({required Object inicio}) => '参加期間：${inicio} 〜 現在';
	@override String get timePresente => '現在';
	@override String get timeFecharLinhaTempo => '詳細を閉じる';
	@override String get timeAreaCodigo => '開発';
	@override String get timeAreaDesign => 'デザイン';
	@override String get timeAreaMarketing => 'マーケティング';
	@override String get timeAreaGrowth => 'グロース';
	@override String get timeOutrosContribuidoresTitulo => 'その他の貢献者';
	@override String get timeOutrosContribuidoresSubtitulo => 'Arestaの構築の初期段階に貢献したメンバーです。';
	@override String get timeMantenedoresTitulo => 'トポ管理者・制作者';
	@override String get timeMantenedoresSubtitulo => 'Arestaに掲載された岩場の調査・開拓・整備を担う開拓者、トポ制作者、地域クライミング協会の皆様です。';
	@override String get timeMantenedoresReivindicar => 'トポ制作者の方ですか？公式レビュー権限の申請方法を見る';
	@override String timeMantenedoresVerTodos({required Object n}) => '全${n}件のトポを見る';
	@override String get timeMantenedoresMostrarMenos => '表示を減らす';
	@override late final _Translations$comunidade$timeResumos$ja timeResumos = _Translations$comunidade$timeResumos$ja._(_root);
}

// Path: configuracoes
class _Translations$configuracoes$ja extends Translations$configuracoes$pt_BR {
	_Translations$configuracoes$ja._(TranslationsJa root) : this._root = root, super.internal(root);

	final TranslationsJa _root; // ignore: unused_field

	// Translations
	@override String get titulo => '設定';
	@override String get idiomaTitulo => '言語';
	@override String get idiomaSubtitulo => 'アプリ全体の表示言語を即座に切り替えます。';
	@override String get aparenciaTitulo => '外観';
	@override String get aparenciaSub => 'アプリのテーマをカスタマイズします。';
	@override String get escolherTemaManual => 'テーマを手動で選択';
	@override String get temaEscuro => 'ダーク';
	@override String get perfilCadernetaTitulo => 'プロフィールとログブック';
	@override String get perfilCadernetaSub => '端末内のデータを消去せずに、プロフィールやルート上の完登記録の表示／非表示を切り替えます。';
	@override String get exibirPerfilSwitch => '画面にプロフィールとログブックを表示';
	@override String get exploracaoClimaBetaTitulo => '3Dマップと気象（実験機能）';
	@override String get exploracaoClimaBetaSub => '「探す」タブの従来マップを雨雲・火災レーダー付き実験版3D/2Dマップに置き換え、岩場画面に岩の濡れ具合表示を有効にします。';
	@override String get exploracaoClimaBetaSwitch => '新しい「探す」画面と濡れ具合表示を有効化';
	@override String get conectarEditorTitulo => 'エディタに接続';
	@override String get conectarEditorInstrucao => 'デスクトップエディタで生成された8文字のコードを入力するか、QRコードをスキャンしてください。';
	@override String get conectarEditorHint => '例：k9x2-p83a または完全なURL';
	@override String get escanearQrBtn => 'QRコードをスキャン';
	@override String get comoFuncionaEditor => 'デスクトップエディタの使い方を見る';
	@override String get conectarBtn => '接続';
	@override String get modoExperimentalTitulo => '実験 / プレビューモード';
	@override String get modoExperimentalSub => 'デスクトップエディタとリアルタイム同期されたトポを表示中です。';
	@override String get voltarModoOficialBtn => '公式モードに戻る';
	@override String get modoOficialTitulo => '公式モード';
	@override String get modoOficialSub => 'Aresta Climbの公式カタログに接続中です。デスクトップエディタと連携して新しいトポをリアルタイムでテストできます。';
	@override String get conectarEditorPreviaBtn => 'エディタ / プレビューに接続';
	@override String get comoFazerSaibaMais => '手順を詳しく見る';
	@override String get voltandoOficialToast => '公式カタログに戻っています...';
	@override String get reativandoExpToast => 'ローカルの実験データを再有効化しています...';
	@override String get reativarExpBtn => '実験モードを再有効化';
	@override String get apagarTudoTitulo => 'すべて消去しますか？';
	@override String get apagarTudoCorpo => '実験用インデックスおよびプレビューモードでダウンロードしたすべての岩場データが完全に消去されます。続行しますか？';
	@override String get apagarTudoBtn => 'すべて消去';
	@override String get ambienteExpLimpoToast => '実験環境をクリアしました。';
	@override String get limparExpBtn => '実験データをクリア';
	@override String get conectadoEditorToast => 'エディタリポジトリに接続しました！';
	@override String erroIndiceStatus({required Object status}) => 'エラー：インデックスにアクセスできませんでした（ステータス ${status}）';
	@override String get erroConexaoUrl => '接続エラー：URLをご確認ください';
	@override String get testarObsolescenciaBtn => '旧バージョン警告をテスト';
	@override String get testarBloqueioBtn => '強制アップデート画面をテスト';
}

// Path: explorar
class _Translations$explorar$ja extends Translations$explorar$pt_BR {
	_Translations$explorar$ja._(TranslationsJa root) : this._root = root, super.internal(root);

	final TranslationsJa _root; // ignore: unused_field

	// Translations
	@override String get viagemSheetTitulo => '移動時間の目安';
	@override String get viagemSheetTempoMedioRotulo => '平均所要時間（通常時）';
	@override String get viagemSheetDistanciaEstradaRotulo => '道路距離';
	@override String get viagemSheetNotaExplicativa => '現在地からOpenStreetMapの道路網と制限速度をもとにオフラインで算出しています。リアルタイムの渋滞は考慮されないため、混雑時はさらに時間がかかる場合があります。';
	@override String get viagemSheetVerTransitoMapsBtn => 'Google Mapsで渋滞を確認';
	@override String get viagemSheetFecharBtn => '了解';
	@override String get buscaHint => '岩場・地名・ルートを検索...';
	@override String get trocarServing => 'servingを切り替え';
	@override String ateKm({required Object km}) => '${km} km以内';
	@override String get viasBrasileiro => 'ルート（ブラジルグレード）';
	@override String get boulderEscalaV => 'ボルダー（Vグレード）';
	@override String get filtrosOrdenacao => '絞り込み・並び替え';
	@override String get ordenacaoSecao => '並び替え';
	@override String get maisProximos => '近い順';
	@override String get alfabeticoAZ => '名前順（A-Z）';
	@override String get maisEscaladas => 'ルート・課題数が多い順';
	@override String get modalidadesSecao => '種目・スタイル';
	@override String get dificuldadeSecao => 'グレード範囲';
	@override String get alcanceSecao => '距離・利用可能状況';
	@override String get salvosOffline => 'オフライン保存済み';
	@override String verNPicos({required Object total}) => '${total}件の岩場を表示';
	@override String get modoMapa => 'マップ';
	@override String get modoDividir => '分割';
	@override String get modoLista => 'リスト';
	@override String contagemPicos({required Object n}) => '岩場 ${n}件';
	@override String get verNoMapa => 'マップで見る';
	@override String get nenhumPicoEncontrado => '岩場が見つかりませんでした。';
	@override String get setorPrincipal => 'メインセクター';
	@override String acimaDoMar({required Object metros}) => '標高 ${metros} m';
	@override String get botaoClimaMapa => '雨雲・火災';
	@override String get avisoClimaTitulo => 'ご利用上の注意';
	@override String get avisoClimaCorpo => 'Arestaは、レーダー・雨量計・火災熱源の3つの観測ソース（RainViewer、CEMADEN、INPE BDQueimadas）と、NASAの3つの公開ミッションデータ（FIRMS VIIRS/MODIS、SRTM 30m、Blue Marble）を組み合わせて10分ごとに更新しています。現在も独立観測所との精度検証を進めている段階です。絶対的な真実ではなく、あくまで参考情報としてご活用ください。';
	@override String get avisoClimaConfirmar => 'OK、マップに表示';
	@override String get botaoVerEstatisticasClima => 'データソースを見る';
	@override String get climaAtualizadoAgora => 'たった今更新';
	@override String climaAtualizadoHaMin({required Object min}) => '${min}分前に更新';
	@override String climaDadosAntigosHaMin({required Object min}) => 'データが古い可能性があります（${min}分前）';
	@override String climaRadarIndisponivelDesde({required Object hora}) => '${hora}からレーダーを利用できません';
}

// Path: feedback
class _Translations$feedback$ja extends Translations$feedback$pt_BR {
	_Translations$feedback$ja._(TranslationsJa root) : this._root = root, super.internal(root);

	final TranslationsJa _root; // ignore: unused_field

	// Translations
	@override String get perguntaTipo => 'どのようなフィードバックですか？';
	@override String get sobreCroqui => 'トポについて';
	@override String get sobreApp => 'アプリについて';
	@override String get hintDescricao => '問題点や提案をご記入ください...';
	@override String get avisoPublico => '公開フィードバックです。個人情報は公開されません。';
	@override String get enviarBtn => '送信';
	@override String get navegar => '操作';
	@override String get desenhar => '描画';
	@override String get recebidoObrigado => 'フィードバックを受け取りました！アプリ改善へのご協力ありがとうございます。';
	@override String get indisponivelSemAtestacao => 'このカスタムAndroid環境では自動検証を利用できません。コミュニティチャンネル（WhatsAppまたはGitHub）よりご報告ください！';
}

// Path: home
class _Translations$home$ja extends Translations$home$pt_BR {
	_Translations$home$ja._(TranslationsJa root) : this._root = root, super.internal(root);

	final TranslationsJa _root; // ignore: unused_field

	// Translations
	@override String get configuracoesTooltip => '設定';
	@override String get sincronizarTooltip => 'カタログとトポを同期';
	@override String get boasVindas => 'ようこそ！';
	@override String get boraPraPedra => '岩場へ行こう！';
	@override String get descricaoHeroi => '外岩クライミングをもっと快適に。地域の岩場・セクター・ルート・ボルダーを探索し、トポを保存して完全オフラインで使えます。';
	@override String get buscaHint => '岩場・セクター・ルートを検索...';
	@override String get erroAbrirSalvo => '保存済みのトポを開けませんでした。もう一度同期をお試しください。';
	@override String get croquiNaoSalvoOffline => 'このトポはまだオフライン保存されていません。インターネットに接続して開いてください。';
	@override String get maisProximosTitulo => '近くの岩場';
	@override String get permitaLocalizacao => '位置情報へのアクセスを許可すると、近くの岩場が表示されます。';
	@override String get permitirLocalizacaoBtn => '位置情報を許可';
	@override String get aguardandoGps => 'GPS信号を待っています...';
	@override String get nenhumPicoLocalizado => '位置情報のある岩場が見つかりませんでした。';
	@override String get verMais => 'もっと見る';
	@override String get comoFunciona => '使い方';
	@override String get guiaRapidoTitulo => 'ARESTA クイックガイド';
	@override String get guiaRapidoSubtitulo => 'アプリからそのまま岩壁へ向かうために必要なすべて。';
	@override String get passo1Titulo => '岩場を見つける';
	@override String get passo1Desc => 'カルーセルで移動時間を確認したり、地形・リアルタイムGPS・雨雲レーダー・岩の濡れ具合がわかる3D/2Dマップを探索できます。';
	@override String get passo2Titulo => 'オフライン保存';
	@override String get passo2Desc => 'オンライン時にすぐ開くのはもちろん、ガイド全体をダウンロードすれば電波のない岩壁基部でも100%オフラインで使えます。';
	@override String get passo3Titulo => 'インタラクティブトポ';
	@override String get passo3Desc => '岩壁写真のラインをタップしてグレードやボルトを確認し、岩場の危険アラート（🐝、🪨、🔩、⚠️）の閲覧や報告ができます。';
	@override String get passo4Titulo => 'ログブック＆コミュニティ';
	@override String get passo4Desc => '完登を記録し、体感グレードに投票できます。コミュニティのベータ動画やメモはネタバレ防止のためデフォルトで折りたたまれ、見たいときだけ開けます。';
	@override String get passo5Titulo => 'ホームへのショートカット';
	@override String get passo5Desc => '戻るボタンをタップすると1つ前の階層に戻り、長押しするとホームへ一気に戻れます。';
	@override String get passo6Titulo => 'シェア';
	@override String get passo6Desc => 'ルート・セクター・岩場のリンクをパートナーに共有し、アプリやブラウザですぐ開いてもらえます。';
	@override String get conservacaoTitulo => '環境保全とアクセス';
	@override String get conservacaoCorpo => '岩場へのアクセス維持は、自然への配慮・マナー・地域コミュニティとの協調にかかっています。各岩場には独自のルールや管理者、歴史があります。責任あるクライミングで大切な岩場を守りましょう。';
	@override String get buscaTodos => 'すべて';
	@override String get buscaPicos => '岩場';
	@override String get buscaSetores => 'セクター';
	@override String get buscaDica => 'ヒント：岩場・セクター・ルート・グレード（例：7a、V4）で検索できます';
	@override String get buscaNenhumResultado => '該当する結果がありません。';
	@override String buscaFiltroPrefixo({required Object filtro}) => 'フィルター：${filtro}';
	@override String salvosOfflineTitulo({required Object n}) => 'オフライン保存済み（${n}）';
	@override String get verTodosCroquis => 'すべて見る';
}

// Path: legal
class _Translations$legal$ja extends Translations$legal$pt_BR {
	_Translations$legal$ja._(TranslationsJa root) : this._root = root, super.internal(root);

	final TranslationsJa _root; // ignore: unused_field

	// Translations
	@override String get termosTitulo => '利用規約';
	@override String get politicaTitulo => 'プライバシーポリシー';
	@override String get erroTermos => '利用規約の読み込みに失敗しました。しばらくしてから再試行してください。';
	@override String get erroPolitica => 'プライバシーポリシーの読み込みに失敗しました。';
	@override String get bannerAtualizacao => '🌟 法的文書を更新しました。内容をご確認のうえ、同意を確定してください。';
	@override String dataAtualizacao({required Object data}) => '更新日：${data}';
	@override String aceitoEm({required Object data, required Object hora}) => '${data} ${hora}に同意済み';
	@override String get concordoCheckbox => '利用規約およびプライバシーポリシーを読み、同意します。';
	@override String get aceitarContinuar => '規約に同意して続ける';
	@override String get selecionarIdiomaTooltip => '言語を変更';
}

// Path: meus_croquis
class _Translations$meus_croquis$ja extends Translations$meus_croquis$pt_BR {
	_Translations$meus_croquis$ja._(TranslationsJa root) : this._root = root, super.internal(root);

	final TranslationsJa _root; // ignore: unused_field

	// Translations
	@override String get croquisTitulo => 'マイトポ';
	@override String get croquisSubtitulo => 'オフラインストレージ';
	@override String get croquisVazio => 'オフライン保存されたトポはまだありません。';
	@override String get croquisAbrirOffline => 'オフラインで開く';
	@override String get croquisErroAbrir => 'オフラインガイドを開けませんでした。';
	@override String get croquisExcluirTitulo => '削除しますか？';
	@override String croquisExcluirPergunta({required Object nome}) => '${nome}のオフラインガイドを削除しますか？';
	@override String get croquisExcluidoToast => 'ガイドを削除しました。';
	@override String get croquisErroExcluirToast => 'ガイドの削除中にエラーが発生しました。';
	@override String get croquisGuiaRemovidoToast => 'オフラインストレージからガイドを削除しました。';
	@override String offlineSalvarComTamanho({required Object tamanho}) => 'オフライン保存（${tamanho}）';
	@override String get offlineSalvarSemTamanho => 'オフライン保存';
	@override String get offlineModoOnlineTitulo => 'オンラインモード';
	@override String get offlineModoOnlineDesc => '現在オンラインで閲覧中です。電波のない岩場でも使えるよう、ガイド全体をダウンロードしておきましょう。';
	@override String offlineBaixandoPct({required Object pct}) => 'ダウンロード中（${pct}%）...';
	@override String get offlineSalvarParaPedraTitulo => '岩場用に保存しますか？';
	@override String offlineSalvarParaPedraCorpo({required Object nome}) => '岩場では電波が届かないことがよくあります。${nome}のトポやグレードをオフラインで見るには、先にガイドを保存しておきましょう。';
	@override String get offlineSairSemSalvar => '保存せずに戻る';
	@override String get offlineSemConexaoTitulo => 'オフライン状態です';
	@override String offlineSemConexaoCorpo({required Object nome}) => 'このコンテンツは${nome}のトポに含まれており、まだ端末にオフライン保存されていません。インターネットに接続してから再度お試しください。';
	@override String get offlineAindaSemConexao => 'まだインターネットに接続されていません。通信環境を確認して再試行してください。';
	@override String get offlineTentandoConectar => '再接続中...';
	@override String get croquisExplorarBtn => 'トポを探す';
	@override String resumoArmazenamentoComTamanho({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(qtd,
		other: '${qtd}件のトポを保存済み • 端末内 ${tamanho}',
	);
	@override String resumoArmazenamentoSemTamanho({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(qtd,
		other: '端末内に${qtd}件のトポを保存済み',
	);
	@override String get ordenarRecentes => '最近開いた順';
	@override String get ordenarMaiorTamanho => 'サイズ順';
	@override String get ordenarAlfabetica => '名前順';
	@override String get selecionarBtn => '選択';
	@override String get cancelarSelecaoBtn => 'キャンセル';
	@override String get selecionarTodosBtn => 'すべて選択';
	@override String get desmarcarTodosBtn => '選択解除';
	@override String selecionadosContagem({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(qtd,
		zero: 'トポ未選択',
		other: '${qtd}件を選択中',
	);
	@override String excluirLoteComTamanhoBtn({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(qtd,
		other: '${qtd}件のトポを削除（${tamanho}を解放）',
	);
	@override String excluirLoteSemTamanhoBtn({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(qtd,
		other: '${qtd}件のトポを削除',
	);
	@override String get excluirLoteDialogoTitulo => '保存済みトポを削除しますか？';
	@override String excluirLoteDialogoPerguntaComTamanho({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(qtd,
		other: '保存済みのトポ${qtd}件を削除し、端末の空き容量を${tamanho}増やしますか？',
	);
	@override String excluirLoteDialogoPerguntaSemTamanho({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(qtd,
		other: '保存済みのトポ${qtd}件を端末から削除しますか？',
	);
	@override String excluirLoteSucessoComTamanhoToast({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(qtd,
		other: '${qtd}件のトポを削除しました（${tamanho}を解放）。',
	);
	@override String excluirLoteSucessoSemTamanhoToast({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(qtd,
		other: '${qtd}件のトポを削除しました。',
	);
	@override String excluirLoteFalhaParcialToast({required Object falhas}) => '一部のガイドを削除できませんでした（${falhas}件失敗）。';
	@override String get croquiEmDownloadBloqueado => '更新中';
}

// Path: modalidades
class _Translations$modalidades$ja extends Translations$modalidades$pt_BR {
	_Translations$modalidades$ja._(TranslationsJa root) : this._root = root, super.internal(root);

	final TranslationsJa _root; // ignore: unused_field

	// Translations
	@override String get esportiva => 'スポーツ';
	@override String get esportivas => 'スポーツ';
	@override String get esportivasMinusculo => 'スポーツ';
	@override String get movel => 'トラッド';
	@override String get moveis => 'トラッド';
	@override String get moveisMinusculo => 'トラッド';
	@override String get movelTrad => 'トラッド';
	@override String get boulder => 'ボルダー';
	@override String get boulders => 'ボルダー';
	@override String get bouldersMinusculo => 'ボルダー';
	@override String get multienfiada => 'マルチピッチ';
	@override String get multienfiadas => 'マルチピッチ';
	@override String get multiplasEnfiadasMinusculo => 'マルチピッチ';
	@override String get paredao => 'ビッグウォール / マルチピッチ';
	@override String get highline => 'ハイライン';
	@override String get highlines => 'ハイライン';
	@override String get highlinesMinusculo => 'ハイライン';
	@override String get mista => 'ミックス';
	@override String get outro => 'その他';
	@override String get outras => 'その他';
	@override String get via => 'ルート';
	@override String get vias => 'ルート';
	@override String get viasMinusculo => 'ルート';
	@override String get escaladaMinusculo => 'クライミング';
	@override String get escaladasMinusculo => 'クライミング';
	@override String get setorMinusculo => 'セクター';
	@override String get setoresMinusculo => 'セクター';
	@override String get setoresCaixaAlta => 'セクター';
	@override String deTotal({required Object plural, required Object qtd, required Object total}) => '${plural} ${qtd}/${total}';
	@override String get estiloAVista => 'オンサイト';
	@override String get estiloFlash => 'フラッシュ';
	@override String get estiloTrabalhado => 'レッドポイント';
	@override String get estiloTentativa => 'トライ';
	@override String get estiloGuiado => 'リード';
	@override String get estiloTopRope => 'トップロープ';
	@override String get estiloSolo => 'ソロ';
	@override String get estiloTentativaSingular => 'トライ';
	@override String get estiloTentativaPlural => 'トライ';
	@override String get esportivaMinusculo => 'スポーツルート';
	@override String get movelMinusculo => 'トラッドルート';
	@override String get boulderMinusculo => 'ボルダー';
	@override String get multienfiadaMinusculo => 'マルチピッチ';
	@override String get multienfiadasMinusculo => 'マルチピッチ';
	@override String get highlineMinusculo => 'ハイライン';
}

// Path: navegacao
class _Translations$navegacao$ja extends Translations$navegacao$pt_BR {
	_Translations$navegacao$ja._(TranslationsJa root) : this._root = root, super.internal(root);

	final TranslationsJa _root; // ignore: unused_field

	// Translations
	@override String get inicio => 'ホーム';
	@override String get explorar => '探す';
	@override String get meusCroquis => 'トポ';
	@override String get perfil => 'プロフィール';
	@override String get inicioCurto => 'ホーム';
	@override String get gps => 'GPS';
	@override String get mapaGlobalTitulo => 'グローバルマップ';
	@override String get qrTituloPagina => 'QRコードをスキャン';
	@override String get qrAponteCamera => 'リポジトリのQRコードに\nカメラを向けてください';
	@override String get gpsDesligadoUltimaConhecida => 'GPSがオフのため、最後に取得した現在地に移動します。';
	@override String get gpsAtiveAparelho => '現在地に移動するには端末のGPSをオンにしてください。';
	@override String get gpsPermissaoNegada => '位置情報の権限が拒否されました。';
	@override String get gpsSinalIndisponivel => '現在GPS信号を取得できません。';
}

// Path: perfil
class _Translations$perfil$ja extends Translations$perfil$pt_BR {
	_Translations$perfil$ja._(TranslationsJa root) : this._root = root, super.internal(root);

	final TranslationsJa _root; // ignore: unused_field

	// Translations
	@override String get escaladorPadrao => 'クライマー';
	@override String get editarBtn => 'プロフィールを編集';
	@override String get metricaCadenas => '完登';
	@override String get metricaTentativas => 'トライ';
	@override String get metricaPicos => '岩場';
	@override String get metricaVias => 'ルート';
	@override String get entrarConta => 'ログイン';
	@override String get minhaCaderneta => 'マイログブック';
	@override String get meusCroquisOffline => 'オフラインのマイトポ';
	@override String get dadosPrivacidade => 'データとプライバシー';
	@override String get sair => 'ログアウト';
	@override String get excluirConta => 'アカウントを削除';
	@override String get idCopiadoToast => '公開IDをコピーしました！';
	@override String get semConexaoExcluir => 'インターネットに接続されていません。アカウントを削除するにはオンラインにしてください。';
	@override String get erroExcluirConta => '現在アカウントを削除できませんでした。';
	@override String get dialogEditarTitulo => 'プロフィールを編集';
	@override String get alterarFoto => 'プロフィール写真を変更';
	@override String get tirarFoto => '写真を撮る';
	@override String get escolherGaleria => 'ギャラリーから選ぶ';
	@override String get ajustarFotoTitulo => '写真を調整';
	@override String get ajustarFotoDica => 'ドラッグやピンチで円内に合わせてください';
	@override String get confirmarFotoBtn => 'この写真を使う';
	@override String get nomeAtletaLabel => 'クライマー名';
	@override String get privacidadeTitulo => 'データとプライバシー';
	@override String get privacidadeCorpo => 'ログブックは非公開です。グレード投票・コメント・安全アラートは公開IDのみを使い、個人情報は公開されません。';
	@override String get idPublicoLabel => '公開投稿者ID（NanoID）';
	@override String get copiarIdTooltip => '公開IDをコピー';
	@override String get sairPergunta => '本当にログアウトしますか？';
	@override String get sairCorpo => 'ログブックと登攀履歴はアカウントに安全に保存され、再ログイン時に復元されます。オフライン保存したトポはこの端末に残ります。';
	@override String get completarTitulo => 'プロフィールを完成させる';
	@override String get avisoNomePublico => 'この表示名は、あなたの投稿・コメント・投票で他のユーザーに表示されます。';
	@override String get usarAvatarPadrao => 'Aresta標準アバターを使用';
	@override String get clubeAssociacaoLabel => '所属クラブ・山岳会（任意）';
	@override String get clubeOutroLabel => 'クラブまたは山岳会の名称';
	@override String get clubePesquisarHint => 'クラブ・山岳会を絞り込む...';
	@override String get nomeObrigatorioErro => '公開表示名を入力してください（50文字以内）。';
	@override String get concluirCadastroBtn => '保存して続ける';
	@override String get privacidadeZonaPerigo => '危険ゾーン';
	@override String get excluirIntroducaoTitulo => 'アカウント削除の申請';
	@override String get excluirIntroducaoCorpo => 'すぐには削除されません。7日間の一時停止中に再ログインすればキャンセルできます。期限後は完全に削除され、完了メールをお送りします。';
	@override String get excluirOQueSeraApagadoTitulo => '7日後に削除されるもの';
	@override String get excluirPerdaEcossistema => 'Aresta Climb・Fixalog・Editorのアカウント、プロフィール、写真（全セッションは即ログアウト）。';
	@override String get excluirPerdaInteracoes => 'アプリ内の投票・コメント・アラート（30分以内に非表示）。';
	@override String get excluirPerdaCadernetaVazia => 'クラウドとこの端末の非公開ログブック。';
	@override String excluirPerdaCadernetaComDados({required Object cadenas, required Object tentativas, required Object vias}) => '非公開ログブック（完登 ${cadenas} · トライ ${tentativas} · ルート ${vias}）。';
	@override String get excluirOQuePermaneceTitulo => '残るもの';
	@override String get excluirPermaneceContribuicoes => 'GitHubへの公開貢献（ODbL 1.0 / MPL 2.0）はそのまま残ります。';
	@override String get excluirPermaneceCroquisOffline => '端末に保存したオフライントポは残ります。';
	@override String get excluirCheckboxCiencia => '7日後の削除は取り消せないことを理解しました。';
	@override String get excluirInstrucaoNome => '確認のためプロフィール名を入力：';
	@override String get excluirInstrucaoPalavraChave => '確認のため下の単語を入力：';
	@override String excluirCampoHint({required Object alvo}) => '「${alvo}」と入力';
	@override String get excluirBtnDefinitivo => '7日後の削除を予約';
	@override String get excluirEmAndamento => 'アカウント削除を予約しています...';
	@override String excluirAgendamentoConfirmado({required Object data}) => '削除を予約しました。${data} 以降にアカウントは完全に削除されます。';
	@override String get excluirSemContaAtiva => '削除対象のログイン済みアカウントがありません。';
	@override String get excluirPerfilNaoEncontrado => 'クラウド上に公開プロフィールが見つかりませんでした。プロフィールを完了するか再試行してください。';
	@override String get carenciaTitulo => 'アカウント削除を予約済み';
	@override String carenciaSubtitulo({required Object data}) => 'このアカウントは ${data} 以降に完全に削除されます。';
	@override String get carenciaCorpo => '7日間の猶予期間中はアプリ内の投稿が非表示となり、削除をキャンセルするかログアウトするまで利用が制限されます。削除完了時に確認メールを送信します。';
	@override String get carenciaCancelarBtn => '削除をキャンセルしてアプリへ戻る';
	@override String get carenciaCancelando => '削除をキャンセルしています...';
	@override String get carenciaSairBtn => 'ログアウト';
	@override String get carenciaContaJaExcluida => 'このアカウントはすでに完全に削除されており復元できません。ログアウトしてアカウントなしで続行してください。';
	@override String get carenciaSessaoExpirada => 'セッションの有効期限が切れました。一度ログアウトして再ログインし、削除をキャンセルしてください。';
	@override String get carenciaSemConexao => 'インターネットに接続されていません。削除をキャンセルするには接続するか、ログアウトしてください。';
	@override String get carenciaErroTecnico => '現在削除をキャンセルできませんでした。しばらくしてから再試行してください。';
	@override String get secaoContaEscaladas => 'アカウントと登攀';
	@override String get secaoAplicativoComunidade => 'アプリとコミュニティ';
	@override String get conviteLoginSubtitulo => 'クラウドでログブックを同期し、グレード投票・安全アラート・コメントに参加しましょう。';
}

// Path: pico
class _Translations$pico$ja extends Translations$pico$pt_BR {
	_Translations$pico$ja._(TranslationsJa root) : this._root = root, super.internal(root);

	final TranslationsJa _root; // ignore: unused_field

	// Translations
	@override String get compartilharTooltip => '岩場をシェア';
	@override String get excluirGuiaTooltip => 'ガイドを削除';
	@override String get buscarBoulderTooltip => 'ボルダーを検索';
	@override String get buscarViaTooltip => 'ルートを検索';
	@override String get cardSetoresTitulo => 'セクター＆クライミング';
	@override String get cardSetoresSubtitulo => 'フィルターやインタラクティブマップでセクター・ルート・ボルダーを探索';
	@override String get cardExplorarTitulo => '岩場ガイド・アクセス';
	@override String get cardExplorarSubtitulo => 'アクセス方法、全体マップ、天気、現地情報。';
	@override String get cardRegrasTitulo => 'ルールとマナー';
	@override String get cardRegrasSubtitulo => '自然保護の指針、基本安全、クライミング倫理とマナー。';
	@override String get cardComunidadeTitulo => 'コミュニティ';
	@override String get cardComunidadeSubtitulo => 'SNS、WhatsAppグループ、スポンサー、地域のショップ情報。';
	@override String get cardCreditosSubtitulo => 'トポ制作者・協力者・謝辞をご紹介します。';
	@override String get voltarMapaSetor => 'セクターマップに戻る';
	@override String croquiPor({required Object autores}) => 'トポ制作：${autores}';
	@override String get infoLocal => '岩場情報';
	@override String get campoNome => '名称';
	@override String get campoEstado => '州・地域';
	@override String get maisInfoSecao => '詳細情報';
	@override String get mapasGerais => '全体マップ';
	@override String get nenhumElemento => '表示できる項目がありません。';
	@override String get buscarBoulderHint => 'ボルダー（例：V4）やセクターを検索...';
	@override String get buscarEscaladaHint => 'ルート（例：7a）やセクターを検索...';
	@override String dificuldadePrefixo({required Object grau}) => 'グレード：${grau}';
	@override String get ultimaAtualizacaoNaoInformada => '最終更新：情報なし';
	@override String ultimaAtualizacaoHoje({required Object hora}) => '最終更新：今日 ${hora}';
	@override String ultimaAtualizacaoOntem({required Object hora}) => '最終更新：昨日 ${hora}';
	@override String ultimaAtualizacaoData({required Object data, required Object hora}) => '最終更新：${data} ${hora}';
	@override String get subExplorarTitulo => '岩場ガイド・アクセス';
	@override String get subIntroSubtitulo => '岩場の概要とイントロダクション。';
	@override String get subSobreLocal => '岩場について';
	@override String get subSobreLocalSubtitulo => '岩場の歴史、初期の開拓記録、地質や見どころ。';
	@override String get subComoChegar => 'アクセス方法';
	@override String get subComoChegarSubtitulo => 'アプローチ経路と岩壁基部までの案内。';
	@override String get subAbrirMaps => 'Google Mapsで開く';
	@override String get subAbrirMapsSubtitulo => '場所を確認し、岩場までのルートを検索。';
	@override String get subExtrasSubtitulo => 'この岩場に関する補足情報。';
	@override String get subComunidadeTitulo => 'コミュニティ';
	@override String get subInformacoes => 'お知らせ・情報';
	@override String get subAssociacaoLocal => '地域クライミング協会';
	@override String get subParceiros => 'パートナー';
	@override String get subComercioLocal => '地域のショップ・サービス';
	@override String get subApoieTitulo => '岩場を支援する';
	@override String get subDoacaoPix => 'Pixで寄付';
	@override String subDoacaoPixSubtitulo({required Object chave}) => 'ステンレス製ボルトや終了点の購入を支援しましょう。\nPixキー：${chave}';
	@override String get subPixCopiadoToast => 'Pixキーをクリップボードにコピーしました！';
	@override String get subProdutos => '岩場グッズ・用品';
	@override String get subPatrocinador => 'スポンサーになる';
	@override String get subPatrocinadorSubtitulo => '持続可能な外岩クライミングのパートナーとして協賛しませんか。';
	@override String get subEnviarInfo => '情報を提供する';
	@override String get subEnviarInfoSubtitulo => '新規ルート情報やトポの修正提案を送る。';
	@override String get regrasTitulo => 'ルールとマナー';
	@override String get regrasVazio => 'この岩場固有のルールはまだ登録されていません。リーブ・ノー・トレースと一般的なクライミングマナーを守って登りましょう。';
	@override String get gpsEmBreve => 'GPS機能は近日公開予定';
	@override String get setorTituloPagina => 'セクター＆クライミング';
	@override String get setorCompartilharTooltip => 'セクターをシェア';
	@override String get setorCompartilharGrupoTooltip => 'エリアをシェア';
	@override String get setorNenhumSetorDisponivel => '利用可能なセクターがありません。';
	@override String get setorNenhumaViaDisponivel => '利用可能なルートがありません。';
	@override String get setorNenhumBoulderDisponivel => '利用可能なボルダーがありません。';
	@override String get setorNenhumSetorCadastrado => 'この岩場にはまだセクターやルートが登録されていません。';
	@override String get setorNenhumSetorFiltrado => '選択したフィルターに一致するセクターはありません。';
	@override String get setorNenhumaEscaladaFiltrada => '選択したフィルターに一致するルート・課題はありません。';
	@override String get setorVerNoCroqui => 'トポで見る';
	@override String setorAbrirCroquiSemantics({required Object nome}) => 'セクター「${nome}」のトポを開く';
	@override String get filtroPadrao => '標準';
	@override String get filtroPadraoMisto => '標準';
	@override String get filtroGrau => 'グレード';
	@override String get filtroGrauMisto => 'グレード';
	@override String get filtroAlfabetico => '名前順';
	@override String get filtroLocalizacao => 'エリア・セクター';
	@override String get filtroConquistaAutores => '初登・開拓者';
	@override String get filtroApenasClassicas => 'クラシックのみ (★)';
	@override String get filtroClassicas => 'クラシック (★)';
	@override String get filtroModalidadeInativa => '種目オフ';
	@override String filtroTodosGrausFaixa({required Object min, required Object max}) => '全グレード（${min} 〜 ${max}）';
	@override String get filtroTodosGraus => '全グレード';
	@override String filtroGrauUnico({required Object grau}) => 'グレード：${grau}';
	@override String filtroGrauFaixa({required Object min, required Object max}) => 'グレード：${min} 〜 ${max}';
	@override String get filtroConectorA => '〜';
	@override String get filtroFaixaGrauVias => 'グレード範囲（ルート）';
	@override String get filtroFaixaGrauBoulders => 'グレード範囲（ボルダー）';
	@override String get filtroFaixaGrau => 'グレード範囲';
	@override String get filtroAddSetorOuGrupo => 'セクターまたはエリアを追加...';
	@override String get filtroAddSetor => 'セクターを追加...';
	@override String get filtroTodosSetoresGruposAdd => 'すべてのセクター・エリアを追加済み';
	@override String get filtroTodosSetoresAdd => 'すべてのセクターを追加済み';
	@override String get filtroNenhumLocalAtual => '現在のフィルターに該当する場所がありません';
	@override String get filtroNenhumSetorAtual => '現在のフィルターに該当するセクターがありません';
	@override String get filtroAddConquistador => '開拓者を追加...';
	@override String get filtroTodosConquistadoresAdd => 'すべての開拓者を追加済み';
	@override String get filtroNenhumConquistadorAtual => '現在のフィルターに該当する開拓者がいません';
	@override String croquiMapasInterativosContagem({required Object n}) => 'インタラクティブトポ（${n}）';
	@override String get croquiAbrirMapaInterativo => 'インタラクティブトポを開く';
	@override String get croquiTituloPagina => 'インタラクティブトポ';
	@override String get croquiMaisInfo => '詳細';
	@override String get croquiVerMapas => 'マップを見る';
	@override String get croquiIrParaSetor => 'セクターへ移動';
	@override String get croquiIrParaGrupo => 'エリアへ移動';
	@override String get croquiCentralizarTooltip => '画像を中央に合わせる';
	@override String croquiPaginacaoDe({required Object atual, required Object total}) => '${atual} / ${total}';
	@override String get filtroSecaoFiltros => 'フィルター';
	@override String get filtroModalidadesTitulo => '種目・スタイル';
	@override String get setorNenhumaEscaladaFiltrosAtuais => '現在のフィルターに一致するルート・課題はありません。';
	@override String filtrosAtivos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(n,
		one: '1件適用中',
		other: '${n}件適用中',
	);
}

// Path: sistema
class _Translations$sistema$ja extends Translations$sistema$pt_BR {
	_Translations$sistema$ja._(TranslationsJa root) : this._root = root, super.internal(root);

	final TranslationsJa _root; // ignore: unused_field

	// Translations
	@override String get modoExperimentalAtivo => '実験モード有効';
	@override String get sair => '終了';
	@override String get sessaoPreviaEncerradaTitulo => 'プレビューセッション終了';
	@override String get sessaoPreviaEncerradaCorpo => 'デスクトップエディタとの接続が終了しました。プレビューモードは一時的なため、引き続き閲覧できるようAresta Climbの公式カタログに自動復元しました。';
	@override String get faseBetaTitulo => 'オープンベータ版';
	@override String get faseBetaIntro => 'Aresta Climbは、クライマーコミュニティと共に開発を進める独立プロジェクトです。';
	@override String get faseBetaItem1Titulo => 'セクターとトポを継続追加';
	@override String get faseBetaItem1Corpo => 'ルート、ボルダー、トポ、マップのデータベースを随時拡充・更新しています。';
	@override String get faseBetaItem2Titulo => '進化し続ける機能';
	@override String get faseBetaItem2Corpo => '高度なフィルター、ナビゲーション機能、パフォーマンス改善を順次開発中です。';
	@override String get faseBetaItem3Titulo => 'コミュニティ主導のものづくり';
	@override String get faseBetaItem3Corpo => '実際の岩場での体験やフィードバックが、細部の改善と優先順位づけに欠かせません。';
	@override String get instagramOficial => '公式Instagram';
	@override String get comunidadeWhatsapp => 'WhatsAppコミュニティ';
	@override String get enviarSugestao => '提案を送る';
	@override String rodapeVersaoBeta({required Object versao}) => 'Aresta Climb v${versao}（オープンベータ）';
	@override String get atualizeParaBaixar => 'トポのダウンロードと同期を再開するには、Arestaをアップデートしてください。';
	@override String get atualizacaoRecomendada => 'アップデート推奨：新しいバージョンが利用可能です。';
	@override String get atualizar => 'アップデート';
	@override String get atualizacaoNecessaria => 'アップデートが\n必要です';
	@override String get versaoAntigaCorpo => 'お使いのArestaのバージョンは古く、サポートが終了しています。引き続きトポを閲覧するにはストアからアップデートしてください。';
	@override String get atualizarAgora => '今すぐアップデート';
	@override String previaFalhaConectar({required Object codigo}) => 'プレビューセッション「${codigo}」に接続できませんでした。';
	@override String deepLinkNaoEncontrado({required Object uid}) => 'コード「${uid}」に該当するルートまたはセクターが見つかりませんでした。インターネット接続を確認するか、事前に岩場をダウンロードしてください。';
	@override String get migracaoVerificando => 'インターネット接続を確認中...';
	@override String get migracaoBaixando => '新しいトポカタログをダウンロード中...';
	@override String get migracaoErro => 'データベースを更新できませんでした。インターネット接続をご確認ください。';
	@override String get migracaoTitulo => 'データベースの更新';
	@override String get migracaoCorpo => 'この新バージョンではトポカタログの構造が更新されているため、初回のみオンライン同期が必要です。';
	@override String get migracaoTentarNovamente => '再試行';
	@override String get confirmarPreviaTitulo => '実験モードに切り替えますか？';
	@override String confirmarPreviaCorpo({required Object alvo}) => 'アプリを実験セッションまたはサーバー「${alvo}」に接続しようとしています。続行しますか？';
}

// Path: traducao_croqui
class _Translations$traducao_croqui$ja extends Translations$traducao_croqui$pt_BR {
	_Translations$traducao_croqui$ja._(TranslationsJa root) : this._root = root, super.internal(root);

	final TranslationsJa _root; // ignore: unused_field

	// Translations
	@override String get traduzidoPorIa => 'AIによる翻訳';
	@override String get traducaoDesatualizada => '翻訳が古い可能性があります';
	@override String get verOriginal => '原文を見る';
	@override String get verTraducao => '翻訳を見る';
	@override String originalEm({required Object idioma}) => '原文（${idioma}）';
	@override String get seloIaComAcao => 'AIによる翻訳 · 原文を見る';
	@override String get seloDesatualizadaComAcao => '翻訳が古い可能性があります · 原文を見る';
	@override String seloExibindoOriginalComAcao({required Object idioma}) => '原文（${idioma}） · 翻訳を見る';
}

// Path: via
class _Translations$via$ja extends Translations$via$pt_BR {
	_Translations$via$ja._(TranslationsJa root) : this._root = root, super.internal(root);

	final TranslationsJa _root; // ignore: unused_field

	// Translations
	@override String get classica => 'クラシック';
	@override String get grauMaximo => '最高グレード';
	@override String get grauOficial => '公式グレード';
	@override String get consensoComunidade => 'コミュニティ体感グレード';
	@override String get semVotos => '投票なし';
	@override String nAvaliacoes({required Object n}) => '${n}件の評価';
	@override String distribuicaoVotos({required Object n}) => '投票分布（${n}）';
	@override String get grauJustoCurto => '妥当';
	@override String get grauJustoZero => '妥当 (0)';
	@override String grauJustoComNota({required Object grau}) => '妥当（${grau}）';
	@override String get registreParaAvaliar => '評価するには登攀を記録してください';
	@override String confirmamGrauPct({required Object pct}) => '${pct}%がこのグレードに同意';
	@override String sugeremGrauPct({required Object pct, required Object sinal}) => '${pct}%が${sinal}を提案';
	@override String linhaNumero({required Object n}) => 'ライン #${n}';
	@override String get verNoCroquiInterativo => 'インタラクティブトポで見る';
	@override String get compartilharTooltip => 'ルート・課題をシェア';
	@override String get reportarAlertaTooltip => '安全アラートを報告';
	@override String get alertaRegistradoToast => '安全アラートを報告しました！';
	@override String get comentarioAtualizadoToast => 'コメントを更新しました！';
	@override String get comentarioExcluidoToast => 'コメントを削除しました。';
	@override String ancoragemPrefixo({required Object tipo}) => '終了点：${tipo}';
	@override String enfiadasContagem({required Object n}) => 'ピッチ（${n}）';
	@override String protecoesAbrev({required Object n}) => 'ボルト ${n}本';
	@override String movelPrefixo({required Object equip}) => 'トラッドギア：${equip}';
	@override String get historicoConquista => '歴史・初登情報';
	@override String get conquistadores => '初登者・開拓者';
	@override String get abertura => '開拓';
	@override String get manutencao => 'リボルト・整備';
	@override String apoieManutencaoPix({required Object chave}) => '整備を支援（Pixをコピー：${chave}）';
	@override String get pixManutencaoCopiadoToast => 'Pixキーをクリップボードにコピーしました！';
	@override String videosBetasContagem({required Object n}) => '動画・ベータ（${n}）';
	@override String betasComunidadeContagem({required Object n}) => 'コミュニティベータ（${n}）';
	@override String get editarComentarioTooltip => 'コメントを編集';
	@override String get excluirComentarioTooltip => 'コメントを削除';
	@override String get editarComentarioTitulo => 'コメントを編集';
	@override String get editarComentarioSubtitulo => 'このルートの公開メモやベータを更新します。';
	@override String get excluirComentarioTitulo => 'コメントを削除しますか？';
	@override String get excluirComentarioCorpo => 'あなたの公開コメントはこのルートから完全に削除されます。';
	@override String get projeto => 'プロジェクト';
	@override String mediaPrefixo({required Object media}) => '平均 ${media}';
	@override String artificialLivre({required Object art, required Object livre}) => 'エイド ${art}（フリー ${livre}）';
	@override String artificialPuro({required Object art}) => 'エイド ${art}';
	@override String get guiaOficialConquistador => '公式ガイド / 開拓者';
	@override String get specExtensao => '全長';
	@override String get specParede => '傾斜';
	@override String get specExposicao => '危険度';
	@override String get specEnfiadas => 'ピッチ数';
	@override String get specComprimento => '総距離';
	@override String get specMaiorEnfiada => '最長ピッチ';
	@override String get specDuracao => '所要時間';
	@override String get specTipo => 'タイプ';
	@override String get specDistancia => 'スパン';
	@override String get specAltura => '高さ';
	@override String get specProtecoes => 'ボルト';
	@override String get secaoDescricao => '解説';
	@override String get secaoPecasMoveis => 'トラッドギア';
	@override String get secaoRackEquipamento => 'ラック・必要ギア';
	@override String get secaoDescricaoAcesso => 'アプローチ解説';
	@override String get secaoDescricaoAncoragem => '終了点・支点の解説';
	@override String enfiadaNumero({required Object n}) => '第${n}ピッチ';
	@override String betaEmOrigem({required Object origem}) => '${origem}のベータ';
	@override String get assistirVideoBeta => 'ベータ動画を見る';
	@override String get video => '動画';
	@override String get consensoEmFormacao => '集計中';
	@override String minimoVotosConsenso({required Object minimo, required Object atual}) => '最低${minimo}票が必要（${atual}/${minimo}）';
}

// Path: comunidade.timeResumos
class _Translations$comunidade$timeResumos$ja extends Translations$comunidade$timeResumos$pt_BR {
	_Translations$comunidade$timeResumos$ja._(TranslationsJa root) : this._root = root, super.internal(root);

	final TranslationsJa _root; // ignore: unused_field

	// Translations
	@override String get eduardo => 'Arestaアプリの体験を構築。インタラクティブな3D/2D地球儀とオフライン探索マップ、岩場・セクター・トポのナビゲーション、クライマープロフィールとログブック、コミュニティの安全アラート、多言語対応、気象・火災レイヤーなどを開発しました。';
	@override String get evandro => 'Arestaのマーケティング・広報・グロースを主導。InstagramとLinkedInの運用、arestaclimb.comのランディングページ制作、プロダクト方針とクライマー像の整理、ユーザータイプと将来展望に関するAresta Intelligenceレポートの執筆を担当しました。';
	@override String get lorena => 'ArestaのビジュアルアイデンティティとUIデザインを形成。カラーパレットの策定、現在のアプリデザインを確立したプロトタイプ制作、ユーザビリティ改善のための第2次プロトタイピング主導、アプリ全体への継続的なデザイン提案を行いました。';
	@override String get renato => 'Arestaエコシステムの技術基盤をエンドツーエンドで設計。オフラインファースト同期エンジン、データ契約とAPI、バックエンドサービス、デスクトップ・Web版トポエディター、クライミングカタログとCIの自動化パイプラインを構築しました。';
}

/// The flat map containing all translations for locale <ja>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on TranslationsJa {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'alerta.prefixoSemantics' => ({required Object rotulo}) => 'アラート：${rotulo}',
			'alerta.faunaTitulo' => '野生動物',
			'alerta.faunaDesc' => 'ハチ、スズメバチ、ヘビ、営巣中の鳥など、ルート上の野生動物。',
			'alerta.rochaInstavelTitulo' => '浮石・不安定なホールド',
			'alerta.rochaInstavelDesc' => '浮石、剥がれそうなフレーク、欠けそうなホールド。',
			'alerta.protecaoPrecariaTitulo' => 'ボルト・支点の劣化',
			'alerta.protecaoPrecariaDesc' => '緩んだハンガー、激しい腐食、破損した終了点。',
			'alerta.exposicaoTitulo' => '高危険度（E4+）',
			'alerta.exposicaoDesc' => '深刻なランナウト（E4+）、グラウンドフォールの危険、または遠いボルト間隔。',
			'alerta.criadoPorVoce' => 'あなたが報告',
			'alerta.confirmadoMaisUm' => '確認済み (+1)',
			'alerta.reportadoPorEm' => ({required Object autor, required Object data, required Object n}) => '${autor}が${data}に報告 • ${n}件の確認',
			'alerta.entreParaConfirmar' => 'このアラートを確認・更新するには、プロフィールタブからログインしてください。',
			'alerta.aindaEstaLa' => '現在も残っていますか？',
			'alerta.naoJaResolveu' => 'いいえ、解消済み',
			'alerta.reportadoPorVoceCheck' => '✓ あなたが報告済み',
			'alerta.confirmadoPorVoceCheck' => '✓ あなたが確認済み',
			'alerta.simAindaEstaLa' => 'はい、まだあります',
			'alerta.editarBtn' => 'アラートを編集',
			'alerta.excluirBtn' => 'アラートを削除',
			'alerta.resolvidoToast' => 'アラートを解消済みにしました。',
			'alerta.resolvidoNaViaToast' => ({required Object nome}) => '${nome}のアラートを解消済みにしました。',
			'alerta.atualizadoToast' => 'アラートを更新しました！',
			'alerta.falhaAtualizarToast' => 'このアラートを更新できませんでした。',
			'alerta.excluidoToast' => 'アラートを削除しました。',
			'alerta.editarModalTitulo' => 'ルートアラートを編集',
			'alerta.reportarModalTitulo' => 'ルートアラートを報告',
			'alerta.editarModalSub' => 'この安全アラートのカテゴリや詳細を更新します。',
			'alerta.reportarModalSub' => 'このライン上の差し迫った危険を他のクライマーに知らせます。',
			'alerta.detalheLabel' => 'ひとことメモ（任意）',
			'alerta.detalheHint' => '例：3本目ボルトのすぐ横にハチの巣あり',
			'alerta.enviarBtn' => 'アラートを送信',
			'alerta.excluirModalTitulo' => 'アラートを削除しますか？',
			'alerta.excluirModalCorpo' => 'この安全アラートはルートから完全に削除されます。',
			'alerta.resolvidoStatus' => '解消済み',
			'alerta.marcarResolvido' => '解消済みにする',
			'alerta.ativoConfirmacoes' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(n, one: '有効 • 1件の確認', other: '有効 • ${n}件の確認', ), 
			'auth.entrarTitulo' => 'アカウントにログイン',
			'auth.entrarSubtitulo' => 'ソーシャルアカウント、またはメールで届く6桁の確認コードを使ってパスワード不要でログインし、ログブックを同期できます。',
			'auth.continuarGoogle' => 'Googleで続ける',
			'auth.continuarApple' => 'Appleで続ける',
			'auth.continuarEmail' => 'メールで続ける',
			'auth.voltarOpcoesLogin' => 'その他のログイン方法',
			'auth.emailLabel' => 'メールアドレス',
			'auth.aguardeSegundos' => ({required Object s}) => '${s}秒お待ちください',
			'auth.receberCodigoEmail' => 'メールでコードを受け取る',
			'auth.codigo6DigitosLabel' => '認証コード',
			'auth.confirmarCodigo' => 'コードを確認',
			'auth.reenviarComSegundos' => ({required Object s}) => 'コードを再送信（${s}秒）',
			'auth.reenviarCodigo' => 'コードを再送信',
			'auth.usarOutroEmail' => '別のメールアドレスを使う',
			'auth.limiteTemporario' => ({required Object s}) => '一時的な上限に達しました。次のコードをリクエストするには${s}秒お待ちください。',
			'auth.codigoEnviadoPara' => ({required Object email}) => '${email}宛に認証コードを送信しました。受信トレイと迷惑メールフォルダをご確認ください。',
			'auth.erroEnviarCodigo' => '認証コードを送信できませんでした。もう一度お試しください。',
			'auth.erroValidarCodigo' => '認証コードを確認できませんでした。もう一度お試しください。',
			'auth.erroGoogle' => 'Googleでログインできませんでした。もう一度お試しください。',
			'auth.semContaGoogleDispositivo' => 'この端末にGoogleアカウントが見つかりませんでした。端末の設定でGoogleアカウントを追加するか、メールコードでログインしてください。',
			'auth.erroApple' => 'Appleでログインできませんでした。もう一度お試しください。',
			'auth.semConexao' => 'インターネットに接続されていません。通信状況を確認して再試行してください。',
			'auth.srvChaveInvalida' => 'サーバーのアクセスキーが無効です。もう一度お試しください。',
			'auth.srvCodigoExpirado' => '認証コードの有効期限が切れているか、無効です。',
			'auth.srvEmailInvalido' => '有効なメールアドレスを入力してください。',
			'auth.srvProvedorDesabilitado' => 'サーバー側でこの認証プロバイダーが無効になっています。',
			'auth.srvCredencialInvalida' => 'サーバーで端末の認証情報を検証できませんでした。',
			'auth.srvLimiteEnvio' => 'コード送信の上限に達しました。しばらく待ってから再試行してください。',
			'auth.srvSessaoExpirada' => 'セッションの有効期限が切れました。再度ログインしてください。',
			'auth.srvContaSuspensa' => 'このアカウントは停止または無効化されています。',
			'auth.srvCancelado' => 'ログインがキャンセルされました。',
			'auth.validacaoCodigo6Digitos' => 'メールで届いた6〜8桁の数字コードを入力してください。',
			'auth.servicoIndisponivel' => '現在認証サービスを利用できません。',
			'auth.srvCooldownApos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(n, one: 'セキュリティのため、新しいコードは1秒後に再リクエストできます。', other: 'セキュリティのため、新しいコードは${n}秒後に再リクエストできます。', ), 
			'auth.srvCooldownCada' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(n, one: 'セキュリティのため、新しいコードは1秒に1回のみリクエストできます。', other: 'セキュリティのため、新しいコードは${n}秒に1回のみリクエストできます。', ), 
			'caderneta.estatClimaTituloPagina' => '気象データソースと検証',
			'caderneta.estatClimaSubtituloHeroi' => '雨雲・火災レイヤーの精度は、気象観測所（INMET）および雨量計（CEMADEN）のデータと照合して検証中です。データから再現可能な検証結果が整い次第、的中率を公開します。',
			'caderneta.estatClimaSecaoFontesTitulo' => '使用しているデータソース',
			'caderneta.estatClimaGrupoFontesMeteo' => '4つの気象・雨量計・レーダー・火災監視ソース',
			'caderneta.estatClimaGrupoFontesNasa' => '3つのNASA公開ミッションリソース',
			'caderneta.estatClimaFonteRainViewerDesc' => '地上ドップラー気象レーダー優先モザイク（z=7、約1.1 km/px）および公式観測範囲マスクにより、実際の対流性雨雲を特定します。',
			'caderneta.estatClimaFonteCemadenDesc' => '10分ごとに実測値を報告するブラジル全国の自動転倒ます型雨量計ネットワーク。レーダービームの下を通る低い雨雲の降雨も捉えます。',
			'caderneta.estatClimaFonteInpeDesc' => 'ブラジル各地の火災熱源（ホットスポット）を毎日監視するINPEのBDQueimadasプログラム。',
			'caderneta.estatClimaFonteFirmsDesc' => 'Suomi NPP、NOAA-20、Aqua/Terraミッションに搭載された軌道上熱赤外センサーVIIRS（375 m）およびMODIS（1 km）。',
			'caderneta.estatClimaFonteSrtmDesc' => 'オフライン前処理済みデータとSupabase連携のShuttle Radar Topography Mission（30 m）により、岩場の標高・陰影起伏・等高線を表示します。',
			'caderneta.estatClimaFonteBlueMarbleDesc' => '3D地球儀の衛星テクスチャに採用しているNASA Next Generation地球観測モザイク画像。',
			'caderneta.estatClimaAvisoFinal' => '岩壁の微気候、クラックからの染み出し、日当たり、局地風によって岩の乾き具合は変わります。必ず現地で状態を確認してください。',
			'caderneta.tituloPagina' => 'マイログブック',
			'caderneta.ascensaoAtualizadaToast' => 'ログブックの登攀記録を更新しました！',
			'caderneta.viaIndisponivelOffline' => 'このルートは現在オフラインでは閲覧できません。',
			'caderneta.totalCadenas' => '総完登数',
			'caderneta.taxaAVistaFlash' => 'オンサイト・フラッシュ率',
			'caderneta.maiorGrauVias' => '最高グレード（ルート）',
			'caderneta.maiorGrauBoulders' => '最高グレード（ボルダー）',
			'caderneta.piramideTitulo' => 'グレードピラミッド',
			'caderneta.nenhumaAscensaoModalidade' => 'この種目の登攀記録はまだありません。',
			'caderneta.historicoContagem' => ({required Object n}) => '登攀履歴（${n}）',
			'caderneta.meusAlertasContagem' => ({required Object n}) => '自分の岩場アラート（${n}）',
			'caderneta.nenhumaAscensaoAinda' => 'まだ登攀記録がありません',
			'caderneta.nenhumaAscensaoSub' => 'ルートページで記録した完登がここに表示されます。',
			'caderneta.editarAscensaoTooltip' => '登攀記録を編集',
			'caderneta.excluirAscensaoTooltip' => '登攀記録を削除',
			'caderneta.excluirAscensaoTitulo' => '登攀記録を削除しますか？',
			'caderneta.excluirAscensaoCorpo' => 'この登攀記録はログブックから完全に削除されます。',
			'caderneta.estiloEsportivoLabel' => '登攀スタイル',
			'caderneta.tentativasPegasLabel' => 'トライ数',
			'caderneta.dataAscensaoLabel' => '登攀日',
			'caderneta.notasPrivadasLabel' => '非公開メモ（核心・ムーブ）',
			'caderneta.notasPrivadasHint' => '例：3本目ボルトの核心は左ヒールフック、長めのヌンチャク持参...',
			'caderneta.cadenaSalvaToast' => '完登をログブックに保存しました！',
			'caderneta.tentativaSalvaToast' => 'トライをログブックに保存しました！',
			'caderneta.contribuicaoPublica' => 'コミュニティへの貢献',
			'caderneta.percepcaoGrau' => 'このラインの体感グレード：',
			'caderneta.betaOpcionalLabel' => 'コミュニティベータ（任意）',
			'caderneta.betaOpcionalHint' => '例：3本目はロングドロー推奨。核心は左から抜けると安定。',
			'caderneta.conecteParaContribuir' => 'プロフィールタブでログインすると、体感グレード投票や公開ベータをコミュニティガイドに共有できます。',
			'caderneta.editarModalTitulo' => '登攀記録を編集',
			'caderneta.registrarModalTitulo' => '登攀を記録',
			'caderneta.salvarEContribuir' => '完登を保存して共有',
			'caderneta.salvarNaCaderneta' => 'ログブックに保存',
			'caderneta.encadenadaEm' => ({required Object data, required Object estilo}) => '${data}に完登（${estilo}）',
			'caderneta.tentativaEm' => ({required Object data}) => '${data}にトライ',
			'caderneta.novaAscensaoBtn' => '新規登攀・トライを記録',
			'caderneta.registrarCadenaBtn' => '完登・トライを記録',
			'caderneta.verNaCaderneta' => 'ログブックで見る',
			'caderneta.votoGrauSomenteCadena' => '体感グレードに投票するには、完登（オンサイト・フラッシュ・レッドポイント）を記録してください。',
			'clima.seco' => '乾燥',
			'clima.possivelmenteUmido' => '湿っている可能性あり',
			'clima.rochaSecaSemChuva' => 'おおむね乾燥 · 直近4日間付近で降雨なし',
			'clima.chuvaProximaHoje' => ({required Object data}) => '本日付近で降雨（${data}）',
			'clima.notaJanelaQuatroDias' => '周辺で降雨があるたびにリセットされる安全側の4日間基準です。必ず現地で岩の状態を確認してください。',
			'clima.notaEstimativaSatelite' => '雨量計とレーダーに基づく推定です。局所的な染み出しは異なる場合があります。',
			'clima.semMedicao' => '観測データなし',
			'clima.notaSemMedicao' => 'この岩場では雨量計やレーダーによる降雨観測がありません。現地で岩の状態を確認してください。',
			'clima.historicoTitulo' => '過去14日間の観測降水量',
			'clima.historicoTotal' => ({required Object medidos, required Object dias, required Object mm}) => '観測${medidos}/${dias}日間で合計 ${mm} mm',
			'clima.historicoMaiorDia' => ({required Object mm, required Object data}) => '最大降雨日：${mm} mm（${data}）',
			'clima.historicoFonte' => ({required Object estacao, required Object km}) => 'CEMADEN雨量計 • ${estacao} • ${km} km',
			'clima.historicoSemPluviometro' => '近くに雨量計がないため、この岩場の降雨履歴は利用できません',
			'clima.historicoEmFormacao' => ({required Object data}) => '${data}より履歴を蓄積中',
			'clima.historicoAindaIndisponivel' => 'この岩場の観測降水量履歴はまだ利用できません。',
			'clima.historicoAtualizadoEm' => ({required Object data}) => '${data}更新',
			'clima.historicoDiaSemMedicao' => '斜線の日：観測データなし',
			'clima.chuva24h' => ({required Object mm}) => '直近24時間：${mm} mm',
			'clima.historicoResumoCompacto' => ({required Object mm}) => '14日間の観測降水量 ${mm} mm',
			'clima.chuvaFraca' => '弱い雨',
			'clima.chuvaModerada' => '並の雨',
			'clima.chuvaForte' => '強い雨',
			'clima.tempestadeSevera' => '激しい嵐',
			'clima.focoIsolado' => '単独の熱源反応',
			'clima.focoQueimada' => '野焼き・火災熱源',
			'clima.incendioAtivo' => '発生中の山火事',
			'clima.incendioSevero' => '大規模な山火事',
			'clima.contagemDias' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(n, one: '1日', other: '${n}日', ), 
			'clima.chuvaProximaDias' => ({required num n, required Object data}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(n, one: '1日前に付近で降雨（${data}）', other: '${n}日前に付近で降雨（${data}）', ), 
			'compartilhamento.confiraPico' => ({required Object pico, required Object loc, required Object url}) => 'Arestaで${pico}${loc}のトポをチェック：\n${url}',
			'compartilhamento.confiraGrupo' => ({required Object pico, required Object grupo, required Object url}) => 'Arestaで${pico}の${grupo}をチェック：\n${url}',
			'compartilhamento.confiraSetor' => ({required Object pico, required Object setor, required Object url}) => 'Arestaで${pico}の${setor}をチェック：\n${url}',
			'compartilhamento.confiraEscalada' => ({required Object pico, required Object via, required Object grau, required Object setor, required Object url}) => 'Arestaで${pico}の${via}${grau}${setor}をチェック：\n${url}',
			'compartilhamento.modalTitulo' => 'シェア',
			'compartilhamento.modalSubtitulo' => 'ストーリーズ用ビジュアルカードかクリック可能なリンクを選択',
			'compartilhamento.btnImagemStories' => '画像をシェア（ストーリーズ）',
			'compartilhamento.btnLinkRapido' => 'リンクをシェア（WhatsApp）',
			'compartilhamento.linkCopiadoParaStoriesToast' => 'リンクをコピーしました！必要ならストーリーズのリンクスタンプに貼り付けてください。',
			'compartilhamento.acaoToastCaderneta' => 'シェア',
			'compartilhamento.seloAscensaoTooltip' => '完登をシェア',
			'compartilhamento.cardTipoPico' => 'クライミング岩場',
			'compartilhamento.cardTipoGrupo' => 'セクターグループ',
			'compartilhamento.cardTipoSetor' => 'クライミングセクター',
			'compartilhamento.cardFaixaGraus' => ({required Object faixa}) => 'グレード ${faixa}',
			'compartilhamento.cardContagemSetores' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(n, one: '1セクター', other: '${n}セクター', ), 
			'compartilhamento.cardContagemEscaladas' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(n, one: 'クライミング 1本', other: 'クライミング ${n}本', ), 
			'comum.seletorIdiomaTitulo' => 'アプリの言語',
			'comum.seletorIdiomaSubtitulo' => 'Aresta Climbの全画面で表示する言語を選択します。',
			'comum.seletorIdiomaTooltip' => 'アプリの言語を切り替え',
			'comum.voltar' => '戻る',
			'comum.segureParaInicio' => '長押しでホームへ戻る',
			'comum.fechar' => '閉じる',
			'comum.cancelar' => 'キャンセル',
			'comum.cancelarCaixaAlta' => 'キャンセル',
			'comum.salvar' => '保存',
			'comum.salvarAlteracoes' => '変更を保存',
			'comum.excluir' => '削除',
			'comum.excluirCaixaAlta' => '削除',
			'comum.entendi' => '了解',
			'comum.tentarNovamente' => '再試行',
			'comum.desfazer' => '元に戻す',
			'comum.limpar' => 'クリア',
			'comum.aplicar' => '適用',
			'comum.semNome' => '名称未設定',
			'comum.semNomeCaixaAlta' => '名称未設定',
			'comum.localDesconhecido' => '場所不明',
			'comum.pico' => '岩場',
			'comum.setor' => 'セクター',
			'comum.grupo' => 'エリア',
			'comum.offline' => 'オフライン',
			'comum.salvoOffline' => 'オフライン保存済み',
			'comum.salvoOfflineCaixaAlta' => 'オフライン保存済み',
			'comum.catalogo' => 'カタログ',
			'comum.abrindo' => ({required Object titulo}) => '${titulo}を開いています...',
			'comum.baixando' => ({required Object nome}) => '${nome}をダウンロード中...',
			'comum.baixadoSucesso' => ({required Object nome}) => '${nome}をダウンロードしました',
			'comum.salvoOfflineToast' => ({required Object nome}) => '${nome}をオフライン保存しました！',
			'comum.falhaBaixar' => ({required Object nome}) => '${nome}のダウンロードに失敗しました',
			'comum.semConexao' => 'インターネットに接続されていません。',
			'comum.erroAbrirLink' => 'リンクを開けませんでした。',
			'comum.linkCopiado' => 'リンクをコピーしました！',
			'comum.abrirLink' => 'リンクを開く',
			'comum.acessar' => '開く ',
			'comum.verificandoAtualizacoes' => '更新を確認中...',
			'comum.erroVerificarAtualizacoes' => '更新の確認中にエラーが発生しました。しばらくしてから再試行してください。',
			'comum.concluidoComFalhas' => ({required Object falhas}) => '一部のエラーありで完了：${falhas}',
			'comum.catalogoAtualizadoSucesso' => 'カタログを更新しました！',
			'comum.catalogoJaAtualizado' => 'カタログはすでに最新です。',
			'comum.nenhumCroquiPrecisavaAtualizar' => '更新が必要なトポはありませんでした。',
			'comum.croquisAtualizados' => 'トポが更新されました！',
			'comum.sincronizandoServing' => 'servingと同期中...',
			'comum.semConexaoServing' => 'servingに接続できません。',
			'comum.erroSincronizarServing' => 'servingとの同期中にエラーが発生しました。しばらくしてから再試行してください。',
			'comum.sincronizadoComFalhas' => ({required Object falhas}) => '同期完了（一部エラー）：${falhas}',
			'comum.catalogoAtualizadoServing' => 'servingからカタログを更新しました！',
			'comum.catalogoJaRecenteServing' => 'カタログはすでにservingの最新バージョンです。',
			'comum.versaoDesatualizadaToast' => 'お使いのArestaのバージョンが古くなっています。トポのダウンロードを続けるにはアップデートしてください。',
			'comum.guiaAtualizadoToast' => ({required Object nome}) => '${nome}のガイドが更新されました！',
			'comum.erroSincronizarDadosToast' => 'データの同期中にエラーが発生しました。しばらくしてから再試行してください。',
			'comum.croquisBaixadosAtualizadosToast' => 'ダウンロード済みのトポが更新されました！',
			'comum.atualizadoAgora' => 'たった今更新',
			'comum.enviarFeedbackTooltip' => 'フィードバック・バグ報告を送信',
			'comum.feedbackIndisponivelDev' => 'この開発環境ではフィードバック送信を利用できません。',
			'comum.sincronizarServingTooltip' => 'servingと同期',
			'comum.buscarPicosHint' => '登る岩場を検索...',
			'comum.mapaGeral' => '全体マップ',
			'comum.fecharCaixaAlta' => '閉じる',
			'comum.notifBaixandoPct' => ({required Object pct}) => 'ダウンロード中... ${pct}%',
			'comum.notifCroquiSalvoOffline' => '✓ トポをオフライン用に保存しました。',
			'comum.notifFalhaBaixarCroqui' => 'トポのダウンロードに失敗しました。通信状況をご確認ください。',
			'comum.aplicarResultados' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(n, one: '適用（1件）', other: '適用（${n}件）', ), 
			'comum.atualizadoHaAnos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(n, one: '1年前に更新', other: '${n}年前に更新', ), 
			'comum.atualizadoHaMeses' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(n, one: '1か月前に更新', other: '${n}か月前に更新', ), 
			'comum.atualizadoHaDias' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(n, one: '1日前に更新', other: '${n}日前に更新', ), 
			'comum.atualizadoHaHoras' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(n, one: '1時間前に更新', other: '${n}時間前に更新', ), 
			'comum.atualizadoHaMinutos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(n, one: '1分前に更新', other: '${n}分前に更新', ), 
			'comunidade.sobreTimeTitulo' => 'チームについて',
			'comunidade.sobreTimeSub' => 'Arestaプロジェクトの開発者と協力者をご紹介します。',
			'comunidade.whatsappTitulo' => 'WhatsAppグループ',
			'comunidade.whatsappSub' => '質問やアイデア共有、Arestaの最新お知らせの受け取りにご参加ください。',
			'comunidade.instagramTitulo' => '公式Instagram',
			'comunidade.instagramSub' => '新しい岩場トポの公開、アップデート、開発の裏側をお届けします。',
			'comunidade.linkedinTitulo' => '公式LinkedIn',
			'comunidade.linkedinSub' => 'プロジェクトの最新ニュースや歩み、公式発表をフォローできます。',
			'comunidade.githubTitulo' => 'Aresta GitHub',
			'comunidade.githubSub' => 'オープンソースのGitHubリポジトリ一覧を見る。',
			'comunidade.termosTitulo' => '利用規約とプライバシー',
			'comunidade.termosSub' => 'クライミングにおける自己責任とオフライン重視のプライバシー方針。',
			'comunidade.rodapeVersao' => ({required Object versao}) => 'Aresta Climb v${versao} • オープンベータ',
			'comunidade.iniciativaLivre' => '自由な外岩クライミングを支える独立プロジェクト。',
			'comunidade.termosModalHeader' => '利用規約とプライバシー',
			'comunidade.politicaModalHeader' => 'プライバシーポリシー',
			'comunidade.timeConhecaSubtitulo' => 'Arestaの運営メンバー',
			'comunidade.timeToqueFotoLinhaTempo' => 'メンバーをタップするとプロジェクトでの担当と活動期間が見られます',
			'comunidade.timePeriodoAtividade' => ({required Object inicio, required Object fim}) => '参加期間：${inicio} 〜 ${fim}',
			'comunidade.timePeriodoAtePresente' => ({required Object inicio}) => '参加期間：${inicio} 〜 現在',
			'comunidade.timePresente' => '現在',
			'comunidade.timeFecharLinhaTempo' => '詳細を閉じる',
			'comunidade.timeAreaCodigo' => '開発',
			'comunidade.timeAreaDesign' => 'デザイン',
			'comunidade.timeAreaMarketing' => 'マーケティング',
			'comunidade.timeAreaGrowth' => 'グロース',
			'comunidade.timeOutrosContribuidoresTitulo' => 'その他の貢献者',
			'comunidade.timeOutrosContribuidoresSubtitulo' => 'Arestaの構築の初期段階に貢献したメンバーです。',
			'comunidade.timeMantenedoresTitulo' => 'トポ管理者・制作者',
			'comunidade.timeMantenedoresSubtitulo' => 'Arestaに掲載された岩場の調査・開拓・整備を担う開拓者、トポ制作者、地域クライミング協会の皆様です。',
			'comunidade.timeMantenedoresReivindicar' => 'トポ制作者の方ですか？公式レビュー権限の申請方法を見る',
			'comunidade.timeMantenedoresVerTodos' => ({required Object n}) => '全${n}件のトポを見る',
			'comunidade.timeMantenedoresMostrarMenos' => '表示を減らす',
			'comunidade.timeResumos.eduardo' => 'Arestaアプリの体験を構築。インタラクティブな3D/2D地球儀とオフライン探索マップ、岩場・セクター・トポのナビゲーション、クライマープロフィールとログブック、コミュニティの安全アラート、多言語対応、気象・火災レイヤーなどを開発しました。',
			'comunidade.timeResumos.evandro' => 'Arestaのマーケティング・広報・グロースを主導。InstagramとLinkedInの運用、arestaclimb.comのランディングページ制作、プロダクト方針とクライマー像の整理、ユーザータイプと将来展望に関するAresta Intelligenceレポートの執筆を担当しました。',
			'comunidade.timeResumos.lorena' => 'ArestaのビジュアルアイデンティティとUIデザインを形成。カラーパレットの策定、現在のアプリデザインを確立したプロトタイプ制作、ユーザビリティ改善のための第2次プロトタイピング主導、アプリ全体への継続的なデザイン提案を行いました。',
			'comunidade.timeResumos.renato' => 'Arestaエコシステムの技術基盤をエンドツーエンドで設計。オフラインファースト同期エンジン、データ契約とAPI、バックエンドサービス、デスクトップ・Web版トポエディター、クライミングカタログとCIの自動化パイプラインを構築しました。',
			'configuracoes.titulo' => '設定',
			'configuracoes.idiomaTitulo' => '言語',
			'configuracoes.idiomaSubtitulo' => 'アプリ全体の表示言語を即座に切り替えます。',
			'configuracoes.aparenciaTitulo' => '外観',
			'configuracoes.aparenciaSub' => 'アプリのテーマをカスタマイズします。',
			'configuracoes.escolherTemaManual' => 'テーマを手動で選択',
			'configuracoes.temaEscuro' => 'ダーク',
			'configuracoes.perfilCadernetaTitulo' => 'プロフィールとログブック',
			'configuracoes.perfilCadernetaSub' => '端末内のデータを消去せずに、プロフィールやルート上の完登記録の表示／非表示を切り替えます。',
			'configuracoes.exibirPerfilSwitch' => '画面にプロフィールとログブックを表示',
			'configuracoes.exploracaoClimaBetaTitulo' => '3Dマップと気象（実験機能）',
			'configuracoes.exploracaoClimaBetaSub' => '「探す」タブの従来マップを雨雲・火災レーダー付き実験版3D/2Dマップに置き換え、岩場画面に岩の濡れ具合表示を有効にします。',
			'configuracoes.exploracaoClimaBetaSwitch' => '新しい「探す」画面と濡れ具合表示を有効化',
			'configuracoes.conectarEditorTitulo' => 'エディタに接続',
			'configuracoes.conectarEditorInstrucao' => 'デスクトップエディタで生成された8文字のコードを入力するか、QRコードをスキャンしてください。',
			'configuracoes.conectarEditorHint' => '例：k9x2-p83a または完全なURL',
			'configuracoes.escanearQrBtn' => 'QRコードをスキャン',
			'configuracoes.comoFuncionaEditor' => 'デスクトップエディタの使い方を見る',
			'configuracoes.conectarBtn' => '接続',
			'configuracoes.modoExperimentalTitulo' => '実験 / プレビューモード',
			'configuracoes.modoExperimentalSub' => 'デスクトップエディタとリアルタイム同期されたトポを表示中です。',
			'configuracoes.voltarModoOficialBtn' => '公式モードに戻る',
			'configuracoes.modoOficialTitulo' => '公式モード',
			'configuracoes.modoOficialSub' => 'Aresta Climbの公式カタログに接続中です。デスクトップエディタと連携して新しいトポをリアルタイムでテストできます。',
			'configuracoes.conectarEditorPreviaBtn' => 'エディタ / プレビューに接続',
			'configuracoes.comoFazerSaibaMais' => '手順を詳しく見る',
			'configuracoes.voltandoOficialToast' => '公式カタログに戻っています...',
			'configuracoes.reativandoExpToast' => 'ローカルの実験データを再有効化しています...',
			'configuracoes.reativarExpBtn' => '実験モードを再有効化',
			'configuracoes.apagarTudoTitulo' => 'すべて消去しますか？',
			'configuracoes.apagarTudoCorpo' => '実験用インデックスおよびプレビューモードでダウンロードしたすべての岩場データが完全に消去されます。続行しますか？',
			'configuracoes.apagarTudoBtn' => 'すべて消去',
			'configuracoes.ambienteExpLimpoToast' => '実験環境をクリアしました。',
			'configuracoes.limparExpBtn' => '実験データをクリア',
			'configuracoes.conectadoEditorToast' => 'エディタリポジトリに接続しました！',
			'configuracoes.erroIndiceStatus' => ({required Object status}) => 'エラー：インデックスにアクセスできませんでした（ステータス ${status}）',
			'configuracoes.erroConexaoUrl' => '接続エラー：URLをご確認ください',
			'configuracoes.testarObsolescenciaBtn' => '旧バージョン警告をテスト',
			'configuracoes.testarBloqueioBtn' => '強制アップデート画面をテスト',
			'explorar.viagemSheetTitulo' => '移動時間の目安',
			'explorar.viagemSheetTempoMedioRotulo' => '平均所要時間（通常時）',
			'explorar.viagemSheetDistanciaEstradaRotulo' => '道路距離',
			'explorar.viagemSheetNotaExplicativa' => '現在地からOpenStreetMapの道路網と制限速度をもとにオフラインで算出しています。リアルタイムの渋滞は考慮されないため、混雑時はさらに時間がかかる場合があります。',
			'explorar.viagemSheetVerTransitoMapsBtn' => 'Google Mapsで渋滞を確認',
			'explorar.viagemSheetFecharBtn' => '了解',
			'explorar.buscaHint' => '岩場・地名・ルートを検索...',
			'explorar.trocarServing' => 'servingを切り替え',
			'explorar.ateKm' => ({required Object km}) => '${km} km以内',
			'explorar.viasBrasileiro' => 'ルート（ブラジルグレード）',
			'explorar.boulderEscalaV' => 'ボルダー（Vグレード）',
			'explorar.filtrosOrdenacao' => '絞り込み・並び替え',
			'explorar.ordenacaoSecao' => '並び替え',
			'explorar.maisProximos' => '近い順',
			'explorar.alfabeticoAZ' => '名前順（A-Z）',
			'explorar.maisEscaladas' => 'ルート・課題数が多い順',
			'explorar.modalidadesSecao' => '種目・スタイル',
			'explorar.dificuldadeSecao' => 'グレード範囲',
			'explorar.alcanceSecao' => '距離・利用可能状況',
			'explorar.salvosOffline' => 'オフライン保存済み',
			'explorar.verNPicos' => ({required Object total}) => '${total}件の岩場を表示',
			'explorar.modoMapa' => 'マップ',
			'explorar.modoDividir' => '分割',
			'explorar.modoLista' => 'リスト',
			'explorar.contagemPicos' => ({required Object n}) => '岩場 ${n}件',
			'explorar.verNoMapa' => 'マップで見る',
			'explorar.nenhumPicoEncontrado' => '岩場が見つかりませんでした。',
			'explorar.setorPrincipal' => 'メインセクター',
			'explorar.acimaDoMar' => ({required Object metros}) => '標高 ${metros} m',
			'explorar.botaoClimaMapa' => '雨雲・火災',
			'explorar.avisoClimaTitulo' => 'ご利用上の注意',
			'explorar.avisoClimaCorpo' => 'Arestaは、レーダー・雨量計・火災熱源の3つの観測ソース（RainViewer、CEMADEN、INPE BDQueimadas）と、NASAの3つの公開ミッションデータ（FIRMS VIIRS/MODIS、SRTM 30m、Blue Marble）を組み合わせて10分ごとに更新しています。現在も独立観測所との精度検証を進めている段階です。絶対的な真実ではなく、あくまで参考情報としてご活用ください。',
			'explorar.avisoClimaConfirmar' => 'OK、マップに表示',
			'explorar.botaoVerEstatisticasClima' => 'データソースを見る',
			'explorar.climaAtualizadoAgora' => 'たった今更新',
			'explorar.climaAtualizadoHaMin' => ({required Object min}) => '${min}分前に更新',
			'explorar.climaDadosAntigosHaMin' => ({required Object min}) => 'データが古い可能性があります（${min}分前）',
			'explorar.climaRadarIndisponivelDesde' => ({required Object hora}) => '${hora}からレーダーを利用できません',
			'feedback.perguntaTipo' => 'どのようなフィードバックですか？',
			'feedback.sobreCroqui' => 'トポについて',
			'feedback.sobreApp' => 'アプリについて',
			'feedback.hintDescricao' => '問題点や提案をご記入ください...',
			'feedback.avisoPublico' => '公開フィードバックです。個人情報は公開されません。',
			'feedback.enviarBtn' => '送信',
			'feedback.navegar' => '操作',
			'feedback.desenhar' => '描画',
			'feedback.recebidoObrigado' => 'フィードバックを受け取りました！アプリ改善へのご協力ありがとうございます。',
			'feedback.indisponivelSemAtestacao' => 'このカスタムAndroid環境では自動検証を利用できません。コミュニティチャンネル（WhatsAppまたはGitHub）よりご報告ください！',
			'home.configuracoesTooltip' => '設定',
			'home.sincronizarTooltip' => 'カタログとトポを同期',
			'home.boasVindas' => 'ようこそ！',
			'home.boraPraPedra' => '岩場へ行こう！',
			'home.descricaoHeroi' => '外岩クライミングをもっと快適に。地域の岩場・セクター・ルート・ボルダーを探索し、トポを保存して完全オフラインで使えます。',
			'home.buscaHint' => '岩場・セクター・ルートを検索...',
			'home.erroAbrirSalvo' => '保存済みのトポを開けませんでした。もう一度同期をお試しください。',
			'home.croquiNaoSalvoOffline' => 'このトポはまだオフライン保存されていません。インターネットに接続して開いてください。',
			'home.maisProximosTitulo' => '近くの岩場',
			'home.permitaLocalizacao' => '位置情報へのアクセスを許可すると、近くの岩場が表示されます。',
			'home.permitirLocalizacaoBtn' => '位置情報を許可',
			'home.aguardandoGps' => 'GPS信号を待っています...',
			'home.nenhumPicoLocalizado' => '位置情報のある岩場が見つかりませんでした。',
			'home.verMais' => 'もっと見る',
			'home.comoFunciona' => '使い方',
			'home.guiaRapidoTitulo' => 'ARESTA クイックガイド',
			'home.guiaRapidoSubtitulo' => 'アプリからそのまま岩壁へ向かうために必要なすべて。',
			'home.passo1Titulo' => '岩場を見つける',
			'home.passo1Desc' => 'カルーセルで移動時間を確認したり、地形・リアルタイムGPS・雨雲レーダー・岩の濡れ具合がわかる3D/2Dマップを探索できます。',
			'home.passo2Titulo' => 'オフライン保存',
			'home.passo2Desc' => 'オンライン時にすぐ開くのはもちろん、ガイド全体をダウンロードすれば電波のない岩壁基部でも100%オフラインで使えます。',
			'home.passo3Titulo' => 'インタラクティブトポ',
			'home.passo3Desc' => '岩壁写真のラインをタップしてグレードやボルトを確認し、岩場の危険アラート（🐝、🪨、🔩、⚠️）の閲覧や報告ができます。',
			'home.passo4Titulo' => 'ログブック＆コミュニティ',
			'home.passo4Desc' => '完登を記録し、体感グレードに投票できます。コミュニティのベータ動画やメモはネタバレ防止のためデフォルトで折りたたまれ、見たいときだけ開けます。',
			'home.passo5Titulo' => 'ホームへのショートカット',
			'home.passo5Desc' => '戻るボタンをタップすると1つ前の階層に戻り、長押しするとホームへ一気に戻れます。',
			'home.passo6Titulo' => 'シェア',
			'home.passo6Desc' => 'ルート・セクター・岩場のリンクをパートナーに共有し、アプリやブラウザですぐ開いてもらえます。',
			'home.conservacaoTitulo' => '環境保全とアクセス',
			'home.conservacaoCorpo' => '岩場へのアクセス維持は、自然への配慮・マナー・地域コミュニティとの協調にかかっています。各岩場には独自のルールや管理者、歴史があります。責任あるクライミングで大切な岩場を守りましょう。',
			'home.buscaTodos' => 'すべて',
			'home.buscaPicos' => '岩場',
			'home.buscaSetores' => 'セクター',
			'home.buscaDica' => 'ヒント：岩場・セクター・ルート・グレード（例：7a、V4）で検索できます',
			'home.buscaNenhumResultado' => '該当する結果がありません。',
			'home.buscaFiltroPrefixo' => ({required Object filtro}) => 'フィルター：${filtro}',
			'home.salvosOfflineTitulo' => ({required Object n}) => 'オフライン保存済み（${n}）',
			'home.verTodosCroquis' => 'すべて見る',
			'legal.termosTitulo' => '利用規約',
			'legal.politicaTitulo' => 'プライバシーポリシー',
			'legal.erroTermos' => '利用規約の読み込みに失敗しました。しばらくしてから再試行してください。',
			'legal.erroPolitica' => 'プライバシーポリシーの読み込みに失敗しました。',
			'legal.bannerAtualizacao' => '🌟 法的文書を更新しました。内容をご確認のうえ、同意を確定してください。',
			'legal.dataAtualizacao' => ({required Object data}) => '更新日：${data}',
			'legal.aceitoEm' => ({required Object data, required Object hora}) => '${data} ${hora}に同意済み',
			'legal.concordoCheckbox' => '利用規約およびプライバシーポリシーを読み、同意します。',
			'legal.aceitarContinuar' => '規約に同意して続ける',
			'legal.selecionarIdiomaTooltip' => '言語を変更',
			'meus_croquis.croquisTitulo' => 'マイトポ',
			'meus_croquis.croquisSubtitulo' => 'オフラインストレージ',
			'meus_croquis.croquisVazio' => 'オフライン保存されたトポはまだありません。',
			'meus_croquis.croquisAbrirOffline' => 'オフラインで開く',
			'meus_croquis.croquisErroAbrir' => 'オフラインガイドを開けませんでした。',
			'meus_croquis.croquisExcluirTitulo' => '削除しますか？',
			'meus_croquis.croquisExcluirPergunta' => ({required Object nome}) => '${nome}のオフラインガイドを削除しますか？',
			'meus_croquis.croquisExcluidoToast' => 'ガイドを削除しました。',
			'meus_croquis.croquisErroExcluirToast' => 'ガイドの削除中にエラーが発生しました。',
			'meus_croquis.croquisGuiaRemovidoToast' => 'オフラインストレージからガイドを削除しました。',
			'meus_croquis.offlineSalvarComTamanho' => ({required Object tamanho}) => 'オフライン保存（${tamanho}）',
			'meus_croquis.offlineSalvarSemTamanho' => 'オフライン保存',
			'meus_croquis.offlineModoOnlineTitulo' => 'オンラインモード',
			'meus_croquis.offlineModoOnlineDesc' => '現在オンラインで閲覧中です。電波のない岩場でも使えるよう、ガイド全体をダウンロードしておきましょう。',
			'meus_croquis.offlineBaixandoPct' => ({required Object pct}) => 'ダウンロード中（${pct}%）...',
			'meus_croquis.offlineSalvarParaPedraTitulo' => '岩場用に保存しますか？',
			'meus_croquis.offlineSalvarParaPedraCorpo' => ({required Object nome}) => '岩場では電波が届かないことがよくあります。${nome}のトポやグレードをオフラインで見るには、先にガイドを保存しておきましょう。',
			'meus_croquis.offlineSairSemSalvar' => '保存せずに戻る',
			'meus_croquis.offlineSemConexaoTitulo' => 'オフライン状態です',
			'meus_croquis.offlineSemConexaoCorpo' => ({required Object nome}) => 'このコンテンツは${nome}のトポに含まれており、まだ端末にオフライン保存されていません。インターネットに接続してから再度お試しください。',
			'meus_croquis.offlineAindaSemConexao' => 'まだインターネットに接続されていません。通信環境を確認して再試行してください。',
			'meus_croquis.offlineTentandoConectar' => '再接続中...',
			'meus_croquis.croquisExplorarBtn' => 'トポを探す',
			'meus_croquis.resumoArmazenamentoComTamanho' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(qtd, other: '${qtd}件のトポを保存済み • 端末内 ${tamanho}', ), 
			'meus_croquis.resumoArmazenamentoSemTamanho' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(qtd, other: '端末内に${qtd}件のトポを保存済み', ), 
			'meus_croquis.ordenarRecentes' => '最近開いた順',
			'meus_croquis.ordenarMaiorTamanho' => 'サイズ順',
			'meus_croquis.ordenarAlfabetica' => '名前順',
			'meus_croquis.selecionarBtn' => '選択',
			'meus_croquis.cancelarSelecaoBtn' => 'キャンセル',
			'meus_croquis.selecionarTodosBtn' => 'すべて選択',
			'meus_croquis.desmarcarTodosBtn' => '選択解除',
			'meus_croquis.selecionadosContagem' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(qtd, zero: 'トポ未選択', other: '${qtd}件を選択中', ), 
			'meus_croquis.excluirLoteComTamanhoBtn' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(qtd, other: '${qtd}件のトポを削除（${tamanho}を解放）', ), 
			'meus_croquis.excluirLoteSemTamanhoBtn' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(qtd, other: '${qtd}件のトポを削除', ), 
			'meus_croquis.excluirLoteDialogoTitulo' => '保存済みトポを削除しますか？',
			'meus_croquis.excluirLoteDialogoPerguntaComTamanho' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(qtd, other: '保存済みのトポ${qtd}件を削除し、端末の空き容量を${tamanho}増やしますか？', ), 
			'meus_croquis.excluirLoteDialogoPerguntaSemTamanho' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(qtd, other: '保存済みのトポ${qtd}件を端末から削除しますか？', ), 
			'meus_croquis.excluirLoteSucessoComTamanhoToast' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(qtd, other: '${qtd}件のトポを削除しました（${tamanho}を解放）。', ), 
			'meus_croquis.excluirLoteSucessoSemTamanhoToast' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(qtd, other: '${qtd}件のトポを削除しました。', ), 
			'meus_croquis.excluirLoteFalhaParcialToast' => ({required Object falhas}) => '一部のガイドを削除できませんでした（${falhas}件失敗）。',
			'meus_croquis.croquiEmDownloadBloqueado' => '更新中',
			'modalidades.esportiva' => 'スポーツ',
			'modalidades.esportivas' => 'スポーツ',
			'modalidades.esportivasMinusculo' => 'スポーツ',
			'modalidades.movel' => 'トラッド',
			'modalidades.moveis' => 'トラッド',
			'modalidades.moveisMinusculo' => 'トラッド',
			'modalidades.movelTrad' => 'トラッド',
			'modalidades.boulder' => 'ボルダー',
			'modalidades.boulders' => 'ボルダー',
			'modalidades.bouldersMinusculo' => 'ボルダー',
			'modalidades.multienfiada' => 'マルチピッチ',
			'modalidades.multienfiadas' => 'マルチピッチ',
			'modalidades.multiplasEnfiadasMinusculo' => 'マルチピッチ',
			'modalidades.paredao' => 'ビッグウォール / マルチピッチ',
			'modalidades.highline' => 'ハイライン',
			'modalidades.highlines' => 'ハイライン',
			'modalidades.highlinesMinusculo' => 'ハイライン',
			'modalidades.mista' => 'ミックス',
			'modalidades.outro' => 'その他',
			'modalidades.outras' => 'その他',
			'modalidades.via' => 'ルート',
			'modalidades.vias' => 'ルート',
			'modalidades.viasMinusculo' => 'ルート',
			'modalidades.escaladaMinusculo' => 'クライミング',
			'modalidades.escaladasMinusculo' => 'クライミング',
			'modalidades.setorMinusculo' => 'セクター',
			'modalidades.setoresMinusculo' => 'セクター',
			'modalidades.setoresCaixaAlta' => 'セクター',
			'modalidades.deTotal' => ({required Object plural, required Object qtd, required Object total}) => '${plural} ${qtd}/${total}',
			'modalidades.estiloAVista' => 'オンサイト',
			'modalidades.estiloFlash' => 'フラッシュ',
			'modalidades.estiloTrabalhado' => 'レッドポイント',
			'modalidades.estiloTentativa' => 'トライ',
			'modalidades.estiloGuiado' => 'リード',
			'modalidades.estiloTopRope' => 'トップロープ',
			'modalidades.estiloSolo' => 'ソロ',
			'modalidades.estiloTentativaSingular' => 'トライ',
			'modalidades.estiloTentativaPlural' => 'トライ',
			'modalidades.esportivaMinusculo' => 'スポーツルート',
			'modalidades.movelMinusculo' => 'トラッドルート',
			'modalidades.boulderMinusculo' => 'ボルダー',
			'modalidades.multienfiadaMinusculo' => 'マルチピッチ',
			'modalidades.multienfiadasMinusculo' => 'マルチピッチ',
			'modalidades.highlineMinusculo' => 'ハイライン',
			'navegacao.inicio' => 'ホーム',
			'navegacao.explorar' => '探す',
			'navegacao.meusCroquis' => 'トポ',
			'navegacao.perfil' => 'プロフィール',
			'navegacao.inicioCurto' => 'ホーム',
			'navegacao.gps' => 'GPS',
			'navegacao.mapaGlobalTitulo' => 'グローバルマップ',
			'navegacao.qrTituloPagina' => 'QRコードをスキャン',
			'navegacao.qrAponteCamera' => 'リポジトリのQRコードに\nカメラを向けてください',
			'navegacao.gpsDesligadoUltimaConhecida' => 'GPSがオフのため、最後に取得した現在地に移動します。',
			'navegacao.gpsAtiveAparelho' => '現在地に移動するには端末のGPSをオンにしてください。',
			'navegacao.gpsPermissaoNegada' => '位置情報の権限が拒否されました。',
			'navegacao.gpsSinalIndisponivel' => '現在GPS信号を取得できません。',
			'perfil.escaladorPadrao' => 'クライマー',
			_ => null,
		} ?? switch (path) {
			'perfil.editarBtn' => 'プロフィールを編集',
			'perfil.metricaCadenas' => '完登',
			'perfil.metricaTentativas' => 'トライ',
			'perfil.metricaPicos' => '岩場',
			'perfil.metricaVias' => 'ルート',
			'perfil.entrarConta' => 'ログイン',
			'perfil.minhaCaderneta' => 'マイログブック',
			'perfil.meusCroquisOffline' => 'オフラインのマイトポ',
			'perfil.dadosPrivacidade' => 'データとプライバシー',
			'perfil.sair' => 'ログアウト',
			'perfil.excluirConta' => 'アカウントを削除',
			'perfil.idCopiadoToast' => '公開IDをコピーしました！',
			'perfil.semConexaoExcluir' => 'インターネットに接続されていません。アカウントを削除するにはオンラインにしてください。',
			'perfil.erroExcluirConta' => '現在アカウントを削除できませんでした。',
			'perfil.dialogEditarTitulo' => 'プロフィールを編集',
			'perfil.alterarFoto' => 'プロフィール写真を変更',
			'perfil.tirarFoto' => '写真を撮る',
			'perfil.escolherGaleria' => 'ギャラリーから選ぶ',
			'perfil.ajustarFotoTitulo' => '写真を調整',
			'perfil.ajustarFotoDica' => 'ドラッグやピンチで円内に合わせてください',
			'perfil.confirmarFotoBtn' => 'この写真を使う',
			'perfil.nomeAtletaLabel' => 'クライマー名',
			'perfil.privacidadeTitulo' => 'データとプライバシー',
			'perfil.privacidadeCorpo' => 'ログブックは非公開です。グレード投票・コメント・安全アラートは公開IDのみを使い、個人情報は公開されません。',
			'perfil.idPublicoLabel' => '公開投稿者ID（NanoID）',
			'perfil.copiarIdTooltip' => '公開IDをコピー',
			'perfil.sairPergunta' => '本当にログアウトしますか？',
			'perfil.sairCorpo' => 'ログブックと登攀履歴はアカウントに安全に保存され、再ログイン時に復元されます。オフライン保存したトポはこの端末に残ります。',
			'perfil.completarTitulo' => 'プロフィールを完成させる',
			'perfil.avisoNomePublico' => 'この表示名は、あなたの投稿・コメント・投票で他のユーザーに表示されます。',
			'perfil.usarAvatarPadrao' => 'Aresta標準アバターを使用',
			'perfil.clubeAssociacaoLabel' => '所属クラブ・山岳会（任意）',
			'perfil.clubeOutroLabel' => 'クラブまたは山岳会の名称',
			'perfil.clubePesquisarHint' => 'クラブ・山岳会を絞り込む...',
			'perfil.nomeObrigatorioErro' => '公開表示名を入力してください（50文字以内）。',
			'perfil.concluirCadastroBtn' => '保存して続ける',
			'perfil.privacidadeZonaPerigo' => '危険ゾーン',
			'perfil.excluirIntroducaoTitulo' => 'アカウント削除の申請',
			'perfil.excluirIntroducaoCorpo' => 'すぐには削除されません。7日間の一時停止中に再ログインすればキャンセルできます。期限後は完全に削除され、完了メールをお送りします。',
			'perfil.excluirOQueSeraApagadoTitulo' => '7日後に削除されるもの',
			'perfil.excluirPerdaEcossistema' => 'Aresta Climb・Fixalog・Editorのアカウント、プロフィール、写真（全セッションは即ログアウト）。',
			'perfil.excluirPerdaInteracoes' => 'アプリ内の投票・コメント・アラート（30分以内に非表示）。',
			'perfil.excluirPerdaCadernetaVazia' => 'クラウドとこの端末の非公開ログブック。',
			'perfil.excluirPerdaCadernetaComDados' => ({required Object cadenas, required Object tentativas, required Object vias}) => '非公開ログブック（完登 ${cadenas} · トライ ${tentativas} · ルート ${vias}）。',
			'perfil.excluirOQuePermaneceTitulo' => '残るもの',
			'perfil.excluirPermaneceContribuicoes' => 'GitHubへの公開貢献（ODbL 1.0 / MPL 2.0）はそのまま残ります。',
			'perfil.excluirPermaneceCroquisOffline' => '端末に保存したオフライントポは残ります。',
			'perfil.excluirCheckboxCiencia' => '7日後の削除は取り消せないことを理解しました。',
			'perfil.excluirInstrucaoNome' => '確認のためプロフィール名を入力：',
			'perfil.excluirInstrucaoPalavraChave' => '確認のため下の単語を入力：',
			'perfil.excluirCampoHint' => ({required Object alvo}) => '「${alvo}」と入力',
			'perfil.excluirBtnDefinitivo' => '7日後の削除を予約',
			'perfil.excluirEmAndamento' => 'アカウント削除を予約しています...',
			'perfil.excluirAgendamentoConfirmado' => ({required Object data}) => '削除を予約しました。${data} 以降にアカウントは完全に削除されます。',
			'perfil.excluirSemContaAtiva' => '削除対象のログイン済みアカウントがありません。',
			'perfil.excluirPerfilNaoEncontrado' => 'クラウド上に公開プロフィールが見つかりませんでした。プロフィールを完了するか再試行してください。',
			'perfil.carenciaTitulo' => 'アカウント削除を予約済み',
			'perfil.carenciaSubtitulo' => ({required Object data}) => 'このアカウントは ${data} 以降に完全に削除されます。',
			'perfil.carenciaCorpo' => '7日間の猶予期間中はアプリ内の投稿が非表示となり、削除をキャンセルするかログアウトするまで利用が制限されます。削除完了時に確認メールを送信します。',
			'perfil.carenciaCancelarBtn' => '削除をキャンセルしてアプリへ戻る',
			'perfil.carenciaCancelando' => '削除をキャンセルしています...',
			'perfil.carenciaSairBtn' => 'ログアウト',
			'perfil.carenciaContaJaExcluida' => 'このアカウントはすでに完全に削除されており復元できません。ログアウトしてアカウントなしで続行してください。',
			'perfil.carenciaSessaoExpirada' => 'セッションの有効期限が切れました。一度ログアウトして再ログインし、削除をキャンセルしてください。',
			'perfil.carenciaSemConexao' => 'インターネットに接続されていません。削除をキャンセルするには接続するか、ログアウトしてください。',
			'perfil.carenciaErroTecnico' => '現在削除をキャンセルできませんでした。しばらくしてから再試行してください。',
			'perfil.secaoContaEscaladas' => 'アカウントと登攀',
			'perfil.secaoAplicativoComunidade' => 'アプリとコミュニティ',
			'perfil.conviteLoginSubtitulo' => 'クラウドでログブックを同期し、グレード投票・安全アラート・コメントに参加しましょう。',
			'pico.compartilharTooltip' => '岩場をシェア',
			'pico.excluirGuiaTooltip' => 'ガイドを削除',
			'pico.buscarBoulderTooltip' => 'ボルダーを検索',
			'pico.buscarViaTooltip' => 'ルートを検索',
			'pico.cardSetoresTitulo' => 'セクター＆クライミング',
			'pico.cardSetoresSubtitulo' => 'フィルターやインタラクティブマップでセクター・ルート・ボルダーを探索',
			'pico.cardExplorarTitulo' => '岩場ガイド・アクセス',
			'pico.cardExplorarSubtitulo' => 'アクセス方法、全体マップ、天気、現地情報。',
			'pico.cardRegrasTitulo' => 'ルールとマナー',
			'pico.cardRegrasSubtitulo' => '自然保護の指針、基本安全、クライミング倫理とマナー。',
			'pico.cardComunidadeTitulo' => 'コミュニティ',
			'pico.cardComunidadeSubtitulo' => 'SNS、WhatsAppグループ、スポンサー、地域のショップ情報。',
			'pico.cardCreditosSubtitulo' => 'トポ制作者・協力者・謝辞をご紹介します。',
			'pico.voltarMapaSetor' => 'セクターマップに戻る',
			'pico.croquiPor' => ({required Object autores}) => 'トポ制作：${autores}',
			'pico.infoLocal' => '岩場情報',
			'pico.campoNome' => '名称',
			'pico.campoEstado' => '州・地域',
			'pico.maisInfoSecao' => '詳細情報',
			'pico.mapasGerais' => '全体マップ',
			'pico.nenhumElemento' => '表示できる項目がありません。',
			'pico.buscarBoulderHint' => 'ボルダー（例：V4）やセクターを検索...',
			'pico.buscarEscaladaHint' => 'ルート（例：7a）やセクターを検索...',
			'pico.dificuldadePrefixo' => ({required Object grau}) => 'グレード：${grau}',
			'pico.ultimaAtualizacaoNaoInformada' => '最終更新：情報なし',
			'pico.ultimaAtualizacaoHoje' => ({required Object hora}) => '最終更新：今日 ${hora}',
			'pico.ultimaAtualizacaoOntem' => ({required Object hora}) => '最終更新：昨日 ${hora}',
			'pico.ultimaAtualizacaoData' => ({required Object data, required Object hora}) => '最終更新：${data} ${hora}',
			'pico.subExplorarTitulo' => '岩場ガイド・アクセス',
			'pico.subIntroSubtitulo' => '岩場の概要とイントロダクション。',
			'pico.subSobreLocal' => '岩場について',
			'pico.subSobreLocalSubtitulo' => '岩場の歴史、初期の開拓記録、地質や見どころ。',
			'pico.subComoChegar' => 'アクセス方法',
			'pico.subComoChegarSubtitulo' => 'アプローチ経路と岩壁基部までの案内。',
			'pico.subAbrirMaps' => 'Google Mapsで開く',
			'pico.subAbrirMapsSubtitulo' => '場所を確認し、岩場までのルートを検索。',
			'pico.subExtrasSubtitulo' => 'この岩場に関する補足情報。',
			'pico.subComunidadeTitulo' => 'コミュニティ',
			'pico.subInformacoes' => 'お知らせ・情報',
			'pico.subAssociacaoLocal' => '地域クライミング協会',
			'pico.subParceiros' => 'パートナー',
			'pico.subComercioLocal' => '地域のショップ・サービス',
			'pico.subApoieTitulo' => '岩場を支援する',
			'pico.subDoacaoPix' => 'Pixで寄付',
			'pico.subDoacaoPixSubtitulo' => ({required Object chave}) => 'ステンレス製ボルトや終了点の購入を支援しましょう。\nPixキー：${chave}',
			'pico.subPixCopiadoToast' => 'Pixキーをクリップボードにコピーしました！',
			'pico.subProdutos' => '岩場グッズ・用品',
			'pico.subPatrocinador' => 'スポンサーになる',
			'pico.subPatrocinadorSubtitulo' => '持続可能な外岩クライミングのパートナーとして協賛しませんか。',
			'pico.subEnviarInfo' => '情報を提供する',
			'pico.subEnviarInfoSubtitulo' => '新規ルート情報やトポの修正提案を送る。',
			'pico.regrasTitulo' => 'ルールとマナー',
			'pico.regrasVazio' => 'この岩場固有のルールはまだ登録されていません。リーブ・ノー・トレースと一般的なクライミングマナーを守って登りましょう。',
			'pico.gpsEmBreve' => 'GPS機能は近日公開予定',
			'pico.setorTituloPagina' => 'セクター＆クライミング',
			'pico.setorCompartilharTooltip' => 'セクターをシェア',
			'pico.setorCompartilharGrupoTooltip' => 'エリアをシェア',
			'pico.setorNenhumSetorDisponivel' => '利用可能なセクターがありません。',
			'pico.setorNenhumaViaDisponivel' => '利用可能なルートがありません。',
			'pico.setorNenhumBoulderDisponivel' => '利用可能なボルダーがありません。',
			'pico.setorNenhumSetorCadastrado' => 'この岩場にはまだセクターやルートが登録されていません。',
			'pico.setorNenhumSetorFiltrado' => '選択したフィルターに一致するセクターはありません。',
			'pico.setorNenhumaEscaladaFiltrada' => '選択したフィルターに一致するルート・課題はありません。',
			'pico.setorVerNoCroqui' => 'トポで見る',
			'pico.setorAbrirCroquiSemantics' => ({required Object nome}) => 'セクター「${nome}」のトポを開く',
			'pico.filtroPadrao' => '標準',
			'pico.filtroPadraoMisto' => '標準',
			'pico.filtroGrau' => 'グレード',
			'pico.filtroGrauMisto' => 'グレード',
			'pico.filtroAlfabetico' => '名前順',
			'pico.filtroLocalizacao' => 'エリア・セクター',
			'pico.filtroConquistaAutores' => '初登・開拓者',
			'pico.filtroApenasClassicas' => 'クラシックのみ (★)',
			'pico.filtroClassicas' => 'クラシック (★)',
			'pico.filtroModalidadeInativa' => '種目オフ',
			'pico.filtroTodosGrausFaixa' => ({required Object min, required Object max}) => '全グレード（${min} 〜 ${max}）',
			'pico.filtroTodosGraus' => '全グレード',
			'pico.filtroGrauUnico' => ({required Object grau}) => 'グレード：${grau}',
			'pico.filtroGrauFaixa' => ({required Object min, required Object max}) => 'グレード：${min} 〜 ${max}',
			'pico.filtroConectorA' => '〜',
			'pico.filtroFaixaGrauVias' => 'グレード範囲（ルート）',
			'pico.filtroFaixaGrauBoulders' => 'グレード範囲（ボルダー）',
			'pico.filtroFaixaGrau' => 'グレード範囲',
			'pico.filtroAddSetorOuGrupo' => 'セクターまたはエリアを追加...',
			'pico.filtroAddSetor' => 'セクターを追加...',
			'pico.filtroTodosSetoresGruposAdd' => 'すべてのセクター・エリアを追加済み',
			'pico.filtroTodosSetoresAdd' => 'すべてのセクターを追加済み',
			'pico.filtroNenhumLocalAtual' => '現在のフィルターに該当する場所がありません',
			'pico.filtroNenhumSetorAtual' => '現在のフィルターに該当するセクターがありません',
			'pico.filtroAddConquistador' => '開拓者を追加...',
			'pico.filtroTodosConquistadoresAdd' => 'すべての開拓者を追加済み',
			'pico.filtroNenhumConquistadorAtual' => '現在のフィルターに該当する開拓者がいません',
			'pico.croquiMapasInterativosContagem' => ({required Object n}) => 'インタラクティブトポ（${n}）',
			'pico.croquiAbrirMapaInterativo' => 'インタラクティブトポを開く',
			'pico.croquiTituloPagina' => 'インタラクティブトポ',
			'pico.croquiMaisInfo' => '詳細',
			'pico.croquiVerMapas' => 'マップを見る',
			'pico.croquiIrParaSetor' => 'セクターへ移動',
			'pico.croquiIrParaGrupo' => 'エリアへ移動',
			'pico.croquiCentralizarTooltip' => '画像を中央に合わせる',
			'pico.croquiPaginacaoDe' => ({required Object atual, required Object total}) => '${atual} / ${total}',
			'pico.filtroSecaoFiltros' => 'フィルター',
			'pico.filtroModalidadesTitulo' => '種目・スタイル',
			'pico.setorNenhumaEscaladaFiltrosAtuais' => '現在のフィルターに一致するルート・課題はありません。',
			'pico.filtrosAtivos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ja'))(n, one: '1件適用中', other: '${n}件適用中', ), 
			'sistema.modoExperimentalAtivo' => '実験モード有効',
			'sistema.sair' => '終了',
			'sistema.sessaoPreviaEncerradaTitulo' => 'プレビューセッション終了',
			'sistema.sessaoPreviaEncerradaCorpo' => 'デスクトップエディタとの接続が終了しました。プレビューモードは一時的なため、引き続き閲覧できるようAresta Climbの公式カタログに自動復元しました。',
			'sistema.faseBetaTitulo' => 'オープンベータ版',
			'sistema.faseBetaIntro' => 'Aresta Climbは、クライマーコミュニティと共に開発を進める独立プロジェクトです。',
			'sistema.faseBetaItem1Titulo' => 'セクターとトポを継続追加',
			'sistema.faseBetaItem1Corpo' => 'ルート、ボルダー、トポ、マップのデータベースを随時拡充・更新しています。',
			'sistema.faseBetaItem2Titulo' => '進化し続ける機能',
			'sistema.faseBetaItem2Corpo' => '高度なフィルター、ナビゲーション機能、パフォーマンス改善を順次開発中です。',
			'sistema.faseBetaItem3Titulo' => 'コミュニティ主導のものづくり',
			'sistema.faseBetaItem3Corpo' => '実際の岩場での体験やフィードバックが、細部の改善と優先順位づけに欠かせません。',
			'sistema.instagramOficial' => '公式Instagram',
			'sistema.comunidadeWhatsapp' => 'WhatsAppコミュニティ',
			'sistema.enviarSugestao' => '提案を送る',
			'sistema.rodapeVersaoBeta' => ({required Object versao}) => 'Aresta Climb v${versao}（オープンベータ）',
			'sistema.atualizeParaBaixar' => 'トポのダウンロードと同期を再開するには、Arestaをアップデートしてください。',
			'sistema.atualizacaoRecomendada' => 'アップデート推奨：新しいバージョンが利用可能です。',
			'sistema.atualizar' => 'アップデート',
			'sistema.atualizacaoNecessaria' => 'アップデートが\n必要です',
			'sistema.versaoAntigaCorpo' => 'お使いのArestaのバージョンは古く、サポートが終了しています。引き続きトポを閲覧するにはストアからアップデートしてください。',
			'sistema.atualizarAgora' => '今すぐアップデート',
			'sistema.previaFalhaConectar' => ({required Object codigo}) => 'プレビューセッション「${codigo}」に接続できませんでした。',
			'sistema.deepLinkNaoEncontrado' => ({required Object uid}) => 'コード「${uid}」に該当するルートまたはセクターが見つかりませんでした。インターネット接続を確認するか、事前に岩場をダウンロードしてください。',
			'sistema.migracaoVerificando' => 'インターネット接続を確認中...',
			'sistema.migracaoBaixando' => '新しいトポカタログをダウンロード中...',
			'sistema.migracaoErro' => 'データベースを更新できませんでした。インターネット接続をご確認ください。',
			'sistema.migracaoTitulo' => 'データベースの更新',
			'sistema.migracaoCorpo' => 'この新バージョンではトポカタログの構造が更新されているため、初回のみオンライン同期が必要です。',
			'sistema.migracaoTentarNovamente' => '再試行',
			'sistema.confirmarPreviaTitulo' => '実験モードに切り替えますか？',
			'sistema.confirmarPreviaCorpo' => ({required Object alvo}) => 'アプリを実験セッションまたはサーバー「${alvo}」に接続しようとしています。続行しますか？',
			'traducao_croqui.traduzidoPorIa' => 'AIによる翻訳',
			'traducao_croqui.traducaoDesatualizada' => '翻訳が古い可能性があります',
			'traducao_croqui.verOriginal' => '原文を見る',
			'traducao_croqui.verTraducao' => '翻訳を見る',
			'traducao_croqui.originalEm' => ({required Object idioma}) => '原文（${idioma}）',
			'traducao_croqui.seloIaComAcao' => 'AIによる翻訳 · 原文を見る',
			'traducao_croqui.seloDesatualizadaComAcao' => '翻訳が古い可能性があります · 原文を見る',
			'traducao_croqui.seloExibindoOriginalComAcao' => ({required Object idioma}) => '原文（${idioma}） · 翻訳を見る',
			'via.classica' => 'クラシック',
			'via.grauMaximo' => '最高グレード',
			'via.grauOficial' => '公式グレード',
			'via.consensoComunidade' => 'コミュニティ体感グレード',
			'via.semVotos' => '投票なし',
			'via.nAvaliacoes' => ({required Object n}) => '${n}件の評価',
			'via.distribuicaoVotos' => ({required Object n}) => '投票分布（${n}）',
			'via.grauJustoCurto' => '妥当',
			'via.grauJustoZero' => '妥当 (0)',
			'via.grauJustoComNota' => ({required Object grau}) => '妥当（${grau}）',
			'via.registreParaAvaliar' => '評価するには登攀を記録してください',
			'via.confirmamGrauPct' => ({required Object pct}) => '${pct}%がこのグレードに同意',
			'via.sugeremGrauPct' => ({required Object pct, required Object sinal}) => '${pct}%が${sinal}を提案',
			'via.linhaNumero' => ({required Object n}) => 'ライン #${n}',
			'via.verNoCroquiInterativo' => 'インタラクティブトポで見る',
			'via.compartilharTooltip' => 'ルート・課題をシェア',
			'via.reportarAlertaTooltip' => '安全アラートを報告',
			'via.alertaRegistradoToast' => '安全アラートを報告しました！',
			'via.comentarioAtualizadoToast' => 'コメントを更新しました！',
			'via.comentarioExcluidoToast' => 'コメントを削除しました。',
			'via.ancoragemPrefixo' => ({required Object tipo}) => '終了点：${tipo}',
			'via.enfiadasContagem' => ({required Object n}) => 'ピッチ（${n}）',
			'via.protecoesAbrev' => ({required Object n}) => 'ボルト ${n}本',
			'via.movelPrefixo' => ({required Object equip}) => 'トラッドギア：${equip}',
			'via.historicoConquista' => '歴史・初登情報',
			'via.conquistadores' => '初登者・開拓者',
			'via.abertura' => '開拓',
			'via.manutencao' => 'リボルト・整備',
			'via.apoieManutencaoPix' => ({required Object chave}) => '整備を支援（Pixをコピー：${chave}）',
			'via.pixManutencaoCopiadoToast' => 'Pixキーをクリップボードにコピーしました！',
			'via.videosBetasContagem' => ({required Object n}) => '動画・ベータ（${n}）',
			'via.betasComunidadeContagem' => ({required Object n}) => 'コミュニティベータ（${n}）',
			'via.editarComentarioTooltip' => 'コメントを編集',
			'via.excluirComentarioTooltip' => 'コメントを削除',
			'via.editarComentarioTitulo' => 'コメントを編集',
			'via.editarComentarioSubtitulo' => 'このルートの公開メモやベータを更新します。',
			'via.excluirComentarioTitulo' => 'コメントを削除しますか？',
			'via.excluirComentarioCorpo' => 'あなたの公開コメントはこのルートから完全に削除されます。',
			'via.projeto' => 'プロジェクト',
			'via.mediaPrefixo' => ({required Object media}) => '平均 ${media}',
			'via.artificialLivre' => ({required Object art, required Object livre}) => 'エイド ${art}（フリー ${livre}）',
			'via.artificialPuro' => ({required Object art}) => 'エイド ${art}',
			'via.guiaOficialConquistador' => '公式ガイド / 開拓者',
			'via.specExtensao' => '全長',
			'via.specParede' => '傾斜',
			'via.specExposicao' => '危険度',
			'via.specEnfiadas' => 'ピッチ数',
			'via.specComprimento' => '総距離',
			'via.specMaiorEnfiada' => '最長ピッチ',
			'via.specDuracao' => '所要時間',
			'via.specTipo' => 'タイプ',
			'via.specDistancia' => 'スパン',
			'via.specAltura' => '高さ',
			'via.specProtecoes' => 'ボルト',
			'via.secaoDescricao' => '解説',
			'via.secaoPecasMoveis' => 'トラッドギア',
			'via.secaoRackEquipamento' => 'ラック・必要ギア',
			'via.secaoDescricaoAcesso' => 'アプローチ解説',
			'via.secaoDescricaoAncoragem' => '終了点・支点の解説',
			'via.enfiadaNumero' => ({required Object n}) => '第${n}ピッチ',
			'via.betaEmOrigem' => ({required Object origem}) => '${origem}のベータ',
			'via.assistirVideoBeta' => 'ベータ動画を見る',
			'via.video' => '動画',
			'via.consensoEmFormacao' => '集計中',
			'via.minimoVotosConsenso' => ({required Object minimo, required Object atual}) => '最低${minimo}票が必要（${atual}/${minimo}）',
			_ => null,
		};
	}
}
