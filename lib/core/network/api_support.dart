import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

const offlineMessage =
    'No internet connection. Check your connection and try again.';
const noResultsMessage =
    'Not enough questions for this category and difficulty. Try another combination.';
const genericMessage =
    'Something went wrong loading questions. Please try again.';
const busyMessage =
    'The quiz server is busy. Wait a few seconds and try again.';

/// Thrown inside the API classes; carries a message that is safe to show.
class ApiFailure implements Exception {
  const ApiFailure(this.message);
  final String message;
}

/// GET [url] (10 s timeout) and return the decoded JSON object.
/// Throws [ApiFailure] for non-200 answers or JSON that is not an object.
Future<Map<String, dynamic>> getJson(http.Client client, Uri url) async {
  final response = await client.get(url).timeout(const Duration(seconds: 10));
  if (response.statusCode != 200) throw const ApiFailure(genericMessage);
  final body = jsonDecode(response.body);
  if (body is! Map<String, dynamic>) throw const ApiFailure(genericMessage);
  return body;
}

/// Turns any error from a request into a user-facing message.
String messageForError(Object error) {
  if (error is ApiFailure) return error.message;
  if (error is SocketException ||
      error is http.ClientException ||
      error is TimeoutException) {
    return offlineMessage;
  }
  // FormatException (bad JSON / bad % encoding), TypeError (unexpected shape)...
  return genericMessage;
}
