import 'package:material_ui/material_ui.dart';

/// A language the app can show.
class AppLanguage {
  const AppLanguage({
    required this.code,
    required this.englishName,
    required this.nativeName,
  });

  final String code;
  final String englishName;
  final String nativeName;

  static const english = AppLanguage(
    code: 'en',
    englishName: 'English',
    nativeName: 'English',
  );
  static const khmer = AppLanguage(
    code: 'km',
    englishName: 'Khmer',
    nativeName: 'ខ្មែរ',
  );

  static const supported = [english, khmer];

  static const supportedLocales = [Locale('en'), Locale('km')];

  static AppLanguage byCode(String? code) {
    for (final language in supported) {
      if (language.code == code) return language;
    }
    return english;
  }
}

/// Small map-free localization helper for the app's visible strings.
class AppLocalizations {
  const AppLocalizations(this.languageCode);

  final String languageCode;

  bool get isKhmer => languageCode == 'km';

  static AppLocalizations of(BuildContext context) {
    return AppLocalizations(Localizations.localeOf(context).languageCode);
  }

  String _pick(String en, String km) => isKhmer ? km : en;

  // Settings screen
  String get settings => _pick('Settings', 'ការកំណត់');
  String get back => _pick('Back', 'ត្រឡប់ក្រោយ');
  String get yourProfile => _pick('Your profile', 'គណនីរបស់អ្នក');
  String get managePersonalDetails => _pick(
    'Manage your personal details',
    'គ្រប់គ្រងព័ត៌មានផ្ទាល់ខ្លួនរបស់អ្នក',
  );
  String get preferences => _pick('Preferences', 'ចំណូលចិត្ត');
  String get appearance => _pick('Appearance', 'រូបរាង');
  String get language => _pick('Language', 'ភាសា');
  String get currency => _pick('Currency', 'រូបិយប័ណ្ណ');
  String get account => _pick('Account', 'គណនី');
  String get profile => _pick('Profile', 'ប្រវត្តិរូប');
  String get nameAndPhone =>
      _pick('Name and phone number', 'ឈ្មោះ និងលេខទូរសព្ទ');
  String get deleteAccount => _pick('Delete account', 'លុបគណនី');
  String get removeData =>
      _pick('Permanently remove your data', 'លុបទិន្នន័យរបស់អ្នកជាអចិន្ត្រៃយ៍');
  String get signOut => _pick('Sign out', 'ចាកចេញ');
  String get signOutDevice =>
      _pick('Sign out on this device', 'ចាកចេញពីឧបករណ៍នេះ');
  String get footer => _pick(
    'CashFlow · Your money, clearly tracked',
    'CashFlow · តាមដានប្រាក់របស់អ្នកយ៉ាងច្បាស់លាស់',
  );
  String get darkMode => _pick('Dark mode', 'របៀបងងឹត');
  String get lightMode => _pick('Light mode', 'របៀបភ្លឺ');
  String get systemDefault => _pick('System default', 'តាមប្រព័ន្ធលំនាំដើម');
  String get notifications => _pick('Notifications', 'ការជូនដំណឹង');
  String get notificationsHint =>
      _pick('Bill and budget reminders', 'ការរំលឹកវិក្កយបត្រ និងថវិកា');
  String get signOutConfirmTitle => _pick('Sign out?', 'ចាកចេញ?');
  String get signOutConfirmMessage => _pick(
    'You will need to sign in again on this device.',
    'អ្នកនឹងត្រូវចូលគណនីឡើងវិញនៅឧបករណ៍នេះ។',
  );
  String get cancel => _pick('Cancel', 'បោះបង់');

  // Theme and currency screen
  String get themeAndCurrency =>
      _pick('Theme & Currency', 'រូបរាង និងរូបិយប័ណ្ណ');
  String get themeMode => _pick('Theme mode', 'របៀបរូបរាង');
  String get light => _pick('Light', 'ភ្លឺ');
  String get dark => _pick('Dark', 'ងងឹត');
  String get system => _pick('System', 'តាមប្រព័ន្ធ');
  String get appearanceHint => _pick(
    'Choose how CashFlow looks on this device.',
    'ជ្រើសរើសរបៀបដែល CashFlow បង្ហាញនៅឧបករណ៍នេះ។',
  );
  String get lightPreviewHint => _pick('Warm paper', 'ក្រដាសក្តៅ');
  String get darkPreviewHint => _pick('Warm charcoal', 'ធ្យូងក្តៅ');
  String get systemPreviewHint => _pick('Follow device', 'តាមឧបករណ៍');
  String get reduceMotion => _pick('Reduce motion', 'កាត់បន្ថយចលនា');
  String get reduceMotionHint => _pick(
    'Shorten or remove transitions and animations.',
    'បង្ខូច ឬលុបចោលការផ្លាស់ប្តូរ និងចលនា។',
  );
  String get currencyHint => _pick(
    'Used for new accounts and totals.',
    'ប្រើសម្រាប់គណនីថ្មី និងចំនួនសរុប។',
  );
  String get manage => _pick('Manage', 'គ្រប់គ្រង');

