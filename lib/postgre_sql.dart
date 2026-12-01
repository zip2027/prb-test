import 'package:bcrypt/bcrypt.dart';
import 'package:postgres/postgres.dart';
Future<void> main() async{
  final connection = PostgreSQLConnection(
    '192.168.194.52',
     5432, 
     'users',
     username: 'dbuser1',
     password: 'prb2027',
    );

  try {
    // Открываем соединение
    await connection.open();
    print('Подключение к PostgreSQL установлено.');

    // Выполняем запрос на выборку
    List<List<dynamic>> results = await connection.query(
      'SELECT email, password FROM test',
    );
    String username = 'jora';
    String hashedPassword = BCrypt.hashpw(username, BCrypt.gensalt());
    print('Hashed Password: $hashedPassword');

    bool isValid = BCrypt.checkpw(username, hashedPassword);
    print('Password is valid: $isValid');
    // Обрабатываем результаты
    for (final row in results) {
      print(row);
    } 
    // Пример вставки данных с параметрами (защищает от SQL-инъекций)
    await connection.query(
      'INSERT INTO test (email, password) VALUES (@email, @password)',
      substitutionValues: {
        'email': 'test@t.t',
        'password': '123456'
      },
    );
    print('Новый пользователь добавлен.');
  } catch (e) {
    print('Ошибка при работе с PostgreSQL: $e');
  } finally {
    // Закрываем соединение
    await connection.close();
    print('Соединение с PostgreSQL закрыто.');
  }
}
