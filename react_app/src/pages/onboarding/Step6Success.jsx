import React from 'react';
import { useNavigate } from 'react-router-dom';
import OnboardingContainer from '../../components/OnboardingContainer';
import StepProgressBar from '../../components/StepProgressBar';
import { CheckCircle2, ChevronRight, HelpCircle } from 'lucide-react';

export default function Step6Success() {
  const navigate = useNavigate();

  React.useEffect(() => {
    localStorage.removeItem('onboarding_step1');
    localStorage.removeItem('onboarding_step3');
    // Note: step 2 files aren't in localStorage, so no need to clear.
  }, []);

  return (
    <OnboardingContainer
      title="Success!"
      subtitle="Your registration journey is complete."
    >
      <div className="flex flex-col items-center h-full max-w-2xl mx-auto w-full text-center">
        <StepProgressBar currentStep={6} totalSteps={6} />
        
        <div className="mt-12 bg-green-50 w-32 h-32 md:w-40 md:h-40 rounded-full flex items-center justify-center animate-bounce-subtle">
          <CheckCircle2 className="w-16 h-16 md:w-24 md:h-24 text-green-500" />
        </div>

        <h2 className="mt-10 text-2xl md:text-3xl font-bold text-slate-800">Application Submitted!</h2>
        
        <p className="mt-6 text-slate-500 leading-loose max-w-lg text-sm md:text-base">
          Your vendor account is under verification. Our team will review your documents and bank details. 
          You will receive an email once your account is approved.
        </p>

        <div className="mt-12 w-full space-y-4">
          <button
            onClick={() => navigate('/')}
            className="w-full bg-primary text-white font-bold py-4 rounded-xl flex items-center justify-center hover:bg-primary/90 transition-all shadow-lg shadow-primary/20"
          >
            <span>Back to Login</span>
            <ChevronRight className="w-5 h-5 ml-2" />
          </button>

          <button className="flex items-center justify-center gap-2 w-full text-sm font-bold text-slate-400 hover:text-slate-600 transition-colors py-2">
            <HelpCircle className="w-4 h-4" />
            Need help? Contact support
          </button>
        </div>
      </div>
    </OnboardingContainer>
  );
}
