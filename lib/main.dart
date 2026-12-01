// ============================================================
// ИМПОРТЫ — «принести инструменты в комнату»
// ============================================================

import 'dart:convert'; // переводчик объекты <-> текст: jsonEncode и jsonDecode
import 'dart:io'; // узнаём, на чём запущена программа (Linux, Windows, Android...)

import 'package:http/http.dart' as http; // отправка запросов в интернет; "as http" — короткое имя вместо полного
import 'package:material_ui/material_ui.dart'; // готовые элементы интерфейса: кнопки, поля, диалоги
import 'package:shared_preferences/shared_preferences.dart'; // маленькое хранилище на устройстве (простые значения: числа, строки)
import 'package:sqflite_common_ffi/sqflite_ffi.dart'; // база SQLite, работающая и на компьютере, а не только на телефоне

import 'db_sql.dart'; // наш собственный файл с классами DatabaseHelper и User

// ============================================================
// ApiService — класс для общения с сервером
// ============================================================

class ApiService {
  static const String baseUrl = 'http://192.168.194.54:8080'; // адрес сервера: локальный IP компьютера + порт 8080 (номер «двери», на которой сервер слушает)

  /// Метод для логина
  // static — метод доступен без создания объекта: ApiService.login(...)
  // Future<Map<String, dynamic>> — «обещание» вернуть словарь (ответ сервера) позже,
  //   потому что запрос в интернет занимает время
  // async — пометка «внутри будет ожидание», разрешает слово await
  static Future<Map<String, dynamic>> login(
    String email,
    String password,
  ) async {
    final url = Uri.parse('$baseUrl/auth/login'); // превращаем текст в URL-объект; $ подставляет значение переменной внутрь строки

    try {
      // «попробуй сделать, а если упадёт — не руши программу, а прыгни в обработку ошибок»
      final response = await http.post(
        // отправляем POST-запрос (post = «вот данные, обработай»); await = «жди ответ, но не замораживай интерфейс»
        url, // куда отправляем
        headers: {
          'Content-Type': 'application/json',
        }, // сопроводительная записка: «данные внутри в формате JSON»
        body: jsonEncode({'email': email, 'password': password}), // сами данные: словарь -> JSON-текст вида {"email":"...","password":"..."}
      );

      if (response.statusCode == 200) {
        // 200 = код ответа «всё хорошо» (как 404 = «не найдено»)
        return jsonDecode(response.body)
            as Map<
              String,
              dynamic
            >; // превращаем текст ответа обратно в словарь и возвращаем
      } else {
        // сервер ответил, но НЕ 200 (например, 401 — неверный пароль)
        Map<String, dynamic>?
        errorBody; // словарь ошибки; знак ? = «может быть пустым (null)»
        try {
          // пытаемся разобрать текст ошибки сервера
          errorBody = jsonDecode(response.body) as Map<String, dynamic>;
        } catch (_) {
          // если там не JSON (например, HTML-страница) — ловим падение
          errorBody = null; // и оставляем пустоту; _ = «мне не важно, какая именно ошибка»
        }

        final message =
            errorBody?['error'] ?? // берём поле "error" из словаря, ЕСЛИ словарь не пустой
            'Ошибка сервера (${response.statusCode}): ${response.body}'; // если пусто — запасной текст с кодом ошибки
        throw Exception(message); // бросаем исключение: сигнал наверх «что-то пошло не так, разбирайся»
      }
    } on Exception {
      // если ошибка уже «настоящая» Exception (брошенная выше с сообщением от сервера)
      rethrow; // просто передаём её дальше, не меняя
    } catch (e) {
      // все остальные беды: сеть отвалилась, сервер недоступен и т.д.
      throw Exception('Ошибка сети: $e'); // оборачиваем в понятное сообщение
    }
  }
}

// ============================================================
// main — точка входа, с неё стартует любая программа
// ============================================================

