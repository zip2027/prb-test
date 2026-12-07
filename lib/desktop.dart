import 'package:material_ui/material_ui.dart';
import 'package:my_app1/models.dart';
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

  NamedItem? selectedEquipment;
  NamedItem? selectedType;
  NamedItem? selectedPriority;
  NamedItem? selectedCrew;
  NamedItem? selectedFailureCause;

  List<NamedItem> equipments = [];
  List<NamedItem> types = [];
  List<NamedItem> prioritys = [];
  List<NamedItem> crews = [];
  List<NamedItem> failureCauses = [];

  final TextEditingController _descriptionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final equipData = await _repo.getEquipments(1);
      final typeData = await _repo.getTypes();
      final priorityData = await _repo.getPrioritys();
      final crewData = await _repo.getCrews(1);
      final causeData = await _repo.getFailureCauses();

      if (!mounted) return;

      setState(() {
        equipments = equipData;
        types = typeData;
        prioritys = priorityData;
        crews = crewData;
        failureCauses = causeData;
      });
    } catch (e) {
      print('❌ Ошибка загрузки данных: $e');
    }
  }

  Future<void> saveDataToDatabase() async {
    if (selectedEquipment == null) {
      _showError('Пожалуйста, выберите оборудование!');
      return;
    }
    if (selectedType == null) {
      _showError('Пожалуйста, выберите тип заявки!');
      return;
    }
    if (selectedPriority == null) {
      _showError('Пожалуйста, выберите приоритет!');
      return;
    }
    if (selectedCrew == null) {
      _showError('Пожалуйста, выберите бригаду!');
      return;
    }
    if (_descriptionController.text.trim().isEmpty) {
      _showError('Пожалуйста, заполните описание!');
      return;
    }

    try {
      await _db.connect();

      await _repo.createRequest(
        equipmentId: selectedEquipment!.id,
        typeId: selectedType!.id,
        priorityId: selectedPriority!.id,
        crewId: selectedCrew!.id,
        description: _descriptionController.text.trim(),
        failureCauseId: selectedFailureCause?.id, // null если не выбрано
        statusId: 1, // ID статуса "Новая" — поменяй на реальный
        createdBy: 1, // ID пользователя — поменяй на реальный
      );

      _clearForm();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ Заявка успешно сохранена!')),
        );
      }
    } catch (e) {
      print("❌ Ошибка записи в БД: $e");
      _showError('Не удалось сохранить заявку: $e');
    }
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
      );
    }
  }

  void _clearForm() {
    setState(() {
      selectedEquipment = null;
      selectedType = null;
      selectedPriority = null;
      selectedCrew = null;
      selectedFailureCause = null;
      _descriptionController.clear();
    });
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
                        height: 550,
                        child: Column(
                          children: [
                            DropdownButton<NamedItem>(
                              value: selectedEquipment,
                              hint: const Text('Выберите оборудование'),
                              isExpanded: true,
                              onChanged: (NamedItem? newValue) {
                                setDialogState(() {
                                  selectedEquipment = newValue;
                                });
                              },
                              items: equipments.map((item) {
                                return DropdownMenuItem<NamedItem>(
                                  value: item,
                                  child: Text(item.name),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 12),
                            DropdownButton<NamedItem>(
                              value: selectedType,
                              hint: const Text('Выберите тип заявки'),
                              isExpanded: true,
                              onChanged: (NamedItem? newValue) {
                                setDialogState(() {
                                  selectedType = newValue;
                                });
                              },
                              items: types.map((item) {
                                return DropdownMenuItem<NamedItem>(
                                  value: item,
                                  child: Text(item.name),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 12),
                            DropdownButton<NamedItem>(
                              value: selectedPriority,
                              hint: const Text('Выберите приоритет задачи'),
                              isExpanded: true,
                              onChanged: (NamedItem? newValue) {
                                setDialogState(() {
                                  selectedPriority = newValue;
                                });
                              },
                              items: prioritys.map((item) {
                                return DropdownMenuItem<NamedItem>(
                                  value: item,
                                  child: Text(item.name),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 12),
                            DropdownButton<NamedItem>(
                              value: selectedCrew,
                              hint: const Text('Выберите бригаду'),
                              isExpanded: true,
                              onChanged: (NamedItem? newValue) {
                                setDialogState(() {
                                  selectedCrew = newValue;
                                });
                              },
                              items: crews.map((item) {
                                return DropdownMenuItem<NamedItem>(
                                  value: item,
                                  child: Text(item.name),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 12),
                            DropdownButton<NamedItem>(
                              value: selectedFailureCause,
                              hint: const Text(
                                'Выберите причину (необязательно)',
                              ),
                              isExpanded: true,
                              onChanged: (NamedItem? newValue) {
                                setDialogState(() {
                                  selectedFailureCause = newValue;
                                });
                              },
                              items: failureCauses.map((item) {
                                return DropdownMenuItem<NamedItem>(
                                  value: item,
                                  child: Text(item.name),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _descriptionController,
                                decoration: const InputDecoration(
                                  labelText: 'Описание',
                                  hintText: 'Введите описание...',
                                  border: OutlineInputBorder(),
                                  alignLabelWithHint: true,
                                ),
                                maxLines: null,
                                minLines: 5,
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
