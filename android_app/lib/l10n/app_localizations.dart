import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_gu.dart';
import 'app_localizations_hi.dart';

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

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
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
    Locale('en'),
    Locale('gu'),
    Locale('hi'),
  ];

  /// No description provided for @nav_dashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get nav_dashboard;

  /// No description provided for @nav_addPerson.
  ///
  /// In en, this message translates to:
  /// **'Add person'**
  String get nav_addPerson;

  /// No description provided for @nav_settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get nav_settings;

  /// No description provided for @nav_trash.
  ///
  /// In en, this message translates to:
  /// **'Trash'**
  String get nav_trash;

  /// No description provided for @nav_signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get nav_signOut;

  /// No description provided for @nav_brandSub.
  ///
  /// In en, this message translates to:
  /// **'Personal Khata'**
  String get nav_brandSub;

  /// No description provided for @nav_people.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get nav_people;

  /// No description provided for @home_youllGet.
  ///
  /// In en, this message translates to:
  /// **'You\'ll get'**
  String get home_youllGet;

  /// No description provided for @home_youllGive.
  ///
  /// In en, this message translates to:
  /// **'Advance Deposit (Jama)'**
  String get home_youllGive;

  /// No description provided for @home_netBalance.
  ///
  /// In en, this message translates to:
  /// **'Net balance'**
  String get home_netBalance;

  /// No description provided for @home_searchPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Search by name…'**
  String get home_searchPlaceholder;

  /// No description provided for @home_filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get home_filterAll;

  /// No description provided for @home_filterDebtors.
  ///
  /// In en, this message translates to:
  /// **'Debtors'**
  String get home_filterDebtors;

  /// No description provided for @home_filterCreditors.
  ///
  /// In en, this message translates to:
  /// **'Advance (Jama)'**
  String get home_filterCreditors;

  /// No description provided for @home_filterSettled.
  ///
  /// In en, this message translates to:
  /// **'Settled'**
  String get home_filterSettled;

  /// No description provided for @home_filterOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get home_filterOverdue;

  /// No description provided for @home_recentActivity.
  ///
  /// In en, this message translates to:
  /// **'Recent activity'**
  String get home_recentActivity;

  /// No description provided for @home_noPeopleFound.
  ///
  /// In en, this message translates to:
  /// **'No contacts match your filter.'**
  String get home_noPeopleFound;

  /// No description provided for @home_addFirstPerson.
  ///
  /// In en, this message translates to:
  /// **'Add your first person'**
  String get home_addFirstPerson;

  /// No description provided for @home_addPersonBtn.
  ///
  /// In en, this message translates to:
  /// **'+ Add person'**
  String get home_addPersonBtn;

  /// No description provided for @home_noRecentActivity.
  ///
  /// In en, this message translates to:
  /// **'No transactions recorded yet.'**
  String get home_noRecentActivity;

  /// No description provided for @home_settledBadge.
  ///
  /// In en, this message translates to:
  /// **'Settled'**
  String get home_settledBadge;

  /// No description provided for @home_overdueBadge.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get home_overdueBadge;

  /// No description provided for @home_jamaBadge.
  ///
  /// In en, this message translates to:
  /// **'Jama (Advance)'**
  String get home_jamaBadge;

  /// No description provided for @home_directoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Khata Directory'**
  String get home_directoryTitle;

  /// No description provided for @home_summaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Ledger Summary'**
  String get home_summaryTitle;

  /// No description provided for @home_summaryTotal.
  ///
  /// In en, this message translates to:
  /// **'Total contacts'**
  String get home_summaryTotal;

  /// No description provided for @home_summaryDebtors.
  ///
  /// In en, this message translates to:
  /// **'Active collections'**
  String get home_summaryDebtors;

  /// No description provided for @home_summaryOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue debts'**
  String get home_summaryOverdue;

  /// No description provided for @home_summaryCreditors.
  ///
  /// In en, this message translates to:
  /// **'Advance deposits (Jama)'**
  String get home_summaryCreditors;

  /// No description provided for @home_summarySettled.
  ///
  /// In en, this message translates to:
  /// **'Fully settled'**
  String get home_summarySettled;

  /// No description provided for @person_backToPeople.
  ///
  /// In en, this message translates to:
  /// **'All people'**
  String get person_backToPeople;

  /// No description provided for @person_quickEntry.
  ///
  /// In en, this message translates to:
  /// **'+ Quick entry'**
  String get person_quickEntry;

  /// No description provided for @person_settleBalance.
  ///
  /// In en, this message translates to:
  /// **'Settle balance'**
  String get person_settleBalance;

  /// No description provided for @person_shareStatement.
  ///
  /// In en, this message translates to:
  /// **'Share statement'**
  String get person_shareStatement;

  /// No description provided for @person_editPerson.
  ///
  /// In en, this message translates to:
  /// **'Edit person'**
  String get person_editPerson;

  /// No description provided for @person_openingBalance.
  ///
  /// In en, this message translates to:
  /// **'Opening balance'**
  String get person_openingBalance;

  /// No description provided for @person_rangeAll.
  ///
  /// In en, this message translates to:
  /// **'All Time'**
  String get person_rangeAll;

  /// No description provided for @person_rangeThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This Month'**
  String get person_rangeThisMonth;

  /// No description provided for @person_rangeLast30Days.
  ///
  /// In en, this message translates to:
  /// **'Last 30 Days'**
  String get person_rangeLast30Days;

  /// No description provided for @person_filterRange.
  ///
  /// In en, this message translates to:
  /// **'Filter by date'**
  String get person_filterRange;

  /// No description provided for @person_noEntriesInRange.
  ///
  /// In en, this message translates to:
  /// **'No transactions in this date range.'**
  String get person_noEntriesInRange;

  /// No description provided for @person_phone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get person_phone;

  /// No description provided for @person_noPhone.
  ///
  /// In en, this message translates to:
  /// **'No phone saved'**
  String get person_noPhone;

  /// No description provided for @person_runningBalance.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get person_runningBalance;

  /// No description provided for @person_edited.
  ///
  /// In en, this message translates to:
  /// **'(edited)'**
  String get person_edited;

  /// No description provided for @person_date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get person_date;

  /// No description provided for @person_transaction.
  ///
  /// In en, this message translates to:
  /// **'Transaction'**
  String get person_transaction;

  /// No description provided for @person_dueOn.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get person_dueOn;

  /// No description provided for @person_remindWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'Remind on WhatsApp'**
  String get person_remindWhatsApp;

  /// No description provided for @person_activityHistory.
  ///
  /// In en, this message translates to:
  /// **'Activity History'**
  String get person_activityHistory;

  /// No description provided for @person_priorTo.
  ///
  /// In en, this message translates to:
  /// **'prior to'**
  String get person_priorTo;

  /// No description provided for @person_addPhoneNotice.
  ///
  /// In en, this message translates to:
  /// **'Add a phone number to enable WhatsApp reminders'**
  String get person_addPhoneNotice;

  /// No description provided for @person_addNumberLink.
  ///
  /// In en, this message translates to:
  /// **'add number'**
  String get person_addNumberLink;

  /// No description provided for @entry_gave.
  ///
  /// In en, this message translates to:
  /// **'Gave (Udhar)'**
  String get entry_gave;

  /// No description provided for @entry_gaveHint.
  ///
  /// In en, this message translates to:
  /// **'they owe you'**
  String get entry_gaveHint;

  /// No description provided for @entry_received.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get entry_received;

  /// No description provided for @entry_receivedHint.
  ///
  /// In en, this message translates to:
  /// **'they paid back'**
  String get entry_receivedHint;

  /// No description provided for @entry_amount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get entry_amount;

  /// No description provided for @entry_note.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get entry_note;

  /// No description provided for @entry_notePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'e.g. Chai, snacks, cash loan'**
  String get entry_notePlaceholder;

  /// No description provided for @entry_dueDate.
  ///
  /// In en, this message translates to:
  /// **'Payment due date (optional)'**
  String get entry_dueDate;

  /// No description provided for @entry_saveEntry.
  ///
  /// In en, this message translates to:
  /// **'Record entry'**
  String get entry_saveEntry;

  /// No description provided for @entry_saving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get entry_saving;

  /// No description provided for @entry_editEntry.
  ///
  /// In en, this message translates to:
  /// **'Edit Transaction'**
  String get entry_editEntry;

  /// No description provided for @entry_saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get entry_saveChanges;

  /// No description provided for @entry_deleteEntry.
  ///
  /// In en, this message translates to:
  /// **'Delete transaction'**
  String get entry_deleteEntry;

  /// No description provided for @entry_confirmDelete.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this transaction?'**
  String get entry_confirmDelete;

  /// No description provided for @settle_title.
  ///
  /// In en, this message translates to:
  /// **'Settle balance with'**
  String get settle_title;

  /// No description provided for @settle_fullOption.
  ///
  /// In en, this message translates to:
  /// **'100% Full'**
  String get settle_fullOption;

  /// No description provided for @settle_halfOption.
  ///
  /// In en, this message translates to:
  /// **'50% Half'**
  String get settle_halfOption;

  /// No description provided for @settle_customAmount.
  ///
  /// In en, this message translates to:
  /// **'Settlement amount'**
  String get settle_customAmount;

  /// No description provided for @settle_note.
  ///
  /// In en, this message translates to:
  /// **'Note / Payment method'**
  String get settle_note;

  /// No description provided for @settle_notePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'e.g. Paid via UPI / GPay / Cash'**
  String get settle_notePlaceholder;

  /// No description provided for @settle_showQr.
  ///
  /// In en, this message translates to:
  /// **'Show QR code to borrower'**
  String get settle_showQr;

  /// No description provided for @settle_hideQr.
  ///
  /// In en, this message translates to:
  /// **'Hide QR code'**
  String get settle_hideQr;

  /// No description provided for @settle_qrInstruction.
  ///
  /// In en, this message translates to:
  /// **'Borrower can scan with Google Pay, PhonePe, Paytm, or BHIM.'**
  String get settle_qrInstruction;

  /// No description provided for @settle_noOwnerUpi.
  ///
  /// In en, this message translates to:
  /// **'Want to show a QR code?'**
  String get settle_noOwnerUpi;

  /// No description provided for @settle_setUpiInSettings.
  ///
  /// In en, this message translates to:
  /// **'Set your UPI ID in Settings'**
  String get settle_setUpiInSettings;

  /// No description provided for @settle_confirmBtn.
  ///
  /// In en, this message translates to:
  /// **'Confirm & Settle'**
  String get settle_confirmBtn;

  /// No description provided for @settle_recording.
  ///
  /// In en, this message translates to:
  /// **'Recording settlement…'**
  String get settle_recording;

  /// No description provided for @statement_title.
  ///
  /// In en, this message translates to:
  /// **'Share Statement'**
  String get statement_title;

  /// No description provided for @statement_whatsappShare.
  ///
  /// In en, this message translates to:
  /// **'Send via WhatsApp'**
  String get statement_whatsappShare;

  /// No description provided for @statement_downloadCsv.
  ///
  /// In en, this message translates to:
  /// **'Download CSV (Excel)'**
  String get statement_downloadCsv;

  /// No description provided for @statement_copyText.
  ///
  /// In en, this message translates to:
  /// **'Copy statement text'**
  String get statement_copyText;

  /// No description provided for @statement_copied.
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard!'**
  String get statement_copied;

  /// No description provided for @statement_preview.
  ///
  /// In en, this message translates to:
  /// **'Statement Preview'**
  String get statement_preview;

  /// No description provided for @statement_printPdf.
  ///
  /// In en, this message translates to:
  /// **'Print / Save PDF statement'**
  String get statement_printPdf;

  /// No description provided for @statement_shareViaApps.
  ///
  /// In en, this message translates to:
  /// **'Share via apps…'**
  String get statement_shareViaApps;

  /// No description provided for @settings_title.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings_title;

  /// No description provided for @settings_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage your khata profile, UPI payment handle, and language preferences.'**
  String get settings_subtitle;

  /// No description provided for @settings_themeTitle.
  ///
  /// In en, this message translates to:
  /// **'Appearance & Theme'**
  String get settings_themeTitle;

  /// No description provided for @settings_themeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose light, dark, or automatic system appearance.'**
  String get settings_themeSubtitle;

  /// No description provided for @settings_languageTitle.
  ///
  /// In en, this message translates to:
  /// **'Language / ભાષા / भाषा'**
  String get settings_languageTitle;

  /// No description provided for @settings_languageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Select your preferred application language.'**
  String get settings_languageSubtitle;

  /// No description provided for @settings_upiTitle.
  ///
  /// In en, this message translates to:
  /// **'Your UPI Payment Details'**
  String get settings_upiTitle;

  /// No description provided for @settings_upiSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Used to generate dynamic QR codes and payment details when contacts settle their debts.'**
  String get settings_upiSubtitle;

  /// No description provided for @settings_upiIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Your UPI ID (VPA)'**
  String get settings_upiIdLabel;

  /// No description provided for @settings_upiNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Payee name (optional)'**
  String get settings_upiNameLabel;

  /// No description provided for @settings_upiHelp.
  ///
  /// In en, this message translates to:
  /// **'Leave blank to disable UPI QR code display.'**
  String get settings_upiHelp;

  /// No description provided for @settings_upiSaveBtn.
  ///
  /// In en, this message translates to:
  /// **'Save UPI settings'**
  String get settings_upiSaveBtn;

  /// No description provided for @settings_upiSaved.
  ///
  /// In en, this message translates to:
  /// **'UPI settings saved ✓'**
  String get settings_upiSaved;

  /// No description provided for @settings_accountTitle.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get settings_accountTitle;

  /// No description provided for @settings_signedInAs.
  ///
  /// In en, this message translates to:
  /// **'Signed in as'**
  String get settings_signedInAs;

  /// No description provided for @settings_backToDashboard.
  ///
  /// In en, this message translates to:
  /// **'Back to Dashboard'**
  String get settings_backToDashboard;

  /// No description provided for @theme_light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get theme_light;

  /// No description provided for @theme_dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get theme_dark;

  /// No description provided for @theme_system.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get theme_system;

  /// No description provided for @theme_lightDesc.
  ///
  /// In en, this message translates to:
  /// **'Warm parchment paper & black ink'**
  String get theme_lightDesc;

  /// No description provided for @theme_darkDesc.
  ///
  /// In en, this message translates to:
  /// **'Deep charcoal ledger & mint emeralds'**
  String get theme_darkDesc;

  /// No description provided for @theme_systemDesc.
  ///
  /// In en, this message translates to:
  /// **'Automatically match your device preference'**
  String get theme_systemDesc;

  /// No description provided for @due_overdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get due_overdue;

  /// No description provided for @due_today.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get due_today;

  /// No description provided for @due_soon.
  ///
  /// In en, this message translates to:
  /// **'Due soon'**
  String get due_soon;

  /// No description provided for @form_fullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get form_fullName;

  /// No description provided for @form_fullNamePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Rajesh Kumar'**
  String get form_fullNamePlaceholder;

  /// No description provided for @form_phone.
  ///
  /// In en, this message translates to:
  /// **'Phone number (optional)'**
  String get form_phone;

  /// No description provided for @form_phonePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'+91 98765 43210'**
  String get form_phonePlaceholder;

  /// No description provided for @form_phoneHelp.
  ///
  /// In en, this message translates to:
  /// **'Optional · Indian 10-digit mobile number starting with 6-9.'**
  String get form_phoneHelp;

  /// No description provided for @form_phoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid 10-digit Indian mobile number starting with 6-9'**
  String get form_phoneInvalid;

  /// No description provided for @form_addContactTitle.
  ///
  /// In en, this message translates to:
  /// **'Add New Contact'**
  String get form_addContactTitle;

  /// No description provided for @form_addContactSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add a person to your khata to begin recording Udhar and payments.'**
  String get form_addContactSubtitle;

  /// No description provided for @form_createPerson.
  ///
  /// In en, this message translates to:
  /// **'Add person'**
  String get form_createPerson;

  /// No description provided for @form_savePerson.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get form_savePerson;

  /// No description provided for @form_cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get form_cancel;

  /// No description provided for @form_deletePerson.
  ///
  /// In en, this message translates to:
  /// **'Delete person'**
  String get form_deletePerson;

  /// No description provided for @form_deletePersonWarning.
  ///
  /// In en, this message translates to:
  /// **'Permanently deletes this person and all their ledger transactions. This cannot be undone.'**
  String get form_deletePersonWarning;

  /// No description provided for @common_cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get common_cancel;

  /// No description provided for @common_close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get common_close;

  /// No description provided for @common_back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get common_back;

  /// No description provided for @common_today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get common_today;

  /// No description provided for @common_yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get common_yesterday;

  /// No description provided for @common_loading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get common_loading;

  /// No description provided for @queue_title.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Follow-up Queue'**
  String get queue_title;

  /// No description provided for @queue_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Customers with broken promises or overdue repayments'**
  String get queue_subtitle;

  /// No description provided for @queue_empty.
  ///
  /// In en, this message translates to:
  /// **'No pending follow-ups today! All repayments on track.'**
  String get queue_empty;

  /// No description provided for @queue_brokenPromise.
  ///
  /// In en, this message translates to:
  /// **'Broken Promise'**
  String get queue_brokenPromise;

  /// No description provided for @queue_remindedAgo.
  ///
  /// In en, this message translates to:
  /// **'Reminded'**
  String get queue_remindedAgo;

  /// No description provided for @queue_remindWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get queue_remindWhatsApp;

  /// No description provided for @queue_promise.
  ///
  /// In en, this message translates to:
  /// **'Promise'**
  String get queue_promise;

  /// No description provided for @queue_setPromise.
  ///
  /// In en, this message translates to:
  /// **'Set Promise'**
  String get queue_setPromise;

  /// No description provided for @promise_title.
  ///
  /// In en, this message translates to:
  /// **'Promise to Pay'**
  String get promise_title;

  /// No description provided for @promise_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Record when customer promised to settle'**
  String get promise_subtitle;

  /// No description provided for @promise_dateLabel.
  ///
  /// In en, this message translates to:
  /// **'Promise Date'**
  String get promise_dateLabel;

  /// No description provided for @promise_noteLabel.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get promise_noteLabel;

  /// No description provided for @promise_save.
  ///
  /// In en, this message translates to:
  /// **'Save Promise'**
  String get promise_save;

  /// No description provided for @promise_clear.
  ///
  /// In en, this message translates to:
  /// **'Clear Promise'**
  String get promise_clear;

  /// No description provided for @reliability_title.
  ///
  /// In en, this message translates to:
  /// **'Reliability Score'**
  String get reliability_title;

  /// No description provided for @reliability_excellent.
  ///
  /// In en, this message translates to:
  /// **'Excellent'**
  String get reliability_excellent;

  /// No description provided for @reliability_moderate.
  ///
  /// In en, this message translates to:
  /// **'Moderate'**
  String get reliability_moderate;

  /// No description provided for @reliability_risky.
  ///
  /// In en, this message translates to:
  /// **'Risky'**
  String get reliability_risky;

  /// No description provided for @reliability_new.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get reliability_new;

  /// No description provided for @reliability_onTime.
  ///
  /// In en, this message translates to:
  /// **'On-time'**
  String get reliability_onTime;

  /// No description provided for @reliability_avgDays.
  ///
  /// In en, this message translates to:
  /// **'Avg settle'**
  String get reliability_avgDays;

  /// No description provided for @trash_title.
  ///
  /// In en, this message translates to:
  /// **'Trash & Deleted Items'**
  String get trash_title;

  /// No description provided for @trash_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Items can be restored within 30 days'**
  String get trash_subtitle;

  /// No description provided for @trash_empty.
  ///
  /// In en, this message translates to:
  /// **'Trash is empty.'**
  String get trash_empty;

  /// No description provided for @trash_restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get trash_restore;

  /// No description provided for @trash_purge.
  ///
  /// In en, this message translates to:
  /// **'Delete Forever'**
  String get trash_purge;

  /// No description provided for @trash_emptyBtn.
  ///
  /// In en, this message translates to:
  /// **'Empty Trash'**
  String get trash_emptyBtn;

  /// No description provided for @trash_daysLeft.
  ///
  /// In en, this message translates to:
  /// **'days left'**
  String get trash_daysLeft;

  /// No description provided for @undo_itemDeleted.
  ///
  /// In en, this message translates to:
  /// **'Item moved to trash'**
  String get undo_itemDeleted;

  /// No description provided for @undo_btn.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo_btn;

  /// No description provided for @backup_title.
  ///
  /// In en, this message translates to:
  /// **'Data Backup & Migration'**
  String get backup_title;

  /// No description provided for @backup_exportBtn.
  ///
  /// In en, this message translates to:
  /// **'Export JSON Backup'**
  String get backup_exportBtn;

  /// No description provided for @backup_restoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore Backup'**
  String get backup_restoreTitle;

  /// No description provided for @backup_restoreBtn.
  ///
  /// In en, this message translates to:
  /// **'Restore JSON'**
  String get backup_restoreBtn;

  /// No description provided for @backup_csvTitle.
  ///
  /// In en, this message translates to:
  /// **'Import Paper Khata (CSV)'**
  String get backup_csvTitle;

  /// No description provided for @backup_csvBtn.
  ///
  /// In en, this message translates to:
  /// **'Choose CSV File'**
  String get backup_csvBtn;

  /// No description provided for @backup_csvPreview.
  ///
  /// In en, this message translates to:
  /// **'CSV Import Preview'**
  String get backup_csvPreview;

  /// No description provided for @backup_csvCommit.
  ///
  /// In en, this message translates to:
  /// **'Import Transactions'**
  String get backup_csvCommit;

  /// No description provided for @calculator_title.
  ///
  /// In en, this message translates to:
  /// **'Calculator'**
  String get calculator_title;

  /// No description provided for @calculator_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Calculate ledger amounts and totals'**
  String get calculator_subtitle;

  /// No description provided for @calculator_useAsAmount.
  ///
  /// In en, this message translates to:
  /// **'Use as Amount'**
  String get calculator_useAsAmount;

  /// No description provided for @calculator_history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get calculator_history;

  /// No description provided for @calculator_clearHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear History'**
  String get calculator_clearHistory;

  /// No description provided for @calculator_noHistory.
  ///
  /// In en, this message translates to:
  /// **'No calculations yet'**
  String get calculator_noHistory;

  /// No description provided for @calculator_copied.
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard'**
  String get calculator_copied;

  /// No description provided for @calculator_openButton.
  ///
  /// In en, this message translates to:
  /// **'Calculator'**
  String get calculator_openButton;

  /// No description provided for @calculator_copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get calculator_copy;

  /// No description provided for @voice_title.
  ///
  /// In en, this message translates to:
  /// **'Voice Khata'**
  String get voice_title;

  /// No description provided for @voice_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Speak in Hindi, Hinglish or English to record an entry'**
  String get voice_subtitle;

  /// No description provided for @voice_startRecording.
  ///
  /// In en, this message translates to:
  /// **'Tap to Speak'**
  String get voice_startRecording;

  /// No description provided for @voice_stopRecording.
  ///
  /// In en, this message translates to:
  /// **'Tap to Stop'**
  String get voice_stopRecording;

  /// No description provided for @voice_listening.
  ///
  /// In en, this message translates to:
  /// **'Listening… speak now'**
  String get voice_listening;

  /// No description provided for @voice_transcribing.
  ///
  /// In en, this message translates to:
  /// **'Processing speech…'**
  String get voice_transcribing;

  /// No description provided for @voice_parsing.
  ///
  /// In en, this message translates to:
  /// **'Analyzing khata details…'**
  String get voice_parsing;

  /// No description provided for @voice_quickVoiceTyping.
  ///
  /// In en, this message translates to:
  /// **'Voice type (Speak)'**
  String get voice_quickVoiceTyping;

  /// No description provided for @voice_exampleHint.
  ///
  /// In en, this message translates to:
  /// **'Try: \'Ramesh 100 rupaye udhar 2 chai\' or \'Suresh 500 jama\''**
  String get voice_exampleHint;

  /// No description provided for @voice_previewTitle.
  ///
  /// In en, this message translates to:
  /// **'Detected Entry'**
  String get voice_previewTitle;

  /// No description provided for @voice_confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm & Save Entry'**
  String get voice_confirm;

  /// No description provided for @voice_saving.
  ///
  /// In en, this message translates to:
  /// **'Saving entry…'**
  String get voice_saving;

  /// No description provided for @voice_tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Record Again'**
  String get voice_tryAgain;

  /// No description provided for @voice_customer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get voice_customer;

  /// No description provided for @voice_newCustomer.
  ///
  /// In en, this message translates to:
  /// **'New Customer'**
  String get voice_newCustomer;

  /// No description provided for @voice_existingCustomer.
  ///
  /// In en, this message translates to:
  /// **'Existing Customer'**
  String get voice_existingCustomer;

  /// No description provided for @voice_customerNotFound.
  ///
  /// In en, this message translates to:
  /// **'Customer not found in Khata. Voice entries require an existing customer.'**
  String get voice_customerNotFound;

  /// No description provided for @voice_selectCustomer.
  ///
  /// In en, this message translates to:
  /// **'Select Existing Customer'**
  String get voice_selectCustomer;

  /// No description provided for @voice_changeCustomer.
  ///
  /// In en, this message translates to:
  /// **'Change Customer'**
  String get voice_changeCustomer;

  /// No description provided for @voice_type.
  ///
  /// In en, this message translates to:
  /// **'Transaction Type'**
  String get voice_type;

  /// No description provided for @voice_amount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get voice_amount;

  /// No description provided for @voice_note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get voice_note;

  /// No description provided for @voice_transcript.
  ///
  /// In en, this message translates to:
  /// **'Transcript'**
  String get voice_transcript;

  /// No description provided for @voice_manualFallback.
  ///
  /// In en, this message translates to:
  /// **'Or type message manually'**
  String get voice_manualFallback;

  /// No description provided for @voice_analyze.
  ///
  /// In en, this message translates to:
  /// **'Analyze Text'**
  String get voice_analyze;

  /// No description provided for @voice_success.
  ///
  /// In en, this message translates to:
  /// **'Entry recorded successfully!'**
  String get voice_success;

  /// No description provided for @voice_consent_title.
  ///
  /// In en, this message translates to:
  /// **'Voice Khata Consent'**
  String get voice_consent_title;

  /// No description provided for @voice_consent_message.
  ///
  /// In en, this message translates to:
  /// **'Audio and customer names (up to 50) will be securely sent for transcription. Do you consent?'**
  String get voice_consent_message;

  /// No description provided for @voice_consent_allow.
  ///
  /// In en, this message translates to:
  /// **'Allow & Continue'**
  String get voice_consent_allow;

  /// No description provided for @voice_consent_deny.
  ///
  /// In en, this message translates to:
  /// **'Deny'**
  String get voice_consent_deny;

  /// No description provided for @voice_offline_message.
  ///
  /// In en, this message translates to:
  /// **'Voice needs internet. Add the entry manually.'**
  String get voice_offline_message;

  /// No description provided for @voice_byo_key_title.
  ///
  /// In en, this message translates to:
  /// **'Groq API Key (Optional)'**
  String get voice_byo_key_title;

  /// No description provided for @voice_byo_key_desc.
  ///
  /// In en, this message translates to:
  /// **'Add your personal Groq API key for direct Whisper transcription.'**
  String get voice_byo_key_desc;

  /// No description provided for @trash_confirm_purge_title.
  ///
  /// In en, this message translates to:
  /// **'Delete Forever?'**
  String get trash_confirm_purge_title;

  /// No description provided for @trash_confirm_purge_message.
  ///
  /// In en, this message translates to:
  /// **'This item cannot be recovered. Are you sure?'**
  String get trash_confirm_purge_message;

  /// No description provided for @trash_confirm_empty_title.
  ///
  /// In en, this message translates to:
  /// **'Empty Trash?'**
  String get trash_confirm_empty_title;

  /// No description provided for @trash_confirm_empty_message.
  ///
  /// In en, this message translates to:
  /// **'All items in the trash will be permanently deleted. This cannot be undone.'**
  String get trash_confirm_empty_message;

  /// No description provided for @settle_split_half.
  ///
  /// In en, this message translates to:
  /// **'50% Settle'**
  String get settle_split_half;

  /// No description provided for @settle_split_full.
  ///
  /// In en, this message translates to:
  /// **'100% Settle'**
  String get settle_split_full;

  /// No description provided for @settle_qr_title.
  ///
  /// In en, this message translates to:
  /// **'Scan UPI QR to Pay'**
  String get settle_qr_title;

  /// No description provided for @backup_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Safeguard your ledger data or transfer between devices'**
  String get backup_subtitle;

  /// No description provided for @backup_exportSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Save encrypted JSON backup'**
  String get backup_exportSubtitle;

  /// No description provided for @backup_restoreSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Restore from v1 or v2 JSON backup'**
  String get backup_restoreSubtitle;

  /// No description provided for @backup_csvSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Import contacts & transactions from paper CSV'**
  String get backup_csvSubtitle;

  /// No description provided for @error_noPhone.
  ///
  /// In en, this message translates to:
  /// **'No phone number saved for contact'**
  String get error_noPhone;

  /// No description provided for @settings_saveGroqKey.
  ///
  /// In en, this message translates to:
  /// **'Save Groq Key'**
  String get settings_saveGroqKey;

  /// No description provided for @settings_proxyUrl.
  ///
  /// In en, this message translates to:
  /// **'Voice Proxy URL (Optional)'**
  String get settings_proxyUrl;

  /// No description provided for @settings_proxyUrlHint.
  ///
  /// In en, this message translates to:
  /// **'https://...'**
  String get settings_proxyUrlHint;

  /// No description provided for @form_pickFromContacts.
  ///
  /// In en, this message translates to:
  /// **'Pick from contacts'**
  String get form_pickFromContacts;

  /// No description provided for @form_contactsPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Contacts permission denied. You can enter details manually.'**
  String get form_contactsPermissionDenied;

  /// No description provided for @form_choosePhoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Choose phone number'**
  String get form_choosePhoneNumber;

  /// No description provided for @settings_languageSystem.
  ///
  /// In en, this message translates to:
  /// **'Phone default'**
  String get settings_languageSystem;

  /// No description provided for @whatsapp_chooseLanguage.
  ///
  /// In en, this message translates to:
  /// **'Choose WhatsApp message language'**
  String get whatsapp_chooseLanguage;

  /// No description provided for @settings_updatesTitle.
  ///
  /// In en, this message translates to:
  /// **'App Version & Updates'**
  String get settings_updatesTitle;

  /// No description provided for @settings_checkUpdates.
  ///
  /// In en, this message translates to:
  /// **'Check for Updates on GitHub'**
  String get settings_checkUpdates;

  /// No description provided for @glossary_title.
  ///
  /// In en, this message translates to:
  /// **'Ledger Terms'**
  String get glossary_title;

  /// No description provided for @glossary_youllGet.
  ///
  /// In en, this message translates to:
  /// **'You\'ll get = customer owes you.'**
  String get glossary_youllGet;

  /// No description provided for @glossary_advanceJama.
  ///
  /// In en, this message translates to:
  /// **'Advance (Jama) = customer has paid you in advance.'**
  String get glossary_advanceJama;

  /// No description provided for @glossary_infoTooltip.
  ///
  /// In en, this message translates to:
  /// **'Explain ledger terms'**
  String get glossary_infoTooltip;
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
      <String>['en', 'gu', 'hi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'gu':
      return AppLocalizationsGu();
    case 'hi':
      return AppLocalizationsHi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
