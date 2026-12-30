import 'package:family_budget/core/api/api_exception.dart';
import 'package:family_budget/core/services/notification_service.dart';
import 'package:family_budget/core/utils/extensions.dart';
import 'package:family_budget/core/utils/money_input.dart';
import 'package:family_budget/features/account/models/account.dart';
import 'package:family_budget/features/account/models/currency.dart';
import 'package:family_budget/features/account/providers/account_pod.dart';
import 'package:family_budget/features/account/widgets/account_picker.dart';
import 'package:family_budget/features/account/widgets/create_or_edit_account_sheet.dart';
import 'package:family_budget/features/category/models/category.dart';
import 'package:family_budget/features/category/models/category_type.dart';
import 'package:family_budget/features/category/providers/category_pod.dart';
import 'package:family_budget/features/category/widgets/category_picker.dart';
import 'package:family_budget/features/category/widgets/create_or_edit_category_sheet.dart';
import 'package:family_budget/features/transaction/models/transaction.dart';
import 'package:family_budget/features/transaction/models/transaction_type.dart';
import 'package:family_budget/features/transaction/providers/transaction_pod.dart';
import 'package:family_budget/shared/widgets/picker_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _sheetShape = RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20)));

/// Opens the form. A new record goes to [accountId] when it is opened from the screen of an account.
Future<void> showTransactionSheet(
  BuildContext context, {
  Transaction? transaction,
  TransactionType type = TransactionType.expense,
  int? accountId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    // A swipe closes the sheet past PopScope and would lose the entered data without a question.
    enableDrag: false,
    shape: _sheetShape,
    builder: (context) => CreateOrEditTransactionSheet(transaction: transaction, initialType: type, initialAccountId: accountId),
  );
}

class CreateOrEditTransactionSheet extends ConsumerStatefulWidget {
  final Transaction? transaction;
  final TransactionType initialType;
  final int? initialAccountId;

  const CreateOrEditTransactionSheet({
    super.key,
    this.transaction,
    this.initialType = TransactionType.expense,
    this.initialAccountId,
  });

  @override
  ConsumerState<CreateOrEditTransactionSheet> createState() => _CreateOrEditTransactionSheetState();
}

class _CreateOrEditTransactionSheetState extends ConsumerState<CreateOrEditTransactionSheet> {
  static const _gap = SizedBox(height: 16);
  static const _recentCategoryCount = 3;

  /// Limits of the API.
  static const _maxAmount = 2147483647;
  static const _maxDescriptionLength = 255;
  static const _checkTimeout = Duration(seconds: 10);

  final _formKey = GlobalKey<FormState>();
  final _amountFocus = FocusNode();
  final _targetAmountFocus = FocusNode();
  final _descriptionController = TextEditingController();
  final _amountController = TextEditingController();
  final _targetAmountController = TextEditingController();

  late TransactionType _type = widget.transaction?.type ?? widget.initialType;
  late int? _accountId = widget.transaction?.accountId ?? widget.initialAccountId;
  late int? _targetAccountId = widget.transaction?.targetAccountId;
  late int? _categoryId = widget.transaction?.categoryId;

  /// Null until the user picks another day: then the server keeps the date or uses the current time.
  DateTime? _date;

  late final Object _initialInput;

  bool _wasSubmitted = false;
  bool _isSaving = false;
  bool _isChecking = false;
  bool _isDeleting = false;
  String? _error;

  /// The record that was sent but got no answer, and what was in the list before it.
  ({TransactionDraft draft, Set<int> knownIds})? _unconfirmed;

  bool get _isEditing => widget.transaction != null;
  bool get _isBusy => _isSaving || _isDeleting;
  bool get _isTransfer => _type == TransactionType.transfer;

  /// What would be lost on closing. The type and the account of a new record are only defaults.
  Object get _input => (
    _amountController.text,
    _targetAmountController.text,
    _descriptionController.text,
    _categoryId,
    _date,
    _isEditing ? (_type, _accountId, _targetAccountId) : null,
  );

  @override
  void initState() {
    super.initState();
    final tx = widget.transaction;
    if (tx != null) {
      _amountController.text = formatAmountInput(tx.amount);
      _targetAmountController.text = tx.targetAmount == null ? '' : formatAmountInput(tx.targetAmount!);
      _descriptionController.text = tx.description ?? '';
    }
    _initialInput = _input;
  }

