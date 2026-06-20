import React from 'react';
import { useNavigate } from 'react-router-dom';
import { DollarSign, ShieldCheck, LayoutDashboard, CheckSquare, ArrowRight } from 'lucide-react';
import OnboardingContainer from '../components/OnboardingContainer';

export default function VendorIntro() {
  const navigate = useNavigate();

  const features = [
    {
      icon: DollarSign,
      title: "Earn More Revenue",
      desc: "Maximize your asset utilization with our growing customer base."
    },
    {
      icon: ShieldCheck,
      title: "Secure Payments",
      desc: "Get advance payments with our trusted payment system."
    },
    {
      icon: LayoutDashboard,
      title: "Easy Management",
      desc: "Manage bookings, branches, and listings from one dashboard."
    }
  ];

  const checklist = [
    "Business details and contact information",
    "Valid email and phone number (OTP verification)",
    "KYC documents (Company Registration, PAN, GST, ID Proof)",
    "Bank account details for payouts",
    "Review and accept vendor agreement"
  ];

  return (
    <OnboardingContainer
      title="Become a Z01 Vendor"
      subtitle={<>Join our marketplace and connect with thousands of creators<br/>looking to rent studio spaces and media equipment.</>}
    >
      <div className="max-w-2xl mx-auto w-full">
        {/* Features Row */}
        <div className="grid grid-cols-1 md:grid-cols-3 gap-4 mb-8">
          {features.map((item, i) => (
            <div key={i} className="bg-white border border-slate-100 rounded-2xl p-6 text-center shadow-sm hover:shadow-md transition-shadow">
              <div className="w-12 h-12 bg-primaryLight text-primary rounded-full flex items-center justify-center mx-auto mb-4">
                <item.icon className="w-6 h-6" />
              </div>
              <h3 className="font-bold text-sm text-slate-800 mb-2">{item.title}</h3>
              <p className="text-xs text-slate-500 leading-relaxed">{item.desc}</p>
            </div>
          ))}
        </div>

        {/* Checklist */}
        <div className="bg-slate-50 border border-slate-200 rounded-2xl p-6 md:p-8 mb-10">
          <div className="text-center mb-6">
            <h2 className="text-lg font-bold text-slate-800">Registration Checklist</h2>
            <p className="text-sm text-slate-500 mt-1">Here's what you'll need to complete your onboarding</p>
          </div>
          <ul className="space-y-3">
            {checklist.map((text, i) => (
              <li key={i} className="flex items-start">
                <CheckSquare className="w-5 h-5 text-primary mt-0.5 shrink-0" />
                <span className="ml-3 text-sm text-slate-700">{text}</span>
              </li>
            ))}
          </ul>
        </div>

        {/* Actions */}
        <div className="flex flex-col items-center">
          <button
            onClick={() => navigate('/onboarding/step-1')}
            className="w-full max-w-sm bg-primary hover:bg-primary/90 text-white font-bold py-4 rounded-xl flex items-center justify-center transition-colors shadow-lg shadow-primary/20"
          >
            <span className="text-base text-lg">Start Vendor Registration</span>
            <ArrowRight className="w-5 h-5 ml-2" />
          </button>

          <button
            onClick={() => navigate('/')}
            className="mt-6 text-sm font-bold text-primary hover:underline hover:text-purple-800 transition-colors"
          >
            Already have an account? Login
          </button>
        </div>
      </div>
    </OnboardingContainer>
  );
}
