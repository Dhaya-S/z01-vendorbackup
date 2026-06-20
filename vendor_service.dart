import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:file_picker/file_picker.dart';

class VendorService {
  static final supabase = Supabase.instance.client;

  /// Step 1: Create or update vendor profile
  static Future<void> saveBusinessDetails({
    required String companyName,
    required String contactPerson,
    required String phone,
    required String email,
    required String businessType,
    required String gstNumber,
  }) async {
    final user = supabase.auth.currentUser;
    if (user == null) throw Exception("User not authenticated");

    await supabase.from('vendors').upsert({
      'user_id': user.id,
      'company_name': companyName,
      'contact_person': contactPerson,
      'phone': phone,
      'email': email,
      'business_type': businessType,
      'gst_number': gstNumber,
      'status': 'pending',
    });
  }

  /// Step 2: Upload document and save path to database
  static Future<String> uploadDocument(String vendorId, String docType, PlatformFile file) async {
    try {
      if (file.bytes == null) throw Exception("File data is empty");
      
      final fileExt = file.extension ?? 'png';
      final fileName = '${vendorId}_${docType}_${DateTime.now().millisecondsSinceEpoch}.$fileExt';
      
      print("Attempting upload to vendor-documents: $fileName");

      // Upload file to 'vendor-documents' bucket
      await supabase.storage.from('vendor-documents').uploadBinary(
        fileName,
        file.bytes!,
        fileOptions: const FileOptions(upsert: true),
      );

      final fileUrl = supabase.storage.from('vendor-documents').getPublicUrl(fileName);
      print("Upload success. URL: $fileUrl");

      // Update vendor_documents table
      await supabase.from('vendor_documents').upsert({
        'vendor_id': vendorId,
        docType: fileUrl,
      }, onConflict: 'vendor_id');

      return fileUrl;
    } on StorageException catch (e) {
      print("Supabase Storage Error: ${e.message}");
      throw Exception("Storage Error: ${e.message}. Did you create the bucket 'vendor-documents'?");
    } catch (e) {
      print("General Upload Error: $e");
      rethrow;
    }
  }

  /// Step 3: Save bank details
  static Future<void> saveBankDetails({
    required String vendorId,
    required String holderName,
    required String bankName,
    required String accountNumber,
    required String ifscCode,
    PlatformFile? chequeFile,
  }) async {
    try {
      String? chequeUrl;
      
      if (chequeFile != null && chequeFile.bytes != null) {
        final fileExt = chequeFile.extension ?? 'jpg';
        final fileName = '${vendorId}_cheque_${DateTime.now().millisecondsSinceEpoch}.$fileExt';
        
        print("Attempting upload to vendor-cheques: $fileName");

        await supabase.storage.from('vendor-cheques').uploadBinary(
          fileName,
          chequeFile.bytes!,
          fileOptions: const FileOptions(upsert: true),
        );
        
        chequeUrl = supabase.storage.from('vendor-cheques').getPublicUrl(fileName);
        print("Cheque upload success. URL: $chequeUrl");
      }

      print("Saving bank details to DB for vendor: $vendorId");
      await supabase.from('vendor_bank_details').upsert({
        'vendor_id': vendorId,
        'account_holder_name': holderName,
        'bank_name': bankName,
        'account_number': accountNumber,
        'ifsc_code': ifscCode,
        if (chequeUrl != null) 'cheque_file': chequeUrl,
        'verification_status': 'For Verify',
      }, onConflict: 'vendor_id');
      print("Bank details saved successfully.");
    } on StorageException catch (e) {
      print("Supabase Storage Error (Cheque): ${e.message}");
      throw Exception("Cheque Storage Error: ${e.message}");
    } catch (e) {
      print("General Bank Details error: $e");
      rethrow;
    }
  }

  /// Get current vendor object by user id
  static Future<Map<String, dynamic>?> getCurrentVendor() async {
    final user = supabase.auth.currentUser;
    if (user == null) return null;

    final data = await supabase
        .from('vendors')
        .select()
        .eq('user_id', user.id)
        .maybeSingle();
    
    return data;
  }
}
