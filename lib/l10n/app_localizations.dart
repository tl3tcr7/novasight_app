import 'package:flutter/material.dart';

class AppLocalizations {
  final Locale locale;
  AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
  _AppLocalizationsDelegate();

  static const List<Locale> supportedLocales = [
    Locale('ar'),
    Locale('en'),
  ];

  bool get isArabic => locale.languageCode == 'ar';

  // ── Common ────────────────────────────────────────────────────────────────
  String get appName => isArabic ? 'نوفا سايت' : 'NovaSight';
  String get appSubtitle => isArabic ? '// شاهد بالصوت' : '// SEE WITH SOUND';
  String get home => isArabic ? 'الرئيسية' : 'Home';
  String get location => isArabic ? 'الموقع' : 'Location';
  String get family => isArabic ? 'العائلة' : 'Family';
  String get glasses => isArabic ? 'النظارة' : 'Glasses';
  String get camera => isArabic ? 'الكاميرا' : 'Camera';
  String get alerts => isArabic ? 'التنبيهات' : 'Alerts';
  String get settings => isArabic ? 'الإعدادات' : 'Settings';
  String get language => isArabic ? 'اللغة' : 'Language';
  String get arabic => 'العربية';
  String get english => 'English';
  String get back => isArabic ? 'رجوع' : 'Back';
  String get cancel => isArabic ? 'إلغاء' : 'Cancel';
  String get ok => isArabic ? 'موافق' : 'OK';
  String get save => isArabic ? 'حفظ' : 'Save';
  String get initializing => isArabic ? 'جاري التحميل' : 'INITIALIZING';

  // ── Login ─────────────────────────────────────────────────────────────────
  String get welcomeBack => isArabic ? 'أهلاً بعودتك.' : 'Welcome back.';
  String get signInSubtitle => isArabic
      ? 'سجّل دخولك لمتابعة رحلتك مع نوفا سايت.'
      : 'Sign in to continue your journey with NovaSight.';
  String get emailAddress => isArabic ? 'البريد_الإلكتروني' : 'EMAIL_ADDRESS';
  String get passwordField => isArabic ? 'كلمة_المرور' : 'PASSWORD';
  String get rememberMe => isArabic ? 'تذكرني' : 'Remember me';
  String get forgotPassword => isArabic ? 'نسيت كلمة المرور؟' : 'Forgot password?';
  String get signIn => isArabic ? 'تسجيل الدخول' : 'SIGN IN';
  String get orContinueWith => isArabic ? 'أو تابع بـ' : 'OR CONTINUE WITH';
  String get noAccount => isArabic ? 'ليس لديك حساب؟  ' : "Don't have an account?  ";
  String get createAccount => isArabic ? 'أنشئ حساب' : 'Create account';
  String get emailRequired => isArabic ? 'البريد مطلوب' : 'Email is required';
  String get emailInvalid => isArabic ? 'أدخل بريد صحيح' : 'Enter a valid email';
  String get passwordRequired => isArabic ? 'كلمة المرور مطلوبة' : 'Password is required';
  String get passwordShort => isArabic ? '6 أحرف على الأقل' : 'At least 6 characters';
  String get resetPasswordTitle => isArabic ? 'إعادة تعيين كلمة المرور' : 'RESET_PASSWORD';
  String get resetPasswordMsg => isArabic
      ? 'هيتم إرسال رابط إعادة تعيين كلمة المرور لبريدك.'
      : 'A password reset link will be sent to your registered email.';
  String get sendLink => isArabic ? 'إرسال' : 'SEND';
  String get sent => isArabic ? 'تم الإرسال ✓' : 'Sent ✓';

