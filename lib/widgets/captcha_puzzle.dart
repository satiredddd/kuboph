import 'package:flutter/material.dart';
import 'dart:math';

class CaptchaPuzzleDialog extends StatefulWidget {
  final VoidCallback onSuccess;
  final VoidCallback onCancel;

  const CaptchaPuzzleDialog({
    super.key,
    required this.onSuccess,
    required this.onCancel,
  });

  @override
  State<CaptchaPuzzleDialog> createState() => _CaptchaPuzzleDialogState();
}

class _CaptchaPuzzleDialogState extends State<CaptchaPuzzleDialog> {
  final Random _random = Random();
  late int _puzzleType;
  late Map<String, dynamic> _currentPuzzle;
  String? _userAnswer;
  String? _errorMessage;

  // Puzzle types
  final List<Map<String, dynamic>> _mathPuzzles = [
    {'question': 'What is 5 + 3?', 'answer': '8'},
    {'question': 'What is 12 - 7?', 'answer': '5'},
    {'question': 'What is 4 × 2?', 'answer': '8'},
    {'question': 'What is 15 ÷ 3?', 'answer': '5'},
    {'question': 'What is 9 + 6?', 'answer': '15'},
    {'question': 'What is 20 - 8?', 'answer': '12'},
    {'question': 'What is 3 × 5?', 'answer': '15'},
    {'question': 'What is 18 ÷ 2?', 'answer': '9'},
  ];

  final List<Map<String, dynamic>> _colorPuzzles = [
    {
      'question': 'Select the color: RED',
      'options': ['🔴', '🔵', '🟢', '🟡'],
      'answer': '🔴'
    },
    {
      'question': 'Select the color: BLUE',
      'options': ['🔴', '🔵', '🟢', '🟡'],
      'answer': '🔵'
    },
    {
      'question': 'Select the color: GREEN',
      'options': ['🔴', '🔵', '🟢', '🟡'],
      'answer': '🟢'
    },
    {
      'question': 'Select the color: YELLOW',
      'options': ['🔴', '🔵', '🟢', '🟡'],
      'answer': '🟡'
    },
  ];

  final List<Map<String, dynamic>> _shapePuzzles = [
    {
      'question': 'Select the CIRCLE',
      'options': ['⭕', '⬛', '🔺', '⬟'],
      'answer': '⭕'
    },
    {
      'question': 'Select the SQUARE',
      'options': ['⭕', '⬛', '🔺', '⬟'],
      'answer': '⬛'
    },
    {
      'question': 'Select the TRIANGLE',
      'options': ['⭕', '⬛', '🔺', '⬟'],
      'answer': '🔺'
    },
    {
      'question': 'Select the HEXAGON',
      'options': ['⭕', '⬛', '🔺', '⬟'],
      'answer': '⬟'
    },
  ];

  final List<Map<String, dynamic>> _animalPuzzles = [
    {
      'question': 'Select the DOG',
      'options': ['🐕', '🐈', '🐘', '🦁'],
      'answer': '🐕'
    },
    {
      'question': 'Select the CAT',
      'options': ['🐕', '🐈', '🐘', '🦁'],
      'answer': '🐈'
    },
    {
      'question': 'Select the ELEPHANT',
      'options': ['🐕', '🐈', '🐘', '🦁'],
      'answer': '🐘'
    },
    {
      'question': 'Select the LION',
      'options': ['🐕', '🐈', '🐘', '🦁'],
      'answer': '🦁'
    },
  ];

  @override
  void initState() {
    super.initState();
    _generatePuzzle();
  }

  void _generatePuzzle() {
    setState(() {
      _puzzleType = _random.nextInt(4); // 0-3 for 4 puzzle types
      _userAnswer = null;
      _errorMessage = null;

      switch (_puzzleType) {
        case 0:
          // Math puzzle
          _currentPuzzle = _mathPuzzles[_random.nextInt(_mathPuzzles.length)];
          break;
        case 1:
          // Color puzzle
          _currentPuzzle = _colorPuzzles[_random.nextInt(_colorPuzzles.length)];
          // Shuffle options
          List<String> options = List.from(_currentPuzzle['options']);
          options.shuffle(_random);
          _currentPuzzle = Map.from(_currentPuzzle);
          _currentPuzzle['options'] = options;
          break;
        case 2:
          // Shape puzzle
          _currentPuzzle = _shapePuzzles[_random.nextInt(_shapePuzzles.length)];
          // Shuffle options
          List<String> options = List.from(_currentPuzzle['options']);
          options.shuffle(_random);
          _currentPuzzle = Map.from(_currentPuzzle);
          _currentPuzzle['options'] = options;
          break;
        case 3:
          // Animal puzzle
          _currentPuzzle = _animalPuzzles[_random.nextInt(_animalPuzzles.length)];
          // Shuffle options
          List<String> options = List.from(_currentPuzzle['options']);
          options.shuffle(_random);
          _currentPuzzle = Map.from(_currentPuzzle);
          _currentPuzzle['options'] = options;
          break;
      }
    });
  }

  void _verifyAnswer() {
    if (_userAnswer == null) {
      setState(() {
        _errorMessage = 'Please provide an answer';
      });
      return;
    }

    if (_userAnswer == _currentPuzzle['answer']) {
      widget.onSuccess();
      Navigator.pop(context);
    } else {
      setState(() {
        _errorMessage = 'Incorrect answer. Try again.';
      });
      Future.delayed(const Duration(seconds: 1), () {
        _generatePuzzle();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Row(
              children: [
                Icon(Icons.security, color: Color(0xFF8B7355), size: 28),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Verify You\'re Human',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Error message
            if (_errorMessage != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade300),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline, color: Colors.red.shade700, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: TextStyle(
                          color: Colors.red.shade700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // Question
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: Text(
                _currentPuzzle['question'],
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 20),

            // Answer input based on puzzle type
            if (_puzzleType == 0)
              // Math puzzle - text input
              TextField(
                onChanged: (value) {
                  setState(() {
                    _userAnswer = value;
                  });
                },
                decoration: InputDecoration(
                  hintText: 'Enter your answer',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  prefixIcon: const Icon(Icons.calculate),
                ),
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              )
            else
              // Multiple choice puzzles
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: (_currentPuzzle['options'] as List<String>).map((option) {
                  final isSelected = _userAnswer == option;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _userAnswer = option;
                      });
                    },
                    child: Container(
                      width: 70,
                      height: 70,
                      decoration: BoxDecoration(
                        color: isSelected ? Color(0xFF8B7355) : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected ? Color(0xFF8B7355) : Colors.grey[300]!,
                          width: 2,
                        ),
                        boxShadow: [
                          if (isSelected)
                            BoxShadow(
                              color: Color(0xFF8B7355).withOpacity(0.3),
                              blurRadius: 8,
                              spreadRadius: 2,
                            ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          option,
                          style: TextStyle(
                            fontSize: 36,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),

            const SizedBox(height: 24),

            // Buttons
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () {
                      widget.onCancel();
                      Navigator.pop(context);
                    },
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _verifyAnswer,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF8B7355),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'Verify',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Refresh button
            TextButton.icon(
              onPressed: _generatePuzzle,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Get Different Puzzle'),
              style: TextButton.styleFrom(
                foregroundColor: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Usage example:
void showCaptchaPuzzle(BuildContext context, VoidCallback onSuccess) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => CaptchaPuzzleDialog(
      onSuccess: onSuccess,
      onCancel: () {
        // Handle cancel
      },
    ),
  );
}