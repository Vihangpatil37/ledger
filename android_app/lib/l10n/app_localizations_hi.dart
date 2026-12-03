// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get nav_dashboard => 'डैशबोर्ड';

  @override
  String get nav_addPerson => 'व्यक्ति जोड़ें';

  @override
  String get nav_settings => 'सेटिंग्स';

  @override
  String get nav_trash => 'ट्रैश';

  @override
  String get nav_signOut => 'लॉग आउट';

  @override
  String get nav_brandSub => 'पर्सनल खाता बही';

  @override
  String get nav_people => 'संपर्क';

  @override
  String get home_youllGet => 'आपको मिलेंगे';

  @override
  String get home_youllGive => 'जमा राशि (एडवांस)';

  @override
  String get home_netBalance => 'कुल बैलेंस';

  @override
  String get home_searchPlaceholder => 'नाम से खोजें…';

  @override
  String get home_filterAll => 'सभी';

  @override
  String get home_filterDebtors => 'लेने बाकी';

  @override
  String get home_filterCreditors => 'जमा खाते';

  @override
  String get home_filterSettled => 'चुकता';

  @override
  String get home_filterOverdue => 'अतिदेय';

  @override
  String get home_recentActivity => 'हाल की गतिविधि';

  @override
  String get home_noPeopleFound => 'कोई संपर्क नहीं मिला।';

  @override
  String get home_addFirstPerson => 'अपना पहला संपर्क जोड़ें';

  @override
  String get home_addPersonBtn => '+ व्यक्ति जोड़ें';

  @override
  String get home_noRecentActivity => 'अभी तक कोई लेन-देन दर्ज नहीं किया गया।';

  @override
  String get home_settledBadge => 'चुकता';

  @override
  String get home_overdueBadge => 'अतिदेय';

  @override
  String get home_jamaBadge => 'जमा राशि';

  @override
  String get home_directoryTitle => 'खाता बही डायरेक्टरी';

  @override
  String get home_summaryTitle => 'खाता बही सारांश';

  @override
  String get home_summaryTotal => 'कुल संपर्क';

  @override
  String get home_summaryDebtors => 'सक्रिय वसूली (उधार)';

  @override
  String get home_summaryOverdue => 'अतिदेय कर्ज';

  @override
  String get home_summaryCreditors => 'अग्रिम जमा (जमा राशि)';

  @override
  String get home_summarySettled => 'पूर्णतः चुकता';

  @override
  String get person_backToPeople => 'सभी संपर्क';

  @override
  String get person_quickEntry => '+ नई एंट्री';

  @override
  String get person_settleBalance => 'हिसाब चुकता करें';

  @override
  String get person_shareStatement => 'स्टेटमेंट शेयर करें';

  @override
  String get person_editPerson => 'विवरण बदलें';

  @override
  String get person_openingBalance => 'प्रारंभिक बैलेंस';

  @override
  String get person_rangeAll => 'कुल समय';

  @override
  String get person_rangeThisMonth => 'इस महीने';

  @override
  String get person_rangeLast30Days => 'पिछले 30 दिन';

  @override
  String get person_filterRange => 'तारीख अनुसार फिल्टर';

  @override
  String get person_noEntriesInRange => 'इस समयावधि में कोई लेन-देन नहीं है।';

  @override
  String get person_phone => 'फ़ोन';

  @override
  String get person_noPhone => 'फ़ोन नंबर उपलब्ध नहीं';

  @override
  String get person_runningBalance => 'बैलेंस';

  @override
  String get person_edited => '(संशोधित)';

  @override
  String get person_date => 'तारीख';

  @override
  String get person_transaction => 'लेन-देन';

  @override
  String get person_dueOn => 'अंतिम तिथि';

  @override
  String get person_remindWhatsApp => 'WhatsApp पर याद दिलाएं';

  @override
  String get person_activityHistory => 'गतिविधि इतिहास';

  @override
  String get person_priorTo => 'से पहले';

  @override
  String get person_addPhoneNotice =>
      'WhatsApp पर याद दिलाने के लिए फ़ोन नंबर जोड़ें';

  @override
  String get person_addNumberLink => 'नंबर जोड़ें';

  @override
  String get entry_gave => 'दिया (उधार)';

  @override
  String get entry_gaveHint => 'उनसे लेने हैं';

  @override
  String get entry_received => 'पैसे मिले';

  @override
  String get entry_receivedHint => 'उन्होंने वापस चुकाए';

  @override
  String get entry_amount => 'राशि';

  @override
  String get entry_note => 'विवरण (वैकल्पिक)';

  @override
  String get entry_notePlaceholder => 'उदा. चाय, नाश्ता, नकद लोन';

  @override
  String get entry_dueDate => 'भुगतान की देय तिथि (वैकल्पिक)';

  @override
  String get entry_saveEntry => 'एंट्री दर्ज करें';

  @override
  String get entry_saving => 'सेव हो रहा है…';

  @override
  String get entry_editEntry => 'लेन-देन में संशोधन करें';

  @override
  String get entry_saveChanges => 'बदलाव सेव करें';

  @override
  String get entry_deleteEntry => 'लेन-देन हटाएं';

  @override
  String get entry_confirmDelete =>
      'क्या आप वाकई इस लेन-देन को हटाना चाहते हैं?';

  @override
  String get settle_title => 'हिसाब चुकता करें -';

  @override
  String get settle_fullOption => '100% पूरा';

  @override
  String get settle_halfOption => '50% आधा';

  @override
  String get settle_customAmount => 'भुगतान राशि';

  @override
  String get settle_note => 'विवरण / भुगतान माध्यम';

  @override
  String get settle_notePlaceholder => 'उदा. UPI / GPay / नकद द्वारा प्राप्त';

  @override
  String get settle_showQr => 'भुगतान हेतु QR कोड दिखाएं';

  @override
  String get settle_hideQr => 'QR कोड छिपाएं';

  @override
  String get settle_qrInstruction =>
      'ग्राहक Google Pay, PhonePe, Paytm या BHIM से स्कैन कर सकते हैं।';

  @override
  String get settle_noOwnerUpi => 'क्या आप QR कोड दिखाना चाहते हैं?';

  @override
  String get settle_setUpiInSettings => 'सेटिंग्स में अपना UPI ID जोड़ें';

  @override
  String get settle_confirmBtn => 'हिसाब दर्ज करें';

  @override
  String get settle_recording => 'हिसाब दर्ज हो रहा है…';

  @override
  String get statement_title => 'स्टेटमेंट शेयर करें';

  @override
  String get statement_whatsappShare => 'WhatsApp से भेजें';

  @override
  String get statement_downloadCsv => 'CSV डाउनलोड करें (Excel)';

  @override
  String get statement_copyText => 'स्टेटमेंट टेक्स्ट कॉपी करें';

  @override
  String get statement_copied => 'क्लिपबोर्ड पर कॉपी हो गया!';

  @override
  String get statement_preview => 'स्टेटमेंट पूर्वावलोकन';

  @override
  String get statement_printPdf => 'प्रिंट / PDF सेव करें';

  @override
  String get statement_shareViaApps => 'अन्य ऐप से शेयर करें…';

  @override
  String get settings_title => 'सेटिंग्स';

  @override
  String get settings_subtitle =>
      'अपनी खाता बही प्रोफ़ाइल, UPI भुगतान विवरण और भाषा प्राथमिकताओं का प्रबंधन करें।';

  @override
  String get settings_themeTitle => 'दिखावट और थीम';

  @override
  String get settings_themeSubtitle =>
      'लाइट, डार्क या सिस्टम के अनुसार थीम चुनें।';

  @override
  String get settings_languageTitle => 'भाषा / Language / ભાષા';

  @override
  String get settings_languageSubtitle => 'अपनी पसंदीदा ऐप भाषा चुनें।';

  @override
  String get settings_upiTitle => 'आपका UPI भुगतान विवरण';

  @override
  String get settings_upiSubtitle =>
      'जब ग्राहक अपना हिसाब चुकता करें तब डायनामिक QR कोड बनाने के लिए उपयोग किया जाता है।';

  @override
  String get settings_upiIdLabel => 'आपका UPI ID (VPA)';

  @override
  String get settings_upiNameLabel => 'प्राप्तकर्ता का नाम (वैकल्पिक)';

  @override
  String get settings_upiHelp => 'QR कोड छिपाने के लिए खाली छोड़ें।';

  @override
  String get settings_upiSaveBtn => 'UPI सेटिंग्स सेव करें';

  @override
  String get settings_upiSaved => 'UPI सेटिंग्स सेव हो गईं ✓';

  @override
  String get settings_accountTitle => 'खाता';

  @override
  String get settings_signedInAs => 'लॉगिन खाता';

  @override
  String get settings_backToDashboard => 'डैशबोर्ड पर वापस जाएं';

  @override
  String get theme_light => 'लाइट';

  @override
  String get theme_dark => 'डार्क';

  @override
  String get theme_system => 'सिस्टम';

  @override
  String get theme_lightDesc => 'पारंपरिक बही-खाता कागज़ और काली स्याही';

  @override
  String get theme_darkDesc => 'गहरा चारकोल लेज़र और मिंट रंग';

  @override
  String get theme_systemDesc => 'अपने डिवाइस की सेटिंग के अनुसार अपने आप';

  @override
  String get due_overdue => 'अतिदेय';

  @override
  String get due_today => 'आज देय';

  @override
  String get due_soon => 'शीघ्र देय';

  @override
  String get form_fullName => 'पूरा नाम';

  @override
  String get form_fullNamePlaceholder => 'राजेश कुमार';

  @override
  String get form_phone => 'फ़ोन नंबर (वैकल्पिक)';

  @override
  String get form_phonePlaceholder => '+91 98765 43210';

  @override
  String get form_phoneHelp =>
      'वैकल्पिक · 6-9 से शुरू होने वाला 10 अंकों का भारतीय मोबाइल नंबर।';

  @override
  String get form_phoneInvalid =>
      '6-9 से शुरू होने वाला सही 10 अंकों का भारतीय मोबाइल नंबर दर्ज करें';

  @override
  String get form_addContactTitle => 'नया संपर्क जोड़ें';

  @override
  String get form_addContactSubtitle =>
      'उधार और भुगतान लेन-देन दर्ज करने के लिए खाता बही में व्यक्ति जोड़ें।';

  @override
  String get form_createPerson => 'व्यक्ति जोड़ें';

  @override
  String get form_savePerson => 'बदलाव सेव करें';

  @override
  String get form_cancel => 'रद्द करें';

  @override
  String get form_deletePerson => 'व्यक्ति हटाएं';

  @override
  String get form_deletePersonWarning =>
      'यह व्यक्ति और इसके सभी खाता लेन-देन स्थायी रूप से हटा दिए जाएंगे।';

  @override
  String get common_cancel => 'रद्द करें';

  @override
  String get common_close => 'बंद करें';

  @override
  String get common_back => 'वापस';

  @override
  String get common_today => 'आज';

  @override
  String get common_yesterday => 'कल';

  @override
  String get common_loading => 'लोड हो रहा है…';

  @override
  String get queue_title => 'आज की फॉलो-अप लिस्ट';

  @override
  String get queue_subtitle => 'टूटे वादे या ओवरड्यू उधारी वाले ग्राहक';

  @override
  String get queue_empty => 'आज कोई पेंडिंग फॉलो-अप नहीं है! सब ठीक चल रहा है।';

  @override
  String get queue_brokenPromise => 'वादा टूटा';

  @override
  String get queue_remindedAgo => 'रिमाइंडर भेजा';

  @override
  String get queue_remindWhatsApp => 'व्हाट्सएप';

  @override
  String get queue_promise => 'वादा';

  @override
  String get queue_setPromise => 'तारीख तय करें';

  @override
  String get promise_title => 'पेमेंट का वादा';

  @override
  String get promise_subtitle => 'ग्राहक ने किस तारीख को हिसाब का वादा किया';

  @override
  String get promise_dateLabel => 'वादे की तारीख';

  @override
  String get promise_noteLabel => 'नोट (वैकल्पिक)';

  @override
  String get promise_save => 'वादा सेव करें';

  @override
  String get promise_clear => 'वादा हटाएं';

  @override
  String get reliability_title => 'विश्वसनीयता स्कोर';

  @override
  String get reliability_excellent => 'शानदार';

  @override
  String get reliability_moderate => 'मध्यम';

  @override
  String get reliability_risky => 'जोखिम';

  @override
  String get reliability_new => 'नया';

  @override
  String get reliability_onTime => 'समय पर';

  @override
  String get reliability_avgDays => 'औसत दिन';

  @override
  String get trash_title => 'ट्रैश और डिलीट किए गए आइटम';

  @override
  String get trash_subtitle => 'आइटम 30 दिनों के भीतर रीस्टोर किए जा सकते हैं';

  @override
  String get trash_empty => 'ट्रैश खाली है।';

  @override
  String get trash_restore => 'रीस्टोर करें';

  @override
  String get trash_purge => 'हमेशा के लिए हटाएं';

  @override
  String get trash_emptyBtn => 'ट्रैश खाली करें';

  @override
  String get trash_daysLeft => 'दिन बचे';

  @override
  String get undo_itemDeleted => 'आइटम ट्रैश में भेजा गया';

  @override
  String get undo_btn => 'वापस लें (Undo)';

  @override
  String get backup_title => 'डेटा बैकअप और माइग्रेशन';

  @override
  String get backup_exportBtn => 'बैकअप JSON डाउनलोड करें';

  @override
  String get backup_restoreTitle => 'बैकअप रीस्टोर करें';

  @override
  String get backup_restoreBtn => 'JSON रीस्टोर करें';

  @override
  String get backup_csvTitle => 'खाता CSV इम्पोर्ट करें';

  @override
  String get backup_csvBtn => 'CSV फाइल चुनें';

  @override
  String get backup_csvPreview => 'CSV प्रीव्यू';

  @override
  String get backup_csvCommit => 'लेनदेन इम्पोर्ट करें';

  @override
  String get calculator_title => 'कैलकुलेटर';

  @override
  String get calculator_subtitle => 'खाता राशि और कुल योग की गणना करें';

  @override
  String get calculator_useAsAmount => 'रकम के रूप में जोड़ें';

  @override
  String get calculator_history => 'इतिहास';

  @override
  String get calculator_clearHistory => 'इतिहास साफ़ करें';

  @override
  String get calculator_noHistory => 'कोई गणना नहीं';

  @override
  String get calculator_copied => 'कॉपी किया गया';

  @override
  String get calculator_openButton => 'कैलकुलेटर';

  @override
  String get calculator_copy => 'कॉपी';

  @override
  String get voice_title => 'वॉइस खाता';

  @override
  String get voice_subtitle =>
      'हिंदी या हिंग्लिश में बोलकर खाता प्रविष्टि दर्ज करें';

  @override
  String get voice_startRecording => 'बोलने के लिए टैप करें';

  @override
  String get voice_stopRecording => 'रोकने के लिए टैप करें';

  @override
  String get voice_listening => 'सुन रहे हैं… अब बोलें';

  @override
  String get voice_transcribing => 'आवाज़ पहचानी जा रही है…';

  @override
  String get voice_parsing => 'खाता विवरण समझा जा रहा है…';

  @override
  String get voice_quickVoiceTyping => 'बोलकर टाइप करें';

  @override
  String get voice_exampleHint =>
      'जैसे: \'रमेश १०० रुपये उधार २ चाय\' या \'सुरेश ५०० जमा\'';

  @override
  String get voice_previewTitle => 'पहचाना गया लेन-देन';

  @override
  String get voice_confirm => 'कन्फर्म करें और सेव करें';

  @override
  String get voice_saving => 'एंट्री सेव हो रही है…';

  @override
  String get voice_tryAgain => 'दोबारा बोलें';

  @override
  String get voice_customer => 'ग्राहक';

  @override
  String get voice_newCustomer => 'नया ग्राहक';

  @override
  String get voice_existingCustomer => 'मौजूदा ग्राहक';

  @override
  String get voice_customerNotFound =>
      'खाते में ग्राहक नहीं मिला। वॉइस एंट्री केवल मौजूदा ग्राहकों के लिए है।';

  @override
  String get voice_selectCustomer => 'मौजूदा ग्राहक चुनें';

  @override
  String get voice_changeCustomer => 'ग्राहक बदलें';

  @override
  String get voice_type => 'लेन-देन का प्रकार';

  @override
  String get voice_amount => 'राशि';

  @override
  String get voice_note => 'विवरण (नोट)';

  @override
  String get voice_transcript => 'बोला गया वाक्य';

  @override
  String get voice_manualFallback => 'या टेक्स्ट लिखकर दर्ज करें';

  @override
  String get voice_analyze => 'विश्लेषण करें';

  @override
  String get voice_success => 'खाता प्रविष्टि सफलतापूर्वक दर्ज हुई!';

  @override
  String get voice_consent_title => 'आवाज खाता सहमति';

  @override
  String get voice_consent_message =>
      'ऑडियो और ग्राहकों के नाम (50 तक) ट्रांसक्रिप्शन के लिए सुरक्षित रूप से भेजे जाएंगे। क्या आप सहमत हैं?';

  @override
  String get voice_consent_allow => 'अनुमति दें और जारी रखें';

  @override
  String get voice_consent_deny => 'अस्वीकार करें';

  @override
  String get voice_offline_message =>
      'आवाज के लिए इंटरनेट चाहिए। प्रविष्टि मैन्युअल रूप से जोड़ें।';

  @override
  String get voice_byo_key_title => 'Groq API कुंजी (वैकल्पिक)';

  @override
  String get voice_byo_key_desc =>
      'सीधे व्हिस्पर ट्रांसक्रिप्शन के लिए अपनी व्यक्तिगत Groq API कुंजी जोड़ें।';

  @override
  String get trash_confirm_purge_title => 'हमेशा के लिए हटाएं?';

  @override
  String get trash_confirm_purge_message =>
      'यह आइटम पुनर्प्राप्त नहीं किया जा सकता है। क्या आप सुनिश्चित हैं?';

  @override
  String get trash_confirm_empty_title => 'कचरा पेटी खाली करें?';

  @override
  String get trash_confirm_empty_message =>
      'कचरा पेटी की सभी वस्तुएं स्थायी रूप से हटा दी जाएंगी। इसे पूर्ववत नहीं किया जा सकता।';

  @override
  String get settle_split_half => '50% चुकता';

  @override
  String get settle_split_full => '100% चुकता';

  @override
  String get settle_qr_title => 'भुगतान के लिए UPI QR स्कैन करें';

  @override
  String get backup_subtitle =>
      'अपने खाता डेटा को सुरक्षित रखें या उपकरणों के बीच स्थानांतरित करें';

  @override
  String get backup_exportSubtitle => 'एन्क्रिप्टेड JSON बैकअप सहेजें';

  @override
  String get backup_restoreSubtitle =>
      'v1 या v2 JSON बैकअप से पुनर्स्थापित करें';

  @override
  String get backup_csvSubtitle => 'कागजी CSV से संपर्क और लेनदेन आयात करें';

  @override
  String get error_noPhone => 'संपर्क के लिए कोई फ़ोन नंबर सहेजा नहीं गया है';

  @override
  String get settings_saveGroqKey => 'Groq कुंजी सहेजें';

  @override
  String get settings_proxyUrl => 'वॉइस प्रॉक्सी URL (वैकल्पिक)';

  @override
  String get settings_proxyUrlHint => 'https://...';

  @override
  String get form_pickFromContacts => 'कॉन्टैक्ट्स से चुनें';

  @override
  String get form_contactsPermissionDenied =>
      'कॉन्टैक्ट्स की अनुमति नहीं मिली। आप विवरण मैन्युअल रूप से दर्ज कर सकते हैं।';

  @override
  String get form_choosePhoneNumber => 'फ़ोन नंबर चुनें';

  @override
  String get settings_languageSystem => 'फ़ोन की भाषा';

  @override
  String get whatsapp_chooseLanguage => 'WhatsApp संदेश की भाषा चुनें';

  @override
  String get settings_updatesTitle => 'ऐप संस्करण और अपडेट';

  @override
  String get settings_checkUpdates => 'GitHub पर अपडेट जांचें';

  @override
  String get glossary_title => 'खाता शब्दावली';

  @override
  String get glossary_youllGet =>
      'आपको लेने हैं = ग्राहक पर आपका उधार बाकी है।';

  @override
  String get glossary_advanceJama =>
      'जमा राशि (एडवांस) = ग्राहक ने आपको पहले से पैसे जमा किए हैं।';

  @override
  String get glossary_infoTooltip => 'खाता शब्द समझें';
}