  // ── Register ──────────────────────────────────────────────────────────────
  String get createAccountTitle => isArabic ? 'إنشاء حساب.' : 'Create account.';
  String get createAccountSubtitle => isArabic
      ? 'سجّل بياناتك عشان نبدأ رحلتك.'
      : 'Sign up to begin your journey.';
  String get usernameLabel => isArabic ? 'اسم_المستخدم' : 'USERNAME';
  String get usernameHint => isArabic ? 'اسمك' : 'your_name';
  String get usernameRequired => isArabic ? 'الاسم مطلوب' : 'Username is required';
  String get usernameShort => isArabic ? '3 أحرف على الأقل' : 'At least 3 characters';
  String get usernameInvalid => isArabic ? 'أحرف إنجليزية وأرقام فقط' : 'English letters and numbers only';
  String get usernameTaken => isArabic ? 'الاسم محجوز' : 'This username is already taken';
  String get confirmPassword => isArabic ? 'تأكيد_كلمة_المرور' : 'CONFIRM_PASSWORD';
  String get confirmRequired => isArabic ? 'أكّد كلمة المرور' : 'Confirm your password';
  String get passwordsNoMatch => isArabic ? 'كلمتا المرور غير متطابقتين' : 'Passwords do not match';
  String get passwordNeedsUpperNum => isArabic ? 'حرف كبير ورقم على الأقل' : 'Needs 1 uppercase + 1 number';
  String get passwordMin8 => isArabic ? '8 أحرف على الأقل' : 'At least 8 characters';
  String get createAccountBtn => isArabic ? 'إنشاء الحساب' : 'CREATE ACCOUNT';
  String get alreadyHaveAccount => isArabic ? 'عندك حساب بالفعل؟  ' : 'Already have an account?  ';
  String get passwordStrengthWeak => isArabic ? 'ضعيف' : 'Weak';
  String get passwordStrengthMedium => isArabic ? 'متوسط' : 'Medium';
  String get passwordStrengthStrong => isArabic ? 'قوي' : 'Strong';

  // ── Choose Username ───────────────────────────────────────────────────────
  String get welcomeNew => isArabic ? 'أهلاً بيك!' : 'Welcome!';
  String get chooseUsernameTitle => isArabic ? 'اختر اسمك' : 'Choose your username';
  String get chooseUsernameSubtitle => isArabic
      ? 'الاسم ده هيظهر في التطبيق وفي شبكة العائلة.'
      : 'This name will appear in the app and family network.';
  String get chooseUsernameHint => isArabic ? 'اسمك المفضل' : 'your_username';
  String get saveAndContinue => isArabic ? 'حفظ ومتابعة' : 'SAVE & CONTINUE';

  // ── Role Selection ────────────────────────────────────────────────────────
  String get chooseRoleTitle => isArabic ? 'اختار نوع الحساب' : 'Choose account type';
  String get chooseRoleSubtitle => isArabic
      ? 'اختار إنت مين عشان نظبطلك الواجهة المناسبة.'
      : 'Select who you are so we can customize your experience.';
  String get roleGlasses => isArabic ? 'المستخدم' : 'User';
  String get roleGlassesDesc => isArabic ? 'انقر للمستخدم' : 'Tap for user';
  String get roleFamily => isArabic ? 'فرد من العائلة' : 'Family Member';
  String get roleFamilyDesc => isArabic ? 'أنا أتابع حد من العيلة.' : 'I monitor a family member.';
  String get roleContinue => isArabic ? 'متابعة' : 'CONTINUE';
  String get role => isArabic ? 'النوع' : 'Role';

  // ── Family Home (Member View) ─────────────────────────────────────────────
  String get familyHomeTitle => isArabic ? 'مراقبة المستخدم' : 'Monitor User';
  String get familyHomeSubtitle => isArabic ? 'تابع حالة اللي بيلبس النظارة.' : 'Track the glasses wearer.';
  String get familyLiveLocation => isArabic ? 'الموقع المباشر' : 'LIVE LOCATION';
  String get familyBatteryLevel => isArabic ? 'مستوى البطارية' : 'BATTERY';
  String get familyConnection => isArabic ? 'حالة الاتصال' : 'CONNECTION';
  String get familyLastAlert => isArabic ? 'آخر تنبيه' : 'LAST ALERT';
  String get familyNoAlerts => isArabic ? 'مفيش تنبيهات' : 'No alerts yet';
  String get familyQuickCall => isArabic ? 'اتصال سريع' : 'QUICK CALL';
  String get familySendMessage => isArabic ? 'إرسال رسالة' : 'SEND MESSAGE';
  String get familyViewOnMap => isArabic ? 'اعرض على الخريطة' : 'VIEW ON MAP';
  String get familyMinutesAgo => isArabic ? 'دقيقة مضت' : 'min ago';
  String get familySecondsAgo => isArabic ? 'ثانية مضت' : 'sec ago';
  String get familyUserOnline => isArabic ? 'متصل دلوقتي' : 'Online now';
  String get familyUserOffline => isArabic ? 'مش متصل' : 'Offline';

