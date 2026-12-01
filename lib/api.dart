import 'dart:convert';

import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:postgres/postgres.dart';
import 'package:bcrypt/bcrypt.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
Future<void> main() async{
  
  final connection = PostgreSQLConnection(//подключение к БД 
    '192.168.194.52',// ip адрес БД
     5432, //  порт БД
     'users', // название БД
     username: 'dbuser1',// логин для входа в БД
     password: 'prb2027',// пароль для входа БД
    );
  
  final router = Router();// инициализция роутера для маршрутов
  
  router.post('/auth/login', (Request req) async { // метод POST для отправки данных в БД
    final data = await _readJson(req);// читаем тело запроса
    final email = data['email'] as String;// переводим из map в string
    final password = data['password'] as String;// аналогично прошлой строчки только с паролем

    return login(email, password, connection);// этот метод должен что-то возвращать, поэтому мы возвращаем свою функцию

  });
  final handler = const Pipeline()// обрабатывает запросы и логи отправляет
     .addMiddleware(logRequests()) // Логирует все запросы в консоль
      .addHandler(router.call);// регистрируем маршрут

  final server = await shelf_io.serve(handler, '192.168.194.54', 8080);//  инициализация сервера
  print('🚀 Сервер запущен на http://${server.address.host}:${server.port}');// просто вывод того, что запущен сервак

}

Future<Response> login(String email, String password, PostgreSQLConnection connection) async {// функция логин которая должна вернуть ответ и то, что она асинхронна
  try {// обработчик ошибок
      if (connection.isClosed) {// проверка закрыта ли база?
    await connection.open(); // в случае если закрыта, то открывает соединение с БД
  }

    
    final result = await connection.query(
      'SELECT email, password FROM test WHERE email = @email',
      substitutionValues: {'email': email},
    );// запрос на вывод данных из БД

    if (result.isEmpty) {
      return _jsonResponse(401, {'error': 'Неверный email или пароль'});// проверка на пустоту и возврат ошибки
    }

    final row = result.first;// берем с того, что нам вывело первую запись
    // final String storedHash = row[2]; // хеш из БД

    // final bool isValid = BCrypt.checkpw(password, storedHash);

    // if (!isValid) {
    //   return _jsonResponse(401, {'error': 'Неверный email или пароль'});
    // }

    return _jsonResponse(200, {// ответ при успешном совпадении(код 200) и данные пользователя
      'email': row[0],
      'password': row[1],
    });

  } catch (e) {// ловим ошибку связанную с БД
    print('Ошибка при работе с PostgreSQL: $e');
    return Response.internalServerError(body: 'Внутренняя ошибка');
   } //finally {
  //   // await connection.close();
  // }
}
Future<Map<String,dynamic>> _readJson(Request req) async {// метод для чтения JSON с ответа и запроса, который нам приходит
  final bodyString = await req.readAsString();// берем запрос выше и построчно его читаем и заносим в map

  if(bodyString.isEmpty){// проверка на пустоту 
    return {};// если пусто то возвращаем ничего
  }
  try {// обработчик(выше такое же)
    final decoded = jsonDecode(bodyString);// докодируем из json в массив
    
    if (decoded is Map<String, dynamic>) {// првоерка на правильные данные в словаре
      return decoded;// возврат если все правильно
    } else {// иначе
      throw const FormatException('Ожидался JSON-объект (Map), но получен другой тип данных');// вовзращаем ошибку 
    }
  } on FormatException catch (e) {
    // Пробрасываем ошибку дальше, чтобы роутер мог вернуть 400 Bad Request
    throw FormatException('Невалидный JSON: ${e.message}');
  }
}

Response _jsonResponse(int status, Map<String, dynamic> body){// метод для ответа 
  return Response(// возврат значений ниже
    status,// статус код
    body: jsonEncode(body),// тело ответа 
    headers: {'Content-Type': 'application/json'}// заголовки 
  );
}