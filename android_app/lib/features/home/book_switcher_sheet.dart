import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme.dart';
import '../models/ui_models.dart';
import '../providers.dart';

/// Bottom sheet to switch between separate ledger books, create new books, rename, or delete.
class BookSwitcherSheet extends ConsumerWidget {
  const BookSwitcherSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const BookSwitcherSheet(),
    );
  }

  Future<void> _promptCreateBook(BuildContext context, WidgetRef ref) async {
    final created = await showDialog<String>(
      context: context,
      builder: (_) => const _BookNameDialog(
        title: 'New Ledger Book',
        hintText: 'e.g. Shop, Friends, Trip',
        confirmLabel: 'Create',
        fieldKey: Key('new_book_name_field'),
        confirmKey: Key('confirm_create_book'),
      ),
    );

    if (created != null && created.isNotEmpty) {
      await ref.read(booksProvider.notifier).createBook(created);
      if (context.mounted) Navigator.pop(context);
    }
  }

  Future<void> _promptRenameBook(BuildContext context, WidgetRef ref, BookItem book) async {
    final renamed = await showDialog<String>(
      context: context,
      builder: (_) => _BookNameDialog(
        title: 'Rename Book',
        initialValue: book.name,
        confirmLabel: 'Save',
      ),
    );

    if (renamed != null && renamed.isNotEmpty) {
      await ref.read(booksProvider.notifier).renameBook(book.id, renamed);
    }
  }

  Future<void> _confirmDeleteBook(BuildContext context, WidgetRef ref, BookItem book) async {
    final colors = Theme.of(context).extension<KhataColors>() ?? KhataColors.light;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete "${book.name}"?'),
        content: const Text(
          'All contacts and entries inside this book will be permanently deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: colors.debit, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(booksProvider.notifier).deleteBook(book.id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).extension<KhataColors>() ?? KhataColors.light;
    final books = ref.watch(booksProvider);
    final activeBookId = ref.watch(profileProvider).activeBookId;

    return Material(
      color: colors.surface,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.rule,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Ledger Books',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: colors.ink),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            for (final book in books)
              ListTile(
                key: Key('book_tile_${book.id}'),
                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                leading: Icon(
                  book.id == activeBookId ? Icons.menu_book : Icons.menu_book_outlined,
                  color: book.id == activeBookId ? colors.focus : colors.ink.withAlpha(160),
                ),
                title: Text(
                  book.name,
                  style: TextStyle(
                    fontWeight: book.id == activeBookId ? FontWeight.bold : FontWeight.w500,
                    color: book.id == activeBookId ? colors.focus : colors.ink,
                  ),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: Icon(Icons.edit_outlined, size: 18, color: colors.ink.withAlpha(150)),
                      tooltip: 'Rename',
                      onPressed: () => _promptRenameBook(context, ref, book),
                    ),
                    if (book.id != 'default' && books.length > 1)
                      IconButton(
                        icon: Icon(Icons.delete_outline, size: 18, color: colors.debit),
                        tooltip: 'Delete',
                        onPressed: () => _confirmDeleteBook(context, ref, book),
                      ),
                  ],
                ),
                onTap: () async {
                  HapticFeedback.selectionClick();
                  await ref.read(booksProvider.notifier).switchBook(book.id);
                  if (context.mounted) Navigator.pop(context);
                },
              ),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('add_new_book_btn'),
              onPressed: () => _promptCreateBook(context, ref),
              style: FilledButton.styleFrom(
                backgroundColor: colors.ink,
                foregroundColor: colors.paper,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.add),
              label: const Text('New Book'),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _BookNameDialog extends StatefulWidget {
  final String title;
  final String? initialValue;
  final String? hintText;
  final String confirmLabel;
  final Key? fieldKey;
  final Key? confirmKey;

  const _BookNameDialog({
    required this.title,
    this.initialValue,
    this.hintText,
    required this.confirmLabel,
    this.fieldKey,
    this.confirmKey,
  });

  @override
  State<_BookNameDialog> createState() => _BookNameDialogState();
}

class _BookNameDialogState extends State<_BookNameDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        key: widget.fieldKey,
        controller: _controller,
        autofocus: true,
        maxLength: 40,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(
          labelText: 'Book name',
          hintText: widget.hintText,
          border: const OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: widget.confirmKey,
          onPressed: () {
            final name = _controller.text.trim();
            if (name.isNotEmpty) Navigator.pop(context, name);
          },
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
