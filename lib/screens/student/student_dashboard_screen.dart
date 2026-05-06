import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../services/shared_preferences_service.dart';
import 'dart:math';

class StudentDashboardScreen extends StatefulWidget {
  const StudentDashboardScreen({super.key});

  @override
  State<StudentDashboardScreen> createState() => _StudentDashboardScreenState();
}

class _StudentDashboardScreenState extends State<StudentDashboardScreen> {
  int _totalPractices = 0;
  int _totalSubjects = 0;
  bool _isLoading = true;
  String _motivationalPhrase = '';
  bool _isFunnyPhrase = false;

  // Смешные фразы (10)
  static const List<String> _funnyPhrases = [
    'Код работает — не трогай. Код не работает — тоже не трогай, само починится',
    'Если ты не можешь решить проблему, попробуй погуглить. Ой, а это уже решение!',
    'Ты не ленивый, ты просто в режиме энергосбережения',
    'Лучше сделать и пожалеть, чем не сделать и потом жалеть, что не сделал',
    'Твой код работает? Не трогай его! Он как спящий дракон',
    'Если ничего не помогает — прочитай инструкцию. А, нет, инструкция для слабаков',
    'Ты не прокрастинируешь, ты просто даёшь идее "созреть"',
    'Успех — это 1% таланта и 99% гугления',
    'Если ты устал — полежи. Это не лень, это рефакторинг организма',
    'Ты не опоздал, ты просто пришёл в альтернативное время',
  ];

  // Обычные фразы (20)
  static const List<String> _normalPhrases = [
    'Каждый эксперт когда-то был новичком',
    'Маленький шаг каждый день приводит к большим результатам',
    'Учёба — это не гонка, а путешествие',
    'Ошибки — это доказательство того, что ты пытаешься',
    'Твой потенциал безграничен',
    'Самое сложное — начать. Дальше будет легче',
    'Не бойся ошибаться, бойся не пытаться',
    'Успех приходит к тем, кто не сдаётся',
    'Каждая практика делает тебя сильнее',
    'Ты способен на большее, чем думаешь',
    'Знания — это сила, умноженная на действие',
    'Сегодня ты делаешь то, что другие не хотят. Завтра ты получишь то, что другие не могут',
    'Твой главный соперник — ты сам вчера',
    'Дисциплина — это мост между целями и достижениями',
    'Не считай дни, пусть дни считаются',
    'Лучшее время для начала — сейчас',
    'То, что кажется невозможным сегодня, завтра станет твоим опытом',
    'У тебя есть ровно столько времени, сколько нужно',
    'Не останавливайся, когда тяжело. Останавливайся, когда закончил',
    'Ты учишься не для оценок, а для жизни',
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
    _generateRandomPhrase();
  }

  void _generateRandomPhrase() {
    final random = Random();
    // 30% шанс показать смешную фразу, 70% - обычную
    if (random.nextDouble() < 0.3) {
      setState(() {
        _motivationalPhrase = _funnyPhrases[random.nextInt(_funnyPhrases.length)];
        _isFunnyPhrase = true;
      });
    } else {
      setState(() {
        _motivationalPhrase = _normalPhrases[random.nextInt(_normalPhrases.length)];
        _isFunnyPhrase = false;
      });
    }
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final apiService = Provider.of<ApiService>(context, listen: false);

      // Загружаем предметы студента
      final subjects = await apiService.getStudentSubjects();
      
      int totalPractices = 0;
      for (var subject in subjects) {
        totalPractices += subject.practiceCount;
      }

      if (mounted) {
        setState(() {
          _totalPractices = totalPractices;
          _totalSubjects = subjects.length;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _loadData,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Верхняя часть
            Expanded(
              flex: 2,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'ВСЕГО ПРАКТИК',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Colors.grey[600],
                            letterSpacing: 2,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                    const SizedBox(height: 16),
                    // Огромное число
                    _isLoading
                        ? const CircularProgressIndicator()
                        : Container(
                            width: 200,
                            height: 200,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                colors: [Colors.blue, Colors.green],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.blue.withOpacity(0.3),
                                  blurRadius: 30,
                                  spreadRadius: 5,
                                ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                '$_totalPractices',
                                style: const TextStyle(
                                  fontSize: 80,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  shadows: [
                                    Shadow(
                                      color: Colors.black26,
                                      blurRadius: 10,
                                      offset: Offset(2, 2),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                    const SizedBox(height: 24),
                    // Дополнительная информация
                    _isLoading
                        ? const SizedBox()
                        : Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.grey[100],
                              borderRadius: BorderRadius.circular(30),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.library_books,
                                  size: 20,
                                  color: Colors.blue,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '$_totalSubjects ${_pluralize(_totalSubjects, "предмет", "предмета", "предметов")}',
                                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              ],
                            ),
                          ),
                  ],
                ),
              ),
            ),

            // Нижняя часть с мотивирующей фразой
            Expanded(
              flex: 1,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Иконка
                    Icon(
                      _isFunnyPhrase ? Icons.emoji_emotions : Icons.lightbulb,
                      size: 48,
                      color: _isFunnyPhrase ? Colors.orange : Colors.amber,
                    ),
                    const SizedBox(height: 16),
                    // Мотивирующая фраза
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: _isFunnyPhrase
                            ? Colors.orange.withOpacity(0.1)
                            : Colors.blue.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: _isFunnyPhrase
                              ? Colors.orange.withOpacity(0.3)
                              : Colors.blue.withOpacity(0.2),
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            _motivationalPhrase,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                  fontStyle: FontStyle.italic,
                                  height: 1.5,
                                  color: Colors.grey[800],
                                ),
                          ),
                          if (_isFunnyPhrase) ...[
                            const SizedBox(height: 8),
                            Text(
                              '😄',
                              style: TextStyle(fontSize: 24),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Кнопка для смены фразы
                    TextButton.icon(
                      onPressed: _generateRandomPhrase,
                      icon: const Icon(Icons.refresh, size: 18),
                      label: const Text('Другая фраза'),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _pluralize(int count, String one, String two, String five) {
    int mod10 = count % 10;
    int mod100 = count % 100;
    
    if (mod10 == 1 && mod100 != 11) {
      return one;
    } else if (mod10 >= 2 && mod10 <= 4 && (mod100 < 10 || mod100 >= 20)) {
      return two;
    } else {
      return five;
    }
  }
}