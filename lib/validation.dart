const supportedExtensions = ['pdf', 'pptx', 'doc', 'docx', 'txt'];
const maxFileBytes = 20 * 1024 * 1024;
const minTextLength = 50;
const maxTextLength = 200000;

String extensionOf(String name) => name.contains('.') ? name.split('.').last.toLowerCase() : '';

String formatSize(int bytes) {
  if (bytes <= 0) return '0 KB';
  if (bytes < 1048576) return '${(bytes / 1024).round().clamp(1, 1023)} KB';
  return '${(bytes / 1048576).toStringAsFixed(1)} MB';
}

String? validateFile(String name, int bytes) {
  final ext = extensionOf(name);
  if (!supportedExtensions.contains(ext)) {
    return 'Unsupported file type ".$ext". Please upload a PDF, PPTX, DOC, DOCX or TXT file.';
  }
  if (bytes == 0) return 'This file is empty. Please choose another one.';
  if (bytes > maxFileBytes) return 'This file is too large. The maximum size is 20 MB.';
  return null;
}

String? validateText(String text) {
  final t = text.trim();
  if (t.isEmpty) return 'Please type or paste some study text first.';
  if (t.length < minTextLength) return 'Please add a little more text (at least 50 characters).';
  return null;
}

/// Returns (count, error). An empty custom field means the chip value is used.
(int?, String?) parseCount(String custom, int chip) {
  if (custom.isEmpty) return (chip, null);
  if (!RegExp(r'^\d+$').hasMatch(custom.trim())) return (null, 'Enter a whole number.');
  final v = int.tryParse(custom.trim()) ?? 0;
  if (v < 1 || v > 50) return (null, 'Choose between 1 and 50 questions.');
  return (v, null);
}

String? validateEmail(String email) {
  final e = email.trim();
  if (e.isEmpty) return 'Enter your email address.';
  if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(e)) return 'Enter a valid email address.';
  return null;
}

String prettifyName(String file) => file.replaceFirst(RegExp(r'\.[^.]+$'), '').replaceAll('_', ' ').trim();
