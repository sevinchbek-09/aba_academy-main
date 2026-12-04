import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/utils/app_logger.dart';
import '../../models/room.dart';
import '../audit_log_repository.dart';
import '../room_repository.dart';

class FirestoreRoomRepository implements RoomRepository {
  final FirebaseFirestore _firestore;
  final AuditLogRepository _auditLogRepository;

  FirestoreRoomRepository(this._firestore, this._auditLogRepository);

  @override
  Stream<List<Room>> getRoomsStream() {
    AppLogger.logAction('FIRESTORE', 'Listening to rooms stream');
    return _firestore
        .collection('rooms')
        .orderBy('name')
        .snapshots()
        .map((snap) {
      AppLogger.logAction(
          'FIRESTORE', 'Rooms stream updated with ${snap.docs.length} docs');
      return snap.docs
          .map((doc) => Room.fromFirestore(doc.data(), doc.id))
          .toList();
    }).handleError((error, stackTrace) {
      AppLogger.logError(
          'FIRESTORE', 'Error in rooms stream', error, stackTrace);
    });
  }

  @override
  Future<void> createRoom(Room room, String adminUid) async {
    AppLogger.logAction('FIRESTORE', 'Creating room: ${room.name}');
    try {
      final docRef = _firestore.collection('rooms').doc();
      final data = {
        'name': room.name.trim(),
        'capacity': room.capacity,
        'description': room.description.trim(),
        'isActive': true,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'createdBy': adminUid,
        'updatedBy': adminUid,
      };
      await docRef.set(data);
      AppLogger.logSuccess('FIRESTORE', 'Room created: ${docRef.id}');

      await _auditLogRepository.logAction(
        adminId: adminUid,
        adminName: adminUid,
        action: 'CREATE_ROOM',
        collectionName: 'rooms',
        documentId: docRef.id,
        newData: data,
        reason: 'Yangi xona yaratildi: ${room.name}',
      );
    } catch (e, stack) {
      AppLogger.logError('FIRESTORE', 'Failed to create room', e, stack);
      rethrow;
    }
  }

  @override
  Future<void> updateRoom(Room room, String adminUid) async {
    AppLogger.logAction('FIRESTORE', 'Updating room: ${room.id}');
    try {
      final data = {
        'name': room.name.trim(),
        'capacity': room.capacity,
        'description': room.description.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': adminUid,
      };
      await _firestore.collection('rooms').doc(room.id).update(data);
      AppLogger.logSuccess('FIRESTORE', 'Room updated: ${room.id}');

      await _auditLogRepository.logAction(
        adminId: adminUid,
        adminName: adminUid,
        action: 'UPDATE_ROOM',
        collectionName: 'rooms',
        documentId: room.id,
        newData: data,
        reason: 'Xona yangilandi: ${room.name}',
      );
    } catch (e, stack) {
      AppLogger.logError('FIRESTORE', 'Failed to update room', e, stack);
      rethrow;
    }
  }

  @override
  Future<void> toggleActive(
      String roomId, bool isActive, String adminUid) async {
    AppLogger.logAction(
        'FIRESTORE', 'Toggling room $roomId active: $isActive');
    try {
      await _firestore.collection('rooms').doc(roomId).update({
        'isActive': isActive,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': adminUid,
      });
      AppLogger.logSuccess(
          'FIRESTORE', 'Room $roomId toggled active: $isActive');

      await _auditLogRepository.logAction(
        adminId: adminUid,
        adminName: adminUid,
        action: isActive ? 'ACTIVATE_ROOM' : 'DEACTIVATE_ROOM',
        collectionName: 'rooms',
        documentId: roomId,
        newData: {'isActive': isActive},
        reason: isActive ? 'Xona faollashtirildi' : 'Xona faolsizlantirildi',
      );
    } catch (e, stack) {
      AppLogger.logError(
          'FIRESTORE', 'Failed to toggle room active', e, stack);
      rethrow;
    }
  }
}
