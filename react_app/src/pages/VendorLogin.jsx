import React, { useState } from 'react';
import { useNavigate, Link } from 'react-router-dom';
import { Shield, Eye, EyeOff, Loader2 } from 'lucide-react';
import OnboardingContainer from '../components/OnboardingContainer';
import { supabase } from '../supabase';

export default function VendorLogin() {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [isLoading, setIsLoading] = useState(false);
  const [showPassword, setShowPassword] = useState(false);
  
  const navigate = useNavigate();

  const handleLogin = async (e) => {
    e.preventDefault();
    if (!email || !password) {
      alert("Please fill in all fields");
      return;
    }

    setIsLoading(true);
    try {
      // Step 1: Sign in with Supabase Auth
      const { data: authData, error: authError } = await supabase.auth.signInWithPassword({
        email: email.trim(),
        password,
      });

      if (authError) throw authError;

      const user = authData.user;
      if (!user) throw new Error("Login failed");

      // Step 2: Check vendor approval status
      const { data: vendor, error: vendorError } = await supabase
        .from('vendors')
        .select()
        .eq('user_id', user.id)
        .maybeSingle();

      if (!vendor) {
        await supabase.auth.signOut();
        alert("Account Not Found: No vendor profile found for this email. Please register first.");
        return;
      }

      const status = vendor.status || 'pending';

      if (status === 'approved') {
        // Approved: Navigate to Dashboard
        navigate('/dashboard');
      } else if (status === 'rejected') {
        await supabase.auth.signOut();
        alert("Application Rejected: Your vendor application has been rejected. Please contact support for more details.");
      } else {
        // Pending
        await supabase.auth.signOut();
        alert("Approval Pending: Your registration is under review. You will be able to login once it is approved by the Z01 team.");
      }
    } catch (error) {
      alert("Error: " + error.message);
    } finally {
      setIsLoading(false);
    }
  };

  return (
    <OnboardingContainer
      title="Welcome back"
      subtitle="Enter your credentials to access the vendor dashboard."
    >
      <div className="max-w-sm mx-auto w-full">
        <div className="flex justify-center mb-8">
          <div className="w-14 h-14 rounded-full bg-primaryLight flex items-center justify-center">
            <Shield className="w-7 h-7 text-primary" />
          </div>
        </div>

        <form onSubmit={handleLogin} className="space-y-5">
          <div>
            <label className="block text-sm font-semibold text-slate-700 mb-1.5">Email Address</label>
            <input
              type="email"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              placeholder="name@company.com"
              className="w-full px-4 py-3 rounded-lg border border-slate-200 focus:border-primary focus:ring-2 focus:ring-primary/20 transition-all outline-none"
              required
            />
          </div>

          <div>
            <div className="flex justify-between items-center mb-1.5">
              <label className="block text-sm font-semibold text-slate-700">Password</label>
              <button type="button" className="text-xs text-primary font-medium hover:underline">
                Forgot Password?
              </button>
            </div>
            <div className="relative">
              <input
                type={showPassword ? 'text' : 'password'}
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                placeholder="••••••••"
                className="w-full px-4 py-3 rounded-lg border border-slate-200 focus:border-primary focus:ring-2 focus:ring-primary/20 transition-all outline-none"
                required
              />
              <button
                type="button"
                className="absolute right-3 top-1/2 -translate-y-1/2 text-slate-400 hover:text-slate-600"
                onClick={() => setShowPassword(!showPassword)}
              >
                {showPassword ? <EyeOff className="w-5 h-5" /> : <Eye className="w-5 h-5" />}
              </button>
            </div>
          </div>

          <button
            type="submit"
            disabled={isLoading}
            className="w-full mt-4 bg-primary text-white font-bold py-3.5 rounded-lg flex items-center justify-center hover:bg-primary/90 transition-colors disabled:opacity-70 disabled:cursor-not-allowed"
          >
            {isLoading ? <Loader2 className="w-5 h-5 animate-spin" /> : "Login to Portal"}
          </button>
        </form>

        <div className="mt-8 text-center text-sm text-slate-600 border-t border-slate-100 pt-6">
          Don't have an account?{' '}
          <Link to="/intro" className="text-primary font-bold hover:underline">
            Create an account
          </Link>
        </div>
      </div>
    </OnboardingContainer>
  );
}
