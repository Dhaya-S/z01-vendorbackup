import React from 'react';
import { UploadCloud, CheckCircle } from 'lucide-react';

export default function UploadCard({ title, fileName, isUploaded, onUpload }) {
  const handleFileChange = (e) => {
    if (e.target.files && e.target.files.length > 0) {
      onUpload(e.target.files[0]);
    }
  };

  return (
    <div className={`relative border-2 border-dashed rounded-xl p-4 flex flex-col items-center justify-center transition-all ${
      isUploaded ? 'border-green-500 bg-green-50' : 'border-slate-300 hover:border-primary hover:bg-slate-50'
    }`}>
      <input
        type="file"
        onChange={handleFileChange}
        className="absolute inset-0 w-full h-full opacity-0 cursor-pointer"
        accept="image/*,.pdf"
      />
      
      {isUploaded ? (
        <>
          {typeof fileName === 'string' && fileName.startsWith('http') ? (
            <div className="w-16 h-16 rounded-lg overflow-hidden mb-2">
              <img src={fileName} alt="Preview" className="w-full h-full object-cover" />
            </div>
          ) : (
            <CheckCircle className="w-8 h-8 text-green-500 mb-2" />
          )}
          <h3 className="font-bold text-sm text-slate-800 text-center">{title}</h3>
          <p className="text-xs text-green-600 mt-1 truncate max-w-full px-2" title={typeof fileName === 'string' ? fileName : 'File uploaded'}>
            {typeof fileName === 'string' && fileName.startsWith('http') ? 'Existing File' : fileName}
          </p>
        </>
      ) : (
        <>
          <UploadCloud className="w-8 h-8 text-primary mb-2" />
          <h3 className="font-bold text-sm text-slate-800 text-center">{title}</h3>
          <p className="text-xs text-slate-400 mt-1">Tap to upload</p>
        </>
      )}
    </div>
  );
}
