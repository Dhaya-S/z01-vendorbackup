import React, { useState, useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
import OnboardingContainer from '../../components/OnboardingContainer';
import StepProgressBar from '../../components/StepProgressBar';
import UploadCard from '../../components/UploadCard';
import { VendorService } from '../../VendorService';
import { supabase } from '../../supabase';
import { Loader2 } from 'lucide-react';

export default function Step2KycUpload() {
  const navigate = useNavigate();
  
  const [uploadedFiles, setUploadedFiles] = useState({
    'Registration Certificate': null,
    'PAN Card': null,
    'GST Certificate': null,
    'Owner ID Proof': null,
    'Proof of Address': null,
  });

  const [isLoading, setIsLoading] = useState(false);

  const dbMapping = {
    'Registration Certificate': 'company_registration',
    'PAN Card': 'pan_card',
    'GST Certificate': 'gst_certificate',
    'Owner ID Proof': 'owner_id',
    'Proof of Address': 'address_proof',
  };

  useEffect(() => {
    async function fetchDocuments() {
      const vendor = await VendorService.getCurrentVendor();
      if (vendor) {
        const { data: docs } = await supabase
          .from('vendor_documents')
          .select()
          .eq('vendor_id', vendor.id)
          .maybeSingle();

        if (docs) {
          const newFiles = { ...uploadedFiles };
          Object.entries(dbMapping).forEach(([label, col]) => {
            if (docs[col]) {
              // Store as a string URL placeholder
              newFiles[label] = { name: "Uploaded File", url: docs[col], isExisting: true };
            }
          });
          setUploadedFiles(newFiles);
        }
      }
    }
    fetchDocuments();
  }, []);

  const handleUpload = (key, file) => {
    setUploadedFiles(prev => ({ ...prev, [key]: file }));
  };

  const handleContinue = async () => {
    // Basic check: first 2 are mandatory
    if (!uploadedFiles['Registration Certificate'] || !uploadedFiles['PAN Card']) {
      alert("Please upload at least Registration and PAN card");
      return;
    }

    setIsLoading(true);

    try {
      const vendor = await VendorService.getCurrentVendor();
      if (!vendor) throw new Error("Vendor profile not found. Please go back.");

      const vendorId = vendor.id;

      // Upload files that aren't null and aren't already existing URLs
      for (const [key, file] of Object.entries(uploadedFiles)) {
        if (file && !file.isExisting) {
          const dbColumn = dbMapping[key];
          await VendorService.uploadDocument(vendorId, dbColumn, file);
        }
      }

      navigate('/onboarding/step-3');
    } catch (e) {
      alert("Upload Error: " + e.message);
    } finally {
      setIsLoading(false);
    }
  };

  return (
    <OnboardingContainer
      title="KYC Document Upload"
      subtitle="Upload clear scans of your business and identity documents for verification."
    >
      <div className="flex flex-col h-full max-w-2xl mx-auto w-full">
        <StepProgressBar currentStep={2} totalSteps={6} />
        
        <div className="grid grid-cols-2 lg:grid-cols-3 gap-4 mt-6">
          {Object.keys(uploadedFiles).map(key => (
            <div key={key} className="aspect-[4/3]">
              <UploadCard
                title={key}
                fileName={uploadedFiles[key]?.isExisting ? uploadedFiles[key].url : uploadedFiles[key]?.name}
                isUploaded={!!uploadedFiles[key]}
                onUpload={(file) => handleUpload(key, file)}
              />
            </div>
          ))}
        </div>

        <div className="mt-auto pt-10 flex gap-4">
          <button
            onClick={() => navigate(-1)}
            className="flex-1 border-2 border-slate-200 text-slate-700 font-bold py-4 rounded-xl hover:bg-slate-50 transition-colors"
          >
            Back
          </button>
          <button
            onClick={handleContinue}
            disabled={isLoading}
            className="flex-1 bg-primary text-white font-bold py-4 rounded-xl flex items-center justify-center hover:bg-primary/90 transition-colors disabled:opacity-70"
          >
            {isLoading ? <Loader2 className="w-5 h-5 animate-spin" /> : "Continue"}
          </button>
        </div>
      </div>
    </OnboardingContainer>
  );
}
