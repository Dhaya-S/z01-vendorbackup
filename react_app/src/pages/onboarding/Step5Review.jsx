import React, { useState, useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
import OnboardingContainer from '../../components/OnboardingContainer';
import StepProgressBar from '../../components/StepProgressBar';
import { Edit2, CheckCircle, Landmark, ClipboardCheck } from 'lucide-react';
import { VendorService } from '../../VendorService';

export default function Step5Review() {
  const navigate = useNavigate();
  const [vendorData, setVendorData] = useState(null);

  useEffect(() => {
    async function loadVendor() {
      const data = await VendorService.getCurrentVendor();
      if (data) setVendorData(data);
    }
    loadVendor();
  }, []);

  const handleFinalSubmit = () => {
    navigate('/onboarding/success');
  };

  const sections = [
    {
      title: "Business Details",
      type: "content",
      step: 1,
      items: [
        { label: "Brand Name", value: vendorData?.company_name || "Creative Studios Pvt Ltd" },
        { label: "Contact", value: vendorData?.contact_person || "John Doe" },
        { label: "Phone", value: vendorData?.phone || "+91 9876543210" },
        { label: "Business", value: vendorData?.business_type || "Private Limited" },
      ]
    },
    {
      title: "Documents",
      type: "status",
      step: 2,
      label: "5 Documents Uploaded",
      icon: CheckCircle,
      color: "text-green-600"
    },
    {
      title: "Bank Status",
      type: "status",
      step: 3,
      label: "Bank Details Entered",
      icon: Landmark,
      color: "text-primary"
    },
    {
      title: "Agreement Status",
      type: "status",
      step: 4,
      label: "Signed and Agreed",
      icon: ClipboardCheck,
      color: "text-green-600"
    }
  ];

  return (
    <OnboardingContainer
      title="Review & Submit"
      subtitle="Please verify all your details before final submission."
    >
      <div className="flex flex-col h-full max-w-2xl mx-auto w-full">
        <StepProgressBar currentStep={5} totalSteps={6} />

        <div className="space-y-6 mt-8 overflow-y-auto max-h-[50vh] pr-2 custom-scrollbar">
          {sections.map((section, idx) => (
            <div key={idx} className="bg-slate-50 border border-slate-200 rounded-2xl p-6 relative">
              <div className="flex justify-between items-center mb-4">
                <h3 className="font-bold text-slate-800">{section.title}</h3>
                <button
                  onClick={() => navigate(`/onboarding/step-${section.step}`)}
                  className="flex items-center gap-1.5 text-xs font-bold text-primary hover:underline"
                >
                  <Edit2 className="w-3 h-3" />
                  Edit
                </button>
              </div>

              {section.type === 'status' ? (
                <div className={`flex items-center gap-2 font-bold ${section.color}`}>
                  <section.icon className="w-5 h-5" />
                  <span className="text-sm">{section.label}</span>
                </div>
              ) : (
                <div className="grid grid-cols-2 gap-x-8 gap-y-4">
                  {section.items.map((item, i) => (
                    <div key={i}>
                      <p className="text-[10px] uppercase tracking-wider font-bold text-slate-400 mb-0.5">{item.label}</p>
                      <p className="text-sm font-semibold text-slate-700">{item.value}</p>
                    </div>
                  ))}
                </div>
              )}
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
            onClick={handleFinalSubmit}
            className="flex-1 bg-primary text-white font-bold py-4 rounded-xl hover:bg-primary/90 transition-colors shadow-lg shadow-primary/20"
          >
            Submit for Verification
          </button>
        </div>
      </div>
    </OnboardingContainer>
  );
}
