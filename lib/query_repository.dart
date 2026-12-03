import 'package:my_app1/db_sql.dart';

class QueryRepository {
  final Database db;

  QueryRepository(this.db);

  // ВАЖНО: тип возврата теперь Future<List<String>>
  Future<List<String>> getEquipments(int id) async {
    await db.connect();
    final result = await db.query(
      'SELECT name FROM equipment WHERE workshop_id = @workshop',
      substitutionValues: {'workshop': id},
    );
    
    
    // Преобразуем результат БД (List<List<dynamic>>) в простой список строк
    return result.map((row) => row[0].toString()).toList();
  }
  Future<List<String>> getTypes() async {
    await db.connect();
    final result = await db.query(
      'SELECT name FROM request_type',
    );
    
    
    // Преобразуем результат БД (List<List<dynamic>>) в простой список строк
    return result.map((row) => row[0].toString()).toList();
  }
  Future<List<String>> getPrioritys() async {
    await db.connect();
    final result = await db.query(
      'SELECT name FROM request_priority',
    );
    
    
    // Преобразуем результат БД (List<List<dynamic>>) в простой список строк
    return result.map((row) => row[0].toString()).toList();
  }
  Future<List<String>> getCrews(int id) async {
    await db.connect();
    final result = await db.query(
      'SELECT name FROM crew where workshop_id = @id',
      substitutionValues: {
        'id': id, 
      }
    );
    
    
    // Преобразуем результат БД (List<List<dynamic>>) в простой список строк
    return result.map((row) => row[0].toString()).toList();
  }        
}