  @override
  void dispose() {
    _amountFocus.dispose();
    _targetAmountFocus.dispose();
    _descriptionController.dispose();
    _amountController.dispose();
    _targetAmountController.dispose();
    super.dispose();
  }

  Future<void> _submit({required Account? account, required Account? targetAccount, required Category? category}) async {
    setState(() => _wasSubmitted = true);
    final invalidFields = _formKey.currentState!.validateGranularly();
    if (invalidFields.isNotEmpty) {
      _showFirstError(invalidFields);
      return;
    }

    // A value of a hidden field must not reach the server.
    final target = _isTransfer ? targetAccount : null;
    final hasTargetAmount = target != null && target.currency != account!.currency;
    final amount = parseAmount(_amountController.text)!;
    // In the same currency the whole amount arrives, and the API needs it in every transfer.
    final targetAmount = target == null ? null : (hasTargetAmount ? parseAmount(_targetAmountController.text) : amount);
    final categoryId = _isTransfer ? null : category?.id;
    final description = _descriptionController.text.trim();
    final previous = widget.transaction;
    final draft = (
      type: _type,
      amount: amount,
      currency: account!.currency,
      accountId: account.id,
      categoryId: categoryId,
      targetAccountId: target?.id,
      targetAmount: targetAmount,
      description: description,
      occurredAt: _date,
    );

    setState(() {
      _isSaving = true;
      _error = null;
    });

    if (_unconfirmed != null && !await _canSendAgain(draft)) {
      if (mounted) setState(() => _isSaving = false);
      return;
    }
    if (!mounted) return;
    final knownIds = ref.read(familyTransactionProvider).value?.map((tx) => tx.id).toSet();

    try {
      final notifier = ref.read(transactionProvider(account.id).notifier);
      if (previous == null) {
        await notifier.createTransaction(
          type: _type,
          amount: amount,
          currency: account.currency,
          categoryId: categoryId,
          targetAccountId: target?.id,
          targetAmount: targetAmount,
          targetCurrency: target?.currency,
          description: description,
          occurredAt: _date,
        );
      } else {
        await notifier.updateTransaction(
          previous: previous,
          type: _type,
          amount: amount,
          currency: account.currency,
          categoryId: categoryId,
          targetAccountId: target?.id,
          targetAmount: targetAmount,
          targetCurrency: target?.currency,
          description: description,
          occurredAt: _date,
        );
      }

      if (mounted) _finish(previous == null ? _type.addedMessage : 'Зміни збережено');
    } catch (e) {
      if (previous == null && knownIds != null && isUnanswered(e)) {
        _unconfirmed = (draft: draft, knownIds: knownIds);
        await _checkUnconfirmed();
      } else if (mounted) {
        setState(() => _error = _describeError(e, isNew: previous == null));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  /// Without an answer the record may still be saved, and adding it again would make a duplicate.
  Future<void> _checkUnconfirmed() async {
    switch (await _isUnconfirmedSaved()) {
      case true:
        _finish(_unconfirmed!.draft.type.addedMessage);
      case false:
        setState(() => _error = 'Сервер не відповів. У списку цього запису поки немає, спробуй ще раз.');
      case null:
        break;
    }
  }

  /// Looks for the previous attempt before sending the next one.
  Future<bool> _canSendAgain(TransactionDraft draft) async {
    final isSaved = await _isUnconfirmedSaved();
    if (isSaved == null) return false;

    final sent = _unconfirmed!.draft;
    _unconfirmed = null;
    if (!isSaved) return true;

    if (sent == draft) {
      _finish(sent.type.addedMessage);
    } else {
      final amount = sent.amount.toMoney(sent.currency);
      setState(() => _error = 'Попередній запис на $amount уже збережено. Натисни ще раз, якщо це окремий запис.');
    }
    return false;
  }

  /// Null when it is still unknown (the form says so) or the form is gone.
  Future<bool?> _isUnconfirmedSaved() async {
    final (:draft, :knownIds) = _unconfirmed!;
    if (!mounted) return null;

    setState(() => _isChecking = true);
    try {
      final isSaved = await ref.read(familyTransactionProvider.notifier).isSaved(draft, knownIds).timeout(_checkTimeout);
      return mounted ? isSaved : null;
    } catch (_) {
      // The repository has already logged the error.
      if (mounted) {
        setState(
          () => _error = 'Сервер не відповів, тож невідомо, чи запис збережено. Спробуй ще раз: спершу форма пошукає його у списку.',
        );
      }
      return null;
    } finally {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  /// The keyboard or a large font can hide the field, and then the button seems broken.
  void _showFirstError(Set<FormFieldState<Object?>> fields) {
    double topOf(FormFieldState<Object?> field) => (field.context.findRenderObject()! as RenderBox).localToGlobal(Offset.zero).dy;
    final first = fields.reduce((a, b) => topOf(a) <= topOf(b) ? a : b);

    if (first is FormFieldState<String>) {
      (_validateAmount(_amountController.text) != null ? _amountFocus : _targetAmountFocus).requestFocus();
    } else {
      FocusManager.instance.primaryFocus?.unfocus();
    }

    // The text of the error takes its place only in the next frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!first.mounted) return;
      Scrollable.ensureVisible(
        first.context,
        alignment: 0.5,
        duration: MediaQuery.disableAnimationsOf(first.context) ? Duration.zero : const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _delete(Transaction transaction) async {
    final category = _findCategory(ref.read(categoryProvider).value ?? [], transaction.categoryId);
    final title = transaction.type == TransactionType.transfer ? 'Переказ' : category?.name ?? 'Без категорії';
    final isConfirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(transaction.type.deleteQuestion),
        content: Text('$title, ${transaction.amount.toMoney(transaction.currency)}. Відновити запис не вийде.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Залишити')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            child: const Text('Видалити'),
          ),
        ],
      ),
    );
    if (isConfirmed != true || !mounted) return;

    setState(() {
      _isDeleting = true;
      _error = null;
    });

    try {
      await ref.read(transactionProvider(transaction.accountId).notifier).deleteTransaction(transaction);
      if (mounted) _finish('Запис видалено');
    } catch (e) {
      if (mounted) setState(() => _error = _describeError(e, isNew: false));
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  void _finish(String message) {
    ref.read(notificationServiceProvider).showSuccess(context: context, title: message);
    Navigator.pop(context);
  }

  /// The technical details are already in the log of the repository.
  String _describeError(Object error, {required bool isNew}) {
    // Without an answer it is unknown whether the server has saved the record.
    if (isUnanswered(error)) {
      return isNew
          ? 'Сервер не відповів. Перевір, чи немає цього запису в списку, перш ніж додавати ще раз.'
          : 'Сервер не відповів. Перевір інтернет і спробуй ще раз.';
    }
    final code = (error as ApiException).code as int;
    if (code == 404) return 'Цього запису вже немає. Можливо, його видалив хтось із сім\'ї.';
    if (code == 403) return 'Немає доступу до цього запису або рахунку.';
    if (code >= 500) return 'Сервер зараз не працює. Введене залишиться у формі, спробуй трохи згодом.';
    return 'Сервер не прийняв запис. Перевір суму, рахунок, категорію й дату.';
  }

  /// Every way to close the form comes here. During a request the form stays, so that its result is seen.
  Future<void> _close() async {
    if (_isBusy) return;
    if (_input != _initialInput) {
      final isConfirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Закрити без збереження?'),
          content: const Text('Введене буде втрачено.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Закрити')),
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Продовжити запис')),
          ],
        ),
      );
      if (isConfirmed != true) return;
    }
    if (mounted) Navigator.pop(context);
  }

  String? _validateAmount(String? text) {
    if (text == null || text.trim().isEmpty) return 'Введи суму';
    final amount = parseAmount(text);
    if (amount == null) return 'Не схоже на суму. Приклад: 1250,50';
    if (amount > _maxAmount) return 'Завелика сума. Найбільша: 21 474 836,47';
    return amount == 0 ? 'Сума має бути більшою за нуль' : null;
  }

  /// The categories of the latest records of the same type, so that income does not mix with expenses.
  List<int> _recentCategoryIds() {
    final transactions = ref.watch(familyTransactionProvider).value ?? [];
    return {
      for (final tx in transactions)
        if (tx.type == _type) ?tx.categoryId,
    }.take(_recentCategoryCount).toList();
  }

  DateTime get _shownDate => _date ?? widget.transaction?.date ?? DateTime.now();

  Future<bool> _pickDate() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final now = DateTime.now();
    final shown = _shownDate;
    final day = await showDatePicker(
      context: context,
      initialDate: shown.isAfter(now) ? now : shown,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (day == null || !mounted || DateUtils.isSameDay(day, shown)) return false;

    // Only the day changes. The time keeps the order of records within it and never points to the future.
    final time = widget.transaction?.date ?? now;
    final date = DateTime(day.year, day.month, day.day, time.hour, time.minute, time.second);
    setState(() => _date = date.isAfter(now) ? now : date);
    return true;
  }

  Category? _findCategory(List<Category> categories, int? id) {
    if (id == null) return null;
    final found = [...categories, ...categories.expand((c) => c.children)].where((c) => c.id == id).firstOrNull;
    // An old record may keep a category that is no longer in the list.
    return found ?? (widget.transaction?.categoryId == id ? widget.transaction?.category : null);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accountsState = ref.watch(accountProvider);
    final categoriesState = ref.watch(categoryProvider);
    final recentCategoryIds = _recentCategoryIds();

    final accounts = accountsState.value ?? [];
    final categoryType = _type.categoryType;
    // The server accepts only a category of the same type.
    final categories = (categoriesState.value ?? []).where((c) => c.type == categoryType).toList();

    final lastUsedState = ref.watch(lastUsedAccountIdProvider);
    if (accounts.isNotEmpty && !lastUsedState.isLoading) {
      _accountId ??= (accounts.where((a) => a.id == lastUsedState.value).firstOrNull ?? accounts.first).id;
    }

    // An account can disappear while the form is open. Then the field becomes empty: another one is never picked silently.
    final account = accounts.where((a) => a.id == _accountId).firstOrNull;
    final targetAccount = accounts.where((a) => a.id == _targetAccountId && a.id != _accountId).firstOrNull;
    final foundCategory = _findCategory(categories, _categoryId);
    final category = foundCategory?.type == categoryType ? foundCategory : null;

    final needsSecondAccount = _isTransfer && accounts.length == 1;
    final canSubmit = !_isBusy && accounts.isNotEmpty && !needsSecondAccount && (_isTransfer || categories.isNotEmpty);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SafeArea(
          top: false,
          child: Form(
            key: _formKey,
            autovalidateMode: _wasSubmitted ? AutovalidateMode.onUserInteraction : AutovalidateMode.disabled,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 4, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(_isEditing ? 'Редагувати операцію' : 'Нова операція', style: theme.textTheme.titleLarge),
                        ),
                      ),
                      IconButton(onPressed: _isBusy ? null : _close, icon: const Icon(Icons.close), tooltip: 'Закрити'),
                    ],
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    // A value changed now would not be saved, and an open picker would close instead of the form.
                    child: ExcludeFocus(
                      excluding: _isBusy,
                      child: AbsorbPointer(
                        absorbing: _isBusy,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _TypeSelector(type: _type, onChanged: _isBusy ? null : (type) => setState(() => _type = type)),
                            const SizedBox(height: 24),
                            _AmountField(
                              label: 'Сума',
                              controller: _amountController,
                              focusNode: _amountFocus,
                              autofocus: !_isEditing,
                              currency: account?.currency,
                              sign: switch (_type) {
                                TransactionType.expense => '−',
                                TransactionType.income => '+',
                                TransactionType.transfer => null,
                              },
                              validator: _validateAmount,
                            ),
                            _gap,
                            ..._accountFields(accountsState, account: account, targetAccount: targetAccount),
                            if (!_isTransfer) ...[_gap, _categoryField(categoriesState, categories, category, recentCategoryIds)],
                            _gap,
                            PickerField(
                              label: 'Дата',
                              placeholder: 'Не обрано',
                              title: _shownDate.toRelativeDay(),
                              onTap: _isBusy ? null : _pickDate,
                            ),
                            _gap,
                            TextFormField(
                              controller: _descriptionController,
                              inputFormatters: [LengthLimitingTextInputFormatter(_maxDescriptionLength)],
                              textCapitalization: TextCapitalization.sentences,
                              textInputAction: TextInputAction.done,
                              decoration: const InputDecoration(
                                labelText: 'Опис',
                                hintText: 'Необов\'язково',
                                border: OutlineInputBorder(),
                                floatingLabelBehavior: FloatingLabelBehavior.always,
                              ),
                            ),
                            if (_isEditing) ...[
                              const SizedBox(height: 8),
                              TextButton(
                                onPressed: _isBusy ? null : () => _delete(widget.transaction!),
                                style: TextButton.styleFrom(
                                  foregroundColor: theme.colorScheme.error,
                                  minimumSize: const Size.fromHeight(48),
                                ),
                                child: Text(_isDeleting ? 'Видаляємо…' : 'Видалити запис'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (_error != null) _ErrorMessage(_error!),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: FilledButton(
                    onPressed: canSubmit ? () => _submit(account: account, targetAccount: targetAccount, category: category) : null,
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                    child: Text(_isChecking ? 'Перевіряємо…' : _isSaving ? 'Зберігаємо…' : (_isEditing ? 'Зберегти зміни' : _type.addLabel)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _accountFields(AsyncValue<List<Account>> state, {required Account? account, required Account? targetAccount}) {
    final accounts = state.value;
    if (accounts == null || accounts.isEmpty) {
      return [
        if (accounts != null)
          FieldNotice(
            label: 'Рахунок',
            message: 'Рахунків ще немає',
            actionLabel: 'Додати рахунок',
            onAction: () => showAccountSheet(context),
          )
        else if (state.hasError && !state.isLoading)
          FieldNotice(
            label: 'Рахунок',
            message: 'Не вдалося завантажити рахунки',
            actionLabel: 'Повторити',
            onAction: () => ref.invalidate(accountProvider),
          )
        else
          const FieldNotice(label: 'Рахунок', message: 'Завантажуємо рахунки…', isLoading: true),
      ];
    }

    final needsTargetAmount = account != null && targetAccount != null && account.currency != targetAccount.currency;

    return [
      AccountField(
        label: _isTransfer ? 'З рахунку' : 'Рахунок',
        accounts: accounts,
        selected: account,
        helper: account == null && _accountId != null ? 'Попередній рахунок недоступний, обери інший' : null,
        validator: () => account == null ? 'Обери рахунок' : null,
        onChanged: (picked) => setState(() {
          _accountId = picked.id;
          if (_targetAccountId == picked.id) _targetAccountId = null;
        }),
      ),
      if (_isTransfer) ...[
        _gap,
        if (accounts.length == 1)
          FieldNotice(
            label: 'На рахунок',
            message: 'Для переказу потрібен другий рахунок',
            actionLabel: 'Додати рахунок',
            onAction: () => showAccountSheet(context),
          )
        else
          AccountField(
            label: 'На рахунок',
            accounts: accounts.where((a) => a.id != account?.id).toList(),
            selected: targetAccount,
            validator: () => targetAccount == null ? 'Обери рахунок отримувача' : null,
            onChanged: (picked) => setState(() => _targetAccountId = picked.id),
          ),
        if (needsTargetAmount) ...[
          _gap,
          _AmountField(
            label: 'Буде зараховано',
            controller: _targetAmountController,
            focusNode: _targetAmountFocus,
            currency: targetAccount.currency,
            validator: _validateAmount,
          ),
        ],
      ],
    ];
  }

  Widget _categoryField(AsyncValue<List<Category>> state, List<Category> categories, Category? category, List<int> recentIds) {
    if (!state.hasValue) {
      return state.hasError
          ? FieldNotice(
              label: 'Категорія',
              message: 'Не вдалося завантажити категорії',
              actionLabel: 'Повторити',
              onAction: () => ref.invalidate(categoryProvider),
            )
          : const FieldNotice(label: 'Категорія', message: 'Завантажуємо категорії…', isLoading: true);
    }
    if (categories.isEmpty) {
      return FieldNotice(
        label: 'Категорія',
        message: _type == TransactionType.income ? 'Категорій для доходів ще немає' : 'Категорій для витрат ще немає',
        actionLabel: 'Створити категорію',
        onAction: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          shape: _sheetShape,
          builder: (context) => CreateOrEditCategorySheet(initialType: _type.categoryType ?? CategoryType.expense),
        ),
      );
    }

    return CategoryField(
      categories: categories,
      selected: category,
      recentIds: recentIds,
      validator: () => category == null ? 'Обери категорію' : null,
      onChanged: (picked) => setState(() => _categoryId = picked.id),
    );
  }
}

extension on TransactionType {
  CategoryType? get categoryType => switch (this) {
    TransactionType.expense => CategoryType.expense,
    TransactionType.income => CategoryType.income,
    TransactionType.transfer => null,
  };

  String get label => switch (this) {
    TransactionType.expense => 'Витрата',
    TransactionType.income => 'Дохід',
    TransactionType.transfer => 'Переказ',
  };

  String get addLabel => switch (this) {
    TransactionType.expense => 'Додати витрату',
    TransactionType.income => 'Додати дохід',
    TransactionType.transfer => 'Додати переказ',
  };

  String get addedMessage => switch (this) {
    TransactionType.expense => 'Витрату додано',
    TransactionType.income => 'Дохід додано',
    TransactionType.transfer => 'Переказ додано',
  };

  String get deleteQuestion => switch (this) {
    TransactionType.expense => 'Видалити витрату?',
    TransactionType.income => 'Видалити дохід?',
    TransactionType.transfer => 'Видалити переказ?',
  };
}

class _TypeSelector extends StatelessWidget {
  const _TypeSelector({required this.type, required this.onChanged});

  final TransactionType type;
  final ValueChanged<TransactionType>? onChanged;

  @override
  Widget build(BuildContext context) {
    // With a large font three words do not fit side by side on a narrow phone.
    final isLargeText = MediaQuery.textScalerOf(context).scale(14) > 20;

    return SegmentedButton<TransactionType>(
      direction: isLargeText ? Axis.vertical : Axis.horizontal,
      showSelectedIcon: false,
      style: SegmentedButton.styleFrom(
        minimumSize: const Size(0, 48),
        padding: isLargeText ? const EdgeInsets.symmetric(horizontal: 16, vertical: 12) : null,
        // The corners of a tall pill would cut into the words.
        shape: isLargeText ? const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(12))) : null,
      ),
      segments: [
        for (final value in const [TransactionType.expense, TransactionType.income, TransactionType.transfer])
          ButtonSegment(value: value, label: Text(value.label, maxLines: 1)),
      ],
      selected: {type},
      onSelectionChanged: onChanged == null ? null : (selection) => onChanged!(selection.single),
    );
  }
}

class _AmountField extends StatelessWidget {
  const _AmountField({
    required this.label,
    required this.controller,
    required this.focusNode,
    required this.currency,
    required this.validator,
    this.sign,
    this.autofocus = false,
  });

  final String label;
  final TextEditingController controller;
  final FocusNode focusNode;
  final Currency? currency;
  final String? sign;
  final bool autofocus;
  final FormFieldValidator<String> validator;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600, fontFeatures: const [FontFeature.tabularFigures()]);
    // Lighter than an entered amount, so that an empty field does not look filled in.
    final secondaryStyle = style?.copyWith(color: theme.colorScheme.onSurfaceVariant, fontWeight: FontWeight.w400);

    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      autofocus: autofocus,
      style: style,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: TextInputAction.done,
      inputFormatters: const [AmountInputFormatter()],
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: '0',
        hintStyle: secondaryStyle,
        prefixText: sign == null ? null : '$sign ',
        prefixStyle: secondaryStyle,
        suffixText: currency?.symbol,
        suffixStyle: secondaryStyle,
        errorMaxLines: 3,
        border: const OutlineInputBorder(),
        // Keeps the sign and the currency visible while the field is empty.
        floatingLabelBehavior: FloatingLabelBehavior.always,
      ),
    );
  }
}

class _ErrorMessage extends StatelessWidget {
  const _ErrorMessage(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: colors.errorContainer, borderRadius: BorderRadius.circular(12)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, size: 20, color: colors.onErrorContainer),
            const SizedBox(width: 12),
            Expanded(child: Text(text, style: theme.textTheme.bodyMedium?.copyWith(color: colors.onErrorContainer))),
          ],
        ),
      ),
    );
  }
}
