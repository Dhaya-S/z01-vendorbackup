import React from 'react';

export default function OnboardingContainer({ title, subtitle, children }) {
  return (
    <div className="min-h-screen bg-slate-50 flex items-center justify-center p-4 md:p-8 font-sans text-slate-900">
      <div className="max-w-5xl w-full bg-white rounded-2xl shadow-sm border border-slate-200 overflow-hidden flex flex-col md:flex-row min-h-[600px] shadow-2xl">
        {/* Left Side: Gradient Banner */}
        <div className="md:w-5/12 bg-gradient-to-br from-primary to-purple-800 p-10 text-white flex flex-col justify-between">
          <div>
            <div className="w-12 h-12 bg-white/20 rounded-xl flex items-center justify-center mb-8 backdrop-blur-sm shadow-inner">
              <span className="text-xl font-bold tracking-wider">Z01</span>
            </div>
            <h1 className="text-3xl font-bold mb-4 leading-tight">{title}</h1>
            <p className="text-white/80 text-base leading-relaxed">{subtitle}</p>
          </div>
          
          <div className="hidden md:block">
            <div className="w-16 h-1 bg-white/30 rounded-full mb-6"></div>
            <p className="text-sm text-white/60">
              Transforming the way creators search and rent spaces. Join the network today.
            </p>
          </div>
        </div>

        {/* Right Side: Content */}
        <div className="w-full md:w-7/12 p-8 md:p-12 flex flex-col justify-center bg-white relative">
          {children}
        </div>
      </div>
    </div>
  );
}
