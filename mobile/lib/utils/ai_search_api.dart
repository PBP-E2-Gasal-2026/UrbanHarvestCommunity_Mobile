import "dart:async";

import "package:http/http.dart" show ClientException;

import "../models/ai_search.dart";
import "api.dart";

/// Client untuk modul AI Search, mengikuti alur `static/js/llm_search.js`:
/// buat job lewat `POST /llm-search/api/jobs/`, lalu polling `status_url`
/// sampai status akhir (`succeeded`, `needs_clarification`, `failed`).
class AiSearchApi {
  static const String jobsPath = "/llm-search/api/jobs/";

  /// Jeda antar-polling, sama dengan versi web.
  static const Duration pollInterval = Duration(milliseconds: 1500);

  /// Batas menunggu job; sama dengan `LLM_LEASE_SECONDS`.
  static const Duration pollDeadline = Duration(seconds: 180);

  /// Batas tiap request HTTP.
  static const Duration requestTimeout = Duration(seconds: 15);

  static Future<AiSearchJob> createJob(String prompt) async {
    final data = await Api.post(jobsPath, {"prompt": prompt}).timeout(requestTimeout);
    return AiSearchJob.fromJson(data as Map<String, dynamic>);
  }

  static Future<AiSearchResult> fetchJob(String statusUrl) async {
    final data = await Api.get(statusUrl).timeout(requestTimeout);
    return AiSearchResult.fromJson(data as Map<String, dynamic>);
  }

  /// Kirim prompt dan tunggu hasil akhirnya.
  ///
  /// [onStatus] dipanggil setiap kali status sementara (`pending`/`processing`)
  /// diterima. [isCancelled] memungkinkan pemanggil menghentikan polling,
  /// misalnya saat halaman ditutup.
  static Future<AiSearchResult?> search(
    String prompt, {
    void Function(String status)? onStatus,
    bool Function()? isCancelled,
  }) async {
    final job = await createJob(prompt);
    final deadline = DateTime.now().add(pollDeadline);
    while (true) {
      if (isCancelled?.call() == true) return null;
      if (DateTime.now().isAfter(deadline)) {
        throw ApiException(
          "Pencarian terlalu lama diproses. Coba lagi nanti atau jelajahi marketplace.",
          408,
        );
      }
      await Future.delayed(pollInterval);
      if (isCancelled?.call() == true) return null;
      final result = await fetchJob(job.statusUrl);
      if (result.isDone) return result;
      onStatus?.call(result.status);
    }
  }

  /// Ubah error jaringan menjadi pesan yang sama dengan versi web.
  static String errorMessage(Object error) {
    if (error is TimeoutException) return "Koneksi terlalu lama. Silakan coba lagi.";
    if (error is ClientException) {
      return "Koneksi terputus. Silakan coba lagi.";
    }
    if (error is ApiException) {
      if (error.status == 401) return "Sesi berakhir. Silakan masuk kembali.";
      return error.message;
    }
    if (error is FormatException) return "Respons tidak dapat dibaca. Silakan coba lagi.";
    return "Pencarian belum tersedia. Silakan coba lagi.";
  }
}
