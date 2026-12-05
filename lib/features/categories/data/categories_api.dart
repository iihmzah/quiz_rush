import 'package:http/http.dart' as http;

import '../../../app/constants.dart';
import '../../../core/errors/result.dart';
import '../../../core/network/api_support.dart';
import '../../../core/network/request_throttle.dart';
import '../domain/category.dart';
import 'category_dto.dart';

/// Loads the category list from Open Trivia DB.
class CategoriesApi {
  CategoriesApi(this._client, this._throttle);

  final http.Client _client;
  final RequestThrottle _throttle;
  List<Category>? _cache; // categories rarely change, so keep the first result

  Future<Result<List<Category>>> fetchCategories() async {
    final cached = _cache;
    if (cached != null) return Ok(cached);
    try {
      final json = await _throttle.run(
        () => getJson(_client, Uri.parse(openTdbCategoriesUrl)),
      );
      return Ok(_cache = categoriesFromJson(json));
    } catch (e) {
      return Err(messageForError(e));
    }
  }
}
