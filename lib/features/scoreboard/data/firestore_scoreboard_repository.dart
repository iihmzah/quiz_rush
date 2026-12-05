import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../app/constants.dart';
import '../../../core/errors/result.dart';
import '../domain/score_entry.dart';
import 'scoreboard_repository.dart';

const _scoreboardError =
    "Couldn't reach the scoreboard. Your score is saved on this phone.";

/// Real Firestore scoreboard. Not unit-tested (needs a backend).
class FirestoreScoreboardRepository implements ScoreboardRepository {
  FirestoreScoreboardRepository(this._firestore);

  final FirebaseFirestore _firestore;

  @override
  Future<Result<void>> submit(ScoreEntry entry) async {
    try {
      // Firestore stores dates as Timestamp, so convert at this boundary.
      final data = entry.toMap()
        ..['createdAt'] = Timestamp.fromDate(entry.createdAt);
      await _firestore.collection('scores').add(data);
      return const Ok(null);
    } on FirebaseException {
      return const Err(_scoreboardError);
    }
  }

  @override
  Stream<Result<List<ScoreEntry>>> topScores({int? categoryId}) {
    Query<Map<String, dynamic>> query = _firestore.collection('scores');
    if (categoryId != null) {
      query = query.where('categoryId', isEqualTo: categoryId);
    }
    query = query.orderBy('score', descending: true).limit(scoreboardLimit);

    // handleError would skip errors silently; transform turns them into Err
    // values so the UI can show a message and the stream keeps working.
    return query.snapshots().transform(
      StreamTransformer<
        QuerySnapshot<Map<String, dynamic>>,
        Result<List<ScoreEntry>>
      >.fromHandlers(
        handleData: (snapshot, sink) {
          try {
            final entries = snapshot.docs.map((doc) {
              final map = Map<String, Object?>.from(doc.data());
              map['createdAt'] = (map['createdAt'] as Timestamp).toDate();
              return ScoreEntry.fromMap(doc.id, map);
            }).toList();
            sink.add(Ok(entries));
          } catch (_) {
            sink.add(const Err(_scoreboardError));
          }
        },
        handleError: (error, stack, sink) =>
            sink.add(const Err(_scoreboardError)),
      ),
    );
  }
}
