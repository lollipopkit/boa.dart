import 'package:boa/boa.dart' as boa;
import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late boa.BoaContext _boa;
  String? _result;
  String? _error;

  @override
  void initState() {
    super.initState();
    _boa = boa.BoaContext();
    _runEval();
  }

  void _runEval() {
    try {
      final value = _boa.eval('1 + 2 * 3');
      setState(() {
        _result = value;
        _error = null;
      });
    } on boa.BoaException catch (e) {
      setState(() {
        _error = e.message;
      });
    }
  }

  @override
  void dispose() {
    _boa.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const textStyle = TextStyle(fontSize: 25);
    const spacerSmall = SizedBox(height: 10);
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Boa Native Assets'),
        ),
        body: SingleChildScrollView(
          child: Container(
            padding: const EdgeInsets.all(10),
            child: Column(
              children: [
                const Text(
                  'Runs JavaScript through Boa compiled as a native asset.',
                  style: textStyle,
                  textAlign: .center,
                ),
                spacerSmall,
                if (_result != null)
                  Text(
                    '1 + 2 * 3 = $_result',
                    style: textStyle,
                    textAlign: .center,
                  )
                else if (_error != null)
                  Text(
                    'Error: $_error',
                    style: textStyle,
                    textAlign: .center,
                  )
                else
                  const Text(
                    'Running Boa...',
                    style: textStyle,
                    textAlign: .center,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
