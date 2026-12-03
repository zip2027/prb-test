import 'package:postgres/postgres.dart';

class Database {
  // Делаем приватным, чтобы снаружи не лазили
  PostgreSQLConnection? _connection;

  Future<void> connect() async {
    // Если уже подключены — не открываем заново (иначе упадёт)
    if (_connection != null) return;

    _connection = PostgreSQLConnection(
      '192.168.194.52',
      5432,
      'toir',
      username: 'dbuser1',
      password: 'prb2027',
    );

    await _connection!.open();
  }

  Future<void> close() async {
    await _connection?.close();
    _connection = null;
  }

  // Публичный метод для запросов — снаружи работаем только через него
  Future<List<List<dynamic>>> query(
    String sql, {
    Map<String, dynamic>? substitutionValues,
  }) async {
    if (_connection == null) {
      throw StateError('Сначала вызови connect()');
    }
    return await _connection!.query(
      sql,
      substitutionValues: substitutionValues,
    );
  }
}