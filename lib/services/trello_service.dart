import 'dart:convert';
import 'package:http/http.dart' as http;

/// Trello API Client
///
/// FOR TESTING: Pass credentials directly to constructor
/// FOR PRODUCTION: Use Cloud Functions to keep credentials secure on backend
class TrelloClient {
  static const _base = 'api.trello.com';
  final String key;
  final String token;

  /// Create a Trello client with API credentials
  ///
  /// For testing: Pass your key/token directly
  /// For production: Move to Cloud Functions
  TrelloClient({required this.key, required this.token});

  Map<String, String> get _auth => {'key': key, 'token': token};

  Future<String> _getBoardIdByName(String boardName) async {
    final uri = Uri.https(_base, '/1/members/me/boards', _auth);
    final res = await http.get(uri);
    if (res.statusCode != 200) {
      throw Exception('Trello boards fetch failed: ${res.statusCode} ${res.body}');
    }
    final List boards = json.decode(res.body);
    final board = boards.firstWhere(
      (b) => (b['name'] as String).toLowerCase() == boardName.toLowerCase(),
      orElse: () => null,
    );
    if (board == null) throw Exception('Board "$boardName" not found.');
    return board['id'];
  }

  Future<String> _getListIdByName(String boardId, String listName) async {
    final uri = Uri.https(_base, '/1/boards/$boardId/lists', _auth);
    final res = await http.get(uri);
    if (res.statusCode != 200) {
      throw Exception('Trello lists fetch failed: ${res.statusCode} ${res.body}');
    }
    final List lists = json.decode(res.body);
    final lst = lists.firstWhere(
      (l) => (l['name'] as String).toLowerCase() == listName.toLowerCase(),
      orElse: () => null,
    );
    if (lst == null) throw Exception('List "$listName" not found on board $boardId.');
    return lst['id'];
  }

  /// Creates a card on the given list. See Trello POST /1/cards.
  Future<Map<String, dynamic>> createCard({
    required String listId,
    required String name,
    String? desc,
    String pos = 'top',
    DateTime? due,
  }) async {
    final params = {
      ..._auth,
      'idList': listId,
      'name': name,
      if (desc != null) 'desc': desc,
      'pos': pos,
      if (due != null) 'due': due.toUtc().toIso8601String(),
    };
    final uri = Uri.https(_base, '/1/cards', params);
    final res = await http.post(uri);
    if (res.statusCode != 200) {
      throw Exception('Create card failed: ${res.statusCode} ${res.body}');
    }
    return json.decode(res.body) as Map<String, dynamic>;
  }

  /// One-shot helper that finds the board & list by name and adds the card.
  Future<Map<String, dynamic>> addCardToBoardListByName({
    required String boardName,
    required String listName,
    required String cardName,
    String? description,
    String pos = 'top',
    DateTime? due,
  }) async {
    final boardId = await _getBoardIdByName(boardName);
    final listId = await _getListIdByName(boardId, listName);
    return createCard(listId: listId, name: cardName, desc: description, pos: pos, due: due);
  }
}