  // Profile screen
  String get overview => _pick('Overview', 'ទិដ្ឋភាពទូទៅ');
  String get accountDetails => _pick('Account details', 'ព័ត៌មានគណនី');
  String get editProfile => _pick('Edit profile', 'កែប្រែប្រវត្តិរូប');
  String get name => _pick('Name', 'ឈ្មោះ');
  String get phone => _pick('Phone', 'ទូរសព្ទ');
  String get saveProfile => _pick('Save profile', 'រក្សាទុកប្រវត្តិរូប');
  String get profileSaved => _pick('Profile saved', 'បានរក្សាទុកប្រវត្តិរូប');
  String get profileSaveFailed => _pick(
    'Could not save the profile. Try again.',
    'មិនអាចរក្សាទុកប្រវត្តិរូបបានទេ។ សូមព្យាយាមម្ដងទៀត។',
  );
  String get changePhoto => _pick('Change photo', 'ប្តូររូបថត');
  String get removePhoto => _pick('Remove photo', 'លុបរូបថត');
  String get photoUpdated => _pick(
    'Profile photo updated',
    'បានធ្វើបច្ចុប្បន្នភាពរូបថតប្រវត្តិរូប',
  );
  String get photoRemoved => _pick(
    'Profile photo removed',
    'បានលុបរូបថតប្រវត្តិរូប',
  );
  String get photoSaveFailed => _pick(
    'Could not update the profile photo. Try again.',
    'មិនអាចធ្វើបច្ចុប្បន្នភាពរូបថតបានទេ។ សូមព្យាយាមម្ដងទៀត។',
  );
  String get somethingWentWrong =>
      _pick('Something went wrong.', 'មានបញ្ហាកើតឡើង។');
  String get notSignedIn => _pick('Not signed in', 'មិនបានចូលគណនី');
  String get retry => _pick('Try again', 'ព្យាយាមម្ដងទៀត');
  String get verified => _pick('Verified', 'បានផ្ទៀងផ្ទាត់');
  String get notVerified => _pick('Not verified', 'មិនបានផ្ទៀងផ្ទាត់');
  String get admin => _pick('Admin', 'អ្នកគ្រប់គ្រង');
  String get userRole => _pick('User', 'អ្នកប្រើប្រាស់');
  String get active => _pick('Active', 'សកម្ម');
  String get inactive => _pick('Inactive', 'មិនសកម្ម');
  String get suspended => _pick('Suspended', 'បានផ្អាក');
  String get pending => _pick('Pending', 'កំពុងរង់ចាំ');
  String get statusDeleted => _pick('Deleted', 'បានលុប');
  String get totalBalance => _pick('Total balance', 'សមតុល្យសរុប');
  String get incomeThisMonth => _pick('Income this month', 'ចំណូលខែនេះ');
  String get spentThisMonth => _pick('Spent this month', 'ចំណាយខែនេះ');
  String get accounts => _pick('Accounts', 'គណនី');
  String get savingsGoals => _pick('Savings goals', 'គោលដៅសន្សំ');
  String get memberSince => _pick('Member since', 'សមាជិកតាំងពី');
  String get lastSignIn => _pick('Last sign-in', 'ចូលគណនីចុងក្រោយ');
  String get profileCompletion =>
      _pick('Profile completion', 'ភាពពេញលេញនៃប្រវត្តិរូប');
  String get profileCompletionHint => _pick(
    'Add your name and phone number to complete your profile.',
    'បន្ថែមឈ្មោះ និងលេខទូរសព្ទ ដើម្បីបញ្ចប់ប្រវត្តិរូបរបស់អ្នក។',
  );
  String get emailLocked => _pick(
    'Email is used to sign in and cannot be changed here.',
    'អ៊ីមែលត្រូវបានប្រើដើម្បីចូលគណនី ហើយមិនអាចកែប្រែនៅទីនេះបានទេ។',
  );
  String get email => _pick('Email', 'អ៊ីមែល');
  String get role => _pick('Role', 'តួនាទី');
  String get accountStatus => _pick('Account status', 'ស្ថានភាពគណនី');
  String get memberId => _pick('Member ID', 'លេខសមាជិក');
  String get notSet => _pick('Not set', 'មិនបានកំណត់');
  String get noEmail => _pick('No email', 'គ្មានអ៊ីមែល');
  String get theme => _pick('Theme', 'រូបរាង');
  String get shortcuts => _pick('Shortcuts', 'ផ្លូវកាត់');
  String get manageAccounts => _pick(
    'Manage wallets, bank accounts and cards',
    'គ្រប់គ្រងកាបូប គណនីធនាគារ និងកាត',
  );
  String get categories => _pick('Categories', 'ប្រភេទ');
  String get categoriesHint => _pick(
    'Organize income and expense categories',
    'រៀបចំប្រភេទចំណូល និងចំណាយ',
  );
  String get budgetsAndGoals => _pick('Budgets & goals', 'ថវិកា និងគោលដៅ');
  String get budgetsAndGoalsHint => _pick(
    'Track spending limits and savings targets',
    'តាមដានកំណត់ចំណាយ និងគោលដៅសន្សំ',
  );
  String get merchants => _pick('Merchants', 'ពាណិជ្ជករ');
  String get merchantsHint => _pick(
    'Manage stores and spending by merchant',
    'គ្រប់គ្រងហាង និងការចំណាយតាមពាណិជ្ជករ',
  );
  String get devices => _pick('Devices', 'ឧបករណ៍');
  String get devicesHint => _pick(
    'Review devices signed in to your account',
    'ពិនិត្យឧបករណ៍ដែលបានចូលគណនី',
  );
  String get notificationsOn => _pick('On', 'បើក');
  String get notificationsOff => _pick('Off', 'បិទ');
  String get notificationsTurnedOn =>
      _pick('Notifications turned on', 'បើកការជូនដំណឹង');
  String get notificationsTurnedOff =>
      _pick('Notifications turned off', 'បិទការជូនដំណឹង');

