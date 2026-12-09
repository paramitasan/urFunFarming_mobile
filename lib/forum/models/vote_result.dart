/// Response of the vote endpoints
class VoteResult {
  final bool voted; // true = vote added, false = vote removed
  final int count;

  const VoteResult({required this.voted, required this.count});

  factory VoteResult.fromJson(Map<String, dynamic> json) => VoteResult(
        voted: json['voted'] as bool,
        count: json['count'] as int,
      );
}
