import 'package:freezed_annotation/freezed_annotation.dart';

enum Role {
  @JsonValue('member') member('Учасник'),
  @JsonValue('owner') owner('Власник');

  final String label;

  const Role(this.label);
}