  // ── Family Alerts ─────────────────────────────────────────────────────────
  String get alertsTitle => isArabic ? 'كل التنبيهات' : 'All Alerts';
  String get alertsSubtitle => isArabic ? 'سجل أحداث المستخدم.' : 'User event timeline.';
  String get alertTypeSOS => isArabic ? 'طوارئ' : 'SOS';
  String get alertTypeObstacle => isArabic ? 'عقبة' : 'Obstacle';
  String get alertTypeBattery => isArabic ? 'بطارية' : 'Battery';
  String get alertTypeLocation => isArabic ? 'موقع' : 'Location';
  String get alertTypeArrival => isArabic ? 'وصول' : 'Arrival';
  String get alertTypeInfo => isArabic ? 'معلومة' : 'Info';
  String get alertsEmpty => isArabic ? 'مفيش تنبيهات لحد دلوقتي.' : 'No alerts yet.';

  // ── Chatbot ───────────────────────────────────────────────────────────────
  String get assistant => isArabic ? 'المساعد' : 'Assistant';
  String get chatSubtitle => isArabic
      ? 'اسألني أي حاجة، وهسمعك وارد عليك'
      : 'Ask me anything, I\'ll listen and respond';
  String get welcomeChat => isArabic ? 'أهلاً! كيف أقدر أساعدك؟' : 'Hi! How can I help you?';
  String get typeMessage => isArabic ? 'اكتب رسالتك...' : 'Type your message...';
  String get quickQuestions => isArabic ? 'أسئلة سريعة' : 'Quick Questions';
  String get typing => isArabic ? 'يكتب…' : 'Typing…';
  String get clearChat => isArabic ? 'مسح المحادثة' : 'Clear chat';
  String get onlineStatus => isArabic ? 'متصل دائمًا' : 'Always online';
  String get listeningChat => isArabic ? 'جاري الاستماع…' : 'Listening…';
  String get tapToSpeakChat => isArabic ? 'اضغط المايك واتكلم' : 'Tap the mic and speak';
  String get aiThinking => isArabic ? 'بيفكر…' : 'Thinking…';

  // ── Voice Assistant ───────────────────────────────────────────────────────
  String get voiceAssistant => isArabic ? 'المساعد الصوتي' : 'Voice Assistant';
  String get voiceAssistantTitle => isArabic ? 'تحدث مع نوفا' : 'Talk to Nova';
  String get voiceAssistantSubtitle => isArabic ? 'اضغط المايك واتكلم براحتك' : 'Tap the mic and speak freely';
  String get tapToSpeak => isArabic ? 'اضغط للتحدث' : 'Tap to speak';
  String get listeningNow => isArabic ? 'جاري الاستماع…' : 'Listening…';
  String get thinking => isArabic ? 'جاري التفكير…' : 'Thinking…';
  String get speaking => isArabic ? 'جاري الرد…' : 'Speaking…';
  String get youSaid => isArabic ? 'إنت قلت:' : 'You said:';
  String get novaSays => isArabic ? 'نوفا:' : 'Nova:';

  // ── Quick Actions ─────────────────────────────────────────────────────────
  String get quickActions => isArabic ? '// إجراءات_سريعة' : '// QUICK_ACTIONS';
  String get sos => isArabic ? 'الطوارئ' : 'SOS';
  String get emergency => isArabic ? 'طوارئ' : 'Emergency';
  String get sense => isArabic ? 'الإحساس' : 'SENSE';
  String get haptic => isArabic ? 'اهتزازي' : 'Haptic';
  String get voice => isArabic ? 'الصوت' : 'VOICE';
  String get navigate => isArabic ? 'ملاحة' : 'Navigate';
  String get today => isArabic ? 'اليوم' : 'TODAY';
  String get active => isArabic ? 'نشط' : 'ACTIVE';
  String get saved => isArabic ? 'محفوظ' : 'SAVED';
  String get safety => isArabic ? 'أمان' : 'SAFETY';
  String get goodEvening => isArabic ? 'مساء الخير،' : 'Good evening,';

  // ── Home ──────────────────────────────────────────────────────────────────
  String get capabilities => isArabic ? '// القدرات' : '// CAPABILITIES';
  String get builtForWorld => isArabic
      ? 'مصمم للعالم\nكما تعيشه.'
      : 'Built for the world\nas you experience it.';
  String get heroTitle => isArabic ? 'العالم،\nموصوف.' : 'The world,\ndescribed.';
  String get heroSubtitle => isArabic
      ? 'نظارة ذكية مدعومة بالذكاء الاصطناعي تروي وتوجه وتمكّن المكفوفين وضعاف البصر.'
      : 'Smart glasses powered by on-device AI that narrate, guide, and empower people with visual impairments.';
  String get users => isArabic ? 'مستخدم' : 'USERS';
  String get countries => isArabic ? 'دولة' : 'COUNTRIES';
  String get uptime => isArabic ? 'تشغيل' : 'UPTIME';

