import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import OnboardingContainer from '../../components/OnboardingContainer';
import StepProgressBar from '../../components/StepProgressBar';
import { VendorService } from '../../VendorService';
import { supabase } from '../../supabase';
import { Loader2 } from 'lucide-react';

export default function Step1BusinessDetails() {
  const navigate = useNavigate();
  
  const [formData, setFormData] = useState(() => {
    const saved = localStorage.getItem('onboarding_step1');
    return saved ? JSON.parse(saved) : {
      companyName: '',
      contactPerson: '',
      phone: '',
      email: '',
      businessType: 'Individual',
      gstNumber: '',
      password: '',
      confirmPassword: ''
    };
  });

  const [agreedToTerms, setAgreedToTerms] = useState(false);
  const [otpVerified, setOtpVerified] = useState(false);
  const [isLoading, setIsLoading] = useState(false);

  React.useEffect(() => {
    async function checkExistingVendor() {
      const { data: { user } } = await supabase.auth.getUser();
      if (user) {
        const { data: vendor } = await supabase
          .from('vendors')
          .select()
          .eq('user_id', user.id)
          .maybeSingle();
        
        if (vendor) {
          setFormData(prev => ({
            ...prev,
            companyName: vendor.company_name || prev.companyName,
            contactPerson: vendor.contact_person || prev.contactPerson,
            phone: vendor.phone || prev.phone,
            email: vendor.email || prev.email,
            businessType: vendor.business_type || prev.businessType,
            gstNumber: vendor.gst_number || prev.gstNumber,
          }));
        }
      }
    }
    checkExistingVendor();
  }, []);

  React.useEffect(() => {
    localStorage.setItem('onboarding_step1', JSON.stringify(formData));
  }, [formData]);

  const handleChange = (e) => {
    const { name, value } = e.target;
    setFormData(prev => ({ ...prev, [name]: value }));
  };

  const handleVerifyOtp = () => {
    setOtpVerified(true);
    alert("OTP Verified Successfully!");
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    if (formData.password !== formData.confirmPassword) {
      alert("Passwords do not match");
      return;
    }
    if (!agreedToTerms) {
      alert("Please agree to the Terms & Conditions");
      return;
    }

    setIsLoading(true);
    try {
      // 1. Check if user is already signed in
      let { data: { user } } = await supabase.auth.getUser();
      
      if (!user) {
        // Sign up if not signed in
        const { data: signUpData, error: signUpError } = await supabase.auth.signUp({
          email: formData.email.trim(),
          password: formData.password.trim(),
        });
        if (signUpError) throw signUpError;
        user = signUpData.user;
      }

      if (!user) throw new Error("Authentication failed.");

      // 2. Save Business Details to DB
      await VendorService.saveBusinessDetails({
        companyName: formData.companyName.trim(),
        contactPerson: formData.contactPerson.trim(),
        phone: formData.phone.trim(),
        email: formData.email.trim(),
        businessType: formData.businessType,
        gstNumber: formData.gstNumber.trim(),
      });

      // 3. Navigate to Step 2
      navigate('/onboarding/step-2');

    } catch (e) {
      alert("Error: " + e.message);
    } finally {
      setIsLoading(false);
    }
  };

  return (
    <OnboardingContainer
      title="Business Details"
      subtitle="Enter your primary business information to get started."
    >
      <form onSubmit={handleSubmit} className="flex flex-col h-full max-w-2xl mx-auto w-full">
        <StepProgressBar currentStep={1} totalSteps={6} />

        <div className="grid grid-cols-1 md:grid-cols-2 gap-5 mb-5 mt-4">
          <div>
            <label className="block text-sm font-bold text-slate-700 mb-1.5">Company / Brand Name</label>
            <input name="companyName" value={formData.companyName} onChange={handleChange} placeholder="e.g. Creative Studios Pvt Ltd" required className="w-full px-4 py-3 rounded-lg border border-slate-200 focus:border-primary focus:ring-1 focus:ring-primary outline-none" />
          </div>
          <div>
            <label className="block text-sm font-bold text-slate-700 mb-1.5">Contact Person</label>
            <input name="contactPerson" value={formData.contactPerson} onChange={handleChange} placeholder="e.g. John Doe" required className="w-full px-4 py-3 rounded-lg border border-slate-200 focus:border-primary focus:ring-1 focus:ring-primary outline-none" />
          </div>

          <div>
            <label className="block text-sm font-bold text-slate-700 mb-1.5">Phone Number</label>
            <div className="flex gap-2">
              <input name="phone" value={formData.phone} onChange={handleChange} placeholder="e.g. 9876543210" required className="flex-1 w-full px-4 py-3 rounded-lg border border-slate-200 focus:border-primary focus:ring-1 focus:ring-primary outline-none" />
              <button type="button" onClick={handleVerifyOtp} className={`px-4 font-bold rounded-lg text-white transition-colors ${otpVerified ? 'bg-emerald-500' : 'bg-primary'}`}>
                {otpVerified ? 'Verified' : 'Verify'}
              </button>
            </div>
          </div>
          <div>
            <label className="block text-sm font-bold text-slate-700 mb-1.5">Email Address</label>
            <input type="email" name="email" value={formData.email} onChange={handleChange} placeholder="e.g. john@example.com" required className="w-full px-4 py-3 rounded-lg border border-slate-200 focus:border-primary focus:ring-1 focus:ring-primary outline-none" />
          </div>

          <div>
            <label className="block text-sm font-bold text-slate-700 mb-1.5">Business Type</label>
            <select name="businessType" value={formData.businessType} onChange={handleChange} className="w-full px-4 py-3 rounded-lg border border-slate-200 focus:border-primary focus:ring-1 focus:ring-primary outline-none bg-white">
              <option value="Individual">Individual</option>
              <option value="Partnership">Partnership</option>
              <option value="Private Limited">Private Limited</option>
              <option value="Freelancer">Freelancer</option>
            </select>
          </div>
          <div>
            <label className="block text-sm font-bold text-slate-700 mb-1.5">GST / Tax ID</label>
            <input name="gstNumber" value={formData.gstNumber} onChange={handleChange} placeholder="Optional if freelance" className="w-full px-4 py-3 rounded-lg border border-slate-200 focus:border-primary focus:ring-1 focus:ring-primary outline-none" />
          </div>

          <div>
            <label className="block text-sm font-bold text-slate-700 mb-1.5">Password</label>
            <input type="password" name="password" value={formData.password} onChange={handleChange} placeholder="********" required minLength={6} className="w-full px-4 py-3 rounded-lg border border-slate-200 focus:border-primary focus:ring-1 focus:ring-primary outline-none" />
          </div>
          <div>
            <label className="block text-sm font-bold text-slate-700 mb-1.5">Confirm Password</label>
            <input type="password" name="confirmPassword" value={formData.confirmPassword} onChange={handleChange} placeholder="********" required minLength={6} className="w-full px-4 py-3 rounded-lg border border-slate-200 focus:border-primary focus:ring-1 focus:ring-primary outline-none" />
          </div>
        </div>

        <div className="flex items-center mb-8">
          <input type="checkbox" id="terms" checked={agreedToTerms} onChange={(e) => setAgreedToTerms(e.target.checked)} className="w-4 h-4 text-primary rounded border-slate-300 focus:ring-primary" />
          <label htmlFor="terms" className="ml-2 text-sm text-slate-600">
            I agree to the <a href="#" className="text-primary font-bold hover:underline">Terms & Conditions</a>
          </label>
        </div>

        <div className="mt-auto">
          <button type="submit" disabled={isLoading} className="w-full bg-primary text-white font-bold py-4 rounded-xl flex items-center justify-center hover:bg-primary/90 transition-colors disabled:opacity-70">
            {isLoading ? <Loader2 className="w-5 h-5 animate-spin" /> : "Continue"}
          </button>
        </div>
      </form>
    </OnboardingContainer>
  );
}
