import 'package:material_ui/material_ui.dart';
import 'package:my_app1/db_sql.dart';
import 'package:my_app1/query_repository.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DesktopClient',
      theme: ThemeData(colorSchemeSeed: Colors.pink),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final Database _db = Database();
  late final QueryRepository _repo = QueryRepository(_db);

  String? selectedEquipments;
  String? selectedType;
  String? selectedPriority;
  String? selectedCrew;
  List<String> equipments = [];
  List<String> types = [];
  List<String> prioritys = [];
  List<String> crews = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final data = await _repo.getEquipments(1);
    final type = await _repo.getTypes();
    final priority = await _repo.getPrioritys();
    final crew = await _repo.getCrews(1);
    if (!mounted) return;

    setState(() {
      equipments = data
          .map((row) => row.toString().trim())
          .cast<String>()
          .toList();
      types = type.map((row) => row.toString().trim()).cast<String>().toList();
      prioritys = priority
          .map((row) => row.toString().trim())
          .cast<String>()
          .toList();
      crews = crew.map((row) => row.toString().trim()).cast<String>().toList();
    });
  }

  Future<void> saveDataToDatabase() async {
    if (selectedEquipments == null || selectedEquipments!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Пожалуйста, выберите оборудование!')),
      );
      return;
    }

    try {
      // TODO: Здесь твой реальный запрос в БД
      // await _db.query(
      //   'INSERT INTO requests (equipment_name) VALUES (@city)',
      //   parameters: {'city': selectedCity},
      // );

      print("✅ Успешно сохраняем в БД: $selectedEquipments");

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Данные сохранены: $selectedEquipments')),
      );
    } catch (e) {
      print("❌ Ошибка записи в БД: $e");
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Ошибка при сохранении')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: () {
            showDialog(
              context: context,
              builder: (BuildContext dialogContext) {
                return StatefulBuilder(
                  builder: (context, setDialogState) {
                    return AlertDialog(
                      title: const Text('Введите данные для заявки'),
                      content: SizedBox(
                        width: 500,
                        height: 500,
                        child: Column(
                          children: [
                            // Дропдаун оборудования
                            DropdownButton<String>(
                              value: selectedEquipments,
                              hint: const Text('Выберите оборудование'),
                              isExpanded: true,
                              onChanged: (String? newValue) {
                                setDialogState(() {
                                  selectedEquipments = newValue;
                                });
                              },
                              items: equipments.map((String cityName) {
                                return DropdownMenuItem<String>(
                                  value: cityName,
                                  child: Text(cityName),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 16),
                            DropdownButton<String>(
                              value: selectedType,
                              hint: const Text('Выберите тип заявки'),
                              isExpanded: true,
                              onChanged: (String? newValue) {
                                setDialogState(() {
                                  selectedType = newValue;
                                });
                              },
                              items: types.map((String cityName) {
                                return DropdownMenuItem<String>(
                                  value: cityName,
                                  child: Text(cityName),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 16),
                            DropdownButton<String>(
                              value: selectedPriority,
                              hint: const Text('Выберите приоритет задачи'),
                              isExpanded: true,
                              onChanged: (String? newValue) {
                                setDialogState(() {
                                  selectedPriority = newValue;
                                });
                              },
                              items: prioritys.map((String cityName) {
                                return DropdownMenuItem<String>(
                                  value: cityName,
                                  child: Text(cityName),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 16),
                            DropdownButton<String>(
                              value: selectedCrew,
                              hint: const Text('Выберите бригаду'),
                              isExpanded: true,
                              onChanged: (String? newValue) {
                                setDialogState(() {
                                  selectedCrew = newValue;
                                });
                              },
                              items: crews.map((String cityName) {
                                return DropdownMenuItem<String>(
                                  value: cityName,
                                  child: Text(cityName),
                                );
                              }).toList(),
                            ),

                            // Большое поле описания с растягиванием
                            const SizedBox(height: 16),
                            SizedBox(
                              height: 70 ,
                              child: TextFormField(
                                decoration: const InputDecoration(
                                  labelText: 'Описание',
                                  hintText: 'Введите описание...',
                                  border: OutlineInputBorder(),
                                  alignLabelWithHint: true,
                                ),
                                maxLines: null,
                                minLines: 10,
                                keyboardType: TextInputType.multiline,
                                textInputAction: TextInputAction.newline,
                              ),
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              height: 70,
                              child: TextFormField(
                                decoration: const InputDecoration(
                                  labelText: 'Причина',
                                  hintText: 'Введите причину...',
                                  border: OutlineInputBorder(),
                                  alignLabelWithHint: true,
                                ),
                                maxLines: null,
                                minLines: 10,
                                keyboardType: TextInputType.multiline,
                                textInputAction: TextInputAction.newline,
                              ),
                            ),
                          ],
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(dialogContext),
                          child: const Text('Отмена'),
                        ),
                        ElevatedButton(
                          onPressed: () async {
                            await saveDataToDatabase();
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext);
                            }
                          },
                          child: const Text('Отправить'),
                        ),
                      ],
                    );
                  },
                );
              },
            );
          },
          child: const Text('Открыть форму'),
        ),
      ),
    );
  }
}
