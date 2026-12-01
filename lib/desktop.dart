import 'package:material_ui/material_ui.dart';
void main(){
  runApp(const MyApp());
}
class MyApp extends StatelessWidget{
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(title: 'DesktopClient',theme: ThemeData(colorSchemeSeed: Colors.pink),home: HomeScreen(),);
  }
}
class HomeScreen extends StatefulWidget{
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState()=>_HomeScreen();
}
class _HomeScreen extends State<HomeScreen>{
  final _equipmentController = TextEditingController();
  final _typeController = TextEditingController();
  final _priorityController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _failureController = TextEditingController();
  final _crewController = TextEditingController();
  String? selectedCity; // Переменная для хранения выбранного значения
  final List<String> cities = ['Москва', 'Санкт-Петербург', 'Казань'];



  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ElevatedButton(
  onPressed: () {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Введите данные'),
          content: Form(
            child: Column(
              mainAxisSize: MainAxisSize.min, // Чтобы форма не растягивалась
              children: [
                DropdownButton<String>(
                  value: selectedCity,
                  hint: Text('Выберите город'), // Подсказка, если ничего не выбрано
                  onChanged: (String? newValue) {
                    setState(() {
                      selectedCity = newValue;
                    });
                  },
                  items: cities.map<DropdownMenuItem<String>>((String city) {
                    return DropdownMenuItem<String>(
                      value: city,
                      child: Text(city),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  decoration: const InputDecoration(labelText: 'Email'),
                  keyboardType: TextInputType.emailAddress,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context), // Закрыть
              child: const Text('Отмена'),
            ),
            ElevatedButton(
              onPressed: () {
                // Здесь ваша логика отправки формы
                print('Форма отправлена!');
                Navigator.pop(context); // Закрыть окно после отправки
              },
              child: const Text('Отправить'),
            ),
          ],
        );
      },
    );
  },
  child: const Text('Открыть форму'),
),

    );
    
  }

}