// ignore_for_file: text_direction_code_point_in_literal, text_direction_code_point_in_comment

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'فلوبورد';

  @override
  String get cancel => 'إلغاء';

  @override
  String get discardTyped => 'هل تريد تجاهل ما كتبته؟';

  @override
  String get discard => 'تجاهل';

  @override
  String get save => 'حفظ';

  @override
  String get close => 'إغلاق';

  @override
  String get delete => 'حذف';

  @override
  String get undo => 'تراجع';

  @override
  String get ok => 'حسنًا';

  @override
  String get doneButton => 'تم';

  @override
  String get apply => 'تطبيق';

  @override
  String get clear => 'مسح';

  @override
  String get back => 'رجوع';

  @override
  String get add => 'إضافة';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get restore => 'استعادة';

  @override
  String get activity => 'النشاط';

  @override
  String get boards => 'اللوحات';

  @override
  String get newBoard => 'لوحة جديدة';

  @override
  String get newTask => 'مهمة جديدة';

  @override
  String get inviteLink => 'رابط الدعوة';

  @override
  String get joinWithInviteLink => 'الانضمام برابط دعوة';

  @override
  String get description => 'الوصف';

  @override
  String get priority => 'الأولوية';

  @override
  String get assignee => 'المسؤول';

  @override
  String get dueDate => 'الموعد النهائي';

  @override
  String get labels => 'التصنيفات';

  @override
  String get overdue => 'متأخرة';

  @override
  String get dueSoon => 'يقترب موعدها';

  @override
  String get noDueDate => 'بلا موعد نهائي';

  @override
  String get noTasksYet => 'لا توجد مهام بعد';

  @override
  String get subtasks => 'المهام الفرعية';

  @override
  String get undoHint => 'يمكنك التراجع خلال بضع ثوانٍ.';

  @override
  String itemDeleted(String name) {
    return 'حُذف «⁨$name⁩»';
  }

  @override
  String get listSeparator => '، ';

  @override
  String namesAnd(String names, String last) {
    return '$names و$last';
  }

  @override
  String namesMore(String names, int count) {
    return '$names +$count';
  }

  @override
  String get columnTodo => 'للتنفيذ';

  @override
  String get columnInProgress => 'قيد التنفيذ';

  @override
  String get columnDone => 'مكتملة';

  @override
  String get priorityLow => 'منخفضة';

  @override
  String get priorityMedium => 'متوسطة';

  @override
  String get priorityHigh => 'عالية';

  @override
  String prioritySemantics(String code, String priority) {
    return 'أولوية $priority، $code';
  }

  @override
  String get labelBug => 'خلل';

  @override
  String get labelFeature => 'ميزة';

  @override
  String get labelDesign => 'تصميم';

  @override
  String get labelBackend => 'Backend';

  @override
  String get labelFrontend => 'Frontend';

  @override
  String get labelDocs => 'توثيق';

  @override
  String get labelUrgent => 'عاجل';

  @override
  String get roleOwner => 'مالك';

  @override
  String get roleEditor => 'محرر';

  @override
  String get roleViewer => 'مشاهد';

  @override
  String get colorGreen => 'أخضر';

  @override
  String get colorRust => 'برتقالي داكن';

  @override
  String get colorOchre => 'أصفر داكن';

  @override
  String get colorIndigo => 'أزرق بنفسجي';

  @override
  String get colorPlum => 'بنفسجي داكن';

  @override
  String get colorClay => 'بني فاتح';

  @override
  String get colorOlive => 'أخضر زيتوني';

  @override
  String get colorSlate => 'أزرق رمادي';

  @override
  String get colorMoss => 'أخضر فاتح';

  @override
  String get colorStone => 'رمادي فاتح';

  @override
  String get messageNetwork => 'لا يوجد اتصال بالشبكة. تحقق من الاتصال ثم حاول مجددًا.';

  @override
  String get messagePermission => 'ليست لديك صلاحية لتنفيذ ذلك.';

  @override
  String get messageNotFound => 'هذا العنصر لم يعد موجودًا. ربما حذفه شخص آخر.';

  @override
  String get messageUnexpected => 'حدث خطأ ما. حاول مجددًا.';

  @override
  String messageAccountExistsGoogle(String email) {
    return 'يوجد حساب بكلمة مرور للبريد ⁨$email⁩. سجّل الدخول أدناه، وسيُربط حسابك على Google للمرة القادمة.';
  }

  @override
  String get messageGoogleUnavailable =>
      'تسجيل الدخول عبر Google غير متاح على هذا الجهاز. استخدم بريدك الإلكتروني هنا.';

  @override
  String get messageInvalidEmail => 'يبدو أن عنوان البريد الإلكتروني غير صحيح.';

  @override
  String get messageAccountDisabled => 'هذا الحساب معطّل.';

  @override
  String get messageNoAccountForEmail => 'لا يوجد حساب بهذا البريد الإلكتروني.';

  @override
  String get messageNobodyWithEmail => 'لا يوجد هنا حساب أكّد هذا البريد الإلكتروني. أرسل رابط الدعوة بدلًا من ذلك.';

  @override
  String get messageNoAccountForUsername => 'لا يوجد حساب باسم المستخدم هذا.';

  @override
  String get messageBadCredentials => 'البريد الإلكتروني أو كلمة المرور غير صحيحة.';

  @override
  String get messageEmailInUse => 'يوجد حساب بهذا البريد الإلكتروني بالفعل.';

  @override
  String get messageEmailTakenSignIn => 'هذا البريد الإلكتروني مسجّل بالفعل. سجّل الدخول به، أو استخدم Google أعلاه.';

  @override
  String get messageEmailTakenTryGoogle =>
      'هذا البريد الإلكتروني مسجّل بالفعل، على الأرجح عبر Google. جرّب Google أعلاه.';

  @override
  String get messageExistingAccountRefused =>
      'كلمة المرور هذه ليست للحساب المرتبط بهذا البريد الإلكتروني. ربما يستخدم Google: جرّب الزر أعلاه.';

  @override
  String get messageGoogleAccountInUse => 'حساب Google هذا مرتبط بالفعل بحساب آخر على فلوبورد.';

  @override
  String get messageOtherAccount => 'هذا حساب Google مختلف. اختر الحساب الذي تستخدمه هنا.';

  @override
  String get messageWeakPassword => 'اختر كلمة مرور من 6 أحرف على الأقل.';

  @override
  String get messageTooManyAttempts => 'محاولات كثيرة جدًا. انتظر قليلًا ثم حاول مجددًا.';

  @override
  String get messageSignInCancelled => 'أُلغي تسجيل الدخول.';

  @override
  String get messageSignInMethodDisabled => 'طريقة تسجيل الدخول هذه غير مفعّلة في التطبيق بعد.';

  @override
  String messageFromProvider(String text) {
    return 'حدث خطأ ما. حاول مجددًا.';
  }

  @override
  String get messageEnterEmailAndPassword => 'أدخل بريدك الإلكتروني وكلمة المرور.';

  @override
  String get messageCreateNeedsEmailAndPassword => 'أدخل بريدًا إلكترونيًا وكلمة مرور أعلاه، ثم اضغط «إنشاء حساب».';

  @override
  String get messageResetNeedsEmail => 'أدخل بريدك الإلكتروني أعلاه أولًا، ثم اضغط «نسيت كلمة المرور؟».';

  @override
  String get messageUsernameTaken => 'اسم المستخدم هذا محجوز.';

  @override
  String get messageUsernameInvalid =>
      'يجب أن يتكون اسم المستخدم من 3 إلى 20 حرفًا: أحرف إنجليزية وأرقام وشرطة سفلية فقط.';

  @override
  String get messagePickerFailed => 'تعذّر فتح نافذة اختيار الصور.';

  @override
  String get messageNotAnImage => 'تعذّرت قراءة هذا الملف كصورة.';

  @override
  String get messagePhotoTooLarge => 'هذه الصورة كبيرة جدًا حتى بعد ضغطها. جرّب صورة أخرى.';

  @override
  String get messageImageTooLarge => 'هذه الصورة كبيرة جدًا حتى بعد ضغطها. جرّب صورة أخرى.';

  @override
  String messageAttachmentLimit(int count) {
    return 'الحد الأقصى للمرفقات في كل مهمة: $count.';
  }

  @override
  String get messageEnterPassword => 'أدخل كلمة المرور.';

  @override
  String get messageAccountNotDeleted => 'تعذّر حذف كل شيء حتى الآن. تحقق من اتصالك ثم حاول مرة أخرى لإكمال الحذف.';

  @override
  String get messageLostBoards => 'انقطع الاتصال المباشر بلوحاتك.';

  @override
  String get messageDemoBoardsFailed => 'تعذّر إعداد لوحاتك التجريبية. افتح التطبيق من جديد لإعادة المحاولة.';

  @override
  String get messageLostTasks => 'انقطع الاتصال المباشر بمهام هذه اللوحة.';

  @override
  String get messageEnterEmailOrUsername => 'أدخل بريدًا إلكترونيًا أو اسم مستخدم.';

  @override
  String messageAlreadyMember(String name) {
    return '⁨$name⁩ من أعضاء اللوحة بالفعل.';
  }

  @override
  String get messageInviteClosed => 'رابط الدعوة هذا لم يعد يعمل. اطلب رابطًا جديدًا.';

  @override
  String get messageCsvEmpty => 'هذا الملف فارغ.';

  @override
  String get messageCsvNoTitle => 'لا يوجد عمود باسم «العنوان». يجب أن يبدأ الملف بصف عناوين كالذي ينتجه «تصدير CSV».';

  @override
  String messageImportNoMember(String name) {
    return 'لا يوجد عضو في اللوحة باسم «⁨$name⁩»، لذا أُسندت المهمة إليك.';
  }

  @override
  String messageImportSeveralMembers(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'يوجد $count عضو باسم «⁨$name⁩»',
      many: 'يوجد $count عضوًا باسم «⁨$name⁩»',
      few: 'يوجد $count أعضاء باسم «⁨$name⁩»',
      two: 'يوجد عضوان باسم «⁨$name⁩»',
      one: 'يوجد عضو واحد باسم «⁨$name⁩»',
      zero: 'لا يوجد عضو باسم «⁨$name⁩»',
    );
    return '$_temp0، وأُسندت المهمة إلى أولهم. تأكد من أنه الشخص المقصود.';
  }

  @override
  String get firebaseUnreachable => 'تعذّر الاتصال بـ Firebase';

  @override
  String get signIn => 'تسجيل الدخول';

  @override
  String get signInTagline => 'لوحات مباشرة يعدّلها فريقك معًا.';

  @override
  String get continueWithGoogle => 'المتابعة عبر Google';

  @override
  String get orWithEmail => 'أو بالبريد الإلكتروني';

  @override
  String get email => 'البريد الإلكتروني';

  @override
  String get password => 'كلمة المرور';

  @override
  String get forgotPassword => 'نسيت كلمة المرور؟';

  @override
  String get hidePassword => 'إخفاء كلمة المرور';

  @override
  String get showPassword => 'إظهار كلمة المرور';

  @override
  String get continueAsGuest => 'المتابعة كضيف';

  @override
  String get noAccountNeeded => 'لا حاجة إلى حساب';

  @override
  String get noAccount => 'ليس لديك حساب؟ ';

  @override
  String get createOne => 'إنشاء حساب';

  @override
  String get signInHeadline => 'لوحات يعدّلها فريقك معًا، مباشرةً.';

  @override
  String get signInPresence => 'اعرف من على اللوحة أثناء عملك';

  @override
  String get signInDrag => 'اسحب البطاقات ليرى الجميع حركتها';

  @override
  String get signInAi => 'قسّم المهام الكبيرة إلى مهام فرعية بالذكاء الاصطناعي';

  @override
  String get signInFailedTitle => 'تعذّر تسجيل الدخول';

  @override
  String signInFailedBody(String email) {
    return 'إما أن كلمة المرور غير صحيحة، أو لا يوجد حساب بعد للبريد ⁨$email⁩، أو أنه مسجّل عبر Google (دون كلمة مرور هنا).';
  }

  @override
  String get createAccount => 'إنشاء حساب';

  @override
  String get tryGoogle => 'الدخول عبر Google بدلًا من ذلك';

  @override
  String passwordResetSent(String email) {
    return 'أُرسلت رسالة إعادة تعيين كلمة المرور إلى ⁨$email⁩';
  }

  @override
  String get onboardingOrganizeTitle => 'تنظيم مرئي';

  @override
  String get onboardingOrganizeBody =>
      'أعمدة وبطاقات وأولويات تفهمها بنظرة واحدة. اسحب المهام عبر اللوحة كلما تقدم العمل.';

  @override
  String get onboardingLiveTitle => 'عمل جماعي مباشر';

  @override
  String get onboardingLiveBody => 'اعرف من على اللوحة، وما الذي تغيّر لحظة حدوثه.';

  @override
  String get onboardingAiTitle => 'التقسيم بالذكاء الاصطناعي';

  @override
  String get onboardingAiBody =>
      'حوّل البطاقة الغامضة إلى قائمة خطوات. يقترح الذكاء الاصطناعي الخطوات، وتؤشّر أنت على ما أنجزته منها.';

  @override
  String get skip => 'تخطي';

  @override
  String get next => 'التالي';

  @override
  String get getStarted => 'البدء';

  @override
  String pageOf(int page, int total) {
    return 'الصفحة $page من $total';
  }

  @override
  String get sampleCopy => 'النصوص';

  @override
  String get sampleOffline => 'دون اتصال';

  @override
  String get samplePresence => 'على اللوحة الآن';

  @override
  String get sampleCursors => 'عرض المؤشرات مباشرةً';

  @override
  String get sampleSubtaskSchema => 'تحديد بنية بيانات التواجد';

  @override
  String get sampleSubtaskCursors => 'تنعيم حركة المؤشرات في الواجهة';

  @override
  String get sampleSubtaskIdle => 'تعتيم غير النشطين';

  @override
  String progressOf(int done, int total) {
    return '$done من $total';
  }

  @override
  String restoredBoard(String name) {
    return 'استُعيدت اللوحة «⁨$name⁩»';
  }

  @override
  String get demoNote => 'هذه نسختك التجريبية. غيّر فيها كما تشاء.';

  @override
  String verifyEmail(String email) {
    return 'أكّد ⁨$email⁩ من الرابط الذي نرسله إليك. قبل ذلك لا يستطيع الآخرون دعوتك عبر البريد الإلكتروني.';
  }

  @override
  String get sendAgain => 'إرسال مرة أخرى';

  @override
  String verificationSent(String email) {
    return 'أُرسلت رسالة إلى ⁨$email⁩. إن لم تصل، فابحث عنها في البريد غير المرغوب فيه.';
  }

  @override
  String get filterAll => 'الكل';

  @override
  String get filterShared => 'المشتركة';

  @override
  String get filterArchived => 'المؤرشفة';

  @override
  String get noArchivedBoards => 'لا توجد لوحات مؤرشفة.';

  @override
  String get archivedBoardsFailed => 'تعذّر تحميل اللوحات المؤرشفة.';

  @override
  String noBoardsMatch(String query) {
    return 'لا توجد لوحات تطابق «⁨$query⁩».';
  }

  @override
  String get noSharedBoards => 'لا توجد لوحات مشتركة بعد. تظهر هنا اللوحات التي يدعوك إليها الآخرون.';

  @override
  String boardsSubtitle(int count, int shared) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count لوحة',
      many: '$count لوحة',
      few: '$count لوحات',
      two: 'لوحتان',
      one: 'لوحة واحدة',
      zero: 'لا توجد لوحات',
    );
    return '$_temp0 · المشتركة معك: $shared';
  }

  @override
  String get searchBoards => 'البحث في اللوحات';

  @override
  String get closeSearch => 'إغلاق البحث';

  @override
  String get searchBoardsHint => 'البحث عن لوحة بالاسم';

  @override
  String get tableBoard => 'اللوحة';

  @override
  String get tableProgress => 'التقدم';

  @override
  String get tableMembers => 'الأعضاء';

  @override
  String get tableViewing => 'على اللوحة الآن';

  @override
  String get tableUpdated => 'آخر تحديث';

  @override
  String taskBreakdown(int todo, int doing, int done) {
    return 'للتنفيذ: $todo · قيد التنفيذ: $doing · مكتملة: $done';
  }

  @override
  String get noOne => 'لا أحد';

  @override
  String membersUpdated(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عضو',
      many: '$count عضوًا',
      few: '$count أعضاء',
      two: 'عضوان',
      one: 'عضو واحد',
      zero: 'لا أعضاء',
    );
    return '$_temp0 · آخر تحديث $time';
  }

  @override
  String namesViewing(String names) {
    return 'على اللوحة الآن: $names';
  }

  @override
  String archivedUpdated(String time) {
    return 'مؤرشفة · آخر تحديث $time';
  }

  @override
  String get createFirstBoard => 'أنشئ لوحتك الأولى';

  @override
  String get createFirstBoardBody => 'تضم اللوحات أعمدتك وبطاقاتك.\nادعُ فريقك بعد إعداد اللوحة.';

  @override
  String get name => 'الاسم';

  @override
  String get boardName => 'اسم اللوحة';

  @override
  String get colour => 'اللون';

  @override
  String get startingPoint => 'نقطة البداية';

  @override
  String get create => 'إنشاء';

  @override
  String get join => 'انضمام';

  @override
  String get pasteInviteLink => 'الصق رابط دعوة للمتابعة.';

  @override
  String get templateBlank => 'فارغة';

  @override
  String get templateBlankBody => 'ثلاثة أعمدة فارغة.';

  @override
  String get templateSprint => 'لوحة Sprint';

  @override
  String get templateSprintBody => 'تخطيط Sprint مدته أسبوعان وتنفيذه وتسليمه.';

  @override
  String get templateSprintGoal => 'كتابة هدف الـ Sprint';

  @override
  String get templateSprintBacklog => 'ترتيب الـ Backlog';

  @override
  String get templateSprintEstimate => 'تقدير نقاط المهام (Story points)';

  @override
  String get templateSprintStandup => 'ملاحظات الاجتماع اليومي';

  @override
  String get templateSprintKickoff => 'انطلاق الـ Sprint';

  @override
  String get templateContent => 'تقويم المحتوى';

  @override
  String get templateContentBody => 'تخطيط المنشورات ومتابعتها من الفكرة إلى النشر.';

  @override
  String get templateContentIdeas => 'عصف ذهني لأفكار المنشورات';

  @override
  String get templateContentOutline => 'إعداد مخطط أولي';

  @override
  String get templateContentDraft => 'كتابة المسودة الأولى';

  @override
  String get templateContentCover => 'تصميم صورة الغلاف';

  @override
  String get templateContentCreated => 'إنشاء تقويم المحتوى';

  @override
  String get templateBugs => 'متابعة الأعطال البرمجية';

  @override
  String get templateBugsBody => 'فرز المشكلات وإصلاحها والتحقق منها.';

  @override
  String get templateBugsTriage => 'فرز البلاغات الجديدة';

  @override
  String get templateBugsReproduce => 'إعادة إنتاج الخلل وتحديد خطورته';

  @override
  String get templateBugsFix => 'إصلاح الخلل وإضافة اختبار يمنع تكراره';

  @override
  String get templateBugsCreated => 'إنشاء لوحة متابعة الأعطال البرمجية';

  @override
  String statTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '<b>$count</b> مهمة',
      many: '<b>$count</b> مهمة',
      few: '<b>$count</b> مهام',
      two: '<b>مهمتان</b>',
      one: 'مهمة <b>واحدة</b>',
      zero: '<b>لا</b> مهام',
    );
    return '$_temp0';
  }

  @override
  String statDone(int count) {
    return 'مكتملة: <b>$count</b>';
  }

  @override
  String statOverdue(int count) {
    return 'متأخرة: <b>$count</b>';
  }

  @override
  String updatedAt(String time) {
    return 'آخر تحديث $time';
  }

  @override
  String get filter => 'تصفية';

  @override
  String get share => 'مشاركة';

  @override
  String get filterAndSearch => 'التصفية والبحث (/)';

  @override
  String get viewOnly => 'للعرض فقط';

  @override
  String get boardMenu => 'قائمة اللوحة';

  @override
  String get selectTasks => 'تحديد مهام';

  @override
  String get exitSelection => 'إنهاء التحديد';

  @override
  String get exportCsv => 'تصدير CSV';

  @override
  String get importCsv => 'استيراد CSV';

  @override
  String get boardSettings => 'إعدادات اللوحة';

  @override
  String columnSemantics(String column, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة',
      many: '$count مهمة',
      few: '$count مهام',
      two: 'مهمتان',
      one: 'مهمة واحدة',
      zero: 'لا توجد مهام',
    );
    return '$column، $_temp0';
  }

  @override
  String columnTabSemantics(String column, int count) {
    return '$column، $count';
  }

  @override
  String addTaskTo(String column) {
    return 'إضافة مهمة إلى «$column» (n)';
  }

  @override
  String get tapToSelect => 'اضغط على البطاقات لتحديدها';

  @override
  String selectedCount(int count) {
    return 'المحدد: $count';
  }

  @override
  String get moveTo => 'نقل إلى';

  @override
  String moveToColumn(String column) {
    return 'نقل إلى «$column»';
  }

  @override
  String deleteTasksTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حذف $count مهمة؟',
      many: 'حذف $count مهمة؟',
      few: 'حذف $count مهام؟',
      two: 'حذف مهمتين؟',
      one: 'حذف مهمة واحدة؟',
      zero: 'لا توجد مهام للحذف',
    );
    return '$_temp0';
  }

  @override
  String get taskMoved => 'نُقلت البطاقة';

  @override
  String taskMovedTo(String column) {
    return 'نُقلت إلى «$column»';
  }

  @override
  String tasksMoved(int count, String column) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'نُقلت $count مهمة إلى «$column»',
      many: 'نُقلت $count مهمة إلى «$column»',
      few: 'نُقلت $count مهام إلى «$column»',
      two: 'نُقلت مهمتان إلى «$column»',
      one: 'نُقلت مهمة واحدة إلى «$column»',
      zero: 'لم تُنقل أي مهمة',
    );
    return '$_temp0';
  }

  @override
  String tasksDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حُذفت $count مهمة',
      many: 'حُذفت $count مهمة',
      few: 'حُذفت $count مهام',
      two: 'حُذفت مهمتان',
      one: 'حُذفت مهمة واحدة',
      zero: 'لم تُحذف أي مهمة',
    );
    return '$_temp0';
  }

  @override
  String get emptyTodoTitle => 'لا توجد مهام للتنفيذ';

  @override
  String get emptyTodoPhone => 'اضغط «مهمة جديدة» لإضافة البطاقة الأولى.';

  @override
  String get emptyTodoDesktop => 'أضف بطاقة بزر + أو اسحب بطاقة إلى هنا.';

  @override
  String get emptyProgressTitle => 'لا توجد مهام قيد التنفيذ';

  @override
  String get emptyProgressPhone => 'اضغط مطولًا على بطاقة في عمود آخر وأفلتها على تبويب «قيد التنفيذ».';

  @override
  String get emptyProgressDesktop => 'اسحب بطاقة إلى هنا عند بدء العمل.';

  @override
  String get emptyDoneTitle => 'لا توجد مهام مكتملة بعد';

  @override
  String get emptyDonePhone => 'اضغط مطولًا على بطاقة في عمود آخر وأفلتها على تبويب «مكتملة».';

  @override
  String get emptyDoneDesktop => 'اسحب بطاقة إلى هنا عند الانتهاء منها.';

  @override
  String get emptyBoardBody => 'أضف البطاقة الأولى واسحبها عبر الأعمدة كلما تقدم العمل.';

  @override
  String get addFirstTask => 'إضافة المهمة الأولى';

  @override
  String viewingCount(int count) {
    return 'على اللوحة الآن: $count';
  }

  @override
  String viewingSemantics(int count, String names) {
    return 'على اللوحة الآن ($count): $names';
  }

  @override
  String assignedToSemantics(String name) {
    return 'المسؤول: ⁨$name⁩';
  }

  @override
  String subtasksSemantics(int done, int total) {
    return 'المهام الفرعية المكتملة: $done من $total';
  }

  @override
  String overdueSemantics(String date) {
    return 'متأخرة منذ $date';
  }

  @override
  String dueOn(String date) {
    return 'الموعد النهائي · $date';
  }

  @override
  String dueSoonOn(String date) {
    return 'يقترب موعدها · $date';
  }

  @override
  String overdueOn(String date) {
    return 'متأخرة · $date';
  }

  @override
  String get csvTitle => 'العنوان';

  @override
  String get csvColumn => 'العمود';

  @override
  String get csvSubtasksDone => 'المهام الفرعية المكتملة';

  @override
  String get csvSubtasksTotal => 'إجمالي المهام الفرعية';

  @override
  String get csvComments => 'التعليقات';

  @override
  String csvDownloaded(String file) {
    return 'تم تنزيل الملف ⁨$file⁩';
  }

  @override
  String get csvWebOnly => 'التصدير متاح على الويب فقط.';

  @override
  String get csvNoRows => 'لا توجد في هذا الملف صفوف مهام لها عنوان.';

  @override
  String csvImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'استُوردت $count مهمة.',
      many: 'استُوردت $count مهمة.',
      few: 'استُوردت $count مهام.',
      two: 'استُوردت مهمتان.',
      one: 'استُوردت مهمة واحدة.',
      zero: 'لم تُستورد أي مهمة.',
    );
    return '$_temp0';
  }

  @override
  String csvImportedReview(int count, int review) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'استُوردت $count مهمة',
      many: 'استُوردت $count مهمة',
      few: 'استُوردت $count مهام',
      two: 'استُوردت مهمتان',
      one: 'استُوردت مهمة واحدة',
      zero: 'لم تُستورد أي مهمة',
    );
    return '$_temp0، وعدد ما يحتاج إلى مراجعة: $review.';
  }

  @override
  String get review => 'مراجعة';

  @override
  String needReviewTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة تحتاج إلى مراجعة',
      many: '$count مهمة تحتاج إلى مراجعة',
      few: '$count مهام تحتاج إلى مراجعة',
      two: 'مهمتان تحتاجان إلى مراجعة',
      one: 'مهمة واحدة تحتاج إلى مراجعة',
      zero: 'لا توجد مهام للمراجعة',
    );
    return '$_temp0';
  }

  @override
  String get archiveBoardTitle => 'أرشفة اللوحة؟';

  @override
  String archiveBoardBody(String name) {
    return 'ستختفي «⁨$name⁩» لدى الجميع. يمكنك استعادتها لاحقًا من اللوحات ← المؤرشفة.';
  }

  @override
  String get archive => 'أرشفة';

  @override
  String get archiveBoard => 'أرشفة اللوحة';

  @override
  String get archiveBoardHint => 'إخفاؤها لدى الجميع. يمكن استعادتها لاحقًا من اللوحات ← المؤرشفة.';

  @override
  String get deleteBoardTitle => 'حذف اللوحة؟';

  @override
  String deleteBoardBody(String name) {
    return 'ستُحذف «⁨$name⁩» وكل مهامها نهائيًا. يمكنك التراجع خلال بضع ثوانٍ.';
  }

  @override
  String get deleteBoard => 'حذف اللوحة';

  @override
  String get deleteBoardHint => 'حذف نهائي يشمل كل المهام وسجلها.';

  @override
  String get boardColour => 'لون اللوحة';

  @override
  String get members => 'الأعضاء';

  @override
  String get tapRole => 'اضغط على الدور لتغييره.';

  @override
  String get dangerZone => 'إجراءات حساسة';

  @override
  String get changeRole => 'تغيير الدور';

  @override
  String get remove => 'إزالة';

  @override
  String get removeFromBoard => 'إزالة من اللوحة';

  @override
  String removeMemberTitle(String name) {
    return 'إزالة ⁨$name⁩؟';
  }

  @override
  String get removeMemberBody => 'ينتهي الوصول إلى اللوحة فورًا، وتبقى البطاقات والتعليقات.';

  @override
  String get removeMemberLinkBody =>
      'ينتهي الوصول إلى اللوحة فورًا، وتبقى البطاقات والتعليقات. رابط الدعوة مفعّل، فأوقفه لمنع العودة من خلاله.';

  @override
  String get leave => 'مغادرة';

  @override
  String get leaveBoard => 'مغادرة اللوحة';

  @override
  String get leaveBoardTitle => 'مغادرة هذه اللوحة؟';

  @override
  String leaveBoardBody(String name) {
    return 'لن يمكنك فتح «⁨$name⁩» وستحتاج إلى دعوة جديدة للعودة. تبقى بطاقاتك وتعليقاتك.';
  }

  @override
  String leftBoard(String name) {
    return 'غادرت «⁨$name⁩».';
  }

  @override
  String boardGone(String name) {
    return 'لم تعد «⁨$name⁩» متاحة لك.';
  }

  @override
  String get shareBoard => 'مشاركة اللوحة';

  @override
  String shareSubtitle(String board) {
    return '⁨$board⁩ · يمكن لأي شخص لديه الرابط التعديل';
  }

  @override
  String get linkOn => 'يمكن لأي شخص لديه الرابط الانضمام';

  @override
  String get linkOff => 'الرابط معطّل';

  @override
  String get copyLink => 'نسخ الرابط';

  @override
  String get copied => 'تم النسخ';

  @override
  String get addMember => 'إضافة عضو';

  @override
  String get addMemberHint => 'بالبريد الإلكتروني، أو بـ ⁨@username⁩ لمن لديه اسم مستخدم.';

  @override
  String get addMemberField => 'البريد الإلكتروني أو ⁨@username⁩';

  @override
  String memberAdded(String name) {
    return 'أُضيف ⁨$name⁩ إلى اللوحة.';
  }

  @override
  String get boardMembers => 'أعضاء اللوحة';

  @override
  String inColumn(String column) {
    return 'في «$column»';
  }

  @override
  String get taskTitle => 'العنوان';

  @override
  String get taskTitleHint => 'ما المطلوب إنجازه؟';

  @override
  String get formatHint => '**عريض**  *مائل*  `كود`  [رابط](url)';

  @override
  String get createTask => 'إنشاء المهمة';

  @override
  String get editTask => 'تعديل المهمة';

  @override
  String editedMeanwhile(String name) {
    return 'تغيّرت البطاقة أثناء تعديلك لها، بواسطة ⁨$name⁩. الحفظ يُبقي ما غيّرته أنت.';
  }

  @override
  String get closeTask => 'إغلاق المهمة';

  @override
  String get removeAttachment => 'إزالة المرفق';

  @override
  String get openAttachment => 'فتح المرفق';

  @override
  String get addAttachment => 'إضافة مرفق';

  @override
  String get addImage => 'إضافة صورة';

  @override
  String get deleteTaskTitle => 'حذف المهمة؟';

  @override
  String get deleteTask => 'حذف المهمة';

  @override
  String get noDescription => 'لا يوجد وصف بعد.';

  @override
  String alsoEdited(String name) {
    return 'يوجد تعديل متزامن من ⁨$name⁩ على هذه البطاقة، والمعروض هو أحدث نسخة';
  }

  @override
  String get moreActions => 'إجراءات أخرى';

  @override
  String get status => 'الحالة';

  @override
  String get due => 'الموعد النهائي';

  @override
  String get none => 'لا يوجد';

  @override
  String get editLabels => 'تعديل التصنيفات';

  @override
  String get comments => 'التعليقات';

  @override
  String get noComments => 'لا توجد تعليقات بعد.';

  @override
  String get writeComment => 'كتابة تعليق';

  @override
  String get send => 'إرسال';

  @override
  String get thinking => 'جارٍ التفكير…';

  @override
  String get suggestSubtasks => 'اقتراح مهام فرعية';

  @override
  String get generalList => 'قائمة عامة تناسب أي مهمة، ولم تُعدّ لهذه المهمة.';

  @override
  String historyCreated(String name) {
    return 'إنشاء البطاقة بواسطة ⁨$name⁩';
  }

  @override
  String historyImported(String name) {
    return 'استيراد البطاقة بواسطة ⁨$name⁩';
  }

  @override
  String historyEdited(String name) {
    return 'تعديل البطاقة بواسطة ⁨$name⁩';
  }

  @override
  String historyMoved(String name, String column) {
    return 'نقل البطاقة إلى «$column» بواسطة ⁨$name⁩';
  }

  @override
  String historyCommented(String name) {
    return 'تعليق على البطاقة من ⁨$name⁩';
  }

  @override
  String historyPriority(String name, String from, String to) {
    return 'تغيير الأولوية من «$from» إلى «$to» بواسطة ⁨$name⁩';
  }

  @override
  String historyCreatedTask(String name, String title) {
    return 'إنشاء <b>«⁨$title⁩»</b> بواسطة ⁨$name⁩';
  }

  @override
  String historyImportedTask(String name, String title) {
    return 'استيراد <b>«⁨$title⁩»</b> بواسطة ⁨$name⁩';
  }

  @override
  String historyEditedTask(String name, String title) {
    return 'تعديل <b>«⁨$title⁩»</b> بواسطة ⁨$name⁩';
  }

  @override
  String historyMovedTask(String name, String title, String column) {
    return 'نقل <b>«⁨$title⁩»</b> إلى «$column» بواسطة ⁨$name⁩';
  }

  @override
  String historyCommentedTask(String name, String title) {
    return 'تعليق على <b>«⁨$title⁩»</b> من ⁨$name⁩';
  }

  @override
  String allMembers(String board) {
    return '⁨$board⁩ · كل الأعضاء';
  }

  @override
  String get noActivity => 'لا يوجد نشاط بعد';

  @override
  String eventCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count حدث',
      many: '$count حدثًا',
      few: '$count أحداث',
      two: 'حدثان',
      one: 'حدث واحد',
      zero: 'لا أحداث',
    );
    return '$_temp0';
  }

  @override
  String get today => 'اليوم';

  @override
  String get yesterday => 'أمس';

  @override
  String todayAt(String time) {
    return 'اليوم، $time';
  }

  @override
  String get velocity => 'وتيرة الإنجاز';

  @override
  String completedThisWeek(int count) {
    return 'المكتملة هذا الأسبوع: $count';
  }

  @override
  String completedOn(int count, String date) {
    return 'المكتملة في $date: $count';
  }

  @override
  String get myTasks => 'مهامي';

  @override
  String assignedToYou(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة مسندة إليك',
      many: '$count مهمة مسندة إليك',
      few: '$count مهام مسندة إليك',
      two: 'مهمتان مسندتان إليك',
      one: 'مهمة واحدة مسندة إليك',
      zero: 'لا توجد مهام مسندة إليك',
    );
    return '$_temp0 · في كل اللوحات';
  }

  @override
  String get nothingAssigned => 'لا توجد مهام مسندة إليك حاليًا.';

  @override
  String get upcoming => 'القادمة';

  @override
  String get inbox => 'الإشعارات';

  @override
  String unreadCount(int count) {
    return 'غير المقروءة: $count';
  }

  @override
  String get markAllRead => 'تحديد الكل كمقروء';

  @override
  String get noNotifications => 'لا توجد إشعارات بعد';

  @override
  String get loadMore => 'تحميل المزيد';

  @override
  String get unread => 'غير مقروء';

  @override
  String tabUnread(String tab, int count) {
    return '$tab، غير المقروءة: $count';
  }

  @override
  String notificationComment(String name, String title) {
    return 'تعليق من <b>⁨$name⁩</b> على مهمة مسندة إليك: <b>«⁨$title⁩»</b>';
  }

  @override
  String notificationAssigned(String name, String title) {
    return 'إسناد مهمة إليك من <b>⁨$name⁩</b>: <b>«⁨$title⁩»</b>';
  }

  @override
  String notificationMention(String name, String title) {
    return 'إشارة إليك من <b>⁨$name⁩</b> في تعليق على <b>«⁨$title⁩»</b>';
  }

  @override
  String get justNow => 'الآن';

  @override
  String get yesterdayAgo => 'أمس';

  @override
  String minutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'قبل $count دقيقة',
      many: 'قبل $count دقيقة',
      few: 'قبل $count دقائق',
      two: 'قبل دقيقتين',
      one: 'قبل دقيقة',
      zero: 'الآن',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'قبل $count ساعة',
      many: 'قبل $count ساعة',
      few: 'قبل $count ساعات',
      two: 'قبل ساعتين',
      one: 'قبل ساعة',
      zero: 'الآن',
    );
    return '$_temp0';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'قبل $count يوم',
      many: 'قبل $count يومًا',
      few: 'قبل $count أيام',
      two: 'قبل يومين',
      one: 'قبل يوم',
      zero: 'اليوم',
    );
    return '$_temp0';
  }

  @override
  String minutesAgoShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'قبل $count دقيقة',
      many: 'قبل $count دقيقة',
      few: 'قبل $count دقائق',
      two: 'قبل دقيقتين',
      one: 'قبل دقيقة',
      zero: 'الآن',
    );
    return '$_temp0';
  }

  @override
  String hoursAgoShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'قبل $count ساعة',
      many: 'قبل $count ساعة',
      few: 'قبل $count ساعات',
      two: 'قبل ساعتين',
      one: 'قبل ساعة',
      zero: 'الآن',
    );
    return '$_temp0';
  }

  @override
  String daysAgoShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'قبل $count يوم',
      many: 'قبل $count يومًا',
      few: 'قبل $count أيام',
      two: 'قبل يومين',
      one: 'قبل يوم',
      zero: 'اليوم',
    );
    return '$_temp0';
  }

  @override
  String get search => 'بحث';

  @override
  String searchMatches(String board, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count نتيجة',
      many: '$count نتيجة',
      few: '$count نتائج',
      two: 'نتيجتان',
      one: 'نتيجة واحدة',
      zero: 'لا نتائج',
    );
    return '⁨$board⁩ · $_temp0';
  }

  @override
  String get searchTasks => 'البحث في المهام';

  @override
  String get searchTasksAndBoards => 'البحث في المهام واللوحات';

  @override
  String get noMatchingTasks => 'لا توجد مهام مطابقة';

  @override
  String get saveFilter => 'حفظ هذه التصفية';

  @override
  String get saveFilterHint => 'مثلًا: مهامي المتأخرة، أولوية عالية';

  @override
  String filterSemantics(int count) {
    return 'تصفية، المفعّلة: $count';
  }

  @override
  String applyFilter(String name) {
    return 'تطبيق «⁨$name⁩» (اضغط مطولًا للحذف)';
  }

  @override
  String get profile => 'الملف الشخصي';

  @override
  String get account => 'الحساب';

  @override
  String get accountMenu => 'قائمة الحساب';

  @override
  String get guestAccount => 'حساب ضيف';

  @override
  String get guestAccountBody =>
      'أنت تستخدم حساب ضيف. أنشئ حسابًا للاحتفاظ بلوحاتك ومهامك واسم المستخدم، وللوصول إليها من أي جهاز.';

  @override
  String get createAccountBody => 'ستبقى لوحاتك ومهامك واسم المستخدم كما هي.';

  @override
  String get accountCreated => 'حسابك جاهز. لوحاتك ومهامك واسم المستخدم ما زالت هنا.';

  @override
  String get existingAccountTitle => 'لديك حساب بالفعل';

  @override
  String get existingAccountBody =>
      'يمكنك فتحه الآن. لن تنتقل معك اللوحات التي استخدمتها كضيف، ومنها اللوحات التجريبية، ولن تتمكن من فتحها مجددًا.';

  @override
  String get openMyAccount => 'فتح حسابي';

  @override
  String get leaveGuestTitle => 'تسجيل الخروج كضيف؟';

  @override
  String get leaveGuestBody => 'لن تتمكن بعدها من فتح لوحاتك ومهامك مجددًا. أنشئ حسابًا للاحتفاظ بها.';

  @override
  String get editName => 'تعديل الاسم';

  @override
  String get editProfile => 'تعديل الملف الشخصي';

  @override
  String get avatarOptions => 'خيارات الصورة الرمزية';

  @override
  String get avatarColour => 'اختيار لون الصورة الرمزية';

  @override
  String get pickColour => 'اختيار لون';

  @override
  String get uploadPhoto => 'رفع صورة';

  @override
  String get removePhoto => 'إزالة الصورة';

  @override
  String get setUsername => 'تعيين اسم مستخدم';

  @override
  String get chooseUsername => 'اختيار اسم مستخدم';

  @override
  String get usernameHint => 'أحرف إنجليزية وأرقام وشرطة سفلية';

  @override
  String get usernameSlowDown => 'انتظر لحظة قبل تجربة اسم مستخدم آخر.';

  @override
  String usernameSet(String username) {
    return 'أصبح اسم المستخدم ⁨@$username⁩';
  }

  @override
  String get bio => 'نبذة';

  @override
  String get bioHint => 'سطر عنك';

  @override
  String get theme => 'المظهر';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get themeSystem => 'حسب النظام';

  @override
  String get themeMatchSystem => 'حسب النظام';

  @override
  String get language => 'اللغة';

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String get privacy => 'الخصوصية';

  @override
  String get deleteAccount => 'حذف الحساب';

  @override
  String get deleteAccountTitle => 'حذف حسابك؟';

  @override
  String deleteOwnBoards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تُحذف لوحاتك الـ$count بكل بطاقاتها لدى جميع الأعضاء.',
      many: 'تُحذف لوحاتك الـ$count بكل بطاقاتها لدى جميع الأعضاء.',
      few: 'تُحذف لوحاتك الـ$count بكل بطاقاتها لدى جميع الأعضاء.',
      two: 'تُحذف لوحتاك بكل بطاقاتهما لدى جميع الأعضاء.',
      one: 'تُحذف لوحتك بكل بطاقاتها لدى جميع أعضائها.',
      zero: 'لا تُحذف أي لوحة.',
    );
    return '$_temp0';
  }

  @override
  String deleteOtherBoards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تغادر $count لوحة لآخرين. تبقى بطاقاتك وتعليقاتك فيها وعليها اسمك.',
      many: 'تغادر $count لوحة لآخرين. تبقى بطاقاتك وتعليقاتك فيها وعليها اسمك.',
      few: 'تغادر $count لوحات لآخرين. تبقى بطاقاتك وتعليقاتك فيها وعليها اسمك.',
      two: 'تغادر لوحتين لآخرين. تبقى بطاقاتك وتعليقاتك فيهما وعليها اسمك.',
      one: 'تغادر لوحة واحدة لشخص آخر. تبقى بطاقاتك وتعليقاتك فيها وعليها اسمك.',
      zero: 'لا تغادر أي لوحة.',
    );
    return '$_temp0';
  }

  @override
  String get deleteProfileData => 'يُحذف ملفك الشخصي وصورتك واسم المستخدم وإشعاراتك.';

  @override
  String get deleteForGood => 'لا يمكن لأحد استعادة ذلك.';

  @override
  String get confirmWithPassword => 'للتأكيد، أدخل كلمة المرور';

  @override
  String get confirmWithGoogle => 'التأكيد عبر Google والحذف';

  @override
  String get deletingAccount => 'جارٍ الحذف… أبقِ هذه النافذة مفتوحة.';

  @override
  String get accountDeleted => 'حُذف حسابك.';
}
