import 'dart:convert';
import 'package:http/http.dart' as http;

class SheetService {
  static const String webAppUrl =
      'https://script.google.com/macros/s/AKfycbxABITsPREHcmGyceoJbsXdaLTdzBuGPEMyXOEzyu-4GkYs5Jdq9pyEN_HnUEAoNQ1s2g/exec';

  static const String utCsvUrl =
      'https://docs.google.com/spreadsheets/d/1ujTe80AtniAdLrLUXG6V5mQGKC829Wek_PirLFLzpNA/export?format=csv';

  static const String reassignCsvUrl =
      'https://docs.google.com/spreadsheets/d/1ujTe80AtniAdLrLUXG6V5mQGKC829Wek_PirLFLzpNA/export?format=csv&gid=876336286';

  static const String cxCsvUrl =
      'https://docs.google.com/spreadsheets/d/1ujTe80AtniAdLrLUXG6V5mQGKC829Wek_PirLFLzpNA/export?format=csv&gid=481938133';

  static String _clean(String v) => v.replaceAll('"', '').trim();

  static List<String> _parseCsvRow(String row) =>
      row.split(RegExp(r',(?=(?:[^"]*"[^"]*")*[^"]*$)'));

  static DateTime _parseDate(String raw) {
    try {
      return DateTime.parse(_clean(raw));
    } catch (_) {}
    try {
      final p = raw.trim().split(" ");
      final d = p[0].split("/");
      final t = p.length > 1 ? p[1].split(":") : ["0", "0", "0"];
      return DateTime(
        int.parse(d[2]), int.parse(d[0]), int.parse(d[1]),
        int.parse(t[0]), int.parse(t[1]), int.parse(t[2]),
      );
    } catch (_) {
      return DateTime.now();
    }
  }

  // ─── FETCH ───────────────────────────────────────────────────────────────

  static Future<List<Map<String, dynamic>>> fetchUT() =>
      _fetchCsv(utCsvUrl, _parseUT);

  static Future<List<Map<String, dynamic>>> fetchReassign() =>
      _fetchCsv(reassignCsvUrl, _parseReassign);

  static Future<List<Map<String, dynamic>>> fetchCX() =>
      _fetchCsv(cxCsvUrl, _parseCX);

  static Future<List<Map<String, dynamic>>> _fetchCsv(
    String url,
    Map<String, dynamic> Function(List<String>, int) parser,
  ) async {
    final res = await http.get(Uri.parse(url));
    if (res.statusCode != 200) throw Exception("Failed to load");
    final rows = const LineSplitter().convert(res.body);
    final list = <Map<String, dynamic>>[];
    for (int i = 1; i < rows.length; i++) {
      final cols = _parseCsvRow(rows[i]);
      if (cols.isEmpty || cols[0].trim().isEmpty) continue;
      list.add(parser(cols, i - 1));
    }
    return list.reversed.toList();
  }

  // A=Timestamp | B=ExpertId | C=Region | D=UtHours | E=Reason
  // F=HasJob | G=RequestBy | H=Status | I=Reply | J=ClosedTime
  static Map<String, dynamic> _parseUT(List<String> c, int rowIndex) => {
        'rowIndex':    rowIndex,
        'submittedAt': _parseDate(c[0]),
        'expertId':    c.length > 1 ? _clean(c[1]) : '',
        'region':      c.length > 2 ? _clean(c[2]) : '',
        'utHours':     c.length > 3 ? _clean(c[3]) : '',
        'reason':      c.length > 4 ? _clean(c[4]) : '',
        'hasJob':      c.length > 5 ? _clean(c[5]) : '',
        'requestBy':   c.length > 6 ? _clean(c[6]) : '',
        'status':      c.length > 7 ? _clean(c[7]) : 'Pending',
        'reply':       c.length > 8 ? _clean(c[8]) : '',
        'closedTime':  c.length > 9 ? _clean(c[9]) : '',
      };

  // A=Timestamp | B=JobId | C=Region | D=FreeExpertId | E=Reason
  // F=Status | G=Reply | H=ClosedTime
  static Map<String, dynamic> _parseReassign(List<String> c, int rowIndex) => {
        'rowIndex':     rowIndex,
        'submittedAt':  _parseDate(c[0]),
        'jobId':        c.length > 1 ? _clean(c[1]) : '',
        'region':       c.length > 2 ? _clean(c[2]) : '',
        'freeExpertId': c.length > 3 ? _clean(c[3]) : '',
        'reason':       c.length > 4 ? _clean(c[4]) : '',
        'status':       c.length > 5 ? _clean(c[5]) : 'Pending',
        'reply':        c.length > 6 ? _clean(c[6]) : '',
        'closedTime':   c.length > 7 ? _clean(c[7]) : '',
      };

  // A=Timestamp | B=JobId | C=Region | D=Reason | E=ExpertId
  // F=Status | G=Reply | H=ClosedTime
  static Map<String, dynamic> _parseCX(List<String> c, int rowIndex) => {
        'rowIndex':    rowIndex,
        'submittedAt': _parseDate(c[0]),
        'jobId':       c.length > 1 ? _clean(c[1]) : '',
        'region':      c.length > 2 ? _clean(c[2]) : '',
        'reason':      c.length > 3 ? _clean(c[3]) : '',
        'expertId':    c.length > 4 ? _clean(c[4]) : '',
        'status':      c.length > 5 ? _clean(c[5]) : 'Pending',
        'reply':       c.length > 6 ? _clean(c[6]) : '',
        'closedTime':  c.length > 7 ? _clean(c[7]) : '',
      };

  // ─── UPDATE FROM CONTROL TOWER ───────────────────────────────────────────
  //
  // ✅ THE FIX:
  //    Old code used http.Request and set "Content-Type: application/json"
  //    → this triggers a CORS preflight OPTIONS request
  //    → Google Apps Script cannot handle OPTIONS → "Failed to fetch"
  //
  //    New code uses plain http.post() with NO headers.
  //    Without Content-Type, it's treated as a "simple request" by the
  //    browser/Flutter HTTP client, skipping the preflight entirely.
  //    Google Apps Script reads e.postData.contents normally either way.
  //
  static Future<void> updateRequest({
    required String type,      // 'update_ut' | 'update_reassign' | 'update_cx'
    required int    rowIndex,
    required String status,
    required String reply,
  }) async {
    final body = jsonEncode({
      'type':     type,
      'rowIndex': rowIndex,
      'status':   status,
      'reply':    reply,
    });

    // ✅ No Content-Type header = no CORS preflight = no error
    final res = await http.post(
      Uri.parse(webAppUrl),
      body: body,
    );

    if (res.statusCode >= 400) {
      throw Exception('HTTP ${res.statusCode}: ${res.body}');
    }

    try {
      final json = jsonDecode(res.body) as Map<String, dynamic>;
      if (json['status'] == 'error') {
        throw Exception(json['message'] ?? 'Script returned an error');
      }
    } on FormatException {
      // Redirect HTML body — status was ok, safe to ignore
      return;
    }
  }
}