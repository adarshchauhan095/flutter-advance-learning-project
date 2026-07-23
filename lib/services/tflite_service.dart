import 'dart:io';
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;

class OnDeviceMLService {
  Interpreter? _interpreter;
  List<String>? _labels;

  // 1. Load Model into Mobile Memory
  Future<void> loadModel() async {
    try {
      // Load TFLite Model from Assets
      _interpreter = await Interpreter.fromAsset('assets/models/mobilenet_v2.tflite');

      // Load Labels File
      final labelsData = await rootBundle.loadString('assets/models/labels.txt');
      _labels = labelsData.split('\n');

      print("✅ On-Device TFLite Model Loaded Successfully!");
    } catch (e) {
      print("Error loading TFLite model: $e");
    }
  }

  // 2. Perform Inference (Local Prediction Without Internet)
  Future<String> classifyImage(File imageFile) async {
    if (_interpreter == null || _labels == null) {
      return "Model not initialized";
    }

    // Read Image Bytes
    final imageBytes = await imageFile.readAsBytes();
    img.Image? oriImage = img.decodeImage(imageBytes);

    if (oriImage == null) return "Invalid Image";

    // Resize image to Model Input Specs (e.g., 224x224 pixels)
    img.Image resizedImage = img.copyResize(oriImage, width: 224, height: 224);

    // Convert Image to Tensor Matrix [1, 224, 224, 3]
    var input = _imageToMatrix(resizedImage);

    // Output Buffer Array for probabilities
    var output = List.filled(1 * 1001, 0.0).reshape([1, 1001]);

    // ⚡ Execute Local On-Device Inference
    _interpreter!.run(input, output);

    // Find highest probability score
    List<double> probabilities = List<double>.from(output[0]);
    int highestProbIndex = 0;
    double maxProb = 0.0;

    for (int i = 0; i < probabilities.length; i++) {
      if (probabilities[i] > maxProb) {
        maxProb = probabilities[i];
        highestProbIndex = i;
      }
    }

    String label = _labels![highestProbIndex];
    return "Prediction: $label (${(maxProb * 100).toStringAsFixed(1)}% confidence)";
  }

  // Helper method: Convert Image to 3D Matrix
  List<List<List<List<double>>>> _imageToMatrix(img.Image image) {
    var convertedBytes = List.generate(
      1,
          (i) => List.generate(
        224,
            (y) => List.generate(
          224,
              (x) {
            var pixel = image.getPixel(x, y);
            return [
              pixel.r / 255.0,
              pixel.g / 255.0,
              pixel.b / 255.0,
            ];
          },
        ),
      ),
    );
    return convertedBytes;
  }

  void close() {
    _interpreter?.close();
  }
}