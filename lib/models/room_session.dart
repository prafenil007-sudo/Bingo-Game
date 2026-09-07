class RoomSession {
  final String roomCode;
  final String playerId;
  final int size;
  final bool isHost;

  RoomSession({
    required this.roomCode,
    required this.playerId,
    required this.size,
    required this.isHost,
  });
}