  // ── Location ──────────────────────────────────────────────────────────────
  String get navigationModule => isArabic ? '// وحدة_الملاحة' : '// NAVIGATION_MODULE';
  String get gpsNavigation => isArabic ? 'ملاحة GPS\nواكتشاف العقبات' : 'GPS Navigation\n& Obstacle Detection';
  String get planRoute => isArabic ? '// خطط_مسارك' : '// PLAN_ROUTE';
  String get fromHint => isArabic ? 'من — مثال: القاهرة' : 'From — e.g. Cairo';
  String get toHint => isArabic ? 'إلى — مثال: الإسكندرية' : 'To — e.g. Alexandria';
  String get showOnMap => isArabic ? 'اعرض على الخريطة' : 'SHOW ON MAP';
  String get openInMaps => isArabic ? 'افتح في الخرائط' : 'OPEN IN MAPS';
  String get distance => isArabic ? 'المسافة' : 'DISTANCE';
  String get eta => isArabic ? 'الوصول' : 'ETA';
  String get steps => isArabic ? 'الخطوات' : 'STEPS';
  String get startNavigation => isArabic ? 'ابدأ الملاحة' : 'Start Navigation';
  String get simulateObstacle => isArabic ? 'محاكاة عقبة' : 'Simulate Obstacle';
  String get arriveAtDestination => isArabic ? 'الوصول للوجهة' : 'Arrive at Destination';
  String get endSession => isArabic ? 'إنهاء الجلسة' : 'End Session';
  String get standby => isArabic ? 'في الانتظار' : 'Standby';
  String get navigating => isArabic ? 'ملاحة جارية' : 'Navigating';
  String get obstacleDetected => isArabic ? 'تم رصد عقبة' : 'Obstacle Detected';
  String get destinationReached => isArabic ? 'وصلت للوجهة' : 'Destination Reached';
  String get initializingLabel => isArabic ? 'جاري التهيئة…' : 'Initializing…';
  String get searchDestinationBegin => isArabic ? 'ابحث عن وجهة للبدء' : 'Search a destination to begin';
  String get noObstaclesYet => isArabic
      ? 'لم يتم رصد أي عقبات بعد.\nابدأ الملاحة وحاكِ عقبة.'
      : 'No obstacles detected yet.\nStart navigation and simulate an obstacle.';
  String get battery => isArabic ? 'البطارية' : 'Battery';
  String get signal => isArabic ? 'الإشارة' : 'Signal';
  String get storage => isArabic ? 'المساحة' : 'Storage';
  String get pickDestination => isArabic ? 'اختر وجهة أولاً' : 'Pick a destination first';
  String get placeNotFound => isArabic ? 'المكان غير موجود' : 'Place not found';
  String get yourLocation => isArabic ? 'موقعك' : 'Your Location';
  String get gpsPermissionTitle => isArabic ? 'صلاحية الموقع' : 'Location Permission';
  String get gpsPermissionMsg => isArabic
      ? 'محتاجين صلاحية الموقع عشان نعرض موقعك الحقيقي.'
      : 'We need location access to show your real position.';
  String get gpsPermissionBtn => isArabic ? 'السماح' : 'ALLOW';
  String get gpsPermissionDenied => isArabic ? 'صلاحية الموقع مرفوضة.' : 'Location permission denied.';
  String get gpsLoading => isArabic ? 'جاري تحديد موقعك…' : 'Locating…';

