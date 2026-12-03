import 'dart:convert';
import 'dart:typed_data';
import 'package:excel/excel.dart';
import '../../core/dates.dart';
import '../../core/errors.dart';
import '../../core/ids.dart';
import '../../core/money.dart';
import '../../core/phone.dart';
import '../models/models.dart';
import '../repositories/entry_repository.dart';
import '../repositories/person_repository.dart';
import '../repositories/profile_repository.dart';
import '../repositories/promise_repository.dart';

class BackupImportResult {
  final int peopleCount;
  final int entriesCount;
  final int promisesCount;

  const BackupImportResult({
    required this.peopleCount,
    required this.entriesCount,
    required this.promisesCount,
  });
}

class CsvImportRow {
  final int line;
  final String name;
  final String? phone;
  final EntryType type;
  final int amountPaise;
  final String? note;
  final String? dueDate;
  final bool isValid;
  final String? error;

  const CsvImportRow({
    required this.line,
    required this.name,
    this.phone,
    required this.type,
    required this.amountPaise,
    this.note,
    this.dueDate,
    required this.isValid,
    this.error,
  });
}

class CsvImportPreview {
  final int totalRows;
  final int validCount;
  final int errorCount;
  final List<CsvImportRow> rows;

  const CsvImportPreview({
    required this.totalRows,
    required this.validCount,
    required this.errorCount,
    required this.rows,
  });
}

class BackupService {
  final PersonRepository _personRepo;
  final EntryRepository _entryRepo;
  final PromiseRepository _promiseRepo;
  final ProfileRepository _profileRepo;
  final Future<T> Function<T>(Future<T> Function() action)? runInTransaction;

  BackupService({
    required PersonRepository personRepository,
    required EntryRepository entryRepository,
    required PromiseRepository promiseRepository,
    required ProfileRepository profileRepository,
    this.runInTransaction,
  })  : _personRepo = personRepository,
        _entryRepo = entryRepository,
        _promiseRepo = promiseRepository,
        _profileRepo = profileRepository;

  // ==========================================
  // JSON BACKUP & RESTORE
  // ==========================================

