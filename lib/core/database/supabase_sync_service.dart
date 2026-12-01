class SupabaseSyncService {
  SupabaseSyncService._();
  static final SupabaseSyncService instance = SupabaseSyncService._();

  bool isCloudConnected = false;
  String? currentUserEmail;
  String? currentUserName;

  Future<bool> signIn({required String email, required String password}) async {
    await Future.delayed(const Duration(milliseconds: 400));
    currentUserEmail = email;
    currentUserName = email.split('@').first;
    isCloudConnected = true;
    return true;
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    await Future.delayed(const Duration(milliseconds: 400));
    currentUserName = name;
    currentUserEmail = email;
    isCloudConnected = true;
    return true;
  }

  Future<void> signOut() async {
    currentUserEmail = null;
    currentUserName = null;
    isCloudConnected = false;
  }
}