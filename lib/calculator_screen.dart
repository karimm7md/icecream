import 'package:flutter/material.dart';

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  String _display = '0';
  double? _firstOperand;
  String? _operator;
  bool _shouldResetDisplay = false;

  void _onNumberTap(String number) {
    setState(() {
      if (_display == '0' || _shouldResetDisplay) {
        _display = number;
        _shouldResetDisplay = false;
      } else {
        _display += number;
      }
    });
  }

  void _onDecimalTap() {
    setState(() {
      if (_shouldResetDisplay) {
        _display = '0.';
        _shouldResetDisplay = false;
      } else if (!_display.contains('.')) {
        _display += '.';
      }
    });
  }

  void _onOperatorTap(String op) {
    setState(() {
      if (_firstOperand != null && _operator != null && !_shouldResetDisplay) {
        _calculate();
      }
      _firstOperand = double.tryParse(_display);
      _operator = op;
      _shouldResetDisplay = true;
    });
  }

  void _calculate() {
    if (_firstOperand == null || _operator == null) return;
    final second = double.tryParse(_display) ?? 0;
    double result;
    switch (_operator) {
      case '+':
        result = _firstOperand! + second;
        break;
      case '-':
        result = _firstOperand! - second;
        break;
      case '×':
        result = _firstOperand! * second;
        break;
      case '÷':
        result = second == 0 ? 0 : _firstOperand! / second;
        break;
      default:
        result = second;
    }
    setState(() {
      _display = result == result.roundToDouble() ? result.toStringAsFixed(0) : result.toString();
      _firstOperand = null;
      _operator = null;
      _shouldResetDisplay = true;
    });
  }

  void _onEqualsTap() {
    _calculate();
  }

  void _onClearTap() {
    setState(() {
      _display = '0';
      _firstOperand = null;
      _operator = null;
      _shouldResetDisplay = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('حاسبة سريعة'),
        backgroundColor: const Color(0xFF0891B2),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Expanded(
            child: Container(
              alignment: Alignment.bottomRight,
              padding: const EdgeInsets.all(24),
              child: Text(
                _display,
                style: const TextStyle(color: Colors.white, fontSize: 56, fontWeight: FontWeight.w300),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Row(children: [
                  _btn('C', onTap: _onClearTap, color: Colors.grey.shade700),
                  _btn('÷', onTap: () => _onOperatorTap('÷'), color: Colors.orange),
                  _btn('×', onTap: () => _onOperatorTap('×'), color: Colors.orange),
                  _btn('-', onTap: () => _onOperatorTap('-'), color: Colors.orange),
                ]),
                Row(children: [
                  _btn('7', onTap: () => _onNumberTap('7')),
                  _btn('8', onTap: () => _onNumberTap('8')),
                  _btn('9', onTap: () => _onNumberTap('9')),
                  _btn('+', onTap: () => _onOperatorTap('+'), color: Colors.orange),
                ]),
                Row(children: [
                  _btn('4', onTap: () => _onNumberTap('4')),
                  _btn('5', onTap: () => _onNumberTap('5')),
                  _btn('6', onTap: () => _onNumberTap('6')),
                  _btn('=', onTap: _onEqualsTap, color: Colors.teal, flex: 2, height: 144),
                ]),
                Row(children: [
                  _btn('1', onTap: () => _onNumberTap('1')),
                  _btn('2', onTap: () => _onNumberTap('2')),
                  _btn('3', onTap: () => _onNumberTap('3')),
                ]),
                Row(children: [
                  _btn('0', onTap: () => _onNumberTap('0'), flex: 2),
                  _btn('.', onTap: _onDecimalTap),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _btn(String label, {required VoidCallback onTap, Color? color, int flex = 1, double? height}) {
    return Expanded(
      flex: flex,
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: SizedBox(
          height: height ?? 68,
          child: ElevatedButton(
            onPressed: onTap,
            style: ElevatedButton.styleFrom(
              backgroundColor: color ?? Colors.grey.shade900,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(label, style: const TextStyle(fontSize: 22, color: Colors.white)),
          ),
        ),
      ),
    );
  }
}