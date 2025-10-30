import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

class ArticleAIService {
  final Function(double)? updateProgress;
  final BuildContext context;

  ArticleAIService({this.updateProgress, required this.context});

  Future<void> pickFileForAI({String? fileType}) async {
    List<String> allowedExtensions;
    if (fileType == 'Image') {
      allowedExtensions = ['jpg', 'png'];
    } else if (fileType == 'Audio') {
      allowedExtensions = ['mp3', 'wav', 'm4a'];
    } else if (fileType == 'Document') {
      allowedExtensions = ['pdf', 'docx'];
    } else {
      allowedExtensions = ['jpg', 'png', 'pdf', 'docx', 'mp3', 'wav', 'm4a'];
    }

    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: allowedExtensions,
      withData: true,
    );

    if (result != null && result.files.isNotEmpty) {
      PlatformFile file = result.files.first;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("File selected: ${file.name}")),
      );

      // Show the loading dialog before processing.
      showLoadingDialog(context);

      await _processFileForAI(file);
    }
  }

  Future<void> _processFileForAI(PlatformFile file) async {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Processing ${file.name}...")),
    );

    String extractedText = "";

    if (file.extension == 'jpg' || file.extension == 'png') {
      extractedText = await _processImageWithOCR(file); // Process Image
    } else if (file.extension == 'pdf') {
      extractedText = await _extractTextFromPDF(file); // Process PDF
    } else if (file.extension == 'docx') {
      // extractedText = await _extractTextFromDOCX(file); // Process DOCX
    }

    if (extractedText.isEmpty ||
        extractedText.contains("OCR processing failed")) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                "AI could not extract readable text. Try a different file.")),
      );
      return;
    }

    _generateArticleWithAI(extractedText);
  }

  Future<String> _processImageWithOCR(PlatformFile file) async {
    const String apiKey = "AIzaSyCVnuE8vlvtSmC32DWqKZjum45eyPSZExk";
    const String apiUrl =
        "https://vision.googleapis.com/v1/images:annotate?key=$apiKey";

    FormData formData = FormData.fromMap({
      "requests": [
        {
          "image": {
            "content": file.bytes != null ? base64Encode(file.bytes!) : ""
          },
          "features": [
            {"type": "TEXT_DETECTION"},
            {"type": "LABEL_DETECTION"}
          ],
        }
      ]
    });

    try {
      final response = await Dio().post(
        apiUrl,
        data: formData,
      );

      if (response.statusCode == 200) {
        final jsonResponse = response.data;
        if (jsonResponse["responses"] != null &&
            jsonResponse["responses"].isNotEmpty &&
            jsonResponse["responses"][0].containsKey("fullTextAnnotation")) {
          return jsonResponse["responses"][0]["fullTextAnnotation"]["text"] ??
              "";
        }
      }
    } catch (e) {
      print("OCR Error: $e");
    }
    return "OCR processing failed.";
  }

  Future<String> _extractTextFromPDF(PlatformFile file) async {
    try {
      final PdfDocument document = PdfDocument(inputBytes: file.bytes!);
      return PdfTextExtractor(document).extractText().trim();
    } catch (e) {
      print("PDF Extraction Error: $e");
      return "Failed to extract text from PDF.";
    }
  }

  // Future<String> _extractTextFromDOCX(PlatformFile file) async {
  //   try {
  //     final docx = await DocxTemplate.fromBytes(file.bytes!);
  //     return docx.toString().trim();
  //   } catch (e) {
  //     print("DOCX Extraction Error: $e");
  //     return "Failed to extract text from DOCX.";
  //   }
  // }

  Future<void> _generateArticleWithAI(String extractedText) async {
    const String apiUrl = "https://api.openai.com/v1/chat/completions";
    final apiKey = dotenv.get('OPENAI_API_KEY');

    try {
      final response = await Dio().post(
        apiUrl,
        data: {
          "model": "gpt-4",
          "messages": [
            {
              "role": "system",
              "content":
                  "You are an AI assistant that converts documents into structured help articles."
            },
            {"role": "user", "content": extractedText}
          ],
          "temperature": 0.7
        },
        options: Options(
          headers: {
            "Authorization": "Bearer $apiKey",
            "Content-Type": "application/json",
          },
        ),
      );

      if (response.statusCode == 200) {
        final parsedData =
            jsonDecode(response.data["choices"][0]["message"]["content"]);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("AI-generated article details added!")),
        );
      }
    } catch (e) {
      print("Dio Exception: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("Network error: Unable to reach AI service.")),
      );
    }
  }

  void showLoadingDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return const AlertDialog(
          title: Text("Processing File..."),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 12),
              Text("Please wait while the file is being processed."),
            ],
          ),
        );
      },
    );
  }
}
