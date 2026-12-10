import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_bn.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('bn'),
    Locale('en'),
  ];

  /// No description provided for @appTagline.
  ///
  /// In en, this message translates to:
  /// **'Brick factory management'**
  String get appTagline;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navSales.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get navSales;

  /// No description provided for @navAttendance.
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get navAttendance;

  /// No description provided for @navExpenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get navExpenses;

  /// No description provided for @navCustomers.
  ///
  /// In en, this message translates to:
  /// **'Customers'**
  String get navCustomers;

  /// No description provided for @navProducts.
  ///
  /// In en, this message translates to:
  /// **'Products'**
  String get navProducts;

  /// No description provided for @navLabours.
  ///
  /// In en, this message translates to:
  /// **'Labours'**
  String get navLabours;

  /// No description provided for @navReports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get navReports;

  /// No description provided for @navUsers.
  ///
  /// In en, this message translates to:
  /// **'Users'**
  String get navUsers;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @menu.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get menu;

  /// No description provided for @collapseMenu.
  ///
  /// In en, this message translates to:
  /// **'Collapse menu'**
  String get collapseMenu;

  /// No description provided for @expandMenu.
  ///
  /// In en, this message translates to:
  /// **'Expand menu'**
  String get expandMenu;

  /// No description provided for @serverUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Cannot reach the server'**
  String get serverUnreachable;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @placeholderStep.
  ///
  /// In en, this message translates to:
  /// **'This screen is built in step {step}.'**
  String placeholderStep(String step);

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageBengali.
  ///
  /// In en, this message translates to:
  /// **'বাংলা'**
  String get languageBengali;

  /// No description provided for @networkError.
  ///
  /// In en, this message translates to:
  /// **'No internet connection'**
  String get networkError;

  /// No description provided for @networkTimeout.
  ///
  /// In en, this message translates to:
  /// **'The server is taking too long. Please try again'**
  String get networkTimeout;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get welcomeBack;

  /// No description provided for @loginField.
  ///
  /// In en, this message translates to:
  /// **'Phone or email'**
  String get loginField;

  /// No description provided for @passwordField.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordField;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @fieldRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required'**
  String get fieldRequired;

  /// No description provided for @sessionEnded.
  ///
  /// In en, this message translates to:
  /// **'Your session ended. Please sign in again'**
  String get sessionEnded;

  /// No description provided for @forgotTitle.
  ///
  /// In en, this message translates to:
  /// **'Forgot password'**
  String get forgotTitle;

  /// No description provided for @forgotHint.
  ///
  /// In en, this message translates to:
  /// **'Enter the email linked to your account. We will send a 6-digit OTP.'**
  String get forgotHint;

  /// No description provided for @emailField.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailField;

  /// No description provided for @invalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email'**
  String get invalidEmail;

  /// No description provided for @sendOtp.
  ///
  /// In en, this message translates to:
  /// **'Send OTP'**
  String get sendOtp;

  /// No description provided for @noEmailHint.
  ///
  /// In en, this message translates to:
  /// **'No email? Ask another user to reset your password.'**
  String get noEmailHint;

  /// No description provided for @verifyTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify OTP'**
  String get verifyTitle;

  /// No description provided for @otpSentHint.
  ///
  /// In en, this message translates to:
  /// **'We sent a 6-digit OTP to this email. Enter it below.'**
  String get otpSentHint;

  /// No description provided for @otpLabel.
  ///
  /// In en, this message translates to:
  /// **'6-digit OTP'**
  String get otpLabel;

  /// No description provided for @verify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get verify;

  /// No description provided for @changeEmail.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get changeEmail;

  /// No description provided for @resendIn.
  ///
  /// In en, this message translates to:
  /// **'Resend OTP in {seconds}s'**
  String resendIn(String seconds);

  /// No description provided for @resendOtp.
  ///
  /// In en, this message translates to:
  /// **'Resend OTP'**
  String get resendOtp;

  /// No description provided for @resetTitle.
  ///
  /// In en, this message translates to:
  /// **'Set new password'**
  String get resetTitle;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPassword;

  /// No description provided for @passwordRule.
  ///
  /// In en, this message translates to:
  /// **'At least 6 characters'**
  String get passwordRule;

  /// No description provided for @passwordsDontMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get passwordsDontMatch;

  /// No description provided for @resetPassword.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get resetPassword;

  /// No description provided for @cancelResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel password reset?'**
  String get cancelResetTitle;

  /// No description provided for @cancelResetMessage.
  ///
  /// In en, this message translates to:
  /// **'You will need a new OTP to start again.'**
  String get cancelResetMessage;

  /// No description provided for @keepGoing.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get keepGoing;

  /// No description provided for @leave.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get leave;

  /// No description provided for @startAgain.
  ///
  /// In en, this message translates to:
  /// **'Start again'**
  String get startAgain;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logout;

  /// No description provided for @logoutConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Log out?'**
  String get logoutConfirmTitle;

  /// No description provided for @logoutConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'You will need to sign in again on this device.'**
  String get logoutConfirmMessage;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loading;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @active.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get active;

  /// No description provided for @inactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get inactive;

  /// No description provided for @never.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get never;

  /// No description provided for @noResults.
  ///
  /// In en, this message translates to:
  /// **'No results found'**
  String get noResults;

  /// No description provided for @showingCount.
  ///
  /// In en, this message translates to:
  /// **'Showing {shown} of {total}'**
  String showingCount(String shown, String total);

  /// No description provided for @nameField.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get nameField;

  /// No description provided for @phoneField.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phoneField;

  /// No description provided for @emailOptional.
  ///
  /// In en, this message translates to:
  /// **'Email (optional)'**
  String get emailOptional;

  /// No description provided for @addressField.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get addressField;

  /// No description provided for @invalidPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter a 10-digit mobile number starting with 6–9'**
  String get invalidPhone;

  /// No description provided for @passwordTooLong.
  ///
  /// In en, this message translates to:
  /// **'At most 64 characters'**
  String get passwordTooLong;

  /// No description provided for @searchNamePhone.
  ///
  /// In en, this message translates to:
  /// **'Search by name or phone'**
  String get searchNamePhone;

  /// No description provided for @addUser.
  ///
  /// In en, this message translates to:
  /// **'Add user'**
  String get addUser;

  /// No description provided for @editUser.
  ///
  /// In en, this message translates to:
  /// **'Edit user'**
  String get editUser;

  /// No description provided for @userDetails.
  ///
  /// In en, this message translates to:
  /// **'User details'**
  String get userDetails;

  /// No description provided for @usersEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Only you so far'**
  String get usersEmptyTitle;

  /// No description provided for @usersEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Add the people who will use FlyAsh with you. Everyone has the same access.'**
  String get usersEmptyMessage;

  /// No description provided for @lastLogin.
  ///
  /// In en, this message translates to:
  /// **'Last login: {time}'**
  String lastLogin(String time);

  /// No description provided for @lastLoginColumn.
  ///
  /// In en, this message translates to:
  /// **'Last login'**
  String get lastLoginColumn;

  /// No description provided for @userCreated.
  ///
  /// In en, this message translates to:
  /// **'User added'**
  String get userCreated;

  /// No description provided for @userUpdated.
  ///
  /// In en, this message translates to:
  /// **'User updated'**
  String get userUpdated;

  /// No description provided for @emailForgotHint.
  ///
  /// In en, this message translates to:
  /// **'Needed for Forgot password'**
  String get emailForgotHint;

  /// No description provided for @noEmailHintUser.
  ///
  /// In en, this message translates to:
  /// **'Without an email this user cannot use Forgot password. You can reset their password here.'**
  String get noEmailHintUser;

  /// No description provided for @resetPasswordFor.
  ///
  /// In en, this message translates to:
  /// **'Reset password for {name}'**
  String resetPasswordFor(String name);

  /// No description provided for @resetUserPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Set a new password. They will be logged out on all devices.'**
  String get resetUserPasswordHint;

  /// No description provided for @activate.
  ///
  /// In en, this message translates to:
  /// **'Activate'**
  String get activate;

  /// No description provided for @deactivate.
  ///
  /// In en, this message translates to:
  /// **'Deactivate'**
  String get deactivate;

  /// No description provided for @activateUserTitle.
  ///
  /// In en, this message translates to:
  /// **'Activate {name}?'**
  String activateUserTitle(String name);

  /// No description provided for @deactivateUserTitle.
  ///
  /// In en, this message translates to:
  /// **'Deactivate {name}?'**
  String deactivateUserTitle(String name);

  /// No description provided for @activateUserMessage.
  ///
  /// In en, this message translates to:
  /// **'They will be able to log in again.'**
  String get activateUserMessage;

  /// No description provided for @deactivateUserMessage.
  ///
  /// In en, this message translates to:
  /// **'They will be logged out everywhere and cannot log in until activated again.'**
  String get deactivateUserMessage;

  /// No description provided for @myProfile.
  ///
  /// In en, this message translates to:
  /// **'My profile'**
  String get myProfile;

  /// No description provided for @viewProfile.
  ///
  /// In en, this message translates to:
  /// **'View profile'**
  String get viewProfile;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfile;

  /// No description provided for @profileUpdated.
  ///
  /// In en, this message translates to:
  /// **'Profile updated'**
  String get profileUpdated;

  /// No description provided for @emailForgotHintSelf.
  ///
  /// In en, this message translates to:
  /// **'Add an email so you can reset a forgotten password yourself'**
  String get emailForgotHintSelf;

  /// No description provided for @noEmailHintSelf.
  ///
  /// In en, this message translates to:
  /// **'Add an email to be able to use Forgot password.'**
  String get noEmailHintSelf;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePassword;

  /// No description provided for @changePasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Other devices will be logged out. This device stays logged in.'**
  String get changePasswordHint;

  /// No description provided for @currentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get currentPassword;

  /// No description provided for @settingsAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get settingsAccount;

  /// No description provided for @settingsFactory.
  ///
  /// In en, this message translates to:
  /// **'Factory'**
  String get settingsFactory;

  /// No description provided for @settingsApp.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get settingsApp;

  /// No description provided for @factoryProfile.
  ///
  /// In en, this message translates to:
  /// **'Factory profile'**
  String get factoryProfile;

  /// No description provided for @factoryName.
  ///
  /// In en, this message translates to:
  /// **'Factory name'**
  String get factoryName;

  /// No description provided for @ownerName.
  ///
  /// In en, this message translates to:
  /// **'Owner name'**
  String get ownerName;

  /// No description provided for @invoicePrefix.
  ///
  /// In en, this message translates to:
  /// **'Invoice prefix'**
  String get invoicePrefix;

  /// No description provided for @invoicePrefixHint.
  ///
  /// In en, this message translates to:
  /// **'Used for new sale numbers, e.g. INV-0001'**
  String get invoicePrefixHint;

  /// No description provided for @invoicePrefixRule.
  ///
  /// In en, this message translates to:
  /// **'1–10 characters: A–Z, 0–9 and -'**
  String get invoicePrefixRule;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @themeMode.
  ///
  /// In en, this message translates to:
  /// **'Theme mode'**
  String get themeMode;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @accentColor.
  ///
  /// In en, this message translates to:
  /// **'Accent color'**
  String get accentColor;

  /// No description provided for @accentBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get accentBlue;

  /// No description provided for @accentBrick.
  ///
  /// In en, this message translates to:
  /// **'Brick'**
  String get accentBrick;

  /// No description provided for @accentEmerald.
  ///
  /// In en, this message translates to:
  /// **'Emerald'**
  String get accentEmerald;

  /// No description provided for @accentViolet.
  ///
  /// In en, this message translates to:
  /// **'Violet'**
  String get accentViolet;

  /// No description provided for @accentSlate.
  ///
  /// In en, this message translates to:
  /// **'Slate'**
  String get accentSlate;

  /// No description provided for @fontSize.
  ///
  /// In en, this message translates to:
  /// **'Font size'**
  String get fontSize;

  /// No description provided for @fontSmall.
  ///
  /// In en, this message translates to:
  /// **'Small'**
  String get fontSmall;

  /// No description provided for @fontDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get fontDefault;

  /// No description provided for @fontLarge.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get fontLarge;

  /// No description provided for @fontExtraLarge.
  ///
  /// In en, this message translates to:
  /// **'Extra large'**
  String get fontExtraLarge;

  /// No description provided for @preview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get preview;

  /// No description provided for @previewHeroLabel.
  ///
  /// In en, this message translates to:
  /// **'Today\'s sales'**
  String get previewHeroLabel;

  /// No description provided for @previewHeroCaption.
  ///
  /// In en, this message translates to:
  /// **'6 sales today'**
  String get previewHeroCaption;

  /// No description provided for @previewPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get previewPaid;

  /// No description provided for @previewPartial.
  ///
  /// In en, this message translates to:
  /// **'Partial'**
  String get previewPartial;

  /// No description provided for @previewDue.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get previewDue;

  /// No description provided for @previewButton.
  ///
  /// In en, this message translates to:
  /// **'New sale'**
  String get previewButton;

  /// No description provided for @resetToDefault.
  ///
  /// In en, this message translates to:
  /// **'Reset to default'**
  String get resetToDefault;

  /// No description provided for @languageHint.
  ///
  /// In en, this message translates to:
  /// **'App text and server messages'**
  String get languageHint;

  /// No description provided for @aboutApp.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutApp;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get version;

  /// No description provided for @buildNumber.
  ///
  /// In en, this message translates to:
  /// **'Build'**
  String get buildNumber;

  /// No description provided for @server.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get server;

  /// No description provided for @navGroupDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily work'**
  String get navGroupDaily;

  /// No description provided for @navGroupBusiness.
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get navGroupBusiness;

  /// No description provided for @navGroupAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get navGroupAdmin;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @moreAppearanceSettings.
  ///
  /// In en, this message translates to:
  /// **'More appearance settings'**
  String get moreAppearanceSettings;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @notesOptional.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get notesOptional;

  /// No description provided for @invalidAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount, e.g. 4.50'**
  String get invalidAmount;

  /// No description provided for @addProduct.
  ///
  /// In en, this message translates to:
  /// **'Add product'**
  String get addProduct;

  /// No description provided for @editProduct.
  ///
  /// In en, this message translates to:
  /// **'Edit product'**
  String get editProduct;

  /// No description provided for @searchProducts.
  ///
  /// In en, this message translates to:
  /// **'Search products'**
  String get searchProducts;

  /// No description provided for @productsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No products yet'**
  String get productsEmptyTitle;

  /// No description provided for @productsEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Add the bricks you sell with their cost and price. Sales use these prices.'**
  String get productsEmptyMessage;

  /// No description provided for @productName.
  ///
  /// In en, this message translates to:
  /// **'Product name'**
  String get productName;

  /// No description provided for @productNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Fly Ash Brick 9×4×3'**
  String get productNameHint;

  /// No description provided for @defaultPrice.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get defaultPrice;

  /// No description provided for @productCreated.
  ///
  /// In en, this message translates to:
  /// **'Product added'**
  String get productCreated;

  /// No description provided for @productUpdated.
  ///
  /// In en, this message translates to:
  /// **'Product updated'**
  String get productUpdated;

  /// No description provided for @inactiveProductHint.
  ///
  /// In en, this message translates to:
  /// **'Hidden from the sale form. Old sales keep it.'**
  String get inactiveProductHint;

  /// No description provided for @activateProductTitle.
  ///
  /// In en, this message translates to:
  /// **'Activate {name}?'**
  String activateProductTitle(String name);

  /// No description provided for @deactivateProductTitle.
  ///
  /// In en, this message translates to:
  /// **'Deactivate {name}?'**
  String deactivateProductTitle(String name);

  /// No description provided for @activateProductMessage.
  ///
  /// In en, this message translates to:
  /// **'It will show in the sale form again.'**
  String get activateProductMessage;

  /// No description provided for @deactivateProductMessage.
  ///
  /// In en, this message translates to:
  /// **'It will be hidden from the sale form. Old sales are not changed.'**
  String get deactivateProductMessage;

  /// No description provided for @deleteProductTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String deleteProductTitle(String name);

  /// No description provided for @deleteProductMessage.
  ///
  /// In en, this message translates to:
  /// **'Only possible if it was never used in a sale.'**
  String get deleteProductMessage;

  /// No description provided for @moreActions.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get moreActions;

  /// No description provided for @couldNotOpen.
  ///
  /// In en, this message translates to:
  /// **'Could not open it on this device'**
  String get couldNotOpen;

  /// No description provided for @addressOptional.
  ///
  /// In en, this message translates to:
  /// **'Address (optional)'**
  String get addressOptional;

  /// No description provided for @call.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get call;

  /// No description provided for @whatsApp.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get whatsApp;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @type.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get type;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @paid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get paid;

  /// No description provided for @due.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get due;

  /// No description provided for @noDue.
  ///
  /// In en, this message translates to:
  /// **'No due'**
  String get noDue;

  /// No description provided for @sales.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get sales;

  /// No description provided for @invoiceNo.
  ///
  /// In en, this message translates to:
  /// **'Invoice'**
  String get invoiceNo;

  /// No description provided for @paymentPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get paymentPaid;

  /// No description provided for @paymentPartial.
  ///
  /// In en, this message translates to:
  /// **'Partial'**
  String get paymentPartial;

  /// No description provided for @paymentDue.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get paymentDue;

  /// No description provided for @saleBooked.
  ///
  /// In en, this message translates to:
  /// **'Booked'**
  String get saleBooked;

  /// No description provided for @saleDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get saleDelivered;

  /// No description provided for @saleCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get saleCancelled;

  /// No description provided for @saleTypeInstant.
  ///
  /// In en, this message translates to:
  /// **'Instant'**
  String get saleTypeInstant;

  /// No description provided for @saleTypeBooking.
  ///
  /// In en, this message translates to:
  /// **'Booking'**
  String get saleTypeBooking;

  /// No description provided for @addCustomer.
  ///
  /// In en, this message translates to:
  /// **'Add customer'**
  String get addCustomer;

  /// No description provided for @editCustomer.
  ///
  /// In en, this message translates to:
  /// **'Edit customer'**
  String get editCustomer;

  /// No description provided for @customerDetails.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get customerDetails;

  /// No description provided for @filterHasDue.
  ///
  /// In en, this message translates to:
  /// **'Has due'**
  String get filterHasDue;

  /// No description provided for @customersEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No customers yet'**
  String get customersEmptyTitle;

  /// No description provided for @customersEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Add the people and shops who buy from you. Their dues show here.'**
  String get customersEmptyMessage;

  /// No description provided for @customerNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Rahim Traders'**
  String get customerNameHint;

  /// No description provided for @customerPhoneHint.
  ///
  /// In en, this message translates to:
  /// **'Each phone number can belong to one customer only.'**
  String get customerPhoneHint;

  /// No description provided for @openExistingCustomer.
  ///
  /// In en, this message translates to:
  /// **'Open that customer'**
  String get openExistingCustomer;

  /// No description provided for @customerCreated.
  ///
  /// In en, this message translates to:
  /// **'Customer added'**
  String get customerCreated;

  /// No description provided for @customerUpdated.
  ///
  /// In en, this message translates to:
  /// **'Customer updated'**
  String get customerUpdated;

  /// No description provided for @purchases.
  ///
  /// In en, this message translates to:
  /// **'Purchases'**
  String get purchases;

  /// No description provided for @noSalesYet.
  ///
  /// In en, this message translates to:
  /// **'No sales yet'**
  String get noSalesYet;

  /// No description provided for @noSalesYetMessage.
  ///
  /// In en, this message translates to:
  /// **'Sales to this customer will show here.'**
  String get noSalesYetMessage;

  /// No description provided for @activateCustomerTitle.
  ///
  /// In en, this message translates to:
  /// **'Activate {name}?'**
  String activateCustomerTitle(String name);

  /// No description provided for @deactivateCustomerTitle.
  ///
  /// In en, this message translates to:
  /// **'Deactivate {name}?'**
  String deactivateCustomerTitle(String name);

  /// No description provided for @activateCustomerMessage.
  ///
  /// In en, this message translates to:
  /// **'They can be chosen in new sales again.'**
  String get activateCustomerMessage;

  /// No description provided for @deactivateCustomerMessage.
  ///
  /// In en, this message translates to:
  /// **'They will not be offered in new sales. Old sales and dues stay.'**
  String get deactivateCustomerMessage;

  /// No description provided for @deleteCustomerTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String deleteCustomerTitle(String name);

  /// No description provided for @deleteCustomerMessage.
  ///
  /// In en, this message translates to:
  /// **'Only possible if they have no sales.'**
  String get deleteCustomerMessage;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// No description provided for @saleDetails.
  ///
  /// In en, this message translates to:
  /// **'Sale'**
  String get saleDetails;

  /// No description provided for @searchSales.
  ///
  /// In en, this message translates to:
  /// **'Invoice no., customer or phone'**
  String get searchSales;

  /// No description provided for @filterSales.
  ///
  /// In en, this message translates to:
  /// **'Filter sales'**
  String get filterSales;

  /// No description provided for @salesEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Sales you make will show here.'**
  String get salesEmptyMessage;

  /// No description provided for @anyDate.
  ///
  /// In en, this message translates to:
  /// **'Any date'**
  String get anyDate;

  /// No description provided for @presetToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get presetToday;

  /// No description provided for @presetYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get presetYesterday;

  /// No description provided for @presetThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get presetThisWeek;

  /// No description provided for @presetThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get presetThisMonth;

  /// No description provided for @presetLastMonth.
  ///
  /// In en, this message translates to:
  /// **'Last month'**
  String get presetLastMonth;

  /// No description provided for @presetCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom…'**
  String get presetCustom;

  /// No description provided for @saleDate.
  ///
  /// In en, this message translates to:
  /// **'Sale date'**
  String get saleDate;

  /// No description provided for @deliveredOn.
  ///
  /// In en, this message translates to:
  /// **'Delivered on'**
  String get deliveredOn;

  /// No description provided for @createdBy.
  ///
  /// In en, this message translates to:
  /// **'Entered by {name}'**
  String createdBy(String name);

  /// No description provided for @itemsCount.
  ///
  /// In en, this message translates to:
  /// **'Items ({count})'**
  String itemsCount(String count);

  /// No description provided for @paymentsCount.
  ///
  /// In en, this message translates to:
  /// **'Payments ({count})'**
  String paymentsCount(String count);

  /// No description provided for @noPaymentsYet.
  ///
  /// In en, this message translates to:
  /// **'No payment received yet'**
  String get noPaymentsYet;

  /// No description provided for @amountSummary.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amountSummary;

  /// No description provided for @subtotal.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get subtotal;

  /// No description provided for @transport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get transport;

  /// No description provided for @discount.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get discount;

  /// No description provided for @profit.
  ///
  /// In en, this message translates to:
  /// **'Profit'**
  String get profit;

  /// No description provided for @methodCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get methodCash;

  /// No description provided for @methodUpi.
  ///
  /// In en, this message translates to:
  /// **'UPI'**
  String get methodUpi;

  /// No description provided for @methodBank.
  ///
  /// In en, this message translates to:
  /// **'Bank'**
  String get methodBank;

  /// No description provided for @methodCheque.
  ///
  /// In en, this message translates to:
  /// **'Cheque'**
  String get methodCheque;

  /// No description provided for @methodOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get methodOther;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// No description provided for @keepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get keepEditing;

  /// No description provided for @amount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amount;

  /// No description provided for @amountOptional.
  ///
  /// In en, this message translates to:
  /// **'Amount (optional)'**
  String get amountOptional;

  /// No description provided for @dueAmount.
  ///
  /// In en, this message translates to:
  /// **'Due {amount}'**
  String dueAmount(String amount);

  /// No description provided for @invalidQuantity.
  ///
  /// In en, this message translates to:
  /// **'Enter a quantity more than 0'**
  String get invalidQuantity;

  /// No description provided for @newSale.
  ///
  /// In en, this message translates to:
  /// **'New sale'**
  String get newSale;

  /// No description provided for @newBooking.
  ///
  /// In en, this message translates to:
  /// **'New booking'**
  String get newBooking;

  /// No description provided for @editSale.
  ///
  /// In en, this message translates to:
  /// **'Edit sale'**
  String get editSale;

  /// No description provided for @saveSale.
  ///
  /// In en, this message translates to:
  /// **'Save sale'**
  String get saveSale;

  /// No description provided for @instantHint.
  ///
  /// In en, this message translates to:
  /// **'Goods leave the factory today.'**
  String get instantHint;

  /// No description provided for @bookingHint.
  ///
  /// In en, this message translates to:
  /// **'Order now, deliver on a later date. You can take an advance.'**
  String get bookingHint;

  /// No description provided for @selectCustomer.
  ///
  /// In en, this message translates to:
  /// **'Select customer'**
  String get selectCustomer;

  /// No description provided for @selectCustomerError.
  ///
  /// In en, this message translates to:
  /// **'Select a customer or add a new one'**
  String get selectCustomerError;

  /// No description provided for @newCustomer.
  ///
  /// In en, this message translates to:
  /// **'New customer'**
  String get newCustomer;

  /// No description provided for @pickExistingCustomer.
  ///
  /// In en, this message translates to:
  /// **'Pick an existing customer instead'**
  String get pickExistingCustomer;

  /// No description provided for @useThisCustomer.
  ///
  /// In en, this message translates to:
  /// **'Use this customer'**
  String get useThisCustomer;

  /// No description provided for @selectProduct.
  ///
  /// In en, this message translates to:
  /// **'Select product'**
  String get selectProduct;

  /// No description provided for @selectProductError.
  ///
  /// In en, this message translates to:
  /// **'Select a product'**
  String get selectProductError;

  /// No description provided for @addItem.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get addItem;

  /// No description provided for @removeItem.
  ///
  /// In en, this message translates to:
  /// **'Remove item'**
  String get removeItem;

  /// No description provided for @quantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get quantity;

  /// No description provided for @unitPriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get unitPriceLabel;

  /// No description provided for @lineTotal.
  ///
  /// In en, this message translates to:
  /// **'Line total'**
  String get lineTotal;

  /// No description provided for @discountTooHigh.
  ///
  /// In en, this message translates to:
  /// **'Cannot be more than subtotal + transport'**
  String get discountTooHigh;

  /// No description provided for @alreadyPaid.
  ///
  /// In en, this message translates to:
  /// **'Already paid'**
  String get alreadyPaid;

  /// No description provided for @paymentReceived.
  ///
  /// In en, this message translates to:
  /// **'Payment received now'**
  String get paymentReceived;

  /// No description provided for @advanceReceived.
  ///
  /// In en, this message translates to:
  /// **'Advance received'**
  String get advanceReceived;

  /// No description provided for @paymentNoteOptional.
  ///
  /// In en, this message translates to:
  /// **'Payment note (optional)'**
  String get paymentNoteOptional;

  /// No description provided for @cannotExceedTotal.
  ///
  /// In en, this message translates to:
  /// **'Cannot be more than total {amount}'**
  String cannotExceedTotal(String amount);

  /// No description provided for @saleNotesHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Deliver before noon'**
  String get saleNotesHint;

  /// No description provided for @discardSaleTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard this sale?'**
  String get discardSaleTitle;

  /// No description provided for @discardChangesTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard your changes?'**
  String get discardChangesTitle;

  /// No description provided for @discardSaleMessage.
  ///
  /// In en, this message translates to:
  /// **'What you entered will be lost.'**
  String get discardSaleMessage;

  /// No description provided for @addPayment.
  ///
  /// In en, this message translates to:
  /// **'Add payment'**
  String get addPayment;

  /// No description provided for @paymentDate.
  ///
  /// In en, this message translates to:
  /// **'Payment date'**
  String get paymentDate;

  /// No description provided for @cannotExceedDue.
  ///
  /// In en, this message translates to:
  /// **'Cannot be more than the due {amount}'**
  String cannotExceedDue(String amount);

  /// No description provided for @paymentActions.
  ///
  /// In en, this message translates to:
  /// **'Payment actions'**
  String get paymentActions;

  /// No description provided for @deletePayment.
  ///
  /// In en, this message translates to:
  /// **'Delete payment'**
  String get deletePayment;

  /// No description provided for @deletePaymentTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete payment of {amount}?'**
  String deletePaymentTitle(String amount);

  /// No description provided for @deletePaymentMessage.
  ///
  /// In en, this message translates to:
  /// **'The due amount goes up again.'**
  String get deletePaymentMessage;

  /// No description provided for @markDelivered.
  ///
  /// In en, this message translates to:
  /// **'Mark delivered'**
  String get markDelivered;

  /// No description provided for @markDeliveredTitle.
  ///
  /// In en, this message translates to:
  /// **'Deliver {invoice}'**
  String markDeliveredTitle(String invoice);

  /// No description provided for @cancelBooking.
  ///
  /// In en, this message translates to:
  /// **'Cancel booking'**
  String get cancelBooking;

  /// No description provided for @keepBooking.
  ///
  /// In en, this message translates to:
  /// **'Keep booking'**
  String get keepBooking;

  /// No description provided for @cancelBookingTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel {invoice}?'**
  String cancelBookingTitle(String invoice);

  /// No description provided for @cancelBookingMessage.
  ///
  /// In en, this message translates to:
  /// **'The booking stays in the list as Cancelled and is left out of totals.'**
  String get cancelBookingMessage;

  /// No description provided for @removePaymentsFirst.
  ///
  /// In en, this message translates to:
  /// **'This booking has payments. Delete them first (refund the money), then cancel.'**
  String get removePaymentsFirst;

  /// No description provided for @deleteSale.
  ///
  /// In en, this message translates to:
  /// **'Delete sale'**
  String get deleteSale;

  /// No description provided for @deleteSaleTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {invoice}?'**
  String deleteSaleTitle(String invoice);

  /// No description provided for @deleteSaleMessage.
  ///
  /// In en, this message translates to:
  /// **'It will be removed from all lists and reports.'**
  String get deleteSaleMessage;

  /// No description provided for @previous.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previous;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @pageRange.
  ///
  /// In en, this message translates to:
  /// **'{from}–{to} of {total}'**
  String pageRange(String from, String to, String total);

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @phoneOptional.
  ///
  /// In en, this message translates to:
  /// **'Phone (optional)'**
  String get phoneOptional;

  /// No description provided for @addLabour.
  ///
  /// In en, this message translates to:
  /// **'Add labour'**
  String get addLabour;

  /// No description provided for @editLabour.
  ///
  /// In en, this message translates to:
  /// **'Edit labour'**
  String get editLabour;

  /// No description provided for @labourDetails.
  ///
  /// In en, this message translates to:
  /// **'Labour'**
  String get labourDetails;

  /// No description provided for @laboursEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No labours yet'**
  String get laboursEmptyTitle;

  /// No description provided for @laboursEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Add the people who work at the factory.'**
  String get laboursEmptyMessage;

  /// No description provided for @labourCreated.
  ///
  /// In en, this message translates to:
  /// **'Labour added'**
  String get labourCreated;

  /// No description provided for @labourUpdated.
  ///
  /// In en, this message translates to:
  /// **'Labour updated'**
  String get labourUpdated;

  /// No description provided for @joiningDate.
  ///
  /// In en, this message translates to:
  /// **'Joining date'**
  String get joiningDate;

  /// No description provided for @leavingDate.
  ///
  /// In en, this message translates to:
  /// **'Leaving date'**
  String get leavingDate;

  /// No description provided for @joined.
  ///
  /// In en, this message translates to:
  /// **'Joined'**
  String get joined;

  /// No description provided for @attendanceThisMonth.
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get attendanceThisMonth;

  /// No description provided for @activateLabourTitle.
  ///
  /// In en, this message translates to:
  /// **'Activate {name}?'**
  String activateLabourTitle(String name);

  /// No description provided for @activateLabourMessage.
  ///
  /// In en, this message translates to:
  /// **'They will show on the attendance sheet again.'**
  String get activateLabourMessage;

  /// No description provided for @deactivateLabourTitle.
  ///
  /// In en, this message translates to:
  /// **'{name} left?'**
  String deactivateLabourTitle(String name);

  /// No description provided for @deactivateLabourMessage.
  ///
  /// In en, this message translates to:
  /// **'Choose the last working day. After it they are not on the attendance sheet. Their attendance stays.'**
  String get deactivateLabourMessage;

  /// No description provided for @wkMon.
  ///
  /// In en, this message translates to:
  /// **'Mon'**
  String get wkMon;

  /// No description provided for @wkTue.
  ///
  /// In en, this message translates to:
  /// **'Tue'**
  String get wkTue;

  /// No description provided for @wkWed.
  ///
  /// In en, this message translates to:
  /// **'Wed'**
  String get wkWed;

  /// No description provided for @wkThu.
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get wkThu;

  /// No description provided for @wkFri.
  ///
  /// In en, this message translates to:
  /// **'Fri'**
  String get wkFri;

  /// No description provided for @wkSat.
  ///
  /// In en, this message translates to:
  /// **'Sat'**
  String get wkSat;

  /// No description provided for @wkSun.
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get wkSun;

  /// No description provided for @attPresent.
  ///
  /// In en, this message translates to:
  /// **'Present'**
  String get attPresent;

  /// No description provided for @attAbsent.
  ///
  /// In en, this message translates to:
  /// **'Absent'**
  String get attAbsent;

  /// No description provided for @todayWithDate.
  ///
  /// In en, this message translates to:
  /// **'Today, {date}'**
  String todayWithDate(String date);

  /// No description provided for @yesterdayWithDate.
  ///
  /// In en, this message translates to:
  /// **'Yesterday, {date}'**
  String yesterdayWithDate(String date);

  /// No description provided for @noLaboursOnDate.
  ///
  /// In en, this message translates to:
  /// **'No labours on this date'**
  String get noLaboursOnDate;

  /// No description provided for @noLaboursOnDateMessage.
  ///
  /// In en, this message translates to:
  /// **'Only labours who had joined and not left on this date are listed.'**
  String get noLaboursOnDateMessage;

  /// No description provided for @days.
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get days;

  /// No description provided for @earned.
  ///
  /// In en, this message translates to:
  /// **'Earned'**
  String get earned;

  /// No description provided for @balance.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get balance;

  /// No description provided for @earnedAmount.
  ///
  /// In en, this message translates to:
  /// **'earned {amount}'**
  String earnedAmount(String amount);

  /// No description provided for @earnedInMonth.
  ///
  /// In en, this message translates to:
  /// **'Earned in {month}'**
  String earnedInMonth(String month);

  /// No description provided for @searchLabour.
  ///
  /// In en, this message translates to:
  /// **'Search labour'**
  String get searchLabour;

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @icon.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get icon;

  /// No description provided for @enteredByColumn.
  ///
  /// In en, this message translates to:
  /// **'Entered by'**
  String get enteredByColumn;

  /// No description provided for @addExpense.
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get addExpense;

  /// No description provided for @editExpense.
  ///
  /// In en, this message translates to:
  /// **'Edit expense'**
  String get editExpense;

  /// No description provided for @spentIn.
  ///
  /// In en, this message translates to:
  /// **'Spent: {period}'**
  String spentIn(String period);

  /// No description provided for @allCategories.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allCategories;

  /// No description provided for @searchNote.
  ///
  /// In en, this message translates to:
  /// **'Search notes'**
  String get searchNote;

  /// No description provided for @noExpenses.
  ///
  /// In en, this message translates to:
  /// **'No expenses in this period'**
  String get noExpenses;

  /// No description provided for @noExpensesMessage.
  ///
  /// In en, this message translates to:
  /// **'Record tiffin, repairs, diesel, electricity and other costs here.'**
  String get noExpensesMessage;

  /// No description provided for @expenseNoteHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Tiffin for 15 labours'**
  String get expenseNoteHint;

  /// No description provided for @deleteExpenseTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this expense?'**
  String get deleteExpenseTitle;

  /// No description provided for @deleteExpenseMessage.
  ///
  /// In en, this message translates to:
  /// **'It is removed from the totals and reports.'**
  String get deleteExpenseMessage;

  /// No description provided for @totalDue.
  ///
  /// In en, this message translates to:
  /// **'Total due'**
  String get totalDue;

  /// No description provided for @deliveriesToday.
  ///
  /// In en, this message translates to:
  /// **'Deliveries today'**
  String get deliveriesToday;

  /// No description provided for @presentToday.
  ///
  /// In en, this message translates to:
  /// **'Present today'**
  String get presentToday;

  /// No description provided for @monthExpenses.
  ///
  /// In en, this message translates to:
  /// **'Month expenses'**
  String get monthExpenses;

  /// No description provided for @quickActions.
  ///
  /// In en, this message translates to:
  /// **'Quick actions'**
  String get quickActions;

  /// No description provided for @recentSales.
  ///
  /// In en, this message translates to:
  /// **'Recent sales'**
  String get recentSales;

  /// No description provided for @viewAll.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get viewAll;

  /// No description provided for @todaysSales.
  ///
  /// In en, this message translates to:
  /// **'Today\'s sales'**
  String get todaysSales;

  /// No description provided for @selectDate.
  ///
  /// In en, this message translates to:
  /// **'Select date'**
  String get selectDate;

  /// No description provided for @attendanceCount.
  ///
  /// In en, this message translates to:
  /// **'{present} present · {absent} absent'**
  String attendanceCount(String present, String absent);

  /// No description provided for @view.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get view;

  /// No description provided for @filterExpenses.
  ///
  /// In en, this message translates to:
  /// **'Filter expenses'**
  String get filterExpenses;

  /// No description provided for @categoryHint.
  ///
  /// In en, this message translates to:
  /// **'Type or pick one, e.g. Labour Tiffin'**
  String get categoryHint;

  /// No description provided for @taxPercentField.
  ///
  /// In en, this message translates to:
  /// **'Tax (%)'**
  String get taxPercentField;

  /// No description provided for @taxLine.
  ///
  /// In en, this message translates to:
  /// **'Tax ({percent}%)'**
  String taxLine(String percent);

  /// No description provided for @invalidTaxPercent.
  ///
  /// In en, this message translates to:
  /// **'Enter 0 to 100, e.g. 5 or 12.5'**
  String get invalidTaxPercent;

  /// No description provided for @salesCountCaption.
  ///
  /// In en, this message translates to:
  /// **'{count} sales'**
  String salesCountCaption(String count);

  /// No description provided for @productDetails.
  ///
  /// In en, this message translates to:
  /// **'Product details'**
  String get productDetails;

  /// No description provided for @keepThis.
  ///
  /// In en, this message translates to:
  /// **'Keep this'**
  String get keepThis;

  /// No description provided for @yesDelete.
  ///
  /// In en, this message translates to:
  /// **'Yes, delete'**
  String get yesDelete;

  /// No description provided for @salesCountLabel.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get salesCountLabel;

  /// No description provided for @removeTax.
  ///
  /// In en, this message translates to:
  /// **'Remove tax'**
  String get removeTax;

  /// No description provided for @reportSales.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get reportSales;

  /// No description provided for @reportSalesHint.
  ///
  /// In en, this message translates to:
  /// **'Sales and amount, by product and day'**
  String get reportSalesHint;

  /// No description provided for @reportDues.
  ///
  /// In en, this message translates to:
  /// **'Dues'**
  String get reportDues;

  /// No description provided for @reportDuesHint.
  ///
  /// In en, this message translates to:
  /// **'Customers who owe money'**
  String get reportDuesHint;

  /// No description provided for @reportExpenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get reportExpenses;

  /// No description provided for @reportExpensesHint.
  ///
  /// In en, this message translates to:
  /// **'Spending by category'**
  String get reportExpensesHint;

  /// No description provided for @reportNetProfit.
  ///
  /// In en, this message translates to:
  /// **'Net profit'**
  String get reportNetProfit;

  /// No description provided for @reportNetProfitHint.
  ///
  /// In en, this message translates to:
  /// **'Sales − purchases − expenses'**
  String get reportNetProfitHint;

  /// No description provided for @reportCollections.
  ///
  /// In en, this message translates to:
  /// **'Collections'**
  String get reportCollections;

  /// No description provided for @reportCollectionsHint.
  ///
  /// In en, this message translates to:
  /// **'Money received, by method and day'**
  String get reportCollectionsHint;

  /// No description provided for @presetThisYear.
  ///
  /// In en, this message translates to:
  /// **'This year'**
  String get presetThisYear;

  /// No description provided for @exportPdf.
  ///
  /// In en, this message translates to:
  /// **'Export PDF'**
  String get exportPdf;

  /// No description provided for @exportExcel.
  ///
  /// In en, this message translates to:
  /// **'Export Excel'**
  String get exportExcel;

  /// No description provided for @exportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not export the report'**
  String get exportFailed;

  /// No description provided for @salesCountLabelShort.
  ///
  /// In en, this message translates to:
  /// **'Number of sales'**
  String get salesCountLabelShort;

  /// No description provided for @salesAmount.
  ///
  /// In en, this message translates to:
  /// **'Sales amount'**
  String get salesAmount;

  /// No description provided for @byProduct.
  ///
  /// In en, this message translates to:
  /// **'By product'**
  String get byProduct;

  /// No description provided for @byDay.
  ///
  /// In en, this message translates to:
  /// **'By day'**
  String get byDay;

  /// No description provided for @topCategory.
  ///
  /// In en, this message translates to:
  /// **'Top category'**
  String get topCategory;

  /// No description provided for @byCategory.
  ///
  /// In en, this message translates to:
  /// **'By category'**
  String get byCategory;

  /// No description provided for @byMethod.
  ///
  /// In en, this message translates to:
  /// **'By method'**
  String get byMethod;

  /// No description provided for @byMonth.
  ///
  /// In en, this message translates to:
  /// **'By month'**
  String get byMonth;

  /// No description provided for @productColumn.
  ///
  /// In en, this message translates to:
  /// **'Product'**
  String get productColumn;

  /// No description provided for @quantityColumn.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get quantityColumn;

  /// No description provided for @amountColumn.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amountColumn;

  /// No description provided for @dateColumn.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get dateColumn;

  /// No description provided for @categoryColumn.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get categoryColumn;

  /// No description provided for @shareColumn.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get shareColumn;

  /// No description provided for @methodColumn.
  ///
  /// In en, this message translates to:
  /// **'Method'**
  String get methodColumn;

  /// No description provided for @monthColumn.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get monthColumn;

  /// No description provided for @customerColumn.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get customerColumn;

  /// No description provided for @oldestDueColumn.
  ///
  /// In en, this message translates to:
  /// **'Oldest due'**
  String get oldestDueColumn;

  /// No description provided for @salesColumn.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get salesColumn;

  /// No description provided for @labourColumn.
  ///
  /// In en, this message translates to:
  /// **'Labour'**
  String get labourColumn;

  /// No description provided for @daysColumn.
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get daysColumn;

  /// No description provided for @totalDueLabel.
  ///
  /// In en, this message translates to:
  /// **'Total due'**
  String get totalDueLabel;

  /// No description provided for @customersWithDue.
  ///
  /// In en, this message translates to:
  /// **'Customers with dues'**
  String get customersWithDue;

  /// No description provided for @salesNoTax.
  ///
  /// In en, this message translates to:
  /// **'Sales (without tax)'**
  String get salesNoTax;

  /// No description provided for @netProfit.
  ///
  /// In en, this message translates to:
  /// **'Net profit'**
  String get netProfit;

  /// No description provided for @received.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get received;

  /// No description provided for @noReportData.
  ///
  /// In en, this message translates to:
  /// **'Nothing in this period'**
  String get noReportData;

  /// No description provided for @profitMargin.
  ///
  /// In en, this message translates to:
  /// **'Profit margin'**
  String get profitMargin;

  /// No description provided for @piecesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} pcs'**
  String piecesCount(String count);

  /// No description provided for @generatedOn.
  ///
  /// In en, this message translates to:
  /// **'Generated on {date}'**
  String generatedOn(String date);

  /// No description provided for @receipt.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get receipt;

  /// No description provided for @billTo.
  ///
  /// In en, this message translates to:
  /// **'Bill to'**
  String get billTo;

  /// No description provided for @deliveredOnLabel.
  ///
  /// In en, this message translates to:
  /// **'Delivered on'**
  String get deliveredOnLabel;

  /// No description provided for @rateColumn.
  ///
  /// In en, this message translates to:
  /// **'Rate'**
  String get rateColumn;

  /// No description provided for @paymentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get paymentsTitle;

  /// No description provided for @receiptThanks.
  ///
  /// In en, this message translates to:
  /// **'Thank you for your business'**
  String get receiptThanks;

  /// No description provided for @shareReceipt.
  ///
  /// In en, this message translates to:
  /// **'Share receipt'**
  String get shareReceipt;

  /// No description provided for @printReceipt.
  ///
  /// In en, this message translates to:
  /// **'Print receipt'**
  String get printReceipt;

  /// No description provided for @receiptFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not make the receipt'**
  String get receiptFailed;

  /// No description provided for @updateAvailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Update available'**
  String get updateAvailableTitle;

  /// No description provided for @updateVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String updateVersion(String version);

  /// No description provided for @updateLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get updateLater;

  /// No description provided for @updateNow.
  ///
  /// In en, this message translates to:
  /// **'Update now'**
  String get updateNow;

  /// No description provided for @updateReload.
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get updateReload;

  /// No description provided for @updateRequiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Update required'**
  String get updateRequiredTitle;

  /// No description provided for @updateRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'This version of FlyAsh is no longer supported. Update to keep using the app.'**
  String get updateRequiredMessage;

  /// No description provided for @updateButton.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateButton;

  /// No description provided for @updateDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading… {percent}%'**
  String updateDownloading(String percent);

  /// No description provided for @updateDownloadingNoSize.
  ///
  /// In en, this message translates to:
  /// **'Downloading…'**
  String get updateDownloadingNoSize;

  /// No description provided for @updateInstallHint.
  ///
  /// In en, this message translates to:
  /// **'The first time, Android asks to allow installs from FlyAsh: allow it, come back and tap Update again.'**
  String get updateInstallHint;

  /// No description provided for @updateFailed.
  ///
  /// In en, this message translates to:
  /// **'Download failed. Check the internet and try again.'**
  String get updateFailed;

  /// No description provided for @checkForUpdates.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get checkForUpdates;

  /// No description provided for @upToDate.
  ///
  /// In en, this message translates to:
  /// **'You have the latest version'**
  String get upToDate;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copied;

  /// No description provided for @sendReceiptWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'Send receipt on WhatsApp'**
  String get sendReceiptWhatsApp;

  /// No description provided for @noCustomerPhone.
  ///
  /// In en, this message translates to:
  /// **'No phone number for this customer'**
  String get noCustomerPhone;

  /// No description provided for @whatsAppNotInstalled.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp is not installed on this phone'**
  String get whatsAppNotInstalled;

  /// No description provided for @receiptWhatsAppText.
  ///
  /// In en, this message translates to:
  /// **'{factory}: receipt {invoice}. Total {total}, due {due}.'**
  String receiptWhatsAppText(
    String factory,
    String invoice,
    String total,
    String due,
  );

  /// No description provided for @gstNumberOptional.
  ///
  /// In en, this message translates to:
  /// **'GST number (optional)'**
  String get gstNumberOptional;

  /// No description provided for @gstNumberHint.
  ///
  /// In en, this message translates to:
  /// **'Printed on receipts, e.g. 19ABCDE1234F1Z5'**
  String get gstNumberHint;

  /// No description provided for @gstNumberRule.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid 15-character GSTIN, e.g. 19ABCDE1234F1Z5'**
  String get gstNumberRule;

  /// No description provided for @gstinLabel.
  ///
  /// In en, this message translates to:
  /// **'GSTIN'**
  String get gstinLabel;

  /// No description provided for @salesWithTax.
  ///
  /// In en, this message translates to:
  /// **'Sales (with tax)'**
  String get salesWithTax;

  /// No description provided for @presetLast7Days.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get presetLast7Days;

  /// No description provided for @presetLast3Months.
  ///
  /// In en, this message translates to:
  /// **'Last 3 months'**
  String get presetLast3Months;

  /// No description provided for @productSales.
  ///
  /// In en, this message translates to:
  /// **'Product sales'**
  String get productSales;

  /// No description provided for @productPerformance.
  ///
  /// In en, this message translates to:
  /// **'Product performance'**
  String get productPerformance;

  /// No description provided for @productUnitsSold.
  ///
  /// In en, this message translates to:
  /// **'{count} sold'**
  String productUnitsSold(String count);

  /// No description provided for @productRevenueShare.
  ///
  /// In en, this message translates to:
  /// **'{pct} of product revenue'**
  String productRevenueShare(String pct);

  /// No description provided for @productQuantityShare.
  ///
  /// In en, this message translates to:
  /// **'{pct} of quantity sold'**
  String productQuantityShare(String pct);

  /// No description provided for @export.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get export;

  /// No description provided for @bookingDue.
  ///
  /// In en, this message translates to:
  /// **'Booking due'**
  String get bookingDue;

  /// No description provided for @bookingDueAmount.
  ///
  /// In en, this message translates to:
  /// **'Booking {amount}'**
  String bookingDueAmount(String amount);

  /// No description provided for @addDelivery.
  ///
  /// In en, this message translates to:
  /// **'Add delivery'**
  String get addDelivery;

  /// No description provided for @addDeliveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Delivery for {invoice}'**
  String addDeliveryTitle(String invoice);

  /// No description provided for @deliveriesCount.
  ///
  /// In en, this message translates to:
  /// **'Deliveries ({count})'**
  String deliveriesCount(int count);

  /// No description provided for @noDeliveriesYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing delivered yet'**
  String get noDeliveriesYet;

  /// No description provided for @deliveredRemaining.
  ///
  /// In en, this message translates to:
  /// **'Delivered {delivered} · To deliver {remaining} ({amount})'**
  String deliveredRemaining(String delivered, String remaining, String amount);

  /// No description provided for @deliveredValue.
  ///
  /// In en, this message translates to:
  /// **'Value delivered'**
  String get deliveredValue;

  /// No description provided for @toDeliverValue.
  ///
  /// In en, this message translates to:
  /// **'Value to deliver'**
  String get toDeliverValue;

  /// No description provided for @advanceLeft.
  ///
  /// In en, this message translates to:
  /// **'Advance left (not delivered yet)'**
  String get advanceLeft;

  /// No description provided for @dueOnDelivered.
  ///
  /// In en, this message translates to:
  /// **'Due for delivered goods'**
  String get dueOnDelivered;

  /// No description provided for @remainingQty.
  ///
  /// In en, this message translates to:
  /// **'To deliver: {remaining}'**
  String remainingQty(String remaining);

  /// No description provided for @deleteDeliveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete delivery?'**
  String get deleteDeliveryTitle;

  /// No description provided for @deleteDeliveryMessage.
  ///
  /// In en, this message translates to:
  /// **'The delivery of {date} will be removed and its quantities go back to the booking.'**
  String deleteDeliveryMessage(String date);

  /// No description provided for @closeBooking.
  ///
  /// In en, this message translates to:
  /// **'Close booking'**
  String get closeBooking;

  /// No description provided for @closeBookingTitle.
  ///
  /// In en, this message translates to:
  /// **'Close this booking?'**
  String get closeBookingTitle;

  /// No description provided for @closeBookingMessage.
  ///
  /// In en, this message translates to:
  /// **'The booking ends at what was delivered. Undelivered quantities are removed and the bill becomes smaller.'**
  String get closeBookingMessage;

  /// No description provided for @removeDeliveriesFirst.
  ///
  /// In en, this message translates to:
  /// **'This booking has deliveries. Delete them first, or close the booking at what was delivered.'**
  String get removeDeliveriesFirst;

  /// No description provided for @deliveryNoteOptional.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get deliveryNoteOptional;

  /// No description provided for @overDeliveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Deliver more than booked?'**
  String get overDeliveryTitle;

  /// No description provided for @overDeliveryLine.
  ///
  /// In en, this message translates to:
  /// **'{product}: {extra} extra × {price} = {amount}'**
  String overDeliveryLine(
    String product,
    String extra,
    String price,
    String amount,
  );

  /// No description provided for @overDeliveryTotal.
  ///
  /// In en, this message translates to:
  /// **'The bill goes up by {amount}.'**
  String overDeliveryTotal(String amount);

  /// No description provided for @overDeliveryTax.
  ///
  /// In en, this message translates to:
  /// **'Tax is added on top.'**
  String get overDeliveryTax;

  /// No description provided for @enterSomeQuantity.
  ///
  /// In en, this message translates to:
  /// **'Enter a quantity for at least one item'**
  String get enterSomeQuantity;

  /// No description provided for @deliverAllRemaining.
  ///
  /// In en, this message translates to:
  /// **'Deliver all remaining'**
  String get deliverAllRemaining;

  /// No description provided for @saveDelivery.
  ///
  /// In en, this message translates to:
  /// **'Save delivery'**
  String get saveDelivery;

  /// No description provided for @navPurchases.
  ///
  /// In en, this message translates to:
  /// **'Purchases'**
  String get navPurchases;

  /// No description provided for @navSuppliers.
  ///
  /// In en, this message translates to:
  /// **'Suppliers'**
  String get navSuppliers;

  /// No description provided for @navRawMaterials.
  ///
  /// In en, this message translates to:
  /// **'Raw materials'**
  String get navRawMaterials;

  /// No description provided for @supplier.
  ///
  /// In en, this message translates to:
  /// **'Supplier'**
  String get supplier;

  /// No description provided for @addSupplier.
  ///
  /// In en, this message translates to:
  /// **'Add supplier'**
  String get addSupplier;

  /// No description provided for @editSupplier.
  ///
  /// In en, this message translates to:
  /// **'Edit supplier'**
  String get editSupplier;

  /// No description provided for @supplierCreated.
  ///
  /// In en, this message translates to:
  /// **'Supplier added'**
  String get supplierCreated;

  /// No description provided for @supplierUpdated.
  ///
  /// In en, this message translates to:
  /// **'Supplier updated'**
  String get supplierUpdated;

  /// No description provided for @supplierDetails.
  ///
  /// In en, this message translates to:
  /// **'Supplier details'**
  String get supplierDetails;

  /// No description provided for @supplierNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Barua Fly Ash Suppliers'**
  String get supplierNameHint;

  /// No description provided for @supplierPhoneHint.
  ///
  /// In en, this message translates to:
  /// **'Each phone number can belong to one supplier only.'**
  String get supplierPhoneHint;

  /// No description provided for @openExistingSupplier.
  ///
  /// In en, this message translates to:
  /// **'Open that supplier'**
  String get openExistingSupplier;

  /// No description provided for @suppliersEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No suppliers yet'**
  String get suppliersEmptyTitle;

  /// No description provided for @suppliersEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Add the people you buy raw materials from.'**
  String get suppliersEmptyMessage;

  /// No description provided for @activateSupplierTitle.
  ///
  /// In en, this message translates to:
  /// **'Activate {name}?'**
  String activateSupplierTitle(String name);

  /// No description provided for @deactivateSupplierTitle.
  ///
  /// In en, this message translates to:
  /// **'Deactivate {name}?'**
  String deactivateSupplierTitle(String name);

  /// No description provided for @deleteSupplierTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String deleteSupplierTitle(String name);

  /// No description provided for @activateSupplierMessage.
  ///
  /// In en, this message translates to:
  /// **'They will show in the purchase form again.'**
  String get activateSupplierMessage;

  /// No description provided for @deactivateSupplierMessage.
  ///
  /// In en, this message translates to:
  /// **'Hidden from the purchase form. Old purchases keep them.'**
  String get deactivateSupplierMessage;

  /// No description provided for @deleteSupplierMessage.
  ///
  /// In en, this message translates to:
  /// **'Only possible if they have no purchases.'**
  String get deleteSupplierMessage;

  /// No description provided for @addRawMaterial.
  ///
  /// In en, this message translates to:
  /// **'Add raw material'**
  String get addRawMaterial;

  /// No description provided for @editRawMaterial.
  ///
  /// In en, this message translates to:
  /// **'Edit raw material'**
  String get editRawMaterial;

  /// No description provided for @rawMaterialCreated.
  ///
  /// In en, this message translates to:
  /// **'Raw material added'**
  String get rawMaterialCreated;

  /// No description provided for @rawMaterialUpdated.
  ///
  /// In en, this message translates to:
  /// **'Raw material updated'**
  String get rawMaterialUpdated;

  /// No description provided for @rawMaterialDetails.
  ///
  /// In en, this message translates to:
  /// **'Raw material details'**
  String get rawMaterialDetails;

  /// No description provided for @rawMaterialName.
  ///
  /// In en, this message translates to:
  /// **'Raw material name'**
  String get rawMaterialName;

  /// No description provided for @rawMaterialNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Fly Ash'**
  String get rawMaterialNameHint;

  /// No description provided for @rawMaterialsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No raw materials yet'**
  String get rawMaterialsEmptyTitle;

  /// No description provided for @rawMaterialsEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Add what you buy, such as fly ash, cement or stone dust.'**
  String get rawMaterialsEmptyMessage;

  /// No description provided for @inactiveRawMaterialHint.
  ///
  /// In en, this message translates to:
  /// **'Hidden from the purchase form. Old purchases keep it.'**
  String get inactiveRawMaterialHint;

  /// No description provided for @activateRawMaterialTitle.
  ///
  /// In en, this message translates to:
  /// **'Activate {name}?'**
  String activateRawMaterialTitle(String name);

  /// No description provided for @deactivateRawMaterialTitle.
  ///
  /// In en, this message translates to:
  /// **'Deactivate {name}?'**
  String deactivateRawMaterialTitle(String name);

  /// No description provided for @deleteRawMaterialTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String deleteRawMaterialTitle(String name);

  /// No description provided for @activateRawMaterialMessage.
  ///
  /// In en, this message translates to:
  /// **'It will show in the purchase form again.'**
  String get activateRawMaterialMessage;

  /// No description provided for @deactivateRawMaterialMessage.
  ///
  /// In en, this message translates to:
  /// **'Hidden from the purchase form. Old purchases keep it.'**
  String get deactivateRawMaterialMessage;

  /// No description provided for @deleteRawMaterialMessage.
  ///
  /// In en, this message translates to:
  /// **'Only possible if it was never used in a purchase.'**
  String get deleteRawMaterialMessage;

  /// No description provided for @searchRawMaterials.
  ///
  /// In en, this message translates to:
  /// **'Search raw materials'**
  String get searchRawMaterials;

  /// No description provided for @newPurchase.
  ///
  /// In en, this message translates to:
  /// **'New purchase'**
  String get newPurchase;

  /// No description provided for @editPurchase.
  ///
  /// In en, this message translates to:
  /// **'Edit purchase'**
  String get editPurchase;

  /// No description provided for @purchaseDetails.
  ///
  /// In en, this message translates to:
  /// **'Purchase details'**
  String get purchaseDetails;

  /// No description provided for @purchaseNo.
  ///
  /// In en, this message translates to:
  /// **'Purchase no.'**
  String get purchaseNo;

  /// No description provided for @purchasesCountLabel.
  ///
  /// In en, this message translates to:
  /// **'Purchases'**
  String get purchasesCountLabel;

  /// No description provided for @noPurchasesYet.
  ///
  /// In en, this message translates to:
  /// **'No purchases yet'**
  String get noPurchasesYet;

  /// No description provided for @noPurchasesYetMessage.
  ///
  /// In en, this message translates to:
  /// **'Record the raw materials you buy and what you owe suppliers.'**
  String get noPurchasesYetMessage;

  /// No description provided for @searchPurchases.
  ///
  /// In en, this message translates to:
  /// **'Purchase no., supplier or phone'**
  String get searchPurchases;

  /// No description provided for @filterPurchases.
  ///
  /// In en, this message translates to:
  /// **'Filter purchases'**
  String get filterPurchases;

  /// No description provided for @deletePurchaseTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {number}?'**
  String deletePurchaseTitle(String number);

  /// No description provided for @deletePurchaseMessage.
  ///
  /// In en, this message translates to:
  /// **'It will be removed from all lists and reports.'**
  String get deletePurchaseMessage;

  /// No description provided for @paymentUnpaid.
  ///
  /// In en, this message translates to:
  /// **'Not fully paid'**
  String get paymentUnpaid;

  /// No description provided for @deletePurchase.
  ///
  /// In en, this message translates to:
  /// **'Delete purchase'**
  String get deletePurchase;

  /// No description provided for @savePurchase.
  ///
  /// In en, this message translates to:
  /// **'Save purchase'**
  String get savePurchase;

  /// No description provided for @selectSupplier.
  ///
  /// In en, this message translates to:
  /// **'Select supplier'**
  String get selectSupplier;

  /// No description provided for @selectSupplierError.
  ///
  /// In en, this message translates to:
  /// **'Select a supplier or add a new one'**
  String get selectSupplierError;

  /// No description provided for @newSupplier.
  ///
  /// In en, this message translates to:
  /// **'New supplier'**
  String get newSupplier;

  /// No description provided for @searchSuppliers.
  ///
  /// In en, this message translates to:
  /// **'Search suppliers'**
  String get searchSuppliers;

  /// No description provided for @pickExistingSupplier.
  ///
  /// In en, this message translates to:
  /// **'Pick an existing supplier instead'**
  String get pickExistingSupplier;

  /// No description provided for @useThisSupplier.
  ///
  /// In en, this message translates to:
  /// **'Use this supplier'**
  String get useThisSupplier;

  /// No description provided for @selectRawMaterial.
  ///
  /// In en, this message translates to:
  /// **'Select raw material'**
  String get selectRawMaterial;

  /// No description provided for @selectRawMaterialError.
  ///
  /// In en, this message translates to:
  /// **'Select a raw material'**
  String get selectRawMaterialError;

  /// No description provided for @purchaseDate.
  ///
  /// In en, this message translates to:
  /// **'Purchase date'**
  String get purchaseDate;

  /// No description provided for @paymentMade.
  ///
  /// In en, this message translates to:
  /// **'Payment made now'**
  String get paymentMade;

  /// No description provided for @purchaseNotesHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Bill no. 245'**
  String get purchaseNotesHint;

  /// No description provided for @discardPurchaseTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard this purchase?'**
  String get discardPurchaseTitle;

  /// No description provided for @noPurchasePaymentsYet.
  ///
  /// In en, this message translates to:
  /// **'No payment made yet'**
  String get noPurchasePaymentsYet;

  /// No description provided for @monthPurchases.
  ///
  /// In en, this message translates to:
  /// **'Month purchases'**
  String get monthPurchases;

  /// No description provided for @supplierDue.
  ///
  /// In en, this message translates to:
  /// **'Supplier due'**
  String get supplierDue;

  /// No description provided for @purchasesColumn.
  ///
  /// In en, this message translates to:
  /// **'Purchases'**
  String get purchasesColumn;

  /// No description provided for @supplierColumn.
  ///
  /// In en, this message translates to:
  /// **'Supplier'**
  String get supplierColumn;

  /// No description provided for @reportSupplierDues.
  ///
  /// In en, this message translates to:
  /// **'Supplier dues'**
  String get reportSupplierDues;

  /// No description provided for @reportSupplierDuesHint.
  ///
  /// In en, this message translates to:
  /// **'Suppliers you still have to pay'**
  String get reportSupplierDuesHint;

  /// No description provided for @suppliersWithDue.
  ///
  /// In en, this message translates to:
  /// **'Suppliers with dues'**
  String get suppliersWithDue;

  /// No description provided for @purchasePrefix.
  ///
  /// In en, this message translates to:
  /// **'Purchase prefix'**
  String get purchasePrefix;

  /// No description provided for @purchasePrefixHint.
  ///
  /// In en, this message translates to:
  /// **'Used for new purchase numbers, e.g. PUR-0001'**
  String get purchasePrefixHint;

  /// No description provided for @ordered.
  ///
  /// In en, this message translates to:
  /// **'Ordered'**
  String get ordered;

  /// No description provided for @delivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get delivered;

  /// No description provided for @remaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get remaining;

  /// No description provided for @percentDelivered.
  ///
  /// In en, this message translates to:
  /// **'{percent}% delivered'**
  String percentDelivered(String percent);

  /// No description provided for @pendingAmount.
  ///
  /// In en, this message translates to:
  /// **'{amount} pending'**
  String pendingAmount(String amount);

  /// No description provided for @overallDeliveryProgress.
  ///
  /// In en, this message translates to:
  /// **'Delivery progress'**
  String get overallDeliveryProgress;

  /// No description provided for @fullyDelivered.
  ///
  /// In en, this message translates to:
  /// **'Fully delivered'**
  String get fullyDelivered;

  /// No description provided for @product.
  ///
  /// In en, this message translates to:
  /// **'Product'**
  String get product;

  /// No description provided for @actions.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get actions;

  /// No description provided for @reportLoss.
  ///
  /// In en, this message translates to:
  /// **'Loss'**
  String get reportLoss;

  /// No description provided for @reportBreakEven.
  ///
  /// In en, this message translates to:
  /// **'Break-even'**
  String get reportBreakEven;

  /// No description provided for @netProfitFormula.
  ///
  /// In en, this message translates to:
  /// **'Sales (with tax) − Purchases − Expenses'**
  String get netProfitFormula;

  /// No description provided for @reportComparison.
  ///
  /// In en, this message translates to:
  /// **'Sales vs costs'**
  String get reportComparison;

  /// No description provided for @revenue.
  ///
  /// In en, this message translates to:
  /// **'Revenue'**
  String get revenue;

  /// No description provided for @reportShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get reportShare;

  /// No description provided for @reportOthers.
  ///
  /// In en, this message translates to:
  /// **'Others'**
  String get reportOthers;

  /// No description provided for @mixedUnitsNote.
  ///
  /// In en, this message translates to:
  /// **'Products use different units, so these shares compare raw quantities only.'**
  String get mixedUnitsNote;

  /// No description provided for @monthlyTrend.
  ///
  /// In en, this message translates to:
  /// **'Monthly trend'**
  String get monthlyTrend;

  /// No description provided for @reportMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get reportMonth;

  /// No description provided for @reportPeriod.
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get reportPeriod;

  /// No description provided for @reportUpdating.
  ///
  /// In en, this message translates to:
  /// **'Updating…'**
  String get reportUpdating;

  /// No description provided for @invalidDateRange.
  ///
  /// In en, this message translates to:
  /// **'Pick a start date on or before the end date, not after today.'**
  String get invalidDateRange;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['bn', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'bn':
      return AppLocalizationsBn();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