  // ── Family (Glasses User view) ────────────────────────────────────────────
  String get familyModule => isArabic ? '// وحدة_العائلة' : '// FAMILY_MODULE';
  String get familyMonitoring => isArabic
      ? 'مراقبة العائلة\nوتنبيهات فورية'
      : 'Family Monitoring\n& Instant Alerts';
  String get familySubtitle => isArabic
      ? 'موقعك المباشر يُشارَك عبر نظارة نوفا سايت.'
      : 'Your live position is shared through NovaSight glasses.';
  String get familyNetwork => isArabic ? 'شبكة العائلة — ' : 'Family Network — ';
  String get online => isArabic ? 'متصل' : 'online';
  String get syncStatus => isArabic ? 'مزامنة الحالة' : 'SYNC STATUS';
  String get syncing => isArabic ? 'جاري المزامنة…' : 'SYNCING…';
  String get memberDetail => isArabic ? '// تفاصيل_العضو' : '// MEMBER_DETAIL';
  String get notifyViaApp => isArabic ? 'إشعار عبر التطبيق' : 'NOTIFY VIA APP';
  String get sendAlert => isArabic ? 'إرسال تنبيه' : 'SEND ALERT';
  String get serverLog => isArabic ? '// سجل_الخادم' : '// SERVER_LOG';
  String get glassesNotConnected => isArabic ? 'النظارة غير متصلة' : 'Glasses not connected';
  String get connectToSeeFamily => isArabic
      ? 'وصّل نظارة نوفا سايت لرؤية\nشبكة عائلتك ومشاركة موقعك.'
      : 'Connect your NovaSight glasses to\nsee your family network and share your location.';
  String get goToGlasses => isArabic ? '← اذهب لصفحة النظارة' : '→ Go to Glasses tab';
  String get locationLabel => isArabic ? 'الموقع' : 'LOCATION';
  String get lastSeen => isArabic ? 'آخر ظهور' : 'LAST SEEN';
  String get network => isArabic ? 'الشبكة' : 'NETWORK';
  String get youLive => isArabic ? 'أنت · مباشر' : 'YOU · LIVE';

  // ── Bluetooth ─────────────────────────────────────────────────────────────
  String get bluetoothPairing => isArabic ? '// اقتران_بلوتوث' : '// BLUETOOTH_PAIRING';
  String get connectYourGlasses => isArabic ? 'وصّل نظارة\nنوفا سايت' : 'Connect Your\nNovaSight Glasses';
  String get bluetoothSubtitle => isArabic
      ? 'شغّل النظارة وتأكد أنها في وضع الاقتران.'
      : 'Turn on your glasses and make sure they are in pairing mode.';
  String get connectionStatus => isArabic ? 'حالة الاتصال' : 'CONNECTION STATUS';
  String get nearbyDevices => isArabic ? '// الأجهزة_القريبة' : '// NEARBY_DEVICES';
  String get scanning => isArabic ? 'جاري البحث…' : 'SCANNING…';
  String get scanForGlasses => isArabic ? 'ابحث عن النظارة' : 'SCAN FOR GLASSES';
  String get stopScan => isArabic ? 'إيقاف البحث' : 'STOP SCAN';
  String get searchingForGlasses => isArabic
      ? 'جاري البحث عن نظارة نوفا سايت…'
      : 'Searching for NovaSight glasses…';
  String get tapToBegin => isArabic
      ? 'اضغط "ابحث عن النظارة" للبدء.'
      : 'Tap "Scan for Glasses" to begin.';
  String get connect => isArabic ? 'اتصال' : 'CONNECT';
  String get disconnect => isArabic ? 'قطع الاتصال' : 'DISCONNECT';
  String get connected => isArabic ? 'متصل' : 'Connected';
  String get notConnected => isArabic ? 'غير متصل' : 'Not connected';
  String get connectionFailed => isArabic ? 'فشل الاتصال' : 'Connection failed';
  String get connectedCheck => isArabic ? 'تم الاتصال ✓' : 'Connected ✓';

  // ── SOS ───────────────────────────────────────────────────────────────────
  String get emergencySos => isArabic ? '// طوارئ_SOS' : '// EMERGENCY_SOS';
  String get oneTap => isArabic ? 'لمسة واحدة.\nنجدة فورية.' : 'One Tap.\nInstant Help.';
  String get sosSubtitle => isArabic
      ? 'اضغط مع الاستمرار لإرسال موقعك لعائلة الطوارئ.'
      : 'Press and hold the button below to send your live location to your emergency contacts.';
  String get holdForSos => isArabic ? 'استمر للطوارئ' : 'HOLD FOR SOS';
  String get sending => isArabic ? 'جاري الإرسال…' : 'SENDING…';
  String get emergencyContacts => isArabic ? '// جهات_الطوارئ' : '// EMERGENCY_CONTACTS';
  String get whatHappens => isArabic ? '// ما_سيحدث' : '// WHAT_HAPPENS';
  String get sosBullet1 => isArabic
      ? 'إرسال إحداثيات GPS عبر SMS'
      : 'Live GPS coordinates sent via SMS';
  String get sosBullet2 => isArabic
      ? 'تنبيه صوتي على نظارتك'
      : 'Voice alert triggered on your glasses';
  String get sosBullet3 => isArabic
      ? 'إشعار جهات الطوارئ فورًا'
      : 'Emergency contacts notified instantly';
  String get sosBullet4 => isArabic
      ? 'مشاركة الموقع عبر خرائط جوجل'
      : 'Location shared via Google Maps link';

