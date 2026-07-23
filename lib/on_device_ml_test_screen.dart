import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:flutter/services.dart';

class OnDeviceMLTestScreen extends StatefulWidget {
  const OnDeviceMLTestScreen({super.key});

  @override
  State<OnDeviceMLTestScreen> createState() => _OnDeviceMLTestScreenState();
}

class _OnDeviceMLTestScreenState extends State<OnDeviceMLTestScreen> {
  String _status = "Initializing Model...";
  Interpreter? _interpreter;
  List<String>? _labels;

  @override
  void initState() {
    super.initState();
    _initOnDeviceML();
  }

  Future<void> _initOnDeviceML() async {
    try {
      // 1. Load Local Model from Assets
      _interpreter = await Interpreter.fromAsset('assets/models/mobilenet_v1_1.0_224_quant.tflite');

      // 2. Load Labels
      final labelsData = await rootBundle.loadString('assets/models/labels_mobilenet_quant_v1_224.txt');
      _labels = labelsData.split('\n');

      setState(() {
        _status = "✅ On-Device Model Loaded Successfully!\nReady for Offline Prediction.";
      });
      print(_status);
    } catch (e) {
      setState(() {
        _status = "Error loading model: $e";
      });
      print(_status);
    }
  }

  @override
  void dispose() {
    _interpreter?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('On-Device ML Test')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.memory, size: 80, color: Colors.blueAccent),
              const SizedBox(height: 20),
              Text(
                _status,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    );
  }
}