import React from 'react';
import { BrowserRouter as Router, Routes, Route, Navigate } from 'react-router-dom';
import VendorLogin from './pages/VendorLogin';
import VendorIntro from './pages/VendorIntro';
import Step1BusinessDetails from './pages/onboarding/Step1BusinessDetails';
import Step2KycUpload from './pages/onboarding/Step2KycUpload';
import Step3BankDetails from './pages/onboarding/Step3BankDetails';
import Step4Agreement from './pages/onboarding/Step4Agreement';
import Step5Review from './pages/onboarding/Step5Review';
import Step6Success from './pages/onboarding/Step6Success';
import VendorDashboard from './pages/dashboard/VendorDashboard';

function App() {
  return (
    <Router>
      <Routes>
        <Route path="/" element={<VendorLogin />} />
        <Route path="/intro" element={<VendorIntro />} />
        
        {/* Onboarding Flow */}
        <Route path="/onboarding/step-1" element={<Step1BusinessDetails />} />
        <Route path="/onboarding/step-2" element={<Step2KycUpload />} />
        <Route path="/onboarding/step-3" element={<Step3BankDetails />} />
        <Route path="/onboarding/step-4" element={<Step4Agreement />} />
        <Route path="/onboarding/step-5" element={<Step5Review />} />
        <Route path="/onboarding/success" element={<Step6Success />} />
        
        {/* Dashboard */}
        <Route path="/dashboard" element={<VendorDashboard />} />
        
        <Route path="*" element={<Navigate to="/" replace />} />
      </Routes>
    </Router>
  );
}

export default App;
