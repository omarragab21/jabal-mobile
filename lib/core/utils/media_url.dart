/// Some answers link uploads as `/storage/...`, which the host refuses; the
/// same file is served from `/public/storage/...`.
String? mediaUrl(String? url) {
  if (url == null || url.trim().isEmpty) return null;
  return url.trim().replaceFirstMapped(
    RegExp(r'^(https?://[^/]+)/storage/'),
    (match) => '${match[1]}/public/storage/',
  );
}
