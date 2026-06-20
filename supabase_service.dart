import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static final SupabaseClient client = Supabase.instance.client;

  // Authentication
  static Future<AuthResponse> signUp(String email, String password, Map<String, dynamic> metadata) async {
    return await client.auth.signUp(
      email: email,
      password: password,
      data: metadata,
    );
  }

  static Future<AuthResponse> signIn(String email, String password) async {
    return await client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  static Future<void> signOut() async {
    await client.auth.signOut();
  }

  static Future<void> updateLocation(String address, double lat, double lng, {String? locality}) async {
    final user = currentUser;
    if (user != null) {
      final metadata = Map<String, dynamic>.from(user.userMetadata ?? {});
      metadata['location_address'] = address;
      metadata['location_lat'] = lat;
      metadata['location_lng'] = lng;
      if (locality != null) metadata['location_locality'] = locality;
      
      await client.auth.updateUser(
        UserAttributes(data: metadata),
      );
    }
  }

  static User? get currentUser => client.auth.currentUser;

  // Database Operations
  static Future<List<Map<String, dynamic>>> getProducts(String category) async {
    final response = await client
        .from('vendor_listings')
        .select()
        .eq('category', category)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  static Future<List<Map<String, dynamic>>> getAllProducts() async {
    final response = await client
        .from('vendor_listings')
        .select()
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  static Future<void> listProduct(Map<String, dynamic> productData) async {
    await client.from('vendor_listings').insert(productData);
  }

  // File Upload (for images)
  static Future<String?> uploadImage(String filePath, String fileName) async {
    // This is a placeholder for image upload logic
    // Implementation depends on storage bucket configuration
    return null;
  }
}
