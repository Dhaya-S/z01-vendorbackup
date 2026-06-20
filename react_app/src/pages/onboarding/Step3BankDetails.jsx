import React, { useState, useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
import OnboardingContainer from '../../components/OnboardingContainer';
import StepProgressBar from '../../components/StepProgressBar';
import { VendorService } from '../../VendorService';
import { supabase } from '../../supabase';
import { CheckCircle, Info, UploadCloud, Loader2, CheckCircle2 } from 'lucide-react';

export default function Step3BankDetails() {
  const navigate = useNavigate();
  const [formData, setFormData] = useState(() => {
    const saved = localStorage.getItem('onboarding_step3');
    return saved ? JSON.parse(saved) : {
      holderName: '',
      bankName: '',
      accountNumber: '',
      ifscCode: '',
    };
  });
  const [chequeFile, setChequeFile] = useState(null);
  const [isLoading, setIsLoading] = useState(false);
  const [verificationStatus, setVerificationStatus] = useState("For Verify");

  useEffect(() => {
    async function loadBankDetails() {
      const vendor = await VendorService.getCurrentVendor();
      if (vendor) {
        const { data: bank } = await supabase
          .from('vendor_bank_details')
          .select()
          .eq('vendor_id', vendor.id)
          .maybeSingle();
        
        if (bank) {
          setFormData({
            holderName: bank.account_holder_name || '',
            bankName: bank.bank_name || '',
            accountNumber: bank.account_number || '',
            ifscCode: bank.ifsc_code || '',
          });
          if (bank.verification_status) setVerificationStatus(bank.verification_status);
          if (bank.cheque_file) {
            setChequeFile({ name: "Uploaded Cheque", url: bank.cheque_file, isExisting: true });
          }
        }
      }
    }
    loadBankDetails();
  }, []);

  useEffect(() => {
    localStorage.setItem('onboarding_step3', JSON.stringify(formData));
  }, [formData]);

  const handleChange = (e) => {
    const { name, value } = e.target;
    setFormData(prev => ({ ...prev, [name]: value }));
  };

  const handleFileChange = (e) => {
    if (e.target.files && e.target.files[0]) {
      setChequeFile(e.target.files[0]);
    }
  };

  const handleContinue = async (e) => {
    e.preventDefault();
    if (!chequeFile) {
      alert("Please upload your cancelled cheque");
      return;
    }

    setIsLoading(true);
    try {
      const vendor = await VendorService.getCurrentVendor();
      if (!vendor) throw new Error("Vendor profile not found.");

      await VendorService.saveBankDetails({
        vendorId: vendor.id,
        holderName: formData.holderName.trim(),
        bankName: formData.bankName.trim(),
        accountNumber: formData.accountNumber.trim(),
        ifscCode: formData.ifscCode.trim(),
        chequeFile: chequeFile.isExisting ? null : chequeFile,
      });;

      navigate('/onboarding/step-4');
    } catch (error) {
      alert("Error saving bank details: " + error.message);
    } finally {
      setIsLoading(false);
    }
  };

  const isVerified = verificationStatus === "Verified";

  return (
    <OnboardingContainer
      title="Bank Details & Payout Setup"
      subtitle="Configure where you would like to receive your payments."
    >
      <form onSubmit={handleContinue} className="flex flex-col h-full max-w-2xl mx-auto w-full">
        <StepProgressBar currentStep={3} totalSteps={6} />

        {/* Status Card */}
        <div className={`p-4 rounded-xl border mt-6 flex items-center gap-3 transition-colors ${
          isVerified ? 'bg-green-50 border-green-200 text-green-800' : 'bg-yellow-50 border-yellow-200 text-yellow-800'
        }`}>
          {isVerified ? <CheckCircle className="w-5 h-5 text-green-600" /> : <Info className="w-5 h-5 text-yellow-600" />}
          <p className="text-sm font-medium">
            <span className="font-bold">Account Status: </span>
            {verificationStatus}
          </p>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-2 gap-5 mt-8">
          <div>
            <label className="block text-sm font-bold text-slate-700 mb-1.5">Account Holder Name</label>
            <input
              name="holderName"
              value={formData.holderName}
              onChange={handleChange}
              placeholder="As per bank record"
              required
              className="w-full px-4 py-3 rounded-lg border border-slate-200 focus:border-primary focus:ring-1 focus:ring-primary outline-none"
            />
          </div>
          <div>
            <label className="block text-sm font-bold text-slate-700 mb-1.5">Bank Name</label>
            <input
              name="bankName"
              value={formData.bankName}
              onChange={handleChange}
              placeholder="e.g. HDFC Bank"
              required
              className="w-full px-4 py-3 rounded-lg border border-slate-200 focus:border-primary focus:ring-1 focus:ring-primary outline-none"
            />
          </div>
          <div>
            <label className="block text-sm font-bold text-slate-700 mb-1.5">Account Number</label>
            <input
              name="accountNumber"
              value={formData.accountNumber}
              onChange={handleChange}
              placeholder="0000 0000 0000"
              required
              className="w-full px-4 py-3 rounded-lg border border-slate-200 focus:border-primary focus:ring-1 focus:ring-primary outline-none"
            />
          </div>
          <div>
            <label className="block text-sm font-bold text-slate-700 mb-1.5">IFSC Code</label>
            <input
              name="ifscCode"
              value={formData.ifscCode}
              onChange={handleChange}
              placeholder="HDFC0001234"
              required
              className="w-full px-4 py-3 rounded-lg border border-slate-200 focus:border-primary focus:ring-1 focus:ring-primary outline-none"
            />
          </div>
        </div>

        <div className="mt-8">
          <label className="block text-sm font-bold text-slate-700 mb-4 text-center">Upload Cancelled Cheque</label>
          <div className={`relative h-32 w-full rounded-xl border-2 border-dashed flex flex-col items-center justify-center transition-all ${
            chequeFile ? 'bg-green-50 border-green-400' : 'bg-slate-50 border-slate-300 hover:border-primary'
          }`}>
            <input
              type="file"
              onChange={handleFileChange}
              className="absolute inset-0 w-full h-full opacity-0 cursor-pointer"
              accept="image/*,.pdf"
            />
            {chequeFile ? (
              chequeFile.isExisting ? (
                <div className="w-20 h-20 rounded-lg overflow-hidden mb-2 border border-slate-200">
                  <img src={chequeFile.url} alt="Cheque" className="w-full h-full object-cover" />
                </div>
              ) : (
                <CheckCircle2 className="w-10 h-10 text-green-500 mb-2" />
              )
            ) : (
              <UploadCloud className="w-10 h-10 text-slate-400 mb-2" />
            )}
            <p className={`text-sm ${chequeFile ? 'text-green-700 font-medium' : 'text-slate-500'}`}>
              {chequeFile ? (chequeFile.isExisting ? 'Existing Cheque' : chequeFile.name) : 'Click to upload cancelled cheque'}
            </p>
          </div>
        </div>

        <div className="mt-auto pt-10 flex gap-4">
          <button
            type="button"
            onClick={() => navigate(-1)}
            className="flex-1 border-2 border-slate-200 text-slate-700 font-bold py-4 rounded-xl hover:bg-slate-50 transition-colors"
          >
            Back
          </button>
          <button
            type="submit"
            disabled={isLoading}
            className="flex-1 bg-primary text-white font-bold py-4 rounded-xl flex items-center justify-center hover:bg-primary/90 transition-colors disabled:opacity-70"
          >
            {isLoading ? <Loader2 className="w-5 h-5 animate-spin" /> : "Continue"}
          </button>
        </div>
      </form>
    </OnboardingContainer>
  );
}
