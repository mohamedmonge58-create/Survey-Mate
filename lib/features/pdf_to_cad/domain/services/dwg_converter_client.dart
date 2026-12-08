import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';

class DwgConversionClientResult {
  final bool success;
  final String? dxfContent;
  final String? jobId;
  final String? providerName;
  final String? sourceDwgSha256;
  final String? outputDxfSha256;
  final String? errorMessage;

  const DwgConversionClientResult({
    required this.success,
    this.dxfContent,
    this.jobId,
    this.providerName,
    this.sourceDwgSha256,
    this.outputDxfSha256,
    this.errorMessage,
  });
}

class DwgConverterClient {
  static String get defaultBaseUrl {
    if (!kIsWeb && Platform.isAndroid) {
      return 'http://10.0.2.2:3000/api/convert/dwg-to-dxf';
    }
    return 'http://localhost:3000/api/convert/dwg-to-dxf';
  }

  final String baseUrl;

  DwgConverterClient({
    String? baseUrl,
  }) : baseUrl = baseUrl ?? defaultBaseUrl;

  /// Uploads binary DWG bytes to provider-neutral backend route using native HttpClient
  Future<DwgConversionClientResult> convertDwgToDxf({
    required List<int> dwgBytes,
    required String fileName,
  }) async {
    try {
      final uri = Uri.parse(baseUrl);
      final client = HttpClient();
      client.connectionTimeout = const Duration(seconds: 3);

      final request = await client.postUrl(uri);
      final boundary = '----SurveyMateBoundary${DateTime.now().millisecondsSinceEpoch}';

      request.headers.set('Content-Type', 'multipart/form-data; boundary=$boundary');

      final bodySync = <int>[];
      bodySync.addAll(utf8.encode('--$boundary\r\n'));
      bodySync.addAll(utf8.encode('Content-Disposition: form-data; name="file"; filename="$fileName"\r\n'));
      bodySync.addAll(utf8.encode('Content-Type: application/x-dwg\r\n\r\n'));
      bodySync.addAll(dwgBytes);
      bodySync.addAll(utf8.encode('\r\n--$boundary--\r\n'));

      request.contentLength = bodySync.length;
      request.add(bodySync);

      final response = await request.close();
      final responseBody = await response.transform(utf8.decoder).join();
      client.close();

      final Map<String, dynamic> jsonResponse = jsonDecode(responseBody) as Map<String, dynamic>;

      if (response.statusCode != 200) {
        return DwgConversionClientResult(
          success: false,
          errorMessage: jsonResponse['error']?.toString() ?? 'Server conversion failed (${response.statusCode})',
        );
      }

      final manifest = jsonResponse['manifest'] as Map<String, dynamic>?;
      final String? dxfContent = jsonResponse['dxfContent']?.toString();

      if (dxfContent == null || dxfContent.isEmpty) {
        return const DwgConversionClientResult(
          success: false,
          errorMessage: 'Server returned empty DXF payload',
        );
      }

      return DwgConversionClientResult(
        success: true,
        dxfContent: dxfContent,
        jobId: manifest?['jobId']?.toString(),
        providerName: manifest?['providerIdentifier']?.toString() ?? 'unknown-provider',
        sourceDwgSha256: manifest?['sourceDwgSha256']?.toString(),
        outputDxfSha256: manifest?['outputDxfSha256']?.toString(),
      );
    } catch (e) {
      debugPrint('[DWG_CONVERTER_CLIENT] Exception during API call: $e');
      return DwgConversionClientResult(
        success: false,
        errorMessage: 'Network or client error: $e',
      );
    }
  }
}
