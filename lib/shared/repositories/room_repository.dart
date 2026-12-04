import '../models/room.dart';

abstract class RoomRepository {
  Stream<List<Room>> getRoomsStream();
  Future<void> createRoom(Room room, String adminUid);
  Future<void> updateRoom(Room room, String adminUid);
  Future<void> toggleActive(String roomId, bool isActive, String adminUid);
}
