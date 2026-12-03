// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get nav_dashboard => 'Dashboard';

  @override
  String get nav_addPerson => 'Add person';

  @override
  String get nav_settings => 'Settings';

  @override
  String get nav_trash => 'Trash';

  @override
  String get nav_signOut => 'Sign out';

  @override
  String get nav_brandSub => 'Personal Khata';

  @override
  String get nav_people => 'People';

  @override
  String get home_youllGet => 'You\'ll get';

  @override
  String get home_youllGive => 'Advance Deposit (Jama)';

  @override
  String get home_netBalance => 'Net balance';

  @override
  String get home_searchPlaceholder => 'Search by name…';

  @override
  String get home_filterAll => 'All';

  @override
  String get home_filterDebtors => 'Debtors';

  @override
  String get home_filterCreditors => 'Advance (Jama)';

  @override
  String get home_filterSettled => 'Settled';

  @override
  String get home_filterOverdue => 'Overdue';

  @override
  String get home_recentActivity => 'Recent activity';

  @override
  String get home_noPeopleFound => 'No contacts match your filter.';

  @override
  String get home_addFirstPerson => 'Add your first person';

  @override
  String get home_addPersonBtn => '+ Add person';

  @override
  String get home_noRecentActivity => 'No transactions recorded yet.';

  @override
  String get home_settledBadge => 'Settled';

  @override
  String get home_overdueBadge => 'Overdue';

  @override
  String get home_jamaBadge => 'Jama (Advance)';

  @override
  String get home_directoryTitle => 'Khata Directory';

  @override
  String get home_summaryTitle => 'Ledger Summary';

  @override
  String get home_summaryTotal => 'Total contacts';

  @override
  String get home_summaryDebtors => 'Active collections';

  @override
  String get home_summaryOverdue => 'Overdue debts';

  @override
  String get home_summaryCreditors => 'Advance deposits (Jama)';

  @override
  String get home_summarySettled => 'Fully settled';

  @override
  String get person_backToPeople => 'All people';

  @override
  String get person_quickEntry => '+ Quick entry';

  @override
  String get person_settleBalance => 'Settle balance';

  @override
  String get person_shareStatement => 'Share statement';

  @override
  String get person_editPerson => 'Edit person';

  @override
  String get person_openingBalance => 'Opening balance';

  @override
  String get person_rangeAll => 'All Time';

  @override
  String get person_rangeThisMonth => 'This Month';

  @override
  String get person_rangeLast30Days => 'Last 30 Days';

  @override
  String get person_filterRange => 'Filter by date';

  @override
  String get person_noEntriesInRange => 'No transactions in this date range.';

  @override
  String get person_phone => 'Phone';

  @override
  String get person_noPhone => 'No phone saved';

  @override
  String get person_runningBalance => 'Balance';

  @override
  String get person_edited => '(edited)';

  @override
  String get person_date => 'Date';

  @override
  String get person_transaction => 'Transaction';

  @override
  String get person_dueOn => 'Due';

  @override
  String get person_remindWhatsApp => 'Remind on WhatsApp';

  @override
  String get person_activityHistory => 'Activity History';

  @override
  String get person_priorTo => 'prior to';

  @override
  String get person_addPhoneNotice =>
      'Add a phone number to enable WhatsApp reminders';

  @override
  String get person_addNumberLink => 'add number';

  @override
  String get entry_gave => 'Gave (Udhar)';

  @override
  String get entry_gaveHint => 'they owe you';

  @override
  String get entry_received => 'Received';

  @override
  String get entry_receivedHint => 'they paid back';

  @override
  String get entry_amount => 'Amount';

  @override
  String get entry_note => 'Note (optional)';

  @override
  String get entry_notePlaceholder => 'e.g. Chai, snacks, cash loan';

  @override
  String get entry_dueDate => 'Payment due date (optional)';

  @override
  String get entry_saveEntry => 'Record entry';

  @override
  String get entry_saving => 'Saving…';

  @override
  String get entry_editEntry => 'Edit Transaction';

  @override
  String get entry_saveChanges => 'Save changes';

  @override
  String get entry_deleteEntry => 'Delete transaction';

  @override
  String get entry_confirmDelete =>
      'Are you sure you want to delete this transaction?';

  @override
  String get settle_title => 'Settle balance with';

  @override
  String get settle_fullOption => '100% Full';

  @override
  String get settle_halfOption => '50% Half';

  @override
  String get settle_customAmount => 'Settlement amount';

  @override
  String get settle_note => 'Note / Payment method';

  @override
  String get settle_notePlaceholder => 'e.g. Paid via UPI / GPay / Cash';

  @override
  String get settle_showQr => 'Show QR code to borrower';

  @override
  String get settle_hideQr => 'Hide QR code';

  @override
  String get settle_qrInstruction =>
      'Borrower can scan with Google Pay, PhonePe, Paytm, or BHIM.';

  @override
  String get settle_noOwnerUpi => 'Want to show a QR code?';

  @override
  String get settle_setUpiInSettings => 'Set your UPI ID in Settings';

  @override
  String get settle_confirmBtn => 'Confirm & Settle';

  @override
  String get settle_recording => 'Recording settlement…';

  @override
  String get statement_title => 'Share Statement';

  @override
  String get statement_whatsappShare => 'Send via WhatsApp';

  @override
  String get statement_downloadCsv => 'Download CSV (Excel)';

  @override
  String get statement_copyText => 'Copy statement text';

  @override
  String get statement_copied => 'Copied to clipboard!';

  @override
  String get statement_preview => 'Statement Preview';

  @override
  String get statement_printPdf => 'Print / Save PDF statement';

  @override
  String get statement_shareViaApps => 'Share via apps…';

  @override
  String get settings_title => 'Settings';

  @override
  String get settings_subtitle =>
      'Manage your khata profile, UPI payment handle, and language preferences.';

  @override
  String get settings_themeTitle => 'Appearance & Theme';

  @override
  String get settings_themeSubtitle =>
      'Choose light, dark, or automatic system appearance.';

  @override
  String get settings_languageTitle => 'Language / ભાષા / भाषा';

  @override
  String get settings_languageSubtitle =>
      'Select your preferred application language.';

  @override
  String get settings_upiTitle => 'Your UPI Payment Details';

  @override
  String get settings_upiSubtitle =>
      'Used to generate dynamic QR codes and payment details when contacts settle their debts.';

  @override
  String get settings_upiIdLabel => 'Your UPI ID (VPA)';

  @override
  String get settings_upiNameLabel => 'Payee name (optional)';

  @override
  String get settings_upiHelp => 'Leave blank to disable UPI QR code display.';

  @override
  String get settings_upiSaveBtn => 'Save UPI settings';

  @override
  String get settings_upiSaved => 'UPI settings saved ✓';

  @override
  String get settings_accountTitle => 'Account';

  @override
  String get settings_signedInAs => 'Signed in as';

  @override
  String get settings_backToDashboard => 'Back to Dashboard';

  @override
  String get theme_light => 'Light';

  @override
  String get theme_dark => 'Dark';

  @override
  String get theme_system => 'System';

  @override
  String get theme_lightDesc => 'Warm parchment paper & black ink';

  @override
  String get theme_darkDesc => 'Deep charcoal ledger & mint emeralds';

  @override
  String get theme_systemDesc => 'Automatically match your device preference';

  @override
  String get due_overdue => 'Overdue';

  @override
  String get due_today => 'Due today';

  @override
  String get due_soon => 'Due soon';

  @override
  String get form_fullName => 'Full name';

  @override
  String get form_fullNamePlaceholder => 'Rajesh Kumar';

  @override
  String get form_phone => 'Phone number (optional)';

  @override
  String get form_phonePlaceholder => '+91 98765 43210';

  @override
  String get form_phoneHelp =>
      'Optional · Indian 10-digit mobile number starting with 6-9.';

  @override
  String get form_phoneInvalid =>
      'Enter a valid 10-digit Indian mobile number starting with 6-9';

  @override
  String get form_addContactTitle => 'Add New Contact';

  @override
  String get form_addContactSubtitle =>
      'Add a person to your khata to begin recording Udhar and payments.';

  @override
  String get form_createPerson => 'Add person';

  @override
  String get form_savePerson => 'Save changes';

  @override
  String get form_cancel => 'Cancel';

  @override
  String get form_deletePerson => 'Delete person';

  @override
  String get form_deletePersonWarning =>
      'Permanently deletes this person and all their ledger transactions. This cannot be undone.';

  @override
  String get common_cancel => 'Cancel';

  @override
  String get common_close => 'Close';

  @override
  String get common_back => 'Back';

  @override
  String get common_today => 'Today';

  @override
  String get common_yesterday => 'Yesterday';

  @override
  String get common_loading => 'Loading…';

  @override
  String get queue_title => 'Today\'s Follow-up Queue';

  @override
  String get queue_subtitle =>
      'Customers with broken promises or overdue repayments';

  @override
  String get queue_empty =>
      'No pending follow-ups today! All repayments on track.';

  @override
  String get queue_brokenPromise => 'Broken Promise';

  @override
  String get queue_remindedAgo => 'Reminded';

  @override
  String get queue_remindWhatsApp => 'WhatsApp';

  @override
  String get queue_promise => 'Promise';

  @override
  String get queue_setPromise => 'Set Promise';

  @override
  String get promise_title => 'Promise to Pay';

  @override
  String get promise_subtitle => 'Record when customer promised to settle';

  @override
  String get promise_dateLabel => 'Promise Date';

  @override
  String get promise_noteLabel => 'Note (optional)';

  @override
  String get promise_save => 'Save Promise';

  @override
  String get promise_clear => 'Clear Promise';

  @override
  String get reliability_title => 'Reliability Score';

  @override
  String get reliability_excellent => 'Excellent';

  @override
  String get reliability_moderate => 'Moderate';

  @override
  String get reliability_risky => 'Risky';

  @override
  String get reliability_new => 'New';

  @override
  String get reliability_onTime => 'On-time';

  @override
  String get reliability_avgDays => 'Avg settle';

  @override
  String get trash_title => 'Trash & Deleted Items';

  @override
  String get trash_subtitle => 'Items can be restored within 30 days';

  @override
  String get trash_empty => 'Trash is empty.';

  @override
  String get trash_restore => 'Restore';

  @override
  String get trash_purge => 'Delete Forever';

  @override
  String get trash_emptyBtn => 'Empty Trash';

  @override
  String get trash_daysLeft => 'days left';

  @override
  String get undo_itemDeleted => 'Item moved to trash';

  @override
  String get undo_btn => 'Undo';

  @override
  String get backup_title => 'Data Backup & Migration';

  @override
  String get backup_exportBtn => 'Export JSON Backup';

  @override
  String get backup_restoreTitle => 'Restore Backup';

  @override
  String get backup_restoreBtn => 'Restore JSON';

  @override
  String get backup_csvTitle => 'Import Paper Khata (CSV)';

  @override
  String get backup_csvBtn => 'Choose CSV File';

  @override
  String get backup_csvPreview => 'CSV Import Preview';

  @override
  String get backup_csvCommit => 'Import Transactions';

  @override
  String get calculator_title => 'Calculator';

  @override
  String get calculator_subtitle => 'Calculate ledger amounts and totals';

  @override
  String get calculator_useAsAmount => 'Use as Amount';

  @override
  String get calculator_history => 'History';

  @override
  String get calculator_clearHistory => 'Clear History';

  @override
  String get calculator_noHistory => 'No calculations yet';

  @override
  String get calculator_copied => 'Copied to clipboard';

  @override
  String get calculator_openButton => 'Calculator';

  @override
  String get calculator_copy => 'Copy';

  @override
  String get voice_title => 'Voice Khata';

  @override
  String get voice_subtitle =>
      'Speak in Hindi, Hinglish or English to record an entry';

  @override
  String get voice_startRecording => 'Tap to Speak';

  @override
  String get voice_stopRecording => 'Tap to Stop';

  @override
  String get voice_listening => 'Listening… speak now';

  @override
  String get voice_transcribing => 'Processing speech…';

  @override
  String get voice_parsing => 'Analyzing khata details…';

  @override
  String get voice_quickVoiceTyping => 'Voice type (Speak)';

  @override
  String get voice_exampleHint =>
      'Try: \'Ramesh 100 rupaye udhar 2 chai\' or \'Suresh 500 jama\'';

  @override
  String get voice_previewTitle => 'Detected Entry';

  @override
  String get voice_confirm => 'Confirm & Save Entry';

  @override
  String get voice_saving => 'Saving entry…';

  @override
  String get voice_tryAgain => 'Record Again';

  @override
  String get voice_customer => 'Customer';

  @override
  String get voice_newCustomer => 'New Customer';

  @override
  String get voice_existingCustomer => 'Existing Customer';

  @override
  String get voice_customerNotFound =>
      'Customer not found in Khata. Voice entries require an existing customer.';

  @override
  String get voice_selectCustomer => 'Select Existing Customer';

  @override
  String get voice_changeCustomer => 'Change Customer';

  @override
  String get voice_type => 'Transaction Type';

  @override
  String get voice_amount => 'Amount';

  @override
  String get voice_note => 'Note';

  @override
  String get voice_transcript => 'Transcript';

  @override
  String get voice_manualFallback => 'Or type message manually';

  @override
  String get voice_analyze => 'Analyze Text';

  @override
  String get voice_success => 'Entry recorded successfully!';

  @override
  String get voice_consent_title => 'Voice Khata Consent';

  @override
  String get voice_consent_message =>
      'Audio and customer names (up to 50) will be securely sent for transcription. Do you consent?';

  @override
  String get voice_consent_allow => 'Allow & Continue';

  @override
  String get voice_consent_deny => 'Deny';

  @override
  String get voice_offline_message =>
      'Voice needs internet. Add the entry manually.';

  @override
  String get voice_byo_key_title => 'Groq API Key (Optional)';

  @override
  String get voice_byo_key_desc =>
      'Add your personal Groq API key for direct Whisper transcription.';

  @override
  String get trash_confirm_purge_title => 'Delete Forever?';

  @override
  String get trash_confirm_purge_message =>
      'This item cannot be recovered. Are you sure?';

  @override
  String get trash_confirm_empty_title => 'Empty Trash?';

  @override
  String get trash_confirm_empty_message =>
      'All items in the trash will be permanently deleted. This cannot be undone.';

  @override
  String get settle_split_half => '50% Settle';

  @override
  String get settle_split_full => '100% Settle';

  @override
  String get settle_qr_title => 'Scan UPI QR to Pay';

  @override
  String get backup_subtitle =>
      'Safeguard your ledger data or transfer between devices';

  @override
  String get backup_exportSubtitle => 'Save encrypted JSON backup';

  @override
  String get backup_restoreSubtitle => 'Restore from v1 or v2 JSON backup';

  @override
  String get backup_csvSubtitle =>
      'Import contacts & transactions from paper CSV';

  @override
  String get error_noPhone => 'No phone number saved for contact';

  @override
  String get settings_saveGroqKey => 'Save Groq Key';

  @override
  String get settings_proxyUrl => 'Voice Proxy URL (Optional)';

  @override
  String get settings_proxyUrlHint => 'https://...';

  @override
  String get form_pickFromContacts => 'Pick from contacts';

  @override
  String get form_contactsPermissionDenied =>
      'Contacts permission denied. You can enter details manually.';

  @override
  String get form_choosePhoneNumber => 'Choose phone number';

  @override
  String get settings_languageSystem => 'Phone default';

  @override
  String get whatsapp_chooseLanguage => 'Choose WhatsApp message language';

  @override
  String get settings_updatesTitle => 'App Version & Updates';

  @override
  String get settings_checkUpdates => 'Check for Updates on GitHub';

  @override
  String get glossary_title => 'Ledger Terms';

  @override
  String get glossary_youllGet => 'You\'ll get = customer owes you.';

  @override
  String get glossary_advanceJama =>
      'Advance (Jama) = customer has paid you in advance.';

  @override
  String get glossary_infoTooltip => 'Explain ledger terms';
}
