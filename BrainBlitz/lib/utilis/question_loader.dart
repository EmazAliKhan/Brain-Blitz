// lib/utils/question_loader.dart
import 'dart:math';
import 'dart:convert';
import 'package:flutter/services.dart';

class QuestionLoader {
  static Future<List<Map<String, dynamic>>> loadQuestions() async {
    try {
      String jsonString = await rootBundle.loadString('assets/questions.json');
      Map<String, dynamic> data = jsonDecode(jsonString);
      List<Map<String, dynamic>> questions = List<Map<String, dynamic>>.from(data['questions']);

      // ✅ Shuffle questions randomly
      questions.shuffle(Random());

      return questions;
    } catch (e) {
      print("Error loading questions: $e");
      return [];
    }
  }
}