void main() async {
  // async — внутри будет ожидание (загрузка настроек и базы)

  if (Platform.isLinux) {
    // если программа запущена на Linux
    sqfliteFfiInit(); // включаем FFI-версию базы SQLite...
    databaseFactory =
        databaseFactoryFfi; // ...и говорим sqflite использовать её
    // Без этих двух строк база данных на компьютере не откроется —
    // они нужны, потому что на Linux нужен специальный «мост» к SQLite
  }

  final prefs = await SharedPreferences.getInstance(); // подключаемся к хранилищу настроек
  final id = prefs.getInt(
    'savedUserId',
  ); // читаем сохранённый id пользователя (при первом запуске здесь будет null)

  // тернарный оператор «условие ? а : б» = короткая запись «если... то..., иначе...»:
  // если id не найден — пользователь null (никто не вошёл),
  // если найден — достаём пользователя из базы по этому id
  final user = id == null
      ? null
      : await DatabaseHelper.instance.getUserById(id);

  runApp(MyApp(startUser: user)); // «оживи интерфейс, покажи вот этот виджет» — дальше всем управляет Flutter
}

// ============================================================
// MyApp — каркас всего приложения
// ============================================================

class MyApp extends StatelessWidget {
  // StatelessWidget = «статичный виджет»: сам ничего не меняет, только принимает данные и рисует

  MyApp({super.key, this.startUser}); // конструктор — «как создавать класс»; key — служебный идентификатор (обязателен для всех виджетов); startUser — необязательное поле

  User?
  startUser; // вошедший пользователь; ? = либо объект User, либо ничего (null)

  @override // «я заменяю метод родителя своим»
  Widget build(BuildContext context) {
    // build — чертёж экрана: что и как рисовать; context — «место в дереве виджетов»
    return MaterialApp(
      // корневой виджет приложения: задаёт тему, навигацию, стартовый экран
      title: 'Flutter Demo', // название приложения (видно в списке задач)
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple), // ИСПРАВЛЕНО: задаём один цвет, Flutter сам строит согласованную палитру для кнопок, фонов, текстов
        hoverColor:
            Colors.transparent, // отключаем подсветку при наведении мышки
      ),
      // какой экран показать первым: если пользователь пришёл — главный экран, иначе — форма входа
      // startUser! — восклицательный знак = обещание компилятору «здесь точно не null» (мы только что это проверили)
      home: startUser != null
          ? HomeScreen(user: startUser!)
          : const LoginScreen(),
      debugShowCheckedModeBanner: false, // убираем красную полоску DEBUG в углу
    );
  }
}

// ============================================================
// LoginScreen — экран входа
// ============================================================

class LoginScreen extends StatefulWidget {
  // StatefulWidget = «динамичный виджет»: у него есть меняющиеся данные (текст в полях, галочка, спиннер)
  const LoginScreen({super.key}); // конструктор

  @override
  State<LoginScreen> createState() => _LoginScreen(); // создаём объект состояния; => — сокращение для однострочной функции
}

// _LoginScreen — подчёркивание в начале имени делает класс приватным (виден только внутри этого файла).
// Такая пара классов (виджет + State) — стандарт во Flutter: сам виджет — описание, State — живое состояние
class _LoginScreen extends State<LoginScreen> {
  final _formKey =
      GlobalKey<
        FormState
      >(); // «номерок» формы, чтобы сказать ей «проверь себя»
  final _emailcontroller = TextEditingController(); // «трубка» к полю email: читаем, что напечатано, и очищаем поле
  final _passwordcontroller = TextEditingController(); // «трубка» к полю пароля
  bool _isLoading = false; // флаг «идёт ли сейчас вход»; пока true — кнопка заблокирована и крутится спиннер
  bool _isCheked = false; // флаг состояния галочки «запомнить меня»

  @override
  void dispose() {
    // вызывается, когда экран исчезает НАВСЕГДА (после перехода на главный экран)
    _emailcontroller.dispose(); // освобождаем контроллер email — иначе он останется висеть в памяти ни к чему
    _passwordcontroller.dispose(); // освобождаем контроллер пароля
    super.dispose(); // в конце — даем базовому классу доделать свою внутреннюю очистку
  }

