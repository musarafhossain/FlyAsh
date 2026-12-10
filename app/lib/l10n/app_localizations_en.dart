// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTagline => 'Brick factory management';

  @override
  String get navHome => 'Home';

  @override
  String get navSales => 'Sales';

  @override
  String get navAttendance => 'Attendance';

  @override
  String get navExpenses => 'Expenses';

  @override
  String get navCustomers => 'Customers';

  @override
  String get navProducts => 'Products';

  @override
  String get navLabours => 'Labours';

  @override
  String get navReports => 'Reports';

  @override
  String get navUsers => 'Users';

  @override
  String get navSettings => 'Settings';

  @override
  String get menu => 'Menu';

  @override
  String get collapseMenu => 'Collapse menu';

  @override
  String get expandMenu => 'Expand menu';

  @override
  String get serverUnreachable => 'Cannot reach the server';

  @override
  String get retry => 'Retry';

  @override
  String get cancel => 'Cancel';

  @override
  String placeholderStep(String step) {
    return 'This screen is built in step $step.';
  }

  @override
  String get language => 'Language';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageBengali => 'বাংলা';

  @override
  String get networkError => 'No internet connection';

  @override
  String get networkTimeout =>
      'The server is taking too long. Please try again';

  @override
  String get signIn => 'Sign in';

  @override
  String get welcomeBack => 'Welcome back';

  @override
  String get loginField => 'Phone or email';

  @override
  String get passwordField => 'Password';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get fieldRequired => 'This field is required';

  @override
  String get sessionEnded => 'Your session ended. Please sign in again';

  @override
  String get forgotTitle => 'Forgot password';

  @override
  String get forgotHint =>
      'Enter the email linked to your account. We will send a 6-digit OTP.';

  @override
  String get emailField => 'Email';

  @override
  String get invalidEmail => 'Enter a valid email';

  @override
  String get sendOtp => 'Send OTP';

  @override
  String get noEmailHint =>
      'No email? Ask another user to reset your password.';

  @override
  String get verifyTitle => 'Verify OTP';

  @override
  String get otpSentHint =>
      'We sent a 6-digit OTP to this email. Enter it below.';

  @override
  String get otpLabel => '6-digit OTP';

  @override
  String get verify => 'Verify';

  @override
  String get changeEmail => 'Change';

  @override
  String resendIn(String seconds) {
    return 'Resend OTP in ${seconds}s';
  }

  @override
  String get resendOtp => 'Resend OTP';

  @override
  String get resetTitle => 'Set new password';

  @override
  String get newPassword => 'New password';

  @override
  String get confirmPassword => 'Confirm password';

  @override
  String get passwordRule => 'At least 6 characters';

  @override
  String get passwordsDontMatch => 'Passwords do not match';

  @override
  String get resetPassword => 'Reset password';

  @override
  String get cancelResetTitle => 'Cancel password reset?';

  @override
  String get cancelResetMessage => 'You will need a new OTP to start again.';

  @override
  String get keepGoing => 'Continue';

  @override
  String get leave => 'Leave';

  @override
  String get startAgain => 'Start again';

  @override
  String get logout => 'Log out';

  @override
  String get logoutConfirmTitle => 'Log out?';

  @override
  String get logoutConfirmMessage =>
      'You will need to sign in again on this device.';

  @override
  String get loading => 'Loading…';

  @override
  String get save => 'Save';

  @override
  String get edit => 'Edit';

  @override
  String get clear => 'Clear';

  @override
  String get status => 'Status';

  @override
  String get active => 'Active';

  @override
  String get inactive => 'Inactive';

  @override
  String get never => 'Never';

  @override
  String get noResults => 'No results found';

  @override
  String showingCount(String shown, String total) {
    return 'Showing $shown of $total';
  }

  @override
  String get nameField => 'Name';

  @override
  String get phoneField => 'Phone';

  @override
  String get emailOptional => 'Email (optional)';

  @override
  String get addressField => 'Address';

  @override
  String get invalidPhone => 'Enter a 10-digit mobile number starting with 6–9';

  @override
  String get passwordTooLong => 'At most 64 characters';

  @override
  String get searchNamePhone => 'Search by name or phone';

  @override
  String get addUser => 'Add user';

  @override
  String get editUser => 'Edit user';

  @override
  String get userDetails => 'User details';

  @override
  String get usersEmptyTitle => 'Only you so far';

  @override
  String get usersEmptyMessage =>
      'Add the people who will use FlyAsh with you. Everyone has the same access.';

  @override
  String lastLogin(String time) {
    return 'Last login: $time';
  }

  @override
  String get lastLoginColumn => 'Last login';

  @override
  String get userCreated => 'User added';

  @override
  String get userUpdated => 'User updated';

  @override
  String get emailForgotHint => 'Needed for Forgot password';

  @override
  String get noEmailHintUser =>
      'Without an email this user cannot use Forgot password. You can reset their password here.';

  @override
  String resetPasswordFor(String name) {
    return 'Reset password for $name';
  }

  @override
  String get resetUserPasswordHint =>
      'Set a new password. They will be logged out on all devices.';

  @override
  String get activate => 'Activate';

  @override
  String get deactivate => 'Deactivate';

  @override
  String activateUserTitle(String name) {
    return 'Activate $name?';
  }

  @override
  String deactivateUserTitle(String name) {
    return 'Deactivate $name?';
  }

  @override
  String get activateUserMessage => 'They will be able to log in again.';

  @override
  String get deactivateUserMessage =>
      'They will be logged out everywhere and cannot log in until activated again.';

  @override
  String get myProfile => 'My profile';

  @override
  String get viewProfile => 'View profile';

  @override
  String get editProfile => 'Edit profile';

  @override
  String get profileUpdated => 'Profile updated';

  @override
  String get emailForgotHintSelf =>
      'Add an email so you can reset a forgotten password yourself';

  @override
  String get noEmailHintSelf =>
      'Add an email to be able to use Forgot password.';

  @override
  String get changePassword => 'Change password';

  @override
  String get changePasswordHint =>
      'Other devices will be logged out. This device stays logged in.';

  @override
  String get currentPassword => 'Current password';

  @override
  String get settingsAccount => 'Account';

  @override
  String get settingsFactory => 'Factory';

  @override
  String get settingsApp => 'App';

  @override
  String get factoryProfile => 'Factory profile';

  @override
  String get factoryName => 'Factory name';

  @override
  String get ownerName => 'Owner name';

  @override
  String get invoicePrefix => 'Invoice prefix';

  @override
  String get invoicePrefixHint => 'Used for new sale numbers, e.g. INV-0001';

  @override
  String get invoicePrefixRule => '1–10 characters: A–Z, 0–9 and -';

  @override
  String get appearance => 'Appearance';

  @override
  String get themeMode => 'Theme mode';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get accentColor => 'Accent color';

  @override
  String get accentBlue => 'Blue';

  @override
  String get accentBrick => 'Brick';

  @override
  String get accentEmerald => 'Emerald';

  @override
  String get accentViolet => 'Violet';

  @override
  String get accentSlate => 'Slate';

  @override
  String get fontSize => 'Font size';

  @override
  String get fontSmall => 'Small';

  @override
  String get fontDefault => 'Default';

  @override
  String get fontLarge => 'Large';

  @override
  String get fontExtraLarge => 'Extra large';

  @override
  String get preview => 'Preview';

  @override
  String get previewHeroLabel => 'Today\'s sales';

  @override
  String get previewHeroCaption => '6 sales today';

  @override
  String get previewPaid => 'Paid';

  @override
  String get previewPartial => 'Partial';

  @override
  String get previewDue => 'Due';

  @override
  String get previewButton => 'New sale';

  @override
  String get resetToDefault => 'Reset to default';

  @override
  String get languageHint => 'App text and server messages';

  @override
  String get aboutApp => 'About';

  @override
  String get version => 'Version';

  @override
  String get buildNumber => 'Build';

  @override
  String get server => 'Server';

  @override
  String get navGroupDaily => 'Daily work';

  @override
  String get navGroupBusiness => 'Business';

  @override
  String get navGroupAdmin => 'Admin';

  @override
  String get account => 'Account';

  @override
  String get moreAppearanceSettings => 'More appearance settings';

  @override
  String get filterAll => 'All';

  @override
  String get delete => 'Delete';

  @override
  String get notesOptional => 'Notes (optional)';

  @override
  String get invalidAmount => 'Enter an amount, e.g. 4.50';

  @override
  String get addProduct => 'Add product';

  @override
  String get editProduct => 'Edit product';

  @override
  String get searchProducts => 'Search products';

  @override
  String get productsEmptyTitle => 'No products yet';

  @override
  String get productsEmptyMessage =>
      'Add the bricks you sell with their cost and price. Sales use these prices.';

  @override
  String get productName => 'Product name';

  @override
  String get productNameHint => 'e.g. Fly Ash Brick 9×4×3';

  @override
  String get defaultPrice => 'Price';

  @override
  String get productCreated => 'Product added';

  @override
  String get productUpdated => 'Product updated';

  @override
  String get inactiveProductHint =>
      'Hidden from the sale form. Old sales keep it.';

  @override
  String activateProductTitle(String name) {
    return 'Activate $name?';
  }

  @override
  String deactivateProductTitle(String name) {
    return 'Deactivate $name?';
  }

  @override
  String get activateProductMessage => 'It will show in the sale form again.';

  @override
  String get deactivateProductMessage =>
      'It will be hidden from the sale form. Old sales are not changed.';

  @override
  String deleteProductTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get deleteProductMessage =>
      'Only possible if it was never used in a sale.';

  @override
  String get moreActions => 'More actions';

  @override
  String get couldNotOpen => 'Could not open it on this device';

  @override
  String get addressOptional => 'Address (optional)';

  @override
  String get call => 'Call';

  @override
  String get whatsApp => 'WhatsApp';

  @override
  String get date => 'Date';

  @override
  String get type => 'Type';

  @override
  String get total => 'Total';

  @override
  String get paid => 'Paid';

  @override
  String get due => 'Due';

  @override
  String get noDue => 'No due';

  @override
  String get sales => 'Sales';

  @override
  String get invoiceNo => 'Invoice';

  @override
  String get paymentPaid => 'Paid';

  @override
  String get paymentPartial => 'Partial';

  @override
  String get paymentDue => 'Due';

  @override
  String get saleBooked => 'Booked';

  @override
  String get saleDelivered => 'Delivered';

  @override
  String get saleCancelled => 'Cancelled';

  @override
  String get saleTypeInstant => 'Instant';

  @override
  String get saleTypeBooking => 'Booking';

  @override
  String get addCustomer => 'Add customer';

  @override
  String get editCustomer => 'Edit customer';

  @override
  String get customerDetails => 'Customer';

  @override
  String get filterHasDue => 'Has due';

  @override
  String get customersEmptyTitle => 'No customers yet';

  @override
  String get customersEmptyMessage =>
      'Add the people and shops who buy from you. Their dues show here.';

  @override
  String get customerNameHint => 'e.g. Rahim Traders';

  @override
  String get customerPhoneHint =>
      'Each phone number can belong to one customer only.';

  @override
  String get openExistingCustomer => 'Open that customer';

  @override
  String get customerCreated => 'Customer added';

  @override
  String get customerUpdated => 'Customer updated';

  @override
  String get purchases => 'Purchases';

  @override
  String get noSalesYet => 'No sales yet';

  @override
  String get noSalesYetMessage => 'Sales to this customer will show here.';

  @override
  String activateCustomerTitle(String name) {
    return 'Activate $name?';
  }

  @override
  String deactivateCustomerTitle(String name) {
    return 'Deactivate $name?';
  }

  @override
  String get activateCustomerMessage =>
      'They can be chosen in new sales again.';

  @override
  String get deactivateCustomerMessage =>
      'They will not be offered in new sales. Old sales and dues stay.';

  @override
  String deleteCustomerTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get deleteCustomerMessage => 'Only possible if they have no sales.';

  @override
  String get reset => 'Reset';

  @override
  String get apply => 'Apply';

  @override
  String get saleDetails => 'Sale';

  @override
  String get searchSales => 'Invoice no., customer or phone';

  @override
  String get filterSales => 'Filter sales';

  @override
  String get salesEmptyMessage => 'Sales you make will show here.';

  @override
  String get anyDate => 'Any date';

  @override
  String get presetToday => 'Today';

  @override
  String get presetYesterday => 'Yesterday';

  @override
  String get presetThisWeek => 'This week';

  @override
  String get presetThisMonth => 'This month';

  @override
  String get presetLastMonth => 'Last month';

  @override
  String get presetCustom => 'Custom…';

  @override
  String get saleDate => 'Sale date';

  @override
  String get deliveredOn => 'Delivered on';

  @override
  String createdBy(String name) {
    return 'Entered by $name';
  }

  @override
  String itemsCount(String count) {
    return 'Items ($count)';
  }

  @override
  String paymentsCount(String count) {
    return 'Payments ($count)';
  }

  @override
  String get noPaymentsYet => 'No payment received yet';

  @override
  String get amountSummary => 'Amount';

  @override
  String get subtotal => 'Subtotal';

  @override
  String get transport => 'Transport';

  @override
  String get discount => 'Discount';

  @override
  String get profit => 'Profit';

  @override
  String get methodCash => 'Cash';

  @override
  String get methodUpi => 'UPI';

  @override
  String get methodBank => 'Bank';

  @override
  String get methodCheque => 'Cheque';

  @override
  String get methodOther => 'Other';

  @override
  String get ok => 'OK';

  @override
  String get discard => 'Discard';

  @override
  String get keepEditing => 'Keep editing';

  @override
  String get amount => 'Amount';

  @override
  String get amountOptional => 'Amount (optional)';

  @override
  String dueAmount(String amount) {
    return 'Due $amount';
  }

  @override
  String get invalidQuantity => 'Enter a quantity more than 0';

  @override
  String get newSale => 'New sale';

  @override
  String get newBooking => 'New booking';

  @override
  String get editSale => 'Edit sale';

  @override
  String get saveSale => 'Save sale';

  @override
  String get instantHint => 'Goods leave the factory today.';

  @override
  String get bookingHint =>
      'Order now, deliver on a later date. You can take an advance.';

  @override
  String get selectCustomer => 'Select customer';

  @override
  String get selectCustomerError => 'Select a customer or add a new one';

  @override
  String get newCustomer => 'New customer';

  @override
  String get pickExistingCustomer => 'Pick an existing customer instead';

  @override
  String get useThisCustomer => 'Use this customer';

  @override
  String get selectProduct => 'Select product';

  @override
  String get selectProductError => 'Select a product';

  @override
  String get addItem => 'Add item';

  @override
  String get removeItem => 'Remove item';

  @override
  String get quantity => 'Quantity';

  @override
  String get unitPriceLabel => 'Price';

  @override
  String get lineTotal => 'Line total';

  @override
  String get discountTooHigh => 'Cannot be more than subtotal + transport';

  @override
  String get alreadyPaid => 'Already paid';

  @override
  String get paymentReceived => 'Payment received now';

  @override
  String get advanceReceived => 'Advance received';

  @override
  String get paymentNoteOptional => 'Payment note (optional)';

  @override
  String cannotExceedTotal(String amount) {
    return 'Cannot be more than total $amount';
  }

  @override
  String get saleNotesHint => 'e.g. Deliver before noon';

  @override
  String get discardSaleTitle => 'Discard this sale?';

  @override
  String get discardChangesTitle => 'Discard your changes?';

  @override
  String get discardSaleMessage => 'What you entered will be lost.';

  @override
  String get addPayment => 'Add payment';

  @override
  String get paymentDate => 'Payment date';

  @override
  String cannotExceedDue(String amount) {
    return 'Cannot be more than the due $amount';
  }

  @override
  String get paymentActions => 'Payment actions';

  @override
  String get deletePayment => 'Delete payment';

  @override
  String deletePaymentTitle(String amount) {
    return 'Delete payment of $amount?';
  }

  @override
  String get deletePaymentMessage => 'The due amount goes up again.';

  @override
  String get markDelivered => 'Mark delivered';

  @override
  String markDeliveredTitle(String invoice) {
    return 'Deliver $invoice';
  }

  @override
  String get cancelBooking => 'Cancel booking';

  @override
  String get keepBooking => 'Keep booking';

  @override
  String cancelBookingTitle(String invoice) {
    return 'Cancel $invoice?';
  }

  @override
  String get cancelBookingMessage =>
      'The booking stays in the list as Cancelled and is left out of totals.';

  @override
  String get removePaymentsFirst =>
      'This booking has payments. Delete them first (refund the money), then cancel.';

  @override
  String get deleteSale => 'Delete sale';

  @override
  String deleteSaleTitle(String invoice) {
    return 'Delete $invoice?';
  }

  @override
  String get deleteSaleMessage =>
      'It will be removed from all lists and reports.';

  @override
  String get previous => 'Previous';

  @override
  String get next => 'Next';

  @override
  String pageRange(String from, String to, String total) {
    return '$from–$to of $total';
  }

  @override
  String get today => 'Today';

  @override
  String get phoneOptional => 'Phone (optional)';

  @override
  String get addLabour => 'Add labour';

  @override
  String get editLabour => 'Edit labour';

  @override
  String get labourDetails => 'Labour';

  @override
  String get laboursEmptyTitle => 'No labours yet';

  @override
  String get laboursEmptyMessage => 'Add the people who work at the factory.';

  @override
  String get labourCreated => 'Labour added';

  @override
  String get labourUpdated => 'Labour updated';

  @override
  String get joiningDate => 'Joining date';

  @override
  String get leavingDate => 'Leaving date';

  @override
  String get joined => 'Joined';

  @override
  String get attendanceThisMonth => 'Attendance';

  @override
  String activateLabourTitle(String name) {
    return 'Activate $name?';
  }

  @override
  String get activateLabourMessage =>
      'They will show on the attendance sheet again.';

  @override
  String deactivateLabourTitle(String name) {
    return '$name left?';
  }

  @override
  String get deactivateLabourMessage =>
      'Choose the last working day. After it they are not on the attendance sheet. Their attendance stays.';

  @override
  String get wkMon => 'Mon';

  @override
  String get wkTue => 'Tue';

  @override
  String get wkWed => 'Wed';

  @override
  String get wkThu => 'Thu';

  @override
  String get wkFri => 'Fri';

  @override
  String get wkSat => 'Sat';

  @override
  String get wkSun => 'Sun';

  @override
  String get attPresent => 'Present';

  @override
  String get attAbsent => 'Absent';

  @override
  String todayWithDate(String date) {
    return 'Today, $date';
  }

  @override
  String yesterdayWithDate(String date) {
    return 'Yesterday, $date';
  }

  @override
  String get noLaboursOnDate => 'No labours on this date';

  @override
  String get noLaboursOnDateMessage =>
      'Only labours who had joined and not left on this date are listed.';

  @override
  String get days => 'Days';

  @override
  String get earned => 'Earned';

  @override
  String get balance => 'Balance';

  @override
  String earnedAmount(String amount) {
    return 'earned $amount';
  }

  @override
  String earnedInMonth(String month) {
    return 'Earned in $month';
  }

  @override
  String get searchLabour => 'Search labour';

  @override
  String get note => 'Note';

  @override
  String get category => 'Category';

  @override
  String get icon => 'Icon';

  @override
  String get enteredByColumn => 'Entered by';

  @override
  String get addExpense => 'Add expense';

  @override
  String get editExpense => 'Edit expense';

  @override
  String spentIn(String period) {
    return 'Spent: $period';
  }

  @override
  String get allCategories => 'All';

  @override
  String get searchNote => 'Search notes';

  @override
  String get noExpenses => 'No expenses in this period';

  @override
  String get noExpensesMessage =>
      'Record tiffin, repairs, diesel, electricity and other costs here.';

  @override
  String get expenseNoteHint => 'e.g. Tiffin for 15 labours';

  @override
  String get deleteExpenseTitle => 'Delete this expense?';

  @override
  String get deleteExpenseMessage =>
      'It is removed from the totals and reports.';

  @override
  String get totalDue => 'Total due';

  @override
  String get deliveriesToday => 'Deliveries today';

  @override
  String get presentToday => 'Present today';

  @override
  String get monthExpenses => 'Month expenses';

  @override
  String get quickActions => 'Quick actions';

  @override
  String get recentSales => 'Recent sales';

  @override
  String get viewAll => 'View all';

  @override
  String get todaysSales => 'Today\'s sales';

  @override
  String get selectDate => 'Select date';

  @override
  String attendanceCount(String present, String absent) {
    return '$present present · $absent absent';
  }

  @override
  String get view => 'View';

  @override
  String get filterExpenses => 'Filter expenses';

  @override
  String get categoryHint => 'Type or pick one, e.g. Labour Tiffin';

  @override
  String get taxPercentField => 'Tax (%)';

  @override
  String taxLine(String percent) {
    return 'Tax ($percent%)';
  }

  @override
  String get invalidTaxPercent => 'Enter 0 to 100, e.g. 5 or 12.5';

  @override
  String salesCountCaption(String count) {
    return '$count sales';
  }

  @override
  String get productDetails => 'Product details';

  @override
  String get keepThis => 'Keep this';

  @override
  String get yesDelete => 'Yes, delete';

  @override
  String get salesCountLabel => 'Sales';

  @override
  String get removeTax => 'Remove tax';

  @override
  String get reportSales => 'Sales';

  @override
  String get reportSalesHint => 'Sales and amount, by product and day';

  @override
  String get reportDues => 'Dues';

  @override
  String get reportDuesHint => 'Customers who owe money';

  @override
  String get reportExpenses => 'Expenses';

  @override
  String get reportExpensesHint => 'Spending by category';

  @override
  String get reportNetProfit => 'Net profit';

  @override
  String get reportNetProfitHint => 'Sales − purchases − expenses';

  @override
  String get reportCollections => 'Collections';

  @override
  String get reportCollectionsHint => 'Money received, by method and day';

  @override
  String get presetThisYear => 'This year';

  @override
  String get exportPdf => 'Export PDF';

  @override
  String get exportExcel => 'Export Excel';

  @override
  String get exportFailed => 'Could not export the report';

  @override
  String get salesCountLabelShort => 'Number of sales';

  @override
  String get salesAmount => 'Sales amount';

  @override
  String get byProduct => 'By product';

  @override
  String get byDay => 'By day';

  @override
  String get topCategory => 'Top category';

  @override
  String get byCategory => 'By category';

  @override
  String get byMethod => 'By method';

  @override
  String get byMonth => 'By month';

  @override
  String get productColumn => 'Product';

  @override
  String get quantityColumn => 'Quantity';

  @override
  String get amountColumn => 'Amount';

  @override
  String get dateColumn => 'Date';

  @override
  String get categoryColumn => 'Category';

  @override
  String get shareColumn => 'Share';

  @override
  String get methodColumn => 'Method';

  @override
  String get monthColumn => 'Month';

  @override
  String get customerColumn => 'Customer';

  @override
  String get oldestDueColumn => 'Oldest due';

  @override
  String get salesColumn => 'Sales';

  @override
  String get labourColumn => 'Labour';

  @override
  String get daysColumn => 'Days';

  @override
  String get totalDueLabel => 'Total due';

  @override
  String get customersWithDue => 'Customers with dues';

  @override
  String get salesNoTax => 'Sales (without tax)';

  @override
  String get netProfit => 'Net profit';

  @override
  String get received => 'Received';

  @override
  String get noReportData => 'Nothing in this period';

  @override
  String get profitMargin => 'Profit margin';

  @override
  String piecesCount(String count) {
    return '$count pcs';
  }

  @override
  String generatedOn(String date) {
    return 'Generated on $date';
  }

  @override
  String get receipt => 'Receipt';

  @override
  String get billTo => 'Bill to';

  @override
  String get deliveredOnLabel => 'Delivered on';

  @override
  String get rateColumn => 'Rate';

  @override
  String get paymentsTitle => 'Payments';

  @override
  String get receiptThanks => 'Thank you for your business';

  @override
  String get shareReceipt => 'Share receipt';

  @override
  String get printReceipt => 'Print receipt';

  @override
  String get receiptFailed => 'Could not make the receipt';

  @override
  String get updateAvailableTitle => 'Update available';

  @override
  String updateVersion(String version) {
    return 'Version $version';
  }

  @override
  String get updateLater => 'Later';

  @override
  String get updateNow => 'Update now';

  @override
  String get updateReload => 'Reload';

  @override
  String get updateRequiredTitle => 'Update required';

  @override
  String get updateRequiredMessage =>
      'This version of FlyAsh is no longer supported. Update to keep using the app.';

  @override
  String get updateButton => 'Update';

  @override
  String updateDownloading(String percent) {
    return 'Downloading… $percent%';
  }

  @override
  String get updateDownloadingNoSize => 'Downloading…';

  @override
  String get updateInstallHint =>
      'The first time, Android asks to allow installs from FlyAsh: allow it, come back and tap Update again.';

  @override
  String get updateFailed =>
      'Download failed. Check the internet and try again.';

  @override
  String get checkForUpdates => 'Check for updates';

  @override
  String get upToDate => 'You have the latest version';

  @override
  String get copy => 'Copy';

  @override
  String get copied => 'Copied';

  @override
  String get sendReceiptWhatsApp => 'Send receipt on WhatsApp';

  @override
  String get noCustomerPhone => 'No phone number for this customer';

  @override
  String get whatsAppNotInstalled => 'WhatsApp is not installed on this phone';

  @override
  String receiptWhatsAppText(
    String factory,
    String invoice,
    String total,
    String due,
  ) {
    return '$factory: receipt $invoice. Total $total, due $due.';
  }

  @override
  String get gstNumberOptional => 'GST number (optional)';

  @override
  String get gstNumberHint => 'Printed on receipts, e.g. 19ABCDE1234F1Z5';

  @override
  String get gstNumberRule =>
      'Enter a valid 15-character GSTIN, e.g. 19ABCDE1234F1Z5';

  @override
  String get gstinLabel => 'GSTIN';

  @override
  String get salesWithTax => 'Sales (with tax)';

  @override
  String get presetLast7Days => 'Last 7 days';

  @override
  String get presetLast3Months => 'Last 3 months';

  @override
  String get productSales => 'Product sales';

  @override
  String get productPerformance => 'Product performance';

  @override
  String productUnitsSold(String count) {
    return '$count sold';
  }

  @override
  String productRevenueShare(String pct) {
    return '$pct of product revenue';
  }

  @override
  String productQuantityShare(String pct) {
    return '$pct of quantity sold';
  }

  @override
  String get export => 'Export';

  @override
  String get bookingDue => 'Booking due';

  @override
  String bookingDueAmount(String amount) {
    return 'Booking $amount';
  }

  @override
  String get addDelivery => 'Add delivery';

  @override
  String addDeliveryTitle(String invoice) {
    return 'Delivery for $invoice';
  }

  @override
  String deliveriesCount(int count) {
    return 'Deliveries ($count)';
  }

  @override
  String get noDeliveriesYet => 'Nothing delivered yet';

  @override
  String deliveredRemaining(String delivered, String remaining, String amount) {
    return 'Delivered $delivered · To deliver $remaining ($amount)';
  }

  @override
  String get deliveredValue => 'Value delivered';

  @override
  String get toDeliverValue => 'Value to deliver';

  @override
  String get advanceLeft => 'Advance left (not delivered yet)';

  @override
  String get dueOnDelivered => 'Due for delivered goods';

  @override
  String remainingQty(String remaining) {
    return 'To deliver: $remaining';
  }

  @override
  String get deleteDeliveryTitle => 'Delete delivery?';

  @override
  String deleteDeliveryMessage(String date) {
    return 'The delivery of $date will be removed and its quantities go back to the booking.';
  }

  @override
  String get closeBooking => 'Close booking';

  @override
  String get closeBookingTitle => 'Close this booking?';

  @override
  String get closeBookingMessage =>
      'The booking ends at what was delivered. Undelivered quantities are removed and the bill becomes smaller.';

  @override
  String get removeDeliveriesFirst =>
      'This booking has deliveries. Delete them first, or close the booking at what was delivered.';

  @override
  String get deliveryNoteOptional => 'Note (optional)';

  @override
  String get overDeliveryTitle => 'Deliver more than booked?';

  @override
  String overDeliveryLine(
    String product,
    String extra,
    String price,
    String amount,
  ) {
    return '$product: $extra extra × $price = $amount';
  }

  @override
  String overDeliveryTotal(String amount) {
    return 'The bill goes up by $amount.';
  }

  @override
  String get overDeliveryTax => 'Tax is added on top.';

  @override
  String get enterSomeQuantity => 'Enter a quantity for at least one item';

  @override
  String get deliverAllRemaining => 'Deliver all remaining';

  @override
  String get saveDelivery => 'Save delivery';

  @override
  String get navPurchases => 'Purchases';

  @override
  String get navSuppliers => 'Suppliers';

  @override
  String get navRawMaterials => 'Raw materials';

  @override
  String get supplier => 'Supplier';

  @override
  String get addSupplier => 'Add supplier';

  @override
  String get editSupplier => 'Edit supplier';

  @override
  String get supplierCreated => 'Supplier added';

  @override
  String get supplierUpdated => 'Supplier updated';

  @override
  String get supplierDetails => 'Supplier details';

  @override
  String get supplierNameHint => 'e.g. Barua Fly Ash Suppliers';

  @override
  String get supplierPhoneHint =>
      'Each phone number can belong to one supplier only.';

  @override
  String get openExistingSupplier => 'Open that supplier';

  @override
  String get suppliersEmptyTitle => 'No suppliers yet';

  @override
  String get suppliersEmptyMessage =>
      'Add the people you buy raw materials from.';

  @override
  String activateSupplierTitle(String name) {
    return 'Activate $name?';
  }

  @override
  String deactivateSupplierTitle(String name) {
    return 'Deactivate $name?';
  }

  @override
  String deleteSupplierTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get activateSupplierMessage =>
      'They will show in the purchase form again.';

  @override
  String get deactivateSupplierMessage =>
      'Hidden from the purchase form. Old purchases keep them.';

  @override
  String get deleteSupplierMessage =>
      'Only possible if they have no purchases.';

  @override
  String get addRawMaterial => 'Add raw material';

  @override
  String get editRawMaterial => 'Edit raw material';

  @override
  String get rawMaterialCreated => 'Raw material added';

  @override
  String get rawMaterialUpdated => 'Raw material updated';

  @override
  String get rawMaterialDetails => 'Raw material details';

  @override
  String get rawMaterialName => 'Raw material name';

  @override
  String get rawMaterialNameHint => 'e.g. Fly Ash';

  @override
  String get rawMaterialsEmptyTitle => 'No raw materials yet';

  @override
  String get rawMaterialsEmptyMessage =>
      'Add what you buy, such as fly ash, cement or stone dust.';

  @override
  String get inactiveRawMaterialHint =>
      'Hidden from the purchase form. Old purchases keep it.';

  @override
  String activateRawMaterialTitle(String name) {
    return 'Activate $name?';
  }

  @override
  String deactivateRawMaterialTitle(String name) {
    return 'Deactivate $name?';
  }

  @override
  String deleteRawMaterialTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get activateRawMaterialMessage =>
      'It will show in the purchase form again.';

  @override
  String get deactivateRawMaterialMessage =>
      'Hidden from the purchase form. Old purchases keep it.';

  @override
  String get deleteRawMaterialMessage =>
      'Only possible if it was never used in a purchase.';

  @override
  String get searchRawMaterials => 'Search raw materials';

  @override
  String get newPurchase => 'New purchase';

  @override
  String get editPurchase => 'Edit purchase';

  @override
  String get purchaseDetails => 'Purchase details';

  @override
  String get purchaseNo => 'Purchase no.';

  @override
  String get purchasesCountLabel => 'Purchases';

  @override
  String get noPurchasesYet => 'No purchases yet';

  @override
  String get noPurchasesYetMessage =>
      'Record the raw materials you buy and what you owe suppliers.';

  @override
  String get searchPurchases => 'Purchase no., supplier or phone';

  @override
  String get filterPurchases => 'Filter purchases';

  @override
  String deletePurchaseTitle(String number) {
    return 'Delete $number?';
  }

  @override
  String get deletePurchaseMessage =>
      'It will be removed from all lists and reports.';

  @override
  String get paymentUnpaid => 'Not fully paid';

  @override
  String get deletePurchase => 'Delete purchase';

  @override
  String get savePurchase => 'Save purchase';

  @override
  String get selectSupplier => 'Select supplier';

  @override
  String get selectSupplierError => 'Select a supplier or add a new one';

  @override
  String get newSupplier => 'New supplier';

  @override
  String get searchSuppliers => 'Search suppliers';

  @override
  String get pickExistingSupplier => 'Pick an existing supplier instead';

  @override
  String get useThisSupplier => 'Use this supplier';

  @override
  String get selectRawMaterial => 'Select raw material';

  @override
  String get selectRawMaterialError => 'Select a raw material';

  @override
  String get purchaseDate => 'Purchase date';

  @override
  String get paymentMade => 'Payment made now';

  @override
  String get purchaseNotesHint => 'e.g. Bill no. 245';

  @override
  String get discardPurchaseTitle => 'Discard this purchase?';

  @override
  String get noPurchasePaymentsYet => 'No payment made yet';

  @override
  String get monthPurchases => 'Month purchases';

  @override
  String get supplierDue => 'Supplier due';

  @override
  String get purchasesColumn => 'Purchases';

  @override
  String get supplierColumn => 'Supplier';

  @override
  String get reportSupplierDues => 'Supplier dues';

  @override
  String get reportSupplierDuesHint => 'Suppliers you still have to pay';

  @override
  String get suppliersWithDue => 'Suppliers with dues';

  @override
  String get purchasePrefix => 'Purchase prefix';

  @override
  String get purchasePrefixHint =>
      'Used for new purchase numbers, e.g. PUR-0001';

  @override
  String get ordered => 'Ordered';

  @override
  String get delivered => 'Delivered';

  @override
  String get remaining => 'Remaining';

  @override
  String percentDelivered(String percent) {
    return '$percent% delivered';
  }

  @override
  String pendingAmount(String amount) {
    return '$amount pending';
  }

  @override
  String get overallDeliveryProgress => 'Delivery progress';

  @override
  String get fullyDelivered => 'Fully delivered';

  @override
  String get product => 'Product';

  @override
  String get actions => 'Actions';

  @override
  String get reportLoss => 'Loss';

  @override
  String get reportBreakEven => 'Break-even';

  @override
  String get netProfitFormula => 'Sales (with tax) − Purchases − Expenses';

  @override
  String get reportComparison => 'Sales vs costs';

  @override
  String get revenue => 'Revenue';

  @override
  String get reportShare => 'Share';

  @override
  String get reportOthers => 'Others';

  @override
  String get mixedUnitsNote =>
      'Products use different units, so these shares compare raw quantities only.';

  @override
  String get monthlyTrend => 'Monthly trend';

  @override
  String get reportMonth => 'Month';

  @override
  String get reportPeriod => 'Period';

  @override
  String get reportUpdating => 'Updating…';

  @override
  String get invalidDateRange =>
      'Pick a start date on or before the end date, not after today.';
}
