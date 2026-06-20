import React from 'react';

export default function StepProgressBar({ currentStep, totalSteps = 6 }) {
  const steps = Array.from({ length: totalSteps }, (_, i) => i + 1);

  return (
    <div className="mb-8">
      <div className="flex justify-between items-center mb-2">
        <span className="text-sm font-semibold text-slate-500">
          Step {currentStep} of {totalSteps}
        </span>
        <span className="text-sm font-bold text-primary">
          {Math.round((currentStep / totalSteps) * 100)}% Complete
        </span>
      </div>
      
      <div className="flex gap-2 h-2.5">
        {steps.map((step) => (
          <div
            key={step}
            className={`flex-1 rounded-full transition-colors ${
              step <= currentStep ? 'bg-primary' : 'bg-slate-200'
            }`}
          />
        ))}
      </div>
    </div>
  );
}