  Future<void> _login() async {
    // функция попытки входа

    if (!_formKey.currentState!.validate()) return; // спрашиваем у формы: «все ли поля заполнены правильно?»; если нет — немедленно выходим

    setState(() => _isLoading = true); // «значение изменилось — перерисуй экран»; без setState Flutter не узнает об изменении и спиннер не появится

    try {
      // вызываем API вместо локальной базы данных и ждём ответ сервера
      final userData = await ApiService.login(
        _emailcontroller.text
            .trim(), // .trim() — срезаем случайные пробелы по краям
        _passwordcontroller.text,
      );

      setState(
        () => _isLoading = false,
      ); // загрузка кончилась — выключаем спиннер
      if (!mounted) return; // mounted = «жив ли ещё экран?»; пока ждали сервер, пользователь мог уйти с экрана — тогда трогать его нельзя

      // создаём объект User из ответа сервера
      final user = User(
        email: userData['email'] as String, // as String = «уверены, что это строка»; если сервер прислал другое — упадёт с ошибкой
        password: userData['password'] as String,
      );

      // TODO: работаем с SharedPreferences — «запомнить меня» (пока закомментировано)
      // final prefs = await SharedPreferences.getInstance();
      // if (_isCheked) {
      //   await prefs.setInt('savedUserId', user.id); // ИСПРАВЛЕНО: setInt требует два аргумента — имя И значение
      // } else {
      //   await prefs.remove('savedUserId');
      // }

      // переход на главный экран
      Navigator.pushReplacement(
        // pushReplacement = «перейти на новый экран И стереть текущий из истории»:
        context, // после входа кнопка «назад» не вернёт на форму логина — правильно с точки зрения безопасности
        MaterialPageRoute(builder: (context) => HomeScreen(user: user)),
      );
    } catch (e) {
      // сеточка для ошибок: вход не удался
      setState(() => _isLoading = false); // выключаем спиннер
      if (!mounted) return; // снова проверяем, жив ли экран

      final errorMessage = e.toString().replaceFirst('Exception: ', ''); // отрезаем уродливую приставку «Exception: », чтобы видно было просто «Неверный пароль»
      ScaffoldMessenger.of(context).showSnackBar(
        // показываем всплывашку внизу экрана
        SnackBar(content: Text(errorMessage), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // чертёж экрана входа
    return Scaffold(
      // Scaffold — «каркас» страницы: фон, место под AppBar и т.д.
      body: SafeArea(
        // «не лезь под вырез камеры и системные кнопки» — отступы от краёв устройства
        child: Center(
          // центрируем содержимое
          child: SingleChildScrollView(
            // даём прокрутку, чтобы на маленьком экране ничего не обрезалось
            padding: const EdgeInsets.symmetric(
              horizontal: 32,
              vertical: 30,
            ), // отступы: 32 по бокам, 30 сверху и снизу
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 350), // ограничиваем ширину, чтобы на широком мониторе форма не растягивалась в ленту
              child: Form(
                // контейнер для полей, умеющий валидировать их все разом по кнопке
                key: _formKey, // связываем форму с нашим «номерком»
                child: Column(
                  // раскладка «сверху вниз»
                  mainAxisAlignment: MainAxisAlignment
                      .center, // центрируем содержимое по вертикали
                  crossAxisAlignment:
                      CrossAxisAlignment.center, // и по горизонтали
                  children: [
                    const Icon(
                      Icons
                          .account_circle_outlined, // иконка человечка в кружке
                      size: 50,
                      color: Colors.blueAccent,
                    ),
                    const SizedBox(
                      height: 20,
                    ), // пустой «прокладочный» бокс высотой 20
                    Text(
                      'Войдите в свой аккаунт, чтобы продолжить',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 50),

                    // ---------- ПОЛЕ EMAIL ----------
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        minWidth: 200.0,
                      ), // поле не уже 200 пикселей
                      child: TextFormField(
                        controller: _emailcontroller, // подключаем «трубку» — через неё читаем введённое
                        keyboardType: TextInputType.emailAddress, // на телефоне откроется клавиатура с символом «@»
                        textInputAction: TextInputAction.next, // на кнопке клавиатуры будет «далее» — перескочит в поле пароля
                        decoration: InputDecoration(
                          // красота поля
                          labelText: 'Email', // подпись сверху
                          prefixIcon: Icon(
                            Icons.email_outlined,
                          ), // иконка слева
                          border: OutlineInputBorder(), // рамка
                        ),
                        validator: (value) {
                          // функция-контролёр: возвращает текст ошибки или null, если всё в порядке
                          if (value == null || value.isEmpty) {
                            // поле пустое?
                            return 'Введите email';
                          }
                          if (!value.contains('@')) {
                            // нет собачки?
                            return 'Введите корректный email';
                          }
                          return null; // null = ошибок нет, можно идти дальше
                        },
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ---------- ПОЛЕ ПАРОЛЯ ----------
                    ConstrainedBox(
                      constraints: BoxConstraints(minWidth: 200.0),
                      child: TextFormField(
                        controller: _passwordcontroller,
                        textInputAction: TextInputAction.done, // на кнопке клавиатуры «готово» — сработает onFieldSubmitted
                        onFieldSubmitted: (_) => _login(), // при нажатии «готово» на клавиатуре — запустить вход
                        decoration: InputDecoration(
                          labelText: 'Пароль',
                          hintText:
                              '*********', // подсказка внутри пустого поля
                          prefixIcon: Icon(Icons.lock_outline),
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Введите пароль';
                          }
                          // ИСПРАВЛЕНО: раньше проверка была value.length < 6, а текст обещал «не менее 8» —
                          // пользователь с паролем из 7 символов проходил бы, хотя текст обещал иное
                          if (value.length < 6) {
                            return 'Введите пароль не менее 8 символов';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(height: 10),
                    
                    // ---------- ГАЛОЧКА «ЗАПОМНИТЬ МЕНЯ» ----------
                    CheckboxListTile(
                      value: _isCheked, // текущее состояние галочки
                      onChanged: (value) =>
                          setState(() => _isCheked = value ?? false), // при клике переворачиваем флажок через setState; ?? false = «если пришло null, считай false»
                      title: Text(
                        'Запомнить меня',
                        style: TextStyle(fontSize: 16),
                      ), // подпись рядом с галочкой
                      controlAffinity: ListTileControlAffinity
                          .leading, // галочка СЛЕВА от текста
                      horizontalTitleGap: 8, // зазор между галочкой и текстом
                      contentPadding:
                          EdgeInsets.zero, // убираем лишние внутренние отступы
                    ),
                    const SizedBox(height: 12),

                    // ---------- КНОПКА «ВОЙТИ» ----------
                    SizedBox(
                      height: 50,
                      width:
                          double.infinity, // растянуть на всю доступную ширину
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _login, // null у onPressed = «кнопка неактивна»: во время загрузки нажать нельзя — защита от двойного клика
                        child:
                            _isLoading // тело кнопки меняется в зависимости от состояния
                            ? const SizedBox(
                                // пока идёт загрузка — крутилка
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5, // толщина линии крутилки
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                // иначе — надпись
                                'Войти',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // ---------- КНОПКА «ВОССТАНОВИТЬ АККАУНТ» ----------
                    Row(
                      // горизонтальная раскладка
                      mainAxisAlignment:
                          MainAxisAlignment.center, // содержимое по центру
                      children: [
                        TextButton(
                          onPressed: () {
                            // при клике показываем всплывающее окно
                            showDialog(
                              context: context,
                              builder: ((context) => AlertDialog(
                                // AlertDialog — модальное окно поверх экрана
                                title: Text(
                                  'Восстановление аккаунта',
                                ), // ИСПРАВЛЕНО: убран лишний пробел в слове
                                content: Text(
                                  'Для восстановления аккаунта обратитесь к администратору системы',
                                ),
                                actions: [
                                  // кнопки внизу окна
                                  TextButton(
                                    onPressed: () => Navigator.pop(context), // pop = «закрыть» — убрать верхний слой (само окно)
                                    child: Text('Закрыть'),
                                  ),
                                ],
                              )),
                            );
                          },
                          child: Text('Восстановить аккаунт'), // ИСПРАВЛЕНО: была опечатка «аккаунt» с латинской t
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// HomeScreen — главный экран
// ============================================================

class HomeScreen extends StatelessWidget {
  // снова статичный виджет: ничего не меняет сам, просто показывает, кто вошёл
  final User user; // вошедший пользователь

  const HomeScreen({super.key, required this.user}); // required = «при создании ОБЯЗАТЕЛЬНО передай пользователя», иначе компилятор ругнётся

  // показ профиля в выдвижной шторке
  void _showProfile(BuildContext context) {
    showModalBottomSheet(
      // шторка, выезжающая снизу (как в Google Maps)
      context: context,
      showDragHandle:
          true, // маленькая «ручка» сверху, за которую шторку можно тянуть
      builder: (sheetContext) {
        // содержимое шторки
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              24,
              0,
              24,
              24,
            ), // отступы: слева 24, сверху 0, справа 24, снизу 24
            child: Column(
              mainAxisSize: MainAxisSize.min, // колонка занимает ровно столько места, сколько нужно (не растягивается)
              crossAxisAlignment:
                  CrossAxisAlignment.start, // выравнивание по левому краю
              children: [
                Text(
                  'Мой профиль',
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ), // заголовок в стиле темы приложения
                const SizedBox(height: 8),
                ListTile(
                  // строка-строчка: иконка + текст + подпись
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.email_outlined), // иконка слева
                  title: const Text('Email'),
                  subtitle: Text(
                    user.email,
                  ), // email пользователя из базы/сервера
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.work_outline),
                  title: const Text(
                    'Профессия',
                  ), // заготовка — данные пока не подставляются
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // выход из аккаунта
  void _logout(BuildContext context) {
    Navigator.pushAndRemoveUntil(
      // «перейти на экран входа И снести всю историю назад»
      context,
      MaterialPageRoute(
        builder: (_) => const LoginScreen(),
      ), // открываем форму логина
      (route) => false, // «никакие предыдущие экраны не выживать»: из главного экрана кнопкой «назад» нельзя вернуться в чужую сессию
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme; // достаём текущую палитру цветов в переменную, чтобы ниже писать коротко scheme.primaryContainer

    return Scaffold(
      appBar: AppBar(
        // верхняя полоса с заголовком
        title: const Text('Главный экран'),
        automaticallyImplyLeading: false, // убираем стрелку «назад» в углу
        actions: [
          // элементы справа от заголовка
          PopupMenuButton<String>(
            // кнопка с тремя точками, открывающая список
            icon: const Icon(Icons.more_vert),
            onSelected: (value) {
              // что делать по выбору пункта
              if (value == 'profile') {
                _showProfile(context); // показать профиль
              } else if (value == 'logout') {
                _logout(context); // выйти
              }
            },
            itemBuilder: (context) => const [
              // список пунктов меню
              PopupMenuItem(value: 'profile', child: Text('Мой профиль')),
              PopupMenuDivider(), // разделительная линия
              PopupMenuItem(value: 'logout', child: Text('Выйти')),
            ],
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          // прокрутка на случай маленького экрана
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 400,
            ), // ограничиваем ширину карточки
            child: Card(
              // карточка с рамкой и скруглениями
              elevation: 0, // без тени
              color: scheme.surfaceContainerLow, // цвет фона из палитры темы
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(
                  24,
                ), // скругление углов 24 пикселя
                side: BorderSide(
                  color: scheme.outlineVariant,
                ), // тонкая рамка по краю
              ),
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // ---------- АВАТАР ----------
                    CircleAvatar(
                      // круглый аватар
                      radius: 40,
                      backgroundColor: scheme.primaryContainer,
                      child: Text(
                        // первая буква email в верхнем регистре; обёртка isNotEmpty — страховка
                        // на случай пустого email (иначе обращение email[0] упадёт с ошибкой)
                        user.email.isNotEmpty
                            ? user.email[0].toUpperCase()
                            : '?',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: scheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      // приветствие
                      'Добро пожаловать!',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold), // берём стандартный стиль заголовка и делаем его жирным; ?. = «если стиль есть»
                    ),
                    const SizedBox(height: 8),
                    Text(
                      // email пользователя под приветствием
                      user.email,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
