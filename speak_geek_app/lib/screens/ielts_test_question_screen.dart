import 'package:flutter/material.dart';

class IeltsTestQuestionScreen extends StatefulWidget {
  const IeltsTestQuestionScreen({super.key});

  @override
  State<IeltsTestQuestionScreen> createState() => _IeltsTestQuestionScreenState();
}

class _IeltsTestQuestionScreenState extends State<IeltsTestQuestionScreen> {
  final Map<int, dynamic> _answers = {};

  @override
  Widget build(BuildContext context) {
    final questions = _buildQuestions();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ilets Test Question'),
      ),
      body: SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: questions.length + 1,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            if (index == questions.length) {
              return ElevatedButton(
                onPressed: _calculateScore,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Theme.of(context).primaryColor,
                ),
                child: const Text(
                  'Submit Answers',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              );
            }

            final q = questions[index];
            return _QuestionCard(
              number: q.number,
              title: q.title,
              description: q.description,
              options: q.options,
              type: q.type,
              groupValue: _answers[q.number],
              onChanged: (val) {
                setState(() {
                  if (q.type == QuestionType.multiple) {
                    final current = Set<String>.from(_answers[q.number] ?? <String>{});
                    if (val is String) {
                      if (current.contains(val)) {
                        current.remove(val);
                      } else {
                        current.add(val);
                      }
                      _answers[q.number] = current;
                    }
                  } else {
                    _answers[q.number] = val;
                  }
                });
              },
            );
          },
        ),
      ),
    );
  }

  // Correct answers map
  Map<int, dynamic> get _correctAnswers => {
    1: 'C',
    2: 'A',
    3: 'C',
    4: 'B',
    5: '9:30 AM',
    6: 'At the bus stop',
    7: 'Passport & money',
    8: {'Heavy rainfall', 'Drought relief grants', 'Airplane emergency landing'},
    9: '\$4 million',
    10: 'Water supply',
    11: 'Too small',
    12: 'Medical researchers',
    13: 'Boats',
    14: 'Equipment',
    15: 'Engineering',
    16: 'In the Main Hall',
    17: 'Optional',
    18: 'Fortnightly',
    19: 'YES',
    20: 'YES',
    21: 'NO',
    22: 'YES',
  };

  List<Question> _buildQuestions() {
    return [
      Question(
        number: 1,
        title: '1. What does her briefcase look like? (Shape)',
        description: 'Choose the correct picture (A, B, or C).\n\nShape: A Square, B Rectangular, C Rectangular',
        options: const ['A', 'B', 'C'],
        type: QuestionType.single,
      ),
      Question(
        number: 2,
        title: '2. What does her briefcase look like? (Color)',
        description: 'Choose the correct picture (A, B, or C).\n\nColor: A Black, B Brown, C Black',
        options: const ['A', 'B', 'C'],
        type: QuestionType.single,
      ),
      Question(
        number: 3,
        title: '3. What does her briefcase look like? (Lock)',
        description: 'Choose the correct picture (A, B, or C).\n\nLock: A Single, B Double, C None',
        options: const ['A', 'B', 'C'],
        type: QuestionType.single,
      ),
      Question(
        number: 4,
        title: '4. What does her briefcase look like? (Handle)',
        description: 'Choose the correct picture (A, B, or C).\n\nHandle: A One, B Two straps, C One long strap',
        options: const ['A', 'B', 'C'],
        type: QuestionType.single,
      ),
      Question(
        number: 5,
        title: '5. When did she lose her briefcase?',
        options: const ['9:15 AM', '9:30 AM', '9:45 AM'],
        type: QuestionType.single,
      ),
      Question(
        number: 6,
        title: '6. Where was she standing when she lost it?',
        options: const ['At the bus stop', 'Near the ticket office', 'On the platform'],
        type: QuestionType.single,
      ),
      Question(
        number: 7,
        title: '7. What was inside the briefcase?',
        options: const ['Passport & keys', 'Passport & money', 'Money & ID card'],
        type: QuestionType.single,
      ),
      Question(
        number: 8,
        title: '8. Tick the THREE items mentioned in the news:',
        options: const [
          'Heavy rainfall',
          'Drought relief grants',
          'Airplane emergency landing',
          'Oil spill clean-up',
          'Road accident on motorway',
          'Bushfire warnings',
        ],
        type: QuestionType.multiple,
      ),
      Question(
        number: 9,
        title: 'The Government plans to give \$ ______ to assist farmers.',
        options: const ['\$400,000', '\$4 million', '\$40 million'],
        type: QuestionType.single,
      ),
      Question(
        number: 10,
        title: 'The money was originally for improving Sydney’s ______',
        options: const ['Housing', 'Transport system', 'Water supply'],
        type: QuestionType.single,
      ),
      Question(
        number: 11,
        title: 'Farmers say the money will not help because it is ______',
        options: const ['Too small', 'Late', 'Misallocated'],
        type: QuestionType.single,
      ),
      Question(
        number: 12,
        title: 'The aeroplane was carrying ______',
        options: const ['Business passengers', 'Scientists', 'Medical researchers'],
        type: QuestionType.single,
      ),
      Question(
        number: 13,
        title: 'Passengers were rescued by ______',
        options: const ['Helicopter', 'Boats', 'Fire trucks'],
        type: QuestionType.single,
      ),
      Question(
        number: 14,
        title: 'They lost their ______',
        options: const ['Luggage', 'Equipment', 'Documents'],
        type: QuestionType.single,
      ),
      Question(
        number: 15,
        title: 'The student is looking for the School of ______',
        options: const ['Economics', 'Architecture', 'Engineering'],
        type: QuestionType.single,
      ),
      Question(
        number: 16,
        title: 'The orientation meeting will take place ______',
        options: const ['In Lecture Hall A', 'In the Main Hall', 'In the Library'],
        type: QuestionType.single,
      ),
      Question(
        number: 17,
        title: 'Attendance at lectures is ______',
        options: const ['Compulsory', 'Optional', 'Attendance is checked'],
        type: QuestionType.single,
      ),
      Question(
        number: 18,
        title: 'Tutorials take place ______',
        options: const ['Every week', 'Fortnightly', 'Monthly'],
        type: QuestionType.single,
      ),
      Question(
        number: 19,
        title: '19. Scientists are interested in forestry effect on animals',
        options: const ['YES', 'NO', 'NOT GIVEN'],
        type: QuestionType.single,
      ),
      Question(
        number: 20,
        title: '20. PVA has been used in Australia for many years',
        options: const ['YES', 'NO', 'NOT GIVEN'],
        type: QuestionType.single,
      ),
      Question(
        number: 21,
        title: '21. A species is extinct when only one individual exists',
        options: const ['YES', 'NO', 'NOT GIVEN'],
        type: QuestionType.single,
      ),
      Question(
        number: 22,
        title: '22. Extinction is a naturally occurring phenomenon',
        options: const ['YES', 'NO', 'NOT GIVEN'],
        type: QuestionType.single,
      ),
    ];
  }

  String _formatAnswer(dynamic answer) {
    if (answer == null) return 'Not answered';
    if (answer is Set<String>) {
      return answer.join(', ');
    }
    return answer.toString();
  }

  void _calculateScore() {
    int correctCount = 0;
    int totalQuestions = _correctAnswers.length;
    List<Map<String, dynamic>> results = [];

    for (int qNum = 1; qNum <= totalQuestions; qNum++) {
      final userAnswer = _answers[qNum];
      final correctAnswer = _correctAnswers[qNum];
      bool isCorrect = false;
      String userAnswerStr = _formatAnswer(userAnswer);
      String correctAnswerStr = _formatAnswer(correctAnswer);

      if (qNum == 8) {
        // Multiple choice question - must match all three items
        if (userAnswer is Set<String> && correctAnswer is Set<String>) {
          isCorrect = userAnswer.length == correctAnswer.length &&
              userAnswer.every((item) => correctAnswer.contains(item)) &&
              correctAnswer.every((item) => userAnswer.contains(item));
        }
      } else {
        // Single choice question - exact match (case-sensitive for most, but handle variations)
        if (userAnswer != null && correctAnswer != null) {
          final userStr = userAnswer.toString().trim();
          final correctStr = correctAnswer.toString().trim();
          isCorrect = userStr == correctStr;
        }
      }

      if (isCorrect) {
        correctCount++;
      }

      results.add({
        'question': qNum,
        'userAnswer': userAnswerStr,
        'correctAnswer': correctAnswerStr,
        'isCorrect': isCorrect,
      });
    }

    final score = correctCount;
    final percentage = (correctCount / totalQuestions * 100).round();

    _showResultsDialog(score, totalQuestions, percentage, results);
  }

  void _showResultsDialog(int score, int total, int percentage, List<Map<String, dynamic>> results) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Test Results'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: percentage >= 70 ? Colors.green.shade50 : percentage >= 50 ? Colors.orange.shade50 : Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    Text(
                      'Score: $score / $total',
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$percentage%',
                      style: TextStyle(
                        fontSize: 20,
                        color: percentage >= 70 ? Colors.green : percentage >= 50 ? Colors.orange : Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Answer Review:',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...results.map((result) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: result['isCorrect'] ? Colors.green : Colors.red,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              '${result['question']}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Your: ${result['userAnswer']}',
                                style: TextStyle(
                                  color: result['isCorrect'] ? Colors.green.shade700 : Colors.red.shade700,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                'Correct: ${result['correctAnswer']}',
                                style: const TextStyle(
                                  color: Colors.grey,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pop(); // Go back to IELTS Book screen
            },
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

enum QuestionType { single, multiple }

class Question {
  final int number;
  final String title;
  final String? description;
  final List<String> options;
  final QuestionType type;

  const Question({
    required this.number,
    required this.title,
    this.description,
    required this.options,
    required this.type,
  });
}

class _QuestionCard extends StatelessWidget {
  final int number;
  final String title;
  final String? description;
  final List<String> options;
  final QuestionType type;
  final dynamic groupValue;
  final ValueChanged<dynamic> onChanged;

  const _QuestionCard({
    required this.number,
    required this.title,
    required this.description,
    required this.options,
    required this.type,
    required this.groupValue,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            if (description != null) ...[
              const SizedBox(height: 8),
              Text(description!, style: const TextStyle(fontSize: 13, color: Colors.black87)),
            ],
            const SizedBox(height: 12),
            ...options.map((opt) => _buildOption(opt)).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildOption(String opt) {
    if (type == QuestionType.multiple) {
      final selected = (groupValue is Set<String>) && (groupValue as Set<String>).contains(opt);
      return CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        value: selected,
        title: Text(opt),
        onChanged: (_) => onChanged(opt),
      );
    } else {
      return RadioListTile<String>(
        contentPadding: EdgeInsets.zero,
        value: opt,
        groupValue: groupValue as String?,
        title: Text(opt),
        onChanged: onChanged,
      );
    }
  }
}


