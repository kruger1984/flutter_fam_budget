import 'package:flutter/material.dart';

/// Opens a list to choose one value from. Closes with the value passed to [Navigator.pop].
Future<T?> showPickerSheet<T>(BuildContext context, {required String title, required List<Widget> Function(BuildContext context) rows}) {
  // Otherwise the keyboard covers the list and comes back after the choice.
  FocusManager.instance.primaryFocus?.unfocus();

  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (context) => SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.titleLarge)),
          ),
          Flexible(
            child: ListView(shrinkWrap: true, padding: const EdgeInsets.only(bottom: 16), children: rows(context)),
          ),
        ],
      ),
    ),
  );
}
