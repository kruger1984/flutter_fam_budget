import 'package:flutter/material.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

enum AccountType {
  @JsonValue('cash') cash('Готівка', Icons.payments_outlined),
  @JsonValue('card') card('Картка', Icons.credit_card),
  @JsonValue('bank') bank('Банк', Icons.account_balance_outlined);

  final String label;
  final IconData icon;

  const AccountType(this.label, this.icon);
}