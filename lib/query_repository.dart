import 'package:my_app1/db_sql.dart';
import 'package:my_app1/models.dart';

class QueryRepository {
  final Database db;

  QueryRepository(this.db);

  Future<List<NamedItem>> getEquipments(int workshopId) async {
    await db.connect();
    final result = await db.query(
      'SELECT id, name FROM equipment WHERE workshop_id = @workshop',
      substitutionValues: {'workshop': workshopId},
    );
    return result
        .map((row) => NamedItem(row[0] as int, row[1].toString()))
        .toList();
  }

  Future<List<NamedItem>> getTypes() async {
    await db.connect();
    final result = await db.query('SELECT id, name FROM request_type');
    return result
        .map((row) => NamedItem(row[0] as int, row[1].toString()))
        .toList();
  }

  Future<List<NamedItem>> getPrioritys() async {
    await db.connect();
    final result = await db.query('SELECT id, name FROM request_priority');
    return result
        .map((row) => NamedItem(row[0] as int, row[1].toString()))
        .toList();
  }

  Future<List<NamedItem>> getCrews(int workshopId) async {
    await db.connect();
    final result = await db.query(
      'SELECT id, name FROM crew WHERE workshop_id = @id',
      substitutionValues: {'id': workshopId},
    );
    return result
        .map((row) => NamedItem(row[0] as int, row[1].toString()))
        .toList();
  }

  Future<List<NamedItem>> getFailureCauses() async {
    await db.connect();
    final result = await db.query('SELECT id, name FROM failure_cause');
    return result
        .map((row) => NamedItem(row[0] as int, row[1].toString()))
        .toList();
  }

  Future<void> createRequest({
    required int equipmentId,
    required int typeId,
    required int priorityId,
    required int crewId,
    required String description,
    int? failureCauseId,
    int statusId = 1,
    int createdBy = 1,
  }) async {
    const String sql = '''
      INSERT INTO request (
        equipment_id,
        type_id,
        priority_id,
        crew_id,
        description,
        failure_cause_id,
        status_id,
        created_by,
        created_at
      )
      VALUES (
        @equipmentId,
        @typeId,
        @priorityId,
        @crewId,
        @description,
        @failureCauseId,
        @statusId,
        @createdBy,
        CURRENT_TIMESTAMP
      )
    ''';

    await db.query(
      sql,
      substitutionValues: {
        'equipmentId': equipmentId,
        'typeId': typeId,
        'priorityId': priorityId,
        'crewId': crewId,
        'description': description,
        'failureCauseId': failureCauseId,
        'statusId': statusId,
        'createdBy': createdBy,
      },
    );
  }
}