  // ── Haptic ────────────────────────────────────────────────────────────────
  String get sixthSense => isArabic ? '// الحاسة_السادسة' : '// SIXTH_SENSE';
  String get feelTheWorld => isArabic
      ? 'اشعر بالعالم\nبالاهتزاز'
      : 'Feel the World\nThrough Vibration';
  String get hapticSubtitle => isArabic
      ? 'نظارتك ترسل تلميحات اتجاه عبر اهتزازات ناعمة — بدون صوت.'
      : 'Your glasses send direction cues through gentle haptic pulses — no audio needed.';
  String get sixthSenseMode => isArabic ? 'وضع الحاسة السادسة' : 'SIXTH SENSE MODE';
  String get activeLabel => isArabic ? 'نشط' : 'Active';
  String get disabled => isArabic ? 'معطل' : 'Disabled';
  String get tryIt => isArabic ? '// جربها' : '// TRY_IT';
  String get turnRight => isArabic ? 'انعطف يمينًا' : 'TURN RIGHT';
  String get goStraight => isArabic ? 'امشِ مباشرًا' : 'GO STRAIGHT';
  String get turnLeft => isArabic ? 'انعطف يسارًا' : 'TURN LEFT';
  String get dangerNearby => isArabic ? 'خطر قريب' : 'DANGER NEARBY';
  String get dangerNearbySpeech => isArabic ? 'خطر قريب' : 'Danger nearby';

  // ── Voice ─────────────────────────────────────────────────────────────────
  String get voiceNavigation => isArabic ? '// ملاحة_صوتية' : '// VOICE_NAVIGATION';
  String get justSayWhere => isArabic ? 'قل فقط\nإلى أين تريد' : 'Just Say Where\nYou Want to Go';
  String get voiceSubtitle => isArabic
      ? 'اضغط المايك وقل مكان. نوفا سايت هتلاقيه ويبدأ الملاحة.'
      : 'Tap the mic and say a place. NovaSight will find it and start navigation.';
  String get listening => isArabic ? 'جاري الاستماع…' : 'Listening…';
  String get tapMicAndSay => isArabic ? 'اضغط المايك وقل مكان' : 'Tap the mic and say a place';
  String get tryAgain => isArabic ? 'حاول تاني' : 'Try again';
  String get lastHeard => isArabic ? '// آخر_ما_سمعته' : '// LAST_HEARD';
  String get trySaying => isArabic ? '// جرّب_تقول' : '// TRY_SAYING';
  String get searching => isArabic ? 'جاري البحث…' : 'Searching…';
  String get openingDirections => isArabic ? 'جاري فتح الاتجاهات…' : 'Opening directions…';
  String get nothingHeard => isArabic ? '(لم أسمع شيء)' : '(nothing heard)';
  String get didNotCatch => isArabic ? 'لم أسمع ذلك. جرب تاني.' : 'I did not catch that. Please try again.';
  String get couldNotFind => isArabic ? 'لم أستطع إيجاد هذا المكان.' : 'I could not find that place.';

  // ── Settings ──────────────────────────────────────────────────────────────
  String get appSettings => isArabic ? '// إعدادات_التطبيق' : '// APP_SETTINGS';
  String get preferences => isArabic ? 'التفضيلات' : 'Preferences';
  String get chooseLanguage => isArabic ? 'اختر اللغة' : 'Choose your language';
  String get switchLanguage => isArabic ? 'تبديل اللغة' : 'Switch Language';
  String get account => isArabic ? 'الحساب' : 'Account';
  String get logout => isArabic ? 'تسجيل الخروج' : 'Logout';
  String get logoutConfirm => isArabic ? 'متأكد إنك عايز تسجل خروج؟' : 'Are you sure you want to logout?';
  String get notifications => isArabic ? 'الإشعارات' : 'Notifications';
  String get enableNotifications => isArabic ? 'تفعيل الإشعارات' : 'Enable Notifications';
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => ['ar', 'en'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async => AppLocalizations(locale);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}