  /// Exports full ledger data into version 1.0 JSON format.
  Future<String> exportJsonV1() async {
    final profile = await _profileRepo.getProfile();
    final people = await _personRepo.getAllActivePeople();
    final entries = await _entryRepo.getAllActiveEntries();
    final promises = await _promiseRepo.getAllPromises();

    final payload = {
      'version': '1.0',
      'exportedAt': DateTime.now().toIso8601String(),
      'profile': profile?.toJson() ?? {
        'id': 'default',
        'shopName': null,
        'upiId': null,
        'upiName': null,
      },
      'people': people.map((p) => p.toJson()).toList(),
      'entries': entries.map((e) => e.toJson()).toList(),
      'promises': promises.map((pr) => pr.toJson()).toList(),
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Imports JSON backup supporting both native v1 and web v2 schemas.
  ///
  /// Migrates `amountCents` to `amountPaise` seamlessly.
  Future<Result<BackupImportResult, DomainError>> importJson(String jsonText) async {
    dynamic parsed;
    try {
      parsed = jsonDecode(jsonText);
    } catch (e) {
      return Failure(ValidationError('Invalid JSON format: $e'));
    }

    if (parsed is! Map<String, dynamic>) {
      return const Failure(ValidationError('Invalid backup payload root.'));
    }

    final version = parsed['version']?.toString();
    if (version != '1.0' && version != 'chai_ledger_v1' && version != 'chai_ledger_backup_v2') {
      return Failure(
        ValidationError('Unsupported backup version: ${version ?? "unknown"}'),
      );
    }

    try {
      final result = runInTransaction != null
          ? await runInTransaction!(() => _performJsonImport(parsed))
          : await _performJsonImport(parsed);
      return Success(result);
    } catch (e) {
      return Failure(DatabaseError('Import failed: $e'));
    }
  }

  Future<BackupImportResult> _performJsonImport(Map<String, dynamic> parsed) async {
      // 1. Restore Profile if present
      if (parsed['profile'] is Map<String, dynamic>) {
        final profileMap = parsed['profile'] as Map<String, dynamic>;
        final profile = ProfileModel.fromJson(profileMap);
        await _profileRepo.saveProfile(profile);
      } else if (parsed['owner'] is Map<String, dynamic>) {
        // Web v2 schema has "owner" object
        final ownerMap = parsed['owner'] as Map<String, dynamic>;
        final profile = ProfileModel(
          id: 'default',
          shopName: ownerMap['shopName'] as String?,
          upiId: ownerMap['upiId'] as String?,
          upiName: ownerMap['upiName'] as String?,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
        await _profileRepo.saveProfile(profile);
      }

      // 2. Existing people mapping by phone and name
      final existingPeople = await _personRepo.getAllActivePeople();
      final byPhone = <String, PersonModel>{};
      final byName = <String, PersonModel>{};
      for (final p in existingPeople) {
        if (p.phone != null) byPhone[p.phone!] = p;
        byName[p.name.trim().toLowerCase()] = p;
      }

      final idMap = <String, String>{}; // importedId -> savedId
      int importedPeopleCount = 0;

      final peopleList = parsed['people'] as List<dynamic>? ?? [];
      for (final item in peopleList) {
        if (item is! Map<String, dynamic>) continue;
        final rawId = item['id']?.toString() ?? Ids.newId();
        final rawName = item['name']?.toString() ?? 'Contact';
        final rawPhone = item['phone']?.toString();
        final normPhone = PhoneUtils.normalizeIndianPhone(rawPhone);

        final existing = (normPhone != null ? byPhone[normPhone] : null) ??
            byName[rawName.trim().toLowerCase()];

        if (existing != null) {
          idMap[rawId] = existing.id;
        } else {
          final newId = Ids.newId();
          idMap[rawId] = newId;

          final person = PersonModel(
            id: newId,
            name: rawName.trim(),
            phone: normPhone,
            promiseDate: item['promiseDate']?.toString(),
            promiseNote: item['promiseNote']?.toString(),
            lastRemindedAt: item['lastRemindedAt'] != null
                ? DateTime.tryParse(item['lastRemindedAt'] as String)
                : null,
            createdAt: item['createdAt'] != null
                ? (DateTime.tryParse(item['createdAt'] as String) ?? DateTime.now())
                : DateTime.now(),
            updatedAt: DateTime.now(),
          );

          await _personRepo.insertPerson(person);
          if (normPhone != null) byPhone[normPhone] = person;
          byName[rawName.trim().toLowerCase()] = person;
          importedPeopleCount++;
        }
      }

      // 3. Restore entries with amountCents -> amountPaise migration
      int importedEntriesCount = 0;
      final entriesList = parsed['entries'] as List<dynamic>? ?? [];
      for (final item in entriesList) {
        if (item is! Map<String, dynamic>) continue;
        final oldPersonId = item['personId']?.toString() ?? '';
        final mappedPersonId = idMap[oldPersonId] ?? oldPersonId;

        // Verify person exists
        final personExists = await _personRepo.getPersonById(mappedPersonId);
        if (personExists == null) continue;

        // amountCents -> amountPaise migration
        final int amount = (item['amountPaise'] as num?)?.toInt() ??
            (item['amountCents'] as num?)?.toInt() ??
            0;
        if (amount <= 0 || amount > Money.maxPaise) continue;

        final entry = EntryModel(
          id: Ids.newId(),
          personId: mappedPersonId,
          type: EntryType.fromString(item['type']?.toString() ?? 'GAVE'),
          amountPaise: amount,
          note: item['note']?.toString(),
          dueDate: item['dueDate']?.toString(),
          createdAt: item['createdAt'] != null
              ? (DateTime.tryParse(item['createdAt'] as String) ?? DateTime.now())
              : DateTime.now(),
        );

        await _entryRepo.insertEntry(entry);
        importedEntriesCount++;
      }

      // 4. Restore promises
      int importedPromisesCount = 0;
      final promisesList = parsed['promises'] as List<dynamic>? ?? [];
      for (final item in promisesList) {
        if (item is! Map<String, dynamic>) continue;
        final oldPersonId = item['personId']?.toString() ?? '';
        final mappedPersonId = idMap[oldPersonId] ?? oldPersonId;

        final personExists = await _personRepo.getPersonById(mappedPersonId);
        if (personExists == null) continue;

        final promise = PromiseModel(
          id: Ids.newId(),
          personId: mappedPersonId,
          promiseDate: item['promiseDate']?.toString() ?? Dates.todayIst(),
          note: item['note']?.toString(),
          status: PromiseStatus.fromString(item['status']?.toString() ?? 'PENDING'),
          createdAt: item['createdAt'] != null
              ? (DateTime.tryParse(item['createdAt'] as String) ?? DateTime.now())
              : DateTime.now(),
        );

        await _promiseRepo.insertPromise(promise);
        importedPromisesCount++;
      }

      return BackupImportResult(
        peopleCount: importedPeopleCount,
        entriesCount: importedEntriesCount,
        promisesCount: importedPromisesCount,
      );
  }

  // ==========================================
  // CSV EXPORT & IMPORT (FORMULA SAFE)
  // ==========================================

  /// Sanitizes text to defend against CSV / Spreadsheet formula injection.
  ///
  /// If string starts with =, +, -, @, \t, or \r, prefixes with single quote (').
  static String sanitizeTextForCsv(String? value) {
    if (value == null || value.isEmpty) return '';
    if (RegExp(r'^\s*[=+\-@\t\r]').hasMatch(value)) {
      return "'$value";
    }
    return value;
  }

  /// Strips leading single quote escape when importing CSV formulas/escapes.
  static String stripCsvEscape(String value) {
    if (value.startsWith("'")) {
      return value.substring(1);
    }
    return value;
  }

  /// Wraps cell in RFC 4180 quotes.
  static String escapeCsvCell(dynamic val) {
    if (val == null) return '""';
    final str = val.toString();
    return '"${str.replaceAll('"', '""')}"';
  }

  /// Exports ledger statement CSV with UTF-8 BOM and formula neutralization.
  static String exportCsv({
    required PersonModel person,
    required List<EntryModel> entries,
    int? openingBalancePaise,
    ProfileModel? profile,
  }) {
    final active = entries.where((e) => !e.isDeleted).toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    final gaveTotal = active
        .where((e) => e.type == EntryType.gave)
        .fold<int>(0, (sum, e) => sum + e.amountPaise);
    final receivedTotal = active
        .where((e) => e.type == EntryType.received)
        .fold<int>(0, (sum, e) => sum + e.amountPaise);
    final balance = gaveTotal - receivedTotal;

    final lines = <String>[];

    // Summary metadata block
    final todayIst = Dates.todayIst();
    lines.add(escapeCsvCell('Ledger Statement: ${sanitizeTextForCsv(person.name)}'));
    lines.add(escapeCsvCell('Generated: $todayIst'));
    lines.add(
      '${escapeCsvCell("Total Given: ${Money.formatPaise(gaveTotal)}")},${escapeCsvCell("Total Received: ${Money.formatPaise(receivedTotal)}")}',
    );
    lines.add(escapeCsvCell('Net Balance: ${Money.formatPaise(balance)}'));

    if (openingBalancePaise != null) {
      lines.add(escapeCsvCell('Opening Balance: ${Money.formatPaise(openingBalancePaise)}'));
    }
    lines.add(''); // Blank separator row

    // Table Headers
    lines.add(
      [
        escapeCsvCell('Date (IST)'),
        escapeCsvCell('Type'),
        escapeCsvCell('Amount (INR)'),
        escapeCsvCell('Running Balance (INR)'),
        escapeCsvCell('Note'),
        escapeCsvCell('Due Date'),
        escapeCsvCell('Status'),
      ].join(','),
    );

    // Opening Balance Row
    int running = openingBalancePaise ?? 0;
    if (openingBalancePaise != null) {
      lines.add(
        [
          escapeCsvCell('-'),
          escapeCsvCell('OPENING_BALANCE'),
          escapeCsvCell('0.00'),
          escapeCsvCell(Money.formatPaise(running)),
          escapeCsvCell('Balance prior to selected date range'),
          escapeCsvCell('-'),
          escapeCsvCell('-'),
        ].join(','),
      );
    }

    // Chronological transaction rows
    for (final entry in active) {
      if (entry.type == EntryType.gave) {
        running += entry.amountPaise;
      } else {
        running -= entry.amountPaise;
      }

      final dateStr = Dates.formatDate(Dates.nowIst(entry.createdAt));
      final typeStr = entry.type == EntryType.gave ? 'Udhar (Gave)' : 'Received';
      final statusStr = entry.editedAt != null ? 'Edited' : 'Recorded';

      lines.add(
        [
          escapeCsvCell(dateStr),
          escapeCsvCell(typeStr),
          escapeCsvCell(Money.formatPaise(entry.amountPaise)),
          escapeCsvCell(Money.formatPaise(running)),
          escapeCsvCell(sanitizeTextForCsv(entry.note)),
          escapeCsvCell(entry.dueDate ?? '-'),
          escapeCsvCell(statusStr),
        ].join(','),
      );
    }

    // Prepend UTF-8 BOM (\uFEFF) for Microsoft Excel compatibility + CRLF
    return '\uFEFF${lines.join('\r\n')}\r\n';
  }

  /// Parses RFC 4180 CSV text and strips single-quote escapes.
  static CsvImportPreview importCsv(String csvText) {
    var text = csvText;
    if (text.startsWith('\uFEFF')) {
      text = text.substring(1);
    }

    final rawLines = text
        .split(RegExp(r'\r?\n'))
        .where((l) => l.trim().isNotEmpty)
        .toList();

    if (rawLines.isEmpty) {
      return const CsvImportPreview(
        totalRows: 0,
        validCount: 0,
        errorCount: 0,
        rows: [],
      );
    }

    final headerFields = _parseCsvLine(rawLines[0])
        .map((h) => h.toLowerCase().replaceAll(RegExp(r'[\s_\-]'), ''))
        .toList();

    int nameIdx = headerFields.indexWhere(
      (h) => ['name', 'customer', 'party', 'person', 'client'].contains(h),
    );
    int phoneIdx = headerFields.indexWhere(
      (h) => ['phone', 'mobile', 'contact', 'phonenumber'].contains(h),
    );
    int typeIdx = headerFields.indexWhere(
      (h) => ['type', 'entrytype', 'txntype', 'transactiontype'].contains(h),
    );
    int amountIdx = headerFields.indexWhere(
      (h) => ['amount', 'rupees', 'inr', 'value', 'paise'].contains(h),
    );
    int noteIdx = headerFields.indexWhere(
      (h) => ['note', 'description', 'details', 'item', 'remarks'].contains(h),
    );
    int dueIdx = headerFields.indexWhere(
      (h) => ['duedate', 'due', 'wada', 'repaymentdate'].contains(h),
    );

    if (nameIdx == -1) nameIdx = 0;
    if (typeIdx == -1) typeIdx = 1;
    if (amountIdx == -1) amountIdx = 2;

    final parsedRows = <CsvImportRow>[];

    for (int i = 1; i < rawLines.length; i++) {
      final lineNum = i + 1;
      final fields = _parseCsvLine(rawLines[i]);

      final rawName = (nameIdx < fields.length ? fields[nameIdx] : '').trim();
      final cleanName = stripCsvEscape(rawName);

      final rawPhone = (phoneIdx != -1 && phoneIdx < fields.length ? fields[phoneIdx] : '').trim();
      final cleanPhone = stripCsvEscape(rawPhone);

      final rawType = (typeIdx < fields.length ? fields[typeIdx] : '').trim();
      final rawAmt = (amountIdx < fields.length ? fields[amountIdx] : '').trim();
      final rawNote = (noteIdx != -1 && noteIdx < fields.length ? fields[noteIdx] : '').trim();
      final cleanNote = stripCsvEscape(rawNote);

      final rawDue = (dueIdx != -1 && dueIdx < fields.length ? fields[dueIdx] : '').trim();

      if (cleanName.isEmpty) {
        parsedRows.add(
          CsvImportRow(
            line: lineNum,
            name: '(Empty)',
            type: EntryType.gave,
            amountPaise: 0,
            isValid: false,
            error: 'Name is required.',
          ),
        );
        continue;
      }

      final type = EntryType.tryFromString(rawType);
      if (type == null) {
        parsedRows.add(
          CsvImportRow(
            line: lineNum,
            name: cleanName,
            type: EntryType.gave,
            amountPaise: 0,
            isValid: false,
            error: 'Invalid entry type: "$rawType". Expected Udhar/GAVE or Jama/RECEIVED.',
          ),
        );
        continue;
      }

      int paise = 0;
      try {
        paise = Money.parsePaise(rawAmt);
      } catch (e) {
        parsedRows.add(
          CsvImportRow(
            line: lineNum,
            name: cleanName,
            type: type,
            amountPaise: 0,
            isValid: false,
            error: 'Invalid amount: "$rawAmt".',
          ),
        );
        continue;
      }

      final normPhone = cleanPhone.isNotEmpty ? PhoneUtils.normalizeIndianPhone(cleanPhone) : null;
      String? validDue;
      if (rawDue.isNotEmpty && Dates.isValidDateString(rawDue)) {
        validDue = rawDue;
      }

      parsedRows.add(
        CsvImportRow(
          line: lineNum,
          name: cleanName,
          phone: normPhone ?? (cleanPhone.isNotEmpty ? cleanPhone : null),
          type: type,
          amountPaise: paise,
          note: cleanNote.isNotEmpty ? cleanNote : null,
          dueDate: validDue,
          isValid: true,
        ),
      );
    }

    final validCount = parsedRows.where((r) => r.isValid).length;
    final errorCount = parsedRows.where((r) => !r.isValid).length;

    return CsvImportPreview(
      totalRows: parsedRows.length,
      validCount: validCount,
      errorCount: errorCount,
      rows: parsedRows,
    );
  }

  /// Parses CSV text and returns a validation preview.
  CsvImportPreview parseCsv(String csvText) => importCsv(csvText);

  /// Commits valid rows from a CSV preview into the ledger database.
  Future<Result<int, DomainError>> commitCsvImport(CsvImportPreview preview) async {
    try {
      final existingPeople = await _personRepo.getAllActivePeople();
      final byPhone = <String, PersonModel>{};
      final byName = <String, PersonModel>{};
      for (final p in existingPeople) {
        if (p.phone != null) byPhone[p.phone!] = p;
        byName[p.name.trim().toLowerCase()] = p;
      }

      int insertedCount = 0;
      for (final row in preview.rows) {
        if (!row.isValid) continue;

        PersonModel? person;
        if (row.phone != null && byPhone.containsKey(row.phone!)) {
          person = byPhone[row.phone!];
        } else if (byName.containsKey(row.name.trim().toLowerCase())) {
          person = byName[row.name.trim().toLowerCase()];
        }

        if (person == null) {
          final now = DateTime.now();
          person = PersonModel(
            id: Ids.newId(),
            name: row.name.trim(),
            phone: row.phone,
            createdAt: now,
            updatedAt: now,
          );
          await _personRepo.insertPerson(person);
          if (row.phone != null) byPhone[row.phone!] = person;
          byName[row.name.trim().toLowerCase()] = person;
        }

        final entry = EntryModel(
          id: Ids.newId(),
          personId: person.id,
          type: row.type,
          amountPaise: row.amountPaise,
          note: row.note,
          dueDate: row.dueDate,
          createdAt: DateTime.now(),
        );
        await _entryRepo.insertEntry(entry);
        insertedCount++;
      }

      return Success(insertedCount);
    } catch (e) {
      return Failure(DatabaseError('CSV commit failed: $e'));
    }
  }

  /// Parses RFC 4180 single line handling quotes.
  static List<String> _parseCsvLine(String line) {
    final result = <String>[];
    final cur = StringBuffer();
    bool insideQuote = false;

    for (int i = 0; i < line.length; i++) {
      final char = line[i];

      if (char == '"') {
        if (insideQuote && i + 1 < line.length && line[i + 1] == '"') {
          cur.write('"');
          i++; // Skip escaped quote
        } else {
          insideQuote = !insideQuote;
        }
      } else if (char == ',' && !insideQuote) {
        result.add(cur.toString().trim());
        cur.clear();
      } else {
        cur.write(char);
      }
    }
    result.add(cur.toString().trim());
    return result;
  }

  // ==========================================
  // UNIFIED XLSX EXPORT & IMPORT
  // ==========================================

  /// Exports Profile, Contacts, and Entries into a multi-sheet .xlsx workbook.
  Future<Uint8List> exportXlsx() async {
    final profile = await _profileRepo.getProfile();
    final people = await _personRepo.getAllActivePeople();
    final entries = await _entryRepo.getAllActiveEntries();
    final peopleById = {for (final p in people) p.id: p};

    final excel = Excel.createExcel();
    final entriesSheet = excel['Entries'];
    entriesSheet.appendRow([
      TextCellValue('Date (IST)'),
      TextCellValue('Customer Name'),
      TextCellValue('Phone'),
      TextCellValue('Type'),
      TextCellValue('Amount (INR)'),
      TextCellValue('Note'),
      TextCellValue('Due Date'),
    ]);

    for (final e in entries) {
      final person = peopleById[e.personId];
      entriesSheet.appendRow([
        TextCellValue(Dates.formatDate(Dates.nowIst(e.createdAt))),
        TextCellValue(person?.name ?? 'Contact'),
        TextCellValue(person?.phone ?? ''),
        TextCellValue(e.type.value),
        TextCellValue(Money.formatPaise(e.amountPaise)),
        TextCellValue(e.note ?? ''),
        TextCellValue(e.dueDate ?? ''),
      ]);
    }

    final contactsSheet = excel['Contacts'];
    contactsSheet.appendRow([
      TextCellValue('Name'),
      TextCellValue('Phone'),
      TextCellValue('Promise Date'),
      TextCellValue('Promise Note'),
      TextCellValue('Last Reminded'),
    ]);
    for (final p in people) {
      contactsSheet.appendRow([
        TextCellValue(p.name),
        TextCellValue(p.phone ?? ''),
        TextCellValue(p.promiseDate ?? ''),
        TextCellValue(p.promiseNote ?? ''),
        TextCellValue(p.lastRemindedAt != null ? Dates.formatDate(Dates.nowIst(p.lastRemindedAt)) : ''),
      ]);
    }

    final profileSheet = excel['Profile'];
    profileSheet.appendRow([
      TextCellValue('Shop Name'),
      TextCellValue('UPI ID'),
      TextCellValue('UPI Name'),
    ]);
    profileSheet.appendRow([
      TextCellValue(profile?.shopName ?? 'Personal Khata'),
      TextCellValue(profile?.upiId ?? ''),
      TextCellValue(profile?.upiName ?? ''),
    ]);

    excel.delete('Sheet1');
    final bytes = excel.encode();
    if (bytes == null) {
      throw StateError('Failed to encode XLSX workbook');
    }
    return Uint8List.fromList(bytes);
  }

  static String _cellStr(List<Data?> row, int idx) {
    if (idx >= row.length) return '';
    return row[idx]?.value?.toString().trim() ?? '';
  }

  /// Parses and validates the Entries sheet of an .xlsx file for import preview.
  static CsvImportPreview previewXlsx(Uint8List bytes) {
    final excel = Excel.decodeBytes(bytes);
    final sheet = excel.tables['Entries'] ??
        (excel.tables.isNotEmpty ? excel.tables.values.first : null);
    if (sheet == null || sheet.rows.isEmpty) {
      return const CsvImportPreview(totalRows: 0, validCount: 0, errorCount: 0, rows: []);
    }

    final parsedRows = <CsvImportRow>[];
    int validCount = 0;
    int errorCount = 0;

    for (int i = 0; i < sheet.rows.length; i++) {
      final row = sheet.rows[i];
      if (row.every((c) => c?.value == null || c!.value.toString().trim().isEmpty)) {
        continue;
      }

      final c0 = _cellStr(row, 0).toLowerCase();
      if (i == 0 && (c0.contains('date') || c0.contains('name') || c0.contains('customer'))) {
        continue;
      }

      // Columns: 0=Date, 1=Customer Name, 2=Phone, 3=Type, 4=Amount, 5=Note, 6=Due Date
      final name = _cellStr(row, 1);
      final rawPhone = _cellStr(row, 2);
      final rawType = _cellStr(row, 3).toUpperCase();
      final rawAmount = _cellStr(row, 4);
      final note = _cellStr(row, 5);
      final rawDue = _cellStr(row, 6);

      String? error;
      if (name.isEmpty) error = 'Missing customer name';

      final normPhone = rawPhone.isEmpty ? null : PhoneUtils.normalizeIndianPhone(rawPhone);
      if (error == null && rawPhone.isNotEmpty && normPhone == null) {
        error = 'Invalid phone: $rawPhone';
      }

      EntryType type = EntryType.gave;
      if (error == null) {
        if (rawType == 'GAVE' || rawType == 'UDHAR' || rawType == 'DEBIT') {
          type = EntryType.gave;
        } else if (rawType == 'RECEIVED' || rawType == 'JAMA' || rawType == 'CREDIT') {
          type = EntryType.received;
        } else {
          error = 'Invalid type: $rawType';
        }
      }

      int amountPaise = 0;
      if (error == null) {
        try {
          amountPaise = Money.parsePaise(rawAmount.replaceAll(',', ''));
          if (amountPaise > Money.maxPaise) {
            error = 'Amount exceeds limit';
          }
        } catch (e) {
          error = 'Invalid amount: $rawAmount';
        }
      }

      String? dueDate;
      if (error == null && rawDue.isNotEmpty && rawDue != '-') {
        if (Dates.isValidDateString(rawDue)) {
          dueDate = rawDue;
        } else {
          error = 'Invalid due date: $rawDue';
        }
      }

      final isValid = error == null;
      if (isValid) {
        validCount++;
      } else {
        errorCount++;
      }

      parsedRows.add(CsvImportRow(
        line: i + 1,
        name: name,
        phone: normPhone,
        type: type,
        amountPaise: amountPaise,
        note: note.isEmpty ? null : note,
        dueDate: dueDate,
        isValid: isValid,
        error: error,
      ));
    }

    return CsvImportPreview(
      totalRows: parsedRows.length,
      validCount: validCount,
      errorCount: errorCount,
      rows: parsedRows,
    );
  }

  /// Imports Profile, Contacts, and Entries from an .xlsx workbook atomically.
  Future<Result<BackupImportResult, DomainError>> importXlsx(Uint8List bytes) async {
    try {
      final result = runInTransaction != null
          ? await runInTransaction!(() => _performXlsxImport(bytes))
          : await _performXlsxImport(bytes);
      return Success(result);
    } catch (e) {
      return Failure(DatabaseError('XLSX import failed: $e'));
    }
  }

  Future<BackupImportResult> _performXlsxImport(Uint8List bytes) async {
    final excel = Excel.decodeBytes(bytes);

    final profileSheet = excel.tables['Profile'];
    if (profileSheet != null && profileSheet.rows.length > 1) {
      final row = profileSheet.rows[1];
      final shopName = _cellStr(row, 0);
      final upiId = _cellStr(row, 1);
      final upiName = _cellStr(row, 2);
      await _profileRepo.saveProfile(ProfileModel(
        id: 'default',
        shopName: shopName.isEmpty ? 'Personal Khata' : shopName,
        upiId: upiId.isEmpty ? null : upiId,
        upiName: upiName.isEmpty ? null : upiName,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ));
    }

    final existingPeople = await _personRepo.getAllActivePeople();
    final byPhone = <String, PersonModel>{};
    final byName = <String, PersonModel>{};
    for (final p in existingPeople) {
      if (p.phone != null) byPhone[p.phone!] = p;
      byName[p.name.trim().toLowerCase()] = p;
    }

    int importedPeopleCount = 0;
    final contactsSheet = excel.tables['Contacts'];
    if (contactsSheet != null) {
      for (int i = 1; i < contactsSheet.rows.length; i++) {
        final row = contactsSheet.rows[i];
        final name = _cellStr(row, 0);
        if (name.isEmpty) continue;
        final rawPhone = _cellStr(row, 1);
        final normPhone = rawPhone.isEmpty ? null : PhoneUtils.normalizeIndianPhone(rawPhone);
        final existing = (normPhone != null ? byPhone[normPhone] : null) ??
            byName[name.toLowerCase()];
        if (existing != null) continue;

        final promiseDate = _cellStr(row, 2);
        final promiseNote = _cellStr(row, 3);
        final now = DateTime.now();
        final person = PersonModel(
          id: Ids.newId(),
          name: name,
          phone: normPhone,
          promiseDate: Dates.isValidDateString(promiseDate) ? promiseDate : null,
          promiseNote: promiseNote.isEmpty ? null : promiseNote,
          createdAt: now,
          updatedAt: now,
        );
        await _personRepo.insertPerson(person);
        if (normPhone != null) byPhone[normPhone] = person;
        byName[name.toLowerCase()] = person;
        importedPeopleCount++;
      }
    }

    final preview = previewXlsx(bytes);
    int importedEntriesCount = 0;
    for (final row in preview.rows) {
      if (!row.isValid) continue;
      PersonModel? person = (row.phone != null ? byPhone[row.phone!] : null) ??
          byName[row.name.trim().toLowerCase()];
      if (person == null) {
        final now = DateTime.now();
        person = PersonModel(
          id: Ids.newId(),
          name: row.name.trim(),
          phone: row.phone,
          createdAt: now,
          updatedAt: now,
        );
        await _personRepo.insertPerson(person);
        if (row.phone != null) byPhone[row.phone!] = person;
        byName[row.name.trim().toLowerCase()] = person;
        importedPeopleCount++;
      }

      await _entryRepo.insertEntry(EntryModel(
        id: Ids.newId(),
        personId: person.id,
        type: row.type,
        amountPaise: row.amountPaise,
        note: row.note,
        dueDate: row.dueDate,
        createdAt: DateTime.now(),
      ));
      importedEntriesCount++;
    }

    return BackupImportResult(
      peopleCount: importedPeopleCount,
      entriesCount: importedEntriesCount,
      promisesCount: 0,
    );
  }
}
