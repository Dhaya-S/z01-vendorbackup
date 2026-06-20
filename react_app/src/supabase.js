import { createClient } from '@supabase/supabase-js';

const supabaseUrl = 'https://lwijsmfxjibarnqeefnp.supabase.co';
const supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imx3aWpzbWZ4amliYXJucWVlZm5wIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzIxODA2NzksImV4cCI6MjA4Nzc1NjY3OX0.134fVKQ9RgbXE-cT8YyFB8M26w8lejvGqfee-yshp98';

export const supabase = createClient(supabaseUrl, supabaseAnonKey);

export class SupabaseService {
  // Authentication
  static async signUp(email, password, metadata) {
    return await supabase.auth.signUp({
      email,
      password,
      options: {
        data: metadata,
      },
    });
  }

  static async signIn(email, password) {
    return await supabase.auth.signInWithPassword({
      email,
      password,
    });
  }

  static async signOut() {
    await supabase.auth.signOut();
  }

  static async updateLocation(address, lat, lng, locality = null) {
    const { data: { user } } = await supabase.auth.getUser();
    if (user) {
      const metadata = { ...user.user_metadata };
      metadata.location_address = address;
      metadata.location_lat = lat;
      metadata.location_lng = lng;
      if (locality) metadata.location_locality = locality;
      
      await supabase.auth.updateUser({
        data: metadata,
      });
    }
  }

  static async getCurrentUser() {
    const { data: { user } } = await supabase.auth.getUser();
    return user;
  }

  // Database Operations
  static async getProducts(category) {
    const { data, error } = await supabase
      .from('vendor_listings')
      .select()
      .eq('category', category)
      .order('created_at', { ascending: false });
    
    if (error) throw error;
    return data;
  }

  static async getAllProducts() {
    const { data, error } = await supabase
      .from('vendor_listings')
      .select()
      .order('created_at', { ascending: false });
      
    if (error) throw error;
    return data;
  }

  static async listProduct(productData) {
    const { error } = await supabase.from('vendor_listings').insert([productData]);
    if (error) throw error;
  }
}
