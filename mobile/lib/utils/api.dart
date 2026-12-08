import "dart:convert";

import "package:flutter/foundation.dart";
import "package:http/http.dart" as http;
import "package:http_parser/http_parser.dart";
import "package:image_picker/image_picker.dart";
import "package:shared_preferences/shared_preferences.dart";

class ApiException implements Exception {
  final String message;
  final int status;
  ApiException(this.message, this.status);

  @override
  String toString() => message;
}

class Api {
  /// Server API. Bawaan ke deployment PWS; untuk server lokal jalankan dengan
  /// `--dart-define=API_BASE_URL=http://10.0.2.2:8000`.
  static const String baseUrl = String.fromEnvironment(
    "API_BASE_URL",
    defaultValue: "https://adrian-nathanael-midterm-project.pws.cs.ui.ac.id",
  );

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString("token");
  }

  static String? _username;

  /// Naik setiap kali pengguna masuk atau keluar, supaya tab yang tetap hidup
  /// di bottom navigation (profil, AI Search, forum) bisa memuat ulang statusnya.
  static final ValueNotifier<int> authChanges = ValueNotifier(0);

  static Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("token", token);
    _username = null;
    authChanges.value++;
  }

  static Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove("token");
    _username = null;
    authChanges.value++;
  }

  static Future<bool> isLoggedIn() async => await getToken() != null;


  static Future<String?> getUsername() async {
    if (_username != null) return _username;
    if (await getToken() == null) return null;
    try {
      final data = await get("/auth/api/profile/");
      _username = data["username"];
    } catch (_) {
      return null;
    }
    return _username;
  }

  static Future<Map<String, String>> _headers() async {
    final headers = {"Content-Type": "application/json"};
    final token = await getToken();
    if (token != null) {
      headers["Authorization"] = "Token $token";
    }
    return headers;
  }

  static String imageUrl(String? url) {
    if (url == null || url.isEmpty) return "";
    final media = url.indexOf("/media/");
    if (url.startsWith("http") && media > 0) return baseUrl + url.substring(media);
    if (url.startsWith("http")) return url;
    return baseUrl + (url.startsWith("/") ? url : "/$url");
  }

  static dynamic _handle(http.Response res) {
    final body = res.body.isEmpty ? null : jsonDecode(utf8.decode(res.bodyBytes));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return body;
    }
    String message = "Terjadi kesalahan (${res.statusCode}).";
    if (res.statusCode == 401) {
      message = "Silakan masuk terlebih dahulu.";
    } else if (body is Map) {
      if (body["error"] != null) {
        message = body["error"].toString();
      } else if (body["message"] != null) {
        message = body["message"].toString();
      } else if (body["detail"] != null) {
        message = body["detail"].toString();
      } else if (body["errors"] is Map) {
        final errors = body["errors"] as Map;
        message = errors.entries.map((e) => "${e.key}: ${(e.value as List).join(", ")}").join("\n");
      }
    }
    throw ApiException(message, res.statusCode);
  }

  static Future<dynamic> get(String path, [Map<String, dynamic>? query]) async {
    var uri = Uri.parse(baseUrl + path);
    if (query != null) {
      uri = uri.replace(queryParameters: query.map((k, v) => MapEntry(k, v.toString())));
    }
    final res = await http.get(uri, headers: await _headers());
    return _handle(res);
  }

  static Future<dynamic> post(String path, [Map<String, dynamic>? data]) async {
    final res = await http.post(Uri.parse(baseUrl + path), headers: await _headers(), body: jsonEncode(data ?? {}));
    return _handle(res);
  }

  static Future<dynamic> patch(String path, Map<String, dynamic> data) async {
    final res = await http.patch(Uri.parse(baseUrl + path), headers: await _headers(), body: jsonEncode(data));
    return _handle(res);
  }

  static Future<dynamic> multipart(
    String method,
    String path,
    Map<String, dynamic> fields,
    Map<String, List<XFile>> files,
  ) async {
    final request = http.MultipartRequest(method, Uri.parse(baseUrl + path));
    final token = await getToken();
    if (token != null) request.headers["Authorization"] = "Token $token";
    fields.forEach((key, value) {
      if (value is List) {
        for (final item in value) {
          request.files.add(http.MultipartFile.fromString(key, item.toString()));
        }
      } else if (value != null) {
        request.fields[key] = value.toString();
      }
    });
    for (final entry in files.entries) {
      for (final file in entry.value) {
        final name = file.name.toLowerCase();
        final type = name.endsWith(".png")
            ? "png"
            : name.endsWith(".webp")
            ? "webp"
            : "jpeg";
        request.files.add(
          http.MultipartFile.fromBytes(
            entry.key,
            await file.readAsBytes(),
            filename: file.name,
            contentType: MediaType("image", type),
          ),
        );
      }
    }
    final res = await http.Response.fromStream(await request.send());
    return _handle(res);
  }

  static Future<dynamic> delete(String path) async {
    final res = await http.delete(Uri.parse(baseUrl + path), headers: await _headers());
    return _handle(res);
  }
}
