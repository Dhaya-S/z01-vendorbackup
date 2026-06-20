import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import OnboardingContainer from '../../components/OnboardingContainer';
import StepProgressBar from '../../components/StepProgressBar';

export default function Step4Agreement() {
  const navigate = useNavigate();
  const [agreed, setAgreed] = useState(false);

  const handleContinue = () => {
    if (agreed) {
      navigate('/onboarding/step-5');
    } else {
      alert("Please agree to the Vendor Agreement to proceed");
    }
  };

  const sections = [
    {
      title: "1. Commission Structure",
      content: "Z01 Marketplace charges a platform fee of 15% on every successful booking. This includes payment processing fees and platform maintenance. Vendors receive 85% of the total booking value."
    },
    {
      title: "2. Cancellation Policy",
      content: "Cancellations by vendors within 48 hours of the booking will incur a 10% penalty. Customers are eligible for a full refund if the cancellation occurs more than 7 days before the event."
    },
    {
      title: "3. Payout Cycle",
      content: "Payouts are initiated exactly 48 hours after the successful completion of the service/event, provided there are no disputes raised by the client."
    }
  ];

  return (
    <OnboardingContainer
      title="Vendor Agreement"
      subtitle="Please review our commission structure and policies for vendors."
    >
      <div className="flex flex-col h-full max-w-2xl mx-auto w-full">
        <StepProgressBar currentStep={4} totalSteps={6} />

        <div className="mt-8 p-8 md:p-10 bg-slate-50 rounded-2xl border border-slate-200">
          <div className="space-y-8">
            {sections.map((section, index) => (
              <div key={index}>
                <h3 className="text-primary font-bold text-lg mb-2">{section.title}</h3>
                <p className="text-slate-600 leading-relaxed text-sm md:text-base">
                  {section.content}
                </p>
              </div>
            ))}
          </div>

          <div className="mt-10 pt-8 border-t border-slate-200 flex items-start gap-3">
            <input
              type="checkbox"
              id="agreement"
              checked={agreed}
              onChange={(e) => setAgreed(e.target.checked)}
              className="mt-1 w-5 h-5 text-primary rounded border-slate-300 focus:ring-primary shrink-0"
            />
            <label htmlFor="agreement" className="text-sm md:text-base font-medium text-slate-800 cursor-pointer select-none">
              I have read and I agree to the Z01 Vendor Agreement and Service Policies.
            </label>
          </div>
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
            className="flex-1 bg-primary text-white font-bold py-4 rounded-xl hover:bg-primary/90 transition-colors transition-all shadow-lg shadow-primary/20"
          >
            Continue
          </button>
        </div>
      </div>
    </OnboardingContainer>
  );
}
