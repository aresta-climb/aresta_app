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
class TranslationsAr extends Translations with BaseTranslations<AppLocale, Translations> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	TranslationsAr({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.ar,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <ar>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	/// Access flat map
	@override dynamic operator[](String key) => _meta.getTranslation(key) ?? super[key];

	late final TranslationsAr _root = this; // ignore: unused_field

	@override 
	TranslationsAr $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => TranslationsAr(meta: meta ?? this.$meta);

	// Translations
	@override late final _Translations$alerta$ar alerta = _Translations$alerta$ar._(_root);
	@override late final _Translations$auth$ar auth = _Translations$auth$ar._(_root);
	@override late final _Translations$caderneta$ar caderneta = _Translations$caderneta$ar._(_root);
	@override late final _Translations$clima$ar clima = _Translations$clima$ar._(_root);
	@override late final _Translations$compartilhamento$ar compartilhamento = _Translations$compartilhamento$ar._(_root);
	@override late final _Translations$comum$ar comum = _Translations$comum$ar._(_root);
	@override late final _Translations$comunidade$ar comunidade = _Translations$comunidade$ar._(_root);
	@override late final _Translations$configuracoes$ar configuracoes = _Translations$configuracoes$ar._(_root);
	@override late final _Translations$explorar$ar explorar = _Translations$explorar$ar._(_root);
	@override late final _Translations$feedback$ar feedback = _Translations$feedback$ar._(_root);
	@override late final _Translations$home$ar home = _Translations$home$ar._(_root);
	@override late final _Translations$legal$ar legal = _Translations$legal$ar._(_root);
	@override late final _Translations$meus_croquis$ar meus_croquis = _Translations$meus_croquis$ar._(_root);
	@override late final _Translations$modalidades$ar modalidades = _Translations$modalidades$ar._(_root);
	@override late final _Translations$navegacao$ar navegacao = _Translations$navegacao$ar._(_root);
	@override late final _Translations$perfil$ar perfil = _Translations$perfil$ar._(_root);
	@override late final _Translations$pico$ar pico = _Translations$pico$ar._(_root);
	@override late final _Translations$sistema$ar sistema = _Translations$sistema$ar._(_root);
	@override late final _Translations$traducao_croqui$ar traducao_croqui = _Translations$traducao_croqui$ar._(_root);
	@override late final _Translations$via$ar via = _Translations$via$ar._(_root);
}

// Path: alerta
class _Translations$alerta$ar extends Translations$alerta$pt_BR {
	_Translations$alerta$ar._(TranslationsAr root) : this._root = root, super.internal(root);

	final TranslationsAr _root; // ignore: unused_field

	// Translations
	@override String prefixoSemantics({required Object rotulo}) => 'تنبيه: ${rotulo}';
	@override String get faunaTitulo => 'حياة برية';
	@override String get faunaDesc => 'نحل أو دبابير أو ثعابين أو طيور تعشّش أو حيوانات أخرى على المسار.';
	@override String get rochaInstavelTitulo => 'صخرة أو قبضة غير مستقرة';
	@override String get rochaInstavelDesc => 'كتلة صخرية مفككة أو شريحة مجوّفة خطرة أو قبضة على وشك الكسر.';
	@override String get protecaoPrecariaTitulo => 'نقطة تثبيت غير آمنة';
	@override String get protecaoPrecariaDesc => 'حلقة تثبيت مرتخية أو تآكل شديد أو محطة إرساء تالفة.';
	@override String get exposicaoTitulo => 'تعرض عالٍ للسقوط (E4+)';
	@override String get exposicaoDesc => 'مقطع مكشوف خطير (E4+) أو خطر السقوط على الأرض أو تباعد كبير بين نقاط التثبيت.';
	@override String get criadoPorVoce => 'أبلغتَ عنه';
	@override String get confirmadoMaisUm => 'مؤكّد (+1)';
	@override String reportadoPorEm({required Object autor, required Object data, required Object n}) => 'أبلغ عنه ${autor} في ${data} • مؤكّد ${n}×';
	@override String get entreParaConfirmar => 'سجّل الدخول إلى حسابك من تبويب الملف لتأكيد هذا التنبيه أو تحديثه.';
	@override String get aindaEstaLa => 'هل ما زال موجودًا؟';
	@override String get naoJaResolveu => 'لا، تم حلّه';
	@override String get reportadoPorVoceCheck => '✓ أبلغتَ عنه';
	@override String get confirmadoPorVoceCheck => '✓ أكّدتَه';
	@override String get simAindaEstaLa => 'نعم، ما زال موجودًا';
	@override String get editarBtn => 'تعديل التنبيه';
	@override String get excluirBtn => 'حذف التنبيه';
	@override String get resolvidoToast => 'تم تعيين التنبيه كمحلول.';
	@override String resolvidoNaViaToast({required Object nome}) => 'تم تعيين التنبيه في ${nome} كمحلول.';
	@override String get atualizadoToast => 'تم تحديث التنبيه!';
	@override String get falhaAtualizarToast => 'تعذّر تحديث هذا التنبيه.';
	@override String get excluidoToast => 'تم حذف التنبيه.';
	@override String get editarModalTitulo => 'تعديل تنبيه على المسار';
	@override String get reportarModalTitulo => 'الإبلاغ عن تنبيه على المسار';
	@override String get editarModalSub => 'حدّث فئة أو تفاصيل تنبيه السلامة هذا.';
	@override String get reportarModalSub => 'نبّه المتسلقين الآخرين حول المخاطر المباشرة على هذا الخط.';
	@override String get detalheLabel => 'ملاحظة سريعة (اختياري)';
	@override String get detalheHint => 'مثال: خلية نحل بالقرب من نقطة التثبيت الثالثة';
	@override String get enviarBtn => 'إرسال التنبيه';
	@override String get excluirModalTitulo => 'حذف التنبيه؟';
	@override String get excluirModalCorpo => 'ستتم إزالة تنبيه السلامة هذا نهائيًا من المسار.';
	@override String get resolvidoStatus => 'تم الحل';
	@override String get marcarResolvido => 'تعيين كمحلول';
	@override String ativoConfirmacoes({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(n,
		zero: 'نشط • بدون تأكيدات',
		one: 'نشط • تأكيد واحد',
		two: 'نشط • تأكيدان',
		few: 'نشط • ${n} تأكيدات',
		many: 'نشط • ${n} تأكيدًا',
		other: 'نشط • ${n} تأكيد',
	);
}

// Path: auth
class _Translations$auth$ar extends Translations$auth$pt_BR {
	_Translations$auth$ar._(TranslationsAr root) : this._root = root, super.internal(root);

	final TranslationsAr _root; // ignore: unused_field

	// Translations
	@override String get entrarTitulo => 'تسجيل الدخول إلى حسابك';
	@override String get entrarSubtitulo => 'سجّل الدخول دون كلمة مرور باستخدام حسابك الاجتماعي أو عبر رمز من 6 أرقام يُرسل بالبريد الإلكتروني لمزامنة سجل التسلق.';
	@override String get continuarGoogle => 'المتابعة باستخدام Google';
	@override String get continuarApple => 'المتابعة باستخدام Apple';
	@override String get continuarEmail => 'المتابعة بالبريد الإلكتروني';
	@override String get voltarOpcoesLogin => 'خيارات دخول أخرى';
	@override String get emailLabel => 'البريد الإلكتروني';
	@override String aguardeSegundos({required Object s}) => 'انتظر ${s} ث';
	@override String get receberCodigoEmail => 'إرسال الرمز عبر البريد الإلكتروني';
	@override String get codigo6DigitosLabel => 'رمز الدخول';
	@override String get confirmarCodigo => 'تأكيد الرمز';
	@override String reenviarComSegundos({required Object s}) => 'إعادة إرسال الرمز (${s} ث)';
	@override String get reenviarCodigo => 'إعادة إرسال الرمز';
	@override String get usarOutroEmail => 'استخدام بريد إلكتروني آخر';
	@override String limiteTemporario({required Object s}) => 'تم الوصول إلى الحد المؤقت. انتظر ${s} ث لطلب رمز آخر.';
	@override String codigoEnviadoPara({required Object email}) => 'أرسلنا رمز دخول إلى ${email}. تحقق من صندوق الوارد والرسائل غير المرغوب فيها.';
	@override String get erroEnviarCodigo => 'تعذّر إرسال رمز الدخول. يُرجى المحاولة مرة أخرى.';
	@override String get erroValidarCodigo => 'تعذّر التحقق من رمز الدخول. يُرجى المحاولة مرة أخرى.';
	@override String get erroGoogle => 'تعذّر تسجيل الدخول باستخدام Google. يُرجى المحاولة مرة أخرى.';
	@override String get semContaGoogleDispositivo => 'لم يتم العثور على حساب Google على هذا الجهاز. أضف حساب Google من إعدادات الجهاز أو سجّل الدخول برمز البريد الإلكتروني.';
	@override String get erroApple => 'تعذّر تسجيل الدخول باستخدام Apple. يُرجى المحاولة مرة أخرى.';
	@override String get semConexao => 'لا يوجد اتصال بالإنترنت. تحقق من الإشارة وحاول مرة أخرى.';
	@override String get srvChaveInvalida => 'مفتاح الوصول للخادم غير صالح. يُرجى المحاولة مرة أخرى.';
	@override String get srvCodigoExpirado => 'رمز الدخول منتهي الصلاحية أو غير صالح.';
	@override String get srvEmailInvalido => 'أدخل عنوان بريد إلكتروني صالحًا.';
	@override String get srvProvedorDesabilitado => 'مزوّد المصادقة غير مُفعّل على الخادم.';
	@override String get srvCredencialInvalida => 'تعذّر التحقق من بيانات الاعتماد الأصلية على الخادم.';
	@override String get srvLimiteEnvio => 'تم الوصول إلى حد إرسال الرموز. انتظر قليلًا ثم حاول مرة أخرى.';
	@override String get srvSessaoExpirada => 'انتهت صلاحية جلستك. يُرجى تسجيل الدخول مرة أخرى.';
	@override String get srvContaSuspensa => 'تم تعليق هذا الحساب أو تعطيله.';
	@override String get srvCancelado => 'تم إلغاء تسجيل الدخول من قِبل المتسلق.';
	@override String get validacaoCodigo6Digitos => 'أدخل الرمز الرقمي المكوّن من 6 إلى 8 أرقام المرسل عبر البريد الإلكتروني.';
	@override String get servicoIndisponivel => 'خدمة المصادقة غير متاحة حاليًا.';
	@override String srvCooldownApos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(n,
		zero: 'لأسباب أمنية، يمكنك طلب رمز جديد الآن.',
		one: 'لأسباب أمنية، يمكنك طلب رمز جديد بعد ثانية واحدة.',
		two: 'لأسباب أمنية، يمكنك طلب رمز جديد بعد ثانيتين.',
		few: 'لأسباب أمنية، يمكنك طلب رمز جديد بعد ${n} ثوانٍ.',
		many: 'لأسباب أمنية، يمكنك طلب رمز جديد بعد ${n} ثانية.',
		other: 'لأسباب أمنية، يمكنك طلب رمز جديد بعد ${n} ثانية.',
	);
	@override String srvCooldownCada({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(n,
		zero: 'لأسباب أمنية، يمكنك طلب رمز جديد الآن.',
		one: 'لأسباب أمنية، يمكنك طلب رمز جديد مرة واحدة كل ثانية.',
		two: 'لأسباب أمنية، يمكنك طلب رمز جديد مرة واحدة كل ثانيتين.',
		few: 'لأسباب أمنية، يمكنك طلب رمز جديد مرة واحدة كل ${n} ثوانٍ.',
		many: 'لأسباب أمنية، يمكنك طلب رمز جديد مرة واحدة كل ${n} ثانية.',
		other: 'لأسباب أمنية، يمكنك طلب رمز جديد مرة واحدة كل ${n} ثانية.',
	);
}

// Path: caderneta
class _Translations$caderneta$ar extends Translations$caderneta$pt_BR {
	_Translations$caderneta$ar._(TranslationsAr root) : this._root = root, super.internal(root);

	final TranslationsAr _root; // ignore: unused_field

	// Translations
	@override String get estatClimaTituloPagina => 'مصادر الطقس والتحقق من دقتها';
	@override String get estatClimaSubtituloHeroi => 'تخضع دقة طبقة الطقس والحرائق للتحقق مقابل محطات الأرصاد الجوية (INMET) ومقاييس المطر (CEMADEN). لن ننشر نسبة دقة إلا عندما يصبح بالإمكان التحقق منها وإعادة إنتاجها من البيانات.';
	@override String get estatClimaSecaoFontesTitulo => 'مصادر البيانات المستخدمة';
	@override String get estatClimaGrupoFontesMeteo => '4 مصادر للأرصاد الجوية ومقاييس المطر والرادار والحرائق';
	@override String get estatClimaGrupoFontesNasa => '3 موارد عامة من مهمات NASA';
	@override String get estatClimaFonteRainViewerDesc => 'فسيفساء رادارات دوبلر الأرضية ذات الأولوية (z=7، بدقة ~1.1 كم/بكسل) وقناع تغطية المحطات لتحديد خلايا المطر الحملية الفعلية.';
	@override String get estatClimaFonteCemadenDesc => 'الشبكة الوطنية لمقاييس المطر الآلية الأرضية بقراءات فعلية كل 10 دقائق، بما في ذلك الأمطار المنخفضة تحت شعاع الرادار.';
	@override String get estatClimaFonteInpeDesc => 'برنامج BDQueimadas من INPE للرصد اليومي لبؤر الحرائق عبر النظم البيئية البرازيلية.';
	@override String get estatClimaFonteFirmsDesc => 'مستشعرات حرارية مدارية VIIRS (375 م) و MODIS (1 كم) على متن مهمات Suomi NPP، NOAA-20، Aqua/Terra.';
	@override String get estatClimaFonteSrtmDesc => 'بيانات Shuttle Radar Topography Mission (بدقة 30 م مُعالجة مسبقًا دون إنترنت + Supabase) للارتفاع الحقيقي وتظليل التضاريس وخطوط الكنتور.';
	@override String get estatClimaFonteBlueMarbleDesc => 'صور رصد الأرض NASA Blue Marble Next Generation المستخدمة في نسيج القمر الصناعي للكرة الأرضية.';
	@override String get estatClimaAvisoFinal => 'تؤثر المناخات الدقيقة للجدار وتسرّب المياه في الشقوق واتجاه الشمس والرياح المحلية في جفاف الصخور الفعلي. قيّم الظروف دائمًا على أرض الواقع.';
	@override String get tituloPagina => 'سجل التسلق';
	@override String get ascensaoAtualizadaToast => 'تم تحديث الصعود في سجل التسلق!';
	@override String get viaIndisponivelOffline => 'هذا المسار غير متاح دون إنترنت حاليًا.';
	@override String get totalCadenas => 'إجمالي الإنجازات';
	@override String get taxaAVistaFlash => 'نسبة النظرة الأولى / الفلاش';
	@override String get maiorGrauVias => 'أصعب مسار';
	@override String get maiorGrauBoulders => 'أصعب بولدر';
	@override String get piramideTitulo => 'هرم درجات الصعوبة';
	@override String get nenhumaAscensaoModalidade => 'لم يتم تسجيل أي صعود في هذا النوع من التسلق بعد.';
	@override String historicoContagem({required Object n}) => 'سجل الصعودات (${n})';
	@override String meusAlertasContagem({required Object n}) => 'تنبيهاتي على الصخور (${n})';
	@override String get nenhumaAscensaoAinda => 'لا توجد صعودات مسجلة بعد';
	@override String get nenhumaAscensaoSub => 'ستظهر هنا إنجازاتك المسجلة من صفحات المسارات.';
	@override String get editarAscensaoTooltip => 'تعديل الصعود';
	@override String get excluirAscensaoTooltip => 'حذف الصعود';
	@override String get excluirAscensaoTitulo => 'حذف الصعود؟';
	@override String get excluirAscensaoCorpo => 'سيؤدي هذا الإجراء إلى إزالة هذا السجل الرياضي نهائيًا من سجل التسلق الخاص بك.';
	@override String get estiloEsportivoLabel => 'أسلوب التسلق';
	@override String get tentativasPegasLabel => 'عدد المحاولات';
	@override String get dataAscensaoLabel => 'تاريخ الصعود';
	@override String get notasPrivadasLabel => 'ملاحظات خاصة (نقطة الحسم / بيتا)';
	@override String get notasPrivadasHint => 'مثال: خطاف كعب يسار عند نقطة التثبيت الثالثة، أحضر شريط تمديد طويل...';
	@override String get cadenaSalvaToast => 'تم حفظ الإنجاز في سجل التسلق!';
	@override String get tentativaSalvaToast => 'تم حفظ المحاولة في سجل التسلق!';
	@override String get contribuicaoPublica => 'مساهمة عامة';
	@override String get percepcaoGrau => 'كيف وجدت درجة صعوبة المسار؟';
	@override String get betaOpcionalLabel => 'ملاحظات فنية (بيتا) للمجتمع (اختياري)';
	@override String get betaOpcionalHint => 'مثال: استخدم شريطًا طويلًا عند نقطة التثبيت 3؛ تسلسل مريح من اليسار عند أصعب نقطة.';
	@override String get conecteParaContribuir => 'سجّل الدخول من تبويب الملف لإرسال تقييمات درجات الصعوبة والملاحظات الفنية العامة إلى الدليل المجتمعي.';
	@override String get editarModalTitulo => 'تعديل الصعود';
	@override String get registrarModalTitulo => 'تسجيل صعود';
	@override String get salvarEContribuir => 'حفظ الإنجاز ومشاركة البيتا';
	@override String get salvarNaCaderneta => 'حفظ في سجل التسلق';
	@override String encadenadaEm({required Object data, required Object estilo}) => 'تم الإنجاز في ${data} (${estilo})';
	@override String tentativaEm({required Object data}) => 'محاولة في ${data}';
	@override String get novaAscensaoBtn => 'تسجيل صعود / محاولة جديدة';
	@override String get registrarCadenaBtn => 'تسجيل إنجاز / محاولة';
	@override String get verNaCaderneta => 'عرض في سجل التسلق';
	@override String get votoGrauSomenteCadena => 'سجّل إنجازًا كاملًا (من النظرة الأولى أو فلاش أو بعد التدريب) للتصويت على درجة صعوبة المسار.';
}

// Path: clima
class _Translations$clima$ar extends Translations$clima$pt_BR {
	_Translations$clima$ar._(TranslationsAr root) : this._root = root, super.internal(root);

	final TranslationsAr _root; // ignore: unused_field

	// Translations
	@override String get seco => 'جاف';
	@override String get possivelmenteUmido => 'رطب محتمل';
	@override String get rochaSecaSemChuva => 'جاف على الأرجح · لا أمطار قريبة (4 أيام)';
	@override String chuvaProximaHoje({required Object data}) => 'أمطار قريبة اليوم (${data})';
	@override String get notaJanelaQuatroDias => 'نافذة احترازية مدتها 4 أيام تُعاد ضبطها مع كل هطول أمطار في المنطقة. افحص حالة الصخور دائمًا في الموقع.';
	@override String get notaEstimativaSatelite => 'مبني على مقاييس المطر والرادار — قد يختلف تسرّب المياه المحلي.';
	@override String get semMedicao => 'لا توجد قياسات';
	@override String get notaSemMedicao => 'لم يسجّل أي مقياس مطر أو رادار أمطارًا في هذا الموقع. افحص حالة الصخور في الموقع.';
	@override String get historicoTitulo => 'الأمطار المقاسة خلال آخر 14 يومًا';
	@override String historicoTotal({required Object mm, required Object medidos, required Object dias}) => '${mm} مم خلال ${medidos} من أصل ${dias} يومًا مقاسًا';
	@override String historicoMaiorDia({required Object mm, required Object data}) => 'أكثر يوم هطولًا: ${mm} مم (${data})';
	@override String historicoFonte({required Object estacao, required Object km}) => 'مقياس مطر CEMADEN • ${estacao} • ${km} كم';
	@override String get historicoSemPluviometro => 'لا يوجد مقياس مطر قريب — السجل غير متاح لهذا الموقع';
	@override String historicoEmFormacao({required Object data}) => 'جارٍ تكوين السجل منذ ${data}';
	@override String get historicoAindaIndisponivel => 'سجل الأمطار المقاسة غير متاح بعد لهذا الموقع.';
	@override String historicoAtualizadoEm({required Object data}) => 'مُحدَّث في ${data}';
	@override String get historicoDiaSemMedicao => 'الأيام المظللة بخطوط: بلا قياس';
	@override String chuva24h({required Object mm}) => 'آخر 24 ساعة: ${mm} مم';
	@override String historicoResumoCompacto({required Object mm}) => '${mm} مم مقاسة خلال 14 يومًا';
	@override String get chuvaFraca => 'مطر خفيف';
	@override String get chuvaModerada => 'مطر متوسط';
	@override String get chuvaForte => 'مطر غزير';
	@override String get tempestadeSevera => 'عاصفة شديدة';
	@override String get focoIsolado => 'بؤرة حرارية معزولة';
	@override String get focoQueimada => 'بؤرة حريق نباتات';
	@override String get incendioAtivo => 'حريق نشط';
	@override String get incendioSevero => 'حريق شديد';
	@override String contagemDias({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(n,
		zero: '0 يوم',
		one: 'يوم واحد',
		two: 'يومان',
		few: '${n} أيام',
		many: '${n} يومًا',
		other: '${n} يوم',
	);
	@override String chuvaProximaDias({required num n, required Object data}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(n,
		zero: 'أمطار قريبة اليوم (${data})',
		one: 'أمطار قريبة منذ يوم واحد (${data})',
		two: 'أمطار قريبة منذ يومين (${data})',
		few: 'أمطار قريبة منذ ${n} أيام (${data})',
		many: 'أمطار قريبة منذ ${n} يومًا (${data})',
		other: 'أمطار قريبة منذ ${n} يوم (${data})',
	);
}

// Path: compartilhamento
class _Translations$compartilhamento$ar extends Translations$compartilhamento$pt_BR {
	_Translations$compartilhamento$ar._(TranslationsAr root) : this._root = root, super.internal(root);

	final TranslationsAr _root; // ignore: unused_field

	// Translations
	@override String confiraPico({required Object pico, required Object loc, required Object url}) => 'اطّلع على مخطط تسلق ${pico}${loc} في Aresta:\n${url}';
	@override String confiraGrupo({required Object grupo, required Object pico, required Object url}) => 'اطّلع على ${grupo} في ${pico} على Aresta:\n${url}';
	@override String confiraSetor({required Object setor, required Object pico, required Object url}) => 'اطّلع على ${setor} في ${pico} على Aresta:\n${url}';
	@override String confiraEscalada({required Object via, required Object grau, required Object setor, required Object pico, required Object url}) => 'اطّلع على ${via}${grau}${setor} في ${pico} على Aresta:\n${url}';
	@override String get modalTitulo => 'مشاركة';
	@override String get modalSubtitulo => 'اختر بين بطاقة مرئية للقصص (Stories) أو رابط قابل للنقر';
	@override String get btnImagemStories => 'مشاركة صورة (Stories)';
	@override String get btnLinkRapido => 'مشاركة رابط (WhatsApp)';
	@override String get linkCopiadoParaStoriesToast => 'تم نسخ الرابط! الصقه في ملصق الرابط في القصص (Stories) إذا أردت.';
	@override String get acaoToastCaderneta => 'مشاركة';
	@override String get seloAscensaoTooltip => 'مشاركة الإنجاز';
	@override String get cardTipoPico => 'موقع تسلق';
	@override String get cardTipoGrupo => 'مجموعة قطاعات';
	@override String get cardTipoSetor => 'قطاع تسلق';
	@override String cardFaixaGraus({required Object faixa}) => 'درجات الصعوبة ${faixa}';
	@override String cardContagemSetores({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(n,
		zero: 'لا توجد قطاعات',
		one: 'قطاع واحد',
		two: 'قطاعان',
		few: '${n} قطاعات',
		many: '${n} قطاعًا',
		other: '${n} قطاع',
	);
	@override String cardContagemEscaladas({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(n,
		zero: 'لا توجد مسارات تسلق',
		one: 'مسار تسلق واحد',
		two: 'مسارا تسلق',
		few: '${n} مسارات تسلق',
		many: '${n} مسار تسلق',
		other: '${n} مسار تسلق',
	);
}

// Path: comum
class _Translations$comum$ar extends Translations$comum$pt_BR {
	_Translations$comum$ar._(TranslationsAr root) : this._root = root, super.internal(root);

	final TranslationsAr _root; // ignore: unused_field

	// Translations
	@override String get seletorIdiomaTitulo => 'لغة التطبيق';
	@override String get seletorIdiomaSubtitulo => 'اختر اللغة المعروضة في جميع شاشات Aresta Climb.';
	@override String get seletorIdiomaTooltip => 'تبديل لغة التطبيق';
	@override String get voltar => 'رجوع';
	@override String get segureParaInicio => 'اضغط مطولًا للعودة إلى الرئيسية';
	@override String get fechar => 'إغلاق';
	@override String get cancelar => 'إلغاء';
	@override String get cancelarCaixaAlta => 'إلغاء';
	@override String get salvar => 'حفظ';
	@override String get salvarAlteracoes => 'حفظ التغييرات';
	@override String get excluir => 'حذف';
	@override String get excluirCaixaAlta => 'حذف';
	@override String get entendi => 'فهمت';
	@override String get tentarNovamente => 'إعادة المحاولة';
	@override String get desfazer => 'تراجع';
	@override String get limpar => 'مسح';
	@override String get aplicar => 'تطبيق';
	@override String get semNome => 'بلا اسم';
	@override String get semNomeCaixaAlta => 'بلا اسم';
	@override String get localDesconhecido => 'موقع غير معروف';
	@override String get pico => 'موقع تسلق';
	@override String get setor => 'قطاع';
	@override String get grupo => 'منطقة';
	@override String get offline => 'دون إنترنت';
	@override String get salvoOffline => 'محفوظ دون إنترنت';
	@override String get salvoOfflineCaixaAlta => 'محفوظ دون إنترنت';
	@override String get catalogo => 'الكتالوج';
	@override String abrindo({required Object titulo}) => 'جارٍ فتح ${titulo}...';
	@override String baixando({required Object nome}) => 'جارٍ تنزيل ${nome}...';
	@override String baixadoSucesso({required Object nome}) => 'تم تنزيل ${nome}';
	@override String salvoOfflineToast({required Object nome}) => 'تم حفظ ${nome} للاستخدام دون إنترنت!';
	@override String falhaBaixar({required Object nome}) => 'فشل تنزيل ${nome}';
	@override String get semConexao => 'لا يوجد اتصال بالإنترنت.';
	@override String get erroAbrirLink => 'تعذّر فتح الرابط.';
	@override String get linkCopiado => 'تم نسخ الرابط!';
	@override String get abrirLink => 'فتح الرابط';
	@override String get acessar => 'فتح ';
	@override String get verificandoAtualizacoes => 'جارٍ التحقق من وجود تحديثات...';
	@override String get erroVerificarAtualizacoes => 'خطأ أثناء التحقق من التحديثات. يُرجى المحاولة لاحقًا.';
	@override String concluidoComFalhas({required Object falhas}) => 'اكتمل مع وجود أخطاء: ${falhas}';
	@override String get catalogoAtualizadoSucesso => 'تم تحديث الكتالوج بنجاح!';
	@override String get catalogoJaAtualizado => 'الكتالوج محدّث بالفعل.';
	@override String get nenhumCroquiPrecisavaAtualizar => 'لم يحتج أي مخطط تسلق إلى التحديث.';
	@override String get croquisAtualizados => 'تم تحديث مخططات التسلق!';
	@override String get sincronizandoServing => 'جارٍ المزامنة مع خادم البيانات...';
	@override String get semConexaoServing => 'لا يوجد اتصال بخادم البيانات.';
	@override String get erroSincronizarServing => 'خطأ في المزامنة مع خادم البيانات. يُرجى المحاولة لاحقًا.';
	@override String sincronizadoComFalhas({required Object falhas}) => 'تمت المزامنة مع أخطاء في: ${falhas}';
	@override String get catalogoAtualizadoServing => 'تم تحديث الكتالوج من خادم البيانات!';
	@override String get catalogoJaRecenteServing => 'الكتالوج بالفعل على أحدث إصدار من خادم البيانات.';
	@override String get versaoDesatualizadaToast => 'إصدار Aresta لديك قديم. حدّث التطبيق لمواصلة تنزيل مخططات التسلق.';
	@override String guiaAtualizadoToast({required Object nome}) => 'تم تحديث دليل ${nome}!';
	@override String get erroSincronizarDadosToast => 'خطأ في مزامنة البيانات. يُرجى المحاولة لاحقًا.';
	@override String get croquisBaixadosAtualizadosToast => 'تم تحديث مخططات التسلق التي قمت بتنزيلها!';
	@override String get atualizadoAgora => 'مُحدَّث الآن';
	@override String get enviarFeedbackTooltip => 'إرسال ملاحظة أو الإبلاغ عن خطأ';
	@override String get feedbackIndisponivelDev => 'إرسال الملاحظات غير متاح في بيئة التطوير هذه.';
	@override String get sincronizarServingTooltip => 'المزامنة مع خادم البيانات';
	@override String get buscarPicosHint => 'ابحث عن مواقع تسلق...';
	@override String get mapaGeral => 'الخريطة العامة';
	@override String get fecharCaixaAlta => 'إغلاق';
	@override String notifBaixandoPct({required Object pct}) => 'جارٍ التنزيل... ${pct}%';
	@override String get notifCroquiSalvoOffline => '✓ تم حفظ مخطط التسلق للاستخدام دون إنترنت.';
	@override String get notifFalhaBaixarCroqui => 'فشل تنزيل مخطط التسلق. تحقق من اتصالك بالإنترنت.';
	@override String aplicarResultados({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(n,
		zero: 'تطبيق (لا نتائج)',
		one: 'تطبيق (نتيجة واحدة)',
		two: 'تطبيق (نتيجتان)',
		few: 'تطبيق (${n} نتائج)',
		many: 'تطبيق (${n} نتيجة)',
		other: 'تطبيق (${n} نتيجة)',
	);
	@override String atualizadoHaAnos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(n,
		zero: 'مُحدَّث منذ أقل من سنة',
		one: 'مُحدَّث منذ سنة واحدة',
		two: 'مُحدَّث منذ سنتين',
		few: 'مُحدَّث منذ ${n} سنوات',
		many: 'مُحدَّث منذ ${n} سنة',
		other: 'مُحدَّث منذ ${n} سنة',
	);
	@override String atualizadoHaMeses({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(n,
		zero: 'مُحدَّث منذ أقل من شهر',
		one: 'مُحدَّث منذ شهر واحد',
		two: 'مُحدَّث منذ شهرين',
		few: 'مُحدَّث منذ ${n} أشهر',
		many: 'مُحدَّث منذ ${n} شهرًا',
		other: 'مُحدَّث منذ ${n} شهر',
	);
	@override String atualizadoHaDias({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(n,
		zero: 'مُحدَّث اليوم',
		one: 'مُحدَّث منذ يوم واحد',
		two: 'مُحدَّث منذ يومين',
		few: 'مُحدَّث منذ ${n} أيام',
		many: 'مُحدَّث منذ ${n} يومًا',
		other: 'مُحدَّث منذ ${n} يوم',
	);
	@override String atualizadoHaHoras({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(n,
		zero: 'مُحدَّث منذ أقل من ساعة',
		one: 'مُحدَّث منذ ساعة واحدة',
		two: 'مُحدَّث منذ ساعتين',
		few: 'مُحدَّث منذ ${n} ساعات',
		many: 'مُحدَّث منذ ${n} ساعة',
		other: 'مُحدَّث منذ ${n} ساعة',
	);
	@override String atualizadoHaMinutos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(n,
		zero: 'مُحدَّث الآن',
		one: 'مُحدَّث منذ دقيقة واحدة',
		two: 'مُحدَّث منذ دقيقتين',
		few: 'مُحدَّث منذ ${n} دقائق',
		many: 'مُحدَّث منذ ${n} دقيقة',
		other: 'مُحدَّث منذ ${n} دقيقة',
	);
}

// Path: comunidade
class _Translations$comunidade$ar extends Translations$comunidade$pt_BR {
	_Translations$comunidade$ar._(TranslationsAr root) : this._root = root, super.internal(root);

	final TranslationsAr _root; // ignore: unused_field

	// Translations
	@override String get sobreTimeTitulo => 'عن الفريق';
	@override String get sobreTimeSub => 'تعرّف على المطورين والمساهمين في مشروع Aresta.';
	@override String get whatsappTitulo => 'مجموعة WhatsApp';
	@override String get whatsappSub => 'انضم لطرح الأسئلة ومشاركة الأفكار وتلقي أخبار Aresta.';
	@override String get instagramTitulo => 'حساب Instagram الرسمي';
	@override String get instagramSub => 'تابع أحدث المواقع والتحديثات وكواليس التطبيق.';
	@override String get linkedinTitulo => 'صفحة LinkedIn للمشروع';
	@override String get linkedinSub => 'تابع الأخبار ونمونا والتحديثات المؤسسية لمشروع Aresta.';
	@override String get githubTitulo => 'مستودعات GitHub لـ Aresta';
	@override String get githubSub => 'تصفح مستودعاتنا مفتوحة المصدر على GitHub.';
	@override String get termosTitulo => 'شروط الاستخدام والخصوصية';
	@override String get termosSub => 'تحمّل مخاطر التسلق في الطبيعة وإرشادات الخصوصية دون اتصال.';
	@override String rodapeVersao({required Object versao}) => 'Aresta Climb v${versao} • نسخة تجريبية مفتوحة';
	@override String get iniciativaLivre => 'مبادرة مستقلة من أجل التسلق الحر في الطبيعة.';
	@override String get termosModalHeader => 'الشروط والخصوصية';
	@override String get politicaModalHeader => 'سياسة الخصوصية';
	@override String get timeConhecaSubtitulo => 'فريق صيانة Aresta';
	@override String get timeToqueFotoLinhaTempo => 'انقر على أي شخص للتعرف على مساهمته في المشروع';
	@override String timePeriodoAtividade({required Object inicio, required Object fim}) => 'في المشروع من ${inicio} إلى ${fim}';
	@override String timePeriodoAtePresente({required Object inicio}) => 'في المشروع منذ ${inicio} حتى الآن';
	@override String get timePresente => 'الوقت الحاضر';
	@override String get timeFecharLinhaTempo => 'إغلاق التفاصيل';
	@override String get timeAreaCodigo => 'البرمجة';
	@override String get timeAreaDesign => 'التصميم';
	@override String get timeAreaMarketing => 'التسويق';
	@override String get timeAreaGrowth => 'النمو';
	@override String get timeOutrosContribuidoresTitulo => 'مساهمون آخرون';
	@override String get timeOutrosContribuidoresSubtitulo => 'أشخاص ساهموا في مراحل سابقة من بناء Aresta.';
	@override String get timeMantenedoresTitulo => 'مشرفو ومؤلفو مخططات التسلق';
	@override String get timeMantenedoresSubtitulo => 'فاتحو المسارات والمؤلفون وجمعيات التسلق المحلية الذين يرسمون ويجهّزون ويرعون مواقع التسلق المدرجة في Aresta.';
	@override String get timeMantenedoresReivindicar => 'هل أنت مؤلف مخطط تسلق؟ تعرّف على كيفية تولّي المراجعة الرسمية';
	@override String timeMantenedoresVerTodos({required Object n}) => 'عرض جميع مخططات التسلق (${n})';
	@override String get timeMantenedoresMostrarMenos => 'عرض أقل';
	@override late final _Translations$comunidade$timeResumos$ar timeResumos = _Translations$comunidade$timeResumos$ar._(_root);
}

// Path: configuracoes
class _Translations$configuracoes$ar extends Translations$configuracoes$pt_BR {
	_Translations$configuracoes$ar._(TranslationsAr root) : this._root = root, super.internal(root);

	final TranslationsAr _root; // ignore: unused_field

	// Translations
	@override String get titulo => 'الإعدادات';
	@override String get idiomaTitulo => 'اللغة';
	@override String get idiomaSubtitulo => 'بدّل لغة واجهة التطبيق بالكامل على الفور.';
	@override String get aparenciaTitulo => 'المظهر';
	@override String get aparenciaSub => 'خصّص سمة التطبيق.';
	@override String get escolherTemaManual => 'اختيار السمة يدويًا';
	@override String get temaEscuro => 'داكن';
	@override String get perfilCadernetaTitulo => 'الملف وسجل التسلق';
	@override String get perfilCadernetaSub => 'أظهر أو أخفِ ملفك الشخصي وتسجيل الإنجازات في المسارات دون مسح بياناتك المحلية.';
	@override String get exibirPerfilSwitch => 'إظهار الملف وسجل التسلق في الشاشات';
	@override String get exploracaoClimaBetaTitulo => 'الخريطة ثلاثية الأبعاد والطقس (تجريبي)';
	@override String get exploracaoClimaBetaSub => 'يستبدل الخريطة الكلاسيكية بالخريطة التجريبية ثلاثية وثنائية الأبعاد مع رادار الطقس والحرائق في تبويب استكشف، ويفعّل مؤشر رطوبة الصخور في صفحة الموقع.';
	@override String get exploracaoClimaBetaSwitch => 'تفعيل الاستكشاف الجديد ومؤشر الرطوبة';
	@override String get conectarEditorTitulo => 'ربط المحرر';
	@override String get conectarEditorInstrucao => 'أدخل الرمز المكوّن من 8 أحرف من محرر سطح المكتب أو امسح رمز QR.';
	@override String get conectarEditorHint => 'مثال: k9x2-p83a أو رابط URL كامل';
	@override String get escanearQrBtn => 'مسح رمز QR';
	@override String get comoFuncionaEditor => 'كيف يعمل محرر سطح المكتب؟ اعرف المزيد';
	@override String get conectarBtn => 'اتصال';
	@override String get modoExperimentalTitulo => 'الوضع التجريبي / المعاينة';
	@override String get modoExperimentalSub => 'عرض مخططات التسلق المتزامنة لحظيًا مع محرر سطح المكتب.';
	@override String get voltarModoOficialBtn => 'العودة إلى الوضع الرسمي';
	@override String get modoOficialTitulo => 'الوضع الرسمي';
	@override String get modoOficialSub => 'متصل بالكتالوج الرسمي لـ Aresta Climb. يمكنك الربط مع محرر سطح المكتب لمعاينة مخططات جديدة مباشرة.';
	@override String get conectarEditorPreviaBtn => 'الاتصال بالمحرر / المعاينة';
	@override String get comoFazerSaibaMais => 'كيف يتم ذلك؟ اعرف المزيد';
	@override String get voltandoOficialToast => 'جارٍ العودة إلى المستودع الرسمي...';
	@override String get reativandoExpToast => 'جارٍ استعادة البيانات التجريبية المحلية...';
	@override String get reativarExpBtn => 'إعادة تفعيل الوضع التجريبي';
	@override String get apagarTudoTitulo => 'مسح الكل؟';
	@override String get apagarTudoCorpo => 'سيؤدي هذا إلى مسح الفهرس التجريبي وجميع المواقع المنزّلة في وضع المعاينة نهائيًا. هل تريد المتابعة؟';
	@override String get apagarTudoBtn => 'مسح الكل';
	@override String get ambienteExpLimpoToast => 'تم مسح البيئة التجريبية.';
	@override String get limparExpBtn => 'مسح البيانات التجريبية';
	@override String get conectadoEditorToast => 'تم الاتصال بمستودع المحرر!';
	@override String erroIndiceStatus({required Object status}) => 'خطأ: تعذّر الوصول إلى الفهرس (الحالة ${status})';
	@override String get erroConexaoUrl => 'خطأ في الاتصال: تحقق من الرابط';
	@override String get testarObsolescenciaBtn => 'اختبار تنبيه تقادم الإصدار';
	@override String get testarBloqueioBtn => 'اختبار شاشة الحظر الإلزامي';
}

// Path: explorar
class _Translations$explorar$ar extends Translations$explorar$pt_BR {
	_Translations$explorar$ar._(TranslationsAr root) : this._root = root, super.internal(root);

	final TranslationsAr _root; // ignore: unused_field

	// Translations
	@override String get viagemSheetTitulo => 'تقدير الرحلة';
	@override String get viagemSheetTempoMedioRotulo => 'الوقت المتوسط (حركة مرور عادية)';
	@override String get viagemSheetDistanciaEstradaRotulo => 'المسافة عبر الطرق';
	@override String get viagemSheetNotaExplicativa => 'محسوب دون إنترنت استنادًا إلى طرق وحدود سرعة OpenStreetMap انطلاقًا من موقعك الحالي. لا يشمل حركة المرور المباشرة — قد يستغرق الطريق وقتًا أطول في أوقات الذروة.';
	@override String get viagemSheetVerTransitoMapsBtn => 'عرض حركة المرور في Google Maps';
	@override String get viagemSheetFecharBtn => 'فهمت';
	@override String get buscaHint => 'ابحث عن موقع تسلق أو مدينة أو مسار...';
	@override String get trocarServing => 'تبديل خادم البيانات';
	@override String ateKm({required Object km}) => 'حتى ${km} كم';
	@override String get viasBrasileiro => 'المسارات (المقياس البرازيلي)';
	@override String get boulderEscalaV => 'بولدر (مقياس V)';
	@override String get filtrosOrdenacao => 'التصفية والترتيب';
	@override String get ordenacaoSecao => 'الترتيب';
	@override String get maisProximos => 'الأقرب أولًا';
	@override String get alfabeticoAZ => 'أبجديًا (أ-ي)';
	@override String get maisEscaladas => 'الأكثر مسارات تسلق';
	@override String get modalidadesSecao => 'أنواع التسلق';
	@override String get dificuldadeSecao => 'نطاق درجات الصعوبة';
	@override String get alcanceSecao => 'النطاق والتوفّر';
	@override String get salvosOffline => 'محفوظ دون إنترنت';
	@override String verNPicos({required Object total}) => 'عرض ${total} موقع تسلق';
	@override String get modoMapa => 'خريطة';
	@override String get modoDividir => 'مقسّم';
	@override String get modoLista => 'قائمة';
	@override String contagemPicos({required Object n}) => '${n} موقع تسلق';
	@override String get verNoMapa => 'عرض على الخريطة';
	@override String get nenhumPicoEncontrado => 'لم يتم العثور على مواقع تسلق.';
	@override String get setorPrincipal => 'القطاع الرئيسي';
	@override String acimaDoMar({required Object metros}) => '${metros} م فوق سطح البحر';
	@override String get botaoClimaMapa => 'الطقس والحرائق';
	@override String get avisoClimaTitulo => 'إشعار الاستخدام';
	@override String get avisoClimaCorpo => 'يجمع Aresta بين 3 مصادر رصد للرادار ومقاييس المطر وبؤر الحرارة (RainViewer، CEMADEN، INPE BDQueimadas) و3 موارد عامة من مهمات NASA (FIRMS VIIRS/MODIS، SRTM 30m، Blue Marble)، تُحدَّث كل 10 دقائق. لا نزال نتحقق من دقة هذه البيانات مقارنة بالمحطات المستقلة. استخدم هذه الأداة كمرجع مساعد وليس كحقيقة مطلقة.';
	@override String get avisoClimaConfirmar => 'حسنًا، اعرض على الخريطة';
	@override String get botaoVerEstatisticasClima => 'عرض المصادر';
	@override String get climaAtualizadoAgora => 'مُحدَّث الآن';
	@override String climaAtualizadoHaMin({required Object min}) => 'مُحدَّث منذ ${min} د';
	@override String climaDadosAntigosHaMin({required Object min}) => 'بيانات قديمة (${min} د)';
	@override String climaRadarIndisponivelDesde({required Object hora}) => 'الرادار غير متاح منذ ${hora}';
}

// Path: feedback
class _Translations$feedback$ar extends Translations$feedback$pt_BR {
	_Translations$feedback$ar._(TranslationsAr root) : this._root = root, super.internal(root);

	final TranslationsAr _root; // ignore: unused_field

	// Translations
	@override String get perguntaTipo => 'عمّ تدور ملاحظتك؟';
	@override String get sobreCroqui => 'حول مخطط التسلق';
	@override String get sobreApp => 'حول التطبيق';
	@override String get hintDescricao => 'صِف المشكلة أو الاقتراح...';
	@override String get avisoPublico => 'ملاحظة عامة. لا يتم كشف أي بيانات شخصية.';
	@override String get enviarBtn => 'إرسال';
	@override String get navegar => 'تصفّح';
	@override String get desenhar => 'رسم';
	@override String get recebidoObrigado => 'تم استلام ملاحظتك! شكرًا جزيلًا لمساعدتنا في تحسين التطبيق.';
	@override String get indisponivelSemAtestacao => 'التحقق التلقائي غير متاح على نظام Android المعدّل هذا. أرسل بلاغك عبر قنوات مجتمعنا (WhatsApp أو GitHub)!';
}

// Path: home
class _Translations$home$ar extends Translations$home$pt_BR {
	_Translations$home$ar._(TranslationsAr root) : this._root = root, super.internal(root);

	final TranslationsAr _root; // ignore: unused_field

	// Translations
	@override String get configuracoesTooltip => 'الإعدادات';
	@override String get sincronizarTooltip => 'مزامنة الكتالوج والمخططات';
	@override String get boasVindas => 'مرحبًا بك!';
	@override String get boraPraPedra => 'جاهز للتسلق؟';
	@override String get descricaoHeroi => 'الدليل الشامل لتسهيل تجربة التسلق في الطبيعة. استكشف مواقع التسلق والقطاعات والمسارات والبولدر المحلية، واحفظ المخططات للوصول إليها دون إنترنت بالكامل.';
	@override String get buscaHint => 'ابحث عن مواقع تسلق أو قطاعات أو مسارات...';
	@override String get erroAbrirSalvo => 'خطأ في فتح مخطط التسلق المحفوظ. حاول المزامنة مرة أخرى.';
	@override String get croquiNaoSalvoOffline => 'مخطط التسلق هذا غير محفوظ دون إنترنت بعد. اتصل بالإنترنت لفتحه.';
	@override String get maisProximosTitulo => 'الأقرب إليك';
	@override String get permitaLocalizacao => 'اسمح بالوصول إلى الموقع لعرض مواقع التسلق الأقرب إليك.';
	@override String get permitirLocalizacaoBtn => 'السماح بالموقع';
	@override String get aguardandoGps => 'بانتظار إشارة GPS...';
	@override String get nenhumPicoLocalizado => 'لم يتم العثور على مواقع تسلق بإحداثيات موقع.';
	@override String get verMais => 'عرض المزيد';
	@override String get comoFunciona => 'كيف يعمل';
	@override String get guiaRapidoTitulo => 'الدليل السريع لتطبيق Aresta';
	@override String get guiaRapidoSubtitulo => 'كل ما تحتاجه للانطلاق من التطبيق مباشرة إلى الجدار الصخري.';
	@override String get passo1Titulo => 'اعثر على موقع التسلق';
	@override String get passo1Desc => 'اطّلع على زمن الرحلة في العرض الدائري أو استكشف الخريطة ثلاثية وثنائية الأبعاد مع التضاريس ونظام GPS المباشر ورادار المطر وتتبع الحرائق ومستوى رطوبة الصخور.';
	@override String get passo2Titulo => 'احفظ دون إنترنت';
	@override String get passo2Desc => 'افتح أي موقع تسلق فورًا عند الاتصال بالإنترنت، أو نزّل الدليل الكامل للتصفح دون اتصال بنسبة 100% عند قاعدة الجرف.';
	@override String get passo3Titulo => 'مخطط تسلق تفاعلي';
	@override String get passo3Desc => 'انقر على خطوط المسارات في صورة الجدار للاطلاع على درجات الصعوبة ونقاط التثبيت، وتفقد تنبيهات المخاطر الصخرية الفورية أو أبلغ عنها (🐝، 🪨، 🔩، ⚠️).';
	@override String get passo4Titulo => 'سجل التسلق والمجتمع';
	@override String get passo4Desc => 'سجّل إنجازاتك وصوّت على إجماع درجة الصعوبة، وافتح مقاطع الفيديو والملاحظات الفنية (بيتا) من المجتمع متى شئت (تبقى مطوية افتراضيًا لتجنب حرق تفاصيل المسار).';
	@override String get passo5Titulo => 'اختصار إلى الرئيسية';
	@override String get passo5Desc => 'انقر على زر الرجوع للصعود مستوىً واحدًا، أو اضغط مطولًا على زر الرجوع للقفز مباشرة إلى الرئيسية.';
	@override String get passo6Titulo => 'شارك';
	@override String get passo6Desc => 'أرسل روابط مباشرة للمسارات والقطاعات ومواقع التسلق ليفتحها رفاق التسلق فورًا في التطبيق أو المتصفح.';
	@override String get conservacaoTitulo => 'الحفاظ على البيئة والوصول';
	@override String get conservacaoCorpo => 'يعتمد استمرار الوصول إلى مواقع التسلق على العناية والأخلاقيات والتعاون مع المجتمعات المحلية. لكل موقع قواعده وحماة بيئته وتاريخه. التسلق بمسؤولية يضمن بقاء المواقع مفتوحة للجميع.';
	@override String get buscaTodos => 'الكل';
	@override String get buscaPicos => 'مواقع التسلق';
	@override String get buscaSetores => 'القطاعات';
	@override String get buscaDica => 'تلميح: ابحث عن مواقع التسلق أو القطاعات أو المسارات أو درجات الصعوبة (مثل: 7a، V4)';
	@override String get buscaNenhumResultado => 'لم يتم العثور على نتائج.';
	@override String buscaFiltroPrefixo({required Object filtro}) => 'الفلتر: ${filtro}';
	@override String salvosOfflineTitulo({required Object n}) => 'محفوظ دون إنترنت (${n})';
	@override String get verTodosCroquis => 'عرض الكل';
}

// Path: legal
class _Translations$legal$ar extends Translations$legal$pt_BR {
	_Translations$legal$ar._(TranslationsAr root) : this._root = root, super.internal(root);

	final TranslationsAr _root; // ignore: unused_field

	// Translations
	@override String get termosTitulo => 'شروط الاستخدام';
	@override String get politicaTitulo => 'سياسة الخصوصية';
	@override String get erroTermos => 'خطأ في تحميل الشروط. يُرجى المحاولة لاحقًا.';
	@override String get erroPolitica => 'خطأ في تحميل سياسة الخصوصية.';
	@override String get bannerAtualizacao => '🌟 قمنا بتحديث مستنداتنا القانونية. يُرجى مراجعتها وتأكيد موافقتك.';
	@override String dataAtualizacao({required Object data}) => 'تاريخ التحديث: ${data}';
	@override String aceitoEm({required Object data, required Object hora}) => 'تمت الموافقة في ${data} الساعة ${hora}';
	@override String get concordoCheckbox => 'لقد قرأت شروط الاستخدام وسياسة الخصوصية وأوافق عليهما.';
	@override String get aceitarContinuar => 'قبول الشروط والمتابعة';
	@override String get selecionarIdiomaTooltip => 'تغيير اللغة';
}

// Path: meus_croquis
class _Translations$meus_croquis$ar extends Translations$meus_croquis$pt_BR {
	_Translations$meus_croquis$ar._(TranslationsAr root) : this._root = root, super.internal(root);

	final TranslationsAr _root; // ignore: unused_field

	// Translations
	@override String get croquisTitulo => 'مخططاتي';
	@override String get croquisSubtitulo => 'التخزين دون إنترنت';
	@override String get croquisVazio => 'لم يتم حفظ أي مخطط تسلق دون إنترنت بعد.';
	@override String get croquisAbrirOffline => 'فتح دون إنترنت';
	@override String get croquisErroAbrir => 'خطأ في فتح الدليل دون إنترنت.';
	@override String get croquisExcluirTitulo => 'حذف؟';
	@override String croquisExcluirPergunta({required Object nome}) => 'هل تريد حذف الدليل المحفوظ دون إنترنت لـ ${nome}؟';
	@override String get croquisExcluidoToast => 'تم حذف الدليل.';
	@override String get croquisErroExcluirToast => 'خطأ في حذف الدليل.';
	@override String get croquisGuiaRemovidoToast => 'تمت إزالة الدليل من التخزين دون إنترنت.';
	@override String offlineSalvarComTamanho({required Object tamanho}) => 'حفظ دون إنترنت (${tamanho})';
	@override String get offlineSalvarSemTamanho => 'حفظ دون إنترنت';
	@override String get offlineModoOnlineTitulo => 'وضع الاتصال بالإنترنت';
	@override String get offlineModoOnlineDesc => 'أنت تتصفح عبر الإنترنت. احفظ الدليل الكامل لاستخدامه دون إشارة شبكة في موقع التسلق.';
	@override String offlineBaixandoPct({required Object pct}) => 'جارٍ التنزيل (${pct}%)...';
	@override String get offlineSalvarParaPedraTitulo => 'الحفظ لموقع التسلق؟';
	@override String offlineSalvarParaPedraCorpo({required Object nome}) => 'تذكّر: غالبًا لا توجد إشارة إنترنت عند الجدار الصخري. لعرض مخططات التسلق ودرجات الصعوبة لـ ${nome} دون اتصال، احفظ الدليل أولًا.';
	@override String get offlineSairSemSalvar => 'المغادرة دون حفظ';
	@override String get offlineSemConexaoTitulo => 'أنت غير متصل بالإنترنت';
	@override String offlineSemConexaoCorpo({required Object nome}) => 'هذا المحتوى جزء من مخطط ${nome}، وهو غير محفوظ دون إنترنت على جهازك بعد. أعد الاتصال بالإنترنت وحاول مرة أخرى لفتحه.';
	@override String get offlineAindaSemConexao => 'ما زلت غير متصل بالإنترنت. تحقق من شبكتك وحاول مرة أخرى.';
	@override String get offlineTentandoConectar => 'جارٍ إعادة الاتصال...';
	@override String get croquisExplorarBtn => 'استكشاف مخططات التسلق';
	@override String resumoArmazenamentoComTamanho({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(qtd,
		zero: 'لا توجد مخططات محفوظة • ${tamanho} على الجهاز',
		one: 'مخطط واحد (${qtd}) محفوظ • ${tamanho} على الجهاز',
		two: 'مخططان (${qtd}) محفوظان • ${tamanho} على الجهاز',
		few: '${qtd} مخططات محفوظة • ${tamanho} على الجهاز',
		many: '${qtd} مخططًا محفوظًا • ${tamanho} على الجهاز',
		other: '${qtd} مخطط محفوظ • ${tamanho} على الجهاز',
	);
	@override String resumoArmazenamentoSemTamanho({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(qtd,
		zero: 'لا توجد مخططات محفوظة على الجهاز',
		one: 'مخطط واحد (${qtd}) محفوظ على الجهاز',
		two: 'مخططان (${qtd}) محفوظان على الجهاز',
		few: '${qtd} مخططات محفوظة على الجهاز',
		many: '${qtd} مخططًا محفوظًا على الجهاز',
		other: '${qtd} مخطط محفوظ على الجهاز',
	);
	@override String get ordenarRecentes => 'المفتوحة مؤخرًا';
	@override String get ordenarMaiorTamanho => 'الأكبر حجمًا';
	@override String get ordenarAlfabetica => 'أبجديًا';
	@override String get selecionarBtn => 'تحديد';
	@override String get cancelarSelecaoBtn => 'إلغاء';
	@override String get selecionarTodosBtn => 'تحديد الكل';
	@override String get desmarcarTodosBtn => 'إلغاء التحديد';
	@override String selecionadosContagem({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(qtd,
		zero: 'لم يتم تحديد أي مخطط',
		one: 'تم تحديد مخطط واحد (${qtd})',
		two: 'تم تحديد مخططين (${qtd})',
		few: 'تم تحديد ${qtd} مخططات',
		many: 'تم تحديد ${qtd} مخططًا',
		other: 'تم تحديد ${qtd} مخطط',
	);
	@override String excluirLoteComTamanhoBtn({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(qtd,
		zero: 'حذف ${qtd} مخطط (تحرير ${tamanho})',
		one: 'حذف مخطط واحد (${qtd}) (تحرير ${tamanho})',
		two: 'حذف مخططين (${qtd}) (تحرير ${tamanho})',
		few: 'حذف ${qtd} مخططات (تحرير ${tamanho})',
		many: 'حذف ${qtd} مخططًا (تحرير ${tamanho})',
		other: 'حذف ${qtd} مخطط (تحرير ${tamanho})',
	);
	@override String excluirLoteSemTamanhoBtn({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(qtd,
		zero: 'حذف ${qtd} مخطط',
		one: 'حذف مخطط واحد (${qtd})',
		two: 'حذف مخططين (${qtd})',
		few: 'حذف ${qtd} مخططات',
		many: 'حذف ${qtd} مخططًا',
		other: 'حذف ${qtd} مخطط',
	);
	@override String get excluirLoteDialogoTitulo => 'حذف المخططات المحفوظة؟';
	@override String excluirLoteDialogoPerguntaComTamanho({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(qtd,
		zero: 'هل تريد حذف ${qtd} مخطط محفوظ وتحرير ${tamanho} على جهازك؟',
		one: 'هل تريد حذف مخطط واحد (${qtd}) محفوظ وتحرير ${tamanho} على جهازك؟',
		two: 'هل تريد حذف مخططين (${qtd}) محفوظين وتحرير ${tamanho} على جهازك؟',
		few: 'هل تريد حذف ${qtd} مخططات محفوظة وتحرير ${tamanho} على جهازك؟',
		many: 'هل تريد حذف ${qtd} مخططًا محفوظًا وتحرير ${tamanho} على جهازك؟',
		other: 'هل تريد حذف ${qtd} مخطط محفوظ وتحرير ${tamanho} على جهازك؟',
	);
	@override String excluirLoteDialogoPerguntaSemTamanho({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(qtd,
		zero: 'هل تريد حذف ${qtd} مخطط محفوظ من جهازك؟',
		one: 'هل تريد حذف مخطط واحد (${qtd}) محفوظ من جهازك؟',
		two: 'هل تريد حذف مخططين (${qtd}) محفوظين من جهازك؟',
		few: 'هل تريد حذف ${qtd} مخططات محفوظة من جهازك؟',
		many: 'هل تريد حذف ${qtd} مخططًا محفوظًا من جهازك؟',
		other: 'هل تريد حذف ${qtd} مخطط محفوظ من جهازك؟',
	);
	@override String excluirLoteSucessoComTamanhoToast({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(qtd,
		zero: 'تم حذف ${qtd} مخطط (تم تحرير ${tamanho}).',
		one: 'تم حذف مخطط واحد (${qtd}) (تم تحرير ${tamanho}).',
		two: 'تم حذف مخططين (${qtd}) (تم تحرير ${tamanho}).',
		few: 'تم حذف ${qtd} مخططات (تم تحرير ${tamanho}).',
		many: 'تم حذف ${qtd} مخططًا (تم تحرير ${tamanho}).',
		other: 'تم حذف ${qtd} مخطط (تم تحرير ${tamanho}).',
	);
	@override String excluirLoteSucessoSemTamanhoToast({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(qtd,
		zero: 'تم حذف ${qtd} مخطط.',
		one: 'تم حذف مخطط واحد (${qtd}).',
		two: 'تم حذف مخططين (${qtd}).',
		few: 'تم حذف ${qtd} مخططات.',
		many: 'تم حذف ${qtd} مخططًا.',
		other: 'تم حذف ${qtd} مخطط.',
	);
	@override String excluirLoteFalhaParcialToast({required Object falhas}) => 'تعذّر حذف بعض الأدلة (فشل ${falhas}).';
	@override String get croquiEmDownloadBloqueado => 'جارٍ التحديث الآن';
}

// Path: modalidades
class _Translations$modalidades$ar extends Translations$modalidades$pt_BR {
	_Translations$modalidades$ar._(TranslationsAr root) : this._root = root, super.internal(root);

	final TranslationsAr _root; // ignore: unused_field

	// Translations
	@override String get esportiva => 'رياضي';
	@override String get esportivas => 'رياضي';
	@override String get esportivasMinusculo => 'مسارات رياضية';
	@override String get movel => 'تقليدي';
	@override String get moveis => 'تقليدي';
	@override String get moveisMinusculo => 'مسارات تقليدية';
	@override String get movelTrad => 'تقليدي (Trad)';
	@override String get boulder => 'بولدر';
	@override String get boulders => 'بولدر';
	@override String get bouldersMinusculo => 'مسارات بولدر';
	@override String get multienfiada => 'متعدد المراحل';
	@override String get multienfiadas => 'متعدد المراحل';
	@override String get multiplasEnfiadasMinusculo => 'متعددة المراحل';
	@override String get paredao => 'جدار كبير / متعدد المراحل';
	@override String get highline => 'هايلاين';
	@override String get highlines => 'هايلاين';
	@override String get highlinesMinusculo => 'مسارات هايلاين';
	@override String get mista => 'مختلط';
	@override String get outro => 'أخرى';
	@override String get outras => 'أخرى';
	@override String get via => 'مسار';
	@override String get vias => 'مسارات';
	@override String get viasMinusculo => 'مسارات';
	@override String get escaladaMinusculo => 'مسار تسلق';
	@override String get escaladasMinusculo => 'مسارات تسلق';
	@override String get setorMinusculo => 'قطاع';
	@override String get setoresMinusculo => 'قطاعات';
	@override String get setoresCaixaAlta => 'القطاعات';
	@override String deTotal({required Object qtd, required Object total, required Object plural}) => '${qtd} من ${total} ${plural}';
	@override String get estiloAVista => 'من النظرة الأولى';
	@override String get estiloFlash => 'فلاش';
	@override String get estiloTrabalhado => 'بعد التدريب';
	@override String get estiloTentativa => 'محاولة';
	@override String get estiloGuiado => 'قيادي';
	@override String get estiloTopRope => 'حبل علوي';
	@override String get estiloSolo => 'فردي';
	@override String get estiloTentativaSingular => 'محاولة';
	@override String get estiloTentativaPlural => 'محاولات';
	@override String get esportivaMinusculo => 'مسار رياضي';
	@override String get movelMinusculo => 'مسار تقليدي';
	@override String get boulderMinusculo => 'بولدر';
	@override String get multienfiadaMinusculo => 'مسار متعدد المراحل';
	@override String get multienfiadasMinusculo => 'مسارات متعددة المراحل';
	@override String get highlineMinusculo => 'مسار هايلاين';
}

// Path: navegacao
class _Translations$navegacao$ar extends Translations$navegacao$pt_BR {
	_Translations$navegacao$ar._(TranslationsAr root) : this._root = root, super.internal(root);

	final TranslationsAr _root; // ignore: unused_field

	// Translations
	@override String get inicio => 'الرئيسية';
	@override String get explorar => 'استكشف';
	@override String get meusCroquis => 'المخططات';
	@override String get perfil => 'الملف';
	@override String get inicioCurto => 'الرئيسية';
	@override String get gps => 'GPS';
	@override String get mapaGlobalTitulo => 'الخريطة العالمية';
	@override String get qrTituloPagina => 'مسح رمز QR';
	@override String get qrAponteCamera => 'وجّه الكاميرا نحو رمز QR\nالخاص بالمستودع';
	@override String get gpsDesligadoUltimaConhecida => 'نظام GPS متوقف؛ يتم التوسيط على آخر موقع معروف لك.';
	@override String get gpsAtiveAparelho => 'فعّل نظام GPS في جهازك للتوسيط على موقعك الحالي.';
	@override String get gpsPermissaoNegada => 'تم رفض إذن الوصول إلى الموقع.';
	@override String get gpsSinalIndisponivel => 'تعذّر التقاط إشارة GPS في الوقت الحالي.';
}

// Path: perfil
class _Translations$perfil$ar extends Translations$perfil$pt_BR {
	_Translations$perfil$ar._(TranslationsAr root) : this._root = root, super.internal(root);

	final TranslationsAr _root; // ignore: unused_field

	// Translations
	@override String get escaladorPadrao => 'متسلق';
	@override String get editarBtn => 'تعديل الملف';
	@override String get metricaCadenas => 'الإنجازات';
	@override String get metricaTentativas => 'المحاولات';
	@override String get metricaPicos => 'مواقع التسلق';
	@override String get metricaVias => 'المسارات';
	@override String get entrarConta => 'تسجيل الدخول';
	@override String get minhaCaderneta => 'سجل التسلق';
	@override String get meusCroquisOffline => 'مخططاتي دون إنترنت';
	@override String get dadosPrivacidade => 'البيانات والخصوصية';
	@override String get sair => 'تسجيل الخروج';
	@override String get excluirConta => 'حذف الحساب';
	@override String get idCopiadoToast => 'تم نسخ المعرّف العام!';
	@override String get semConexaoExcluir => 'لا يوجد اتصال بالإنترنت. اتصل بالإنترنت لحذف حسابك.';
	@override String get erroExcluirConta => 'تعذّر حذف الحساب في الوقت الحالي.';
	@override String get dialogEditarTitulo => 'تعديل الملف الشخصي';
	@override String get alterarFoto => 'تغيير صورة الملف الشخصي';
	@override String get tirarFoto => 'التقاط صورة';
	@override String get escolherGaleria => 'الاختيار من المعرض';
	@override String get ajustarFotoTitulo => 'ضبط الصورة';
	@override String get ajustarFotoDica => 'اسحب وكبّر الصورة لضبطها داخل الدائرة';
	@override String get confirmarFotoBtn => 'استخدام الصورة';
	@override String get nomeAtletaLabel => 'اسم المتسلق';
	@override String get privacidadeTitulo => 'البيانات والخصوصية';
	@override String get privacidadeCorpo => 'سجل تسلقك خاص تمامًا. تستخدم الأصوات والتعليقات والتنبيهات معرّفك العام فقط دون كشف بيانات شخصية.';
	@override String get idPublicoLabel => 'معرّف المؤلف العام (NANOID)';
	@override String get copiarIdTooltip => 'نسخ المعرّف العام';
	@override String get sairPergunta => 'هل تريد تسجيل الخروج من حسابك؟';
	@override String get sairCorpo => 'يبقى سجل التسلق وتاريخ صعوداتك محفوظَين بأمان في حسابك ويعودان عند تسجيل الدخول مجددًا. وتبقى الكروكيات المحفوظة دون اتصال متاحة على هذا الجهاز.';
	@override String get completarTitulo => 'إكمال الملف الشخصي';
	@override String get avisoNomePublico => 'سيرى المستخدمون الآخرون هذا الاسم في مساهماتك وتعليقاتك وتصويتاتك.';
	@override String get usarAvatarPadrao => 'استخدام الصورة الرمزية الافتراضية لـ Aresta';
	@override String get clubeAssociacaoLabel => 'النادي أو الجمعية (اختياري)';
	@override String get clubeOutroLabel => 'اسم النادي أو الجمعية';
	@override String get clubePesquisarHint => 'ابحث عن نادٍ أو جمعية...';
	@override String get nomeObrigatorioErro => 'أدخل اسم العرض العام الخاص بك (حتى 50 حرفًا).';
	@override String get concluirCadastroBtn => 'حفظ ومتابعة';
	@override String get privacidadeZonaPerigo => 'منطقة الخطر';
	@override String get excluirIntroducaoTitulo => 'طلب حذف الحساب';
	@override String get excluirIntroducaoCorpo => 'لا يُحذف شيء فورًا. يتوقف حسابك مؤقتًا لمدة 7 أيام ويمكنك الإلغاء بتسجيل الدخول مجددًا. بعد ذلك يُحذف كل شيء نهائيًا ونرسل لك بريدًا للتأكيد.';
	@override String get excluirOQueSeraApagadoTitulo => 'ما الذي سيُحذف بعد 7 أيام';
	@override String get excluirPerdaEcossistema => 'الحساب والملف الشخصي والصورة (Aresta Climb وFixalog وEditor) — وتُغلق الجلسات فورًا.';
	@override String get excluirPerdaInteracoes => 'الأصوات والتعليقات والتنبيهات في التطبيق (تختفي خلال 30 دقيقة).';
	@override String get excluirPerdaCadernetaVazia => 'سجل التسلق الخاص بك في السحابة وعلى هذا الجهاز.';
	@override String excluirPerdaCadernetaComDados({required Object cadenas, required Object tentativas, required Object vias}) => 'سجل التسلق الخاص (${cadenas} إنجازات · ${tentativas} محاولات · ${vias} مسارات).';
	@override String get excluirOQuePermaneceTitulo => 'ما الذي يبقى';
	@override String get excluirPermaneceContribuicoes => 'المساهمات العامة على GitHub (رخصتا ODbL 1.0 وMPL 2.0) تبقى هناك.';
	@override String get excluirPermaneceCroquisOffline => 'تبقى المخططات المحفوظة دون إنترنت على هذا الجهاز.';
	@override String get excluirCheckboxCiencia => 'أدرك أن الحذف بعد 7 أيام لا يمكن التراجع عنه.';
	@override String get excluirInstrucaoNome => 'اكتب اسم ملفك الشخصي للتأكيد:';
	@override String get excluirInstrucaoPalavraChave => 'اكتب الكلمة أدناه للتأكيد:';
	@override String excluirCampoHint({required Object alvo}) => 'اكتب "${alvo}"';
	@override String get excluirBtnDefinitivo => 'جدولة الحذف خلال 7 أيام';
	@override String get excluirEmAndamento => 'جارٍ جدولة حذف الحساب...';
	@override String excluirAgendamentoConfirmado({required Object data}) => 'تمت جدولة الحذف. سيُحذف حسابك نهائيًا اعتبارًا من ${data}.';
	@override String get excluirSemContaAtiva => 'لا يوجد حساب مسجّل دخول نشط لحذفه.';
	@override String get excluirPerfilNaoEncontrado => 'تعذّر العثور على ملفك العام في السحابة. أكمل ملفك الشخصي أو حاول مجددًا.';
	@override String get carenciaTitulo => 'حذف الحساب مُجدوَل';
	@override String carenciaSubtitulo({required Object data}) => 'سيتم حذف حسابك نهائيًا اعتبارًا من ${data}.';
	@override String get carenciaCorpo => 'خلال فترة السماح البالغة 7 أيام، تبقى مساهماتك في التطبيق مخفية ويظل الوصول مقفلًا حتى تلغي الحذف أو تسجّل الخروج. سنرسل بريدًا للتأكيد عند اكتمال الحذف.';
	@override String get carenciaCancelarBtn => 'إلغاء الحذف والعودة إلى التطبيق';
	@override String get carenciaCancelando => 'جارٍ إلغاء الحذف...';
	@override String get carenciaSairBtn => 'تسجيل الخروج';
	@override String get carenciaContaJaExcluida => 'تم حذف هذا الحساب نهائيًا بالفعل ولا يمكن استعادته. سجّل الخروج لمتابعة استخدام التطبيق دون حساب.';
	@override String get carenciaSessaoExpirada => 'انتهت صلاحية جلستك. سجّل الخروج ثم ادخل مجددًا لإلغاء الحذف.';
	@override String get carenciaSemConexao => 'لا يوجد اتصال بالإنترنت. اتصل بالإنترنت لإلغاء الحذف أو سجّل الخروج.';
	@override String get carenciaErroTecnico => 'تعذّر إلغاء الحذف حاليًا. حاول مرة أخرى بعد قليل.';
	@override String get secaoContaEscaladas => 'الحساب والتسلقات';
	@override String get secaoAplicativoComunidade => 'التطبيق والمجتمع';
	@override String get conviteLoginSubtitulo => 'زامن سجل التسلق في السحابة وشارك بالتصويت على الدرجات والتنبيهات والتعليقات.';
}

// Path: pico
class _Translations$pico$ar extends Translations$pico$pt_BR {
	_Translations$pico$ar._(TranslationsAr root) : this._root = root, super.internal(root);

	final TranslationsAr _root; // ignore: unused_field

	// Translations
	@override String get compartilharTooltip => 'مشاركة موقع التسلق';
	@override String get excluirGuiaTooltip => 'حذف الدليل المحفوظ';
	@override String get buscarBoulderTooltip => 'البحث عن بولدر';
	@override String get buscarViaTooltip => 'البحث عن مسار تسلق';
	@override String get cardSetoresTitulo => 'القطاعات ومسارات التسلق';
	@override String get cardSetoresSubtitulo => 'استكشف القطاعات والمسارات والبولدر مع فلاتر وخرائط تفاعلية مدمجة';
	@override String get cardExplorarTitulo => 'استكشف المكان';
	@override String get cardExplorarSubtitulo => 'طرق الوصول والخرائط العامة للمخطط والطقس ومعلومات مفيدة.';
	@override String get cardRegrasTitulo => 'القواعد والتوصيات';
	@override String get cardRegrasSubtitulo => 'إرشادات السلوك البيئي وأساسيات السلامة وأخلاقيات التسلق وحسن التعايش.';
	@override String get cardComunidadeTitulo => 'المجتمع';
	@override String get cardComunidadeSubtitulo => 'الشبكات الاجتماعية ومجموعة WhatsApp والرعاة والأنشطة التجارية المحلية.';
	@override String get cardCreditosSubtitulo => 'تعرّف على المؤلفين والمساهمين وكلمات الشكر.';
	@override String get voltarMapaSetor => 'العودة إلى خريطة القطاع';
	@override String croquiPor({required Object autores}) => 'مخطط تسلق بواسطة ${autores}';
	@override String get infoLocal => 'معلومات الموقع';
	@override String get campoNome => 'الاسم';
	@override String get campoEstado => 'الولاية';
	@override String get maisInfoSecao => 'مزيد من المعلومات';
	@override String get mapasGerais => 'الخرائط العامة';
	@override String get nenhumElemento => 'لا توجد عناصر متاحة.';
	@override String get buscarBoulderHint => 'ابحث عن بولدر (مثل: V4) أو قطاع...';
	@override String get buscarEscaladaHint => 'ابحث عن مسار تسلق (مثل: 7a) أو قطاع...';
	@override String dificuldadePrefixo({required Object grau}) => 'درجة الصعوبة: ${grau}';
	@override String get ultimaAtualizacaoNaoInformada => 'آخر تحديث: غير محدد';
	@override String ultimaAtualizacaoHoje({required Object hora}) => 'آخر تحديث: اليوم الساعة ${hora}';
	@override String ultimaAtualizacaoOntem({required Object hora}) => 'آخر تحديث: أمس الساعة ${hora}';
	@override String ultimaAtualizacaoData({required Object data, required Object hora}) => 'آخر تحديث: ${data} الساعة ${hora}';
	@override String get subExplorarTitulo => 'استكشف الموقع';
	@override String get subIntroSubtitulo => 'نظرة عامة ومقدمة عن الموقع.';
	@override String get subSobreLocal => 'عن الموقع';
	@override String get subSobreLocalSubtitulo => 'تاريخ الموقع الجبلي وأولى عمليات فتح المسارات والخصائص المحلية.';
	@override String get subComoChegar => 'كيفية الوصول';
	@override String get subComoChegarSubtitulo => 'إرشادات الوصول والملاحة حتى قاعدة الجدار الصخري.';
	@override String get subAbrirMaps => 'فتح في Google Maps';
	@override String get subAbrirMapsSubtitulo => 'عرض الموقع ورسم مسار الوصول إلى موقع التسلق.';
	@override String get subExtrasSubtitulo => 'معلومات إضافية عن الموقع.';
	@override String get subComunidadeTitulo => 'المجتمع';
	@override String get subInformacoes => 'معلومات';
	@override String get subAssociacaoLocal => 'جمعية التسلق المحلية';
	@override String get subParceiros => 'الشركاء';
	@override String get subComercioLocal => 'المتاجر والخدمات المحلية';
	@override String get subApoieTitulo => 'ادعم موقع التسلق';
	@override String get subDoacaoPix => 'التبرع عبر Pix';
	@override String subDoacaoPixSubtitulo({required Object chave}) => 'ساهم في تمويل حلقات التثبيت وسلاسل الفولاذ المقاوم للصدأ.\nمفتاح Pix: ${chave}';
	@override String get subPixCopiadoToast => 'تم نسخ مفتاح Pix إلى الحافظة!';
	@override String get subProdutos => 'منتجات ومستلزمات الموقع';
	@override String get subPatrocinador => 'كن راعيًا';
	@override String get subPatrocinadorSubtitulo => 'اربط علامتك التجارية بشكل أخلاقي ومستدام برياضة التسلق.';
	@override String get subEnviarInfo => 'أرسل معلومة';
	@override String get subEnviarInfoSubtitulo => 'ساهم باقتراح مسارات جديدة أو تصحيحات لمخطط التسلق.';
	@override String get regrasTitulo => 'القواعد والتوصيات';
	@override String get regrasVazio => 'لا توجد قواعد محددة مسجلة لهذا الموقع حاليًا. يُرجى اتباع قواعد السلوك البيئي وأخلاقيات التسلق القياسية.';
	@override String get gpsEmBreve => 'ميزات GPS قريبًا';
	@override String get setorTituloPagina => 'القطاعات ومسارات التسلق';
	@override String get setorCompartilharTooltip => 'مشاركة القطاع';
	@override String get setorCompartilharGrupoTooltip => 'مشاركة المنطقة';
	@override String get setorNenhumSetorDisponivel => 'لا توجد قطاعات متاحة.';
	@override String get setorNenhumaViaDisponivel => 'لا توجد مسارات متاحة.';
	@override String get setorNenhumBoulderDisponivel => 'لا توجد مسارات بولدر متاحة.';
	@override String get setorNenhumSetorCadastrado => 'لا توجد قطاعات أو مسارات تسلق مسجلة لهذا الموقع حاليًا.';
	@override String get setorNenhumSetorFiltrado => 'لم يتم العثور على قطاعات تطابق الفلاتر المحددة.';
	@override String get setorNenhumaEscaladaFiltrada => 'لم يتم العثور على مسارات تسلق تطابق الفلاتر المحددة.';
	@override String get setorVerNoCroqui => 'عرض على المخطط';
	@override String setorAbrirCroquiSemantics({required Object nome}) => 'فتح مخطط التسلق لقطاع ${nome}';
	@override String get filtroPadrao => 'افتراضي';
	@override String get filtroPadraoMisto => 'افتراضي';
	@override String get filtroGrau => 'الدرجة';
	@override String get filtroGrauMisto => 'الدرجة';
	@override String get filtroAlfabetico => 'أبجدي';
	@override String get filtroLocalizacao => 'الموقع';
	@override String get filtroConquistaAutores => 'فاتحو المسارات (المجهّزون)';
	@override String get filtroApenasClassicas => 'الكلاسيكية فقط (★)';
	@override String get filtroClassicas => 'الكلاسيكية (★)';
	@override String get filtroModalidadeInativa => 'نوع تسلق غير مفعّل';
	@override String filtroTodosGrausFaixa({required Object min, required Object max}) => 'جميع الدرجات (من ${min} إلى ${max})';
	@override String get filtroTodosGraus => 'جميع الدرجات';
	@override String filtroGrauUnico({required Object grau}) => 'الدرجة: ${grau}';
	@override String filtroGrauFaixa({required Object min, required Object max}) => 'الدرجة: ${min} إلى ${max}';
	@override String get filtroConectorA => 'إلى';
	@override String get filtroFaixaGrauVias => 'نطاق الدرجات (المسارات)';
	@override String get filtroFaixaGrauBoulders => 'نطاق الدرجات (البولدر)';
	@override String get filtroFaixaGrau => 'نطاق الدرجات';
	@override String get filtroAddSetorOuGrupo => 'إضافة قطاع أو منطقة...';
	@override String get filtroAddSetor => 'إضافة قطاع...';
	@override String get filtroTodosSetoresGruposAdd => 'تمت إضافة جميع القطاعات والمناطق';
	@override String get filtroTodosSetoresAdd => 'تمت إضافة جميع القطاعات';
	@override String get filtroNenhumLocalAtual => 'لا توجد مواقع ضمن الفلاتر الحالية';
	@override String get filtroNenhumSetorAtual => 'لا توجد قطاعات ضمن الفلاتر الحالية';
	@override String get filtroAddConquistador => 'إضافة فاتح مسار...';
	@override String get filtroTodosConquistadoresAdd => 'تمت إضافة جميع فاتحي المسارات';
	@override String get filtroNenhumConquistadorAtual => 'لا يوجد فاتحو مسارات ضمن الفلاتر الحالية';
	@override String croquiMapasInterativosContagem({required Object n}) => 'المخططات التفاعلية (${n})';
	@override String get croquiAbrirMapaInterativo => 'فتح المخطط التفاعلي';
	@override String get croquiTituloPagina => 'مخطط تسلق تفاعلي';
	@override String get croquiMaisInfo => 'مزيد من المعلومات';
	@override String get croquiVerMapas => 'عرض الخرائط';
	@override String get croquiIrParaSetor => 'الانتقال إلى القطاع';
	@override String get croquiIrParaGrupo => 'الانتقال إلى المنطقة';
	@override String get croquiCentralizarTooltip => 'توسيط الصورة';
	@override String croquiPaginacaoDe({required Object atual, required Object total}) => '${atual} من ${total}';
	@override String get filtroSecaoFiltros => 'الفلاتر';
	@override String get filtroModalidadesTitulo => 'أنواع التسلق';
	@override String get setorNenhumaEscaladaFiltrosAtuais => 'لا توجد مسارات تسلق تطابق الفلاتر النشطة.';
	@override String filtrosAtivos({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(n,
		zero: 'لا فلاتر نشطة',
		one: 'فلتر واحد نشط',
		two: 'فلتران نشطان',
		few: '${n} فلاتر نشطة',
		many: '${n} فلترًا نشطًا',
		other: '${n} فلتر نشط',
	);
}

// Path: sistema
class _Translations$sistema$ar extends Translations$sistema$pt_BR {
	_Translations$sistema$ar._(TranslationsAr root) : this._root = root, super.internal(root);

	final TranslationsAr _root; // ignore: unused_field

	// Translations
	@override String get modoExperimentalAtivo => 'الوضع التجريبي مُفعّل';
	@override String get sair => 'خروج';
	@override String get sessaoPreviaEncerradaTitulo => 'انتهت جلسة المعاينة';
	@override String get sessaoPreviaEncerradaCorpo => 'انتهى الاتصال مع محرر سطح المكتب. نظرًا لأن وضع المعاينة مؤقت، استعدنا تلقائيًا كتالوج Aresta Climb الرسمي لتواصل التصفح.';
	@override String get faseBetaTitulo => 'مرحلة النسخة التجريبية المفتوحة';
	@override String get faseBetaIntro => 'Aresta Climb مبادرة مستقلة قيد التطوير النشط بالتعاون مع مجتمع المتسلقين.';
	@override String get faseBetaItem1Titulo => 'قطاعات ومخططات جديدة باستمرار';
	@override String get faseBetaItem1Corpo => 'تتوسع قاعدة بيانات المسارات والبولدر ومخططات التسلق والخرائط وتتجدد باستمرار.';
	@override String get faseBetaItem2Titulo => 'ميزات في تطور متواصل';
	@override String get faseBetaItem2Corpo => 'فلاتر متقدمة وأدوات ملاحة ثلاثية الأبعاد وتحسينات في الأداء قادمة في الطريق.';
	@override String get faseBetaItem3Titulo => 'بناء تشاركي مع المجتمع';
	@override String get faseBetaItem3Corpo => 'تجربتك الواقعية على الصخور أساسية لمساعدتنا على تحسين التفاصيل وتحديد الأولويات.';
	@override String get instagramOficial => 'حساب Instagram الرسمي';
	@override String get comunidadeWhatsapp => 'مجتمع WhatsApp';
	@override String get enviarSugestao => 'إرسال اقتراح';
	@override String rodapeVersaoBeta({required Object versao}) => 'Aresta Climb v${versao} (نسخة تجريبية مفتوحة)';
	@override String get atualizeParaBaixar => 'حدّث Aresta لمواصلة تنزيل ومزامنة مخططات التسلق.';
	@override String get atualizacaoRecomendada => 'تحديث مُوصى به: يتوفر إصدار جديد.';
	@override String get atualizar => 'تحديث';
	@override String get atualizacaoNecessaria => 'تحديث\nمطلوب';
	@override String get versaoAntigaCorpo => 'إصدار Aresta لديك قديم جدًا ولم يعد مدعومًا. لمواصلة استخدام التطبيق واستكشاف مخططات التسلق، يُرجى التحديث من المتجر.';
	@override String get atualizarAgora => 'التحديث الآن';
	@override String previaFalhaConectar({required Object codigo}) => 'تعذّر الاتصال بجلسة المعاينة "${codigo}".';
	@override String deepLinkNaoEncontrado({required Object uid}) => 'تعذّر العثور على المسار أو القطاع المطابق للرمز "${uid}". تحقق من اتصالك بالإنترنت أو نزّل موقع التسلق مسبقًا.';
	@override String get migracaoVerificando => 'جارٍ التحقق من الاتصال بالإنترنت...';
	@override String get migracaoBaixando => 'جارٍ تنزيل كتالوج مخططات التسلق المحدّث...';
	@override String get migracaoErro => 'تعذّر تحديث قاعدة البيانات. يُرجى التحقق من اتصالك بالإنترنت.';
	@override String get migracaoTitulo => 'تحديث قاعدة البيانات';
	@override String get migracaoCorpo => 'يتضمن هذا الإصدار الجديد من التطبيق تحديثات هيكلية في كتالوج مخططات التسلق ويحتاج إلى المزامنة عبر الإنترنت مرة واحدة.';
	@override String get migracaoTentarNovamente => 'إعادة المحاولة';
	@override String get confirmarPreviaTitulo => 'الدخول إلى الوضع التجريبي؟';
	@override String confirmarPreviaCorpo({required Object alvo}) => 'أنت على وشك توصيل التطبيق بالجلسة أو الخادم التجريبي "${alvo}". هل تريد المتابعة؟';
}

// Path: traducao_croqui
class _Translations$traducao_croqui$ar extends Translations$traducao_croqui$pt_BR {
	_Translations$traducao_croqui$ar._(TranslationsAr root) : this._root = root, super.internal(root);

	final TranslationsAr _root; // ignore: unused_field

	// Translations
	@override String get traduzidoPorIa => 'مترجم بالذكاء الاصطناعي';
	@override String get traducaoDesatualizada => 'قد تكون الترجمة قديمة';
	@override String get verOriginal => 'عرض النص الأصلي';
	@override String get verTraducao => 'عرض الترجمة';
	@override String originalEm({required Object idioma}) => 'الأصلي (${idioma})';
	@override String get seloIaComAcao => 'مترجم بالذكاء الاصطناعي · عرض النص الأصلي';
	@override String get seloDesatualizadaComAcao => 'قد تكون الترجمة قديمة · عرض النص الأصلي';
	@override String seloExibindoOriginalComAcao({required Object idioma}) => 'الأصلي (${idioma}) · عرض الترجمة';
}

// Path: via
class _Translations$via$ar extends Translations$via$pt_BR {
	_Translations$via$ar._(TranslationsAr root) : this._root = root, super.internal(root);

	final TranslationsAr _root; // ignore: unused_field

	// Translations
	@override String get classica => 'كلاسيكية';
	@override String get grauMaximo => 'أقصى درجة صعوبة';
	@override String get grauOficial => 'الدرجة الرسمية';
	@override String get consensoComunidade => 'إجماع المجتمع';
	@override String get semVotos => 'لا توجد أصوات بعد';
	@override String nAvaliacoes({required Object n}) => '${n} تقييم';
	@override String distribuicaoVotos({required Object n}) => 'توزيع الأصوات (${n})';
	@override String get grauJustoCurto => 'عادلة';
	@override String get grauJustoZero => 'درجة عادلة (0)';
	@override String grauJustoComNota({required Object grau}) => 'عادلة (${grau})';
	@override String get registreParaAvaliar => 'سجّل صعودك لتقييم درجة الصعوبة';
	@override String confirmamGrauPct({required Object pct}) => '${pct}% يؤكدون الدرجة';
	@override String sugeremGrauPct({required Object pct, required Object sinal}) => '${pct}% يقترحون ${sinal}';
	@override String linhaNumero({required Object n}) => 'الخط #${n}';
	@override String get verNoCroquiInterativo => 'عرض على المخطط التفاعلي';
	@override String get compartilharTooltip => 'مشاركة مسار التسلق';
	@override String get reportarAlertaTooltip => 'الإبلاغ عن تنبيه سلامة';
	@override String get alertaRegistradoToast => 'تم تسجيل تنبيه السلامة!';
	@override String get comentarioAtualizadoToast => 'تم تحديث التعليق!';
	@override String get comentarioExcluidoToast => 'تم حذف التعليق.';
	@override String ancoragemPrefixo({required Object tipo}) => 'محطة الإرساء: ${tipo}';
	@override String enfiadasContagem({required Object n}) => 'المراحل (${n})';
	@override String protecoesAbrev({required Object n}) => '${n} نقاط تثبيت';
	@override String movelPrefixo({required Object equip}) => 'معدات تقليدية: ${equip}';
	@override String get historicoConquista => 'التاريخ وفتح المسار';
	@override String get conquistadores => 'فاتحو المسار / المجهّزون';
	@override String get abertura => 'تاريخ الفتح';
	@override String get manutencao => 'الصيانة وإعادة التجهيز';
	@override String apoieManutencaoPix({required Object chave}) => 'ادعم الصيانة (نسخ Pix: ${chave})';
	@override String get pixManutencaoCopiadoToast => 'تم نسخ مفتاح Pix إلى الحافظة!';
	@override String videosBetasContagem({required Object n}) => 'مقاطع فيديو وبيتا (${n})';
	@override String betasComunidadeContagem({required Object n}) => 'ملاحظات فنية (بيتا) من المجتمع (${n})';
	@override String get editarComentarioTooltip => 'تعديل التعليق';
	@override String get excluirComentarioTooltip => 'حذف التعليق';
	@override String get editarComentarioTitulo => 'تعديل التعليق';
	@override String get editarComentarioSubtitulo => 'حدّث ملاحظتك أو البيتا العامة لهذا المسار.';
	@override String get excluirComentarioTitulo => 'حذف التعليق؟';
	@override String get excluirComentarioCorpo => 'سيتم حذف تعليقك العام نهائيًا من هذا المسار.';
	@override String get projeto => 'مشروع';
	@override String mediaPrefixo({required Object media}) => 'المتوسط ${media}';
	@override String artificialLivre({required Object art, required Object livre}) => 'تسلق صناعي ${art} (${livre} حر)';
	@override String artificialPuro({required Object art}) => 'تسلق صناعي ${art}';
	@override String get guiaOficialConquistador => 'الدليل الرسمي / فاتح المسار';
	@override String get specExtensao => 'الطول';
	@override String get specParede => 'ميل الجدار';
	@override String get specExposicao => 'مستوى التعرض';
	@override String get specEnfiadas => 'المراحل';
	@override String get specComprimento => 'الطول الكلي';
	@override String get specMaiorEnfiada => 'أطول مرحلة';
	@override String get specDuracao => 'المدة';
	@override String get specTipo => 'النوع';
	@override String get specDistancia => 'المسافة';
	@override String get specAltura => 'الارتفاع';
	@override String get specProtecoes => 'نقاط التثبيت';
	@override String get secaoDescricao => 'الوصف';
	@override String get secaoPecasMoveis => 'المعدات التقليدية';
	@override String get secaoRackEquipamento => 'العتاد والمعدات';
	@override String get secaoDescricaoAcesso => 'وصف الوصول';
	@override String get secaoDescricaoAncoragem => 'وصف محطة الإرساء';
	@override String enfiadaNumero({required Object n}) => 'المرحلة ${n}';
	@override String betaEmOrigem({required Object origem}) => 'بيتا على ${origem}';
	@override String get assistirVideoBeta => 'مشاهدة فيديو بيتا';
	@override String get video => 'فيديو';
	@override String get consensoEmFormacao => 'قيد التشكّل';
	@override String minimoVotosConsenso({required Object minimo, required Object atual}) => 'الحد الأدنى ${minimo} أصوات (${atual}/${minimo})';
}

// Path: comunidade.timeResumos
class _Translations$comunidade$timeResumos$ar extends Translations$comunidade$timeResumos$pt_BR {
	_Translations$comunidade$timeResumos$ar._(TranslationsAr root) : this._root = root, super.internal(root);

	final TranslationsAr _root; // ignore: unused_field

	// Translations
	@override String get eduardo => 'طوّر تجربة تطبيق Aresta — بما في ذلك الكرة الأرضية التفاعلية ثلاثية وثنائية الأبعاد وخرائط الاستكشاف دون إنترنت، والتنقل بين مواقع التسلق والقطاعات والمخططات، وملف المتسلق وسجل التسلق، وتنبيهات السلامة المجتمعية، ودعم اللغات المتعددة، وطبقات الطقس والحرائق.';
	@override String get evandro => 'قاد التسويق والترويج ونمو مشروع Aresta — من خلال إدارة حسابي Instagram وLinkedIn، وإنشاء الصفحة التعريفية arestaclimb.com، وتوثيق توجه المنتج وملفات المتسلقين، وتأليف دراسة Aresta Intelligence حول أنواع المستخدمين والآفاق المستقبلية.';
	@override String get lorena => 'صاغت الهوية البصرية وتصميم واجهة تطبيق Aresta — عبر تحديد لوحة الألوان، وإنشاء النموذج الأولي الذي أسّس المظهر الحالي للتطبيق، وقيادة جولة ثانية من النماذج لتحسين سهولة الاستخدام، وتقديم مقترحات تصميم مستمرة في جميع أنحاء التطبيق.';
	@override String get renato => 'صمّم البنية التقنية المتكاملة لمنظومة Aresta — من خلال تطوير محرك المزامنة دون إنترنت، وعقود البيانات وواجهات البرمجة، وخدمات الخادم، ومحرر مخططات التسلق لسطح المكتب والويب، ومسارات الأتمتة لكتالوج التسلق والتكامل المستمر.';
}

/// The flat map containing all translations for locale <ar>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on TranslationsAr {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'alerta.prefixoSemantics' => ({required Object rotulo}) => 'تنبيه: ${rotulo}',
			'alerta.faunaTitulo' => 'حياة برية',
			'alerta.faunaDesc' => 'نحل أو دبابير أو ثعابين أو طيور تعشّش أو حيوانات أخرى على المسار.',
			'alerta.rochaInstavelTitulo' => 'صخرة أو قبضة غير مستقرة',
			'alerta.rochaInstavelDesc' => 'كتلة صخرية مفككة أو شريحة مجوّفة خطرة أو قبضة على وشك الكسر.',
			'alerta.protecaoPrecariaTitulo' => 'نقطة تثبيت غير آمنة',
			'alerta.protecaoPrecariaDesc' => 'حلقة تثبيت مرتخية أو تآكل شديد أو محطة إرساء تالفة.',
			'alerta.exposicaoTitulo' => 'تعرض عالٍ للسقوط (E4+)',
			'alerta.exposicaoDesc' => 'مقطع مكشوف خطير (E4+) أو خطر السقوط على الأرض أو تباعد كبير بين نقاط التثبيت.',
			'alerta.criadoPorVoce' => 'أبلغتَ عنه',
			'alerta.confirmadoMaisUm' => 'مؤكّد (+1)',
			'alerta.reportadoPorEm' => ({required Object autor, required Object data, required Object n}) => 'أبلغ عنه ${autor} في ${data} • مؤكّد ${n}×',
			'alerta.entreParaConfirmar' => 'سجّل الدخول إلى حسابك من تبويب الملف لتأكيد هذا التنبيه أو تحديثه.',
			'alerta.aindaEstaLa' => 'هل ما زال موجودًا؟',
			'alerta.naoJaResolveu' => 'لا، تم حلّه',
			'alerta.reportadoPorVoceCheck' => '✓ أبلغتَ عنه',
			'alerta.confirmadoPorVoceCheck' => '✓ أكّدتَه',
			'alerta.simAindaEstaLa' => 'نعم، ما زال موجودًا',
			'alerta.editarBtn' => 'تعديل التنبيه',
			'alerta.excluirBtn' => 'حذف التنبيه',
			'alerta.resolvidoToast' => 'تم تعيين التنبيه كمحلول.',
			'alerta.resolvidoNaViaToast' => ({required Object nome}) => 'تم تعيين التنبيه في ${nome} كمحلول.',
			'alerta.atualizadoToast' => 'تم تحديث التنبيه!',
			'alerta.falhaAtualizarToast' => 'تعذّر تحديث هذا التنبيه.',
			'alerta.excluidoToast' => 'تم حذف التنبيه.',
			'alerta.editarModalTitulo' => 'تعديل تنبيه على المسار',
			'alerta.reportarModalTitulo' => 'الإبلاغ عن تنبيه على المسار',
			'alerta.editarModalSub' => 'حدّث فئة أو تفاصيل تنبيه السلامة هذا.',
			'alerta.reportarModalSub' => 'نبّه المتسلقين الآخرين حول المخاطر المباشرة على هذا الخط.',
			'alerta.detalheLabel' => 'ملاحظة سريعة (اختياري)',
			'alerta.detalheHint' => 'مثال: خلية نحل بالقرب من نقطة التثبيت الثالثة',
			'alerta.enviarBtn' => 'إرسال التنبيه',
			'alerta.excluirModalTitulo' => 'حذف التنبيه؟',
			'alerta.excluirModalCorpo' => 'ستتم إزالة تنبيه السلامة هذا نهائيًا من المسار.',
			'alerta.resolvidoStatus' => 'تم الحل',
			'alerta.marcarResolvido' => 'تعيين كمحلول',
			'alerta.ativoConfirmacoes' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(n, zero: 'نشط • بدون تأكيدات', one: 'نشط • تأكيد واحد', two: 'نشط • تأكيدان', few: 'نشط • ${n} تأكيدات', many: 'نشط • ${n} تأكيدًا', other: 'نشط • ${n} تأكيد', ), 
			'auth.entrarTitulo' => 'تسجيل الدخول إلى حسابك',
			'auth.entrarSubtitulo' => 'سجّل الدخول دون كلمة مرور باستخدام حسابك الاجتماعي أو عبر رمز من 6 أرقام يُرسل بالبريد الإلكتروني لمزامنة سجل التسلق.',
			'auth.continuarGoogle' => 'المتابعة باستخدام Google',
			'auth.continuarApple' => 'المتابعة باستخدام Apple',
			'auth.continuarEmail' => 'المتابعة بالبريد الإلكتروني',
			'auth.voltarOpcoesLogin' => 'خيارات دخول أخرى',
			'auth.emailLabel' => 'البريد الإلكتروني',
			'auth.aguardeSegundos' => ({required Object s}) => 'انتظر ${s} ث',
			'auth.receberCodigoEmail' => 'إرسال الرمز عبر البريد الإلكتروني',
			'auth.codigo6DigitosLabel' => 'رمز الدخول',
			'auth.confirmarCodigo' => 'تأكيد الرمز',
			'auth.reenviarComSegundos' => ({required Object s}) => 'إعادة إرسال الرمز (${s} ث)',
			'auth.reenviarCodigo' => 'إعادة إرسال الرمز',
			'auth.usarOutroEmail' => 'استخدام بريد إلكتروني آخر',
			'auth.limiteTemporario' => ({required Object s}) => 'تم الوصول إلى الحد المؤقت. انتظر ${s} ث لطلب رمز آخر.',
			'auth.codigoEnviadoPara' => ({required Object email}) => 'أرسلنا رمز دخول إلى ${email}. تحقق من صندوق الوارد والرسائل غير المرغوب فيها.',
			'auth.erroEnviarCodigo' => 'تعذّر إرسال رمز الدخول. يُرجى المحاولة مرة أخرى.',
			'auth.erroValidarCodigo' => 'تعذّر التحقق من رمز الدخول. يُرجى المحاولة مرة أخرى.',
			'auth.erroGoogle' => 'تعذّر تسجيل الدخول باستخدام Google. يُرجى المحاولة مرة أخرى.',
			'auth.semContaGoogleDispositivo' => 'لم يتم العثور على حساب Google على هذا الجهاز. أضف حساب Google من إعدادات الجهاز أو سجّل الدخول برمز البريد الإلكتروني.',
			'auth.erroApple' => 'تعذّر تسجيل الدخول باستخدام Apple. يُرجى المحاولة مرة أخرى.',
			'auth.semConexao' => 'لا يوجد اتصال بالإنترنت. تحقق من الإشارة وحاول مرة أخرى.',
			'auth.srvChaveInvalida' => 'مفتاح الوصول للخادم غير صالح. يُرجى المحاولة مرة أخرى.',
			'auth.srvCodigoExpirado' => 'رمز الدخول منتهي الصلاحية أو غير صالح.',
			'auth.srvEmailInvalido' => 'أدخل عنوان بريد إلكتروني صالحًا.',
			'auth.srvProvedorDesabilitado' => 'مزوّد المصادقة غير مُفعّل على الخادم.',
			'auth.srvCredencialInvalida' => 'تعذّر التحقق من بيانات الاعتماد الأصلية على الخادم.',
			'auth.srvLimiteEnvio' => 'تم الوصول إلى حد إرسال الرموز. انتظر قليلًا ثم حاول مرة أخرى.',
			'auth.srvSessaoExpirada' => 'انتهت صلاحية جلستك. يُرجى تسجيل الدخول مرة أخرى.',
			'auth.srvContaSuspensa' => 'تم تعليق هذا الحساب أو تعطيله.',
			'auth.srvCancelado' => 'تم إلغاء تسجيل الدخول من قِبل المتسلق.',
			'auth.validacaoCodigo6Digitos' => 'أدخل الرمز الرقمي المكوّن من 6 إلى 8 أرقام المرسل عبر البريد الإلكتروني.',
			'auth.servicoIndisponivel' => 'خدمة المصادقة غير متاحة حاليًا.',
			'auth.srvCooldownApos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(n, zero: 'لأسباب أمنية، يمكنك طلب رمز جديد الآن.', one: 'لأسباب أمنية، يمكنك طلب رمز جديد بعد ثانية واحدة.', two: 'لأسباب أمنية، يمكنك طلب رمز جديد بعد ثانيتين.', few: 'لأسباب أمنية، يمكنك طلب رمز جديد بعد ${n} ثوانٍ.', many: 'لأسباب أمنية، يمكنك طلب رمز جديد بعد ${n} ثانية.', other: 'لأسباب أمنية، يمكنك طلب رمز جديد بعد ${n} ثانية.', ), 
			'auth.srvCooldownCada' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(n, zero: 'لأسباب أمنية، يمكنك طلب رمز جديد الآن.', one: 'لأسباب أمنية، يمكنك طلب رمز جديد مرة واحدة كل ثانية.', two: 'لأسباب أمنية، يمكنك طلب رمز جديد مرة واحدة كل ثانيتين.', few: 'لأسباب أمنية، يمكنك طلب رمز جديد مرة واحدة كل ${n} ثوانٍ.', many: 'لأسباب أمنية، يمكنك طلب رمز جديد مرة واحدة كل ${n} ثانية.', other: 'لأسباب أمنية، يمكنك طلب رمز جديد مرة واحدة كل ${n} ثانية.', ), 
			'caderneta.estatClimaTituloPagina' => 'مصادر الطقس والتحقق من دقتها',
			'caderneta.estatClimaSubtituloHeroi' => 'تخضع دقة طبقة الطقس والحرائق للتحقق مقابل محطات الأرصاد الجوية (INMET) ومقاييس المطر (CEMADEN). لن ننشر نسبة دقة إلا عندما يصبح بالإمكان التحقق منها وإعادة إنتاجها من البيانات.',
			'caderneta.estatClimaSecaoFontesTitulo' => 'مصادر البيانات المستخدمة',
			'caderneta.estatClimaGrupoFontesMeteo' => '4 مصادر للأرصاد الجوية ومقاييس المطر والرادار والحرائق',
			'caderneta.estatClimaGrupoFontesNasa' => '3 موارد عامة من مهمات NASA',
			'caderneta.estatClimaFonteRainViewerDesc' => 'فسيفساء رادارات دوبلر الأرضية ذات الأولوية (z=7، بدقة ~1.1 كم/بكسل) وقناع تغطية المحطات لتحديد خلايا المطر الحملية الفعلية.',
			'caderneta.estatClimaFonteCemadenDesc' => 'الشبكة الوطنية لمقاييس المطر الآلية الأرضية بقراءات فعلية كل 10 دقائق، بما في ذلك الأمطار المنخفضة تحت شعاع الرادار.',
			'caderneta.estatClimaFonteInpeDesc' => 'برنامج BDQueimadas من INPE للرصد اليومي لبؤر الحرائق عبر النظم البيئية البرازيلية.',
			'caderneta.estatClimaFonteFirmsDesc' => 'مستشعرات حرارية مدارية VIIRS (375 م) و MODIS (1 كم) على متن مهمات Suomi NPP، NOAA-20، Aqua/Terra.',
			'caderneta.estatClimaFonteSrtmDesc' => 'بيانات Shuttle Radar Topography Mission (بدقة 30 م مُعالجة مسبقًا دون إنترنت + Supabase) للارتفاع الحقيقي وتظليل التضاريس وخطوط الكنتور.',
			'caderneta.estatClimaFonteBlueMarbleDesc' => 'صور رصد الأرض NASA Blue Marble Next Generation المستخدمة في نسيج القمر الصناعي للكرة الأرضية.',
			'caderneta.estatClimaAvisoFinal' => 'تؤثر المناخات الدقيقة للجدار وتسرّب المياه في الشقوق واتجاه الشمس والرياح المحلية في جفاف الصخور الفعلي. قيّم الظروف دائمًا على أرض الواقع.',
			'caderneta.tituloPagina' => 'سجل التسلق',
			'caderneta.ascensaoAtualizadaToast' => 'تم تحديث الصعود في سجل التسلق!',
			'caderneta.viaIndisponivelOffline' => 'هذا المسار غير متاح دون إنترنت حاليًا.',
			'caderneta.totalCadenas' => 'إجمالي الإنجازات',
			'caderneta.taxaAVistaFlash' => 'نسبة النظرة الأولى / الفلاش',
			'caderneta.maiorGrauVias' => 'أصعب مسار',
			'caderneta.maiorGrauBoulders' => 'أصعب بولدر',
			'caderneta.piramideTitulo' => 'هرم درجات الصعوبة',
			'caderneta.nenhumaAscensaoModalidade' => 'لم يتم تسجيل أي صعود في هذا النوع من التسلق بعد.',
			'caderneta.historicoContagem' => ({required Object n}) => 'سجل الصعودات (${n})',
			'caderneta.meusAlertasContagem' => ({required Object n}) => 'تنبيهاتي على الصخور (${n})',
			'caderneta.nenhumaAscensaoAinda' => 'لا توجد صعودات مسجلة بعد',
			'caderneta.nenhumaAscensaoSub' => 'ستظهر هنا إنجازاتك المسجلة من صفحات المسارات.',
			'caderneta.editarAscensaoTooltip' => 'تعديل الصعود',
			'caderneta.excluirAscensaoTooltip' => 'حذف الصعود',
			'caderneta.excluirAscensaoTitulo' => 'حذف الصعود؟',
			'caderneta.excluirAscensaoCorpo' => 'سيؤدي هذا الإجراء إلى إزالة هذا السجل الرياضي نهائيًا من سجل التسلق الخاص بك.',
			'caderneta.estiloEsportivoLabel' => 'أسلوب التسلق',
			'caderneta.tentativasPegasLabel' => 'عدد المحاولات',
			'caderneta.dataAscensaoLabel' => 'تاريخ الصعود',
			'caderneta.notasPrivadasLabel' => 'ملاحظات خاصة (نقطة الحسم / بيتا)',
			'caderneta.notasPrivadasHint' => 'مثال: خطاف كعب يسار عند نقطة التثبيت الثالثة، أحضر شريط تمديد طويل...',
			'caderneta.cadenaSalvaToast' => 'تم حفظ الإنجاز في سجل التسلق!',
			'caderneta.tentativaSalvaToast' => 'تم حفظ المحاولة في سجل التسلق!',
			'caderneta.contribuicaoPublica' => 'مساهمة عامة',
			'caderneta.percepcaoGrau' => 'كيف وجدت درجة صعوبة المسار؟',
			'caderneta.betaOpcionalLabel' => 'ملاحظات فنية (بيتا) للمجتمع (اختياري)',
			'caderneta.betaOpcionalHint' => 'مثال: استخدم شريطًا طويلًا عند نقطة التثبيت 3؛ تسلسل مريح من اليسار عند أصعب نقطة.',
			'caderneta.conecteParaContribuir' => 'سجّل الدخول من تبويب الملف لإرسال تقييمات درجات الصعوبة والملاحظات الفنية العامة إلى الدليل المجتمعي.',
			'caderneta.editarModalTitulo' => 'تعديل الصعود',
			'caderneta.registrarModalTitulo' => 'تسجيل صعود',
			'caderneta.salvarEContribuir' => 'حفظ الإنجاز ومشاركة البيتا',
			'caderneta.salvarNaCaderneta' => 'حفظ في سجل التسلق',
			'caderneta.encadenadaEm' => ({required Object data, required Object estilo}) => 'تم الإنجاز في ${data} (${estilo})',
			'caderneta.tentativaEm' => ({required Object data}) => 'محاولة في ${data}',
			'caderneta.novaAscensaoBtn' => 'تسجيل صعود / محاولة جديدة',
			'caderneta.registrarCadenaBtn' => 'تسجيل إنجاز / محاولة',
			'caderneta.verNaCaderneta' => 'عرض في سجل التسلق',
			'caderneta.votoGrauSomenteCadena' => 'سجّل إنجازًا كاملًا (من النظرة الأولى أو فلاش أو بعد التدريب) للتصويت على درجة صعوبة المسار.',
			'clima.seco' => 'جاف',
			'clima.possivelmenteUmido' => 'رطب محتمل',
			'clima.rochaSecaSemChuva' => 'جاف على الأرجح · لا أمطار قريبة (4 أيام)',
			'clima.chuvaProximaHoje' => ({required Object data}) => 'أمطار قريبة اليوم (${data})',
			'clima.notaJanelaQuatroDias' => 'نافذة احترازية مدتها 4 أيام تُعاد ضبطها مع كل هطول أمطار في المنطقة. افحص حالة الصخور دائمًا في الموقع.',
			'clima.notaEstimativaSatelite' => 'مبني على مقاييس المطر والرادار — قد يختلف تسرّب المياه المحلي.',
			'clima.semMedicao' => 'لا توجد قياسات',
			'clima.notaSemMedicao' => 'لم يسجّل أي مقياس مطر أو رادار أمطارًا في هذا الموقع. افحص حالة الصخور في الموقع.',
			'clima.historicoTitulo' => 'الأمطار المقاسة خلال آخر 14 يومًا',
			'clima.historicoTotal' => ({required Object mm, required Object medidos, required Object dias}) => '${mm} مم خلال ${medidos} من أصل ${dias} يومًا مقاسًا',
			'clima.historicoMaiorDia' => ({required Object mm, required Object data}) => 'أكثر يوم هطولًا: ${mm} مم (${data})',
			'clima.historicoFonte' => ({required Object estacao, required Object km}) => 'مقياس مطر CEMADEN • ${estacao} • ${km} كم',
			'clima.historicoSemPluviometro' => 'لا يوجد مقياس مطر قريب — السجل غير متاح لهذا الموقع',
			'clima.historicoEmFormacao' => ({required Object data}) => 'جارٍ تكوين السجل منذ ${data}',
			'clima.historicoAindaIndisponivel' => 'سجل الأمطار المقاسة غير متاح بعد لهذا الموقع.',
			'clima.historicoAtualizadoEm' => ({required Object data}) => 'مُحدَّث في ${data}',
			'clima.historicoDiaSemMedicao' => 'الأيام المظللة بخطوط: بلا قياس',
			'clima.chuva24h' => ({required Object mm}) => 'آخر 24 ساعة: ${mm} مم',
			'clima.historicoResumoCompacto' => ({required Object mm}) => '${mm} مم مقاسة خلال 14 يومًا',
			'clima.chuvaFraca' => 'مطر خفيف',
			'clima.chuvaModerada' => 'مطر متوسط',
			'clima.chuvaForte' => 'مطر غزير',
			'clima.tempestadeSevera' => 'عاصفة شديدة',
			'clima.focoIsolado' => 'بؤرة حرارية معزولة',
			'clima.focoQueimada' => 'بؤرة حريق نباتات',
			'clima.incendioAtivo' => 'حريق نشط',
			'clima.incendioSevero' => 'حريق شديد',
			'clima.contagemDias' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(n, zero: '0 يوم', one: 'يوم واحد', two: 'يومان', few: '${n} أيام', many: '${n} يومًا', other: '${n} يوم', ), 
			'clima.chuvaProximaDias' => ({required num n, required Object data}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(n, zero: 'أمطار قريبة اليوم (${data})', one: 'أمطار قريبة منذ يوم واحد (${data})', two: 'أمطار قريبة منذ يومين (${data})', few: 'أمطار قريبة منذ ${n} أيام (${data})', many: 'أمطار قريبة منذ ${n} يومًا (${data})', other: 'أمطار قريبة منذ ${n} يوم (${data})', ), 
			'compartilhamento.confiraPico' => ({required Object pico, required Object loc, required Object url}) => 'اطّلع على مخطط تسلق ${pico}${loc} في Aresta:\n${url}',
			'compartilhamento.confiraGrupo' => ({required Object grupo, required Object pico, required Object url}) => 'اطّلع على ${grupo} في ${pico} على Aresta:\n${url}',
			'compartilhamento.confiraSetor' => ({required Object setor, required Object pico, required Object url}) => 'اطّلع على ${setor} في ${pico} على Aresta:\n${url}',
			'compartilhamento.confiraEscalada' => ({required Object via, required Object grau, required Object setor, required Object pico, required Object url}) => 'اطّلع على ${via}${grau}${setor} في ${pico} على Aresta:\n${url}',
			'compartilhamento.modalTitulo' => 'مشاركة',
			'compartilhamento.modalSubtitulo' => 'اختر بين بطاقة مرئية للقصص (Stories) أو رابط قابل للنقر',
			'compartilhamento.btnImagemStories' => 'مشاركة صورة (Stories)',
			'compartilhamento.btnLinkRapido' => 'مشاركة رابط (WhatsApp)',
			'compartilhamento.linkCopiadoParaStoriesToast' => 'تم نسخ الرابط! الصقه في ملصق الرابط في القصص (Stories) إذا أردت.',
			'compartilhamento.acaoToastCaderneta' => 'مشاركة',
			'compartilhamento.seloAscensaoTooltip' => 'مشاركة الإنجاز',
			'compartilhamento.cardTipoPico' => 'موقع تسلق',
			'compartilhamento.cardTipoGrupo' => 'مجموعة قطاعات',
			'compartilhamento.cardTipoSetor' => 'قطاع تسلق',
			'compartilhamento.cardFaixaGraus' => ({required Object faixa}) => 'درجات الصعوبة ${faixa}',
			'compartilhamento.cardContagemSetores' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(n, zero: 'لا توجد قطاعات', one: 'قطاع واحد', two: 'قطاعان', few: '${n} قطاعات', many: '${n} قطاعًا', other: '${n} قطاع', ), 
			'compartilhamento.cardContagemEscaladas' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(n, zero: 'لا توجد مسارات تسلق', one: 'مسار تسلق واحد', two: 'مسارا تسلق', few: '${n} مسارات تسلق', many: '${n} مسار تسلق', other: '${n} مسار تسلق', ), 
			'comum.seletorIdiomaTitulo' => 'لغة التطبيق',
			'comum.seletorIdiomaSubtitulo' => 'اختر اللغة المعروضة في جميع شاشات Aresta Climb.',
			'comum.seletorIdiomaTooltip' => 'تبديل لغة التطبيق',
			'comum.voltar' => 'رجوع',
			'comum.segureParaInicio' => 'اضغط مطولًا للعودة إلى الرئيسية',
			'comum.fechar' => 'إغلاق',
			'comum.cancelar' => 'إلغاء',
			'comum.cancelarCaixaAlta' => 'إلغاء',
			'comum.salvar' => 'حفظ',
			'comum.salvarAlteracoes' => 'حفظ التغييرات',
			'comum.excluir' => 'حذف',
			'comum.excluirCaixaAlta' => 'حذف',
			'comum.entendi' => 'فهمت',
			'comum.tentarNovamente' => 'إعادة المحاولة',
			'comum.desfazer' => 'تراجع',
			'comum.limpar' => 'مسح',
			'comum.aplicar' => 'تطبيق',
			'comum.semNome' => 'بلا اسم',
			'comum.semNomeCaixaAlta' => 'بلا اسم',
			'comum.localDesconhecido' => 'موقع غير معروف',
			'comum.pico' => 'موقع تسلق',
			'comum.setor' => 'قطاع',
			'comum.grupo' => 'منطقة',
			'comum.offline' => 'دون إنترنت',
			'comum.salvoOffline' => 'محفوظ دون إنترنت',
			'comum.salvoOfflineCaixaAlta' => 'محفوظ دون إنترنت',
			'comum.catalogo' => 'الكتالوج',
			'comum.abrindo' => ({required Object titulo}) => 'جارٍ فتح ${titulo}...',
			'comum.baixando' => ({required Object nome}) => 'جارٍ تنزيل ${nome}...',
			'comum.baixadoSucesso' => ({required Object nome}) => 'تم تنزيل ${nome}',
			'comum.salvoOfflineToast' => ({required Object nome}) => 'تم حفظ ${nome} للاستخدام دون إنترنت!',
			'comum.falhaBaixar' => ({required Object nome}) => 'فشل تنزيل ${nome}',
			'comum.semConexao' => 'لا يوجد اتصال بالإنترنت.',
			'comum.erroAbrirLink' => 'تعذّر فتح الرابط.',
			'comum.linkCopiado' => 'تم نسخ الرابط!',
			'comum.abrirLink' => 'فتح الرابط',
			'comum.acessar' => 'فتح ',
			'comum.verificandoAtualizacoes' => 'جارٍ التحقق من وجود تحديثات...',
			'comum.erroVerificarAtualizacoes' => 'خطأ أثناء التحقق من التحديثات. يُرجى المحاولة لاحقًا.',
			'comum.concluidoComFalhas' => ({required Object falhas}) => 'اكتمل مع وجود أخطاء: ${falhas}',
			'comum.catalogoAtualizadoSucesso' => 'تم تحديث الكتالوج بنجاح!',
			'comum.catalogoJaAtualizado' => 'الكتالوج محدّث بالفعل.',
			'comum.nenhumCroquiPrecisavaAtualizar' => 'لم يحتج أي مخطط تسلق إلى التحديث.',
			'comum.croquisAtualizados' => 'تم تحديث مخططات التسلق!',
			'comum.sincronizandoServing' => 'جارٍ المزامنة مع خادم البيانات...',
			'comum.semConexaoServing' => 'لا يوجد اتصال بخادم البيانات.',
			'comum.erroSincronizarServing' => 'خطأ في المزامنة مع خادم البيانات. يُرجى المحاولة لاحقًا.',
			'comum.sincronizadoComFalhas' => ({required Object falhas}) => 'تمت المزامنة مع أخطاء في: ${falhas}',
			'comum.catalogoAtualizadoServing' => 'تم تحديث الكتالوج من خادم البيانات!',
			'comum.catalogoJaRecenteServing' => 'الكتالوج بالفعل على أحدث إصدار من خادم البيانات.',
			'comum.versaoDesatualizadaToast' => 'إصدار Aresta لديك قديم. حدّث التطبيق لمواصلة تنزيل مخططات التسلق.',
			'comum.guiaAtualizadoToast' => ({required Object nome}) => 'تم تحديث دليل ${nome}!',
			'comum.erroSincronizarDadosToast' => 'خطأ في مزامنة البيانات. يُرجى المحاولة لاحقًا.',
			'comum.croquisBaixadosAtualizadosToast' => 'تم تحديث مخططات التسلق التي قمت بتنزيلها!',
			'comum.atualizadoAgora' => 'مُحدَّث الآن',
			'comum.enviarFeedbackTooltip' => 'إرسال ملاحظة أو الإبلاغ عن خطأ',
			'comum.feedbackIndisponivelDev' => 'إرسال الملاحظات غير متاح في بيئة التطوير هذه.',
			'comum.sincronizarServingTooltip' => 'المزامنة مع خادم البيانات',
			'comum.buscarPicosHint' => 'ابحث عن مواقع تسلق...',
			'comum.mapaGeral' => 'الخريطة العامة',
			'comum.fecharCaixaAlta' => 'إغلاق',
			'comum.notifBaixandoPct' => ({required Object pct}) => 'جارٍ التنزيل... ${pct}%',
			'comum.notifCroquiSalvoOffline' => '✓ تم حفظ مخطط التسلق للاستخدام دون إنترنت.',
			'comum.notifFalhaBaixarCroqui' => 'فشل تنزيل مخطط التسلق. تحقق من اتصالك بالإنترنت.',
			'comum.aplicarResultados' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(n, zero: 'تطبيق (لا نتائج)', one: 'تطبيق (نتيجة واحدة)', two: 'تطبيق (نتيجتان)', few: 'تطبيق (${n} نتائج)', many: 'تطبيق (${n} نتيجة)', other: 'تطبيق (${n} نتيجة)', ), 
			'comum.atualizadoHaAnos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(n, zero: 'مُحدَّث منذ أقل من سنة', one: 'مُحدَّث منذ سنة واحدة', two: 'مُحدَّث منذ سنتين', few: 'مُحدَّث منذ ${n} سنوات', many: 'مُحدَّث منذ ${n} سنة', other: 'مُحدَّث منذ ${n} سنة', ), 
			'comum.atualizadoHaMeses' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(n, zero: 'مُحدَّث منذ أقل من شهر', one: 'مُحدَّث منذ شهر واحد', two: 'مُحدَّث منذ شهرين', few: 'مُحدَّث منذ ${n} أشهر', many: 'مُحدَّث منذ ${n} شهرًا', other: 'مُحدَّث منذ ${n} شهر', ), 
			'comum.atualizadoHaDias' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(n, zero: 'مُحدَّث اليوم', one: 'مُحدَّث منذ يوم واحد', two: 'مُحدَّث منذ يومين', few: 'مُحدَّث منذ ${n} أيام', many: 'مُحدَّث منذ ${n} يومًا', other: 'مُحدَّث منذ ${n} يوم', ), 
			'comum.atualizadoHaHoras' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(n, zero: 'مُحدَّث منذ أقل من ساعة', one: 'مُحدَّث منذ ساعة واحدة', two: 'مُحدَّث منذ ساعتين', few: 'مُحدَّث منذ ${n} ساعات', many: 'مُحدَّث منذ ${n} ساعة', other: 'مُحدَّث منذ ${n} ساعة', ), 
			'comum.atualizadoHaMinutos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(n, zero: 'مُحدَّث الآن', one: 'مُحدَّث منذ دقيقة واحدة', two: 'مُحدَّث منذ دقيقتين', few: 'مُحدَّث منذ ${n} دقائق', many: 'مُحدَّث منذ ${n} دقيقة', other: 'مُحدَّث منذ ${n} دقيقة', ), 
			'comunidade.sobreTimeTitulo' => 'عن الفريق',
			'comunidade.sobreTimeSub' => 'تعرّف على المطورين والمساهمين في مشروع Aresta.',
			'comunidade.whatsappTitulo' => 'مجموعة WhatsApp',
			'comunidade.whatsappSub' => 'انضم لطرح الأسئلة ومشاركة الأفكار وتلقي أخبار Aresta.',
			'comunidade.instagramTitulo' => 'حساب Instagram الرسمي',
			'comunidade.instagramSub' => 'تابع أحدث المواقع والتحديثات وكواليس التطبيق.',
			'comunidade.linkedinTitulo' => 'صفحة LinkedIn للمشروع',
			'comunidade.linkedinSub' => 'تابع الأخبار ونمونا والتحديثات المؤسسية لمشروع Aresta.',
			'comunidade.githubTitulo' => 'مستودعات GitHub لـ Aresta',
			'comunidade.githubSub' => 'تصفح مستودعاتنا مفتوحة المصدر على GitHub.',
			'comunidade.termosTitulo' => 'شروط الاستخدام والخصوصية',
			'comunidade.termosSub' => 'تحمّل مخاطر التسلق في الطبيعة وإرشادات الخصوصية دون اتصال.',
			'comunidade.rodapeVersao' => ({required Object versao}) => 'Aresta Climb v${versao} • نسخة تجريبية مفتوحة',
			'comunidade.iniciativaLivre' => 'مبادرة مستقلة من أجل التسلق الحر في الطبيعة.',
			'comunidade.termosModalHeader' => 'الشروط والخصوصية',
			'comunidade.politicaModalHeader' => 'سياسة الخصوصية',
			'comunidade.timeConhecaSubtitulo' => 'فريق صيانة Aresta',
			'comunidade.timeToqueFotoLinhaTempo' => 'انقر على أي شخص للتعرف على مساهمته في المشروع',
			'comunidade.timePeriodoAtividade' => ({required Object inicio, required Object fim}) => 'في المشروع من ${inicio} إلى ${fim}',
			'comunidade.timePeriodoAtePresente' => ({required Object inicio}) => 'في المشروع منذ ${inicio} حتى الآن',
			'comunidade.timePresente' => 'الوقت الحاضر',
			'comunidade.timeFecharLinhaTempo' => 'إغلاق التفاصيل',
			'comunidade.timeAreaCodigo' => 'البرمجة',
			'comunidade.timeAreaDesign' => 'التصميم',
			'comunidade.timeAreaMarketing' => 'التسويق',
			'comunidade.timeAreaGrowth' => 'النمو',
			'comunidade.timeOutrosContribuidoresTitulo' => 'مساهمون آخرون',
			'comunidade.timeOutrosContribuidoresSubtitulo' => 'أشخاص ساهموا في مراحل سابقة من بناء Aresta.',
			'comunidade.timeMantenedoresTitulo' => 'مشرفو ومؤلفو مخططات التسلق',
			'comunidade.timeMantenedoresSubtitulo' => 'فاتحو المسارات والمؤلفون وجمعيات التسلق المحلية الذين يرسمون ويجهّزون ويرعون مواقع التسلق المدرجة في Aresta.',
			'comunidade.timeMantenedoresReivindicar' => 'هل أنت مؤلف مخطط تسلق؟ تعرّف على كيفية تولّي المراجعة الرسمية',
			'comunidade.timeMantenedoresVerTodos' => ({required Object n}) => 'عرض جميع مخططات التسلق (${n})',
			'comunidade.timeMantenedoresMostrarMenos' => 'عرض أقل',
			'comunidade.timeResumos.eduardo' => 'طوّر تجربة تطبيق Aresta — بما في ذلك الكرة الأرضية التفاعلية ثلاثية وثنائية الأبعاد وخرائط الاستكشاف دون إنترنت، والتنقل بين مواقع التسلق والقطاعات والمخططات، وملف المتسلق وسجل التسلق، وتنبيهات السلامة المجتمعية، ودعم اللغات المتعددة، وطبقات الطقس والحرائق.',
			'comunidade.timeResumos.evandro' => 'قاد التسويق والترويج ونمو مشروع Aresta — من خلال إدارة حسابي Instagram وLinkedIn، وإنشاء الصفحة التعريفية arestaclimb.com، وتوثيق توجه المنتج وملفات المتسلقين، وتأليف دراسة Aresta Intelligence حول أنواع المستخدمين والآفاق المستقبلية.',
			'comunidade.timeResumos.lorena' => 'صاغت الهوية البصرية وتصميم واجهة تطبيق Aresta — عبر تحديد لوحة الألوان، وإنشاء النموذج الأولي الذي أسّس المظهر الحالي للتطبيق، وقيادة جولة ثانية من النماذج لتحسين سهولة الاستخدام، وتقديم مقترحات تصميم مستمرة في جميع أنحاء التطبيق.',
			'comunidade.timeResumos.renato' => 'صمّم البنية التقنية المتكاملة لمنظومة Aresta — من خلال تطوير محرك المزامنة دون إنترنت، وعقود البيانات وواجهات البرمجة، وخدمات الخادم، ومحرر مخططات التسلق لسطح المكتب والويب، ومسارات الأتمتة لكتالوج التسلق والتكامل المستمر.',
			'configuracoes.titulo' => 'الإعدادات',
			'configuracoes.idiomaTitulo' => 'اللغة',
			'configuracoes.idiomaSubtitulo' => 'بدّل لغة واجهة التطبيق بالكامل على الفور.',
			'configuracoes.aparenciaTitulo' => 'المظهر',
			'configuracoes.aparenciaSub' => 'خصّص سمة التطبيق.',
			'configuracoes.escolherTemaManual' => 'اختيار السمة يدويًا',
			'configuracoes.temaEscuro' => 'داكن',
			'configuracoes.perfilCadernetaTitulo' => 'الملف وسجل التسلق',
			'configuracoes.perfilCadernetaSub' => 'أظهر أو أخفِ ملفك الشخصي وتسجيل الإنجازات في المسارات دون مسح بياناتك المحلية.',
			'configuracoes.exibirPerfilSwitch' => 'إظهار الملف وسجل التسلق في الشاشات',
			'configuracoes.exploracaoClimaBetaTitulo' => 'الخريطة ثلاثية الأبعاد والطقس (تجريبي)',
			'configuracoes.exploracaoClimaBetaSub' => 'يستبدل الخريطة الكلاسيكية بالخريطة التجريبية ثلاثية وثنائية الأبعاد مع رادار الطقس والحرائق في تبويب استكشف، ويفعّل مؤشر رطوبة الصخور في صفحة الموقع.',
			'configuracoes.exploracaoClimaBetaSwitch' => 'تفعيل الاستكشاف الجديد ومؤشر الرطوبة',
			'configuracoes.conectarEditorTitulo' => 'ربط المحرر',
			'configuracoes.conectarEditorInstrucao' => 'أدخل الرمز المكوّن من 8 أحرف من محرر سطح المكتب أو امسح رمز QR.',
			'configuracoes.conectarEditorHint' => 'مثال: k9x2-p83a أو رابط URL كامل',
			'configuracoes.escanearQrBtn' => 'مسح رمز QR',
			'configuracoes.comoFuncionaEditor' => 'كيف يعمل محرر سطح المكتب؟ اعرف المزيد',
			'configuracoes.conectarBtn' => 'اتصال',
			'configuracoes.modoExperimentalTitulo' => 'الوضع التجريبي / المعاينة',
			'configuracoes.modoExperimentalSub' => 'عرض مخططات التسلق المتزامنة لحظيًا مع محرر سطح المكتب.',
			'configuracoes.voltarModoOficialBtn' => 'العودة إلى الوضع الرسمي',
			'configuracoes.modoOficialTitulo' => 'الوضع الرسمي',
			'configuracoes.modoOficialSub' => 'متصل بالكتالوج الرسمي لـ Aresta Climb. يمكنك الربط مع محرر سطح المكتب لمعاينة مخططات جديدة مباشرة.',
			'configuracoes.conectarEditorPreviaBtn' => 'الاتصال بالمحرر / المعاينة',
			'configuracoes.comoFazerSaibaMais' => 'كيف يتم ذلك؟ اعرف المزيد',
			'configuracoes.voltandoOficialToast' => 'جارٍ العودة إلى المستودع الرسمي...',
			'configuracoes.reativandoExpToast' => 'جارٍ استعادة البيانات التجريبية المحلية...',
			'configuracoes.reativarExpBtn' => 'إعادة تفعيل الوضع التجريبي',
			'configuracoes.apagarTudoTitulo' => 'مسح الكل؟',
			'configuracoes.apagarTudoCorpo' => 'سيؤدي هذا إلى مسح الفهرس التجريبي وجميع المواقع المنزّلة في وضع المعاينة نهائيًا. هل تريد المتابعة؟',
			'configuracoes.apagarTudoBtn' => 'مسح الكل',
			'configuracoes.ambienteExpLimpoToast' => 'تم مسح البيئة التجريبية.',
			'configuracoes.limparExpBtn' => 'مسح البيانات التجريبية',
			'configuracoes.conectadoEditorToast' => 'تم الاتصال بمستودع المحرر!',
			'configuracoes.erroIndiceStatus' => ({required Object status}) => 'خطأ: تعذّر الوصول إلى الفهرس (الحالة ${status})',
			'configuracoes.erroConexaoUrl' => 'خطأ في الاتصال: تحقق من الرابط',
			'configuracoes.testarObsolescenciaBtn' => 'اختبار تنبيه تقادم الإصدار',
			'configuracoes.testarBloqueioBtn' => 'اختبار شاشة الحظر الإلزامي',
			'explorar.viagemSheetTitulo' => 'تقدير الرحلة',
			'explorar.viagemSheetTempoMedioRotulo' => 'الوقت المتوسط (حركة مرور عادية)',
			'explorar.viagemSheetDistanciaEstradaRotulo' => 'المسافة عبر الطرق',
			'explorar.viagemSheetNotaExplicativa' => 'محسوب دون إنترنت استنادًا إلى طرق وحدود سرعة OpenStreetMap انطلاقًا من موقعك الحالي. لا يشمل حركة المرور المباشرة — قد يستغرق الطريق وقتًا أطول في أوقات الذروة.',
			'explorar.viagemSheetVerTransitoMapsBtn' => 'عرض حركة المرور في Google Maps',
			'explorar.viagemSheetFecharBtn' => 'فهمت',
			'explorar.buscaHint' => 'ابحث عن موقع تسلق أو مدينة أو مسار...',
			'explorar.trocarServing' => 'تبديل خادم البيانات',
			'explorar.ateKm' => ({required Object km}) => 'حتى ${km} كم',
			'explorar.viasBrasileiro' => 'المسارات (المقياس البرازيلي)',
			'explorar.boulderEscalaV' => 'بولدر (مقياس V)',
			'explorar.filtrosOrdenacao' => 'التصفية والترتيب',
			'explorar.ordenacaoSecao' => 'الترتيب',
			'explorar.maisProximos' => 'الأقرب أولًا',
			'explorar.alfabeticoAZ' => 'أبجديًا (أ-ي)',
			'explorar.maisEscaladas' => 'الأكثر مسارات تسلق',
			'explorar.modalidadesSecao' => 'أنواع التسلق',
			'explorar.dificuldadeSecao' => 'نطاق درجات الصعوبة',
			'explorar.alcanceSecao' => 'النطاق والتوفّر',
			'explorar.salvosOffline' => 'محفوظ دون إنترنت',
			'explorar.verNPicos' => ({required Object total}) => 'عرض ${total} موقع تسلق',
			'explorar.modoMapa' => 'خريطة',
			'explorar.modoDividir' => 'مقسّم',
			'explorar.modoLista' => 'قائمة',
			'explorar.contagemPicos' => ({required Object n}) => '${n} موقع تسلق',
			'explorar.verNoMapa' => 'عرض على الخريطة',
			'explorar.nenhumPicoEncontrado' => 'لم يتم العثور على مواقع تسلق.',
			'explorar.setorPrincipal' => 'القطاع الرئيسي',
			'explorar.acimaDoMar' => ({required Object metros}) => '${metros} م فوق سطح البحر',
			'explorar.botaoClimaMapa' => 'الطقس والحرائق',
			'explorar.avisoClimaTitulo' => 'إشعار الاستخدام',
			'explorar.avisoClimaCorpo' => 'يجمع Aresta بين 3 مصادر رصد للرادار ومقاييس المطر وبؤر الحرارة (RainViewer، CEMADEN، INPE BDQueimadas) و3 موارد عامة من مهمات NASA (FIRMS VIIRS/MODIS، SRTM 30m، Blue Marble)، تُحدَّث كل 10 دقائق. لا نزال نتحقق من دقة هذه البيانات مقارنة بالمحطات المستقلة. استخدم هذه الأداة كمرجع مساعد وليس كحقيقة مطلقة.',
			'explorar.avisoClimaConfirmar' => 'حسنًا، اعرض على الخريطة',
			'explorar.botaoVerEstatisticasClima' => 'عرض المصادر',
			'explorar.climaAtualizadoAgora' => 'مُحدَّث الآن',
			'explorar.climaAtualizadoHaMin' => ({required Object min}) => 'مُحدَّث منذ ${min} د',
			'explorar.climaDadosAntigosHaMin' => ({required Object min}) => 'بيانات قديمة (${min} د)',
			'explorar.climaRadarIndisponivelDesde' => ({required Object hora}) => 'الرادار غير متاح منذ ${hora}',
			'feedback.perguntaTipo' => 'عمّ تدور ملاحظتك؟',
			'feedback.sobreCroqui' => 'حول مخطط التسلق',
			'feedback.sobreApp' => 'حول التطبيق',
			'feedback.hintDescricao' => 'صِف المشكلة أو الاقتراح...',
			'feedback.avisoPublico' => 'ملاحظة عامة. لا يتم كشف أي بيانات شخصية.',
			'feedback.enviarBtn' => 'إرسال',
			'feedback.navegar' => 'تصفّح',
			'feedback.desenhar' => 'رسم',
			'feedback.recebidoObrigado' => 'تم استلام ملاحظتك! شكرًا جزيلًا لمساعدتنا في تحسين التطبيق.',
			'feedback.indisponivelSemAtestacao' => 'التحقق التلقائي غير متاح على نظام Android المعدّل هذا. أرسل بلاغك عبر قنوات مجتمعنا (WhatsApp أو GitHub)!',
			'home.configuracoesTooltip' => 'الإعدادات',
			'home.sincronizarTooltip' => 'مزامنة الكتالوج والمخططات',
			'home.boasVindas' => 'مرحبًا بك!',
			'home.boraPraPedra' => 'جاهز للتسلق؟',
			'home.descricaoHeroi' => 'الدليل الشامل لتسهيل تجربة التسلق في الطبيعة. استكشف مواقع التسلق والقطاعات والمسارات والبولدر المحلية، واحفظ المخططات للوصول إليها دون إنترنت بالكامل.',
			'home.buscaHint' => 'ابحث عن مواقع تسلق أو قطاعات أو مسارات...',
			'home.erroAbrirSalvo' => 'خطأ في فتح مخطط التسلق المحفوظ. حاول المزامنة مرة أخرى.',
			'home.croquiNaoSalvoOffline' => 'مخطط التسلق هذا غير محفوظ دون إنترنت بعد. اتصل بالإنترنت لفتحه.',
			'home.maisProximosTitulo' => 'الأقرب إليك',
			'home.permitaLocalizacao' => 'اسمح بالوصول إلى الموقع لعرض مواقع التسلق الأقرب إليك.',
			'home.permitirLocalizacaoBtn' => 'السماح بالموقع',
			'home.aguardandoGps' => 'بانتظار إشارة GPS...',
			'home.nenhumPicoLocalizado' => 'لم يتم العثور على مواقع تسلق بإحداثيات موقع.',
			'home.verMais' => 'عرض المزيد',
			'home.comoFunciona' => 'كيف يعمل',
			'home.guiaRapidoTitulo' => 'الدليل السريع لتطبيق Aresta',
			'home.guiaRapidoSubtitulo' => 'كل ما تحتاجه للانطلاق من التطبيق مباشرة إلى الجدار الصخري.',
			'home.passo1Titulo' => 'اعثر على موقع التسلق',
			'home.passo1Desc' => 'اطّلع على زمن الرحلة في العرض الدائري أو استكشف الخريطة ثلاثية وثنائية الأبعاد مع التضاريس ونظام GPS المباشر ورادار المطر وتتبع الحرائق ومستوى رطوبة الصخور.',
			'home.passo2Titulo' => 'احفظ دون إنترنت',
			'home.passo2Desc' => 'افتح أي موقع تسلق فورًا عند الاتصال بالإنترنت، أو نزّل الدليل الكامل للتصفح دون اتصال بنسبة 100% عند قاعدة الجرف.',
			'home.passo3Titulo' => 'مخطط تسلق تفاعلي',
			'home.passo3Desc' => 'انقر على خطوط المسارات في صورة الجدار للاطلاع على درجات الصعوبة ونقاط التثبيت، وتفقد تنبيهات المخاطر الصخرية الفورية أو أبلغ عنها (🐝، 🪨، 🔩، ⚠️).',
			'home.passo4Titulo' => 'سجل التسلق والمجتمع',
			'home.passo4Desc' => 'سجّل إنجازاتك وصوّت على إجماع درجة الصعوبة، وافتح مقاطع الفيديو والملاحظات الفنية (بيتا) من المجتمع متى شئت (تبقى مطوية افتراضيًا لتجنب حرق تفاصيل المسار).',
			'home.passo5Titulo' => 'اختصار إلى الرئيسية',
			'home.passo5Desc' => 'انقر على زر الرجوع للصعود مستوىً واحدًا، أو اضغط مطولًا على زر الرجوع للقفز مباشرة إلى الرئيسية.',
			'home.passo6Titulo' => 'شارك',
			'home.passo6Desc' => 'أرسل روابط مباشرة للمسارات والقطاعات ومواقع التسلق ليفتحها رفاق التسلق فورًا في التطبيق أو المتصفح.',
			'home.conservacaoTitulo' => 'الحفاظ على البيئة والوصول',
			'home.conservacaoCorpo' => 'يعتمد استمرار الوصول إلى مواقع التسلق على العناية والأخلاقيات والتعاون مع المجتمعات المحلية. لكل موقع قواعده وحماة بيئته وتاريخه. التسلق بمسؤولية يضمن بقاء المواقع مفتوحة للجميع.',
			'home.buscaTodos' => 'الكل',
			'home.buscaPicos' => 'مواقع التسلق',
			'home.buscaSetores' => 'القطاعات',
			'home.buscaDica' => 'تلميح: ابحث عن مواقع التسلق أو القطاعات أو المسارات أو درجات الصعوبة (مثل: 7a، V4)',
			'home.buscaNenhumResultado' => 'لم يتم العثور على نتائج.',
			'home.buscaFiltroPrefixo' => ({required Object filtro}) => 'الفلتر: ${filtro}',
			'home.salvosOfflineTitulo' => ({required Object n}) => 'محفوظ دون إنترنت (${n})',
			'home.verTodosCroquis' => 'عرض الكل',
			'legal.termosTitulo' => 'شروط الاستخدام',
			'legal.politicaTitulo' => 'سياسة الخصوصية',
			'legal.erroTermos' => 'خطأ في تحميل الشروط. يُرجى المحاولة لاحقًا.',
			'legal.erroPolitica' => 'خطأ في تحميل سياسة الخصوصية.',
			'legal.bannerAtualizacao' => '🌟 قمنا بتحديث مستنداتنا القانونية. يُرجى مراجعتها وتأكيد موافقتك.',
			'legal.dataAtualizacao' => ({required Object data}) => 'تاريخ التحديث: ${data}',
			'legal.aceitoEm' => ({required Object data, required Object hora}) => 'تمت الموافقة في ${data} الساعة ${hora}',
			'legal.concordoCheckbox' => 'لقد قرأت شروط الاستخدام وسياسة الخصوصية وأوافق عليهما.',
			'legal.aceitarContinuar' => 'قبول الشروط والمتابعة',
			'legal.selecionarIdiomaTooltip' => 'تغيير اللغة',
			'meus_croquis.croquisTitulo' => 'مخططاتي',
			'meus_croquis.croquisSubtitulo' => 'التخزين دون إنترنت',
			'meus_croquis.croquisVazio' => 'لم يتم حفظ أي مخطط تسلق دون إنترنت بعد.',
			'meus_croquis.croquisAbrirOffline' => 'فتح دون إنترنت',
			'meus_croquis.croquisErroAbrir' => 'خطأ في فتح الدليل دون إنترنت.',
			'meus_croquis.croquisExcluirTitulo' => 'حذف؟',
			'meus_croquis.croquisExcluirPergunta' => ({required Object nome}) => 'هل تريد حذف الدليل المحفوظ دون إنترنت لـ ${nome}؟',
			'meus_croquis.croquisExcluidoToast' => 'تم حذف الدليل.',
			'meus_croquis.croquisErroExcluirToast' => 'خطأ في حذف الدليل.',
			'meus_croquis.croquisGuiaRemovidoToast' => 'تمت إزالة الدليل من التخزين دون إنترنت.',
			'meus_croquis.offlineSalvarComTamanho' => ({required Object tamanho}) => 'حفظ دون إنترنت (${tamanho})',
			'meus_croquis.offlineSalvarSemTamanho' => 'حفظ دون إنترنت',
			'meus_croquis.offlineModoOnlineTitulo' => 'وضع الاتصال بالإنترنت',
			'meus_croquis.offlineModoOnlineDesc' => 'أنت تتصفح عبر الإنترنت. احفظ الدليل الكامل لاستخدامه دون إشارة شبكة في موقع التسلق.',
			'meus_croquis.offlineBaixandoPct' => ({required Object pct}) => 'جارٍ التنزيل (${pct}%)...',
			'meus_croquis.offlineSalvarParaPedraTitulo' => 'الحفظ لموقع التسلق؟',
			'meus_croquis.offlineSalvarParaPedraCorpo' => ({required Object nome}) => 'تذكّر: غالبًا لا توجد إشارة إنترنت عند الجدار الصخري. لعرض مخططات التسلق ودرجات الصعوبة لـ ${nome} دون اتصال، احفظ الدليل أولًا.',
			'meus_croquis.offlineSairSemSalvar' => 'المغادرة دون حفظ',
			'meus_croquis.offlineSemConexaoTitulo' => 'أنت غير متصل بالإنترنت',
			'meus_croquis.offlineSemConexaoCorpo' => ({required Object nome}) => 'هذا المحتوى جزء من مخطط ${nome}، وهو غير محفوظ دون إنترنت على جهازك بعد. أعد الاتصال بالإنترنت وحاول مرة أخرى لفتحه.',
			'meus_croquis.offlineAindaSemConexao' => 'ما زلت غير متصل بالإنترنت. تحقق من شبكتك وحاول مرة أخرى.',
			'meus_croquis.offlineTentandoConectar' => 'جارٍ إعادة الاتصال...',
			'meus_croquis.croquisExplorarBtn' => 'استكشاف مخططات التسلق',
			'meus_croquis.resumoArmazenamentoComTamanho' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(qtd, zero: 'لا توجد مخططات محفوظة • ${tamanho} على الجهاز', one: 'مخطط واحد (${qtd}) محفوظ • ${tamanho} على الجهاز', two: 'مخططان (${qtd}) محفوظان • ${tamanho} على الجهاز', few: '${qtd} مخططات محفوظة • ${tamanho} على الجهاز', many: '${qtd} مخططًا محفوظًا • ${tamanho} على الجهاز', other: '${qtd} مخطط محفوظ • ${tamanho} على الجهاز', ), 
			'meus_croquis.resumoArmazenamentoSemTamanho' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(qtd, zero: 'لا توجد مخططات محفوظة على الجهاز', one: 'مخطط واحد (${qtd}) محفوظ على الجهاز', two: 'مخططان (${qtd}) محفوظان على الجهاز', few: '${qtd} مخططات محفوظة على الجهاز', many: '${qtd} مخططًا محفوظًا على الجهاز', other: '${qtd} مخطط محفوظ على الجهاز', ), 
			'meus_croquis.ordenarRecentes' => 'المفتوحة مؤخرًا',
			'meus_croquis.ordenarMaiorTamanho' => 'الأكبر حجمًا',
			'meus_croquis.ordenarAlfabetica' => 'أبجديًا',
			'meus_croquis.selecionarBtn' => 'تحديد',
			'meus_croquis.cancelarSelecaoBtn' => 'إلغاء',
			'meus_croquis.selecionarTodosBtn' => 'تحديد الكل',
			'meus_croquis.desmarcarTodosBtn' => 'إلغاء التحديد',
			'meus_croquis.selecionadosContagem' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(qtd, zero: 'لم يتم تحديد أي مخطط', one: 'تم تحديد مخطط واحد (${qtd})', two: 'تم تحديد مخططين (${qtd})', few: 'تم تحديد ${qtd} مخططات', many: 'تم تحديد ${qtd} مخططًا', other: 'تم تحديد ${qtd} مخطط', ), 
			'meus_croquis.excluirLoteComTamanhoBtn' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(qtd, zero: 'حذف ${qtd} مخطط (تحرير ${tamanho})', one: 'حذف مخطط واحد (${qtd}) (تحرير ${tamanho})', two: 'حذف مخططين (${qtd}) (تحرير ${tamanho})', few: 'حذف ${qtd} مخططات (تحرير ${tamanho})', many: 'حذف ${qtd} مخططًا (تحرير ${tamanho})', other: 'حذف ${qtd} مخطط (تحرير ${tamanho})', ), 
			'meus_croquis.excluirLoteSemTamanhoBtn' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(qtd, zero: 'حذف ${qtd} مخطط', one: 'حذف مخطط واحد (${qtd})', two: 'حذف مخططين (${qtd})', few: 'حذف ${qtd} مخططات', many: 'حذف ${qtd} مخططًا', other: 'حذف ${qtd} مخطط', ), 
			'meus_croquis.excluirLoteDialogoTitulo' => 'حذف المخططات المحفوظة؟',
			'meus_croquis.excluirLoteDialogoPerguntaComTamanho' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(qtd, zero: 'هل تريد حذف ${qtd} مخطط محفوظ وتحرير ${tamanho} على جهازك؟', one: 'هل تريد حذف مخطط واحد (${qtd}) محفوظ وتحرير ${tamanho} على جهازك؟', two: 'هل تريد حذف مخططين (${qtd}) محفوظين وتحرير ${tamanho} على جهازك؟', few: 'هل تريد حذف ${qtd} مخططات محفوظة وتحرير ${tamanho} على جهازك؟', many: 'هل تريد حذف ${qtd} مخططًا محفوظًا وتحرير ${tamanho} على جهازك؟', other: 'هل تريد حذف ${qtd} مخطط محفوظ وتحرير ${tamanho} على جهازك؟', ), 
			'meus_croquis.excluirLoteDialogoPerguntaSemTamanho' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(qtd, zero: 'هل تريد حذف ${qtd} مخطط محفوظ من جهازك؟', one: 'هل تريد حذف مخطط واحد (${qtd}) محفوظ من جهازك؟', two: 'هل تريد حذف مخططين (${qtd}) محفوظين من جهازك؟', few: 'هل تريد حذف ${qtd} مخططات محفوظة من جهازك؟', many: 'هل تريد حذف ${qtd} مخططًا محفوظًا من جهازك؟', other: 'هل تريد حذف ${qtd} مخطط محفوظ من جهازك؟', ), 
			'meus_croquis.excluirLoteSucessoComTamanhoToast' => ({required num qtd, required Object tamanho}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(qtd, zero: 'تم حذف ${qtd} مخطط (تم تحرير ${tamanho}).', one: 'تم حذف مخطط واحد (${qtd}) (تم تحرير ${tamanho}).', two: 'تم حذف مخططين (${qtd}) (تم تحرير ${tamanho}).', few: 'تم حذف ${qtd} مخططات (تم تحرير ${tamanho}).', many: 'تم حذف ${qtd} مخططًا (تم تحرير ${tamanho}).', other: 'تم حذف ${qtd} مخطط (تم تحرير ${tamanho}).', ), 
			'meus_croquis.excluirLoteSucessoSemTamanhoToast' => ({required num qtd}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(qtd, zero: 'تم حذف ${qtd} مخطط.', one: 'تم حذف مخطط واحد (${qtd}).', two: 'تم حذف مخططين (${qtd}).', few: 'تم حذف ${qtd} مخططات.', many: 'تم حذف ${qtd} مخططًا.', other: 'تم حذف ${qtd} مخطط.', ), 
			'meus_croquis.excluirLoteFalhaParcialToast' => ({required Object falhas}) => 'تعذّر حذف بعض الأدلة (فشل ${falhas}).',
			'meus_croquis.croquiEmDownloadBloqueado' => 'جارٍ التحديث الآن',
			'modalidades.esportiva' => 'رياضي',
			'modalidades.esportivas' => 'رياضي',
			'modalidades.esportivasMinusculo' => 'مسارات رياضية',
			'modalidades.movel' => 'تقليدي',
			'modalidades.moveis' => 'تقليدي',
			'modalidades.moveisMinusculo' => 'مسارات تقليدية',
			'modalidades.movelTrad' => 'تقليدي (Trad)',
			'modalidades.boulder' => 'بولدر',
			'modalidades.boulders' => 'بولدر',
			'modalidades.bouldersMinusculo' => 'مسارات بولدر',
			'modalidades.multienfiada' => 'متعدد المراحل',
			'modalidades.multienfiadas' => 'متعدد المراحل',
			'modalidades.multiplasEnfiadasMinusculo' => 'متعددة المراحل',
			'modalidades.paredao' => 'جدار كبير / متعدد المراحل',
			'modalidades.highline' => 'هايلاين',
			'modalidades.highlines' => 'هايلاين',
			'modalidades.highlinesMinusculo' => 'مسارات هايلاين',
			'modalidades.mista' => 'مختلط',
			'modalidades.outro' => 'أخرى',
			'modalidades.outras' => 'أخرى',
			'modalidades.via' => 'مسار',
			'modalidades.vias' => 'مسارات',
			'modalidades.viasMinusculo' => 'مسارات',
			'modalidades.escaladaMinusculo' => 'مسار تسلق',
			'modalidades.escaladasMinusculo' => 'مسارات تسلق',
			'modalidades.setorMinusculo' => 'قطاع',
			'modalidades.setoresMinusculo' => 'قطاعات',
			'modalidades.setoresCaixaAlta' => 'القطاعات',
			'modalidades.deTotal' => ({required Object qtd, required Object total, required Object plural}) => '${qtd} من ${total} ${plural}',
			'modalidades.estiloAVista' => 'من النظرة الأولى',
			'modalidades.estiloFlash' => 'فلاش',
			'modalidades.estiloTrabalhado' => 'بعد التدريب',
			'modalidades.estiloTentativa' => 'محاولة',
			'modalidades.estiloGuiado' => 'قيادي',
			'modalidades.estiloTopRope' => 'حبل علوي',
			'modalidades.estiloSolo' => 'فردي',
			'modalidades.estiloTentativaSingular' => 'محاولة',
			'modalidades.estiloTentativaPlural' => 'محاولات',
			'modalidades.esportivaMinusculo' => 'مسار رياضي',
			'modalidades.movelMinusculo' => 'مسار تقليدي',
			'modalidades.boulderMinusculo' => 'بولدر',
			'modalidades.multienfiadaMinusculo' => 'مسار متعدد المراحل',
			'modalidades.multienfiadasMinusculo' => 'مسارات متعددة المراحل',
			'modalidades.highlineMinusculo' => 'مسار هايلاين',
			'navegacao.inicio' => 'الرئيسية',
			'navegacao.explorar' => 'استكشف',
			'navegacao.meusCroquis' => 'المخططات',
			'navegacao.perfil' => 'الملف',
			'navegacao.inicioCurto' => 'الرئيسية',
			'navegacao.gps' => 'GPS',
			'navegacao.mapaGlobalTitulo' => 'الخريطة العالمية',
			'navegacao.qrTituloPagina' => 'مسح رمز QR',
			'navegacao.qrAponteCamera' => 'وجّه الكاميرا نحو رمز QR\nالخاص بالمستودع',
			'navegacao.gpsDesligadoUltimaConhecida' => 'نظام GPS متوقف؛ يتم التوسيط على آخر موقع معروف لك.',
			'navegacao.gpsAtiveAparelho' => 'فعّل نظام GPS في جهازك للتوسيط على موقعك الحالي.',
			'navegacao.gpsPermissaoNegada' => 'تم رفض إذن الوصول إلى الموقع.',
			'navegacao.gpsSinalIndisponivel' => 'تعذّر التقاط إشارة GPS في الوقت الحالي.',
			'perfil.escaladorPadrao' => 'متسلق',
			_ => null,
		} ?? switch (path) {
			'perfil.editarBtn' => 'تعديل الملف',
			'perfil.metricaCadenas' => 'الإنجازات',
			'perfil.metricaTentativas' => 'المحاولات',
			'perfil.metricaPicos' => 'مواقع التسلق',
			'perfil.metricaVias' => 'المسارات',
			'perfil.entrarConta' => 'تسجيل الدخول',
			'perfil.minhaCaderneta' => 'سجل التسلق',
			'perfil.meusCroquisOffline' => 'مخططاتي دون إنترنت',
			'perfil.dadosPrivacidade' => 'البيانات والخصوصية',
			'perfil.sair' => 'تسجيل الخروج',
			'perfil.excluirConta' => 'حذف الحساب',
			'perfil.idCopiadoToast' => 'تم نسخ المعرّف العام!',
			'perfil.semConexaoExcluir' => 'لا يوجد اتصال بالإنترنت. اتصل بالإنترنت لحذف حسابك.',
			'perfil.erroExcluirConta' => 'تعذّر حذف الحساب في الوقت الحالي.',
			'perfil.dialogEditarTitulo' => 'تعديل الملف الشخصي',
			'perfil.alterarFoto' => 'تغيير صورة الملف الشخصي',
			'perfil.tirarFoto' => 'التقاط صورة',
			'perfil.escolherGaleria' => 'الاختيار من المعرض',
			'perfil.ajustarFotoTitulo' => 'ضبط الصورة',
			'perfil.ajustarFotoDica' => 'اسحب وكبّر الصورة لضبطها داخل الدائرة',
			'perfil.confirmarFotoBtn' => 'استخدام الصورة',
			'perfil.nomeAtletaLabel' => 'اسم المتسلق',
			'perfil.privacidadeTitulo' => 'البيانات والخصوصية',
			'perfil.privacidadeCorpo' => 'سجل تسلقك خاص تمامًا. تستخدم الأصوات والتعليقات والتنبيهات معرّفك العام فقط دون كشف بيانات شخصية.',
			'perfil.idPublicoLabel' => 'معرّف المؤلف العام (NANOID)',
			'perfil.copiarIdTooltip' => 'نسخ المعرّف العام',
			'perfil.sairPergunta' => 'هل تريد تسجيل الخروج من حسابك؟',
			'perfil.sairCorpo' => 'يبقى سجل التسلق وتاريخ صعوداتك محفوظَين بأمان في حسابك ويعودان عند تسجيل الدخول مجددًا. وتبقى الكروكيات المحفوظة دون اتصال متاحة على هذا الجهاز.',
			'perfil.completarTitulo' => 'إكمال الملف الشخصي',
			'perfil.avisoNomePublico' => 'سيرى المستخدمون الآخرون هذا الاسم في مساهماتك وتعليقاتك وتصويتاتك.',
			'perfil.usarAvatarPadrao' => 'استخدام الصورة الرمزية الافتراضية لـ Aresta',
			'perfil.clubeAssociacaoLabel' => 'النادي أو الجمعية (اختياري)',
			'perfil.clubeOutroLabel' => 'اسم النادي أو الجمعية',
			'perfil.clubePesquisarHint' => 'ابحث عن نادٍ أو جمعية...',
			'perfil.nomeObrigatorioErro' => 'أدخل اسم العرض العام الخاص بك (حتى 50 حرفًا).',
			'perfil.concluirCadastroBtn' => 'حفظ ومتابعة',
			'perfil.privacidadeZonaPerigo' => 'منطقة الخطر',
			'perfil.excluirIntroducaoTitulo' => 'طلب حذف الحساب',
			'perfil.excluirIntroducaoCorpo' => 'لا يُحذف شيء فورًا. يتوقف حسابك مؤقتًا لمدة 7 أيام ويمكنك الإلغاء بتسجيل الدخول مجددًا. بعد ذلك يُحذف كل شيء نهائيًا ونرسل لك بريدًا للتأكيد.',
			'perfil.excluirOQueSeraApagadoTitulo' => 'ما الذي سيُحذف بعد 7 أيام',
			'perfil.excluirPerdaEcossistema' => 'الحساب والملف الشخصي والصورة (Aresta Climb وFixalog وEditor) — وتُغلق الجلسات فورًا.',
			'perfil.excluirPerdaInteracoes' => 'الأصوات والتعليقات والتنبيهات في التطبيق (تختفي خلال 30 دقيقة).',
			'perfil.excluirPerdaCadernetaVazia' => 'سجل التسلق الخاص بك في السحابة وعلى هذا الجهاز.',
			'perfil.excluirPerdaCadernetaComDados' => ({required Object cadenas, required Object tentativas, required Object vias}) => 'سجل التسلق الخاص (${cadenas} إنجازات · ${tentativas} محاولات · ${vias} مسارات).',
			'perfil.excluirOQuePermaneceTitulo' => 'ما الذي يبقى',
			'perfil.excluirPermaneceContribuicoes' => 'المساهمات العامة على GitHub (رخصتا ODbL 1.0 وMPL 2.0) تبقى هناك.',
			'perfil.excluirPermaneceCroquisOffline' => 'تبقى المخططات المحفوظة دون إنترنت على هذا الجهاز.',
			'perfil.excluirCheckboxCiencia' => 'أدرك أن الحذف بعد 7 أيام لا يمكن التراجع عنه.',
			'perfil.excluirInstrucaoNome' => 'اكتب اسم ملفك الشخصي للتأكيد:',
			'perfil.excluirInstrucaoPalavraChave' => 'اكتب الكلمة أدناه للتأكيد:',
			'perfil.excluirCampoHint' => ({required Object alvo}) => 'اكتب "${alvo}"',
			'perfil.excluirBtnDefinitivo' => 'جدولة الحذف خلال 7 أيام',
			'perfil.excluirEmAndamento' => 'جارٍ جدولة حذف الحساب...',
			'perfil.excluirAgendamentoConfirmado' => ({required Object data}) => 'تمت جدولة الحذف. سيُحذف حسابك نهائيًا اعتبارًا من ${data}.',
			'perfil.excluirSemContaAtiva' => 'لا يوجد حساب مسجّل دخول نشط لحذفه.',
			'perfil.excluirPerfilNaoEncontrado' => 'تعذّر العثور على ملفك العام في السحابة. أكمل ملفك الشخصي أو حاول مجددًا.',
			'perfil.carenciaTitulo' => 'حذف الحساب مُجدوَل',
			'perfil.carenciaSubtitulo' => ({required Object data}) => 'سيتم حذف حسابك نهائيًا اعتبارًا من ${data}.',
			'perfil.carenciaCorpo' => 'خلال فترة السماح البالغة 7 أيام، تبقى مساهماتك في التطبيق مخفية ويظل الوصول مقفلًا حتى تلغي الحذف أو تسجّل الخروج. سنرسل بريدًا للتأكيد عند اكتمال الحذف.',
			'perfil.carenciaCancelarBtn' => 'إلغاء الحذف والعودة إلى التطبيق',
			'perfil.carenciaCancelando' => 'جارٍ إلغاء الحذف...',
			'perfil.carenciaSairBtn' => 'تسجيل الخروج',
			'perfil.carenciaContaJaExcluida' => 'تم حذف هذا الحساب نهائيًا بالفعل ولا يمكن استعادته. سجّل الخروج لمتابعة استخدام التطبيق دون حساب.',
			'perfil.carenciaSessaoExpirada' => 'انتهت صلاحية جلستك. سجّل الخروج ثم ادخل مجددًا لإلغاء الحذف.',
			'perfil.carenciaSemConexao' => 'لا يوجد اتصال بالإنترنت. اتصل بالإنترنت لإلغاء الحذف أو سجّل الخروج.',
			'perfil.carenciaErroTecnico' => 'تعذّر إلغاء الحذف حاليًا. حاول مرة أخرى بعد قليل.',
			'perfil.secaoContaEscaladas' => 'الحساب والتسلقات',
			'perfil.secaoAplicativoComunidade' => 'التطبيق والمجتمع',
			'perfil.conviteLoginSubtitulo' => 'زامن سجل التسلق في السحابة وشارك بالتصويت على الدرجات والتنبيهات والتعليقات.',
			'pico.compartilharTooltip' => 'مشاركة موقع التسلق',
			'pico.excluirGuiaTooltip' => 'حذف الدليل المحفوظ',
			'pico.buscarBoulderTooltip' => 'البحث عن بولدر',
			'pico.buscarViaTooltip' => 'البحث عن مسار تسلق',
			'pico.cardSetoresTitulo' => 'القطاعات ومسارات التسلق',
			'pico.cardSetoresSubtitulo' => 'استكشف القطاعات والمسارات والبولدر مع فلاتر وخرائط تفاعلية مدمجة',
			'pico.cardExplorarTitulo' => 'استكشف المكان',
			'pico.cardExplorarSubtitulo' => 'طرق الوصول والخرائط العامة للمخطط والطقس ومعلومات مفيدة.',
			'pico.cardRegrasTitulo' => 'القواعد والتوصيات',
			'pico.cardRegrasSubtitulo' => 'إرشادات السلوك البيئي وأساسيات السلامة وأخلاقيات التسلق وحسن التعايش.',
			'pico.cardComunidadeTitulo' => 'المجتمع',
			'pico.cardComunidadeSubtitulo' => 'الشبكات الاجتماعية ومجموعة WhatsApp والرعاة والأنشطة التجارية المحلية.',
			'pico.cardCreditosSubtitulo' => 'تعرّف على المؤلفين والمساهمين وكلمات الشكر.',
			'pico.voltarMapaSetor' => 'العودة إلى خريطة القطاع',
			'pico.croquiPor' => ({required Object autores}) => 'مخطط تسلق بواسطة ${autores}',
			'pico.infoLocal' => 'معلومات الموقع',
			'pico.campoNome' => 'الاسم',
			'pico.campoEstado' => 'الولاية',
			'pico.maisInfoSecao' => 'مزيد من المعلومات',
			'pico.mapasGerais' => 'الخرائط العامة',
			'pico.nenhumElemento' => 'لا توجد عناصر متاحة.',
			'pico.buscarBoulderHint' => 'ابحث عن بولدر (مثل: V4) أو قطاع...',
			'pico.buscarEscaladaHint' => 'ابحث عن مسار تسلق (مثل: 7a) أو قطاع...',
			'pico.dificuldadePrefixo' => ({required Object grau}) => 'درجة الصعوبة: ${grau}',
			'pico.ultimaAtualizacaoNaoInformada' => 'آخر تحديث: غير محدد',
			'pico.ultimaAtualizacaoHoje' => ({required Object hora}) => 'آخر تحديث: اليوم الساعة ${hora}',
			'pico.ultimaAtualizacaoOntem' => ({required Object hora}) => 'آخر تحديث: أمس الساعة ${hora}',
			'pico.ultimaAtualizacaoData' => ({required Object data, required Object hora}) => 'آخر تحديث: ${data} الساعة ${hora}',
			'pico.subExplorarTitulo' => 'استكشف الموقع',
			'pico.subIntroSubtitulo' => 'نظرة عامة ومقدمة عن الموقع.',
			'pico.subSobreLocal' => 'عن الموقع',
			'pico.subSobreLocalSubtitulo' => 'تاريخ الموقع الجبلي وأولى عمليات فتح المسارات والخصائص المحلية.',
			'pico.subComoChegar' => 'كيفية الوصول',
			'pico.subComoChegarSubtitulo' => 'إرشادات الوصول والملاحة حتى قاعدة الجدار الصخري.',
			'pico.subAbrirMaps' => 'فتح في Google Maps',
			'pico.subAbrirMapsSubtitulo' => 'عرض الموقع ورسم مسار الوصول إلى موقع التسلق.',
			'pico.subExtrasSubtitulo' => 'معلومات إضافية عن الموقع.',
			'pico.subComunidadeTitulo' => 'المجتمع',
			'pico.subInformacoes' => 'معلومات',
			'pico.subAssociacaoLocal' => 'جمعية التسلق المحلية',
			'pico.subParceiros' => 'الشركاء',
			'pico.subComercioLocal' => 'المتاجر والخدمات المحلية',
			'pico.subApoieTitulo' => 'ادعم موقع التسلق',
			'pico.subDoacaoPix' => 'التبرع عبر Pix',
			'pico.subDoacaoPixSubtitulo' => ({required Object chave}) => 'ساهم في تمويل حلقات التثبيت وسلاسل الفولاذ المقاوم للصدأ.\nمفتاح Pix: ${chave}',
			'pico.subPixCopiadoToast' => 'تم نسخ مفتاح Pix إلى الحافظة!',
			'pico.subProdutos' => 'منتجات ومستلزمات الموقع',
			'pico.subPatrocinador' => 'كن راعيًا',
			'pico.subPatrocinadorSubtitulo' => 'اربط علامتك التجارية بشكل أخلاقي ومستدام برياضة التسلق.',
			'pico.subEnviarInfo' => 'أرسل معلومة',
			'pico.subEnviarInfoSubtitulo' => 'ساهم باقتراح مسارات جديدة أو تصحيحات لمخطط التسلق.',
			'pico.regrasTitulo' => 'القواعد والتوصيات',
			'pico.regrasVazio' => 'لا توجد قواعد محددة مسجلة لهذا الموقع حاليًا. يُرجى اتباع قواعد السلوك البيئي وأخلاقيات التسلق القياسية.',
			'pico.gpsEmBreve' => 'ميزات GPS قريبًا',
			'pico.setorTituloPagina' => 'القطاعات ومسارات التسلق',
			'pico.setorCompartilharTooltip' => 'مشاركة القطاع',
			'pico.setorCompartilharGrupoTooltip' => 'مشاركة المنطقة',
			'pico.setorNenhumSetorDisponivel' => 'لا توجد قطاعات متاحة.',
			'pico.setorNenhumaViaDisponivel' => 'لا توجد مسارات متاحة.',
			'pico.setorNenhumBoulderDisponivel' => 'لا توجد مسارات بولدر متاحة.',
			'pico.setorNenhumSetorCadastrado' => 'لا توجد قطاعات أو مسارات تسلق مسجلة لهذا الموقع حاليًا.',
			'pico.setorNenhumSetorFiltrado' => 'لم يتم العثور على قطاعات تطابق الفلاتر المحددة.',
			'pico.setorNenhumaEscaladaFiltrada' => 'لم يتم العثور على مسارات تسلق تطابق الفلاتر المحددة.',
			'pico.setorVerNoCroqui' => 'عرض على المخطط',
			'pico.setorAbrirCroquiSemantics' => ({required Object nome}) => 'فتح مخطط التسلق لقطاع ${nome}',
			'pico.filtroPadrao' => 'افتراضي',
			'pico.filtroPadraoMisto' => 'افتراضي',
			'pico.filtroGrau' => 'الدرجة',
			'pico.filtroGrauMisto' => 'الدرجة',
			'pico.filtroAlfabetico' => 'أبجدي',
			'pico.filtroLocalizacao' => 'الموقع',
			'pico.filtroConquistaAutores' => 'فاتحو المسارات (المجهّزون)',
			'pico.filtroApenasClassicas' => 'الكلاسيكية فقط (★)',
			'pico.filtroClassicas' => 'الكلاسيكية (★)',
			'pico.filtroModalidadeInativa' => 'نوع تسلق غير مفعّل',
			'pico.filtroTodosGrausFaixa' => ({required Object min, required Object max}) => 'جميع الدرجات (من ${min} إلى ${max})',
			'pico.filtroTodosGraus' => 'جميع الدرجات',
			'pico.filtroGrauUnico' => ({required Object grau}) => 'الدرجة: ${grau}',
			'pico.filtroGrauFaixa' => ({required Object min, required Object max}) => 'الدرجة: ${min} إلى ${max}',
			'pico.filtroConectorA' => 'إلى',
			'pico.filtroFaixaGrauVias' => 'نطاق الدرجات (المسارات)',
			'pico.filtroFaixaGrauBoulders' => 'نطاق الدرجات (البولدر)',
			'pico.filtroFaixaGrau' => 'نطاق الدرجات',
			'pico.filtroAddSetorOuGrupo' => 'إضافة قطاع أو منطقة...',
			'pico.filtroAddSetor' => 'إضافة قطاع...',
			'pico.filtroTodosSetoresGruposAdd' => 'تمت إضافة جميع القطاعات والمناطق',
			'pico.filtroTodosSetoresAdd' => 'تمت إضافة جميع القطاعات',
			'pico.filtroNenhumLocalAtual' => 'لا توجد مواقع ضمن الفلاتر الحالية',
			'pico.filtroNenhumSetorAtual' => 'لا توجد قطاعات ضمن الفلاتر الحالية',
			'pico.filtroAddConquistador' => 'إضافة فاتح مسار...',
			'pico.filtroTodosConquistadoresAdd' => 'تمت إضافة جميع فاتحي المسارات',
			'pico.filtroNenhumConquistadorAtual' => 'لا يوجد فاتحو مسارات ضمن الفلاتر الحالية',
			'pico.croquiMapasInterativosContagem' => ({required Object n}) => 'المخططات التفاعلية (${n})',
			'pico.croquiAbrirMapaInterativo' => 'فتح المخطط التفاعلي',
			'pico.croquiTituloPagina' => 'مخطط تسلق تفاعلي',
			'pico.croquiMaisInfo' => 'مزيد من المعلومات',
			'pico.croquiVerMapas' => 'عرض الخرائط',
			'pico.croquiIrParaSetor' => 'الانتقال إلى القطاع',
			'pico.croquiIrParaGrupo' => 'الانتقال إلى المنطقة',
			'pico.croquiCentralizarTooltip' => 'توسيط الصورة',
			'pico.croquiPaginacaoDe' => ({required Object atual, required Object total}) => '${atual} من ${total}',
			'pico.filtroSecaoFiltros' => 'الفلاتر',
			'pico.filtroModalidadesTitulo' => 'أنواع التسلق',
			'pico.setorNenhumaEscaladaFiltrosAtuais' => 'لا توجد مسارات تسلق تطابق الفلاتر النشطة.',
			'pico.filtrosAtivos' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ar'))(n, zero: 'لا فلاتر نشطة', one: 'فلتر واحد نشط', two: 'فلتران نشطان', few: '${n} فلاتر نشطة', many: '${n} فلترًا نشطًا', other: '${n} فلتر نشط', ), 
			'sistema.modoExperimentalAtivo' => 'الوضع التجريبي مُفعّل',
			'sistema.sair' => 'خروج',
			'sistema.sessaoPreviaEncerradaTitulo' => 'انتهت جلسة المعاينة',
			'sistema.sessaoPreviaEncerradaCorpo' => 'انتهى الاتصال مع محرر سطح المكتب. نظرًا لأن وضع المعاينة مؤقت، استعدنا تلقائيًا كتالوج Aresta Climb الرسمي لتواصل التصفح.',
			'sistema.faseBetaTitulo' => 'مرحلة النسخة التجريبية المفتوحة',
			'sistema.faseBetaIntro' => 'Aresta Climb مبادرة مستقلة قيد التطوير النشط بالتعاون مع مجتمع المتسلقين.',
			'sistema.faseBetaItem1Titulo' => 'قطاعات ومخططات جديدة باستمرار',
			'sistema.faseBetaItem1Corpo' => 'تتوسع قاعدة بيانات المسارات والبولدر ومخططات التسلق والخرائط وتتجدد باستمرار.',
			'sistema.faseBetaItem2Titulo' => 'ميزات في تطور متواصل',
			'sistema.faseBetaItem2Corpo' => 'فلاتر متقدمة وأدوات ملاحة ثلاثية الأبعاد وتحسينات في الأداء قادمة في الطريق.',
			'sistema.faseBetaItem3Titulo' => 'بناء تشاركي مع المجتمع',
			'sistema.faseBetaItem3Corpo' => 'تجربتك الواقعية على الصخور أساسية لمساعدتنا على تحسين التفاصيل وتحديد الأولويات.',
			'sistema.instagramOficial' => 'حساب Instagram الرسمي',
			'sistema.comunidadeWhatsapp' => 'مجتمع WhatsApp',
			'sistema.enviarSugestao' => 'إرسال اقتراح',
			'sistema.rodapeVersaoBeta' => ({required Object versao}) => 'Aresta Climb v${versao} (نسخة تجريبية مفتوحة)',
			'sistema.atualizeParaBaixar' => 'حدّث Aresta لمواصلة تنزيل ومزامنة مخططات التسلق.',
			'sistema.atualizacaoRecomendada' => 'تحديث مُوصى به: يتوفر إصدار جديد.',
			'sistema.atualizar' => 'تحديث',
			'sistema.atualizacaoNecessaria' => 'تحديث\nمطلوب',
			'sistema.versaoAntigaCorpo' => 'إصدار Aresta لديك قديم جدًا ولم يعد مدعومًا. لمواصلة استخدام التطبيق واستكشاف مخططات التسلق، يُرجى التحديث من المتجر.',
			'sistema.atualizarAgora' => 'التحديث الآن',
			'sistema.previaFalhaConectar' => ({required Object codigo}) => 'تعذّر الاتصال بجلسة المعاينة "${codigo}".',
			'sistema.deepLinkNaoEncontrado' => ({required Object uid}) => 'تعذّر العثور على المسار أو القطاع المطابق للرمز "${uid}". تحقق من اتصالك بالإنترنت أو نزّل موقع التسلق مسبقًا.',
			'sistema.migracaoVerificando' => 'جارٍ التحقق من الاتصال بالإنترنت...',
			'sistema.migracaoBaixando' => 'جارٍ تنزيل كتالوج مخططات التسلق المحدّث...',
			'sistema.migracaoErro' => 'تعذّر تحديث قاعدة البيانات. يُرجى التحقق من اتصالك بالإنترنت.',
			'sistema.migracaoTitulo' => 'تحديث قاعدة البيانات',
			'sistema.migracaoCorpo' => 'يتضمن هذا الإصدار الجديد من التطبيق تحديثات هيكلية في كتالوج مخططات التسلق ويحتاج إلى المزامنة عبر الإنترنت مرة واحدة.',
			'sistema.migracaoTentarNovamente' => 'إعادة المحاولة',
			'sistema.confirmarPreviaTitulo' => 'الدخول إلى الوضع التجريبي؟',
			'sistema.confirmarPreviaCorpo' => ({required Object alvo}) => 'أنت على وشك توصيل التطبيق بالجلسة أو الخادم التجريبي "${alvo}". هل تريد المتابعة؟',
			'traducao_croqui.traduzidoPorIa' => 'مترجم بالذكاء الاصطناعي',
			'traducao_croqui.traducaoDesatualizada' => 'قد تكون الترجمة قديمة',
			'traducao_croqui.verOriginal' => 'عرض النص الأصلي',
			'traducao_croqui.verTraducao' => 'عرض الترجمة',
			'traducao_croqui.originalEm' => ({required Object idioma}) => 'الأصلي (${idioma})',
			'traducao_croqui.seloIaComAcao' => 'مترجم بالذكاء الاصطناعي · عرض النص الأصلي',
			'traducao_croqui.seloDesatualizadaComAcao' => 'قد تكون الترجمة قديمة · عرض النص الأصلي',
			'traducao_croqui.seloExibindoOriginalComAcao' => ({required Object idioma}) => 'الأصلي (${idioma}) · عرض الترجمة',
			'via.classica' => 'كلاسيكية',
			'via.grauMaximo' => 'أقصى درجة صعوبة',
			'via.grauOficial' => 'الدرجة الرسمية',
			'via.consensoComunidade' => 'إجماع المجتمع',
			'via.semVotos' => 'لا توجد أصوات بعد',
			'via.nAvaliacoes' => ({required Object n}) => '${n} تقييم',
			'via.distribuicaoVotos' => ({required Object n}) => 'توزيع الأصوات (${n})',
			'via.grauJustoCurto' => 'عادلة',
			'via.grauJustoZero' => 'درجة عادلة (0)',
			'via.grauJustoComNota' => ({required Object grau}) => 'عادلة (${grau})',
			'via.registreParaAvaliar' => 'سجّل صعودك لتقييم درجة الصعوبة',
			'via.confirmamGrauPct' => ({required Object pct}) => '${pct}% يؤكدون الدرجة',
			'via.sugeremGrauPct' => ({required Object pct, required Object sinal}) => '${pct}% يقترحون ${sinal}',
			'via.linhaNumero' => ({required Object n}) => 'الخط #${n}',
			'via.verNoCroquiInterativo' => 'عرض على المخطط التفاعلي',
			'via.compartilharTooltip' => 'مشاركة مسار التسلق',
			'via.reportarAlertaTooltip' => 'الإبلاغ عن تنبيه سلامة',
			'via.alertaRegistradoToast' => 'تم تسجيل تنبيه السلامة!',
			'via.comentarioAtualizadoToast' => 'تم تحديث التعليق!',
			'via.comentarioExcluidoToast' => 'تم حذف التعليق.',
			'via.ancoragemPrefixo' => ({required Object tipo}) => 'محطة الإرساء: ${tipo}',
			'via.enfiadasContagem' => ({required Object n}) => 'المراحل (${n})',
			'via.protecoesAbrev' => ({required Object n}) => '${n} نقاط تثبيت',
			'via.movelPrefixo' => ({required Object equip}) => 'معدات تقليدية: ${equip}',
			'via.historicoConquista' => 'التاريخ وفتح المسار',
			'via.conquistadores' => 'فاتحو المسار / المجهّزون',
			'via.abertura' => 'تاريخ الفتح',
			'via.manutencao' => 'الصيانة وإعادة التجهيز',
			'via.apoieManutencaoPix' => ({required Object chave}) => 'ادعم الصيانة (نسخ Pix: ${chave})',
			'via.pixManutencaoCopiadoToast' => 'تم نسخ مفتاح Pix إلى الحافظة!',
			'via.videosBetasContagem' => ({required Object n}) => 'مقاطع فيديو وبيتا (${n})',
			'via.betasComunidadeContagem' => ({required Object n}) => 'ملاحظات فنية (بيتا) من المجتمع (${n})',
			'via.editarComentarioTooltip' => 'تعديل التعليق',
			'via.excluirComentarioTooltip' => 'حذف التعليق',
			'via.editarComentarioTitulo' => 'تعديل التعليق',
			'via.editarComentarioSubtitulo' => 'حدّث ملاحظتك أو البيتا العامة لهذا المسار.',
			'via.excluirComentarioTitulo' => 'حذف التعليق؟',
			'via.excluirComentarioCorpo' => 'سيتم حذف تعليقك العام نهائيًا من هذا المسار.',
			'via.projeto' => 'مشروع',
			'via.mediaPrefixo' => ({required Object media}) => 'المتوسط ${media}',
			'via.artificialLivre' => ({required Object art, required Object livre}) => 'تسلق صناعي ${art} (${livre} حر)',
			'via.artificialPuro' => ({required Object art}) => 'تسلق صناعي ${art}',
			'via.guiaOficialConquistador' => 'الدليل الرسمي / فاتح المسار',
			'via.specExtensao' => 'الطول',
			'via.specParede' => 'ميل الجدار',
			'via.specExposicao' => 'مستوى التعرض',
			'via.specEnfiadas' => 'المراحل',
			'via.specComprimento' => 'الطول الكلي',
			'via.specMaiorEnfiada' => 'أطول مرحلة',
			'via.specDuracao' => 'المدة',
			'via.specTipo' => 'النوع',
			'via.specDistancia' => 'المسافة',
			'via.specAltura' => 'الارتفاع',
			'via.specProtecoes' => 'نقاط التثبيت',
			'via.secaoDescricao' => 'الوصف',
			'via.secaoPecasMoveis' => 'المعدات التقليدية',
			'via.secaoRackEquipamento' => 'العتاد والمعدات',
			'via.secaoDescricaoAcesso' => 'وصف الوصول',
			'via.secaoDescricaoAncoragem' => 'وصف محطة الإرساء',
			'via.enfiadaNumero' => ({required Object n}) => 'المرحلة ${n}',
			'via.betaEmOrigem' => ({required Object origem}) => 'بيتا على ${origem}',
			'via.assistirVideoBeta' => 'مشاهدة فيديو بيتا',
			'via.video' => 'فيديو',
			'via.consensoEmFormacao' => 'قيد التشكّل',
			'via.minimoVotosConsenso' => ({required Object minimo, required Object atual}) => 'الحد الأدنى ${minimo} أصوات (${atual}/${minimo})',
			_ => null,
		};
	}
}
