import { supabase } from './supabase';

export class VendorService {
  /// Step 1: Create or update vendor profile
  static async saveBusinessDetails({
    companyName,
    contactPerson,
    phone,
    email,
    businessType,
    gstNumber,
  }) {
    const { data: { user } } = await supabase.auth.getUser();
    if (!user) throw new Error("User not authenticated");

    const { error } = await supabase.from('vendors').upsert({
      user_id: user.id,
      company_name: companyName,
      contact_person: contactPerson,
      phone: phone,
      email: email,
      business_type: businessType,
      gst_number: gstNumber,
      status: 'pending',
    }, { onConflict: 'user_id' });

    if (error) throw error;
  }

  /// Step 2: Upload document and save path to database
  static async uploadDocument(vendorId, docType, file) {
    try {
      if (!file) throw new Error("File data is empty");
      
      const fileExt = file.name.split('.').pop() || 'png';
      const fileName = `${vendorId}_${docType}_${Date.now()}.${fileExt}`;
      
      console.log(`Attempting upload to vendor-documents: ${fileName}`);

      // Upload file to 'vendor-documents' bucket
      const { error: uploadError } = await supabase.storage
        .from('vendor-documents')
        .upload(fileName, file, {
          upsert: true,
        });

      if (uploadError) throw uploadError;

      const { data: { publicUrl } } = supabase.storage
        .from('vendor-documents')
        .getPublicUrl(fileName);

      console.log(`Upload success. URL: ${publicUrl}`);

      // Update vendor_documents table
      const { error: dbError } = await supabase.from('vendor_documents').upsert({
        vendor_id: vendorId,
        [docType]: publicUrl,
      }, { onConflict: 'vendor_id' });

      if (dbError) throw dbError;

      return publicUrl;
    } catch (e) {
      console.error("General Upload Error:", e);
      throw e;
    }
  }

  /// Step 3: Save bank details
  static async saveBankDetails({
    vendorId,
    holderName,
    bankName,
    accountNumber,
    ifscCode,
    chequeFile = null,
  }) {
    try {
      let chequeUrl = null;
      
      if (chequeFile) {
        const fileExt = chequeFile.name.split('.').pop() || 'jpg';
        const fileName = `${vendorId}_cheque_${Date.now()}.${fileExt}`;
        
        console.log(`Attempting upload to vendor-cheques: ${fileName}`);

        const { error: uploadError } = await supabase.storage
          .from('vendor-cheques')
          .upload(fileName, chequeFile, {
            upsert: true,
          });
          
        if (uploadError) throw uploadError;
        
        const { data: { publicUrl } } = supabase.storage
          .from('vendor-cheques')
          .getPublicUrl(fileName);
          
        chequeUrl = publicUrl;
        console.log(`Cheque upload success. URL: ${chequeUrl}`);
      }

      console.log(`Saving bank details to DB for vendor: ${vendorId}`);
      
      const updateData = {
        vendor_id: vendorId,
        account_holder_name: holderName,
        bank_name: bankName,
        account_number: accountNumber,
        ifsc_code: ifscCode,
        verification_status: 'For Verify',
      };
      
      if (chequeUrl) {
        updateData.cheque_file = chequeUrl;
      }

      const { error: dbError } = await supabase.from('vendor_bank_details').upsert(
        updateData, 
        { onConflict: 'vendor_id' }
      );
      
      if (dbError) throw dbError;
      
      console.log("Bank details saved successfully.");
    } catch (e) {
      console.error("General Bank Details error:", e);
      throw e;
    }
  }

  /// Get current vendor object by user id
  static async getCurrentVendor() {
    const { data: { user } } = await supabase.auth.getUser();
    if (!user) return null;

    const { data, error } = await supabase
      .from('vendors')
      .select()
      .eq('user_id', user.id)
      .maybeSingle();
      
    if (error) {
      console.error("Error fetching vendor:", error);
      return null;
    }
    return data;
  }
}
