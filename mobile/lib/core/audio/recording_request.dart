class RecordingRequest {
  const RecordingRequest({
    required this.questionId,
    required this.attemptId,
    required this.targetText,
    this.diagnostic = false,
  });
  final int questionId;
  final int attemptId;
  final String targetText;
  final bool diagnostic;
  Map<String, String> get fields => {
    'soal_id': '$questionId',
    diagnostic ? 'hasil_diagnostik_id' : 'hasil_latihan_id': '$attemptId',
  };
}
