enum CadFileFormat { asciiDxf, binaryDxf, dwgBinary, unknown }

class CadEncodingUtils {
  /// Detects CAD file format from initial byte header.
  static CadFileFormat detectCadFormat(List<int> bytes) {
    if (bytes.length < 6) return CadFileFormat.unknown;

    // DWG files start with "AC10xx" magic header
    if (bytes[0] == 0x41 && // 'A'
        bytes[1] == 0x43 && // 'C'
        bytes[2] == 0x31 && // '1'
        bytes[3] == 0x30) { // '0'
      return CadFileFormat.dwgBinary;
    }

    // Binary DXF starts with "AutoCAD Binary DXF\r\n\x1a\x00"
    if (bytes.length >= 22 &&
        bytes[0] == 0x41 &&
        bytes[1] == 0x75 &&
        bytes[2] == 0x74 &&
        bytes[3] == 0x6F) {
      return CadFileFormat.binaryDxf;
    }

    return CadFileFormat.asciiDxf;
  }

  /// Decodes AutoCAD text escapes (\U+XXXX, %%c, %%d, %%p) and strips MText formatting tags.
  static String decodeDxfText(String raw) {
    if (raw.isEmpty) return raw;

    String text = raw;

    // Replace \U+XXXX unicode escape codes (e.g. \U+0623 -> أ)
    text = text.replaceAllMapped(RegExp(r'\\U\+([0-9A-Fa-f]{4})'), (match) {
      final String hex = match.group(1)!;
      final int code = int.parse(hex, radix: 16);
      return String.fromCharCode(code);
    });

    // Replace AutoCAD special characters
    text = text.replaceAll(RegExp(r'%%c', caseSensitive: false), 'Ø');
    text = text.replaceAll(RegExp(r'%%d', caseSensitive: false), '°');
    text = text.replaceAll(RegExp(r'%%p', caseSensitive: false), '±');
    text = text.replaceAll(RegExp(r'%%u', caseSensitive: false), '');

    // Strip MText formatting tags (\A1;, \H1.5x;, \fArial|b0|i0;, \P -> \n)
    text = text.replaceAll(RegExp(r'\\P', caseSensitive: false), '\n');
    text = text.replaceAll(RegExp(r'\\[A-Za-z0-9]+;'), '');
    text = text.replaceAll(RegExp(r'[{}]'), '');

    return text.trim();
  }
}