  // Language screen
  String get chooseLanguage =>
      _pick('Choose your language', 'ជ្រើសរើសភាសារបស់អ្នក');
  String get languageHint => _pick(
    'The app will use this language right away.',
    'កម្មវិធីនឹងប្រើភាសានេះភ្លាមៗ។',
  );

  // Navigation
  String get home => _pick('Home', 'ទំព័រដើម');
  String get activity => _pick('Activity', 'សកម្មភាព');
  String get insights => _pick('Insights', 'ការវិភាគ');
  String get reports => _pick('Reports', 'របាយការណ៍');
  String get plan => _pick('Plan', 'ផែនការ');
  String get netWorth => _pick('Net worth', 'ទ្រព្យសម្បត្តិសុទ្ធ');
  String get transactions => _pick('Transactions', 'ប្រតិបត្តិការ');
  String get addTransaction => _pick('Add transaction', 'បន្ថែមប្រតិបត្តិការ');

  // App drawer and shell
  String get apps => _pick('Apps', 'កម្មវិធី');
  String get close => _pick('Close', 'បិទ');
  String get viewProfile => _pick('View profile', 'មើលប្រវត្តិរូប');
  String get searchApps => _pick(
    'Search apps & settings',
    'ស្វែងរកកម្មវិធី និងការកំណត់',
  );
  String get clearSearch => _pick('Clear search', 'សម្អាតការស្វែងរក');
  String get quickActions => _pick('Quick actions', 'សកម្មភាពរហ័ស');
  String get addExpense => _pick('Add expense', 'បន្ថែមចំណាយ');
  String get addIncome => _pick('Add income', 'បន្ថែមចំណូល');
  String get transferAction => _pick('Transfer', 'ផ្ទេរប្រាក់');
  String get moneySection => _pick('Money', 'ប្រាក់');
  String get youSection => _pick('You', 'អ្នក');
  String get budgets => _pick('Budgets', 'ថវិកា');
  String get upcoming => _pick('Upcoming', 'នឹងមកដល់');
  String get payments => _pick('Payments', 'ការទូទាត់');
  String get noAppsFound => _pick('No matches found', 'រកមិនឃើញទេ');
  String get noAppsFoundHint => _pick(
    'Try a different name or keyword.',
    'សូមសាកល្បងឈ្មោះ ឬពាក្យគន្លឹះផ្សេង។',
  );
}
