/// The nine generation failures from the design, with their exact wording.
enum GenError {
  offline('No internet connection. Please check your network and try again.', retry: true),
  noText(
      'We could not find enough readable text in this document. If it is a scanned PDF or made of images, please use a text-based version.',
      file: true),
  damaged('This file could not be read. It may be damaged or password-protected.', file: true),
  notConfigured('The quiz service is not available right now. Please try again later.'),
  busy('The AI service is busy right now. Please wait a moment and try again.', retry: true),
  down('The AI service is temporarily unavailable. Please try again soon.', retry: true),
  timeout('The AI service took too long to respond. Please try again.', retry: true),
  unreadable('The AI returned an answer we could not understand. Please try again.', retry: true),
  notEnough(
      'We could not create questions from this material. It may be too short or too unclear. Try a longer or clearer document.',
      file: true);

  const GenError(this.message, {this.retry = false, this.file = false});
  final String message;
  final bool retry;

  /// True when the fix is to choose different material.
  final bool file;
}

class GenException implements Exception {
  const GenException(this.error);
  final GenError error;
  @override
  String toString() => 'GenException(${error.name})';
}
