
/// Tiny helpers -------------------------------------------------------------

String maskEmail(String email) {
  final parts = email.split('@');
  if (parts.length != 2) return email;
  final name = parts[0];
  final dom  = parts[1];
  final hidden =
  name.length <= 2 ? '${name[0]}*' : '${name[0]}${'*' * (name.length - 2)}${name[name.length - 1]}';
  return '$hidden@$dom';
}

String maskPhone(String phone) {
  if (phone.length < 4) return phone;
  return '${'*' * (phone.length - 4)}${phone.substring(phone.length - 4)}';
}
